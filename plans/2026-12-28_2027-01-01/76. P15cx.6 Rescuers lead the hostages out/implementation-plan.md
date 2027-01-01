# 76. P15cx.6 Rescuers lead the hostages out - implementation plan

Human pre-approval ("Do it, I care about the final result"): the plan is written and implemented in one go; it follows `architecture-design.md`
(the architect's choices for H175's open defaults are taken as designed).

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15cx6-rescuers-lead-out` from `tf-base-481` (rebase on the latest `tf-base-N` before tagging; P15cy may tag
  meanwhile), PR into `master`, merge, tag the next free `tf-base-N`.
- `hl`: branch `features/p15cx6-rescuers-lead-out` from `main` (this folder, `evidence.md`, `evidence/`, the `game/primext` gitlink bump); merge `main`
  before the PR and keep the newer `tf-base` tag if P15cy moved the gitlink.

## Changes (PrimeXT, exact paths)

Pure rules (engine-free, both DLLs):
- `game_shared/bot/tf_bot_hostage.{h,cpp}`: `InCollectRing`, `CallFromStall`, `FileLengthU`, `FileFitsZone`, `WalkThroughPastEdgeU` and their constants;
  `HostageView::ringBefore`, `HostageSelfIn::{collectKeepEnt, sinceFirstFollowerS, newRules}`, `HostageOut::endWhy`; `DecideHostageTask` branch
  "followers > 0" under `newRules` (cap 8 s, full group, kept target, ring by path, else lead out). One deviation from the design: the ring test allows the
  path to be `2 x straight + 2 m` (a node-to-node path of a hostage 2 to 3 m away is a little longer than the straight line).
- `game_shared/bot/tf_bot_escort.{h,cpp}`: `GuardsWanted`, `RescueGuardRoles` (`RoleSplit3` with `dropped`), `GuardAction`, `GuardMoveName`,
  `GuardMayFight`, `PickSuccessor`, `RescuerMayFight`, `RescuerMayThrow`, `RescuerMustReturn`, `PickRescueRouteNow`, `RescuerSwitchesNow`.
  `PickRescueRouteNow` skips an Unsafe route while another one is not Unsafe (design: "whatever the state"; a rescuer must not be sent into a reported Rebel
  when another route is free); with every route Unsafe it still picks the best value at once.
- `game_shared/bot/tf_bot_types.h`, `tf_bot_vip.cpp` (name), `tf_bot_hostage.h` (`IsHostageRole`): `Role::GuardRescue`.

Server:
- `server/bot/tf_bot_flank_run.{h,cpp}`: `Role::Guard`; the plan names guards in `BuildRescue` (`RescueGuardRoles`), `MakeGuard`, `UpdateGuards` (a rescuer or a
  leading human without a guard gets the nearest attacker after 2 s; an orphaned guard rebinds), the dead rescuer's guard takes his role at once
  (`rescuer-replace ... from=guard`), `UpdateRescuerRoute` (`PickRescueRouteNow`, no wait, `RescuerSwitchesNow`), `At30` (`group-dist`, `rescuers-far`, guards
  count with the rescuers), accessors `RescueOld`, `GuardsOn`, `IsGuard`, `GuardOf`, `RescuerAnchor`, `GuardAnchor`, test `DevForceRouteState`.
- `server/bot/tf_bot_hostage_run.cpp`: collect without thrash (per-hostage give-up clock `m_gotoProgress`, ring hysteresis `m_ringEnt`, first-follower clock,
  `collect` / `collect-end` / `unreachable` logs, forget 30 s), stall call (`stall-call`), the leash anchor of a rescuer, `LeadThroughBegin` / `LeadThroughStep`
  (`lead-through`), `NewRescueRules`.
- `server/bot/tf_bot_attack_run.cpp`: `GuardDecide`, `GuardStep`, `RoleAllowsTarget`, `RoleMayThrowAt`; `RescueRouteStep` leaves at once (no wait, no middle hold)
  in the new mode.
- `server/bot/tf_bot_brain.cpp` (target filter by the leash, no hunt after a lost target), `tf_bot_grenade_run.cpp` (no throw before the lead; a guard throws
  only near the group), `tf_bot_mission_run.cpp` (`GuardStep` dispatch), `tf_bot.h` (members; `GuardRole()` covers a guard and a leashed rescuer so the existing
  D9.3 leash keeps them within 15 m + 8 m of the group).
- Test build only: `server/bot/tf_bot_hostage_test.cpp` (cvar `tf_dev_rescue_old`, stages `zone-through [fire]`, `zone-through-check`, `stall-call`,
  `stall-call-check`, `guards`, `guards-kill`, `guards-kill-check`, `route-force unsafe|off`, `host-spectator on|off`), `client/tf_bot_selftest.cpp`.

### Changes found while measuring (recorded here, listed again in evidence.md)

- `tf_bot_hostage_run.cpp`: the path length a rescuer keeps per hostage (`pathToMe`) is the walked length in u in the new mode (`PathLengthU`), not the search cost: the cost is about 2 to 3 times the
  metres and kept every hostage but the nearest out of the 8 m collect ring (the first measured runs always ended collecting with one follower); it is refreshed every 1 s (3 s before).
- `tf_bot_hostage_run.cpp`: the give-up clock only counts ticks with a path being walked and a re-plan that makes the way longer is a new baseline (a mixed straight / path metric made the 8 s
  clock fire while the bot walked); the stall test needs both the straight distance and the way left (when a path is walked both times) not to shrink, and it never calls a cowering hostage from
  a distance, never twice within 30 s after a failed call, and the stall time counts toward the give-up clock.
- `tf_bot_attack_run.cpp`: the rescuer's route walk aims 20 m (after 8 s without progress) or 30 m (16 s) ahead, as the attacker's sweep does (a leader stood 150 s at 28 m of cs_italy's route).
- Test stages need a team-less host: `tf_test_bot_hostage host-spectator on`.

## Test cases

`client/tf_bot_selftest.cpp` (new functions, none of the existing ones edited): `TestCollectRing`, `TestDecideHostageTaskCollect` (keep target, ring edge and hysteresis,
path factor, cap 7.9 / 8.0 s, full group, newRules false = old rule), `TestCallFromStall`, `TestFileThroughZone`, `TestGuardRoles` (roles 1-10 players, drop order, lone bot,
action, fight edge, successor), `TestRescuerLeash`, `TestPickRescueRouteNow` (with `RescuerSwitchesNow`). `TestDecideHostageTask` keeps every old expectation because the
old rule stays behind `newRules = false` (H176 allowed a change; none was needed).

Stages (server, test build): see the stage comments in `tf_bot_hostage_test.cpp`; the rescuer-leash and the collect thrash are shown by the natural rounds and the log tally
(`evidence/tally_rescue.py`) rather than by a staged Rebel: a staged Rebel that shoots the rescuer would make every fight "a hit" and prove nothing about the leash.

## Existing tests touched

None (`TestDecideHostageTask`, `TestPickRescueRoute`, `TestRescueRoles` unchanged). The task-70 `rescuer-wait` stage does not exist as a server stage in the tree;
the H138 wait is still available with `tf_dev_rescue_old 1`.

## Database, environment variables, FGD

No database, no environment variable, no weapon (no FGD change). Test-build cvar `tf_dev_rescue_old` (registered in `tf_bot_hostage_test.cpp`).

## Evidence

`evidence.md` and `evidence/`: the 5:00 natural-round protocol of the design (before = `tf_dev_rescue_old 1`, after = 0), driven by `.tools` scripts copied into `evidence/`.
