# P15cu.2 Hostage HP bar in the kill cam - architecture design

- **Task:** 49, P15cu.2, feature F32 (`features.md` section P15cu). Decision H119 (goal Q5), with H116 for the team-less spectator.
- **Depends on:** 48 (`tf_hostage_hp::LedTeamOf`, `Shows`, the bar look and `tf_hostage_hp_client::DrawBarAt`). Same rebase note as 48: it reads the hostage control state of P15ct 45 / 46 through task 48's rule only; its own files (`tf_killcam*`) are not touched by 45 / 46.
- **Needed by:** 56.
- **Code read:** PrimeXT `tf-base-451`: `game_shared/tf_killcam.{h,cpp}` (`NpcSample`, `EncodeNpcChunk` / `DecodeNpcChunk` with `kNpcHead` 7 and `kNpcBytes` 16, `NpcSampleAt`, `NpcGate`), `server/tf_killcam_server.cpp` (`NpcRec`, `RecordNpcs` at 15 Hz, `AdvanceNpcs`, `Encode` building `chunks` and `chunksTeam`, `Viewer::rebelView` fixed when the first chunk goes out, the `hostages` stage of `tf_test_killcam` and its `check`), `client/tf_killcam_client.cpp` (`NpcTrack`, `PoseNpcs`, `CreateEntities`), `client/hud_redraw.cpp` (`DrawBanner`), `game_shared/tf_ghost_rules.h` (`ViewOf`).
- **Scope:** multiplayer only (hostage rounds and the kill cam).
- **Branches:** PrimeXT `tf/p15cu2-hostage-hp-killcam`; `hl` `features/p15cu2-hostage-hp-killcam`.

## Goal

A replayed hostage carries the bar with its recorded health exactly in the stretches where it was led by a member of the watcher's team (every led hostage for a team-less watcher), and the replay data sent to a watcher holds no health of any other hostage.

## Design decisions

| # | Decision |
|---|---|
| D2.1 | **Recording:** every 15 Hz hostage sample also records, server side only, the led team (`tf_hostage_hp::LedTeamOf( control, following )`) and the health % (`tf_name_tags::HealthPercent`, 1..100 alive; 0 for a dead one). |
| D2.2 | **One byte per sample on the wire:** `NpcSample::bar`, 0 = no bar, 1..100 = the bar's health %. It is filled per watcher view at encode time (`tf_hostage_hp::KillcamBar`): Rebels view -> the health only when led by Rebels; Special Force view -> only when led by Special Force; Everyone view (a team-less watcher) -> whenever led. Every other sample carries 0, so the stream of a watcher never holds the health of a hostage his team did not lead (AC2). `kNpcBytes` 16 -> 17 (AC5: one byte per hostage sample). Client and server ship together (no version change; an older client is not supported against this server's kill cam, as for P15cq.8's own wire). |
| D2.3 | **Three streams per build:** today a build keeps `chunks` (the Special Force / no-team view of the ghosts) and `chunksTeam` (the Rebel view). The hostage chunks now differ by watcher too, and the team-less watcher needs its own hostage view, so a build keeps three: `chunks` (Special Force: ghost view Enemy, hostage view SpecialForce), `chunksTeam` (Rebel: ghost view Teammate, hostage view Rebels) and **`chunksAll`** (no team: ghost view Enemy, hostage view Everyone). The track, brush and grenade chunks are encoded once and shared; only the hostage chunks are encoded three times. Memory: the hostage chunks are at most 8 hostages x 6 s x 15 Hz x 17 bytes = 12 kB per view. |
| D2.4 | **The watcher's view** is fixed when the first chunk of the stream goes out to him (today's `rebelView` moment, between the kill and the play, before the replay starts): `tf_killcam::WatcherView( team )`: Rebel -> Rebels, Special Force -> SpecialForce, anything else -> Everyone. A watcher who changed team after the kill but before his stream started uses his new team (edge: "his team when the replay starts"; the stream starts at most `kDeathHold` 1.5 s before the play). |
| D2.5 | **Drawing:** while a replay plays, each posed hostage puppet whose sample at the replay time is visible (`kNpcVisible`), alive (`kNpcAlive`) and has `bar > 0` gets the bar of task 48 at its head: anchor = puppet origin + `tf_hostage_hp::AnchorHeight( 0, ducked )` (the recorded ducked flag picks 36 / 62 u), drawn under the name-tag distance rule (52 m from the replay eye), a clear trace from the replay eye to the head point, on screen, not while the replay shows the killer's scope (`ReplayScoped`). The bar's value is the earlier sample's (no interpolation between two values). A hostage killed in the replay keeps no bar from its death sample on (the dead sample has no `kNpcAlive`). Bars are drawn before the banner (the banner stays on top). The live bars of task 48 stay hidden during the replay (`HudAllows` already returns false in the kill cam). |

