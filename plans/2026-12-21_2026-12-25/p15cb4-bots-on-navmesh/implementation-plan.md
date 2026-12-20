# P15cb.4 bots play on the navigation mesh: implementation plan (developer, 2026-12-20)

Status: **PLAN ONLY, waiting for the human's approval. No code written.** Design: `architecture-design.md` (READY after P15cb.2, which is merged: fork `tf-base-300`, hl PR #348) and `../architecture.md`. Written after reading the code at `tf-base-300`.

## 1. Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15cb4-bots-on-navmesh` from the latest tag (`tf-base-300` today; recheck before branching and before the PR); PR into `master`, merge, tag the next number (`tf-base-301`).
- `hl`: `features/p15cb4-bots-on-navmesh` from `main` (done: it already holds the P15cb.2 merge); one PR with the gitlink bump, this folder and `evidence/`. Not stacked.
- P15cb.6 (crouch-jump links, own folder) also edits `server/bot/tf_bot.cpp`; to avoid a conflict it is best done after this task (it then branches from this task's tag).
- Same worktree, own dist and toolchain as P15cb.1 / .2 (builds through the temporary `subst` drive for the PhysX long path), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`; only my own game processes are stopped, by PID.

## 2. Findings from the code (what the design needs, verified at `tf-base-300`)

1. `tf_bot_nav` caches the strongly connected components lazily (`g_compValid`). `Build()` when the graph is not loaded stores an **empty** vector and marks it valid, so a bot that asks `Component()` while a mesh is building is blocked for the rest of the map. It must be reset on a new graph (D1).
2. `CTfBot::RunAlive` already leaves `Roam::Hold` for `NeedGoal` the frame `tf_bot_nav::Available()` turns true (`tf_bot.cpp:199`), so the only missing pieces are the per-map caches and the team plan (`tf_bot_team` logs `no-waypoints` once per round and sets nothing else; `rebelDecided` stays false, so a later call decides: to verify in code, see 4.3).
3. P15cb.2 already raises `tf_nav_world::Generation()` for waypoints, cache, build end, `tf_nav_reload` and `tf_dev_navmesh_rebuild`.
4. Member names for the reset: `m_follower` (`PathFollower::Clear`), `m_blacklist` (`EdgeBlacklist::Clear`), `m_goalNode`, `m_campNode`, `m_state`.

## 3. Changes

### Fork, changed (no new production file; the pure enum goes into an existing header)
| File | Change |
|---|---|
| `server/bot/tf_bot_manager.{h,cpp}` | `OnNavChanged()`: called from the per-frame update before the bots think when `tf_nav_world::Generation()` differs from the last seen value (`LevelStart` records the value after `tf_nav_world::LevelInit`, so map start behaves as today): `tf_bot_nav::LevelInit()` (resets components, logs `TFBOT nav=ready` or `building` or `none`), `tf_bot_map::LevelInit()` (sites, VIP zones), `tf_bot_cover::Reset()`, `tf_bot_team::OnNavReady()`, then `CTfBot::OnNavChanged()` for every live controller. The test-build `tf_nav_reload` needs nothing (it raises `Generation()`). |
| `server/bot/tf_bot.{h,cpp}` | `CTfBot::OnNavChanged()`: `m_follower.Clear()`, `m_blacklist.Clear()`, `m_goalNode = -1`, `m_campNode = -1`, the roam-avoid node reset, and `m_state = Roam::NeedGoal` when the bot is alive, in the Normal task and was in `Hold` or following the old graph; a bot in the middle of a fight / task keeps it (it re-plans at its next path request). |
| `server/bot/tf_bot_team.{h,cpp}` | `OnNavReady()`: re-opens a round's undecided plan (`rebelDecided` / `sfDecided` / the skipped log flag stay false when no decision was made; no change to a plan already made), keeps the experience history. Verified in code first; if the existing flags already re-decide on the next tick, this reduces to resetting the one-per-round "skipped" log latch. |
| `server/bot/tf_bot_nav.{h,cpp}` | `LevelInit` logs one line per graph generation: `TFBOT nav=ready map= source=<waypoints|mesh-cache|mesh-generate> nodes= sites= vipzones=` when the graph is loaded, `TFBOT nav=building map= (bots hold until the mesh is ready)` while `tf_nav_world::Building()`, else `TFBOT nav=none` (only `tf_dev_navmesh 0` or a failed build). `Build()` never stores an empty vector as valid (it stays invalid while the graph is not loaded). |
| `server/bot/tf_bot_map.cpp` | the `TFBOT sites` log name `Pwf` -> `graph` (the enum stays). |
| `game_shared/bot/tf_bot_steer.{h,cpp}` (or `tf_bot_types.h`) | pure `tf_bot::NavStatus { Ready, Building, None }`, `NavStatusFor( bool graphLoaded, bool building )`, `NavStatusName`. |
| `client/tf_bot_selftest.cpp` | `TestBotNavStatus`. |
| `TACTICAL_FORCE.md` | "Bots on the navigation mesh" paragraph: wake-up, log lines, R1 end to end. |

### Fork, new (test build only)
`server/bot/tf_bot_navmesh_test.cpp`: command `tf_test_bot_navmesh` (`TFTEST botnavmesh ... passed N failed M`), registered next to the other bot tests (`TF_Bot_Register...` pattern in `tf_bot_manager.cpp`).

### hl
This folder (`implementation-plan.md`, `evidence/`) and the gitlink. Not touched: FGD, weapon data, import script, wiring blocks (the R1 line stays the architect's proposal). Database none; environment variables none; `tf_version.h` untouched. Bots stay multiplayer only.

## 4. Test cases

### Pure (`client/tf_bot_selftest.cpp`, test build)
`TestBotNavStatus`: loaded and building -> Ready; loaded not building -> Ready; not loaded and building -> Building; neither -> None; `NavStatusName` for the three values and `""` out of range.

### Server (`tf_test_bot_navmesh`, test build, with bots in a listen server)
1. **wake-up:** with bots added and `tf_dev_navmesh_ignore_pwf 1`, a rebuild (`tf_dev_navmesh_rebuild`) raises `Generation()`; every live bot that was in `Roam::Hold` before is out of Hold within 1.0 s (a goal or a task).
2. **caches:** after the change `tf_bot_nav::Available()` is true, `SiteCount()` equals the number of bomb targets on a de_ map, `VipZoneCount()` > 0 on an as_ map, and `tf_bot_nav::Component()` is valid for a goal node (the empty-vector bug of finding 1 would fail this).
3. **R1 end to end:** `tf_dev_navmesh_ignore_pwf 0` + `tf_nav_reload` on a map with a `.pwf` and a cache: `Source() == Waypoints`, the graph node count equals the `.pwf` header's, and every bot's next path uses nodes of that graph.
4. **building state:** with `tf_dev_navmesh_load_ms 0` and a rebuild, `Building()` is true for a few frames, bots log `nav=building` once, hold, and log `nav=ready` once when it ends.

Existing tests touched: none.

## 5. Evidence plan (test build unless said; MP `+maxplayers 8`; screenshots small JPG, checked by eye)

| # | Run | Shows |
|---|---|---|
| E1 | `fy_dust_c11` (no `.pwf`), default mode (Elimination), `tf_bot_quota 6` | `TFNAV source=...`, `TFBOT nav=ready source=mesh...`; bots leave spawn and meet the enemy (kills in the log, `tf_test_botroam` summary: stuck, picks); screenshots of bots mid-map with `tf_dev_navmesh_show 1` |
| E2 | `fy_dust_c11`, `tf_mode tdm` | roam picks spread across the map (`TFBOTROAMTEST` summary) |
| E3 | `de_dust2_cz`, `.pwf` ignored (`tf_dev_navmesh_ignore_pwf 1`; the file in the dist is never renamed, it is a read-only copy of the human's file), `tf_bot_quota 8` | `TFBOT sites ... source=graph` with both sites, a Rebel bot carries the C4 and plants, Special Force defend and defuse; build time; bots held until `nav=ready` |
| E4 | `de_dust2_cz`, `.pwf` honoured, the cache still on disk (**R1**) | `TFNAV source=waypoints pwf=valid cache=not-read`, `TFNAV load ... nodes=477`, `TFBOT nav=ready source=waypoints nodes=477`, `tf_test_bot_navmesh` R1 check, `.tfnav` timestamp unchanged |
| E5 | `as_oilrig` with `tf_dev_navmesh_ignore_pwf 1` (the CZ `as_oilrig.bsp` is in the dist) | the VIP bot reaches the escape zone or the Rebels kill him (`TFVIP` lines), Rebels guard the zones |
| E6 | `de_dust2_cz`, `.pwf` ignored, no cache, `tf_dev_navmesh_load_ms 0` (a build that finishes after the level start) | bots in Hold until `nav=ready`, then they move within 1 s; the round's plan opens after `nav=ready` |
| E7 | SP `fy_dust_c11`: `tf_bot_add` refused (P15o Q-B1), SP NPC path as in P15cb.2 | parity statement: bots MP only (recorded exception), NPCs use the same mesh |
| E8 | real build: `smoke-map.bat` on `fy_dust_c11` and `de_dust2_cz` with bots (a real MP listen server with 3 bots on `fy_dust_c11`, 75 s) | quiet `engine.log` clean, no `Host_Error` |

Maps: `fy_dust_c11`, `de_dust2_cz` (+ `.pwf`) are read-only copies from the human's dist as in P15cb.2; `as_oilrig` is in the repo content. If one is missing in the agent dist I report the run as skipped, I do not substitute silently.

## 6. Decisions and questions for the human

None blocking. For awareness:
- E3 / E5 use `tf_dev_navmesh_ignore_pwf 1` instead of renaming files (the human's `.pwf` copies stay as they are); the design allowed a rename in the agent's own dist, this is equivalent and safer.
- The wake-up resets a bot's goal but not a bot in a fight; a round's already-made plan is never changed (only an undecided one opens).
- Crouch-jump links are a separate task (P15cb.6); they change where bots can go on `fy_dust_c11` but not this task's logic.

## 7. Implemented (2026-12-20)

- Fork PR redplane/PrimeXT#301, tag `tf-base-301` (see the PR), branched from `tf-base-300`.
- Done as planned: the wake-up (`tf_bot_manager::OnNavChanged` on a `Generation()` change, `CTfBot::OnNavChanged`, `tf_bot_team::OnNavReady`, `tf_bot_nav::LevelInit` log lines, the parts cache never stored empty), the pure `NavStatus` + `TestBotNavStatus`, `tf_test_bot_navmesh` (hold -> wake-up within 1.0 s, caches, building state, R1 end to end). Added for the evidence: `tf_test_bot_trace`, `tf_test_bot_cam`.
- **Beyond the plan (flagged), found by evidence E5:** on `as_oilrig` the VIP and several bots stood at the rim of drops for the whole round (`TFBOT stuck ... link 367 -> 365` repeated; `e5-...-before-take-off-nodes-bots-stuck.log`). A jump or drop link joins two area nodes, but it is only valid at the sample pair it was found at; the straight walk between two area centres (areas are up to 384 u wide) ends at a wall or the rim. Fix: a `Connection` now carries `outPos` / `inPos` (`hasPos`), the cache file is version 2 (record 38 bytes) and the generator version 2 (every cache regenerates once), and `Compile` adds a **take-off node** at `outPos` for every jump and for every drop the reach probe calls not a straight walk (`anchors` / `anchorsSkipped` in the report; added only while the node budget allows). Node counts: `fy_dust_c11` 637 -> 1 012, `de_dust2_cz` 659 -> 956, `as_oilrig` 710 -> 949 (limit 1 024; `coarsened` stays 0 because the compiler reserves room). After it the VIP crosses the map and the Rebels kill him (`vip-assassinated` rounds 2 and 3, `e5-...-with-take-off-nodes.log`); before it no round ended by anything but time-up.
- **Existing tests touched** (beyond the human's list, forced by the file format version): the P15cb.1 `TestNavMeshFileRejects` row "file version 2" is now "file version 3" (plus a new "version 1" row); `kConnBytes` 13 -> 38 flows through the size checks.
- Tests: `tf_navmesh_selftest` 158 passed / 0 failed (13 new: take-off nodes, crossing points, file round trip of the new fields), `tf_bot_selftest` 1 022 / 0, `tf_nav_selftest` 145 / 0, `tf_test_bot_navmesh`: `fy_dust_c11` tdm 5 / 0, `de_dust2_cz` (waypoints ignored, bots from the start) 5 / 0, `as_oilrig` 6 / 0, and after the take-off nodes `de_dust2_cz` tdm with 6 bots 6 / 0 (6 bots in Hold woken, building state seen, R1 end to end `source=waypoints nodes=477`). The `hold-without-graph` stage reports a skip when no bot happened to be in the roam state (Elimination bots are in hunt tasks); in a roaming mode (tdm) it passes with 1 to 6 bots in Hold.
- Evidence (`evidence/`): E1 `fy_dust_c11` Elimination, 6 bots, first load (`kpm` 9.6, no stuck), two screenshots of bots mid-map (checked by eye: a bot mid-jump and a bot crouched, drop links in magenta); E2 tdm run with the wake-up test; E3 `de_dust2_cz` with the waypoint file ignored and the mesh finishing after the level start: bots held (`nav=building`), `nav=ready`, `TFBOT sites ... (graph)` with both sites, `split skipped no-waypoints` then the round's split after `nav=ready`, **a bot planted the C4** (`TFBOMB planted player=5 site=19`); E4/R1 in the test log (`r1-end-to-end pass ... nodes=477`, and the P15cb.2 R1 evidence: `.tfnav` timestamp unchanged); E5 as above; E6 = E3 (mesh after the level start); E7 SP `tf_bot_add` refused (`why=singleplayer`); E8 real build: `smoke-map` on `fy_dust_c11` (the 120 KB cache written) and `de_dust2_cz` (waypoints win, no `.tfnav`), quiet logs clean, a 75 s real-build listen server with 6 bots on `de_dust2_cz` without `Host_Error`.
- Not shown / honest limits: the `as_oilrig` VIP did not reach the escape zone in the observed rounds (Rebels killed him first); the VIP "escaped" only on the waypoint map. One environment crash happened once in the NVIDIA driver while the RDP window was resized (not the game code); the run was repeated.
