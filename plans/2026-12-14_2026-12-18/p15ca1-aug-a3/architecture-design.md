# P15ca.1: the AUG A3 replaces the AUG A1: architecture design

- **Task:** P15ca.1 (`plans/2026-12-14_2026-12-18/p15ca1-aug-a3/`). Feature: F15ca.1 (not yet in `features.md`).
- **Depends on:** none open. Builds on done work: P12r, **P15w** (A2 -> A1 rename: the template for this task), P15x (RPM), P15bu.1 (view-model block), P15bw.1 (retired loadout names), P15br.1 (model-replacement design template).
- **Branches:** fork `tf/p15ca1-aug-a3`, hl `features/p15ca1-aug-a3`. Tag and stack position: see `../p15ca-execution.md` (this task is 3rd: `tf-base-273`).
- **Status: READY.** The existing self-test edits of section 7.2 are a direct consequence of the human's requirement (the rename); they are listed for the human's final review and do not block.
- **Author:** architect agent, 2026-12-17. No production code.

## 1. Goal

`weapon_aug` (code `aug-a3`, "AUG A3", id 19) shows the human's AUG A3 v_ / p_ models and plays the CS:GO AUG sounds; the AUG A1 is gone from code, content and scripts; handling is unchanged.

## 2. Findings

### 2.1 The models (read 2026-12-17 from the human's dist; identical files are in the skins folder)

`D:\big-projects\hl\dist\x64\tactical-force\models\weapons\aug-a3\{v,p}_aug-a3.mdl` have the **same SHA-256** as `D:\big-projects\tactical-force\skins\build_aug-a3\{v,p}_aug-a3.mdl`:
v_ `7afecfc304be1beb95506424207c0cd75144cd8b389888aebecc77121cecb826`, p_ `029a57fd3d08a1961a2ef9802a48db40d7f379cc430e171a3503c6d3556c68cb`.
So **`call :skin aug-a3` (no second argument) installs them**; nobody reads from, copies from or runs anything in the human's `dist\x64` (agents use their own worktree dist).
The human may rebuild the v_ (it changed at 21:42 today): the `:skin` row is unpinned by design, so a re-import picks up a newer build.

**v_aug-a3.mdl** (1 841 324 bytes, IDST v10, 37 bones, flags `STUDIO_HAS_BONEWEIGHTS` set, textures `rif_aug_go.bmp`, `rif_aug_scope_go.bmp`, `scope_go.bmp`, `v_hands.bmp`). Exactly the named 11 (no extra, none missing):

| idx | Sequence | fps | frames | length (n-1)/fps | events (5004 client sound, 5001 muzzle flash) |
|---|---|---|---|---|---|
| 0, 1 | idle / idle_empty | 30 | 10 | loop | - |
| 2 | draw | 30 | 32 | 1.033 s | 9 `weapons/aug-a3/aug_draw.wav` |
| 3 | draw_initial | 30 | 45 | 1.467 s | 9 aug_draw, 30 `weapons/aug-a3/aug_boltpull.wav`, 33 `weapons/aug-a3/aug_boltslap.wav` |
| 4 | draw_empty | 30 | 32 | 1.033 s | 9 aug_draw |
| 5, 6 | shoot / shoot_empty | 35 | 32 | 0.886 s | 0: 5001 "22" |
| 7 | reload | 35 | 89 | 2.514 s | 21 `aug_clipout`, 46 `aug_clipin`, 59 `aug_cliptap` (all `weapons/aug-a3/`) |
| 8 | reload_empty | 35 | 105 | 2.971 s | 21 clipout, 46 clipin, 59 cliptap, 83 `aug_boltslap` |
| 9, 10 | holster / holster_empty | 30 | 14 | 0.433 s | - |

7 attachments (0 muzzle on bone 4, 1 shell on bone 2 at (-1.67, 3.23, -5.3), 2 on bone 4, 3-6 camera / `target_view` bones). The model carries the **P15bu.1 block** `viewmodel { "game" "cstrike_source" "fov" "74" "znear" "1" }` (a CS:GO conversion kept at the source position): no code is needed for it, but `TestInstalledViewModelProfiles` must pin it (7.2).

