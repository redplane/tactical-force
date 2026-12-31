# 71. P15cx.3 Rebel bots ambush the escort routes - implementation plan

Pre-approved by the human ("Do it, I care about the final result", 2027-01-01): implemented without a stop for approval. Decisions H141, H143, H155, H156, H158 (`hostage-rescue-p15cx/proposal.md`).

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15cx3-rebel-ambush` from `tf-base-475`, PR into `master`, tag the next free `tf-base-N` (task 69 may take it first: fetch, rebase, take the next number).
- `hl`: branch `features/p15cx3-rebel-ambush` from `main`: `content/tactical-force/data/bots/chat.json` (group `zone-alarm`), this task folder (description and design from the main checkout unchanged, plan, evidence), the `game/primext` gitlink bump (tf-base-480; the PrimeXT PR is #481).

## Changes (PrimeXT)

- New pure rules (both DLLs): `game_shared/bot/tf_bot_route_ambush.{h,cpp}` (`SpotScore`, `SpotPreferred`, `DealAmbushers`, `UsefulRangeU`, `AmbushHoldsFire`, `AlarmRaised`, `AlarmAnswerers`, `PickAnswerers`, `AlarmStillOn`).
- `game_shared/bot/tf_bot_hostage.{h,cpp}` (`RebelGoalIn::ambusher`, `IsHostageRole`), `tf_bot_types.h` (`Role::Ambush`), `tf_bot_vip.cpp` (role name), `tf_bot_fire_hold.{h,cpp}` (`HoldWhy::Ambush`), `tf_bot_chat.{h,cpp}` (`PlanZoneAlarm`, group `zone-alarm`),
  `tf_bot_flank.{h,cpp}` (`kHostageRelaxedShare`, a `maxShare` argument on `RoutesDistinct` / `RoutesDistinctMiddle`).
- Server: new `server/bot/tf_bot_route_ambush_server.{h,cpp}` (the routes watched: every escort candidate and, on an unswapped map, the approach routes; the spots), `tf_bot_routes.{h,cpp}` (`FindOptions::maxShare`), `tf_bot_escort_routes.cpp`
  (the second search with 50 % when a hostage map found one route), `tf_bot_team.{h,cpp}` (the ambush split, the join, the alarm board, accessors), `tf_bot_hostage_run.cpp` (`Role::Ambush`, the goal, `SeenSfLeader`), `tf_bot_mission_run.cpp` (`AmbushCampStep`),
  `tf_bot_brain.cpp` (the fire gate), `tf_bot.h`.
- Test build: cvar `tf_dev_rebel_split 1` = the P15cv.5 holders and hunters (the "before"); stages `ambush-spots`, `ambush-fire far|near|selfdef`, `ambush-fire-check`, `ambush-hostage`(-check), `zone-alarm [nolead]`, `zone-alarm-check`, `zone-alarm-end` of `tf_test_bot_hostage`.

## Tests

- `tf_bot_selftest` (client): `TestAmbushSpotScore`, `TestDealAmbushers`, `TestAmbushFireGate`, `TestZoneAlarm`, `TestRebelAmbusherGoal`, `TestRelaxedShare`; the chat-file test covers the new `zone-alarm` group. The P15cv.5 tests are unchanged (the old split stays behind `tf_dev_rebel_split 1` and in a Ghost match).
- Server stages and natural rounds: see `evidence.md`.

## Existing tests touched

None changed.

## Database / environment

No database, no new environment variables. FGD: no weapon is added.
