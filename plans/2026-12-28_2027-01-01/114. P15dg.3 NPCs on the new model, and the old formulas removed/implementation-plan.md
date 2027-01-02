# Implementation plan - 114. P15dg.3 NPCs on the new model, and the old formulas removed

Pre-approved by the human (2027-01-03, "Start working, I only care about the final result"; Q2 NPCs on the new table approved 2027-01-02, Q4 self-test rewrites and
deletions approved). Implemented as designed in `architecture-design.md`.

## Changes (PrimeXT branch `tf/p15dg3-npc-accuracy` from `tf-base-522`, tag `tf-base-523`; hl branch `features/p15dg3-npc-accuracy`)
- `server/npc/npc_human.{h,cpp}`: `m_flTfAccuracy` / `m_flTfSustained` replaced by the saved `m_flTfDeficit` / `m_flTfCrouchIdle` (`m_iTfShots`, `m_flTfAge` kept);
  `LoadAccuracy` / `StoreAccuracy` use `tf_accuracy::AccuracyState`; `TypeThink` calls `AdvanceAccuracy( row, kNoOptic, false, ..., ReadySeconds( m_flTfNextShot - now, dt, false ))`;
  `TF_FireAt` takes the spread from `ConsumeAccuracyShot` (movement penalty included), the NPC aim error is applied first as before; `MarkRested` at spawn; a reload keeps the state (R6);
  the `TFNPC shot` log line reads `wacc=<shot %> def=<points>` instead of `sustained=`. An old save loads the new fields at their defaults (a rested gun).
- `game_shared/weapons/tf_accuracy.{h,cpp}`: the Part A code is deleted (`ProfileKind`, `FireMode`, `Tier`, `SettleParams`, `RifleParams`, `Profile`, `State`, `Sustained`, every `Profile`
  including `kAWPNpc`, `kRegistry`, `kSustainedRegistry`, `GetProfile`, `NpcProfile`, `SustainedFor`, `MakeSustained`, `SustainedSpread`, `NoteSustainedShot`, `AdvanceSustained`,
  `QuantizeSustained`, `ResetState`, `NextAccuracy`, `SpeedBlend`, `TierBase`, `NextSpread`, `ConsumeShot`, `Quantize`, `TierName`, `TierNameFor`, `Settle`, `MoveBlend`, old `MarkRested`,
  `ModeForTrigger`, `kRunRef`, the `kDefault*` sustained constants, `DevSetProfileOverride`); kept: `CrosshairGap`, `CrosshairParams`, `Movement`, `IsStill`, `AccuracyFromSpread`,
  `kAccuracyRefSpread`, `SpreadForAccuracy`, `kStillSpeed`, `kCrouchRecoveryFactor`, `kAgeCap` and all of task 112. New: `DevSetAccuracyOverride` (test build) and `QuantizeSeconds`
  (0.001; replaces `Quantize` for the networked crouch-idle time in `client/weapon_predicting_context.cpp`; `AdvanceAge` is not needed: `AdvanceAccuracy` advances the recoil age).
- The weapon headers lose the Part A constants (`AWP_SETTLE_*`, `_STILL_SPEED`, `_MOVE_SPEED`, `_UNSCOPED_ADD`, `AWP_ZOOM_*_ACC`, `AR10_` / `DRAGUNOV_` / `SCOUT_` settle and speed constants,
  `DRAGUNOV_ACC_WORST|BEST`, the `DEAGLE_` / `FIVESEVEN_` / `BERETTAM9_` / `P228_` / `COLTPYTHON_` `_ACC_*` and `COLTPYTHON_RECOVERY_*`, the five `_SUSTAINED_*` sets). Nothing else read them
  (grepped). Comments naming `SustainedFor` / `SetSustainedAccuracy` in the weapon headers, `c4.h`, `c4.cpp`, `scout.cpp`, `tf_trigger_mode.h` are updated.

## Test cases (test build only)
- `client/tf_npc_selftest.cpp`: `TestNpcAccuracy` replaces `TestNpcSustained`: the five NPC guns use the player's rows; `MarkRested`; 10 standing MP7 shots 88, 85, 82, 79, 76 then the floor; the
  deficit floors at 17; no restore until the NPC's next-shot time, then 1 point per 0.15 s; standing stops at 88 %; a moving NPC does not restore; a walking shot is 5 points lower and the deficit
  grows by the drop only; the crouched, still AWP NPC fires 98 % (spread 0.005) then 88 % and is back at 98 % crouched and idle; a knife has no row.
- `client/tf_accuracy_selftest.cpp`: the Part A tests are deleted (the list of the design); `TestAWPKick`, `TestDragunovPunch`, `TestCsSniperPunch`, `TestCsKickBack` kept as they were;
  `TestCrosshairParams` moves to `PatternFor`; `TestC4Accuracy` (no row for the C4); new `TestNoPartA` (`DevSetAccuracyOverride`, `QuantizeSeconds`, the kept helpers); every task 112 test kept.
- `client/tf_weapons_selftest.cpp`: the Part A field checks of the MP5, TMP, Deagle, Five-seveN, Beretta M9, P228, Galil, UMP-45, Scout, Dragunov and AK-47 read the weapon's `AccuracyFor` row (`RowIs`).
- `client/tf_melee_selftest.cpp` (the knife has no row), `client/tf_trigger_selftest.cpp` (`TestNoClash` no longer names the removed `FireMode`).

## Existing tests touched
As listed in the design and approved (Q2, Q4) plus `tf_trigger_selftest.cpp` `TestNoClash` (its `static_assert` named the deleted `tf_accuracy::FireMode`; the check now states the trigger mode is the only fire-mode type).
The crosshair self-test needed no change (task 113 already moved it off the Part A override).

## Database / env vars / FGD
None. No new weapon: no FGD, loadout, ground or back-weapon change. No network change (NPCs are server-only).
