# P15cr.5 implementation plan (developer, 2026-12-29)

Approved under the human's standing authorisation of 2026-12-29 ("Go ahead and I only care about the final result"); written for the record, not a stop.

Branches: fork `tf/p15cr5-zombie-type-menus` from `tf-base-436`, then master (task 29, tf-base-437) merged in before the tag; hl `features/p15cr5-zombie-type-menus` (gitlink bump + plans + evidence).

## Changes (fork, all under game/primext)
- `game_shared/tf_create_server.{h,cpp}`: `GameForm::zombieType`, `GamePlan::zombieType`, `ZombieTypeRowShown`; `PlanGame` always fills `tf_zombie_type` (classic for a non-Zombie form).
- `menu/tf_create_server_menu.cpp`: the Zombie type row (switch, label, `ui_tf_cs_zombie_type`, `LayoutRows` / `ApplyZombieRow`, pitch 36 while shown), state line, `tf_dev_createserver zombietype`, click target, start log.
- `game_shared/tf_map_vote.{h,cpp}`: `kZombieKinds`, `kMaxPlayStageOptions` (`MaxOptionsFor( Play )` 8), `PlayContext` / `ParsePlayContext`, `PlayVoterDone`, `TallyZombieKind`, `ZombieKindWhyName`, `PlayLabel`, `WithPlayLabel` / `SplitPlayLabel`.
- `server/tf_map_vote_server.{h,cpp}`: Play options plus kinds, kind picks in `TryVote` (refusal `no-zombie`), early close by `PlayVoterDone`, the kind tally in `Close`, labels in the Map and Show contexts, `Outcome::zombieTypeVote`, test stages (`zombie-kind`, `check zombie`, `status`).
- `server/gamerules/multiplay_gamerules.cpp`, `gamerules.h`: `ChangeLevel( ..., zombieTypeVote )` sets the one-shot `tf_zombie_type_vote`.
- `menu/tf_vote_menu.cpp`: the kind row under the Zombie tile (visible after Zombie is picked), picks from the packed `myVote`, hint, Show context label.
- `game_shared/tf_handshake.{h,cpp}`, `server/tf_handshake_server.cpp`: `sv_tf_zombie_type` (9th published key), `Answer::zombieType`, `DisplayLabel`; `menu/tf_join_server_menu.cpp`: Mode column and sort use the label (the filter keeps `DisplayName`).
- `TACTICAL_FORCE.md`: one section. No FGD change (no weapon), no loadout, no new env variable, no database.

## Tests
- `tf_create_server_selftest` `TestZombieTypeRow`; `tf_map_vote_selftest` `TestPlayContext`, `TestPlayVoterDone`, `TestTallyZombieKind`, `TestPlayStageEncode`; `tf_handshake_selftest` `TestZombieTypeKey`; `tf_server_list_selftest` `TestZombieTypeFilter`; `tf_test_handshake` (key follows `MatchType`, put back); `tf_test_mapvote zombie-kind`.
- Existing tests touched (listed in the PR): `tf_map_vote_selftest` "weather stage: known stage bytes and option limits" (`MaxOptionsFor( Play )` 6 -> 8) and "state text: more than 6 counts" (the Play stage now holds 8; the case now uses a Map stage for 6 and 9 counts for Play).
- Evidence: Create Server screenshots, a vote with bots (kind row, Survivor, handoff `why=voted`, next map `why=host`), server list label, Mix, real-build smoke. See `evidence/results.md`.

## Database / env
None. New cvars: `ui_tf_cs_zombie_type` (menu, archived), `sv_tf_zombie_type` (published).
