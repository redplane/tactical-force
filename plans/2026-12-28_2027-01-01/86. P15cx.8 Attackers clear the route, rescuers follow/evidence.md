# 86. P15cx.8 Attackers clear the route, rescuers follow - evidence

PrimeXT branch `tf/p15cx8-clear-then-follow` (from `tf-base-483`). Pre-approved; plan in `implementation-plan.md`.

## 1. Result (Default, 5:00, real 5 v 5, host a team-less spectator, 3 complete rounds per map; before = `tf_dev_rescue_83 1` in the same build)

| | before (task 83 as merged) | after (H182) |
|---|---|---|
| hostages rescued, 9 rounds | **7** (cs_italy 1, cs_italy_cz 4, cs_office 2) | **4** (2 / 2 / 0) |
| rounds won by `hostages-rescued` | **3** | **1** |
| Ghost on cs_italy, 3 rounds | - | 2 rescued, 1 rescue win, 2 Rebel wins by `hostages-killed` |

**Target (AC5: at least 8 hostages and at least 2 rescue wins in the 9 after rounds): missed on both counts (4 and 1), and it is worse than the before in the same build (7 and 3).**
The human decides (H52). Honest reading of the logs: the rule does what it says, but it makes the lead slower and the 5:00 clock ends rounds that used to end by rescue; with the attackers sent onto the route they also die there (cs_italy_cz R3: both clearers dead within 20 s of being sent, the leader then waited behind a front that no longer existed).

## 2. Mechanical targets (9 Default after rounds, `evidence/tally_after_*.txt`)

