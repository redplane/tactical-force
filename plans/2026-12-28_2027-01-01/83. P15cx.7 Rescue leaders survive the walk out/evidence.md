# 83. P15cx.7 Rescue leaders survive the walk out - evidence

PrimeXT branch `tf/p15cx7-leaders-survive` (from `tf-base-482`), 2 commits; built x64 test and real. Pre-approved ("One more fix round"): plan in `implementation-plan.md`.

## 1. Result (Default, 5:00, real 5 v 5, host a team-less spectator, 3 complete rounds on each map; before = `tf_dev_rescue_76 1` in the same build)

| | before (task 76 as merged) | after (H177-H181) |
|---|---|---|
| hostages rescued, 9 rounds | **2** (cs_italy 0, cs_italy_cz 2, cs_office 0) | **6** (2 / 2 / 2) |
| rounds won by `hostages-rescued` | **1** | **3** (cs_italy R5, cs_italy_cz R4, cs_office R4) |
| other Special Force wins | 0 | 0 |
| Rebel wins | 8 (`hostages-killed` 4, `sf-eliminated` 3, `hostages-not-rescued` 1 - cs_italy R3) | 6 (`hostages-killed` 2, `sf-eliminated` 4) |
| Ghost on cs_italy, 3 rounds | - | 0 rescued, 3 Rebel wins by `hostages-killed` |

**Target (AC7: at least 8 hostages rescued and at least 2 rescue wins in the 9 after rounds): the wins are met (3), the hostages are missed (6 of 8).** Reported as it is, no rerun to chase it. The same build with the task-76 rules rescued 2 in the same protocol (task 76's own run
rescued 7; the rounds are noise-dominated, 3 rounds per map), so the comparison that is fair is the one in the table: 2 -> 6 hostages and 1 -> 3 rescue wins, in one build.

## 2. Mechanical targets (the 9 Default after rounds, `evidence/tally_after_*.txt`)

| Target | Result |
|---|---|
| no `lead-fight ... stop=1` line (H178) | met: 0 in 125 lead-fight lines (the before run has the 2 s stop back) |
| collect at most 20 s, at most 4 task changes per hostage, no wait line, no `lead-wait in-zone` | met (0 collect lines over 20 s, at most 2 task changes, 0 wait lines) |
| `near-non-rescuer=0` at Live + 30 s | met in every round |
| `rescuers-strayed=0` at Live + 30 s (H181) | **missed in 5 of 9 rounds** (cs_italy R4, cs_italy_cz R3, R4, R5, cs_office R5); the before run has it in 2 of 9 |
| hand-over beyond 10 m seen (AC4 natural) | no hand-over happened in the after rounds: every leader that died had no Special Force member within 20 m in sight (the 20 m rule is shown by the stage) |

About the strayed rounds: in them the rescuers are 55-75 m (straight line) from their hostages at 30 s on the long way round, fighting on the route (`rescuer-leash ... action=fight`, `leash back`), so the 5 m-in-5 s gain of `RescuerAt30` fails. The flag `m_rescuerStrayed` (a
hunt task) may also have been set by the hunt task a bot still holds from before the plan took it; I could not separate the two causes in the logs. It is a miss of the design's own measure and is reported, not tuned.

## 3. Self-tests and stages

