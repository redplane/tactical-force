# P15ay.1: the Desert Eagle (CS Desert Eagle handling; Semi; .50 AE; chambered round), loadout, armoury item 29; the Colt Python to item 101: architecture design

- **Task:** P15ay.1 (`plans/2026-12-07_2026-12-11/p15ay1-deagle/`). Feature ID: **F15ay.1** (`features.md`).
- **Depends on:** **P15aw** (the TMP: the latest new-weapon template; armoury `Count() == 21`, registry and catalogue counts), **P15av** (the Colt Python on the
  named set), **P15au.1** (`CBasePlayerGun`), P14m (the Glock 17: the closest pistol template, Pistol accuracy profile, shell event), P11i / P11m (the Colt Python:
  the `AddPlayerPunchangle` view kick, `BIG_EXPLOSION_VOLUME`), P11f / P15v (chamber), P12e / P12p (armoury), P13p (p_ as world model, ground row), P15aq.1 (loadout
  catalogue), P15as.3 / .5 (knife, fy_/aim_). **Followed by P15ay.2** (the Galil), stacked on this task.
- **Branches:** fork `redplane/PrimeXT` **`tf/p15ay1-deagle`** from the **latest `tf-base-N` tag when the work starts** (`tf-base-196` today), PR into `master`, tag
  `tf-base-N+1`; hl **`features/p15ay1-deagle`** bumps the gitlink and carries the content (FGD, data file, sprite txt, event script), the import lines, the docs and the
  plan. No engine change, no mainui change. Work in a worktree with its own `dist` (never the human's `dist\x64`).
- **Status: READY.** The human approved the requirement and the design with the request (2026-12-10, relayed by the coordinator: "I only care about the final result").
  The existing self-test changes of section 8.2 are direct consequences of the request ("change back to deagle", "create another index for colt python") and of adding a
  weapon and an ammo type; the developer re-lists them in the implementation plan. Defaults D6, D10, D12, D13 stand unless the human objects; none blocks.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_deagle`** (the CS class name: a CS map's `weapon_deagle` and the `game_player_equip` key give the TF Desert Eagle with no alias), asset code **`deagle`** (no letter-digit boundary, so no hyphen: the `ak-47` / `mac-10` rule does not apply; class = `weapon_` + code), wire token `deagle`, fire event `deagle` (`events/deagle.sc`), display name **"Desert Eagle"** (registry HUD name `"DESERT EAGLE"`, the upper-case pattern of `"COLT PYTHON"` / `"GLOCK 17"`); skins folder `build_deagle` = the code, so the import line is `call :skin deagle`. Data file `weapon_deagle.json`. | architect |
| D2 | Weapon id | `WEAPON_DEAGLE 41`: the next free id after the TMP's 40 (6-bit `m_iId`; 59-63 are test-build dev weapons; ground / back tags are 1..63). | architect |
| D3 | Slot / HUD | **Secondary** (`iSlot 1`, key 2, `iItemSlot() 2`), **position 3** (USP 0, Colt Python 1, Glock 17 2), `ITEM_FLAG_SELECTONEMPTY`, `iWeight 7` ([RGD] `DEAGLE_WEIGHT`). One secondary at a time (P11d). | CS ([RGD] `wpn_deagle.cpp` iSlot 1) / architect (position) |
| D4 | Fire mode | `tf_trigger::kSemiOnly` (CS `if( ++m_iShotsFired > 1 ) return;`): one round per pull, T refused. `ArmouryMode` gives Semi. | CS |
| D5 | Handling numbers | [RGD] ReGameDLL_CS `1f16a7f2` `wpn_deagle.cpp`, `weapons.h:903-906`, `weapontype.h` (a copy of `wpn_deagle.cpp` / `weapons.h` is in `.tools\p10a\`; the `kFixtureDeagle` test fixture of `client/tf_accuracy_selftest.cpp` already holds the spread numbers): magazine **7**, give 7, damage **54**, range modifier **0.81**, distance **4096** (penetration 2 not modelled, as every TF weapon), cycle **0.3 - 0.075 = 0.225 s**, reload 2.2 s (fallback / NPC / third person only), dry click 0.2 s. Spread (Pistol kind): air **1.5**, moving **0.25**, ducking **0.115**, standing **0.13**, each x (1 - accuracy); accuracy 0.9 at rest (Spawn, Deploy, Reload), per shot `acc -= ( 0.4 - dt ) * 0.35` clamped to [0.55, 0.9] -> Profile `accMin 0.55, accMax 0.9, window 0.4, rate 0.35`. View kick: `punchangle.x -= 2` (the non-`REGAMEDLL_ADD` path; `REGAMEDLL_ADD` makes it `KickBack( 2.0, 0, ... )`, the same pitch) -> `DEAGLE_PUNCH_X -2.0f` through `AddPlayerPunchangle` (the Colt Python mechanism). Report `BIG_EXPLOSION_VOLUME`, `NORMAL_GUN_FLASH`, `EF_MUZZLEFLASH`. **The developer checks each number against `1f16a7f2` before coding; a different number in the source wins and is noted in the PR.** | CS reference |
| D6 | Ammo | **New type `50ae`** (".50 AE", **id 28**, MaxCarry **35** = [RGD] `MAX_AMMO_50AE`, box **7** = `AMMO_50AE_BUY`, pick-up class **`ammo_50ae`** = the CS entity, CS ammo name `"50AE"`, model `TF_AMMO_MODEL( "50ae" )`, sprite `TF_AMMO_SPRITE( "50ae" )`, pick-up sound `items/9mmclip1.wav`). A new Desert Eagle brings 7 loaded + **21** reserve (3 magazines, the Glock 17 / TMP pattern). Bullet row **`BULLET_PLAYER_50AE_DEAGLE`** (54 / 0.81 / 4096) **appended** to `Bullet`. Shell `TF_AMMO_SHELL( "50ae" )` (CS `pshell.mdl`, [RGD] Precache). Note: id 28 is the last free ammo id of the real build (29-31 are the test-build dev grenade counts); the next new ammo type needs a dev grenade id moved. | CS (numbers) / architect (id, reserve) |
| D7 | Chamber, accuracy, RPM | `DEAGLE_CHAMBER true` (7 + 1; CLAUDE.md: every magazine-fed weapon, the Desert Eagle is not a named exception); sustained accuracy: the **defaults** (no `SetSustainedAccuracy`, no `SustainedFor` row); rate of fire: none (0 / 0, the 0.225 s cycle). | CLAUDE.md |
| D8 | Hold, class | `DEAGLE_HOLD_EXT "onehanded"` ([RGD] `wpn_deagle.cpp` Deploy, the USP / Glock / Colt hold), `WeaponClass::Pistol`. | CS reference |
| D9 | Armoury | Item **29** = `weapon_deagle` (the existing row at index 3 changes its classname and keeps `csName "Desert Eagle"`; `At( 3 ).item == 29` keeps its index). The Colt Python gets the new Tactical Force item **101** (`kTfItemBase + 1`): row `{ kTfItemBase + 1, "weapon_coltpython", "Colt Python" }` **appended** (index 21). FGD label `101: "weapon_coltpython [TF]"` (the human's label wording, as `100: "weapon_mp7 [TF]"`). The self-test probe "101 is unmapped" moves to **102**. | human |
| D10 | Sounds (the human: "Deagle sound could be found in ...\mills_deagle_iiopn_anims\sound") | Fire `deagle-1.wav` -> `sound\weapons\deagle\deagle.wav` (the convention); no second fire sound (`deagle-2.wav` is byte-identical, the TMP precedent). The v_ model is **recompiled** (D11) so its events play Desert-Eagle-named flat paths, installed from the download: `Draw.wav` -> `sound\weapons\deagle_draw.wav`, `slideforward.wav` -> `deagle_slideforward.wav`, `clipout.wav` -> `deagle_clipout.wav`, `Clipthrow.wav` -> `deagle_clipthrow.wav`, `clipin.wav` -> `deagle_clipin.wav`. The download has no Clipinsert: that event is dropped. Dry click: CS `dryfire_pistol.wav` -> `sound\weapons\deagle\dryfire_deagle.wav` (CS plays the pistol click for pistols). HUD: CS `640hud10.spr` / `640hud11.spr` -> `sprites\weapons\deagle\select_deagle.spr` / `select-active_deagle.spr` (the CS Desert Eagle cell `0 90 170 45`, from CS `weapon_deagle.txt`; the Colt Python keeps its own copies of the same sheets). Ammo HUD: CS `640hud7.spr` -> `sprites\ammo\50ae\hud_50ae.spr` (cell `24 72 24 24`). Shell: CS `pshell.mdl` -> `models\ammo\50ae\shell_50ae.mdl`. Pick-up pair: HL `w_9mmclip.mdl` / `w_9mmclipt.mdl` -> `models\ammo\50ae\w_50ae.mdl` / `w_50aeT.mdl` (CS uses the HL clip for every pistol box; the `.45 ACP` / 9 mm pattern). The Colt Python's rows (the colt addon's deagle-named files under colt-python names) are unaffected, and no existing row installs to a path the Desert Eagle uses (checked 2026-12-10: no `deagle` / `50ae` destination exists). | human (source), architect (mapping) |
| D11 | Model recompile | In `D:\big-projects\tactical-force\skins\build_deagle` (the human's folder, written only for this, as the coordinator decided): copy `v_deagle.mdl` to **`v_deagle_before_sound_names.mdl`** (the folder's `*_before_*` backup pattern), edit **`v_sequences.json`** (the source of the QC) to the D10 event paths with the Clipinsert event removed from `reload` and `reload_empty`, run `python -I make_v_qc.py` (it rewrites `v_deagle.qc`), then `..\studiomdl.exe v_deagle.qc` (log to `v_compile.log`). Only events change: the mesh, bones, attachments and frames are identical, so `p_deagle.mdl` (built from the v_ mesh) is **not** rebuilt. Check after the compile: 11 sequences, same frame counts and fps, the event table of section 3. | coordinator decision |
| D12 | Weight | `DEAGLE_WEIGHT_KG 2.2f` (Desert Eagle Mark XIX .50 AE, 6 in barrel, about 2.0 kg + a loaded 7-round magazine about 0.2 kg); speed `tf_speed::PenaltyFromWeight( 2.2 )` = 8.2 u/s, so 139.3 u/s in hand (the CS 250 is never used). | architect (default) |
| D13 | Bots | No change: bots spawn with the default secondary (HK USP) and choose only a primary class (`tf_bot_loadout`); the Desert Eagle is not added there. | architect (default) |

## 1. Goal

A player can choose the Desert Eagle in the Secondary slot, find it in CS item-29 armouries and on the floor, and it handles like the Counter-Strike Desert Eagle (Semi,
.50 AE, 7 + 1), in single-player and multiplayer; the Colt Python stays available from the Tactical Force armoury item 101.

## 2. Behaviour (per value, with its source)

| Property | Value | Source |
|---|---|---|
| Slot / HUD | Secondary, key 2, `iSlot 1`, `iPosition 3`, `iItemSlot() 2`, `ITEM_FLAG_SELECTONEMPTY`, `iWeight 7` | D3 |
| Magazine | 7 (+1 chambered after a reload with a round loaded) | [RGD] `DEAGLE_MAX_CLIP`; D7 |
| Give / reserve | 7 / 21, ammo `50ae` (MaxCarry 35) | [RGD] `DEAGLE_DEFAULT_GIVE`; D6 |
| Cycle | 0.225 s, Semi (one round per pull) | D4, D5 |
| Damage | 54, range modifier 0.81, distance 4096, one hit | D5 |
| Spread | profile `kDeagle`, Pistol kind: tiers air 1.5 / move 0.25 / duck 0.115 / stand 0.13, accMin 0.55, accMax 0.9, window 0.4, rate 0.35 (the `kFixtureDeagle` numbers) | D5 |
| Recoil | `AddPlayerPunchangle( DEAGLE_PUNCH_X = -2, 0, 0 )` per shot (server and prediction); the client event adds no second punch | D5 |
| Sustained accuracy | defaults: drop 1 % per shot, min 70 %, stable 1.5 s (1.2 s crouched) | D7 |
| Dry fire | one click per press, 0.2 s, `weapons/deagle/dryfire_deagle.wav` | [RGD] `DEAGLEFire` |
| Animations | named 11-set (`kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`), fallbacks only when the model cannot be read; `target_view` tilt automatic | P15p / P15u / P15r |
| Model lengths (s) | draw / draw_empty 1.0667, draw_initial 1.3667, shoot / shoot_empty 1.0667, reload 1.9286, reload_empty 2.2381, holster / holster_empty 0.4333 | the human's model (section 3) |
| Reload gate | R during the 1.07 s shoot animation is queued until it ends (P12i); the next shot waits only for the 0.225 s cycle | P12i |
| Third person | hold `"onehanded"`, `WeaponClass::Pistol` | D8 |
| Report / flash | `BIG_EXPLOSION_VOLUME`, `NORMAL_GUN_FLASH`, `EF_MUZZLEFLASH`; v_ event 5001 option 21 (sprite 1); occlusion flash radius 10 (the pistol row) | D5; the model |
| Shells | ejected (v_ attachment 1), `TF_AMMO_SHELL( "50ae" )`; first-person offsets `DEAGLE_SHELL_UP / _FORWARD / _RIGHT` start at the Glock 17's (-10, 13, 5), tuned by eye on a shot screenshot | P11h |
| Speed | `tf_speed::PenaltyFromWeight( 2.2 kg )` | D12 |
| Sounds | fire `weapons/deagle/deagle.wav`; model-played `weapons/deagle_draw.wav`, `deagle_slideforward.wav`, `deagle_clipout.wav`, `deagle_clipthrow.wav`, `deagle_clipin.wav` | D10 |

SP / MP: all of this is shared weapon-context and table code, so both rules classes get it unchanged; the loadout, armoury, drop and pick-up paths are already shared
(P14z, P15aq.1).

## 3. The human's models (read from `D:\big-projects\tactical-force\skins\build_deagle`)

`v_deagle.mdl` (QC `v_deagle.qc` from `v_sequences.json`; frame counts from `v_deagle_anims\*.smd`):

| name | frames | fps | length (s) | events after D11 (before) |
|---|---|---|---|---|
| idle | 12 | 16 | 0.6875 (loop) | |
| idle_empty | 12 | 16 | 0.6875 (loop) | |
| draw | 33 | 30 | 1.0667 | 5004 @1 `weapons/deagle_draw.wav` (`weapons/draw.wav`) |
| draw_initial | 42 | 30 | 1.3667 | 5004 @1 `deagle_draw`, @24 `weapons/deagle_slideforward.wav` (`SlideForward.wav`) |
| draw_empty | 33 | 30 | 1.0667 | 5004 @1 `deagle_draw` |
| shoot | 33 | 30 | 1.0667 | 5001 @0 option 21 |
| shoot_empty | 33 | 30 | 1.0667 | 5001 @0 option 21 |
| reload | 82 | 42 | 1.9286 | 5004 @5 `deagle_clipout`, @20 `deagle_clipthrow`, @52 `deagle_clipin` (the @41 `Clipinsert` event is removed) |
| reload_empty | 95 | 42 | 2.2381 | as reload, plus @71 `deagle_slideforward` |
| holster | 14 | 30 | 0.4333 | |
| holster_empty | 14 | 30 | 0.4333 | |

Attachments: 0 muzzle (`Base` 0 -6.3 1.1), 1 shell ejection (`Base` 0 0 1), 2 `silencer_mount`, 3-5 `target_view`.
`p_deagle.mdl` (Bip01 chain + gun bone `deagle`, built by `make_p_deagle.py`): `idle` (slide forward), `idle_empty` (slide locked back, top round hidden); attachments 0
`flash`, 1 shell, 2-5 as the v_. Not used: the download's `models\{v,p,w}_deagle.mdl`.

## 4. Contract

### 4.1 `game_shared/weapons/deagle.h` (new; template `glock17.h` for the pistol shape, `tmp.h` for the header layout, `colt_python.h` for the punch)

```cpp
#define WEAPON_DEAGLE		41	// the next free id of the 6-bit m_iId range after the TMP's 40 (59-63 are test-build dev weapons)
#define DEAGLE_CODE		"deagle"	// class weapon_deagle = weapon_ + code; models/weapons/deagle/{v,p}_deagle.mdl; skins folder build_deagle
#define DEAGLE_P_MODEL		TF_WEAPON_MODEL( DEAGLE_CODE, "p" )	// the one source of the p_ model (Precache, Spawn, Deploy, PlayerWeaponModel, registry, ground, armoury)
#define DEAGLE_HOLD_EXT		"onehanded"	// [RGD] wpn_deagle.cpp Deploy
#define DEAGLE_CLASSNAME	weapon_deagle
#define DEAGLE_MAX_CLIP		7	// [RGD] weapontype.h DEAGLE_MAX_CLIP
#define DEAGLE_DEFAULT_GIVE	7	// [RGD] weapontype.h DEAGLE_DEFAULT_GIVE
#define DEAGLE_DEFAULT_CARRY	21	// 3 magazines (the .50 AE carry limit is 35)
#define DEAGLE_AMMO		"50ae"
#define DEAGLE_WEIGHT		7	// [RGD] weapontype.h DEAGLE_WEIGHT
#define DEAGLE_WEIGHT_KG	2.2f	// D12
#define DEAGLE_CYCLE_TIME	0.225f	// [RGD] wpn_deagle.cpp PrimaryAttack 0.3, DEAGLEFire flCycleTime -= 0.075
#define DEAGLE_RELOAD_TIME	2.2f	// [RGD] weapons.h DEAGLE_RELOAD_TIME (NPC / third-person fallback; the named set reads the model)
#define DEAGLE_DRY_DELAY	0.2f	// [RGD] DEAGLEFire GetNextAttackDelay( 0.2 )
#define DEAGLE_DAMAGE		54	// [RGD] weapons.h DEAGLE_DAMAGE
#define DEAGLE_RANGE_MODIFIER	0.81f	// [RGD] weapons.h DEAGLE_RANGE_MODIFER
#define DEAGLE_DISTANCE		4096.0f	// [RGD] DEAGLEFire FireBullets3( ..., 4096, 2, ... ) (penetration is not modelled)
#define DEAGLE_PUNCH_X		-2.0f	// [RGD] DEAGLEFire punchangle.x -= 2
#define DEAGLE_ACC_MIN		0.55f	// [RGD] DEAGLEFire clamp
#define DEAGLE_ACC_MAX		0.9f	// [RGD] Spawn / Deploy / Reload m_flAccuracy = 0.9
#define DEAGLE_ACC_WINDOW	0.4f	// [RGD] ( 0.4 - dt ) * 0.35
#define DEAGLE_ACC_RATE		0.35f
#define DEAGLE_CHAMBER		true	// CLAUDE.md chamber rule: 7 + 1 after a reload with a round left, 7 from empty
#define DEAGLE_EJECTS_SHELLS	true
#define DEAGLE_TRIGGER_MODES	tf_trigger::kSemiOnly	// [RGD] ++m_iShotsFired > 1 -> return
static_assert( tf_trigger::IsValidDef( DEAGLE_TRIGGER_MODES ), "P15ay.1: the Desert Eagle mode table is valid" );
// sustained-fire accuracy: the defaults (no override named, so no SustainedFor row)
// used only when the model cannot be read; frame counts and fps of the human's v_deagle.qc
#define DEAGLE_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 33, 30.0f )	// shoot, shoot_empty: 1.0667 s
#define DEAGLE_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 33, 30.0f )	// draw, draw_empty: 1.0667 s
#define DEAGLE_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 42, 30.0f )	// draw_initial (slide forward): 1.3667 s
#define DEAGLE_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 82, 42.0f )	// reload: 1.9286 s
#define DEAGLE_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 95, 42.0f )	// reload_empty: 2.2381 s
#define DEAGLE_HOLSTER_ANIM_TIME	tf_shoot_anim::FrameLength( 14, 30.0f )	// holster, holster_empty: 0.4333 s
#define DEAGLE_NAMED_ANIMS	true	// the model plays weapons/deagle_draw, deagle_slideforward, deagle_clipout, deagle_clipthrow, deagle_clipin from baked flat paths (D11)
#define DEAGLE_LAST_SHOT_ANIM	-1
#define DEAGLE_SHELL_UP		-10.0f	// start values (the Glock 17's); tuned by eye on a first-person shot screenshot
#define DEAGLE_SHELL_FORWARD	13.0f
#define DEAGLE_SHELL_RIGHT	5.0f

class CDeagleWeaponContext : public CBasePlayerGun
{
public:
	CDeagleWeaponContext() = delete;
	CDeagleWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, DEAGLE_CHAMBER, DEAGLE_EJECTS_SHELLS, DEAGLE_TRIGGER_MODES ); m_iDefaultAmmo, m_iId, the "deagle" event
	int iItemSlot() override { return 2; }			// server item-list index (as the USP / Glock); HUD slot iSlot 1 (key 2)
	int GetItemInfo( ItemInfo *p ) const override;		// slot 1, position 3, 50ae, MaxClip 7, weight 7, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( v_deagle, DEAGLE_P_MODEL, tf_weapon_anim::kFromSet, DEAGLE_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return DEAGLE_P_MODEL; }
	float WeightKg() const override { return DEAGLE_WEIGHT_KG; }
	void PrimaryAttack() override;				// the Glock 17 body: dry click, else ConsumeShotSpread( Primary ), FireBullets( 1, ..., DEAGLE_DISTANCE, spread, BULLET_PLAYER_50AE_DEAGLE, seed ), SendNamedShootAnim( m_iClip == 0 ), event, AddPlayerPunchangle( DEAGLE_PUNCH_X, 0, 0 ), GetNextPrimaryAttackDelay( DEAGLE_CYCLE_TIME ); BIG_EXPLOSION_VOLUME, NORMAL_GUN_FLASH; the TFSHOT log lines
	void SecondaryAttack() override {}			// no shield, no secondary fire
	void Reload() override;					// DefaultReload( DEAGLE_MAX_CLIP, tf_weapon_anim::kFromSet, DEAGLE_RELOAD_TIME ); accuracy back to rest (as the Glock 17)
	void WeaponIdle() override;				// ResetEmptySound(); NamedWeaponIdle()
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// the TMP switch with the DEAGLE constants; idle -> 0
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( DEAGLE_CODE, "dryfire" )
	uint16_t m_usFireDeagle;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CDeagleWeaponContext> { static constexpr int32_t value = WEAPON_DEAGLE; };
```

### 4.2 Server, client, tables

| Where | Contract |
|---|---|
| `server/weapons/weapon_deagle.{h,cpp}` (new) | `class CDeagle : public CBasePlayerWeapon` (`Spawn`, `Precache`), `LINK_ENTITY_TO_CLASS( weapon_deagle, CDeagle )`; precaches the v_ and p_ models, `weapons/deagle/deagle.wav`, the dry click, the five model sounds of D10, the `50ae` shell, the event; **no `w_` model** (Spawn sets `DEAGLE_P_MODEL`) |
| `server/entities/ammo_50ae.{h,cpp}` (new) | `CAmmo50AE`, `LINK_ENTITY_TO_CLASS( ammo_50ae, CAmmo50AE )`, the `ammo_9mm` pattern (model `TF_AMMO_MODEL( "50ae" )`, gives the box of the `tf_ammo` row) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_deagle" )` next to the Glock 17; `UTIL_PrecacheOther( "ammo_50ae" )` next to `ammo_9mm` |
| `client/weapon_predicting_context.cpp` | `case WEAPON_DEAGLE:` creates `CDeagleWeaponContext` |
| `client/events/deagle_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CDeagleFireEvent` (template `CGlock17FireEvent`): `EV_WeaponAnimation( iparam1 )`, muzzle light, shell from `DEAGLE_SHELL_*` with `TF_AMMO_SHELL( DEAGLE_AMMO )`, sound `weapons/deagle/deagle.wav`; `RegisterDeagleEvents()` hooks `TF_WEAPON_EVENT( "deagle" )` |
| `game_shared/item_info.h` | `BULLET_PLAYER_50AE_DEAGLE` **appended** at the end of `Bullet` (after `BULLET_PLAYER_9MM_TMP`) |
| `game_shared/weapons/tf_ammo.cpp` | row `{ 28, "50ae", ".50 AE", 35, "ammo_50ae", 7, TF_AMMO_MODEL( "50ae" ), "items/9mmclip1.wav", TF_AMMO_SPRITE( "50ae" ), "50AE" }` with the [RGD] comment (`MAX_AMMO_50AE` 35, `AMMO_50AE_BUY` 7) |
| `game_shared/weapons/tf_ballistics.cpp` | `{ BULLET_PLAYER_50AE_DEAGLE, DEAGLE_DAMAGE, DEAGLE_RANGE_MODIFIER, DEAGLE_DISTANCE, "Desert Eagle .50 AE" }` |
| `game_shared/weapons/tf_accuracy.cpp` | `constexpr Profile kDeagle = { Pistol, { 1.5f, 0.25f, 0.115f, 0.13f }, { same }, DEAGLE_ACC_MIN, DEAGLE_ACC_MAX, DEAGLE_ACC_WINDOW, DEAGLE_ACC_RATE, 0,0,0,0,0,0, "Desert Eagle" }` (comment with the [RGD] formula, as `kGlock17`); row `{ WEAPON_DEAGLE, &kDeagle }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_DEAGLE, DEAGLE_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | `{ DEAGLE_CODE, "weapon_deagle", WEAPON_DEAGLE, "DESERT EAGLE", DEAGLE_TRIGGER_MODES, WeaponClass::Pistol, DEAGLE_P_MODEL, DEAGLE_WEIGHT_KG, DEAGLE_LAST_SHOT_ANIM, DEAGLE_HOLD_EXT, DEAGLE_NAMED_ANIMS },	// P15ay.1` |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_deagle", "deagle", Slot::Secondary, "Desert Eagle" },	// P15ay.1` (after `weapon_glock17`, the end of the Secondary rows) |
| `game_shared/weapons/tf_armoury.{h,cpp}` | `#include "weapons/deagle.h"`; row index 3 becomes `{ 29, "weapon_deagle", "Desert Eagle" },	// P15ay.1: [RGD] weapons.h ARMOURY_DEAGLE = 29 gives the Desert Eagle again (the Colt Python until P15ay.1)`; last row `{ kTfItemBase + 1, "weapon_coltpython", "Colt Python" },	// P15ay.1: a Tactical Force item (the human, 2026-12-10: "create another index for colt python"); appended so At( 0..20 ) keep their indices`; the header's numbering comment (29 -> Desert Eagle, 101 -> Colt Python) |
| `server/entities/armoury_entity.cpp` | header comment: `29 -> weapon_deagle`, `101 -> weapon_coltpython` |
| `game_shared/weapons/tf_occlusion.cpp` | `case 41:` in the pistol flash row (10) |
| `game_shared/bot/tf_bot_loadout.cpp`, `game_shared/npc/tf_npc_weapon.cpp` | **no row** (D13; NPCs out of scope) |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_deagle.json` (new, committed) | `{ "version": 1, "class": "weapon_deagle", "ground": { "origin": [...], "angles": [...] } }` (no `backWeapon`: a pistol): started with `tf_dev_groundweapon_start deagle save`, hand-tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang` and `tf_dev_groundweapon_print save`, judged on screenshots (standing view and close side view) |
| `content/tactical-force/sprites/weapon_deagle.txt` (new, committed) | the `weapon_coltpython.txt` layout: `weapons/deagle/select_deagle` and `weapons/deagle/select-active_deagle` cell `0 90 170 45` (320 and 640 rows), ammo `ammo/50ae/hud_50ae 24 72 24 24`, the two crosshair rows |
| `content/tactical-force/events/deagle.sc` (new, committed) | the one-line event script (the `tmp.sc` comment pattern) |
| `content/tactical-force/tactical-force-cs.fgd` | armoury `item(choices)`: `29: "weapon_deagle (CS Desert Eagle) [TF]"`, new `101: "weapon_coltpython [TF]"` after `100`; header comment (lines 3-5): "... 25 HK USP, 29 Desert Eagle and the Tactical Force items 100 HK MP7 and 101 Colt Python are kept ..."; `game_player_equip`: the `weapon_deagle` key label `"Give Desert Eagle [TF]"`. **Keep CRLF** (edit with a CRLF-preserving tool, as P15aw) |
| `scripts/import-dev-assets.bat` | a new env var **`TF_DEAGLE_SOUND_DIR`** (default `%USERPROFILE%\Downloads\mills_deagle_iiopn_anims\sound\weapons`, documented in the header list, read as data only) and a new **all-or-nothing Desert Eagle block** after the Colt Python block (every source checked first, existence + SHA-256): `deagle-1.wav` `c87c91a3862181fcfec4a19884f6ebe6481f2de78eb015ff44ccc70463cff86e` -> `sound\weapons\deagle\deagle.wav`; `Draw.wav` `40e8037f36e4ce642d2b7825a97fa64acd1b9df051f3000bbe2518437d71850b` -> `sound\weapons\deagle_draw.wav`; `slideforward.wav` `12c1abe2783c3511a398a2a4b9b6c772b0aaecf12ed07fa0d9a3349befd007ed` -> `sound\weapons\deagle_slideforward.wav`; `clipout.wav` `3d2ab4009f90e3a8d46b7a0e84cfa7d997cee18762308fdb1cd51f73531a1d3e` -> `sound\weapons\deagle_clipout.wav`; `Clipthrow.wav` `13aa19493f48bc299004333f16300029e47b234bba27f8bb3c76f0946daaa435` -> `sound\weapons\deagle_clipthrow.wav`; `clipin.wav` `3e0724a38444597bab79c40fb81c1ee388d0edc3fe1ddaead4fdedf6da9bc2a6` -> `sound\weapons\deagle_clipin.wav`; `%CS%\sound\weapons\dryfire_pistol.wav` `343e14613d639ec3ba2a20218825fcfadd36051cbc5079eef126d9a5e885b84d` -> `sound\weapons\deagle\dryfire_deagle.wav`; `%CS%\sprites\640hud10.spr` `65c570f7c51618557569f4f11624744ae83cd9230fb7c80d229da2f81c55b843` -> `sprites\weapons\deagle\select_deagle.spr`; `%CS%\sprites\640hud11.spr` `c37897eea6139c7ee0ae98fe064fb689d34c0eb2a9c42baf8aeb6d5710f2ebc7` -> `sprites\weapons\deagle\select-active_deagle.spr`; `%CS%\sprites\640hud7.spr` `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` -> `sprites\ammo\50ae\hud_50ae.spr`; `%CS%\models\pshell.mdl` `5cff2c288600c5861e1fd84b64b7c9964327a4aa796ed1a578bf965d0f7691cc` -> `models\ammo\50ae\shell_50ae.mdl`; `%AMMO%\w_9mmclip.mdl` `2afde7ef1e3d987d203f517715dedc482768cc666c964a617990326734ee00e1` -> `models\ammo\50ae\w_50ae.mdl`; `%AMMO%\w_9mmclipt.mdl` `18ce87d7f1e23f69f479a99a2e5c49ee5ea95e2712ade3b4c6496fbc172bae3d` -> `models\ammo\50ae\w_50aeT.mdl` (**13 files**; hashes read on this machine 2026-12-10; all PCM WAV, so plain `:row`, no `:convert`). Every row uses `:row` / `:check` (no source file is executed). One line `call :skin deagle` in the skins list (after `call :skin tmp`) copies `build_deagle\v_deagle.mdl` and `p_deagle.mdl`. Header: the weapon list of line 2 gains "Desert Eagle", the exit-code line gains "the Desert Eagle files (13, P15ay.1)", the totals `310` -> `323` (the echo line and the exit-code text). |
| `game/primext/TACTICAL_FORCE.md` | a Desert Eagle section (values and sources, the .50 AE ammo, the sound mapping D10, the recompile D11); the armoury section: **29 Desert Eagle** (`weapon_deagle`), **101 Colt Python** (`weapon_coltpython`, a Tactical Force item), the dev-build line `tf_dev_armoury` tries 25, 29 and 101 |
| `README.md` | the weapon list (Desert Eagle paragraph); the armoury paragraph: "29 the Desert Eagle", "101 (a Tactical Force item) the Colt Python", Desert Eagle reserve 21 |

## 5. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding |
|---|---|---|---|---|---|---|
| `TF_DEAGLE_SOUND_DIR` | the Desert Eagle sound download folder (holds `deagle-1.wav`, `Draw.wav`, `slideforward.wav`, `clipout.wav`, `Clipthrow.wav`, `clipin.wav`) | optional | `%USERPROFILE%\Downloads\mills_deagle_iiopn_anims\sound\weapons` | `D:\downloads\mills_deagle\sound\weapons` | `scripts\import-dev-assets.bat` | `if "%TF_DEAGLE_SOUND_DIR%"=="" set ...`; every file SHA-256 pinned, a missing or different file skips the whole block with one line |

Existing: `CS_ROOT`, `HL_ROOT` (the `%AMMO%` clip pair), `TF_SKINS_DIR`. Evidence runs keep `TF_LOADOUT_DIR` (scratch) and `TF_EXPECT_KIND=test`. Not secrets.

## 6. Database / API

- **Database changes:** none. **API changes:** none (no new network message; the existing `weapon_data_t` fields: `m_iWeaponState` mode / latch, the accuracy
  fields; the new ammo id 28 is below `MAX_AMMO_SLOTS` 32).

## 7. Files to create / change (summary)

Fork (`game/primext`): new `game_shared/weapons/deagle.{h,cpp}`, `server/weapons/weapon_deagle.{h,cpp}`, `server/entities/ammo_50ae.{h,cpp}`,
`client/events/deagle_fire_event.{h,cpp}`; changed `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h`,
`game_shared/weapons/{tf_ammo,tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_armoury,tf_occlusion}.*`, `game_shared/tf_loadout_choice.cpp`,
`server/weapons.cpp`, `server/entities/armoury_entity.cpp`, the self-test files of section 8, `TACTICAL_FORCE.md`. CMake: the GLOBs pick up the new `.cpp` files
(the developer confirms `server/entities/` is globbed, as the `ammo_9mm` of P14m).
hl: `content/tactical-force/{data/weapons/weapon_deagle.json, sprites/weapon_deagle.txt, events/deagle.sc, tactical-force-cs.fgd}`, `scripts/import-dev-assets.bat`,
`README.md`, the gitlink, this plan and its evidence. Outside both repos (never committed): `build_deagle\v_sequences.json`, `v_deagle.qc`, `v_deagle.mdl`,
`v_compile.log`, the backup `v_deagle_before_sound_names.mdl` (D11).

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestDeagle` (`client/tf_weapons_selftest.cpp`, the `TestTMP` pattern) | constants (7, 7, 21, 54, 0.81, 4096, 0.225, -2 punch, 50ae, chamber, ejects, weight 7 / 2.2 kg); registry row (`deagle` / `weapon_deagle` / id 41 / "DESERT EAGLE" / Pistol / `kSemiOnly` / named anims / p_ model / hold `onehanded`); `Resolve( "deagle" )`, `Resolve( "weapon_deagle" )`; bullet row 54 / 0.81 / 4096; carry 21; ammo `50ae` id 28, MaxCarry 35, box 7, `ammo_50ae`, CS name `50AE`; accuracy profile `kDeagle` equal to the D5 numbers (and to `kFixtureDeagle`); `GetItemInfo` slot 1 / position 3 / MaxClip 7 / weight 7 / SELECTONEMPTY; `iPosition < MAX_WEAPON_POSITIONS`; armoury `Find( 29 )` -> `weapon_deagle`, csName "Desert Eagle", `At( 3 )`, `ModelFor == DEAGLE_P_MODEL`; `Find( 101 )` -> `weapon_coltpython`, csName "Colt Python", `At( 21 )`, `ModelFor == COLTPYTHON_P_MODEL`; `Find( 102 ) == NULL`; `ArmouryMode( DEAGLE_TRIGGER_MODES ) == kSemi`; catalogue `deagle` in Slot::Secondary; asset path macros (`models/weapons/deagle/v_deagle.mdl`, `weapons/deagle/deagle.wav`, `weapons/deagle/dryfire_deagle.wav`, `models/ammo/50ae/shell_50ae.mdl`) shorter than 64 |
| `TestDeagleContext` (`client/tf_trigger_selftest.cpp`, the Glock 17 sim pattern) | default sustained values (70, 1, 1.5); Semi: a held trigger fires one round, a second pull after 0.225 s fires again, a pull before it does not; the dry click with clip 0 (one per press, 0.2 s); reload: 3 -> 8, 7 -> 8, 8 refused, 0 -> 7, 3 with 1 reserve -> 4, no reserve refused (every chamber branch); the punch is -2 per shot; first deploy next attack = `DEAGLE_DRAW_INITIAL_ANIM_TIME`, second = `DEAGLE_DRAW_ANIM_TIME`; after a shot `m_flShootAnimEnd` = `DEAGLE_SHOOT_ANIM_TIME`; R pressed during the shoot animation is queued and starts when it ends; the Pistol accuracy: rest 0.9, two shots 0.1 s apart lower it by ( 0.4 - 0.1 ) x 0.35 each, floor 0.55 |
| `TestDeagleNamedSet` (`client/tf_weapon_anim_selftest.cpp`, the `TestTMPNamedSet` pattern) | `UsesNamedAnims()`; `FallbackAnimLength` every role (Draw / DrawEmpty 32/30, DrawInitial 41/30, Shoot / ShootEmpty 32/30, Reload 81/42, ReloadEmpty 94/42, Holster / HolsterEmpty 13/30, Idle 0); the installed model's ten lengths by label within 1 ms (SKIP when not installed) |
| `TestMigratedModelsComplete` | the installed `v_deagle.mdl` has the 11 named sequences (automatic from the registry row) |
| `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, `TestLoadoutCatalogueCoversRegistry` | pass with the Desert Eagle rows (routine); `TestBackWeapon` / `TestBackPenetration` need no row (Secondary) |
| `TestGunBase` (P15au.1) | the Desert Eagle is a gun with `BurstRounds() == 0` (one added line) |
| `TestMuzzleFlash` | the row `{ WEAPON_DEAGLE, 21, 1 }` (option 21 of the human's model) |

### 8.2 Existing tests that must change (consequences of the request; approved with the design, re-listed by the developer at the plan)

Non-routine (they encode "item 29 is the Colt Python" or "101 is unmapped"; the human asked for both changes):

| File:line (`tf-base-196`) | Today | After |
|---|---|---|
| `client/tf_weapons_selftest.cpp:2653-2669` (`TestArmoury`) | `c = Find( 29 )` is `weapon_coltpython` with `COLTPYTHON_P_MODEL`; "registry link: ... coltpython 26" | `Find( 29 )` is `weapon_deagle` with `DEAGLE_P_MODEL`, link id 41; a new check `Find( 101 )` is `weapon_coltpython` (`COLTPYTHON_P_MODEL`, link 26); message texts follow |
| `client/tf_weapons_selftest.cpp:2182` | `tf_armoury::Find( 101 ) == NULL` | `Find( 102 ) == NULL` ("101 is the Colt Python since P15ay.1") |
| `client/tf_weapons_selftest.cpp:623` | `tf_ammo::ById( 28 ) == NULL` "28 -> nullptr" | `ById( 15 ) == NULL` ("15 -> nullptr: below the TF range; 28 is .50 AE since P15ay.1") |

Routine (every new weapon or ammo type edits them; found by grep, a few more of the same kind may surface at the first run; any non-count failure: stop and report):

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:950`, `:2179`, `:2233`, `:2665` (and any other `tf_armoury::Count() == 21`) | `21` -> `22` (messages too) |
| `client/tf_weapons_selftest.cpp:625`, `:627` | `tf_ammo::Count()` 15 -> 16 (test build), 12 -> 13 (real build); "ten" -> "eleven" |
| `client/tf_trigger_selftest.cpp:230`, `:2555` | `tf_weapon_registry::Count() == 28` -> `29` |
| `client/tf_loadout_selftest.cpp:79` (and the Secondary count, if pinned) | catalogue 22 -> 23 rows; Secondary 3 -> 4 |
| the "one context per registry weapon" lists: `TestChamberRule`, `TestRateOfFireTable`, `TestGunBase`, the P13m source list, the P14p empty list | `CDeagleWeaponContext` joins each; `noChamber` unchanged; `TestGunBase` guns +1 |
| `client/tf_weapon_anim_selftest.cpp` `TestNonMigratedUnchanged` | `WEAPON_DEAGLE` joins the migrated list ("P15ay.1: the Desert Eagle") |
| `client/tf_player_anim_selftest.cpp` (per-weapon hold rows, count check) | `{ "DESERT EAGLE", "onehanded", DEAGLE_RELOAD_TIME }` |
| `client/tf_accuracy_selftest.cpp:136` (ids with a profile) | `WEAPON_DEAGLE` joins the list |
| `client/tf_bot_selftest.cpp` | unchanged (no new primary; `reserve: every registry row except the C4` covers the new secondary through the `50ae` row) |

### 8.3 Model check (before the code; D11)

`v_deagle_before_sound_names.mdl` exists and equals the old `v_deagle.mdl` (SHA-256); the new `v_compile.log` has no error; the compiled model has 11 sequences with the
frame counts and fps of section 3 and exactly the events of section 3 (read back with the folder's tooling or `TestDeagleNamedSet`); no event names `Clipinsert`,
`weapons/draw.wav` or a capitalised path.

### 8.4 Evidence (test build in the worktree's dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. `scripts\import-dev-assets.bat` into the worktree dist: the Desert Eagle block copies its 13 files, `skin deagle: v_deagle.mdl copied` and `p_deagle.mdl copied`; the
   Colt Python files (`sound\weapons\colt-python\*`, `bull_*.wav`, its sprites) are unchanged (hashes before / after).
2. Self-tests green (totals, `TestDeagle`, `TestDeagleContext`, `TestDeagleNamedSet`, `TestMigratedModelsComplete` not skipped).
3. **SP** `de_dust2_cz` with a scratch profile whose Secondary is `deagle` (and a primary): spawn, select the Desert Eagle (`draw_initial` with the slide sound on the first
   draw); screenshots: first-person idle, a tilted reload frame, a shot frame with the shell leaving the port, third person (one-handed hold). Fire: one round per pull,
   `TFSHOT` gaps >= 0.225 s, view kick visible; T refused (`TFTRIGGER`). Reload with rounds left -> 8 (clip-out, clip-throw, clip-in heard: no `S_LoadSound` warning for
   `weapons/deagle_*`), from empty -> 7 (`reload_empty`, slide sound). Drop (G) with a primary carried: the primary is selected; pick the Desert Eagle up again.
4. **MP** `+maxplayers 4` with a second client and bots: the same sequence on the listen host; the second client sees the one-handed hold and the dropped Desert Eagle
   (its ground row); `ammo_50ae` placed with `tf_test_give` / `give` adds 7 rounds up to 35.
5. **Armoury (SP and MP):** `tf_dev_armoury 29` gives the Desert Eagle in Semi; `tf_dev_armoury 101` gives the Colt Python; with the Colt Python held, item 29 refuses
   (slot full) and stays; the `TFARMOURY` summary counts items 29 and 101 as kept; `fy_dust_c11` loads with its usual kept count (an item-29 armoury, if any, now shows
   the Desert Eagle).
6. **Screenshots for the human:** ground (standing view and close side view), tuned row saved in `weapon_deagle.json`.
7. Real-build smoke: SP and MP map load, spawn with the Desert Eagle from the scratch profile, fire, reload, `tf_dev_*` absent, no `Host_Error`.

## 9. Done when

- The Desert Eagle is chosen from the loadout, given at spawn, found in item-29 armouries, dropped / picked up, and fires Semi with the CS Desert Eagle numbers in SP and MP,
  chambered 7 + 1, on the new .50 AE ammo; the Colt Python is given by item 101 and is otherwise unchanged.
- Every self-test passes; x64 test and real builds succeed; the evidence of 8.4 is in `p15ay1-deagle/evidence/`; no `Host_Error`.
- FGD (CRLF kept), data file, sprite txt, event script and import lines are in the hl PR; no third-party file is committed.
- Fork PR merged and tagged, hl gitlink bumped; `TACTICAL_FORCE.md` / README updated; every CLAUDE.md new-weapon rule met (named set, chamber true, sustained defaults,
  catalogue row, FGD, ground row, `call :skin deagle`, no `w_` model, real-unit speed, SP/MP parity).

## 10. Points the human may revisit (defaults applied; none blocks)

- **Q1 (D12)** weight 2.2 kg (139.3 u/s in hand).
- **Q2 (D6)** reserve 21 (3 magazines) and the .50 AE carry limit 35 (the CS limit; the 5.56 row uses 2 x CS, the 9 mm row the CS limit).
- **Q3 (D10)** the Colt Python keeps the CS Desert Eagle HUD icon it has used since P11i, so both pistols show the same select icon; a Colt icon is a follow-up.
- **Q4 (D13)** bots keep the HK USP as their secondary.
- Note: ammo id 28 is the last free real-build ammo id (D6).
