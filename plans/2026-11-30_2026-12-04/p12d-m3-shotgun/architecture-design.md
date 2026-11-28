# P12d — M3 pump shotgun with 12-gauge ammo: architecture design

- **Task:** P12d (`plans/2026-11-30_2026-12-04/p12d-m3-shotgun/`). `description.txt` is the product-owner's and is not
  edited here.
- **Feature ID:** F12.4 (OQ-M1 to OQ-M15 in `../goal.md`).
- **Depends on:** P12c (DefaultMagazines, `tf-base-26`); as merged: P10a/P10b (accuracy model, crosshair), P11c/P11d/P11f/
  P11h (weapon pattern, ammo table, slots, chamber and shell flags), P11j (`give`), P11n (`fy_dust_c11`), P11p (speed
  penalty), P11o (latest primary weapon, `tf_delayed_shells`, `ItemPostFrameBegin`, import precedent).
- **Blocks:** P12e (armoury item 11).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session.
- **Status:** **BLOCKED — awaiting human confirmation** of the guard-test risk **R1** (§11) only. Everything else is ready
  and the developer may implement and build it; the developer must not edit any existing self-test assertion until the
  human confirms R1 through the product-owner. The description says "Existing tests that change: none expected", but adding
  a weapon ID with a profile, ammo ID 19 and a registry row makes five existing "no other ID" guard assertions fail by
  design (the same guards P11i and P11o widened with the human's approval).
- **Author:** architect agent, 2026-11-29. No production code written. Sources: `game/primext` at `tf-base-23` (P12c's
  changes as designed); the download `C:\Users\Techbank Software\Downloads\benelli_super_90` and the CS install
  `C:\Games\Counter-Strike Half-Life Edition`, both read only (listing, SHA-256, a header reader run from the session
  scratch folder; nothing copied, nothing executed from them); [RGD] ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  `regamedll/dlls/wpn_shared/wpn_m3.cpp`, `weapons.h`, `weapontype.h`, `weapons.cpp`; [CSC] cs16-client `4120cba6`
  `cl_dll/events/event_m3.cpp` (the pins of `../architecture.md`).

## 1. Goal

Add `weapon_m3`: a pump shotgun in the Primary slot with CS 1.6 M3 handling, 6 pellets per shot with a Tactical Force
damage curve (15 HP to 15 m, linear to 1 HP at 50 m, 1 HP to 3000 units, nothing beyond), a shell-by-shell reload with the
Tactical Force interrupt rule, a new `12gauge` ammo type, the P10a shotgun accuracy profile, the P11p speed penalty and a
delayed shell at the pump. Game code in the fork plus import rows in `hl`; the engine is not touched.

## 2. Asset findings (inspected read-only on 2026-11-29)

### 2.1 The download (`benelli_super_90`, no licence; credits in `readme.txt`; personal use, dev install only)

| File | Size | SHA-256 | Use |
|---|---|---|---|
| `v_m3.mdl` | 1 245 584 | `e52ad80809d6768e18d1649cfeba920e542d41b669b12c3bf48c2083cdbaf42c` | view model |
| `p_m3.mdl` | 859 552 | `610c4e58215388913d1b739a2f1c7c3283b73dd2a87e9904a950cd912b0f7eff` | player model |
| `w_m3.mdl` | 858 480 | `70d3252e30bfa1023a3cdb6f91f1fc268df13ee8d8ce94d21890cd193af6e5a9` | world model |
| `sounds\m3-1.wav` | 116 642 | `33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f` | main fire sound (PCM mono 22 050 Hz 16-bit) |
| `sounds\m3_pump.wav` | 30 388 | `f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43` | baked pump sound (PCM mono 22 050 Hz 16-bit) |
| `textures\*.bmp` (8), `readme.txt` | — | — | not used (the models embed their textures) |

### 2.2 Models (studio v10)

| | `v_m3.mdl` | `p_m3.mdl` | `w_m3.mdl` |
|---|---|---|---|
| Internal name | `v_m3_joseph.mdl` | `p_m3.mdl` | `w_m3.mdl` |
| Bones / sequences / body parts | 50 / 7 / 2 | 13 / 1 (`idle`) / 1 | 1 / 1 (`idle`) / 2 |
| Textures | 5, embedded | 3, embedded | 3, embedded |
| Sequence groups | 1 (no `01.mdl`) | 1 | 1 |
| Attachments | **one**: 0 on bone `front`, local (0, −1.2, −8): the muzzle | **none** | none |

`v_` sequences (the CS M3 order, = [RGD] `weapons.h:1336-1345` `m3_e` without `M3_HOLSTER`):

| # | Name | Frames @ fps | Length | Events |
|---|---|---|---|---|
| 0 | idle | 17 @ 0 | static | — |
| 1 | shoot1 | 39 @ 36 | 1.08 s | f0 5001 "15" (muzzle flash) |
| 2 | shoot2 | 39 @ 36 | 1.08 s | f0 5001 "15" |
| 3 | insert | 30 @ 65 | 0.46 s | f0 5004 `weapons/m3_insertshell.wav` |
| 4 | after_reload | 36 @ 36 | 1.00 s | f12 5004 `weapons/m3_pump.wav` |
| 5 | start_reload | 17 @ 34 | 0.50 s | — |
| 6 | draw | 36 @ 36 | 1.00 s | f13 5004 `weapons/m3_pump.wav` |

- The fire sound is not in the model (the client event plays it, as [CSC] `event_m3.cpp:55`), so it is renamed to the
  convention. The two baked sounds keep the model's paths (OQ-M2, AWP precedent): `sound/weapons/m3_pump.wav` (from the
  download) and `sound/weapons/m3_insertshell.wav` (missing from the download, from the CS install, OQ-M1).
- No shell attachment on any model and none on `p_m3` (OQ-M3): the shell uses the fixed offset of `tf_delayed_shells`
  (§4.8). Without a `p_` attachment there is no muzzle point for other players' tracers; the M3 draws no tracer anyway
  (§4.8, R3).
- Renaming the models is safe (textures embedded, no `T.mdl`, no `01.mdl`, the internal name is not used for loading).
  Longest new path `models/ammo/12gauge/w_12gaugeT.mdl` = 34 characters (< `MAX_QPATH` 64).

### 2.3 CS install assets (dev only, hash-pinned)

