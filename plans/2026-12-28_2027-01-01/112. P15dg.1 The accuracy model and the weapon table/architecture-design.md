# Architecture design - 112. P15dg.1 The accuracy model and the weapon table

- **Task:** 112, P15dg.1 (feature row to be added by the product-owner). Source: `../weapon-accuracy-p15dg/requirement.md` (items 1-9 of the
  human, 2027-01-02; readings R1-R10; open questions Q1-Q4).
- **Depends on:** 109, 110, 111 (**waits for P15df to merge**: P15df is still in progress in `D:/big-projects/p15df-hl`, branch
  `features/p15df2-ar10-bare`; this task branches from the `tf-base-N` tag P15df.3 produces because `OpticFor` needs the 16x item and the
  AR-10 / Dragunov rows assume them bare. P15df: `tf_weapon_attach::ItemId::Scope16x`, `kItemScopes` with `zoomFov2`, the bare AR-10 and Dragunov,
  `kZoomTierMounts`). Start from the `tf-base-N` tag P15df.3 produced.
- **Followed by:** 113 (player guns use it), 114 (NPCs use it, Part A deleted), 115 (acceptance, documents).
- **Code read (PrimeXT `tf-base-517`):** `game_shared/weapons/tf_accuracy.{h,cpp}`, `tf_scope.{h,cpp}`, `tf_gun_weapon.{h,cpp}`,
  `tf_pellets.h`, `tf_speed.h`, the weapon headers (`ak47.h`, `ar10.h`, `dragunov.h`, `famas_g2.h`, `scout.h`, `m3.h`, `xm1014.h`, `serbu.h`),
  `client/tf_accuracy_selftest.cpp`, `client/scope_selftest.cpp`, `client/crosshair_math.h`, the P15df designs 109-111.
- **Repos:** PrimeXT `tf/p15dg1-accuracy-model` from the latest `tf-base-N`, tag `tf-base-N+1`; hl `features/p15dg1-accuracy-model` (plans,
  gitlink). No mainui, engine or content change.

## Goal

The new accuracy model (one percentage per gun instance) and the human's weapon table exist as pure shared code with self-tests; **nothing in
the game uses them yet** (behaviour-neutral task, so the switch in 113 is reviewed against a tested model).

## Design

### 1. The rule, exactly (`game_shared/weapons/tf_accuracy.{h,cpp}`, new section "P15dg", added beside the old code)

Per gun type (`WeaponAccuracy`): `maxAccuracy`, `minAccuracy` (percent), `drop` (points per shot), `burstDrop` (points per round fired in the
Burst trigger mode; equal to `drop` unless the weapon names one: the FAMAS 4), `restoreTime` (seconds per point, **a per-weapon value of the
table**, human 2027-01-02: handguns will be faster than 0.15 s; the model only ever reads the row's value, `kDefaultRestoreTime` is just the
default argument of `MakeWeaponAccuracy`).

Per gun instance (`AccuracyState`): `deficit` (points below the cap, >= 0, quantised to 0.01), `crouchIdle` (seconds crouched, still, on the
ground and not firing; capped at `kCrouchIdleCap` 10), and the recoil-only `shots` / `age` (R8; the P10a shots-fired decay 0.4 s / 0.0225 s,
cap 15, and the time since the last shot, capped at `kAgeCap`).

Per shot context: the optic (`Optic { maxBonus, dropCut }`, `kNoOptic` = { 0, 0 }), `zoomed` (the player's FOV is a zoomed one and the gun has
a scope), the movement (`Movement`, unchanged struct).

- **Cap** = min( 100, max + ( zoomed ? optic.maxBonus : 0 )).
- **Deficit floor** = 0 while ducking, `kStandingMargin` 5 otherwise (R2). Every `Advance` and every `ConsumeShot` first raises the deficit to
  the floor, and lowers it to `Cap - min` (the value never sits below min, R1).
- **Current** = max( min, Cap - deficit ).
- **Movement penalty** (R5): not on the ground 40; on the ground, speed2D < `kStillSpeed` 10: 0; speed2D <= `tf_speed::kRunThreshold` 75: 5;
  above: 20.
