# P15bl.1: the FN Five-seveN (CS Five-SeveN handling; Semi; 5.7x28 mm; chambered round), Secondary slot, loadout, armoury item 27: architecture design

- **Task:** P15bl.1 (`plans/2026-12-14_2026-12-18/p15bl1-five-seven/`). Feature: F15bl.1 (not yet in `features.md`: the product-owner adds the P15bl section; the description is a draft written at the main session's request).
- **Depends on:** none open. Builds on done work: **P15ay.1** (the Desert Eagle: the pistol template, `AddPlayerPunchangle`, Pistol accuracy kind), **P15bf.1** (the UMP-45: the newest weapon template, the all-or-nothing sound block with its own env var, `:convert`), **P13c** (the P90: the `57mm` ammo row, id 22, and its shell / HUD icon rows), P15ba.8 (`BulletForWeapon`), P15aq.1 (catalogue), P13p (p_ as world model), P11f / P15v (chamber), P15p / P15u / P15r (named set, `target_view`).
- **Branches:** fork `redplane/PrimeXT` **`tf/p15bl1-five-seven`** from the latest `tf-base-N` at implementation time (`tf-base-246` today), PR into `master`, tag `tf-base-N+1`; hl **`features/p15bl1-five-seven`** from `main` bumps the gitlink and carries the content, the import script, README, this plan and its evidence. No engine or mainui change. Work in a git worktree with its own `dist`.
- **Status: READY.** The human approved every default on 2026-12-16 (section 10). The existing-test changes of 8.2 are routine consequences of a new weapon and armoury item 27 (the UMP-45 / Desert Eagle kind).
- **Author:** architect agent, 2026-12-16. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_fiveseven`** (the CS class name: a CS map's `weapon_fiveseven` and the `game_player_equip` key give the TF Five-seveN with no alias), asset code **`five-seven`** (the human's folder `build_five-seven` and its files `v_five-seven.mdl` / `p_five-seven.mdl`; class = `weapon_` + code without hyphens), wire token `fiveseven`, fire event `fiveseven` (`events/fiveseven.sc`), display name **"Five-seveN"** (FN's spelling), registry HUD name **"FIVE-SEVEN"** (the upper-case pattern of "DESERT EAGLE"). Files `game_shared/weapons/fiveseven.{h,cpp}`, `server/weapons/weapon_fiveseven.{h,cpp}`, `client/events/fiveseven_fire_event.{h,cpp}`; classes `CFiveSevenWeaponContext`, `CFiveSeven`, `CFiveSevenFireEvent`; macro prefix `FIVESEVEN_` (no existing macro with it in the fork, checked). Import line `call :skin five-seven` (folder name = code, no second argument). | architect; names approved by the human (Q3) |
| D2 | Weapon id | `WEAPON_FIVESEVEN 45`: the next free id after the UMP-45's 44 (6-bit `m_iId`; 59-63 are test-build dev weapons; back / ground tags are 1..63). | architect |
| D3 | Slot / HUD | **Secondary** (`iSlot 1`, key 2, `iItemSlot() 2`), **position 4** (USP 0, Colt Python 1, Glock 17 2, Desert Eagle 3; P15bn.1 gives the TMP 5), `ITEM_FLAG_SELECTONEMPTY` (every TF weapon; CS `iFlags 0`), `iWeight 5` ([RGD] `FIVESEVEN_WEIGHT`, below every primary, above the knife's 4). One secondary at a time (P11d). | CS / architect |
| D4 | Fire mode | `tf_trigger::kSemiOnly` (CS `if( ++m_iShotsFired > 1 ) return;`): one round per pull, T refused; `ArmouryMode` gives Semi. | CS |
| D5 | Handling numbers | Section 1, all from ReGameDLL_CS `1f16a7f2` (fetched read-only 2026-12-16). Report `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH`; view kick `punchangle.x -= 2` (`REGAMEDLL_ADD`'s `KickBack( 2.0, 0, ... )` is the same pitch) through `AddPlayerPunchangle( FIVESEVEN_PUNCH_X, 0, 0 )` (the Desert Eagle mechanism). | CS |
| D6 | Ammo | The existing **`57mm`** row (`tf_ammo.cpp`, id 22, MaxCarry 100 = [RGD] `MAX_AMMO_57MM`, shared with the P90). Give 20; a new Five-seveN brings **60** reserve (3 magazines, the Desert Eagle / TMP pattern). New bullet row **`BULLET_PLAYER_57MM_FIVESEVEN`** (20 / 0.885 / 4096) **appended** after `BULLET_PLAYER_45ACP_UMP45` (the P90's `BULLET_PLAYER_57MM` is 21 / 0.885 / 8192 and is not reused). Shell: `TF_AMMO_SHELL( "57mm" )` (installed by the P90 block, CS `rshell.mdl`); CS ejects `pshell.mdl` for the Five-SeveN, but TF has one shell per ammo type (recorded R1). No new ammo type (id 28 was the last free real-build id; none is needed). | CS / architect |
| D7 | Chamber, accuracy, RPM | `FIVESEVEN_CHAMBER true` (20 + 1; CLAUDE.md chamber rule, not a named exception). Sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row). Rate of fire: none (0 / 0: the 0.15 s cycle). | CLAUDE.md |
| D8 | Hold, class | `FIVESEVEN_HOLD_EXT "onehanded"` ([RGD] `wpn_fiveseven.cpp:70`), `WeaponClass::Pistol`. | CS |
| D9 | Weight | `FIVESEVEN_WEIGHT_KG 0.75f` (FN Five-seveN about 0.61 kg empty + a loaded 20-round magazine about 0.14 kg); `tf_speed::PenaltyFromWeight( 0.75 )` = 2.8 u/s, so **144.7 u/s** in hand (HK USP / Glock 0.9 kg: 144.1). The CS 250 is never used. | architect |
| D10 | Armoury | CS item **27** (`ARMOURY_FIVESEVEN`, [RGD] `weapons.h:108`; the enum starts at `ARMOURY_MP5NAVY` = 0 on `:81`). New row `{ 27, "weapon_fiveseven", "Five-SeveN" }` **appended** (index 25, after the UMP-45) so `At( 0..24 )` keep their indices; `Count()` 25 -> 26. Item 27 was never used as an "unmapped" probe (the probes are 16, 30, 99, 102). | CS |
| D11 | Sounds (Q1) | New env var **`TF_FIVESEVEN_SOUND_DIR`** (default `%USERPROFILE%\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons\fiveseven`) and an **all-or-nothing Five-seveN block** (section 4.3). Fire `fiveseven-1.wav` (16-bit 44.1 kHz **stereo**) -> `sound\weapons\five-seven\five-seven.wav`, **converted** to 16-bit mono. **Human (Q1 a):** the model is used as built; its four baked event paths are installed under those names, an accepted deviation from the naming rule as for the Galil, the TMP and the UMP-45: `fiveseven_magout.wav`, `fiveseven_magin.wav`, `fiveseven_maghit.wav`, `fiveseven_sliderelease.wav` -> `sound\weapons\fiveseven\<same name>` (all 16-bit 44.1 kHz mono: plain rows). Dry click: CS `dryfire_pistol.wav` -> `sound\weapons\five-seven\dryfire_five-seven.wav` (the pistol click, as the USP / Colt / Desert Eagle). No existing row writes a `fiveseven` / `five-seven` path (checked 2026-12-16). | human (source), architect (mapping) |
| D12 | HUD icons | CS `sprites\weapon_fiveseven.txt` (installed CS, read 2026-12-16): `weapon 640hud14 0 135 170 45`, `weapon_s 640hud15 0 135 170 45`, ammo `640hud7 120 96 24 24`. So `640hud14.spr` -> `sprites\weapons\five-seven\select_five-seven.spr`, `640hud15.spr` -> `select-active_five-seven.spr` (the same sheets the AUG A1 and the AR-10 blocks already pin); ammo icon: the existing `ammo/57mm/hud_57mm 120 96 24 24` (the P90 row). | CS source |
| D13 | Back / ground | No back row (a Secondary is never drawn on the back). `content/tactical-force/data/weapons/weapon_fiveseven.json` with a **`ground` row only** (the `weapon_deagle.json` shape), started with `tf_dev_groundweapon_start five-seven save`, tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged on screenshots (standing view, close side view) placed side by side with the Desert Eagle's. | CLAUDE.md |
| D14 | Bots | No change: bots spawn with the default HK USP and roll only a primary (`tf_bot_loadout`), as for the Desert Eagle (P15ay.1 D13). A bot never picks up a pistol (`ShouldPickUp` refuses `kClassPistol`). MP only. | human (Q2) |
| D15 | Models | The human's `build_five-seven\v_five-seven.mdl` and `p_five-seven.mdl` as they are (section 3). The `*_before_*` backups and everything else in the folder are never read (the `:skin` helper names only the two files). | human |

## 1. The CS 1.6 Five-SeveN, verified (ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`, read only)

