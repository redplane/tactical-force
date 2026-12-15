# P15bl.1 implementation plan: the FN Five-seveN

Phase: PLAN (no code yet). Design: `architecture-design.md` (READY, human decisions in section 10). Section and D-numbers below refer to it.

## 1. Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15bl1-five-seven` from the latest `tf-base-N` tag at implementation time (`tf-base-247` today; the design says 246, so re-check), PR into `master`, merge, tag `tf-base-N+1`.
- `hl`: branch `features/p15bl1-five-seven` from `main`; carries content, import script, README, this plan, evidence, and the `game/primext` gitlink bump. PR into `main`. Not stacked (no open dependency).
- Work in a git worktree with its own `dist` (never the human's `dist\x64`). No engine or mainui change.
- Ordering with siblings: P15bn.1 (TMP secondary) stacks after this PR and takes HUD position 5. P15bm.1 is independent. Expected merge conflicts with P15bn.1 are in the shared tables (registry, armoury Count, catalogue counts, self-test counts); P15bn.1 rebases on this.

## 2. Changes

### 2.1 Fork (`game/primext`), 6 new files
- `game_shared/weapons/fiveseven.h`, `fiveseven.cpp` (template `deagle.{h,cpp}`; constants per design 4.1, each with `[RGD] file:line`)
- `server/weapons/weapon_fiveseven.h`, `.cpp` (`CFiveSeven`, `LINK_ENTITY_TO_CLASS( weapon_fiveseven, ... )`, precaches per 4.2, no `w_`)
- `client/events/fiveseven_fire_event.h`, `.cpp` (`CFiveSevenFireEvent`)

### 2.2 Fork, changed files (design 4.2)
- `client/events/game_event_manager.{h,cpp}` (`RegisterFiveSevenEvents`)
- `client/weapon_predicting_context.cpp` (`case WEAPON_FIVESEVEN`)
- `game_shared/item_info.h` (append `BULLET_PLAYER_57MM_FIVESEVEN`)
- `game_shared/weapons/tf_ballistics.cpp` (bullet def row + `BulletForWeapon` row 45, 1 pellet)
- `game_shared/weapons/tf_accuracy.cpp` (`kFiveSeven` Pistol profile + row; no `SustainedFor` row)
- `game_shared/weapons/tf_carry.cpp` (60)
- `game_shared/weapons/tf_weapon_registry.cpp` (row appended after UMP-45, `NAMED_ANIMS true`, Pistol)
- `game_shared/tf_loadout_choice.cpp` (Secondary row after `weapon_deagle`)
- `game_shared/weapons/tf_armoury.{h,cpp}` (row `{27,"weapon_fiveseven","Five-SeveN"}` appended; Count 25 -> 26), `server/entities/armoury_entity.cpp` (comment)
- `game_shared/weapons/tf_occlusion.cpp` (`case 45`, flash 10)
- `server/weapons.cpp` (`UTIL_PrecacheOtherWeapon`)
- `TACTICAL_FORCE.md` (Five-seveN section, armoury 27, id 45)
- No change (D14): `tf_bot_loadout`, `tf_npc_weapon`, `tf_vip_rules`, `tf_speed`, `tf_version.h`.
- Weapon id 45, HUD slot 1 (`iSlot 1`) position 4, weight 5, SELECTONEMPTY. `FIVESEVEN_CHAMBER true`, defaults for sustained accuracy, no RPM range, `tf_trigger::kSemiOnly`.

### 2.3 hl repo (content, `content/tactical-force/`)
- New: `data/weapons/weapon_fiveseven.json` (ground row only, hand-tuned via `tf_dev_groundweapon_*`, screenshots side by side with the Desert Eagle), `sprites/weapon_fiveseven.txt`, `events/fiveseven.sc`.
- Changed: `tactical-force-cs.fgd` (CRLF kept; verify with `file`; edit with Edit/Write, not git-bash `sed -i`): header comment, `armoury_entity` choice `27: "weapon_fiveseven (CS Five-SeveN) [TF]"`, `game_player_equip` `weapon_fiveseven : "Give Five-seveN [TF]"`.
- `scripts/import-dev-assets.bat`: `TF_FIVESEVEN_SOUND_DIR` env default + header line; all-or-nothing Five-seveN block (8 rows: 1 `:convert`, 7 `:row`, pinned SHA-256 from design 4.3), `call :skin five-seven`, header text, exit-code text, totals 353 -> 361.
- `README.md`: weapon list paragraph, armoury paragraph, Environment Variables table row for `TF_FIVESEVEN_SOUND_DIR`.
- `game/primext` gitlink bump; `evidence/` (logs, small screenshots).
- Nothing third-party committed.

### 2.4 Database / env vars
- DB diagram: no change (no database).
- New env var: `TF_FIVESEVEN_SOUND_DIR` (optional, default under `%USERPROFILE%\Downloads\cso2_fiveseven\...`; README table + import script). Not a secret.
- FGD: yes (listed above, also in the PR description).

## 3. Test cases (test build, `TF_DEV_TESTS`)

New (design 8.1):
- `TestFiveSeven` (`tf_weapons_selftest.cpp`): constants, registry row and Resolve by code/class, `FindById(45)`, bullet row appended and P90 row unchanged, `BulletForWeapon(45)`, carry, `GetItemInfo`, armoury `Find(27)` / `At(25)` / `Count()==26` / `At(24).item==23`, `ArmouryMode==kSemi`, catalogue Secondary, not on as_ ban list, path macro lengths < 64, speed penalty (0.75 kg ~ 2.81), occlusion flash 10.
- `TestFiveSevenContext` (`tf_trigger_selftest.cpp`): defaults, T refused, one round per pull, held trigger fires once, last-round `shoot_empty` + one dry click (0.2 s), every chamber branch (10->21, 20->21, 21 refused, 0->20, 10 with 1 reserve->11, no reserve refused), shared `57mm` reserve, draw_initial / draw / draw_empty, punch -2, accuracy reset on deploy and reload.
- `TestFiveSevenProfile` (`tf_accuracy_selftest.cpp`): Pistol kind, rest spreads (standing, ducking, moving, air), per-shot drop, both clamps, `SustainedFor(45)` defaults.
- `TestFiveSevenNamedSet` (`tf_weapon_anim_selftest.cpp`): named anims, fallback lengths per role, installed model lengths within 1 ms (SKIP if not installed).
- `TestMuzzleFlash` row `{ WEAPON_FIVESEVEN, 11, 1 }`.
- Automatic guards that must pass: `TestMigratedModelsComplete`, `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestVipBanAgreement`, `TestChamberRule`.
- Branch coverage: every branch of the new code (dry fire, empty/non-empty shoot anim, chamber, deploy first/other/empty, reload empty/non-empty) is in the cases above.

## 4. Existing tests touched (flagged, routine, count and list-membership only; lines re-listed against the tag at implementation)
- `tf_weapons_selftest.cpp`: every `tf_armoury::Count() == 25` -> 26 (lines 978, 2258, 2312, 2365, 2420, 2480, 2919, messages too); `TestArmoury` "others" loop: 27 joins mapped list; one-context-per-weapon lists (`TestBackModelSingleSource`, `TestChamberRule`, `TestGunBase`, `TestGunProperties`, `TestRateOfFireTable`, `TestSelectOnEmptyFlag`) gain `CFiveSevenWeaponContext`.
- `tf_trigger_selftest.cpp` (237, 2563): registry Count 32 -> 33.
- `tf_loadout_selftest.cpp` (79, 80, 294): catalogue 26 -> 27, Secondary 4 -> 5, filters.
- `tf_weapon_anim_selftest.cpp:750` (`TestNonMigratedUnchanged`): `WEAPON_FIVESEVEN` joins the migrated list.
- `tf_player_anim_selftest.cpp` (327, 973-995): hold row `FIVE-SEVEN`/`onehanded`; context joins `TestHoldExtRegistry`.
- `tf_npc_selftest.cpp:951`: `{ "five-seven", "onehanded" }`.
- `tf_vip_selftest.cpp:310`: `weapon_fiveseven` joins allowed list.
- Any failure that is not a count or a list membership: stop and report. Per the project rule, these edits are the architect-flagged ones (design 8.2) and the human approved the design; I ask the human to confirm that approval covers them.

## 5. Verification and evidence
- Pre-check (design 8.3): model folder still matches section 3, 8 source hashes and the converted hash.
- Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` (real). Import script run, totals 361.
- Evidence (design 8.4), worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`: import log; self-tests green; SP and MP runs (draw/reload/shot/third person, Semi, empty, reload 21/20, shared P90 reserve, drop/pick-up with other weapons carried, refused pick-up with USP held); armoury 27 SP and MP; fy_/as_ checks (as_ use `tf_mode`/loadout rules; fy_ evidence uses `tf_dev_melee_only` as needed, `tf_mode classic` where deathmatch respawns are needed); ground-fit screenshots vs Desert Eagle; real-build smoke SP+MP, no `Host_Error`.
- No lint step.

## 6. Points for the human
1. The submodule tag is now `tf-base-247` (design says 246); I branch from the latest tag. No decision needed unless you object.
2. Confirm that the design approval covers the routine existing-test edits in section 4.
3. R2 (design): attachment 0 is the `silencer_mount` bone at (0,0,0). If the first-person flash is not at the muzzle, I report with a screenshot rather than edit your model.
4. Merge order with P15bn.1 (stacked, position 5): this PR should merge first.

## 7. Implementation results (2026-12-16)

- Fork: PrimeXT PR #250 (branch `tf/p15bl1-five-seven`, rebased on master after P15bm.1 / tf-base-248), merged, tag `tf-base-249`. hl PR bumps the gitlink.
- Test build self-tests (`evidence/extract-selftests.txt`): weapons 1205 passed / 1 failed (the pre-existing "P13p precache: the client's model list holds the p_ model of every registry weapon", also failing in P15bf.1), trigger 926, weapon_anim 170, accuracy 390, loadout 211, bot 964, player_anim 180 (4 skipped), npc 372, occlusion 54, vip 72, grenade 181, mode 240. 58 new Five-seveN checks, none skipped.
- Import: 8 Five-seveN files installed (1 converted line), v_ sha256 d056b7c42b1cd601, p_ sha256 5ab9e25076087629; the total line reads 361 (this machine copies 323 of 361: other downloads are missing, unchanged by this task).
- SP (`de_dust2_cz`, log-play-sp.txt): 20 loaded, Semi (5 pulls, hold = 1 round, T refused), kick -2 per shot, empty then dry click, reload 0 -> 20 and 15 -> 21, ammo box tops the shared 57mm reserve to 100, drop with the AK carried and pick-up. Speed 144.69 u/s. Screens: first-person idle / shot / reloads, third person standing and crouched (`onehanded`), ground fit next to the Desert Eagle (ground row from `tf_dev_groundweapon_start five-seven save`, kept as started: lies on its side, resting on the floor).
- MP (listen `+maxplayers 4`, bots, second client instance): same on the host, the client fires it and shows the hold; armoury `tf_dev_armoury 27` keeps item 27. fy_dust_c11: melee-only spawn confirmed, item 27 armoury kept. Real build: SP and MP smoke runs, no Host_Error.
- R2 muzzle flash: the first-person flash sprite appears at the muzzle, slightly ahead along the barrel (`first-person-idle-shot-reload-empty-reload.jpg`, top right). No problem found.
- Shell offsets (`FIVESEVEN_SHELL_*`) kept at the Desert Eagle / USP / Glock start values (those weapons keep them); the shell leaves near the screen centre as for those pistols.
- Not exercised: as_oilrig run (the non-VIP keep is covered by `TestVipBanAgreement`; the Five-seveN is not on the ban list); refusal of an armoury item 27 with another secondary held (covered by `tf_armoury::Decide` self-test).
