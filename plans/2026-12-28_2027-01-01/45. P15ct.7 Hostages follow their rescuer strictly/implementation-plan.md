# P15ct.7 Hostages follow their rescuer strictly - implementation plan

- **Task:** 45, P15ct.7 (F28). Spec: `description.txt` (H96-H104, AC1-AC15) and `architecture-design.md`. Approved by the human ("I only care about the final result. Do it"), so the plan is written and then implemented in the same run.
- **Dependency:** task 41 (reversed spawns) is merged: PrimeXT `tf-base-448` (PR #449), hl PR #512. Branches: PrimeXT `tf/p15ct7-strict-follow` from `tf-base-448` (or the next tag if tasks 39 / 47 merge first); hl `features/p15ct7-strict-follow` from `main`. Own worktree `D:\big-projects\hl-p15ct7`, own `dist\x64`, `TF_LOADOUT_DIR` a scratch folder.

## Changes (PrimeXT, `game/primext`)

Create
- `game_shared/tf_hostage_follow.{h,cpp}`: the pure rules: `Trail` (ring of the rescuer's positions with state bits), `SlotDistance`, `FileOrder`, `DecideMode`, `FollowSpeed`, `RunGait`, `RecoverStep`, `StrictRescue`, `PickHandover`, `LagStats` (a histogram for the 95th percentile), the names. Added to the CMake lists of `client` (self-test) and `server`.

Change
- `game_shared/tf_hostage_rules.{h,cpp}`: `CallFacts::followsOtherSf`, `CallResult::Taken` (appended before `Count`), the `Taken` row of `DecideCall` (after out-of-reach, before the refusal and the 2 m rule), `CallResultName`.
- `server/npc/npc_hostage.{h,cpp}`: the trail of the rescuer (`NoteTrail`, every think), the file order (`FileOrderNow`), the movement modes (`ServiceStrict`: Stand, Direct, Trail by `DriveTrail`, Graph by `GraphMoveStrict` with the rejoin point), the pace (`FollowSpeed`, catch-up speed through `WantedSpeed`, the gait animation `TrailGait`), the stuck ladder (slide, graph-ahead, hop; `TFHOSTAGE stuck`), no gunfight reaction while it follows its Special Force rescuer (`ServiceFight`), `Taken` in `Call`, the hand-over (`ServiceLeader`, `TryHandover`, the 2 s window in `ServiceMove`), the `follow-stats` line, `MoveTo( ..., follow )` re-plan values (1 m / 0.5 s while the walk ended short), same-file bodies skip the tie-break, the doorway step-aside moved into `DoorwayStep` (same behaviour), `KeepLeaderCrouch` also ducks on a ducked stretch of the trail.
- `server/tf_hostage_server.{h,cpp}`: `StrictFollowOn` (always true in the real game; the test-build cvar `tf_dev_hostage_strict`, default 1), `FollowersOf`, `NoteHandover` / `Handovers` (logged in the next `TFHOSTAGE round=` line).
- `server/bot/tf_bot_hostage_run.cpp`: a `taken` call is judged like a refusal; the lead pacing reads each follower's trail lag.
- `server/bot/tf_bot.{h,cpp}`, `tf_bot_brain.cpp` (test build only): `DevDrive` - a stage drives its leader by real player movement (run, walk cap, crouch button, jumps when stuck), no teleport.
- `server/tf_hostage_test.cpp` (test build): new stages `strict-follow [walk|run|crouch|mixed] [1-4]`, `strict-fight`, `strict-takeover`, `strict-handover <trait> [near|far|late]`, `strict-stuck`, `strict-jump`; the two changed stages (below).
- `client/tf_hostage_selftest.cpp`, `client/CMakeLists.txt`, `server/CMakeLists.txt`.
- `TACTICAL_FORCE.md`: "Strict follow (P15ct.7, H96-H104)".

hl repository: this folder (`implementation-plan.md`, `evidence.md`, small images), the `game/primext` gitlink bump. `CLAUDE.md` and the agent blocks are task 44's.

## Test cases

`tf_hostage_selftest` (every branch of the pure code, client DLL): `TestFollowTrail` (sample below / at 16 u, a flag change, 96 u edge and a cut, the ring wrap and order, `At` out of range, `LengthFrom` straight / bent / out of range, `Nearest` from a hint / backwards / none, `PointBehindHead` 0 / 15.9 / 16 / 32 / far / empty, `DropBefore`, `SegmentFlagged`), `TestFollowSlots`, `TestFollowMode` (every row), `TestFollowSpeed` (stand, run, 1 m cap 169.6, walk + gain, crouch cap 56.5, ahead 0.8, edge, floor, `RunGait` 75.0 / 75.1), `TestFollowRecover` (0.99 / 1.0 / 1.99 / 2.0 / 2.99 / 3.0, `StrictRescue`), `TestHandover` (nearest wins, 10.0 m in, 10.01 m out, each disqualifier, empty, tie), `TestLagStats`, `TestDecideCallTaken` (taken, out of reach, leader row, Rebel, stopped hostage, the name). Existing tests unchanged: `TestReactToFight`, `TestFollowStep`, `TestLinkTurns`, `YieldsTo`, `OnBlocked`, `NoRouteHop`, `BlocksLeader`; `tf_bot_selftest` (`TestLeaderLagAction`, `TestLeaderWalk`) and `TestNavSourcePriority`.

`tf_test_hostage` stages (test build): the new ones above on cs_office, cs_italy, cs_assault, cs_siege; every existing hostage stage unchanged (`lead`, `doorway`, `blocked*`, `link-*`, `leader-duck`, `leader-dead`, `lost-*`, `cull`, `gunfight-coward`, `real-shot`, memory, radar, kill-cam, control).

## Existing tests touched

Only the two the architect flagged and the human approved (answer 1, 2026-12-29): stage `takeover` (expects `taken`, the hostage still following the first member, the first member's stop, then the second member's call -> `follow`) and stage `gunfight-neutral` (its leader is a Rebel bot within 2 m, `RebelLead`, so it still pins H21 for a hostage that is not a strict rescue; the Special Force case is `strict-fight`). Any other existing expectation that fails is a stop-and-report.

## Database, environment

No database. No environment variable. One test-build cvar `tf_dev_hostage_strict` (not a real-game setting). No wire change.

## Evidence

Test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`: the new and changed stages on the four maps, the before / after table (`strict-follow run 3` and `mixed 3` with `tf_dev_hostage_strict` 0 and 1), the follow-stats lag limits, natural 5 v 5 bot rounds on cs_office and cs_italy (hostages now start beside Special Force, task 41), screenshots of a file behind a running and a crouching leader, a stage on a map with a `.pwf`; clean x64 real and test builds; a real-build smoke run (`scripts\smoke-map.bat` on cs_office).

## Additions found while running the evidence (implemented, all inside the same files)

The first runs of `strict-follow` showed gaps the design left open; each is a rule of the same follow, not a new feature:

- **Place of a short or looping trail:** the place point is never inside the rescuer's body (the nearest point behind him that is 48 u or more from him), and a trail shorter than the slot keeps its place at the oldest point (a slack of at most 16 u), so a hostage never stands off 3 m behind a leader who just turned or was moved.
- **Ledges and steps (`TrailLeap`, `StraightClear( to, allowLeap )`):** the walk of a hostage stops at an edge and cannot climb a step above 18 u. Where the rescuer's trail goes down a ledge (up to 210 u, within 168 u across) or up a step of 18 to 46 u, the hostage walks to the edge and steps off or hops onto it (only when the edge or the step is right ahead), steering in the air to the landing point. The points in the air of his jump are never walked to, the landing is. Graph mode (`MoveTo( follow )`) no longer plans again in the middle of a jump, a drop, a crouch passage or a narrow doorway (at most 3 s).
- **Direct veto:** after a stall in Direct mode (the straight walk looked clear and was not) Direct is not chosen again for 4 s (the trail or the graph walks it past).
- **Progress of the stuck ladder** counts the trail distance left, not only the displacement, so a hostage that wiggles in front of a body still climbs the ladder.
- **The hand-over window** keeps the Lost plan running (the existing `leader-dead` stage still sees the plan start within 0.6 s); a member who arrives within 2 s cancels it. The trail of a follower is recorded at every think whatever else it does (blinded, cowering, stepping aside).
- **Test aids (test build only):** `CTfBot::DevDrive` (a leader by real player movement, jumping when held), a leader held for 2 s by a crate or a ledge is put on the next waypoint and the stage says so (`leader-snaps`; the statistics count again after it), the second member of `strict-handover far` may be another bot of the scene, and `leader-dead` / `lost-*` park every other Special Force player 40 m or more away (hostages start beside Special Force since P15ct.3: a nearby member now takes the hostage over, H104; a set-up change, the expectations stay).

## Second pass (2026-12-30, the coordinator's list), all inside the same files

- `ServiceStrict`: the first 0.6 s of the graph fallback keeps walking the trail (`m_graphSince`); Direct allows a rise or fall of `kDirectRise` + 0.75 x the horizontal distance; the stuck ladder needs 40 u of progress while the rescuer moves, and does not run in Graph mode with no route (no hop across a refused link: `link-refused`); `StraightClear` accepts a step down that comes to rest on a slope and a wall brushing the hull within 2.4 u; the stuck line logs what is ahead.
- Test build only: `strict-follow` / `strict-jump` put far followers beside the first hostage and wait for the file to settle (`strict-follower-put`, `strict-start`); the leader walks on into a small rescue zone (`strict-leader-push`); `DevDriveStep` steers off the line when held and stands up to jump when held crouched; the leader-held test counts horizontal movement; the file-order check compares trail distances; the snap line names the link style and what is ahead.
- Merged `origin/master` (tf-base-456). No new test case in `tf_hostage_selftest` (the changes are in the walk code and the stages); every existing self-test unchanged and passing.
