# P12i — Firing modes (Semi / Full-Auto) and no reload during the shoot animation, queued: architecture design

- **Task:** P12i (`plans/2026-11-30_2026-12-04/p12i-firing-modes/`). `description.txt` belongs to the product-owner and is
  not edited here.
- **Feature ID:** F12.9 (touches F11.3 HK USP, F11.9 Colt Python, F11.15 AWP, F12.4 M3, F12.7 AWP recoil).
- **Depends on:** P12g (AWP recoil and accuracy; in development on `tf/p12g-awp-recoil-accuracy`, expected `tf-base-30`),
  P12h (ammo panel icon; designed, expected `tf-base-31`; no behavioural link, queue order only), P12d (M3 and its
  reload state machine, `tf-base-27`). **This task is expected to be `tf-base-32`** (§10).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session. There is no separate approval gate for this design and no questions were asked. Every
  ambiguity is resolved here and listed in §11.
- **Status:** **ready.** The design changes **no existing self-test**. The pre-approved behaviour changes are the ones
  `description.txt` lists (the M3 no longer repeats on a held Fire; an early reload is queued; the automatic reload waits
  for the last-round animation; the AWP zoom stays down while a reload is pending). Earlier evidence and docs that
  state the old behaviour are updated as documentation, not as tests (§8.1).
- **Author:** architect agent, 2026-11-29. No production code written. Sources read in `game/primext` (read only) on the
  P12g working branch (`tf/p12g-awp-recoil-accuracy`, on top of `tf-base-29`): `game_shared/weapon_context.{h,cpp}`,
  `weapon_layer.h`, `weapons/{hk_usp,colt_python,awp,m3}.{h,cpp}`, `tf_semiauto.h`, `tf_shotgun_reload.h`,
  `tf_reload.h`, `tf_weapon_registry.{h,cpp}`, `tf_dev_primary.h`, `server/weapons.{h,cpp}` (save table,
  `AddToPlayer`), `server/player.cpp` (`UpdateWeaponTimers`, `RemovePlayerItem`, `Killed`, `TF_DropItem`),
  `server/client.cpp:1725-1780` (`GetWeaponData`), `server/saverestore.cpp:1070-1095` (custom fields are not cleared on
  restore), `client/weapon_predicting_context.{h,cpp}`, `client/client_weapon_layer_impl.cpp`,
  `client/tf_weapons_selftest.cpp`, `game_dir/delta.lst:265-288`, `engine/studio.h`, and the P11c, P11i, P11o, P12d,
  P12g and P12h designs.

## 1. Goal

Give every weapon a supported set of firing modes (Semi, Full-Auto, single-bit flags) and a current mode that always
lies inside it, make Semi mean one shot per click for every weapon (the M3 included), and let a reload start only once
the weapon's shoot animation has played to its last frame, with an earlier R press queued, started by itself at that
moment, and cancelled by any weapon change, drop or death, identically on the predicting client and the server.

## 2. Findings that shape the design

1. **The trigger latch already exists and is networked.** `m_fTriggerLatched` (P11c) goes out in `weapon_data_t.iuser2`.
   `ItemPostFrame` honours it only when the virtual `IsSemiAuto()` is true, and each weapon sets it itself in its
   `PrimaryAttack`. The USP, the Colt and the AWP latch on a shot; the M3 latches only on a dry click (P12d R4), which is
   why a held Fire repeats on the M3 today. So "Semi" is the latch set after **every** attack, and the fix for the M3
   is one rule in the base class, not an M3 special case.
2. **There is no per-weapon "end of the shoot animation" today.** The only timers are `m_flNextPrimaryAttack` (the
   cycle), `m_flNextSecondaryAttack` and `m_flTimeWeaponIdle`, all counted down to the weapon time base 0 on both sides
   (`UsePredicting()` is true for every TF context; the server's `CBasePlayer::UpdateWeaponTimers` and the client's
   `CWeaponPredictingContext::UpdateWeaponTimers` both subtract the frame time). A new timer of the same kind is the
   natural fit and follows the same prediction rules.
3. **`weapon_data_t` has three free networked fields that fit exactly, so `delta.lst` does not change.**
   `m_flNextReload` (`DT_FLOAT | DT_SIGNED`, 22 bits, x1000, the same encoding as the attack timers), `m_fInZoom`
   (`DT_INTEGER`, 1 bit) and `m_iWeaponState` (`DT_INTEGER`, 2 bits) are in `delta.lst` and no code reads or writes them
   (grep: only `common/weaponinfo.h`). `iuser4` is not in `delta.lst` (P12g finding 6) and must not be used. Two bits
   hold Semi (1), Full-Auto (2) and the invalid values 0 and 3, which is all this task needs; a third mode flag later
   needs `m_iWeaponState` widened in `delta.lst` (one line, R3).
4. **The real shoot-animation lengths can be read on both sides.** The server can reach the view model's
   `studiohdr_t` through `MODEL_INDEX( STRING( pev->viewmodel ))` and the physics interface `MODEL_HANDLE`, exactly as
   `CBaseAnimating::GetModelPtr( int )` does; the client through `IEngineStudio.GetModelByIndex( m_playerState.viewmodel )`
   and `IEngineStudio.Mod_Extradata`. The engine shows a non-looping view-model sequence at frame
   `( t x fps )` clamped to `numframes - 1`, so the animation **has played to its last frame** at
   `( numframes - 1 ) / fps`. The `mstudioseqdesc_t` fields `fps` (offset 32) and `numframes` (offset 56) sit at the same
   offsets in PrimeXT's `engine/studio.h` and in GoldSrc v10 models.
5. **Measured on the dev install (2026-11-29, `dist/x64/tactical-force/models/weapons/*/v_*.mdl`, a read-only header
   dump):**

   | Weapon | Shoot sequences (index: frames @ fps) | `( n - 1 ) / fps` | Cycle time | Description's figure |
   |---|---|---|---|---|
   | HK USP | shoot1-3 (1-3): 12 @ 30; shoot_empty (4): 12 @ 30 | **0.3667 s** (both) | 0.15 s | about 0.40 s (= n / fps) |
   | Colt Python | shoot1-2 (1-2): 27 @ 35; shoot_empty (3): 27 @ 40 | **0.7429 s**; last round **0.6500 s** | 0.75 s | 0.74 / 0.65 s |
   | AWP | awm_fire1-3 (1-3): 68 @ 35 | **1.9143 s** | 1.45 s | 1.91 s |
   | M3 | shoot1-2 (1-2): 39 @ 36 | **1.0556 s** | 0.875 s | 1.08 s (= n / fps) |

   The earlier designs mixed `n / fps` and `( n - 1 ) / fps`. This design uses `( n - 1 ) / fps` everywhere (the
   description's own definition: "played to its last frame"). The USP and M3 blocks are therefore one frame (33 ms and
   28 ms) shorter than the description's "about" figures (R1). The developer re-checks these numbers in game (E2).
6. **Every way a weapon stops being the active one goes through `Holster()`.** Switch (`SelectItem`, client
   `HandleWeaponSwitch`), drop (`TF_DropItem` → `GetNextBestWeapon` → `Holster`), give-replace (`RemovePlayerItem` →
   `Holster` of the active item), death (`Killed` → `Holster`; client `HandlePlayerSpawnDeath` → `Holster`) and
   `RemoveAllItems`. A weapon that is not active cannot hold a queue, because the queue is cleared when it is holstered.
   Every TF `Deploy` goes through `DefaultDeploy`. So clearing the queue in the base `Holster` and in `DefaultDeploy`
   covers A8 on both sides, including "away and back".
7. **Custom save fields are not zero-filled on restore** (`CRestore::ReadFields` skips `FTYPEDESC_CUSTOMCALLBACK`), and
   weapon fields are saved through `DEFINE_BASEPLAYERWEAPON_FIELD` lambdas into the context. A save from before this task
   has no mode field, so the constructor's default stays: old saves load in the default mode with no special code.
