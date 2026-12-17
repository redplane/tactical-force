# P15ca.1 implementation plan: the AUG A3 replaces the AUG A1

Developer plan (2026-12-17). The human pre-approved this batch and wants it hands-off, so this plan is written and implemented in the same run. Design: `architecture-design.md` (all defaults accepted: RPM 650-750, class `weapon_aug`, code `aug-a3`, id 19, retired-name migration for `weapon_auga1`).

## Branches / PR plan
- Fork `redplane/PrimeXT`: `tf/p15ca1-aug-a3` from `tf-base-270`; rebased onto the latest merged tag (P15ca.2 / .3) before the PR; PR into `master`, merge commit, tag the next free `tf-base-N` (expected 273).
- hl: `features/p15ca1-aug-a3` (gitlink bump, content, scripts, README, this folder), stacked on the previous task's hl branch while that PR is open, else `main`.

## Changes (fork `game/primext`)
Renamed with `git mv` semantics (content kept, identifiers renamed): `game_shared/weapons/aug_a1.{h,cpp}` -> `aug_a3.{h,cpp}`, `server/weapons/weapon_auga1.{h,cpp}` -> `weapon_aug.{h,cpp}` (entity `CAug`), `client/events/auga1_fire_event.{h,cpp}` -> `aug_fire_event.{h,cpp}`.
Mechanical rename (`AUGA1_*` -> `AUGA3_*`, `weapon_auga1` -> `weapon_aug`, `aug-a1` -> `aug-a3`, `AUG A1` -> `AUG A3`, `CAugA1WeaponContext` -> `CAugA3WeaponContext`, namespace `auga3`, event `aug`): `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/{item_info.h,tf_loadout_choice.cpp,tf_vip_ban.h}`, `game_shared/bot/tf_bot_loadout.cpp`, `game_shared/npc/tf_npc_loadout.h`, `game_shared/weapons/{galil.h,m4a1.h,sg552.h,tf_accuracy.cpp,tf_armoury.{h,cpp},tf_back_weapon.cpp,tf_ballistics.cpp,tf_carry.cpp,tf_gun_weapon.h,tf_player_anim.cpp,tf_rate_of_fire.{h,cpp},tf_scope.cpp,tf_weapon_registry.cpp}`, `server/{client,game,weapons}.cpp`, `server/entities/armoury_entity.cpp`, 13 self-test files under `client/`.
Hand edits: `aug_a3.h` (fallback shoot 32 frames, baked sound note, header), `weapon_aug.cpp` (precache of the six `weapons/aug-a3/aug_*.wav`), `tf_loadout_choice.cpp` (`kRetired` row `weapon_auga1 -> weapon_aug`), `tf_weapon_registry.cpp` comment, `TACTICAL_FORCE.md` (AUG section, new P15ca.1 section).
No new weapon id, ammo, cvar or message. Database / API: none. New env var: `TF_AUGA3_SOUND_DIR` (replaces `TF_AUGA1_SOUND_DIR`).

## Changes (hl)
- `content/tactical-force/data/weapons/weapon_auga1.json` -> `weapon_aug.json` (class `weapon_aug`; back and ground rows re-tuned for the new p_ model on screenshots), `events/auga1.sc` -> `aug.sc`, `sprites/weapon_auga1.txt` -> `weapon_aug.txt` (cells `weapons/aug-a3/select*_aug-a3`).
- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept): header "7 AUG A3 (weapon_aug, P15ca.1)", item 7 `weapon_aug (CS AUG) [TF]`.
- `scripts/import-dev-assets.bat`: AUG block rewritten (12 files: the fire sound through `:convert`, six model sounds copied, dry fire, zoom, 2 select cells, reticle; all-or-nothing, SHA-256 pinned; converted hash `d25d6582...`), `TF_AUGA3_SOUND_DIR` header and default, total 359 -> 361, `call :skin aug-a3` replaces `call :skin aug-a1 aug`.
- `README.md` (AUG section, import counts, env table), `CLAUDE.md` and the four agent files ("today only the AUG A3: 650-750").
- gitlink `game/primext`, this folder (`description.txt`, `architecture-design.md`, `implementation-plan.md`, `evidence/`).
- Content files listed for the PR: `content/tactical-force/data/weapons/weapon_aug.json` (back-weapon data file and ground row).

## Test cases
Existing self-tests are renamed mechanically and all stay green: `TestAugA3` (`tf_weapons_selftest`), `TestAugA3Profile`, `TestAugA3Scope`, `TestLoadoutCatalogueCoversRegistry`, `TestBulletForWeaponCoversGuns`, `TestMigratedModelsComplete`, `TestBackWeapon`, `TestBackPenetration`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestChamberRule`, `TestVipBanAgreement`, TFROFTEST stages.
- Existing tests touched (design 7.2, authorised by the requirement): the OQ-R7 registry line in `tf_weapons_selftest.cpp` (`weapon_aug` is now the class; `weapon_auga1` and `aug-a1` resolve to nothing), the A1 fallback shoot length (31/35 instead of 51/35), `tf_viewmodel_style_selftest.cpp` `pinned[]` (adds `aug-a3`, fov 74).
- New: `tf_loadout_selftest.cpp` `TestLoadoutRetiredAug` (the retired name maps to `weapon_aug`; no alias in the registry; wire token `auga1` accepted as the AUG A3; a stored profile with `weapon_auga1` loads as `weapon_aug`).

## Evidence (test build, own worktree dist, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`)
Import log, self-test totals, SP and MP runs (first person idle / draw_initial / reload / shot / zoom, third person, back, ground), armoury item 7, a stored `weapon_auga1` profile loading as the AUG A3, real-build smoke run (`scripts\smoke-map.bat`). Screenshots (small JPGs) in `evidence/`.

## Outcome notes (developer, after implementation)
- Rows: `weapon_aug.json` back `{ 6.6, -44.8, -51.1 } / { -0.1, 8.9, -73.9 }` (`tf_dev_backweapon_fit aug-a3 0`, nearest gap 0.01 u, flat side 0.2 degrees off the back), ground `{ -0.7, -42.9, 50.5 } / { -0.1, 2.5, -170.5 }` (`tf_dev_groundweapon_start aug-a3 save`).
- Extra existing-test changes found while running (flagged): `tf_weapon_registry integrity` (naming rule class = weapon_ + code without hyphens gets the one exception aug-a3 -> weapon_aug), `P13l ... tf-base-61 constants` fixture (AUG row replaced by the A3 row), `tf_trigger_selftest` AUG fallback shoot 1.457 s -> 0.886 s lines.
- Pre-existing failures not from this task: 4 P13l / P13p log-capture checks in `tf_weapons_selftest` (the TFDATA warning moved to `Con_DPrintf` in P15bz.1); `tf_hud_selftest` crashes in `TestArmourReadout` (`CHudHealth::VidInit`) when run from a startup cfg (not run in the evidence).
- Evidence folder: scratch cfgs, selftest summary, SP / MP logs, first-person, back and ground screenshots (JPG), import hashes.