Sources fetched read-only on 2026-12-16 from `github.com/s1lentq/ReGameDLL_CS` at `1f16a7f2`: `regamedll/dlls/wpn_shared/wpn_fiveseven.cpp`, `weapons.h`, `weapontype.h` (the local `.tools\p10a\weapons.h` has the same `FIVESEVEN_*` lines 1866-1869).

| Value | Source | TF |
|---|---|---|
| Damage 20 | `weapons.h:1867` `FIVESEVEN_DAMAGE 20.0f`; used `wpn_fiveseven.cpp:158-160` | `FIVESEVEN_DAMAGE 20` |
| Range modifier 0.885 | `weapons.h:1868` `FIVESEVEN_RANGE_MODIFER 0.885f` | `FIVESEVEN_RANGE_MODIFIER 0.885f` |
| Distance 4096, penetration 1, `BULLET_PLAYER_57MM` | `wpn_fiveseven.cpp:160` `FireBullets3( ..., flSpread, 4096, 1, BULLET_PLAYER_57MM, ... )` | `FIVESEVEN_DISTANCE 4096.0f`; penetration not modelled; own TF bullet row (D6) |
| Spread air `1.5 x (1 - acc)` | `wpn_fiveseven.cpp:75-78` | profile air 1.5 |
| Spread moving (`velocity.Length2D() > 0`) `0.255 x (1 - acc)` | `:79-82` | move 0.255 |
| Spread ducking `0.075 x (1 - acc)` | `:83-86` | duck 0.075 |
| Spread standing `0.15 x (1 - acc)` | `:87-90` | stand 0.15 |
| Cycle 0.2 - 0.05 = **0.15 s** | `:77-89` pass 0.2; `:103` `flCycleTime -= 0.05` | `FIVESEVEN_CYCLE_TIME 0.15f` |
| Semi only | `:105-108` `if( ++m_iShotsFired > 1 ) return;` | `kSemiOnly` |
| Accuracy 0.92 at rest | `:14` (Spawn), `:62` (Deploy), `:197` (Reload) | `FIVESEVEN_ACC_MAX 0.92f` (deploy and reload reset) |
| Per shot `acc -= ( 0.275 - dt ) * 0.25`, clamp [0.725, 0.92] | `:110-122` | `FIVESEVEN_ACC_WINDOW 0.275f`, `_ACC_RATE 0.25f`, `_ACC_MIN 0.725f` |
| Dry fire 0.2 s | `:126-132` | `FIVESEVEN_DRY_DELAY 0.2f` |
| Kick 2 degrees up | `:179-183` (`KickBack( 2.0, 0, ... )` / `punchangle.x -= 2`) | `FIVESEVEN_PUNCH_X -2.0f` |
| Volume / flash | `:149-150` `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH` | same |
| Magazine 20, give 20 | `weapontype.h:197` `FIVESEVEN_MAX_CLIP 20`, `:167` `FIVESEVEN_DEFAULT_GIVE 20` | 20 (+1 chambered) |
| 5.7 mm carry 100 | `weapontype.h:259` `MAX_AMMO_57MM 100`; `wpn_fiveseven.cpp:46-47` | existing `57mm` row |
| Reload 2.7 s | `weapons.h:1869` | fallback / NPC / third-person only; the model's lengths are used |
| Weight 5, slot 1, position 6 | `weapontype.h:228`; `wpn_fiveseven.cpp:51-52` | `iWeight 5`; TF slot 1, position 4 (D3) |
| Hold `onehanded` | `wpn_fiveseven.cpp:70` | D8 |
| Idle every 3.0625 s with ammo | `:220-224` | replaced by `NamedWeaponIdle` (the named set) |
| Armoury item 27 | `weapons.h:81-108` | D10 |
| Max speed 250 | `weapons.h:1866` | never used (D9) |

