# P12d implementation plan: M3 pump shotgun with 12-gauge ammo

## Approval record

- Plan gate: treated as approved in advance by the human ("just do, I only care about the final result", 2026-11-29, relayed by the main session). This plan is written first, then implemented.
- **Risk R1 of the design (five existing self-test guard assertions that adding the M3 breaks by design) is approved.** Approved by the main session under the human's standing instruction "just do, I only care about the final result" (2026-11-29), as the necessary consequence of the human's request to add `weapon_m3`, matching the P11i and P11o precedent. Ammo ID 19 is used as the design recommends. Exactly these edits, and no other existing test:
  1. `client/tf_accuracy_selftest.cpp` `TestGetProfile`: the "ids 0..31 -> nullptr" guard also excepts `WEAPON_M3` (message names 21).
  2. `client/tf_weapons_selftest.cpp` `TestAmmo`: the unused-ID list and message 19 -> 20.
  3. `client/tf_weapons_selftest.cpp` `TestColtPython`: `tf_ammo::ById( 19 ) == NULL` -> `ById( 20 )` (check and message).
  4. same function: `tf_ammo::Count() == 3` -> `== 4` ("four rows").
  5. `client/tf_weapons_selftest.cpp` `TestBoxFate`: an `M3_CODE` branch checking `TF_WEAPON_MODEL( M3_CODE, "w" )`.
  If any other existing test fails, work stops and is reported, not edited.

## Changes

Fork `redplane/PrimeXT`: branch `tf/p12d-m3-shotgun` from `tf-base-26`, PR into `master`, merge, tag `tf-base-27`.

| Path | Change |
|---|---|
| `game_shared/weapons/m3.{h,cpp}` | new: `CM3WeaponContext`, constants with `[RGD]` citations |
| `game_shared/weapons/tf_shotgun_reload.h` | new: pure reload state machine (`CanStart`, `Begin`, `Step`, `PhaseName`) |
| `game_shared/weapons/tf_pellets.h` | new: `Seed( seed, pellet, part )` |
| `game_shared/weapons/tf_ammo.cpp` | row `12gauge` (ID 19, carry 40, box 8) |
| `game_shared/weapons/tf_ballistics.{h,cpp}` | `Falloff` enum, trailing `BulletDef` fields, 12-gauge row, `DamageAtDistance` Linear branch |
| `game_shared/weapons/tf_accuracy.cpp` | `kM3` Fixed profile + registry row |
| `game_shared/weapons/tf_weapon_registry.cpp` | `{ "m3", "weapon_m3", WEAPON_M3 }` |
| `game_shared/item_info.h` | `BULLET_PLAYER_12GAUGE` |
| `server/weapons/weapon_m3.{h,cpp}`, `server/entities/ammo_12gauge.{h,cpp}` | new entities (CAWP / CAmmo338Mag pattern) |
| `server/weapons.cpp`, `server/client.cpp`, `server/server_weapon_layer_impl.cpp` | precache; `iuser3` interrupt flag; pellet seeds |
| `client/weapon_predicting_context.cpp`, `client/client_weapon_layer_impl.cpp` | `WEAPON_M3` case + `iuser3`; pellet seeds |
| `client/events/m3_fire_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}` | new event (anim, sound, delayed shell, no tracer) |
| `client/tf_weapons_selftest.cpp`, `client/tf_accuracy_selftest.cpp` | new test functions + the five R1 guard edits |
| `TACTICAL_FORCE.md` | new section "M3 pump shotgun and the 12-gauge ammo (P12d)" |

`hl` repo: branch `features/p12d-m3-shotgun` from `main`: `scripts/import-dev-assets.bat` (13 all-or-nothing rows, 54 -> 67, `:check` subroutine, `TF_M3_ADDON_DIR`), `scripts/run.bat` (M3 warning), `content/tactical-force/sprites/weapon_m3.txt`, `content/tactical-force/events/m3.sc`, `README.md`, the gitlink bump to `tf-base-27`, this plan and `evidence/`.

## Deviations from the design (judgement calls)

- The design's `Reload()` calls `SetAnimation( PLAYER_RELOAD )`. That enumerator does not exist (`PLAYER_ANIM` has IDLE, WALK, JUMP, SUPERJUMP, DIE, ATTACK1) and no TF weapon plays a third-person reload animation, so the M3 does not either.
- Everything else follows the design as written.

## Test cases

New (dev build, `TF_DEV_TESTS`):

- `tf_weapons_selftest`: `TestM3Data` (ammo by name/id, bullet row and its constants, other rows stay CsPower, registry, asset macros and path lengths, constants, enum, speed 230, `DefaultMagazinesFor` and `ForNewWeapon`, map filter), `TestM3Damage` (0, negative, 5 m, 15 m, 20 m, 25 m, 32.5 m, 40 m, 45 m, 50 m, 60 m, 3000, beyond 3000, slope ends, monotonic, bounds, six pellets = 90, head/stomach/leg, a logged 5/15/32.5/50/60 m table), `TestPelletSeeds`, `TestShotgunReload` (`CanStart`, `Begin`, every row of the `Step` table, invalid phases, `PhaseName`, five frame-loop simulations: full reload, interrupt at the 3rd insert, hold through after_reload, Fire during start, reserve runs out).
- `tf_accuracy_selftest`: `TestM3Profile` (Fixed, tiers equal the P10a fixture, secondary = primary, stand/duck/run/air/walk/top speed, unchanged after 10 shots).

## Existing tests touched

Only the five R1 edits above (approved). All other existing self-tests must stay green.

## Smoke runs (evidence in `evidence/`)

Clean x64 release build and `TF_DEV_TESTS` build; all self-test commands; import script (twice, tampered copy, empty folder); SP runs on `fy_dust_c11` (give, fire, hold, reload, interrupts, empty magazine, shells, speed, ammo, drop, thirdperson, edge cases, rename-away); listen server with a second client at `cl_lw 1` and `cl_lw 0`. No `Host_Error`.

## Database impact

None. No DB diagram.

## New environment variables

`TF_M3_ADDON_DIR` (optional, default `%USERPROFILE%\Downloads\benelli_super_90`), read only by `scripts\import-dev-assets.bat`; documented in `README.md`. No secrets.