- **Shot accuracy** = max( 0, Current - penalty ). **Spread** = `kAccuracyRefSpread` x ( 1 - shot accuracy / 100 ) (0.25 at 0 %).
- **ConsumeShot:** spread from the shot accuracy; then `deficit += ( burstMode ? burstDrop : drop ) x ( 1 - optic.dropCut )` when zoomed
  (no cut unzoomed), clamped to `Cap - min`, quantised; `crouchIdle = 0`; recoil `shots = min( effective + 1, 15 )`, `age = 0`. The penalty
  never changes the deficit (item 7).
- **Advance( dt, readySeconds ):** (1) `crouchIdle += dt` while on the ground, ducking and speed2D < 10, else 0; (2) clamp the deficit to
  [floor, Cap - min]; (3) not still (speed2D >= 10 or in the air): stop (the restore pauses, R3); (4) `ready = clamp( readySeconds, 0, dt )`;
  `fast = ducking ? min( ready, max( 0, crouchIdle - 1.0 )) : 0`, `slow = ready - fast` (both are the end of the step, the slow part first);
  (5) slow: while deficit > 5, `deficit = max( 5, deficit - slow / restoreTime )`; (6) fast: `deficit = max( 0, deficit - fast /
  ( restoreTime x 0.8 ))`; (7) quantise; `age += dt` (capped).
  Splitting a step in any number of smaller steps gives the same result within one quantum (R4, R10: server per frame, client per command).
- **ReadySeconds( nextAttackAfterStep, dt, burstRunning )** = burstRunning ? 0 : clamp( -nextAttackAfterStep, 0, dt ): the caller passes the
  gun's `m_flNextPrimaryAttack` after this step's countdown (R4).
- **RecoveredPercent** (for bots, task 113): reach = Cap - floor; reach <= min: 100; else 100 x ( Current - min ) / ( reach - min ), clamped
  to [0, 100]. 100 = back at the best value the bot's stance can reach.
- **MarkRested:** deficit 0, crouchIdle 0, shots 0, age `kAgeCap` (R6: a newly obtained instance).

### 2. The weapon table (`kWeaponAccuracy` in `tf_accuracy.cpp`, accessor `AccuracyFor`)

One row per gun, built from header constants. Every gun header gets (requirement item 8, final; the restore time per row):

```
#define <W>_MAX_ACCURACY		97.0f	// P15dg [human 2027-01-02]
#define <W>_MIN_ACCURACY		82.0f
#define <W>_ACCURACY_DROP		4.0f	// points per shot
#define <W>_ACCURACY_RESTORE_TIME	0.15f	// s per point
#define FAMASG2_ACCURACY_BURST_DROP	4.0f	// FAMAS only: per round in Burst
```

Five headers already use two of these names for the P12u sustained values (`AK47_`, `AR10_`, `DRAGUNOV_`, `FAMASG2_`, `SCOUT_` `_MIN_ACCURACY`,
`_ACCURACY_DROP`, `_ACCURACY_STABLE_TIME`, `FAMASG2_ACCURACY_BURST_DROP`). This task **renames the old ones** to `<W>_SUSTAINED_MIN`,
`<W>_SUSTAINED_DROP`, `<W>_SUSTAINED_STABLE_TIME`, `FAMASG2_SUSTAINED_BURST_DROP` (same values; their users `SetSustainedAccuracy` in the five
constructors and `kSustainedRegistry` follow), so the final names are free. Behaviour unchanged. Task 114 deletes the `_SUSTAINED_` ones.

Rows (final, human 2027-01-03; weapon id: max / min / drop / restore s per point): USP 99/85/1/0.10, Glock 18 99/85/1/0.10, Beretta M9
99/85/1/0.10, Five-seveN 99/86/1/0.10, P228 99/84/1.5/0.10, Desert Eagle 99/80/1.5/0.12, Colt Python 100/80/1.5/0.12; MP5 93/76/3, MP7 93/76/3,
UMP-45 92/72/3, TMP 92/71/3, P90 91/70/2, MAC-10 90/68/4; AUG A3 90/80/2, M4A1 90/80/2, AK-47 88/74/4, Galil 87/70/3, SG 552 85/80/2, FAMAS
85/76/2 (Burst 4 per round); AWP 98/55/10, Scout 98/55/8, AR-10 88/65/5, Dragunov 88/65/5 (both bare after P15df.2 / P15df.3, they take the
three optics), M3 / XM1014 / Serbu 95/85/3; every SMG, rifle, sniper and shotgun row restores at 0.15. Drops are floats (1.5). No row: the C4, grenades, knife, shield, tools, dev weapons (`AccuracyFor` returns nullptr:
no spread, no crosshair model, as `GetProfile` today).

