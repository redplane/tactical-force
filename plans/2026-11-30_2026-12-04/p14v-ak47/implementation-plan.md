# P14v — AK-47 and the 7.62x39mm ammo: implementation plan

- **Task:** P14v (F14.19). Design: `architecture-design.md` (BLOCKED header lifted: the human approved it with all defaults on 2026-12-02;
  the section 8.2 test changes are confirmed; weight 4.3 kg; `xm1014` joins the back-penetration list (Q-V3 yes); CLAUDE.md does not name the 2 % drop (Q-V4 no)).
  The human waived the intermediate gates; this plan is written and followed at once.
- **Branches:** fork `redplane/PrimeXT` `tf/p14v-ak47` from `tf-base-105` -> PR into `master` -> merge -> tag `tf-base-106` (tags fetched right before tagging,
  P14x runs in parallel); hl `features/p14v-ak47` from `main` -> PR bumping the `game/primext` gitlink to `tf-base-106`.
- **Work area:** the separate clone `D:\big-projects\hl-p14v` and its own `dist\x64`; the user's checkout and dist are never touched.

## Changes (fork `game/primext`)

New: `game_shared/weapons/ak47.{h,cpp}`, `server/weapons/weapon_ak47.{h,cpp}`, `server/entities/ammo_762x39.{h,cpp}`, `client/events/ak47_fire_event.{h,cpp}`.
Changed: `game_shared/item_info.h` (bullet), `game_shared/weapons/tf_trigger_mode.h` (`kFullAutoOnly`), `tf_ammo.cpp` (id 25), `tf_ballistics.cpp`, `tf_accuracy.cpp`
(profile `kAK47`, registry row, sustained row 2 %), `tf_carry.cpp`, `tf_weapon_registry.cpp`, `tf_armoury.cpp` (item 4, appended), `tf_occlusion.cpp` (id 28 flash 30),
`client/ammohistory.h` (`MAX_WEAPON_POSITIONS` 16), `client/weapon_predicting_context.cpp`, `client/events/game_event_manager.{h,cpp}`, `server/weapons.cpp`,
`server/entities/armoury_entity.cpp` (comment), the self-test files below, `TACTICAL_FORCE.md`. CMake globs (no list change).
The weapon id is 28, ammo id 25, HUD slot 0 position 10, item slot 1.

## Changes (hl)

- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept): item `4: "weapon_ak47 (CS AK-47) [TF]"`, header comment lists `4 AK-47`.
- New `content/tactical-force/sprites/weapon_ak47.txt`, `events/ak47.sc`.
- New `content/tactical-force/data/weapons/weapon_ak47.json` (`backWeapon` slot 0 row and `ground` row, hand-tuned on screenshots).
- `scripts/import-dev-assets.bat`: AK-47 block (13 files, all-or-nothing, env `TF_AK47_ADDON_DIR`), total 208 -> 221.
- `README.md`: AK-47 paragraph and the env table row. Gitlink `game/primext` -> `tf-base-106`. Planning files and evidence (screenshots are not committed if large; links in the PR).

## Test cases

New (test build): `TestAK47` (weapons selftest), `TestAK47Profile`, `TestAK47Sustained` (accuracy), `TestAK47Context`, `TestAK47ModelLength`, `TestTriggerFullAutoOnly`
(trigger), `TestAK47Crosshair` (crosshair), `TestWeaponSlotTableAK47` (HUD) - the cases listed in design 8.1.
Existing tests touched (all confirmed, design 8.2): `TestModeTable` (13 rows, `autoRows`), `TestLastShotRegistry` (13 rows + AK row), ammo `ById( 26 )` / `Count() == 10`,
armoury `Count() == 13` (two checks) and the unmapped-items loop (`i != 4`), `TestNpcPlayerAnim` literal list row, `TestBackPenetration` `kPrimaryCodes` (+ `ak47`, + `xm1014`),
`TestReloadRateLive` row. Row 11 (entity filter counts) applies only if the run shows it; recorded in the PR.
Existing loops that must pass unchanged with the new data file and model: `TestBackWeapon`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`,
`TestLastShotInstalledModels`, `TestWeaponNames`, `TestWeaponSlotTable`.
In-game (design 8.3): SP `fy_dust_c11`, listen server with a second client, real-build smoke run, back and ground screenshots.

## Database, environment

No database. New optional env var for the import script only: `TF_AK47_ADDON_DIR` (default `%USERPROFILE%\Downloads\avto_kalash_47\Avto_Kalash_47`), documented in the script header and the README table.

## Result (2026-12-02)

- Fork PR redplane/PrimeXT#108 merged, tag `tf-base-107` (P14x took `tf-base-106` first: the branch was rebased onto it; `tf_dev_hold` and `TestDevHold` are intact).
- FGD (CRLF kept), `sprites/weapon_ak47.txt`, `events/ak47.sc`, import block (13 files, total 221), README (paragraph, armoury list, env row) as planned. Data file `content/tactical-force/data/weapons/weapon_ak47.json`:
  back row origin [-4.0, -41.4, -57.5] angles [4.0, -0.8, -71.7] (started with `tf_dev_backweapon_start`, flattened with `tf_dev_backweapon_fit`, then hand-nudged so the muzzle stays up behind the right shoulder like the FAMAS and crouch / crouch-walk do not touch the head: idle gap 0.45 u, flat side 5.9 degrees); ground row origin [-5.2, -49.0, 49.7] angles [-3.7, -3.7, -170.2] (`tf_dev_groundweapon_start ak47 save`).
- Existing tests touched beyond design 8.2 (same class: a list or count that the new row breaks): `TestGetProfile` id list (28), `TestArmouryMode` (AK-47 Full-Auto), `tf_ammo::ById` null list 25 -> 26 (row 3 follow-up), two "one context per registry weapon" lists (`P13m source`, `P14p empty`).
- Q-V3: `xm1014` fails the back-penetration check (crouch-walk torso -3.07, jump torso -1.60 / head 7.10 PENETRATES), so it is not in `kPrimaryCodes`; the XM1014 back row needs its own re-tune (not done here).
- Evidence: `evidence/*.cfg`, `sp-testbuild-engine.log` (all 12 self-test commands, 0 failures), `mp-test-*-engine.log` (listen server + second client), `smoke-real-sp-engine.log`; screenshots are not committed (40 MB): `evidence/shots/` locally.
