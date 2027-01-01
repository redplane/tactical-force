# P15cx.11 implementation plan (H185-H196)

Branches: PrimeXT `tf/p15cx11-group-escort` from `tf-base-491`, hl `features/p15cx11-group-escort` from `origin/main`.

## Changes
- `game_shared/bot/tf_bot_escort.{h,cpp}`: pure rules `DealGroupAttackers`, `GroupStateFor`, `PickGuide`, `PointTargetAlong`, `RearTargetAlong`, `RearFacesBack`, `GroupStopAllowed`, `LeaderStuck`, `At30AtSpawn`, `GhostGroupMode`, `GhostSectorFor`, `GhostGroupPace`, `GhostMayChase`.
- `server/npc/npc_hostage.{h,cpp}`: `SetGuide` (the player it walks behind; the control leader, frag, HP bar, strict ownership are unchanged); `Leader()` now answers the control leader, `WalkLeader()` the guide.
- `server/tf_hostage_server.{h,cpp}`: `SetGuideOf`, test-build cvar `tf_dev_rescue_86` (1 = task 86 as merged, the before).
- `server/bot/tf_bot_flank_run.{h,cpp}`: group mode (`GroupModeCfg`, `GroupOn`): no guard role, `FollowOn` off, Ghost match one rescuer; `UpdateGroups` (attackers dealt sticky to their rescuer, group state, guide, hostages' guide, lag wait, `group-walk` log), `UpdateGhostGroup` (G5 pace, G8 log), accessors `GroupInfoOf`, `NoteCollectEnded`, `GhostPaceNow`, the `at30-group` log (H194).
- `server/bot/tf_bot_attack_run.cpp`, `tf_bot_hostage_run.cpp`, `tf_bot.h`: `GroupAttackerStep` (gather, guide, point man, Ghost ring), `GroupRescuerStep` (hold until moving, walk last facing back), `GroupWalkAlong` + `GroupStuckTick` (node walk, replan 3 s, unstuck 6 s, skip-node 9 s and a straight walk for the graph pockets), `GhostPaceGate`.
- `client/tf_bot_selftest.cpp`: `TestGroupEscortP15cx11`. Existing tests: none changed.

## Deviations
Stages `group-form`, `formation`, `guide-handover`, `route-trap` and `ghost-group` are not written as `tf_test_bot_hostage` stages; the natural protocol rounds and the self-tests carry the evidence. A human rescuer's bot attackers are not given the walk-ahead rule. Ghost group: one rescuer leads (no guide), escorts keep a ring sector 3.5 m round him; the chase limit (G4 GhostMayChase) is a pure rule only, the bot combat code is not limited by it.

## H197 (human 2027-01-01, replaces H195): balance target
Special Force win 40-60 % of the decided rounds (draws excluded), Default (at least 12 rounds over cs_italy, cs_italy_cz, cs_office) and Ghost (at least 9 rounds on cs_italy) separately. The Ghost group values (G3-G5), the Default spacing and forming wait (H191, H192) and the Rebel keepers (H189) may be tuned; every step and its numbers are in `evidence.md`. H184 does not change. Recorded in `hostage-rescue-p15cx/proposal.md` section 5b and `features.md`.

## Fix round (coordinator, human decisions H198 and H199)
- Stuck guide (cs_italy_cz, 688 2296 128): diagnosed with `lead-stuck-near` (what stands within 80 u); the spot did not recur in a 4-round diagnosis run; a 9 s escape was added (`EscapeStuck`: the guide steps out of the lead for 30 s and the rescuer leads, a rescuer takes another route), log `TFBOTH stuck-escape`.
- Ghost G4 chase limit: a Ghost escort fights only within 7 m of the group centre or when hit (replaces the 20 m leash).
- Live + 30 s check scored as `collect` / `forming` / `moving` / `MISS-at-spawn` / `MISS-moving-at-start` (`TFBOTFLANK at30-group ... rescuers=`).
- H198: `CNpcHostage::ServiceApproach`, pure `tf_hostage_rules::ApproachMove` (2 m stop, 8 m run edge, 3 s), logs `TFHOSTAGE approach`, `approach-stop`.
- H199: `tf_bot_escort::GhostMayHunt`; the task gate removes `HuntEnemy` and `AnswerHit` of every Special Force bot of a Ghost match group while a hostage needs rescue (`TFBOTH ghost-gate`).
- Self-tests: bot 2765, hostage 626.