Differences from the CS behaviour, each a TF rule: the chamber (20 + 1), the sustained-accuracy defaults on top of the CS accuracy, the real-weight speed, SELECTONEMPTY, the 5.7 mm rifle shell (R1), no shield variant.

## 2. Behaviour

| Property | Value |
|---|---|
| Slot / HUD | Secondary, key 2, `iSlot 1`, `iPosition 4`, `iItemSlot() 2`, SELECTONEMPTY, `iWeight 5` |
| Magazine / give / reserve | 20 (+1 after a reload with a round left; 20 from empty) / 20 / 60 of `57mm` (max 100, shared with the P90) |
| Fire | Semi only, 0.15 s cycle; damage 20, range modifier 0.885, distance 4096, one hit per round |
| Spread | profile `kFiveSeven`, Pistol kind: air 1.5, move 0.255, duck 0.075, stand 0.15 (x (1 - accuracy)); accMin 0.725, accMax 0.92, window 0.275, rate 0.25 (secondary = primary) |
| Kick | `AddPlayerPunchangle( -2, 0, 0 )` per shot (server and client prediction) |
| Sustained accuracy | defaults (1 % per round, min 70 %, stable 1.5 s / 1.2 s crouched, paused while moving) |
| Dry fire | one click per press, 0.2 s, `weapons/five-seven/dryfire_five-seven.wav` |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`); fallbacks only when the model cannot be read; `target_view` tilt automatic (draw up to 4.2 deg, reload 5.0, holster 3.3) |
| Third person | hold `onehanded`, class Pistol; the human's p_ model; lies on the floor with its ground row |
| Report / flash | `BIG_EXPLOSION_VOLUME`, `DIM_GUN_FLASH`, `EF_MUZZLEFLASH`, no tracer (as the Desert Eagle); v_ event 5001 option 11 (sprite 1); occlusion flash radius 10 (the pistol row) |
| Shells | ejected from v_ attachment 1, `TF_AMMO_SHELL( "57mm" )`; first-person offsets `FIVESEVEN_SHELL_UP / _FORWARD / _RIGHT` start at the Desert Eagle's (-10, 13, 5), tuned by eye on a shot screenshot |
| Speed | 144.7 u/s in hand (0.75 kg) |

SP / MP: shared weapon-context and table code; loadout, armoury, drop, pick-up paths are shared (P14z, P15aq.1). Not on the as_ ban list (pistol). On fy_ / aim_ maps it is not given at spawn (melee only) but can be picked up.

## 3. The human's models (read from `D:\big-projects\tactical-force\skins\build_five-seven`, read only)

`v_five-seven.mdl` (SHA-256 prefix `d056b7c42b1cd601`, built 2026-12-16 01:33 by pxstudiomdl; `check_mdl.log` and the QC agree):

| index | name | frames | fps | length (s) | events |
|---|---|---|---|---|---|
| 0 | idle | 3 | 16 | loop | |
| 1 | idle_empty | 3 | 16 | loop | |
| 2 | draw | 26 | 25 | 1.0 | |
| 3 | draw_initial | 41 | 30 | 1.3333 | 5004 @30 `weapons/fiveseven/fiveseven_sliderelease.wav` |
| 4 | draw_empty | 26 | 25 | 1.0 | |
| 5 | shoot | 21 | 31.3043 | 0.6389 | 5001 @0 option 11 |
| 6 | shoot_empty | 21 | 31.3043 | 0.6389 | 5001 @0 option 11 |
| 7 | reload | 72 | 30 | 2.3667 | 5004 @15 `.../fiveseven_magout.wav`, @41 `fiveseven_magin.wav`, @47 `fiveseven_maghit.wav` |
| 8 | reload_empty | 97 | 30 | 3.2 | as reload (maghit @46) + @75 `fiveseven_sliderelease.wav` |
| 9 | holster | 14 | 30 | 0.4333 | |
| 10 | holster_empty | 14 | 30 | 0.4333 | |

Exactly the named 11-animation set. Attachments: 0 `silencer_mount` (0, 0, 0), 1 `wpn_body` (0.3, 4.4, 3.0) shell ejection, 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`. Bodies `studio`, `hands`. Attachment 0 is the muzzle only if the `silencer_mount` bone sits at the muzzle: the developer checks the first-person flash on a shot screenshot (R2).
`p_five-seven.mdl` (prefix `5ab9e25076087629`): `idle`, `idle_empty` (1 frame each) on the CS `Bip01` chain, gun bone `wpn_body` under `Bip01 R Hand`, same attachment order. Hashes are recorded for the evidence only, not pinned.