- `tf_bot_selftest`: **2661 passed, 0 failed** (2637 before; 24 new checks). `tf_hostage_selftest`: **620 passed, 0 failed**. `evidence/selftest.txt`.
- **Existing tests changed (each follows an approved decision; nothing else touched):**
  - `TestGuardRoles` (`client/tf_bot_selftest.cpp`), H177: the rows that encode task 76's two-guard rule now use `GuardsWanted76` / `RescueGuardRoles( ..., true )` (same expectations, kept) and the default-rule rows changed: 5 v 5 2/2/1 -> 2/1/2; two bots 1/1/0 -> 1/0/1; one bot and a non-leading human `dropped` 2 -> 0; a human leads 1/2/1 -> 1/1/2; 5 players 3 bots `dropped` 2 -> 1; 4 bots 2/2/0 -> 2/1/1; a big team 2/2/5 -> 2/1/6; the first two `GuardsWanted` rows keep the 76 numbers under `GuardsWanted76`.
  - `client/tf_hostage_selftest.cpp`, H179: the reach check "10 m" -> 20 m (`kHandoverReach`, with `kHandoverReach76` 10 m), and the texts of two checks (10.0 m / 10.01 m); a 15 m / 20.01 m pair added. No test pinned the 2 s leader stop.
- Stages (test build, `evidence/p15cx7_stage.cfg`, `stages_*.txt`):

| Stage | cs_italy | cs_office |
|---|---|---|
| `guards` (5 bots: 2 / 1 / 2) | ok | ok |
| `lead-under-fire` (leader with 2 followers, a Rebel 12 m ahead: he fights while leading, longest stand 0.00 s) | ok (242 fight frames) | ok (600 fight frames) |
| `handover-20` (leader killed, a Special Force bot 15 m away in sight: both hostages follow him) | no open 15 m spot in the hostage room | ok: 2 of 2 follow |
| `handover-20 wall` (15 m, behind a wall: they are Lost) | ok (the run Lost them) | ok: 0 follow, 2 Lost |

- Real build x64 succeeded; smoke on cs_italy: see the PR (`logcheck`).

## 4. Per-round table (AC1; `tally_before_*.txt`, `tally_after_*.txt`, `tally_after_ghost_cs_italy.txt`; roles rescuers/guards/attackers; states are the at30 states of the rescuers)

| Run | Round | Result | Rescued at (s) | Killed | Roles | at30 | Hand-overs (m) | Second trips | Follow sessions ended by |
|---|---|---|---|---|---|---|---|---|---|
| before cs_italy | 3 | Rebels hostages-not-rescued, 300 s | 0 | 0 | 2/2/1 | at-group x2 | - | - | leader-dead 1 |
| before cs_italy | 4 | Rebels sf-eliminated, 88 s | 0 | 1 | 2/2/1 | at-group x2 | - | - | leader-dead 5 |
| before cs_italy | 5 | Rebels hostages-killed, 66 s | 0 | 2 | 2/2/1 | at-group x2 | - | - | killed 2 |
| before cs_italy_cz | 3 | Rebels sf-eliminated, 68 s | 0 | 1 | 2/2/1 | strayed, at-group | - | - | leader-dead 1 |
| before cs_italy_cz | 4 | SF hostages-rescued, 64 s | 2 at 64, 64 | 0 | 2/2/1 | at-group x2 | - | - | run-ahead 3 |
| before cs_italy_cz | 5 | Rebels sf-eliminated, 154 s | 0 | 0 | 2/2/1 | strayed x2 | - | - | leader-dead 3 |
| before cs_office | 3 | Rebels hostages-killed, 68 s | 0 | 2 | 2/2/1 | at-group | - | - | - |
| before cs_office | 4 | Rebels hostages-killed, 65 s | 0 | 2 | 2/2/1 | at-group x2 | 7.3, 6.9 | - | taken-over 2, leader-dead 2 |
| before cs_office | 5 | Rebels hostages-killed, 55 s | 0 | 2 | 2/2/1 | at-group x2 | - | - | killed 2, leader-dead 1 |
| after cs_italy | 3 | Rebels hostages-killed, 58 s | 0 | 2 | 2/1/2 | at-group x2 | - | - | leader-dead 2 |
| after cs_italy | 4 | Rebels hostages-killed, 173 s | 0 | 2 | 2/1/2 | strayed x2 | - | - | killed 1, leader-dead 1 |
| after cs_italy | 5 | SF hostages-rescued, 121 s | 2 at 120, 121 | 1 | 2/1/2 | at-group x2 | - | two rescuers: none -> hunt | killed 1, run-ahead 3 |
| after cs_italy_cz | 3 | Rebels sf-eliminated, 75 s | 0 | 0 | 2/1/2 | strayed x2 | - | - | leader-dead 2 |
| after cs_italy_cz | 4 | SF hostages-rescued, 100 s | 2 at 98, 100 | 0 | 2/1/2 | at-group, strayed | - | - | run-ahead 4 |
| after cs_italy_cz | 5 | Rebels sf-eliminated, 94 s | 0 | 0 | 2/1/2 | strayed x2 | - | - | leader-dead 2 |
| after cs_office | 3 | Rebels sf-eliminated, 74 s | 0 | 1 | 2/1/2 | at-group x2 | - | - | killed 1, leader-dead 2 |
| after cs_office | 4 | SF hostages-rescued, 113 s | 2 at 44, 113 | 1 | 2/1/2 | at-group x2 | - | one rescuer: none -> hunt | killed 1, run-ahead 2, rescued 1 |
| after cs_office | 5 | Rebels sf-eliminated, 174 s | 0 | 1 | 2/1/2 | strayed, at-group | - | slot 11: group 0 -> 1 (fetchable 1, path 65 m) | run-ahead 4, leader-dead 4 |
| after Ghost cs_italy | 3-5 | Rebels hostages-killed, 104 / 120 / 87 s | 0 | 2 each | 2/1/2 | at-group x2 | - | - | killed 2 / 2 / 4 |

