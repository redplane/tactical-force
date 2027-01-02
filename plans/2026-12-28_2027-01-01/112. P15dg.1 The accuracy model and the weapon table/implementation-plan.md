# Implementation plan - 112. P15dg.1 The accuracy model and the weapon table

Pre-approved by the human (2027-01-03, "Start working, I only care about the final result"); implemented as designed in `architecture-design.md`.

## Changes (PrimeXT branch `tf/p15dg1-accuracy-model` from `tf-base-520`, tag `tf-base-521`; hl branch `features/p15dg1-accuracy-model`)
- `game_shared/weapons/tf_accuracy.{h,cpp}`: the P15dg section (`WeaponAccuracy`, `Optic`, `AccuracyState`, `MoveClass`, `MakeWeaponAccuracy`, `AccuracyFor` with the
  human's 26-row table, `Cap`, `DeficitFloor`, `Current`, `MovementPenalty`, `ShotAccuracy`, `SpreadForPercent`, `NextShotSpread`, `ConsumeAccuracyShot`,
  `AdvanceAccuracy`, `ReadySeconds`, `RecoveredPercent`, `MarkRested`, `QuantizePercent`, `RecoilShots`, `ShotgunPattern` / `PatternFor`). Added beside the old code; nothing uses it yet.
  Deviation from the design text (step 7 of Advance): the deficit is not quantised inside `AdvanceAccuracy` (quantising each small step drifts 0.67 points per 200 steps of
  0.01 s and breaks the partition independence the design demands); `ConsumeAccuracyShot` quantises, and `QuantizePercent` is for the network seam (task 113). The recoil age also advances while the player moves.
- `game_shared/weapons/tf_scope.{h,cpp}`: `ItemScopeDef::accuracy`, `kOwnScopeOptic`, `OpticFor`.
- `game_shared/weapons/tf_pellets.h`: `AimSeed`.
- The 26 gun headers: `<W>_MAX_ACCURACY`, `_MIN_ACCURACY`, `_ACCURACY_DROP`, `_ACCURACY_RESTORE_TIME` (FAMAS also `_ACCURACY_BURST_DROP` 4).
- The P12u sustained constants of AK-47, AR-10, Dragunov, FAMAS, Scout renamed to `<W>_SUSTAINED_MIN|DROP|STABLE_TIME|BURST_DROP` (same values) in the headers, the five `.cpp`, `tf_accuracy.cpp`, `tf_accuracy_selftest.cpp`, `tf_weapons_selftest.cpp`.
- hl: gitlink bump, this plan, the design documents.

## Test cases (test build only)
`client/tf_accuracy_selftest.cpp`: TestWeaponAccuracyTable, TestWeaponAccuracyCoversGuns, TestMakeWeaponAccuracy, TestAccuracyCap, TestAccuracyShotSequence,
TestAccuracyMovementPenalty, TestAccuracyRestore, TestAccuracyStanceAndZoomClamp, TestAccuracyBurst, TestRecoveredPercent, TestReadySeconds, TestSpreadForPercent (also the
recoil counter), TestShotgunPatterns; `client/scope_selftest.cpp`: TestOpticAccuracy. Cases as listed in the design.

## Existing tests touched
Identifier rename only (the five sustained constants) in `tf_accuracy_selftest.cpp` and `tf_weapons_selftest.cpp`; same expectations (approved in the design).
(`tf_trigger_selftest.cpp` names none of them: no change.)

## Database / env vars
None. No weapon, NPC, bot, HUD or network change: behaviour-neutral. No FGD, loadout, ground or back-weapon change (no new weapon).
