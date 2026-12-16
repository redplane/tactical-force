# P15br.1: the Galil moves to the human's ACE 23 model and the ACE 23 sounds: architecture design

- **Task:** P15br.1 (`plans/2026-12-14_2026-12-18/p15br1-galil-ace23-model/`). Feature: F15br.1 (not yet in `features.md`; the product-owner adds it).
- **Depends on:** none open. Builds on done work: **P15ay.2** (the Galil, `plans/2026-12-07_2026-12-11/p15ay2-galil/`), **P15ay.4** (Semi + Full-Auto), P15bf.1 / P15bl.1 (`:convert` rows: stereo -> 16-bit mono), P15p / P15u (named set, `call :skin`), P13l / P13p (back and ground rows).
- **Branches:** fork `tf/p15br1-galil-ace23-model` from `tf-base-252` (or the latest `tf-base-N`), PR into `master`, tag `tf-base-N+1`; hl `features/p15br1-galil-ace23-model` (gitlink, `weapon_galil.json`, import lines, docs, plan, evidence). No engine, mainui, FGD or catalogue change. Work in a worktree with its own `dist`.
- **Status: BLOCKED - awaiting human confirmation** of the existing self-test change of section 7.2 (the Galil's fallback animation lengths are pinned as numbers and must follow the new model). Q1-Q4 (section 10) have defaults that need no extra work.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

The existing `weapon_galil` shows the human's ACE 23 v_ and p_ models and plays the ACE 23 download's sounds, with every new-weapon rule re-verified against the new assets and the handling unchanged.

## 2. Finding: the Galil already exists

`weapon_galil` (code `galil`, id 42, Primary position 18) was added by **P15ay.2** (2026-12-11) and given Semi by **P15ay.4**: `game_shared/weapons/galil.{h,cpp}`, `server/weapons/weapon_galil.{h,cpp}`, `client/events/galil_fire_event.{h,cpp}`, the catalogue row (`tf_loadout_choice.cpp:26`, "Galil"), registry row (`"GALIL"`, Rifle, `"ak47"` hold, named set), `tf_ballistics` rows (`BULLET_PLAYER_556_GALIL`, `BulletForWeapon` 42 / 1 pellet), armoury item 22, FGD item 22 and `"Give Galil [TF]"`, `weapon_galil.json` (back + ground), `sprites/weapon_galil.txt`, `events/galil.sc`, the bot Rifleman class, the import block and `call :skin galil` (import line 1149).

It was built from the human's earlier **CZ Galil AR** model (now in `build_galil\old_cz_build`). On 2026-12-16 the human rebuilt `build_galil\v_galil.mdl` (09:40) and `p_galil.mdl` (09:46) as an **IWI Galil ACE 23** (CS:S mr.dfps ACE23 pack). Because `call :skin galil` already copies exactly those two files, **re-running the import installs the new model with no script change**; what does not follow by itself is listed in section 4.

## 3. The human's new model (read from `D:\big-projects\tactical-force\skins\build_galil`, `check_mdl.log` and `p_check_mdl.log` of 2026-12-16)

**v_galil.mdl** (1 499 184 bytes, pxstudiomdl, 57 bones, `STUDIO_HAS_BONEWEIGHTS`, textures `ACE23.bmp`, `v_hands.bmp`, `sleeve_diffuse.bmp`; bodygroups `studio` REF and `hands`). Exactly the **named 11-animation set** (no extra, none missing):

| Sequence | fps | frames | length (n-1)/fps | events (5004 = client sound) | target_view tilt max |
|---|---|---|---|---|---|
| idle / idle_empty | 30 | 2 | loop | - | 0 |
| draw / draw_empty | 32 | 26 | 0.781 s | - | 4.30 deg |
| draw_initial | 30 | 36 | 1.167 s | 11 `weapons/galil_boltpull.wav` | 4.69 deg |
| shoot / shoot_empty | 35 | 31 | 0.857 s | 0: 5001 muzzle flash "22" | 0 |
| reload | 42 | 77 | 1.810 s | 24 `weapons/galil_clipout.wav`, 53 `weapons/galil_clipin.wav` | 5.00 deg |
| reload_empty | 42 | 103 | 2.429 s | 24 clipout, 53 clipin, 80 `weapons/galil_boltpull.wav` | 5.00 deg |
| holster / holster_empty | 30 | 14 | 0.433 s | - | 3.29 deg |

Attachments: **0 `silencer_mount` (0, 0, 0)** (muzzle), **1 `Gun` (4.4, -0.9, 1.6)** (shell), 2 `silencer_mount`, 3-5 `target_view`. Right-handed (QC: "BuiltRightHanded: no mirror, no gun flip"); the charging handle is the `bolt` bone on the left side, `_empty` = handle locked back. The baked sound paths are **the same three flat names** the P15ay.2 model used, so the precache list (`weapon_galil.cpp:44-46`) and the install names stay.

**p_galil.mdl** (547 836 bytes, 17 bones: the CS `Bip01` chain to `Bip01 R Hand`, gun bone `gun`, `flash`, `eject`, `silencer_mount`, `bolt`, root `target_view`), sequences **`idle`, `idle_empty`** (one frame each), attachments 0 `flash`, 1 `eject`, 2 `silencer_mount`, 3-5 `target_view` (v_ order), texture `ACE23.bmp`. Gun bbox about 26 units long in its bone frame. It is a different mesh, gun bone and hold from the P15ay.2 p_ (built from the CZ `p_galil`), so **the back and ground rows tuned for the old p_ no longer fit** (section 4, D4).

## 4. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Identity, handling | Unchanged: class, code, id 42, slot / position, names ("Galil", HUD "GALIL"), CS values, `GALIL_TRIGGER_MODES` (Semi + Full-Auto, born Full-Auto), `GALIL_CHAMBER true` (35 + 1), ammo `556nato` + 105 reserve, sustained accuracy defaults (no `SustainedFor` row), no RPM range, hold `"ak47"`, Rifleman bots, armoury 22. Weight stays **4.4 kg** unless the human picks the ACE 23 figure (Q1). |
| D2 | Models | No code or script change: `call :skin galil` copies `build_galil\v_galil.mdl` and `p_galil.mdl` to `models\weapons\galil\{v,p}_galil.mdl`. The human's folder is read only; **no recompile, no edit of his files** (the baked sound names already match). |
| D3 | Fallback lengths (`galil.h`) | Follow the new QC (used only when the model cannot be read): `GALIL_SHOOT_ANIM_TIME FrameLength( 31, 35.0f )` 0.857 s, `GALIL_DRAW_ANIM_TIME FrameLength( 26, 32.0f )` 0.781 s, `GALIL_DRAW_INITIAL_ANIM_TIME FrameLength( 36, 30.0f )` 1.167 s, `GALIL_RELOAD_ANIM_TIME FrameLength( 77, 42.0f )` 1.810 s, `GALIL_RELOAD_EMPTY_ANIM_TIME FrameLength( 103, 42.0f )` 2.429 s, `GALIL_HOLSTER_ANIM_TIME FrameLength( 14, 30.0f )` 0.433 s (unchanged). `GALIL_RELOAD_TIME 2.45f` (the CS third-person / NPC value) stays. Header comment: "the human's ACE 23 models (build_galil, 2026-12-16; the CZ Galil AR of P15ay.2 is in old_cz_build)". |
| D4 | Back and ground rows | `content/tactical-force/data/weapons/weapon_galil.json` both rows **re-tuned** for the new p_: back slot 0 from `tf_dev_backweapon_fit galil save` (or `_start galil`), then `tf_dev_backweapon_id` / `_ofs` / `_ang` and `tf_dev_backweapon_print save`, judged on screenshots (right side and behind-right, standing; no part inside the body: `TestBackPenetration`); ground from `tf_dev_groundweapon_start galil save`, then `_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged on screenshots (standing view and close side view: lying flat on the floor, not sunk, not floating). The human approves both by screenshot (visual tuning rule). |
| D5 | Muzzle flash and shell | The first-person flash is at attachment 0 (`silencer_mount`); the shell offset is `GALIL_SHELL_UP / _FORWARD / _RIGHT` (eye-relative, P11h). Both are **checked on a first-person shot screenshot**; if the shell does not leave the port of the new model, the three `GALIL_SHELL_*` constants are re-tuned by eye (as P15ay.2 did). If the flash is not at the muzzle it is reported (the model is not edited, as P15bl.1 R2). The third-person flash uses the p_ `flash` attachment. |
| D6 | Sounds | `TF_GALIL_SOUND_DIR` default changes to **`%USERPROFILE%\Downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil`**. The all-or-nothing Galil block keeps its **7 files** and destinations; only the sources and two kinds of row change (formats read 2026-12-16): |
| | | `galil-1.wav` (16-bit **stereo** 44.1 kHz, 2.84 s) -> `:convert` -> `sound\weapons\galil\galil.wav` (16-bit mono) |
| | | `Clipout.wav` (16-bit **stereo**, 0.83 s) -> `:convert` -> `sound\weapons\galil_clipout.wav` |
| | | `Clipin.wav` (16-bit **stereo**, 1.01 s) -> `:convert` -> `sound\weapons\galil_clipin.wav` |
| | | `Boltpull.wav` (16-bit mono, 0.31 s) -> `:row` -> `sound\weapons\galil_boltpull.wav` |
| | | `%CS%\sound\weapons\dryfire_rifle.wav` -> `sound\weapons\galil\dryfire_galil.wav`, `%CS%\sprites\640hud17.spr` / `640hud18.spr` -> `sprites\weapons\galil\select[-active]_galil.spr`: unchanged rows (Q4). |
| | | Source SHA-256 (read 2026-12-16): `galil-1.wav` `753fbc3aebf21b52f5beaa5334bcaaf30646fd09b7a4c1cfd4fdb929af9e7598`, `Clipout.wav` `242419daf79faacbce04f949debf87c1ef4250fdefe26701b5f7ee4bc3f869b9`, `Clipin.wav` `928b761b25eb0464eb207b2f72ba13ccbe3b153eee6880d51264f05fa4289d44`, `Boltpull.wav` `e740ff9229ed38d73ce57395420abb16fd12235a5f849452b16f30b80f3c655e`. The three converted-copy hashes (`:convert`'s 4th argument) are computed by the developer from a first conversion and pinned. The old `z7_galil_mar_1` rows and hashes are removed (no fallback to the old sounds: one source per file). Import totals stay **361** and "the Galil files (7, P15ay.2)" becomes "(7, P15ay.2, P15br.1: 3 converted, 4 copied)". |
| | | Not installed (Q3): `Boltforward.wav`, `cloth.wav`, `safety.wav` (the model has no event for them; the draw_initial and reload_empty bolt event plays `Boltpull`). |
| D7 | New-weapon rules re-verified (no change expected) | Asset paths and names (`models/weapons/galil/{v,p}_galil.mdl`, `sound/weapons/galil/galil.wav`, `dryfire_galil.wav`; the three flat `weapons/galil_*.wav` stay the accepted deviation of P15ay.2: the model's baked names win); named set (`GALIL_NAMED_ANIMS true`, `kFromSet`, `TestMigratedModelsComplete` on the installed model); chamber true; sustained defaults; FGD item 22 and header unchanged; catalogue row; ballistics row; HUD sprite txt; Primary slot; p_ model single source `GALIL_P_MODEL`; no `w_`; `call :skin galil`. Each is a line in the evidence checklist. |
| D8 | SP / MP | Assets only; the behaviour code is shared and unchanged. Evidence covers both (section 7.3). |

## 5. Contract

| File | Change |
|---|---|
| `game_shared/weapons/galil.h` | D3 constants and their comment (frame counts and fps of the ACE 23 `v_galil.qc`); header comment D3; `GALIL_SHELL_*` only if D5 needs it; `GALIL_WEIGHT_KG` only if Q1 says so |
| `content/tactical-force/data/weapons/weapon_galil.json` | re-tuned `backWeapon` slot 0 and `ground` rows (D4) |
| `scripts/import-dev-assets.bat` | D6: default of `TF_GALIL_SOUND_DIR` (line 63) and its header line 45 (folder, file names `galil-1.wav`, `Boltpull.wav`, `Clipout.wav`, `Clipin.wav`, P15br.1); the Galil block comment (lines 472-476: ACE 23 model, the human's 2026-12-16 source, 3 converted / 4 copied, the 3 files not installed); the 4 `:check` lines with the new names and hashes; 3 `:convert` + 1 `:row` for the sounds; the exit-code summary line |
| `game/primext/TACTICAL_FORCE.md` | "Galil (P15ay.2)" section: model ACE 23 (P15br.1), new animation lengths, the sound sources and conversion |
| `README.md` | line 205 (ACE 23 model, sounds from the ACE 23 download) and the `TF_GALIL_SOUND_DIR` row (line 368: new default and file names; the row is glued to the UMP-45 row by a literal `\n`: split it into its own table line while editing) |

## 6. Database / API

None.

## 6a. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_GALIL_SOUND_DIR` (changed default) | the ACE 23 download's Galil sound folder (holds `galil-1.wav`, `Boltpull.wav`, `Clipout.wav`, `Clipin.wav`) | optional | `%USERPROFILE%\Downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil` | `D:\downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil` | `scripts\import-dev-assets.bat` | `if "%TF_GALIL_SOUND_DIR%"=="" set ...`; each source SHA-256 pinned; a missing or different file skips the whole block with one line; paths reach `convert-wav-pcm16.ps1` through environment variables, never its command line; nothing from the folder is run |

Existing, unchanged: `CS_ROOT`, `TF_SKINS_DIR`; evidence runs set `TF_LOADOUT_DIR` (scratch) and `TF_EXPECT_KIND=test`. No secret.

## 7. Tests

### 7.1 New / extended

None new: the weapon's suites already cover every rule. `TestMigratedModelsComplete` (installed v_ has the 11 names), `TestBackWeapon`, `TestBackPenetration`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestGalil*` and the registry-wide checks must pass against the new installed models (a skipped model check is a failure of this task's evidence).