### 3. Optics (`tf_scope`)

- `ItemScopeDef` gains `tf_accuracy::Optic accuracy` (appended): ACOG { 10, 0.20 }, 8x { 15, 0.30 }, 16x { 20, 0.40 } (item 6; every zoom level
  of the 16x, R9).
- `constexpr tf_accuracy::Optic kOwnScopeOptic = { 10.0f, 0.20f }`: a gun with a scope row of its own (only the test-build meter, which fires
  no bullet; kept so `OpticFor` is total).
- `tf_accuracy::Optic OpticFor( int weaponId, tf_weapon_attach::ItemId item )`: own row -> `kOwnScopeOptic`; else the item's row; else
  `kNoOptic`.
- Nothing else in `tf_scope` changes in this task (`AccuracyModeFor`, `TierFollowsZoom`, `kZoomTierMounts` are removed in 113).

### 4. Shotgun patterns (`tf_accuracy`)

`struct ShotgunPattern { int weaponId; float cone; CrosshairParams crosshair; }` rows M3 (`M3_CONE`, the M3 range crosshair), XM1014
(`XM1014_CONE`, its crosshair), Serbu (`SERBU_CONE`, its crosshair); `const ShotgunPattern *PatternFor( int weaponId )` (nullptr for every
other gun). The values are today's Fixed-profile values (standing column, R7). `tf_pellets.h` gains
`inline uint32_t AimSeed( uint32_t seed, int part )` = seed + 1000 + part (part 1..4: x1, x2, y1, y2; clear of the pellet seeds, at most
12 pellets x 4 = 48, and of `tf_recoil::KickSeed`).

## Database changes

None.

## API changes

None (no HTTP API; no network message or field changes in this task).

## Environment variables

None.

## Tests to define

All in the test build (`#ifdef TF_DEV_TESTS`), run by the existing console self-test commands (`tf_accuracy_selftest`, `tf_scope_selftest`);
pure, no map needed.

`client/tf_accuracy_selftest.cpp` (new functions, registered in the file's runner):
- `TestWeaponAccuracyTable`: every row equals the requirement's table (26 guns, the final table of 2027-01-03, **each row's own restore
  time**: handguns 0.10 / 0.12, every other row 0.15; the fractional drops 1.5 exactly), FAMAS burst 4, every other row burst == drop;
  every row has drop > 0 and min < max (no gun keeps its accuracy; the sniper rule holds by construction); `AccuracyFor` is nullptr for the
  C4, the knife, the ballistic shield, every grenade and the dev weapons.
- `TestWeaponAccuracyCoversGuns`: every `tf_weapon_registry` row of class Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle, SubmachineGun
  has an `AccuracyFor` row (fails for a new gun without one; the convention of task 115).
- `TestMakeWeaponAccuracy`: clamps (max to [0, 100], min to [0, max], drop and burstDrop to [0, 100], burstDrop < 0 -> drop, restoreTime
  below 0.01 -> 0.01).
- `TestAccuracyCap`: no optic / unzoomed = max; ACOG zoomed AWP 100 (108 capped), M4A1 + ACOG 100, M4A1 + 8x 100, SG 552 + ACOG 95, AR-10
  + 16x 100, AR-10 + ACOG 98; an optic unzoomed adds nothing.
- `TestAccuracyShotSequence` (crouched and idle unless said): AWP bare 98, 88, 78, 68, 58, 55, 55; AWP standing 93, 83, 73, 63, 55; AWP +
  ACOG zoomed 100, 92, 84, 76, 68, 60, 55; AWP + 8x zoomed drop 7 (100, 93, 86); AWP + 16x zoomed drop 6; the human's fixture (max 75,
  min 55, drop 10, ACOG zoomed) 85, 77, 69, 61, 55; the same gun unzoomed has no drop cut.
- `TestAccuracyMovementPenalty`: speed 0 and 9.9 -> 0; 10 and 75 -> 5; 75.1 and 250 -> 20; in the air (any speed) -> 40; a shot's accuracy
  never below 0 (Current 30 in the air -> 0 %, spread 0.25); the penalty leaves the deficit as it was before the drop.