**p_aug-a3.mdl** (1 322 152 bytes, 18 bones, sequences `idle`, `idle_empty` (1 frame each), 7 attachments, no viewmodel block). A different mesh and bone layout from the A1 p_: the A1 back and ground rows do not carry over.

### 2.2 The sounds (`C:\Users\Techbank Software\Downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug\`, read 2026-12-17)

| File | Format | SHA-256 | Install as | Row |
|---|---|---|---|---|
| `aug-1.wav` | 16-bit **stereo** 44.1 kHz, 2.31 s | `3a452f4a25891019fad39ac5389683cf8d503c011127c67a1a4b22817ff3732a` | `sound\weapons\aug-a3\aug-a3.wav` (main fire, convention) | `:convert` (-> 16-bit mono; the converted hash is computed once by the developer and pinned) |
| `aug_draw.wav` | 16-bit mono, 0.74 s | `1a8bf18c3171df1d2c2a62f1f8b1935717acf5d2149abce1beb5d2dba9649897` | `sound\weapons\aug-a3\aug_draw.wav` (baked in the v_) | `:row` |
| `aug_boltpull.wav` | mono, 0.44 s | `fe68427213992d10f5cd99d65e3ff948dd7767d3787b5492d72931ef91ffd67e` | `sound\weapons\aug-a3\aug_boltpull.wav` | `:row` |
| `aug_boltslap.wav` | mono, 0.19 s | `1c2224f7c27d43e19a382d6ef376702c1ff08832864ebbf523b413bfbd5b740a` | `sound\weapons\aug-a3\aug_boltslap.wav` | `:row` |
| `aug_clipout.wav` | mono, 0.12 s | `1861dd0a5edc7d386a2332b0888f6bcf3168414df99de8116e7963231f3e33c6` | `sound\weapons\aug-a3\aug_clipout.wav` | `:row` |
| `aug_clipin.wav` | mono, 0.14 s | `8720924da2bb5c85eb9e022c8f7cd71afcee3d5ad64da64dcd31c5fb27e2d2b7` | `sound\weapons\aug-a3\aug_clipin.wav` | `:row` |
| `aug_cliptap.wav` | mono, 0.33 s | `098347124316ca5d821e4d0e8865223598331c0b48d74cf1b3babb6e1c55d01c` | `sound\weapons\aug-a3\aug_cliptap.wav` | `:row` |

The six model sounds keep the names baked into the v_ model (`weapons/aug-a3/aug_<role>.wav`): the model wins over the `<role>_<code>.wav` convention, as accepted for the Galil (P15ay.2 / P15br.1). They are at least under the weapon's code folder. The download's model files (`aug-a3\weapons\*.mdl`, `.vtx`, `.vvd`, materials, `VGUI\aug.vtf`) are **not** used. Nothing in the download is run.

### 2.3 What exists for the AUG A1 (all renamed or replaced)

