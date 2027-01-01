# 76. P15cx.6 Rescuers lead the hostages out - evidence

Branch `tf/p15cx6-rescuers-lead-out` in `redplane/PrimeXT` (from `tf-base-481`), one commit; built on x64, test build (`scripts\build-game.bat x64 test`) and real build (`scripts\build-game.bat x64`).
Human pre-approval ("Do it, I care about the final result"): plan written and implemented in one go (`implementation-plan.md`).

## 1. Result in one table (Default, 5:00 clock, real 5 v 5 of bots, the host a team-less spectator, 3 complete rounds per map)

| | before (`tf_dev_rescue_old 1` = tasks 69-72 as merged) | after (final code) |
|---|---|---|
| hostages rescued, 9 rounds | **6** (cs_italy 2, cs_italy_cz 3, cs_office 1) | **7** (cs_italy 0, cs_italy_cz 5, cs_office 2) |
| rounds won by `hostages-rescued` | **2** (cs_italy R3, cs_italy_cz R3) | **3** (cs_italy_cz R3 and R5, cs_office R4) |
| other Special Force wins | 3 by elimination | 0 |
| Rebel wins | 4 (1 `sf-eliminated`, 3 `hostages-not-rescued`) | 6 (3 `hostages-killed`, 2 `sf-eliminated`, 1 `hostages-not-rescued`) |
| Ghost on cs_italy, 3 rounds (after only) | - | 0 rescued, 1 Special Force win (elimination), 2 Rebel wins by `hostages-killed` |

**The rescue target of the design (at least 8 hostages rescued in the 9 rounds and at least 2 rounds won by rescue): the second half is met (3 wins), the first half is missed by one (7 of 8).**
Per the instruction it is reported as it is, no rerun to chase it. Per-round reasons are in section 4; the next lever is in section 6.
The numbers of 9 rounds are noise-dominated (the first two complete "after" batches of the same design, taken before two measurement defects were fixed, gave 5 hostages / 2 wins and 1 hostage / 0 wins, section 5).

## 2. Mechanical targets of the design (every "after" round)

| Target | Result (9 Default rounds, `evidence/tally_after_*.txt`) |
|---|---|
| no collect longer than 20 s from the first follower to `collect-end` | met: 0 collect lines over 20 s; the longest, 8.1 s, ended by the cap (`collect-end why=cap`) |
| at most 4 collect task changes per hostage | met: the most is 3 (`TFBOTH task` with followers, per rescuer and hostage) |
| no `rescuer-wait`, no `why=waited` | met: 0 lines; every route pick is `why=best` or `why=switched` |
| every lead that reaches a zone with followers ends with every follower rescued, no `lead-wait in-zone` over 5 s | met: no `lead-wait in-zone` line at all; the natural rounds never needed `lead-through` (every rescue was the leader entering the zone or the P15cx.1 run-ahead); the stage shows it (section 3) |
| `near-non-rescuer=0` at Live + 30 s (guards counted with the rescuers) | met: 0 in the 8 rounds that lasted 30 s (cs_office R5 ended at 26 s) |
| `rescuers-far=0` at Live + 30 s (every living bot rescuer within 15 m of his hostage group) | **missed in 2 of the 8 rounds**: cs_italy R3 (both rescuers 22.7 and 24.6 m away) and cs_italy_cz R4 (one rescuer 49.6 m away) |

The two misses are not rescuers that left: the log shows them walking to the hostages (`goto`, no hunt, `leash` lines) on a long way round. In both rounds the hostages are 12 to 19 m away in a straight
line and 35 to 50 m away by path (`TFBOTH candidates ... straight/path`, e.g. `105:656/1466`), and the cs_italy_cz rescuer was in a fight on the way (`rescuer-leash ... action=fight`, `leash back`). The
round layout (hostage rooms on another floor) decides this; no rule of this task can put a rescuer within 15 m in 30 s there. It is a defect of the target, not fixed in code: a 30 s "within 15 m" test
asks the layout, not the bot. I propose the architect replaces it with "within 15 m of the group or walking to it (no hunt, no fight beyond the leash)". The before runs show the same layout effect in
their spawn sets (their cs_italy rounds got rescuers within 10 m because of which spawn the round used).

