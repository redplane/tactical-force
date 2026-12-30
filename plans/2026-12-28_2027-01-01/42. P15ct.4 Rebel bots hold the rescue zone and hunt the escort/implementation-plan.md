# P15ct.4 Rebel bots hold the rescue zone and hunt the escort - implementation plan

Task 42, feature F25. Design: `architecture-design.md` (approved by the human 2026-12-29, Q7 / Q8 = H87 / H88). The human said "I only care about the final result. Do it": the plan is written and implemented in one go.

## Branches, worktree, dist

- `hl` worktree `D:\big-projects\hl-p15ct4`, branch `features/p15ct4-rebel-zone-defence` from `main` (holds tf-base-449). PrimeXT branch `tf/p15ct4-rebel-zone-defence` from `tf-base-449`; PR into `master`, merge, next free tag (tasks 45 and 47 also tag: taken at merge time), then the `hl` PR bumps the gitlink.
- Builds and runs only in the worktree (`scripts\build-game.bat x64 test`, own `dist\x64`, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`); the main checkout's `game/primext` and the user's `dist\x64` are never touched.

## Changes (PrimeXT, `game/primext/`)

Create: `server/bot/tf_bot_routes.{h,cpp}` (the route finder moved out of `tf_bot_flank_run.cpp`), `server/bot/tf_bot_escort_routes.{h,cpp}` (escort routes, entrances, ambush points).

Change: `game_shared/bot/tf_bot_types.h` (`Role::HoldZone`), `tf_bot_vip.cpp` (`RoleName`), `tf_bot_hostage.{h,cpp}` (`ZoneHolderCount`, `DealZones`, `AmbushIndex`, `HunterRoute`, `HuntPhase`, `HostageAimMargin`, `PickClearAimPoint`, side step constants, `IsHostageRole`), `server/bot/tf_bot_team.{h,cpp}` (the split, late joiners, the hunter deal; the P15cq.9 guard code stays for `tf_dev_rebel_old`), `tf_bot_hostage_run.cpp` (holder and hunter roles, ambush, strays by hunters only, `ChooseAmbush`, `HunterAmbushStep`, zone posts), `tf_bot_mission_run.cpp` (camp for both guard roles), `tf_bot_brain.cpp` (real aim point, side step 0.3 s / 128 u), `tf_bot_perception.{h,cpp}` (`HostageClearAimPoint`, `TeammateInLine`, `AimConeFor`), `tf_bot_flank_run.cpp` (uses `tf_bot_routes::Find`), `tf_bot.h`, `tf_bot_hostage_test.cpp`, `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`.

No FGD, loadout, magazine, weapon table, wire message, version or environment-variable change (no weapon is added). No database.

## Test cases

- Self-tests (`client/tf_bot_selftest.cpp`, new): `TestZoneHolderCount` (n 0..32 x zones 1..4, half rule, one bot, no zone), `TestDealZones` (one each first, most routes first, ties, zero routes, nulls, `HunterRoute`, `HuntPhase`, role name), `TestAmbushIndex` (60 m route, cover preferred, cover at 35 m ignored, short route, empty, sparse), `TestHostageLineAimPoint` (clear first point, held points, shoulder, all blocked and the blocking hostage, past-the-target inside and outside the cone, no hostage, `HostageAimMargin` growth, cap, NaN).
- Live stages (`tf_test_bot_hostage`): new `holdzone`, `hunt-ambush`, `arm-god`; changed (confirmed by the human with the answers) `guard`, `leash-far / leash-near / leash-check` (holder; the far stage also needs shots on the walk back: R4), `hunt-setup / hunt-check` (every hunter chases), `stray-setup / stray-check` (a hunter, never a holder); `holdfire*` keep passing.
- Self-test `TestHostageLineOfFire` and the `HostageGuardCount / DealGuards / LeashAllowsChase / HuntersFor` cases are unchanged (the functions remain; `AimMargin` stays).

## Existing tests touched

Only the stages the description lists. `TestNavSourcePriority` and every other bot self-test unchanged.

## Notes found while building

- Until the team has made the split the Rebel bots stand where they spawned (the escort routes are searched first; roaming bots had left their zone by then).
- The `leash-far` stage holds the holder still for 2.5 s: its own post task otherwise walks it back to 15 m before it has looked at the target, and the decision plus its shot (R4) would not be seen.

## Follow-up P15ct.4b: hunters reach their ambush (human 2026-12-30)

Branches `tf/p15ct4b-hunter-ambush` (PrimeXT, from tf-base-450) and `features/p15ct4b-hunter-ambush` (hl). Causes found with the isolated stage and the fixes are in `game/primext/TACTICAL_FORCE.md` "P15ct.4b". Changed files: `server/bot/tf_bot_hostage_run.cpp` (`ChooseAmbush`: hostage links first, component pre-test, spacing, repick; `HunterAmbushStep`: no-progress repick, `ambush-arrived` log), `tf_bot_escort_routes.{h,cpp}` (`AmbushPoint` skips bad nodes), `tf_bot_cover_run.cpp` (a hunter is no shield follower), `tf_bot.h`, `tf_bot_perception.cpp` (`tf_dev_hunt_blind`, test build), `tf_bot_hostage_test.cpp` (`hunt-ambush [s]`, `arm-god-sf`, stronger `stray-check` / `stray-setup`). No self-test changed; `tf_bot_selftest` 2238 passed, 0 failed. Evidence: `evidence/followup-*.txt`, `evidence/followup.md`.
