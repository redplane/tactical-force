# P13d — Dragunov: implementation plan (developer, 2026-11-30)

Authorised by the human (relayed by the coordinator): the design (every open question at the architect's default, OQ-D7 / OQ-D8: magazine 10 + 1 chambered round; F-1: MaxCarry 90 kept)
and the existing self-test changes of design 8.1 are approved; for this batch the stop-for-approval gate on implementation plans is waived ("keep working, I only care about the final result").
`description.txt`: the DRAFT line was replaced by a change note (confirmation gate); nothing else changed.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p13d-dragunov` from `tf-base-53`, PR into `master`, merge, tag `tf-base-54`. The AR-10 files are the template:

| Path | Change |
|---|---|
| `game_shared/weapons/dragunov.{h,cpp}` | new: `CDragunovWeaponContext : CScopedWeaponContext` (id 24, 10 + chamber, Semi only, 0.25 s, reload 3.5 s, zoom FOV 40, `SetSustainedAccuracy( 65, 5, 1.5 )`, CS G3SG1 kick range) |
| `game_shared/item_info.h`, `tf_ballistics.cpp` | `BULLET_PLAYER_762NATO_DRAGUNOV` (= 19): 80 / 0.98 / 8192 |
| `tf_ammo.cpp`, `tf_carry.cpp` | ammo `762nato` (id 23, MaxCarry 90, box 10, `ammo_762nato`); DefaultCarry 30 |
| `tf_accuracy.cpp` | `kDragunov` (Settle, built like `kAR10`, see the decision below), registry row and the **`SustainedFor` row** ( 65, 5, 1.5, burst 5 ) |
| `tf_scope.cpp`, `tf_weapon_registry.cpp`, `tf_armoury.{h,cpp}` | scope row (FOV 40), registry row (SniperRifle, Semi only), armoury item 9 appended (`At( 9 )`) |
| `server/weapons/weapon_dragunov.{h,cpp}`, `server/entities/ammo_762nato.{h,cpp}`, `server/weapons.cpp`, `server/client.cpp`, `armoury_entity.cpp` | entity, ammo box, precache, comments |
| `client/events/dragunov_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `weapon_predicting_context.cpp` | event, registration, prediction |
| `client/*selftest*.cpp`, `TACTICAL_FORCE.md` | new cases, the approved changes, the Dragunov section and a note in the P12u section |

`hl`, branch `features/p13d-dragunov`: FGD (`9: "weapon_dragunov (CS G3SG1) [TF]"`, header lists item 9; CRLF kept), `sprites/weapon_dragunov.txt`, `events/dragunov.sc`,
`scripts/import-dev-assets.bat` (**16-file** all-or-nothing Dragunov block, `TF_DRAGUNOV_ADDON_DIR`, total 138 -> 154; the design said 15 but lists 16 rows), `README.md` (section + env row), gitlink -> `tf-base-54`, `evidence/`.

## Decisions taken (design left them open or its table was inconsistent)

- **Spread table (design D4):** built "like `kAR10`" as D4 says, from the CS G3SG1 structure: standing 0.055 x ( 1 - acc ), ducking 0.035 x ( 1 - acc ), **moving a flat 0.15 and the unscoped term a flat + 0.025** (what CS and the AR-10 do),
  air 0.2025 (right after a shot) in both columns. D4's own numbers scale the moving and the unscoped terms by ( 1 - acc ) too; that is not the CS formula, so the tests assert the AR-10-style values. Settle time 1.433 s, hold 0.
- **HUD slot and position:** Primary slot (key 1), position 8 (the lowest free after the P90's 7). Weight 20 (CS G3SG1).
- Kick up 0.75..1.75, side +-0.75 (design D11); idle times and dry-fire delay as the AR-10; the deploy extension `ak47` (the SniperRifle class set); ammo icon `72 72 24 24` of `640hud7`, select icons `0 180 170 45`.
- `TestDragunovModelLength` reports SKIP when the model is not installed (the AR-10's version fails).

## Test cases

`tf_weapons_selftest` `TestDragunov`; `tf_accuracy_selftest` `TestDragunovProfile`, `TestDragunovSustained`, `TestDragunovPunch`; `scope_selftest` `TestDragunovScope`; `tf_trigger_selftest`
`TestDragunovContext` (includes the live sustained-fire run 100 -> 65), `TestDragunovModelLength`; `crosshair_selftest` `TestDragunovCrosshair`. Contents as design section 8.

## Existing tests touched

Approved (design 8.1): trigger registry `Count() == 10`; weapons `tf_ammo::Count() == 8` and `ById( 24 ) == NULL`; the unmapped-item loop (`i != 9`) and armoury `Count() == 10`.
Mechanical "new weapon row" whitelists NOT in 8.1 (same kind as P13b / P13c, flagged in the PR): accuracy `TestGetProfile` (`i != WEAPON_DRAGUNOV`), weapons ammo `ById` "nobody else" list (23 -> 24) and the
world-model guard (Dragunov branch). `TestModeTable` and `TestArmouryMode` need nothing (the Dragunov is Semi only like the AR-10).

## Database / environment

No database. New variable (import script only, no secret): `TF_DRAGUNOV_ADDON_DIR` (README table). `TF_SCOPE_ADDON_DIR` and `CS_ROOT` are reused.