## 3. Self-tests and stages

- `tf_bot_selftest` (client, test build): **2637 passed, 0 failed** (tf-base-481 had 2570; 67 new checks in `TestCollectRing`, `TestDecideHostageTaskCollect`, `TestCallFromStall`, `TestFileThroughZone`, `TestGuardRoles`, `TestRescuerLeash`, `TestPickRescueRouteNow`).
- **Existing tests: none changed.** `TestDecideHostageTask` keeps every expectation: the old rule stays behind `HostageSelfIn::newRules = false` (default), so H176's permission was not needed. `TestPickRescueRoute`, `TestRescueRoles`: unchanged.
- Stages (`scripts\run.bat`, test build, `evidence/p15cx6_stage4.cfg`, one run per map, `TFBOTHTEST` lines):

| Stage | cs_italy | cs_italy_cz | cs_office |
|---|---|---|---|
| `guards` (rescuers / guards / attackers = 2 / 2 / 1 as `RescueGuardRoles` says) | ok | ok | ok |
| `zone-through` (leader at the zone middle, 4 followers 2.6 - 5.9 m behind in file, 128 u box on the two italy maps) | ok: 3 of 4 rescued, `lead-through` used | ok: 4 of 4 | ok: 4 of 4 |
| `zone-through fire` (a Rebel bot 12 m off fires at him, so the run-ahead is unsafe) | ok: 4 of 4 | ok: 4 of 4 | ok: 4 of 4 |
| `stall-call` (rescuer frozen 6 m from an unled hostage in sight: stall call within 5 s, the roll logged as `TFBOTH call`) | ok (1 call) | ok (1 call) | first run FAIL (a teammate stood 1.7 m from the hostage: the body blocks the sight trace, 0 calls, as designed); a second run ok (2 calls) |
| `guards-kill` (a rescuer with a guard is killed: the guard is a rescuer at once, `rescuer-replace ... from=guard after=0.0`) | ok | ok | ok |
| `route-force unsafe` (every route Unsafe at the collect end: `rescuer-route ... state=unsafe why=best` at once, no wait line) | ok (5 picks `state=unsafe why=best`, 0 wait lines) | no pick made in the forced window | no pick made in the forced window |

(All stage runs are on the final code. The `zone-through` round ends at 2 of 4 rescued (half the hostages), so the check counts at least 2; on cs_italy the first run rescued 3, the run-ahead and the walk-through together.)
- Real build smoke (`scripts\smoke-map.bat cs_italy 40`, `TF_LOADOUT_DIR` scratch): `logcheck: engine log OK (0 warnings)`. The batch's one real-build smoke is task 73's.

## 4. Per-round table (AC1 and AC10; `evidence/tally_before_*.txt`, `tally_after_*.txt`, `tally_after_ghost_cs_italy.txt`, script `evidence/tally_rescue.py`)

"rescued (leader n, alone m)": the `TFHOSTAGE rescued` line names the last leader; a hostage that ran ahead to the zone (P15cx.1) still names him. Times are round time of each rescue.

