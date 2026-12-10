# P15ay.2: the Galil (CS Galil handling; Full-Auto; 5.56 NATO; chambered round), loadout, bots, armoury item 22: architecture design

- **Task:** P15ay.2 (`plans/2026-12-07_2026-12-11/p15ay2-galil/`). Feature ID: **F15ay.2** (`features.md`).
- **Depends on:** **P15ay.1** (the Desert Eagle; **stacked**: it changes the armoury table to 22 rows, the registry to 29 rows, the catalogue to 23 rows and the import
  total to 323, which this task continues from), **P15aw** (the TMP: the latest new-weapon template), **P15au.1** (`CBasePlayerGun`), **P15u / P14v** (the AK-47: the
  closest rifle template, Rifle accuracy profile with offsets, `CsKickBack`), P15ao / P15ap (the M4A1 / Scout: the p_ model build and the back row), P11f / P15v
  (chamber), P12e / P12p (armoury), P13l / P13p (data files, p_ as world model), P15aq.1 (loadout catalogue), P15as.3 / .5 (knife, fy_/aim_), P14b (bot classes).
- **Branches:** fork `redplane/PrimeXT` **`tf/p15ay2-galil`** from the `tf-base-N` tag P15ay.1 creates (if P15ay.1 is not merged yet when the work starts: from
  `tf/p15ay1-deagle`, rebased onto that tag before the PR), PR into `master`, tag `tf-base-N+1`; hl **`features/p15ay2-galil`** (from `features/p15ay1-deagle` or `main`
  after its merge) bumps the gitlink and carries the content (FGD, data file, sprite txt, event script), the import lines, the docs and the plan. No engine change, no
  mainui change. Work in a worktree with its own `dist`.
