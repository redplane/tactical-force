# P15ca.13: SIG P228 (CS 1.6 values, 13 + 1, new .357 SIG ammo) as `weapon_p228`, Secondary slot, armoury item 28: architecture design

- **Task:** P15ca.13 (`plans/2026-12-14_2026-12-18/p15ca13-p228/`). Feature: F15ca.13 (not in `features.md`; `description.txt` written by the architect from the human's request and the coordinator's relayed decisions, as P15ca.8).
- **Depends on:** none open. Builds on done work: **P15ca.8** (Beretta M9: the template of every file below), **P15ay.1** (Desert Eagle: the last pistol with its own new ammo type and `ammo_` pick-up entity, the 3-magazine reserve), P15ca.10 / P15ca.11 / P15ca.12 (first-person flash size table and placement on the drawn muzzle), P15bu.1 (view-model block), P15bv.5 (`Choice::cost`), P15ba.8 (`BulletForWeapon`), P15bn.1 (Secondary = `WeaponClass::Pistol`), P13p (p_ as world model), P11f / P15v (chamber), P15p / P15u / P15r (named set, `target_view`).
- **Branches:** fork `redplane/PrimeXT` **`tf/p15ca13-p228`** from **`tf-base-283`** (the latest tag, checked 2026-12-19; hl `main` gitlink is at it), PR into `master`, tag **`tf-base-284`** (re-read the latest tag before tagging); hl **`features/p15ca13-p228`** from `main` (gitlink, content, import script, README, this folder, evidence; `../p15ca-execution.md` section P15ca.13). No engine, mainui, `tf_version.h`, `CLAUDE.md` or agent-file change. Own worktree and own `dist`.
- **Status: READY.** The routine existing-test changes of 8.2 are counts and list memberships (approved in advance, relayed by the coordinator 2026-12-19). The decisions of section 0 are defaults for the human's review; none blocks.
- **Author:** architect agent, 2026-12-19. No production code.