- `TestAccuracyRestore` (also the USP row, restore 0.10 s: the rate follows the row, crouched idle 0.08 s; the Desert Eagle 0.12 / 0.096): AWP standing after one shot (deficit 15): readySeconds 0 for 1.45 s -> unchanged; then 1.5 s still and ready ->
  deficit 5 (93) and no lower after 5 s more; crouched from deficit 15: 1.0 s -> 8.33 (89.67 %), 2.0 s -> 0 (98 %); a rested standing gun
  crouched: 93 for 1.0 s, 98 at 1.6 s; moving (10 u/s) or in the air: no restore and crouchIdle 0; a shot sets crouchIdle 0; one step of
  2.0 s equals 200 steps of 0.01 s within 0.02 points (partition independence), the same with the ready edge inside the step.
- `TestAccuracyStanceAndZoomClamp`: a crouched rested gun (deficit 0) standing up -> deficit 5 at once; zooming in raises Current by the
  bonus at once; unzooming after zoomed shots clamps the deficit to Cap - min (Current = min).
- `TestAccuracyBurst`: FAMAS Burst from standing rested: 80, 76, 76 (4 per round, floor 76); from crouched rested: 85, 81, 77; Semi and
  Full-Auto drop 2. A 1.5-point drop (P228) accumulates exactly (quantum 0.01).
- `TestRecoveredPercent`: 100 at the stance's best value, 0 at min, linear between; 100 when reach <= min (SG 552 standing).
- `TestReadySeconds`: next 0.5 after the step -> 0; next -0.02 with dt 0.05 -> 0.02; next -1 -> dt; burst running -> 0.
- `TestSpreadForPercent`: 100 -> 0, 0 -> 0.25, 85 -> 0.0375, 93 -> 0.0175; below 0 and above 100 clamped.
- `TestShotgunPatterns`: M3 0.0675, XM1014 0.0725, Serbu = M3; each crosshair row is a valid Range row (`SanitizeGapModel` keeps it);
  `PatternFor` is nullptr for a rifle; `tf_pellets::AimSeed` is distinct from every pellet seed of 12 pellets and from `KickSeed`.

`client/scope_selftest.cpp`:
- `TestOpticAccuracy`: `ItemScope( Acog ).accuracy` 10 / 0.20, 8x 15 / 0.30, 16x 20 / 0.40; `OpticFor( own-row weapon, any )` =
  `kOwnScopeOptic`; `OpticFor( M4A1, None )` = `kNoOptic`; `OpticFor( AWP, Scope16x )` = the 16x row.

### Existing tests that must change

None: the task is additive; the five renamed sustained constants keep their values and the existing checks that name them are updated by the
rename only (`TestSustained`, `TestAK47Sustained`, `TestScoutSustained`, `TestDragunovSustained`, `TestSustainedContext`: identifier
rename, same expectations). Ready.

## Files to create/change

- `game_shared/weapons/tf_accuracy.h`, `tf_accuracy.cpp` (P15dg section, table, shotgun patterns)
- `game_shared/weapons/tf_scope.h`, `tf_scope.cpp` (`ItemScopeDef::accuracy`, `kOwnScopeOptic`, `OpticFor`)
- `game_shared/weapons/tf_pellets.h` (`AimSeed`)
- the 26 gun headers (`hk_usp.h`, `glock18.h`, `beretta_m9.h`, `fiveseven.h`, `p228.h`, `deagle.h`, `colt_python.h`, `mp5.h`, `mp7.h`,
  `ump45.h`, `tmp.h`, `mac10.h`, `p90.h`, `m4a1.h`, `sg552.h`, `aug_a3.h`, `famas_g2.h`, `galil.h`, `ak47.h`, `awp.h`, `scout.h`, `ar10.h`,
  `dragunov.h`, `m3.h`, `xm1014.h`, `serbu.h`): the four constants (final values)
- `ak47.cpp`, `ar10.cpp`, `dragunov.cpp`, `famas_g2.cpp`, `scout.cpp` (the renamed sustained constants)
- `client/tf_accuracy_selftest.cpp`, `client/scope_selftest.cpp`, `client/tf_trigger_selftest.cpp` (rename only)