## 4. Contract

### 4.1 `game_shared/weapons/fiveseven.h` (new; template `deagle.h`)

```cpp
#define WEAPON_FIVESEVEN		45	// the next free id of the 6-bit m_iId range after the UMP-45's 44 (59-63 are test-build dev weapons)
#define FIVESEVEN_CODE			"five-seven"	// class weapon_fiveseven = weapon_ + code without hyphens; models/weapons/five-seven/{v,p}_five-seven.mdl; skins folder build_five-seven
#define FIVESEVEN_P_MODEL		TF_WEAPON_MODEL( FIVESEVEN_CODE, "p" )
#define FIVESEVEN_HOLD_EXT		"onehanded"	// [RGD] wpn_fiveseven.cpp:70
#define FIVESEVEN_CLASSNAME		weapon_fiveseven
#define FIVESEVEN_MAX_CLIP		20	// [RGD] weapontype.h:197
#define FIVESEVEN_DEFAULT_GIVE		20	// [RGD] weapontype.h:167
#define FIVESEVEN_DEFAULT_CARRY		60	// 3 magazines (the 5.7 mm carry limit is 100, shared with the P90)
#define FIVESEVEN_AMMO			"57mm"
#define FIVESEVEN_WEIGHT		5	// [RGD] weapontype.h:228
#define FIVESEVEN_WEIGHT_KG		0.75f	// D9
#define FIVESEVEN_CYCLE_TIME		0.15f	// [RGD] wpn_fiveseven.cpp 0.2, FiveSevenFire flCycleTime -= 0.05
#define FIVESEVEN_RELOAD_TIME		2.7f	// [RGD] weapons.h:1869 (NPC / third-person fallback)
#define FIVESEVEN_DRY_DELAY		0.2f
#define FIVESEVEN_DAMAGE		20	// [RGD] weapons.h:1867
#define FIVESEVEN_RANGE_MODIFIER	0.885f	// [RGD] weapons.h:1868
#define FIVESEVEN_DISTANCE		4096.0f	// [RGD] wpn_fiveseven.cpp:160
#define FIVESEVEN_PUNCH_X		-2.0f
#define FIVESEVEN_ACC_MIN		0.725f
#define FIVESEVEN_ACC_MAX		0.92f
#define FIVESEVEN_ACC_WINDOW		0.275f
#define FIVESEVEN_ACC_RATE		0.25f
#define FIVESEVEN_CHAMBER		true
#define FIVESEVEN_EJECTS_SHELLS		true
#define FIVESEVEN_TRIGGER_MODES		tf_trigger::kSemiOnly
static_assert( tf_trigger::IsValidDef( FIVESEVEN_TRIGGER_MODES ), "P15bl.1: the Five-seveN mode table is valid" );
// fallbacks (frame counts and fps of v_five-seven.qc)
#define FIVESEVEN_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 21, 31.3043f )	// 0.6389 s
#define FIVESEVEN_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 26, 25.0f )	// 1.0 s
#define FIVESEVEN_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 41, 30.0f )	// 1.3333 s
#define FIVESEVEN_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 72, 30.0f )	// 2.3667 s
#define FIVESEVEN_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 97, 30.0f )	// 3.2 s
#define FIVESEVEN_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 14, 30.0f )	// 0.4333 s
#define FIVESEVEN_NAMED_ANIMS		true	// the model plays weapons/fiveseven/fiveseven_{magout,magin,maghit,sliderelease}.wav (baked paths, D11)
#define FIVESEVEN_LAST_SHOT_ANIM	-1
#define FIVESEVEN_SHELL_UP		-10.0f	// start values (the Desert Eagle's), tuned by eye
#define FIVESEVEN_SHELL_FORWARD		13.0f
#define FIVESEVEN_SHELL_RIGHT		5.0f

class CFiveSevenWeaponContext : public CBasePlayerGun
{
public:
	CFiveSevenWeaponContext() = delete;
	CFiveSevenWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, FIVESEVEN_CHAMBER, FIVESEVEN_EJECTS_SHELLS, FIVESEVEN_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "fiveseven" event
	int iItemSlot() override { return 2; }
	int GetItemInfo( ItemInfo *p ) const override;		// slot 1, position 4, 57mm, MaxClip 20, weight 5, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( v_five-seven, FIVESEVEN_P_MODEL, tf_weapon_anim::kFromSet, FIVESEVEN_HOLD_EXT ); accuracy to ACC_MAX
	const char *PlayerWeaponModel() const override { return FIVESEVEN_P_MODEL; }
	float WeightKg() const override { return FIVESEVEN_WEIGHT_KG; }
	void PrimaryAttack() override;				// the Desert Eagle body with these constants: dry click, ConsumeShotSpread, FireBullets( 1, ..., FIVESEVEN_DISTANCE, spread, BULLET_PLAYER_57MM_FIVESEVEN, seed ), SendNamedShootAnim( m_iClip == 0 ), AddPlayerPunchangle, event, cycle; BIG_EXPLOSION_VOLUME, DIM_GUN_FLASH; the TFSHOT lines
	void SecondaryAttack() override {}
	void Reload() override;					// DefaultReload( FIVESEVEN_MAX_CLIP, tf_weapon_anim::kFromSet, FIVESEVEN_RELOAD_TIME ); accuracy to ACC_MAX
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( FIVESEVEN_CODE, "dryfire" )
	uint16_t m_usFireFiveSeven;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CFiveSevenWeaponContext> { static constexpr int32_t value = WEAPON_FIVESEVEN; };
```

