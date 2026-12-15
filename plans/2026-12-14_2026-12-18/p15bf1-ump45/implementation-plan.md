# P15bf.1: the UMP-45 - implementation plan

- **Task:** `plans/2026-12-14_2026-12-18/p15bf1-ump45/` (F15bf.1). Design: `architecture-design.md` (READY, approved 2026-12-15; R1 keep dim flash, R2 single CS HUD cell, R3 check the carbine hold on third-person screenshots, report mp5 as the alternative if the left hand misses).
- **Phase:** planned (no code yet).
- **Branches:** fork `redplane/PrimeXT` `tf/p15bf1-ump45` from the latest `tf-base-N` tag when work starts (`tf-base-235` today; P15be.1 may take `tf-base-236` first: rebase onto it and take the next free tag before merging). PR into fork `master`, merge, tag. hl `features/p15bf1-ump45` (worktree `D:\big-projects\hl-wt\p15bf1`) from `main`: gitlink bump, content, scripts, README, this plan, evidence. No engine or mainui change.
- **Workspace:** own worktree and own `dist`; `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test`, always `scripts\run.bat`; never touch `D:\big-projects\hl\dist`, `hl-wt\p15be1`, `hl-p15be1`.

## 1. Changes

### 1.1 Fork (`game/primext`), new files (6)
- `game_shared/weapons/ump45.h`, `ump45.cpp` (macros `UMP45_*`, `ump45::kKick*` / `KickFor`, `CUMP45WeaponContext`, copy of `tmp.{h,cpp}` shape, `DIM_GUN_FLASH`, chamber true, id 44, hold `carbine`, 3.0 kg, defaults for sustained accuracy, no RPM range).
- `server/weapons/weapon_ump45.h`, `weapon_ump45.cpp` (`CUMP45`, `LINK_ENTITY_TO_CLASS( weapon_ump45 )`, precache v_, p_, shell, fire sound, dry click, 4 model sounds, event; no `w_`).
- `client/events/ump45_fire_event.h`, `ump45_fire_event.cpp` (`CUMP45FireEvent`, `RegisterUMP45Events`).

### 1.2 Fork, changed code and docs (16)
`client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h` (append `BULLET_PLAYER_45ACP_UMP45` after the Galil row), `game_shared/weapons/tf_ballistics.cpp` (bullet def 30 / 0.82 / 8192 and `BulletForWeapon` row `{ WEAPON_UMP45, ..., 1 }`), `tf_accuracy.cpp` (`kUMP45` Rifle profile, rest 0, base 0.5, divisor 210, max 1.0, exp 2; registry row; no `SustainedFor` row), `tf_carry.cpp` (75), `tf_weapon_registry.cpp` (row after the shield, `SubmachineGun`, named anims), `tf_armoury.{h,cpp}` (`{ 23, "weapon_ump45", "UMP45" }` appended, index 24), `tf_occlusion.cpp` (`case 44`), `game_shared/tf_loadout_choice.cpp` (`ump45`, Primary, "UMP-45", after tmp), `game_shared/bot/tf_bot_loadout.cpp` (SubMachineGunner), `server/weapons.cpp` (precache), `server/entities/armoury_entity.cpp` (comment), `TACTICAL_FORCE.md`. CMake GLOBs pick up the new .cpp files. No change: `tf_speed`, `tf_vip_rules`, `tf_npc_weapon`.