## Contract

```cpp
namespace tf_accuracy
{
// ---- P15dg: one accuracy percentage per gun instance ----
constexpr float kDefaultRestoreTime = 0.15f;	// s per point: only the default of MakeWeaponAccuracy; the model reads WeaponAccuracy::restoreTime (per gun)
constexpr float kStandingMargin = 5.0f;		// points: standing restores only up to max - 5
constexpr float kCrouchIdleTime = 1.0f;		// s crouched, still, not firing before the fast restore to max
constexpr float kCrouchIdleCap = 10.0f;		// s (network range)
constexpr float kWalkPenalty = 5.0f, kRunPenalty = 20.0f, kAirPenalty = 40.0f;	// points, on the shot only
// kCrouchRecoveryFactor 0.8, kStillSpeed 10, kAccuracyRefSpread 0.25, kAgeCap: kept

struct WeaponAccuracy { float maxAccuracy; float minAccuracy; float drop; float burstDrop; float restoreTime; };
struct Optic { float maxBonus; float dropCut; };	// points, fraction 0..1
constexpr Optic kNoOptic = { 0.0f, 0.0f };
struct AccuracyState { float deficit = 0.0f; float crouchIdle = 0.0f; int shots = 0; float age = kAgeCap; };
enum class MoveClass { Still, Walk, Run, Air };

WeaponAccuracy MakeWeaponAccuracy( float maxAccuracy, float minAccuracy, float drop, float restoreTime = kDefaultRestoreTime, float burstDrop = -1.0f );
const WeaponAccuracy *AccuracyFor( int weaponId );	// nullptr = not a gun that fires with a spread
float Cap( const WeaponAccuracy &w, const Optic &o, bool zoomed );
float DeficitFloor( const Movement &mv );		// 0 ducking, kStandingMargin otherwise
float Current( const WeaponAccuracy &w, const Optic &o, bool zoomed, const AccuracyState &s, const Movement &mv );
MoveClass ClassOf( const Movement &mv );
const char *MoveClassName( MoveClass c );		// "still" | "walk" | "run" | "air"
float MovementPenalty( const Movement &mv );
float ShotAccuracy( const WeaponAccuracy &w, const Optic &o, bool zoomed, const AccuracyState &s, const Movement &mv );
float SpreadForPercent( float percent );		// kAccuracyRefSpread * ( 1 - clamp( percent, 0, 100 ) / 100 )
float NextShotSpread( const WeaponAccuracy &w, const Optic &o, bool zoomed, const AccuracyState &s, const Movement &mv );
float ConsumeAccuracyShot( const WeaponAccuracy &w, const Optic &o, bool zoomed, bool burstMode, AccuracyState &s, const Movement &mv );	// returns the spread
void AdvanceAccuracy( const WeaponAccuracy &w, const Optic &o, bool zoomed, AccuracyState &s, float dt, const Movement &mv, float readySeconds );
float ReadySeconds( float nextAttackAfterStep, float dt, bool burstRunning );
float RecoveredPercent( const WeaponAccuracy &w, const Optic &o, bool zoomed, const AccuracyState &s, const Movement &mv );
void MarkRested( AccuracyState &s );
float QuantizePercent( float points );			// 0.01
int RecoilShots( const AccuracyState &s );		// the shots-fired count after the P10a decay (the Counter-Strike kick input)

struct ShotgunPattern { int weaponId; float cone; CrosshairParams crosshair; };
const ShotgunPattern *PatternFor( int weaponId );
}

namespace tf_scope
{
constexpr tf_accuracy::Optic kOwnScopeOptic = { 10.0f, 0.20f };
tf_accuracy::Optic OpticFor( int weaponId, tf_weapon_attach::ItemId item );
}

namespace tf_pellets { inline uint32_t AimSeed( uint32_t seed, int part ); }
```

## Evidence

Test build: `tf_accuracy_selftest` and `tf_scope_selftest` print PASS for every new check (console log in the PR). Real build: a clean build
and `scripts\smoke-map.bat` on one map (behaviour-neutral task).

## Done when

The new functions and table exist with the contract above; every new self-test passes and every existing one still passes; the real and test
builds are clean; the smoke run has no `Host_Error`; PrimeXT PR merged and tagged, hl gitlink bumped.
