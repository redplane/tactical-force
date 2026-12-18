# P15ca.9 Serbu Super-Shorty: implementation plan (developer, 2026-12-18)

Status: PLAN ONLY, waiting for approval. No code written. Design: `architecture-design.md` (human approved 2026-12-18: Q-T yes, Q1 `weapon_serbu`, Q2 the M3's cone / kick / cycle, Q3 no armoury item, Q4 the M3 HUD cell).

## 1. Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15ca9-serbu-shotty` from `tf-base-277`; before the PR, rebase on P15ca.8's tag (expected `tf-base-278`; wait for it), re-count (registry 35, catalogue 31, Secondary 8, import total 392); PR into `master`, merge, tag `tf-base-279`.
- `hl`: branch `features/p15ca9-serbu-shotty`, stacked on P15ca.8's hl PR (base = its branch); gitlink bump to `tf-base-279`.
- Own worktree and own `dist`; never `D:\big-projects\hl\dist\x64` for evidence; never kill the human's game.
- Final production build (after merge, only when the human's game is not running): `scripts\build-game.bat x64` in the main checkout; copy ONLY the Serbu's files (and P15ca.8's per its plan) into `D:\big-projects\hl\dist\x64`, never a full `import-dev-assets.bat` there (it would overwrite the hand-edited `fy_dust_c11.bsp`).

## 2. Changes

### Fork, new (6)
`game_shared/weapons/serbu.{h,cpp}` (m3 template, `SERBU_*` constants, `WEAPON_SERBU 47`, chamber false, shotgun set, `serbu::kReloadRules = { true }`, `CSerbuWeaponContext`), `server/weapons/weapon_serbu.{h,cpp}` (`CSerbu`, `LINK_ENTITY_TO_CLASS( weapon_serbu )`, precache v_/p_, 12gauge shell, fire sound, dry click, baked `serbu_pump` / `serbu_insertshell`, event; no `w_`), `client/events/serbu_fire_event.{h,cpp}` (`CSerbuFireEvent`, M3 template, shell at 0.552 s, none on the last shell).

### Fork, changed
`client/events/game_event_manager.{h,cpp}` (`RegisterSerbuEvents`), `client/weapon_predicting_context.cpp` (`case WEAPON_SERBU`), `game_shared/weapons/tf_ballistics.cpp` (`BulletForWeapon` row `{ WEAPON_SERBU, BULLET_PLAYER_12GAUGE, 6 }`, M3 def row untouched), `tf_accuracy.cpp` (`kSerbu` profile, row, no `SustainedFor` row), `tf_carry.cpp` (carry 32), `tf_weapon_registry.cpp` (row after Beretta; `WeaponClass::Pistol`, shotgun set), `tf_muzzle_flash.cpp` (`kWeaponScales` row 0.40), `tf_occlusion.cpp` (`case 47` flash 50), `game_shared/tf_loadout_choice.cpp` (`weapon_serbu`, `serbu`, Secondary, "Serbu Super-Shorty", cost 5), `server/weapons.cpp` (precache), `server/game.cpp` (`tf_test_weaponanim` setups `serbu-full/-empty/-1/-noreserve`, `fromEmpty` in report; test build only), `server/tf_loadout_test.cpp` (stage `serbu`), `TACTICAL_FORCE.md` (Serbu section, chamber and shotgun-set sections, id 47). No change to `item_info.h`, armoury, bots, VIP list.

### hl
New: `content/tactical-force/data/weapons/weapon_serbu.json` (ground row only, tuned with `tf_dev_groundweapon_*` on screenshots, side by side with the M3), `content/tactical-force/sprites/weapon_serbu.txt`, `content/tactical-force/events/serbu.sc`.
Changed: `content/tactical-force/tactical-force-cs.fgd` (CRLF kept, verified with `file`: header comment line, `game_player_equip` key `weapon_serbu`; armoury list untouched), `scripts/import-dev-assets.bat` (all-or-nothing Serbu block after the M3 block, 6 sources with the pinned SHA-256, skip line, `call :skin serbu-shotty`, header weapon list, total 386 -> 392 recounted after rebase), `README.md` (paragraph), `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks (chamber exceptions and shotgun-set text; blocks kept identical), the `game/primext` gitlink, this folder with `evidence/`.
FGD change is listed in the PR as required. New env vars: none. Database: none.

## 3. Test cases (test build self-tests)

New: `TestSerbu`, `TestSerbuShotgunSim`, `TestSerbuContext`, `TestSerbuProfile`, a Serbu row in `TestMuzzleFlash`, `TestLoadoutCosts` row (`serbu` 5), `TestInstalledViewModelProfiles` row `{ serbu-shotty, 74, 1 }`, `tf_test_loadout` stage `serbu` (SP and MP rules), with exactly the cases listed in design 8.1: constants and registry row, Resolve by code/class, `BulletForWeapon` equals the M3's, pellet damage curve, carry (`ForNewWeapon`), item info, catalogue/cost, as_ not banned, no back row but ground row, muzzle scale 0.40 and flash 50, no armoury item; reload sims (empty, 1, full refused, reserve 1, pull during start, pull during insert, installed-model lengths); trigger/cycle/dry-click/draw/shell timing; sustained defaults; loadout stages incl. the 12-gauge shared pool and the budget refusals. Automatic tests that must pass un-skipped: `TestShotgunModelsComplete`, `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, `TestVipBanAgreement`, `TestWeaponNames`.

## 4. Existing tests touched (approved by the human, Q-T)

- `TestChamberRule` (`tf_weapons_selftest.cpp`): Serbu joins the exceptions, count 12 -> 13 (recounted after the rebase), message and macro check name it.
- Shotgun-set registry check (`tf_weapon_anim_selftest.cpp`): 2 -> 3 rows, Serbu has `shotgunAnims`.
- `TestInstalledViewModelProfiles`: shotgun-set models check all 14 sequences (stronger).
- Counts: registry 34 -> 35 (`tf_trigger_selftest`), catalogue 30 -> 31 and Secondary 7 -> 8 (`tf_loadout_selftest`); the one-context-per-weapon lists, hold-ext rows, NPC/VIP/bot lists, `TestMuzzleFlash` scale checks, and the HUD/crosshair lists only if they enumerate shotguns: list additions only.
Anything failing outside this list: stop and report.

## 5. Verification and evidence

Test build (`scripts\build-game.bat x64 test`) and real build both clean; self-tests green via the usual run; import run in the worktree dist (6 files, 392); evidence per design 8.4 steps 1-9 (SP and MP, screenshots in `evidence/` as small JPGs, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`); real-build smoke SP and MP, no `Host_Error`; step 10 as in section 1.

## 6. Questions for the human

None open. Dependency note: implementation waits for P15ca.8's tag (`tf-base-278`) before the PR; coding may start from `tf-base-277` and rebase.

## 7. Implemented (2026-12-18)

- Fork PR redplane/PrimeXT#279 merged, tag `tf-base-279` (commit `aed7d8f3`), rebased on `tf-base-278` (P15ca.8); hl gitlink bumped to it. Counts after the rebase: registry 35, catalogue 31 (Secondary 8), import total 392, no-chamber weapons 13, registry guns 26.
- Beyond the plan (flagged): the registry-integrity naming rule (`TestWeaponRegistry`: class = `weapon_` + code without hyphens) gets a third exception `serbu-shotty` -> `weapon_serbu` (as `aug-a3`, `beretta-m9`); the bot bullet-table check (`TestBulletForWeaponCoversGuns`) treats `shotgunAnims` rows as shotguns (the Serbu is class Pistol with 6 pellets); `TestMuzzleFlash` override-table check expects the one Serbu row.
- Files in hl: `content/tactical-force/data/weapons/weapon_serbu.json` (ground row from `tf_dev_groundweapon_start serbu-shotty save`, judged on `evidence/sp-ground-m3-vs-serbu.jpg`), `sprites/weapon_serbu.txt`, `events/serbu.sc`, FGD (header comment and `game_player_equip` key, CRLF kept), import block + `call :skin serbu-shotty` (6 files, total 392), README, CLAUDE.md and the three agent wiring blocks (chamber and shotgun-set text).
- Evidence: `evidence/` (screenshots, scratch cfgs, selftest summary, SP / MP logs, real-build smoke logs).
- Open for the human: R1 (the first-person muzzle flash is not at the barrel end: `sp-fp-shot-flash-R1.jpg`; the model's attachment 0 is `silencer_mount` at (0, 0, 0)).
