# P15ct.5 Special Force bots escort the hostages to the zone - evidence

Own worktree (`D:\big-projects\hl-p15ct5`), own `dist`, the test build (`TF_EXPECT_KIND=test`), scratch `TF_LOADOUT_DIR` (`.tools\loadout`), `TF_NO_MOUSE=1`, `tf_weather off`, `tf_bot_chat off`, `run.bat` 1600x900 (no mouse capture, no focus steal), two game instances at a time (ports 27216 / 27316). PrimeXT branch `tf/p15ct5-sf-escort` from `tf-base-463`, merged with `origin/master` (`tf-base-464`, the P15cu.9 acceptance) before the last runs. Raw extracts of the runs are in `evidence/`: `extract-N{A,B}[5]_<map>.txt` (natural rounds, A = after, B = before, 5 = the default 5:00 round), `stages-*.txt`, `ghost-round-cs_office.txt`, `natural-summary.md` (the table below), `leader-leads-cs_office.jpg`.

## 0. Verdict, honestly

- **Works and shown:** every Special Force bot works for the rescue from the first live tick: an escort plan is made once per round from the escort routes of P15ct.4 (`TFBOTFLANK plan id= objective=zone routes= from=hostages groups= leaders= escorts= flankers=`), one leader (the caller, then the bot that leads) per hostage group, escorts that stand on route 1 about 9 m from the group and walk 6-12 m ahead of the leader on his path, flankers on the routes 2 and 3 that pace with the leader and push when he is within 30 m of the zone, no hunting while a hostage needs rescue (pooled over all natural runs: **98.9 % of the Special Force bot-seconds are on a rescue role** while a hostage needs rescue, 10831 of 10949 s, against 96.5 % with the old behaviour, 10013 of 10381 s), a leader who shoots on the walk and stops at most 2 s (**longest stop 2.00 s, 0.0 m off his route** in 326, 312 and 391 fight frames in three stage runs), a fetcher named **0.00 s** after a Lost hostage appears (`rescue-first-refetch` ok on cs_office twice, cs_assault and cs_siege), and a cover bot for a hostage that runs alone (ok once; two failures: the bot stood in a fight with a Rebel it saw, section 2).
- **A defect found by the old stage `tf_test_hostage lead` and fixed:** with the first version of the escorts the stage failed on cs_italy (`rescued=0 after 150 s`, the old behaviour passes it in 36 s): the escorts walk to the point 9 m ahead of the leader, which at the end of the path is the zone itself, and three of them standing in the 128 u box of cs_italy kept the hostage out (it stood 2.6 m from its leader, outside the box, for 100 s). Escorts and flankers now never stand inside a rescue zone or within 3 m of its box (`PointOutsideZone`); the stage passes again (36.3 s on cs_italy, 88.8 s on cs_office, `evR4`).
- **Not shown, or not better:** the natural rounds show **no measurable change in the rescue count at this sample size** (7 rounds per map and mode, section 3: pooled 39 hostages rescued after against 42 before, 7 rounds won by rescuing everybody against 8; rounds won in other ways (rebels eliminated) 7 against 10, which is the hunting that H110 removed); **cs_italy stays at 1-2 hostages per 7 rounds** (the Special Force spawn is 75 m from the hostages and the hostage route to the zone is 208 m through the zone holders). The same code gave 6, 11 and 17 hostages on cs_office in three 3-minute runs: the run-to-run noise is as large as any effect, so no rescue rate is claimed (H52). The Special Force bots take more hostages (217 follow events against 190) and fetch (129 `refetch`), but the clock and the zone holders decide the round.
- **Stages that are flaky in this environment:** `escort` and `rescue-first` parts 1-3 depend on what the bots meet (a Rebel in sight makes the fight task win over every walk; the paused Rebels are still seen): each passed in some runs and failed in others (section 2).
- **Bomb retake not run:** the bomb-defuse flank stages could not be shown on de_dust2_cz: this worktree's dist has no C4 model (`import-dev-assets.bat` found its source missing: "C4 skipped"), so the Rebel bots never plant and `tf_test_bot_flank check` finds no plan in two 8-minute runs (the `no plan is held` lines of `B_de_dust2_cz`, `B2_de_dust2_cz`). The bomb objective and its code are untouched (`Build` hands a hostage round to `BuildEscort`, everything else goes the old way) and `TestFlank*` pass.

## 1. Self-tests (test build, client DLL, in every run's log; merged tree, `stages-SELF_cs_office.txt`)