`fiveseven.cpp` follows `deagle.cpp` line for line with these constants, each commented `[RGD] file:line` as in section 1.

### 4.2 Server, client, tables (fork)

| Where | Contract |
|---|---|
| `server/weapons/weapon_fiveseven.{h,cpp}` (new) | `class CFiveSeven : public CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_fiveseven, CFiveSeven )`; precaches v_, `FIVESEVEN_P_MODEL`, `TF_AMMO_SHELL( "57mm" )`, `TF_WEAPON_FIRE_SOUND( FIVESEVEN_CODE )`, the dry click, the four model sounds `weapons/fiveseven/fiveseven_{magout,magin,maghit,sliderelease}.wav`, the event; no `w_` model |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_fiveseven" )` next to the Desert Eagle |
| `client/weapon_predicting_context.cpp` | `case WEAPON_FIVESEVEN:` creates `CFiveSevenWeaponContext` |
| `client/events/fiveseven_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CFiveSevenFireEvent` (template `CDeagleFireEvent`), `RegisterFiveSevenEvents()` hooks `TF_WEAPON_EVENT( "fiveseven" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_57MM_FIVESEVEN, // Five-seveN (P15bl.1): CS Five-SeveN damage 20, range modifier 0.885, distance 4096 (BULLET_PLAYER_57MM is the P90's row)` appended after `BULLET_PLAYER_45ACP_UMP45` |
| `game_shared/weapons/tf_ballistics.cpp` | def row `{ BULLET_PLAYER_57MM_FIVESEVEN, FIVESEVEN_DAMAGE, FIVESEVEN_RANGE_MODIFIER, FIVESEVEN_DISTANCE, "Five-seveN 5.7x28" }`; **`BulletForWeapon` row `{ WEAPON_FIVESEVEN, BULLET_PLAYER_57MM_FIVESEVEN, 1 }`** |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kFiveSeven = { Pistol, { 1.5f, 0.255f, 0.075f, 0.15f }, { same }, FIVESEVEN_ACC_MIN, FIVESEVEN_ACC_MAX, FIVESEVEN_ACC_WINDOW, FIVESEVEN_ACC_RATE, 0,0,0,0,0,0, "Five-seveN" }` with the [RGD] comment; row `{ WEAPON_FIVESEVEN, &kFiveSeven }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_FIVESEVEN, FIVESEVEN_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | row appended after the UMP-45: `{ FIVESEVEN_CODE, "weapon_fiveseven", WEAPON_FIVESEVEN, "FIVE-SEVEN", FIVESEVEN_TRIGGER_MODES, WeaponClass::Pistol, FIVESEVEN_P_MODEL, FIVESEVEN_WEIGHT_KG, FIVESEVEN_LAST_SHOT_ANIM, FIVESEVEN_HOLD_EXT, FIVESEVEN_NAMED_ANIMS },	// P15bl.1` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_fiveseven", "fiveseven", Slot::Secondary, "Five-seveN" },	// P15bl.1` after `weapon_deagle` |
| `game_shared/weapons/tf_armoury.{h,cpp}` | last row `{ 27, "weapon_fiveseven", "Five-SeveN" },	// P15bl.1: [RGD] weapons.h:108 ARMOURY_FIVESEVEN = 27; appended so At( 0..24 ) keep their indices`; header numbering comment |
| `server/entities/armoury_entity.cpp` | header comment `27 -> weapon_fiveseven` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 45:` in the pistol flash row (10) |
| `game_shared/bot/tf_bot_loadout.cpp`, `game_shared/npc/tf_npc_weapon.cpp`, `game_shared/tf_vip_rules.cpp`, `tf_speed.*` | **no change** (D14; not a sniper rifle or shield; speed comes from `WeightKg()`) |
| `TACTICAL_FORCE.md` | a Five-seveN section (values with sources, sound mapping D11, HUD D12); armoury section gains **27 Five-seveN**; the id list gains 45 |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_fiveseven.json` (new) | `{ "version": 1, "class": "weapon_fiveseven", "ground": { "origin": [...], "angles": [...] } }` (D13) |
| `content/tactical-force/sprites/weapon_fiveseven.txt` (new) | the `weapon_deagle.txt` layout: `weapon` / `weapon_s` `weapons/five-seven/select_five-seven` / `select-active_five-seven` cell `0 135 170 45`; ammo `ammo/57mm/hud_57mm 120 96 24 24`; the crosshair rows |
| `content/tactical-force/events/fiveseven.sc` (new) | the one-line comment script (the `ump45.sc` pattern) |
| `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept**) | line 3: "items 19, 20, 21, 22, 23, 24, 25, **27** and 29 were added"; kept list: "... 25 HK USP, **27 Five-seveN (weapon_fiveseven, P15bl.1)**, 29 Desert Eagle ..."; armoury `item(choices)`: `27: "weapon_fiveseven (CS Five-SeveN) [TF]"` between 25 and 29; `game_player_equip` line 1496: `weapon_fiveseven (choices) : "Give Five-seveN [TF]"` |
| `scripts/import-dev-assets.bat` | below |
| `README.md` | weapon list paragraph (Secondary, Semi, 20 + 1, 5.7 mm shared with the P90, 0.75 kg); armoury paragraph "27 the Five-seveN" |

**`scripts/import-dev-assets.bat`:** env line `if "%TF_FIVESEVEN_SOUND_DIR%"=="" set "TF_FIVESEVEN_SOUND_DIR=%USERPROFILE%\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons\fiveseven"` and its header line; an **all-or-nothing Five-seveN block** after the UMP-45 block (`:check` every source first, then the rows; one skip line `Five-seveN skipped: a source is missing or differs; no Five-seveN file installed`); `call :skin five-seven` after `call :skin ump-45 ump45`; header weapon list, exit-code text ("the Five-seveN files (8, P15bl.1)") and the totals **353 -> 361**. SHA-256 read 2026-12-16; the converted hash was produced twice by `scripts\convert-wav-pcm16.ps1` into a scratch folder (identical; output 16-bit mono 44.1 kHz, data 88202 bytes):

| Source | Destination | Helper | Source SHA-256 | Output SHA-256 |
|---|---|---|---|---|
| `%D%\fiveseven-1.wav` (stereo) | `sound\weapons\five-seven\five-seven.wav` | `:convert` | `cf1b76f2ef957be55dc516bc7eb59d0e22b3479db23a95589aa3f5e6738d2a78` | `fd91359cfb9ac64ab1bea99b2f9511745fc42ff48578d313ab617e7303cf1a60` |
| `%D%\fiveseven_magout.wav` (mono) | `sound\weapons\fiveseven\fiveseven_magout.wav` | `:row` | `9c47acde058f92352f610ae11b032a20af1fdb300d8f22aefb8823d146c6ae79` | copy |
| `%D%\fiveseven_magin.wav` | `sound\weapons\fiveseven\fiveseven_magin.wav` | `:row` | `a6bfaff49d6a07134499781b32846c98b9afba0e8bc6744db29055835ccc3968` | copy |
| `%D%\fiveseven_maghit.wav` | `sound\weapons\fiveseven\fiveseven_maghit.wav` | `:row` | `42ebd8387a00527089f7f3ce696c7dc5063ba65ad3571c1c878c8511926bf054` | copy |
| `%D%\fiveseven_sliderelease.wav` | `sound\weapons\fiveseven\fiveseven_sliderelease.wav` | `:row` | `26706e57be63e5a20ef1015d8b2ce6ca74b784d69570d411f8914166d4ee2bdb` | copy |
| `%CS%\sound\weapons\dryfire_pistol.wav` | `sound\weapons\five-seven\dryfire_five-seven.wav` | `:row` | `343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d` | copy |
| `%CS%\sprites\640hud14.spr` | `sprites\weapons\five-seven\select_five-seven.spr` | `:row` | `553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d` | copy |
| `%CS%\sprites\640hud15.spr` | `sprites\weapons\five-seven\select-active_five-seven.spr` | `:row` | `50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66` | copy |

(The same five sound files are also in `build_five-seven\sound\weapons\fiveseven\` with identical hashes; the block reads the download the human named, not the skins folder.)

## 5. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_FIVESEVEN_SOUND_DIR` | the Five-seveN sound download folder (holds the five `fiveseven*.wav`) | optional | `%USERPROFILE%\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons\fiveseven` | `D:\downloads\cso2_fiveseven\sound\weapons\fiveseven` | `scripts\import-dev-assets.bat` | `if "%...%"=="" set ...`; every file SHA-256 pinned (and the converted output); a missing or different file skips the whole block with one line; read as data only |

