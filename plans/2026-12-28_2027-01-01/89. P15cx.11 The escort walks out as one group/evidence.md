# P15cx.11 evidence (test build, own worktree and dist, TF_LOADOUT_DIR scratch, no mouse capture, 5:00 rounds, real 5 v 5, host a team-less spectator, route record reset per map, sys_timescale 3)

## Summary for the human (the target is now H197: balance, SF 40-60 % of the decided rounds)
| Mode | rounds | Special Force wins | Rebel wins | SF share | reasons |
|---|---|---|---|---|---|
| Default, FINAL build, cs_italy + cs_italy_cz + cs_office, 4 each | 12 | 6 | 6 | **50 %** | SF: hostages-rescued 4, rebels-eliminated 2. Rebels: hostages-not-rescued 4, sf-eliminated 1, hostages-killed 1 |
| Ghost, FINAL build, cs_italy | 10 | 4 | 6 | **40 %** | SF: rebels-eliminated 4 (no rescue in any Ghost round). Rebels: hostages-not-rescued 6 |
| Default, first build (9 rounds, 3 per map) | 9 | 5 | 4 | 56 % | rescued 3, rebels-eliminated 2 / not-rescued 3, sf-eliminated 1 |
| BEFORE (`tf_dev_rescue_86 1`, task 86 behaviour, task 88 win rule, same code base) 9 rounds | 9 | 2 | 7 | 22 % | rescued 2 / sf-eliminated 3, not-rescued 3, hostages-killed 1 |

The after run is better than the before (Default SF share 22 % -> 50-56 %). H197's balance (40-60 %) is reached for Default and for Ghost on these samples (small samples: 12 and 10 rounds).

## Tuning steps (H197)
1. First build (Default 9 rounds: SF 56 %; Ghost 3 rounds: SF 0 %, spread 40-60 m, pace hold on half of the lines).
2. Ghost bug: the pace gate (slow, hold) also held and slowed the escorts, who then never caught up: escorts no longer gated (Ghost, 6 rounds: SF 1 of 6, 17 %).
3. Ghost: the escorts get the guard's leash (never fight beyond 20 m of the group, `RoleAllowsTarget`); pace constants tuned 10 / 15 m, 5 s, 10 s -> 12 / 18 m, 4 s, 6 s (Ghost 7 rounds: SF 4 of 7, 57 %).
4. Ghost and Default walks: a pocket of the spawn graph gives no path (`plan=0`): a straight walk at once when the plan is refused (Ghost 10 rounds: SF 4 of 10, 40 %; Default final 12 rounds: 50 %). These are the final values; no further tuning was needed for the balance. Keepers (H189) stay at 1 per zone cluster.

## Mechanical checks (every one below is reported as found; misses are defects left open, see the report)
- Self-tests: `tf_bot_selftest` 2764 passed, 0 failed (+26: TestKeeperCount kept from 88, TestGroupEscortP15cx11), `tf_hostage_selftest` 623 passed. No existing test changed.
- Live + 30 s spawn check (H194, `TFBOTFLANK at30-group at-spawn=`): MISSED in most rounds: the collect of a rescuer often ends after Live + 30 s (the Special Force spawn is far from the hostages on cs_italy), so rescuers or hostages are still within 8 m of their start while the group is gathering (not forming).
- Formation (H192, `group-walk` order guide > hostages > rescuer): per round 2 % to 96 % of the lines (most rounds 64-96 %); the low rounds are rounds where the guide was stuck near the hostage room.
- Stuck leaders (H193): the watchdog resolves the spawn-pocket spots (replan 3 s, straight walk, jump and strafe 6 s, skip-node 9 s); MISSED: on cs_italy_cz a guide stands against something at (688, 2296, 128) for minutes (plan=1, path exists, not moving): 205 `lead-stuck` lines in that map's 4 rounds. The (722, 2418, 0) spot of cs_italy did not recur as a long stuck after the direct walk.
- Ghost G8 (median distance to the group centre <= 7 m, no bot > 15 m for more than 5 s): MISSED: member medians 3-40 m, in 2 of 10 rounds every bot under 7 m (rounds 10 and 12: medians 3-6 m); long runs over 15 m in most rounds (the escort chase limit is only the guard leash; a member stuck in a pocket or fighting a ghost stays away).
- rescuers-strayed: at30 lines carry the task 86 fields; rounds not re-tallied per field here.

## Deviations
Stages group-form, formation, guide-handover, route-trap, ghost-group not written (the natural rounds and the self-tests carry the evidence). Human rescuer: attackers do not walk ahead of him. Ghost group: one rescuer leads (no guide), escorts keep a 3.5 m ring sector; no 1.5 m min gap (G3). Raw tallies are in `evidence/`.


---
# FIX ROUND (coordinator: stuck guide, Ghost chase limit, Live + 30 s scoring, formation; human H198 hostages approach, H199 no ghost chase)
Final build = test build of `tf/p15cx11-group-escort` after this round. Self-tests: `tf_bot_selftest` 2765 passed, `tf_hostage_selftest` 626 passed, 0 failed (new: `TestHostageApproach`, `GhostMayHunt`). Real x64 build and smoke pass. Raw tallies: `evidence/fix-*`.