## 0. Decisions taken for the human

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_p228`** (CS; a CS map's `weapon_p228`, the `game_player_equip` key and armoury item 28 give it with no alias). Asset code **`p228`** (the human's folder `build_p228`, files `{v,p}_p228.mdl`; class = `weapon_` + code, so no exception row in the registry integrity test). Wire token **`p228`**. Display name **"P228"**, HUD name **"P228"**. Fire event `p228` (`events/p228.sc`). Files `game_shared/weapons/p228.{h,cpp}`, `server/weapons/weapon_p228.{h,cpp}`, `client/events/p228_fire_event.{h,cpp}`; classes `CP228WeaponContext`, `CP228`, `CP228FireEvent`; macro prefix **`P228_`** (no `P228_` or `p228` symbol in the fork, checked). Import line `call :skin p228` (folder name = code, no second argument). | human (class, name) / architect |
| D2 | `weapon_p228` today | **Absent from the fork at `tf-base-283`** (grep: no class, no `LINK_ENTITY_TO_CLASS`, no map-filter row, no armoury row). A CS map's `weapon_p228` spawns nothing today and armoury item 28 is removed at map load. The FGD has the stock CS equip key "Give P-228 (357sig Calibre)" and no armoury item 28. No loadout profile can hold it (no catalogue row). This task **adds** the class. | architect (checked) |
| D3 | Weapon id | **`WEAPON_P228 48`**: the next free id after the Serbu's 47 (6-bit `m_iId`; 48-58 free, 59-63 are test-build dev weapons). The CS id 1 is in the HL range TF never reuses. | architect |
| D4 | Slot / HUD | **Secondary** (`iSlot 1`, key 2, `iItemSlot() 2`), **position 8** (USP 0, Colt 1, Glock 18 2, Desert Eagle 3, Five-seveN 4, TMP 5, Beretta 6, Serbu 7; `MAX_WEAPON_POSITIONS` 16), `ITEM_FLAG_SELECTONEMPTY` (every TF pistol; CS has flags 0), `iWeight 5` ([RGD] `weapontype.h:218`). `WeaponClass::Pistol`, hold **`onehanded`** ([RGD] `wpn_p228.cpp:70`). One secondary at a time (P11d). | CS / TF rule |
| D5 | Damage, range | **`P228_DAMAGE 32`** ([RGD] `weapons.h:1499`), range modifier **0.8** (`:1500`), distance **4096** ([RGD] `wpn_p228.cpp:160`). Over distance (`tf_ballistics::DamageAtDistance`, `damage x 0.8^(d / 500)`, truncated): **32 / 28 / 25 / 20 / 16** at 0 / 250 / 500 / 1000 / 1500 u, **5** at 4096; head x4 **128**. New bullet value **`BULLET_PLAYER_357SIG_P228` appended** after `BULLET_PLAYER_9MM_BERETTAM9` (older values keep their numbers). No wall penetration (no TF weapon models it). | CS |
| D6 | Fire, cycle | `tf_trigger::kSemiOnly` ([RGD] `:105` `if( ++m_iShotsFired > 1 ) return;`), `SecondaryAttack()` empty (the CS shield toggle is out of scope). **Cycle 0.15 s** = CS `0.2 - 0.05` ([RGD] `:77-89`, `:103`), the same as the Beretta / Glock 18 / Five-seveN. Dry click 0.2 s ([RGD] `:131`). Kick `AddPlayerPunchangle( -2, 0, 0 )` ([RGD] `:182`; the `REGAMEDLL_ADD` `KickBack( 2.0, 0, ... )` at `:180` is the same 2 degrees up). Report `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH` ([RGD] `:143`, `:149-150`). | CS |
| D7 | Accuracy profile | New `tf_accuracy` profile **`kP228`** (Pistol kind): spread air **1.5**, moving **0.255**, ducking **0.075**, standing **0.15**, each x (1 - accuracy) ([RGD] `:75-90`; the same four numbers as `kFiveSeven`, but the accuracy constants differ, so its own profile); accuracy max **0.9** (Spawn `:14`, Deploy `:62`, Reload `:197`), min **0.6**, per shot `acc -= ( 0.325 - dt ) x 0.3` ([RGD] `:110-122`). Secondary = primary. | CS |
| D8 | Ammo type (new) | New `tf_ammo` row **`357sig`**: id **13**, display ".357 SIG", maxCarry **52** ([RGD] `weapontype.h:260` `MAX_AMMO_357SIG`), pick-up `ammo_357sig`, box **13** (`:307` `AMMO_357SIG_BUY`), model `TF_AMMO_MODEL( "357sig" )`, sound `items/9mmclip1.wav`, icon `TF_AMMO_SPRITE( "357sig" )`, CS name **`357SIG`** ([RGD] `wpn_p228.cpp:46`). **Why id 13:** the TF range `[16, 32)` is full in the test build (16-28 real types, 29-31 the dev grenade counts; `tf_ammo.cpp` says "28 is the last free real-build id"). `MAX_AMMO_SLOTS` (32) is a network and save-game size and is not raised. HL's dynamic ammo ids are 1-12 (`tf_ammo.h`: "never reused"); **13, 14, 15 were never HL ids and are unused** (checked: `RegisterTFAmmoTypes` fills by id, `GetAmmoIndex` and every ammo loop scan `1..31`, the client keeps whatever ids the server registers). So **`tf_ammo::kFirstTFAmmoId` 16 -> 13** (comment: "HL's 1-12 are never reused; 13-15 were never HL ids, P15ca.13"). Id 13 rather than 15 keeps the existing `ById( 15 ) == NULL` checks true. 14 and 15 stay free for the next two types. | CS / architect |
| D9 | Reserve | `P228_DEFAULT_GIVE 13` ([RGD] `weapontype.h:157`), **`P228_DEFAULT_CARRY 39`** (3 magazines of 13: the human's rule for a pistol with its own ammo, `DEAGLE_DEFAULT_CARRY 21` = 3 x 7, `FIVESEVEN_DEFAULT_CARRY 60` = 3 x 20): a new P228 brings 13 + 39 on an empty pool, never above 52; a loadout spawn tops the pool up to **52** (`tf_loadout_server::TopUpReserve` fills to `maxCarry`); a box gives 13 and stays on the ground when the player is full; armoury item 28 refuses at the cap. Alternative if the human wants the full limit on a give: 52 (one constant). | architect (precedent) |
| D10 | Magazine, chamber | `P228_MAX_CLIP 13` ([RGD] `weapontype.h:190`), **`P228_CHAMBER true`**: 14 after a reload with a round left, 13 from empty. | human / CLAUDE.md |
| D11 | Sustained accuracy, RPM | The **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row; drop 1 %, min 70 %, 1.5 s / 1.2 s crouched). No rate-of-fire range (0 / 0). | CLAUDE.md |
| D12 | Weight, speed | `P228_WEIGHT_KG 1.0f` (SIG P228 about 0.83 kg with an empty magazine + 13 rounds of .357 SIG about 0.16 kg); `tf_speed::PenaltyFromWeight` = 1.0 x 3.746 = **3.75 u/s**, **143.75 u/s** in hand (the developer logs it). The CS 250 is never used. | architect |
| D13 | Armoury | CS item **28** (`ARMOURY_P228`, [RGD] `weapons.h:109`; the enum starts at `ARMOURY_MP5NAVY` = 0 on `:81`). New row `{ 28, "weapon_p228", "P228" }` **appended** (index 27, after the Beretta) so `At( 0..26 )` keep their indices; `Count()` 27 -> **28**. 28 is not an unmapped probe (16, 30, 99, 102). | CS |
| D14 | HUD icons (the Beretta question) | The P228 takes **its own CS cell**: `640hud12` / `640hud13` cell `0 90 170 45` ([CS] `sprites\weapon_p228.txt`, checked 2026-12-19) -> `sprites\weapons\p228\select_p228.spr` / `select-active_p228.spr` (same source files and hashes as the Beretta's rows). **The Beretta M9 keeps it, unchanged.** Why the shared cell is acceptable: a player carries one secondary at a time (P11d), so both icons are never in the weapon list together; the loadout menu shows text, not these sprites; the kill feed uses no per-weapon `d_` sprite in TF (no `d_` row in any TF sprite file). The only other one-pistol CS cells belong to the USP, Glock 18, Desert Eagle and Five-seveN, already in use; the Elites cell shows two guns. If the human wants them told apart, a later task gives one of the two a new icon. Ammo icon: `ammo/357sig/hud_357sig 120 72 24 24` ([CS] `weapon_p228.txt` ammo cell of `640hud7`). | architect |
| D15 | Sounds: which source | Install **the human's prepared files** `TF_SKINS_DIR\build_p228\sound\weapons\p228\*.wav` (mono 16-bit 22050 Hz, made by his `copy_sounds.py` from `raw\p228\Sound\Weapons\P228`), as plain **pinned rows** (SHA-256 below) in an **all-or-nothing P228 block**. No new environment variable (the folder hangs off `TF_SKINS_DIR`). This is a documented second exception to "`:skin` reads only the two `.mdl` files of a build folder": the `:skin` comment, the `TF_SKINS_DIR` header line and the README row say so. Pinned, not `:skinsound`-style unpinned: every weapon block is pinned, and `:skinsound` reads only `raw\`. If the human re-runs his script the bytes are the same (deterministic); if he changes a sound, the block prints its skip line and the developer re-pins. `copy_sounds.py` is never run by us (it writes into the human's `dist\x64`). | coordinator (source) / architect |
| D16 | Sounds: which files | 6 of the 7 prepared files: `p228.wav` (fire; from the stereo 44.1 kHz `P228-1.wav`, already down-mixed by the human, so no `:convert`) and the 5 the v_ model plays from baked paths: `p228_slideback` (draw_initial frame 21), `p228_slideforward` (29), `p228_clipout` (reload / reload_empty 5), `p228_clipin` (47), `p228_sliderelease` (reload_empty 72). **`p228_slidepull.wav` is not installed or precached**: nothing plays it (CS precached it for its own model; the human's model does not use it). Dry click: CS `dryfire_pistol.wav` -> `sound\weapons\p228\dryfire_p228.wav`. No existing import row writes under `p228` (the HK USP block reads a pack's `v_p228.mdl` but writes it to `hk-usp`). | architect |
| D17 | Ammo assets | In the same all-or-nothing block (the Desert Eagle precedent, P15ay.1: its .50 AE files sit in the Deagle block): CS `640hud7.spr` -> `sprites\ammo\357sig\hud_357sig.spr`, CS `pshell.mdl` -> `models\ammo\357sig\shell_357sig.mdl` (CS uses `pshell` for the P228, [RGD] `:39`), HL `w_9mmclip.mdl` / `w_9mmclipt.mdl` -> `models\ammo\357sig\w_357sig.mdl` / `w_357sigT.mdl` (the pick-up pair every TF pistol box uses). | precedent |
| D18 | Muzzle flash, shell | The v_ model's `shoot` / `shoot_empty` fire 5001 option **11** (as every pistol); `TestMuzzleFlash` row `{ WEAPON_P228, 11, 1 }`; occlusion flash: `case 48` joins the pistol row (10) in `tf_occlusion.cpp`. The first-person flash sits on the drawn muzzle (P15ca.11 / .12; attachment 0 `silencer_mount` (0, 0, 0) is not used for it). **Size:** class Pistol 0.20 by default; the developer measures it beside the Glock 18 and the USP in the same camera (the P15ca.10 method: mean bright area over 8 shots); only if it is more than about 10 % larger does a `kWeaponScales` row `{ 48, <scale> }` join `tf_muzzle_flash.cpp` (and the override-table check of `TestMuzzleFlash` gains it). Shell: attachment 1 = `SMDImport` (-2.2, -9, -1.5) port; `P228_SHELL_{UP,FORWARD,RIGHT}` start from the Beretta's (-8, 10, 6) (a CS:S fov 74 model too) and are tuned by eye on a shot screenshot. | architect |
| D19 | Bots | No change: bots roll the HK USP or the TMP (`tf_bot_loadout::RollSecondary`) and never pick up a pistol (`ShouldPickUp` refuses `kClassPistol`). The new row in `BulletForWeapon` lets `tf_bot::ThroughShieldDamage` know the P228 (automatic). MP only. | existing |
| D20 | Ground / back | No back row (Secondary; `WeaponClass::Pistol` keeps it out of `tf_weapon_data::Targets`). `content/tactical-force/data/weapons/weapon_p228.json` with a **`ground` row only**, started with `tf_dev_groundweapon_start p228 save`, tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged on screenshots (standing view, close side view) beside the Beretta M9's. | CLAUDE.md |
| D21 | as_ / fy_ | A pistol: never on the as_ ban list. fy_ / aim_: melee-only spawn; armoury 28 still gives it. | existing |
| D22 | FGD ammo key | The CS `game_player_equip` key `ammo_357sig` ("Give .357 SIG Ammo", 1-4 clips, "4 Clips (Fill P-228)" = 52) works with the new entity and is **left as written** (the `ammo_50ae` / `ammo_57mm` precedent: ammo keys are not relabelled). | precedent |
| D23 | Two stray characters (optional, same files) | While editing them: the `TF_BERETTAM9_SOUND_DIR` rem line of `import-dev-assets.bat` reads `Downloads<U+FFFD>_glock_2` (a `\335` lost in P15ca.8): restore `Downloads\335_glock_2`; README line 398 (`TF_GLOCK18_SOUND_DIR` example) holds a BEL byte for `\a` in `D:\assets`: restore it. Comment / doc text only; no behaviour. | architect |

## 1. The CS 1.6 P228, verified (ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`, read only)

