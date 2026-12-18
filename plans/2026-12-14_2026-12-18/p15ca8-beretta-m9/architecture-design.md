# P15ca.8: Beretta M9 (single pistol, 15 + 1, CS Elites damage x 1.1, 9 mm) behind `weapon_elite`, Secondary slot, armoury item 26: architecture design

- **Task:** P15ca.8 (`plans/2026-12-14_2026-12-18/p15ca8-beretta-m9/`). Feature: F15ca.8 (not yet in `features.md`; `description.txt` written by the architect from the human's final words, as P15ca.1).
- **Depends on:** none open. Builds on done work: **P15bw.1** (the Glock 18: the CS:S pistol template, the 9 mm pool of 90), **P15bl.1** (the Five-seveN: the newest *added* pistol, the all-or-nothing sound block with `:convert`), P15bu.1 (view-model block), P15bv.5 (`Choice::cost`), P15ba.8 (`BulletForWeapon`), P15bn.1 (Secondary = `WeaponClass::Pistol`), P13p (p_ as world model), P11f / P15v (chamber), P15p / P15u / P15r (named set, `target_view`).
- **Next task on the same files:** P15ca.9 (Serbu). Order, branches and tags: `../p15ca-execution.md` section "P15ca.8 / P15ca.9".
- **Branches:** fork `redplane/PrimeXT` **`tf/p15ca8-beretta-m9`** from the latest tag (**`tf-base-277`** today), PR into `master`, tag `tf-base-N+1`; hl **`features/p15ca8-beretta-m9`** from `main` (gitlink, content, import script, README, CLAUDE.md untouched, this folder, evidence). No engine or mainui change. Own worktree and own `dist`.
- **Status: BLOCKED — awaiting human confirmation** of the routine existing-test changes in 8.2 (counts and one-context-per-weapon lists grow by one weapon; no expectation of an existing weapon changes) and of the defaults D6 (cycle 0.15 s) and D13 (HUD icon). Nothing else is open; the developer can start the moment the human says yes.
- **Author:** architect agent, 2026-12-18. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_elite`** (human: the CS class; a CS map's `weapon_elite`, the `game_player_equip` key `weapon_elite` and armoury item 26 give it with no alias). Asset code **`beretta-m9`** (the human's folder and files `build_beretta-m9\{v,p}_beretta-m9.mdl`; class != `weapon_` + code, the accepted P15ca.1 `weapon_aug` / `aug-a3` precedent). Wire token **`elite`** (the class without `weapon_`, as `aug`). Display name **"Beretta M9"**, HUD name **"BERETTA M9"** (10 chars, A-Z 0-9 space). Fire event `berettam9` (`events/berettam9.sc`). Files `game_shared/weapons/beretta_m9.{h,cpp}` (the `aug_a3`, `hk_usp` file pattern), `server/weapons/weapon_elite.{h,cpp}` (server files follow the class, as `weapon_aug`), `client/events/berettam9_fire_event.{h,cpp}`; classes `CBerettaM9WeaponContext`, `CBerettaM9`, `CBerettaM9FireEvent`; macro prefix **`BERETTAM9_`** (none in the fork, checked). Import line `call :skin beretta-m9` (folder name = code). | human (class, code) / architect |
| D2 | `weapon_elite` today | **Absent from the fork at `tf-base-277`** (grep: no class, no `LINK_ENTITY_TO_CLASS`, no map-filter row, no armoury row; only the FGD's CS `game_player_equip` key "Give Beretta Elites (9mm Calibre)"). So a CS map's `weapon_elite` entity spawns nothing today and armoury item 26 is removed at map load as an unmapped item. This task **adds** the class; nothing is renamed, migrated or removed. No loadout profile can hold `weapon_elite` today (no catalogue row), so no retired-name row is needed. | architect (checked) |
| D3 | Weapon id | **`WEAPON_BERETTAM9 46`**: the next free id after the Five-seveN's 45 (6-bit `m_iId`; 59-63 are test-build dev weapons; back / ground tags 1..63). The CS id of the Elites (10) is in the HL range TF never reuses. | architect |
| D4 | Slot / HUD | **Secondary** (`iSlot 1`, key 2, `iItemSlot() 2`), **position 6** (USP 0, Colt Python 1, Glock 18 2, Desert Eagle 3, Five-seveN 4, TMP 5), `ITEM_FLAG_SELECTONEMPTY`, `iWeight 5` ([RGD] `weapontype.h:227` `ELITE_WEIGHT 5`). `WeaponClass::Pistol`, hold **`onehanded`** (one gun: not the CS `dualpistols`). One secondary at a time (P11d). | CS / architect |
| D5 | Damage (human) | **`BERETTAM9_DAMAGE 40`**: CS `ELITE_DAMAGE 36` ([RGD] `weapons.h:1810`) x 1.1 = 39.6, rounded to the nearest integer (`BulletDef::baseDamage` is an `int`; the P15bw.1 precedent rounded 27.5 to 28). Range modifier **0.75** ([RGD] `weapons.h:1811`), distance **8192** ([RGD] `wpn_elite.cpp:179`). Over distance (CS `damage x 0.75^(d / 500)`, truncated, `tf_ballistics::DamageAtDistance`): **40 / 34 / 30 / 22 / 16** at 0 / 250 / 500 / 1000 / 1500 u; head x4 **160**. New bullet enum value **`BULLET_PLAYER_9MM_BERETTAM9` appended** after `BULLET_PLAYER_57MM_FIVESEVEN` (older values keep their numbers). | human / CS |
| D6 | Fire, cycle (default, human to confirm) | `tf_trigger::kSemiOnly` (CS `wpn_elite.cpp:108` `if( ++m_iShotsFired > 1 ) return;`), `SecondaryAttack()` empty. **Cycle 0.15 s**: the CS Elites fire 0.2 - 0.125 = 0.075 s between rounds but alternate two guns ([RGD] `:105`), so each gun fires every 2 x 0.075 = **0.15 s**, which is also the TF Glock 18 / Five-seveN cycle. Dry click 0.2 s ([RGD] `:136`). Kick `AddPlayerPunchangle( -2, 0, 0 )` ([RGD] `:206` `punchangle.x -= 2`). Report `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH` ([RGD] `:150-155`). The CS `vecSrc -/+ v_right * 5` left / right gun offset is **not** ported (one gun, the normal gun position). | CS / architect |
| D7 | Accuracy profile | New `tf_accuracy` profile **`kBerettaM9`** (Pistol kind) = the CS Elites numbers of one gun: spread air **1.3**, moving **0.175**, ducking **0.08**, standing **0.1**, each x (1 - accuracy) ([RGD] `:76-91`); accuracy max **0.88** (Spawn, Deploy, Reload: `:13`, `:64`, `:220`), min **0.55**, per shot `acc -= ( 0.325 - dt ) x 0.275` ([RGD] `:117-126`). Secondary = primary. | CS |
| D8 | Ammo and reserve (backpack, human asked to state it) | The existing **`9mm`** row (`tf_ammo` id 24, max carry **90**, shared with the Glock 18, MP5, TMP; human 2026-12-16 "make 90 for all"). `BERETTAM9_DEFAULT_GIVE 15`, **`BERETTAM9_DEFAULT_CARRY 90`** (= `GLOCK18_DEFAULT_CARRY`): a new Beretta on an empty pool brings 15 + 90; with a Glock / MP5 / TMP already carried the pool never passes 90; a loadout spawn tops the pool up to 90 (`tf_loadout_server::TopUpReserve`); a 9 mm box stops at 90; armoury item 26 refuses at the cap. No new code path: every path reads the ammo row. Shell `TF_AMMO_SHELL( "9mm" )` (the 9 mm ammo block of P15bw.1). | human (9 mm) / architect (90) |
| D9 | Magazine, chamber | `BERETTAM9_MAX_CLIP 15` (human; CS Elites 30 = two magazines of 15, [RGD] `weapontype.h:196`), **`BERETTAM9_CHAMBER true`**: 16 after a reload with a round left, 15 from empty. | human |
| D10 | Sustained accuracy, RPM | The **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row; drop 1 %, min 70 %, 1.5 s / 1.2 s crouched). No rate-of-fire range (0 / 0). | CLAUDE.md |
| D11 | Weight | `BERETTAM9_WEIGHT_KG 1.1f` (Beretta M9 0.95 kg with an empty magazine + 15 rounds of 9 mm about 0.18 kg); `tf_speed::PenaltyFromWeight` gives about 4.1 u/s, **~143.4 u/s** in hand (the developer logs the exact value). The CS 250 is never used. | architect |
| D12 | Armoury (human) | CS item **26** (`ARMOURY_ELITE`, [RGD] `weapons.h:107`, the enum starts at `ARMOURY_MP5NAVY` = 0 on `:81`; local copy `.tools\p10a\weapons.h`). New row `{ 26, "weapon_elite", "Elites" }` **appended** (index 26, after the Five-seveN) so `At( 0..25 )` keep their indices; `Count()` 26 -> **27**. Item 26 is not one of the unmapped probes (16, 30, 99, 102). | human / CS |
| D13 | HUD icons (default, human to confirm) | The CS Elites icon shows **two** pistols, wrong for one gun. Default: the CS **P228** cell (one pistol, the closest silhouette to a Beretta): `640hud12.spr` / `640hud13.spr` cell `0 90 170 45` ([CS] `sprites\weapon_p228.txt`) -> `sprites\weapons\beretta-m9\select_beretta-m9.spr` / `select-active_beretta-m9.spr`. Alternative if the human prefers the CS item's own icon: `640hud14` / `640hud15` cell `0 90 170 45` ([CS] `weapon_elite.txt`). Ammo icon `ammo/9mm/hud_9mm 48 72 24 24` (the Glock 18's). `content/tactical-force/sprites/weapon_elite.txt`. | architect |
| D14 | Sounds | New env var **`TF_BERETTAM9_SOUND_DIR`** (default `%USERPROFILE%\Downloads\335_glock_2\sound\weapons\glock`: the folder the human named) and an **all-or-nothing Beretta block** (4.3). The model plays its baked paths `weapons/beretta-m9/beretta-m9_{slideback,slideforward,magout,magin,sliderelease}.wav` (the human renamed them; they follow the code folder, an accepted `<code>_<role>` order as the Galil / Five-seveN baked names). Source files are the download's originals (pinned): `magin.wav` is 16-bit 44.1 kHz **stereo**, so it goes through `:convert` (the human's own mono copy in `build_beretta-m9\sound` was made with another tool and differs; the import reads only the download, D14a); the other five are 16-bit 22.05 kHz mono plain rows; the download's `glock18-1.wav` (mono, the same bytes as the human's `beretta-m9.wav`, SHA-256 checked) is the fire sound `sound\weapons\beretta-m9\beretta-m9.wav`. Dry click: CS `dryfire_pistol.wav` -> `sound\weapons\beretta-m9\dryfire_beretta-m9.wav`. No existing row writes under `beretta-m9` (checked). | human (source) / architect |
| D14a | Why not the skins `sound` folder | `:skin` reads exactly the two `.mdl` files of a build folder (its documented rule); every other sound block pins a download. Reading the download keeps that rule; the result is the same sounds under the same names. If the human wants his own mono `magin` byte for byte, Q3. | architect |
| D15 | Muzzle flash, shell | The v_ model's `shoot` / `shoot_empty` fire 5001 option **11** (sprite 1, as the Glock 18 / Five-seveN); `TestMuzzleFlash` row `{ WEAPON_BERETTAM9, 11, 1 }`; occlusion flash: `case 46` joins the pistol row (10) in `tf_occlusion.cpp`. Attachment 0 = `silencer_mount` (0, 0, 0), attachment 1 = `glock18` (-0.3, -1.5, 1.6) shell port (R1). Shell offsets `BERETTAM9_SHELL_{UP,FORWARD,RIGHT}` start from the Glock 18's (-8, 10, 6) (the same CS:S Glock rig) and are tuned by eye on a shot screenshot. | architect |
| D16 | Bots | No change: bots roll the HK USP or the TMP as secondary (`tf_bot_loadout::RollSecondary`) and never pick up a pistol (`ShouldPickUp` refuses `kClassPistol`). MP only. | existing |
| D17 | Ground / back | No back row (Secondary; `WeaponClass::Pistol` keeps it out of `tf_weapon_data::Targets`). `content/tactical-force/data/weapons/weapon_elite.json` with a **`ground` row only**, started with `tf_dev_groundweapon_start beretta-m9 save`, tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged on screenshots (standing view, close side view) side by side with the Glock 18's. | CLAUDE.md |
| D18 | as_ / fy_ | A pistol: never on the as_ ban list (`TestVipBanAgreement` unchanged in rule; the allowed list in `tf_vip_selftest` gains it). fy_ / aim_: melee-only spawn, armoury 26 still gives it. | existing |

## 1. The CS 1.6 Elites, verified (ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`, read only)