Existing, unchanged: `CS_ROOT`, `TF_SKINS_DIR`. Evidence runs keep `TF_LOADOUT_DIR` (scratch), `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`. None is a secret.

## 6. Database / API

None (no database). No new network message (existing `weapon_data_t` fields).

## 7. Files to create / change

Fork, **6 new**: `game_shared/weapons/fiveseven.{h,cpp}`, `server/weapons/weapon_fiveseven.{h,cpp}`, `client/events/fiveseven_fire_event.{h,cpp}`.
Fork, **15 changed**: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`, `game_shared/weapons/tf_ballistics.cpp`, `tf_accuracy.cpp`, `tf_carry.cpp`, `tf_weapon_registry.cpp`, `tf_armoury.{h,cpp}`, `tf_occlusion.cpp`, `game_shared/tf_loadout_choice.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `TACTICAL_FORCE.md`; plus the self-test files of section 8.
hl, **3 new**: `data/weapons/weapon_fiveseven.json`, `sprites/weapon_fiveseven.txt`, `events/fiveseven.sc` (under `content/tactical-force/`); **4 changed**: the FGD, `scripts/import-dev-assets.bat`, `README.md`, the gitlink.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestFiveSeven` (`client/tf_weapons_selftest.cpp`, the `TestDeagle` / `TestUMP45` pattern) | constants (20, 20, 60, 20, 0.885, 4096, 0.15, 2.7, 0.2, `57mm`, chamber, ejects, weight 5 / 0.75 kg, punch -2, acc 0.725 / 0.92 / 0.275 / 0.25); registry row (`five-seven` / `weapon_fiveseven` / 45 / "FIVE-SEVEN" / Pistol / `kSemiOnly` / named / p_ / `onehanded`), `Resolve` by code and class, `FindById( 45 )`; bullet row appended, P90 row unchanged (21 / 0.885 / 8192); `BulletForWeapon( 45 )`; carry 60 <= 100; `GetItemInfo` slot 1 / position 4 / MaxClip 20 / weight 5 / SELECTONEMPTY / `iItemSlot() 2`; armoury `Find( 27 )` -> `weapon_fiveseven`, `At( 25 )`, `Count() == 26`, `At( 24 ).item == 23`; `ArmouryMode == kSemi`; catalogue `fiveseven` in Secondary; not banned on as_; path macros < 64 chars; `PenaltyFromWeight( 0.75 )` ~ 2.81; occlusion flash 10 |
| `TestFiveSevenContext` (`client/tf_trigger_selftest.cpp`, the `TestDeagleContext` sim) | default sustained values; T refused (Semi only); one round per pull at >= 0.15 s; held trigger fires once; last round plays `shoot_empty`, next press one dry click (0.2 s); every chamber branch (10 -> 21, 20 -> 21, 21 refused, 0 -> 20, 10 with 1 reserve -> 11, no reserve refused); reserve from `57mm` (shared); first deploy waits `draw_initial`, second `draw`, empty `draw_empty`; punch -2 per shot; accuracy reset to 0.92 on deploy and reload |
| `TestFiveSevenProfile` (`client/tf_accuracy_selftest.cpp`, the `TestDeagleProfile` pattern) | Pistol kind; rest spread `0.15 x 0.08` standing, `0.075 x 0.08` ducking, `0.255 x 0.08` moving, `1.5 x 0.08` air; two shots 0.1 s apart lower accuracy by `(0.275 - 0.1) x 0.25`; clamp at 0.725 (min branch) and 0.92 (max branch); `SustainedFor( 45 )` = defaults |
| `TestFiveSevenNamedSet` (`client/tf_weapon_anim_selftest.cpp`) | `UsesNamedAnims()`; every `FallbackAnimLength` role; the installed model's lengths within 1 ms (SKIP when not installed) |
| automatic | `TestMigratedModelsComplete`, `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestVipBanAgreement`, `TestChamberRule` (not in `noChamber`) |
| `TestMuzzleFlash` | row `{ WEAPON_FIVESEVEN, 11, 1 }` |

### 8.2 Existing tests that must change (routine; lines at `tf-base-246`, re-listed by the developer; any failure that is not a count or a list membership: stop and report)

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:978, 2258, 2312, 2365, 2420, 2480, 2919` (every `tf_armoury::Count() == 25`) | `== 26` (messages too) |
| `client/tf_weapons_selftest.cpp` `TestArmoury` "others" loop (~`:2917`) | `i != 27` joins the mapped list |
| `client/tf_trigger_selftest.cpp:237`, `:2563` | `tf_weapon_registry::Count() == 32` -> `33` |
| `client/tf_loadout_selftest.cpp:79`, `:80`, `:294` | catalogue 26 -> 27 rows; Secondary 4 -> 5; filter All 27, Secondary 5 |
| `client/tf_weapons_selftest.cpp` one-context-per-weapon lists (`TestBackModelSingleSource`, `TestChamberRule`, `TestGunBase`, `TestGunProperties`, `TestRateOfFireTable`, `TestSelectOnEmptyFlag`) | `CFiveSevenWeaponContext` joins each |
| `client/tf_weapon_anim_selftest.cpp:750` (`TestNonMigratedUnchanged`) | `WEAPON_FIVESEVEN` joins the migrated list |
| `client/tf_player_anim_selftest.cpp:327`, `:973-995` | hold row `{ "FIVE-SEVEN", "onehanded", FIVESEVEN_RELOAD_TIME }`; context joins `TestHoldExtRegistry` |
| `client/tf_npc_selftest.cpp:951` (code -> hold list) | `{ "five-seven", "onehanded" }` |
| `client/tf_vip_selftest.cpp:310` | `"weapon_fiveseven"` joins the allowed list |
| `client/tf_bot_selftest.cpp` | unchanged (no new primary) |