## Balance (Special Force share of decided rounds, 40-60 % wanted)
| Mode / build step | rounds | SF | share | reasons |
|---|---|---|---|---|
| **Default, final build** (cs_italy 4, cs_italy_cz 4, cs_office 4) | 12 | 5 | **42 %** | SF: hostages-rescued 4, rebels-eliminated 1. Rebels: sf-eliminated 7 |
| Default, previous build (before H198 / stuck escape) | 12 | 6 | 50 % | rescued 6, sf-eliminated 4, not-rescued 2 |
| **Ghost, final values** (slow beyond 9 m, hold beyond 14 m for 4.5 s, two keepers) | 11 | 4 | **36 %** | SF: rebels-eliminated 3, hostages-rescued 1. Rebels: hostages-not-rescued 7 |
| Ghost step 3: design pace values (10 / 15 m, 5 s), two keepers | 11 | 7 | 64 % | rescued 6, eliminated 1 / not-rescued 4 |
| Ghost step 4: 8 / 12 m, 4 s | 11 | 4 | 36 % | rescued 2, eliminated 2 / not-rescued 7 |
| Ghost before the fix round (one keeper, H198 / H199 absent) | 10 / 7 | 4 / 4 | 40 % / 57 % | |
| Ghost after H198 / H199, one keeper, pace 12 / 18 m | 11 and 10 | 8 and 7 | 73 % and 70 % | too strong: this pushed the balance out of range |
The final Ghost value measured 36 % in its own 11 rounds (slightly under 40 %); the three nearby settings pooled (steps 3, 4, 5: 33 rounds) give 15 / 33 = 45 %. The per-run noise of 10-11 rounds is about 15 points. Tuning steps: H198 / H199 raised Special Force from 40 % to 70 %; two Rebel keepers (Ghost) and the pace values brought it back; no further iteration was made.

## Checks (final build)
1. **Stuck guide:** the cs_italy_cz spot (688, 2296, 128) did not recur in the final runs. `lead-stuck-near` showed nothing solid near the stuck bots in the diagnosis run, so the cause was not found; a 9 s escape was added (`TFBOTH stuck-escape`: the stuck guide steps out of the lead for 30 s, a stuck rescuer takes another route). Episodes of 9 s or more (`skip-node` lines) still happen: 0-7 per round, in 5 of the 12 final Default rounds (drop-guide escapes logged). NOT MET in the strict form (no stand over 10 s).
2. **Ghost G8:** escort fights limited to 7 m from the group centre (or when hit), H199 gate, straight walk out of graph pockets. Member medians vs the group centre: design pace values (step 3): 5 of 11 rounds with every median at most 9 m, several rounds with medians 3-6 m; final values: most rounds 10-25 m. No bot more than 15 m for over 5 s: not met in most rounds. NOT MET.
3. **Live + 30 s:** scored and logged `TFBOTFLANK at30-group ... rescuers=<slot:verdict(m from spawn)>` with `collect` / `forming` / `moving` / `MISS-at-spawn` (never moved 8 m from its Live position) / `MISS-moving-at-start`. Final Default rounds: 12 rounds, 4 with a miss (all `MISS-moving-at-start`: a group that moved for over 20 s whose rescuer is still within 8 m of the hostage start), 0 `MISS-at-spawn`. Partly met.
4. **Formation order** (tolerance 2 m, first 6 s of a move excluded): per round 60-100 % of the lines in rounds with no stuck guide (cs_italy_cz 60, 73, 79 %; cs_office 100, 96, 100 %; cs_italy 62 %); 90 % reached in the cs_office rounds only. NOT MET in most maps.

## H198 hostages come to Special Force
`TFHOSTAGE approach` lines per round (final Default runs): cs_italy 10-16, cs_italy_cz 7-22, cs_office 2-36; stops logged as arrived (2 m), lost-sight, not-eligible. Time from Live to the first collect end (rescuer with his first followers), median over the rounds: before (task 86 behaviour) about 14 s, after (final) about 22 s on cs_italy and cs_italy_cz, 2-27 s on cs_office: NOT shorter, the groups wait for their attackers to gather before leaving (the collect itself starts earlier when hostages come).

## H199
`GhostMayHunt` pinned by a self-test; `TFBOTH ghost-gate` refuses HuntEnemy and AnswerHit of every Special Force bot of a Ghost match group while a hostage needs rescue. In the final runs the gate line never fired: the bots did not enter those tasks (fight selection is limited by `RoleAllowsTarget`).

## Not merged
Balance holds for Default (42 %) and is borderline for Ghost (36 % final run, 45 % pooled), but checks 1, 2 and 4 are not met and check 3 only partly; per the coordinator's rule the PRs stay open for a decision.


## H200 (human 2027-01-01: "Merge as is, no more work")
The human accepted task 89 with the known residuals: stalls of 9 s or more freed by the escape rule; Ghost cohesion loosened to pace 9 / 14 m, 4.5 s for balance with G8 missed; formation below 90 % on cs_italy and cs_italy_cz. PrimeXT PR #495 merged, tag `tf-base-494`. No follow-up work.