### 1.3 Fork, existing self-test files changed (8, routine count and list updates of design 8.2)
- `client/tf_weapons_selftest.cpp`: `Count() == 24` -> 25 (lines ~975, 2255, 2309, 2362, 2417, 2852); `TestArmoury` others loop (`i != 23` mapped); `CUMP45WeaponContext` joins `TestBackModelSingleSource`, `TestChamberRule`, `TestGunBase`, `TestGunProperties`, `TestRateOfFireTable`, `TestSelectOnEmptyFlag`; `TestMuzzleFlash` row `{ WEAPON_UMP45, 11, 1 }`.
- `client/tf_trigger_selftest.cpp`: registry `Count() == 31` -> 32 (~235, 2561); UMP-45 joins the Semi+Full-Auto mode list (~229) and the `ArmouryMode` Full-Auto list (~716).
- `client/tf_loadout_selftest.cpp`: catalogue 25 -> 26 rows, primaries 18 -> 19, filters All 26 / Primary 19.
- `client/tf_bot_selftest.cpp`: primary pool 17 -> 18; SMG check and message gain the UMP-45.
- `client/tf_weapon_anim_selftest.cpp` (`TestNonMigratedUnchanged` list), `client/tf_player_anim_selftest.cpp` (hold rows, `TestHoldExtRegistry`), `client/tf_npc_selftest.cpp` (code -> hold list), `client/tf_accuracy_selftest.cpp` (no existing assertion changes; only new tests added).
Each is a count or list membership change only; any other failure: stop and report. Grep `WEAPON_GALIL`, `CGalilWeaponContext`, `Count() ==` for stragglers.

### 1.4 hl repo
- New: `content/tactical-force/data/weapons/weapon_ump45.json` (back + ground rows, tuned by eye vs MP5), `content/tactical-force/sprites/weapon_ump45.txt`, `content/tactical-force/events/ump45.sc`.
- Changed: `content/tactical-force/tactical-force-cs.fgd` (header comment lines 3-5, armoury item 23 `weapon_ump45 (CS UMP45) [TF]`, `game_player_equip` label; CRLF kept, verified with `file`), `scripts/import-dev-assets.bat` (env `TF_UMP45_SOUND_DIR`, all-or-nothing UMP-45 block of 8 files with 3 `:convert`, `call :skin ump-45 ump45`, header and totals 344 -> 352), `README.md` (weapon list, armoury 23, env var table), `game/primext` gitlink, `plans/.../features.md` (F15bf.1 done), `implementation-plan.md` (result), `evidence/` (logs, small JPEG screenshots).
- Never committed: anything from `build_ump45`, `acogump`, CS install.

## 2. New environment variable
`TF_UMP45_SOUND_DIR` (optional; default `%USERPROFILE%\Downloads\acogump\sound\weapons\ump45`; read only by `import-dev-assets.bat`; no secret). Add to README Environment Variables table. The worktree run uses `C:\Users\Techbank Software\Downloads\acogump\sound\weapons\ump45` and `TF_SKINS_DIR=D:\big-projects\tactical-force\skins` (read only).

## 3. Test cases
New (test build), per design 8.1:
- `TestUMP45` (`tf_weapons_selftest.cpp`): constants; registry row and resolves (`ump-45`, `weapon_ump45`, id 44); bullet rows (new, USP and MAC-10 unchanged); `BulletForWeapon( 44 )`; carry 75 <= 100; `GetItemInfo`; armoury `Find( 23 )`, `At( 24 )`, `Count() == 25`, shield keeps `At( 23 )`; `ArmouryMode == kFullAuto`; bot class; catalogue slot and name; not in `kBannedPrimaries`; path lengths < 64; `PenaltyFromWeight( 3.0 )` ~ 11.24.
- `TestUMP45Context` and `TestUMP45SemiMode` (`tf_trigger_selftest.cpp`, `UMP45Sim`, `SemiModeChecks<UMP45Sim>`): defaults 70 / 1 / 1.5; mode cycle (never Burst); 0.1 s cadence; shoot_empty then exactly one dry click; every reload chamber branch (10->26, 25->26, 26 refused, 0->25, 10 with 1 reserve ->11, no reserve refused); shared `45acp` reserve; first / second / empty deploy delays; `m_flShootAnimEnd`; `KickFor` priority air > move > duck > stand (every branch).
- `TestUMP45Profile` (`tf_accuracy_selftest.cpp`): profile fields; rest spread 0 in every stance; k = 1, 10, 11, 15 values incl. the max branch; moving == standing; Secondary == Primary; `SustainedFor( 44 )` defaults.
- `TestUMP45NamedSet` (`tf_weapon_anim_selftest.cpp`): `UsesNamedAnims`, every `FallbackAnimLength` role, installed model's ten lengths (SKIP when not installed).
- Automatic via registry: `TestMigratedModelsComplete`, `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestVipBanAgreement`; `TestGunBase` gets one line.

