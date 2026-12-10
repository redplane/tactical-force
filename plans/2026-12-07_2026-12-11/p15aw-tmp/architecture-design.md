# P15aw: the TMP (CS TMP handling; Semi and Full-Auto; chambered round), loadout and armoury_entity: architecture design

- **Task:** P15aw (`plans/2026-12-07_2026-12-11/p15aw-tmp/`). Feature ID: none yet (the product-owner adds a P15aw entry to `features.md`).
- **Depends on:** **P15au.1** (`CBasePlayerGun`), **P15au.2** (the MP5: `MAX_WEAPON_POSITIONS` 32, the 9 mm SMG pattern, the latest new-weapon template),
  P15j / P15an (the MAC-10: the same weapon shape, Semi + Full-Auto, one-handed hold, the CS cubic accuracy profile, named set), P15p / P15u (named set),
  P11f / P15v (chamber), P12e / P12p (armoury), P13l / P13p (data files, p_ as world model), P15aq.1 (loadout catalogue), P15as.3 / .5 (knife, fy_/aim_).
  Independent of P15av (Colt Python) and P15au.3 (gun-state move): whichever merges later rebases (the overlap is the self-test lists and, for P15au.3,
  the gun base members the TMP calls; the TMP uses only the public interface the MP5 / MAC-10 use today).
- **Branches:** fork `redplane/PrimeXT` **`tf/p15aw-tmp`** from the **latest `tf-base-N` tag when the work starts** (`tf-base-187` today), PR into
  `master`, tag `tf-base-N+1`; hl **`features/p15aw-tmp`** bumps the gitlink and carries the content (FGD, data file, sprite txt, event script), the import
  lines and the plan. No engine change, no mainui change.
