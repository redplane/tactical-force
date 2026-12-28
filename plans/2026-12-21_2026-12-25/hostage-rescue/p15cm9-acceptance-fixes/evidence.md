# P15cm.9 evidence: hostage rescue acceptance fixes (2026-12-28)

Authority: the human, 2026-12-28 ("Fix the issues", "I only care about the final result": no approval gate). Findings: `../p15cm8-hostage-acceptance/evidence.md` sections 3, 4, 7, 9.
Own worktree, fork (`game/primext`, branch `tf/p15cm9-acceptance-fixes`, from `tf-base-413`, rebased on `tf-base-414` before the PR) and engine (`bc1b451`) cloned standalone inside it, own `dist\x64` (copied from a finished agent worktree), `TF_LOADOUT_DIR` a scratch folder per instance, `TF_NO_MOUSE=1`, no focus steal, `TF_EXPECT_KIND=test` except the real-build smoke run. The human's `dist\x64` was never touched. Scripts, configs and filtered logs are in `evidence/` (`extracts/`); clips and tools live in the git-ignored `.tools`. No screenshot is cited: the staged runs are judged from the log lines (the frames of the dark interiors showed nothing the lines do not).

## 1. Summary

| # | Issue | Cause (measured) | Fix | Evidence |
|---|---|---|---|---|
| 1 | cs_militia mesh: 1104 `unreachable (no path)`, no call, 5 clock run-outs | **the generator traced a closed door as a wall**: `tf_dev_navmesh_components` found 3 parts (606 + 317 + 5 nodes); the Special Force spawns in the biggest, the Rebel spawns and 2 of 4 hostages in the 317-node part (it could drop into the other, never back); the route of the waypoint file crosses the `func_door_rotating` of the compound; 8 doors on the map | `tf_navmesh_world::WalkThroughDoor`: a `func_door` / `func_door_rotating` with no use-only flag and no targetname is made non-solid for the repeat of the one generator trace that hit it; `kGeneratorVersion` 5 (saved meshes rebuild); a stuck report within 80 u of such a door is not learned map-wide; a take-off node of a jump or drop gets a plain walk back to its area (a hostage that stood nearest to one had no route at all) | section 2 |
| 2 | cs_militia stall (2 of 2 natural `.pwf` runs froze, 100 % CPU) | **game code, not the engine**: a rotating door pushing with a player or bot in its box; `SV_TestEntityPosition` calls `UTIL_SetSize` on a player, `SET_SIZE` relinks the edict to the END of its area-node list, `UTIL_RecursiveWalkNodes` met it again at the tail for ever | the walker collects a node's entries first and runs the callbacks afterwards; `SV_TestEntityPosition` sets the hull size only when it differs | section 3 |
| 3 | back-away crowding on cs_italy | each hostage chose its walk alone (5 directions at 3 m, no look at the others), repeated every 2 s while the player stood within 5 m | `PickBackSpot` (spots 2 m from every other hostage of the floor and from where another walks, the longest distance from the player first, 3 m or 1.5 m), at most 3 walks per episode, then it stays; one line at the start, one when it settles | section 4 |
| 4 | test driver gaps | `SetMap` skipped `ApplyRoundTimeDefault`; the `lead` stage wanted a node inside the zone | `SetMap` calls it; the `lead` stage uses the P15cm.7d stages (approach node, last stretch off the graph) | section 5 |
| 5 | coward flee 44 u on cs_office | **correct cover choice, not a bug** | none | section 6 |

## 2. Issue 1: the cs_militia navigation mesh

New test-build commands: `tf_dev_navmesh_reach` (the spawns, the hostages, nearest node and strongly connected part of each, the path result from every Special Force spawn to every hostage with the search the bots use, the closest node pairs of two parts, the hull hit between them, the doors, the waypoint-graph route for comparison; `node <n>...` prints a node and its links), `tf_dev_navmesh_solid_doors 1` (a closed door is a wall again: the generator as before, its own cache key; the before / after comparisons use it), `tf_test_navmesh` check `p15cm9-doors`.