| Use | CS source | SHA-256 |
|---|---|---|
| shell insert (baked path) | `cstrike\sound\weapons\m3_insertshell.wav` (PCM mono 22 050 Hz 8-bit) | `590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d` |
| dry fire | `cstrike\sound\weapons\dryfire_rifle.wav` ([RGD] `weapons.cpp:1638-1655`: every non-pistol) | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
| HUD select | `cstrike\sprites\640hud1.spr` (CS `weapon_m3.txt`: `0 135 170 45`) | `1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed` |
| HUD select (active) | `cstrike\sprites\640hud4.spr` | `17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d` |
| 12-gauge icon | `cstrike\sprites\640hud7.spr` (CS `weapon_m3.txt` ammo: `0 72 24 24`) | `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` |
| shotgun shell | `valve\models\shotgunshell.mdl` of the CS install (1 embedded texture) | `24a299315ccff74b2ea9c83ce6db74ad9089c26c5464a83277a7728c72f79bbe` |
| ammo pick-up model | `valve\models\w_shotbox.mdl` of the CS install (no texture: uses its T file) | `06ffc29848ee4532dda6a33ae348087a6e55ac5ae4379ecfb6115ffbd707edd6` |
| its texture model | `valve\models\w_shotboxt.mdl` | `4b0fd668234ffc79e9a5681008bf841f050c2fb816145fdcfa2f8eed4306d996` |

`640hud1/4/7.spr` are the same files the USP/AWP rows already import, to different destinations. CS's `ammo_buckshot` uses
`w_shotbox.mdl`; `D:\Games\valve` no longer has it (P11l), so it comes from the CS install's `valve` folder (`%CSV%`).

## 3. Reference values ([RGD] unless stated; the developer cites `file:line` in code and re-checks each value)

| Quantity | CS | TF |
|---|---|---|
| Weapon ID | `WEAPON_M3` 21 (`weapontype.h:54`) | **21** |
| Pellets per shot | 9 (`wpn_m3.cpp:132`) | **6** (human) |
| Cone | `M3_CONE_VECTOR` 0.0675 (`wpn_m3.cpp:3`) | the P10a M3 profile: stand 0.0675 (OQ-M7) |
| Distance | 3000 (`wpn_m3.cpp:132`) | **3000**, nothing beyond (OQ-M7) |
| Damage | `M3_DAMAGE` 20 per pellet, CS range rule (`weapons.h:1334`) | **15 to 590 u, linear to 1 at 1969 u, 1 to 3000 u** (OQ-M4/M5) |
| Cycle | 0.875 s (`wpn_m3.cpp:162`) | the same |
| Magazine / default give | 8 / 8 (`weapontype.h:176`, `:206`) | the same; no chambered round (OQ-M11) |
| Weight | 20 (`weapontype.h:237`) | the same |
| Recoil | punch x −= rand(4..6) on the ground, rand(8..11) in the air, seed + 1 (`wpn_m3.cpp:178-181`) | the same, through the shared seeded random |
| Reload | start 0.55 s, each shell 0.45 s, pump anim (`wpn_m3.cpp:189`, `weapons.cpp:1576-1631`) | start **0.55**, insert **0.45**, after_reload **1.0** (its animation length); TF interrupt rule (§4.3) |
| Deploy | next attack 0.75 s, idle 1.5 s (`weapons.cpp:1509-1510`) | the same (weapon timers) |
| Shell | `shotgunshell.mdl`, `m_flEjectBrass` = shot + 0.45 s (`wpn_m3.cpp:32`, `:184`) | the same delay, through `tf_delayed_shells` (OQ-M3) |
| Move speed | `M3_MAX_SPEED` 230 (`weapons.h:1333`) | penalty **20** on P11p's base 250 → 230 |
| Ammo `buckshot` | max 32, box 8 (`weapontype.h:251`, `:315`) | `12gauge`: max **40**, box **8** (OQ-M12) |
| Slot / position | iSlot 0, iPosition 5 | iSlot **0** (key 1), iPosition **2** (0 dev primary, 1 AWP) |
| Player animation | `shotgun` | `shotgun` (HL `player.mdl` has the set) |
| Fire sound | `weapons/m3-1.wav`, PLAY_EVENT_SOUND ([CSC] `event_m3.cpp:55`) | `weapons/m3/m3.wav`, volume 1.0, `ATTN_NORM`, pitch 94 + rand(0..15) (the USP/AWP event values) |

Derived per-pellet body damage (round half up): 0-590 u → 15; 787 (20 m) → 13; 984 (25 m) → 11; 1280 (32.5 m) → 8;
1575 (40 m) → 5; 1772 (45 m) → 3; 1969 (50 m) → 1; 2362 (60 m) → 1; 3000 → 1; beyond → no hit (the trace ends at 3000).
One HP is lost every 98.5 units between 590 and 1969. Six body pellets: at most 90; head ×4 (60 per pellet), stomach ×1.25,
legs ×0.75 (P11c multipliers, OQ-M6).

## 4. Module design

### 4.1 Identifiers

| Item | Value |
|---|---|
| Weapon code / classname / ID | `m3` / `weapon_m3` / `WEAPON_M3 21` (not on the P11a filter list) |
| Ammo code / ID / pick-up / display / CS name | `12gauge` / **19** / `ammo_12gauge` / "12-gauge" / "buckshot" |
| Bullet type | `BULLET_PLAYER_12GAUGE`, appended after `BULLET_PLAYER_338MAG` in `item_info.h` |
| Events | `events/m3.sc` |

### 4.2 Weapon context — `game_shared/weapons/m3.{h,cpp}` (new)

