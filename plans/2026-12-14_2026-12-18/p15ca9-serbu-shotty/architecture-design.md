# P15ca.9: Serbu Super-Shorty (3-shell pump shotgun, no chamber, M3 damage and 12-gauge carry) in the Secondary slot: architecture design

- **Task:** P15ca.9 (`plans/2026-12-14_2026-12-18/p15ca9-serbu-shotty/`). Feature: F15ca.9 (not yet in `features.md`; `description.txt` written by the architect from the human's final words, as P15ca.1).
- **Depends on:** **P15ca.8** (Beretta M9) for the merge order only: both add a weapon to the same tables, so the counts below assume the Beretta merged first (registry 34 -> 35, catalogue 30 -> 31, import total 386 -> 392). No code dependency: the work can run in parallel and rebase. Builds on done work: **P12d / P15ai** (the M3 and the 14-animation shotgun set: the template), **P15ak** (the XM1014: a second shotgun on the set), **P15bn.1** (a Secondary-slot gun is `WeaponClass::Pistol`), P15bu.1 (view-model block), P15bv.5 (`Choice::cost`), P15ba.8 (`BulletForWeapon`), P11f / P15v (chamber rule), P13p (p_ as world model).
- **Branches:** fork **`tf/p15ca9-serbu-shotty`** from the latest tag (`tf-base-277` today; rebased on the P15ca.8 tag before its PR), PR into `master`, tag `tf-base-N+1`; hl **`features/p15ca9-serbu-shotty`** (gitlink, content, import script, README, **CLAUDE.md and the three agent wiring blocks** (chamber and shotgun-set rule text), this folder, evidence). No engine or mainui change. Own worktree and own `dist`.
- **Status: BLOCKED — awaiting human confirmation** of the existing-test changes in 8.2: the routine count / list updates, and three whose meaning changes by the human's own decisions (`TestChamberRule` gains the Serbu as an exception: pre-decided by the human 2026-12-18; the shotgun-set registry check "exactly the M3 and the XM1014" becomes "the M3, the XM1014 and the Serbu"; `TestInstalledViewModelProfiles` checks all 14 sequences of a shotgun-set model instead of sequence 0 only: stronger, not weaker). Defaults D5, D6, D12, D14 are listed in section 10; they do not block.
- **Author:** architect agent, 2026-12-18. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Identity | Class **`weapon_serbu`** (architect's proposal: short and readable for mappers; CS has no class for it), asset code **`serbu-shotty`** (the human's folder and files `build_serbu-shotty\{v,p}_serbu-shotty.mdl`; class != `weapon_` + code, the accepted `weapon_aug` / `aug-a3` precedent), wire token **`serbu`**, display name **"Serbu Super-Shorty"**, HUD name **"SUPER SHORTY"** (12 chars, the `TestWeaponNames` limit), fire event `serbu` (`events/serbu.sc`). Files `game_shared/weapons/serbu.{h,cpp}`, `server/weapons/weapon_serbu.{h,cpp}`, `client/events/serbu_fire_event.{h,cpp}`; classes `CSerbuWeaponContext`, `CSerbu`, `CSerbuFireEvent`; macro prefix **`SERBU_`** (none in the fork, checked). Import line `call :skin serbu-shotty`. | architect (Q1) |
| D2 | Weapon id | **`WEAPON_SERBU 47`**: the next free id after the Beretta's 46 (if P15ca.9 merged first it would still take 47 and the Beretta 46: fixed numbers, no clash). | architect |
| D3 | Weapon class | **`WeaponClass::Pistol`**, the P15bn.1 rule "in this code base Pistol is the class of every Secondary-slot gun". It keeps, with no new code: no back row (`tf_weapon_data::Targets` skips Pistol), out of the bot primary pool (`tf_bot_loadout_run.cpp:47` rolls Shotgun / Rifle / ... only) and out of bot pick-ups (`ShouldPickUp` refuses `kClassPistol`), the catalogue invariant "a pistol is a secondary", the as_ rule (not banned). Two shotgun traits that the class would lose are restored per weapon: the **muzzle-flash size** (a `tf_muzzle_flash::kWeaponScales` row `{ WEAPON_SERBU, 0.40f }`, the Shotgun class value; today that table holds only the terminator) and the **occlusion flash** (`tf_occlusion.cpp` `case 47:` in the shotgun row, 50). The third-person hold is the weapon's own `"shotgun"` (Pistol and Shotgun have no `tf_player_anim` row: both keep the deploy extension). Alternative not chosen: `WeaponClass::Shotgun` and re-key the four class checks on the HUD slot (the P15bn.1 rejected option). | architect (P15bn.1 rule) |
| D4 | Slot / HUD | **Secondary** (`iSlot 1`, key 2, `iItemSlot() 2`), **position 7** (... TMP 5, Beretta M9 6), `ITEM_FLAG_SELECTONEMPTY`, **`iWeight 5`** (every Secondary; the CS M3 weight 20 would rank it with the primaries in `GetNextBestWeapon`). One secondary at a time (P11d). | architect |
| D5 | Damage and pellets (human: "same as m3") | **Exactly the M3's**, by construction: the Serbu fires the M3's bullet type **`BULLET_PLAYER_12GAUGE`** (no new enum value, no new `BulletDef`: one row, so a later M3 damage change moves both) with `SERBU_PELLETS M3_PELLETS` (6), `SERBU_DISTANCE M3_DISTANCE` (3000 u): 15 per pellet to 590 u (15 m), linear to 1 at 1969 u (50 m), 1 to 3000 u, nothing beyond. `BulletForWeapon` row `{ WEAPON_SERBU, BULLET_PLAYER_12GAUGE, SERBU_PELLETS }`. The cone, kick and cycle are also the M3's (`SERBU_CONE M3_CONE` 0.0675, punch 4-6 / 8-11 in the air, `SERBU_CYCLE_TIME M3_CYCLE_TIME` 0.875 s): the human named only damage and ammo; a shorter barrel's wider cone is not invented (Q2). | human / architect |
| D6 | Tube, chamber (human) | `SERBU_MAX_CLIP 3`, `SERBU_DEFAULT_GIVE 3`, **`SERBU_CHAMBER false`** (human 2026-12-18: the fourth tube-fed exception). A reload always ends at 3 shells, shell by shell. | human |
| D7 | Ammo and carry (human: "same as m3") | The **`12gauge`** row (`tf_ammo` id 19, max carry **64**, shared with the M3 and XM1014). **`SERBU_DEFAULT_CARRY M3_DEFAULT_CARRY`** (32): a new Serbu on an empty pool brings 3 + 32, exactly as a new M3 brings 8 + 32; a loadout spawn tops the 12-gauge pool up to 64 (`TopUpReserve`), as for the M3; a 12-gauge box (8) stops at 64. With an M3 or XM1014 as primary the two share one pool of 64. `SERBU_AMMO "12gauge"`. | human |
| D8 | Reload: the 14-animation shotgun set | `SERBU_SHOTGUN_ANIMS true`, `SERBU_NAMED_ANIMS false` (never two sets), `DefaultDeploy` with `tf_weapon_anim::kFromSet`, the reload roles `tf_weapon_anim::ShotgunRole`, `FallbackShotgunAnimLength` constants used only when the model cannot be read. Rules = the M3's **`serbu::kReloadRules = { true }`** (a pull during `start_reload[_empty]` is remembered, the start finishes, then the end plays with no shell), the latched `fromEmpty` flag in `iuser3` with the M3 packing (`m3::PackNetExtra`). The shared state machine is `tf_shotgun_reload` (pure functions); the context is the M3's, line for line, with `SERBU_*` constants (as P15ak did for the XM1014). | CLAUDE.md / P15ai |
| D9 | Shell ejection | Delayed to the pump as the M3 (`tf_delayed_shells::Queue( ..., SERBU_SHELL_DELAY, TF_AMMO_SHELL( "12gauge" ), TE_BOUNCE_SHOTSHELL )`). **`SERBU_SHELL_DELAY tf_shoot_anim::FrameLength( 17, 29.0f )`** = 0.552 s: the model's `shoot` plays the pump sound at frame 16 of 29 fps. `shoot_empty` has no pump (the last shell is not cycled): no shell is queued for it, as the M3's `shoot_empty`. Shell offsets start from the M3's and are tuned by eye on a shot screenshot. | model / architect |
| D10 | Accuracy, sustained, RPM | `tf_accuracy` profile **`kSerbu`** = the M3's Fixed archetype with `SERBU_CONE` and the M3 range crosshair (`SERBU_XHAIR_*` = `M3_XHAIR_*`), label "Serbu". Sustained accuracy: the **defaults** (no `SustainedFor` row; a 6-pellet pull is one shot). No rate-of-fire range. | CLAUDE.md |
| D11 | Weight | `SERBU_WEIGHT_KG 2.2f` (Serbu Super-Shorty about 2.0 kg + 3 shells about 0.15 kg); about 8 u/s penalty, **~139 u/s** in hand (the developer logs the exact `PenaltyFromWeight` value). | architect |
| D12 | Sounds (human: reuse the M3's) | A new **all-or-nothing Serbu block** reading the **same sources as the M3 block** (`TF_M3_ADDON_DIR` download and the CS install, existing pins), no new env var: fire `m3-1.wav` -> `sound\weapons\serbu-shotty\serbu-shotty.wav`; the model's baked paths `weapons/serbu-shotty/serbu_pump.wav` <- `m3_pump.wav` (download) and `weapons/serbu-shotty/serbu_insertshell.wav` <- CS `m3_insertshell.wav`; dry click CS `dryfire_rifle.wav` -> `sound\weapons\serbu-shotty\dryfire_serbu-shotty.wav` (the M3's click). The baked names `serbu_<role>.wav` deviate from `<role>_<code>.wav` (the model is not edited; accepted as for every baked path). | human / architect |
| D13 | HUD icons | CS has no Serbu icon. The **M3 cell** (CS `640hud1.spr` / `640hud4.spr`, cell `0 135 170 45`, existing pins) -> `sprites\weapons\serbu-shotty\select_serbu-shotty.spr` / `select-active_serbu-shotty.spr`; ammo icon `ammo/12gauge/hud_12gauge 0 73 24 22` (the M3's). `content/tactical-force/sprites/weapon_serbu.txt`. | architect |
| D14 | FGD (human asked) | CS has no Serbu entity and no armoury item. **No armoury item** (the armoury item list stays CS / ReGameDLL numbering plus the two TF items; a TF item 102 would collide with the unmapped probe 102 of `TestArmoury`). The FGD gets: (a) a **header comment line** "weapon_serbu (P15ca.9) is the Serbu Super-Shorty, a Tactical Force secondary shotgun: Counter-Strike has no armoury item for it, so it is not in the armoury_entity list", the knife's pattern; (b) a **`game_player_equip` key** `weapon_serbu (choices) : "Give Serbu Super-Shorty [TF]"` (the entity gives any class by key; this is the one way a mapper places it), after `weapon_xm1014`. | architect (Q3) |
| D15 | Bots | No change (D3): bots never get it and never pick it up. MP only. | P15bn.1 rule |
| D16 | Ground / back | No back row (Pistol class). `content/tactical-force/data/weapons/weapon_serbu.json` with a **`ground` row only**, started with `tf_dev_groundweapon_start serbu-shotty save`, tuned with `tf_dev_groundweapon_id` / `_ofs` / `_ang`, `tf_dev_groundweapon_print save`, judged on screenshots (standing view, close side view) side by side with the M3's. | CLAUDE.md |
| D17 | Rule text (human) | **CLAUDE.md** and the identical **"Project wiring — hl" block of the three agent files** (`.claude/agents/{product-owner,architect,developer}.md`): the chamber rule names "**M3, XM1014, Colt Python and the Serbu Super-Shorty** (`<W>_CHAMBER false`)" and "`TestChamberRule` pins M3, XM1014, Colt Python, the Serbu and the C4 as the only no-chamber weapons"; the shotgun-set rule's "Today the M3 ... and the XM1014" gains "and the Serbu Super-Shorty (asset code `serbu-shotty`, class `weapon_serbu`, P15ca.9)". The three blocks stay identical. `TACTICAL_FORCE.md` gets the same in its chamber and shotgun sections. | human |

## 1. The M3 values reused (fork `tf-base-277`, `game_shared/weapons/m3.h`, `tf_ballistics.cpp:48-65`, `tf_ammo.cpp:33`)

| Value | M3 source | Serbu |
|---|---|---|
| Pellets 6, 15 per pellet, min 1 | `M3_PELLETS`, `M3_PELLET_DAMAGE`, `M3_MIN_PELLET_DAMAGE` ([human] 2026-11-29, OQ-M5) | the same bullet type (D5) |
| Full damage to 590 u, 1 HP from 1969 u, nothing beyond 3000 u | `tf_ballistics.cpp:65` row `BULLET_PLAYER_12GAUGE` | the same row |
| Cone 0.0675; air x2, move x1.5, duck x0.5 | `M3_CONE` ([RGD] `wpn_m3.cpp:3`), `tf_accuracy.cpp:146-160` | `kSerbu` (D10) |
| Punch 4-6, in the air 8-11 | `M3_PUNCH_*` ([RGD] `wpn_m3.cpp:179-181`) | `SERBU_PUNCH_* M3_PUNCH_*` |
| Cycle 0.875 s | `M3_CYCLE_TIME` ([RGD] `wpn_m3.cpp:162`) | `SERBU_CYCLE_TIME M3_CYCLE_TIME` |
| Dry click 0.2 s | `M3_DRY_DELAY` | `SERBU_DRY_DELAY M3_DRY_DELAY` |
| 12-gauge: max carry 64, box 8; a new M3 brings 32 | `tf_ammo.cpp:33`, `M3_DEFAULT_CARRY` | D7 |
| Trigger Semi only | `M3_TRIGGER_MODES` | `kSemiOnly` |
| Hold `shotgun` | `M3_HOLD_EXT` | `SERBU_HOLD_EXT "shotgun"` |
| Tube 8, no chamber | `M3_MAX_CLIP`, `M3_CHAMBER` | **3**, no chamber (human) |

## 2. Behaviour

| Property | Value |
|---|---|
| Slot / HUD | Secondary, key 2, `iSlot 1`, `iPosition 7`, `iItemSlot() 2`, SELECTONEMPTY, `iWeight 5` |
| Tube / give / reserve | 3, no chamber / 3 / 32 when new, 64 at a loadout spawn (`12gauge`, max 64, shared with the M3 and XM1014) |
| Fire | one pull = 6 pellets of the M3 row, Semi only, 0.875 s cycle; a 3-shell tube empties in 3 pulls |
| Reload | shell by shell: `start_reload` (tube not empty) or `start_reload_empty` (empty, pumps), `insert` per shell (from the shared reserve) until 3 or the reserve is gone, `end_reload` / `end_reload_empty` latched at the start; a pull ends it (never a shot), an insert in progress finishes and counts |
| Spread / crosshair | `kSerbu` (the M3 Fixed cone and range crosshair) |
| Sustained accuracy | defaults (a pull is one shot; 1 %, min 70 %, 1.5 s / 1.2 s crouched) |
| Dry fire | one click per press, 0.2 s, `weapons/serbu-shotty/dryfire_serbu-shotty.wav` |
| Animations | the 14-sequence shotgun set by name; `target_view` tilt automatic (5 degrees in draw, reload stages and holster) |
| Third person | hold `shotgun`, class Pistol; the human's p_ model; lies on the floor with its ground row; never on the back |
| Flash | v_ event 5001 option **21** (sprite 1); view-model flash scale 0.40 (D3 row); occlusion flash 50 |
| Shells | one 12-gauge shell at the pump, 0.552 s after the shot (D9) |
| Speed | ~139 u/s in hand (2.2 kg) |

SP / MP: shared code only (weapon context, `tf_shotgun_reload`, loadout, armoury-free pick-up / drop). Not on the as_ ban list (a pistol-class secondary; not a sniper rifle, shield or explosive grenade).

## 3. The human's models (read 2026-12-18 from `D:\big-projects\tactical-force\skins\build_serbu-shotty`, read only: `check_mdl.log`, `p_check_mdl.log`, `v_serbu-shotty.qc`, `v_compile.log`)

`v_serbu-shotty.mdl` (1 046 656 bytes, SHA-256 `90d8f53cab128acd...`, 49 bones, **bone-weighted**, textures `Grip.bmp`, `Main.bmp` (two-sided), `v_hands.bmp`; `keyvalues 80 bytes`, the QC block `cstrike_source` / fov 74 / znear 1; kept at the CS:S position):

| idx | Sequence | fps | frames | length (n-1)/fps | events |
|---|---|---|---|---|---|
| 0, 1 | idle / idle_empty | 12 | 101 | loop | - |
| 2 | draw | 35 | 31 | 0.8571 | - |
| 3 | draw_initial | 35 | 41 | 1.1429 | 17 `serbu_pump` |
| 4 | draw_empty | 35 | 31 | 0.8571 | - |
| 5 | shoot | 29 | 36 | 1.2069 | 0: 5001 "21"; 16 `serbu_pump` |
| 6 | shoot_empty | 29 | 23 | 0.7586 | 0: 5001 "21" |
| 7 | start_reload | 33 | 21 | 0.6061 | - |
| 8 | start_reload_empty | 33 | 44 | 1.3030 | 9 `serbu_pump` |
| 9 | insert | 34 | 18 | 0.5 | 0 `serbu_insertshell` |
| 10 | end_reload | 30 | 19 | 0.6 | - |
| 11 | end_reload_empty | 30 | 26 | 0.8333 | 7 `serbu_pump` |
| 12, 13 | holster / holster_empty | 30 | 14 | 0.4333 | - |

Exactly the 14-sequence shotgun set. Attachments: 0 `silencer_mount` (0, 0, 0) muzzle (R1), 1 `shell` (-0.95, -2.5, -13.0) shell port, 2 `silencer_mount`, 3-5 `target_view`.
`p_serbu-shotty.mdl` (659 980 bytes, SHA-256 `ef9fd4ab14e09f43...`, 17 bones on `Bip01`, gun bone `gun` under `Bip01 R Hand` with `flash`, `eject`, `silencer_mount`, `pump`; not bone-weighted): `idle`, `idle_empty`. Also the world model.
`shoot` (1.21 s) outlasts the 0.875 s cycle: a second pull restarts `shoot` after the pump (frame 16, 0.55 s) has played; recorded as R2, no code.

## 4. Contract

### 4.1 `game_shared/weapons/serbu.h` (new; template `m3.h` / `xm1014.h`)

```cpp
#include "weapons/m3.h"	// the values it shares (D5, D7) and the iuser3 packing
#define WEAPON_SERBU			47	// the next free id after the Beretta M9's 46
#define SERBU_CODE			"serbu-shotty"	// models/weapons/serbu-shotty/{v,p}_serbu-shotty.mdl; skins folder build_serbu-shotty; class weapon_serbu (D1)
#define SERBU_CLASSNAME			weapon_serbu
#define SERBU_V_MODEL			TF_WEAPON_MODEL( SERBU_CODE, "v" )
#define SERBU_P_MODEL			TF_WEAPON_MODEL( SERBU_CODE, "p" )	// the one source of the p_ model
#define SERBU_HOLD_EXT			"shotgun"
#define SERBU_MAX_CLIP			3	// [human] 2026-12-18
#define SERBU_DEFAULT_GIVE		3
#define SERBU_DEFAULT_CARRY		M3_DEFAULT_CARRY	// [human] "the back pack ammo will be the same as m3": 32 when new; 64 (the 12gauge limit) at a loadout spawn
#define SERBU_AMMO			M3_AMMO	// "12gauge"
#define SERBU_WEIGHT			5	// every Secondary (D4)
#define SERBU_WEIGHT_KG			2.2f	// D11
#define SERBU_PELLETS			M3_PELLETS	// [human] damage and pellets the same as the M3
#define SERBU_DISTANCE			M3_DISTANCE
#define SERBU_CONE			M3_CONE	// D5 (Q2)
#define SERBU_CYCLE_TIME		M3_CYCLE_TIME
#define SERBU_DRY_DELAY			M3_DRY_DELAY
#define SERBU_SHELL_DELAY		tf_shoot_anim::FrameLength( 17, 29.0f )	// 0.552 s: the pump of the model's shoot (frame 16, 29 fps)
#define SERBU_PUNCH_MIN			M3_PUNCH_MIN
#define SERBU_PUNCH_MAX			M3_PUNCH_MAX
#define SERBU_PUNCH_AIR_MIN		M3_PUNCH_AIR_MIN
#define SERBU_PUNCH_AIR_MAX		M3_PUNCH_AIR_MAX
#define SERBU_XHAIR_REST_RANGE		M3_XHAIR_REST_RANGE
#define SERBU_XHAIR_SHOT_RANGE		M3_XHAIR_SHOT_RANGE
#define SERBU_XHAIR_ANCHOR_GAP		M3_XHAIR_ANCHOR_GAP
#define SERBU_XHAIR_MAX_GAP		M3_XHAIR_MAX_GAP
#define SERBU_CHAMBER			false	// [human] 2026-12-18: a tube-fed exception to the chamber rule (M3, XM1014, Colt Python, Serbu)
#define SERBU_EJECTS_SHELLS		true	// at the pump (SERBU_SHELL_DELAY)
#define SERBU_TRIGGER_MODES		tf_trigger::kSemiOnly
static_assert( tf_trigger::IsValidDef( SERBU_TRIGGER_MODES ), "P15ca.9: the Serbu mode table is valid" );
#define SERBU_NAMED_ANIMS		false
#define SERBU_SHOTGUN_ANIMS		true
// fallbacks = v_serbu-shotty.qc (frames, fps), used only when the model cannot be read
#define SERBU_DRAW_ANIM_TIME			tf_shoot_anim::FrameLength( 31, 35.0f )	// 0.8571, also draw_empty
#define SERBU_DRAW_INITIAL_ANIM_TIME		tf_shoot_anim::FrameLength( 41, 35.0f )	// 1.1429
#define SERBU_SHOOT_ANIM_TIME			tf_shoot_anim::FrameLength( 36, 29.0f )	// 1.2069
#define SERBU_SHOOT_EMPTY_ANIM_TIME		tf_shoot_anim::FrameLength( 23, 29.0f )	// 0.7586
#define SERBU_HOLSTER_ANIM_TIME			tf_shoot_anim::FrameLength( 14, 30.0f )	// 0.4333, also holster_empty
#define SERBU_START_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 21, 33.0f )	// 0.6061
#define SERBU_START_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 44, 33.0f )	// 1.3030
#define SERBU_INSERT_ANIM_TIME			tf_shoot_anim::FrameLength( 18, 34.0f )	// 0.5
#define SERBU_END_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 19, 30.0f )	// 0.6
#define SERBU_END_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 26, 30.0f )	// 0.8333
#define SERBU_LAST_SHOT_ANIM		-1

namespace serbu
{
constexpr tf_shotgun_reload::Rules kReloadRules = { true };	// the M3 rule (P15ai Q-S1)
}

class CSerbuWeaponContext : public CBasePlayerGun	// the CM3WeaponContext members and overrides, SERBU_* constants
{
public:
	CSerbuWeaponContext() = delete;
	CSerbuWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// CBasePlayerGun( layer, SERBU_CHAMBER, SERBU_EJECTS_SHELLS, SERBU_TRIGGER_MODES ); m_iDefaultAmmo SERBU_DEFAULT_GIVE, the "serbu" event
	int iItemSlot() override { return 2; }			// Secondary
	int GetItemInfo( ItemInfo *p ) const override;		// slot 1, position 7, 12gauge, MaxClip 3, weight 5, SELECTONEMPTY
	bool Deploy() override;					// DefaultDeploy( SERBU_V_MODEL, SERBU_P_MODEL, tf_weapon_anim::kFromSet, SERBU_HOLD_EXT )
	const char *PlayerWeaponModel() const override { return SERBU_P_MODEL; }
	void Holster() override;
	void PrimaryAttack() override;				// the M3 body: dry click, FireBullets( SERBU_PELLETS, ..., SERBU_DISTANCE, cone, BULLET_PLAYER_12GAUGE, seed ), SendNamedShootAnim( Clip() == 0 ), punch, event, cycle; TFSHOT lines
	void Reload() override;
	void WeaponIdle() override;
	void ItemPostFrameBegin() override;
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;
	float FallbackShotgunAnimLength( tf_weapon_anim::ShotgunRole r ) const override;
	void OnHolsterStart() override;
	const char *EmptySound() const override;		// TF_WEAPON_SOUND( SERBU_CODE, "dryfire" )
	float WeightKg() const override { return SERBU_WEIGHT_KG; }
	void WriteNetExtra( WeaponNetExtra &out ) const override { out.iuser3 = m3::PackNetExtra( m_fReloadInterrupt, m_fReloadFromEmpty ); }
	void ReadNetExtra( const WeaponNetExtra &in ) override { m_fReloadInterrupt = m3::InterruptOf( in.iuser3 ); m_fReloadFromEmpty = m3::FromEmptyOf( in.iuser3 ); }
	tf_shotgun_reload::Timing ReloadTiming();
	int m_fReloadInterrupt;
	int m_fReloadFromEmpty;
	uint16_t m_usFireSerbu;
private:
	void ApplyReload( const tf_shotgun_reload::Out &out, int fromPhase, bool interrupted );
	void ReloadLog( int from, int to, bool interrupted ) const;
	void EndReload( const char *reason );
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CSerbuWeaponContext> { static constexpr int32_t value = WEAPON_SERBU; };
```

`serbu.cpp` is `m3.cpp` with these constants (the developer may factor the common M3 / XM1014 / Serbu body into a shared helper only if it stays a pure move with the existing M3 / XM1014 sims green; not required).

### 4.2 Server, client, tables (fork)

| Where | Contract |
|---|---|
| `server/weapons/weapon_serbu.{h,cpp}` (new) | `class CSerbu : public CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_serbu, CSerbu )`; Precache: `SERBU_V_MODEL`, `SERBU_P_MODEL`, `TF_AMMO_SHELL( "12gauge" )`, `TF_WEAPON_FIRE_SOUND( SERBU_CODE )`, the dry click, the baked `weapons/serbu-shotty/serbu_pump.wav` and `serbu_insertshell.wav`, the event; no `w_` model |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_serbu" )` after the Beretta M9 |
| `server/game.cpp` (`tf_test_weaponanim`, test build) | setups **`serbu-full`** (3 + 32), **`serbu-empty`** (0 + 32), **`serbu-1`** (1 + 32), **`serbu-noreserve`** (0 + 0), each with an AK-47 primary carried and the Serbu in hand; the `report` prints `fromEmpty` for a `CSerbuWeaponContext` too |
| `client/weapon_predicting_context.cpp` | `case WEAPON_SERBU:` creates `CSerbuWeaponContext` |
| `client/events/serbu_fire_event.{h,cpp}` (new), `client/events/game_event_manager.{h,cpp}` | `CSerbuFireEvent` (template `CM3FireEvent`: pellet decals / tracers as the M3, shell queued with `SERBU_SHELL_DELAY`, none on the last shell), `RegisterSerbuEvents()` hooks `TF_WEAPON_EVENT( "serbu" )` |
| `game_shared/item_info.h` | **no change** (the M3 bullet type is reused, D5) |
| `game_shared/weapons/tf_ballistics.cpp` | **`BulletForWeapon` row `{ WEAPON_SERBU, BULLET_PLAYER_12GAUGE, SERBU_PELLETS }`**; the def table unchanged (comment on the M3 row: "also the Serbu, P15ca.9") |
| `game_shared/weapons/tf_accuracy.cpp` | `kSerbuTier` / `kSerbu` (the `kM3` shape with `SERBU_*`, label "Serbu"); row `{ WEAPON_SERBU, &kSerbu }`; no `SustainedFor` row |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_SERBU, SERBU_DEFAULT_CARRY }` |
| `game_shared/weapons/tf_weapon_registry.cpp` | row appended after the Beretta M9: `{ SERBU_CODE, "weapon_serbu", WEAPON_SERBU, "SUPER SHORTY", SERBU_TRIGGER_MODES, WeaponClass::Pistol, SERBU_P_MODEL, SERBU_WEIGHT_KG, SERBU_LAST_SHOT_ANIM, SERBU_HOLD_EXT, SERBU_NAMED_ANIMS, false, SERBU_SHOTGUN_ANIMS },	// P15ca.9: a Secondary shotgun (class Pistol, P15bn.1), the shotgun set` |
| `game_shared/weapons/tf_muzzle_flash.cpp` | `kWeaponScales[] = { { WEAPON_SERBU, 0.40f }, { 0, 0.0f } }` (D3) |
| `game_shared/weapons/tf_occlusion.cpp` | `case 21: case 25: case 47: return 50;` (comment: M3, XM1014, Serbu) |
| `game_shared/tf_loadout_choice.cpp` | `{ "weapon_serbu", "serbu", Slot::Secondary, "Serbu Super-Shorty", 5 },	// P15ca.9 (human 2026-12-18: 5 points)` after `weapon_elite` |
| `game_shared/weapons/tf_armoury.*`, `server/entities/armoury_entity.cpp`, `game_shared/bot/*`, `game_shared/tf_vip_rules.cpp`, `game_shared/npc/*`, `item_info.h` | **no change** (D14, D15, D3, D5) |
| `TACTICAL_FORCE.md` | a "Serbu Super-Shorty (P15ca.9)" section (values tied to the M3, the tube, the Pistol-class choice with its two restored traits, sound mapping D12, HUD D13, no armoury item, FGD D14); the chamber section and the shotgun-set section name the Serbu; id list gains 47 |

### 4.3 Content and assets (hl repo; third-party files never committed)

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_serbu.json` (new) | `{ "version": 1, "class": "weapon_serbu", "ground": { "origin": [...], "angles": [...] } }` (D16) |
| `content/tactical-force/sprites/weapon_serbu.txt` (new) | the `weapon_m3.txt` layout with `weapons/serbu-shotty/select_serbu-shotty` / `select-active_serbu-shotty` cell `0 135 170 45`; ammo `ammo/12gauge/hud_12gauge 0 73 24 22`; the crosshair rows |
| `content/tactical-force/events/serbu.sc` (new) | the one-line comment script |
| `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept**) | D14: the header comment line after the knife's; the `game_player_equip` key `weapon_serbu (choices) : "Give Serbu Super-Shorty [TF]" : 0 = [ 0: "No" 1: "Yes" ]` after `weapon_xm1014`. The armoury item list and its "kept items" header list are unchanged |
| `scripts/import-dev-assets.bat` | below |
| `README.md` | a `weapon_serbu` paragraph after the Beretta M9's (Secondary position 7, 3 shells no chamber, M3 damage / pellets / cone / cycle, 12-gauge shared limit 64, 3 + 32 when new, shell-by-shell reload, ~2.2 kg, no armoury item, the `game_player_equip` key, cost 5, bots never, the M3's sounds renamed, `call :skin serbu-shotty`, 6 files) |
| `CLAUDE.md`, `.claude/agents/{product-owner,architect,developer}.md` | D17 (the three wiring blocks identical) |

**`scripts/import-dev-assets.bat`:** header line 2 weapon list gains "Serbu Super-Shorty"; an **all-or-nothing Serbu block** after the M3 block (it needs the M3 block's 12-gauge shell and icon: comment says so), `:check` all 6 sources first, one skip line `Serbu skipped: a source is missing or differs; no Serbu file installed`; `call :skin serbu-shotty` after `call :skin beretta-m9` with a dated comment; exit-code text "the Serbu files (6, P15ca.9)" and the totals **386 -> 392** (the developer recounts). No new env var (`TF_M3_ADDON_DIR`, `CS_ROOT`).

| Source | Destination | Helper | SHA-256 (existing M3-block pins, re-read 2026-12-18) |
|---|---|---|---|
| `%TF_M3_ADDON_DIR%\sounds\m3-1.wav` | `sound\weapons\serbu-shotty\serbu-shotty.wav` | `:row` | `33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f` |
| `%TF_M3_ADDON_DIR%\sounds\m3_pump.wav` | `sound\weapons\serbu-shotty\serbu_pump.wav` | `:row` | `f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43` |
| `%CS%\sound\weapons\m3_insertshell.wav` | `sound\weapons\serbu-shotty\serbu_insertshell.wav` | `:row` | `590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d` |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\serbu-shotty\dryfire_serbu-shotty.wav` | `:row` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
| `%CS%\sprites\640hud1.spr` | `sprites\weapons\serbu-shotty\select_serbu-shotty.spr` | `:row` | `1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed` |
| `%CS%\sprites\640hud4.spr` | `sprites\weapons\serbu-shotty\select-active_serbu-shotty.spr` | `:row` | `17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d` |

## 5. Environment variables

None new. Existing, read: `TF_M3_ADDON_DIR`, `CS_ROOT`, `TF_SKINS_DIR`. Evidence runs keep `TF_LOADOUT_DIR` (scratch), `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`. None is a secret.

## 6. Database / API

None (no database, no HTTP API). No new network field (the shotgun flags use `iuser3` as the M3). The loadout wire gains one token (`serbu`), format and version unchanged.

## 7. Files to create / change

Fork, **6 new**: `game_shared/weapons/serbu.{h,cpp}`, `server/weapons/weapon_serbu.{h,cpp}`, `client/events/serbu_fire_event.{h,cpp}` (CMake globs pick them up).
Fork, **13 changed**: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_muzzle_flash,tf_occlusion}.cpp`, `game_shared/tf_loadout_choice.cpp`, `server/weapons.cpp`, `server/game.cpp`, `TACTICAL_FORCE.md`; plus the self-test files of section 8.
hl, **3 new**: `content/tactical-force/data/weapons/weapon_serbu.json`, `content/tactical-force/sprites/weapon_serbu.txt`, `content/tactical-force/events/serbu.sc`; **8 changed**: the FGD, `scripts/import-dev-assets.bat`, `README.md`, `CLAUDE.md`, the three `.claude/agents/*.md`, the gitlink; plus this folder and its `evidence/`.

## 8. Tests

### 8.1 New self-tests (test build)

| Test (file) | Covers |
|---|---|
| `TestSerbu` (`client/tf_weapons_selftest.cpp`, the `TestXM1014` pattern) | constants (clip 3, give 3, carry == `M3_DEFAULT_CARRY` 32, `12gauge`, chamber **false**, ejects, weight 5 / 2.2 kg, pellets / distance / cone / cycle / punch == the M3 macros); registry row (`serbu-shotty` / `weapon_serbu` / 47 / "SUPER SHORTY" / **Pistol** / `kSemiOnly` / shotgun set, not named, not grenade / p_ / `shotgun`); `Resolve` by code and class; `BulletForWeapon( 47 )` = `{ BULLET_PLAYER_12GAUGE, 6 }` **and equals the M3's row** (the damage-same rule); per-pellet damage 15 at 0 and 590 u, linear between 590 and 1969 u, 1 at 2000 u, 0 beyond 3000 u (the M3 curve); `ForNewWeapon( 3, 32, 0, 64 )` = 3 + 32, `ForNewWeapon( 3, 32, 50, 64 )` adds 14 (an M3 carried first); `GetItemInfo` slot 1 / position 7 / MaxClip 3 / weight 5 / SELECTONEMPTY / `iItemSlot() 2`, `iMaxAmmo1 == 64`; catalogue `serbu` in Secondary, cost 5, display "Serbu Super-Shorty"; not banned on as_; not in `tf_weapon_data::Targets` (no back row), in `GroundTargets`; `ScaleForWeapon( WEAPON_SERBU ) == 0.40f` (the kWeaponScales row beats the Pistol 0.20); `MuzzleFlashType( 47 ) == 50`; no armoury item gives `weapon_serbu`; path macros < 64 chars |
| `TestSerbuShotgunSim` (`client/tf_weapon_anim_selftest.cpp`, the `TestXM1014NamedSim` pattern) | `UsesShotgunAnims()`; every `FallbackShotgunAnimLength` / `FallbackAnimLength` role equals the section-3 table; reload from 0 with 32 reserve: `start_reload_empty`, 3 x `insert`, `end_reload_empty`, clip 3, reserve 29; from 1: `start_reload`, 2 inserts, `end_reload`, clip 3 (never 4: no chamber); from 3: refused; reserve 1 from 0: one insert, `end_reload_empty`; a pull during `start_reload_empty` is remembered, the start finishes, the end plays with no shell, and the pull is not a shot; a pull during an insert: the insert finishes and counts, then the latched end; the installed model's lengths within 1 ms (SKIP when not installed) |
| `TestSerbuContext` (`client/tf_trigger_selftest.cpp`) | default sustained values (one drop per pull, not per pellet); T refused; one pull per 0.875 s; held trigger fires once; the third pull plays `shoot_empty`, the fourth one dry click (0.2 s); first deploy waits `draw_initial`, then `draw`, empty `draw_empty`; the shell queued at 0.552 s for `shoot`, none for `shoot_empty` |
| `TestSerbuProfile` (`client/tf_accuracy_selftest.cpp`) | Fixed kind, the M3 tiers and range crosshair numbers; `SustainedFor( 47 )` = defaults |
| `TestInstalledViewModelProfiles` (`client/tf_viewmodel_style_selftest.cpp`) | pinned list gains **`{ "serbu-shotty", 74.0f, 1.0f }`**; **and** (8.2) a row with `shotgunAnims` checks the near plane over all 14 sequences of `ResolveShotgun` (today only sequence 0 is checked for a non-named model): no skinned vertex of any frame nearer than 1.5 u; SKIP when not installed |
| `TestMuzzleFlash` | row `{ WEAPON_SERBU, 21, 1 }` |
| `TestLoadoutCosts` | `{ "serbu", 5 }` joins the human's table |
| `tf_test_loadout` stage **`serbu`** (`server/tf_loadout_test.cpp`, SP and MP rules) | Primary `ak47`, Secondary `serbu` -> spawn holds `weapon_serbu` 3 and 12-gauge 64; Primary `m3`, Secondary `serbu` -> one 12-gauge pool of 64; `serbu` in Primary -> `wrong-slot`; points: `m3` (4) + `serbu` (5) = 9 accepted, `ak47` (5) + `serbu` (5) + M61 x 1 (2) = 12 refused by the budget |
| `tf_test_weaponanim` setups (server, D-table) | used by the evidence (8.4) |
| automatic | `TestShotgunModelsComplete` (not skipped once installed), `TestBulletForWeaponCoversGuns`, `TestLoadoutCatalogueCoversRegistry`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, `TestBackWeapon` (Pistol: no row needed), `TestVipBanAgreement`, `TestWeaponNames` (12 chars) |

### 8.2 Existing tests that must change (lines at `tf-base-277` plus P15ca.8; re-listed by the developer; **needs the human's confirmation**; any failure that is not one of these: stop and report)

| File:line | Change | Kind |
|---|---|---|
| `client/tf_weapons_selftest.cpp` `TestChamberRule` (~`:3307-3315`) | `CSerbuWeaponContext` joins `all[]`; the exception test adds `c->m_iId == WEAPON_SERBU`; `noChamber == 12` -> **13**; the message names the Serbu; the macro check adds `!SERBU_CHAMBER` | **meaning**: the human's decision (2026-12-18) |
| `client/tf_weapon_anim_selftest.cpp` shotgun-set registry check (~`:1085-1087`) | `rows == 2` -> **3**, the Serbu row must have `shotgunAnims`; message "exactly the M3, the XM1014 and the Serbu rows run on the shotgun set" | **meaning**: the human's decision (14-sequence set) |
| `client/tf_viewmodel_style_selftest.cpp` `TestInstalledViewModelProfiles` (~`:323-330`) | the sequence list: `else if( e.shotgunAnims )` takes the 14 sequences of `tf_weapon_anim::ResolveShotgun( m.hdr )` (today: sequence 0 only for every non-named model); the M3 and XM1014 carry no block (GoldSrc way), so their check runs on more frames with the same rule | **stronger** (CLAUDE.md "any frame of its set") |
| `client/tf_trigger_selftest.cpp:238`, `:2564` | `tf_weapon_registry::Count() == 34` -> `35` | count |
| `client/tf_loadout_selftest.cpp:80`, `:81`, `:302` | catalogue 30 -> 31; Secondary 7 -> 8; filter All 31, Secondary 8 | count |
| `client/tf_weapons_selftest.cpp` one-context-per-weapon lists (`TestGunBase`, `TestGunProperties`, `TestRateOfFireTable`, `TestSelectOnEmptyFlag`, `TestBackModelSingleSource`, the gun lists ~3215 / 3286 / 3344 / 3445 / 3622 / 4534) | `CSerbuWeaponContext` joins each | list |
| `client/tf_weapons_selftest.cpp` `TestMuzzleFlash` scale checks (~`:4439-4445`) | if a check assumes `kWeaponScales` is empty, it now expects the one Serbu row | list |
| `client/tf_player_anim_selftest.cpp` (~`:327`, `:964-996`) | hold row `{ "SUPER SHORTY", "shotgun", ... }`; context joins `TestHoldExtRegistry` | list |
| `client/tf_npc_selftest.cpp` (~`:951`) | `{ "serbu-shotty", "shotgun" }` | list |
| `client/tf_vip_selftest.cpp` (~`:310`) | `"weapon_serbu"` joins the allowed list | list |
| `client/tf_bot_selftest.cpp` (~`:1224`) | `weapon_serbu` joins the never-for-bots list | list |
| `client/hud_panels_selftest.cpp`, `client/crosshair_selftest.cpp` | only if a per-weapon list there enumerates the shotguns (the XM1014 appears in both): the Serbu joins with the M3's crosshair values | list |

### 8.3 Model and sound checks (before the code)

Done in this design (section 3, 4.3): 14 sequences exactly, the events (`serbu_pump` at shoot frame 16, `serbu_insertshell` at insert frame 0), attachments 0 / 1, `target_view`, the `$keyvalues` block, bone weights, p_ idle / idle_empty, the six source hashes (the M3 block pins). The developer re-reads `check_mdl.log` if the human rebuilds the model.

### 8.4 Evidence (worktree with its own `dist`, never `D:\big-projects\hl\dist\x64`; `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, test build `TF_EXPECT_KIND=test`, logs and small JPG screenshots in `evidence/`)

1. **Import:** the Serbu block installs 6 files, `skin serbu-shotty: v_serbu-shotty.mdl copied (sha256 90d8f53c...)`, `p_serbu-shotty.mdl copied (ef9fd4ab...)`; total `392`; the M3 files unchanged.
2. **Self-tests** green (the Serbu rows not skipped; `TestInstalledViewModelProfiles` and `TestShotgunModelsComplete` pass for `serbu-shotty` in a map).
3. **SP** `de_dust2_cz`, scratch profile Primary `ak47`, Secondary `serbu`: key 2 draws it with `draw_initial` (pump heard), no `S_LoadSound` warning; screenshots: idle (CS:S fov 74 look, nothing clipped), tilted draw, `start_reload_empty`, an `insert`, `end_reload_empty`, a shot (flash at the muzzle: R1; the shell at the pump, offsets tuned), third person standing and crouched (`shotgun` hold), and the AK on the back while the Serbu is in hand (the Serbu never on the back). `tf_test_weaponanim` setups `serbu-empty` / `serbu-1` / `serbu-full` / `serbu-noreserve`: the `TFWANIMTEST` lines show the stage sequence and `fromEmpty` latched; a pull during `start_reload_empty` (remembered, no shot), during an insert (finishes, counts). 3 pulls = 3 `TFSHOT` lines >= 0.875 s apart with 6 pellets each, the 4th a dry click; reload from 1 ends at 3 (never 4). Damage: the hit log on an NPC at 10 m shows the M3's pellet damage (15 each). Reserve: spawn 12-gauge 64; with Primary `m3` one pool of 64. Drop (G) -> the AK is selected; pick it up; the dropped Serbu lies on its ground row; touching it while the USP is held is refused.
4. **MP** `+maxplayers 4`, a second client and bots (`tf_mode classic`): the same on the host; the client sees the hold, hears the M3 shot under the Serbu name, sees the dropped p_ model; the AK (not the Serbu) on the host's back; `TFBOT loadout` lines never name `weapon_serbu`; no bot picks a dropped Serbu up.
5. **Map entity (SP and MP):** `give weapon_serbu` and a `game_player_equip` with key `weapon_serbu` give it.
6. **fy_ / as_:** melee-only spawn on `fy_dust_c11` (`tf_dev_melee_only 0` for the full loadout); `as_oilrig` non-VIP keeps it.
7. **Points:** the menu shows "Serbu Super-Shorty" with 5 points in the Secondary list; the `serbu` stage passes in SP and MP.
8. **Ground fit:** standing view and close side view, side by side with the M3's, for the human's approval.
9. **Real-build smoke run** SP and MP in the worktree: spawn with it, fire, reload, drop / pick up; no `Host_Error`.
10. **Production build for the human** (once, after this task merges; the coordinator; P15ca.8 8.4 step 10 and `../p15ca-execution.md`): main checkout on `main`, real build `scripts\build-game.bat x64` into `D:\big-projects\hl\dist\x64` only when the human's game is not running, the two weapons' assets put there per P15ca.8 Q4, a quiet smoke start, report.

## 9. Done when

The Serbu Super-Shorty is chosen from the loadout (5 points), given at spawn next to any primary, given by `give` / `game_player_equip`, dropped / picked / lies on the floor and never on the back, and fires the M3's pellets from a 3-shell tube with no chamber, reloaded shell by shell on the 14-sequence set from the shared 12-gauge pool, in SP and MP; every self-test passes; test and real builds succeed; evidence in `evidence/`; FGD (CRLF), data file, sprite txt, event script, import lines, CLAUDE.md and the three wiring blocks in the hl PR; nothing third-party committed; every CLAUDE.md new-weapon rule met (shotgun set, chamber exception recorded, sustained defaults, catalogue row with cost, `BulletForWeapon` row, FGD decision, ground row and no back row, `call :skin serbu-shotty`, no `w_`, real-unit speed, SP/MP parity, P15bu.1 block pinned and checked over its 14 sequences, not on the as_ ban list).

## 10. Questions for the human (defaults applied; only Q-T blocks)

| # | Question | Default |
|---|---|---|
| **Q-T** | Approve the existing-test changes of 8.2 (the three "meaning" rows follow your decisions; the rest are counts and lists)? | **blocks** until yes |
| Q1 | Class name `weapon_serbu` (token `serbu`, HUD "SUPER SHORTY", menu "Serbu Super-Shorty")? | yes |
| Q2 | Handling beyond damage and ammo: the M3's cone (0.0675), kick and 0.875 s cycle, or something shorter-barrelled (a wider cone, a faster pump)? | the M3's |
| Q3 | FGD: no armoury item (CS has none), a header comment and a `game_player_equip` key `weapon_serbu`. Or do you want a Tactical Force armoury item (for example 102; the unmapped-item probe 102 of the self-test would move)? | no armoury item |
| Q4 | HUD icon: the CS M3 cell (CS has no Serbu icon)? | the M3 cell |

Recorded, not blocking: **R1** attachment 0 is the `silencer_mount` bone at (0, 0, 0): if the first-person flash is not at the muzzle, the developer reports it with a screenshot (the model is not edited). **R2** the model's `shoot` (1.21 s) is longer than the 0.875 s cycle: a quick second pull restarts it after the pump has played; firing never waits for the animation. **R3** the class is `WeaponClass::Pistol` (P15bn.1 rule); the two shotgun traits it would lose (flash size, occlusion flash) are restored per weapon; logs that print the class name say "pistol". **R4** the baked sound names `serbu_pump.wav` / `serbu_insertshell.wav` do not carry the full code (the model is not edited).