Before (`tf_dev_navmesh_solid_doors 1`, `extracts/diag-before2.txt`): `TFNAV components count=3 nodes=934`: #0 size 606 (the Special Force spawns, 10 of 10), #1 size 317 (the Rebel spawns, 2 of the 4 hostages, one link out), #2 size 5; **`sf-spawn to hostage paths found=20 no-path=20`** (10 spawns x the 2 hostages of the 317-node part; the other 2 hostages sat in the first part).
The closest pairs of the two parts sit across the doors (`extracts/diag-before.txt`: hull hits at 3 to 41 % of 76 to 125 u); the waypoint route (`diag-pwf.txt`) is plain walk links at z -160 all the way through the compound door at (206, 162).
After (`extracts/diag-after.txt`): `nodes=1481`, one part of 1444 nodes (the 11 others hold 1 to 5 nodes); **`found=40 no-path=0`**; the live check `tf_test_navmesh p15cm9-doors pass doors-hit=8 walk-through-passed=8 locked-kept-solid=0 solid-restored=8 walk-through-doors-on-map=8` and `passed 9 failed 0` (`navtest-cs_militia-mesh.txt`).

Other mesh maps (`diag-<map>-before|after.txt`, mesh forced with the `.pwf` ignored, `tf_dev_navmesh_solid_doors 1` against 0):

| Map | nodes before | nodes after | biggest part before | after |
|---|---|---|---|---|
| de_dust2 | 957 | 957 | 956 | 956 |
| de_inferno | 1080 | 1078 | 1073 | 1071 |
| cs_italy | 1108 | 1108 | 1108 | 1108 |
| cs_militia | 934 | 1481 | 606 (3 parts) | 1444 (1 part) |

No map got worse (dust2 and italy have no walk-through door; inferno loses 2 take-off nodes). `tf_navmesh_selftest` 233 passed (`TestNavSourcePriority` included; the generator-version pin 4 -> 5 is the one existing assertion changed); waypoints still win (`TFNAV source=waypoints ... pwf=valid cache=not-read` in the `.pwf` natural run below).

What the bots do now, natural 5 v 5, product clock, the host a Rebel killed every 12 s, `evidence/run_rounds.sh`, 7 round ends, 6 rounds counted (a round with at least 10 players):

| cs_militia | Build | Counted rounds | Round ends | Calls | Escorts (`TFBOTH lead`) | `unreachable (no path)` | `unreachable (no progress)` | Hostages rescued | Stalls |
|---|---|---|---|---|---|---|---|---|---|
| mesh, before (`tf_dev_navmesh_solid_doors 1`) | this branch | 6 | clock out 6 | **0** | **0** | **1050** | 230 | 0 | 0 |
| mesh, after | this branch (final) | 6 | clock out 2, Special Force win 2, Rebel win 2 | **16** (15 follow) | **247** | 183 | 14 | **6** (3 by bots) | 0 |
| `.pwf`, before | `tf-base-413` | 1 (round 2 froze) | - | - | - | - | - | - | **stalled** (here and 2 of 2 in P15cm.8) |
| `.pwf`, after | this branch | 6 | clock out 4, Special Force win 2 (7 ends) | 14 | 46 | 34 | 24 | 0 | **0** |

(P15cm.8 measured the mesh before: 1104 no-path lines, no call, 5 clock run-outs. The `no path` lines that remain are learned blocks: two bots failing the same jump link (`TFNAV stuck ... failures=2 blocked`) close it for the map, and the two hostages behind it then have no route for the rest of the match; the `.pwf` run shows the same kind of lines. Rescues stay rare by H52: no bot rescue was reached in any run, and none was expected.)