| Run | Round | Result | Rescued at | Hostages killed | Roles | Follow sessions ended by |
|---|---|---|---|---|---|---|
| before cs_italy | 3 | SF by hostages-rescued, 100 s | 2 at 100, 100 s | 0 | 2 resc, 3 att | run-ahead 4 |
| before cs_italy | 4 | SF by rebels-eliminated, 147 s | 0 | 1 | 2 resc, 3 att | leader-dead 2, killed 1, taken-over 2 |
| before cs_italy | 5 | Rebels by sf-eliminated, 79 s | 0 | 0 | 2 resc, 3 att | leader-dead 4, taken-over 2 |
| before cs_italy_cz | 3 | SF by hostages-rescued, 252 s | 2 at 250, 252 s | 0 | 2 resc, 3 att | taken-over 3, leader-dead 2, run-ahead 4 |
| before cs_italy_cz | 4 | SF by rebels-eliminated, 185 s | 1 at 152 s | 1 | 2 resc, 3 att | killed 1, run-ahead 1 |
| before cs_italy_cz | 5 | SF by rebels-eliminated, 47 s | 0 | 0 | 2 resc, 3 att | - |
| before cs_office | 3 | Rebels by hostages-not-rescued, 300 s | 0 | 1 | 2 resc, 3 att | leader-dead 1, killed 1 |
| before cs_office | 4 | Rebels by hostages-not-rescued, 300 s | 1 at 104 s | 0 | 2 resc, 3 att | run-ahead 6, rescued 1 |
| before cs_office | 5 | Rebels by hostages-not-rescued, 300 s | 0 | 1 | 2 resc, 3 att | leader-dead 4 |
| after cs_italy | 3 | Rebels by hostages-killed, 86 s | 0 | 2 (at 86 s) | 2 resc, 2 guards, 1 att | leader-dead 2 |
| after cs_italy | 4 | Rebels by sf-eliminated, 130 s | 0 | 0 | same | leader-dead 2 |
| after cs_italy | 5 | Rebels by hostages-killed, 76 s | 0 | 2 (72, 76 s) | same | leader-dead 2 |
| after cs_italy_cz | 3 | SF by hostages-rescued, 77 s | 2 at 74, 77 s | 0 | same | taken-over 2, leader-dead 1, run-ahead 4 |
| after cs_italy_cz | 4 | Rebels by hostages-not-rescued, 300 s | 1 at 62 s | 1 (76 s) | same | run-ahead 2, killed 1 |
| after cs_italy_cz | 5 | SF by hostages-rescued, 107 s | 2 at 60, 107 s | 1 (45 s) | same | killed 1, run-ahead 4 |
| after cs_office | 3 | Rebels by sf-eliminated, 47 s | 0 | 0 | same | taken-over 2, leader-dead 4 |
| after cs_office | 4 | SF by hostages-rescued, 139 s | 2 at 126, 139 s | 1 (121 s) | same | run-ahead 6 |
| after cs_office | 5 | Rebels by hostages-killed, 26 s | 0 | 2 (24, 26 s) | same | taken-over 2, killed 1, leader-dead 2 |
| after Ghost cs_italy | 3 | Rebels by hostages-killed, 74 s | 0 | 2 | same | killed 2 |
| after Ghost cs_italy | 4 | SF by rebels-eliminated, 62 s | 0 | 0 | same | - |
| after Ghost cs_italy | 5 | Rebels by hostages-killed, 124 s | 0 | 2 (120, 124 s) | same | run-ahead 1, killed 1 |

**Why the rounds without a rescue did not finish (after):** the leader died on the walk or the hostages were shot before he had them out. cs_italy R3 and R5: two rescuers led one hostage each and both leaders died (`leader-dead 2`), the Rebels
shot two hostages (72-86 s). cs_italy R4: both leaders died, all Special Force dead at 130 s. cs_italy_cz R4: one hostage rescued at 62 s, one shot at 76 s, the other two not brought out before the clock (300 s; `rescuer-leash fight 20`, `leash back 19`: the guards and
rescuer fought at the hostage spot for minutes). cs_office R3: all Special Force dead at 47 s (`leader-dead 4`); R5: two hostages shot at 24-26 s, before the rescuers arrived. Ghost: the ghosts shot the hostages (2 of 3 rounds). The leader's death on the
walk (C3 of the diagnosis) is the largest cause in 5 of the 7 lost Default rounds.

Other facts behind the table:
- `collect-end` is nearly always `why=none-left` with 1 follower: the four hostages of cs_italy and cs_italy_cz start in different rooms and floors, so no other hostage is within 8 m of path of the rescuer (fix 1 measures the ring in metres of path; the cost the search returns is
  two to three times the metres and kept even near hostages out: fixed during the runs, section 5). The rest is "the second rescuer's or a later trip's" as designed.