Sources fetched read-only on 2026-12-19 into the architect's scratch folder: `regamedll/dlls/wpn_shared/wpn_p228.cpp` (SHA-256 `3112001f04151678...`), `weapontype.h` (`518d83f604043161...`, the same file as P15ca.8), `weapons.h` (`b266455df2026...`; lines 81-110 and 1498-1501 also match the local `D:\big-projects\hl\.tools\p10a\weapons.h`). The developer re-fetches them read-only if a line is in doubt.

| Value | Source | TF |
|---|---|---|
| Damage 32 | `weapons.h:1499` | 32 |
| Range modifier 0.8 | `weapons.h:1500` | 0.8 |
| Distance 4096, penetration 1, `BULLET_PLAYER_357SIG` | `wpn_p228.cpp:160` | 4096; own TF bullet row (D5); no wall penetration |
| Spread air 1.5 / moving 0.255 / ducking 0.075 / standing 0.15, x (1 - acc) | `:75-90` | profile `kP228` (D7) |
| Cycle 0.2 - 0.05 = 0.15 s | `:77-89`, `:103` | 0.15 s |
| Semi only | `:105` | `kSemiOnly` |
| Accuracy 0.9 at rest; per shot `-= ( 0.325 - dt ) x 0.3`, clamp [0.6, 0.9]; reset on deploy and reload | `:14`, `:62`, `:110-122`, `:197` | profile (D7) |
| Dry fire 0.2 s | `:126-132` | `P228_DRY_DELAY 0.2f` |
| Kick 2 degrees up | `:179-183` | `P228_PUNCH_X -2.0f` |
| Report / flash | `:143`, `:149-150` | same |
| Magazine 13, give 13 | `weapontype.h:190`, `:157` | 13 (+1), give 13 |
| .357 SIG carry 52, box 13, ammo name `357SIG` | `weapontype.h:260`, `:307`; `wpn_p228.cpp:46` | new type, carry 52, box 13 (D8) |
| Weight 5, slot 1, position 3, flags 0 | `weapontype.h:218`; `wpn_p228.cpp:51-55` | weight 5; TF position 8; SELECTONEMPTY (D4) |
| Hold `onehanded` | `:70` | `onehanded` |
| Reload 2.7 s | `weapons.h:1501` | fallback / NPC / third-person only; the model's lengths are used |
| Max speed 250 | `weapons.h:1498` | never used (D12) |
| Armoury item 28 | `weapons.h:81-110` (`ARMOURY_P228` is the 29th enumerator) | D13 |
| Shield variant | `:31`, `:67-68`, `:93-96`, `:211-219` | out of scope |

Differences from CS, each a TF rule: 13 + 1 (chamber), the sustained-accuracy defaults, real-weight speed, SELECTONEMPTY, the 3-magazine reserve of a new weapon, no shield variant, no wall penetration.

## 2. Behaviour