Sources: `regamedll/dlls/wpn_shared/wpn_elite.cpp` (SHA-256 `073d2d70...`) and `regamedll/dlls/weapontype.h` (`518d83f6...`) fetched read-only on 2026-12-18 into the architect's scratch folder; `weapons.h` from the local `D:\big-projects\hl\.tools\p10a\weapons.h` (lines 1808-1811, 107). The developer re-fetches them read-only if a line is in doubt.

| Value | Source | TF |
|---|---|---|
| Damage 36 | `weapons.h:1810` | **40** (x 1.1, D5) |
| Range modifier 0.75 | `weapons.h:1811` | 0.75 |
| Distance 8192, penetration 1, `BULLET_PLAYER_9MM` | `wpn_elite.cpp:178-179`, `:190-191` | 8192; own TF bullet row (D5); no wall penetration in TF |
| Spread air 1.3 / moving 0.175 / ducking 0.08 / standing 0.1, x (1 - acc) | `:76-91` | profile `kBerettaM9` (D7) |
| Cycle 0.2 - 0.125 = 0.075 s, two guns alternating | `:102-106`, `:172-195` | **0.15 s for one gun** (D6, Q1) |
| Semi only | `:108` | `kSemiOnly` |
| Accuracy 0.88 at rest; per shot `-= ( 0.325 - dt ) x 0.275`, clamp [0.55, 0.88]; reset on deploy and reload | `:13`, `:64`, `:115-127`, `:220` | profile (D7) |
| Dry fire 0.2 s | `:131-137` | `BERETTAM9_DRY_DELAY 0.2f` |
| Kick 2 degrees up | `:203-207` | `BERETTAM9_PUNCH_X -2.0f` |
| Report / flash | `:150-155` | same |
| Magazine 30, give 30 | `weapontype.h:196`, `:166` | **15** (+1), give 15 (human) |
| 9 mm carry 120 | `weapontype.h:252`; `wpn_elite.cpp:49` | **90** (the TF `9mm` row, D8) |
| Weight 5, slot 1, position 5 | `weapontype.h:227`; `wpn_elite.cpp:53-57` | weight 5; TF position 6 (D4) |
| Hold `dualpistols` | `:71` | **`onehanded`** (one gun) |
| Reload 4.5 s | `weapons.h:1809` | fallback / NPC / third-person only; the model's lengths are used |
| Max speed 250 | `weapons.h:1808` | never used (D11) |
| Armoury item 26 | `weapons.h:81-107` (`ARMOURY_ELITE` is the 27th enumerator) | D12 |