### 7.2 Existing tests that must change (BLOCKED until the human confirms)

| Test | Line | Why |
|---|---|---|
| `client/tf_trigger_selftest.cpp`, the P15ay.2 Galil named-set check | 3734-3737: `Near( FallbackAnimLength( Role::Shoot ), 25.0 / 35.0 )` ... `Role::Reload 55.0 / 30.0`, `ReloadEmpty 79.0 / 30.0`, `Draw 17.0 / 30.0`, `DrawInitial 40.0 / 35.0` and the message "0.714 s ... 2.633 s" | pins the old model's frame counts as numbers; becomes `30.0 / 35.0`, `25.0 / 32.0`, `35.0 / 30.0`, `76.0 / 42.0`, `102.0 / 42.0` (holster `13.0 / 30.0` unchanged) and the message "0.857 s ... 2.429 s" |
| same file | 3798 message "draw_initial (1.143 s) ... draw (0.567 s)" | the assertion uses the macros (passes by itself); only the message text is updated to "1.167 s" / "0.781 s" |
| `client/tf_weapons_selftest.cpp:2491` / `tf_trigger_selftest.cpp:3711` | `GALIL_WEIGHT_KG 4.4f` | **only if Q1 changes the weight** |

### 7.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`)

1. Import into the worktree dist: `skin galil: v_galil.mdl copied` and `p_galil.mdl copied` with the SHA-256 of the 2026-12-16 build files; the Galil block installs 7 files (3 converted); the installed v_ / p_ / 4 sounds match the pinned hashes; other weapons' files unchanged (hash list before / after).
2. Self-tests green, `TestMigratedModelsComplete` not skipped for the Galil.
3. **SP** (`de_dust2_cz`, scratch profile Primary `galil` + a secondary): screenshots first-person idle, `draw_initial` mid-pull, a tilted reload frame, a shot frame (flash at the muzzle, shell from the port; D5); log: no `S_LoadSound` / missing sound for `weapons/galil*`; reload with rounds left -> 36, from empty -> 35 (`reload_empty`, bolt sound); Full-Auto held `TFSHOT` every 0.0875 s, T -> Semi -> Full-Auto. Drop (G) with the secondary carried: the secondary is selected; pick-up while another primary is carried is refused.
4. **MP** `+maxplayers 4`, `tf_mode classic`, bots: the second client (or a bot via `tf_test_give`) shows the new p_ in third person (standing, crouched), on the back (Galil holstered) and on the ground; a Rifleman bot carries it at least once.
5. **Tuning screenshots for the human** (D4): back right side and behind-right standing; ground standing view and close side view; the saved rows in `weapon_galil.json`.
6. Armoury: `tf_dev_armoury 22` gives the new-model Galil in Full-Auto (SP and MP).
7. Real-build smoke: SP and MP load, spawn with the Galil from the scratch profile, fire, reload, no `Host_Error`.