- **Status: READY** (after P15ay.1). The human approved the requirement and the design with the request (2026-12-10, relayed by the coordinator). The existing self-test
  changes of section 8.2 are consequences of adding a weapon and of the armoury item 22; the developer re-lists them in the implementation plan. Defaults D9, D10, D12,
  D13 stand unless the human objects; none blocks.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_galil`** (the CS class name: a CS map's `weapon_galil` and the `game_player_equip` key give the TF Galil with no alias), asset code **`galil`** (no digits, no hyphen; class = `weapon_` + code), wire token `galil`, fire event `galil` (`events/galil.sc`), display name **"Galil"** (registry HUD name `"GALIL"`); skins folder `build_galil` = the code, so the import line is `call :skin galil`. Data file `weapon_galil.json`. | architect |
| D2 | Weapon id | `WEAPON_GALIL 42`: the next free id after the Desert Eagle's 41 (6-bit `m_iId`; 59-63 are test-build dev weapons). | architect |
| D3 | Slot / HUD | **Primary** (`iSlot 0`, key 1, `iItemSlot() 1`), **position 18** (0-17 taken: 0 dev primary .. 16 MP5, 17 TMP), `ITEM_FLAG_SELECTONEMPTY`, `iWeight 25` ([RGD] `GALIL_WEIGHT`). | CS ([RGD] `wpn_galil.cpp` iSlot 0) / architect (position) |
| D4 | Fire mode | `tf_trigger::kFullAutoOnly` (the CS Galil is automatic and has no mode switch; the human: "the same as Counter strike"): T refused, `ArmouryMode` gives Full-Auto. | CS / human |
| D5 | Handling numbers | [RGD] ReGameDLL_CS `1f16a7f2` `wpn_galil.cpp`, `weapons.h:2028-2036` (constants verified in `.tools\p10a\weapons.h`: damage **30**, range modifier **0.98**, reload **2.45 s**, accuracy divisor **200**), `weapontype.h` (magazine **35**, give 35, weight 25). From `wpn_galil.cpp` (**not vendored**: the developer fetches `1f16a7f2` and checks every number below; **a different number in the source wins and is noted in the PR**): cycle **0.0875 s**; distance **8192** (penetration 2 not modelled); spread air `0.04 + 0.3 x acc`, moving (CS: > 140 u/s) `0.04 + 0.07 x acc`, otherwise `0.0375 x acc` (CS has no ducking term); acc = shots^3 / 200 + 0.35 (max 1.25), 0.2 at rest (Deploy, Reload); KickBack order moving (speed2D > 0), air, ducking, standing: moving `1.0, 0.45, 0.28, 0.045, 3.75, 3.0, 7`, air `1.2, 0.5, 0.23, 0.15, 5.5, 3.5, 6`, ducking `0.6, 0.3, 0.2, 0.0125, 3.25, 2.0, 7`, standing `0.65, 0.35, 0.25, 0.015, 3.5, 2.25, 7`; `NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`; underwater: dry click 0.15 s (TF's shared underwater rule applies as for the AK-47). As the AK-47 (P14v): the CS integer division in `shots^3 / 200` is not copied (float division, the Rifle profile code), and the CS 140 u/s moving threshold becomes the shared linear speed blend. | CS reference |
| D6 | Ammo | The existing **`556nato`** type (id 20, MaxCarry 180, shared with the FAMAS G2, AUG A1, AR-10, SG 552, M4A1). Give 35, a new Galil brings **105** reserve (3 magazines, the TF pattern). A new bullet row **`BULLET_PLAYER_556_GALIL`** (30 / 0.98 / 8192), **appended** to `Bullet` (after P15ay.1's `BULLET_PLAYER_50AE_DEAGLE`). Shell `TF_AMMO_SHELL( "556nato" )` (installed by the FAMAS block). | architect |
| D7 | Chamber, accuracy, RPM | `GALIL_CHAMBER true` (35 + 1; CLAUDE.md chamber rule, not a named exception); sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row: the human named no override; the AK-47's 2 % is its own); rate of fire: none (0 / 0, the 0.0875 s cycle). | CLAUDE.md |
| D8 | Hold, class | `GALIL_HOLD_EXT "ak47"` ([RGD] `wpn_galil.cpp` Deploy; every TF rifle's hold), `WeaponClass::Rifle`. | CS reference |
| D9 | Weight | `GALIL_WEIGHT_KG 4.4f` (IMI Galil AR about 3.95 kg + a loaded 35-round magazine about 0.5 kg); speed `tf_speed::PenaltyFromWeight( 4.4 )` = 16.5 u/s, so 131.0 u/s in hand. | architect (default) |
| D10 | Armoury | CS item **22** (`ARMOURY_GALIL`, [RGD] `weapons.h` enum: `ARMOURY_MP5NAVY` = 0 ... `ARMOURY_SG550` 21, `ARMOURY_GALIL` 22, verified in `.tools\p10a\weapons.h:81-103`): new row `{ 22, "weapon_galil", "Galil" }` **appended** (index 22, after P15ay.1's Colt Python at 21, so `At( 0..21 )` keep their indices). The self-test that used item 22 as "unmapped" moves to item 16 (`item_kevlar`). The FGD item list gains `22`, which the CS FGD never had (a ReGameDLL number, like 20, 21, 24, 25, 29). | human (CS item), number = CS |
| D11 | Sounds (the human: "Galil weapon sound could be found in ...\z7_galil_mar_1\sound") | Fire `galil-1.wav` -> `sound\weapons\galil\galil.wav` (no second fire sound: `galil-2.wav` is byte-identical). The v_ model is **recompiled** (D12) so its events play Galil flat paths, installed from the download: `galil_boltpull.wav` -> `sound\weapons\galil_boltpull.wav`, `galil_clipout.wav` -> `sound\weapons\galil_clipout.wav`, `galil_clipin.wav` -> `sound\weapons\galil_clipin.wav` (the AK-47 keeps its own `ak47_*` files). `galil_foldback.wav` is not used. Dry click: CS `dryfire_rifle.wav` -> `sound\weapons\galil\dryfire_galil.wav`. HUD: CS `640hud17.spr` / `640hud18.spr` -> `sprites\weapons\galil\select_galil.spr` / `select-active_galil.spr` (the CS Galil cell `0 45 170 45`, from CS `weapon_galil.txt`). The 5.56 HUD icon and shell come from the FAMAS block. No existing row installs to a `galil` path (checked 2026-12-10). | human (source), architect (mapping) |
| D12 | v_ recompile | In `D:\big-projects\tactical-force\skins\build_galil` (the human's folder, written only for this, as the coordinator decided): copy `v_galil.mdl` to **`v_galil_before_sound_names.mdl`**, edit **`v_sequences.json`** (the source of the QC) replacing `weapons/ak47_boltpull.wav`, `ak47_clipout.wav`, `ak47_clipin.wav` by `weapons/galil_boltpull.wav`, `galil_clipout.wav`, `galil_clipin.wav` (same frames), run `python -I make_v_qc.py` (it rewrites `v_galil.qc`), then `..\studiomdl.exe v_galil.qc` (log to `v_compile.log`). Only events change; check after the compile: 11 sequences, same frame counts and fps, the event table of section 3. | coordinator decision |
| D13 | p_ model | **Built** in `build_galil` by a new **`make_p_galil.py`** (template `build_deagle\make_p_deagle.py`, helpers `build_m4a1\mdllib` and the `smdlib` the rifle scripts use): copy `C:\Games\Counter-Strike Condition Zero\cstrike\models\p_galil.mdl` (the more detailed one; the CS 1.6 `cstrike\models\p_galil.mdl` is the fallback) to `build_galil\ref\p_galil_cz.mdl`; Bip01 chain + idle pose from it; gun bone `galil` under `Bip01 R Hand` at the CS gun bone's world transform; gun mesh = the right-handed v_ gun (`GALIL` body, no arms) in its idle pose, placed by the ICP + Umeyama fit onto the CS p_ gun (rotation and position; det +1 vs the v_ gun, so the p_ is right-handed like the v_); **scale 1.0** (the human, 2026-12-08: the p_ gun is the v_ gun's size; the v_ gun is about 35 units long, a real Galil AR is 38.5 in) unless the fit shows the v_ gun differs from the CS p_ gun length by more than 25 %, then the CS length ratio (the Scout precedent, reported). Bones under the gun: `flash` (v_ attachment 0), `bolt` (v_ attachment 1, shell), `silencer_mount`; `target_view` an extra root bone; attachments in v_ order (0 flash, 1 shell, 2 `silencer_mount`, 3-5 `target_view`). Sequences `idle` (handle forward) and `idle_empty` (handle locked back, the v_ `_empty` pose of the `bolt` bone; equal to idle if the handle is not a separate part). Outputs `p_galil.qc`, `p_galil_*.smd`, `p_galil_anims\`, `p_galil.mdl`, `p_compile.log`. Judged on screenshots: third person standing and crouched (the "ak47" hold: hands on grip and handguard), on the back (D14), on the ground. | coordinator / human 2026-12-08 (scale) |
| D14 | Back / ground rows | `content/tactical-force/data/weapons/weapon_galil.json`: `backWeapon` slot 0 (the `Bomb` frame; start `tf_dev_backweapon_start galil` or `tf_dev_backweapon_fit galil save`, then `tf_dev_backweapon_id` / `_ofs` / `_ang` and `tf_dev_backweapon_print save`) and `ground` (`tf_dev_groundweapon_start galil save`, then `_id` / `_ofs` / `_ang`, `tf_dev_groundweapon_print save`), judged on screenshots (back: right side and behind-right, standing; ground: standing view and close side view). | CLAUDE.md |
| D15 | Bots | `{ WEAPON_GALIL, BotClass::Rifleman }` (the AK-47 / FAMAS / AUG / SG 552 / M4A1 class). | human (rifleman class) |

## 1. Goal

A player (or a rifleman bot) can carry the Galil in the Primary slot, find it in CS item-22 armouries and on the floor, and it handles like the Counter-Strike Galil
(Full-Auto, 5.56, 35 + 1), in single-player and multiplayer.

## 2. Behaviour (per value, with its source)

| Property | Value | Source |
|---|---|---|
| Slot / HUD | Primary, key 1, `iSlot 0`, `iPosition 18`, `iItemSlot() 1`, `ITEM_FLAG_SELECTONEMPTY`, `iWeight 25` | D3 |
| Magazine | 35 (+1 chambered after a reload with a round loaded) | [RGD] `GALIL_MAX_CLIP`; D7 |
| Give / reserve | 35 / 105, ammo `556nato` (MaxCarry 180 shared) | [RGD] `GALIL_DEFAULT_GIVE`; D6 |
| Cycle | 0.0875 s (~686 RPM), Full-Auto only | D4, D5 |
| Damage | 30, range modifier 0.98, distance 8192, one hit | D5 |
| Spread | profile `kGalil`, Rifle kind: scale tier air 0.3 / move 0.07 / duck 0.0375 / stand 0.0375, offsets air 0.04 / move 0.04 / duck 0 / stand 0 (both modes equal), acc rest 0.2, base 0.35, divisor 200, max 1.25, exponent 3 | D5 |
| Recoil | `galil::KickFor` (moving, air, ducking, standing in that priority), the CS `KickBack` tables of D5 through `tf_recoil::CsKickBack`, kick direction networked in `iuser3` | D5 |
| Sustained accuracy | defaults: drop 1 % per round, min 70 %, stable 1.5 s (1.2 s crouched) | D7 |
| Dry fire | one click per press, 0.2 s, `weapons/galil/dryfire_galil.wav` | the AK-47 pattern |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`), fallbacks only when the model cannot be read; `target_view` tilt automatic | P15p / P15u / P15r |
| Model lengths (s) | draw / draw_empty 0.5667, draw_initial 1.1429, shoot / shoot_empty 0.7143, reload 1.8333, reload_empty 2.6333, holster / holster_empty 0.4333 | the human's model (section 3) |
| Third person | hold `"ak47"`, `WeaponClass::Rifle`; p_ model of D13; drawn on the back while not in hand | D8, D13, D14 |
| Report / flash | `NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`, `EF_MUZZLEFLASH`, tracer on; v_ event 5001 option 22 (sprite 2); occlusion flash radius 30 (the assault-rifle row) | D5; the model |
| Shells | ejected (v_ attachment 1, the `bolt` bone), `TF_AMMO_SHELL( "556nato" )`; first-person offsets `GALIL_SHELL_UP / _FORWARD / _RIGHT` start at the AK-47's (-8, 10, 6), tuned by eye on a shot screenshot | P11h |
| Speed | `tf_speed::PenaltyFromWeight( 4.4 kg )` | D9 |
| Sounds | fire `weapons/galil/galil.wav`; model-played `weapons/galil_boltpull.wav`, `galil_clipout.wav`, `galil_clipin.wav` | D11 |

