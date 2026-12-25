# P15ci.5d evidence: results

Test build (`TF_EXPECT_KIND=test`), the developer's own dist (`.claude\worktrees\agent-a4a1a1d2dec080c4d\dist\x64`), `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, `+tf_mode zombie`, `cs_italy_cz` with `TFNAV source=waypoints ... pwf=valid` in every run (the patched `.pwf`; `TestNavSourcePriority` passes). Harness: `harness/` (`run_barrel.sh`, `run_approach.sh`, `run_rounds.sh`, `run_clip.sh`, `run_selftests.sh`, `evidence_all.sh`; readers `ctrials.py`, `occ.py`, `trips.py`); per run outputs in `after/`. "Before" is the P15ci.5c climb (`tf_dev_bot_climb_plan 0`, `tf_dev_climblearn 0`: no plan, no queue, the ledger reports as before); "after" is the code of this PR. Every trial is a fresh map load (the map-wide closed links are per map load); a trial's bots are sampled at 10 Hz for 29 s (single bot) or 52 s (four bots).

## 1. The barrel (cs_italy_cz, link 481 -> 482 -> 483 -> 484 to the deck, deck = origin z >= 190 and y < 845)

| Scenario | Before (P15ci.5c) | After (this PR) |
|---|---|---|
| 1 bot put at the foot of the balcony (the P15ci.5c trial position), 20 trials | 17 of 20 on the deck (3 hung at the barrel), median 2.7 s | **20 of 20** on the deck, median 4.3 s; the first take-off landed on the barrel in **20 of 20** (final code; the run before the last commit: 19 of 20) |
| 1 bot from the north street (the natural approach), 20 trials | 18 of 20 on the deck, median 3.0 s | **20 of 20**, median 5.4 s; the first take-off landed in **20 of 20** |
| 4 bots from the north street sent together, 10 trials | 15 of 40 bots on the deck, **1 of 10** trials with all four, the barrel link closed for the map in **8 of 10** trials | **38 of 40** bots (final code), **9 of 10** trials with all four, the barrel link closed in **0 of 10**; one take-off wedged in 38 (landed on the second try) |

The before / after lines of the architect's design (0 of 10 first jumps on the barrel, 8 of 10 bots on the deck by a second hop or the stuck nudge, 1 of 6 four-bot trials, link closed in 5 of 6) were measured with per-frame traces; this harness (10 Hz) agrees on the outcome: before, a bot gets there by luck (85 to 90 %), four bots jam and close the link; after, the take-off is planned and the bots go one at a time. The after-time is longer for one bot (4 to 5 s against 3 s: the run-up and the walk to it, no wedge, no second hop), and for four bots it is the queue (a median of 17 s per bot, the last one at 46 s at most).

Notes on the runs: the first `foot-after` (20 of 20, first take-off landed 19 of 20) and the first four-bot run (39 of 40, 9 of 10; `after/barrel-four-after-prefinal.txt`) were taken one commit before the final code (the difference: an overrun without take-off no longer counts as a failed try of the link in the learning, one unused variable and a debug trace removed). The final code was run again: `after/barrel-foot-after2.txt` (20 of 20, first take-off landed 20 of 20 on the barrel, median 4.3 s), `after/barrel-north-after.txt` and `after/barrel-four-after2.txt` (the table above). `barrel-foot-after.txt` is the earlier run.

The first four-bot runs of the development (the queue as the design first described it) were worse: with the waiting bots standing on the landing and in the lane, 1 of 5 trials; 11 of 20 bots; the final queue (claim first, the holder alone approaches, the others stand away from the far floor, the lane and the run-up point, the link stays shut until the climber has left the far floor) is what the table shows.

## 2. Learning over rounds (BC9): 3 runs of 8 rounds on cs_italy_cz, from an empty store, a server restart between the runs; control with `tf_dev_climblearn 0`

9 bots, the real 20 s countdown, a round restarted 47 s after the countdown's end. Human bots on the balcony deck (box x -1130..-600, y 600..850, feet >= 150) per round, at the countdown's end, +15 s, +45 s (`after/rounds-*.txt` has the round by round table):

| Run | store at the start | mean on the deck at 0 / +15 / +45 s | trips arrived / gave up / infected | mean real trip time vs expected (T80) | mean absolute error of the time |
|---|---|---|---|---|---|
| learn1 (rounds 1 to 8) | empty (`result=none`) | 1.00 / 0.75 / 0.75 | 32 / 1 / 6 | 16.7 s vs 21.6 s | 0.25 |
| learn2 (rounds 9 to 16, after a restart) | `result=valid links=1 trips=24 walk=0.88` | 0.50 / 0.88 / 0.75 | 33 / 6 / 0 | 17.5 s vs 20.1 s | 0.16 |
| learn3 (rounds 17 to 24, after a restart) | `result=valid links=1 trips=30 walk=0.91` | 0.50 / 1.12 / 1.00 | 35 / 5 / 1 | 15.9 s vs 18.2 s | 0.21 |
| control (the route model only, nothing read or written) | (file ignored) | 0.75 / 0.75 / 0.75 | 32 / 2 / 1 | 13.9 s vs 20.1 s | 0.35 |

