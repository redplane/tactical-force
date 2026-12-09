# P15as.1: the melee base and the knife (draw, idle, holster, slash 35, not droppable), SP and MP: architecture design

- **Task:** P15as.1 (`plans/2026-12-07_2026-12-11/p15as1-melee-base-knife-slash/`). Feature: F15as.1 (P15as melee weapons).
  Goal: `../p15as-melee-knife/goal.md` (approved by the human 2026-12-09, Q1-Q16 answered).
- **Depends on:** none (builds on merged P15aq.1 carry and loadout rules, P15r camera tilt, P14z drop and next-best rules, P15ac deferred switch D16).
  P15as.2 (stab), P15as.3 (loadout and spawn), P15as.4 (bots) and P15as.5 (fy_/aim_) build on it.
- **Branches:** fork `redplane/PrimeXT` `tf/p15as1-melee-knife` from the **latest `tf-base-N` tag when the work starts** (179 today); PR into the
  fork's `master`, tag `tf-base-N+1`; hl `features/p15as1-melee-knife` bumps the gitlink and carries the content, import-script, FGD and doc changes.
  No engine change, no mainui change.
- **Status: READY.** Design approval delegated to the architect by the human for P15as. The existing tests that change (section 7.2) are the ones the
  human confirmed in Q9 (the exemption tests learn the melee class) plus the routine "a new weapon adds its row" lists every weapon PR updates.
- **Author:** architect agent, 2026-12-09. No production code.

## 0. Decisions and open points

