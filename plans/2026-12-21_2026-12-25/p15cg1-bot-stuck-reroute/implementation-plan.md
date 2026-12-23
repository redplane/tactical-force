# P15cg.1: A bot stuck for a long time finds another route: implementation plan

Approved in advance by the main session (the human approved the requirement). Design: `architecture-design.md` (same folder). One decision added by the main
session inside Q3: the map-wide block of the short rule (`tf_nav_world::ReportStuck`) also needs failures from **two different bots** (never the same bot
twice), so it matches the new no-progress rule.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cg1-bot-stuck-reroute` from `tf-base-340`, PR into `master`, merge, tag the next free `tf-base-N` (341 unless taken).
- hl: `features/p15cg1-bot-stuck-reroute` from `origin/main`, bumps the `game/primext` gitlink, carries this plan and the evidence.

## Changes (fork)
- New pure: `game_shared/bot/tf_bot_reroute.{h,cpp}` (watch, failed stretch, ladder), `game_shared/nav/tf_nav_noprogress.{h,cpp}` (ledger of distinct reporters).
- `game_shared/nav/tf_nav_follow.{h,cpp}`: `Resume`, `RemainingLength`, `CurrentLink`. `tf_nav_search.{h,cpp}`: `EdgeBlacklist( capacity )` (1..16, default 4), `Remove`.
  `tf_nav_takeoff.{h,cpp}`: `LedgeHeights`, `TakeoffAtLedge`, reach constants.
- `server/nav/tf_nav_world.{h,cpp}`: `FindPath( ignoreLearned )`, `ReportNoProgress` (ledger + `TFNAV no-progress` line in both builds, blocks at 2 bots),
  `ReportStuck( ..., reporter )` (bots count distinct reporters; NPCs unchanged), `TakeoffReady( findLedgeTop, runSpeed )`, ledgers cleared in `LevelShutdown`.
- `server/bot/tf_bot_reroute_run.cpp` (new): the watch feed, `OnNoProgress`, the ladder steps, the other-target table (Site, VipZone, Roam, Escape, Flee).
- `server/bot/tf_bot.{h,cpp}`: `PlanToResult`, the 16-entry blacklist, `StepWalk` hook + 5 s wait, `HandleStuck` stage 1 `Resume` (stage 2 is reachable now),
  the bot's takeoff uses the ledge top and its own speed, the P15bc.2 64 u / 15 s roam rule is no longer called (folded in).
- `server/bot/tf_bot_mission_run.cpp`, `tf_bot_map.{h,cpp}`, `tf_bot_ghost_run.cpp`: site veto, VIP zone veto, walk kinds, round clears.
- Test build only: `server/bot/tf_bot_reroute_test.cpp` (`tf_dev_bot_hold_move`, `tf_test_botreroute hold|ledger|jump|stats`), registered in `tf_bot_manager.cpp`.
- `TACTICAL_FORCE.md`: the rule, the ladder, the map learning, the takeoff rule.
- Not touched: `.pwf` / `.tfnav` writing (never), `tf_nav_source::Choose`, `TestNavSourcePriority`, `tf_version.h`, the engine.

## Tests
- `tf_nav_selftest` (new rows): `TestFollowerRemaining`, `TestFollowerResume`, `TestBlacklistCapacity`, `TestNoProgressLedger`, `TestTakeoffLedge`.
- `tf_bot_selftest` (new rows): `TestNoProgressWatch`, `TestFailedStretch`, `TestLadder`, `TestWalkKindNames`.
- In game: `tf_test_botreroute hold` (8 s counted, links avoided, a ladder step), `ledger` (one bot twice not blocked, two bots blocked; same for the stuck rule),
  `jump` (de_dust2_cz node 221 -> 397 lands), `stats` (frame gap with bots held).
- Existing tests touched: none.

## Database / environment
None.

## Evidence
de_dust2_cz Default and Ghost matches (counts of stuck / no-progress / reroute lines, Rebel site A bots leaving the T exit), forced reroute and
other-target cases, a mesh map, frame time, real-build smoke run.

## Results (test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `scripts\run.bat`, 1600x900; evidence in `evidence/`: cfgs `cg1_*.cfg`, filtered logs `run-*.log`, `cg1_analyze.py`)
- Self-tests (`run-jump-final.log`): `tf_nav_selftest` 184 / 0, `tf_bot_selftest` 1300 / 0, `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority` included). Existing tests unchanged.
- **Jump fix** (`tf_test_botreroute jump 2 221 397`, de_dust2_cz): before (first build of the run, `run-jump-ticks.log` / earlier lines): the bot cleared the lip but hopped 4 to 13 times on it over the mid-air node 396 (its floor is 64 u below the lip; once 8 s of no progress). Two fixes: the takeoff finds the real ledge top and uses the bot's speed (first takeoff at gap 49 u, speed 118, lands on the lip), and a node far below the feet that the bot stands over counts as reached (`FollowParams::reachBelow`, bots only). After: 4 of 4 runs arrive at node 397 in 1.2 s with 2 to 3 takeoffs (`run-jump-final.log`).
- **Short rule second stage** (`run-match3.log`): `TFBOT stuck ... re-planning` lines now occur (before: 58 jump-and-strafe lines and no re-planning line in any bot log); two different bots on 467->469 closed it (`TFNAV stuck ... failures=2 blocked`).
- **de_dust2_cz Default** (`run-match1.log`, `run-match3.log`, 8 bots, 4 to 5 rounds, `tf_bot_debug 1`): 0 Host_Error; bombs planted; Rebel escort bots cross the T exit at node 221 and the jump in 1 to 2 s (slot 5: node 221 reached at t=34, over the lip t=35, on the lower ground t=36). The longest time within 300 u of node 221 was 14 s for a bot that stood still next to the carrier ("stay close", no walk: not counted by the rule), 8 s to 12 s for the others. `TFBOT no-progress` 7 to 8 per match, all `reroute`; natural spots: guard walks at 368->360, 356->466, 467->474 (two bots each: `TFNAV no-progress ... bots=3,6 blocked`), 444->445, 76->451. A spawn jam of one bot (8 s, no link) took `other-target` (the other bomb site).
- **Forced reroute** (`tf_test_botreroute hold`, `run-match3.log`): hold PASS three times (8.2 s, 8.3 s, 12.4 s): no-progress, failed links avoided, `TFBOT reroute step=reroute`, the bot walked on. Three hold runs read FAIL because the bot was dead or standing (a held bot that does not walk gives no counted time; the test only judges a walking bot).
- **Other target** (`run-mesh.log`, cs_assault mesh, classic): `step=other-target` for the roam kind when the trapped bot had no route (the bot of this run stood on a prop at z 304; every new roam goal failed in turn, the ladder kept choosing another goal); `step=retry` for a cover walk in `HOLDALL`. The Wait step and Site other-target are covered by the pure `TestLadder` and by one live site other-target (spawn jam above).
- **Ledger** (`run-mesh.log`, `run-jump-final.log`): one bot twice: not blocked; two bots: blocked + `TFNAV no-progress ... blocked`; the short rule the same.
- **Mesh map** (cs_assault, `TFNAV source=mesh-cache`, no `.pwf`): the rule, reroute, other-target, retry and the ledger work on the mesh graph; `source=mesh-cache` in the lines.
- **Ghost** (`run-ghost.log`, de_dust2_cz, `+tf_mode ghost`, 3 rounds): 0 Host_Error, 7 no-progress / 7 reroute, Rebels leave the T exit (max 9 s in the 300 u circle, standing time included).
- **Frame time** (`tf_test_botreroute stats`, 7 bots, all held at once for 50 s on the mesh map): mean 16.68 ms, max 23.35 ms.
- **Real build**: `scripts\smoke-map.bat de_dust2_cz` (single-player load) logcheck OK (`smoke-real-build.txt`), and a real-build listen server with 4 bots for 100 s: quiet `engine.log`, no Host_Error.
- Not shown: a screenshot of a bot taking the other route (the run was headless with `TF_NO_MOUSE`; the track and jump logs carry the positions). A before-build run was not repeated; the "before" counts come from the P15cf evidence logs (58 stuck lines, no re-planning line) and the first build of the jump test.