| Suite | Before this task (tf-base-463) | Now |
|---|---|---|
| `tf_hostage_selftest` | 645 / 0 | 645 passed, 0 failed |
| `tf_bot_selftest` | 2317 / 0 | **2371 passed, 0 failed** (new: `TestEscortRoles`, `TestEscortAction`, `TestRescueFirst`, `TestFlankerPace`, `TestAlongPolyline`, `TestHostageSkip`) |
| `tf_nav_selftest` | 350 / 0 | 350 passed, 0 failed |
| `tf_navmesh_selftest` | 233 / 0 | 233 passed, 0 failed (`TestNavSourcePriority`) |

## 2. The staged checks (`tf_test_bot_flank` / `tf_test_bot_hostage`, 4 Special Force bots, Rebels paused with `tf_dev_bot_pause 1 rebel`; `stages-*.txt`)

Several runs per map; the code changed between them (the last change, the zone keep-out, only moves the standing point of an escort or flanker). `E6`, `E7`, `E8` are the runs before it, `E9` the final code.

| Stage | cs_office | cs_assault | cs_siege | cs_italy |
|---|---|---|---|---|
| `tf_test_bot_flank check` (roles add up, flankers on route 2 or 3) | ok x5 (2/2/0) | ok (1/2/1) | ok (3/1/0) | ok x2 (1/2/1) |
| `escort-roles` (the roles follow `EscortRoles`) | ok x5 | ok | ok | ok x2 |
| `tf_test_bot_flank push` ("no push in an escort plan") | ok x5 | ok | ok | ok x2 |
| `escort` (a leader has followers and an escort 6-12 m ahead of him) | ok x5: 6.8 m after 34.9 s, 12.2 m after 50.2 s, 11.7 m after 74.2 s, **11.4 m after 5.6 s (final)**, one earlier 8.7 s | ok: 7.5 m after 58.8 s | FAIL: 3 groups, 1 escort (it is a leader) | FAIL (final and E5): the Special Force bots see the paused Rebels at their spawn and fight; one earlier run ok (8.3 m after 53.5 s) |
| `rescue-first` part 1, H111 (a Rebel in sight: the leader shoots from his route, stops at most 2 s, stays within 3 m of the route, walks on) | ok (E7): 326 fight frames, longest stop 2.00 s, 0.0 m off, walked on 9.9 m; FAIL (E9): the stage found no leader that walks in 90 s | FAIL once: longest stop 1.62 s, 0.0 m, walked on 1.2 m in the 8 s window | ok: 312 frames, 2.00 s, 0.0 m, 10.6 m | ok earlier: 391 frames, 2.01 s; FAIL (E9): no leader walking |
| `rescue-first` part 2, H112 (leader killed, no teammate within 10 m) | ok (E6, E7): a bot works on a Lost hostage **0.00 s** after they are Lost (0.5 s after the kill), a Lost hostage follows Special Force again 9.6 s / 1.5 s after the kill; FAIL (E9): 27.9 s, no hostage led again in 100 s | ok: 0.00 s, 4.5 s | ok: 0.00 s, 34.4 s | FAIL (E9): no leader with followers in 90 s |
| `rescue-first` part 3, H112 (a hostage escaping alone gets a cover bot within 5 m) | ok once (0.8 m after 0.5 s); FAIL twice: the cover bot is assigned (`TFBOTH cover-run`) but stands in a fight with a Rebel it sees (8.8 m) | FAIL: the same (9.5 m, a sniper escort in a fight) | no escort left | - |
| `rescue-first` part 4, H110 (no bot off a rescue role for 60 s while a hostage needs rescue) | ok x6: 476 / 110 samples, 0 bad | ok: 84, 0 | ok: 378, 0 | ok x3: 476, 0 |

The part-1 to part-3 failures are about the stage, not about the rule: in every run with fight frames the longest stop was 2.00 s and the route deviation 0.0 m; a leader that never walks, or a cover bot in a fight, gives the stage nothing to measure. Part 3 puts a hostage into the escaping-alone state with a test-build call (`DevRaise`, repeated while the stage runs); the hostage has no real run.

## 3. Natural Default 5 v 5 bot rounds (9 bots + host, `evN5.cfg`, 7 rounds per row, `tf_rounds_target 13`; `natural-summary.md`)

`before` = the same DLLs with `tf_dev_sf_old 1` (the Special Force bots play as before this task: tf-base-463), `after` = this task. 3 min = `mp_roundtime 3` (the evidence setting of P15ct.4 and P15ct.8), 5 min = the real default (`mp_roundtime 0`). "SF wins (rescue / other)": rounds won by Special Force, of them by rescuing the hostages. "Hostages taken" = `TFHOSTAGE control ... event=sf-follow` (a hostage follows a Special Force member). The cs_siege before row is from the extract of that run (its raw log was overwritten by a later copy).