- **Status: READY.** The human approved the requirement and the design with the request ("I only care about the final result", 2026-12-10, relayed by the
  coordinator). The existing self-test changes of section 8.2 are consequences of adding a weapon and of the human's "armoury entity too" (item 1); the
  developer re-lists them in the implementation plan. Defaults D4, D9, D12, D13 stand unless the human objects; none blocks.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_tmp`** (the CS class name: a CS map's `weapon_tmp` and `game_player_equip` key give the TF TMP with no alias), asset code **`tmp`** (class = `weapon_` + code, the registry naming rule holds), wire token `tmp`, fire event `tmp` (`events/tmp.sc`), display name **"TMP"**; skins folder `build_tmp` = the code, so the import line is `call :skin tmp`. Data file `weapon_tmp.json`. | architect |
| D2 | Weapon id | `WEAPON_TMP 40`: the next free id after the MP5's 39 (31 is HL's `WEAPON_SUIT`; 59-63 are test-build dev weapons; the field is 6 bits). | architect |
| D3 | Slot / HUD | **Primary** (`iSlot 0`, key 1, `iItemSlot() 1`), **position 17** (0-16 taken; `MAX_WEAPON_POSITIONS` is 32 since P15au.2). The codebase's CS mapping puts every CS SMG (MP5, P90, MAC-10) in the Primary slot, and CS's TMP is `iSlot 0`. | architect (the human said "like the MP5" was acceptable) |
| D4 | Fire modes | `ModeDef{ kSemi \| kFullAuto, kFullAuto, BurstDef{} }`: born in **Full-Auto** (the CS TMP is automatic; the MAC-10 / AK-47 / M4A1 pattern), T toggles Semi <-> Full-Auto, `ArmouryMode` gives Full-Auto. | human (modes), architect (born mode) |
| D5 | Handling numbers | The CS TMP ([RGD] ReGameDLL_CS `wpn_tmp.cpp`, `weapons.h`, `weapontype.h`): magazine 30, damage **20**, range modifier **0.85**, distance 8192, cycle **0.07 s**, reload **2.12 s** (fallback / NPC / third person only), CS weight 25; spread: air 0.25 x acc, otherwise 0.03 x acc (CS has no moving or ducking term); acc = 0.55 + shots^3 / 200 (max 1.4), 0.2 at rest (deploy and reload); KickBack air `1.1, 0.5, 0.35, 0.045, 4.5, 3.5, 6`, moving `0.8, 0.4, 0.2, 0.03, 3.0, 2.5, 7`, ducking `0.7, 0.35, 0.125, 0.025, 2.5, 2.0, 10`, standing `0.725, 0.375, 0.15, 0.025, 2.75, 2.25, 9`. **The developer checks every number against ReGameDLL_CS `1f16a7f2` (the commit the other weapons cite) before coding; a different number in the source wins and is noted in the PR.** As the MAC-10 (P14w), the CS integer division in `shots^3 / 200` is not copied (float division, the Rifle profile code). | CS reference |
| D6 | Ammo | The existing **`9mm`** type (id 24, MaxCarry 120, shared with the Glock 17 and the MP5). Give 30, a new TMP brings **90** reserve (3 magazines, as the MP5 / MAC-10). A new bullet row **`BULLET_PLAYER_9MM_TMP`** (20 / 0.85 / 8192), **appended** to `Bullet`. Shell `TF_AMMO_SHELL( "9mm" )`. | architect |
| D7 | Chamber, accuracy, RPM | `TMP_CHAMBER true` (30 + 1; the human: "it has a built-in chamber"); sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row); rate of fire: none (0 / 0, the 0.07 s cycle). | human / CLAUDE.md |
| D8 | Hold, class | `TMP_HOLD_EXT "onehanded"` (the CS TMP's, [RGD] `wpn_tmp.cpp` Deploy; terror.mdl has the six `*_onehanded` sequences, used by the MAC-10), `WeaponClass::SubmachineGun`. | CS reference |
| D9 | Suppression | **Not suppressed**: `NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`, `EF_MUZZLEFLASH`, tracer on, occlusion flash radius 30 (the SMG row). The CS TMP is integrally suppressed (quiet, dim), but the human's model has its suppressor removed into a separate model and the human chose the loud CS `mp5-1.wav` as its shot. A suppressed TMP belongs with the suppressor follow-up. | architect (default; Q1) |
| D10 | Weight | `TMP_WEIGHT_KG 1.8f` (Steyr TMP about 1.3 kg empty + a loaded 30-round magazine about 0.45 kg); the speed penalty comes from `tf_speed::PenaltyFromWeight`. | architect (default; Q3) |
| D11 | Armoury | CS item **1** (`ARMOURY_TMP`, [RGD] `weapons.h` = 1, a retail CS 1.6 item): new row `{ 1, "weapon_tmp", "TMP" }` **appended** (index 20, so `At( 0..19 )` keep their indices). The self-tests that used item 1 as "the unmapped item" probe move to item **16** (`item_kevlar`: armour, not a weapon, no TF task maps it). | human ("armoury entity too"), number = CS |
| D12 | Sounds (the human: "get the tmp sound from my installed Counter-Strike game, but the gun shoot sound will be taken from mp5-1 ... rename it") | All from `%CS_ROOT%\cstrike` (the installed CS), pinned SHA-256, one **all-or-nothing TMP block** (7 files): fire `sound\weapons\mp5-1.wav` -> `sound\weapons\tmp\tmp.wav` (renamed to the convention); the model's baked flat paths (the model wins, as the AK-47 / Dragunov / MAC-10): `mp5_clipout.wav` -> `sound\weapons\tmp_clipout.wav`, `mp5_clipin.wav` -> `sound\weapons\tmp_clipin.wav`, `mp5_slideback.wav` -> `sound\weapons\tmp_slideback.wav` (**the installed CS has no TMP reload sounds**; `tmp-1.wav` / `tmp-2.wav` are its suppressed fire sound, which the human replaced by `mp5-1`); dry click `dryfire_rifle.wav` -> `sound\weapons\tmp\dryfire_tmp.wav` (CS plays the rifle click for every non-pistol); HUD `sprites\640hud2.spr` / `640hud5.spr` -> `sprites\weapons\tmp\select_tmp.spr` / `select-active_tmp.spr` (the CS TMP icon cell `0 0 170 45`, from CS `weapon_tmp.txt`). No second fire sound (`mp5-2.wav` is byte-identical to `mp5-1.wav`). Alternative the human may prefer: the MP7 download (`TF_MP7_ADDON_DIR\sound`) holds genuine TMP reload sounds `tmp_clipout.wav`, `tmp_clipin.wav`, `tmp_slideback.wav` (already pinned in the MP7 block): switching to them is three row sources. | human (sources), architect (mapping; Q2) |
| D13 | The v_ idle | The v_ model's `idle` / `idle_empty` are 31-frame sequences **without `loop`** in the QC: `NamedWeaponIdle` sends idle once and the model holds its last frame until the next 60 s idle. If the last frame matches the first this is invisible; the evidence screenshots it. Fix if needed: `loop` in the human's QC (his build; not our file). | architect (note; Q4) |

## 1. Goal

A player can choose the TMP in the Primary slot, find it in CS item-1 armouries and on the floor, and it handles like the Counter-Strike TMP with Semi and
Full-Auto and a chambered round, in single-player and multiplayer.

## 2. Behaviour (per value, with its source)

| Property | Value | Source |
|---|---|---|
| Slot / HUD | Primary, key 1, `iSlot 0`, `iPosition 17`, `iItemSlot() 1`, `ITEM_FLAG_SELECTONEMPTY`, `iWeight 25` | D3; [RGD] `TMP_WEIGHT` |
| Magazine | 30 (+1 chambered after a reload with a round loaded) | [RGD] `TMP_MAX_CLIP`; the human; P11f |
| Give / reserve | 30 / 90, ammo `9mm` (MaxCarry 120 shared) | [RGD] `TMP_DEFAULT_GIVE`; D6 |
| Cycle | 0.07 s (Semi and Full-Auto; ~857 RPM) | [RGD] `wpn_tmp.cpp` PrimaryAttack |
| Damage | 20, range modifier 0.85, distance 8192, one hit | [RGD] `weapons.h` `TMP_DAMAGE`, `TMP_RANGE_MODIFER`; `wpn_tmp.cpp` FireBullets3 |
| Spread | profile `kTMP`, Rifle kind (the MAC-10 shape): air 0.25 x acc, otherwise 0.03 x acc; acc rest 0.2, base 0.55, divisor 200, max 1.4, exponent 3; Semi and Full-Auto share one cone | D5 |
| Recoil | `tmp::KickFor` (air / moving / ducking / standing), the CS `KickBack` tables of D5 | D5 |
| Sustained accuracy | defaults: drop 1 % per round, min 70 %, stable 1.5 s (1.2 s crouched) | CLAUDE.md |
| Fire modes | Semi and Full-Auto (default), T toggles | the human; D4 |
| Dry fire | one click per press, 0.2 s, `weapons/tmp/dryfire_tmp.wav` | the MAC-10 pattern |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`), fallbacks only when the model cannot be read; `target_view` tilt automatic | P15p / P15u / P15r |
| Model lengths (s) | draw 1.0, draw_initial 2.233, draw_empty 1.0, shoot / shoot_empty 0.667, reload 2.057, reload_empty 2.371, holster / holster_empty 0.467 | the human's model (section 3) |
| Third person | hold `"onehanded"`, `WeaponClass::SubmachineGun` | D8 |
| Muzzle | not suppressed (D9); v_ event 5001 option 11 (sprite 1, as the MP7 / FAMAS) | D9; the model |
| Shells | ejected (v_ attachment 1), `TF_AMMO_SHELL( "9mm" )`; first-person shell offsets `TMP_SHELL_UP / _FORWARD / _RIGHT` start at the MAC-10's (-8, 4, 6), tuned by eye on a shot screenshot | P11h |
| Speed | `tf_speed::PenaltyFromWeight( 1.8 kg )` | D10, real units |
| Sounds | fire `weapons/tmp/tmp.wav` (CS `mp5-1.wav`); model-played `weapons/tmp_clipout.wav`, `tmp_clipin.wav`, `tmp_slideback.wav` (CS `mp5_*` under the TMP names) | D12 |

