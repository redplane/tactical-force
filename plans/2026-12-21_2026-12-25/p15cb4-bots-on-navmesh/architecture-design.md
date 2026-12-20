# P15cb.4: bots play on the navigation mesh (mission maps keep the mission, other maps hunt): architecture design

## Task

- **Folder:** `plans/2026-12-21_2026-12-25/p15cb4-bots-on-navmesh/`. Feature P15cb (proposed F15cb.4). Sprint design: `../architecture.md`.
- **Depends on:** **P15cb.2**. Not on P15cb.3 (camp picks fall back without spots; see D5).
- **Branches:** fork `tf/p15cb4-bots-on-navmesh` from the latest tag after P15cb.2; hl `features/p15cb4-bots-on-navmesh`.
- **Status:** **READY after P15cb.2.** No existing test changes.

## Goal

Bots on a map with no waypoint file route on the generated mesh as soon as it is ready, play the mission on mission maps (de_, as_) and hunt enemies
on the other maps (fy_, aim_, cs_, deathmatch modes), and a map with a waypoint file keeps using its waypoints (R1).

## Database changes

None.

## API changes

None. Logs only (both builds): `TFBOT nav=building map=<m> (bots hold until the mesh is ready)` replaces `TFBOT nav=none` while a build runs;
`TFBOT nav=ready map=<m> source=<waypoints|mesh-cache|mesh-generate> nodes=<n> sites=<k> vipzones=<z>` once per graph generation.
`TFBOT nav=none` stays for "no graph and no build" (only with `tf_dev_navmesh 0` or a failed build).

## Environment variables

None.

## Findings that shape the design

1. `CTfBot::RunAlive` already moves a bot from `Roam::Hold` to `Roam::NeedGoal` when `tf_bot_nav::Available()` turns true (`tf_bot.cpp:199`).
2. Per-map caches built at level start from the graph: `tf_bot_nav` components (`g_compValid`), `tf_bot_map` sites and VIP zones (`LevelInit` resets
   `g_vipDone`, re-runnable), `tf_bot_cover::Reset`. Built while the graph was empty, they stay empty unless re-run.
3. `tf_bot_team` decides the round's split once per round (`rebelDecided`); on a map whose mesh finishes mid-round it has logged `no-waypoints` and
   will not decide again until the next round.
4. Mode behaviour exists (`../architecture.md` finding 7): BombDefuse and VipAssassination run the mission roles; Elimination (fy_ / aim_ / cs_)
   hunts known enemies; TDM / FFA / Classic roam with spread (P15bc.2).

## Decisions

