# P13c — FN P90: implementation plan (developer, 2026-11-30)

Authorised by the human (relayed by the coordinator): the design (every open question at the architect's default, design section 14) and the existing self-test
changes of design 8.1 are approved; for this batch the stop-for-approval gate on implementation plans is waived ("keep working, I only care about the final result").
`description.txt`: the DRAFT line was replaced by a change note (confirmation gate); nothing else changed.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p13c-p90` from `tf-base-52`, PR into `master`, merge, tag `tf-base-53`. The P13b files are the template (same shape):

| Path | Change |
|---|---|
| `game_shared/weapons/p90.{h,cpp}` | new: `CP90WeaponContext` (id 23, 50 + chamber, 0.066 s, reload 3.4 s, penalty 5, `carbine` deploy extension, `CsKickBack` tiers, tracer and muzzle flash) |
| `game_shared/item_info.h`, `tf_ballistics.cpp` | `BULLET_PLAYER_57MM` (= 18): 21 / 0.885 / 8192 |
| `tf_ammo.cpp`, `tf_carry.cpp` | ammo `57mm` (id 22, 100, box 50, `ammo_57mm`); DefaultCarry 100 |
| `tf_accuracy.cpp` | `kP90` (see the decision below) + registry row; no `SustainedFor` row |
| `tf_weapon_registry.cpp`, `tf_armoury.{h,cpp}` | P90 row (SubmachineGun, Semi + Full-Auto, default Full-Auto); armoury item 2 appended (`At( 8 )`) |
| `server/weapons/weapon_p90.{h,cpp}`, `server/entities/ammo_57mm.{h,cpp}`, `server/weapons.cpp`, `server/client.cpp`, `armoury_entity.cpp` | entity, ammo box, precache, comments |
| `client/events/p90_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `weapon_predicting_context.cpp` | event, registration, prediction |
| `client/*selftest*.cpp`, `TACTICAL_FORCE.md` | new cases, the approved changes, the P90 section |

`hl`, branch `features/p13c-p90`: FGD (`2: "weapon_p90 (CS P90) [TF]"`, header lists item 2; CRLF kept), `sprites/weapon_p90.txt`, `events/p90.sc`,
`scripts/import-dev-assets.bat` (15-file all-or-nothing P90 block, `TF_P90_ADDON_DIR`, total 123 -> 138), `README.md` (section + env row), gitlink -> `tf-base-53`, this folder's `evidence/`.

## Decisions taken (design left them open)

- **Accuracy kind: Rifle, not Shots.** The CS P90 has a 0.2 rest accuracy (deploy, reload) which the Shots kind does not have (it returns 0 with no counted shots); the Rifle kind has `accRest`,
  the `k^2` exponent and the cap, with all offsets 0. Spread = tier x acc: air 0.3, moving 0.115, ducking and standing 0.045; acc 0.2 / min( 0.45 + k^2 / 175, 1.0 ).
- **Speed step (design D2):** the CS hard step above 170 u/s is not reproduced; the existing linear speed blend (1 to 250 u/s) is kept (as the FAMAS R-B3), no new profile field.
- **HUD slot and position:** Primary slot (key 1), position 7 (the lowest free after the MP7's 6). Weight 26 (CS P90).
- Idle after a shot 2.0 s (as the MP7). Select icons `0 0 170 45` (the design), ammo icon `120 96 24 24` of `640hud7`.

## Test cases

`tf_weapons_selftest` `TestP90`; `tf_accuracy_selftest` `TestP90Profile`; `tf_trigger_selftest` `TestP90Context`, `TestP90ModelLength` (SKIP when not installed); `tf_player_anim_selftest`
(`terror.mdl` has the `carbine` sequences; the P90 has the SubmachineGun set); `crosshair_selftest` `TestP90Crosshair`. Contents as design section 8.

## Existing tests touched

Approved (design 8.1): trigger registry `Count() == 9`; weapons `tf_ammo::Count() == 7` and `ById( 23 ) == NULL`; the unmapped-item loop (`i != 2`) and armoury `Count() == 9`.
Mechanical "new weapon row" whitelists NOT in 8.1 (same kind as P13b's, flagged in the PR): accuracy `TestGetProfile` (`i != WEAPON_P90`), trigger `TestModeTable` (the P90 row counts with the MP7 row)
and `TestArmouryMode` (P90 gives Full-Auto), weapons ammo `ById` "nobody else" list (22 -> 23) and the world-model guard (P90 branch).

## Database / environment

No database. New variable (import script only, no secret): `TF_P90_ADDON_DIR` (README table).