## Database changes

None.

## API changes

None (no HTTP API). Game wire: the kill cam `Npc` chunk sample grows from 16 to 17 bytes (the `bar` byte last).

## Environment variables

None.

## Contract

### 1. `game_shared/tf_killcam.h` / `.cpp`

```cpp
// P15cu.2: the hostage HP bar of a replay
enum class NpcView : unsigned char { SpecialForce = 0, Rebels, Everyone };	// the watcher's hostage view (D2.3)
NpcView WatcherView( int watcherTeam );		// tf_teams::Team as int: 1 -> Rebels, 2 -> SpecialForce, anything else -> Everyone
// NpcSample gains (appended): unsigned char bar;  (on the wire, 0 none, 1..100)  unsigned char ledTeam, health;  (not on the wire: the server's record)
unsigned char NpcBarFor( NpcView v, unsigned char ledTeam, unsigned char health );	// 0 when !Shows (Everyone: any led), when ledTeam is None or health 0; else health clamped 1..100
// EncodeNpcChunk / DecodeNpcChunk: unchanged signatures; the sample is 17 bytes, the last one `bar` (encode writes a.bar, decode reads it; decode clamps a value > 100 to 0)
```

`NpcBarFor` calls `tf_hostage_hp::Shows` with the view mapped to (viewer, team): SpecialForce -> (Teammates, 2), Rebels -> (Teammates, 1), Everyone -> (Everyone, 0); the ledTeam byte is `tf_hostage_hp::LedTeam`.

### 2. `server/tf_killcam_server.cpp`

- `RecordNpcs`: `s.ledTeam = (unsigned char)tf_hostage_hp::LedTeamOf( (int)h->ControlNow(), h->Following())` and `s.health = alive ? HealthPercent( health, max_health ) : 0` for a `CNpcHostage` (`dynamic_cast`; another `hostage_entity` class, none today, gets 0 / 0).
- `Build`: `std::vector<std::vector<unsigned char>> chunksAll;` beside `chunks` / `chunksTeam`; `size_t npcBegin, npcEnd;` (the range of the hostage chunks inside `chunks`).
- `Encode( Build & )`: the hostage chunks are encoded by a helper `EncodeNpcs( const Build &, NpcView, std::vector<std::vector<unsigned char>> &out )` that copies each sent sample with `bar = NpcBarFor( view, ledTeam, health )`; `chunks` gets the SpecialForce view, then `chunksTeam` = header + Teammate tracks + the shared chunks with the Rebels hostage chunks in place of `[npcBegin, npcEnd)`, and `chunksAll` = `chunks` with the Everyone hostage chunks in that range. `b.bytes` counts `chunks` as today.
- `Viewer`: `bool rebelView` becomes `tf_killcam::NpcView view` (Rebels also selects the Teammate ghost tracks: `chunksTeam`; Everyone selects `chunksAll`; SpecialForce `chunks`), fixed at `v.next == 0` from `WatcherView( (int)p->m_tfTeam )`.
- **Log (both builds):** at `FinishBuild` one line per view that has a hostage: `TFKILLCAM npc-hp build=<b> view=<sf|rebels|everyone> hostages=<n> samples=<n> with-bar=<n>`; at a viewer's first chunk: `TFKILLCAM npc-view viewer=<i> view=<...>`.
- `tf_test_killcam hostages` gains an option **`led`** (the hostage nearest to the human follows him: a Special Force human calls it with the forced roll 0, as `follow` does) and **`ledrebel`** (a Rebel bot leads it, `RebelLead`); `check` additionally asserts (when one of them was given): the victim's view stream holds `bar > 0` samples only for the led hostage and only while it was led (test-build accessor of the last stream sent per viewer: `DevNpcBars( viewer, key, int *withBar, int *total )`), and the other view's stream for the same build holds none for it.