```cpp
#define WEAPON_M3			21	// [RGD] weapontype.h:54
#define M3_CODE				"m3"
#define M3_CLASSNAME			weapon_m3
#define M3_MAX_CLIP			8	// [RGD] weapontype.h:206
#define M3_DEFAULT_GIVE			8	// [RGD] weapontype.h:176 (P12c adds 8 x 5 = 40 reserve)
#define M3_AMMO				"12gauge"
#define M3_WEIGHT			20	// [RGD] weapontype.h:237
#define M3_PELLETS			6	// human 2026-11-29 (CS fires 9)
#define M3_CYCLE_TIME			0.875f	// [RGD] wpn_m3.cpp:162
#define M3_DISTANCE			3000.0f	// [RGD] wpn_m3.cpp:132; OQ-M7: nothing beyond
#define M3_PELLET_DAMAGE		15	// OQ-M5
#define M3_MIN_PELLET_DAMAGE		1	// OQ-M5
#define M3_FULL_DAMAGE_DISTANCE		590.0f	// 15 m x 39.37 (OQ-M4)
#define M3_MIN_DAMAGE_DISTANCE		1969.0f	// 50 m x 39.37 (OQ-M4)
#define M3_START_RELOAD_TIME		0.55f	// [RGD] wpn_m3.cpp:189 fStartDelay
#define M3_INSERT_TIME			0.45f	// [RGD] wpn_m3.cpp:189 fDelay
#define M3_AFTER_RELOAD_TIME		1.0f	// the after_reload animation, 36 frames at 36 fps
#define M3_IDLE_AFTER_RELOAD		1.5f	// [RGD] wpn_m3.cpp:225
#define M3_DEPLOY_DELAY			0.75f	// [RGD] weapons.cpp:1509
#define M3_DRY_DELAY			0.2f	// TF: one dry click per press, as the USP/Colt/AWP
#define M3_SHELL_DELAY			0.45f	// [RGD] wpn_m3.cpp:184 m_flEjectBrass
#define M3_PUNCH_MIN			4	// [RGD] wpn_m3.cpp:179, on the ground
#define M3_PUNCH_MAX			6
#define M3_PUNCH_AIR_MIN		8	// [RGD] wpn_m3.cpp:181, in the air
#define M3_PUNCH_AIR_MAX		11
#define M3_SPEED_PENALTY		20.0f	// 250 - [RGD] weapons.h:1333 M3_MAX_SPEED 230
#define M3_CHAMBER			false	// OQ-M11
#define M3_EJECTS_SHELLS		true	// P11h flag; delayed shell (§4.8)

enum m3_e { M3_IDLE = 0, M3_SHOOT1, M3_SHOOT2, M3_INSERT, M3_AFTER_RELOAD, M3_START_RELOAD, M3_DRAW };	// = the v_ model

class CM3WeaponContext : public CBaseWeaponContext
{
public:
	CM3WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// base( layer, M3_CHAMBER, M3_EJECTS_SHELLS ); m_iDefaultAmmo = 8; m_iId = 21; precache events/m3.sc
	int  iItemSlot() override { return 1; }		// server item-list index = HUD slot + 1 (as the AWP)
	int  GetItemInfo( ItemInfo *p ) const override;	// pszAmmo1 "12gauge", iMaxAmmo1 from tf_ammo (40), clip 8, iSlot 0, iPosition 2, iFlags 0, weight 20
	bool Deploy() override;				// reset the reload (§4.3); DefaultDeploy( v, p, M3_DRAW, "shotgun" ); next primary/secondary +0.75, idle +1.5
	void Holster() override;			// m_fInSpecialReload = 0, m_fReloadInterrupt = 0 (shells already inserted stay), then the base Holster
	void PrimaryAttack() override;			// §4.2.1
	void Reload() override;				// §4.3: starts a reload only from Idle
	void WeaponIdle() override;			// ResetEmptySound(); nothing while reloading; idle anim when the timer passed and clip != 0 (next +20 s)
	void ItemPostFrameBegin() override;		// §4.3: drives the reload every frame (before the base fire/reload checks)
	bool IsSemiAuto() const override { return true; }	// the base honours m_fTriggerLatched (iuser2 networked); see §4.2.1
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( "m3", "dryfire" )
	float GetSpeedPenalty() const override { return M3_SPEED_PENALTY; }	// P11p hook -> 230

	int m_fReloadInterrupt;				// 1 = Fire was pressed or held during the current insert (weapon_data_t.iuser3, M3 only)
	uint16_t m_usFireM3;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CM3WeaponContext> { static constexpr int32_t value = WEAPON_M3; };
```

#### 4.2.1 `PrimaryAttack`

1. If `m_fInSpecialReload != 0` return (defensive: the reload holds `m_flNextPrimaryAttack`, so this is not reached).
2. Empty clip: if `m_fFireOnEmpty` play the empty sound and set next primary +0.2; latch the trigger
   (`tf_semiauto::NextTriggerLatch( latch, true, true )`); return. The base auto-reload (no buttons, clip 0) starts the
   reload after release, exactly as for the other TF weapons (criterion 9).
3. `spread = ConsumeShotSpread( FireMode::Primary )`; `m_iClip--`.
4. `seed = m_pLayer->GetRandomSeed() & 0x7FFF`; `anim = M3_SHOOT1 + GetRandomInt( seed, 0, 1 )`; `SendWeaponAnim( anim )`.
5. Server only: `SetAnimation( PLAYER_ATTACK1 )`, `EF_MUZZLEFLASH`, `m_iWeaponVolume = LOUD_GUN_VOLUME`,
   `m_iWeaponFlash = BRIGHT_GUN_FLASH` ([RGD] `wpn_m3.cpp:111-116`); log `TFSHOT fire m3 clip=%d`.
6. `dir = FireBullets( M3_PELLETS, GetGunPosition(), GetCameraOrientation(), M3_DISTANCE, spread, BULLET_PLAYER_12GAUGE,
   seed )`; `NoteShotResult( dir )`.
7. Next primary = `GetNextPrimaryAttackDelay( 0.875 )`, next secondary the same; idle +2.5 if clip > 0, else +0.875.
8. Fire event (`PlaybackFireEvent`, `NotHost`): `iparam1 = anim`, `fparam1/2 = dir.x/y`, `bparam1 = 0` (P11h writes the
   shell flag into `bparam2`).
9. Punch: `onGround = GetPlayerFlags() & FL_ONGROUND`; `kick = GetRandomInt( seed + 1, onGround ? 4 : 8, onGround ? 6 : 11 )`;
   `AddPlayerPunchangle( -kick, 0, 0 )`.

A normal shot does **not** latch the trigger, so holding Fire repeats every 0.875 s as in CS (R4). The latch is set only
by a dry click and by the reload rule below; that is why `IsSemiAuto()` is true (the base checks the latch only for
semi-auto weapons, and the prediction networks `iuser2` only for them).

### 4.3 Reload state machine — `game_shared/weapons/tf_shotgun_reload.h` (new, pure, header-only, both DLLs)

The phase is stored in the existing `m_fInSpecialReload` (2 networked bits in `weapon_data_t`, 0..3, already copied both
ways by `weapon_predicting_context.cpp:170/201` and `server/client.cpp:1693`). The interrupt flag is
`CM3WeaponContext::m_fReloadInterrupt` in `weapon_data_t.iuser3` (free for this weapon slot; the AWP uses its own slot's
`iuser3`). The phase deadline is the existing, networked, decremented `m_flTimeWeaponIdle`; `m_flNextPrimaryAttack` is set to
the same deadline so the base never fires during a phase. The player's next-attack time is **never** set during a reload
(it would stop `ItemPostFrame` and with it the interrupt detection).

```cpp
namespace tf_shotgun_reload
{
enum Phase { kIdle = 0, kStart = 1, kInsert = 2, kAfter = 3 };	// = m_fInSpecialReload
enum class Anim { None, Start, Insert, After };
struct Timing { float start, insert, after, idleAfter; };	// M3: { 0.55, 0.45, 1.0, 1.5 }
struct In  { int phase; bool interrupt; bool fireHeld; bool phaseDone; int clip; int maxClip; int reserve; };
struct Out { int phase; bool interrupt; bool addShell; Anim anim; float delay; bool setsAttackTime; bool holdLatch; };

bool CanStart( int clip, int maxClip, int reserve );	// maxClip >= 1 && 0 <= clip < maxClip && reserve > 0 (OQ-M14)
Out  Begin( const Timing &t );				// -> { kStart, false, false, Anim::Start, t.start, true, false }
Out  Step( const In &in, const Timing &t );		// the table below; never adds a shell beyond maxClip or below reserve 0
const char *PhaseName( int phase );			// "idle", "start", "insert", "after"; "?" otherwise
}
```