Differences from CS, each a human or TF rule: one gun (no alternation, no left / right offset, `onehanded`), 15 + 1, damage x 1.1, the 9 mm limit 90, the 0.15 s per-gun cycle, the sustained-accuracy defaults, real-weight speed, SELECTONEMPTY.

## 2. Behaviour

| Property | Value |
|---|---|
| Slot / HUD | Secondary, key 2, `iSlot 1`, `iPosition 6`, `iItemSlot() 2`, SELECTONEMPTY, `iWeight 5` |
| Magazine / give / reserve | 15 (+1 after a reload with a round left; 15 from empty) / 15 / 90 of `9mm` (max 90, shared with Glock 18, MP5, TMP) |
| Fire | Semi only, 0.15 s cycle; damage 40, range modifier 0.75, distance 8192, one hit per round |
| Spread | `kBerettaM9`: air 1.3, move 0.175, duck 0.08, stand 0.1 (x (1 - accuracy)); accMin 0.55, accMax 0.88, window 0.325, rate 0.275 |
| Kick | `AddPlayerPunchangle( -2, 0, 0 )` per shot (server and client prediction) |
| Sustained accuracy | defaults (1 % per round, min 70 %, stable 1.5 s / 1.2 s crouched, paused while moving) |
| Dry fire | one click per press, 0.2 s, `weapons/beretta-m9/dryfire_beretta-m9.wav` |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`); fallbacks only when the model cannot be read; `target_view` tilt automatic (draw 4.83, draw_initial 5.00, reload 5.00, holster 3.29 degrees) |
| Third person | hold `onehanded`, class Pistol; the human's p_ model; lies on the floor with its ground row |
| Report / flash | `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH`; v_ event 5001 option 11; occlusion flash 10 |
| Shells | from v_ attachment 1, `TF_AMMO_SHELL( "9mm" )`, offsets start at the Glock 18's, tuned by eye |
| Speed | ~143.4 u/s in hand (1.1 kg) |

SP / MP: shared weapon-context and table code; loadout, armoury, `game_player_equip`, drop and pick-up paths are shared (P14z, P15aq.1).

## 3. The human's models (read 2026-12-18 from `D:\big-projects\tactical-force\skins\build_beretta-m9`, read only: `check_mdl.log`, `p_check_mdl.log`, `v_beretta-m9.qc`, `v_compile.log`)

`v_beretta-m9.mdl` (1 154 248 bytes, SHA-256 `1fd84b3b68a516b6...`, pxstudiomdl tf-base-1 amd64, 45 bones, **bone-weighted**, textures `slide.bmp`, `frame.bmp`, `v_hands.bmp`; `keyvalues 80 bytes` in `v_compile.log`, the QC's block is `cstrike_source` / fov 74 / znear 1):

| idx | Sequence | fps | frames | length (n-1)/fps | events |
|---|---|---|---|---|---|
| 0, 1 | idle / idle_empty | 30 | 79 | loop | - |
| 2 | draw | 30 | 21 | 0.6667 | - |
| 3 | draw_initial | 30 | 33 | 1.0667 | 11 `beretta-m9_slideback`, 18 `beretta-m9_slideforward` |
| 4 | draw_empty | 30 | 21 | 0.6667 | - |
| 5 | shoot | **25** | 19 | 0.72 | 0: 5001 "11" |
| 6 | shoot_empty | 30 | 19 | 0.6 | 0: 5001 "11" (slide locks back) |
| 7 | reload | 30 | 67 | 2.2 | 11 `beretta-m9_magout`, 43 `beretta-m9_magin` |
| 8 | reload_empty | 30 | 79 | 2.6 | 11 magout, 43 magin, 59 `beretta-m9_sliderelease` |
| 9, 10 | holster / holster_empty | 30 | 14 | 0.4333 | - |

Exactly the named 11-animation set; a `target_view` bone (bone 6) so the P15r tilt applies with no code. Attachments: 0 `silencer_mount` (0, 0, 0), 1 `glock18` (-0.3, -1.5, 1.6), 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`. Kept at the CS:S position, never hand-moved.
`p_beretta-m9.mdl` (747 756 bytes, SHA-256 `ac08c4fd4712fce3...`, 16 bones on the CS `Bip01` chain, gun bone `glock18` under `Bip01 R Hand`, **not** bone-weighted): `idle`, `idle_empty` (1 frame each). Also the world model (P13p).
Hashes are for the evidence only; the `:skin` row is not pinned (the human may rebuild).

