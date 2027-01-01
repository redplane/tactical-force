# 83. P15cx.7 Rescue leaders survive the walk out - implementation plan

Human pre-approval ("Do it", four changes approved, "One more fix round"): written and implemented in one go, following `architecture-design.md`.

## Branches
- PrimeXT `tf/p15cx7-leaders-survive` from `tf-base-482` (rebase onto the latest `tf-base-N` before tagging; P15cz may merge meanwhile), PR into `master`, merge, next free tag.
- hl `features/p15cx7-leaders-survive` from `main` (this folder, `evidence.md`, `evidence/`, the `game/primext` gitlink; merge `main`, keep the newer tag).

## Changes (PrimeXT)
- `game_shared/bot/tf_bot_escort.{h,cpp}`: `GuardsWanted` (H177), `GuardsWanted76`, `RescueGuardRoles( ..., rescue76 )`, `PickCoveredRescuer`, `LeaderStopsForFight`, `GroupDone`, `PickNextGroup`, `RescuerAt30`, `At30StateName`.
- `game_shared/tf_hostage_follow.{h,cpp}`: `kHandoverReach` 20 m, `kHandoverReach76` 10 m, `PickHandover( c, n, reach )`.
- `server/tf_hostage_server.{h,cpp}`: `Rescue76()`, test cvar `tf_dev_rescue_76` (registered in `tf_bot_hostage_test.cpp`).
- `server/npc/npc_hostage.cpp`: `TryHandover` uses the reach (20 m, 10 m with `Rescue76`), for every leader, bot or human.
- `server/bot/tf_bot_escort_run.cpp`: `LeadFightMove` never stops (H178); `lead-fight` log gains `moved=`.
- `server/bot/tf_bot_flank_run.cpp`: the roles use the H177 count; the single guard is bound to the rescuer who needs him (`guard-cover`, 2 s, 5 s hold); an attacker or guard that a hand-over gave hostages becomes a rescuer (`handover-role`); the second trip (`second-trip`, H180) replaces the regroup in the new mode; `at25` / `at30` with `state=` and `rescuers-strayed` (H181).
- `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot.h`: `m_rescuerStrayed` (a rescuer that ran a hunt task), accessors.
- Tests: `client/tf_bot_selftest.cpp`, `client/tf_hostage_selftest.cpp`, stages in `server/bot/tf_bot_hostage_test.cpp` (`lead-under-fire`, `handover-20 [wall]`).

## Deviations (planned)
- `PickNextGroup` gets the straight distance as the path (no path search per second).
- "Strayed" is a hunt task pushed for a rescuer since Live (a fight beyond the leash that the bot was hit into is self-defence and does not count).
- Stages `second-trip` and `guard-cover` are shown by the natural rounds' `second-trip` / `guard-cover` lines and the unit tests (the groups of a map cannot be staged).

## Existing tests changed (follow decisions H177 and H179; each with its reason in `evidence.md`)
`TestGuardRoles` (client) rows that encode the 2-guard rule; `client/tf_hostage_selftest.cpp`: the hand-over reach check (10 m -> 20 m) and two message texts.
No other test changed.

## Database, environment, FGD
None; test-build cvar `tf_dev_rescue_76`.