`Step` (evaluated once per frame in `ItemPostFrameBegin`, before the base checks; `phaseDone = CanAttack( m_flTimeWeaponIdle )`):

| Phase | Condition (in order) | Next | interrupt | addShell | anim / delay | holdLatch |
|---|---|---|---|---|---|---|
| Idle | always | Idle | false | no | None | false |
| Start | `fireHeld` | **After** | false | **no** (OQ-M8) | After / 1.0 | true |
| Start | `!phaseDone` | Start | false | no | None | false |
| Start | `phaseDone` and `CanStart` | Insert | false | no | Insert / 0.45 | false |
| Start | `phaseDone`, not `CanStart` (full, or the reserve vanished) | After | false | no | After / 1.0 | false |
| Insert | `!phaseDone` | Insert | `interrupt \|\| fireHeld` (OQ-M10) | no | None (the insert keeps playing) | false |
| Insert | `phaseDone` | if `interrupt \|\| fireHeld \|\| clip + 1 >= maxClip \|\| reserve - 1 <= 0` → **After**, else Insert | false | **yes** if `clip < maxClip && reserve > 0` | After / 1.0, or Insert / 0.45 | `fireHeld` |
| After | `!phaseDone` | After | false | no | None | `fireHeld` (clicks ignored, OQ-M9) |
| After | `phaseDone` | Idle | false | no | None / idle 1.5 (`setsAttackTime` false) | `fireHeld` (held through: no shot, OQ-M10) |
| any other value | — | Idle | false | no | None | false |

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Start: Reload() and CanStart (clip < 8, reserve > 0, cycle over)
    Start --> After: Fire pressed or held (no shell)
    Start --> Insert: 0.55 s elapsed
    Insert --> Insert: 0.45 s elapsed, +1 shell, clip < 8, reserve > 0, no interrupt
    Insert --> After: 0.45 s elapsed, +1 shell, and (interrupt or clip = 8 or reserve = 0)
    After --> Idle: 1.0 s elapsed (a fresh Fire press is needed)
```

Applying an `Out` (in `CM3WeaponContext::ItemPostFrameBegin`):

- `addShell`: `m_iClip++` and `SetPlayerAmmo( type, reserve - 1 )`.
- `anim != None`: `SendWeaponAnim( M3_START_RELOAD / M3_INSERT / M3_AFTER_RELOAD )`;
  `m_flTimeWeaponIdle = now + delay`; if `setsAttackTime`: `m_flNextPrimaryAttack = m_flNextSecondaryAttack = now + delay`.
- After → Idle: `m_flTimeWeaponIdle = now + idleAfter`; the attack time has already passed, so a press fires at once.
- `holdLatch`: `m_fTriggerLatched = 1`. The base clears the latch on any frame Fire is not held, so a press after
  after_reload fires, holding through it does not (criterion 8).
- On every phase change log `TFRELOAD m3 <from>-><to> clip=%d reserve=%d interrupt=%d side=<server|client>` (server
  `at_aiconsole`; client `Con_DPrintf` only when `ShouldRunFuncs()`).

`Reload()` (called by the base on the reload key and by its empty-clip auto-reload): only if `m_fInSpecialReload == kIdle`,
`CanStart( m_iClip, 8, reserve )` and `CanAttack( m_flNextPrimaryAttack )` (no reload during the pump cycle, [RGD]
`weapons.cpp:1582`): apply `Begin`, `m_fReloadInterrupt = 0`, `ResetAccuracy( "reload" )`, server `SetAnimation(
PLAYER_RELOAD )`. Full magazine or no reserve: nothing happens (criterion 5).

Stopping a reload (edge cases): `Holster` (weapon switch, drop, death, `give` swap) resets the phase and the flag; inserted
shells are already in the clip. `TF_DropItem`'s existing `m_fInReload` cancel does not apply (the M3 never sets
`m_fInReload`); the holster on drop covers it.

### 4.4 Damage curve — `game_shared/weapons/tf_ballistics.{h,cpp}` (changed)

```cpp
enum class Falloff { CsPower = 0, Linear = 1 };
struct BulletDef
{
	int bulletType; int baseDamage; float rangeModifier; float maxDistance; const char *csName;	// unchanged
	Falloff falloff = Falloff::CsPower;	// P12d: trailing, so the three existing rows are unchanged
	float fullDamageDistance = 0.0f;	// Linear: baseDamage up to here
	float minDamageDistance = 0.0f;		// Linear: minDamage from here to maxDistance
	int minDamage = 0;
};
```

- Row: `{ BULLET_PLAYER_12GAUGE, 15, 1.0f, 3000.0f, "M3 12-gauge pellet", Falloff::Linear, 590.0f, 1969.0f, 1 }`
  (literals with the OQ-M4/M5 comment; the self-test cross-checks them with the `M3_*` constants).
- `DamageAtDistance`: `CsPower` rows keep today's code exactly. `Linear`: distance < 0 → 0 is treated as 0; distance >
  `maxDistance` → **0**; ≤ `fullDamageDistance` → `baseDamage`; ≥ `minDamageDistance` → `minDamage`; otherwise
  `(int)floorf( base - ( base - min ) * ( d - full ) / ( minDist - full ) + 0.5f )`.
- No server change: `CServerWeaponLayerImpl::FireBullets` already calls `DamageAtDistance( def, tr.flFraction * distance )`
  per pellet, logs `TFSHOT hit <class> hitgroup=%d distance=%.0f damage=%d` per pellet, and `CBasePlayer::TraceAttack`
  applies the hit-group multiplier; multi-damage sums the pellets per target.

### 4.5 Pellet seeds — `game_shared/weapons/tf_pellets.h` (new, pure) and both weapon layers (changed)

Today both `FireBullets` implementations draw pellet `i` from seeds `seed+i .. seed+3+i`, so pellet `i + 2`'s x offset equals
pellet `i`'s y offset (a fixed, correlated pattern; it only matters with more than one pellet, i.e. only for the M3).

```cpp
namespace tf_pellets
{
// part 1..4 = x1, x2, y1, y2. Pellet 1 uses seed + 1 .. seed + 4, exactly today's values, so every one-bullet weapon is unchanged.
inline uint32_t Seed( uint32_t seed, int pellet, int part ) { return seed + 4u * (uint32_t)( pellet - 1 ) + (uint32_t)part; }
}
```

`server/server_weapon_layer_impl.cpp` and `client/client_weapon_layer_impl.cpp`: the four `GetFloat( seed + k + i, ... )`
calls use `tf_pellets::Seed( seed, i, 1..4 )`. Nothing else in either function changes.

### 4.6 Data rows

- `tf_ammo.cpp`: `{ 19, "12gauge", "12-gauge", 40, "ammo_12gauge", 8, TF_AMMO_MODEL( "12gauge" ), "items/9mmclip1.wav",
  TF_AMMO_SPRITE( "12gauge" ), "buckshot" }` with the comment `// 12-gauge (P12d): carry 40 = 8 x DefaultMagazines 5 (CS
  MAX_AMMO_BUCKSHOT 32 would cut the reserve, OQ-M12); box 8 = [RGD] AMMO_BUCKSHOT_BUY`.
- `tf_ballistics.cpp`: §4.4.
- `tf_accuracy.cpp`: restore P10a's shotgun numbers as `kM3` (they are still the self-test fixture `kFixtureM3.primary`):
  `kM3Cone 0.0675` ([RGD] `wpn_m3.cpp:3`), TF extension factors air ×2.0, move ×1.5, duck ×0.5 (P10a OQ-A1);
  `{ ProfileKind::Fixed, { 0.135f, 0.10125f, 0.03375f, 0.0675f }, <same as primary>, 0,0,0,0, 0,0,0,0,0, 0, "M3" }` and the
  registry row `{ WEAPON_M3, &kM3 }`. Secondary = primary (no second fire mode). Fixed kind = no sustained term, so the
  P10b dynamic crosshair does not widen under sustained fire (OQ-M15).
- `tf_weapon_registry.cpp`: `{ M3_CODE, "weapon_m3", WEAPON_M3 }` (so `give m3` and `give weapon_m3` work).
- `item_info.h`: `BULLET_PLAYER_12GAUGE, // M3 (P12d)` appended.
- `tf_magazines`: no row (the M3 uses the default 5 → 8 + 40, P12c).
- `tf_loadout`: unchanged (no M3 spawn loadout).