## 4. Contract

### 4.1 `game_shared/weapons/beretta_m9.h` (new; template `glock18.h` / `fiveseven.h`)

```cpp
#define WEAPON_BERETTAM9		46	// the next free id after the Five-seveN's 45 (6-bit m_iId; 59-63 are test-build dev weapons)
#define BERETTAM9_CODE			"beretta-m9"	// models/weapons/beretta-m9/{v,p}_beretta-m9.mdl; skins folder build_beretta-m9; the class is weapon_elite (human, D1)
#define BERETTAM9_CLASSNAME		weapon_elite
#define BERETTAM9_P_MODEL		TF_WEAPON_MODEL( BERETTAM9_CODE, "p" )	// the one source of the p_ model
#define BERETTAM9_HOLD_EXT		"onehanded"	// one gun ([RGD] wpn_elite.cpp:71 dualpistols is not used)
#define BERETTAM9_MAX_CLIP		15	// [human] 2026-12-18 (CS Elites 30 = 2 x 15)
#define BERETTAM9_CHAMBER		true	// [human] 15 + 1
#define BERETTAM9_EJECTS_SHELLS		true
#define BERETTAM9_DEFAULT_GIVE		15
#define BERETTAM9_DEFAULT_CARRY		90	// = the 9mm carry limit 90 (human 2026-12-16 "make 90 for all"), as GLOCK18_DEFAULT_CARRY
#define BERETTAM9_AMMO			"9mm"
#define BERETTAM9_WEIGHT		5	// [RGD] weapontype.h:227
#define BERETTAM9_WEIGHT_KG		1.1f	// D11
#define BERETTAM9_DAMAGE		40	// [human] 2026-12-18: CS ELITE_DAMAGE 36 ([RGD] weapons.h:1810) x 1.1 = 39.6 -> 40
static_assert( BERETTAM9_DAMAGE == ( 36 * 11 + 5 ) / 10, "P15ca.8: the CS Elites damage x 1.1, rounded" );
#define BERETTAM9_RANGE_MODIFIER	0.75f	// [RGD] weapons.h:1811
#define BERETTAM9_DISTANCE		8192.0f	// [RGD] wpn_elite.cpp:179
#define BERETTAM9_CYCLE_TIME		0.15f	// D6: one gun of the CS pair fires every 2 x ( 0.2 - 0.125 ) s ([RGD] wpn_elite.cpp:105)
#define BERETTAM9_DRY_DELAY		0.2f	// [RGD] wpn_elite.cpp:136
#define BERETTAM9_RELOAD_TIME		4.5f	// [RGD] weapons.h:1809 (NPC / third-person fallback only)
#define BERETTAM9_PUNCH_X		-2.0f	// [RGD] wpn_elite.cpp:206
#define BERETTAM9_ACC_MIN		0.55f	// [RGD] wpn_elite.cpp:123
#define BERETTAM9_ACC_MAX		0.88f	// [RGD] wpn_elite.cpp:13, :64, :119, :220
#define BERETTAM9_ACC_WINDOW		0.325f	// [RGD] wpn_elite.cpp:117
#define BERETTAM9_ACC_RATE		0.275f
#define BERETTAM9_TRIGGER_MODES		tf_trigger::kSemiOnly
static_assert( tf_trigger::IsValidDef( BERETTAM9_TRIGGER_MODES ), "P15ca.8: the Beretta mode table is valid" );
// fallbacks = v_beretta-m9.qc (frames, fps), used only when the model cannot be read
#define BERETTAM9_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 21, 30.0f )	// 0.6667, also draw_empty
#define BERETTAM9_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 33, 30.0f )	// 1.0667
#define BERETTAM9_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 19, 25.0f )	// 0.72
#define BERETTAM9_SHOOT_EMPTY_ANIM_TIME		tf_shoot_anim::FrameLength( 19, 30.0f )	// 0.6
#define BERETTAM9_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 67, 30.0f )	// 2.2
#define BERETTAM9_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 79, 30.0f )	// 2.6
#define BERETTAM9_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 14, 30.0f )	// 0.4333, also holster_empty
#define BERETTAM9_NAMED_ANIMS		true	// the model plays weapons/beretta-m9/beretta-m9_{slideback,slideforward,magout,magin,sliderelease}.wav (baked)
#define BERETTAM9_LAST_SHOT_ANIM	-1
#define BERETTAM9_SHELL_UP		-8.0f	// start values (the Glock 18's: the same CS:S Glock rig), tuned by eye
#define BERETTAM9_SHELL_FORWARD		10.0f
#define BERETTAM9_SHELL_RIGHT		6.0f

class CBerettaM9WeaponContext : public CBasePlayerGun
{
public:
	CBerettaM9WeaponContext() = delete;
	CBerettaM9WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, BERETTAM9_CHAMBER, BERETTAM9_EJECTS_SHELLS, BERETTAM9_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "berettam9" event
	int iItemSlot() override { return 2; }
	int GetItemInfo( ItemInfo *p ) const override;		// slot 1, position 6, 9mm, MaxClip 15, weight 5, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( v_beretta-m9, BERETTAM9_P_MODEL, tf_weapon_anim::kFromSet, BERETTAM9_HOLD_EXT ); accuracy to ACC_MAX
	const char *PlayerWeaponModel() const override { return BERETTAM9_P_MODEL; }
	float WeightKg() const override { return BERETTAM9_WEIGHT_KG; }
	void PrimaryAttack() override;				// the Five-seveN body with these constants: dry click, ConsumeShotSpread, FireBullets( 1, ..., BERETTAM9_DISTANCE, spread, BULLET_PLAYER_9MM_BERETTAM9, seed ), SendNamedShootAnim( m_iClip == 0 ), AddPlayerPunchangle, event, cycle; TFSHOT lines
	void SecondaryAttack() override {}
	void Reload() override;					// DefaultReload( BERETTAM9_MAX_CLIP, tf_weapon_anim::kFromSet, BERETTAM9_RELOAD_TIME ); accuracy to ACC_MAX
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( BERETTAM9_CODE, "dryfire" )
	uint16_t m_usFireBerettaM9;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CBerettaM9WeaponContext> { static constexpr int32_t value = WEAPON_BERETTAM9; };
```

