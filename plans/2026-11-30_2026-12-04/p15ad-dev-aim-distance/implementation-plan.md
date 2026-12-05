# P15ad: dev aim distance tool: implementation plan

Written for the record; implemented without a stop for approval (the human: "just focus on the unit meter I just specify", "I only care about the final result"; the coordinator relayed it as approval, 2026-12-05).
Design: `architecture-design.md` (READY, defaults A1 to A6 taken as they are). Exact display format required by the human: `<xxx> Unit - <yyyy> meter`.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15ad-dev-aim-distance` from `tf-base-156` (the latest tag on master; the M61 blast-radius circle was dropped by the human and never pushed or tagged). PR into master, then tag `tf-base-157`.
- hl `redplane/tactical-force`: `features/p15ad-dev-aim-distance` from `main`: this folder, the gitlink bump.

## Changes (fork `game/primext`)
| File | Change |
|---|---|
| `game_shared/weapons/tf_aim_distance.{h,cpp}` | new, pure: `ModeFromCvar`, `SourceFor`, `SourceName`, `HandPoint`, `UnitsToMeters`, `FormatReadout`, `TextTopOffset` (picked up by the existing `game_shared/weapons/*.cpp` glob of both DLLs) |
| `client/hud_aim_distance.cpp` | new, whole body under `#ifdef TF_DEV_TESTS`: `CHudAimDistance` (cvar `tf_dev_aimdist`, commands `tf_dev_aimdist_toggle` and `tf_dev_aimdist_print`, the readout) and `TF_AimDistance_Frame` (trace, barrel / hand point, the line through `CDebugVisualizer::DrawVector`, a marker sphere) |
| `client/tf_aimdist_selftest.cpp` | new, test build: console command `tf_aimdist_selftest` |
| `client/hud.h`, `client/hud.cpp` | declare / init / vidinit `CHudAimDistance` (test build only) |
| `client/entity.cpp` | `HUD_CreateEntities` calls `TF_AimDistance_Frame()` (test build only; before the scene is drawn, so the line is not a frame late) |
| `client/hud_crosshair.{h,cpp}` | `LastOuterExtentPx()` (both builds; one int) |
| `client/CMakeLists.txt` | the two new client files |
| `TACTICAL_FORCE.md` | section "Aim distance tool (P15ad, test build)" |

Deviations from the design text: the barrel point prefers the drawn barrel tip (P13t, the same point the muzzle flash uses) and falls back to the attachment 0 muzzle (P11e); `SourceFor` takes the `WeaponClass` enum instead of an int; the element class is declared in `hud.h` with the other elements (the CHud members need the declaration there).

## Test cases
- Self-test `tf_aimdist_selftest` (pure part): `UnitsToMeters`; `FormatReadout` (1968.5, 48, 0.4, 0, 16384, no hit / negative / NaN / infinite, small, 1 byte, null and empty buffers); `ModeFromCvar`; `SourceFor` (rifle fresh / stale / no capture, grenade, C4, no weapon); `HandPoint`; `TextTopOffset`.
- Evidence runs (test build, `tf_grenadetest`, SP and MP with a second client): the two screenshots (floor at a 5 m stripe, the end wall) and the `TFAIMDIST` lines.
- Real-build smoke: `tf_dev_aimdist`, `tf_dev_aimdist_toggle`, `tf_dev_aimdist_print` and `tf_aimdist_selftest` are unknown; no `Host_Error`.

## Existing tests touched
None. No database, API, network, FGD, data-file, asset or environment-variable change.