SP / MP: all of this is shared weapon-context and table code, so both rules classes get it unchanged; the loadout, armoury, drop and back-weapon paths
are already shared (P14z, P15aq.1).

## 3. The human's models (read from `D:\big-projects\tactical-force\skins\build_tmp`, read-only)

`v_tmp.mdl` (14 bones, 11 sequences, read from the compiled file):

| index | name | frames | fps | length (s) | events |
|---|---|---|---|---|---|
| 0 | idle | 31 | 30 | 1.0 (no loop flag, D13) | |
| 1 | idle_empty | 31 | 30 | 1.0 (no loop flag) | |
| 2 | draw | 31 | 30 | 1.0 | |
| 3 | draw_initial | 68 | 30 | 2.2333 | 5004 @47 `weapons/tmp_slideback.wav` |
| 4 | draw_empty | 31 | 30 | 1.0 | |
| 5 | shoot | 21 | 30 | 0.6667 | 5001 @0 option 11 |
| 6 | shoot_empty | 21 | 30 | 0.6667 | 5001 @0 option 11 |
| 7 | reload | 73 | 35 | 2.0571 | 5004 @21 `tmp_clipout`, @44 `tmp_clipin` |
| 8 | reload_empty | 84 | 35 | 2.3714 | 5004 @19 `tmp_clipout`, @42 `tmp_clipin`, @60 `tmp_slideback` |
| 9 | holster | 15 | 30 | 0.4667 | |
| 10 | holster_empty | 15 | 30 | 0.4667 | |

Attachments: 0 muzzle (`pdw`), 1 shell ejection (`pdw`), 2 `scope_mount`, 3-5 `target_view`, 6 `silencer_mount` (unused here).
`p_tmp.mdl` (16 bones, Bip01 chain + `gun`): `idle`, `idle_empty` (identical: no locked-back state), attachments 0 `flash`, 1 shell (`gun`), 2-6 as the v_.
Not used: `p_tmp_silencer.mdl`, `silencer\tmp_silencer.mdl` (out of scope).

