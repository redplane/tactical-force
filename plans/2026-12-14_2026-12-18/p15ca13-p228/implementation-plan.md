# P15ca.13 SIG P228: implementation plan (developer, 2026-12-19)

Pre-approved by the coordinator (the human delegated the process gates); the design `architecture-design.md` is final and this plan stays inside it.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ca13-p228` from `tf-base-283`, PR into `master`, merge, tag `tf-base-284` (latest + 1, re-read before tagging).
- hl: `features/p15ca13-p228` from `main` (gitlink bump, content, import script, README, this folder, evidence, `../p15ca-execution.md`). Own worktree `D:\big-projects\hl-p15ca13` and own `dist\x64`.

## Changes (as design section 7)
- Fork new: `game_shared/weapons/p228.{h,cpp}`, `server/weapons/weapon_p228.{h,cpp}`, `server/entities/ammo_357sig.{h,cpp}`, `client/events/p228_fire_event.{h,cpp}`.
- Fork changed: `game_event_manager.{h,cpp}`, `weapon_predicting_context.cpp`, `item_info.h`, `tf_ammo.{h,cpp}` (row id 13, `kFirstTFAmmoId` 16 -> 13), `tf_ballistics` (bullet def + `BulletForWeapon`), `tf_accuracy` (`kP228`), `tf_carry` (39), `tf_weapon_registry`, `tf_occlusion` (case 48), `tf_armoury.{h,cpp}` (item 28), `tf_loadout_choice.cpp` (cost 2), `server/weapons.cpp`, `armoury_entity.cpp`, `TACTICAL_FORCE.md`, the self-test files; `tf_muzzle_flash.cpp` only if the measured flash is >10 % larger (D18).
- hl: `content/tactical-force/data/weapons/weapon_p228.json` (ground row only), `sprites/weapon_p228.txt`, `events/p228.sc`, the FGD (CRLF kept: armoury item 28, header, `weapon_p228` equip label), `scripts/import-dev-assets.bat` (13-file all-or-nothing P228 block, `call :skin p228`, total 392 -> 405, D23 fix), `README.md` (paragraph, armoury list, `TF_SKINS_DIR` row, BEL fixes D23).

## Tests (design section 8)
New: `TestP228`, `TestP228Context`, `TestP228Profile`, `TestP228NamedSet`, `p228` pinned in `TestInstalledViewModelProfiles`, muzzle-flash row, `TestLoadoutCosts` row, `tf_test_loadout p228` stage. Automatic: registry / catalogue / bullet / ground / data-file integrity tests.
Existing tests touched (counts and list memberships only, approved): armoury `Count() == 28` (+ unmapped list), `tf_ammo::Count()` 17 / 14, registry 36, catalogue 32 (Secondary 9), the one-context-per-weapon lists, named-set / hold / npc / vip / bot lists.

## Database / env
None. No new environment variable (the P228 sounds hang off the existing `TF_SKINS_DIR`).

## Evidence
Import (13 + models), self-tests, SP and MP play, armoury / equip, fy_ / as_, loadout, ground fit, real-build smoke: `evidence/`.