Fork (grep `auga1|aug-a1|aug_a1|AugA1`, 2026-12-17): `game_shared/weapons/aug_a1.{h,cpp}`, `server/weapons/weapon_auga1.{h,cpp}`, `client/events/auga1_fire_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/tf_loadout_choice.cpp` (row line 21), `game_shared/bot/tf_bot_loadout.cpp`, `game_shared/weapons/{tf_accuracy,tf_armoury,tf_back_weapon,tf_ballistics,tf_carry,tf_rate_of_fire(.h),tf_scope,tf_weapon_registry}.cpp`, `server/{client,game,weapons}.cpp`, `server/entities/armoury_entity.cpp`, `TACTICAL_FORCE.md`, and 13 self-test files (`client/{crosshair,hud_panels,scope,tf_accuracy,tf_bot,tf_loadout,tf_npc,tf_player_anim,tf_trigger,tf_vip,tf_weapon_anim,tf_weapons}_selftest.cpp`, plus `tf_viewmodel_style_selftest.cpp` for the new pin). Also check `game_shared/item_info.h`, `game_shared/npc/tf_npc_loadout.h`, `game_shared/tf_vip_ban.h` (they matched `aug` case-insensitively).
hl: `content/tactical-force/data/weapons/weapon_auga1.json`, `content/tactical-force/events/auga1.sc`, `content/tactical-force/sprites/weapon_auga1.txt`, `content/tactical-force/tactical-force-cs.fgd` (line 4 header "7 AUG A1", line 1028 item 7), `scripts/import-dev-assets.bat` (header line 19 `TF_AUGA1_SOUND_DIR`, line 83 default, block lines 269-300, `call :skin aug-a1 aug` line 1123), `README.md`.

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Class name | **`weapon_aug`** (the human: "weapon_aug still maps to this weapon"). Today nothing is called `weapon_aug` (`tf_weapons_selftest.cpp:1012` pins "no aug / weapon_aug alias", OQ-R7). Making `weapon_aug` THE class name (not an alias) satisfies the request, keeps OQ-R7's "one name per weapon", and makes a CS map's `game_player_equip` key `weapon_aug` (FGD line 1569) and any CS `weapon_aug` entity give this rifle. A future AUG model swap needs no class rename. `weapon_auga1` gets **no alias** (P15w rule). |
| D2 | Code, names, id | Code `aug-a3` (asset folder `aug-a3`), display / HUD name `"AUG A3"`, armoury label `"AUG"` (item 7), **weapon id 19 kept** (`WEAPON_AUGA3 19`). Macros `AUGA3_*`, context `CAugA3WeaponContext`, namespace `auga3`, entity class `CAug`. Files: `game_shared/weapons/aug_a3.{h,cpp}`, `server/weapons/weapon_aug.{h,cpp}` (class file named after the entity, like `weapon_galil`), `client/events/aug_fire_event.{h,cpp}`, event script `events/aug.sc`, sprite list `sprites/weapon_aug.txt`, data `data/weapons/weapon_aug.json`. Loadout wire token **`aug`**, cost 5 (unchanged). |
| D3 | Saved profiles | Add `{ "weapon_auga1", "auga1", "weapon_aug" }` to `kRetired` (`tf_loadout_choice.cpp:294`): a profile or wire that names the A1 becomes the A3 (P15bw.1 mechanism). |
| D4 | Models | `call :skin aug-a3` replaces `call :skin aug-a1 aug` (import line 1123). The `build_aug` folder is no longer read. No recompile, no edit of the human's files. |
| D5 | Named set | `AUGA3_NAMED_ANIMS true`, `kFromSet` deploy and reload, `SendNamedShootAnim`, `NamedWeaponIdle` (already so for the A1). Fallback lengths follow the A3 QC: `AUGA3_SHOOT_ANIM_TIME` and `_EMPTY` `FrameLength( 32, 35.0f )` (0.886 s); `FallbackAnimLength` returns `AUGA3_DEPLOY_DELAY` 0.75 / `AUGA3_RELOAD_TIME` 3.3 for draw / reload as today (CS values, unchanged; used only when the model cannot be read). |
| D6 | View-model block | Nothing in code (P15bu.1 reads it from the model). `TestInstalledViewModelProfiles` adds `{ "aug-a3", 74.0f, 1.0f }` to `pinned[]` (`client/tf_viewmodel_style_selftest.cpp:296`) and its comment "today the Galil, the Glock 18, the Five-seveN and the AUG A3". The near-plane check of that test must pass for every frame of the set; if it fails, report it (the model is never hand-moved, P15bu.1). |
| D7 | Chamber, accuracy | `AUGA3_CHAMBER true` (30 + 1); default sustained accuracy (no `SustainedFor` row, as the A1); the `tf_accuracy` profile `kAugA1` is renamed `kAugA3` with the same numbers. |
| D8 | **Rate of fire (open point O1)** | Carry over `AUGA3_MIN_RPM 650`, `AUGA3_MAX_RPM 750` and the `tf_rate_of_fire::RangeFor` row. Nothing in the code makes this wrong: firing never waits for the shoot animation when an RPM is picked (P15x), so the A3's 0.886 s shoot sequence does not limit the rate. The real Steyr AUG A3 is rated about 680-750 RPM, so 650-750 stays plausible. **Flagged for the human** (the human named 650-750 for the A1). |
| D9 | Weight, handling | Unchanged: `AUGA3_WEIGHT_KG 4.0f` (an AUG A3 with optic is about the same loaded weight as the A1 figure), CS cycle, FOV 55 one-level scope (`tf_scope` row unchanged, reticle `scope_aug-a3.spr` from the same scopes-pack source), hold `"carbine"`, MarksmanRifle class, ballistics `BULLET_PLAYER_556NATO_AUG` row (`BulletForWeapon` id 19), Rifleman bots, armoury item 7. Shell offsets `AUGA3_SHELL_UP/_FORWARD/_RIGHT` start at the A1 values (-8, 4, 6) and are re-tuned by eye on a first-person shot screenshot if the shell does not leave the port of the new model. |
| D10 | p_ model | `AUGA3_P_MODEL TF_WEAPON_MODEL( AUGA3_CODE, "p" )` is the one source (Spawn, Precache, Deploy, `PlayerWeaponModel`, registry). No `w_` model. |
| D11 | Back and ground | New `content/tactical-force/data/weapons/weapon_aug.json` (`"class": "weapon_aug"`): backWeapon slot 0 from `tf_dev_backweapon_fit aug-a3 save` (or `_start aug-a3`), then `tf_dev_backweapon_id` / `_ofs` / `_ang`, `tf_dev_backweapon_print save`, judged on screenshots (right side and behind-right, standing); ground from `tf_dev_groundweapon_start aug-a3 save`, then `_id` / `_ofs` / `_ang`, `tf_dev_groundweapon_print save`, judged on screenshots (standing view and close side view). `weapon_auga1.json` is deleted. |
| D12 | Sounds | Section 2.2. New env var `TF_AUGA3_SOUND_DIR` replaces `TF_AUGA1_SOUND_DIR`. The all-or-nothing block becomes **12 files** (7 download sounds: 1 converted + 6 copied; dryfire, zoom, 2 select HUD cells from the CS install; the scopes-pack reticle). The old `weapons\aug\BoltBack|BoltDownFoward|MagOut|MagIn.wav` rows are removed. Precache in `CAug::Precache`: the fire sound, the zoom click (scope row), the dry-fire, and the six `weapons/aug-a3/aug_*.wav` baked names. The import header total changes by +2 (10 -> 12 AUG files); update the count text and the "AUG A2 files (13)" wording to "AUG A3 files (12, P15ca.1)". |
| D13 | FGD | Item 7 label `7: "weapon_aug (CS AUG) [TF]"` (line 1028); header comment line 4 "7 AUG A3 (weapon_aug, P15ca.1)". CRLF kept. The `game_player_equip` key `weapon_aug` (line 1569) stays and now works. |
| D14 | Old install files | The import never deletes. The developer's own worktree dist may keep `models\weapons\aug-a1` etc.; the PR notes the list for the human (as P15w did): `models\weapons\aug-a1`, `sound\weapons\aug-a1`, `sound\weapons\aug\BoltBack.wav` ..., `sprites\weapons\aug-a1`, `data\weapons\weapon_auga1.json`, `events\auga1.sc`, `sprites\weapon_auga1.txt`. |
| D15 | SP save games | An SP save holding a `weapon_auga1` entity loses it on restore (no such class). Accepted (as P15w); noted in the PR. |

