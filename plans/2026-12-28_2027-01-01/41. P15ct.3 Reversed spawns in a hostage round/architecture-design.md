# P15ct.3 Reversed spawns in a hostage round - architecture design

- **Task:** 41, P15ct.3, feature F24 (section P15ct of `features.md`).
- **Depends on:** none (parallel with 39 and 40). Approved by the human 2026-12-29: Q1-Q6, Q14, Q15 = H81-H86, H94, H95 (defaults). Overrides the hostage-round team spawns (P15c, H1-H3) and rewords H29. Design source: `hostage-rescue-p15ct/proposal.md` section 3 and D1-D3.
- **Code read:** PrimeXT `tf-base-445` (worktree `D:\big-projects\hl-p15cs6`): `server/gamerules/tf_mode.h` (`ITfGameMode`), `tf_team_mode.{h,cpp}` (`GetPlayerSpawnSpot`, `PickSpot`), `tf_hostage_mode.cpp` (`CHostageMode`), `server/gamerules/gamerules.cpp` (`CGameRules::GetPlayerSpawnSpot`), `server/tf_hostage_server.{h,cpp}` (`BeginMap`, zones, records), `game_shared/tf_hostage_rules.h` (`Zone`, `BuildZones`), `game_shared/tf_spawn_file.h`, `server/tf_spawn_file_server.{h,cpp}` (P15bk.1: the CSDM file is loaded only for Team Deathmatch, Free For All and Zombie), `game_shared/tf_spawn_pick.h`, `server/bot/tf_bot_chat_server.cpp`, `server/tf_intermission_server.cpp`, `server/nav/tf_nav_world.h`, `server/client.cpp` (`tf_nav_world::LevelInit` at ServerActivate, after the entities and the mode's `OnLevelStart`).
- **Scope:** multiplayer only (the hostage round is multiplayer only, H3; single-player removes the hostages and is unchanged).
- **Branches:** PrimeXT `tf/p15ct3-reversed-spawns`; `hl` `features/p15ct3-reversed-spawns` (gitlink, the committed spawn files, evidence).

## Goal

In a hostage round on a map with hostages, Special Force start at the map's Rebel spawns beside the hostages, and the Rebels start at random points near a rescue zone taken from our spawn file, the CSDM file, the navigation points or the CT spawns, so Special Force must escort the hostages to the zone.

## Database changes

None. New committed data files (our own coordinates, no Valve content): `content/tactical-force/maps/<map>.hostage-spawns.cfg` (copied to `dist\...\tactical-force\maps\` by `scripts\build-game.bat`'s content `xcopy`; the path is not git-ignored, checked).

## API changes

None (no HTTP API, no wire message change).

## Environment variables

None. Test-build console commands only (see "Spawn file tool").

## Design

### D1 - one place for a team's spawn class

- `server/gamerules/tf_mode.h` `ITfGameMode` gets `virtual const char *SpawnClassFor( tf_teams::Team t ) const { return tf_teams::SpawnClass( t ); }` (the default keeps every mode as today; `tf_teams::SpawnClass` itself and its self-test are unchanged).
- Callers switch to it: `CTeamModeBase::GetPlayerSpawnSpot` (both the team's class and the fallback to the other team's class), `server/bot/tf_bot_chat_server.cpp` ("at our spawn" / "at their spawn": `CentreOfClass( mode->SpawnClassFor( ... ))`), `server/tf_intermission_server.cpp` (`SpotClassOrder( mode->SpawnClassFor( team ), mode->SpawnClassFor( other ), ...)`). The Zombie and VIP modes keep their own spawn code (they inherit the default). `tf_hostage_server::BeginMap`'s fallback zone keeps `tf_teams::SpawnClass( SpecialForce )` = `info_player_start` on purpose (D2).
- `CTeamModeBase` gets `virtual int SpotStart( Team team, int count, int cursor ) { return cursor; }`; `PickSpot` passes `SpotStart( team, n, m_cursor[team] )` as the start of `tf_spawn_pick::Pick` (round robin today; the hostage mode makes the Rebel start random).
- `CHostageMode` (`server/gamerules/tf_hostage_mode.cpp`) overrides:
  - `SpawnClassFor( t )`: when `Swapped()` (below): Special Force -> `info_player_deathmatch` (the map's Rebel spawns, beside the hostages); Rebel -> `tf_hostage_spawn_server::SpawnClass()` (`"tf_hostage_spawn_point"` when the Rebel point set has points, else `info_player_start`); else the default.
  - `SpotStart( team, n, cursor )`: Rebel and `Swapped()` -> `RANDOM_LONG( 0, n - 1 )` (a random free point every spawn, so Rebels start in different places each round; `tf_spawn_pick::Pick` still skips taken points, 64 u, and takes the least crowded one when all are taken: nobody spawns inside another player); else the cursor.
  - `GetPlayerSpawnSpot`: calls `tf_hostage_spawn_server::EnsureBuilt()` first, then the base; with developer 2 one `TFHOSTAGE spawn player=<n> team=<rebel|sf> source=<zone-file|zone-csdm|zone-nav|ct-spawn|rebel-spawn> dist-zone=<m>` line (`at_aiconsole`).
  - `Swapped()` = `tf_hostage_server::RecordCount() > 0` (H81: only a hostage round on a map with hostages; a map with no hostage keeps today's spawns). It is true for every game play that runs `CHostageMode`: Default and Ghost on a cs_ map (H82: the ghosts are Rebels and start near the zone) and `tf_mode hostage` on any map with hostages (H83). Team Deathmatch, Free For All, Zombie, classic, bomb defuse and VIP never run `CHostageMode`, so they are untouched.
- Team colours, models, names, the round time (5:00, H94), the win rules (H95) and the weapon rules (H91) are not touched.

### D2 - the fallback rescue zone (H29 reworded)

`tf_hostage_server::BeginMap` keeps building the fallback zone 4 m round every `tf_teams::SpawnClass( SpecialForce )` = **`info_player_start`** point (the map's CT spawn, after the swap the Rebels' side). Only its comment changes: "H29 (P15ct.3): 4 m round `info_player_start`, never round the swapped Special Force spawn (that would put the zone beside the hostages)". The installed cs_ map with no zone entity is cs_assault.

### D3 - the Rebel points near the zone

**Pure module** `game_shared/tf_hostage_spawn.{h,cpp}` (added to the explicit source lists of `server/CMakeLists.txt` and `client/CMakeLists.txt`, like `tf_spawn_file.cpp`):

```cpp
namespace tf_hostage_spawn
{
constexpr float kUnitsPerMeter = 39.37f;
constexpr float kZoneRadius = 25.0f * kUnitsPerMeter;	// H85: flat distance to a zone's box
constexpr float kZoneHeight = 3.0f * kUnitsPerMeter;	// H85: at most this above the box's top or below its bottom
constexpr int kMinPoints = 8;				// H85: stop adding sources once this many points exist
constexpr float kNearHostage = 2.0f * kUnitsPerMeter;	// never within 2 m of a hostage (its record origin)
constexpr float kNavGap = 96.0f;			// navigation points at least this far apart
constexpr int kMaxPoints = 64;
enum class Source : unsigned char { None = 0, ZoneFile, ZoneCsdm, ZoneNav, CtSpawn };
const char *SourceName( Source s );		// "none" "zone-file" "zone-csdm" "zone-nav" "ct-spawn"
struct Point { float origin[3]; float yaw; bool hasView; float view[3]; Source source; };
// a point near a zone: within kZoneRadius flat of the box and within [ mins.z - kZoneHeight, maxs.z + kZoneHeight ]; never inside a zone (tf_hostage_rules::Inside), never within kNearHostage of a hostage
bool NearZone( const float p[3], const tf_hostage_rules::Zone *zones, int nz );
bool Allowed( const float p[3], const tf_hostage_rules::Zone *zones, int nz, const float ( *hostages )[3], int nh );
// copies the allowed points of `in` (NearZone && Allowed when requireNear, else Allowed only) to out after the `have` points already there, skipping one within 64 u (tf_spawn_pick::kTakenRadius) of a kept point; returns the new count (<= cap)
int Collect( const Point *in, int n, bool requireNear, const tf_hostage_rules::Zone *zones, int nz, const float ( *hostages )[3], int nh, Point *out, int have, int cap );
// thins a candidate list so no two kept points are closer than minGap (greedy, in order); returns the count kept
int ThinOut( Point *pts, int n, float minGap );
// the source the log names: the last source that added a point (None when no point)
Source LastSource( const Point *pts, int n );
// the build order (H84): ZoneFile, then ZoneCsdm, then ZoneNav, then CtSpawn, stopping once `have` >= kMinPoints; returns true while the next source is still wanted
bool WantMore( int have );
}
```

- **Accumulation:** sources are added in the order of H84 until at least 8 usable points exist: (1) our file's Rebel points (team column 1, or 0 = any), (2) the CSDM file's points near a zone, (3) navigation points near a zone, (4) the `info_player_start` points. A map whose file has 12 points uses only the file; a file of 5 points is completed from the CSDM points, and so on. Sources (1) to (3) must pass `NearZone` and `Allowed`; source (4) must pass `Allowed` only (the CT spawns are already the zone's side; on cs_siege they are 90 m away and are used only when (1) to (3) give fewer than 8). If after (4) there is still no point at all (cs_assault: its only zones are the 4 m fallback round every `info_player_start`, so every CT spawn is inside a zone), the `info_player_start` points are used anyway (a Rebel standing in a rescue zone changes nothing: a rescue needs a Special Force leader) and the log adds `inside-zone=1`.
- **Facing:** a file point keeps its view (the CSDM 10-column view, `tf_spawn_file::ViewFor`); every other point faces the nearest hostage group centre (the way Special Force will come), pitch 0.

**Server module** `server/tf_hostage_spawn_server.{h,cpp}` (explicit in `server/CMakeLists.txt`):

```cpp
namespace tf_hostage_spawn_server
{
void Clear( void );				// a new map (CHostageMode's constructor): no points, not built
void EnsureBuilt( void );			// builds once per map at the first need; rebuilds once when the navigation graph becomes available later and the first build had no nav source
const char *SpawnClass( void );			// "tf_hostage_spawn_point" when built with points, else "info_player_start"
int Count( void );
tf_hostage_spawn::Source SourceOf( CBaseEntity *spot );	// the source of a spawn point entity (Rebel- or Special Force-side class: RebelSpawn reported as "rebel-spawn" in the spawn log)
float ZoneDistance( const Vector &p );		// for the spawn log (tf_hostage_server::ZoneDistance)
#ifdef TF_DEV_TESTS
void RegisterCommands( void );			// tf_dev_hostage_spawn_add, _list, _save, _clear, tf_dev_hostage_spawn_draw
#endif
}
```

- **Entities:** each point becomes a hidden `tf_hostage_spawn_point` (`CPointEntity`, no model, `SOLID_NOT`, never sent to clients; not in the FGD), origin = the checked point (`tf_spawn_file_server::CheckPoint`: lifted 18 u when needed, dropped when solid or with no floor within 256 u), `angles` = the facing above. `CGameRules::GetPlayerSpawnSpot` places the player on it like any spot (its angles; a file point's view through a new `tf_hostage_spawn_server::ApplySpawnView`, the P15bk.1 rule, when the point has a view).
- **Reading the files:** `maps/<map>.hostage-spawns.cfg` and `maps/<map>.spawns.cfg` are read with `g_engfuncs.pfnLoadFileForMe` and parsed with `tf_spawn_file::Parse` (the same 6 / 10-number line format; the hostage file's team column 1 = Rebel, 2 = ignored, 0 = any). The CSDM file is read here directly because `tf_spawn_file_server` does not load it in a hostage round (`ModeUsesFile` is TDM / FFA / Zombie only) and that rule stays.
- **Navigation points:** `tf_nav_world::Loaded()` -> every node of `tf_nav_world::Graph()` whose floor point is `NearZone` and `Allowed`, whose node is not a ladder / water / no-hostage-only point, where a standing hull fits at the spawn origin (the floor point + 36 u, the hull centre a spawn spot holds, as the CSDM points do; `CheckPoint` returns Ok or Lifted) and the floor is under it; `ThinOut` at 96 u. The source is whatever `tf_nav_source::Choose` picked for this map (a valid `.pwf` always wins; else the saved or generated mesh); nothing here reads a navigation file itself, so `TestNavSourcePriority` is untouched.
- **When it is built:** `EnsureBuilt()` runs at the first `CHostageMode::GetPlayerSpawnSpot` of the map (the zones are built in `OnLevelStart`, the records exist since the map's entities spawned). The navigation graph is loaded at ServerActivate and a mesh may still be building, so when the first build found no graph (`!tf_nav_world::Loaded()` or `Building()`), `EnsureBuilt()` builds again once the graph is loaded (checked on each call: at most one rebuild per map). Each build logs (both builds, `at_console`):
  `TFHOSTAGE spawns swap=1 sf=info_player_deathmatch rebel=<zone-file|zone-csdm|zone-nav|ct-spawn> points=<n> map=<m> file=<n> csdm=<n> nav=<n> ct=<n> nav-source=<waypoints|mesh|none>[ inside-zone=1][ why=nav-ready]` (the fields after `map=` are additions; the line begins exactly as the acceptance asks). A map with no hostage logs `TFHOSTAGE spawns swap=0 map=<m>` once.
- **Late joiners and team switches** spawn through the same `GetPlayerSpawnSpot`, so they use the swapped spawns.

### Spawn file tool (test build)

In `tf_hostage_spawn_server.cpp` (`#ifdef TF_DEV_TESTS`):

- `tf_dev_hostage_spawn_add` adds the host's origin (feet + 36 as the CSDM files store) and view as a Rebel point to an editing list (starts from the map's file when it exists); prints `TFHOSTAGESPAWN add n=<n> at=(x y z) yaw=<y> dist-zone=<m> near=<0|1>` (a point that fails `NearZone` / `Allowed` is still recorded and flagged, so the author sees it).
- `tf_dev_hostage_spawn_list` prints the list; `tf_dev_hostage_spawn_clear` empties it; `tf_dev_hostage_spawn_draw [s]` shows the built points and the editing list to the host (beams, the `tf_dev_bot_flank_draw` pattern).
- `tf_dev_hostage_spawn_save` writes `maps/<map>.hostage-spawns.cfg` (10 numbers per line: origin, body angles 0 yaw 0, team 1, view pitch yaw 0) with `SAVE_FILE` into the game folder, then rebuilds the point set (`why=file-saved` in the log).
- The developer records files for every installed cs_ map where sources 2 and 3 give fewer than 8 points near a zone or poor places (judged from screenshots): at least cs_siege, cs_italy, cs_italy_cz, cs_militia, cs_militia_cz, cs_office, cs_office_cz, cs_estate, cs_downed_cz (per the proposal's section 3 counts), and copies them from the worktree's dist into `content/tactical-force/maps/` in `hl`.

## Tests to define

- `client/tf_mode_selftest.cpp` (`tf_mode_selftest`):
  - **`TestHostageSpawnSources` (new):** `NearZone` at 24.9 m / 25.1 m flat from a box, 2.9 m / 3.1 m above its top and below its bottom, a point exactly on the box edge; `Allowed` refuses a point inside a brush zone, inside a point zone (128 u box), inside a spawn-fallback cylinder, within 1.9 m of a hostage, and accepts 2.1 m; `Collect` keeps file points first and stops accumulating once 8 exist (`WantMore`), skips a point within 64 u of a kept one, respects `cap`; `ThinOut` at 96 u (95 u apart -> one kept, 97 u -> both, order kept); `LastSource` for each of the four sources and None for no point; `SourceName` of every value; the CT source without `NearZone`; the cs_assault case (every CT point inside a fallback zone -> no point from `Collect`, so the server's inside-zone rule applies).
  - **`TestSpawnClassFor` (new):** a pure helper `tf_hostage_spawn::SpawnClassFor( tf_game_mode::Mode mode, bool hostagesOnMap, bool rebelPointsBuilt, tf_teams::Team t )` used by `CHostageMode::SpawnClassFor` (so the rule is tested without the server): hostage mode with hostages -> Special Force `info_player_deathmatch`, Rebel `tf_hostage_spawn_point` (or `info_player_start` when no point was built); hostage mode without hostages -> `tf_teams::SpawnClass`; every other mode (Default bomb defuse, Team Deathmatch, Free For All, Zombie, VIP, classic) -> `tf_teams::SpawnClass` for both teams; Unassigned -> `tf_teams::SpawnClass( Unassigned )`.
  - `TestSpawnPick`, `TestSpawnFile*` and every other existing case keep passing (unchanged).
- `client/tf_navmesh_selftest.cpp` `TestNavSourcePriority`: unchanged, keeps passing.
- `server/tf_hostage_test.cpp` (`tf_test_hostage`, test build): **new stage `spawns [rounds]`**: over `rounds` (default 3) restarted rounds, after every respawn ok when every living Rebel stands within 25 m (flat) of a zone (or on an `info_player_start` point when the log's source is `ct-spawn`), never inside a zone and never within 2 m of a hostage, every living Special Force player stands at an `info_player_deathmatch` point, no two players within 32 u, and the Rebel start positions differ between rounds; prints `TFHOSTAGETEST multiplayer spawns: ok|FAIL rebels=<n> near=<n> sf=<n> atT=<n> source=<...> rounds=<n> distinct=<n>`; plus `spawns-cam rebel|sf` (the host, noclip, above each start for the screenshots).
- Evidence maps (multiplayer, Default, 5 v 5 bots + host): cs_office, cs_italy, cs_assault, cs_siege, cs_militia_cz with `tf_test_hostage spawns`, screenshots of both starts, the `TFHOSTAGE spawns` line of each map (at least one map `rebel=zone-file`, at least one whose navigation comes from its `.pwf`: `nav-source=waypoints`), a Ghost round on one cs_ map (ghosts near the zone), a map with no hostage in hostage mode (`swap=0`, spawns as today), a Team Deathmatch map (spawns as today), a late joiner and a team switch in a hostage round.

## Files to create / change

- PrimeXT create: `game_shared/tf_hostage_spawn.{h,cpp}`, `server/tf_hostage_spawn_server.{h,cpp}`.
- PrimeXT change: `server/gamerules/tf_mode.h` (`SpawnClassFor`), `server/gamerules/tf_team_mode.{h,cpp}` (`SpawnClassFor` in `GetPlayerSpawnSpot`, `SpotStart`), `server/gamerules/tf_hostage_mode.cpp` (overrides, `Swapped`, `tf_hostage_spawn_server::Clear` in the constructor, the spawn log), `server/gamerules/gamerules.cpp` (the view of a hostage file point), `server/tf_hostage_server.{h,cpp}` (D2 comment; new `int Zones( tf_hostage_rules::Zone *out, int cap )` and `int RecordOrigins( float ( *out )[3], int cap )` accessors), `server/bot/tf_bot_chat_server.cpp`, `server/tf_intermission_server.cpp`, `server/CMakeLists.txt`, `client/CMakeLists.txt`, `client/tf_mode_selftest.cpp`, `server/tf_hostage_test.cpp`, `TACTICAL_FORCE.md` ("Hostage rescue on cs_ maps": the spawns; "Spawn point files (P15bk.1)": the hostage file; the full rule text and CLAUDE.md in task 44).
- `hl` create: `content/tactical-force/maps/<map>.hostage-spawns.cfg` for the maps listed above; change: `game/primext` gitlink.

## Contract summary

```cpp
// tf_mode.h
virtual const char *SpawnClassFor( tf_teams::Team t ) const;
// tf_team_mode.h
virtual int SpotStart( Team team, int count, int cursor );
// game_shared/tf_hostage_spawn.h
const char *SpawnClassFor( tf_game_mode::Mode mode, bool hostagesOnMap, bool rebelPointsBuilt, tf_teams::Team t );
bool NearZone( ... ); bool Allowed( ... ); int Collect( ... ); int ThinOut( ... ); Source LastSource( ... ); bool WantMore( int have );
// server/tf_hostage_spawn_server.h
void Clear( void ); void EnsureBuilt( void ); const char *SpawnClass( void ); int Count( void );
```

## Done when

`tf_mode_selftest` (new cases included) and `TestNavSourcePriority` pass; `tf_test_hostage spawns` ok on the five maps; the evidence shows the swapped starts, the unchanged starts of other game plays and of a map with no hostage, the file source and a waypoint-sourced map; the spawn files are committed in `hl`; clean x64 real and test builds; real-build smoke run clean; PRs merged, tagged, gitlink bumped.

---

## ADDENDUM A (2026-12-29, after approval): generate missing Rebel points at map load and save them

**Requirement (human, verbatim, relayed by the coordinator):** "if the spawn point are very few near hostage rescue zone (to spawn Rebel), during the map load, calculate and generate randomly, then update the spawn point for future use". The human asked only for the result; every choice below is the architect's default.

### A1. New build order (replaces the four-source order of D3)

1. **Our hostage spawn file** `maps/<map>.hostage-spawns.cfg`, if it exists and is **valid** (A3). A hand-recorded file and a valid generated file are both used as is.
2. **CSDM points near a zone**, as before. Only used when there is no valid file.
3. **Generated points (new, replaces source 3 "navigation points").** If sources 1 + 2 give fewer than `kMinPoints` (8), the generator adds points until the total reaches `kGenTarget` = **12**. The 4 spare points cover a point that is blocked in a later round.
4. **`info_player_start`.** Last resort only: used when the generator cannot reach 8 (no candidate found). The cs_assault inside-zone rule stays.

The navigation nodes are no longer a spawn source of their own. They become one of the generator's candidate kinds (A2).

The `TFHOSTAGE spawns` log line gets one new `rebel=` value, **`zone-gen`**. It also gets a `file-kind=<hand|generated|none>` field. A map that was generated once reports `rebel=zone-file file-kind=generated` on every later load.

### A2. The generator

The rules live in the pure module `game_shared/tf_hostage_spawn`. The traces and the navigation queries live in `server/tf_hostage_spawn_server`.

**When it runs:**
- It runs inside `EnsureBuilt()`, at the first spawn of the map load. The navigation graph is loaded at ServerActivate, so it is ready by then; if a mesh is still building, the generator waits for it (see "No navigation graph" below).
- It runs once per map load at most.

**Candidates, in two kinds:**
- **(a) Navigation nodes.** Any node within 25 m (flat, 3 m up or down) of a zone, taken from the active source (waypoints win, `tf_nav_source::Choose`). Ladder and water nodes are excluded.
- **(b) Random floor samples round each zone.** Up to `kGenSamples` = **256** per zone.
  - Pick a random flat point in the ring from the zone's box edge + 1 m to 25 m.
  - Trace the standing hull down from the box top + 3 m to the box bottom - 3 m - 256 u. A floor must be found inside the vertical window.

**Checks, all required for a candidate:**
- `Allowed`: not inside a zone and not within 2 m of a hostage.
- `CheckPoint` returns Ok or Lifted, so the standing hull fits at floor + 36 u.
- No ledge: a floor lies within 18 u (the step height) under each of the 4 hull corners (±16 u).
- The point is not in water, slime, lava or sky (`POINT_CONTENTS`).
- It is not touching a `trigger_hurt` box.
- It is at least 96 u from every kept point (the spacing). It is also at least 64 u from the CSDM / file points already kept.
- It is **reachable**: a hull trace links it to a node within 200 u, and that node has a path to the zone's goal node. The path is searched with the player mask. A search that returns Busy is retried on the next `EnsureBuilt` call. At most 24 path searches are made per build.

**Selection:**
- The candidates are shuffled with the generation's seed.
- Zones are served in turn (round robin), so every zone gets points.
- Kind (a) is tried before kind (b) within a zone.
- Accepting stops at `kGenTarget`.

**Seed and stability:**
- A new random seed is drawn for each generation. The result is then stable because it is saved (A3).
- If saving fails (for example a read-only install), the seed is the map's CRC32. The points are then still the same on every load, and the log says `saved=no why=<write-failed>`.

**Cost:**
- The work is bounded: about 256 samples × zones × about 8 traces, plus 24 path searches.
- The log line reports the time taken. The evidence must show it under 50 ms on the slowest map.

**No navigation graph:**
- If the map has no graph at all, only kind (b) is used, with no reachability check. The file header then records `nav=none`.
- A later load that has a graph regenerates the file (A3).

**Facing:** a generated point faces the nearest hostage group, as the other non-file points do.

**Log line (both builds), once per generation:**

`TFHOSTAGE spawngen map=<m> have=<n> target=12 nav-cand=<n> samples=<n> accepted=<n> rej-solid=<n> rej-ledge=<n> rej-liquid=<n> rej-hurt=<n> rej-spacing=<n> rej-unreachable=<n> ms=<f> seed=<n> saved=<path|no> why=<missing|stale-map|stale-version|stale-zones|nav-now|too-few-valid|forced>`

### A3. The file: where it is written, how it is marked, when it is regenerated

**Where it is written:**
- Runtime writes go only to the running game's own folder: `<install>\tactical-force\maps\<map>.hostage-spawns.cfg`, written with `SAVE_FILE`.
- The game never writes to `content/tactical-force/maps/`. The game cannot know the repository exists.
- Agent runs write into their worktree's dist, never the human's `dist\x64` (existing process rule).

**Committed files:**
- A file reaches `content/tactical-force/maps/` only when a developer deliberately copies it there and commits it, after judging it from screenshots.
- `build-game.bat` then copies it into dist over any runtime file. A committed file therefore wins over one generated on that machine.

**How the file is marked.** The first line is a comment, which the parser already skips (`//`):
- A generated file starts with
  `// tf-hostage-spawns v1 kind=generated map-crc=<8 hex> zones-crc=<8 hex> nav=<waypoints|mesh|none> seed=<n> points=<n>`
  - `map-crc` is the CRC32 of `maps/<map>.bsp`, taken with the engine's `pfnCRC32_*` helpers.
  - `zones-crc` is the CRC32 of the zone boxes as the server built them.
- A hand-recorded file starts with `// tf-hostage-spawns v1 kind=hand`. `tf_dev_hostage_spawn_save` writes this header.
- A file with no header (written by hand in an editor) counts as **hand**.

**What a generated file holds:** every point the build used (the CSDM-near points and the generated ones). A later load is then self-contained and reads only the file. Team column 1 is used, with the 10-number line format.

**When a generated file is valid** (otherwise it is regenerated and overwritten). All of these must hold:
- it is v1;
- its `map-crc` equals the current BSP's (the map was not changed or replaced);
- its `zones-crc` equals the current zones;
- not (`nav=none` and a graph now exists);
- at least 8 of its points pass the load checks.

**Hand files are never overwritten or regenerated:**
- If a hand file has fewer than 8 valid points, the build completes it in memory. It adds CSDM points, then generated points with the seed = map CRC32, so the result is stable across loads.
- The file is not written in that case. The log says `saved=no why=hand-file`.
- To replace it, a person deletes it or re-records it.

**Real build vs test build:** the generation, the validity check and the write run in **both** builds. This is game logic. Test-build only:
- `tf_dev_hostage_spawn_regen`: regenerate now, ignoring a generated file. It refuses a hand file unless given `force`.
- `tf_dev_hostage_spawn_gen_dryrun`: generate and draw, without saving.
- The existing `_add/_list/_save/_clear/_draw`. `_save` writes `kind=hand`.

### A4. Tests to add

**`client/tf_mode_selftest.cpp`**, extending `TestHostageSpawnSources`, plus the new `TestHostageSpawnGenerate`. All pure functions:
- `ParseHeader` / `FormatHeader`: a round trip; a missing header counts as hand; an unknown version counts as stale; a malformed CRC counts as stale.
- `GeneratedFileValid( header, mapCrc, zonesCrc, navAvailable, validPoints )`: covers every branch, including the stale reasons and fewer than 8 valid points.
- `SampleRing( seed, zone, k )`: the sample is always inside the ring (from the box edge + 1 m to 25 m) and never inside the box; the same seed gives the same points.
- `SelectGenerated( candidates, n, kept, nKept, target, seed, out )`:
  - zones are served in turn, and node candidates come before samples;
  - the 96 u spacing to other generated points and the 64 u spacing to kept points hold;
  - it stops at 12;
  - the same seed gives the same result and another seed gives a different order;
  - with no candidates it returns 0.
- `BuildOrder`: a valid file → file only; no file → CSDM then generate to 12; a hand file with 5 points → completed in memory, `save` = false; the generator reaching fewer than 8 → `ct-spawn`.

**`server/tf_hostage_test.cpp`**, new stage `tf_test_hostage spawngen`, using the worktree's dist:
1. Delete the map's runtime file and reload. Pass when a `spawngen why=missing` line shows at least 8 points and the file is written with `kind=generated`.
2. Reload. Pass when there is no `spawngen` line, `rebel=zone-file file-kind=generated` is logged, and the same points are used.
3. Edit the header's `map-crc` and reload. Pass when the file is regenerated with `why=stale-map`.
4. Write a hand file with 3 points and reload. Pass when the file is unchanged on disk and the round has at least 8 points (`saved=no why=hand-file`).

Run on cs_siege, cs_italy and cs_militia_cz (no CSDM file). Add one map whose graph comes from its `.pwf`, to keep the waypoints-win evidence.

`TestNavSourcePriority` is unchanged.

### A5. What changes against the approved design and implementation plan (for the developer)

| Approved (D3, Spawn file tool, Tests) | Now |
|---|---|
| Source 3: navigation nodes near the zone (96 u apart) | Removed as a source. Nodes are candidates of the generator (A2), together with random floor samples |
| The sources stop at 8 points | The generator fills to 12 (`kGenTarget`); 8 stays the "too few" threshold |
| Hand-record files for about 9 cs_ maps and commit them | **Not required.** The generator writes a file at the first load. Hand-record and commit only where the screenshots show poor generated points (check at least cs_siege). The evidence still shows one map with `rebel=zone-file`, normally a generated file on its second load |
| `rebel=zone-file\|zone-csdm\|zone-nav\|ct-spawn` | `zone-file\|zone-csdm\|zone-gen\|ct-spawn` plus `file-kind=`; `zone-nav` is gone |
| The build is read-only | The build may write `maps/<map>.hostage-spawns.cfg` into the game folder (both builds); a header marks hand vs generated; a generated file is regenerated when the BSP CRC, the zones, the header version or the navigation availability changed |
| `tf_dev_hostage_spawn_save` writes plain lines | It writes the `kind=hand` header first |
| — | New test-build commands `tf_dev_hostage_spawn_regen [force]` and `_gen_dryrun`; new log line `TFHOSTAGE spawngen`; new self-test `TestHostageSpawnGenerate`; new stage `spawngen` |
| `TestHostageSpawnSources`: nav thinning case | Thinning is now tested through `SelectGenerated` spacing; the `ThinOut` helper may stay (it is used for the 96 u spacing) |

**For the product owner (`description.txt` is theirs). Acceptance text that no longer matches:**
- Source "(3) navigation points ..." becomes "(3) points generated at map load (navigation nodes and random floor samples near the zone, checked: standing hull fits, floor under it, not on a ledge, not in liquid or a hurt trigger, reachable, 96 u apart), filling up to 12, then saved to `maps/<map>.hostage-spawns.cfg` (marked generated, regenerated when the map changes; a hand-recorded file is never overwritten)".
- The log value `zone-nav` becomes `zone-gen`.
- The "files we author are committed ... for every installed cs_ map where sources 2 and 3 give fewer than 8" criterion becomes "committed only where the generated points look poor in screenshots".
- New criterion: the second load of a map reads the generated file and does not generate again.