### 4.7 Server entities

- `server/weapons/weapon_m3.{h,cpp}` (new): `CM3 : CBasePlayerWeapon`, the `CAWP` pattern,
  `LINK_ENTITY_TO_CLASS( weapon_m3, CM3 )`. `Spawn`: classname, `Precache`, `SET_MODEL( TF_WEAPON_MODEL( "m3", "w" ))`,
  `FallInit`. `Precache`: the three models, `TF_AMMO_SHELL( "12gauge" )`, `TF_WEAPON_FIRE_SOUND( "m3" )`,
  `TF_WEAPON_SOUND( "m3", "dryfire" )`, the baked `weapons/m3_pump.wav` and `weapons/m3_insertshell.wav`. A missing file only
  logs (P11o criterion 14 behaviour).
- `server/entities/ammo_12gauge.{h,cpp}` (new): `CAmmo12Gauge`, a copy of `CAmmo338Mag` driven by the `12gauge` row.
- `server/weapons.cpp` `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_m3" )`, `UTIL_PrecacheOther( "ammo_12gauge" )`.
- `server/client.cpp` `GetWeaponData` (next to the AWP `iuser3` line 1706): `else if( ctx->m_iId == WEAPON_M3 ) data->iuser3 =
  ctx->As<CM3WeaponContext>()->m_fReloadInterrupt;`.

### 4.8 Client: prediction and the fire event

- `client/weapon_predicting_context.cpp`: `case WEAPON_M3:` in `GetWeaponContext`; in `Read/WriteWeaponSpecificData`, the
  `iuser3` pairing for `WEAPON_M3` (the comment at line 197 already asks to keep it in step with `server/client.cpp`).
