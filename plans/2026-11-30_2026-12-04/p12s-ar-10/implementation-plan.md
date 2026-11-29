# P12s — AR-10: implementation plan (developer, 2026-11-30)

Authorised by the human (relayed by the launcher): the design, every open question at the architect's defaults (OQ-S3 = 30 + 1 chambered round) and the five
existing self-test changes of design section 8.1 are approved; the work goes straight to implementation (no second approval stop), per the human's
"I only care about the final result, so keep working".

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12s-ar-10` from `tf-base-42` (`0366d3e`), PR #43 into `master`, tag `tf-base-43`:

| Path | Change |
|---|---|
| `game_shared/weapons/ar10.{h,cpp}` | new: `CAR10WeaponContext : CScopedWeaponContext`, constants (id 20, `[RGD]` cited), `ar10::SpeedPenaltyFor`, `ar10_e` |
| `game_shared/item_info.h`, `tf_ballistics.cpp` | `BULLET_PLAYER_556NATO_AR10` (= 16), 70 / 0.98 / 8192 |
| `game_shared/weapons/tf_accuracy.cpp` | profile `kAR10` (Settle) + registry row |
| `game_shared/weapons/tf_recoil.{h,cpp}` | `CsSniperPunch` |
| `tf_carry.cpp`, `tf_weapon_registry.cpp`, `tf_scope.cpp`, `tf_armoury.{h,cpp}` | one row each (carry 90; SniperRifle, Semi only; FOV 40 scope row; armoury item 21 appended) |
| `server/weapons/weapon_ar10.{h,cpp}`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `server/client.cpp` | entity, precache, comment, include |
| `client/events/ar10_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp` | event, factory case |
| `client/*selftest*.cpp` | new cases (below) and the five approved changes |
| `TACTICAL_FORCE.md` | AR-10 section |

`hl`, branch `features/p12s-ar-10`: `content/tactical-force/events/ar10.sc`, `sprites/weapon_ar10.txt`; `scripts/import-dev-assets.bat` (AR-10 block, 12 files,
96 -> 108; `TF_AR10_ADDON_DIR`); `README.md`; gitlink -> `tf-base-43`; this folder's `evidence/`.

Deviation from the design text: the fire event uses the FAMAS / AUG shell start offsets (up -8, forward 4, right 6) instead of the CS right-handed
(17, -8, 10): the design said "tuned by E7", which was not done (see the evidence README).

## Test cases

`tf_weapons_selftest` `TestAR10`; `tf_accuracy_selftest` `TestAR10Profile`, `TestCsSniperPunch`; `tf_trigger_selftest` `TestAR10Context`, `TestAR10ModelLength`;
`scope_selftest` `TestAR10Scope`; `crosshair_selftest` `TestAR10Crosshair`. Contents as design section 8.2.

## Existing tests touched

Only the five approved changes of design 8.1: trigger `TestModeTable` (count 7, AR-10 joins the Semi-only rows), accuracy `TestGetProfile` (id 20), weapons
world-model guard (AR-10 branch), FAMAS armoury checks (`Find( 21 )` no longer NULL, `Count() == 7`), `TestArmoury` (item 21 mapped, `Count() == 7`,
`At( 6 )`). No change beyond 8.1: `TestArmouryMode` (the P12r extra) needs none, because the AR-10 is Semi-only and gives Semi.

## Database / environment

No database. New variable (import script only, no secret): `TF_AR10_ADDON_DIR` (README table).