| # | Decision |
|---|---|
| D1 | **Wake-up on a new graph.** `tf_bot_manager::Frame` compares `tf_nav_world::Generation()` with the value it saw last; on a change it calls `OnNavChanged()`: `tf_bot_nav::LevelInit()` (components; logs `nav=ready`), `tf_bot_map::LevelInit()` (sites, VIP zones), `tf_bot_cover::Reset()`, `tf_bot_team::OnNavReady()` (new: re-opens this round's undecided split / site plan, keeps the experience and the history), and every live controller's `CTfBot::OnNavChanged()` (new: clears the follower, the goal node, the blacklist, the claimed camp node and the roam-avoid node, and sets `Roam::NeedGoal` when the current task is Normal). The check runs before the bots think in that frame. At map start the generation set during `LevelInit` (waypoints, cache, or a 2 s build) is seen by `LevelStart`, so nothing changes for those maps. |
| D2 | **Waypoints always win** (R1) is enforced by `tf_nav_world` (P15cb.1 / .2); the bot code never looks at files. A self-test and evidence prove the end-to-end result (below). |
| D3 | **Mission maps:** no new mission code. Sites come from goal nodes (the mesh marks areas inside bomb targets `kNodeGoal`, so `ClassifySites` takes its `SiteSource::Pwf` branch: rename the enum value's log name to `graph` in the `TFBOT sites` line only, the enum stays); VIP zones from goal nodes inside `func_vip_safetyzone`; the C4 fetch, plant, guard, defuse and VIP escort / kill behave as on a waypointed map. |
| D4 | **Kill-enemies maps:** no new code. fy_ / aim_ / cs_ (Elimination) hunt; TDM / FFA / Classic roam (P15bc.2); an unknown prefix resolves to Classic (roam). |
| D5 | **Camp and sniper picks** read `kNodeCamp` / `kNodeSniper` (P15cb.3) or fall back to the existing "nodes 256 to 1 024 u with a clear line"; no change here. |
| D6 | **While building:** `RunHold` as today (turn, fight what is seen, straight walks to a seen enemy); the log line says `building`. |
| D7 | **Bots stay multiplayer only** (P15o Q-B1); SP NPCs get the mesh from P15cb.2 (Q2, decided by the human on 2026-12-20). |

## Contract

```cpp
// server/bot/tf_bot_manager.h (addition)
namespace tf_bot_manager { void OnNavChanged( void ); }          // D1; also called by tf_nav_reload in the test build
// server/bot/tf_bot.h (addition)
class CTfBot { public: void OnNavChanged( void ); /* D1 */ };
// server/bot/tf_bot_team.h (addition)
namespace tf_bot_team { void OnNavReady( void ); }               // D1: re-open this round's undecided plan
// server/bot/tf_bot_nav.h: LevelInit's log line per D6 / API section (signature unchanged)
// game_shared/bot/tf_bot_types.h or tf_bot_nav.h (pure, new):
namespace tf_bot { enum class NavStatus : unsigned char { Ready, Building, None };
                   NavStatus NavStatusFor( bool graphLoaded, bool building );   // Ready when loaded; else Building / None
                   const char *NavStatusName( NavStatus s ); }                    // "ready", "building", "none"
```

## Tests to define

Pure (`client/tf_bot_selftest.cpp`, test build):

| Function | Cases |
|---|---|
| `TestBotNavStatus` | loaded -> Ready (building or not); not loaded + building -> Building; neither -> None; names; out of range -> "". |

Server, test build (`server/bot/tf_bot_navmesh_test.cpp`, command `tf_test_bot_navmesh`, `TFTEST botnavmesh ... passed N failed M`):

| Check | How |
|---|---|
| wake-up | with bots added and `tf_dev_navmesh_ignore_pwf 1`, `tf_dev_navmesh_rebuild`: every live bot in `Roam::Hold` before the rebuild is out of Hold (a goal or a task) within 1.0 s after `Generation()` changes |
| caches | after the change, `tf_bot_nav::Available()`, `SiteCount()` equals the number of bomb targets on a de_ map, `VipZoneCount()` > 0 on an as_ map |
| **R1 end to end** | `tf_dev_navmesh_ignore_pwf 0` + `tf_nav_reload` on a map with both a `.pwf` and a cache: `tf_nav_world::Source() == Waypoints`, the graph node count equals the `.pwf` header's node count, and every bot's next path uses nodes of that graph (`TestNavSourcePriority` covers the decision; this check covers the wiring) |

Existing tests that must change: **none**. (The `TFBOT nav=none` text is read by no test; the P15o evidence logs are history.)

## Files to create / change

Fork: change `server/bot/tf_bot_manager.{h,cpp}` (D1), `server/bot/tf_bot.{h,cpp}` (`OnNavChanged`), `server/bot/tf_bot_team.{h,cpp}`
(`OnNavReady`), `server/bot/tf_bot_nav.{h,cpp}` (status line), `server/bot/tf_bot_map.cpp` (log name `graph`). `server/nav/tf_nav_world.cpp`
needs no change here: `tf_nav_reload` and `tf_dev_navmesh_rebuild` raise `Generation()`, which D1's per-frame check picks up. Create
`server/bot/tf_bot_navmesh_test.cpp`; change `game_shared/bot/` (the pure `NavStatus`), `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`.
hl: this folder.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, the agent's own dist, `run.bat`, MP `+maxplayers 8`)

| # | Run | Shows |
|---|---|---|
| E1 | `fy_dust_c11` (no `.pwf`), default mode (Elimination), `tf_bot_quota 6` | `TFNAV source=mesh-generate` or `mesh-cache`, `TFBOT nav=ready source=mesh...`; bots leave spawn and meet the enemy (kill feed lines in the log, `TFBOT task ... HuntEnemy`); screenshots: bots in the middle of the map with `tf_dev_navmesh_show 1` |
| E2 | `fy_dust_c11`, `tf_mode tdm` | roam picks across the map (`TFBOT roam ... pass=`) |
| E3 | `de_dust2_cz`, `.pwf` **renamed away in the agent's dist**, `tf_bot_quota 8` | `TFNAV source=mesh-...`, `TFBOT sites ... source=graph` with both sites, a Rebel bot carries the C4 to a site and plants (`TFBOMB planted`), Special Force defend / defuse; the build time and that bots held until `nav=ready` |
| E4 | `de_dust2_cz`, `.pwf` restored, the cache still on disk (**R1**) | `TFNAV source=waypoints pwf=valid cache=not-read`, `TFNAV load ... nodes=477`, `TFBOT nav=ready source=waypoints nodes=477`; `tf_test_bot_navmesh` R1 check passes; the `.tfnav` timestamp unchanged |
| E5 | `as_oilrig` with `tf_dev_navmesh_ignore_pwf 1` | the VIP bot reaches the escape zone or the Rebels kill him (`TFVIP` lines), Rebel guards at zones |
| E6 | a mesh that finishes mid-round (`de_dust2_cz`, `.pwf` away, no cache) | bots in Hold until `nav=ready`, then they move within 1 s; the round's plan opens (`tf_bot_team` decision line after `nav=ready`) |
| E7 | SP refusal unchanged | SP `fy_dust_c11`: `tf_bot_add` refused (P15o Q-B1) |
| E8 | real build | `smoke-map.bat` on `fy_dust_c11` and `de_dust2_cz` with bots: quiet `engine.log` clean |

## Done when

Both builds compile clean; `tf_bot_selftest`, `tf_navmesh_selftest`, `tf_test_navmesh`, `tf_test_bot_navmesh` pass; E1 to E8 recorded with
screenshots; PRs merged, tagged, gitlink bumped.