### 3. `client/tf_killcam_client.{h,cpp}`

- `void DrawNpcBars( void );` (new): for each `NpcTrack`, the sample at `PlayTime()` (`NpcSampleAt`), the D2.5 rule, `tf_hostage_hp_client::DrawBarAt( x, y, bar )` at the projected anchor (the replay refdef is the current view, so the engine's `WorldToScreen` projects in the killer's view); the 52 m check and the trace from the replay eye (the killer's recorded eye: `KillerSample` origin + view height) use `tf_name_tags::kMaxRangeU` and the trace helper of `client/tf_overhead_draw.h` (task 48). A log line per replay: `TFKILLCAM client npc-bars key=<k> frames=<n>` (Con_DPrintf, once per track per replay).
- `client/hud_redraw.cpp`: `tf_killcam_client::DrawNpcBars()` right before `tf_killcam_client::DrawBanner()`.

## Tests to define

- `client/tf_killcam_selftest.cpp` (`tf_killcam_selftest`), new:
  - **`TestNpcBarWire`:** an encoded chunk of 3 samples with bar 0, 1 and 100 decodes to the same bars; the chunk length is 7 + 3 x 17; a short chunk (one byte less) is refused; a decoded bar of 150 (hand-made buffer) is read as 0.
  - **`TestNpcBarPerView`:** `NpcBarFor` for every (view x ledTeam x health): Rebels view shows only Rebels-led, SpecialForce view only SpecialForce-led, Everyone shows both; ledTeam None -> 0 in every view; health 0 -> 0; health 255 -> 100. `WatcherView` 1 -> Rebels, 2 -> SpecialForce, 0, 3, -1 -> Everyone.
  - **`TestNpcBarSampleAt`:** `NpcSampleAt` between a sample with bar 80 and one with bar 40 returns 80 until the second sample's time (no interpolation of the bar), origin still interpolated.
- `server/tf_killcam_server.cpp` stage `tf_test_killcam hostages led` / `ledrebel` + `check` (above); the existing `hostages`, `hostages follow`, `die`, `hide` and `check` keep their assertions.
- **Evidence (manual):** cs_office, listen server with a second human client and bots. AC1: a Special Force human escorting a hostage is killed by a Rebel bot while the hostage is hurt by its fire (`tf_test_hostage` damage helper during the window): two screenshots of the replay at two moments with different bar lengths. AC2: a Rebel-led hostage replayed to a Special Force victim: no bar, and the `TFKILLCAM npc-hp ... view=sf ... with-bar=0` line. AC3: a take-over during the replayed seconds (`hostages led` then a Rebel call at 1 s, the forced roll): the bar shows only in the led stretch (two screenshots). AC4: the final kill cam watched by a Rebel human and a Special Force human (two screenshots of the same moment); a pure spectator sees every led hostage's bar. AC5: `TFKILLCAM` build bytes before / after (one byte per hostage sample). A real-build smoke run.

### Existing tests that must change

None (the wire grows by an appended byte; no existing self-test pins `kNpcBytes`, and the `hostages` stage asserts sample counts, not bytes; if the developer finds a pinned size, it changes as a direct consequence of H119 and is listed in the PR).

## Files to create / change (PrimeXT)

- Change: `game_shared/tf_killcam.{h,cpp}`, `server/tf_killcam_server.cpp`, `client/tf_killcam_client.{h,cpp}`, `client/hud_redraw.cpp`, `client/tf_killcam_selftest.cpp`, `TACTICAL_FORCE.md` (the kill cam hostages subsection: "the HP bar in the replay (P15cu.2, H119)").
- `hl`: `evidence.md` and small images in this folder, the gitlink bump.

## Done when

The self-tests and the kill cam stages pass, the evidence shows AC1-AC6, clean x64 real and test builds, a real-build smoke run, the PR merged, `tf-base-N+1` tagged and the gitlink bumped.

## Status

**Ready** once 48 is merged.