SP / MP: shared weapon-context and table code; the loadout, armoury, drop, pick-up and back-weapon paths are already shared (P14z, P15aq.1). Bots are MP only.

## 3. The human's model (read from `D:\big-projects\tactical-force\skins\build_galil`)

`v_galil.mdl` (QC `v_galil.qc` from `v_sequences.json`; frame counts from `v_galil_anims\*.smd`):

| name | frames | fps | length (s) | events after D12 (before) |
|---|---|---|---|---|
| idle | 1 | 30 | 0 (loop) | |
| idle_empty | 1 | 30 | 0 (loop) | |
| draw | 18 | 30 | 0.5667 | |
| draw_initial | 41 | 35 | 1.1429 | 5004 @15 `weapons/galil_boltpull.wav` (`ak47_boltpull`) |
| draw_empty | 18 | 30 | 0.5667 | |
| shoot | 26 | 35 | 0.7143 | 5001 @0 option 22 |
| shoot_empty | 26 | 35 | 0.7143 | 5001 @0 option 22 |
| reload | 56 | 30 | 1.8333 | 5004 @11 `galil_clipout`, @25 `galil_clipin` (`ak47_*`) |
| reload_empty | 80 | 30 | 2.6333 | as reload, plus @62 `galil_boltpull` |
| holster | 14 | 30 | 0.4333 | |
| holster_empty | 14 | 30 | 0.4333 | |