Mesh finding, not fixed (hostage walking, not bot routes): on the cs_militia mesh three of the four hostages have a link on their way home that a hostage may not take (`tf_dev_navmesh_reach`: `shut-for-hostage` lines: a jump of 122 u between the centres of two big areas, two crouch-jump links; `HostageMayTake` measures node to node, the actual hop is a few units). `tf_test_hostage lead` therefore takes the first hostage that has a hostage-walkable route (`LeadCandidate`); on the mesh it ends at the closed door of the compound (a hostage cannot open a door, the stage's leader is moved from node to node and does not touch it). See section 8.

## 3. Issue 2: the stall

Reproduced in the first natural `.pwf` run (`extracts/stall-engine-log-before.txt`: the log stops 2 minutes into round 2, one process at 100 % CPU). `evidence/stacksample.py` (suspend the busiest thread, walk its stack with dbghelp and the pdb files, 20 samples, `extracts/stall-stack-before.txt`): every sample has the same frames, outermost first: `SV_Physics` (`sv_phys.c`) -> `DispatchPhysicsEntity` -> `SV_Physics_Pusher` (`physic.cpp:2795`, a rotating door) -> `CPhysicsPushedEntities::PerformRotatePush` (`:2550`, `:1045`) -> `GenerateBlockingEntityList` (`:939`) -> `UTIL_AreaNode` / `UTIL_RecursiveWalkNodes` (`util.cpp:2785`, `:2771` x 3, `:2747`) -> `AddPushedEntityToBlockingList` -> `SV_TestEntityPosition` (`physic.cpp:907`, `:1241`) -> engine `SV_Move` / `PM_RecursiveHullCheck`. The leaf varies, the loop does not end: a list that never comes back to its head. `SV_TestEntityPosition` calls `UTIL_SetSize` on a player; `SET_SIZE` relinks the edict and the engine puts it at the end of its area-node list (`engine/server/sv_game.c` `pfnSetSize` -> `SV_SetMinMaxSize( ..., true )` -> `SV_LinkEdict`); the walker had taken `next` before the callback, met the same player at the tail, relinked it again. A guard (cut at 8192 entries, one `TFPHYS area list walk cut` line) confirmed it in a second run: the pushed box was that of door `*1` (170 157 -161 to 237 175 -50), the last entity a `player`.

Fix in game code (the engine is not touched): `UTIL_RecursiveWalkNodes` gathers the entries of a node first, then runs the callbacks (an edict freed meanwhile is skipped); `SV_TestEntityPosition` calls `UTIL_SetSize` only when the player's size is not that of the hull. After the snapshot fix: **two natural `.pwf` runs and three natural mesh runs of 7 round ends each (10 bots, about 25 minutes of play each) finished with no stall** (`nat-after-pwf.txt`, `partial-nat-pwf-c-before-doorstuck-rule.txt`, `nat-after-mesh.txt`, `partial-nat-mesh-c-before-doorstuck-rule.txt`, `partial-nat-mesh-before-anchor-link.txt`); the `TFPHYS` cut never fired again. Making doors walkable on the mesh makes bots open doors more, so this fix is part of the same task.

## 4. Issue 3: back-away on cs_italy

Before (P15cm.8 `log-session-default-cs_italy-C.txt`): 9 `TFHOSTAGE backaway` lines in about 30 s from 4 hostages in the yard, the same hostages again and again every 2 s; `mem-backaway` FAIL (moved 2.5 m, 2.2 m from him).
After (`extracts/backaway-cs_italy-after.txt`, `st_backaway.cfg`): `mem-call` 4 of 4 refuse; the four first walks are one line each, the spots are on four different sides (`dir=3 / 2 / 0 short / 4`); then `backaway-settled ... tries=3: it stays where it is`. New stage `tf_test_hostage mem-crowd` (every refusing hostage put in a ring 1.2 to 1.5 m around the first, the refused player 2 m from it, 45 s): **`ok 4 hostages refuse him: 3 walked, 9 walks in all (at most 3 each), 3 gave up, 0 walking now, closest pair 2.3 m apart (was 1.3 m)`**; on cs_office (`backaway-cs_office-after.txt`) `mem-backaway: ok moved 4.4 m, now 6.3 m from him` and `mem-crowd: ok ... closest pair 1.6 m (was 1.3 m)`. Not fixed: `mem-backaway` (one hostage, 3.5 s, 3 m wanted) still FAILs on cs_italy (moved 1.6 m, now 3.1 m from him): the rooms of the hostages there have no free 3 m behind them; the P15cm.8 failure of the same stage had the same shape.
H30 to H32 are unchanged: `TestBackAwaySpread` pins the constants (`kRefuseChance` 0.5, 5 m, 3 m, 2 s).

## 5. Issue 4: the test driver

`tf_dev_createserver map <name>` (`extracts/createserver-map-action.txt`, the P15cm.8 script `st_create.cfg`): Default on `cs_office` **roundtime=5:00** (was 2:30), `de_dust2` 2:30, Ghost on `cs_italy` 5:00, Default `cs_italy` 5:00, a typed 3:00 kept.
`tf_test_hostage lead` (`lead-cs_italy.txt`, `lead-cs_office.txt`, `lead-cs_militia-mesh.txt`): `cs_italy` (a zone with no node inside: **stage 2, the approach node, then off the graph to the spot on the far side of the zone**): `ok rescued=1 after 48.2 s ... lead-round: ok winner=sf why=hostages-rescued hostages=4 rescued=4`; `cs_office` (stage 0) `ok rescued=1 after 47.7 s`, `lead-round ok`; the `cs_militia` mesh (zone with no node inside, stage 2): the leader walks the 50 waypoints and the last stretch, the hostage follows through the compound and stops at a closed door (section 2).

## 6. Issue 5: the coward flee on cs_office

`extracts/coward-cs_office.txt` (4 tries, a new round each): every time `TFHOSTAGE flee ... candidates=20` / `cover ent=<e> node=92 goal=(1721 740 -160) path=0 candidates=20 evaluated=8` and the stage `ok ... moved=44 u hidden=1`. `path=0`: the hostage already stands at node 92, the nearest node by route, and node 92 is out of sight of the fight (a line from the fight's eye to the node floor + 36 u is blocked by the pillar), while the hostage's own position is in sight (the stage puts the fight 8 m away on a clear line to it). H22 picks the shortest route among the hidden nodes within 15 m, so a step behind the pillar is the rule working, not a defect. Not changed.

## 7. Self-tests (test build, rebased on `tf-base-415`, `extracts/selftests.txt`, `selftests-summary.txt`)

All 60 `tf_*_selftest` commands: **59 with 0 failed**. The one failure is `tf_bot_chat_selftest` 158 passed / 1 failed, "plan lines: every plans group has at least 3 lines" (the bot chat plan lines of P15co.6, `tf-base-415`; this change touches no chat code and the suite passed before the rebase onto 415; not investigated further). `tf_hud_texture_selftest` 19 / 0 (P15cm.10, `tf-base-414`), `tf_player_anim_selftest` 191 / 0. `tf_hostage_selftest` **332 passed** (319 before: +13, `TestBackAwaySpread`), `tf_navmesh_selftest` 233 (the generator-version pin 4 -> 5 is the one existing assertion changed), `tf_bot_selftest` 1945, `tf_nav_selftest` 350, `tf_bomb_selftest` 341, `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_killmark_selftest` 84, `tf_create_server_selftest` 156. Live: `tf_test_navmesh` `passed 9 failed 0` on the cs_militia mesh (new check `p15cm9-doors`).

## 8. Not done, found, for the human

- Hostages on the cs_militia mesh: three of the four have a link on their way home that `HostageMayTake` refuses (measured node to node), and a hostage cannot open a door, so a mesh escort on that map ends at the first closed door unless the leader opens it right before it. The bots call and lead (the P15cm.9 numbers above); a rescue win stays rare (H52). A separate task could measure jump links from their real take-off and landing points, and let a hostage wait at a door for its leader to open it.
- `tf_test_hostage mem-backaway` on cs_italy (one hostage, a 3 m walk) keeps failing for want of room.
- The natural runs use the test build; the real build was smoke-run (section 9).

## 9. Real build

`scriptsuild-game.bat x64` (kind `game`, `BUILD_KIND.txt` game), then `scripts\smoke-map.bat cs_militia 90`: `smoke-map: build kind=game`, `logcheck: engine log OK (0 warnings)` (`extracts/smoke-real-cs_militia.txt`); a real listen server on `cs_militia` with 8 bots (`st_real.cfg`, about 80 s, the physics change is in the real build too): `logcheck --quiet` OK, a clean `Stopped with reason "command"`, no `Host_Error` / `Sys_Error` (`extracts/real-listen-cs_militia.txt`).
