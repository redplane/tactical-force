# P15ae: dev weapon `weapon_meter`: implementation plan

Written for the record; implemented without a stop for approval (the human wants the final result; the coordinator relayed it). Design: `architecture-design.md` (READY, defaults M1-M9 and D1-D10, including the zoom override of 2026-12-06). It replaces the P15ad `tf_dev_aimdist` tool.

## Human overrides recorded (2026-12-06)
1. **Zoom:** Fire2 zooms exactly like the AR-10 (architecture-design.md M9 / D10); Fire still only places or clears dots.
2. **Readout placement:** no dot or dot A only: the readout `<xxx> Unit - <yyyy> meter` stays under the crosshair (barrel to aim, A to aim). After dot B (the A-B line exists) the readout under the crosshair is hidden and the A-B length is shown only as a label on the line, at its midpoint, in the same format; if the midpoint is off screen the label is drawn at the nearest visible point of the segment (`tf_aim_distance::PickLabelSample`); readable zoomed. After the third click (clear) the readout under the crosshair comes back. Tests: `ReadoutUnderCrosshair` / `LabelOnSegment` per state and `PickLabelSample` cases in `tf_meter_selftest`.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15ae-dev-weapon-meter` from `tf-base-157`; PR into master, then tag `tf-base-158`.
- hl `redplane/tactical-force`: `features/p15ae-dev-weapon-meter` from `main`: this folder, `weapon_meter.json`, the gitlink bump.

## Changes (fork `game/primext`)
| File | Change |
|---|---|
| `game_shared/weapons/tf_dev_meter.{h,cpp}` | new, test build: `CMeterWeaponContext : CScopedWeaponContext` (the AR-10's scope code), id 60, slot 0 position 13, no ammo, semi, 0.2 s between clicks, `Deploy` = `DefaultDeploy` + `ScopedDeploy`, the click hook |
| `server/weapons/weapon_meter.{h,cpp}` | new, test build: `CMeter`, `LINK_ENTITY_TO_CLASS( weapon_meter )`; `server/weapons.cpp` precaches it |
| `game_shared/weapons/tf_aim_distance.{h,cpp}` | `Mode` / `ModeFromCvar` removed; `MeterPoints`, `OnClick`, `ReadoutFor`, `Distance`, `Midpoint`, `MeterClickName` added |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}`, `tf_player_anim.cpp`, `bot/tf_bot_combat.cpp`, `tf_carry.cpp`, `tf_scope.cpp` | `WeaponClass::Tool`; the test-build `meter` row; Tool -> rifle hold set; bot rating 0; carry row 0; a test-build scope row copying the AR-10's with `hideHipCrosshair false` |
| `client/hud_meter.cpp` (was `hud_aim_distance.cpp`) | `CHudMeter`, `TF_Meter_Frame`, `TF_Meter_Click`; commands `tf_dev_meter_print`, `tf_dev_meter_clear`; the `tf_dev_aimdist` cvar and commands are gone |
| `client/hud.h`, `hud.cpp`, `entity.cpp`, `weapon_predicting_context.cpp`, `CMakeLists.txt` | element swap, the meter context factory line, file list |
| `client/render/gl_studio.h`, `gl_studio_draw.cpp` | `m_trackTipTool` (the tip every frame, separate from the flash flag) |
| `client/tf_meter_selftest.cpp` (was `tf_aimdist_selftest.cpp`) | `tf_meter_selftest`: the P15ad checks minus `ModeFromCvar`, plus clicks, readout, context, zoom, registry |
| `server/game.cpp` | `tf_test_meter <client#> [report]` |
| `TACTICAL_FORCE.md` | the P15ad section replaced by the meter section |

hl: `content/tactical-force/data/weapons/weapon_meter.json` (the AR-10's back and ground rows; same p_ model), this folder.

## Existing tests touched (additive; the architect flagged them)
The registry-count lists gain the meter context / row (`tf_weapons_selftest`: P13m, chamber, P15x, P14p; `tf_player_anim_selftest`; `tf_trigger_selftest`: counts 20 -> 21 and a last-shot row; `tf_weapon_anim_selftest`: the named-set list; `tf_bot_selftest`, `tf_npc_selftest`); the carry and flash-class loops skip the no-ammo, no-shot `Tool` class (as the C4); the P13m source check maps the meter to the AR-10 p_ model (as the dev grenades share the M61's).

## Tests
`tf_meter_selftest` (pure + context), `tf_test_meter` (SP and MP), all existing suites, real-build smoke (`give meter` and `tf_dev_meter_*` unknown, no `Host_Error`). Evidence: three screenshots (live line, dot A with preview, A-B across two 5 m stripes) plus one zoomed at long range.

No database, API, network, FGD, import-script, `CLAUDE.md` or environment-variable change.