## 4. Contract

### 4.1 `game_shared/weapons/tmp.h` (new; template `mac10.h` for the shape and the Rifle profile, `mp5.h` for the header layout)

```cpp
#define WEAPON_TMP		40	// the next free id after the MP5 (39)
#define TMP_CODE		"tmp"	// class weapon_tmp = weapon_ + code; models/weapons/tmp/{v,p}_tmp.mdl; skins folder build_tmp
#define TMP_P_MODEL		TF_WEAPON_MODEL( TMP_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground, armoury, back)
#define TMP_HOLD_EXT		"onehanded"	// [RGD] wpn_tmp.cpp Deploy (the CS TMP / MAC-10 one-handed hold)
#define TMP_CLASSNAME		weapon_tmp
#define TMP_MAX_CLIP		30	// [RGD] weapontype.h TMP_MAX_CLIP
#define TMP_DEFAULT_GIVE	30	// [RGD] weapontype.h TMP_DEFAULT_GIVE
#define TMP_DEFAULT_CARRY	90	// 3 magazines (the 9 mm carry limit is 120, shared with the Glock 17 and the MP5)
#define TMP_AMMO		"9mm"
#define TMP_WEIGHT		25	// [RGD] weapontype.h TMP_WEIGHT
#define TMP_WEIGHT_KG		1.8f	// D10
#define TMP_CYCLE_TIME		0.07f	// [RGD] wpn_tmp.cpp PrimaryAttack
#define TMP_RELOAD_TIME		2.12f	// [RGD] weapons.h TMP_RELOAD_TIME (NPC / third-person fallback; the named set reads the model)
#define TMP_DRY_DELAY		0.2f
#define TMP_DAMAGE		20.0f	// [RGD] weapons.h TMP_DAMAGE
#define TMP_RANGE_MODIFIER	0.85f	// [RGD] weapons.h TMP_RANGE_MODIFER
#define TMP_DISTANCE		8192.0f	// [RGD] wpn_tmp.cpp FireBullets3 (penetration is not modelled)
#define TMP_CHAMBER		true	// [human] 2026-12-10 "it has a built-in chamber": 30 + 1 after a reload with a round left, 30 from empty
#define TMP_EJECTS_SHELLS	true
#define TMP_TRACER		true	// D9: not suppressed
#define TMP_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }	// [human] Semi and Full-Auto; born in Full-Auto
static_assert( tf_trigger::IsValidDef( TMP_TRIGGER_MODES ), "P15aw: the TMP mode table is valid" );
// sustained-fire accuracy: the defaults (no override named, so no SustainedFor row)
// used only when the model cannot be read; frame counts and fps of the human's v_tmp.qc
#define TMP_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 21, 30.0f )	// shoot, shoot_empty: 0.667 s
#define TMP_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 31, 30.0f )	// draw, draw_empty: 1.0 s
#define TMP_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 68, 30.0f )	// draw_initial (charging handle pull): 2.233 s
#define TMP_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 73, 35.0f )	// reload: 2.057 s
#define TMP_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 84, 35.0f )	// reload_empty: 2.371 s
#define TMP_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 15, 30.0f )	// holster, holster_empty: 0.467 s
// the named 11-animation set; the model plays weapons/tmp_clipout.wav, tmp_clipin.wav, tmp_slideback.wav from baked flat paths
#define TMP_NAMED_ANIMS		true
#define TMP_LAST_SHOT_ANIM	-1
#define TMP_SHELL_UP		-8.0f	// start values (the MAC-10's); tuned by eye on a first-person shot screenshot
#define TMP_SHELL_FORWARD	4.0f
#define TMP_SHELL_RIGHT		6.0f

namespace tmp { kKickAir, kKickMove, kKickDuck, kKickStand (D5); const tf_recoil::CsKickParams &KickFor( bool onGround, bool ducking, float speed2D ); }

class CTMPWeaponContext : public CBasePlayerGun
{
public:
	CTMPWeaponContext() = delete;
	CTMPWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, TMP_CHAMBER, TMP_EJECTS_SHELLS, TMP_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "tmp" event
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;		// slot 0, position 17, 9mm, MaxClip 30, weight 25
	bool Deploy() override;					// DefaultDeploy( v_tmp, TMP_P_MODEL, tf_weapon_anim::kFromSet, TMP_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return TMP_P_MODEL; }
	void PrimaryAttack() override;				// dry click, else one round (the MAC-10 body): ConsumeShotSpread( ModeForTrigger ), FireBullets( 1, ..., TMP_DISTANCE, spread, BULLET_PLAYER_9MM_TMP, seed ), SendNamedShootAnim( m_iClip == 0 ), kick, event, GetNextPrimaryAttackDelay( TMP_CYCLE_TIME )
	void SecondaryAttack() override {}			// the mode is switched with T
	void Reload() override;					// DefaultReload( TMP_MAX_CLIP, tf_weapon_anim::kFromSet, TMP_RELOAD_TIME )
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// the MP5 switch with the TMP constants; idle -> 0
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( TMP_CODE, "dryfire" )
	float WeightKg() const override { return TMP_WEIGHT_KG; }
	void WriteNetExtra( WeaponNetExtra &out ) const override { out.iuser3 = m_iKickDirection; }
	void ReadNetExtra( const WeaponNetExtra &in ) override { m_iKickDirection = in.iuser3; }
	int m_iKickDirection;	// CS m_iDirection, networked in weapon_data_t.iuser3
	uint16_t m_usFireTMP;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CTMPWeaponContext> { static constexpr int32_t value = WEAPON_TMP; };
```