`beretta_m9.cpp` follows `fiveseven.cpp` line for line with these constants, each commented `[RGD] file:line` or `[human]` as in section 1.

### 4.2 Server, client, tables (fork)

| Where | Contract |
|---|---|
| `server/weapons/weapon_elite.{h,cpp}` (new) | `class CBerettaM9 : public CBasePlayerWeapon`, **`LINK_ENTITY_TO_CLASS( weapon_elite, CBerettaM9 )`**; Precache: v_, `BERETTAM9_P_MODEL`, `TF_AMMO_SHELL( "9mm" )`, `TF_WEAPON_FIRE_SOUND( BERETTAM9_CODE )`, the dry click, the five baked `weapons/beretta-m9/beretta-m9_{slideback,slideforward,magout,magin,sliderelease}.wav`, the event; no `w_` model |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_elite" )` after the Five-seveN |
| `client/weapon_predicting_context.cpp` | `case WEAPON_BERETTAM9:` creates `CBerettaM9WeaponContext` |
| `client/events/berettam9_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CBerettaM9FireEvent` (template `CFiveSevenFireEvent` / `CGlock18FireEvent`), `RegisterBerettaM9Events()` hooks `TF_WEAPON_EVENT( "berettam9" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_9MM_BERETTAM9, // Beretta M9 (P15ca.8): CS Elites damage 36 x 1.1 = 40, range modifier 0.75, distance 8192` **appended** after `BULLET_PLAYER_57MM_FIVESEVEN` |
| `game_shared/weapons/tf_ballistics.cpp` | def row `{ BULLET_PLAYER_9MM_BERETTAM9, BERETTAM9_DAMAGE, BERETTAM9_RANGE_MODIFIER, BERETTAM9_DISTANCE, "Beretta M9 9x19mm" }`; **`BulletForWeapon` row `{ WEAPON_BERETTAM9, BULLET_PLAYER_9MM_BERETTAM9, 1 }`** |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kBerettaM9 = { Pistol, { 1.3f, 0.175f, 0.08f, 0.1f }, { same }, BERETTAM9_ACC_MIN, BERETTAM9_ACC_MAX, BERETTAM9_ACC_WINDOW, BERETTAM9_ACC_RATE, 0,0,0,0,0,0, "Beretta M9" }` with the [RGD] comment; row `{ WEAPON_BERETTAM9, &kBerettaM9 }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_BERETTAM9, BERETTAM9_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | row appended after the Five-seveN: `{ BERETTAM9_CODE, "weapon_elite", WEAPON_BERETTAM9, "BERETTA M9", BERETTAM9_TRIGGER_MODES, WeaponClass::Pistol, BERETTAM9_P_MODEL, BERETTAM9_WEIGHT_KG, BERETTAM9_LAST_SHOT_ANIM, BERETTAM9_HOLD_EXT, BERETTAM9_NAMED_ANIMS },	// P15ca.8` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_elite", "elite", Slot::Secondary, "Beretta M9", 2 },	// P15ca.8 (human 2026-12-18: 2 points)` after `weapon_tmp` |
| `game_shared/weapons/tf_armoury.{h,cpp}` | last row `{ 26, "weapon_elite", "Elites" },	// P15ca.8: [RGD] weapons.h:107 ARMOURY_ELITE = 26 gives the Beretta M9 (human); appended so At( 0..25 ) keep their indices`; header numbering comment |
| `server/entities/armoury_entity.cpp` | header comment `26 -> weapon_elite (Beretta M9)` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 46:` in the pistol flash row (10) |
| `game_shared/bot/tf_bot_loadout.cpp`, `game_shared/npc/*`, `game_shared/tf_vip_rules.cpp`, `tf_speed.*`, `tf_map_filter.*` | **no change** (D16, D18; speed from `WeightKg()`; `weapon_elite` was never filtered) |
| `TACTICAL_FORCE.md` | a "Beretta M9 (P15ca.8)" section (section 1 values with sources, the 0.15 s decision, sound mapping D14, HUD D13, armoury 26, `weapon_elite` kept); armoury section gains **26 Beretta M9**; id list gains 46 |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_elite.json` (new) | `{ "version": 1, "class": "weapon_elite", "ground": { "origin": [...], "angles": [...] } }` (D17) |
| `content/tactical-force/sprites/weapon_elite.txt` (new) | the `weapon_glock18.txt` layout: `weapon` / `weapon_s` `weapons/beretta-m9/select_beretta-m9` / `select-active_beretta-m9` cell `0 90 170 45` (D13); ammo `ammo/9mm/hud_9mm 48 72 24 24`; the crosshair rows |
| `content/tactical-force/events/berettam9.sc` (new) | the one-line comment script (the `fiveseven.sc` pattern) |
| `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept**) | line 3: "items 19, 20, 21, 22, 23, 24, 25, **26**, 27 and 29 were added"; kept list: "... 25 HK USP, **26 Beretta M9 (weapon_elite, P15ca.8)**, 27 Five Seven ..."; armoury `item(choices)`: `26: "weapon_elite (CS Dual Elites) [TF]"` between 25 and 27; `game_player_equip` key `weapon_elite (choices) : "Give Beretta M9 [TF]"` (was "Give Beretta Elites (9mm Calibre)") |
| `scripts/import-dev-assets.bat` | below |
| `README.md` | a `weapon_elite` paragraph after the Five-seveN's (class kept from CS, Secondary position 6, Semi, 15 + 1, 9 mm shared limit 90, 15 + 90 when new, damage 40 / 0.75, 0.15 s, kick, ~1.1 kg, armoury 26, cost 2, bots never, `call :skin beretta-m9`, `TF_BERETTAM9_SOUND_DIR`, 9 files); the armoury paragraph gains "26 the Beretta M9" (and fixes its stale "24 the Glock 17" to "Glock 18" while there); the env-var table row |

**`scripts/import-dev-assets.bat`:** header line 2 weapon list gains "Beretta M9"; env doc line `TF_BERETTAM9_SOUND_DIR` and default line `if "%TF_BERETTAM9_SOUND_DIR%"=="" set "TF_BERETTAM9_SOUND_DIR=%USERPROFILE%\Downloads\335_glock_2\sound\weapons\glock"`; an **all-or-nothing Beretta M9 block** after the Glock 18 block (it needs the 9 mm ammo block of P15bw.1 for the shell and HUD icon: comment says so), `:check` all 9 sources first, one skip line `Beretta M9 skipped: a source is missing or differs; no Beretta M9 file installed`; `call :skin beretta-m9` after `call :skin five-seven` with a dated comment; exit-code text "the Beretta M9 files (9, P15ca.8)" and the totals **377 -> 386** (the developer recounts).

| Source (`%D%` = `TF_BERETTAM9_SOUND_DIR`) | Destination | Helper | Source SHA-256 (read 2026-12-18) | Output SHA-256 |
|---|---|---|---|---|
| `%D%\glock18-1.wav` (mono 22.05 kHz) | `sound\weapons\beretta-m9\beretta-m9.wav` | `:row` | `783769f6dd8cd610ff43e9295854e91a4f043dca6305151f0262b14fa60aa253` | copy |
| `%D%\magin.wav` (**stereo** 44.1 kHz) | `sound\weapons\beretta-m9\beretta-m9_magin.wav` | `:convert` | `ca267919dc62e0e4a56a5cbea900cf81e1857962485c9cecd18b309658edd5c2` | `de7326086bea92b8597ecadac67326106306e7b41e7d6e29c6fd01480e3afec1` (produced by `scripts\convert-wav-pcm16.ps1` in a scratch folder on 2026-12-18; the developer re-runs it once and confirms) |
| `%D%\magout.wav` | `sound\weapons\beretta-m9\beretta-m9_magout.wav` | `:row` | `1cb13196fb2352dccecbf52e922642024420000dd19e94a8fdec892b7c026699` | copy |
| `%D%\slideback.wav` | `sound\weapons\beretta-m9\beretta-m9_slideback.wav` | `:row` | `14a99887522853140e686b04c0b1ba2e62ede3b1e4aab216bec9064bf74f647e` | copy |
| `%D%\slideforward.wav` | `sound\weapons\beretta-m9\beretta-m9_slideforward.wav` | `:row` | `01da890fc5fa9c5ffd85b4e17fddda0a0a0ea1fb71fbf807f01082c7b8030c69` | copy |
| `%D%\sliderelease.wav` | `sound\weapons\beretta-m9\beretta-m9_sliderelease.wav` | `:row` | `7b538c237269018fc3fd6dcd5744c02282f863bd66ebc0f34b9b294ccd92d540` | copy |
| `%CS%\sound\weapons\dryfire_pistol.wav` | `sound\weapons\beretta-m9\dryfire_beretta-m9.wav` | `:row` | `343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d` (existing pin) | copy |
| `%CS%\sprites\640hud12.spr` | `sprites\weapons\beretta-m9\select_beretta-m9.spr` | `:row` | `0439f6755839efd2dd2048f1a747a2da38bf805e167de198fc76b7332e5bf2a5` (existing P90 pin) | copy |
| `%CS%\sprites\640hud13.spr` | `sprites\weapons\beretta-m9\select-active_beretta-m9.spr` | `:row` | `185f6b23b6a69bf744498bacff8752a2b0726fcc6ed3af4e7ecc13a893637d6a` (existing P90 pin) | copy |

(If the human picks the Elites icon in Q2, the two sprite rows read `640hud14.spr` / `640hud15.spr` with the existing Five-seveN pins `553e8bbc...` / `50844dc1...` and the cell stays `0 90 170 45`.) The download's other folders are never read; nothing in it is run.

## 5. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_BERETTAM9_SOUND_DIR` | the Glock sound download's `sound\weapons\glock` folder (holds `glock18-1.wav`, `magin.wav`, `magout.wav`, `slideback.wav`, `slideforward.wav`, `sliderelease.wav`) used for the Beretta M9 | optional | `%USERPROFILE%\Downloads\335_glock_2\sound\weapons\glock` | `D:\downloads\335_glock_2\sound\weapons\glock` | `scripts\import-dev-assets.bat` | `if "%...%"=="" set ...`; every file SHA-256 pinned (and the converted output); a missing or different file skips the whole block with one line; read as data only |

Existing, unchanged: `CS_ROOT`, `TF_SKINS_DIR`. Evidence runs keep `TF_LOADOUT_DIR` (scratch), `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`. None is a secret.

## 6. Database / API

None (no database, no HTTP API). No new network message (existing `weapon_data_t` fields); the loadout wire gains one token (`elite`), format and version unchanged.

## 7. Files to create / change

Fork, **6 new**: `game_shared/weapons/beretta_m9.{h,cpp}`, `server/weapons/weapon_elite.{h,cpp}`, `client/events/berettam9_fire_event.{h,cpp}` (all picked up by the existing CMake globs / the client source list the Five-seveN used: the developer checks `client/CMakeLists.txt` and adds the event file where `fiveseven_fire_event.cpp` is listed).
Fork, **15 changed**: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`, `game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_occlusion}.cpp`, `game_shared/weapons/tf_armoury.{h,cpp}`, `game_shared/tf_loadout_choice.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `TACTICAL_FORCE.md`; plus the self-test files of section 8.
hl, **3 new**: `content/tactical-force/data/weapons/weapon_elite.json`, `content/tactical-force/sprites/weapon_elite.txt`, `content/tactical-force/events/berettam9.sc`; **4 changed**: the FGD, `scripts/import-dev-assets.bat`, `README.md`, the gitlink; plus this folder and its `evidence/`.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestBerettaM9` (`client/tf_weapons_selftest.cpp`, the `TestFiveSeven` / `TestGlock18` pattern) | constants (15, 15, 90, 40, 0.75, 8192, 0.15, 0.2, `9mm`, chamber true, ejects, weight 5 / 1.1 kg, punch -2, acc 0.55 / 0.88 / 0.325 / 0.275); `BERETTAM9_DAMAGE == 40` and == round( 36 x 1.1 ); registry row (`beretta-m9` / `weapon_elite` / 46 / "BERETTA M9" / Pistol / `kSemiOnly` / named / p_ / `onehanded`), `Resolve( "weapon_elite" )` and `Resolve( "beretta-m9" )`, `FindById( 46 )`; bullet row appended after `BULLET_PLAYER_57MM_FIVESEVEN`, the Glock 18 row unchanged (28 / 0.75 / 8192); damage 40 / 34 / 30 / 22 / 16 at 0 / 250 / 500 / 1000 / 1500 u, head x4 = 160; `BulletForWeapon( 46 )` = `{ BULLET_PLAYER_9MM_BERETTAM9, 1 }`; `DefaultCarryFor` 90 and `ForNewWeapon( 15, 90, 0, 90 )` = 15 + 90, `ForNewWeapon( 15, 90, 60, 90 )` adds 30 (a Glock carried first); `GetItemInfo` slot 1 / position 6 / MaxClip 15 / weight 5 / SELECTONEMPTY / `iItemSlot() 2`, `iMaxAmmo1 == 90`; armoury `Find( 26 )` -> `weapon_elite`, `At( 26 )`, `Count() == 27`, `At( 25 ).item == 27`, `ModelFor` = the p_ model; `ArmouryMode == kSemi`; catalogue `elite` in Secondary, cost 2, display "Beretta M9"; not banned on as_; path macros < 64 chars; occlusion flash 10; not in `tf_weapon_data::Targets` (no back row), in `GroundTargets` |
| `TestBerettaM9Context` (`client/tf_trigger_selftest.cpp`, the `TestFiveSevenContext` sim) | default sustained values; T refused; one round per pull at >= 0.15 s; held trigger fires once; last round plays `shoot_empty`, next press one dry click (0.2 s); every chamber branch (8 -> 16, 15 -> 16, 16 refused, 0 -> 15, 8 with 1 reserve -> 9, no reserve refused); reserve from the shared `9mm`; first deploy waits `draw_initial`, second `draw`, empty `draw_empty`; punch -2 per shot; accuracy reset to 0.88 on deploy and reload |
| `TestBerettaM9Profile` (`client/tf_accuracy_selftest.cpp`) | Pistol kind; rest spread `0.1 x 0.12` standing, `0.08 x 0.12` ducking, `0.175 x 0.12` moving, `1.3 x 0.12` air; two shots 0.1 s apart lower accuracy by `( 0.325 - 0.1 ) x 0.275`; clamp at 0.55 and 0.88; `SustainedFor( 46 )` = defaults |
| `TestBerettaM9NamedSet` (`client/tf_weapon_anim_selftest.cpp`) | `UsesNamedAnims()`; every `FallbackAnimLength` role equals the section-3 table; the installed model's lengths within 1 ms (SKIP when not installed) |
| `TestInstalledViewModelProfiles` (`client/tf_viewmodel_style_selftest.cpp`) | pinned list gains **`{ "beretta-m9", 74.0f, 1.0f }`**: the block is read from the installed model, and no skinned vertex (bone-weighted, `tf_back_fit::SkinFrame` with `poseToBone`) of any of the 11 sequences is nearer than 1.5 u; SKIP when not installed |
| `TestMuzzleFlash` | row `{ WEAPON_BERETTAM9, 11, 1 }` |
| `TestLoadoutCosts` (`client/tf_loadout_selftest.cpp`) | `{ "elite", 2 }` joins the human's table |
| `tf_test_loadout` stage **`beretta`** (`server/tf_loadout_test.cpp`, SP and MP rules) | the current-format wire with Primary `ak47`, Secondary `elite` -> spawn holds `weapon_elite` 15 and 9 mm 90; with Primary `mp5navy` -> one 9 mm pool of 90; a wire with `elite` in Primary -> `wrong-slot` reject; points: AWP (6) + `elite` (2) + M61 x 1 (2) = 10 accepted, the same with 2 M61 (12) refused by the P15bv.5 budget |
| automatic | `TestMigratedModelsComplete` (not skipped once installed), `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, `TestBackWeapon` (a Pistol needs no row), `TestVipBanAgreement`, `TestChamberRule` (not an exception), `TestWeaponNames` (10 chars) |

### 8.2 Existing tests that must change (routine count / list updates; lines at `tf-base-277`, re-listed by the developer; **needs the human's confirmation**; any failure that is not a count or a list membership: stop and report)

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:982, 2265, 2355, 2408, 2469, 2524, 2584, 3023` (every `tf_armoury::Count() == 26`) | `== 27` (messages too) |
| `client/tf_weapons_selftest.cpp:3019` (`TestArmoury` "others" loop) | `i != 26` joins the mapped list |
| `client/tf_trigger_selftest.cpp:238`, `:2564` | `tf_weapon_registry::Count() == 33` -> `34` |
| `client/tf_loadout_selftest.cpp:80`, `:81`, `:302` | catalogue 29 -> 30 rows; Secondary 6 -> 7; filter All 30, Secondary 7 |
| `client/tf_weapons_selftest.cpp` one-context-per-weapon lists (`TestChamberRule` `all[]` ~`:3307`, `TestGunBase`, `TestGunProperties`, `TestRateOfFireTable`, `TestSelectOnEmptyFlag`, `TestBackModelSingleSource`, the gun lists the Glock 18 joined at ~3215 / 3286 / 3344 / 3445 / 3622 / 4534) | `CBerettaM9WeaponContext` joins each (the `noChamber == 12` count is unchanged) |
| `client/tf_weapon_anim_selftest.cpp` (`TestNonMigratedUnchanged`, ~`:750`) | `WEAPON_BERETTAM9` joins the migrated list |
| `client/tf_player_anim_selftest.cpp` (~`:327`, `:964-996`) | hold row `{ "BERETTA M9", "onehanded", BERETTAM9_RELOAD_TIME }`; context joins `TestHoldExtRegistry` |
| `client/tf_npc_selftest.cpp` (~`:951`, code -> hold list) | `{ "beretta-m9", "onehanded" }` |
| `client/tf_vip_selftest.cpp` (~`:310`) | `"weapon_elite"` joins the allowed list |
| `client/tf_bot_selftest.cpp` (exclusion list ~`:1224`) | `weapon_elite` joins the never-for-bots list |
| `client/tf_viewmodel_style_selftest.cpp:296` | the pinned list gains `beretta-m9` (8.1) |

### 8.3 Model and sound checks (before the code)

Done in this design (sections 3, 4.3): 11 sequences, attachments 0 / 1, `target_view`, the `$keyvalues` block (`keyvalues 80 bytes`), bone weights, p_ idle / idle_empty, the six source sound formats and hashes, the converted `magin` hash. The developer re-reads `check_mdl.log` and the hashes if the human rebuilds before the implementation.

### 8.4 Evidence (worktree with its own `dist`, never `D:\big-projects\hl\dist\x64` until step 10; `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, test build `TF_EXPECT_KIND=test`, logs and small JPG screenshots in `evidence/`)

1. **Import:** the Beretta block installs 9 files (one `converted ... 16-bit PCM mono` line), `skin beretta-m9: v_beretta-m9.mdl copied (sha256 1fd84b3b...)`, `p_beretta-m9.mdl copied (ac08c4fd...)`; total line `386`.
2. **Self-tests** green (the new ones not skipped; `TestInstalledViewModelProfiles` passes for `beretta-m9` in a map so `poseToBone` exists).
3. **SP** `de_dust2_cz`, scratch profile Primary `ak47`, Secondary `elite`: key 2 draws it with `draw_initial` (slide back / forward heard), no `S_LoadSound` warning; screenshots: idle (CS:S fov 74 look, nothing clipped), a tilted draw and reload, a shot (flash at the muzzle: R1; shell from the port, offsets tuned), `idle_empty` after the last round, third person standing and crouched (`onehanded`). Semi: 5 pulls = 5 `TFSHOT` lines >= 0.15 s apart; holding fires once; T refused. Empty -> `shoot_empty`, one dry click. Reload 16 and 15. Damage: the hit log on an NPC at about 250 u reads 34 (body, before armour). Reserve: spawn shows 9 mm 90; `give weapon_mp5navy` adds nothing; `give beretta-m9` on an empty 9 mm pool gives 15 + 90. Drop (G) with the AK carried -> the AK is selected; pick up again; the dropped Beretta lies on its ground row; touching it while the USP is held is refused.
4. **MP** `+maxplayers 4`, a second client (`TF_INSTANCE`) and bots (`tf_mode classic`): the same on the host; the client sees the hold, hears the shot and sees the dropped p_ model; `TFBOT loadout-secondary` lines never name `weapon_elite`.
5. **Armoury and map entity (SP and MP):** `tf_dev_armoury 26` gives the Beretta M9 in Semi; with the USP held it refuses and stays; a `game_player_equip` with key `weapon_elite` (or `give weapon_elite`) gives it.
6. **fy_ / as_:** melee-only spawn on `fy_dust_c11` (`tf_dev_melee_only 0` for the full loadout check); `as_oilrig` non-VIP keeps it.
7. **Points:** the menu shows "Beretta M9" with 2 points in the Secondary list; the `beretta` stage of `tf_test_loadout` passes in SP and MP.
8. **Ground fit:** standing view and close side view, side by side with the Glock 18's, for the human's approval.
9. **Real-build smoke run** (`scripts\smoke-map.bat`, quiet `engine.log`) SP and MP in the worktree: spawn with it, fire, reload, drop / pick up; no `Host_Error`.
10. **Production build for the human (after P15ca.8 and P15ca.9 are both merged; done once, by the coordinator, see `../p15ca-execution.md`):** in the main checkout `D:\big-projects\hl` on `main` (gitlink = the P15ca.9 tag), only when the human's game is not running (never kill it): `scripts\build-game.bat x64` (the real game) into `D:\big-projects\hl\dist\x64`, then put the two weapons' assets there (Q4), then a quiet smoke start; report the build log tail and the smoke result.

## 9. Done when

The Beretta M9 is chosen from the loadout (2 points), given at spawn, found as `weapon_elite` (map entity, `game_player_equip`, armoury item 26), dropped / picked / lies on the floor, and fires with the section-1 / D5 numbers in SP and MP, 15 + 1 from the shared 9 mm pool of 90; every self-test passes; test and real builds succeed; evidence in `evidence/`; FGD (CRLF), data file, sprite txt, event script and import lines in the hl PR; nothing third-party committed; every CLAUDE.md new-weapon rule met (named set, chamber, sustained defaults, catalogue row with cost, `BulletForWeapon` row, FGD, ground row and no back row, `call :skin beretta-m9`, no `w_`, real-unit speed, SP/MP parity, P15bu.1 block pinned in `TestInstalledViewModelProfiles`, not on the as_ ban list by rule).

## 10. Questions for the human (defaults applied; only Q-T blocks)

| # | Question | Default |
|---|---|---|
| **Q-T** | Approve the routine existing-test changes of 8.2 (counts and per-weapon lists grow by the Beretta)? | **blocks** until yes |
| Q1 | Cycle: 0.15 s (one gun of the CS pair; the Glock / Five-seveN cycle), or the CS pair rate 0.075 s (about 800 rounds per minute for one pistol)? | 0.15 s |
| Q2 | HUD icon: the CS P228 cell (one pistol) or the CS Elites cell (two pistols, the item it replaces)? | P228 cell |
| Q3 | The `magin` sound: converted from the download by the import (de73...), or the human's own mono copy in `build_beretta-m9\sound` (4f28..., would add a second pinned source folder)? | converted from the download |
| Q4 | Main-checkout production build: may the coordinator run `scripts\import-dev-assets.bat x64` in `D:\big-projects\hl` (it writes only pinned files under `dist\x64\tactical-force`, but it also re-copies every other pinned row, e.g. the user-modified `fy_dust_c11` map whose download hash still matches), or should he copy only the new Beretta / Serbu files from the worktree `dist`? | copy only the new files (listed in the PR) |

Recorded, not blocking: **R1** attachment 0 is the `silencer_mount` bone at (0, 0, 0): if the first-person flash is not at the muzzle, the developer reports it with a screenshot (the model is the human's; it is not edited). **R2** `shoot` runs at 25 fps (0.72 s) and `shoot_empty` at 30 fps (0.6 s): as built; firing never waits for it (the cycle gates the next round). **R3** the baked sound names `beretta-m9_<role>.wav` put the code before the role (the convention says `<role>_<code>.wav`); accepted as for every model with baked paths (the model is not edited).