Attachments: 0 muzzle (`a1`), 1 shell ejection (`bolt`, the charging handle), 2 `silencer_mount`, 3-5 `target_view`. Bodies: `GALIL` (gun), `hands`.
Not used: the download's `variations\` (optics) and its images.

## 4. Contract

### 4.1 `game_shared/weapons/galil.h` (new; template `ak47.h`, header layout `tmp.h`)

```cpp
#define WEAPON_GALIL		42	// the next free id of the 6-bit m_iId range after the Desert Eagle's 41 (59-63 are test-build dev weapons)
#define GALIL_CODE		"galil"	// class weapon_galil = weapon_ + code; models/weapons/galil/{v,p}_galil.mdl; skins folder build_galil
#define GALIL_P_MODEL		TF_WEAPON_MODEL( GALIL_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground, armoury, back)
#define GALIL_HOLD_EXT		"ak47"	// [RGD] wpn_galil.cpp Deploy; every TF rifle's hold
#define GALIL_CLASSNAME		weapon_galil
#define GALIL_MAX_CLIP		35	// [RGD] weapontype.h GALIL_MAX_CLIP
#define GALIL_DEFAULT_GIVE	35	// [RGD] weapontype.h GALIL_DEFAULT_GIVE
#define GALIL_DEFAULT_CARRY	105	// 3 magazines (the 5.56 carry limit is 180, shared with the FAMAS, AUG, AR-10, SG 552, M4A1)
#define GALIL_AMMO		"556nato"
#define GALIL_WEIGHT		25	// [RGD] weapontype.h GALIL_WEIGHT
#define GALIL_WEIGHT_KG		4.4f	// D9
#define GALIL_CYCLE_TIME	0.0875f	// [RGD] wpn_galil.cpp PrimaryAttack
#define GALIL_RELOAD_TIME	2.45f	// [RGD] weapons.h GALIL_RELOAD_TIME (NPC / third-person fallback; the named set reads the model)
#define GALIL_DRY_DELAY		0.2f
#define GALIL_DAMAGE		30	// [RGD] weapons.h GALIL_DAMAGE
#define GALIL_RANGE_MODIFIER	0.98f	// [RGD] weapons.h GALIL_RANGE_MODIFER
#define GALIL_DISTANCE		8192.0f	// [RGD] GalilFire FireBullets3( ..., 8192, 2, ... ) (penetration is not modelled)
#define GALIL_CHAMBER		true	// CLAUDE.md chamber rule: 35 + 1 after a reload with a round left, 35 from empty
#define GALIL_EJECTS_SHELLS	true
#define GALIL_TRACER		true
#define GALIL_TRIGGER_MODES	tf_trigger::kFullAutoOnly	// the CS Galil: automatic, no mode switch
static_assert( tf_trigger::IsValidDef( GALIL_TRIGGER_MODES ), "P15ay.2: the Galil mode table is valid" );
// sustained-fire accuracy: the defaults (no override named, so no SustainedFor row)
// used only when the model cannot be read; frame counts and fps of the human's v_galil.qc
#define GALIL_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 26, 35.0f )	// shoot, shoot_empty: 0.7143 s
#define GALIL_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 18, 30.0f )	// draw, draw_empty: 0.5667 s
#define GALIL_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 41, 35.0f )	// draw_initial (charging handle): 1.1429 s
#define GALIL_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 56, 30.0f )	// reload: 1.8333 s
#define GALIL_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 80, 30.0f )	// reload_empty: 2.6333 s
#define GALIL_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 14, 30.0f )	// holster, holster_empty: 0.4333 s
#define GALIL_NAMED_ANIMS	true	// the model plays weapons/galil_boltpull, galil_clipout, galil_clipin from baked flat paths (D12)
#define GALIL_LAST_SHOT_ANIM	-1
#define GALIL_SHELL_UP		-8.0f	// start values (the AK-47's); tuned by eye on a first-person shot screenshot
#define GALIL_SHELL_FORWARD	10.0f
#define GALIL_SHELL_RIGHT	6.0f

namespace galil { kKickMove, kKickAir, kKickDuck, kKickStand (D5); const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D ); }	// moving first (speed2D > 0), then air, ducking, standing (the AK-47 order)

class CGalilWeaponContext : public CBasePlayerGun
{
public:
	CGalilWeaponContext() = delete;
	CGalilWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, GALIL_CHAMBER, GALIL_EJECTS_SHELLS, GALIL_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "galil" event
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;		// slot 0, position 18, 556nato, MaxClip 35, weight 25, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( v_galil, GALIL_P_MODEL, tf_weapon_anim::kFromSet, GALIL_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return GALIL_P_MODEL; }
	void PrimaryAttack() override;				// the AK-47 body with the Galil constants: dry click, else ConsumeShotSpread( ModeForTrigger ), FireBullets( 1, ..., GALIL_DISTANCE, spread, BULLET_PLAYER_556_GALIL, seed ), SendNamedShootAnim( m_iClip == 0 ), CsKickBack( galil::KickFor(...) ), event, GetNextPrimaryAttackDelay( GALIL_CYCLE_TIME ); NORMAL_GUN_VOLUME, BRIGHT_GUN_FLASH; the TFSHOT log lines
	void SecondaryAttack() override {}
	void Reload() override;					// DefaultReload( GALIL_MAX_CLIP, tf_weapon_anim::kFromSet, GALIL_RELOAD_TIME )
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// the TMP switch with the GALIL constants; idle -> 0
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( GALIL_CODE, "dryfire" )
	float WeightKg() const override { return GALIL_WEIGHT_KG; }
	void WriteNetExtra( WeaponNetExtra &out ) const override { out.iuser3 = m_iKickDirection; }
	void ReadNetExtra( const WeaponNetExtra &in ) override { m_iKickDirection = in.iuser3; }
	int m_iKickDirection;	// CS m_iDirection, networked in weapon_data_t.iuser3
	uint16_t m_usFireGalil;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CGalilWeaponContext> { static constexpr int32_t value = WEAPON_GALIL; };
```