What this shows, said plainly: the file survives the restarts (the second and third run start with `TFCLIMB load ... result=valid`), the learned walking factor (0.88 to 0.91: the bots are about 10 % faster than the model's 80 % share) and the trip records pull the expected time toward the real one (the mean error 0.35 for the model alone, 0.16 to 0.21 learned), and a bot that cannot make it gives up and takes a nearer spot (`TFBOTZ giveup`, 5 to 6 per run); an upgrade of a group to the balcony fired in rounds of the first two runs (`TFBOTZ upgrade group= from=485 to=486 ... phase=live`). The balcony holds 0.75 to 1.12 human bots in the first 45 s in every run, **with no trend across the runs that is larger than the round to round noise** (a round has 0 to 2 bots on the deck; the bots' spawns are random and the balcony group needs a spawn within about 25 s of the barrel). The rise in occupancy the human hoped for comes from the barrel (part A: bots that reach the barrel now climb it), not from the learned numbers: with a reliable climb the route model's prior is already close, as the design predicted. Not tuned further.

## 3. de_dust2_cz control (8 rounds each)

| | Before (`tf_dev_bot_climb_plan 0`, `tf_dev_climblearn 0`) | After |
|---|---|---|
| members at their place at the countdown's end | 54 of 69 = **78 %** | 54 of 65 = **83 %** |
| trips arrived / gave up | 15 / 2 | 19 / 0 |
| `Host_Error` / `Sys_Error` / crash | none | none |
| map-wide link closures | none | one (356 -> 466, two different bots' no-progress, a hard link whose plan is invalid: the P15cg.1 ledger as before) |

The tight links of the two maps are planned: cs_italy_cz 11 tight links, 6 with a valid plan; de_dust2_cz 14 tight links, 10 valid (`after/selftests-and-plans.txt`). The executor runs only on a crouch-jump link whose own line has no 16 u window (the cs_italy_cz barrel); the other planned links keep the follower's take-off.

## 4. Self-tests (final code, on cs_italy_cz and de_dust2_cz; `after/selftests-and-plans.txt`)

`tf_nav_selftest` 325 passed, 0 failed; `tf_bot_selftest` 1660 / 0; `tf_zombie_selftest` 263 / 0; `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority` included); `tf_climb_selftest` 114 / 0 (also built standalone with `TF_CLIMB_STANDALONE` for a fast loop; the nav and bot suites run it too); `tf_test_botreroute ledger` 3 PASS (P15cg.1 unchanged); `tf_test_climb plans` (no plan pending), `queue` (one holder at a time, arrival order, the 0.5 s gap, an expired holder), `store` (live byte round trip, a flipped byte refused, a file write and read back) all ok.

## 5. The final code after the rebase onto tf-base-390 (the PR's code)

The fork's `master` moved to `tf-base-390` while the evidence was running; the branch was rebased onto it (no conflict) and two small changes went in with it: the map's walking factor is kept between 0.8 and 1.5 (a first run on the rebased code started from a store that the barrel trials had polluted: their `tf_test_botzombie human goto` redirect ended a trip at a spot it was not planned for and the file said the bots were 37 % faster than the model, `walk=0.63`: the groups were then sent on 3000 to 4400 u routes and 3 of 9 arrived; with the clamp, and a redirected trip no longer a record, the same harness gives the normal 44 to 77 %), and `TestZombieGoto` (test build) ends the bot's trip as no record. The final code, with a fresh store (`after/final-*.txt`):

- self-tests: `tf_nav_selftest` 327 passed, 0 failed; `tf_bot_selftest` 1797 / 0; `tf_zombie_selftest` 263 / 0; `tf_navmesh_selftest` 233 / 0; `tf_climb_selftest` 116 / 0; the ledger and the live `tf_test_climb` stages ok;
- four bots from the north street, 10 trials: **40 of 40** bots on the deck, **10 of 10** trials with all four, the barrel link closed in **0 of 10** (median 14.1 s, last bot 26.9 s);
- one bot from the north street, 5 trials: 5 of 5;
- 6 rounds of 9 bots on cs_italy_cz: 1.33 / 1.33 / 1.50 human bots on the balcony deck at the countdown's end / +15 s / +45 s, 44 to 77 % of the members at their place at the countdown's end.

## 6. Real build and single-player

The real build (BUILD_KIND game, built from the same sources with TF_TEST_BUILD=OFF): a Zombie match with 8 bots (`+tf_bot_quota 8`) on cs_italy_cz for 190 s (the final code): `logcheck: engine log OK (0 warnings)`, no Host_Error / Sys_Error / crash, no TF line in the quiet log, and the match wrote `maps/cs_italy_cz.tfclimb` (210 bytes). Single-player `scriptssmoke-map.bat cs_italy_cz 40`: `logcheck: engine log OK (0 warnings)`; the file keeps its time stamp from the match (single-player neither reads nor writes it); the test-build single-player run shows no `TFCLIMB` line and creates no file (`after/sp-smoke-test-build.txt`). See `after/real-build-smoke.txt`.