## 8. Files to create / change

Fork: `game_shared/weapons/galil.h`, `client/tf_trigger_selftest.cpp` (7.2), `TACTICAL_FORCE.md` (and `client/tf_weapons_selftest.cpp` only with Q1). hl: gitlink, `content/tactical-force/data/weapons/weapon_galil.json`, `scripts/import-dev-assets.bat`, `README.md`, this plan, `implementation-plan.md`, `evidence/`. Not changed: FGD, catalogue, ballistics, registry, sprites txt, event script, weapon .cpp files.

## 9. Done when

The installed Galil is the ACE 23 in first person, third person, on the back and on the ground, with the ACE 23 sounds, in SP and MP; handling unchanged; back and ground rows approved on screenshots; self-tests green; x64 test and real builds succeed; evidence in `evidence/`; no third-party file committed.

## 10. Open questions for the human (defaults applied)

| # | Question | Default |
|---|---|---|
| Q0 | Confirm the reading: the Galil already exists (P15ay.2), so "bring it into the game" means moving it to the new ACE 23 model and sounds (not a second Galil weapon). | **Yes, replace** |
| Q1 | Weight: keep 4.4 kg (the CZ Galil AR + magazine; 131 u/s in hand) or use the ACE 23's own weight (IWI lists about 3.5 kg empty for the ACE 23 class; about 4.0 kg loaded; the developer confirms the figure)? | **Keep 4.4 kg** (no handling change) |
| Q2 | Display name: keep "Galil" / HUD "GALIL", or "Galil ACE" / "GALIL ACE"? | **Keep "Galil"** |
| Q3 | `Boltforward.wav`, `cloth.wav`, `safety.wav` are not played by your model: leave them out (default), or add events (a model change in your folder) or a fire-mode switch sound (new code, a separate task)? | **Leave out** |
| Q4 | HUD weapon icon: keep the Counter-Strike Galil cell (the download's `galil.vtf` is a CS:S buy-menu picture, not a HUD sprite)? | **Keep** |