### 4.2 Server, client, tables

| Where | Contract |
|---|---|
| `server/weapons/weapon_galil.{h,cpp}` (new) | `class CGalil : public CBasePlayerWeapon` (`Spawn`, `Precache`), `LINK_ENTITY_TO_CLASS( weapon_galil, CGalil )`; precaches the v_ and p_ models, `weapons/galil/galil.wav`, the dry click, the three model sounds of D11, the 5.56 shell, the event; **no `w_` model** (Spawn sets `GALIL_P_MODEL`) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_galil" )` next to the M4A1 |
| `client/weapon_predicting_context.cpp` | `case WEAPON_GALIL:` creates `CGalilWeaponContext` |
| `client/events/galil_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CGalilFireEvent` (template `CAK47FireEvent`): `EV_WeaponAnimation( iparam1 )`, muzzle light, tracer, shell from `GALIL_SHELL_*`, sound `weapons/galil/galil.wav`; `RegisterGalilEvents()` hooks `TF_WEAPON_EVENT( "galil" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_556_GALIL` **appended** at the end of `Bullet` |
| `game_shared/weapons/tf_ballistics.cpp` | `{ BULLET_PLAYER_556_GALIL, GALIL_DAMAGE, GALIL_RANGE_MODIFIER, GALIL_DISTANCE, "Galil 5.56 NATO" }` |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kGalil = { Rifle, { 0.3f, 0.07f, 0.0375f, 0.0375f }, { same }, 0,0,0,0, 0,0,0, 0.4f, 0.0225f, 15, "Galil", {}, {}, { { 0.04f, 0.04f, 0.0f, 0.0f }, { 0.04f, 0.04f, 0.0f, 0.0f }, 0.2f, 0.35f, 200.0f, 1.25f, 3 } }` (comment with the [RGD] formula, as `kAK47`); row `{ WEAPON_GALIL, &kGalil }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_GALIL, GALIL_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | `{ GALIL_CODE, "weapon_galil", WEAPON_GALIL, "GALIL", GALIL_TRIGGER_MODES, WeaponClass::Rifle, GALIL_P_MODEL, GALIL_WEIGHT_KG, GALIL_LAST_SHOT_ANIM, GALIL_HOLD_EXT, GALIL_NAMED_ANIMS },	// P15ay.2` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_galil", "galil", Slot::Primary, "Galil" },	// P15ay.2` (alphabetical: after `weapon_famasg2`, before `weapon_m3`) |
| `game_shared/weapons/tf_armoury.{h,cpp}` | `#include "weapons/galil.h"`; last row `{ 22, "weapon_galil", "Galil" },	// P15ay.2: [RGD] weapons.h ARMOURY_GALIL = 22 (a ReGameDLL item, like the FAMAS 20 and SG550 21); appended so At( 0..21 ) keep their indices`; the header's numbering comment (22 -> Galil) |
| `server/entities/armoury_entity.cpp` | header comment: `22 -> weapon_galil` |
| `game_shared/bot/tf_bot_loadout.cpp` | `{ WEAPON_GALIL, BotClass::Rifleman }` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 42:` in the SMG / assault-rifle flash row (30) |
| `game_shared/npc/tf_npc_weapon.cpp` | **no row** (NPCs out of scope) |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_galil.json` (new, committed) | `{ "version": 1, "class": "weapon_galil", "backWeapon": { "slots": [ { "slot": 0, "origin": [...], "angles": [...] } ] }, "ground": { "origin": [...], "angles": [...] } }`, tuned per D14 |
| `content/tactical-force/sprites/weapon_galil.txt` (new, committed) | the `weapon_famasg2.txt` layout: `weapons/galil/select_galil` and `weapons/galil/select-active_galil` cell `0 45 170 45` (320 and 640 rows), ammo `ammo/556nato/hud_556nato 0 96 24 24`, the two crosshair rows |
| `content/tactical-force/events/galil.sc` (new, committed) | the one-line event script (the `tmp.sc` comment pattern) |
| `content/tactical-force/tactical-force-cs.fgd` | armoury `item(choices)`: new `22: "weapon_galil (CS Galil) [TF]"` between 21 and 24; header comment: "items 20, 21, 22, 24, 25 and 29 were added", the kept list gains "22 Galil"; `game_player_equip`: the `weapon_galil` key label `"Give Galil [TF]"` (was "CS 1.6 Galil (556natobox)"). **Keep CRLF** |
| `scripts/import-dev-assets.bat` | a new env var **`TF_GALIL_SOUND_DIR`** (default `%USERPROFILE%\Downloads\z7_galil_mar_1\sound\weapons`, documented in the header list, read as data only) and a new **all-or-nothing Galil block** after the Desert Eagle block (every source checked first): `galil-1.wav` `01c6de7d4f5b90e7f993ed2afff212e887df9bd7f0606f4aaa7a4673ae39665b` -> `sound\weapons\galil\galil.wav`; `galil_boltpull.wav` `62bc4a80f4f38bcae5f3672d9fcadd122fdf7ead85a3386835f7e96beb8535ee` -> `sound\weapons\galil_boltpull.wav`; `galil_clipout.wav` `3db73553e8762d64ca4b8c2d955eb54217b239bbf5bd84b91528c23b169b3917` -> `sound\weapons\galil_clipout.wav`; `galil_clipin.wav` `76fb8d96e3ff01598fe86369e68bafa4c038baa8a58e2eea831962a1ec6beca2` -> `sound\weapons\galil_clipin.wav`; `%CS%\sound\weapons\dryfire_rifle.wav` `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` -> `sound\weapons\galil\dryfire_galil.wav`; `%CS%\sprites\640hud17.spr` `02e09b29df1e6f0b2c2173673a5393080cd62065bb94e3f411c82f95eb2e4aaa` -> `sprites\weapons\galil\select_galil.spr`; `%CS%\sprites\640hud18.spr` `d6cad1936c57d16063fc1e0dfe85f543f46ec20209b6ccafa787c8ca260e60ee` -> `sprites\weapons\galil\select-active_galil.spr` (**7 files**; hashes read on this machine 2026-12-10; PCM WAV, plain `:row`). The block comment says the 5.56 HUD icon and shell come from the FAMAS block (install it too). One line `call :skin galil` (after `call :skin deagle`) copies `build_galil\v_galil.mdl` and `p_galil.mdl`. Header: the weapon list gains "Galil", the exit-code line gains "the Galil files (7, P15ay.2)", the totals `323` -> `330`. |
| `game/primext/TACTICAL_FORCE.md` | a Galil section (values and sources, the sound mapping D11, the recompile D12, the p_ build D13); the armoury section gains **22 Galil** (`weapon_galil`) |
| `README.md` | the weapon list (Galil paragraph); the armoury paragraph: "22 the Galil", reserve 105 |

