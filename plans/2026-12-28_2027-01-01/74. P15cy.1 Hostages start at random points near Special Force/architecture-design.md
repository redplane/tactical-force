# 74. P15cy.1 Hostages start at random points near Special Force - architecture design

- **Task:** folder 74, P15cy.1, feature F55. Decisions H159-H172 (`hostage-rescue-p15cy/goal.md`, approved 2027-01-01). Replaces H121 (the
  60 m swap rule), the fixed hostage start positions that H122, H141, H142, H148, H157 and H158 read, and spawn file v2.
- **Depends on:** 73 (P15cx.5, so the whole P15cx batch 69-73 is merged: tasks 70-72 add the bot code that reads the hostage start
  positions). **Needed by:** 75.
- **Status:** ready once 73 is merged. Nothing blocks the design. The existing tests that change are the ones AC1 of the description names
  (the spawn self-tests that pinned H121). They are listed below and need no further confirmation.
- **Code read:** PrimeXT `tf-base-473`: `game_shared/tf_hostage_spawn.{h,cpp}`, `server/tf_hostage_spawn_server.{h,cpp}`,
  `server/tf_hostage_server.{h,cpp}` (`ResetRound`, `RecordOrigins`, `ReviewStranding`), `server/npc/npc_hostage.cpp` (`Spawn`: `m_holdSpot`
  = the spawn origin, `NoteMapHostage` only while the map's entities load), `server/gamerules/tf_hostage_mode.cpp`,
  `server/gamerules/tf_team_round_mode.cpp` (`StartRound`: `OnRoundCleanup` runs before every respawn), `client/tf_mode_selftest.cpp`,
  `server/tf_hostage_test.cpp` (`RunSpawns`), `server/bot/tf_bot_hostage_test.cpp`. P15cx as in progress: the designs of tasks 70-72 and the
  worktree `D:\big-projects\hl-p15cx2` (`tf_bot_escort_routes::GroupCell`, `tf_bot_route_learn` `kFileVersion = 1`, `TFBOTFLANK at30`).
- **Conventions followed:** `CLAUDE.md` (fork workflow, pure rules in `game_shared` checked by client self-tests, `TF...` logs in both
  builds, tools and cvars only under `#ifdef TF_DEV_TESTS`, waypoints always win, multiplayer only for hostages, own worktree and dist), and
  the existing P15cv.1 layout (pure `tf_hostage_spawn`, server `tf_hostage_spawn_server`).
- **Branches:** PrimeXT `tf/p15cy1-random-hostage-starts` from the latest `tf-base-N` (the tag after task 73), hl
  `features/p15cy1-random-hostage-starts`.

## Goal

Every hostage round, Special Force start at the far spawn (`info_player_deathmatch`). Each hostage is placed at its own random point 10-25 m
of route from those spawns and away from the rescue zones. Then the Rebel band points are filtered against this round's hostages. The bots
read these positions.

## Database / API / environment

None. No wire change and no new client message (the hostage positions reach clients as entities, as before). No real-game setting.
`tf_version.h` is unchanged.

## Design

### D1 - Special Force spawn class (H161, H170)

- `tf_hostage_spawn::SwapSf` and `kKeepRouteM` are removed. The new rule is
  `SfClass SfClassFor( int farSpawnCount )`, which returns `Far` when the map has at least one usable `info_player_deathmatch` and
  `NoFarSpawn` otherwise. `SfClassWhy` gives the log reason: `"always"` or `"no-far-spawn"`.
- `SpawnClassFor( mode, hostagesOnMap, rebelPointsBuilt, sfFar, team )` keeps its shape. Its 4th argument is renamed from `sfSwapped` to
  `sfFar`:
  - Special Force get `info_player_deathmatch` when `sfFar` is true and `info_player_start` when it is false.
  - The Rebels get the built points, or else the class Special Force do not use.
  - With no far spawn, the Rebels fall back to `info_player_start`, the only class left.
- `tf_hostage_spawn_server::SfSwapped()` now returns true on every hostage map, including the `no-far-spawn` case. So the P15cx.3 approach
  routes (built only when it is false) are never built, as H171 says. Their code stays and is dead on hostage maps.
- `AverageRouteToHostages`, `g_keepM` and the test-build command `tf_dev_hostage_spawn_keep` are removed.
- The map-load log is `TFHOSTAGE spawns swap=1 why=always|no-far-spawn sf=<class> sf-spawns=%d ...`, with the rest of today's fields. The
  `route=` and `keep=` fields are dropped.

### D2 - the hostage candidates (built once per map, H165, H168)

- **Where it runs:** in `Build` (from `EnsureBuilt`), after `BuildTables`, which collects the Special Force spawns in use and the route
  tables. Navigation comes from `tf_nav_world::Graph()`, which `tf_nav_source::Choose` filled, so waypoints win. This module reads no
  navigation file.
- **One new route table:** `g_zoneHD` holds the **hostage** route (`tf_hostage_rules::kAbilityHostage`, `kNodeNoHostage` respected) from the
  zone nodes, built the same way as `g_zoneD`.
- **Source nodes:** nodes allowed for `kAbilityHostage` that are not `kNodeLadder` and whose player route `g_sfD` from the Special Force spawns
  is at most 50 m, the widest band.
- **Random floor samples:** `kPlaceSamples` (256) samples in rings of 5-50 m round each Special Force spawn, made by the same `SampleRing`
  mechanism with the spawn as a 32 u box. Each sample is measured through `NodeOf` plus its offset.
- **World checks:** every candidate passes the existing `CheckCandidate` world checks (solid, no floor, liquid, hurt, ledge) with the hostage
  hull.
- **Spacing:** candidates are thinned to 64 u apart (`ThinOut`). At most `kMaxPlaceCands` (128) are kept, the step-0 fits first.
- **Stored per candidate (`PlaceCand`):**
  - `sfRouteM`: the player route to the nearest Special Force spawn in use (`g_sfD` plus the offset).
  - `zoneRouteM`: the hostage route to the nearest zone (`g_zoneHD`; 1e9 when there is none, which means `zoneReachable` is false).
  - `zoneFlatM`: `hs::ZoneDistance`.
  - `spawnGapM`: to the nearest spawn point in use, Special Force or Rebel pool.
  - `inZone`, `hostageWalkable` (node flags) and `zoneReachable`.
  - The step it fits, `PlaceStepOf`. A candidate that fits no step is dropped.
- **Sources, in order (`PlanBuild` extended to the hostage section):**
  - The hostage section of a valid generated file.
  - The hostage section of a hand file, measured. Points that fit no step are dropped and logged.
  - Generated candidates. For a hand file they are generated in memory only and never written.
- **Placement origin:** each candidate's origin follows `CNpcHostage`'s convention (feet origin like the mapper's records, floor + 1 u). Its
  yaw is drawn per round.
- **Log:** `TFHOSTAGE placegen map=%s cands=%d nodes=%d samples=%d step0=%d step1=%d step2=%d step3=%d rej-solid=%d rej-ledge=%d rej-liquid=%d rej-hurt=%d rej-zone=%d rej-noroute=%d ms=%.1f nav-source=%s src=file|hand|gen|none saved=%s`.

### D3 - the spawn file v3 (H168)

- `kFileVersion` goes to 3. The header line gains `sf-crc=<8 hex>` (the Special Force spawn set in use: class and origins), `nav-crc=<8 hex>`
  (the node count and the floor positions of the graph, rounded to 1 u; `none` with no graph) and `hplaces=<n>`. The `swap=` field is
  written as 1 and ignored on read.
- **Stale reasons of `GeneratedFileValid`:** `stale-version` (v1 and v2), `stale-map`, `stale-zones`, `stale-sf` (replaces `stale-swap`),
  `stale-nav` (a different nav-crc), `nav-now` and `too-few-valid`.
- **New parameters:** the `swapNow` parameter is replaced by `unsigned sfCrcNow, unsigned navCrcNow`. A value of 0 skips each check, for the
  tests.
- **Sections:** the Rebel lines come first, in today's CSDM line format. Then comes the line `// tf-hostage-places`, then the hostage candidate
  lines in the same format with team 0.
  - The CSDM parser treats `//` lines as comments, so an older reader would see the hostage lines as Rebel points. The pure
    `SplitSections( text, len, &hostageAt )` therefore returns the length of the Rebel part, and `hostageAt` is the offset after the marker
    (-1 when there is none).
  - Both parts are passed to `sf::Parse` separately.
- **When the file is written and never rewritten:** a generated file is written only when both parts are complete (at least `kMinPoints`
  Rebel points and at least 1 hostage candidate per hostage record). A hand file is never rewritten. A v2 generated file is regenerated
  once (`why=stale-version`).

### D4 - the Rebel pool (H122 kept, measured per round, H166)

- **What is built per map:** a **pool**, not the final point set. It holds the points of the band steps 0-2 measured with the hostage
  distance left out (`Metrics::hostageM` = 1e9 at build) and `Allowed` without hostages.
- **Pool size:** the generator target rises from `kGenTarget` 12 to `kPoolTarget` 24, so enough points survive the per-round filter.
- **Per point:** its band step (`StepOf`).
- **The built step:** the map's `BandStep()` is still the first step with at least `kMinPoints` points (today's `ChooseStep`).
- **Entities per round:** the per-round set (D5) replaces the `tf_hostage_spawn_point` entities. The entities are created from the pool each
  round, while `RemoveAll` and `Create` stay as today.

### D5 - the round order (H166): `tf_hostage_spawn_server::BeginRound( int round )`

- **Where it is called:** `CHostageMode::OnRoundCleanup` calls `EnsureBuilt()` and then `BeginRound( round )`, before
  `tf_hostage_server::ResetRound()`. `StartRound` runs `OnRoundCleanup` before any respawn, so every spawn of the round sees this round's
  set.
- **The hostages are drawn first:**
  - The seed is `RANDOM_LONG` and is logged.
  - The draw is `hs::DrawPlaces( cands, n, want = RecordCount(), seed, &pool, result )`.
  - The yaw of each place is `RANDOM_FLOAT( 0, 360 )`.
  - The hostages that are still unplaced go to step 4 (D6).
- **The places go to the hostage server:** `tf_hostage_server::SetRoundPlaces( origins, yaws, steps, n )`. The next `ResetRound` creates
  record i at place i: the `origin` / `angles` keys and the record's own `trait` key. With no places it uses the record origins, as today.
- **The Rebel set is filtered next:**
  - Pool points with `hostageM >= 20 m` (straight, 3D, H122's measure) to every placed hostage.
  - Optionally, no line of sight to any hostage: a `UTIL_TraceLine` `ignore_monsters` from the point's eye (+17 u) to the hostage's eye
    (+56 u). That is at most pool x hostages traces once per round, typically 24 x 4.
  - `hs::ChooseRebelSet( countLos[3], countNoLos[3] )` picks the first of (0, LOS), (0, no LOS), (1, no LOS) and (2, no LOS) with at least 8
    points.
  - If none has 8, the last resort is the map spawns of the class Special Force do not use, filtered by the 20 m. If that leaves none, they
    are used unfiltered and logged `hostage-gap=unmet`.
  - The 20 m is never relaxed otherwise.
- **Entities:** the chosen points become this round's `tf_hostage_spawn_point` entities. `SpotStart` stays random.
- **Logs:**
  - One `TFHOSTAGE place round=%d hostage=%d at=(%.0f %.0f %.0f) step=%d sf-route=%.1f zone-route=%.1f zone-flat=%.1f` per hostage (-1 for an
    unknown route at step 4).
  - One `TFHOSTAGE place-summary round=%d hostages=%d step0=%d step1=%d step2=%d step3=%d mapper=%d own-spot=%d keep-skips=%d rebel-points=%d rebel-step=%d los=%d last-resort=%d seed=%u why=ok|no-nav|no-cands`
    per round.
- **What does not move the hostages:** a late joiner, a team change and a spectator do not call `BeginRound`. Only `StartRound` does.

### D6 - the draw rules (pure, H159, H160, H163, H164, H167) and the fallback (H169)

- **The steps (`PlaceStepFor`):**
  - Step 0: band 10-25 m, spacing 5 m, zone route at least 40 m, zone flat at least 25 m.
  - Step 1: spacing 3 m.
  - Step 2: band 8-35 m, spacing 3 m.
  - Step 3: band 5-50 m, spacing 3 m, zone route at least 30 m, zone flat at least 20 m.
- **Every step requires:** not `inZone`, `hostageWalkable`, `zoneReachable`, and `spawnGapM >= 1.5`.
- **How the draw places the hostages:**
  - The candidates are shuffled once with the seed.
  - For step s = 0..3, each hostage not yet placed takes the first candidate that fits step s, is at least `spacingM` (straight) from every
    placed hostage, and keeps at least 8 pool points of the built band step at 20 m from every placed hostage including itself
    (`RebelPointsLeft`).
  - If no candidate of step s keeps the 8, the same step is tried without that test and `keepSkips++`, so a candidate is skipped only while
    another one exists (H166).
- **Step 4 (`AssignMapperSpots`):** the hostages still unplaced take the mapper's record spots that are not used yet (at least 1.5 m from
  every placed hostage), in record order. If none is left, a hostage stands at its own record spot, counted as `own-spot`.
- **No navigation (H169):** no graph, or `tf_nav_world::Building()`. There are no candidates, so every hostage takes step 4 with
  `why=no-nav`. The existing `g_wantedNav` rebuild builds the candidates when the mesh is ready, so the draw is used from the next round.
- **The stranding check:** `ReviewStranding` reads this round's places (`StartOrigins`) instead of the records. Only step-4 spots can be
  stranded, and its existing relax still applies.

### D7 - the bots (H171), applied to the P15cx code once task 73 is merged

- **The new accessor:** `tf_hostage_server::StartOrigins( out, cap )` returns this round's start positions: the drawn places, or the record
  origins before the first round. `RecordOrigins` keeps meaning the mapper's spots and is read only by `tf_hostage_spawn_server` (step 4) and
  `tf_hostage_server` itself.
- **The audit (done in this task):** `grep -rn RecordOrigins server game_shared` must return only those two. Every other reader is switched
  to `StartOrigins`:
  - `server/tf_hostage_test.cpp` `RunSpawns`.
  - `server/bot/tf_bot_hostage_test.cpp:465`.
  - The P15cx.3 spot measure `toHostageStartU` (`tf_bot_route_ambush_server`, built once per round).
  - The P15cx.4 ghost spot filter and `TFGHOST at30 dist-hostage-start`.
  - Any "hostage start" read task 70-72 landed.
- **Already per round, so no change, only verified in the evidence:**
  - `tf_bot_hostage_intel::BeginRound` (`KnownGroups`), seeded from the live snapshot at the round start.
  - `tf_bot_escort_routes` groups, from the live snapshot at the first Live tick.
  - `TFBOTFLANK at30` (`GroupPoint`).
- **The route record key (H158 per hostage area):**
  - `tf_bot_escort_routes::GroupCell( group )` returns the cell of the Special Force spawn area, from
    `tf_hostage_spawn_server::SfAreaCentre`, the centroid of the Special Force spawns in use. It no longer returns the group centre.
  - Records are then told apart by the zone and the middle cells (`CellOverlap >= 0.7`), so the experience carries over rounds.
  - `tf_bot_route_learn::kFileVersion` goes from 1 to 2, so a record saved before this change is discarded once, with the existing load
    reason for an unexpected version.
- **Scattered hostages:** they form at most `kMaxHostageGroups` (4) groups, through the existing `GroupHostages`. The rescuer count (H135) is
  unchanged.

### D8 - the test-build tools (H172; `#ifdef TF_DEV_TESTS`)

- `tf_dev_hostage_place_list`: prints the candidates (step fit, routes) and this round's places.
- `tf_dev_hostage_place_draw <0|1>`: an overlay for 30 s.
  - Candidates are shown as boxes coloured by step: green 0, yellow 1, orange 2, red 3.
  - This round's places are white columns.
  - Pool points are blue when kept and grey when dropped.
  - The Special Force spawns are cyan.
  - It uses the drawing of the existing `tf_dev_hostage_spawn_draw`.
- `tf_dev_hostage_place_redraw`: runs `BeginRound( current round )` and `ResetRound()` now, without respawning the players. It is used to show
  that positions change, and for screenshots.
- `tf_dev_hostage_place_regen`: regenerates the candidates and the generated file, the same as `tf_dev_hostage_spawn_regen`, which now
  regenerates both parts.
- `tf_dev_hostage_place_step <-1|0..4>`: the lowest step the draw may use. The default is -1, the normal draw. 4 forces the mapper spots
  (AC4).

## Contract (pure, `game_shared/tf_hostage_spawn.h`, additions; signatures only)

```cpp
// ---- P15cy.1 (H159-H170) ----
enum class SfClass : unsigned char { Far = 0, NoFarSpawn };
SfClass SfClassFor( int farSpawnCount );			// Far when > 0
const char *SfClassWhy( SfClass c );				// "always" "no-far-spawn"
const char *SpawnClassFor( tf_game_mode::Mode mode, bool hostagesOnMap, bool rebelPointsBuilt, bool sfFar, tf_teams::Team t );

constexpr int kPlaceSteps = 4;					// 0-3 measured; step 4 = the mapper's spots
constexpr int kMaxPlaces = 32;					// = tf_hostage_server::kMaxRecords
constexpr int kMaxPlaceCands = 128, kPlaceSamples = 256, kPoolTarget = 24;
constexpr float kPlaceSpawnGapM = 1.5f, kRebelHostageGapM = 20.0f;
struct PlaceStep { float bandMinM, bandMaxM, spacingM, zoneRouteMinM, zoneFlatMinM; };
PlaceStep PlaceStepFor( int step );				// as D6; out of range: step 3
struct PlaceCand { float origin[3]; float sfRouteM, zoneRouteM, zoneFlatM, spawnGapM; bool inZone, hostageWalkable, zoneReachable; };
bool PlaceFits( const PlaceStep &s, const PlaceCand &c );	// the static limits (not the spacing); band edges inclusive; NaN -> false
int PlaceStepOf( const PlaceCand &c );				// the lowest step it fits, kPlaceSteps when none
struct RebelPool { const float ( *origin )[3]; const unsigned char *step; int n; int bandStep; };
// pool points of step <= bandStep at least gapM (straight 3D) from every given hostage
int RebelPointsLeft( const RebelPool &p, const float ( *hostages )[3], int nh, float gapM = kRebelHostageGapM );
struct DrawResult { int cand[kMaxPlaces]; unsigned char step[kMaxPlaces]; int placed; int perStep[kPlaceSteps]; int keepSkips; };
// the draw of D6 (steps 0-3; pool may be nullptr: no keep test); fixed result for a fixed seed; returns placed (<= want, <= kMaxPlaces)
int DrawPlaces( const PlaceCand *c, int n, int want, unsigned seed, const RebelPool *pool, DrawResult &out, int minStep = 0 );
// step 4: outSpot[i] = an unused record spot for each of the `want` hostages left (>= minGapM from every placed one), -1 = its own record spot; returns the unused spots given
int AssignMapperSpots( const float ( *spots )[3], int ns, const float ( *placed )[3], int np, int want, float minGapM, int *outSpot );
struct RebelChoice { int step; bool los; bool lastResort; };
RebelChoice ChooseRebelSet( const int countLos[kBandSteps], const int countNoLos[kBandSteps] );
// file v3 (H168)
constexpr int kFileVersion = 3;
constexpr const char *kHostageSection = "// tf-hostage-places";
struct Header { bool present; int version; bool generated; bool crcOk; unsigned mapCrc, zonesCrc, sfCrc, navCrc; char nav[12]; unsigned seed; int points; int hplaces; int step; int swap; };
bool GeneratedFileValid( const Header &h, unsigned mapCrc, unsigned zonesCrc, bool navAvailable, int validPoints, const char **why, unsigned sfCrcNow = 0, unsigned navCrcNow = 0 );
int SplitSections( const char *text, int len, int &hostageAt );	// the length of the Rebel part; hostageAt = after the marker line, -1 none
```

Removed: `SwapSf`, `kKeepRouteM`, the `swapNow` parameter.

**Server, `tf_hostage_spawn_server.h` (additions and changes):** `void BeginRound( int round )`; `bool SfSwapped()` (true on every hostage
map); `const char *SfWhy()`; `bool SfAreaCentre( float out[3] )`; `int PlaceCandidateCount()`; `int RoundPlaces( Vector *out, unsigned char
*step, int cap )`; `int RebelPointsThisRound()`; `bool RebelLosHeld()`. Removed: `SfRouteM`.

**Server, `tf_hostage_server.h`:** `void SetRoundPlaces( const Vector *origin, const float *yaw, const unsigned char *step, int n )`;
`int StartOrigins( float ( *out )[3], int cap )`.

## Tests to define

**Pure, `client/tf_mode_selftest.cpp`, run by `tf_mode_selftest`:**
- `TestHostageSfClass` (new):
  - `SfClassFor( 0 / 1 / 5 )`.
  - The why strings.
  - `SpawnClassFor` with far gives Special Force `info_player_deathmatch`; with no far spawn, `info_player_start`.
  - A map with no hostage and every other mode keep `tf_teams::SpawnClass`.
- `TestHostagePlaceRules` (new):
  - Every edge of every step: band 9.99 / 10 / 25 / 25.01 m; spacing 4.99 / 5 m (step 0) and 2.99 / 3 m (step 1); zone route 39.99 / 40 m;
    zone flat 24.99 / 25 m; step 3's 30 / 20 m.
  - The spawn gap 1.49 / 1.5 m.
  - `inZone`, not walkable and no zone route are refused at every step.
  - NaN is refused.
  - `PlaceStepOf` gives the lowest step.
- `TestHostagePlaceDraw` (new):
  - Enough step-0 candidates: all placed at step 0, no two within 5 m.
  - A candidate set where step 0 places 2 of 4: the rest come from step 1-3, and `perStep` is counted.
  - Too few candidates: `placed < want`, then `AssignMapperSpots` gives the unused spots and then -1 (own spot).
  - The keep test: a candidate that would leave 7 pool points is skipped while another exists (`keepSkips` 0), and is taken when it is the
    only one (`keepSkips` 1).
  - The same seed gives the same result. Two different seeds over 64 candidates give different positions.
  - `minStep = 4` places none.
- `TestRebelRoundFilter` (new):
  - `RebelPointsLeft` at 19.99 / 20 m.
  - `ChooseRebelSet` order: (0, LOS), then LOS dropped, then steps 1, 2, then the last resort.
- `TestHostageSpawnGenerate` (changed):
  - The header round trip with `sf-crc`, `nav-crc`, `hplaces`.
  - v1 and v2 are `stale-version`; a different sf-crc is `stale-sf`; a different nav-crc is `stale-nav`; 0 skips the check.
  - `SplitSections` with and without the marker, the marker at the end, and an empty hostage part.

**In game, test build, `server/tf_hostage_test.cpp`:**
- `tf_test_hostage spawns` (changed): every Special Force start is at `info_player_deathmatch` (or `info_player_start` when `SfWhy()` is
  `no-far-spawn`). Every Rebel start is inside the band of this round's Rebel step, at least 20 m from every one of this round's hostages, and
  with no line of sight when `RebelLosHeld()`.
- `tf_test_hostage places` (new), over 3 `tf_dev_hostage_place_redraw` calls:
  - Every place is inside the limits of its step.
  - No two places are within 5 m at step 0.
  - No place is in a zone.
  - The positions differ between the draws (at least one hostage moved over 2 m).
  - `place-summary` matches the places.
  - With `tf_dev_hostage_place_step 4` every hostage stands at a mapper spot and no two share one.
- `tf_test_hostage spawngen` (changed): writes and reloads v3 with both sections; a v2 file is regenerated (`stale-version`); a hand file
  with no hostage section is not rewritten and gets in-memory candidates.

**Existing tests that must change (named by AC1, H161, H168):**
- `TestHostageSpawnBand`: the three `SwapSf` checks (lines 683-685) are removed.
- `TestSpawnClassFor`: the "kept" lines are rewritten for `sfFar` (Special Force `info_player_start` only for no-far-spawn).
- `TestHostageSpawnGenerate`: v2 becomes v3 and `stale-swap` becomes `stale-sf`.
- The `tf_test_hostage spawns` stage: the swap-decision check is replaced.
- `server/bot/tf_bot_hostage_test.cpp:465`: reads `StartOrigins`.
- The P15cx route-learn test of the file version, if it pins version 1.
- The `kGenTarget` expectation of `spawngen`: 12 becomes 24.

The final report of task 75 lists them with their decisions.

**Regression:** `tf_mode_selftest`, `tf_hostage_selftest`, `tf_bot_selftest`, `tf_nav_selftest`, and `tf_navmesh_selftest`
(`TestNavSourcePriority`) all pass with 0 failed.

## Evidence (short)

- **Setup:** test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, 9 bots and
  the host.
- **Runs:** cs_office Default, about 3 rounds; cs_italy Ghost, about 3 rounds. cs_italy has a `.pwf`, so its `placegen` line shows
  `nav-source=waypoints` (AC5).
- **From the logs:**
  - The `place` / `place-summary` lines per round.
  - The `spawn` / `spawn-band` lines.
  - The P15cx bot lines reading the round's positions: `TFBOTH ambush` keep-away and `TFGHOST at30`, measured from this round's starts; and
    `TFBOTFLANK route-learn load` showing `records>0` after round 1 and after a `changelevel` back.
- **AC4:**
  - One round on de_dust2 Default: `swap=0 hostages=0`, today's spawns.
  - `tf_dev_hostage_place_step 4` on cs_office: the mapper spots.
  - Single-player cs_office: no hostages, no `place` line.
- **Screenshots:** the scattered hostages from a Special Force start, and the `place_draw` overlay. Both are checked before they are reported.
- **The stages above:** run once on cs_office and cs_italy.
- **Real-build smoke:** `scripts\smoke-map.bat` on cs_office, with `logcheck --quiet` clean.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cy1-random-hostage-starts`)

- `game_shared/tf_hostage_spawn.{h,cpp}`: D1, D3, D4, D6 pure rules.
- `server/tf_hostage_spawn_server.{h,cpp}`: candidates, the pool, `BeginRound`, the v3 file and tools. The tools and draw stay in this
  file's `#ifdef TF_DEV_TESTS` part.
- `server/tf_hostage_server.{h,cpp}`: `SetRoundPlaces`, `StartOrigins`, `ResetRound` reading the places, and `ReviewStranding` on the places.
- `server/gamerules/tf_hostage_mode.cpp`: `OnRoundCleanup` calls `EnsureBuilt` and `BeginRound`; `SpawnClassFor` uses `sfFar`; the spawn log
  no longer has `swap` decided by route.
- `server/bot/tf_bot_escort_routes.cpp` (`GroupCell`), `game_shared/bot/tf_bot_route_learn.h` (`kFileVersion` 2), and every P15cx reader of
  hostage start positions found by the D7 audit (expected: `server/bot/tf_bot_route_ambush_server.cpp`, `server/bot/tf_bot_ghost_run.cpp` /
  `tf_bot_ghost_ambush.cpp`).
- `client/tf_mode_selftest.cpp`, `server/tf_hostage_test.cpp`, `server/bot/tf_bot_hostage_test.cpp`.
- `TACTICAL_FORCE.md` is not changed here (task 75).
- hl repo: the gitlink bump, plus `74. .../evidence.md` and `evidence/`, kept small.

## Done when

- The pure self-tests pass.
- The stages pass on cs_office and cs_italy.
- The short evidence shows AC2-AC5.
- The x64 test and real builds succeed, and the real-build smoke is clean.
- The PrimeXT PR is merged and tagged `tf-base-N+1`.
- The hl PR bumping `game/primext` is merged.
