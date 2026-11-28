# Architecture — sprint 2026-11-30 to 2026-12-04

Scope: P9 (minimap, already designed and shipped in `p9-minimap/architecture-design.md`) and **P10**
(dynamic crosshair with a real accuracy model). Goal and features: `goal.md` and `features.md`. Author:
architect agent, 2026-11-28.

## Stack decision

Unchanged and binding (decided 2026-11-28): C++ PrimeXT game code (fork `redplane/PrimeXT`, submodule
`game/primext`) on stock Xash3D FWGS, Windows x64, SP and MP. No re-evaluation was requested.

## Entity model / database diagram

Not applicable: no database and no persistent data. P10a's per-weapon accuracy state is deliberately
**not** saved in SP save games (it resets to resting on load).

## Module map (P10)

| Module | Where | Role | Used by |
|---|---|---|---|
| `tf_accuracy` (new) | `game_shared/weapons/tf_accuracy.{h,cpp}` | Pure accuracy model plus the CS 1.6 profile table, compiled into both DLLs | weapon contexts, the client sample API, P10b |
| Weapon contexts (changed) | `game_shared/weapon_context.*`, `game_shared/weapons/{glock,python,mp5,shotgun}.cpp` | `ConsumeShotSpread(mode)` replaces the fixed cones; state resets on deploy, reload and holster | server and client prediction |
| `IWeaponLayer` (changed) | `game_shared/weapon_layer.h` + the two impls | adds `GetPlayerFlags()` | weapon contexts |
| Networking (changed) | `server/client.cpp` `GetWeaponData`, `client/weapon_predicting_context.cpp`, `game_dir/delta.lst`, new `TFAccuracy` message | carries `accuracy`/`shots`/`age` (`fuser1`/`iuser1`/new `fuser4`); `TFAccuracy` only for `cl_lw 0` clients | prediction, readout, P10b |
| Client sample API (new) | `client/weapon_predicting_context.h` | `GetLocalAccuracySample`, `LocalNextSpread` | `CHudSpreadDebug`, `CHudCrosshair` |
| `CHudSpreadDebug` (new) | `client/hud_spread_debug.cpp` | tester readout (`tf_spread_debug`) | testers |
| `CHudCrosshair` (new, P10b) | `client/hud_crosshair.cpp`, `client/crosshair_math.h` | three styles, the single owner of the stock `SetCrosshair` | the HUD |

Dependency direction: `tf_accuracy` ← weapon contexts ← prediction/sample API ← HUD elements. There are
no cycles. The HUD never feeds back into the shot.

## Extensibility

- Accuracy profiles and crosshair gap profiles are tables keyed by weapon ID, not `if` chains.
- The three profile kinds (`Pistol`, `Shots`, `Fixed`) cover the CS families.
- Accuracy values are compiled in, not cvars, because the client and server must agree for prediction.
  A future data file must be loaded identically by both DLLs.

## Contracts (network, not HTTP)

There is no HTTP API in this project. The network contracts are:
- `weapon_data_t` fields (P10a §5);
- the `TFAccuracy` user message (P10a §5), server → one client, unreliable:
  `BYTE weaponId, SHORT accuracy×1000, BYTE shots`.

## Cross-cutting

- **Time:** no wall clock. Accuracy time is a relative `age` advanced per user command (server
  `gpGlobals->frametime` during `SV_RunCmd`, client `cmd->msec`), the same mechanism as the existing
  fire timers. The HUD uses client time only to age the latest predicted sample.
- **Configuration:**
  - Client cvars are `tf_crosshair_*` (`FCVAR_CLIENTDLL | FCVAR_ARCHIVE`) and `tf_spread_debug`.
  - The server cvar is `tf_spread_log`.
  - Every value is clamped on read. There are no secrets and no environment variables.
- **Errors:** bad cvar values are clamped or fall back to defaults. Unknown weapon IDs get no profile
  (unchanged behaviour) and the default gap profile.
- **Logging:** `tf_spread_log` writes one line per counted shot, on the server and on the client
  (predicted), so the two can be compared.
- **Testing:** `TF_DEV_TESTS` self-test commands (`tf_accuracy_selftest`, `tf_crosshair_selftest`) and
  logged smoke runs on de_crossfire SP and on a listen server with a second client.
- **References for CS 1.6 values:** ReGameDLL_CS @ `1f16a7f2` and cs16-client @ `4120cba6`. Details in
  P10a §3.

## Gaps recorded for the human (details and defaults in the task designs)

- P10a OQ-A1 to OQ-A5: places where literal CS 1.6 values cannot satisfy the P10a criteria as worded.
  They need a product-owner note against criteria 2/4/5/7/9.
- P10b OQ-B1 to OQ-B3: the MP5 circle at rest, the circle's upper clamp, and line scaling by screen
  height.