**Why the rounds without a rescue did not finish (after):** leaders died on the walk (`leader-dead` in 6 of 9 rounds, and there was no teammate within 20 m in sight to take the hostages, so no hand-over fired); the Rebels shot two hostages in 3 Default rounds and in all 3 Ghost
rounds; all Special Force were dead in 4 rounds (74-174 s). The single second trip that happened (cs_office R5) started at 65 m and did not finish. With 2 attackers instead of 1 the routes are swept better, but the ambushers of task 71 still meet the groups.

## 5. Deviations from `architecture-design.md`

- `PickNextGroup` gets the straight distance to the group as the path (no path search per rescuer per second).
- `m_rescuerStrayed` is set by a hunt task on a rescuer in the Rescue or LeadOut role; a fight beyond the leash is not counted by it (the gain test catches it).
- Stages `second-trip` and `guard-cover` are not built (the groups of a map cannot be staged); the natural rounds show `second-trip` (3 lines, 1 real trip, 3 "none -> hunt") and `guard-cover` (up to 6 per round); unit tests `TestPickCoveredRescuer`, `TestNextGroup`.
- `handover-20` in sight had no spot on cs_italy (the hostage room is closed); the office run and the wall run show the rule.
- The stage `roles` of the design is the `guards` stage (same check).
- Protocol as task 76: `mp_roundtime 0`, `tf_bot_quota 10`, host team-less spectator (`tf_test_bot_hostage host-spectator on`), `tf_dev_route_learn_reset`, one `tf_dev_round_restart`, `sys_timescale 3`, rounds with 10 players; driver `evidence/rundrv.py`, tally `evidence/tally_rescue.py` (new columns: lead-fight `stop=1`, hand-overs, second trips, guard-cover, at30 states). One protocol batch was discarded and rerun after a fix of the `strayed` flag (it counted the hunt task of the first tick); the reported batch is the only complete one on the final code.

## 6. Next lever

What the table says: leaders still die before the first zone in 6 of 9 rounds and the hostages left behind are shot. The hostages are far (55-75 m) and the way passes the Rebel ambushes; more attackers did not change that enough. Options for the human: send the rescuers after the attackers have swept
(a short wait that H174 removed), or give rescuers a shield or armour loadout, or count "rescued or led alive at 120 s" as the target instead of rescued hostages. None is coded here.