### 8.3 Model and sound checks (before the code)

`build_five-seven` still matches section 3 (if the human rebuilt the model, re-read the lengths and update the fallbacks); the 8 source hashes and the converted hash of 4.3 re-read.

### 8.4 Evidence (rules: worktree with its own `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, test build, logs and small screenshots in `evidence/`)

1. **Import:** the block installs 8 files (1 `converted ... 16-bit PCM mono` line), `skin five-seven: v_five-seven.mdl copied (sha256 d056b7c4...)`, `p_five-seven.mdl copied (5ab9e250...)`; total line `361`; the P90 files unchanged.
2. **Self-tests** green (the new ones not skipped).
3. **SP** `de_dust2_cz`, profile Primary `ak47`, Secondary `fiveseven`: draw_initial with the slide release heard, no `S_LoadSound` warning; screenshots: idle, a tilted draw and reload, a shot (flash at the muzzle: R2; shell from the port, offsets tuned), third person standing and crouched (`onehanded`). Semi: 5 pulls = 5 `TFSHOT` lines >= 0.15 s apart; holding fires one; T refused. Empty -> `shoot_empty`, one click. Reload 21 and 20. Shared reserve with a P90 (`give weapon_p90`). Drop (G) with the AK carried; pick up again; touching a dropped Five-seveN while holding the USP is refused.
4. **MP** `+maxplayers 4` with a second client and bots: the same on the host; the client sees the hold and the dropped p_ model on the floor.
5. **Armoury (SP and MP):** `tf_dev_armoury 27` gives it in Semi; with the USP held it refuses and stays.
6. **fy_ / as_:** melee-only spawn on `fy_dust_c11`, pick-up from `tf_dev_armoury 27`; `as_oilrig` non-VIP keeps it at spawn.
7. **Ground fit:** standing view and close side view, side by side with the Desert Eagle's (same spots).
8. **Real-build smoke run** SP and MP: spawn with it, fire, reload, drop / pick up; no `Host_Error`.