## 4. Contract

```cpp
// game_shared/weapons/aug_a3.h (replaces aug_a1.h)
#define WEAPON_AUGA3          19
#define AUGA3_CODE            "aug-a3"
#define AUGA3_P_MODEL         TF_WEAPON_MODEL( AUGA3_CODE, "p" )
#define AUGA3_CLASSNAME       weapon_aug
#define AUGA3_MIN_RPM 650 / AUGA3_MAX_RPM 750   // O1
#define AUGA3_CHAMBER         true
#define AUGA3_NAMED_ANIMS     true
#define AUGA3_SHOOT_ANIM_TIME       tf_shoot_anim::FrameLength( 32, 35.0f )
#define AUGA3_SHOOT_EMPTY_ANIM_TIME tf_shoot_anim::FrameLength( 32, 35.0f )
// every other AUGA1_* macro renamed AUGA3_* with the same value
namespace auga3 { KickFor(...); CycleTime(...); ShotCycle(...); }   // same bodies
class CAugA3WeaponContext : public CScopedWeaponContext { /* same members as CAugA1WeaponContext; PlayerWeaponModel() returns AUGA3_P_MODEL; m_usFireAug */ };
// server/weapons/weapon_aug.h: class CAug; LINK_ENTITY_TO_CLASS( weapon_aug, CAug );
// registry row: { AUGA3_CODE, "weapon_aug", WEAPON_AUGA3, "AUG A3", AUGA3_TRIGGER_MODES, WeaponClass::MarksmanRifle, AUGA3_P_MODEL, AUGA3_WEIGHT_KG, AUGA3_LAST_SHOT_ANIM, AUGA3_HOLD_EXT, AUGA3_NAMED_ANIMS }
// catalogue row:  { "weapon_aug", "aug", Slot::Primary, "AUG A3", 5 }
// kRetired:       { "weapon_auga1", "auga1", "weapon_aug" }
// armoury:        { 7, "weapon_aug", "AUG" }
```

