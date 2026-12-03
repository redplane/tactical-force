# P15j - implementation plan (round HUD and map reset)

Status: implemented, tested and merged in the same run (pre-approved by the coordinator; the plan follows the human's four items). Design: `architecture-design.md`.

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15j-round-hud-and-map-reset` from `tf-base-121`, PR into `master`, tag `tf-base-122`. hl branch `features/p15j-round-hud-and-map-reset`: this folder + gitlink bump.

| File | Change |
|---|---|
| `game_shared/tf_round_rules.{h,cpp}` | `FormatClockPadded`, `ClockFor` / `ClockKind`, `ClockSeconds`, `BombRemaining` (old `FormatClock` stays) |
| `game_shared/tf_map_reset_rules.h` (new) | `IsRestorable`, `RestoredClasses`, `IsDebrisClass`, `ShouldSkip` |
| `client/hud_panels.{h,cpp}` | `ClockLayout`, `LayoutClock` (pure) |
| `client/hud_panels_draw.cpp`, `hud_glyph_bake.{h,cpp}` | `HUD_DrawClockPanel`, baked colon (`BakeColon`) |
| `client/hud_round_clock.cpp`, `client/hud.h` | frame clock, bomb time while planted, `TFMapReset` handler (decals, temporary entities) |
| `client/entity.cpp` | `HUD_TempEntUpdate` ends every temporary entity after a map reset |
| `client/tf_bomb_notify.{h,cpp}`, `client/hud_bomb_notify.cpp` | `PlaceBeside`, icon placed from the clock frame; dev override also drives the clock |
| `server/tf_map_reset.{h,cpp}` (new), `server/CMakeLists.txt` | record / restore map entities |
| `server/mapents.cpp` | `ED_ParseEdict` records the key/values |
| `server/gamerules/tf_mode.cpp` | no defused text; `Seal` at level start; `CleanUpMap` restores and sends `TFMapReset`; `tf_dev_breakables` (test build) |
| `server/user_messages.{h,cpp}` | `TFMapReset` (0 bytes) |
| `client/tf_bomb_selftest.cpp` | new tests (below) |
| `TACTICAL_FORCE.md` | section "Bomb defuse: round HUD and the map reset (P15j)" |
| FGD | not touched (no weapon) |
| Back-weapon / ground data files | none (no weapon) |

Restored classes (12): `func_breakable`, `func_pushable`, `func_door`, `func_door_rotating`, `func_plat`, `func_platrot`, `func_train`, `func_tracktrain`, `func_button`, `func_rot_button`, `func_wall_toggle`, `func_water`. Also cleared: `gib`, `grenade`, weaponboxes, floor C4, planted bomb, corpses, armouries, decals, temporary entities. Out of scope: triggers / logic entities, lights, `env_*`, ambient sounds, cyclers, chargers, `func_rotating`, `func_conveyor`, parented entities, NPCs, map pickups.

## Test cases (`tf_bomb_selftest`, test build)
- `TestClockPadded`: 5 -> `00:05`, 150 -> `02:30`, 600 -> `10:00`, round-up 149.2, 0 / negative / NaN -> `00:00`, cap `99:59`, small / null buffer -> 0.
- `TestClockBombTime`: `ClockFor` per phase and bomb state (planted switches to Bomb; defused / exploded / Ended / Idle hide or fall back), `ClockSeconds` switch at the plant, `BombRemaining` (timer - elapsed, clamps, timer 0, NaN), frame text of a 45 s bomb.
- `TestClockLayoutAndIcon` (1600x900, 1920x1080, 1024x768): frame height / bottom / radius equal the AMMO box, centred between HP and AMMO, five cells inside, digits as the ammo digits; icon glyph = 80 % of the frame height, left of the frame, vertically centred; zero-height frame.
- `TestMapResetRules`: the 12 classes, negatives (func_wall, triggers, multi_manager, bomb site, empty, null), debris classes, parent / child skip.
- Logged runs (test build, MP `de_dust2_cz`, Rebel host + Special Force client, ports 28115 / 28116): `TFMAPRESET count func_breakable` before (10/10), after the explosion (5/10), after the restart (10/10); defuse round end; screenshots.
- Real-build smoke: listen server, two clients, a time-out round and the restart, no `Host_Error`.

## Existing tests touched
None (`FormatClock`, `Place` and their tests stay).

## Database / environment
No database, no new environment variables, no new cvars.

## Evidence (run 2026-12-03, `.tools/p15j/`, not committed)
- Self-tests: `tf_bomb_selftest` 265 passed, 0 failed; `tf_hud_selftest` 163 passed, 0 failed.
- Map reset (J1 run, `TFMAPRESET count func_breakable`): 10/10 before the plant, 5/10 after the explosion (the five `tgt_b` breakables), 10/10 after the restart (`records=10 restored=10 skipped=0 debris=5`).
- Screenshots (1600x900, `.tools/p15j/final/`): `before_plant_clock.png`, `planted_green.png`, `planted_orange.png`, `planted_red.png`, `after_explosion_broken_c2.png`, `restart_intact_host.png`, `defuse_failed_host.png`, `defuse_success_c2.png`, `real_build_clock.png`.
- Real-build smoke: host + client, a time-out round and the restart, no `Host_Error`.
- The evidence site is the Rebel plant spot used by the earlier P15 runs (`tgt_b`, x -1536 y 2680); the five breakables of the other site (`tgt_a`) are covered by the same code and the same count (10 records).
