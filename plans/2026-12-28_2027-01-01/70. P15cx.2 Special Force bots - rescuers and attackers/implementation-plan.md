# 70. P15cx.2 Special Force bots - rescuers and attackers - implementation plan

Pre-approved by the human ("Do it, I care about the final result", 2027-01-01): implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15cx2-sf-rescuers-attackers` from `tf-base-473`, PR into `master`, tag the next free `tf-base-N` (task 69 may take 474; fetch, rebase and take the next free number).
- `hl`: branch `features/p15cx2-sf-rescuers-attackers`: `content/tactical-force/data/bots/chat.json` (groups `route-clear`, `route-hot`), `.gitignore` (`*.tfroutes`), this task folder (plan, evidence), the `game/primext` gitlink bump.

## Changes (PrimeXT)

- Pure rules (both DLLs): `game_shared/bot/tf_bot_escort.{h,cpp}` (RescuersWanted, RescueRoles, DealRescuers, AttackerPhase, ChaseAllowed, SweepBackHolds, RouteStateFor, PickRescueRoute, RescuerSwitches, RescuerMayPassMiddle, DistToPolyline,
  StraightStretch, IsLongHall, LongRifleAttackers, LongRifleHallMove, RoleWeaponsApply, RouteSide; the P15ct.5 functions stay), `tf_bot_flank.{h,cpp}` (`KeepRoute` detour argument, `kHostageMaxDetour`, `kMaxCandidates`, `MiddleLinks`,
  `RoutesDistinctMiddle`), new `tf_bot_route_learn.{h,cpp}` (Value, Score, PickActive, CellOverlap, Fade, the store and the `maps/<map>.tfroutes` file format), `tf_bot_types.h` (`Role::Attack`), `tf_bot_hostage.h` (`IsHostageRole`),
  `tf_bot_vip.cpp` (role name), `tf_bot_chat.{h,cpp}` (`PlanRouteClear`, `PlanRouteHot`).
- Server: `server/bot/tf_bot_routes.{h,cpp}` (`FindOptions`: maxDetour, attempts, trimBothEnds, maxKeep), `tf_bot_escort_routes.{h,cpp}` (5 candidates, the hostage search options, long halls cached by route geometry, route cells),
  new `tf_bot_route_learn_server.{h,cpp}` (load / save of the file, discard reasons), `tf_bot_flank_run.{h,cpp}` (the rescue plan: roles, candidates and records, the route board, the rescuer's route, replacement, the learning of the round,
  the at-30-s measure, accessors), new `tf_bot_attack_run.cpp` (AttackDecide, AttackStep, AttackChaseBlocked, RescueRouteStep), `tf_bot_hostage_run.cpp`, `tf_bot_escort_run.cpp`, `tf_bot_mission_run.cpp`, `tf_bot_brain.cpp`, `tf_bot.h`,
  `tf_bot_loadout_run.cpp` (`GivePrimaryById`, `GiveRolePrimary`), `tf_bot_manager.cpp`.
- Test build: cvar `tf_dev_sf_escort 1` = the P15ct.5 escort plan (the "before"; note: the design said `tf_dev_sf_old 1` gives P15ct.5, but in the tree `tf_dev_sf_old` is the older P15cq.10 plan, so a new cvar was needed); commands
  `tf_dev_route_learn_reset|print|seed|corrupt`.

## Tests

- `tf_bot_selftest` (client): `TestRescueRoles`, `TestDealRescuers`, `TestAttackerPhase`, `TestRouteState`, `TestPickRescueRoute` (+ `RescuerSwitches`, `DistToPolyline`), `TestLongHall` (+ role weapons), `TestRouteSide`, `TestHostageDetour`
  (2.5 x / 4 x, middle links, `RoutesDistinctMiddle`), `TestRouteLearn` (value, score, pick, overlap, fade, the file: round trip, checksum, magic, truncation, size, version, map, BSP size / hash, navigation source / hash, 256 KiB).
- Server stages and natural rounds: see `evidence.md` (cs_italy_cz, cs_italy, one Ghost run).

## Existing tests touched

None changed. The P15ct.5 pure tests stay (the old plan is kept behind `tf_dev_sf_escort 1`).

## Database / environment

No database, no new environment variables. `maps/<map>.tfroutes` is a generated per-map file (git-ignored).