## 9. Done when

The Five-seveN is chosen from the loadout, given at spawn, found in item-27 armouries and as `weapon_fiveseven`, dropped / picked / lies on the floor, and fires with the section-1 numbers in SP and MP, 20 + 1, from the shared 5.7 mm reserve; every self-test passes; test and real builds succeed; evidence in `evidence/`; FGD (CRLF), data file, sprite txt, event script and import lines in the hl PR; nothing third-party committed; every CLAUDE.md new-weapon rule met (named set, chamber, sustained defaults, catalogue row, `BulletForWeapon` row, FGD, ground row, `call :skin five-seven`, no `w_`, real-unit speed, SP/MP parity, not on the as_ ban list by rule).

## 10. Decisions of the human (2026-12-16, relayed by the coordinator)

| # | Question | Decision |
|---|---|---|
| Q1 | Model sound paths | **(a)** installed under the model's baked paths `sound/weapons/fiveseven/fiveseven_*.wav` (accepted deviation, as the Galil, TMP and UMP-45); the human's model folder is not edited |
| Q2 | Bots | Bots keep the HK USP as their default pistol and never get the Five-seveN. (P15bn.1 later adds the TMP as an allowed bot secondary beside the USP; the Five-seveN stays out of the bot pool.) |
| Q3 | Names | Approved: "Five-seveN" in the loadout menu, "FIVE-SEVEN" on the HUD |

Recorded, not blocking: **R1** the shell is the 5.7 mm rifle shell the P90 ejects (CS uses the pistol shell for this gun; TF keys shells by ammo type). **R2** attachment 0 is the `silencer_mount` bone at (0, 0, 0): if the first-person flash is not at the muzzle, the developer reports it with a screenshot (the model is the human's; it is not edited).