| Property | Value |
|---|---|
| Slot / HUD | Secondary, key 2, `iSlot 1`, `iPosition 8`, `iItemSlot() 2`, SELECTONEMPTY, `iWeight 5` |
| Magazine / give / reserve | 13 (+1 after a reload with a round left; 13 from empty) / 13 / 39 of `357sig` when new (limit 52; a loadout spawn fills to 52) |
| Fire | Semi only, 0.15 s cycle; damage 32, range modifier 0.8, distance 4096, one hit per round |
| Spread | `kP228`: air 1.5, move 0.255, duck 0.075, stand 0.15 (x (1 - accuracy)); accMin 0.6, accMax 0.9, window 0.325, rate 0.3 |
| Kick | `AddPlayerPunchangle( -2, 0, 0 )` per shot (server and client prediction) |
| Sustained accuracy | defaults (1 % per round, min 70 %, stable 1.5 s / 1.2 s crouched, paused while moving) |
| Dry fire | one click per press, 0.2 s, `weapons/p228/dryfire_p228.wav` |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`); fallbacks only when the model cannot be read; `target_view` tilt automatic |
| Third person | hold `onehanded`, class Pistol; the human's p_ model; lies on the floor with its ground row |
| Report / flash | `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH`; v_ event 5001 option 11; occlusion flash 10 |
| Shells | from v_ attachment 1, `TF_AMMO_SHELL( "357sig" )`, offsets start at the Beretta's, tuned by eye |
| Speed | 143.75 u/s in hand (1.0 kg) |

SP / MP: shared weapon-context, table and ammo code; loadout, armoury, `game_player_equip`, `ammo_357sig`, drop and pick-up paths are shared (P14z, P15aq.1).

## 3. The human's models and sounds (read 2026-12-19 from `D:\big-projects\tactical-force\skins\build_p228`, read only, parsed with the architect's own read-only script; `check_mdl.log` (01:21) predates the final build and was not used)

`v_p228.mdl` (1 258 916 bytes, 19 Dec 02:00, SHA-256 `6b315b8ca2f0fdc0...`, pxstudiomdl tf-base-1 amd64, 46 bones, **bone-weighted** (flags `0xC0000000`), textures `Slide.bmp`, `Frame.bmp`, `Grip.bmp`, `v_hands.bmp`; `keyvalues 80 bytes` in `v_compile.log`, block `viewmodel { "game" "cstrike_source" "fov" "74" "znear" "1" }`):

| idx | Sequence | fps | frames | length (n-1)/fps | events |
|---|---|---|---|---|---|
| 0, 1 | idle / idle_empty | 16 | 31 | loop (1.875) | - |
| 2 | draw | 30 | 31 | 1.0 | - |
| 3 | draw_initial | 30 | 44 | 1.4333 | 21 `p228_slideback`, 29 `p228_slideforward` |
| 4 | draw_empty | 30 | 31 | 1.0 | - |
| 5 | shoot | **18** | 10 | 0.5 | 0: 5001 "11" |
| 6 | shoot_empty | **23** | 10 | 0.3913 | 0: 5001 "11" |
| 7 | reload | 28 | 73 | 2.5714 | 5 `p228_clipout`, 47 `p228_clipin` |
| 8 | reload_empty | 28 | 96 | 3.3929 | 5 clipout, 47 clipin, 72 `p228_sliderelease` |
| 9, 10 | holster / holster_empty | 30 | 14 | 0.4333 | - |

Exactly the named 11-animation set (paths `weapons/p228/p228_<role>.wav`); a `target_view` bone, so the P15r tilt applies with no code. Attachments: 0 `silencer_mount` (0, 0, 0), 1 `SMDImport` (-2.2, -9, -1.5) shell port, 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`. Kept at the CS:S position, never hand-moved.
`p_p228.mdl` (861 188 bytes, SHA-256 `111baef761d5f60d...`, 16 bones on the CS `Bip01` chain, gun bone `SMDImport` under `Bip01 R Hand`, not bone-weighted): `idle`, `idle_empty` (1 frame each); the same attachment order. Also the world model (P13p).
Only these two files are used; every `v_p228_before_*.mdl`, `*_wip*` and script in the folder is ignored (the `:skin` rule reads exactly `v_p228.mdl` and `p_p228.mdl`). Model hashes are for the evidence only; the `:skin` row is not pinned.

Prepared sounds `build_p228\sound\weapons\p228\` (all mono, 16-bit, 22 050 Hz; 18 Dec 19:51):

| File | Frames (s) | SHA-256 | Raw source (`raw\p228\Sound\Weapons\P228`) |
|---|---|---|---|
| `p228.wav` | 18 724 (0.849) | `f1b535022f3ec5ba0a72e6e7978cb8a13ba5a504b1903db8f4fbf426a295b33e` | `P228-1.wav`, stereo 44.1 kHz, `1fabc936...` |
| `p228_clipin.wav` | 8 958 (0.406) | `cd31f494b5bb6bda3c1d32701587873e13d13374d3ea8b62a5a0bfdeda061805` | `clipin.wav`, mono 22.05 kHz |
| `p228_clipout.wav` | 2 756 (0.125) | `cc6440b7eb2a5882a1182b93fddbc07e2d5b559149bf8ee531ee48e4445274b9` | `clipout.wav` |
| `p228_slideback.wav` | 2 756 (0.125) | `3b9d1bb3652d3be08f80a2bebdce9fbaa86e34c7e9687b5b4ae5789289bb2024` | `slideback.wav` (the same bytes as the Beretta download's `slideback.wav`) |
| `p228_slideforward.wav` | 3 444 (0.156) | `da8b43817d54f5995f30df4e02c62dcf4e6be10d582ffcdad3364f2ead95994c` | `slideforward.wav` (the same bytes as the Beretta download's) |
| `p228_sliderelease.wav` | 5 513 (0.250) | `b22ce0997af90bfa5b11041f5c9244a059d94e12800d4d7c9e6c7daf79e145fa` | `sliderelease.wav` |
| `p228_slidepull.wav` | 6 563 (0.298) | `44203f71...` | not used (D16) |

## 4. Contract

### 4.1 `game_shared/weapons/p228.h` (new; template `beretta_m9.h`)

```cpp
#define WEAPON_P228			48	// the next free id after the Serbu's 47 (6-bit m_iId; 59-63 are test-build dev weapons)
#define P228_CODE			"p228"	// models/weapons/p228/{v,p}_p228.mdl; skins folder build_p228; class weapon_p228 (= weapon_ + code)
#define P228_P_MODEL			TF_WEAPON_MODEL( P228_CODE, "p" )	// the one source of the p_ model
#define P228_HOLD_EXT			"onehanded"	// [RGD] wpn_p228.cpp:70
#define P228_MAX_CLIP			13	// [RGD] weapontype.h:190
#define P228_CHAMBER			true	// CLAUDE.md: 13 + 1
#define P228_EJECTS_SHELLS		true
#define P228_DEFAULT_GIVE		13	// [RGD] weapontype.h:157
#define P228_DEFAULT_CARRY		39	// 3 magazines of 13 (the DEAGLE / FIVESEVEN rule); the .357 SIG carry limit is 52
#define P228_AMMO			"357sig"	// new tf_ammo type, id 13
#define P228_WEIGHT			5	// [RGD] weapontype.h:218
#define P228_WEIGHT_KG			1.0f	// D12
#define P228_DAMAGE			32	// [RGD] weapons.h:1499
#define P228_RANGE_MODIFIER		0.8f	// [RGD] weapons.h:1500
#define P228_DISTANCE			4096.0f	// [RGD] wpn_p228.cpp:160
#define P228_CYCLE_TIME			0.15f	// [RGD] wpn_p228.cpp:77-89 0.2, :103 -= 0.05
#define P228_DRY_DELAY			0.2f	// [RGD] :131
#define P228_RELOAD_TIME		2.7f	// [RGD] weapons.h:1501 (NPC / third-person fallback only)
#define P228_PUNCH_X			-2.0f	// [RGD] :182
#define P228_ACC_MIN			0.6f	// [RGD] :118
#define P228_ACC_MAX			0.9f	// [RGD] :14, :62, :114, :197
#define P228_ACC_WINDOW			0.325f	// [RGD] :112
#define P228_ACC_RATE			0.3f
#define P228_TRIGGER_MODES		tf_trigger::kSemiOnly
static_assert( tf_trigger::IsValidDef( P228_TRIGGER_MODES ), "P15ca.13: the P228 mode table is valid" );
// fallbacks = v_p228.qc (frames, fps), used only when the model cannot be read
#define P228_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 31, 30.0f )	// 1.0, also draw_empty
#define P228_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 44, 30.0f )	// 1.4333
#define P228_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 10, 18.0f )	// 0.5
#define P228_SHOOT_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 10, 23.0f )	// 0.3913
#define P228_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 73, 28.0f )	// 2.5714
#define P228_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 96, 28.0f )	// 3.3929
#define P228_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 14, 30.0f )	// 0.4333, also holster_empty
#define P228_NAMED_ANIMS		true	// the model plays weapons/p228/p228_{slideback,slideforward,clipout,clipin,sliderelease}.wav (baked)
#define P228_LAST_SHOT_ANIM		-1
#define P228_SHELL_UP			-8.0f	// start values (the Beretta's), tuned by eye
#define P228_SHELL_FORWARD		10.0f
#define P228_SHELL_RIGHT		6.0f

