# P15cq.9: Rebel bots defend the hostages: implementation plan

The human approved the whole P15cq series (decisions H54-H80) and asked to go straight to implementation. Fork branch `tf/p15cq9-rebel-defence` from `tf-base-427`;
hl branch `features/p15cq9-rebel-defend`. Multiplayer only (bots are). No database, no environment variables.

## Changes (fork `game/primext`)

- `game_shared/bot/tf_bot_hostage.h/.cpp` (pure): `kGuardRadius` 15 m, `kGuardLeash`, `kStrayReach`, `kHuntMaxS`, `kHuntZoneShot`, `kEntranceAhead`; `HostageGuardCount` = every
  Rebel bot; `DealGuards`; `LeashAllowsChase`; `HuntersFor`; `RebelProtects`; `HoldsFireFor` (replaces `HoldsFireForHostage`); `HunterPick` / `HuntPickName`;
  `EntranceOfRoute` / `AddEntrance` (the pure part of the entrance pick); `IsHostageRole` includes the hunter.
- `game_shared/bot/tf_bot_types.h`, `tf_bot_vip.cpp`: `Role::HuntRescue` ("hunt-rescue").
- `server/tf_hostage_server.h/.cpp`: `ControlOfIndex`, `ControlLeaderOf` (a bot reads the control state by entity index).
- `server/bot/tf_bot_team.cpp/.h`: the deal over the groups by living hostages (`DealGuards`), the entrances of each group (the last 15 m of a route from each Special Force
  spawn, `ComputeEntrances`), a 2 Hz maintenance step (re-deal a guard whose group holds nothing, end and start hunters: `HostageHunt`), `EntranceCount` / `Entrance`.
- `server/bot/tf_bot_hostage_run.cpp`, `tf_bot.h`: the Rebel branch of the 10 Hz step (guard / hunter / stray), `HunterDecide` (the pure pick), `HostageShootStep`,
  `HostageHunterStep`, `GuardStrayMove` (call at 2 m, lead to the hold spot with the leader-lag rule), `GuardLeashStep`, `PickGuardPost`.
- `server/bot/tf_bot_mission_run.cpp`: `MoveStep` dispatch, the guard's post (`PickGuardPost`) and look direction (its entrance). `server/bot/tf_bot_brain.cpp`: the leash and
  the hunter's hostage shot in `FightStep`, no far-target approach for a guard.
- `server/bot/tf_bot_perception.cpp` (hold fire) and `tf_bot_grenade_run.cpp` (frag safety): only the hostages `HoldsFireFor` says count, for a Rebel the protected ones.
- Tests: `client/tf_bot_selftest.cpp` (the rows listed below), `server/bot/tf_bot_hostage_test.cpp` (stages `guard` (changed), `holdfire-rebel` (changed), `holdfire-rebel-sf`,
  `hunt-setup [last]`, `hunt-check`, `hunt-end`, `stray-setup`, `stray-check`, `leash`).
- Docs: `game/primext/TACTICAL_FORCE.md`; in `hl`: `CLAUDE.md` and the agents' wiring blocks (the hostage bot text: H37 changed by H63, H64, H65).

## Test cases

`tf_bot_selftest`: `HostageGuardCount` 0/1/2/5/10/-3; the 15 m and 8 m constants; `LeashAllowsChase` at 22.9 / 23.1 m (target and bot); `HuntersFor` (no rescue, 1 leader,
2-hostage leader, 3 leaders and 4 bots, 1 bot); `DealGuards` (3+1 hostages, an empty group, fewer bots than groups, no bots / table / groups, none living); `RebelProtects` and
`HoldsFireFor` for every control state; `HunterPick` (last wins, leader, zone 4.9 / 5.1 m, nothing); entrances (`EntranceOfRoute`, `AddEntrance`: two routes two entrances, one route
one, same way one, one-point route, full list); the role name and `IsHostageRole`.
Server stages on `cs_office` and `cs_italy` (test build) and the natural 5 v 5 rounds (`TFBOTH` lines).

## Existing tests touched (approved H80)

`tf_bot_selftest.cpp`: the `HoldsFireForHostage` row (now `HoldsFireFor`), the 70 % guard row; `tf_bot_hostage_test.cpp`: the `guard` stage (15 m, every bot) and the
`holdfire-rebel` stage (a Rebel now holds for a Held hostage; `holdfire-rebel-sf` shows the Special Force-led case).

## Notes

- Hunters are picked by straight distance to the leader (not path length) and the entrances come from up to 3 distinct Special Force spawn positions (P15cq.10 will replace
  the route source). Bots never use the aim trick. Ghost on a cs_ map is untouched (the ghost Rebel bots get no group: `IsGhost` is skipped in the deal).
