# P12g implementation plan

Approval: the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session); the plan gate is treated as approved in advance, and this plan is written alongside the implementation, not before it. The existing-test changes are pre-approved and limited to `TestAWP` in `client/tf_accuracy_selftest.cpp` (stance values, "no burst term" replaced by settle checks, archetype Fixed to Settle). If any other existing test had needed a change, the work would have stopped.

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p12g-awp-recoil-accuracy` from `tf-base-29`, PR into `master`, tag `tf-base-30`:
  - new `game_shared/weapons/tf_recoil.{h,cpp}` (pure kick curve, both DLLs; the CMake globs pick them up).
  - `game_shared/weapons/tf_accuracy.{h,cpp}`: `ProfileKind::Settle`, `SettleParams`, `Profile::settle` (last member), `kAccuracyRefSpread`, `SpreadForAccuracy`, `AccuracyFromSpread`, `Settle`, `MoveBlend`, `MarkRested`, `TierNameFor`; the AWP profile.
  - `game_shared/weapons/awp.{h,cpp}`: `AWP_KICK_*`, `AWP_SETTLE_*`, `AWP_STILL_SPEED`, `AWP_MOVE_SPEED`, `AWP_UNSCOPED_ADD`, `awp::kKick`, `m_kick`, `UpdateKick`; `AWP_PUNCH_X` removed.
  - `game_shared/weapon_layer.h`, `client/client_weapon_layer_impl.{h,cpp}`, `server/server_weapon_layer_impl.{h,cpp}`: `GetPlayerPunchangle`, `SetPlayerPunchangle`.
  - `game_shared/weapon_context.{h,cpp}`: `SpreadLogOn`, `SpreadLogLine`, Settle-kind `TFSPREAD` line, `TFAccuracy` carries the age.
  - `server/user_messages.cpp` (`TFAccuracy` 6 to 8 bytes), `server/client.cpp` (`fuser2`/`fuser3`), `server/weapons.cpp` (`AddToPlayer` calls `MarkRested`), `client/weapon_predicting_context.cpp` (read/write `fuser2`/`fuser3`, message age), `client/hud_spread_debug.cpp` (settle readout).
  - `client/tf_accuracy_selftest.cpp`: rewritten `TestAWP`; new `TestAWPSettle`, `TestAWPSpeedBlend`, `TestAWPHolster`, `TestAWPKick`.
  - `TACTICAL_FORCE.md`: AWP section (Spread and Kick bullets).
- `hl` branch `features/p12g-awp-recoil-accuracy` from `main`: bump `game/primext` to `tf-base-30`; this folder; the planning edits that were uncommitted (`architecture.md`, `features.md`, `goal.md`, `p11o-awp/description.txt`, the p12g folder), reviewed as planning text only.

## Test cases
- `tf_accuracy_selftest` (dev build, `-DTF_DEV_TESTS`): the per-stance, per-settle, speed-blend, holster/reload clock, pick-up and kick-curve checks of design 8.2 (see `evidence/E1-selftests.txt`).
- Smoke runs E1 to E14 of design 8.3; `evidence/README.md` records what was and was not run.

## Existing tests touched
Only `TestAWP` (see Approval). `tf_weapons_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest` and the rest of `tf_accuracy_selftest` pass untouched.

## Database impact: none. New environment variables: none. No new cvar (the kick log reuses `tf_spread_log` and `tf_spread_debug`).