## 5. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_GALIL_SOUND_DIR` | the Galil sound download folder (holds `galil-1.wav`, `galil_boltpull.wav`, `galil_clipout.wav`, `galil_clipin.wav`) | optional | `%USERPROFILE%\Downloads\z7_galil_mar_1\sound\weapons` | `D:\downloads\z7_galil\sound\weapons` | `scripts\import-dev-assets.bat` | `if "%TF_GALIL_SOUND_DIR%"=="" set ...`; every file SHA-256 pinned, a missing or different file skips the whole block with one line |

Existing: `CS_ROOT`, `TF_SKINS_DIR`. Evidence runs keep `TF_LOADOUT_DIR` (scratch) and `TF_EXPECT_KIND=test`. Not secrets.

## 6. Database / API

- **Database changes:** none. **API changes:** none (no new network message; `weapon_data_t` `iuser3` kick direction, `m_iWeaponState`, the accuracy fields).

## 7. Files to create / change (summary)

Fork (`game/primext`): new `game_shared/weapons/galil.{h,cpp}`, `server/weapons/weapon_galil.{h,cpp}`, `client/events/galil_fire_event.{h,cpp}`; changed
`client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`,
`game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_armoury,tf_occlusion}.*`, `game_shared/tf_loadout_choice.cpp`,
`game_shared/bot/tf_bot_loadout.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, the self-test files of section 8, `TACTICAL_FORCE.md`.
hl: `content/tactical-force/{data/weapons/weapon_galil.json, sprites/weapon_galil.txt, events/galil.sc, tactical-force-cs.fgd}`, `scripts/import-dev-assets.bat`,
`README.md`, the gitlink, this plan and its evidence. Outside both repos (never committed): in `build_galil`, `v_sequences.json`, `v_galil.qc`, `v_galil.mdl`,
`v_compile.log`, the backup `v_galil_before_sound_names.mdl` (D12), and `make_p_galil.py`, `ref\p_galil_cz.mdl`, `p_galil.qc`, `p_galil_*.smd`, `p_galil_anims\`,
`p_galil.mdl`, `p_compile.log` (D13).

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestGalil` (`client/tf_weapons_selftest.cpp`, the `TestTMP` pattern) | constants (35, 35, 105, 30, 0.98, 8192, 0.0875, 556nato, chamber, ejects, tracer, weight 25 / 4.4 kg); registry row (`galil` / `weapon_galil` / id 42 / "GALIL" / Rifle / `kFullAutoOnly` / named anims / p_ model / hold `ak47`); `Resolve( "galil" )`, `Resolve( "weapon_galil" )`; bullet row 30 / 0.98 / 8192; carry 105 (<= MaxCarry 180); accuracy profile `kGalil` with the D5 numbers; `GetItemInfo` slot 0 / position 18 / MaxClip 35 / weight 25 / SELECTONEMPTY; `iPosition < MAX_WEAPON_POSITIONS`; armoury `Find( 22 )` -> `weapon_galil`, csName "Galil", `At( 22 )`, `ModelFor == GALIL_P_MODEL`; `ArmouryMode( GALIL_TRIGGER_MODES ) == kFullAuto`; bot `ClassForPrimary( WEAPON_GALIL )` = Rifleman; catalogue `galil` in Slot::Primary; asset path macros (`models/weapons/galil/v_galil.mdl`, `weapons/galil/galil.wav`, `weapons/galil/dryfire_galil.wav`) shorter than 64 |
| `TestGalilContext` (`client/tf_trigger_selftest.cpp`, the AK-47 sim pattern) | default sustained values (70, 1, 1.5); `NextSupported` from Full-Auto stays Full-Auto (T refused); Full-Auto held fires every 0.0875 s; the dry click with clip 0 (one per press, 0.2 s); reload: 10 -> 36, 35 -> 36, 36 refused, 0 -> 35, 10 with 1 reserve -> 11, no reserve refused (every chamber branch); first deploy next attack = `GALIL_DRAW_INITIAL_ANIM_TIME`, second = `GALIL_DRAW_ANIM_TIME`; after a shot `m_flShootAnimEnd` = `GALIL_SHOOT_ANIM_TIME`; `galil::KickFor` returns move / air / duck / stand in that priority (every branch) |
| `TestGalilNamedSet` (`client/tf_weapon_anim_selftest.cpp`, the `TestTMPNamedSet` pattern) | `UsesNamedAnims()`; `FallbackAnimLength` every role (Draw / DrawEmpty 17/30, DrawInitial 40/35, Shoot / ShootEmpty 25/35, Reload 55/30, ReloadEmpty 79/30, Holster / HolsterEmpty 13/30, Idle 0); the installed model's ten lengths by label within 1 ms (SKIP when not installed) |
| `TestMigratedModelsComplete` | the installed `v_galil.mdl` has the 11 named sequences (automatic from the registry row) |
| `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry` | pass with the Galil rows (routine) |
| `TestGunBase` (P15au.1) | the Galil is a gun with `BurstRounds() == 0` (one added line) |
| `TestMuzzleFlash` | the row `{ WEAPON_GALIL, 22, 2 }` (option 22 of the human's model) |

### 8.2 Existing tests that must change (consequences; approved with the design, re-listed by the developer at the plan)

Non-routine (they encode "item 22 is unmapped"; CS item 22 is now the Galil):

| File:line (`tf-base-196`, shifted by P15ay.1) | Today | After |
|---|---|---|
| `client/tf_weapons_selftest.cpp:1091` | `Find( 22 ) == NULL` "22 stays unmapped" | `Find( 16 ) == NULL` "16 (item_kevlar) stays unmapped; 22 is the Galil since P15ay.2" |
| `client/tf_weapons_selftest.cpp:2660` (`TestArmoury` "others" loop) | 22 not in the mapped list | `i != 22` joins the mapped list |

Routine (every new weapon edits them; found by grep, a few more may surface at the first run; any non-count failure: stop and report):

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp` every `tf_armoury::Count() == 22` (P15ay.1 values) | `22` -> `23` |
| `client/tf_trigger_selftest.cpp:230`, `:2555` | `tf_weapon_registry::Count() == 29` -> `30` |
| `client/tf_loadout_selftest.cpp:79` (and the Primary count) | catalogue 23 -> 24 rows, Primary 16 -> 17 |
| `client/tf_bot_selftest.cpp:1029` and the class list message | primaries 16 -> 17; "Rifleman = AK-47, FAMAS, AUG, SG 552, M4A1" gains the Galil |
| the "one context per registry weapon" lists: `TestChamberRule`, `TestRateOfFireTable`, `TestGunBase`, the P13m source list, the P14p empty list | `CGalilWeaponContext` joins each; `noChamber` unchanged; `TestGunBase` guns +1 |
| `client/tf_weapon_anim_selftest.cpp` `TestNonMigratedUnchanged` | `WEAPON_GALIL` joins the migrated list ("P15ay.2: the Galil") |
| `client/tf_player_anim_selftest.cpp` (per-weapon hold rows, count check) | `{ "GALIL", "ak47", GALIL_RELOAD_TIME }` |
| `client/tf_accuracy_selftest.cpp:136` (ids with a profile) | `WEAPON_GALIL` joins the list |

### 8.3 Model checks (before the code; D12, D13)

- v_: `v_galil_before_sound_names.mdl` equals the old `v_galil.mdl` (SHA-256); the new `v_compile.log` has no error; 11 sequences with the frame counts and fps of
  section 3 and exactly its events (no `ak47_` path left).
- p_: `p_compile.log` has no error; `p_galil.mdl` has `idle` and `idle_empty`, bones `Bip01 ...`, the gun bone, `flash`, `bolt`, `silencer_mount`, `target_view`;
  attachments 0-5 in v_ order; the gun is right-handed (charging handle on the same side as on the v_); the size check of D13 reported.

### 8.4 Evidence (test build in the worktree's dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. `scripts\import-dev-assets.bat` into the worktree dist: the Galil block copies its 7 files, `skin galil: v_galil.mdl copied` and `p_galil.mdl copied`; the AK-47's
   `sound\weapons\ak47_*.wav` and the Desert Eagle files are unchanged (hashes before / after).
2. Self-tests green (totals, `TestGalil`, `TestGalilContext`, `TestGalilNamedSet`, `TestMigratedModelsComplete` not skipped).
3. **SP** `de_dust2_cz` with a scratch profile whose Primary is `galil` (and a secondary): spawn holding the Galil (`draw_initial` with the bolt sound on the first draw);
   screenshots: first-person idle, a tilted reload frame, a shot frame with the shell leaving the port, third person (the "ak47" hold, standing and crouched). Full-Auto
   held: `TFSHOT` every 0.0875 s; T refused (`TFTRIGGER`). Reload with rounds left -> 36 (clip-out / clip-in heard: no `S_LoadSound` warning for `weapons/galil_*`),
   from empty -> 35 (`reload_empty`, bolt sound). Drop (G) with the secondary and the knife carried: the secondary is selected; pick the Galil up again.
4. **MP** `+maxplayers 4` with a second client and bots: the same sequence on the listen host; the second client sees the third-person hold, the back weapon (Galil
   holstered, secondary in hand) and the dropped Galil; a rifleman bot carries a Galil at least once (`tf_bot` log or `tf_test_give`).
5. **Armoury (SP and MP):** `tf_dev_armoury 22` gives the Galil in Full-Auto; with another primary held it refuses (slot full) and stays; `tf_dev_armoury 16` is still
   removed; the `TFARMOURY` summary counts item 22 as kept.
6. **Screenshots for the human:** third person (D13), back (right side and behind-right, standing) and ground (standing view and close side view), tuned rows saved in
   `weapon_galil.json`.
7. Real-build smoke: SP and MP map load, spawn with the Galil from the scratch profile, fire, reload, `tf_dev_*` absent, no `Host_Error`.

## 9. Done when

- The Galil is chosen from the loadout, given at spawn, carried by rifleman bots, found in item-22 armouries, dropped / picked / carried on the back, and fires Full-Auto
  with the CS Galil numbers in SP and MP, chambered 35 + 1.
- Every self-test passes; x64 test and real builds succeed; the evidence of 8.4 is in `p15ay2-galil/evidence/`; no `Host_Error`.
- FGD (CRLF kept), data file, sprite txt, event script and import lines are in the hl PR; no third-party file is committed.
- Fork PR merged and tagged, hl gitlink bumped; `TACTICAL_FORCE.md` / README updated; every CLAUDE.md new-weapon rule met (named set, chamber true, sustained defaults,
  catalogue row, FGD, back and ground rows, `call :skin galil`, no `w_` model, real-unit speed, SP/MP parity).

## 10. Points the human may revisit (defaults applied; none blocks)

- **Q1 (D9)** weight 4.4 kg (131.0 u/s in hand).
- **Q2 (D6)** reserve 105 (3 magazines of 35).
- **Q3 (D13)** the p_ hold comes from the CS p_galil (the coordinator's choice); if it looks wrong with the "ak47" player sequences, the project rifle hold of
  `build_ak74\p_ak74` (the M4A1 / Scout scripts) is the fallback, chosen on screenshots.
- **Q4 (D5)** `wpn_galil.cpp` is not vendored in the repo: the D5 spread and kick values are the architect's reading of ReGameDLL; the developer confirms them from
  `1f16a7f2` before coding.