class CP228WeaponContext : public CBasePlayerGun
{
public:
	CP228WeaponContext() = delete;
	CP228WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, P228_CHAMBER, P228_EJECTS_SHELLS, P228_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "p228" event
	int iItemSlot() override { return 2; }
	int GetItemInfo( ItemInfo *p ) const override;		// slot 1, position 8, 357sig, MaxClip 13, weight 5, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( v_p228, P228_P_MODEL, tf_weapon_anim::kFromSet, P228_HOLD_EXT ); accuracy to ACC_MAX
	const char *PlayerWeaponModel() const override { return P228_P_MODEL; }
	float WeightKg() const override { return P228_WEIGHT_KG; }
	void PrimaryAttack() override;				// the Beretta body with these constants: dry click, ConsumeShotSpread, FireBullets( 1, ..., P228_DISTANCE, spread, BULLET_PLAYER_357SIG_P228, seed ), SendNamedShootAnim( m_iClip == 0 ), AddPlayerPunchangle, event, cycle; TFSHOT lines
	void SecondaryAttack() override {}
	void Reload() override;					// DefaultReload( P228_MAX_CLIP, tf_weapon_anim::kFromSet, P228_RELOAD_TIME ); accuracy to ACC_MAX
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( P228_CODE, "dryfire" )
	uint16_t m_usFireP228;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CP228WeaponContext> { static constexpr int32_t value = WEAPON_P228; };
```

`p228.cpp` follows `beretta_m9.cpp` line for line with these constants, each commented `[RGD] file:line` as in section 1.

### 4.2 Server, client, tables (fork)

| Where | Contract |
|---|---|
| `server/weapons/weapon_p228.{h,cpp}` (new) | `class CP228 : public CBasePlayerWeapon`, **`LINK_ENTITY_TO_CLASS( weapon_p228, CP228 )`**; Precache: v_, `P228_P_MODEL`, `TF_AMMO_SHELL( "357sig" )`, `TF_WEAPON_FIRE_SOUND( P228_CODE )`, the dry click, the five baked `weapons/p228/p228_{slideback,slideforward,clipout,clipin,sliderelease}.wav`, the event; no `w_` model, no `slidepull` |
| `server/entities/ammo_357sig.{h,cpp}` (new) | `class CAmmo357SIG : public CBasePlayerAmmo`, `LINK_ENTITY_TO_CLASS( ammo_357sig, CAmmo357SIG )`; the `ammo_50ae` body with `tf_ammo::ByName( "357sig" )` (model, sound, amount 13, cap 52; a full player leaves the box) |
| `server/weapons.cpp` | `UTIL_PrecacheOther( "ammo_357sig" )` after `ammo_50ae`; `UTIL_PrecacheOtherWeapon( "weapon_p228" )` after the Serbu |
| `game_shared/weapons/tf_ammo.{h,cpp}` | row `{ 13, "357sig", ".357 SIG", 52, "ammo_357sig", 13, TF_AMMO_MODEL( "357sig" ), "items/9mmclip1.wav", TF_AMMO_SPRITE( "357sig" ), "357SIG" }` with the [RGD] comment, placed first (ids ascending); `kFirstTFAmmoId = 13` with the D8 comment; the `.50 AE` comment "28 is the last free real-build id" becomes "14 and 15 are the next free ids (P15ca.13)" |
| `client/weapon_predicting_context.cpp` | `case WEAPON_P228:` creates `CP228WeaponContext` |
| `client/events/p228_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CP228FireEvent` (template `CBerettaM9FireEvent`), `RegisterP228Events()` hooks `TF_WEAPON_EVENT( "p228" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_357SIG_P228, // P228 (P15ca.13): CS P228 damage 32, range modifier 0.8, distance 4096` **appended** after `BULLET_PLAYER_9MM_BERETTAM9` |
| `game_shared/weapons/tf_ballistics.cpp` | def row `{ BULLET_PLAYER_357SIG_P228, P228_DAMAGE, P228_RANGE_MODIFIER, P228_DISTANCE, "SIG P228 .357 SIG" }`; **`BulletForWeapon` row `{ WEAPON_P228, BULLET_PLAYER_357SIG_P228, 1 }`** |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kP228 = { Pistol, { 1.5f, 0.255f, 0.075f, 0.15f }, { same }, P228_ACC_MIN, P228_ACC_MAX, P228_ACC_WINDOW, P228_ACC_RATE, 0,0,0,0,0,0, "P228" }` with the [RGD] comment; row `{ WEAPON_P228, &kP228 }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_P228, P228_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | row after the Serbu: `{ P228_CODE, "weapon_p228", WEAPON_P228, "P228", P228_TRIGGER_MODES, WeaponClass::Pistol, P228_P_MODEL, P228_WEIGHT_KG, P228_LAST_SHOT_ANIM, P228_HOLD_EXT, P228_NAMED_ANIMS },	// P15ca.13` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_p228", "p228", Slot::Secondary, "P228", 2 },	// P15ca.13 (human 2026-12-19: 2 points)` after `weapon_serbu` |
| `game_shared/weapons/tf_armoury.{h,cpp}` | last row `{ 28, "weapon_p228", "P228" },	// P15ca.13: [RGD] weapons.h:109 ARMOURY_P228 = 28; appended so At( 0..26 ) keep their indices`; header numbering comment |
| `server/entities/armoury_entity.cpp` | header comment `28 -> weapon_p228 (P228)` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 48:` in the pistol flash row (10) |
| `game_shared/weapons/tf_muzzle_flash.cpp` | **only if measured too large (D18)**: `{ 48, <scale> }` in `kWeaponScales` before the `{ 0, 0 }` end row |
| `game_shared/bot/tf_bot_loadout.cpp`, `game_shared/npc/*`, `game_shared/tf_vip_rules.cpp`, `tf_speed.*`, `tf_map_filter.*` | **no change** (D19, D21; speed from `WeightKg()`; `weapon_p228` and `ammo_357sig` are not HL classes, never filtered) |
| `TACTICAL_FORCE.md` | a "SIG P228 (P15ca.13)" section (section 1 values with sources, the ammo id 13 decision, sounds D15 / D16, HUD D14, armoury 28, reserve 39 / 52); the armoury section gains **28 P228**; the id list gains 48; the ammo id list gains 13 `357sig` and "14, 15 free" |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_p228.json` (new) | `{ "version": 1, "class": "weapon_p228", "ground": { "origin": [...], "angles": [...] } }` (D20) |
| `content/tactical-force/sprites/weapon_p228.txt` (new) | the `weapon_elite.txt` layout: `weapon` / `weapon_s` `weapons/p228/select_p228` / `select-active_p228` cell `0 90 170 45`; ammo `ammo/357sig/hud_357sig 120 72 24 24`; the crosshair rows (320 and 640) |
| `content/tactical-force/events/p228.sc` (new) | the one-line comment script (the `berettam9.sc` pattern) |
| `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept**, checked with `file`) | line 3: "items 19, 20, 21, 22, 23, 24, 25, 26, 27, **28** and 29 were added"; kept list: "... 27 Five Seven (weapon_fiveseven, P15bl.1), **28 P228 (weapon_p228, P15ca.13)**, 29 Desert Eagle ..."; armoury `item(choices)`: `28: "weapon_p228 (CS P228) [TF]"` between 27 and 29; `game_player_equip` key `weapon_p228 (choices) : "Give P228 [TF]"` (was "Give P-228 (357sig Calibre)"); `ammo_357sig` key unchanged (D22) |
| `scripts/import-dev-assets.bat` | below |
| `README.md` | a `weapon_p228` paragraph after the Beretta's (CS class, Secondary position 8, Semi, 13 + 1, new .357 SIG limit 52, 13 + 39 when new, box 13, damage 32 / 0.8 / 4096, 0.15 s, kick, CS spread and accuracy, ~1.0 kg, armoury 28, cost 2, bots never, `call :skin p228`, sounds from `build_p228\sound`, 13 files); the armoury paragraph gains "28 the P228" and "P228 39" in the reserve list; the `TF_SKINS_DIR` row gains "and the pinned P228 sounds in `build_p228\sound\weapons\p228` (P15ca.13)" (and its stale "Never ... `raw\`" becomes "`raw\` only through `:skinsound` lines"); D23 fix |

**`scripts/import-dev-assets.bat`:** header line 2 weapon list gains "P228"; the `TF_SKINS_DIR` rem line gains "and the P228 sounds of build_p228\sound\weapons\p228 (pinned rows, P15ca.13)"; the `:skin` comment gains the same exception; an **all-or-nothing P228 block** after the Beretta M9 block (`set P=%TF_SKINS_DIR%\build_p228\sound\weapons\p228`), `:check` all 13 sources first, one skip line `P228 skipped: a source is missing or differs; no P228 file installed`; `call :skin p228` after `call :skin serbu-shorty` with a dated comment; exit-code text "the P228 files (13, P15ca.13: 9 weapon files and 4 .357 SIG ammo files)" and the totals **392 -> 405** (the developer recounts, including the stale "not counted in 377" mentions); D23 fix.

| Source | Destination | Helper | SHA-256 (read 2026-12-19) |
|---|---|---|---|
| `%P%\p228.wav` | `sound\weapons\p228\p228.wav` | `:row` | `f1b535022f3ec5ba0a72e6e7978cb8a13ba5a504b1903db8f4fbf426a295b33e` |
| `%P%\p228_slideback.wav` | `sound\weapons\p228\p228_slideback.wav` | `:row` | `3b9d1bb3652d3be08f80a2bebdce9fbaa86e34c7e9687b5b4ae5789289bb2024` |
| `%P%\p228_slideforward.wav` | `sound\weapons\p228\p228_slideforward.wav` | `:row` | `da8b43817d54f5995f30df4e02c62dcf4e6be10d582ffcdad3364f2ead95994c` |
| `%P%\p228_clipout.wav` | `sound\weapons\p228\p228_clipout.wav` | `:row` | `cc6440b7eb2a5882a1182b93fddbc07e2d5b559149bf8ee531ee48e4445274b9` |
| `%P%\p228_clipin.wav` | `sound\weapons\p228\p228_clipin.wav` | `:row` | `cd31f494b5bb6bda3c1d32701587873e13d13374d3ea8b62a5a0bfdeda061805` |
| `%P%\p228_sliderelease.wav` | `sound\weapons\p228\p228_sliderelease.wav` | `:row` | `b22ce0997af90bfa5b11041f5c9244a059d94e12800d4d7c9e6c7daf79e145fa` |
| `%CS%\sound\weapons\dryfire_pistol.wav` | `sound\weapons\p228\dryfire_p228.wav` | `:row` | `343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d` (existing pin) |
| `%CS%\sprites\640hud12.spr` | `sprites\weapons\p228\select_p228.spr` | `:row` | `0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5` (existing pin) |
| `%CS%\sprites\640hud13.spr` | `sprites\weapons\p228\select-active_p228.spr` | `:row` | `185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a` (existing pin) |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\357sig\hud_357sig.spr` | `:row` | `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` (existing pin) |
| `%CS%\models\pshell.mdl` | `models\ammo\357sig\shell_357sig.mdl` | `:row` | `5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc` (existing pin) |
| `%AMMO%\w_9mmclip.mdl` | `models\ammo\357sig\w_357sig.mdl` | `:row` | `2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1` (existing pin) |
| `%AMMO%\w_9mmclipt.mdl` | `models\ammo\357sig\w_357sigT.mdl` | `:row` | `18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d` (existing pin) |

The raw folder and `copy_sounds.py` are never read or run by the script. Note for the main checkout: the human's `copy_sounds.py` already wrote the same 7 prepared sounds into `D:\big-projects\hl\dist\x64\tactical-force\sound\weapons\p228\`; nothing in this task deletes them.

## 5. Environment variables

None new. The P228 sounds hang off the existing optional `TF_SKINS_DIR` (default `D:\big-projects\tactical-force\skins`), read by `scripts\import-dev-assets.bat` as data only, every file pinned. Existing, unchanged: `CS_ROOT`, `HL_ROOT`. Evidence runs keep `TF_LOADOUT_DIR` (scratch), `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`. None is a secret.

## 6. Database / API

None (no database, no HTTP API). No new network message (existing `weapon_data_t` fields; ammo id 13 travels in the existing `AmmoX` byte). The loadout wire gains one token (`p228`), format and version unchanged.

## 7. Files to create / change

Fork, **8 new**: `game_shared/weapons/p228.{h,cpp}`, `server/weapons/weapon_p228.{h,cpp}`, `server/entities/ammo_357sig.{h,cpp}`, `client/events/p228_fire_event.{h,cpp}` (picked up where the Beretta / `ammo_50ae` files are; the developer checks the CMake lists).
Fork, **17 changed** (+1 conditional): `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`, `game_shared/weapons/tf_ammo.{h,cpp}`, `game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_occlusion}.cpp`, `game_shared/weapons/tf_armoury.{h,cpp}`, `game_shared/tf_loadout_choice.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `TACTICAL_FORCE.md`; `game_shared/weapons/tf_muzzle_flash.cpp` only under D18; plus the self-test files of section 8.
hl, **3 new**: `content/tactical-force/data/weapons/weapon_p228.json`, `content/tactical-force/sprites/weapon_p228.txt`, `content/tactical-force/events/p228.sc`; **4 changed**: the FGD, `scripts/import-dev-assets.bat`, `README.md`, the gitlink; plus this folder, its `evidence/` and `../p15ca-execution.md`.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestP228` (`client/tf_weapons_selftest.cpp`, the `TestBerettaM9` pattern) | constants (13, 13, 39, 32, 0.8, 4096, 0.15, 0.2, `357sig`, chamber true, ejects, weight 5 / 1.0 kg, punch -2, acc 0.6 / 0.9 / 0.325 / 0.3); registry row (`p228` / `weapon_p228` / 48 / "P228" / Pistol / `kSemiOnly` / named / p_ / `onehanded`), `Resolve( "weapon_p228" )`, `Resolve( "p228" )`, `FindById( 48 )`; **ammo row** `ById( 13 ) == ByName( "357sig" )`, max 52, box 13, `ammo_357sig`, ".357 SIG", CS name `357SIG`, pick-up model `models/ammo/357sig/w_357sig.mdl`, sound, not a grenade, not on the map filter; `ById( 14 )`, `ById( 15 )` still null; bullet row appended after `BULLET_PLAYER_9MM_BERETTAM9`, the Beretta row unchanged (40 / 0.75 / 8192); damage 32 / 28 / 25 / 20 / 16 at 0 / 250 / 500 / 1000 / 1500 u, 5 at 4096, head x4 = 128; `BulletForWeapon( 48 )` = `{ BULLET_PLAYER_357SIG_P228, 1 }`; `DefaultCarryFor` 39 and `ForNewWeapon( 13, 39, 0, 52 )` = 13 + 39, `ForNewWeapon( 13, 39, 30, 52 )` adds 22 (capped), `( 13, 39, 52, 52 )` adds 0; `GetItemInfo` slot 1 / position 8 / MaxClip 13 / weight 5 / SELECTONEMPTY / `iItemSlot() 2` / `357sig` / `iMaxAmmo1 == 52`; asset names (`TF_AMMO_SHELL( P228_AMMO )` = `models/ammo/357sig/shell_357sig.mdl`, fire / dry sound paths, no `w_`); armoury `Find( 28 )` -> `weapon_p228`, `At( 27 )`, `Count() == 28`, `At( 26 ).item == 26`, `ModelFor` = the p_ model; `ArmouryMode == kSemi`; catalogue `p228` in Secondary, cost 2, display "P228"; not banned on as_; path macros < 64 chars; occlusion flash 10; not in `tf_weapon_data::Targets`, in `GroundTargets` |
| `TestP228Context` (`client/tf_trigger_selftest.cpp`, the `TestBerettaM9Context` sim) | default sustained values; T refused; one round per pull at >= 0.15 s; held trigger fires once; last round plays `shoot_empty`, next press one dry click (0.2 s); every chamber branch (7 -> 14, 13 -> 14, 14 refused, 0 -> 13, 7 with 1 reserve -> 8, no reserve refused); reserve from `357sig`; first deploy waits `draw_initial`, second `draw`, empty `draw_empty`; punch -2 per shot; accuracy reset to 0.9 on deploy and reload; ItemInfo (the Desert Eagle check at `:3484` pattern) |
| `TestP228Profile` (`client/tf_accuracy_selftest.cpp`) | Pistol kind; rest spread `0.15 x 0.1` standing, `0.075 x 0.1` ducking, `0.255 x 0.1` moving, `1.5 x 0.1` air; two shots 0.1 s apart lower accuracy by `( 0.325 - 0.1 ) x 0.3`; clamp at 0.6 and 0.9; `SustainedFor( 48 )` = defaults |
| `TestP228NamedSet` (`client/tf_weapon_anim_selftest.cpp`) | `UsesNamedAnims()`; every `FallbackAnimLength` role equals the section-3 table; the installed model's lengths within 1 ms (SKIP when not installed) |
| `TestInstalledViewModelProfiles` (`client/tf_viewmodel_style_selftest.cpp`) | pinned list gains **`{ "p228", 74.0f, 1.0f }`**: the block is read from the installed model and no skinned vertex (bone-weighted, `tf_back_fit::SkinFrame` with `poseToBone`) of the 11 sequences is nearer than 1.5 u; SKIP when not installed |
| `TestMuzzleFlash` | row `{ WEAPON_P228, 11, 1 }`; the scale row only under D18 |
| `TestLoadoutCosts` (`client/tf_loadout_selftest.cpp`) | `{ "p228", 2 }` joins the human's table |
| `tf_test_loadout` stage **`p228`** (`server/tf_loadout_test.cpp`, SP and MP rules; added to the usage line) | wire `3,ak47,p228,knife,,,,,` -> spawn holds `weapon_p228` 13 and .357 SIG **52** (`TopUpReserve`), no USP; a wire with `p228` in Primary -> `wrong-slot` reject; points: AWP (6) + `p228` (2) + M61 x 1 (2) = 10 accepted, the same with 2 M61 (12) refused by the P15bv.5 budget |
| automatic | `TestMigratedModelsComplete` (not skipped once installed), `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, `TestBackWeapon` (a Pistol needs no row), `TestVipBanAgreement`, `TestChamberRule` (not an exception), `TestWeaponNames` (4 chars), the `tf_ammo` integrity loop (id 13 >= the new `kFirstTFAmmoId`, unique, `ammo_357sig` not filtered) |

### 8.2 Existing tests that must change (counts and list memberships only, approved in advance as relayed by the coordinator; lines at `tf-base-283`, re-listed by the developer; any failure that is not a count or a list membership: stop and report)

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:985, 2337, 2427, 2480, 2541, 2610, 2664, 2724, 3163` (every `tf_armoury::Count() == 27`) | `== 28` (messages too) |
| `client/tf_weapons_selftest.cpp:3159` (`TestArmoury` "others" loop) | `i != 28` joins the mapped list |
| `client/tf_weapons_selftest.cpp:657`, `:659` | `tf_ammo::Count()` 16 -> **17** (test build), 13 -> **14** (real); messages name .357 SIG |
| `client/tf_weapons_selftest.cpp:246`, `:655` | message text only: "ids in [13, 32)" and "15 -> nullptr (unused; 13 is .357 SIG since P15ca.13)"; the checks themselves are unchanged (`others[]` at `:228` keeps 15; 13 is not in it) |
| `client/tf_trigger_selftest.cpp:240`, `:2620` | `tf_weapon_registry::Count() == 35` -> `36` |
| `client/tf_loadout_selftest.cpp:80`, `:81`, `:302`, `:1017` | catalogue 31 -> 32 rows; Secondary 8 -> 9; filter All 32, Secondary 9; costs table 32 rows |
| `client/tf_weapons_selftest.cpp` one-context-per-weapon lists (`TestChamberRule` `all[]`, `TestGunBase`, `TestGunProperties`, `TestRateOfFireTable`, `TestSelectOnEmptyFlag`, `TestBackModelSingleSource`, the gun lists the Beretta joined) | `CP228WeaponContext` joins each (the no-chamber count is unchanged) |
| `client/tf_weapon_anim_selftest.cpp` (`TestNonMigratedUnchanged`) | `WEAPON_P228` joins the migrated list |
| `client/tf_player_anim_selftest.cpp` (hold rows, `TestHoldExtRegistry`) | `{ "P228", "onehanded", P228_RELOAD_TIME }`; the context joins |
| `client/tf_npc_selftest.cpp` (code -> hold list) | `{ "p228", "onehanded" }` |
| `client/tf_vip_selftest.cpp` (allowed list) | `"weapon_p228"` joins |
| `client/tf_bot_selftest.cpp` (never-for-bots list) | `weapon_p228` joins |
| `client/tf_viewmodel_style_selftest.cpp:296` | the pinned list gains `p228` (8.1) |
| `client/tf_weapons_selftest.cpp:4602` (override table) | only under D18: the check also expects the P228 row |

### 8.3 Model and sound checks (before the code)

Done in this design (section 3): 11 sequences with lengths and events, attachments 0 / 1, `target_view`, the `$keyvalues` block, bone weights, p_ idle / idle_empty, the 7 prepared sound formats and hashes, their raw sources. The developer re-reads them (and re-pins) if the human rebuilds before the implementation.

### 8.4 Evidence (worktree with its own `dist`, never `D:\big-projects\hl\dist\x64`; `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, test build `TF_EXPECT_KIND=test`, logs and small JPG screenshots in `evidence/`)

1. **Import:** the P228 block installs 13 files, `skin p228: v_p228.mdl copied (sha256 6b315b8c...)`, `p_p228.mdl copied (111baef7...)`; total line `405`.
2. **Self-tests** green (the new ones not skipped; `TestInstalledViewModelProfiles` passes for `p228` in a map).
3. **SP** `de_dust2_cz`, scratch profile Primary `ak47`, Secondary `p228`: key 2 draws it with `draw_initial` (slide back / forward heard), no `S_LoadSound` warning; screenshots: idle (CS:S fov 74 look, nothing clipped), a tilted draw and reload, a shot (flash on the muzzle; size beside the Glock 18 / USP, D18; shell from the port, offsets tuned), `idle_empty` after the last round, third person standing and crouched (`onehanded`). Semi: 5 pulls = 5 `TFSHOT` lines >= 0.15 s apart; holding fires once; T refused. Empty -> `shoot_empty`, one dry click. Reload 14 and 13. Damage: the hit log on an NPC at about 250 u reads 28 (body, before armour). Reserve: spawn shows .357 SIG 52; `give p228` on an empty pool gives 13 + 39; an `ammo_357sig` box (`give ammo_357sig`) adds 13 and stays at 52. Drop (G) with the AK carried -> the AK is selected; pick up again; the dropped P228 lies on its ground row; touching it while the USP is held is refused.
4. **MP** `+maxplayers 4`, a second client (`TF_INSTANCE`) and bots (`tf_mode classic`): the same on the host; the client sees the hold, hears the shot and sees the dropped p_ model; `TFBOT loadout-secondary` lines never name `weapon_p228`.
5. **Armoury and map entity (SP and MP):** `tf_dev_armoury 28` gives the P228 in Semi; with the USP held it refuses and stays; a `game_player_equip` with key `weapon_p228` (or `give weapon_p228`) gives it.
6. **fy_ / as_:** melee-only spawn on `fy_dust_c11` (`tf_dev_melee_only 0` for the full-loadout check); `as_oilrig` non-VIP keeps it.
7. **Points:** the menu shows "P228" with 2 points in the Secondary list; the `p228` stage of `tf_test_loadout` passes in SP and MP.
8. **Ground fit:** standing view and close side view, beside the Beretta M9's, for the human's approval.
9. **Real-build smoke run** (`scripts\smoke-map.bat`, quiet `engine.log`) SP and MP in the worktree: spawn with it, fire, reload, drop / pick up; no `Host_Error`.

## 9. Done when

The P228 is chosen from the loadout (2 points), given at spawn, found as `weapon_p228` (map entity, `game_player_equip`, armoury item 28), dropped / picked / lies on the floor, and fires with the section-1 numbers in SP and MP, 13 + 1 from the new .357 SIG pool (52; 13 + 39 when new; `ammo_357sig` boxes of 13); every self-test passes; test and real builds succeed; evidence in `evidence/`; FGD (CRLF), data file, sprite txt, event script and import lines in the hl PR; nothing third-party committed; every CLAUDE.md new-weapon rule met (named set, chamber, sustained defaults, catalogue row with cost, `BulletForWeapon` row, FGD, ground row and no back row, `call :skin p228`, no `w_`, real-unit speed, SP/MP parity, P15bu.1 block pinned in `TestInstalledViewModelProfiles`, not on the as_ ban list by rule).

## 10. Recorded, not blocking

**R1** The CS:S model's `draw` lasts 1.0 s and `draw_initial` 1.43 s (the Beretta's are 0.67 / 1.07): as built; draw times come from the model. **R2** `shoot` runs at 18 fps (0.5 s) and `shoot_empty` at 23 fps (0.39 s): firing never waits for them (the 0.15 s cycle gates the next round). **R3** The baked sound names `p228_<role>.wav` put the code before the role (the convention says `<role>_<code>.wav`); accepted as for every model with baked paths. **R4** The Beretta M9 and the P228 share one HUD select cell (D14). **R5** Ammo id 13 moves `kFirstTFAmmoId`; the next two ammo types take 14 and 15, after which a new type needs `MAX_AMMO_SLOTS` widened or a dev grenade count moved (a later task).