- Round 1 of every run is the join round of the bots and a dev restart (`tf_dev_round_restart`) follows; only rounds that started with 10 players count (`--skip`, the tally's `players >= 10`).
- The Special Force spawn set of each round number is the same in the before and after runs (same spawn positions per round index, `TFTEAM spawn` lines), the hostage start positions are not.

## 5. Protocol, and what was found while measuring

Protocol (`evidence/rundrv.py`, `p15cx6_nat.cfg` / `p15cx6_before.cfg`, `runfinal.sh`): test build, own worktree and dist (`D:\big-projects\hl-p15cx2`), `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `mp_roundtime 0` (5:00), `tf_bot_quota 10`,
the host a team-less spectator (`tf_test_bot_hostage host-spectator on`: the test build kills him and sets `m_tfTeam` Unassigned; without it the game puts him on the Rebels), `tf_dev_route_learn_reset` at the start, `tf_dev_round_restart` once the ten bots are in, `sys_timescale 3`
(game time is exact, the run is shorter), the driver stops after 3 complete rounds with 10 players and ends the game process of this worktree only. A driver retry exists for a GPU driver crash (one occurred in a stage run, `nvwgf2umx`, not the game).

The "after" protocol was run three times on three builds of the same design; the two superseded batches are kept (`evidence/tally_superseded1_*`, `tally_superseded2_*`) and are not the result:
1. first batch (before the stall and the unreachable clock were made consistent): 5 hostages / 2 rescue wins. A leader stood 150 s at 28 m of cs_italy's route (`rescuer-walk along=27.8` x53); the old code showed the same stall (45 s in the task-71 logs) -> the route walk now aims 20 / 30 m ahead after 8 / 16 s without progress (as the attacker's sweep does).
   Also found: a rescuer stood 2.9 m from a cowering hostage and made 32 stall calls in 220 s (`result=none-cowering`) -> a cowering hostage is never called from a distance, not twice within 30 s after a failed call, and the stall time counts toward the give-up clock.
2. second batch (after those): 1 hostage / 0 wins. Reading its logs showed `collect-end ... since-first=0.0` in almost every lead: the collect ring compared metres with the search cost (2-3 x the metres) -> the path length kept per hostage is now the walked length.
3. third batch (final code): the result of section 1.
These are defect fixes found by reading the logs, not tuning to the number.

## 6. Deviations from `architecture-design.md`, and the next lever

- `InCollectRing`: the path may be at most `2 x straight + 2 m` (design: `2 x straight`): a node-to-node path of a hostage 2-3 m away is a little longer than the line.
- `PickRescueRouteNow` skips an Unsafe route while another route is not Unsafe (design: the best value whatever the state): with every route Unsafe it still leaves at once on the best value (stage `route-force unsafe`).
- The task change with followers still clears the follower path when the collect target changes (design: keep the lead plan): not needed once the target is kept.
- Stages: the design's `rescuer-leash` and `collect-thrash` stages are not built as stages (a staged Rebel that shoots the rescuer makes every fight "a hit" and proves nothing about the leash); the leash is shown by the natural rounds' `rescuer-leash` / `leash back` lines (ignore 0-7, fight 0-20 per round) and
  `TestRescuerLeash`, the collect by `collect` / `collect-end` lines (max 3 task changes, cap 8.1 s) and `TestDecideHostageTaskCollect`. The design's `rescuer-wait` stage of task 70 is not in the tree.
- Extra code beyond the design (section 5): the rescuer's route walk aims further ahead while it stalls; the stall test and the give-up clock use one consistent metric; a cowering hostage is not called from a distance; the ring uses path metres; stage `host-spectator`, `poslog`.
- `tf_dev_rescue_old 1` keeps tasks 69-72 as merged except that `TFBOTH rescuer-walk` and `TFBOTFLANK at30` carry new fields (logs only); the test-build cvar is registered in `tf_bot_hostage_test.cpp`.

Next lever (not decided, the diagnosis' fix 8, and what the table says): **the leaders die on the walk** (5 of 7 lost rounds) and the Rebels shoot the hostages that stay behind. With 2 guards and 1 attacker in a 5 v 5 the routes are swept by one bot; the Rebel ambushers of task 71 meet the group first.
Options for the human: a wider hand-over radius (H104), fewer stops for the leader's fights (H111), or one guard fewer and one attacker more (H175's defaults). No code for any of them is in this PR.
