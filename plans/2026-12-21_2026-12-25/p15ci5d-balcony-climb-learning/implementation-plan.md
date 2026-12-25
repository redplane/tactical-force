# P15ci.5d implementation plan: a reliable balcony climb, nearest high ground first, learned trips

Developer: 2026-12-25. The human answered BC1 to BC9 with "all recommended" the same day and asked for no intermediate gates (as for P15ci.5c): this plan is written first, then the work follows without a stop.

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/balcony-climb-learning` (started from `tf-base-385`, rebased onto `tf-base-390` before the PR because the fork's `master` moved during the evidence: no conflict; the worktree's `.tools/primext` clone was the working copy), PR #391 into `master`, merged (merge commit `4819889`), tag **`tf-base-391`**.
- `hl`: branch `features/p15ci5d-balcony-climb-learning` (this folder), PR into `main` that bumps the `game/primext` gitlink to the tagged merge commit `4819889` (`tf-base-391`).
- No engine change, no FGD / weapon / loadout / ballistics / back / ground row, no waypoint change, no `tf_version.h` change, no `CLAUDE.md` wiring change.

## Changes (fork `game/primext/`)

New, pure (both DLLs):
- `game_shared/nav/tf_nav_climb.{h,cpp}`: `IJumpWorld::Trace` (a hull trace with a plane normal), `SimulateJump` (60 Hz, pmove's `PM_FlyMove` slide along steep planes, ground at a normal of 0.7 or more, the duck in the air), `PlanBuilder` / `PlanClimb` (13 lateral offsets x 3 speeds x 49 take-off points, the run-up must be walkable), `TakeoffInWindow`, `ClassifyTry`, `TightLink`, `PlanPoint` / `PlanAlong` / `PlanLateral`.
- `game_shared/bot/tf_bot_learn.{h,cpp}`: `Store` (link and trip records, the walking factor, decay with a one hour half-life, weight cap 20, closure and reopening, the `.tfclimb` codec with a checksum), `EstimateTrip`, `LinkExtraCostU`, `GoNow`, `UpgradeLive`, `GiveUp`, `StartCell`, `FloorKey`.
- `game_shared/bot/tf_bot_zombie.{h,cpp}`: `AssignNearestHighSpots` (pass B).
- `game_shared/nav/tf_nav_follow.{h,cpp}`: `PathFollower::SkipPast` (the executor hands the follower on after a landing).

New, server:
- `server/nav/tf_nav_climb_server.{h,cpp}`: the hull-trace world, the plans of every tight link of the graph (one lateral offset per frame once a Zombie match runs), the claims (the queue), the map's store (`maps/<map>.tfclimb`: loaded at level init, saved every 60 s of play with news and at level shutdown; multiplayer only, single-player never reads or writes it), the careful link cost, the test-build cvars `tf_dev_climblearn`, `tf_dev_climblearn_halflife`, `tf_dev_bot_climb_plan`.
- `server/bot/tf_bot_climb_run.cpp`: `CTfBot::ClimbStep` (queue, run-up point, align, run, take-off in the window, air, verdict, wedge back-off, up to 3 tries per link), `HighSpotRouteExists`.
- `server/bot/tf_bot_climb_test.cpp` (test build): `tf_test_climb plan|plans|sim|queue|store|status`, `tf_dev_climblearn_info|_reset|_save|_reload`.

Changed:
- `server/nav/tf_nav_world.cpp`: level init, shutdown, per-frame, cvar registration of `tf_nav_climb`.
- `server/bot/tf_bot.{h,cpp}`: `ClimbStep` called in `StepWalk` before the follower's steer, the careful link cost (`ClimbLinkCost`) in `PlanToResult`, no `ReportStuck` for a planned tight link, the trip end on death.
- `server/bot/tf_bot_reroute_run.cpp`: no map-wide `ReportNoProgress` for a planned tight link of a careful climber (learned instead).
- `server/bot/tf_bot_zombie_run.cpp`, `tf_bot_zombie_server.h`: tier 0 as pass A (the best high ground, best first) and pass B (nearest first) from the learned trip estimate, the upgrade (`UpgradeFrame`, `PlaceMembers`), the trips (`ZombieTripBegin/End`), the give-up (`ZombieGiveUpCheck`), the spot-drop rule for high spots (A5), the `TFBOTZ plan / upgrade / giveup` and `TFCLIMB trip` lines.
- `client/tf_climb_selftest.cpp` (new, test build), `client/CMakeLists.txt`, `client/hud.cpp`, `client/tf_nav_selftest.cpp`, `client/tf_bot_selftest.cpp` (only calls the new suite and adds its counts).
- `TACTICAL_FORCE.md`: "Bots in a Zombie match: the climb plan and the learned trips (P15ci.5d)".

Differences from the architect's contract, found while measuring (each one is in the PR):
- The world interface is a hull **trace** with a plane normal, not a point test: a point test landed the simulated jump on the barrel's bevel where the real hull slides off (the bots wedged at feet z 39 in the first live try). With pmove's slide along planes the simulation matches the live per-frame flight to within 1 u (`tf_test_climb sim` against the `TFCLIMB air` lines).
- The plan also needs a **walkable run-up** (the cs_italy_cz kerb has a prop beside the first line the plan chose: the bot stood against it).
- The executor is for **crouch-jump links whose own line has no 16 u take-off window** (`tf_nav::PlanNeeded`): the 28 u moulding link after the barrel (a standing jump) is taken by the follower as before; the executor on it only made bots walk off the barrel.
- **Claim first, then move** (the queue): every bot within 160 u of the run-up point asks for the link every frame; only the holder walks to the run-up point (by the follower's route, its jump turned into a walk, while the straight way is blocked, at most 8 s); the others stand where they are, stepping out of the climber's lane and away from the far floor and the run-up point. After a landing the link stays shut until the climber has left the far floor (6 s at most): the next climber would land on him. A run-up also waits (5 s at most) while a body stands in the lane or on the far floor. Four bots that start together failed at 1 of 5 trials with the first queue (waiting bots stood on the landing and in the lane) and succeed at 5 of 5 now.
- After the executor's landing the follower is told (`PathFollower::SkipPast`) to head for the far node, as after any landing (skipping it sent the bot over the barrel's edge).
- A6 (the probe speed of `TakeoffReady`) is left alone: the careful climber already passes its own speed there and the planned links no longer reach that code.

## Test cases

Pure, `client/tf_climb_selftest.cpp` (116 checks at the end; also built standalone with `TF_CLIMB_STANDALONE` for a fast loop; run by `tf_climb_selftest`, `tf_nav_selftest` and `tf_bot_selftest`): `SimulateJump` (crouch-jump onto 61 u from 24 u before the face, hits the face from 4 u, falls short from 64 u, standing jump 41 u yes and 46 u from every take-off no, zero speed, zero / NaN direction, maxFrames 0 and 5, negative speed, the trail), `PlanClimb` (facade wall: a window of at least 8 u that lands in the simulation and not 14 u past it; open ledge: offset 0; speed cap; slower than the slowest plan speed; 70 u ledge invalid; a bollard in the run-up; empty world; straight up; bad gravity / speed / NaN; 13 steps), `TakeoffInWindow`, `ClassifyTry`, `TightLink`, link estimate (prior, 9 of 10, the cap, closure with 2 reporters, one reporter, 5 tries, reopening after 180 s, closing again, the climb time blend, the extra cost never negative, the closed cost, NaN), decay (half-life, forgetting, bad time steps, trips, the walking factor), the file (round trip, same bytes, foreign map / BSP size / hash / file version / model, bad magic, counts over the caps, every truncation, every single-bit flip, a trailing byte, null, a NaN under a good checksum, an untouched store after a refusal, empty store), trip estimate (model, link, live prior, slow bot, walking factor, record blend, record in run units, NaN), `GoNow` / `UpgradeLive` / `GiveUp`, `StartCell`, `AssignNearestHighSpots` (nearest first, per-spot cap, separation, taken, over the time available, ties by score, a kept assignment, null / zero, NaN scores).

Live, test build: `tf_test_climb plan 481 482` (cs_italy_cz), `tf_test_climb plans` (de_dust2_cz and cs_italy_cz: every tight link planned, none pending), `tf_test_climb queue`, `tf_test_climb store`; `tf_nav_selftest`, `tf_bot_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest` and `tf_test_botreroute ledger` stay at 0 failed (`TestNavSourcePriority` included).

## Existing tests touched

None changed. The two suites above only call the new suite at their end.

## Database, environment variables

No database. No new environment variable. The `.tfclimb` file lives in the writable game folder (`maps/`), is git-ignored with the rest of `dist/` and is never committed.

## Evidence (test build, own dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)

Per the design: barrel trials before / after (20 single-bot from the foot of the balcony, 20 from the north street, 10 of four bots; before = `tf_dev_bot_climb_plan 0`); 24 `cs_italy_cz` rounds in 3 runs of 8 from an empty store with a server restart between the runs, and 8 control rounds with `tf_dev_climblearn 0`; 8 `de_dust2_cz` rounds; a real-build smoke (8 bots for 150 s, `scripts\smoke-map.bat`) and a single-player run with no `.tfclimb`. Screenshots and a clip are kept in `.tools` (never committed).
