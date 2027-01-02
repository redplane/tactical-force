# Implementation plan - 113. P15dg.2 Player guns on the new accuracy model

Pre-approved by the human (2027-01-03, "Start working, I only care about the final result"); implemented as designed in `architecture-design.md`.
The Q4 self-test rewrites and deletions and `tf_version.h` 1.2.0 (build and minimum client) are approved (human 2027-01-02).

## Changes (PrimeXT branch `tf/p15dg2-player-guns` from `tf-base-521`, tag `tf-base-522`; hl branch `features/p15dg2-player-guns`)
- `game_shared/weapons/tf_gun_weapon.{h,cpp}`: the P12u sustained properties, `GetSustained*`, `m_flBurstSpread`, `AccuracyProfile`, `ResetAccuracy` are gone; new
  `m_weaponAccuracy` + `SetAccuracy`, `m_accuracy` as `tf_accuracy::AccuracyState`, `ZoomedForAccuracy`, `ActiveOptic`, `ConsumeShotSpread()` (no argument),
  `BurstRoundSpread` (the same shot rule, each round fired with the accuracy the previous one left), `AdvanceAccuracy`, `RefreshAccuracy` (deploy / holster / reload
  keep the deficit, R6), `CurrentAccuracyPercent`, `AccuracyRecoveredPercent`, `AimWithError` (shotguns, R7), `SendAccuracyMessage( lastSpread )`; the `TFSPREAD` log line.
- `game_shared/weapon_context.{h,cpp}`: `SendAccuracyMessageRaw` with the new `TFAccuracy` layout (id, deficit x100, shots, last spread x10000, age x1000, crouch idle x1000,
  optic item code, flags); `NotifyNonGunDeployed` sends zeros.
- The 26 gun `.cpp` files: the constructor calls `SetAccuracy( <W>_MAX_ACCURACY, ... )` (the FAMAS with its burst drop), the shot calls `ConsumeShotSpread()`; the AWP / Scout / AR-10 /
  Dragunov zoom-tier code is gone (the optic bonus reaches the model through the zoom); M3, XM1014 and Serbu fire the fixed cone (`PatternFor`) through an aim-error-turned matrix.
- `game_shared/weapons/tf_scope.{h,cpp}`: `AccuracyModeFor`, `AccuracyMode`, `TierFollowsZoom`, `kZoomTierMounts` / `IsZoomTierMount` and `ScopeDef::zoomSelectsTier` removed.
- `server/player.cpp` (`UpdateWeaponTimers`: the restore after the next-shot countdown), `server/client.cpp` (`GetWeaponData`: deficit in `m_fReloadTime`, crouch idle in `fuser1`),
  `client/weapon_predicting_context.{h,cpp}` (timers, net read / write, the sample with `acc` / `optic` / `accZoomed` / `accState`, the `TFAccuracy` message, `LocalNextSpread`),
  `client/crosshair_math.{h,cpp}` (no `MovementFactor`; the Range model adds the aim-error gap), `client/hud_crosshair.cpp`, `client/hud_spread_debug.cpp` (one readout line),
  `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_ghost_run.cpp` (`AccuracyRecoveredPercent`).
- `game_shared/tf_version.h`, `server/tf_handshake_server.cpp` default cvars: 1.2.0 / 1.2.0.
- No `delta.lst`, data file, FGD, loadout, ground, back-weapon or import change.
- hl: gitlink bump, this plan, the convention text (version 1.2.0 in CLAUDE.md and the agent files).

## Test cases (test build only)
- `client/tf_trigger_selftest.cpp`: `TestAccuracyContext` (replaces `TestSustainedContext`): every context carries its `AccuracyFor` row; AR-10 83 first shot, deficit 5 -> 10, floor 65;
  no restore while the AWP bolt runs, then 1.5 s ready restores 10; FAMAS crouched Burst 85 / 81 / 77 (4 per round), cut-short bursts, Semi and Full-Auto 2 per round, rounds 2 and 3 wider;
  USP 0.10 s and Desert Eagle 0.12 s per point; deploy / holster / reload keep the deficit; per-command and per-frame stepping agree within 0.02 points. Per-weapon sustained
  checks of the MP5, MP7, P90, Dragunov, XM1014, Serbu, Glock 18, M4A1, AK-47, MAC-10, TMP, Deagle, Five-seveN, Beretta, P228, Galil, UMP-45, AUG rewritten against the rows and deficits.