## 4. Existing tests touched
Only the count and list updates of 1.3 (listed in design 8.2, architect-flagged as routine). No assertion is loosened or deleted.

## 5. Verification and evidence (design 8.4)
1. Before coding: re-read the model lengths and the 7 source / 3 converted hashes (8.3).
2. Build x64 test, run self-tests; build x64 real.
3. Import into the worktree dist (8 UMP-45 files, 3 converted lines, total 352, other weapons' files unchanged).
4. SP `de_dust2_cz` and MP listen `+maxplayers 4` with a second client and bots: spawn, draw_initial, Full-Auto / Semi, dry click, reloads (26 / 25), shared reserve, holster, drop / pick up, armoury 23, fy_ / as_ edges; third-person carbine hold (R3 check).
5. Back and ground fit tuned by eye, composites UMP-45 | MP5 (right side and behind-right standing; standing and close side ground views); first-person shot frame tunes `UMP45_SHELL_*`.
6. Real-build smoke run, SP and MP, no `Host_Error`, no `tf_dev_*`.
7. Fork PR (merge, next tf-base tag), then hl PR (gitlink, content, scripts, README, plan result, evidence, F15bf.1 done), merge. No database change. No branch or worktree deleted.

## 6. Risks
- Tag race with P15be.1 (rebase, take next tag). Carbine hold may miss the left hand (report, mp5 alternative). Stereo wavs need `:convert` (hash-checked).

## Result (implemented 2026-12-15)

- **Fork:** PrimeXT PR #241 (branch `tf/p15bf1-ump45`, rebased onto `tf-base-239`), merged, tagged **tf-base-240**. hl gitlink bumped to it.
- **As designed**, with these deviations and notes:
  - `UMP45_DAMAGE` is `30.0f` (as the TMP's float macro), not the int in the design sketch; `TestUMP45SemiMode` starts the shared `SemiModeChecks` with 31 rounds, not 26, because the shared check fires 30 clicks (the TMP and MAC-10 do the same).
  - Extra change in the fork: `tf_weapon_data.cpp` target arrays 32 -> 64. The test-build registry (32 rows) plus the dev primary is 33 ground targets, which silently dropped one row (the check "every registry weapon has its own ground row" failed). The real build has fewer rows and was not affected.
  - `TestGunBase` count 22 -> 23 and the precache-check array 32 -> 64 (routine).
  - Models and sound hashes re-read: all 7 source hashes, the 3 converted hashes and the v_ / p_ hashes (`06162a26...`, `abb0dcbc...`) equal the design; the model lengths are those of the design (the installed-model self-test passes within 1 ms). Import log: 8 UMP-45 files, 3 `converted ... 16-bit PCM mono`, total line `of 352` (314 copied on this machine: the other third-party sources are not present here).
  - R1 (dim flash) and R2 (one HUD cell) applied. R3: the carbine hold looks right on the third-person screenshots (both hands on the gun, the left hand under the handguard, standing and crouched); no mp5 hold needed.
  - Shell offsets stay the MP5 start values (-8 / 10 / 6): the shell leaves the right-hand side of the receiver in the first-person shot series; not tuned further.
- **Files:** fork 6 new + 16 changed + 9 self-test/data files (`tf_weapon_data.cpp` extra); hl: `content/tactical-force/data/weapons/weapon_ump45.json` (back `{ 44.9, -39.0, 30.2 } / { -18.7, -148.6, 90.1 }` = `tf_dev_backweapon_start ump-45 0 15` then `tf_dev_backweapon_fit ump-45 0.5`, no flip; ground `{ 4.9, 41.8, 50.3 } / { 0.8, 173.3, -170.6 }` = `tf_dev_groundweapon_start ump-45 save`), `sprites/weapon_ump45.txt`, `events/ump45.sc`, the FGD (header, armoury item 23, `game_player_equip` label; CRLF kept), `scripts/import-dev-assets.bat`, `README.md`, the gitlink.
- **Self-tests (test build, `evidence/extract-selftests.txt`):** weapons 1188 passed / 1 failed, trigger 900, weapon_anim 169, accuracy 381, loadout 211, bot 964, player_anim 180 (4 skipped), npc 372, occlusion 54, vip 72, grenade 181, mode 179, all 0 failed. The one failure (`P13p precache: the client's model list holds the p_ model of every registry weapon`) is environmental: `p_awp.mdl` and `p_famas-g2.mdl` are not installed on this machine (their third-party sources are missing); it does not involve the UMP-45 (the UMP-45 p_ is loaded).
- **Evidence (`evidence/`):** back and ground side-by-side with the MP5 (`back-weapon-ump45-left-vs-mp5-right-...jpg`, `ground-ump45-left-vs-mp5-right-...jpg`: the UMP-45 lies flat on the back, muzzle up behind the shoulder like the MP5, no floating or clipping in standing, behind and crouched views; on the floor it rests like the MP5), `third-person-carbine-hold-standing-and-crouched.jpg`, `first-person-idle-shot-shell-reload.jpg`; `log-play-sp.txt` (Full-Auto 10 rounds in 1 s at 0.1 s gaps, Semi 3 pulls = 3 rounds, T cycle, empty magazine -> `shoot_empty` and exactly one dry click, reload 0 -> 25, 20 -> 26, shared 45acp reserve with the USP, holster, drop selects the USP, pick-up refused with an MP5 held), `log-play-mp.txt` (listen host, 8 smg bots, a second client; bots roll `weapon_ump45`; the second client spawns with it and sees players, dropped weapons), `log-armoury-sp.txt` (item 23 kept, refused when the slot is full, taken with `armoury-default mode=full-auto`; item 16 still removed), `log-as-oilrig-mp.txt` (UMP-45 kept at spawn on as_oilrig, not banned), `real-build-sp-smoke.txt`, `real-build-mp-smoke.txt` (real build: no `Host_Error`, `tf_dev_*` commands unknown), the cfgs used.
- **Not done:** `fy_dust_c11` is not installed here, so the melee-only spawn edge (P15as.5) was not run on it (shared, unchanged code); the second client's own log is not captured (it runs without `-log`; evidence is its screenshots and the host log), and a dedicated screenshot of the second client seeing the host's back weapon was not taken (back and ground fit were judged in SP on the same shared code); a mode-kept pick-up after a drop was not shown separately (the drop and pick-up log lines show `mode=full-auto`).

## Follow-up: mp5 hold (2026-12-15)

The human: the UMP45 has no grip as in the original Counter-Strike, so the player holds its p_ model like the MP5. `UMP45_HOLD_EXT` is now `"mp5"` (was `"carbine"`, R3's alternative); comments, the registry row comment, the self-test expectations (weapons, player_anim, npc) and `TACTICAL_FORCE.md` / `README.md` follow. PrimeXT #242, tag **tf-base-241**. Tests: weapons 1188 passed / 1 failed (the same environmental precache check), player_anim 180, weapon_anim 169, npc 372. Screenshot: `evidence/third-person-mp5-hold-ump45-left-vs-mp5-right-side-and-behind-right-standing-and-crouched.jpg` (both hands sit on the gun the same way as on the MP5, standing and crouched); real-build SP and MP smoke without `Host_Error` (`evidence/real-build-smoke-mp5-hold.txt`).