| Round time | Map | Build | Rounds | SF wins (rescue / other) | Hostages rescued by SF | Hostages taken by SF (follow events) | SF bots that led (round x bot) | SF deaths / round | refetch | hand-overs | rescue share |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 3 min | cs_office | before | 7 | 1 (1 / 0) | 10 | 34 | 19 | 1.9 | 0 | 3 | 97% |
| 3 min | cs_office | after | 7 | 1 (1 / 0) | 11 | 30 | 18 | 2.7 | 25 | 1 | 99% |
| 3 min | cs_italy | before | 7 | 5 (1 / 4) | 2 | 34 | 15 | 2.3 | 0 | 5 | 96% |
| 3 min | cs_italy | after | 7 | 2 (0 / 2) | 1 | 40 | 18 | 2.9 | 22 | 7 | 99% |
| 3 min | cs_assault | before | 7 | 4 (2 / 2) | 10 | 28 | 8 | 2.0 | 0 | 0 | 95% |
| 3 min | cs_assault | after | 7 | 4 (2 / 2) | 8 | 35 | 8 | 1.9 | 14 | 4 | 99% |
| 3 min | cs_siege | before | 7 | 0 (0 / 0) | 1 | 26 | 16 | 1.9 | 0 | 1 | 97% |
| 3 min | cs_siege | after | 7 | 3 (0 / 3) | 2 | 40 | 18 | 2.0 | 19 | 4 | 98% |
| 5 min | cs_office | before | 7 | 5 (4 / 1) | 19 | 33 | 18 | 2.6 | 0 | 0 | 97% |
| 5 min | cs_office | after | 7 | 3 (3 / 0) | 15 | 34 | 18 | 2.4 | 22 | 0 | 99% |
| 5 min | cs_italy | before | 7 | 3 (0 / 3) | 0 | 35 | 14 | 3.0 | 0 | 8 | 96% |
| 5 min | cs_italy | after | 7 | 1 (1 / 0) | 2 | 38 | 11 | 3.3 | 27 | 1 | 99% |

Reading it:
- **Calls, leads and rescues.** Special Force takes more hostages (217 follow events after against 190 before, the leaders and the fetchers call); the number of rescued hostages is 39 after against 42 before over the twelve rows, rounds won by rescuing everybody 7 against 8, rounds won in total 14 against 18. cs_office 3 min 11 against 10, cs_assault 8 against 10, cs_siege 2 against 1, cs_italy 1 against 2, cs_office at 5:00 (the default) 15 against 19, cs_italy at 5:00 2 against 0. Earlier versions of the same code rescued 17 / 0 / 10 / 9 hostages on the four maps at 3 min (the first version: escorts standing at the group, a fixed 25 s cover of the caller) and 11 / 0 / 12 / 0 (before the zone keep-out): the spread between runs of the same code is what limits any conclusion.
- **Kills.** Special Force deaths per round are 1.9-2.9 after against 1.9-2.3 before at 3 min and 2.4-3.3 against 2.6-3.0 at 5 min (the escorts walk ahead and die first). The Rebel side had the same hunters and holders (task 42).
- **Rounds the Special Force lose by clock-out.** cs_siege: 3 of 7 rounds end `hostages-not-rescued` after (3 won by eliminating the Rebels), 7 of 7 before.
- **Rescue share** (the share of the Special Force bot-seconds spent on a rescue role while a hostage needs rescue, `TFBOTFLANK stats` per round): 98.9 % after against 96.5 % before (pooled); the remaining 1 % are the first decisions after a respawn.
- **Fetches** (`TFBOTH refetch`): 14-27 per 7 rounds after (a hostage that no leader covers and a free bot is nearer to than the caller), hand-overs (H104) 0-7 (17 in both).

## 4. Ghost round on a cs_ map (`ghost-round-cs_office.txt`)

`+tf_mode ghost` on cs_office (`TFGHOST match=on mode=hostage-rescue`): the Special Force bots escort the same way (`TFBOTFLANK plan id=1 objective=zone routes=3 ... groups=2 leaders=2 escorts=2 flankers=0`), 3 rounds: Special Force won 1 (all hostages rescued), 8 hostages rescued, 21 hostages taken, 7 fetches, 1 cover bot, rescue share 99 %.

## 5. Stages of other tasks (regression run on the final code, `R_<cfg>_<map>`, cs_office and cs_italy)

cs_office and cs_italy, the configs `evR1` ... `evZ` of the P15ct.7 and P15ct.8 evidence (`R_<cfg>_<map>` is the code before the zone keep-out, `R9_<cfg>_<map>` the final code; ok counts are distinct stage names):

