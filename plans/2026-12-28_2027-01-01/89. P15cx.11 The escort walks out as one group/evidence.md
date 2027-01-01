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