- `client/events/m3_fire_event.{h,cpp}` (new; registered in `game_event_manager.{h,cpp}` as `RegisterM3Events()` for
  `TF_WEAPON_EVENT( "m3" )`):
  - local: `EV_WeaponAnimation( iparam1, 2 )` (the model's 5001 event draws the muzzle flash);
  - sound: `TF_WEAPON_FIRE_SOUND( "m3" )` on `CHAN_WEAPON`, `VOL_NORM`, `ATTN_NORM`, pitch `94 + rand( 0, 15 )`;
  - shell: if `ShouldEjectShell()`, `tf_delayed_shells::Queue( entindex, now, M3_SHELL_DELAY, TF_AMMO_SHELL( "12gauge" ),
    TE_BOUNCE_SHOTSHELL )`. `tf_delayed_shells::Process` spawns it 0.45 s later from the shooter's pose with its fixed
    offset (up −12, forward 20, true right 4), i.e. at the pump (OQ-M3). No change to `tf_delayed_shells`;
  - **no tracer** (CS fires its M3 pellets with no tracer; `p_m3` has no muzzle attachment for other players; R3). Impact
    decals and sounds come from the server (`DecalGunshot`, `TEXTURETYPE_PlaySound`) for all clients.

### 4.9 Committed content (`hl`)

- `content/tactical-force/sprites/weapon_m3.txt` (10 rows, the AWP file's layout): `weapon`/`weapon_s` →
  `weapons/m3/select_m3` and `weapons/m3/select-active_m3` at `0 135 170 45`; `ammo` → `ammo/12gauge/hud_12gauge 0 72 24 24`;
  `crosshair` `crosshairs 24 0 24 24`; `autoaim` `crosshairs 0 72 24 24`; the 320 rows reuse the 640 sheets.
- `content/tactical-force/events/m3.sc`: one comment line (as `awp.sc`).
- `.gitignore`: already covers every destination of §5.

## 5. Dev assets: `scripts\import-dev-assets.bat` (13 new rows, 54 → 67)

New env var `TF_M3_ADDON_DIR` (§6); `set M=%TF_M3_ADDON_DIR%`; the CS rows use the existing `%CS%` and `%CSV%`
(`%CSV%` is ignored by the P11k scanner, as for the AWP).

| # | Source | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|---|
| 55 | `%M%\v_m3.mdl` | `models\weapons\m3\v_m3.mdl` | `e52ad80809d6768e18d1649cfeba920e542d41b669b12c3bf48c2083cdbaf42c` |
| 56 | `%M%\p_m3.mdl` | `models\weapons\m3\p_m3.mdl` | `610c4e58215388913d1b739a2f1c7c3283b73dd2a87e9904a950cd912b0f7eff` |
| 57 | `%M%\w_m3.mdl` | `models\weapons\m3\w_m3.mdl` | `70d3252e30bfa1023a3cdb6f91f1fc268df13ee8d8ce94d21890cd193af6e5a9` |
| 58 | `%M%\sounds\m3-1.wav` | `sound\weapons\m3\m3.wav` (main fire) | `33160dcb316c2a80d07cea149127c540dcb9295bd8ae22085d54b94365b77f6f` |
| 59 | `%M%\sounds\m3_pump.wav` | `sound\weapons\m3_pump.wav` (baked path, kept) | `f4411831a4a94c6c251d0447fa452fcceb2f04f02d232855dafd121a025fff43` |
| 60 | `%CS%\sound\weapons\m3_insertshell.wav` | `sound\weapons\m3_insertshell.wav` (baked path, kept) | `590e719162eaa306bbfad5862ef7b31d38da098e9626ccc44266f5494f0e7c7d` |
| 61 | `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\m3\dryfire_m3.wav` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
| 62 | `%CS%\sprites\640hud1.spr` | `sprites\weapons\m3\select_m3.spr` | `1909f7c3b34484d4e8e59c780e527d5c1b2e051a13043f375a7dc6cad5a0e8ed` |
| 63 | `%CS%\sprites\640hud4.spr` | `sprites\weapons\m3\select-active_m3.spr` | `17a98c4d84b6146602a354e5dc2fd0acff2cead91dd8e01e5f3fb9d1b4a3459d` |
| 64 | `%CS%\sprites\640hud7.spr` | `sprites\ammo\12gauge\hud_12gauge.spr` | `41236e6356118f9edee860c11ecd5dcae7be17978f2e94fa95ffe3c927998916` |
| 65 | `%CSV%\shotgunshell.mdl` | `models\ammo\12gauge\shell_12gauge.mdl` | `24a299315ccff74b2ea9c83ce6db74ad9089c26c5464a83277a7728c72f79bbe` |
| 66 | `%CSV%\w_shotbox.mdl` | `models\ammo\12gauge\w_12gauge.mdl` | `06ffc29848ee4532dda6a33ae348087a6e55ac5ae4379ecfb6115ffbd707edd6` |
| 67 | `%CSV%\w_shotboxt.mdl` | `models\ammo\12gauge\w_12gaugeT.mdl` (renamed with its model) | `4b0fd668234ffc79e9a5681008bf841f050c2fb816145fdcfa2f8eed4306d996` |

**All-or-nothing for the M3 (edge case "a missing import source"):** a new subroutine `:check <file> <hash>` verifies
existence and hash without copying (printing `MISSING source:` / `HASH MISMATCH:` and setting `MISSING`/`MISMATCH`, plus
`M3OK=0`). The M3 block first calls `:check` for all 13 sources; `if not "!M3OK!"=="1" goto m3_skipped`; only then the 13
`:row` calls run. `:m3_skipped` prints `M3 skipped: a source is missing or differs; no M3 file installed` and continues
with the next block. Use `goto` (no parenthesised block) because the CS path has spaces. The other weapons keep their
per-file behaviour. Header comment, the env list, the exit-code text and the final `of 54` become 67.
`scripts\run.bat`: add the warning for `models\weapons\m3\v_m3.mdl` ("M3 dev assets not imported").

## 6. Database / API / environment

- **Database changes:** none.
- **API changes:** no HTTP API. Network: weapon ID 21 and ammo ID 19 on the existing mechanisms; one new event
  (`events/m3.sc`); `weapon_data_t.iuser3` for the M3 slot (already in `delta.lst`, 10 bits); `m_fInSpecialReload` (2 bits)
  already networked; no `delta.lst` change, no new user message.
- **Environment variables** (read only by `scripts\import-dev-assets.bat`; no secrets):

| Name | Purpose | Required | Default | Example | Validation |
|---|---|---|---|---|---|
| `TF_M3_ADDON_DIR` (new) | the M3 download folder (holds `v_m3.mdl`, `p_m3.mdl`, `w_m3.mdl`, `sounds\`) | optional | `%USERPROFILE%\Downloads\benelli_super_90` | `D:\assets\m3` | per-file SHA-256; any missing or different file → the whole M3 block is skipped, exit 7 or 6 |
| `CS_ROOT` (existing) | `cstrike\...` and `valve\models\` of the CS install | optional | unchanged | — | unchanged |

Game side: no cvar.

## 7. Contract summary

- §4.2 `CM3WeaponContext` and constants, §4.3 `tf_shotgun_reload`, §4.4 `Falloff` and the trailing `BulletDef` fields,
  §4.5 `tf_pellets::Seed`, the rows of §4.6, `CM3`, `CAmmo12Gauge`, `CM3FireEvent`.
- `EjectsShells() == true`, `CanChamberRound() == false`, `GetSpeedPenalty() == 20`, `DefaultMagazines() == 5`.
- Invariants: at most 8 loaded; a reload never adds a shell after an interrupt has been seen at the end of an insert;
  no shot is ever fired while `m_fInSpecialReload != 0`; after after_reload a shot needs a fresh press; a pellet beyond
  3000 units deals nothing; one-bullet weapons draw exactly the same random numbers as before.

## 8. Files to create / change

Fork (`tf/p12d-m3-shotgun` from **`tf-base-26`** (P12c), tagged **`tf-base-27`**):

| Path | Change |
|---|---|
| `game_shared/weapons/m3.{h,cpp}`, `tf_shotgun_reload.h`, `tf_pellets.h` | new |
| `game_shared/weapons/tf_ammo.cpp`, `tf_ballistics.{h,cpp}`, `tf_accuracy.cpp`, `tf_weapon_registry.cpp` | rows, falloff |
| `game_shared/item_info.h` | `BULLET_PLAYER_12GAUGE` |
| `server/weapons/weapon_m3.{h,cpp}`, `server/entities/ammo_12gauge.{h,cpp}` | new (globbed by `server/CMakeLists.txt`) |
| `server/weapons.cpp`, `server/client.cpp`, `server/server_weapon_layer_impl.cpp` | precache; `iuser3`; pellet seeds |
| `client/weapon_predicting_context.cpp`, `client/client_weapon_layer_impl.cpp` | `WEAPON_M3` case and `iuser3`; pellet seeds |
| `client/events/m3_fire_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}` | new event (events folder is globbed) |
| `client/tf_weapons_selftest.cpp`, `client/tf_accuracy_selftest.cpp` | new test functions only (§9.2); the R1 guard lines only after the human confirms |
| `TACTICAL_FORCE.md` | new section "M3 and the 12-gauge ammo (P12d)": stats, the damage curve, the reload rule, the pellet-seed change, deviations (6 pellets, linear damage, no tracer, after_reload 1.0 s, carry 40) |

`hl` (`features/p12d-m3-shotgun`): `scripts/import-dev-assets.bat`, `scripts/run.bat`,
`content/tactical-force/sprites/weapon_m3.txt`, `content/tactical-force/events/m3.sc`, `README.md` (the M3, `12gauge`,
`TF_M3_ADDON_DIR`, the import count 67), the gitlink bump to `tf-base-27`, this folder's `implementation-plan.md` and
`evidence/`.

## 9. Tests to define

### 9.1 Existing tests that must change

**None designed in.** See **R1** (§11): five guard assertions will fail by design and need the human's confirmation first.

### 9.2 New self-test cases (`TF_DEV_TESTS`)

`tf_weapons_selftest` (new functions `TestM3Data`, `TestM3Damage`, `TestShotgunReload`, `TestPelletSeeds`):

| Area | Cases |
|---|---|
| `tf_ammo` | `ByName( "12gauge" )` and `"12GAUGE"` → id 19, max 40, box 8, `ammo_12gauge`, "12-gauge", csName "buckshot"; `ByName( "buckshot" )` → nullptr; `ById( 19 )` → `12gauge`; 18 still `338mag` |
| `GetBulletDef( BULLET_PLAYER_12GAUGE )` | 15 / Linear / 590 / 1969 / 1 / max 3000, equal to `M3_PELLET_DAMAGE`, `M3_FULL_DAMAGE_DISTANCE`, `M3_MIN_DAMAGE_DISTANCE`, `M3_MIN_PELLET_DAMAGE`, `M3_DISTANCE`; the three existing rows report `Falloff::CsPower` |
| `DamageAtDistance` (M3) | 0 → 15; −10 → 15; 197 (5 m) → 15; 590 (15 m) → 15; 787 → 13; 984 → 11; 1279.5 (32.5 m) → 8; 1575 → 5; 1772 → 3; 1969 (50 m) → 1; 2362 (60 m) → 1; 3000 → 1; 3000.5 and 5000 → 0; monotonic non-increasing on 0..3000 in steps of 10; never above 15, never below 1 inside 3000 (criteria 3, 4) |
| pellets sum | 6 × `DamageAtDistance( 0 )` = 90; × head multiplier 4 = 60 per pellet (`PlayerHitgroupMultiplier( kHitHead )`) |
| `tf_pellets::Seed` | `Seed( s, 1, 1..4 )` = s+1..s+4 for s = 0, 1234, 0x7FFF (one-bullet weapons unchanged); the 24 seeds of pellets 1..6 are distinct |
| macros | `TF_WEAPON_MODEL( "m3", "v" )` = `models/weapons/m3/v_m3.mdl`; `TF_WEAPON_FIRE_SOUND( "m3" )` = `weapons/m3/m3.wav`; `TF_WEAPON_SOUND( "m3", "dryfire" )` = `weapons/m3/dryfire_m3.wav`; `TF_AMMO_MODEL( "12gauge" )`, `TF_AMMO_SHELL( "12gauge" )`, `TF_AMMO_SPRITE( "12gauge" )` expand as the convention; every M3/12gauge path, including `w_12gaugeT.mdl`, < 64 characters |
| registry | `FindByCode( "m3" )`, `FindByCode( "M3" )`, `Resolve( "weapon_m3" )` → the M3 row (id 21) |
| constants | `M3_MAX_CLIP 8`, `M3_PELLETS 6`, `M3_CYCLE_TIME 0.875`, `M3_CHAMBER false`, `M3_EJECTS_SHELLS true`, `M3_SHELL_DELAY 0.45`; enum `M3_IDLE 0 … M3_DRAW 6` (each value); reload math is not `tf_reload` (shell by shell) |
| speed | `tf_speed::SpeedFromPenalty( M3_SPEED_PENALTY )` = 230 (criterion 11) |
| magazines | `DefaultMagazinesFor( WEAPON_M3 )` 5; `ForNewWeapon( 8, 5, 0, 40 )` → {8, 40}; at 40 → {8, 0} |
| filter | `Find( "weapon_m3" )`, `Find( "ammo_12gauge" )` → nullptr; `Find( "ammo_buckshot" )` → non-null (stays blocked) |
| `CanStart` | (0, 8, 40) T; (7, 8, 1) T; (8, 8, 40) F; (3, 8, 0) F; (−1, 8, 5) F; (3, 0, 5) F |
| `Begin` | phase Start, anim Start, delay 0.55, sets attack time |
| `Step` | every row of the §4.3 table, with the outputs checked field by field, plus: Insert `!phaseDone` with `fireHeld` sets `interrupt` and keeps phase Insert with no anim (criterion 6); Insert `phaseDone` with `interrupt` → `addShell` true and After (the insert counts); Insert `phaseDone`, clip 7 → After with the 8th shell; reserve 1 → After with the last shell (edge case); reserve 0 at `phaseDone` → After, no shell; After with `fireHeld` → `holdLatch` (criterion 8); invalid phases 7 and −1 → Idle; `PhaseName` for 0..3 and "?" |
| simulation | from clip 2 / reserve 40 with no input: Start, 6 Inserts, After, Idle → clip 8 / reserve 34, 6 shells added; the same with `fireHeld` from the 3rd insert → clip 5 / reserve 37, After, then Idle with `holdLatch`; `fireHeld` during Start → clip 2 / reserve 40 |

`tf_accuracy_selftest` (new function `TestM3Profile`): `GetProfile( WEAPON_M3 )` → Fixed, "M3"; primary tiers equal
`kFixtureM3.primary` (±1e-6) and secondary == primary; `NextSpread` stand 0.0675, duck 0.03375, run (≥ 250) 0.10125, air
0.135, walk 125 u/s ≈ 0.0843 and M3 top speed 230 u/s ≈ 0.0985 (computed with `SpeedBlend`, ±1e-4); unchanged after 10
consumed shots (no widening, criterion 12).

### 9.3 Smoke runs and evidence (`evidence/`; `developer 2`; screenshots in `.tools\p12d\`, git-ignored)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build; `TF_DEV_TESTS` build; all self-test commands | clean; all new cases PASS; the R1 guards PASS only after the confirmed edit |
| E2 | `import-dev-assets.bat x64` twice; then a copy of the download with one changed byte in `w_m3.mdl` (`TF_M3_ADDON_DIR` pointing to the copy, the `models\weapons\m3` folder deleted first); then an empty folder | 67 files, exit 0; tampered: `M3 skipped`, no `models\weapons\m3` file, exit 6; empty: `M3 skipped`, exit 7; listing + hashes of the download unchanged before/after |
| E3 | SP `fy_dust_c11`, `sv_cheats 1`, `give m3`; `drop`; `give weapon_m3` | key 1 selects it; draw animation with `m3_pump.wav`; HUD 8 \| 40 with the 12-gauge icon; `TFMAG new weapon_m3 ... reserve=0->40` |
| E4 | `tf_spread_log 1`: one shot standing; hold Fire for 4 shots | 6 `TFSHOT hit` lines per shot; `TFSPREAD ... spread=0.0675`; consecutive shots ≥ 0.875 s apart (log times); holding repeats (CS) |
| E5 | distance curve: on `de_crossfire` (long sightlines; `cl_showpos 1`), shoot a wall from 197, 590, 1280, 1969 and 2362 units (±30) | logged per-pellet damage 15, 15, 8, 1, 1 (criterion 4); a shot at a target > 3000 units logs no hit |
| E6 | listen server, client B as the target at ≤ 15 m: body shot, head shot | B loses 15 per body pellet (up to 90 for six), 60 per head pellet; `TFSHOT` and B's health agree |
| E7 | reload: clip 3 / reserve 40, press R; then R at 8; then R with reserve 0 | `TFRELOAD m3 idle->start->insert ... ->after->idle`, clip 8 / reserve 35, insert sound per shell, pump at the end; R at 8 and with no reserve: nothing |
| E8 | interrupt during an insert: R from clip 3, press Fire during the 2nd insert; repeat holding Fire through after_reload | that insert completes (clip 5), after_reload plays, no shot; held through: no shot at the end; release + press: a shot (criteria 6, 8) |
| E9 | interrupt during start: R, then Fire within 0.5 s | after_reload at once, no shell added (criterion 7) |
| E10 | click repeatedly during after_reload | no shot during it or at its end (criterion 8) |
| E11 | empty magazine: fire all 8, press Fire, release | one `dryfire_m3.wav` per press, no pellet; on release the reload starts automatically (criterion 9) |
| E12 | shells: fire 3 shots, watch the ejection side | one shell per shot about 0.45 s after it (`TFSHELL queue` / `eject ... late=` lines); no shell during dry fire; none on reload |
| E13 | speed: `TFSPEED` with the M3, then switch to the USP | 230, then 250 (criterion 11) |
| E14 | crosshair (`crosshair 1`, P10b dynamic): hold Fire for 6 shots standing | the circle does not grow between shots (criterion 12) |
| E15 | ammo: `give ammo_12gauge` ×6 from 0; drop the M3 (G) with 5 loaded and 40 reserve, pick it up | +8 each, stops at 40; the box holds `w_m3`, 5 loaded and 40 reserve; picked up: 5 \| 40, no `TFMAG` (criterion 13, F11.4) |
| E16 | edge: start a reload and (a) switch to the USP, (b) G, (c) `kill` in MP, (d) `give awp` | the reload stops in each case; shells already inserted stay in the clip |
| E17 | listen server `+maxplayers 4 +map fy_dust_c11`, client B with the M3, `cl_lw 1` then `cl_lw 0`: fire, reload with an interrupt, hold Fire through after_reload | no animation glitch on B (no restart of insert/after_reload), predicted and server `TFRELOAD` lines agree; A hears B's shots and sees the muzzle flash, decals and shells; no `Host_Error` (criterion 15) |
| E18 | rename `models\weapons\m3` away; start SP and MP; `give m3` | no `Host_Error`; `run.bat` warns |
| E19 | `thirdperson` | `p_m3` in hand with the shotgun animations; `w_m3` on the floor after G; `w_12gauge` textured (T file found) |
| E20 | slot rule: holding the AWP, walk over a dropped M3 box; `give m3` | refused (F11.4); `give` swaps the AWP out (F11.10) |

A map-placed `weapon_m3` is first available through `armoury_entity` item 11 (P12e smoke); no current test map places one.

## 10. Fork tag order

P12a/P12b → `tf-base-24`/`tf-base-25` (merge order), P12c → `tf-base-26`. **P12d branches from `tf-base-26` and is tagged
`tf-base-27`.** P12e then branches from `tf-base-27`.

## 11. Risks and remaining ambiguity

- **R1 — Existing guard assertions (BLOCKED until the human confirms; not designed in).** Adding the M3 makes these
  existing assertions fail by design; each is a "no other ID" guard of the kind P11i and P11o widened with the human's
  approval. The proposed edit, if confirmed:

  | File:line (at `tf-base-23`) | Assertion | Fails because | Proposed edit |
  |---|---|---|---|
  | `client/tf_accuracy_selftest.cpp:118-121` (`TestGetProfile`) | ids 0..31 → nullptr except 16, 18, 26 | `WEAPON_M3` 21 gets a profile | also except `WEAPON_M3`; message "... and 21 (M3)" |
  | `client/tf_weapons_selftest.cpp:151-158` | `ById` of `{ 0, 1..12, 15, 19, 32, -1 }` → nullptr | ammo ID 19 is `12gauge` | replace 19 with 20 (list and message) |
  | `client/tf_weapons_selftest.cpp:491` | `... && tf_ammo::ById( 19 ) == NULL` | same | `ById( 20 ) == NULL` (and the message) |
  | `client/tf_weapons_selftest.cpp:492` | `tf_ammo::Count() == 3` | the fourth ammo row | `== 4` ("four rows") |
  | `client/tf_weapons_selftest.cpp:726-735` (`TestBoxFate`) | every registry code has a branch, else `models = false` | the registry gains `m3` | an `M3_CODE` branch checking `TF_WEAPON_MODEL( M3_CODE, "w" )` |

  No assertion about the USP, Colt or AWP changes. Choosing ammo ID 20 instead of 19 would avoid the two `ById( 19 )`
  guards but leave a gap in the fixed IDs; the recommendation is 19 with the guard edits. The developer implements
  everything else, sees exactly these five FAILs, and stops for confirmation through the product-owner.
- **R2 — Pellet seeds (§4.5).** A small change in both weapon layers; single-bullet weapons are bit-identical (`Seed( s, 1,
  k )` = today's seeds, self-tested), so P10a/P11 evidence stays valid. Without it the 6 pellets form a correlated pattern.
- **R3 — No tracer.** CS draws none for the M3 and `p_m3` has no muzzle attachment for other players. If the human wants
  pellet tracers, the event can trace the 6 pellets with `tf_pellets::Seed` and the spread sent in `fparam`; a follow-up.
- **R4 — Holding Fire repeats** every 0.875 s (CS M3 behaviour; the description only requires a fresh press after
  after_reload). Making every shot need a fresh press is one line (latch in `PrimaryAttack`).
- **R5 — Reload sounds for other players.** The insert and pump sounds are model events, heard only by the shooter (the
  same as every TF weapon's baked sounds). CS behaves the same for the M3.
- **R6 — Cosmetic:** `p_m3`/`w_m3` sit on a CS skeleton with HL's `shotgun` player animations; the third-party models are
  untested on PrimeXT's renderer until E19.