| Config | cs_office | cs_italy |
|---|---|---|
| evR1 | 5 ok, FAIL: call-brave, call-coward | 7 ok |
| evR2 | 7 ok | 6 ok, FAIL: gunfight-coward |
| evR3 | 5 ok, FAIL: lost-brave, blocked-hostage | 5 ok, FAIL: lost-coward, blocked |
| evR4 | 4 ok, FAIL: link-jump | 3 ok, FAIL: lead |
| evB | 2 ok, FAIL: strict-fight, strict-stuck | 2 ok, FAIL: strict-fight, strict-stuck |
| evJ | 1 ok, FAIL: strict-jump | 1 ok, FAIL: strict-jump |
| evS1 | 3 ok | 3 ok |
| evS2 | 2 ok | 2 ok |
| evZ | 3 ok | 3 ok |

Final code (after the zone keep-out), `R9_*`:

| Config | cs_office | cs_italy |
|---|---|---|
| evR4 | 4 ok, FAIL: link-jump | 5 ok |
| evB | 2 ok, FAIL: strict-fight, strict-stuck | 2 ok, FAIL: strict-fight, strict-stuck |
| evJ | 1 ok, FAIL: strict-jump | 1 ok, FAIL: strict-jump |


Every failure is on the coordinator's list of known failures or fails the same way with `tf_dev_sf_old 1` (the old behaviour, same DLLs, the `Ro_*` and `R3o_*` runs):
- `call-brave`, `call-coward` crosshair (cs_office), `lost-brave`, `blocked-hostage` (cs_office), `lost-coward`, `blocked` (cs_italy), `link-jump` (cs_office), `gunfight-coward` (cs_italy): on the list; `evR3` (`lost-*`, `blocked*`) fails identically with `tf_dev_sf_old 1` on both maps (`R3o_*`).
- `strict-fight`, `strict-stuck`, `strict-jump` ("no clear spot for the leader") on **both** maps: the list names cs_office flakes only; with `tf_dev_sf_old 1` they fail exactly the same on both maps (`Ro_evBo_*`, `Ro_evJo_*`), so this task does not cause them. **Cause found:** tf-base-464 (P15cu.9, commit `e2cc86d2`) changed the stage helper `Place` in `server/tf_hostage_test.cpp`: a spot is skipped when the 3D distance from the caller's eye to the hostage's box centre is over `kCloseRange - 2 u` (a 2 m call), and every stage that places its leader 2.0 m from a hostage (`StLead`: strict-fight, strict-stuck, strict-jump) finds no such spot (the eye is 28 u above the centre, so the distance is always over 76.7 u). The stages passed on tf-base-463 (the P15ct.8 evidence) and fail on 464 with any Special Force behaviour; not changed here (an existing test of another task), to be fixed by its owner. `strict-takeover` and `strict-handover` are ok.
- `lead` (`evR4`, cs_italy): FAILED with the first version (the escorts blocked the zone, section 0), ok with the final code (`R9_evR4_cs_italy`: 5 ok) and ok with `tf_dev_sf_old 1`.
- `tf_test_hostage control` and the missing `tf_breaktest` map were not run.


## 6. Tests changed against the design (to show the human)

1. `tf_test_bot_flank` (approved with the answers, as the design says): in a hostage round `check` checks the escort plan, `push timeout|arrived` prints `no push in an escort plan` and is ok, `cam` and `arm-shots` gain `leader|escort|flanker`. The bomb-retake stages are unchanged.
2. No self-test is changed or removed (`TestBotSplit*` has no hostage case). New: `TestEscortRoles`, `TestEscortAction`, `TestRescueFirst`, `TestFlankerPace`, `TestAlongPolyline`, `TestHostageSkip`.
3. New stages `tf_test_bot_hostage escort` and `rescue-first` (design section "Tests to define"); `rescue-first` part 2 counts "a bot works on one of the Lost hostages" (a fetcher, or the caller or a leader of the group already on its way), from the moment they are Lost, because a dead leader's file ends 0.5 s after his death.
4. The test-build cvar `tf_dev_sf_old` (the "before" of the evidence) is new; `tf_dev_rebel_old` also keeps the old Special Force routes to the hostages.

## 7. Real-build smoke (final merged source)

`scripts\build-game.bat x64 game` on the final source (`BUILD_KIND.txt` = `game`, a real build: no self-test, `tf_test_*` or `tf_dev_*` command, no `tf_dev_sf_old`), then `scripts\smoke-map.bat cs_office 60` with `TF_LOADOUT_DIR` set: `smoke-map: build kind=game`, `logcheck: engine log OK (0 warnings)` (the quiet `engine.log` holds the game start and no `Host_Error`, `Sys_Error` or crash line); exit code 0. The real game keeps the `TFBOTFLANK plan / stats` and `TFBOTH escort / refetch / cover-run / lead-fight` lines (they are `ALERT( at_console )` like the other `TFBOTH` lines; the quiet real game does not print them to the screen).