| # | Point | Decision in this design | Who |
|---|---|---|---|
| D1 | Where `CPlayerBaseMelee` and `CPlayerMeleeKnife` live | They are **weapon contexts** (`CBaseWeaponContext` subclasses in `game_shared/weapons/`), the layer that holds every weapon's behaviour and runs on both the server and the predicting client. The server entity is a thin `CKnife : CBasePlayerWeapon` (like `CM61`). Section 2. | architect (fits the human's fixed names into the existing two-layer design) |
| D2 | A switch refused during a slash (or a stab stage, P15as.2) | **Queued, carried out when the running animation ends** (not ignored). While a switch is queued, no new slash or stab starts, so the wait is bounded (at most one slash animation, 1.2 s). Reuses the grenade's D16 deferred switch (`BusyAnimLeft`, `SetSwitchDeferred`, `tf_weapon_switch::Request::Defer`), already networked and predicted. Section 4.4. | architect (left to the architect by the human, Q2) |
| D3 | Slash hit and damage are server-only | The client predicts the animation and the **miss** cycle (0.35 s); the server traces, decides hit or miss, applies the 0.4 s hit cycle through the networked `m_flNextPrimaryAttack` (the CS / HLSDK client-weapon model: client traces are stubs). | architect |
| D4 | Damage path | `TakeDamage( DMG_SLASH \| DMG_NEVERGIB )` directly (no `TraceAttack`), so the bullet hit-group multiplier (`tf_ballistics::PlayerHitgroupMultiplier`) never applies (Q7); armour and friendly fire are the `CBasePlayer::TakeDamage` rules bullets end in. | architect |
| D5 | A wall within reach | Wall sound, decal, **hit cycle 0.4 s** (CS: anything the trace touches is a hit for the timing; only empty air is the 0.35 s miss). | architect (CS reference) |
| D6 | Weapon id, code, class | `WEAPON_KNIFE 38` (next free 6-bit id after the Scout's 37), asset code `knife`, class `weapon_knife`, HUD slot 3 (`iSlot 2`), item-list index 3, registry class `WeaponClass::Melee` (appended, value 9). | architect |
| D7 | A droppable melee weapon in the test build | A test-build-only `weapon_devmelee` (`WEAPON_TF_DEVMELEE 59`, knife models, droppable) shows G and the death drop of a droppable melee weapon. | architect |
| **O1 (open, human)** | **How long the switch lock lasts after a slash** | Assumption used (as recorded in the description): the **whole slash animation** (1.2 s in the model). One constant: `tf_melee::kSlashSwitchLock = SwitchLock::WholeAnimation`; `SwitchLock::SlashCycle` makes it 0.35-0.4 s. Nothing else changes. | **human** |
| **O2 (open, human)** | **Where the knife ranks in the auto-select order** (spawn, drop, last grenade) | Assumption used: primary > secondary > **knife** > grenades. One constant: `tf_melee::kAutoSelectWeight = 4` (the HL auto-switch weight of every melee weapon: secondaries are 5-7, the C4 3, grenades 2). 8 puts the knife above the secondaries, 1 below the grenades. P15as.3 makes the spawn selection read the same weight (P15as.3 section 3.4). | **human** |
| O3 (open, low) | The `slash` sequence's camera tilt | The goal lists the tilt during draw, stab and holster only; the model also has a subtle tilt in `slash`. This task keeps `slash` untilted (`IsTiltSequenceLabel` unchanged); P15as.2 adds the `stab` prefix. One prefix adds it. | human (default taken) |

## 1. Goal

A player can carry the knife in the Melee slot (HUD key 3), draw it, idle, holster it and slash with the primary attack exactly like CS (35 damage, 1.2 m
reach, hull check, 0.4 s / 0.35 s cycle), it never drops, and every later melee weapon gets all of this by inheriting `CPlayerBaseMelee`; SP and MP alike.

## 2. How the knife fits the existing weapon architecture

```
 shared (game_shared, both DLLs)                       server only                          client only
 ------------------------------------------------     -------------------------------      ----------------------------------
 CBaseWeaponContext            (weapon_context.h)      CBasePlayerWeapon (weapons.h)         CWeaponPredictingContext
   ^  + melee anim-set helpers, DropOverride()           holds m_pWeaponContext                creates one context per id
   |                                                     ^                                     (case WEAPON_KNIFE)
 CPlayerBaseMelee              (tf_melee_weapon.h)        |
   |  slash (P15as.1) + stab (P15as.2) state machine   CKnife  (server/weapons/weapon_knife)
   |  droppable property, switch lock, net state         Spawn / Precache only, LINK weapon_knife
   ^                                                   tf_player_melee (server/tf_player_melee)
 CPlayerMeleeKnife             (knife.h)                 traces, damage, sounds, decals, logs
      constants, models, item info, fallbacks
 tf_melee                      (pure: rules, Step, damage)
 tf_weapon_anim                (+ the 6-sequence melee set)
 tf_weapon_registry            (+ WeaponClass::Melee, column meleeAnims, the knife row)
 tf_loadout                    (+ DropOverride: the slot rule follows the weapon's droppable property)
```

- **`CBaseWeaponContext` / `CBasePlayerWeapon`.** Every TF weapon is a context (`C<X>WeaponContext`, shared) plus a thin server entity that owns it
  (`CBasePlayerWeapon::m_pWeaponContext`). Behaviour, prediction and networking live in the context. The human's `CPlayerBaseMelee` therefore **is a
  context base class** (a sibling of `CGrenadeWeaponContext` and `CScopedWeaponContext`), and `CPlayerMeleeKnife` is the knife's context. The server
  entity `CKnife` only spawns and precaches. A later melee weapon is: one header with its constants, a context deriving from `CPlayerBaseMelee`, one
  `tf_melee` row, one registry row, a thin server entity, the client `case`, the catalogue row (P15as.3), the ground row, the import line.
- **Weapon registry.** New `WeaponClass::Melee` (appended after `Tool`, so the numbers 0-8 the bots and tests use are unchanged; `WeaponClassName`
  "melee"), a new column `meleeAnims` (the 4th animation-set column; never together with `namedAnims`, `grenadeAnims`, `shotgunAnims`), and the knife row.
- **`tf_loadout`.** `Slot::Melee` already exists (1 item, not droppable, not dropped on death). The slot rule stays the **default**; a weapon may now
  override it with its own droppable property (`tf_loadout::DropOverride`), which `CPlayerBaseMelee` does. The drop, give and death-drop code asks one
  function (`CanDropItem`, the override-aware `ChooseDeathDrops`). Section 4.6.
- **`tf_npc_melee`.** The zombie's pure module stays the zombie's. The knife reuses only `tf_npc_melee::ReachDistance` (P15as.4, the bot's "in reach"
  test). The knife's numbers are a separate `tf_melee` row, because the zombie's spec (15 / 65 damage, 48 / 32 reach) is a different weapon.

## 3. Database, API, environment

- **Database changes:** none (no database).
- **API changes:** none (no HTTP API). Network: the knife's state rides in the weapon-owned `WeaponNetExtra` fields (section 4.5); no new user message.
- **Environment variables:** none new. Evidence runs set the existing `TF_LOADOUT_DIR` to a scratch folder.

## 4. Design

### 4.1 Pure rules: `tf_melee` (new, `game_shared/weapons/tf_melee.{h,cpp}`)

One row per melee weapon (like `tf_grenade::Table`), the slash rules, the state machine (stab states are declared now and used by P15as.2), the switch
lock, the auto-select weight. No engine calls; the client self-test runs it.

```cpp
namespace tf_melee
{
constexpr float kInchesPerMeter = 39.37f;
constexpr int kAutoSelectWeight = 4;			// O2: HL iWeight of every melee weapon (secondaries 5-7, C4 3, grenades 2)
enum class SwitchLock : unsigned char { WholeAnimation = 0, SlashCycle };
constexpr SwitchLock kSlashSwitchLock = SwitchLock::WholeAnimation;	// O1: the slash refuses (queues) a switch for its whole animation
constexpr float kBotVsHumanMultiplier = 1.4f;		// P15as.4 (declared here, used there)

struct Def
{
	int weaponId;
	const char *code;			// "knife"
	float slashDamage;			// 35
	float slashReach;			// u, 48 (1.2 m)
	float slashHitCycle;			// s, 0.4 (anything touched, wall included)
	float slashMissCycle;			// s, 0.35
	// P15as.2 fills these (0 until then): stabMaxDamage 80, stabReach 48, stabMinReach, stabMinProgress 0.5, thrust frames
	float stabMaxDamage, stabReach, stabMinReach, stabMinProgress;
	int thrustStartFrame, fullExtensionFrame, thrustEndFrame;
	const char *slashSound[2];		// a miss (whoosh), picked at random
	const char *hitSound[4];		// flesh, picked at random
	const char *wallSound;
	const char *stabSound;			// P15as.2
	const char *deploySound;
};
int Count();
const Def &At( int i );
const Def *DefFor( int weaponId );		// nullptr = not a melee weapon (the dev row exists only in the test build)

enum class State : unsigned char { Idle = 0, Windup, Hold, Reverse, Thrust, Count };	// P15as.1 uses Idle only
enum class Action : unsigned char { None = 0, Slash, StartWindup, EnterHold, StartReverse, StartThrust, BackToIdle };
enum class SlashResult : unsigned char { Miss = 0, Wall, Flesh };

struct StepIn
{
	State state;
	float phaseLeft;		// s left in the running stab stage (P15as.2)
	bool attack, attack2;		// IN_ATTACK / IN_ATTACK2 down this command
	bool attack2Latched;		// P15as.2: attack2 must be released before a new stab
	bool cycleReady;		// the slash / stab cycle is over (m_flNextPrimaryAttack due)
	bool switchDeferred;		// a switch waits for this weapon: no new attack starts
};
struct StepOut { State state; Action action; bool attack2Latched; };
StepOut Step( const StepIn &in );	// P15as.1: Idle + attack + cycleReady + !switchDeferred -> Slash; everything else None (P15as.2 adds the stab rows)

float SlashCycle( const Def &d, SlashResult r );		// Miss -> slashMissCycle, Wall / Flesh -> slashHitCycle
int SlashDamage( const Def &d );				// whole points, >= 1
// the seconds a switch must wait (0 = switch now): Idle -> the slash lock (kSlashSwitchLock: slashAnimLeft or slashCycleLeft), Hold -> 0,
// Windup / Reverse / Thrust -> phaseLeft (P15as.2). Negative inputs count as 0.
float BusyLeft( State s, float phaseLeft, float slashAnimLeft, float slashCycleLeft, SwitchLock lock );
int PackNet( State s, bool deferred, bool attack2Latched );	// iuser3: bits 0-2 state, bit 3 deferred, bit 4 latch
State NetState( int raw ); bool NetDeferred( int raw ); bool NetLatched( int raw );	// an out-of-range state reads as Idle
const char *StateName( State s );	// "idle" "windup" "hold" "reverse" "thrust"; "" out of range
const char *ActionName( Action a );
const char *SlashResultName( SlashResult r );	// "miss" "wall" "flesh"
}
```

`tf_melee.cpp` holds the table: the knife row from `knife.h` constants; under `TF_DEV_TESTS` the `dev-melee` row (the knife's numbers and sounds).

### 4.2 The melee animation set (`tf_weapon_anim`, extended)

The 4th named set, like the grenade's (found by name, never by index, no fallbacks):

```cpp
enum class MeleeRole : uint8_t { Idle, Slash, Draw, StabStart, StabRelease, Holster, Count };
constexpr int kMeleeRoleCount = (int)MeleeRole::Count;		// 6
constexpr int kFromMeleeSet = -4;				// DefaultDeploy animation argument: the draw of the melee set
struct MeleeAnimSet { int16_t seq[kMeleeRoleCount]; };		// -1 = the model has no such animation
const char *MeleeRoleLabel( MeleeRole r );			// "idle" "slash" "draw" "stab_start" "stab_release" "holster"; "" out of range
MeleeAnimSet ResolveMelee( const studiohdr_t *hdr );		// by label, case-insensitive; null header: all -1
uint32_t MeleeMissingMask( const MeleeAnimSet &s );		// bit per role the model does not have; a null header = every bit
int MeleeMissingLabels( uint32_t mask, char *out, int outSize );	// "slash,holster" or "none"
```

`CBaseWeaponContext` gains, next to the grenade helpers: `UsesMeleeAnims()` (registry column), `MeleeAnims()` (cached per view-model header, logs
`TFMELEE set w=<code> model=read|unknown missing=<labels>` once per header), `MeleeAnim( r )`, `MeleeAnimLength( r, int *seqOut, bool *fromModel )`
(the model length, else `virtual FallbackMeleeAnimLength( r )`), and `virtual void OnMeleeHolsterStart() {}`. Three existing functions get a melee
branch exactly like their grenade branch: `DefaultDeploy` (`kFromMeleeSet`: plays `draw`, the wait is its length, logs `TFMELEE draw ... src=model|fallback`),
`HolsterLength` (the `holster` length, 0 when the model has none) and `StartHolster` (sends `holster`, calls `OnMeleeHolsterStart`, logs `TFMELEE holster`).
There is no `draw_initial`: the first draw is `draw` (Q10).

### 4.3 `CPlayerBaseMelee` (new, `game_shared/weapons/tf_melee_weapon.{h,cpp}`)

```cpp
class CPlayerBaseMelee : public CBaseWeaponContext
{
public:
	CPlayerBaseMelee() = delete;
	CPlayerBaseMelee( std::unique_ptr<IWeaponLayer> &&layer, int weaponId, bool droppable );	// CBaseWeaponContext( layer, false /*chamber*/, false /*shells*/, tf_trigger::kSemiOnly )
	~CPlayerBaseMelee() = default;

	// the droppable property (fixed by the human): set once by the constructor, read-only
	bool IsDroppable() const { return m_fDroppable; }
	tf_loadout::DropOverride DropOverride() const override;		// Droppable / NotDroppable from m_fDroppable

	const tf_melee::Def *Def() const { return tf_melee::DefFor( m_iId ); }
	tf_melee::State MeleeState() const { return m_state; }
	float PhaseLeft() const { return m_flPhaseLeft; }
	float SlashAnimLeft() const { return m_flSlashAnimLeft; }

	int iItemSlot() override { return 3; }				// server item-list index; the HUD slot is ItemInfo::iSlot = 2 (key 3)
	void ItemPostFrameBegin() override;				// runs tf_melee::Step every command (reads IN_ATTACK / IN_ATTACK2 itself)
	void PrimaryAttack() override {}				// the Step does the attacks
	void SecondaryAttack() override {}
	void Reload() override {}
	bool PlaysEmptySound() const override { return false; }	// a melee weapon never dry-fires
	bool IsUseable() override { return true; }			// no ammo, never empty
	bool CanHolster() override { return true; }			// never refuses: a busy knife defers the switch (D2)
	float BusyAnimLeft() override;					// tf_melee::BusyLeft( ... kSlashSwitchLock )
	void SetSwitchDeferred( bool deferred ) override { m_fSwitchDeferred = deferred; }
	bool SwitchDeferred() const override { return m_fSwitchDeferred; }
	void AdvanceTimers( float dt ) override;			// m_flPhaseLeft, m_flSlashAnimLeft count down (floor -0.001)
	void WriteNetExtra( WeaponNetExtra &out ) const override;	// iuser3 PackNet, fuser2 phase left, fuser3 slash animation left
	void ReadNetExtra( const WeaponNetExtra &in ) override;
	bool Deploy() override;						// DefaultDeploy( kFromMeleeSet ), m_iClip = WEAPON_NOCLIP, state Idle, deploy sound (server)
	void Holster() override;					// state Idle, timers 0, deferred off (P15as.2: a stab in progress is cancelled, no damage)
	void WeaponIdle() override;					// Idle and due: plays idle, next due + 60 s

	virtual const char *ViewModel() const = 0;
	virtual const char *WorldModel() const = 0;			// the p_ model (also the world model)
	virtual const char *HoldExtension() const = 0;		// third-person extension ("knife")

protected:
	int FillMeleeItemInfo( ItemInfo *p, const char *classname ) const;	// pszAmmo1 NULL, iMaxAmmo1 -1, NOCLIP, iSlot 2, iPosition 0,
								// iFlags SELECTONEMPTY | NOAUTORELOAD | NOAUTOSWITCHEMPTY, iWeight tf_melee::kAutoSelectWeight
private:
	void DoSlash();							// slash animation, timers, server swing
	void Log( const char *what, const char *extra = "" );		// a TFMELEE line through NamedLog (side= and p=)
	const bool m_fDroppable;
	tf_melee::State m_state = tf_melee::State::Idle;
	float m_flPhaseLeft = 0.0f;
	float m_flSlashAnimLeft = 0.0f;					// the slash animation still playing (the O1 lock)
	bool m_fSwitchDeferred = false;
	bool m_fAttack2Latched = false;					// P15as.2
};
```

**Slash (`DoSlash`), shared part:** send `slash` (restarts it), `m_flSlashAnimLeft = MeleeAnimLength( Slash )` (1.2 s), idle due at its end,
`m_flNextPrimaryAttack = m_flNextSecondaryAttack = timebase + SlashCycle( Miss )` (the client's prediction). **Server part** (`#ifndef CLIENT_DLL`):
`pl->SetAnimation( PLAYER_ATTACK1 )` (third-person `ref_shoot_knife`), `r = tf_player_melee::Slash( pl, *Def(), WeaponLogName())`, then
`m_flNextPrimaryAttack = m_flNextSecondaryAttack = timebase + SlashCycle( r )` (networked; the client's next re-run uses it).

**Held primary attack:** the Step slashes whenever attack is down and the cycle is over, so a held button keeps slashing at the 0.4 / 0.35 s rhythm.
A press during the draw is not lost: `ItemPostFrame` does not run while the player's next-attack timer runs, and the held button slashes once the draw
ends (the same as every weapon).

### 4.4 Switch lock (D2, O1)

- `BusyAnimLeft()` = `tf_melee::BusyLeft( m_state, m_flPhaseLeft, m_flSlashAnimLeft, slashCycleLeft, tf_melee::kSlashSwitchLock )`. In idle with no
  slash playing it is 0: a switch holsters at once (holster animation, then the target draws), as for a gun.
- During a slash it is > 0: `tf_weapon_switch::OnRequest` already answers `Request::Defer` (P15ac D16) and the server / prediction set
  `SetSwitchDeferred( true )`; `CBasePlayer::ItemPostFrame` and `CWeaponPredictingContext` start the holster when `DeferDue` (busy 0). No change to that
  machinery; only `BusyAnimLeft` is new for melee.
- While `m_fSwitchDeferred` the Step starts no new slash (`StepIn::switchDeferred`), so a held attack cannot push the switch back forever: the switch
  happens at most one slash animation (1.2 s; 0.4 s with `SlashCycle`) after the request.
- Pressing the knife's own key during the wait cancels the queued switch (existing `CancelHolster` / `TF_CancelPendingSwitch`, which clears the flag).
- **Why queued and not ignored:** a refusal that drops the key press would feel like a dead key for up to 1.2 s; the grenade already teaches players
  that a busy weapon finishes its animation then switches; and the queue is already networked and predicted, so server and client agree with no new code
  path. A system switch (`How::Instant`: give, loadout strip, drop auto-select, death) never waits: `Holster()` resets the knife.

### 4.5 Networking and prediction

`WriteNetExtra` / `ReadNetExtra` (weapon-owned `weapon_data_t` fields): `iuser3 = tf_melee::PackNet( state, deferred, latch )`, `fuser2 = phase left`,
`fuser3 = slash animation left`. `m_flNextPrimaryAttack` / `m_flNextSecondaryAttack` are the standard networked fields. The client never traces
(D3). `client/weapon_predicting_context.cpp` gains `case WEAPON_KNIFE` (and the dev melee under `TF_DEV_TESTS`).

### 4.6 The droppable property and the slot rule (`tf_loadout`)

```cpp
enum class DropOverride : unsigned char { SlotRule = 0, Droppable, NotDroppable };	// what the weapon says about itself
bool CanDropItem( int itemSlot, DropOverride o );	// Droppable -> true, NotDroppable -> false, SlotRule -> CanDrop( itemSlot )
bool DropsOnDeath( int itemSlot, DropOverride o, int *order );	// Droppable melee -> true with the Secondary's order (1); NotDroppable -> false; else the slot rule
int ChooseDeathDrops( const int *itemSlots, const DropOverride *overrides, int count, int *outIndices, int maxOut );	// overrides nullptr = the old behaviour
GiveAction DecideGive( int itemSlot, int itemsInSlot, DropOverride occupant );	// full slot: the occupant's own droppable decides DropThenGive / RemoveThenGive
```

The old `CanDrop`, `ChooseDeathDrops( slots, count, ... )` and `DecideGive( slot, count )` stay (they call the new ones with `SlotRule`), so their
existing tests keep passing unchanged.

- `CBaseWeaponContext` gains `virtual tf_loadout::DropOverride DropOverride() const { return SlotRule; }`; `CBasePlayerItem` gains
  `virtual int TF_DropOverride( void ) const { return 0; }`, which `CBasePlayerWeapon` answers from its context.
- `server/player.cpp`: `TF_DropItem` uses `CanDropItem( iSlot, item->TF_DropOverride())` (the knife: G does nothing, nothing else is dropped, the
  existing early `return false`); `PackDeadPlayerItems` (MP `GR_PLR_DROP_GUN_TF`) passes the overrides to `ChooseDeathDrops` (the knife never drops; a
  droppable melee weapon drops after the primary, like a secondary); `TF_GiveWeapon` uses the override-aware `DecideGive` (a full Melee slot with the
  knife: `RemoveThenGive`, as today). Single-player death drops nothing (`GR_PLR_DROP_GUN_NO`), unchanged, so the knife is not dropped in SP either.
- A droppable melee weapon on the floor is an ordinary weapon box showing its p_ model; picking it up follows `CanCarry( Melee, n )` (one per slot).

### 4.7 The server swing: `tf_player_melee` (new, `server/tf_player_melee.{h,cpp}`)

```cpp
namespace tf_player_melee
{
tf_melee::SlashResult Slash( CBasePlayer *pl, const tf_melee::Def &d, const char *weaponCode );
// shared by the stab (P15as.2) and the bot bonus (P15as.4):
struct Hit { CBaseEntity *target; TraceResult tr; float dist; bool hull; tf_melee::SlashResult kind; };
bool TraceMelee( CBasePlayer *pl, float reach, Hit &out );			// line, then the hull fallback
int ApplyMeleeDamage( CBasePlayer *pl, const Hit &h, int damage, const char *what );	// returns the damage dealt (after P15as.4's bonus)
}
```

- **Trace (CS / HLSDK crowbar):** from `pl->GetGunPosition()` along the view (`v_angle + punchangle`), `UTIL_TraceLine` to `reach` (48 u),
  `dont_ignore_monsters`, ignoring the player. On a miss, `UTIL_TraceHull( head_hull )` to the same end and, when it hits a non-world entity,
  `FindHullIntersection` (ported from the HLSDK crowbar, same SDK licence as the rest of PrimeXT) for the near-miss point. One target: the first along
  the aim (Q edge case "two targets").
- **Result:** nothing -> `Miss` (a `slashSound`); an entity that bleeds (`BloodColor() != DONT_BLEED`: players, NPCs) -> `Flesh` (a `hitSound`,
  `SpawnBlood`, `TraceBleed`); anything else (world, a breakable, a door) -> `Wall` (`wallSound`, the shot decal through `DecalGunshot( &tr,
  BULLET_PLAYER_9MM ... )`'s path or `UTIL_DecalTrace`; the developer picks the one bullets use for that material).
- **Damage:** a target with `takedamage != DAMAGE_NO` gets `TakeDamage( pl->pev, pl->pev, SlashDamage( d ), DMG_SLASH | DMG_NEVERGIB )` (D4).
  The world takes none; a breakable takes it (it breaks when its health runs out). A dead body, a weapon on the floor (a trigger, not traced) or a
  spectator (not solid) takes nothing and nothing crashes.
- Sounds are emitted by the server (`EMIT_SOUND_DYN`, `CHAN_WEAPON`), heard by everyone, as CS.
- **Log (both builds):** `TFMELEE slash p=<idx> w=<code> result=<miss|wall|flesh> target=<idx|0> class=<classname|-> dist=<u> hull=<0|1> dmg=<n>
  hp=<before>-><after> cycle=<s>`.

### 4.8 The knife: `CPlayerMeleeKnife` (new, `game_shared/weapons/knife.{h,cpp}`) and `CKnife` (new, `server/weapons/weapon_knife.{h,cpp}`)

`knife.h` (the weapon header, every value in one place):

```cpp
#define WEAPON_KNIFE		38		// the 6-bit m_iId range (C4 32 ... Scout 37); 38 is the next free id
#define KNIFE_CODE		"knife"
#define KNIFE_CLASSNAME		weapon_knife
#define KNIFE_V_MODEL		TF_WEAPON_MODEL( KNIFE_CODE, "v" )
#define KNIFE_P_MODEL		TF_WEAPON_MODEL( KNIFE_CODE, "p" )	// also the world model: no w_knife
#define KNIFE_HOLD_EXT		"knife"		// third-person ref_aim_knife / ref_shoot_knife
#define KNIFE_WEIGHT_KG		0.0f		// Q8: no weight penalty (full 147.5 u/s run)
#define KNIFE_DROPPABLE		false		// the human: the knife is not droppable
#define KNIFE_CHAMBER		false		// no magazine (melee exception, Q9)
#define KNIFE_NAMED_ANIMS	false		// not the 11-animation gun set ...
#define KNIFE_GRENADE_ANIMS	false
#define KNIFE_SHOTGUN_ANIMS	false
#define KNIFE_MELEE_ANIMS	true		// ... the 6-animation melee set
#define KNIFE_TRIGGER_MODES	tf_trigger::kSemiOnly	// one mode; the fire-mode key is refused
#define KNIFE_SLASH_DAMAGE	35.0f		// [human] Q6
#define KNIFE_SLASH_REACH	48.0f		// u = 1.2 m [human] Q5
#define KNIFE_SLASH_HIT_CYCLE	0.4f		// s [human] Q6 (CS)
#define KNIFE_SLASH_MISS_CYCLE	0.35f
// used only when the model cannot be read (the lengths of the human's v_knife.mdl, (frames - 1) / fps)
#define KNIFE_IDLE_TIME		12.5f
#define KNIFE_SLASH_TIME	1.18f		// 66 frames at 55 fps
#define KNIFE_DRAW_TIME		1.0f		// 46 at 45
#define KNIFE_STAB_START_TIME	0.4f		// 15 at 35
#define KNIFE_STAB_RELEASE_TIME	1.143f		// 41 at 35
#define KNIFE_HOLSTER_TIME	0.433f		// 14 at 30
#define KNIFE_SLASH_SOUND1	TF_WEAPON_SOUND( KNIFE_CODE, "slash1" )	// weapons/knife/slash1_knife.wav ... (CS knife_slash1)
// KNIFE_SLASH_SOUND2, KNIFE_HIT_SOUND1..4 (hit1..hit4), KNIFE_WALL_SOUND (hitwall), KNIFE_STAB_SOUND (stab), KNIFE_DEPLOY_SOUND (deploy)
```

`CPlayerMeleeKnife : CPlayerBaseMelee` (ctor passes `WEAPON_KNIFE, KNIFE_DROPPABLE`): `GetItemInfo` (`FillMeleeItemInfo`), `PlayerWeaponModel()`
= `KNIFE_P_MODEL`, `WeightKg()` = `KNIFE_WEIGHT_KG`, `FallbackMeleeAnimLength`, `ViewModel` / `WorldModel` / `HoldExtension`, and the
`AssignedWeaponID<CPlayerMeleeKnife>` specialisation. Sustained accuracy: exempt by construction (no shot is fired, no `SetSustainedAccuracy`, no
`SustainedFor` row); rate of fire: none (`RangeFor` returns `kNone`).

`CKnife : CBasePlayerWeapon` (`LINK_ENTITY_TO_CLASS( weapon_knife, CKnife )`): constructor makes the context; `Spawn` sets the classname, precaches,
`SET_MODEL( KNIFE_P_MODEL )`, `FallInit()`; `Precache` the v_ / p_ models and the 9 sounds. `server/weapons.cpp` adds
`UTIL_PrecacheOtherWeapon( "weapon_knife" )`.

**Test build only:** `game_shared/weapons/tf_dev_melee.h` (`WEAPON_TF_DEVMELEE 59`, code `dev-melee`, class `weapon_devmelee`, the knife's models,
droppable **true**), `CDevMeleeWeaponContext : CPlayerBaseMelee`, its entity in `weapon_knife.cpp`, its registry and `tf_melee` rows, its ground row
`content/tactical-force/data/weapons/weapon_devmelee.json`.

### 4.9 Everything else a new weapon touches

| Where | Change |
|---|---|
| `tf_weapon_registry.{h,cpp}` | `WeaponClass::Melee` (9), "melee"; column `meleeAnims`; rows `knife` (and `dev-melee` in the test build), hudName "KNIFE" |
| `tf_player_anim.cpp` | a `Melee` row: `{ nullptr, nullptr, false }` (deploy extension "knife", no reload pose) |
| `tf_aim_distance.cpp` | `Melee` like `Grenade` / `Equipment` (no muzzle: the knife's attachments 0-2 are the camera bone's) |
| `client/tf_weapon_data.cpp` | no back row for `Melee` (it is never drawn on the back or hip, Q15 (b)) |
| `server/weapons.cpp`, `client/weapon_predicting_context.cpp` | precache, the context `case` |
| `content/tactical-force/sprites/weapon_knife.txt` | the 320 / 640 `weapon` and `weapon_s` rows (the CS knife cells of the CS install's `sprites/weapon_knife.txt`, paths `weapons/knife/select_knife`, `select-active_knife`); no ammo row |
| `content/tactical-force/data/weapons/weapon_knife.json` | **ground row only** (no `backWeapon`: not a Primary), started with `tf_dev_groundweapon_start knife save`, hand-tuned on screenshots (standing view, close side view) |
| `scripts/import-dev-assets.bat` | `call :skin knife` (build_knife v_ / p_); plain rows, each on its own: the 9 CS sounds into `sound\weapons\knife\` (`knife_slash1/2`, `knife_hit1-4`, `knife_stab`, `knife_hitwall1`, `knife_deploy1` -> `slash1_knife.wav` ... `deploy_knife.wav`; the 8 hashes are the zombie rows', the deploy hash is computed once), the 2 HUD sprites; header comment and the total file count updated. The zombie keeps its own copies |
| `content/tactical-force/tactical-force-cs.fgd` | `game_player_equip`'s `weapon_knife` key labelled `"Give Knife [TF]"`; the header comment says the knife is the TF entity behind it (P15as) and has no armoury item; `weapon_crowbar` stays blocked (map filter unchanged). Keep CRLF |
| `TACTICAL_FORCE.md` (fork) | a "Melee weapons (P15as)" section: the class layout, the 6-sequence set, the droppable property, the switch lock, the slash numbers, the exemptions |
| `CLAUDE.md` + the three agent wiring blocks (hl) | two new rules, text in section 8 |

## 5. Files to create / change

Fork (`game/primext`):
- **New:** `game_shared/weapons/tf_melee.{h,cpp}`, `game_shared/weapons/tf_melee_weapon.{h,cpp}`, `game_shared/weapons/knife.{h,cpp}`,
  `game_shared/weapons/tf_dev_melee.h` (test build), `server/weapons/weapon_knife.{h,cpp}`, `server/tf_player_melee.{h,cpp}` (add to
  `server/CMakeLists.txt`), `client/tf_melee_selftest.cpp` (add to `client/CMakeLists.txt`; registered in `client/hud.cpp` like
  `TF_Grenade_RegisterSelfTest`), `server/tf_melee_test.cpp` (test build, `tf_test_melee`, add to `server/CMakeLists.txt`).
- **Changed:** `game_shared/weapon_context.{h,cpp}` (melee set helpers, deploy / holster branches, `DropOverride`), `game_shared/weapons/tf_weapon_anim.{h,cpp}`,
  `game_shared/weapons/tf_weapon_registry.{h,cpp}`, `game_shared/weapons/tf_loadout.{h,cpp}`, `game_shared/weapons/tf_player_anim.cpp`,
  `game_shared/weapons/tf_aim_distance.cpp`, `server/weapons.{h,cpp}` (`TF_DropOverride`, precache), `server/player.cpp` (`TF_DropItem`,
  `PackDeadPlayerItems`, `TF_GiveWeapon`), `client/weapon_predicting_context.cpp`, `client/tf_weapon_data.cpp`, `client/hud.cpp`, `TACTICAL_FORCE.md`,
  and the self-test files of section 7.2.

hl: `content/tactical-force/sprites/weapon_knife.txt`, `content/tactical-force/data/weapons/weapon_knife.json`, `content/tactical-force/data/weapons/weapon_devmelee.json`,
`content/tactical-force/tactical-force-cs.fgd`, `scripts/import-dev-assets.bat`, `CLAUDE.md`, `.claude/agents/*.md` (wiring blocks), the plan's
`implementation-plan.md`, evidence notes.

## 6. Contract summary (signatures to implement)

Sections 4.1 (`tf_melee`), 4.2 (`tf_weapon_anim` melee set + `CBaseWeaponContext` helpers), 4.3 (`CPlayerBaseMelee`), 4.6 (`tf_loadout` overrides,
`CBaseWeaponContext::DropOverride`, `CBasePlayerItem::TF_DropOverride`), 4.7 (`tf_player_melee`), 4.8 (`knife.h`, `CPlayerMeleeKnife`, `CKnife`).

## 7. Tests to define

All self-tests and test commands are compiled only in the test build (`#ifdef TF_DEV_TESTS`); the `TFMELEE` log lines exist in both builds.

### 7.1 New

**`client/tf_melee_selftest.cpp`, command `tf_melee_selftest`** (prints `tf_melee_selftest: N passed, M failed`):
- `TestMeleeTable`: `Count()`, `DefFor( WEAPON_KNIFE )` values (35, 48, 0.4, 0.35, sounds non-empty, paths < 64 chars), `DefFor` of a gun / -1 / 999 is
  nullptr; the dev row exists only in the test build; every `tf_melee` row has a registry row with `WeaponClass::Melee` and `meleeAnims`, and back.
- `TestMeleeStepSlash`: every branch of `Step` for P15as.1: Idle + attack + cycleReady -> Slash; not cycleReady -> None; switchDeferred -> None;
  no attack -> None; attack2 alone in P15as.1 -> None (P15as.2 replaces this case); state out of range -> Idle / None.
- `TestSlashCycleAndDamage`: `SlashCycle` Miss 0.35, Wall 0.4, Flesh 0.4, out-of-range result -> the miss cycle; `SlashDamage` 35, a Def with 0.4
  -> 1 (minimum).
- `TestBusyLeft`: Idle with slash anim 0.9 / cycle 0.2 -> 0.9 (`WholeAnimation`) and 0.2 (`SlashCycle`); Idle with nothing -> 0; Hold -> 0;
  Windup / Reverse / Thrust -> phaseLeft; negative inputs -> 0; `kSlashSwitchLock == WholeAnimation` (pins O1's assumption).
- `TestMeleeNetPack`: `PackNet` / `NetState` / `NetDeferred` / `NetLatched` round trip for every state and flag; raw 7 (bad state) -> Idle.
- `TestMeleeAnimSet`: `MeleeRoleLabel` for the 6 roles and out of range; `ResolveMelee( nullptr )` all -1 and mask all bits; a fake header with the
  6 names in a shuffled order resolves by name (not index), case-insensitive; a header missing `slash` and `holster` -> labels "slash,holster";
  `MeleeMissingLabels( 0 )` = "none".
- `TestMeleeModelsComplete`: every registry row with `meleeAnims` and an id < 59 whose v_ model is installed has all 6 sequences (`SKIP` line when not
  installed), the message names the missing ones (like `TestGrenadeModelsComplete`).
- `TestKnifeContext` (on `CClientWeaponLayerImpl`, model-less, fallback lengths): deploy -> state Idle, player next attack = draw length; a slash
  sends the slash sequence, `SlashAnimLeft` = slash length, next primary = 0.35 s (client miss prediction); a held attack after 0.35 s slashes again,
  before it does not; `BusyAnimLeft` > 0 during the slash and 0 after it ends; `SetSwitchDeferred( true )` blocks the next slash; `Holster` resets to
  Idle and clears the flag; `WriteNetExtra` / `ReadNetExtra` round trip; `PlaysEmptySound` false and `s_emptySoundsPlayed` unchanged after attacks;
  `IsUseable` true; `CanChamberRound` false; `GetSpeedPenalty` 0; `IsDroppable` false; `DropOverride` NotDroppable; the dev melee context
  `IsDroppable` true.
- `TestMeleeExemptions`: `tf_accuracy::GetProfile( WEAPON_KNIFE )` nullptr; `tf_rate_of_fire::RangeFor( WEAPON_KNIFE )` none; registry row
  `namedAnims` / `grenadeAnims` / `shotgunAnims` false and `meleeAnims` true (never two sets); `tf_player_anim::ForClass( Melee )` has no reload pose;
  `HidesCrosshair( Melee )` false; `kAutoSelectWeight` differs from every gun / grenade / C4 iWeight in `ItemInfoArray` (no same-weight category
  collision in `GetNextBestWeapon`).

**`client/tf_weapons_selftest.cpp`, new functions:**
- `TestDropOverride`: `CanDropItem` for the 3 overrides x slots 0-4 and unknown; `DropsOnDeath` (Droppable melee -> true, order 1; NotDroppable ->
  false; SlotRule -> the slot rule); override-aware `ChooseDeathDrops`: {knife(NotDroppable), primary, secondary} -> [primary, secondary];
  {dev melee(Droppable), primary} -> [primary, dev melee]; nullptr overrides = the old result; override-aware `DecideGive` with a NotDroppable /
  Droppable occupant in a full Melee slot -> RemoveThenGive / DropThenGive.

**`server/tf_melee_test.cpp`, command `tf_test_melee <client#> <stage> [arg]`** (prints `TFMELEETEST <single-player|multiplayer> <stage>: ok|FAIL <why>`),
run on the active rules class, so the same stages run in SP (`+map`) and MP (listen server `+maxplayers 4`):
- `setup [gun]`: strip, give the knife (and the gun: default the AK-47), select the knife at once.
- `target <npc|bot|breakable> <dist_u> [offset_u]`: puts a target in front of the player's eye at `dist` (and `offset` to the side for the hull
  near-miss) and faces it (NPC: a test human NPC; bot: MP only; breakable: a `func_breakable` box with known health).
- `slash`: forces IN_ATTACK for one command (the `m_iTfDevForceButtons` helper), reports result, damage, target health before / after, cycle.
- `hold <seconds>`: forces IN_ATTACK held, reports the number of slashes and the gaps (0.4 on hits, 0.35 on misses, +-1 frame).
- `switchlock`: slash, request the gun with `SelectItem` (Holster), asserts a `defer`, no new slash while deferred, the switch completes after the
  slash animation (O1) and the gun is in hand.
- `drop`: G (`DropPlayerItem( NULL )`) with the knife in hand while carrying the gun: nothing dropped, the knife still in hand, the gun still carried.
- `deathdrop`: MP: kill the player carrying the knife and the gun: one box (the gun), no knife box; SP: nothing dropped. With `weapon_devmelee`
  instead: G drops it in a box; the death drop drops it after the gun.
- `give`: `give knife` twice: the second replaces the first (RemoveThenGive), one knife carried, HUD slot 3.
- `edge`: slashes a corpse, a floor weapon, the air underwater and on a ladder and in the air (no crash, no damage to what cannot take it); strips the
  player mid-slash (no damage after the strip).

### 7.2 Existing tests that change (confirmed: Q9 and the routine "a new weapon adds its row")

| Test (file) | Change | Why |
|---|---|---|
| `TestChamberRule` (`client/tf_weapons_selftest.cpp`) | adds the knife and dev melee contexts; the exception rule gains `tf_melee::DefFor( id ) != nullptr`; count 9 -> 11 | Q9: melee is exempt like the grenades |
| `TestRateOfFireTable`, P13m source test, P14p empty test (`tf_weapons_selftest.cpp`), `TestHoldExtRegistry` (`tf_player_anim_selftest.cpp`, literal row "knife") | the knife (and dev melee) contexts / rows join "one context per registry weapon" | a new weapon adds itself (the self-check demands it) |
| `tf_trigger_selftest.cpp` registry checks (`Count() == 24`, two places) | 24 -> 26 in the test build (knife + dev melee) | registry row count |
| `TestBackWeapon` / `tf_weapon_data.cpp` guard | `Melee` joins the classes without a back row | Q15 (b) |
| sustained-accuracy rule test (if it enumerates weapons) | melee exempt like the grenades | Q9 |

No other existing assertion changes. Not BLOCKED: these are covered by the human's Q9 answer and by the standing "new weapon adds its row" rule.

### 7.3 Evidence runs (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. `tf_melee_selftest`, `tf_weapons_selftest`, `tf_weapon_anim_selftest`, `tf_grenade_selftest`, `tf_trigger_selftest`, `tf_player_anim_selftest`,
   `tf_loadout_selftest` all pass.
2. **SP** (`+map fy_dust_c11`): `tf_test_melee` stages `setup`, `target npc 40`, `slash` (35, flesh), `target npc 40 20` (hull near-miss hit),
   `target breakable 40`, `slash` against a wall (wall sound, decal screenshot), `hold 2`, `switchlock`, `drop`, `deathdrop`, `give`, `edge`.
3. **MP** (listen server `+maxplayers 4`, a bot): the same stages, plus `target bot 40` (a player target), `deathdrop` with the knife and a gun.
4. Screenshots: first person draw (tilt), idle, slash; third person: the knife in the right hand, and holding the AK-47 (no knife on the body).
   Ground row: standing view and close side view of `weapon_knife` lying in the world. HUD slot 3 icon.
5. Real build smoke run (`scripts\build-game.bat x64`): SP and MP, the knife drawn (`give weapon_knife` with `sv_cheats 1`), a slash at a wall and at
   an NPC, the `TFMELEE` lines in the log, no `Host_Error`.

## 8. Wiring rules to add (CLAUDE.md "Conventions" and the three agent wiring blocks, kept identical)

- **Melee animation set (every melee weapon, P15as):** a melee weapon does not use the gun, grenade or shotgun sets. Its v_ model holds exactly these
  **6** sequences, found by name, never by index: `idle`, `slash`, `draw`, `stab_start`, `stab_release`, `holster` (no `_empty` variants, no
  `draw_initial`, no reload). Its registry row sets `<W>_MELEE_ANIMS true` (the other three set columns false), `DefaultDeploy` takes
  `tf_weapon_anim::kFromMeleeSet`, the fallback lengths are `FallbackMeleeAnimLength` constants used only when the model cannot be read, and
  `TestMeleeModelsComplete` fails if the installed v_ model misses one. Its p_ model has only `idle`. Decided by the human 2026-12-09.
- **New melee weapon (P15as):** a melee weapon is a context deriving from `CPlayerBaseMelee` (`game_shared/weapons/tf_melee_weapon.h`), which
  carries the droppable property (constructor argument `<W>_DROPPABLE`; the knife is not droppable) and the slash / stab behaviour; one header with
  its constants, one row in `tf_melee::Table`, a registry row (`WeaponClass::Melee`), HUD slot 3 (`iSlot 2`), the catalogue row in the Melee slot, a
  ground row (no back row), `call :skin <code>`, and the FGD where CS has an entity for it. It is exempt from the sustained-accuracy, rate-of-fire and
  chamber rules (`<W>_CHAMBER false`). The knife (`weapon_knife`, code `knife`) is the first.

## 9. Done when

Fork PR merged and tagged; hl PR bumps the gitlink; the test build and the real build compile cleanly (x64); every self-test of 7.1 and 7.2 passes;
the SP and MP evidence of 7.3 is attached (logs, screenshots judged against the reference: the knife in the right hand, the ground row); the real-build
smoke run is clean; FGD (CRLF kept), import script, data files, `TACTICAL_FORCE.md`, CLAUDE.md and the wiring blocks updated; conventions met.
