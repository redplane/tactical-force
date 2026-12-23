# P15cf.10: Rebel bots play as ghosts: implementation plan

Approved in advance by the human (2026-12-23, delegated to the main session): the plan follows `description.txt` and `architecture-design.md` (no deviation in behaviour).

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cf10-ghost-rebel-bots` from `tf-base-336`)
- `game_shared/bot/tf_bot_ghost.{h,cpp}`: the constants of D10.2 - D10.9 and the pure rules `InSfView`, `SafeToRun`, `GhostAttackSafe` (the contract's `AttackIn` is named `GhostAttackIn`: `tf_bot::AttackIn` already exists in `tf_bot_split.h`), `ShouldFlee`, `FleeSpotOk`, `ShouldResume`, `CarrierMustRush`.
- `game_shared/bot/tf_bot_grenade.{h,cpp}`: `Opportunity::GhostCharge` (appended), name `ghost-charge`.
- `server/bot/tf_bot.{h,cpp}`: `m_moveCap` (`Send` caps the horizontal command: the walk), the `GhostRebel` state, `GhostRebelStep` / `GhostRebelMove` / `PickFleeSpot` / `GhostRebelResume`, the call after `BrainDecide` and before `GhostCheckStep` in `RunAlive`, `formed[8]`.
- `server/bot/tf_bot_ghost_run.cpp` + `tf_bot_ghost_server.h`: the Rebel step (known Special Force players from the bot's own memory, safe-to-run, risky plant, flee state machine, attack test and charge / stalk / circle / flash wait, logs), `tf_ghost_bot::SfSeenBy` / `SfAware` (bots that notice him plus the human Special Force players who have the moving ghost in view within 30 m).
- `server/bot/tf_bot_brain.cpp` (reset on death), `server/bot/tf_bot_grenade_run.cpp` (the `GhostCharge` opportunity), `server/bot/tf_bot_manager.cpp` (test registration).
- New `server/bot/tf_bot_ghost_rebel_test.cpp`: `tf_test_ghostrebel` (test build).
- `client/tf_bot_selftest.cpp`: the new pure tests. `TACTICAL_FORCE.md`: the Rebel bot rules. FGD, loadout, back-weapon, ground and ballistics tables: no weapon is added, nothing to change.
- hl: gitlink bump of `game/primext`, this plan, `description.txt`, `architecture-design.md`, `evidence/`.

## Notes on the design (decisions made while building, none changes a decision of the human)
- The retreat search is not reused as is: `PickFleeSpot` scans every allowed node within 2400 u, drops the ones an aware player's eye sees, then checks the nearest 10 by path (more than 15 m, no ladder, the first legs not toward the threat); the Retreat task machinery is untouched.
- The quiet before resuming is counted from the arrival at the spot or the last sighting, whichever is later (the bot always waits at the spot).
- The carrier's path to the site for the risky plant is 1.3 x the straight line to the nearest site (the graph path is not computed every 10 Hz).
- A carrier does not fight a target farther than 3 m: the FightEnemy task is removed each brain tick, the mission goes on.

## Test cases
- `tf_bot_selftest` (client DLL, pure): `TestSafeToRun` (19.9 m, 20.1 m, 20.0 m, in view, none known, NaN), `TestInSfView` (49, 51, 50, blocked, NaN), `TestGhostAttackSafe` (9 m behind, 11 m, in view, reloading / planting / blinded, firing elsewhere 31 / 29 degrees, another sees, NaN), `TestShouldFlee` (39 seen, 40, 2 aware, 1 aware, 10 unseen, 11.9 s / 12 s after a resume, NaN), `TestFleeSpotAndResume` (590 / 592 u, visible, 9.9 / 10.0 s), `TestCarrierMustRush` (44 s, 60 s with 1650 u, 30 s, 3000 u at 50 s, 45 s, NaN, the `ghost-charge` name).
- `tf_test_ghostrebel` (test build, listen server, `+tf_mode ghost`, de_dust2_cz with its `.pwf`): R1 a Rebel bot walks (<= 75 u/s) with a Special Force dummy 15 m away; R2 runs (>= 150) with none known; R3 charges a dummy facing away at 8 m and strikes it (health drops); R4 does not charge a dummy facing it and stands still; R5 at health 30 after a hit flees to a node more than 15 m along the graph that the dummy's eye cannot see, waits still, and resumes 10 s after arrival; R6 the carrier runs with 30 s left (full match run).
- A full Ghost match with 4 + 4 bots on de_dust2_cz (`cf10_b.cfg`).

## Existing tests touched
None. `TestNavSourcePriority` keeps passing (`tf_navmesh_selftest`); the navigation source is not touched.

## Database impact / environment variables
None / none.

## PRs
Fork PR redplane/PrimeXT#337 `tf/p15cf10-ghost-rebel-bots` into `master` (merged, tag `tf-base-337`), then hl PR `features/p15cf10-ghost-rebel-bots` bumping `game/primext`.

## Results (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, de_dust2_cz and as_oilrig with their `.pwf`, listen server, `+tf_mode ghost`)
Evidence in `evidence/` (cfg scripts `cf10_*.cfg`, filtered logs, `shots/d-contact-sheet.jpg`, `smoke-real-build.txt`).
- Self-tests (`run-a.log`): `tf_bot_selftest` 1263 passed / 0 failed (the new `TestSafeToRun`, `TestInSfView`, `TestGhostAttackSafe`, `TestShouldFlee`, `TestFleeSpotAndResume`, `TestCarrierMustRush` included), `tf_ghost_selftest` 59/0, `tf_navmesh_selftest` 233/0 (`TestNavSourcePriority` passes), `tf_nav_selftest` 153/0.
- `tf_test_ghostrebel` (`run-a.log`, `cf10_a.cfg`, 19 checks ok, 0 FAIL): a Rebel bot walks (top speed while the walk cap is on <= 75, 68.8 u/s) with a dummy 15 m away; runs (>= 150, 162 u/s and more) with none known; charges a dummy facing away at 8 m and strikes it (1000 -> 752 health); does not charge a dummy facing it at 8 m, stands still (`IsStill`); at health 30 after a hit flees to a node more than 15 m along the graph that the dummy's eye cannot see (`ghost-flee ... spot= path=`), waits there still (speed 0 one second after arrival), and resumes 10.0 s after arrival (`ghost-resume quiet=10.0`).
- A charge with another Special Force player beside the target plans a flash first (`Opportunity::GhostCharge`: `throw-roll why=ghost-charge`, then the usual landing search): `run-a-flash-case.log` (`flash flashes=1`, `throw slot=2 kind=flash result=thrown why=ghost-charge`) and a `busy` target in `run-b-match-first.log` (`ghost-flash`); `run-f-flash-attempts.log` shows three attempts in tight geometry where the landing search finds no safe landing (`note=no-landing`) and the bot charges without a flash, as designed.
- Full Ghost matches on de_dust2_cz (`run-b-match.log`, `cf10_b.cfg`: host a human Special Force player, 6 Rebel bots (normal / hard), 3 easy Special Force bots, 4 rounds, final build): `ghost-move` walk / run / still lines, `ghost-attack` (why=behind, side, busy, fight-back), `ghost-circle`, 23 `ghost-flee` (the spots 15 to 33 m along the graph), 2 `ghost-resume quiet=10.0`, the C4 carried, fetched and planted three times (`TFBOMB planted`, round 3 won by the Rebels `target-bombed`, rounds 2 and 4 defused), and the risky plant: `tf_dev_round_time 40` makes the carrier run (`check rush ok: bot2(role=rush rush=1 cap=0.0)`). Earlier matches of the same cfg (`run-b-match-first.log`, previous build of the flee search) also show a `ghost-flash` before a charge.
- as_ (`run-c-asoilrig.log`, `cf10_c.cfg`, as_oilrig, previous build): Rebel bots hunt on the VIP map (`ghost-attack`, `ghost-flee` with spots 33 and 39 m away, and `no-spot-fights-back` where the map offers no hidden node), the VIP of a round is a bot or the human; no Host_Error. The VIP-targeted attack (`why=vip`) did not occur in the runs (the Rebels died or the round timed out first): its choice is the existing `PickTarget` double score for the VIP plus the log tag.
- Screenshots (`shots/d-contact-sheet.jpg`, `cf10_d.cfg`): the Rebel bot (purple shimmer) walking toward a Special Force dummy, running when none is near, charging from behind and fleeing after the hit, seen from the host.
- Real build: `smoke-real-build.txt` (MP Ghost with 4 bots, quiet engine.log, 0 Host_Error / Sys_Error; `smoke-map.bat de_dust2_cz 40`: engine log OK).

## Issues and notes
- Pre-existing nav problem seen again: on de_dust2_cz a Rebel bot at the T spawn exit can fail a jump link at node 396 (-1487 -225 128); a flee that cannot get nearer to its spot for 5 s drops that spot and picks another (`ghost-flee ... unreachable`). Not changed by this task.
- A fleeing Rebel walks while Special Force players have it in view (the human's rule "only run when safe"), so a flee started within a few metres of armed Special Force bots often ends in death before the 10 s quiet: the evidence shows both outcomes.
- The first version of the spot search asked for more path searches than a frame allows (8) and then never got past the first candidates; it now keeps its place across ticks (`fleeSkip`).
- The contract's `AttackIn` is named `GhostAttackIn` (a `tf_bot::AttackIn` already exists); `PickFleeSpot` returns an int (1 / 0 / -1 busy) instead of a bool.