8. **The M3 ignores R during the pump through `CanAttack( m_flNextPrimaryAttack )`** in `CM3WeaponContext::Reload`.
   That one check also blocks R for 0.2 s after a dry click and during the 0.75 s deploy delay. `m_flNextSecondaryAttack`
   is set by the M3 at a shot, at deploy and at every reload phase, but **not** by a dry click, so it is the exact timer
   for "the deploy delay and the pump" without the dry click (§4.7).
9. **The client prediction already has a desync corrector for the view-model animation**
   (`weapon_predicting_context.cpp:71-76`: when the predicted and the server animation differ it replays the server one).
   It is silent today. One developer log line there is the cheapest objective proof of criterion 9 ("no reload animation
   started and then cancelled on the client").

## 3. Database / API / environment

- **Database changes:** none (no database).
- **API changes:** none (no HTTP API). Game networking only: three free `weapon_data_t` fields become used and `iuser2`
  is sent for every predicted weapon (§4.8). `delta.lst` is unchanged.
- **Environment variables:** none. No new cvar. Logs use `developer 2` like the existing `TFRELOAD`/`TFSHOT` lines.

## 4. Module design

### 4.1 Firing modes: `game_shared/weapons/tf_trigger_mode.h` (new, pure, header-only, both DLLs)

**Naming.** `tf_accuracy::FireMode` (primary / secondary attack) already exists. The new concept is named **trigger
mode** in code (`tf_trigger::TriggerMode`, `m_iTriggerMode`, `TriggerModeDef`), and "firing mode" only in prose and
player docs. No identifier in this task contains `FireMode`.

```cpp
namespace tf_trigger
{
enum TriggerMode : uint8_t			// single-bit flags; further modes take the next free bit (R3)
{
	kNone     = 0,				// never a valid current mode
	kSemi     = 1u << 0,			// one shot per fresh press
	kFullAuto = 1u << 1,			// a held Fire repeats at the cycle time
};
using ModeMask = uint8_t;			// a combination of TriggerMode flags
constexpr ModeMask kKnownModes = kSemi | kFullAuto;

struct ModeDef { ModeMask supported; TriggerMode defaultMode; };	// fixed per weapon type
constexpr ModeDef kSemiOnly   = { kSemi, kSemi };			// all four TF weapons (A4)
constexpr ModeDef kLegacyAuto = { kFullAuto, kFullAuto };		// a context that states nothing (the HL cycler): today's behaviour

constexpr bool IsSingleKnownMode( int v );	// v != 0 && ( v & ( v - 1 )) == 0 && ( v & ~kKnownModes ) == 0
constexpr bool IsSupported( const ModeDef &d, int v );	// IsSingleKnownMode( v ) && ( v & d.supported ) == v
constexpr bool IsValidDef( const ModeDef &d );	// supported != 0 && ( supported & ~kKnownModes ) == 0 && IsSupported( d, defaultMode )

// A2, set path: returns the new current mode; `accepted` false (and the current mode returned unchanged) for 0, two flags,
// an unknown flag or a flag outside the mask.
TriggerMode TrySet( const ModeDef &d, TriggerMode current, int requested, bool &accepted );
// A2, state path (save, network): a supported value is taken; anything else gives d.defaultMode, `replaced` = true.
TriggerMode FromState( const ModeDef &d, int raw, bool &replaced );
const char *ModeName( int v );			// "semi" | "full-auto" | "none" | "invalid"

// Criterion 3, the trigger decision used by CBaseWeaponContext::ItemPostFrame. The latch means "a fresh press is needed".
constexpr bool ShouldFire( TriggerMode mode, bool attackHeld, int latch, bool cycleReady );	// IsSingleKnownMode( mode ) && attackHeld && cycleReady && !latch
constexpr int LatchAfterAttack( TriggerMode mode, int latch );	// kSemi -> 1; kFullAuto -> latch (a Full-Auto weapon's dry-click branch latches, as every TF weapon does today)
}
```

- The release rule stays `tf_semiauto::NextTriggerLatch( latch, false, false ) == 0`, called where it is today; the
  existing latch self-test keeps its meaning untouched.
- Full-Auto (A16): `ShouldFire` is true every frame Fire is held once the cycle has ended, because nothing latches after a
  shot; a dry click latches (weapon code), so an empty Full-Auto weapon gives one dry click per click.

### 4.2 Shoot-animation length: `game_shared/weapons/tf_shoot_anim.h` (new, pure, header-only, both DLLs)

```cpp
namespace tf_shoot_anim
{
// ( numframes - 1 ) / fps of sequence `seq` of a studio header (finding 4). numframes <= 1 -> 0. Returns -1 ("unknown")
// for a null header, a wrong ident, seq < 0 or >= numseq, or fps <= 0.
float SequenceLength( const studiohdr_t *hdr, int seq );
constexpr float FrameLength( int numframes, float fps ) { return ( numframes - 1 ) / fps; }	// for the fallback constants
constexpr float kTimerStep = 0.001f;		// the weapon timers' network resolution (delta.lst x1000)
}
```

Fallback constants (used only when the model cannot be read, for example a dev install without the imported assets,
P11o criterion 14) in each weapon header, from finding 5, written with `FrameLength` so the frame data is visible:

| Header | Constant | Value |
|---|---|---|
| `hk_usp.h` | `HKUSP_SHOOT_ANIM_TIME`, `HKUSP_SHOOT_EMPTY_ANIM_TIME` | `FrameLength( 12, 30 )` = 0.3667 (both) |
| `colt_python.h` | `COLTPYTHON_SHOOT_ANIM_TIME`, `COLTPYTHON_SHOOT_EMPTY_ANIM_TIME` | `FrameLength( 27, 35 )` = 0.7429, `FrameLength( 27, 40 )` = 0.6500 |
| `awp.h` | `AWP_SHOOT_ANIM_TIME` | `FrameLength( 68, 35 )` = 1.9143 |
| `m3.h` | `M3_SHOOT_ANIM_TIME` | `FrameLength( 39, 36 )` = 1.0556 |

### 4.3 Reload gate: `game_shared/weapons/tf_reload_gate.h` (new, pure, header-only, both DLLs)

The decision of §4.5 step 6 as a pure function, so the self-test drives exactly what the game runs.

```cpp
namespace tf_reload_gate
{
// Same rule as CBaseWeaponContext::CanAttack for a countdown timer: due when less than 1 ms is left.
inline bool Due( float timeLeft ) { return std::floor( timeLeft * 1000.0 ) <= 0.0; }

struct In
{
	bool reloadHeld;	// IN_RELOAD down, the weapon has a clip (iMaxClip != WEAPON_NOCLIP) and m_fInReload is 0
	bool queued;		// m_fReloadQueued
	bool animOver;		// Due( m_flShootAnimEnd - time base )
	bool inReload;		// m_fInReload (defensive: a running reload never keeps a queue)
};
struct Out
{
	bool queued;		// the new m_fReloadQueued
	bool startReload;	// call Reload() now
	bool newlyQueued;	// log "queued" (0 -> 1)
	bool fromQueue;		// the start comes from the queue (log "start")
};
Out Decide( const In &in );
//  inReload                         -> { false, false, false, false }
//  !reloadHeld && !queued           -> { false, false, false, false }
//  !animOver                        -> { true,  false, reloadHeld && !queued, false }	// A7: wait; several presses = one queue
//  animOver                         -> { false, true,  false, queued }			// A7: start now, as if R were pressed now

// A10: the automatic reload of an empty weapon (no fire button down) waits for the last-round animation as well.
inline bool AutoReloadDue( int clip, bool noAutoReloadFlag, bool cycleOver, bool animOver )
	{ return clip == 0 && !noAutoReloadFlag && cycleOver && animOver; }
}
```

### 4.4 Base weapon context (`game_shared/weapon_context.{h,cpp}`, changed)

New and changed members of `CBaseWeaponContext`:

```cpp
CBaseWeaponContext( std::unique_ptr<IWeaponLayer> &&layer,
	bool canChamberRound = tf_reload::kDefaultCanChamberRound,
	bool ejectsShells = tf_shells::kDefaultEjectsShells,
	tf_trigger::ModeDef triggerModes = tf_trigger::kLegacyAuto );	// P12i: appended, so every existing call stays valid

// P12i firing modes (A1 to A3). The supported mask and the default are fixed per weapon type (const, set by the
// constructor, as the chamber and shell flags); the current mode is per instance and private, so the invariant
// "exactly one flag, inside the mask" can only be broken by going around these three functions.
const tf_trigger::ModeDef &TriggerModeDef() const { return m_triggerDef; }
tf_trigger::ModeMask SupportedTriggerModes() const { return m_triggerDef.supported; }
tf_trigger::TriggerMode DefaultTriggerMode() const { return m_triggerDef.defaultMode; }
tf_trigger::TriggerMode GetTriggerMode() const { return m_iTriggerMode; }
bool SetTriggerMode( int requested );			// A2: TrySet; refused -> unchanged, dev-2 warning; returns accepted
void ApplyTriggerModeState( int raw, bool warn );	// A2: FromState; replaced && warn -> dev-2 warning
bool IsSemiAuto() const { return m_iTriggerMode == tf_trigger::kSemi; }	// was virtual (P11c); now derived from the mode

// P12i shoot-animation reload rule (A6 to A12)
float m_flShootAnimEnd;		// countdown to the end of the last shoot animation (weapon time base); -0.001 = none. weapon_data_t.m_flNextReload
int m_fReloadQueued;		// 1 = R was pressed during the shoot animation; start the reload when it ends. weapon_data_t.m_fInZoom
bool ShootAnimOver();		// tf_reload_gate::Due( m_flShootAnimEnd - GetWeaponTimeBase( UsePredicting()))
void SendShootAnim( int iAnim, int body = 0 );	// SendWeaponAnim + m_flShootAnimEnd = time base + ShootAnimLength( iAnim ); logs
float ShootAnimLength( int iAnim );		// m_pLayer->GetViewModelSequenceLength( iAnim ); < 0 -> FallbackShootAnimLength( iAnim )
virtual float FallbackShootAnimLength( int iAnim ) const { return 0.0f; }	// a weapon with no shoot animation blocks nothing
void CancelQueuedReload( const char *reason );	// clears the queue (logs "cancel" if one was set)
const char *WeaponLogName() const;		// the registry code for the id (tf_weapon_registry::FindById), else "id<N>"

private:
	const tf_trigger::ModeDef m_triggerDef;
	tf_trigger::TriggerMode m_iTriggerMode;	// = m_triggerDef.defaultMode in the constructor (A3)
```

- **Removed:** `virtual bool IsSemiAuto() const` and its four overrides (USP, Colt, AWP, M3). The non-virtual
  replacement keeps every caller compiling.
- **Constructor:** `m_triggerDef( triggerModes )`, `m_iTriggerMode( triggerModes.defaultMode )`,
  `m_flShootAnimEnd( -0.001f )`, `m_fReloadQueued( 0 )`.
- **Invariant enforcement.** (1) Compile time: every TF weapon header has
  `static_assert( tf_trigger::IsValidDef( <X>_TRIGGER_MODES ), "..." )`; `IsValidDef( kLegacyAuto )` is asserted in
  `tf_trigger_mode.h`. (2) The only writers of `m_iTriggerMode` are the constructor (a valid default by (1)),
  `SetTriggerMode` (through `TrySet`) and `ApplyTriggerModeState` (through `FromState`); it is private. (3) The self-test
  walks the registry (criterion 1) and exhausts the set and state paths (criterion 2). No assert in a release build
  (A2).
- **Warnings** (A2, developer 2): server `ALERT( at_aiconsole, ... )`; client `gEngfuncs.Con_DPrintf` only when
  `m_pLayer->ShouldRunFuncs()` (no spam from re-predicted commands). Text in §4.10.
- **`Holster()`:** `CancelQueuedReload( "holster" )` and `m_flShootAnimEnd = -0.001f` before the existing body (A8, A9).
- **`DefaultDeploy()`:** after a successful deploy, `CancelQueuedReload( "deploy" )` and `m_flShootAnimEnd = -0.001f`
  (the redeployed weapon carries no block and no queue, A9; this also covers the client, whose `HandleWeaponSwitch`
  holsters and deploys locally).
- **`SendShootAnim()`:** `SendWeaponAnim( iAnim, body )`; `len = ShootAnimLength( iAnim )`;
  `m_flShootAnimEnd = GetWeaponTimeBase( UsePredicting()) + len`; if `ShouldRunFuncs()` log `TFANIM shoot`; if
  `m_fReloadQueued` log `TFRELOADQ moved` (A8: a shot does not cancel the queue, it moves it to the end of its own
  animation). Called for **real shots only**; a dry click calls nothing and so blocks nothing (A9).

### 4.5 `CBaseWeaponContext::ItemPostFrame()` (changed), order of evaluation

| Step | Today | After P12i |
|---|---|---|
| 1 | `ItemPostFrameBegin()` | unchanged (AWP kick and zoom resume, §4.7; M3 reload `Step`) |
| 2 | finish `m_fInReload` when the player's next attack is due | unchanged |
| 3 | Fire up → `m_flLastFireTime = 0`, latch released (`NextTriggerLatch( latch, false, false )`) | unchanged |
| 4 | — | `const bool reloadHeld = IN_RELOAD && iMaxClip() != WEAPON_NOCLIP && !m_fInReload;` |
| 5 | `IN_ATTACK2 && CanAttack( next secondary )` → `SecondaryAttack()` | unchanged |
| 6 | `IN_ATTACK && CanAttack( next primary ) && !( IsSemiAuto() && latch )` → `PrimaryAttack()` | condition `tf_trigger::ShouldFire( m_iTriggerMode, IN_ATTACK, m_fTriggerLatched, CanAttack( m_flNextPrimaryAttack ))`. After `PrimaryAttack()`: `m_fTriggerLatched = tf_trigger::LatchAfterAttack( m_iTriggerMode, m_fTriggerLatched )` (**Semi = one shot per click for every weapon; the M3 change**, A5). Then, if `reloadHeld`, apply `Decide( { true, queued, ShootAnimOver(), false } )`: an R held in the very frame of the shot is queued (edge case) |
| 7 | `IN_RELOAD && iMaxClip() != WEAPON_NOCLIP && !m_fInReload` → `Reload()` | condition `reloadHeld \|\| ( m_fReloadQueued && ShootAnimOver())`. Body: `out = tf_reload_gate::Decide( { reloadHeld, m_fReloadQueued != 0, ShootAnimOver(), m_fInReload != 0 } )`; `m_fReloadQueued = out.queued`; log `queued` on `out.newlyQueued`; if `out.startReload`: call `Reload()`, then log `start` (when `out.fromQueue`) and `nothing` when no reload began (`!m_fInReload && m_fInSpecialReload == 0`: a full magazine or no reserve; the queue is cleared all the same, A7). A queue that is still waiting **without** R held does not enter this branch, so the idle branch below keeps running while waiting |
| 8 | no fire button: auto-switch (server, not usable) or the automatic reload when `clip == 0 && !NOAUTORELOAD && m_flNextPrimaryAttack < time base`, else `WeaponIdle()` | the automatic reload uses `tf_reload_gate::AutoReloadDue( m_iClip, iFlags() & ITEM_FLAG_NOAUTORELOAD, m_flNextPrimaryAttack < time base, ShootAnimOver())` (A10). A held Fire still keeps this branch from running, as today |
| 9 | catch-all `ShouldWeaponIdle()` | unchanged |

Consequences, checked against the description:

- **Priority in the frame the animation ends:** a fresh, allowed click (step 6) wins over the queued reload (step 7); the
  shot then moves the queue (A8). A held Fire under Semi is latched, so step 6 is false and the queued reload starts:
  for the M3 that is P12d's held-Fire interrupt (start_reload → after_reload, no shell), A11's called-out edge case.
- **Several presses / holding R:** the queue is one boolean (A7). Once the reload has started, `m_fInReload` (or the M3
  phase) makes later frames of a held R do what they do today.
- **The draw and idle animations block nothing** (A9): only `SendShootAnim` sets the timer, and `Holster`/`DefaultDeploy`
  clear it.
- **The cycle time is unchanged:** step 6 still requires `CanAttack( m_flNextPrimaryAttack )` and no weapon's cycle
  constant changes, so the M3 never fires sooner than 0.875 s after its previous shot (criterion 7) and the USP and Colt
  keep 0.15 s and 0.75 s (criterion 8).

### 4.6 Registry: `game_shared/weapons/tf_weapon_registry.{h,cpp}` (changed)

```cpp
struct WeaponEntry
{
	const char *code;
	const char *classname;
	int weaponId;
	const char *hudName;
	tf_trigger::ModeDef triggerModes;	// P12i: appended (last member); the same constant the weapon's constructor passes
};
const WeaponEntry *FindById( int weaponId );	// P12i: nullptr for an id with no row (log names, self-test)
```

Rows: `{ HKUSP_CODE, "weapon_hkusp", WEAPON_HKUSP, "USP", HKUSP_TRIGGER_MODES }`, and likewise `COLTPYTHON_TRIGGER_MODES`,
`AWP_TRIGGER_MODES`, `M3_TRIGGER_MODES`. The registry is the place a mod developer reads the table (user story 3); the
context is the place the game enforces it; the self-test proves both agree (criterion 1). The dev-only primary
(id 30) inherits the USP's constructor and so its modes; it is not in the registry (unchanged).

### 4.7 Weapons (`game_shared/weapons/*.{h,cpp}`, changed)

Every TF weapon header gains, next to its chamber and shell flags:

```cpp
#define <X>_TRIGGER_MODES	tf_trigger::kSemiOnly	// P12i A4: supported Semi, default Semi
static_assert( tf_trigger::IsValidDef( <X>_TRIGGER_MODES ), "P12i A3: the default mode is in the supported mask" );
```

and its constructor passes `<X>_TRIGGER_MODES` as the fourth base argument. Per weapon:

| Weapon | Change |
|---|---|
| HK USP (`hk_usp.{h,cpp}`) | `IsSemiAuto` override removed. `PrimaryAttack`: `SendWeaponAnim( anim )` → `SendShootAnim( anim )` (shoot1-3 or shoot_empty). `FallbackShootAnimLength`: `HKUSP_SHOOT_EMPTY` → `HKUSP_SHOOT_EMPTY_ANIM_TIME`, `HKUSP_SHOOT1..3` → `HKUSP_SHOOT_ANIM_TIME`, else 0. Reload unchanged (`DefaultReload`) |
| Colt Python | the same pattern (`COLTPYTHON_SHOOT1..2`, `COLTPYTHON_SHOOT_EMPTY`) |
| Dev primary | nothing (inherits the USP) |
| AWP (`awp.{h,cpp}`, on top of P12g) | `IsSemiAuto` override removed; `SendShootAnim( anim )` in the shot path; fallback `AWP_SHOOT1..3` → `AWP_SHOOT_ANIM_TIME`. **Zoom resume (A12):** `ItemPostFrameBegin` keeps `UpdateKick()` first, then replaces the resume `if` by `awp::DecideZoomResume( m_fResumeZoom != 0, CanAttack( m_flNextPrimaryAttack ), m_fInReload != 0, ReloadPending())` (below). `ReloadPending()` (private) = `m_fReloadQueued \|\| ( m_iClip == 0 && reserve > 0 && !( iFlags() & ITEM_FLAG_NOAUTORELOAD ))`. The `Reload()` body is unchanged: it clears `m_fResumeZoom` and the kick only when a reload really starts, so a queued reload that does nothing leaves the resume pending and the zoom comes back on the next frame (A12 "today's rules apply") |
| M3 (`m3.{h,cpp}`) | `IsSemiAuto` override removed (the base latch now applies to its shots: **holding Fire gives one shot**, A5); the comment "a normal shot does not latch the trigger" is replaced. `SendShootAnim( anim )`; fallback `M3_SHOOT1..2` → `M3_SHOOT_ANIM_TIME`. `Reload()`: `if( !CanAttack( m_flNextPrimaryAttack )) return;` becomes `if( !CanAttack( m_flNextSecondaryAttack )) return;` with the comment "the deploy delay and the pump (a dry click sets only the primary timer, so R right after a dry click reloads at once, A9; the shot's pump is inside the shoot animation the base gate already waits for)". `tf_shotgun_reload.h` and every phase rule are **unchanged** (A11) |

AWP pure helper (in `awp.h`, namespace `awp`):

```cpp
enum class ZoomResume { Wait, Resume, Drop };
// pending: m_fResumeZoom; cycleOver: CanAttack( next primary ); inReload: m_fInReload; reloadPending: queued, or empty with reserve
constexpr ZoomResume DecideZoomResume( bool pending, bool cycleOver, bool inReload, bool reloadPending );
//  !pending || !cycleOver -> Wait;  reloadPending -> Wait (A12: no zoom flash);  inReload -> Drop (today's !m_fInReload);  else Resume
```

`Resume` = today's body (clear the flag, set the zoom FOV, `TFSCOPE resume`); `Drop` = clear the flag only; `Wait` = keep
the flag. The empty-magazine part of `ReloadPending` is this design's reading of A12 (R5): without it the automatic
reload (A10, now at 1.91 s) would bring the zoom back at 1.45 s and drop it 0.46 s later, the flash A12 rejects.

### 4.8 Weapon layer and networking

**`IWeaponLayer` (`game_shared/weapon_layer.h`):** `virtual float GetViewModelSequenceLength( int seq ) = 0;` (P12i: the
current view model's `( numframes - 1 ) / fps`, or -1 when unknown).

- `server/server_weapon_layer_impl.{h,cpp}`: `pev->viewmodel` of the owner; if null → -1; `idx = MODEL_INDEX( name )`;
  if `!g_fPhysicInitialized || idx <= 1` → -1; `model_t *m = MODEL_HANDLE( idx )`; studio type → 
  `tf_shoot_anim::SequenceLength( (studiohdr_t *)m->cache.data, seq )`, else -1.
- `client/client_weapon_layer_impl.{h,cpp}`: via a free function `float TF_ClientSequenceLength( int modelIndex, int seq )`
  (declared in `client_weapon_layer_impl.h`, also used by the self-test): `IEngineStudio.GetModelByIndex`,
  `IEngineStudio.Mod_Extradata`, then `SequenceLength`; -1 when anything is missing.
- Both sides read the same file with the same arithmetic, so they compute bit-identical lengths; the fallback constants
  equal the model values within 1 ms (self-test), so even one side falling back stays inside the timer resolution.

**`weapon_data_t`** (server `GetWeaponData` in `server/client.cpp`; client `Read`/`WriteWeaponSpecificData` and
`UpdateWeaponTimers` in `client/weapon_predicting_context.cpp`), for **every predicted weapon context**:

| Field (delta.lst encoding) | Value | Server write | Client read / write |
|---|---|---|---|
| `m_flNextReload` (float x1000, 22 bits) | `m_flShootAnimEnd` | `std::max( ctx->m_flShootAnimEnd, -0.001f )`, as the attack timers | read into `m_flShootAnimEnd`; write back |
| `m_fInZoom` (int, 1 bit) | `m_fReloadQueued` | `ctx->m_fReloadQueued` | read / write |
| `m_iWeaponState` (int, 2 bits) | the current trigger mode | `ctx->GetTriggerMode()` | read: `ApplyTriggerModeState( raw, raw != 0 )` (0 = a weapon id the server did not send: default, silently); write: `GetTriggerMode()` |
| `iuser2` (int, 10 bits) | `m_fTriggerLatched` | now for every predicted weapon (was `if IsSemiAuto()`) | read / write for every weapon |

**Timers:** `CBasePlayer::UpdateWeaponTimers` (`server/player.cpp`) adds
`ctx->m_flShootAnimEnd = std::max( ctx->m_flShootAnimEnd - gpGlobals->frametime, -0.001f )`;
`CWeaponPredictingContext::UpdateWeaponTimers` adds the same with `cmd->msec / 1000.0` and the `-0.001` clamp.

**Why cl_lw 1 and cl_lw 0 agree.** cl_lw 1: every predicted command starts from the acknowledged server state (timer,
queue, mode, latch) and runs the same `ItemPostFrame`, so the client queues, starts and cancels in the same command as the
server; the start uses `Due()` on a 1 ms timer on both sides (the same rule and resolution as `CanAttack`). cl_lw 0: only
the server runs weapon code and the client shows the server's animations (`SVC_WEAPONANIM`), so there is nothing to
disagree with. Evidence: matching `TFRELOADQ` lines and zero `TFANIMSYNC` lines (§4.10, §8.3).

### 4.9 Save and restore (`server/weapons.cpp`, changed)

- `CBasePlayerWeapon` datadesc gains one custom field, named `m_iTriggerMode`, `FIELD_INTEGER`, written and read through
  the accessors (the member is private, so `DEFINE_BASEPLAYERWEAPON_FIELD`'s `memcpy` cannot be used):
  getter `int v = p->m_pWeaponContext->GetTriggerMode(); memcpy( pData, &v, dataSize );`, setter
  `int v; memcpy( &v, pData, dataSize ); p->m_pWeaponContext->ApplyTriggerModeState( v, true );`.
- **Not saved** (A15): `m_fReloadQueued` and `m_flShootAnimEnd`. After a load the context's constructor values hold:
  nothing queued, no block. A save made before this task has no mode field and loads in the default mode (finding 7).
- **Drop and pick up** keep the same entity and so the same mode; `AddToPlayer` does not touch the mode. A new entity
  (spawn, `give`, armoury, map weapon, respawn) is born in its default mode (A3).

### 4.10 Logs (developer 2; server `ALERT( at_aiconsole )`, client `Con_DPrintf` when `ShouldRunFuncs()`)

`<side>` is `side=server p=<entindex>` or `side=client`; `t=` is `m_pLayer->GetTime()` (`%.3f`).

| Line | When |
|---|---|
| `TFANIM shoot w=<code> seq=<n> len=<%.4f> src=<model\|fallback> t=… <side>` | every real shot (`SendShootAnim`): the measured length of the animation actually played (A6) |
| `TFRELOADQ queued w=<code> left=<%.3f> t=… <side>` | R first pressed during the shoot animation (0 → 1) |
| `TFRELOADQ moved w=<code> left=<%.3f> t=… <side>` | a shot while a reload is queued |
| `TFRELOADQ start w=<code> late=<%.3f> clip=<n> reserve=<n> t=… <side>` | the queued reload is started (`late` = how long after the animation end, ≤ one frame) |
| `TFRELOADQ nothing w=<code> clip=<n> reserve=<n> t=… <side>` | the queued reload was due but did nothing (full or no reserve) |
| `TFRELOADQ cancel w=<code> reason=<holster\|deploy> t=… <side>` | a queue cleared by a weapon change, drop, death or give |
| `TFRELOADQ auto w=<code> t=… <side>` | the automatic reload of an empty weapon is started (step 8) |
| `TFTRIGGER refused w=<code> requested=<v> mask=<m> current=<mode> <side>` | `SetTriggerMode` refused a value |
| `TFTRIGGER replaced w=<code> raw=<v> default=<mode> source=<restore\|network> <side>` | an invalid incoming value fell back to the default |
| `TFANIMSYNC from=<seq> to=<seq> side=client` | the client's existing animation-desync corrector fires (`weapon_predicting_context.cpp:71-76`) |

The existing `TFRELOAD start/done` (server), `TFRELOAD m3 …` (both), `TFSHOT` and `TFSCOPE` lines are unchanged.

## 5. Contract summary

| Unit | Contract |
|---|---|
| `tf_trigger` (new) | `TriggerMode { kNone, kSemi, kFullAuto }`, `ModeMask`, `kKnownModes`, `ModeDef`, `kSemiOnly`, `kLegacyAuto`, `IsSingleKnownMode`, `IsSupported`, `IsValidDef`, `TrySet`, `FromState`, `ModeName`, `ShouldFire`, `LatchAfterAttack` |
| `tf_shoot_anim` (new) | `SequenceLength( const studiohdr_t *, int )`, `FrameLength`, `kTimerStep` |
| `tf_reload_gate` (new) | `Due`, `In`, `Out`, `Decide`, `AutoReloadDue` |
| `CBaseWeaponContext` | 4th constructor argument `ModeDef`; `TriggerModeDef`, `SupportedTriggerModes`, `DefaultTriggerMode`, `GetTriggerMode`, `SetTriggerMode`, `ApplyTriggerModeState`, non-virtual `IsSemiAuto`; `m_flShootAnimEnd`, `m_fReloadQueued`, `ShootAnimOver`, `SendShootAnim`, `ShootAnimLength`, virtual `FallbackShootAnimLength`, `CancelQueuedReload`, `WeaponLogName`; private `m_triggerDef`, `m_iTriggerMode`; changed `ItemPostFrame` (§4.5), `Holster`, `DefaultDeploy` |
| Weapons | `<X>_TRIGGER_MODES` + `static_assert`; `<X>_SHOOT*_ANIM_TIME`; `FallbackShootAnimLength` overrides; `SendShootAnim` in the shot path; `IsSemiAuto` overrides removed; AWP `awp::ZoomResume`, `awp::DecideZoomResume`, private `ReloadPending()`; M3 `Reload` timer check on `m_flNextSecondaryAttack` |
| `tf_weapon_registry` | `WeaponEntry::triggerModes` (last member), `FindById` |
| `IWeaponLayer` | `GetViewModelSequenceLength( int )`; client free function `TF_ClientSequenceLength( int, int )` |
| Network | `m_flNextReload` = shoot-animation timer, `m_fInZoom` = queue, `m_iWeaponState` = trigger mode, `iuser2` for every weapon; both `UpdateWeaponTimers` count the new timer down |
| Save | custom field `m_iTriggerMode` on `CBasePlayerWeapon` |

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p12i-firing-modes` from the latest tag when work starts (expected `tf-base-31`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_trigger_mode.h` | **new** (§4.1) |
| `game_shared/weapons/tf_shoot_anim.h` | **new** (§4.2) |
| `game_shared/weapons/tf_reload_gate.h` | **new** (§4.3) |
| `game_shared/weapon_context.h`, `.cpp` | §4.4, §4.5, logs §4.10 |
| `game_shared/weapon_layer.h` | `GetViewModelSequenceLength` |
| `game_shared/weapons/tf_weapon_registry.h`, `.cpp` | `triggerModes`, `FindById` (§4.6) |
| `game_shared/weapons/hk_usp.{h,cpp}`, `colt_python.{h,cpp}`, `awp.{h,cpp}`, `m3.{h,cpp}` | §4.7 |
| `server/server_weapon_layer_impl.{h,cpp}`, `client/client_weapon_layer_impl.{h,cpp}` | §4.8 |
| `server/client.cpp` | `GetWeaponData` (§4.8) |
| `server/player.cpp` | `UpdateWeaponTimers` (§4.8) |
| `server/weapons.cpp` | save field (§4.9) |
| `client/weapon_predicting_context.cpp` | read/write, timer, `TFANIMSYNC` log (§4.8, §4.10) |
| `client/tf_trigger_selftest.cpp` | **new** suite `tf_trigger_selftest` (`TF_DEV_TESTS` only, §8.2) |
| `client/CMakeLists.txt` | add `tf_trigger_selftest.cpp` to the explicit source list (next to `tf_weapons_selftest.cpp`) |
| `client/hud_spread_debug.cpp` | call `TF_Trigger_RegisterSelfTest()` next to `TF_Weapons_RegisterSelfTest()` |
| `TACTICAL_FORCE.md` | new section "Firing modes and the reload rule (P12i)"; M3 bullets: "holding Fire repeats, as in CS" → one shot per click, "the pump cycle over" → "the shoot animation over (an early R is queued)"; AWP scope bullet: the zoom does not come back while a reload is pending; USP and Colt: reload waits for the shoot animation |

`game_shared/weapons/*.h` need no CMake edit (headers). `delta.lst`, the engine and content are unchanged.

`hl`, branch `features/p12i-firing-modes` from `main` after P12h's `hl` PR merges: the `game/primext` gitlink bump,
`README.md` (line 111 "holding Fire repeats" → one shot per click; one sentence on the reload rule in the USP, Colt, AWP
and M3 paragraphs; the AWP scope paragraph's exception), `implementation-plan.md` and `evidence/` in this folder.

## 7. Rejected alternatives

- **Hard-coded per-weapon lengths only (no model read).** Simpler, but a re-exported model would silently desync the
  rule from what the player sees, and the main session asked for the real sequence length. Kept as the fallback, with a
  self-test that they match.
- **A client-only "animation finished" signal (studio events or the client's frame counter).** Not available to the
  server, so the server could not refuse a reload the client blocks (criterion 9). Rejected.
- **An absolute timestamp (game time of the animation end).** The weapon time base is relative on both sides and the
  existing timers are countdowns; an absolute time needs a new conversion on the client. Rejected for a countdown timer
  that behaves like `m_flNextPrimaryAttack` (P12g rejected the same for the same reason).
- **Setting `m_flNextPrimaryAttack`/the player's next-attack time to the animation end.** It would block firing and
  switching during the animation (out of scope). Rejected.
- **Queue as a per-weapon "pending" in the weapon classes.** Four copies of the same rule; the base class owns it
  (user story 3). Rejected.
- **Naming the enum `FiringMode` in `tf_firing`.** Too close to `tf_accuracy::FireMode`; `TriggerMode` cannot be
  confused with it.
- **Widening `delta.lst` now for future modes.** Not needed for two flags; one line when a third mode arrives (R3).

## 8. Tests to define

### 8.1 Existing tests that must change

**None.** No existing self-test is modified or deleted:

- `TestSemiAutoLatch` (`client/tf_weapons_selftest.cpp:219-247`) tests the pure `tf_semiauto::NextTriggerLatch`, which is
  unchanged; it passes as is. No check calls `IsSemiAuto()`.
- `TestShotgunReload` and the P12d simulation test `tf_shotgun_reload::Step`/`CanStart`, which are unchanged (A11).
- P12g's `tf_accuracy_selftest` (settle, kick, holster) and `tf_scope_selftest`: P12g's kick, settle and resume
  constants are untouched; the resume deferral is a new function with its own checks.
- P12h's `tf_hud_selftest`, `tf_crosshair_selftest`, `tf_minimap_selftest`, `tf_weapons_selftest`'s registry checks
  (`TestGive`, `TestArmoury`, the P12f `hudName` checks): appending `triggerModes` as the last `WeaponEntry` member keeps
  every initializer and lookup valid.

Pre-approved **behaviour** changes (description.txt "Existing tests and behaviour that change"), which change earlier
**evidence and docs**, not self-tests: P12d R4 and evidence E4 "holding repeats", P12d evidence "R during the pump cycle
ignored" (now queued), the automatic-reload moment (A10), the AWP zoom while a reload is pending (A12), and P12g's smoke
run E8 "reload during the kick", which can no longer be reproduced in game (the block lasts until 1.91 s; the kick ends
at 1.40 s) and stays valid for drop and death. The developer re-checks the P11c, P11f, P11i, P11o and P12d reload checks
by running their suites (E1). **If any existing check fails or needs editing, the work stops and goes back to the human
through the product-owner.**

### 8.2 New suite `client/tf_trigger_selftest.cpp` (`tf_trigger_selftest`, `TF_DEV_TESTS` only)

Same `Check`/PASS/FAIL/summary pattern as `tf_weapons_selftest`. Run it **in a map** (it constructs weapon contexts,
whose constructors precache events). Helpers: `Near( a, b, eps = 1e-4 )`; a local `CWeaponPredictingContext::PlayerState`
(zeroed, `runfuncs = false`) for `CClientWeaponLayerImpl`; a test-only context
`class CTriggerTestContext : public CBaseWeaponContext` built with `{ kSemi | kFullAuto, kSemi }` and `m_iId = 31`.

| Function | Cases (criterion) |
|---|---|
| `TestModeFlags` | `kSemi == 1`, `kFullAuto == 2`, `kSemi & kFullAuto == 0`, `kKnownModes == 3`; `IsSingleKnownMode` for 0, 1, 2, 3, 4, 255 → F, T, T, F, F, F; `ModeName` of 0, 1, 2, 3 → "none", "semi", "full-auto", "invalid"; `IsValidDef` of `kSemiOnly`, `kLegacyAuto`, `{ 3, kSemi }`, `{ 3, kFullAuto }` true; `{ 0, kNone }`, `{ 0, kSemi }`, `{ kSemi, kFullAuto }`, `{ 4, kSemi }`, `{ 5, kSemi }` false **(1, 2)** |
| `TestModeTable` | **(1)** for every registry row `i < Count()`: `IsValidDef( row.triggerModes )`, `( supported & ~kKnownModes ) == 0`, supported != 0; the USP, Colt, AWP and M3 rows: supported == `kSemi` and default == `kSemi`; `FindById( WEAPON_AWP ) == FindByCode( "awp" )`, `FindById( 5 ) == nullptr`. For each of the four weapon types, a context constructed with a client layer: `TriggerModeDef()` equals its registry row, `GetTriggerMode() == DefaultTriggerMode()`, `IsSemiAuto()`; `m_flShootAnimEnd < 0`, `m_fReloadQueued == 0`, `ShootAnimOver()`. Under `TF_DEV_TESTS` the dev primary: Semi |
| `TestModeInvariant` | **(2)** for each def in { `kSemiOnly`, `{ 3, kSemi }` } and each starting mode in the mask, `TrySet` with requested 0, 1, 2, 3: accepted exactly when `IsSupported( def, requested )`; a refused call returns the start mode; `kSemiOnly` refuses 2 (Full-Auto unsupported) and the two-mode mask accepts 1 and 2 and refuses 0 and 3. A 2000-step sequence of requests from a fixed LCG over 0..7 on both defs: after every step the current mode is a single known flag inside the mask. `FromState` for raw 0, 1, 2, 3, 4, 255, -1: supported values kept, others → the default with `replaced`. On `CTriggerTestContext`: `SetTriggerMode( kFullAuto )` true → `GetTriggerMode() == kFullAuto`, `IsSemiAuto()` false; `SetTriggerMode( 3 )` and `( 0 )` false, mode unchanged; `ApplyTriggerModeState( 3, false )` → `kSemi` (the default); on a USP context `SetTriggerMode( kFullAuto )` false and the mode stays `kSemi` |
| `TestTriggerDecision` | **(3)** `ShouldFire` truth table over mode {Semi, FullAuto, None} × held × latch × cycleReady (only `held && cycleReady && !latch` with a valid mode fires); `LatchAfterAttack( kSemi, 0 ) == 1`, `( kFullAuto, 0 ) == 0`, `( kFullAuto, 1 ) == 1`. Frame simulation at 100 fps (cycle C, a loop that applies step 3, then `ShouldFire`, then `LatchAfterAttack`, and counts the cycle down): **Semi**, C = 0.875, Fire held 3 s → exactly 1 shot; release 1 frame and press again at 0.5 s after the shot → no shot until 0.875 s, then 1 shot (never sooner than C); 10 press/release clicks 0.2 s apart → 3 shots (one per cycle). **Full-Auto**, C = 0.1, held 1.0 s with 30 rounds → 10 or 11 shots, all ≥ C apart; held with 3 rounds then empty (dry-click branch latches via `NextTriggerLatch( l, true, true )`) → 3 shots then exactly 1 dry click while held, and 1 more dry click per new press. Both modes: a release frame clears the latch (`NextTriggerLatch( 1, false, false ) == 0`). The P11c "two presses, 100 frames each → 2 shots" loop is repeated with `ShouldFire( kSemi, … )` and gives 2 |
| `TestReloadGate` | **(4)** `Decide` for all 16 input combinations against the §4.3 table; `Due( 0.0005 )`, `Due( 0 )`, `Due( -0.001 )` true, `Due( 0.001 )`, `Due( 0.5 )` false; `AutoReloadDue` truth table. Frame simulation (dt = 0.01 s; also dt = 1/30 and 1/300 for the frame-rate edge case) of the §4.5 steps on a struct `{ animEnd, queued, clip, reserve, inReload, cycle }`, for L in { 0.3667 (USP), 0.7429 and 0.6500 (Colt), 1.9143 (AWP), 1.0556 (M3) } with the weapon's cycle time: R tapped (one frame) at 0, at L/2 and one frame before L → queued, not started, and the start happens in the first frame with `t ≥ L - 0.001` (within one frame of L); R at L and at L + one frame → starts in that frame; R pressed 3 times during the animation → 1 start; R held from 0 to L + 0.5 → 1 start; a second shot at t = cycle (< L: USP, AWP, M3; the Colt's cycle 0.75 ≥ L 0.7429, so it has no such case, asserted as `COLTPYTHON_CYCLE_TIME >= COLTPYTHON_SHOOT_ANIM_TIME`) → the start moves to t + L; a cancel (the `Holster` rule) at L/2, and holster then deploy at L/2 (away and back) → no start ever; "drop" and "death" (both the `Holster` rule) → no start; a dry click (no animation) then R → starts at once; clip 0 after the last shot, no button → the automatic reload starts at the last-round L (USP 0.3667, Colt 0.65, AWP 1.9143, M3 1.0556), not at the cycle time; with Fire held through L → no automatic reload until release; full magazine or no reserve at the due time → no start and the queue is cleared ("nothing") |
| `TestShootAnimLength` | **(A6)** a synthetic in-memory header (`studiohdr_t` + 3 `mstudioseqdesc_t`, ident `IDST`): seq 0 = 12 @ 30 → 0.36667; seq 1 = 1 frame → 0; seq 2 = fps 0 → -1; seq 3 and -1 → -1; null → -1; wrong ident → -1. `FrameLength` of the four fallback constants equals finding 5's values (±1e-4). **Installed models:** for each weapon, `gEngfuncs.CL_LoadModel( TF_WEAPON_MODEL( code, "v" ), &idx )` then `TF_ClientSequenceLength( idx, seq )` for each shoot sequence: within 1 ms of the fallback constant (so client, server and fallback agree). A model that does not load is a FAIL with "dev assets missing, run scripts\import-dev-assets.bat" (dev installs have them) |
| `TestZoomResume` | **(6, A12)** `DecideZoomResume` for all 16 combinations: Wait when not pending or cycle not over; Wait when a reload is pending (queued or empty with reserve); Drop when in a reload; Resume otherwise |
| `TestNoClash` | `static_assert( !std::is_same_v< tf_trigger::TriggerMode, tf_accuracy::FireMode > )` and a PASS line naming both, so the naming rule is visible in the suite output |

Expected size: about 150 checks. The summary line `tf_trigger_selftest: N passed, 0 failed` goes into E1.

### 8.3 Smoke runs and evidence (`evidence/` in this folder; full screenshots in the git-ignored `.tools/p12i/`, committed images are crops ≤ 150 KB)

Set-up for every SP run: dev build (`-DTF_DEV_TESTS`), `scripts\run.bat x64 +map fy_dust_c11`, `developer 2`,
`sv_cheats 1`, `host_framerate 0.01` (exact 10 ms frames, as P12d used fixed frames), full magazine and reserve
(`give <code>` plus its ammo). Timed sequences run from cfg files written into the dev install's game folder (as P10a's
`driver-scripts/lib.sh` does; one `wait` = one frame = 10 ms), for example for one weapon:

```
alias w10 "wait;wait;wait;wait;wait;wait;wait;wait;wait;wait"
alias w50 "w10;w10;w10;w10;w10"
alias p12i_rnow  "+attack; wait; -attack; +reload; wait; -reload"
alias p12i_shots "screenshot; w10; w10; screenshot"
```

The developer **looks at** every log excerpt and every screenshot named below (opens the image and says in the evidence
README what is on it); a run whose images were not looked at is recorded as NOT verified.

| ID | Run | Pass condition |
|---|---|---|
| E1 | `scripts\build-game.bat` release and dev; `tf_trigger_selftest`, then `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest` | clean x64 builds; every suite 0 failed; summary lines in `E1-selftests.txt` (criteria 1-4, 10) |
| E2 | measured lengths: one shot with each weapon (USP and Colt also their last round) | `TFANIM shoot … src=model` lines with `len` = 0.3667 / 0.3667 (USP shoot_empty), 0.7429 / 0.6500, 1.9143, 1.0556 on both sides (A6). `E2-anim-lengths.txt` |
| E3 | per weapon (USP, Colt, AWP unscoped, M3): `p12i_rnow`; screenshots at +0.1 s, at L − 0.05 s and at L + 0.15 s (the cfg times them by `wait` count) | log: `TFRELOADQ queued` in the shot's frame or the next, `TFRELOADQ start late=≤0.010`, then `TFRELOAD start`; `start t − shot t` = L ± 0.01; no `TFRELOAD start` before it. Screenshots: the first two show the shoot animation (slide back / cylinder / bolt / pump), the third the reload animation begun (magazine out / shells); the ammo panel shows clip − 1 on all three (criterion 5). `E3-<code>.log`, crops `E3-<code>-{early,late,reload}.jpg` |
| E4 | per weapon: R tapped three times during the animation | one `queued`, one `start`, one `TFRELOAD start` (criterion 5) |
| E5 | per weapon: shot, R, then key 2/1 switch away and back before L | `TFRELOADQ cancel reason=holster`, then `cancel` is not repeated on deploy (nothing queued), no `start`, no `TFRELOAD start` on either weapon for 3 s (criterion 5, edge case "weapon change") |
| E6 | AWP scoped (A12, criterion 6): (a) zoom, fire, R at once; screenshots at 1.50 s and 2.0 s. (b) zoom, fire, no R; screenshot at 1.50 s. (c) zoom, fire, R, fire again at 1.45 s (`w50` × 29 then `+attack`) | (a) no `TFSCOPE resume`; `start` at 1.914 ± 0.01; 1.50 s shot: no scope overlay, bolt still in the animation; 2.0 s: reload animation. (b) `TFSCOPE resume` at 1.45 ± 0.01, the 1.50 s shot shows the scope. (c) second `TFSHOT fire` at ≥ 1.45, `TFRELOADQ moved`, `start` at second shot + 1.914, no resume throughout. P12g's `TFKICK`/`TFSPREAD` lines show the same values as P12g's E2/E4 runs (spot check 2 shots) |
| E7 | AWP last round (A10/A12 reading): fire the last round scoped with reserve, no button | no `TFSCOPE resume`; `TFRELOADQ auto` at 1.914 ± 0.01 (not 1.45) |
| E8 | M3 (criterion 7): (a) hold Fire 3 s; (b) click, release, click 0.5 s later, click again at 0.9 s; (c) shot, R, Fire held through 1.06 s; (d) shot, R, release everything | (a) one `TFSHOT fire m3`; (b) shots ≥ 0.875 apart, the 0.5 s click fires nothing; (c) `TFRELOADQ start`, then `TFRELOAD m3 idle->start`, `start->after … interrupt=…` with no shell added (P12d's held-Fire interrupt, A11); (d) a normal shell-by-shell reload; then P12d's E8/E10 interrupt checks repeated once (insert interrupt, clicks ignored during after_reload, fresh click after) |
| E9 | USP and Colt (criterion 8): 10 clicks as fast as possible, and Fire held 2 s | shots ≥ 0.15 s / 0.75 s apart, one shot per click, one shot for the hold |
| E10 | dry click (A9): USP with magazine and reserve both empty and the last shot ≥ 1 s ago; cfg `+attack; wait; give ammo_45acp; wait; +reload; wait; -reload; w10; -attack` (Fire stays held, so the automatic reload cannot start first) | the dry click logs `TFSHOT dry click` and no `TFANIM`; `TFRELOAD start` two frames later, with no `TFRELOADQ queued` (a dry click blocks nothing) |
| E11 | nothing to do at the due time (A7): USP with reserve 0 (shoot the reserve away first), fire one round, R at once | `TFRELOADQ queued`, then `TFRELOADQ nothing` at L, no `TFRELOAD start`; after `give ammo_45acp` the next R reloads at once (the queue was not left set) |
| E12 | persistence (criterion 9): for each weapon `save p12i; load p12i`; drop (G) and pick up; fire + R + `save` within L, then `load` | after load and pick-up a `TFTRIGGER` line is absent and a shot still needs a fresh click (Semi kept; the readout is the behaviour plus `GetTriggerMode` in a dev-only `tf_dev_trigger` print, see below); the load after the queued save: no `TFRELOADQ start`, no reload running |
| E13 | death / give-replace with a queue: fire + R then `kill`; respawn; fire + R then `give m3` over the AWP | `cancel reason=holster`, no reload after respawn or on the new weapon; the new weapon fires Semi |
| E14 | listen server `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`, client B, `cl_lw 1`: B repeats E3 (all four), E5 and E8(a, c) | B's `side=client` lines and the host's `side=server p=2` lines: the same sequence of `queued`/`moved`/`start`/`cancel` per shot, `start` "since shot" (L − left at queue + late) equal within 0.02; **zero `TFANIMSYNC` lines** on B during the runs (no reload animation shown and then corrected); `cl_showerror 1` silent on the shots. `E14-host.log`, `E14-clientB.log` |
| E15 | B with `cl_lw 0`: E3 for the AWP and the M3, E5 for the USP | server lines as in E14; B shows the reload after the animation (one screenshot at L + 0.15 s per weapon); no client prediction lines (by design) |
| E16 | frame rates: E3 for the AWP with `host_framerate 0` and `fps_max 30`, then `fps_max 300` | `start` at 1.914 within one frame (≤ 0.034 s at 30 fps, ≤ 0.004 s at 300 fps) |
| E17 | release build SP run and `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights` | no `Host_Error`/`Sys_Error` (criterion 11); `tf_trigger_selftest` does not exist in release |

**E12 readout.** A `TF_DEV_TESTS`-only server command `tf_dev_trigger` (in `server/client.cpp` next to the existing dev
commands) prints `TFTRIGGER state w=<code> mode=<mode> mask=<mask> default=<mode>` for each weapon the calling player
owns. It is a test aid only (no set, A14), absent from release builds.

The evidence README lists each run, the cfg used, the log excerpts (B's client lines beside the host's server lines for
E14), what each screenshot shows, and anything NOT verified.

## 9. Done when

- The fork PR merges and is tagged (§10) and the `hl` PR bumps the gitlink.
- The x64 release and dev builds are clean; `tf_trigger_selftest` and every existing suite pass with no existing check
  changed.
- E2 to E17 are in `evidence/` with the measured lengths, the E3/E6 screenshot crops looked at, and the E14 client/server
  log pairs with zero `TFANIMSYNC` lines; no `Host_Error`.
- `TACTICAL_FORCE.md` (fork) and `README.md` (hl) state the firing-mode and reload rules; nothing third-party is
  committed.

## 10. Fork tag order

- Branch `tf/p12i-firing-modes` from the **latest `tf-base-N` when work starts**: P12g is expected to be `tf-base-30` and
  P12h `tf-base-31`, so P12i is expected to be **`tf-base-32`**. Wait for P12h to merge; do not branch from an earlier
  tag. This design was written against P12g's working tree; re-read `awp.cpp` (`ItemPostFrameBegin`, `Reload`) and
  `weapon_context.cpp` at the tag before editing.
- Files shared with P12g: `weapon_context.{h,cpp}`, `awp.{h,cpp}`, `server/client.cpp`, `weapon_predicting_context.cpp`.
  With P12h: `TACTICAL_FORCE.md` only.
- `hl`: branch `features/p12i-firing-modes` from `main` after P12h's `hl` PR merges.

## 11. Risks and resolved ambiguities

- **R1: lengths are `( n − 1 ) / fps`.** USP 0.3667 s (description "about 0.40"), M3 1.0556 s ("1.08"), AWP 1.9143 s,
  Colt 0.7429 / 0.65 s. The description defines "finished" as "played to its last frame", which is `( n − 1 ) / fps`;
  the description's 0.40 and 1.08 are `n / fps`. The difference is one model frame (≤ 33 ms). If the human wants the
  extra frame, `SequenceLength` changes in one place.
- **R2: the real model is read at every shot.** If a server and a client have different model files, their lengths
  differ and the client may show a reload one or two frames off before the server state corrects it. Same install on
  both sides (listen server, dev installs) avoids it; the fallback constants are self-tested against the dev models.
- **R3: two bits for the mode.** `m_iWeaponState` is 2 bits in `delta.lst`, enough for Semi and Full-Auto. A third mode
  flag (for example Burst = 4) must widen it in `delta.lst` (one line; noted in `tf_trigger_mode.h`).
- **R4: the M3 timer check moves to `m_flNextSecondaryAttack`.** It keeps "no reload during the deploy delay" (today's
  rule, A9) and lets R work right after a dry click (A9), while the pump is covered by the shoot-animation gate
  (1.056 s > 0.875 s). It relies on the M3 never setting the secondary timer on a dry click; the comment says so.
- **R5: the AWP zoom also stays down for an empty magazine with reserve.** A12 names only a queued reload; without this
  extension the automatic reload (now at 1.91 s, A10) would flash the zoom at 1.45 s. With Fire held after the last
  round the zoom stays down until the player releases Fire and the reload runs. Dropping the extension is one condition.
- **R6: a second AWP shot while a reload is queued is unscoped.** A12's edge case keeps the zoom down; the second shot
  therefore uses the unscoped spread (+0.08). This follows the description; the player can zoom manually (zooming does
  not cancel the queue).
- **R7: base latch after every Semi attack.** The base now latches after any `PrimaryAttack()` call in Semi mode, so the
  four weapons' own latch lines become redundant; they are kept (harmless, smaller diff). The cycler (HL test entity,
  `kLegacyAuto`) keeps today's behaviour because nothing latches its shots.
- **R8: the latch is honoured for every mode.** Today it is honoured only when `IsSemiAuto()`. With Full-Auto only a dry
  click sets it, which is A16's "one dry click per click". No existing weapon is Full-Auto.
- **R9: P12g's E8 smoke case is unreachable.** "Reload during the kick" cannot happen in game any more (description A12);
  P12g's self-tests are unchanged and must pass.
- **R10: self-test constructs real contexts.** Their constructors precache events through the client engine, so the suite
  must run in a map; from the main menu it is not supported (stated in the suite's help line).
- **R11: timer resolution.** The timer is networked at 1 ms (truncated); the client's predicted start and the server's can
  differ by one command at most when the end falls within 1 ms of a frame boundary. This is the same rule and resolution
  as `CanAttack` for every shot today.
- **R12: a load right after a shot has no block.** The shoot-animation timer is not saved, so R right after a load reloads
  at once; the view model also restarts after a load. Accepted (A15 only asks that a queued reload is not kept).
- **R13: `tf_dev_trigger`** is a new `TF_DEV_TESTS`-only command for evidence (E12). It is not a mode-switch command
  (A14) and does not exist in release builds.
- **R14: P12g and P12h are not merged yet.** Line numbers follow P12g's working tree on 2026-11-29; the developer re-reads
  the files at the tag (§10).