- `client/crosshair_selftest.cpp`: `TestCrosshairFollowsAccuracy`, `TestShotgunCrosshairAim`; the obsolete Part A pins (`TestMovementFactor`, the per-weapon spread crosshair tests,
  `TestStepFrameRange`, `TestSpreadModelUnchanged`, `tf_test_profile`) deleted; the firing / hostile harness rewritten on the new model.
- `client/scope_selftest.cpp`, `client/tf_weapons_selftest.cpp`, `client/tf_weapon_attach_selftest.cpp`, `client/tf_meter_selftest.cpp`: the tier lines deleted, rows checked instead.
- `client/tf_version_selftest.cpp`, `tf_handshake_selftest.cpp`, `tf_server_list_selftest.cpp`, `server/tf_handshake_test.cpp`: 1.1.0 -> 1.2.0.

## Existing tests touched
As listed in the design (approved, Q4) plus the version constants. `tf_accuracy_selftest.cpp` is untouched: it tests the pure Part A functions that the NPCs still use until task 114.

## Database / env vars
None.

## Deviations and findings while implementing (all inside the design's intent)
- **Crosshair cap:** the design kept the Spread model's CS gap cap of 15 (480-line units). With the table's spreads (an M4A1 standing 85 % = 0.0375) every rifle sat on that cap at rest and the
  lines showed nothing, so the Spread model's cap is `crosshair_math::kSpreadMaxGap` 40 (the Range model's own cap, 48, and the CS 15 as the floor of a Range max gap are unchanged).
  Screenshots: rest about 28 px from the centre at 720p, running about 48 px, after an 11-round spray about 35 px.
- **Burst rounds and recoil (R8):** `BurstRoundSpread` is the same shot rule, but it leaves the Counter-Strike shots-fired counter and the time since the shot alone (a burst is one shot for the kick, as before).
- **Message size:** `TFAccuracy` is now 12 bytes (the user message registration said 10; the engine dropped the message).
- A dev MP7 p_ model in the scratch dist lacked the `scope_mount` bone; the scratch copy was replaced by the model of the previous dist (an environment difference, not a code change). `tf_attach_selftest` keeps its
  one known line (P15db.7 seat) that fails on main too.

## Evidence (test build, scratch dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`; logs `TFSPREAD` with `tf_spread_log 1` server / `tf_spread_debug 1` client)
- Self-tests: 31 commands, 0 failures except the known attach line.
- **Single-player** (`de_dust2`, classic): AWP standing, 5 shots `acc=93.00, 83.06, 73.27, 63.52, 55.13` (min 55, deficit 43), server and client lines equal, no restore during the 1.45 s bolt (`age=1.46` between shots);
  Scout rested crouched `acc=98 cur=98 cap=98 idle=2.05`; M4A1 walk / run / air `pen=5 / 20 / 40` with `def=5.00->7.00` each time (the penalty never touches the stored value);
  M4A1 + ACOG zoomed `cap=100 cur=95`, drop 1.60 (`def=5.00->6.60`); AR-10 + 16x zoomed `cap=100 cur=95`, drop 3; FAMAS Burst crouched 85, 81, 77 (`burst=1`, 4 points per round, floor 9), client = server;
  USP `acc=94 def=5->6` per click; M3 `cone=0.0675 aim=0.0250` standing, `aim=0.0375` walking.
- cl_lw 0 (single-player with `cl_lw 0`): `TFSPREAD msg ... def=15.00, 24.91, 34.72` equal to the server's `def=` after each shot.
- **Multiplayer** (listen server `+maxplayers 4`, host + a second instance with `cl_lw 0`, bots): the same AWP sequence on the host (p=1) and on the second client (p=2) `93, 83.1, 73.3, 63.3, 55.1`; bots fire under the new rules
  (`TFSPREAD server p=3 w=ump-45 acc=87 ...`), `TFBOT burst slot=3 rounds=4 accuracy=0 resume=96` (the recovered percent).
- **Real build:** clean x64 build, `scripts\smoke-map.bat de_dust2 45`: `logcheck: engine log OK (0 warnings)`.