`PrimaryAttack` follows `CMac10WeaponContext::PrimaryAttack` line for line with the TMP constants (volume / flash per D9, the `TFSHOT` log lines as the
MAC-10's).

### 4.2 Server, client, tables

| Where | Contract |
|---|---|
| `server/weapons/weapon_tmp.{h,cpp}` (new) | `class CTMP : public CBasePlayerWeapon` (`Spawn`, `Precache`), `LINK_ENTITY_TO_CLASS( weapon_tmp, CTMP )`; precaches the v_ and p_ models, `weapons/tmp/tmp.wav`, the dry click, the 9 mm shell, the event; **no `w_` model** (Spawn sets `TMP_P_MODEL`) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_tmp" )` next to the MP5 |
| `client/weapon_predicting_context.cpp` | `case WEAPON_TMP:` creates `CTMPWeaponContext` |
| `client/events/tmp_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CTMPFireEvent` (template `CMac10FireEvent` / `CMP5FireEvent`): `EV_WeaponAnimation( iparam1 )`, muzzle light, tracer, shell from `TMP_SHELL_*`, sound `weapons/tmp/tmp.wav`; `RegisterTMPEvents()` hooks `TF_WEAPON_EVENT( "tmp" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_9MM_TMP` **appended** at the end of `Bullet` |
| `game_shared/weapons/tf_ballistics.cpp` | `{ BULLET_PLAYER_9MM_TMP, TMP_DAMAGE, TMP_RANGE_MODIFIER, TMP_DISTANCE, "TMP 9mm" }` |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kTMP = { Rifle, { 0.25f, 0.03f, 0.03f, 0.03f }, { same }, 0,0,0,0, 0,0,0, 0.4f, 0.0225f, 15, "TMP", {}, {}, { {0,0,0,0}, {0,0,0,0}, 0.2f, 0.55f, 200.0f, 1.4f, 3 } }` (comment with the [RGD] formula, as `kMac10`); row `{ WEAPON_TMP, &kTMP }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_TMP, TMP_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | `{ TMP_CODE, "weapon_tmp", WEAPON_TMP, "TMP", TMP_TRIGGER_MODES, WeaponClass::SubmachineGun, TMP_P_MODEL, TMP_WEIGHT_KG, TMP_LAST_SHOT_ANIM, TMP_HOLD_EXT, TMP_NAMED_ANIMS },	// P15aw` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_tmp", "tmp", Slot::Primary, "TMP" },	// P15aw` (alphabetical: after `weapon_sg552`, before `weapon_xm1014`) |
| `game_shared/weapons/tf_armoury.{h,cpp}` | `#include "weapons/tmp.h"`; last row `{ 1, "weapon_tmp", "TMP" },	// P15aw: [RGD] weapons.h ARMOURY_TMP = 1 (a retail CS 1.6 item); appended so At( 0..19 ) keep their indices`; the header's numbering comment (1 -> TMP) |
| `server/entities/armoury_entity.cpp` | header comment: `1 -> weapon_tmp` (no longer "the unmapped CS TMP, removed at map load") |
| `game_shared/bot/tf_bot_loadout.cpp` | `{ WEAPON_TMP, BotClass::SubMachineGunner }` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 40:` in the SMG / assault-rifle flash row (30) |
| `game_shared/npc/tf_npc_weapon.cpp` | **no row** (NPCs with the TMP are out of scope) |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_tmp.json` (new, committed) | `{ "version": 1, "class": "weapon_tmp", "backWeapon": { "slots": [ { "slot": 0, "origin": [...], "angles": [...] } ] }, "ground": { "origin": [...], "angles": [...] } }`: started with `tf_dev_backweapon_start tmp` (or `tf_dev_backweapon_fit tmp save`) and `tf_dev_groundweapon_start tmp save`, hand-tuned with `tf_dev_backweapon_*` / `tf_dev_groundweapon_*`, judged on screenshots (back: right side and behind-right, standing; ground: standing view and close side view) |
| `content/tactical-force/sprites/weapon_tmp.txt` (new, committed) | the `weapon_mp5navy.txt` layout: `weapons/tmp/select_tmp` and `weapons/tmp/select-active_tmp` cell `0 0 170 45` (320 and 640 rows), ammo `ammo/9mm/hud_9mm 48 72 24 24`, the two crosshair rows |
| `content/tactical-force/events/tmp.sc` (new, committed) | the one-line event script (the `mp5.sc` comment pattern) |
| `content/tactical-force/tactical-force-cs.fgd` | armoury `item(choices)`: `1: "weapon_tmp (CS TMP) [TF]"`; header comment (lines 3-5): "Items 0 MP5, 1 TMP, 2 FN P90, ..." ; `game_player_equip`: the `weapon_tmp` key label `"Give TMP [TF]"`. **Keep CRLF** (working tree CRLF, git LF; edit with a CRLF-preserving tool, as P15au.2) |
| `scripts/import-dev-assets.bat` | a new **all-or-nothing TMP block** after the MP5 block, sources from `%CS%` (= `%CS_ROOT%\cstrike`), every source checked (existence + SHA-256) first: `sound\weapons\mp5-1.wav` `f448c5ede6b657e8e54a0dc95cf4df9335e59d81c67fe623ef7849d298fac87f` -> `sound\weapons\tmp\tmp.wav`; `sound\weapons\mp5_clipout.wav` `f357d3fd26da3ccaee2583b4b9bdb24f268d023a94863efbec034da1a8dd7d09` -> `sound\weapons\tmp_clipout.wav`; `sound\weapons\mp5_clipin.wav` `0dbe2052f70ee80f6f3815dc9eabb13a934caee0c3f5bdc31d107557307ae8ca` -> `sound\weapons\tmp_clipin.wav`; `sound\weapons\mp5_slideback.wav` `d7639d5cfc915f37f723c52a1557e2be9fd6a869153740d336572d012ed99a7d` -> `sound\weapons\tmp_slideback.wav`; `sound\weapons\dryfire_rifle.wav` `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` -> `sound\weapons\tmp\dryfire_tmp.wav`; `sprites\640hud2.spr` `465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4` -> `sprites\weapons\tmp\select_tmp.spr`; `sprites\640hud5.spr` `80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c` -> `sprites\weapons\tmp\select-active_tmp.spr` (7 files; hashes read from this machine's CS install 2026-12-10). The block comment states D12 (the CS install has no TMP reload sounds; the CS MP5 clicks under the model's baked TMP names). **No model row**: one line `call :skin tmp` in the skins list (after `call :skin colt-python` if P15av is merged, else after `call :skin knife`) copies `build_tmp\v_tmp.mdl` and `p_tmp.mdl`. Header: the list of weapons in line 2 gains "TMP", the exit-code line gains "the TMP files (7)", the totals `303` -> `310` (echo line and exit-code text). The 9 mm HUD icon and shell are installed by the Glock 17 block already. |
| `game/primext/TACTICAL_FORCE.md`, `README.md` | the TMP paragraph (values, modes, armoury item 1, not suppressed, the sound mapping D12), the weapon lists |

## 5. Environment variables

None new. The block reads `CS_ROOT` (exists; default `C:\Games\Counter-Strike Half-Life Edition`) and `TF_SKINS_DIR` (exists; default
`D:\big-projects\tactical-force\skins`). Evidence runs keep `TF_LOADOUT_DIR` (scratch) and `TF_EXPECT_KIND=test`.

## 6. Database / API

- **Database changes:** none. **API changes:** none (no new network message; the existing `weapon_data_t` fields: `iuser3` kick direction,
  `m_iWeaponState` mode / latch, the accuracy fields).

## 7. Files to create / change (summary)

Fork (`game/primext`): new `game_shared/weapons/tmp.{h,cpp}`, `server/weapons/weapon_tmp.{h,cpp}`, `client/events/tmp_fire_event.{h,cpp}`; changed
`client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`,
`game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_armoury,tf_occlusion}.*`, `game_shared/tf_loadout_choice.cpp`,
`game_shared/bot/tf_bot_loadout.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, the self-test files of section 8, `TACTICAL_FORCE.md`.
CMake: the GLOBs pick up the new `.cpp` files (verified for these folders in P15au.2).
hl: `content/tactical-force/{data/weapons/weapon_tmp.json, sprites/weapon_tmp.txt, events/tmp.sc, tactical-force-cs.fgd}`, `scripts/import-dev-assets.bat`,
`README.md`, the gitlink, this plan and its evidence. Never committed: anything from `build_tmp` or the CS install.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestTMP` (`client/tf_weapons_selftest.cpp`, the `TestMP5` pattern) | constants (30, 20, 0.85, 8192, 0.07, 9mm, chamber, ejects, tracer, weight 1.8 kg); registry row (`tmp` / `weapon_tmp` / id 40 / "TMP" / SubmachineGun / modes `kSemi\|kFullAuto` / default Full-Auto / no burst (`BurstRoundsOf == 0`) / named anims / p_ model / hold `onehanded`); `Resolve( "tmp" )`, `Resolve( "weapon_tmp" )`; bullet row 20 / 0.85 / 8192; carry 90; ammo `9mm` MaxCarry 120; accuracy profile `kTMP` present with the D5 numbers; `GetItemInfo` slot 0 / position 17 / MaxClip 30 / weight 25; `iPosition < MAX_WEAPON_POSITIONS`; armoury `Find( 1 )` -> `weapon_tmp`, csName "TMP", `At( 20 )`, `ModelFor == TMP_P_MODEL`; `ArmouryMode( TMP_TRIGGER_MODES ) == kFullAuto`; asset path macros (`models/weapons/tmp/v_tmp.mdl`, `weapons/tmp/tmp.wav`, `weapons/tmp/dryfire_tmp.wav`) shorter than 64 |
| `TestTMPContext` (`client/tf_trigger_selftest.cpp`, the MAC-10 sim pattern) | default sustained values (70, 1, 1.5); `NextSupported` Full-Auto -> Semi -> Full-Auto (never Burst); Full-Auto held fires every 0.07 s; Semi fires one round per pull (latch); the dry click with clip 0 (one per press, 0.2 s); reload: 10 -> 31, 30 -> 31, 31 refused, 0 -> 30, 10 with 1 reserve -> 11, no reserve refused (every chamber branch); first deploy next attack = `TMP_DRAW_INITIAL_ANIM_TIME`, second = `TMP_DRAW_ANIM_TIME`; after a shot `m_flShootAnimEnd` = `TMP_SHOOT_ANIM_TIME`; `tmp::KickFor` returns air / move / duck / stand in that priority (every branch) |
| `TestTMPNamedSet` (`client/tf_weapon_anim_selftest.cpp`, the `TestDragunovNamedSet` pattern) | `UsesNamedAnims()`; `FallbackAnimLength` every role (Draw / DrawEmpty 30/30, DrawInitial 67/30, Shoot / ShootEmpty 20/30, Reload 72/35, ReloadEmpty 83/35, Holster / HolsterEmpty 14/30, Idle 0); the installed model's ten lengths by label within 1 ms (SKIP when not installed) |
| `TestMigratedModelsComplete` | the installed `v_tmp.mdl` has the 11 named sequences (automatic from the registry row) |
| `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry` | pass with the TMP rows (routine) |
| `TestGunBase` (P15au.1) | the TMP is a gun with `BurstRounds() == 0` (no burst mode) (one added line) |
| `TestMuzzleFlash` | the row `{ WEAPON_TMP, 11, 1 }` (option 11 of the human's model) |

### 8.2 Existing tests that must change (consequences; approved with the design, re-listed by the developer at the plan)

Non-routine (they encode the old "item 1 is unmapped" fact; the human asked for armoury support, so CS item 1 is now the TMP):

| File:line (`tf-base-187`) | Today | After |
|---|---|---|
| `client/tf_weapons_selftest.cpp:1009, 1176, 1258, 1346, 2068, 2177, 2372` | `Find( 1 ) == NULL` "1 stays unmapped" | `Find( 16 ) == NULL` "16 (item_kevlar) stays unmapped; 1 is the TMP since P15aw" |

Routine (every new weapon edits them; found by grep, a few more of the same kind may surface at the first run; any non-count failure: stop and report):

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:945`, `:2174`, `:2610` | `tf_armoury::Count() == 20` -> `21` (messages too) |
| `client/tf_trigger_selftest.cpp:228`, `:2552` | `tf_weapon_registry::Count() == 27` -> `28` |
| `client/tf_loadout_selftest.cpp` (the P15au.2 lines) | catalogue 21 -> 22 rows, Primary 15 -> 16 |
| `client/tf_bot_selftest.cpp` (the P15au.2 lines) | primaries 15 -> 16; "Sub-machine gunner = MP7, MP5, P90, MAC-10" gains the TMP |
| the "one context per registry weapon" lists: `TestChamberRule`, `TestRateOfFireTable`, `TestGunBase`, the P13m source list, the P14p empty list | `CTMPWeaponContext` joins each; `noChamber` stays 11; `TestGunBase` guns +1 |
| `client/tf_weapon_anim_selftest.cpp` `TestNonMigratedUnchanged` | `WEAPON_TMP` joins the migrated list (message "P15aw: the TMP") |
| `client/tf_player_anim_selftest.cpp` (per-weapon hold rows, count check), `client/tf_npc_selftest.cpp` (code -> hold list) | the TMP row (`{ "TMP", "onehanded", TMP_RELOAD_TIME }` / `{ "tmp", "onehanded" }`) |
| `client/tf_accuracy_selftest.cpp:136` (ids with a profile) | `WEAPON_TMP` joins the list |
| `client/hud_panels_selftest.cpp` | unchanged (`>=` checks); `TestTMP` pins position 17 |

### 8.3 Evidence (test build in the worktree's dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. `scripts\import-dev-assets.bat` into the worktree dist: the TMP block copies its 7 files, `skin tmp: v_tmp.mdl copied` and `p_tmp.mdl copied`; the MP7's
   `sound\weapons\mp5_*.wav` and the MP5's `sound\weapons\mp5\*` are unchanged (hashes before / after).
2. Self-tests green (totals, `TestTMP`, `TestTMPContext`, `TestTMPNamedSet`, `TestMigratedModelsComplete` not skipped).
3. **SP** `de_dust2_cz` with a scratch profile whose Primary is `tmp`: spawn holding the TMP (`draw_initial` with the slide sound on the first draw);
   screenshots: first-person idle (and 2 s later, D13), a tilted reload frame, a shot frame with the shell leaving the port, third person. Full-Auto held:
   `TFSHOT` every 0.07 s; T -> Semi (`TFTRIGGER`), three pulls = 3 rounds; T -> Full-Auto. Reload with rounds left -> 31 (clip-out / clip-in heard: no
   `S_LoadSound` warning for `weapons/tmp_*`), from empty -> 30 (`reload_empty`, slide sound). Drop (G) with the USP and the knife carried: the USP is
   selected; pick the TMP up again (mode kept).
4. **MP** `+maxplayers 4` with a second client and bots: the same sequence on the listen host; the second client sees the third-person one-handed hold, the
   back weapon (TMP holstered, USP in hand) and the dropped TMP; a bot of the SMG class carries a TMP at least once (`tf_bot` log or `tf_test_give`).
5. **Armoury:** `tf_dev_armoury 1` (SP and MP): touching it gives the TMP in Full-Auto; `tf_dev_armoury 16` is still removed; the `TFARMOURY` summary
   counts item 1 as kept.
6. **Screenshots for the human:** back (right side and behind-right, standing) and ground (standing view and close side view), tuned rows saved in
   `weapon_tmp.json`.
7. Real-build smoke: SP and MP map load, spawn with the TMP from the scratch profile, fire both modes, reload, no `Host_Error`.

## 9. Done when

- The TMP is chosen from the loadout, given at spawn, found in item-1 armouries, dropped / picked / carried on the back, and fires Semi and Full-Auto with
  the CS TMP numbers in SP and MP, chambered 30 + 1.
- Every self-test passes; x64 test and real builds succeed; the evidence of 8.3 is in `p15aw-tmp/evidence/`; no `Host_Error`.
- FGD (CRLF kept), data file, sprite txt, event script and import lines are in the hl PR; no third-party file is committed.
- Fork PR merged and tagged, hl gitlink bumped; `TACTICAL_FORCE.md` / README updated; every CLAUDE.md new-weapon rule met (named set, chamber true,
  sustained defaults, catalogue row, FGD, back and ground rows, `call :skin tmp`, no `w_` model, real-unit speed).

## 10. Points the human may revisit (defaults applied; none blocks)

- **Q1 (D9)** the TMP is not suppressed (loud, bright flash, tracers). Alternative: CS-style quiet and dim while keeping the mp5-1 sound.
- **Q2 (D12)** reload sounds: the CS MP5 clip / slide sounds under the TMP names (the human's "from my installed Counter-Strike"). Alternative: the genuine
  TMP reload sounds of the MP7 download.
- **Q3 (D10)** weight 1.8 kg.
- **Q4 (D13)** the v_ idle has no loop flag (a QC edit in the human's build if the held last frame shows).
- Follow-up (not in scope): the suppressor (`p_tmp_silencer.mdl`, `silencer\tmp_silencer.mdl`).