| Target | Result |
|---|---|
| `rescuers-strayed=0` at Live + 30 s (AC4) | **met in all 9 rounds** (before: 3 of 9 rounds had a rescuer `strayed`; task 83's own run 5 of 9) |
| never ahead of the front except a logged go-alone (AC2) | **met**: 0 walk lines with `my` beyond the running front in 9 rounds; go-alone only `why=last-alive` (cs_italy R3, R4; cs_office R3, R5) |
| `lead-fight stop=1` (H178), task 76 / 83 mechanics (collect limits, no wait line except the H182 hold, H177 roles 2/1/2) | met |
| gaps: rescuer to the front on walk lines (min / median / max, m) | cs_italy R3 75 / 107 / 156, R4 9 / 80 / 85, R5 9 / 95 / 179; cs_italy_cz 16 / 16 / 104, 13 / 28 / 119, 10 / 19 / 30; cs_office 9 / 15 / 32, 8 / 22 / 33, 10 / 14 / 59 |
| clearers (`clearer ... hold` at > 30 m ahead) | logged (`TFBOTH clearer`); the big gaps are leaders still walking up to the front while the clearers held 30+ m ahead |

The cause of `rescuers-strayed` (design, confirmed in the logs): `hunt`, `answer` and long `cover` tasks pushed by the general brain reached rescuers; the `rescuer-gate` removes them (`TFBOTH rescuer-gate refused=hunt|answer|cover-cut`: 1-19 per round) and a rescuer on his way to the hostages shoots while walking.

## 3. Tests

- `tf_bot_selftest`: **2683 passed, 0 failed** (2661 before; 22 new checks in `TestFrontAlong`, `TestRescuerFollow`, `TestClearerHolds`, `TestDealClearers`, `TestFrontStalledAt30`). **No existing test changed.**
- Stage `follow-kill` (cs_italy, `evidence/stages_cs_italy.txt`): ok: the attackers killed, the leader alive, his guard clearing (`clearers ... why=guard`), his `follow` lines `hold` (no clearer) or `alone why=last-alive`. The stages `follow-front`, `follow-stall`, `rescuer-gate` of the design are shown by the natural rounds' `follow`, `clearers` and `rescuer-gate` lines (above) instead; the cs_office stage run was not made.
- Real build x64 succeeded; smoke: see the PR (`logcheck`).

## 4. Per-round table (`tally_before_*`, `tally_after_*`; at30 states of the rescuers; gap = rescuer to the front on walk lines / hold lines)

| Run | Round | Result | Rescued at (s) | Killed | at30 | Gap m (min/median/max) / holds | Follow sessions ended by |
|---|---|---|---|---|---|---|---|
| before cs_italy | 3 | SF rebels-eliminated, 56 s | 0 | 0 | at-group x2 | - | - |
| before cs_italy | 4 | Rebels not-rescued, 300 s | 1 at 156 | 0 | at-group, strayed | - | run-ahead 1 |
| before cs_italy | 5 | SF rebels-eliminated, 227 s | 0 | 0 | strayed x2 | - | leader-dead 2, run-ahead 2 |
| before cs_italy_cz | 3 | SF hostages-rescued, 84 s | 2 at 81, 84 | 0 | at-group x2 | - | run-ahead 2 |
| before cs_italy_cz | 4 | Rebels hostages-killed, 58 s | 0 | 2 | at-group, strayed | - | - |
| before cs_italy_cz | 5 | SF hostages-rescued, 90 s | 2 at 78, 90 | 0 | at-group x2 | - | run-ahead 5 |
| before cs_office | 3 | Rebels hostages-killed, 51 s | 0 | 2 | at-group x2 | - | taken-over 2, killed 2 |
| before cs_office | 4 | SF hostages-rescued, 187 s | 2 at 113, 187 | 1 | at-group x2 | - | run-ahead 2, leader-dead 1 |
| before cs_office | 5 | Rebels not-rescued, 300 s | 0 | 1 | at-group x2 | - | leader-dead 4 |
| after cs_italy | 3 | Rebels sf-eliminated, 82 s | 0 | 1 | at-group x2 | 75/107/156 / 0 | leader-dead 3, killed 1 |
| after cs_italy | 4 | SF hostages-rescued, 296 s | 2 at 96, 296 | 1 | at-group x2 | 9/80/85 / 2 | leader-dead 2, run-ahead 3 |
| after cs_italy | 5 | Rebels not-rescued, 300 s | 0 | 0 | at-group x2 | 9/95/179 / 194 | - |
| after cs_italy_cz | 3 | Rebels not-rescued, 300 s | 0 | 0 | held, at-group | 16/16/104 / 140 | - |
| after cs_italy_cz | 4 | Rebels not-rescued, 300 s | 1 at 94 | 1 | at-group x2 | 13/28/119 / 110 | killed 1, run-ahead 1 |
| after cs_italy_cz | 5 | Rebels not-rescued, 300 s | 1 at 80 | 0 | at-group x2 | 10/19/30 / 3 | run-ahead 2 |
| after cs_office | 3 | Rebels hostages-killed, 102 s | 0 | 2 | held x2 | 9/15/32 / 51 | leader-dead 3, killed 1 |
| after cs_office | 4 | Rebels hostages-killed, 40 s | 0 | 2 | held x2 | 8/22/33 / 11 | taken-over 2, leader-dead 2 |
| after cs_office | 5 | Rebels hostages-killed, 116 s | 0 | 2 | held x2 | 10/14/59 / 79 | leader-dead 2 |
| after Ghost cs_italy | 3 | SF hostages-rescued, 225 s | 2 at 224, 225 | 0 | at-group x2 | 8/26/147 / 33 | run-ahead 1, rescued 2 |
| after Ghost cs_italy | 4 | Rebels hostages-killed, 82 s | 0 | 2 | at-group x2 | 9/78/172 / 0 | killed 2 |
| after Ghost cs_italy | 5 | Rebels hostages-killed, 122 s | 0 | 2 | at-group x2 | 11/95/197 / 0 | killed 2 |

Leader deaths before the first zone: after, 5 of 9 rounds have `leader-dead` (cs_italy R3 3, R4 2; cs_office R3 3, R4 2, R5 2); no hand-over fired in any after round (no teammate within 20 m in sight when a leader fell). Why the rounds did not finish: cs_italy R5 and cs_italy_cz R3-R5 were on the clock
(the leader held behind a front for 110-194 hold lines, 220-390 s of a 300 s round, or walked behind clearers that held far ahead); cs_office: the Rebels shot two hostages at 40-116 s and both rescuers were `held` behind a front at 30 s; cs_italy R3: all Special Force dead at 82 s.

## 5. Deviations and additions

- No `borrow` of a free rescuer as clearer (C4): with no attacker and no guard the rescuer holds. **Added:** when no attacker, guard or human is alive for 20 s, the rescuers go (`move=alone why=no-clearer-left`), otherwise two rescuers with no clearer wait for each other for the whole round.
- The clearer request after a stall is the guard joining the clearers (every attacker already clears for a leader).
- A rescuer who leads on the same route as another rescuer treats that rescuer's guard as a clearer (its marks are on his route).
- A leader still stood at one place of the route for minutes in 2 rounds (cs_italy_cz R3 at 7.6 m, `rescuer-walk` with the same position): this old trap (along 28 m in task 83's logs) is not caused by H182 and not fixed here.
- Stages: see section 3; the cs_office stage run and the `follow-front`, `follow-stall`, `rescuer-gate` stages were not built.

## 6. Next lever

The measurements say H182 as designed reduces rescues in a 5:00 round: the lead is slower (holds and a front that moves in bursts), the clearers are killed on the route, and the leader's stall on the route continues. Options for the human: revert H182 (the code is behind `tf_dev_rescue_83` in the test build only; a revert of the PrimeXT commit is a clean `git revert`),
or keep H182 and (a) let the rescuer walk when the front is older than 20 s instead of holding, (b) give the clearers a longer leash behind the front, (c) fix the route trap at 7-28 m first.