## 5. Database / API / Environment variables

Database, API: none.

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_AUGA3_SOUND_DIR` (new; replaces `TF_AUGA1_SOUND_DIR`) | the CS:GO AUG download's `sound\weapons\aug` folder (holds `aug-1.wav` and the six `aug_*.wav`) | optional | `%USERPROFILE%\Downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug` | `D:\downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug` | `scripts\import-dev-assets.bat` | `if "%TF_AUGA3_SOUND_DIR%"=="" set ...`; each source SHA-256 pinned; any missing or different file skips the whole block with one line; paths reach `convert-wav-pcm16.ps1` through environment variables |

Unchanged: `TF_SKINS_DIR`, `CS_ROOT`, `TF_SCOPE_ADDON_DIR`. Evidence runs set `TF_LOADOUT_DIR` and `TF_EXPECT_KIND=test`. No secret.

## 6. Files to create / change

Fork (`game/primext`): rename `game_shared/weapons/aug_a1.{h,cpp}` -> `aug_a3.{h,cpp}`, `server/weapons/weapon_auga1.{h,cpp}` -> `weapon_aug.{h,cpp}`, `client/events/auga1_fire_event.{h,cpp}` -> `aug_fire_event.{h,cpp}` (use `git mv`); edit every file of 2.3 (fork list) and `client/tf_viewmodel_style_selftest.cpp`; `TACTICAL_FORCE.md` (AUG section: A3, sources, the open RPM point). CMake globs the source folders (no list edit expected; check `client/CMakeLists.txt` / `server/CMakeLists.txt` if a build misses a file).
hl: gitlink; `git mv` `content/tactical-force/data/weapons/weapon_auga1.json` -> `weapon_aug.json` (new rows, D11), `content/tactical-force/events/auga1.sc` -> `aug.sc` (check the event name the code precaches), `content/tactical-force/sprites/weapon_auga1.txt` -> `weapon_aug.txt` (paths -> `weapons/aug-a3/...`); `content/tactical-force/tactical-force-cs.fgd` (D13); `scripts/import-dev-assets.bat` (D4, D12); `README.md` (AUG lines and the env table row); this folder (`implementation-plan.md`, `evidence/`).

## 7. Tests

### 7.1 New / extended
- `client/tf_weapons_selftest.cpp`: the AUG block is rewritten for the A3: asset names `models/weapons/aug-a3/v_aug-a3.mdl`, `weapons/aug-a3/aug-a3.wav`, `dryfire_aug-a3.wav`, `zoom_aug-a3.wav`; registry `aug-a3 -> weapon_aug, id 19, "AUG A3"`, Resolve `aug-a3`, `weapon_aug`, `AUG-A3`; **`Resolve( "weapon_auga1" ) == NULL` and `Resolve( "aug-a1" ) == NULL`** (no alias of the old names); fallback shoot `31.0 / 35.0`.
- `client/tf_loadout_selftest.cpp`: `ReplacementFor( "weapon_auga1" ) == "weapon_aug"`; a stored profile with `weapon_auga1` loads as `weapon_aug`; the wire token `auga1` resolves to the `weapon_aug` row (line 221 path).
- `client/tf_viewmodel_style_selftest.cpp`: pin `aug-a3` (D6).
- Registry-wide suites must pass unchanged: `TestLoadoutCatalogueCoversRegistry`, `TestBulletForWeaponCoversGuns`, `TestMigratedModelsComplete`, `TestBackWeapon`, `TestBackPenetration` (`kPrimaryCodes` gets `"aug-a3"`), `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestChamberRule`, `TestVipBanAgreement` (the AUG is not banned on as_; `tf_vip_selftest.cpp:309` allowed list -> `weapon_aug`), TFROFTEST (`server/game.cpp` 1680-1791 -> `weapon_aug`, `AUGA3_*`).

### 7.2 Existing tests that must change (consequence of the requirement; listed for the human's final review)
| Test | Why |
|---|---|
| `client/tf_weapons_selftest.cpp:1012` "no aug / weapon_aug alias (OQ-R7)" | `weapon_aug` is now the class name: becomes `Resolve( "weapon_aug" ) == e` and `Resolve( "weapon_auga1" ) == NULL` (still no alias) |
| `client/tf_weapons_selftest.cpp:999` A1 fallback shoot `51/35` (1.457 s) | the A3 model: `31/35` (0.886 s) |
| `client/tf_viewmodel_style_selftest.cpp:296` `pinned[]` | adds aug-a3 (fov 74) |
| every other `auga1` / `aug-a1` / `AUG A1` / `AUGA1_*` / `CAugA1WeaponContext` reference in the 13 self-test files and `server/game.cpp` TFROFTEST | mechanical rename, same assertions |

### 7.3 Evidence (test build, own worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`)
1. Import into the worktree dist: `skin aug-a3: v_aug-a3.mdl copied (sha256 7afecfc3...)` / `p_aug-a3.mdl copied (029a57fd...)`; the AUG block installs 12 files (1 converted); hash list of the installed AUG files; no other weapon's file changed.
2. Self-tests green; `TestMigratedModelsComplete` and `TestInstalledViewModelProfiles` not skipped for aug-a3.
3. **SP** (`de_dust2_cz`, scratch profile Primary `aug` + secondary): screenshots first-person idle, draw_initial mid-bolt, a reload frame, a shot frame (flash at the muzzle, shell from the port), zoomed (FOV 55 overlay); log: no missing sound for `weapons/aug-a3/*`; reload with rounds left -> 31, from empty -> 30; Full-Auto `TFSHOT` gap = 60 / picked RPM, RPM in 650..750; T: Semi <-> Full-Auto. Drop (G) with the secondary carried selects it; pick-up while another primary is carried is refused. A profile file that holds `weapon_auga1` loads as the AUG A3 (`TFLOADOUT` line).
4. **MP** `+maxplayers 4`, `tf_mode classic`, bots: the second client (or a bot via `tf_test_give weapon_aug`) shows the p_ in third person (standing, crouched), on the back and on the ground; a Rifleman bot carries it at least once; `tf_dev_armoury 7` gives the AUG A3 (SP and MP).
5. Tuning screenshots for the human (D11): back right side and behind-right; ground standing and close side; the saved `weapon_aug.json` rows.
6. Real-build smoke (SP and MP): spawn with the AUG from the scratch profile, fire, reload, no `Host_Error`, quiet `engine.log` clean.

## 8. Done when

The AUG A3 is in hand, on the back, on the ground and in third person with the CS:GO sounds, in SP and MP; nothing named A1 remains; rows approved on screenshots; self-tests green; x64 test and real builds succeed; evidence in `evidence/`; no third-party file committed; PR notes O1 and D14.

## 9. Open points (defaults applied, none blocking)

| # | Question | Default |
|---|---|---|
| O1 | RPM range: keep 650-750 (named for the A1) for the A3? | **Keep 650-750** |
| O2 | Class name: `weapon_aug` (CS name, D1) rather than `weapon_auga3`? | **`weapon_aug`** |
| O3 | Scope reticle: the A3 has a modelled optic; keep the AWP-style overlay with `scope_aug` at FOV 55? | **Keep** |
| O4 | HUD select icon: keep the CS AUG cells (`640hud14/15.spr`); the download's `aug.vtf` is a buy-menu picture. | **Keep** |
