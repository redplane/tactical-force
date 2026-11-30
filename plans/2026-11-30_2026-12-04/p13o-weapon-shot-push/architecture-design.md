# P13o — A shot pushes a weapon lying on the ground: architecture design

- **Task:** P13o (`plans/2026-11-30_2026-12-04/p13o-weapon-shot-push/`). Given directly by the human (relayed by the coordinator,
  2026-11-30). No product-owner pass. `description.txt` is a DRAFT (P13i precedent).
- **Feature ID:** none yet (suggested F13.10).
- **Depends on:** P11d (`weaponbox`, drop), P12e and P12m (`armoury_entity`, quantity 1, no respawn). It touches no file P13i changes,
  but it lands after P13i: fork branch `tf/p13o-weapon-shot-push` from the latest `tf-base-N` (`tf-base-60` if P13i is merged,
  else `tf-base-59`), tag `tf-base-N+1`; hl branch `features/p13o-weapon-shot-push`.
- **Status:** **ready**, with the defaults of section 6. It changes no existing test. The open questions below have recorded defaults;
  the developer can start once the human confirms the design (or answers a question differently).
- **Author:** architect agent, 2026-11-30. No production code. Sources: fork `game/primext` at `tf-base-59` (`19b616a`), engine
  `engine/xash3d-fwgs` (read only), the plugin `weaponphys.sma` (read in full, as untrusted reference; nothing is copied), and the
  `w_` models under `dist\x64\tactical-force\models\weapons` (headers read with a script).

## 0. Open questions for the human (each has a default; the design uses the default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | How far is "not too far"? | One shot never slides an item more than about **43 u** (about 1.1 m) after the last hit: max speed 200 u/s, friction 4/s. A pistol round slides it about 14 u, an SMG round 6 to 9 u, the AWP, the Dragunov or a close M3 pull the full 43 u. See the table in 6.2. |
| Q2 | Is a weapon on the floor cover? Does it stop the bullet? | **No.** The bullet pushes the item and still hits what is behind it or under it (the floor, a player). The plugin stops the bullet at the item; that would make dropped weapons a shield. |
| Q3 | Can sustained fire herd an item across the map? | **Yes, while you keep hitting it** (the speed is capped at 200 u/s, it never accumulates beyond). There is no leash. Option: a leash, the item never moves more than N units (for example 128) from where it last came to rest or spawned. |
| Q4 | Which items? | `weaponbox` (dropped weapons) and `armoury_entity` (map weapons). Not the ammo boxes (`ammo_*`), not `item_*`, not `func_pushable`. |
| Q5 | Sparks and a metal "tink" at the hit point? | **Yes**: `TE_SPARKS` at the hit point and `debris/metal6.wav` (volume 0.5, static attenuation), as the plugin. A wall bump plays `items/weapondrop1.wav` (volume 0.25). Both sounds are in the dev install `D:\Games\valve\sound` (read through `-rodir`); nothing is committed. |
| Q6 | Explosions push items (plugin `damage_item`)? | **Out of scope**: Tactical Force has no explosive weapon yet. The pure module exposes the push so a later grenade task can reuse it. |
| Q7 | The plugin throws a dropped weapon about 200 u forward (`fw_SetModel`). | **Not ported.** P11d already throws the box at 400 u/s along the look direction; adding the plugin's throw would double it. No conflict otherwise. |
| Q8 | The plugin tilts a weapon to lie flat on a sloped floor (`SetWeaponLieAngles`). | **Not ported** (separate visual task if wanted). The push only changes yaw (a small spin, 6.1). |

## 1. Goal

When a hitscan shot crosses a weapon lying on the ground, the server pushes it along the shot's horizontal direction with a speed from the
bullet's damage, capped, and the item slides on the floor with friction to a stop a short distance away.

## 2. Findings

### 2.1 How the items work today

| | `weaponbox` (P11d, `server/weapons.cpp:1044`) | `armoury_entity` (P12e/P12m, `server/entities/armoury_entity.cpp`) |
|---|---|---|
| movetype / solid | `MOVETYPE_TOSS`, `SOLID_TRIGGER` | `MOVETYPE_TOSS`, `SOLID_TRIGGER` |
| size | zero (`UTIL_SetSize( 0, 0 )`); `SetObjectCollisionBox` gives absmin/absmax ±16 × 0..16 | ±16 × 0..16 |
| model | the packed weapon's `w_` model (`SetModelOfContents`) | the item's `w_` model |
| touch / pickup | `CWeaponBox::Touch`: only when `FL_ONGROUND`, only live players, P11d slot rule | `ArmouryTouch`: live players, P12e/P12m rules, then `Hide()` (`EF_NODRAW`, `SOLID_NOT`, no touch) |
| think | MP only: `Kill` after `tf_weapon_staytime` | none |
| respawn | none | none (P12m: one take uses it up; a map restart re-creates it from the BSP) |
| origin | rests on the floor | rests on the floor (mins z = 0) |

Dropped: `TF_DropWeaponInBox` (`server/player.cpp:4954`) creates the box at the player plus 10 u forward with velocity `forward * 400`,
pitch and roll 0.

### 2.2 Bullets cannot hit them today

- The TF weapons fire through `CServerWeaponLayerImpl::FireBullets` (`server/server_weapon_layer_impl.cpp:138`): one
  `UTIL_TraceLine( dont_ignore_monsters )` per pellet, then `TraceAttack` on `tr.pHit` with `tf_ballistics::DamageAtDistance`, then the
  texture sound and the decal. The M3 fires its 6 pellets in one call (`M3_PELLETS`), seeded per pellet (`tf_pellets::Seed`).
- The engine never clips a trace against a `SOLID_TRIGGER` entity: triggers are linked in `trigger_edicts`, and `SV_ClipToLinks` walks
  only `solid_edicts` (`engine/server/sv_world.c:681`, `:1189`; `SV_ClipToEntity` even raises "trigger in clipping list"). So a bullet
  passes through every dropped weapon and armoury and hits the floor under it. `TraceAttack` on the item is never called.
- This is why the plugin hooks `TraceLine` and searches a 20 u sphere at the end point, then re-traces the item's model. We do not need a
  trace hook: the server layer owns the bullet loop, so it can test the bullet segment against the items itself (4.2).
- Engine `TRACE_MODEL` with the point hull uses the studio hitboxes. The `w_` models have 1 hitbox (3 for the AWP and the Dragunov), but
  one Dragunov hitbox spans 78 u and the boxes are in bone space of third-party assets. The design therefore uses a fixed, small,
  axis-aligned shot box around the item origin (pure, testable, asset-independent), not the hitboxes (risk R3).

### 2.3 A plain velocity push does not slide on the floor today

`SV_Physics_Toss` is game code in PrimeXT (`server/physic.cpp:1952`, called for `MOVETYPE_TOSS` and `MOVETYPE_BOUNCE`). For a grounded
`MOVETYPE_TOSS` entity with a horizontal velocity: gravity is added, the move trace hits the floor at once, and the "stop if on ground"
branch zeroes the velocity because the movetype is not `MOVETYPE_BOUNCE` (`:2080`). So the item moves a fraction of a unit and stops.

The plugin switches the items to `MOVETYPE_BOUNCE`. With `friction` 0 that is a perfectly elastic bounce, horizontal speed is never
reduced on the floor, and the plugin's only brake is `velocity *= 0.4` in its touch hook, which runs on every floor contact, so the
distance depends on the server frame rate. Nothing caps the push. We do neither: the items stay `MOVETYPE_TOSS` and get an explicit
ground slide with player-style friction (4.3), frame-rate independent, so at rest and in the air nothing changes.

### 2.4 Multiplayer and prediction

- The push is server-only and authoritative. The client weapon prediction does not predict it (the shooter sees the item move one round
  trip later), which is fine for a cosmetic, slow object.
- Clients interpolate `MOVETYPE_TOSS` entities (`CL_EntityCustomLerp` returns true for it, `engine/client/cl_frame.c:144`), so the slide
  is smooth on a second client. Origin and angles already travel in the entity delta; no delta, message or `delta.lst` change.
- Sounds and sparks are server messages (PVS); everyone near hears and sees them.
- Each FAMAS burst round is its own `FireBullets` call, so each is its own push (each capped; the speed cap bounds the sum).

### 2.5 Pickup and respawn

- The slide keeps `FL_ONGROUND` and the ground entity, so `CWeaponBox::Touch` (which needs `FL_ONGROUND`) still works mid-slide. The
  item is a trigger: players never block it and it never blocks players; a player still picks it up by touching it.
- A taken armoury is `EF_NODRAW` and `SOLID_NOT`: the scan skips it. A box flagged `FL_KILLME` is skipped.
- `SV_RunThink` runs before the slide in `SV_Physics_Toss`, so the box expiry think is untouched.
- Armouries do not respawn; a map restart re-creates them at their BSP origin, so a push never carries over a restart. A single-player
  save stores the pushed origin and the velocity (entvars).

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none (no user message, no delta change, no new entity class).
- **Environment variables:** none. **Server cvars** (new, `FCVAR_SERVER`, registered in `server/game.cpp` beside `tf_weapon_staytime`,
  read every shot through the pure clamps of 4.1):

| Cvar | Purpose | Default | Clamp | Example |
|---|---|---|---|---|
| `tf_item_push` | 0 disables the shot push | `1` | non-zero = on | `0` |
| `tf_item_push_scale` | push speed in u/s per point of bullet damage | `2.5` | 0..10 (NaN or negative = 0) | `2` |
| `tf_item_push_maxspeed` | cap on the push and on the item's horizontal speed (u/s) | `200` | 0..400 (NaN or negative = 0) | `150` |

Friction, stop speed, wall damping, the shot box and the spin are constants only (6.1).

## 4. Module design

### 4.1 Pure module: `game_shared/weapons/tf_item_push.{h,cpp}` (new, both DLLs through the glob; tested by the client self-test)

```cpp
namespace tf_item_push
{
// constants: section 6.1 (kSpeedPerDamage, kMaxSpeed, kFriction, kStopSpeed, kWallDamp, kGroundProbe,
// kHitHalfWidth, kHitBottom, kHitTop, kYawPerSpeed, kMaxYawSpeed, kMaxItemsPerShot, kFallbackDamage, sound names and volumes)

float ClampScale( float scale );		// NaN / <= 0 -> 0; > 10 -> 10
float ClampMaxSpeed( float speed );		// NaN / <= 0 -> 0; > 400 -> 400

// The shot box of an item lying at `origin` (axis-aligned, does not rotate with the model):
// x, y: origin +- kHitHalfWidth; z: origin.z + kHitBottom .. origin.z + kHitTop
void ShotBox( const Vector &origin, Vector &mins, Vector &maxs );

// Slab test of the segment start..end against [mins, maxs]. True and tEnter in [0, 1] when the segment enters the box
// (a start inside the box gives tEnter 0). A zero-length segment or a miss returns false.
bool SegmentHitsBox( const Vector &start, const Vector &end, const Vector &mins, const Vector &maxs, float &tEnter );

// Push speed of one shot (or one pull): min( damage * scale, maxSpeed ); damage <= 0 or scale == 0 -> 0.
float PushSpeed( float damage, float scale, float maxSpeed );

// The horizontal push vector: the horizontal part of the shot direction (NOT renormalised: a shot straight down pushes ~0),
// times speed. dir must be a unit vector; z of the result is 0.
Vector PushVector( const Vector &shotDir, float speed );

// New horizontal velocity: velocity.xy + push.xy, length clamped to maxSpeed; z of the result is 0.
Vector CombineVelocity( const Vector &velocity, const Vector &push, float maxSpeed );

// Yaw spin (deg/s) from where the shot passed: lateral = signed distance of the item centre from the shot line in the horizontal
// plane (positive = centre to the left of the shot). spin = clamp( kYawPerSpeed * speed * lateral / kHitHalfWidth, +-kMaxYawSpeed ).
float SpinFor( float speed, float lateral );
float LateralOffset( const Vector &shotStart, const Vector &shotDir, const Vector &itemOrigin );

// Ground friction, player style: control = max( speed, kStopSpeed ); newSpeed = max( 0, speed - control * friction * dt ).
float FrictionStep( float speed, float dt, float friction = kFriction, float stopSpeed = kStopSpeed );

// Analytic slide distance from speed v (continuous form of FrictionStep):
// v <= s: v^2 / ( 2 k s ); v > s: ( v - s / 2 ) / k.
float SlideDistance( float speed, float friction = kFriction, float stopSpeed = kStopSpeed );

// After a wall hit: the velocity with the into-wall component removed (backoff 1), times kWallDamp; z = 0.
Vector WallResponse( const Vector &velocity, const Vector &wallNormal );

// Per-shot accumulation (one FireBullets call): pellets that hit the same item add up to ONE push.
struct ShotHit { int key; float damage; Vector dirSum; float lateralSum; int pellets; };
struct ShotAccumulator { ShotHit hits[ kMaxItemsPerShot ]; int count; };
void Reset( ShotAccumulator &acc );
// Adds a pellet to the entry of `key` (an entity index), or opens a new one. Returns false (pellet ignored) when the table is full.
bool AddPellet( ShotAccumulator &acc, int key, float damage, const Vector &dir, float lateral );
// The resolved push of one entry: speed = PushSpeed( summed damage ); push = PushVector( normalised dirSum ); spin from the mean lateral.
struct Push { Vector velocity; float yawSpeed; };
Push Resolve( const ShotHit &hit, float scale, float maxSpeed );
}
```

### 4.2 Server glue: `server/tf_item_push_server.{h,cpp}` (new; add `"tf_item_push_server.cpp"` to the explicit list in `server/CMakeLists.txt`, beside `tf_radar.cpp`)

```cpp
namespace tf_item_push_server
{
// One per FireBullets call.
class ShotScan
{
public:
	void Begin( CBasePlayer *shooter );	// no-op when tf_item_push is 0; collects the candidates once per call:
						// UTIL_FindEntityByClassname over "weaponbox" and "armoury_entity", keeping those with
						// TF_ShotPushState() != nullptr, solid != SOLID_NOT, !(effects & EF_NODRAW), !(flags & FL_KILLME)
	// For one pellet: the nearest candidate whose ShotBox the segment start..traceEnd enters (tEnter < 1, which
	// guarantees nothing solid is in front of it). damage = the pellet damage at the item's distance. Records the hit
	// point of the first pellet per item for the sparks.
	void TestPellet( const Vector &start, const Vector &traceEnd, const Vector &dir, float distance, int bulletType, int legacyDamage );
	void Apply( void );			// one push per item hit (4.1 Resolve), then sound, sparks, log
private:
	EHANDLE m_candidates[ 64 ]; int m_numCandidates = 0;	// more than 64 visible items: the rest are skipped this shot (logged once)
	tf_item_push::ShotAccumulator m_acc; Vector m_firstHit[ tf_item_push::kMaxItemsPerShot ];
	bool m_enabled = false;
};

// Applies one resolved push to an item (also used by the dev command).
void ApplyPush( CBaseEntity *item, const tf_item_push::Push &push, const Vector &hitPoint, bool effects );
}
```

- **Damage for an item:** `bulletDef ? DamageAtDistance( *bulletDef, tEnter * distance ) : ( legacyDamage ? legacyDamage : kFallbackDamage )`.
- **ApplyPush:** `v = CombineVelocity( item velocity, push.velocity, maxSpeed )`; if the item is on the ground, `z = 0` (no hop), else
  keep the current z; set the velocity; `avelocity.y = push.yawSpeed` when non-zero; record the slide start (origin, time) in the item's
  `SlideState`; `UTIL_Sparks( hitPoint )`; `EMIT_SOUND( item, CHAN_ITEM, "debris/metal6.wav", 0.5, ATTN_STATIC )`; log
  `TFPUSH hit item=%s#%d by=%d pellets=%d damage=%.0f speed=%.0f->%.0f yaw=%.0f` (`at_aiconsole`).
- **Hook in `CServerWeaponLayerImpl::FireBullets`:** `ShotScan scan; scan.Begin( player );` before the pellet loop; after each pellet's
  trace (whether or not `tr.flFraction == 1`), `scan.TestPellet( origin, tr.vecEndPos, vecDir, distance, bulletType, damage );` after the
  loop, `scan.Apply();` (after `ApplyMultiDamage`). The bullet's own trace, damage, sound and decal are unchanged (Q2).
- **Precache:** `world.cpp` (beside `items/gunpickup2.wav`): `PRECACHE_SOUND( "debris/metal6.wav" )` and
  `PRECACHE_SOUND( "items/weapondrop1.wav" )`. A missing file only logs, like the other dev-asset sounds.

### 4.3 The slide: `server/physic.cpp`, `server/cbase.h`, the two item classes

- **`CBaseEntity`** (`server/cbase.h`): `virtual tf_item_push::SlideState *TF_ShotPushState( void ) { return nullptr; }`. A non-null
  return marks a shot-pushable item. `struct SlideState { Vector start; float startTime; bool active; };` lives in the pure header
  (not saved: it only feeds the stop log).
- **`CWeaponBox`** and **`CArmoury`**: a `tf_item_push::SlideState m_tfSlide;` member and the override returning `&m_tfSlide`.
- **`SV_Physics_Toss`**: after the `FL_ONGROUND` / `MF_GROUNDMOVE` checks and before the "at rest" early return, add:
  `if( pEntity->TF_ShotPushState() && ( pEntity->pev->flags & FL_ONGROUND ) && horizontal speed > 0 && velocity.z <= 0 ) { SV_Physics_TFItemSlide( pEntity ); return; }`.
  No other entity reaches the new branch; the falling, landing and resting paths stay as they are (a box thrown by P11d still stops
  when it lands; an item pushed off a ledge falls and stops when it lands).
- **`static void SV_Physics_TFItemSlide( CBaseEntity *p )`** (new, `server/physic.cpp`):
  1. `speed = FrictionStep( |v.xy|, frametime )`. If 0: velocity and avelocity = 0; log `TFPUSH stop item=%s#%d slid=%.1f time=%.2f`
     (from `SlideState`); return. Else scale `v.xy` to `speed`, `z = 0`, and scale `avelocity.y` by `speed / oldSpeed`.
  2. Angles: `yaw += avelocity.y * frametime` (pitch and roll untouched).
  3. `trace = SV_PushEntity( p, v * frametime, g_vecZero, NULL )`; return if the entity was freed or is `FL_KILLME`.
  4. If `trace.flFraction < 1`: a wall (`normal.z <= 0.7`) gives `v = WallResponse( v, normal )` and, when the speed before was
     above `kStopSpeed`, `items/weapondrop1.wav` at 0.25 `ATTN_STATIC` (at most once per 0.2 s per item); a ramp (`normal.z > 0.7`)
     gives `v` clipped onto the plane (backoff 1).
  5. Ground probe: `SV_PushEntity( p, ( 0, 0, -kGroundProbe ), ... )`. A hit with `normal.z > 0.7` keeps `FL_ONGROUND` and sets the ground
     entity (the item follows a gentle downhill); no hit clears `FL_ONGROUND` and the ground entity, so the normal toss path (gravity)
     runs from the next frame.
  6. `SV_CheckWaterTransition( p )`.
- The trace uses the entity's own hull (a point for `weaponbox`, ±16 × 0..16 for the armoury), as the existing drop does. Collisions with
  players: none (the engine never clips a trigger against clients). Touches still fire through `SV_PushEntity` / `RelinkEntity`.

### 4.4 Dev command (`TF_DEV_TESTS` only): `tf_dev_itempush <speed> [yawDeg]`

Server command: pushes the nearest visible pushable item in front of the calling player (within 256 u) with `speed` along the player's
horizontal view direction (or `yawDeg`), through `ApplyPush`, so the slide distance can be measured and logged without aiming. Logs the
predicted `SlideDistance` and, at the stop, the measured one.

## 5. Tests to define

### 5.1 Self-test: `client/tf_weapons_selftest.cpp`, new `static void TestItemPush( void )`, called after `TestNetExtraRoundTrip()`

| Function | Cases |
|---|---|
| `ClampScale`, `ClampMaxSpeed` | NaN, negative, 0, default, above the maximum, the maximum. |
| `ShotBox` | mins and maxs from the constants around a non-zero origin. |
| `SegmentHitsBox` | straight hit (tEnter correct), start inside (tEnter 0), miss beside, miss above, segment that ends before the box, parallel to a face inside and outside, zero-length segment, a downward shot into the footprint (hits before the floor plane at z = 0). |
| `PushSpeed` | below the cap, at the cap, above the cap, damage 0 and negative, scale 0, max 0. |
| `PushVector` | horizontal shot (full speed), 45 degrees down (speed × 0.707), straight down (0), z of the result 0. |
| `CombineVelocity` | adds; clamps the length to max; opposite push slows; z dropped; max 0 gives 0. |
| `LateralOffset`, `SpinFor` | centre on the line (0), left (positive), right (negative), clamp at ±kMaxYawSpeed, speed 0. |
| `FrictionStep` | above the stop speed (exponential step), below (linear step), reaching 0 (never negative), dt 0 (unchanged). |
| `SlideDistance` | the two branches and the joint at v = kStopSpeed; the default maximum gives 42.5 u; **the discrete simulation** of `FrictionStep` at dt 0.01 and 0.05 matches `SlideDistance` within 10 % for 50, 85, 200 u/s (frame-rate independence). |
| `WallResponse` | head-on (0), 45 degrees (slides along, damped by kWallDamp), parallel (only damped). |
| `AddPellet`, `Resolve` | 6 pellets on one item make one entry (pellets 6, damage summed) and one push capped at max; two items make two entries; a full table rejects the ninth key; Resolve of a mixed set of directions uses the normalised sum. |
| Defaults table | the distances in 6.2 for the ten TF bullets (horizontal shot, distance 0): each within ±0.5 u of the table, and none above `SlideDistance( kMaxSpeed )`. |

### 5.2 In-game checks (evidence under the task folder, `evidence/`)

1. SP `fy_dust_c11` (`developer 2`): shoot an armoury AWP with the USP, the Python, the AWP, the P90 and the M3 (close pull). Log the
   `TFPUSH hit` and `TFPUSH stop` lines; slid distances within 20 % of 6.2 (scaled by the shot's horizontal factor). Screenshots before
   and after.
2. `tf_dev_itempush 200`: measured slide 42.5 u ± 15 %; `tf_dev_itempush 85`: 13.75 u ± 15 %. Run at `sys_ticrate 100` and `sys_ticrate 30`.
3. Push a weapon into a wall (bump sound once, it stops near the wall) and off a ledge or box edge (falls, stops on landing).
4. Pick up a sliding weapon and a pushed one at rest (weaponbox and armoury). Shoot a taken armoury: no push, no sound.
5. MP listen server with a second client (`+maxplayers 4`): the client sees the slide smoothly (screenshot pair), sounds heard; a dropped
   weapon still expires after `tf_weapon_staytime` (set to 20 for the test) even after being pushed.
6. `tf_item_push 0`: no push. `tf_item_push_maxspeed 0`: no push.
7. Sustained P90 fire at one weapon: the logged speed never exceeds 200.
8. No `Host_Error` in any run; `tf_weapons_selftest` all passed.

### 5.3 Existing tests that must change

None. `TestBoxFate`, `TestArmoury` and the others do not touch the changed code paths.

## 6. Constants and the proposed defaults

### 6.1 Constants (`tf_item_push.h`)

| Constant | Value | Why |
|---|---|---|
| `kSpeedPerDamage` | 2.5 u/s per damage point | Default of `tf_item_push_scale`. Pistol about 14 u, AWP capped. |
| `kMaxSpeed` | 200 u/s | Default of `tf_item_push_maxspeed`; at most 42.5 u of slide after the last hit. |
| `kFriction` | 4.0 /s | Same as the player's `sv_friction`; a familiar feel. |
| `kStopSpeed` | 60 u/s | Below it the slide decelerates linearly to a clean stop. |
| `kWallDamp` | 0.4 | The plugin's damping. |
| `kGroundProbe` | 4 u | Follows gentle downhill floors; a larger drop is a fall. |
| `kHitHalfWidth` | 12 u | Shot box half width (the plugin searched 20 u around the end point; 12 u suits pistols to rifles lying flat). |
| `kHitBottom`, `kHitTop` | −1 u, +8 u | Shot box height above the floor. |
| `kYawPerSpeed` | 0.9 deg/s per u/s | An off-centre hit spins it; at most about 38 degrees over a full slide. |
| `kMaxYawSpeed` | 180 deg/s | Spin cap. |
| `kMaxItemsPerShot` | 8 | Items one M3 pull can push at once. |
| `kFallbackDamage` | 30 | A bullet type without a `BulletDef` (no TF weapon today). |
| `kHitSound`, `kHitVolume` | `"debris/metal6.wav"`, 0.5 | Plugin. Static attenuation. |
| `kBumpSound`, `kBumpVolume` | `"items/weapondrop1.wav"`, 0.25 | Plugin. Static attenuation; at most once per 0.2 s. |

### 6.2 Expected slide (horizontal shot at close range, defaults)

| Weapon | Damage | Push speed (u/s) | Slide (u) |
|---|---|---|---|
| P90 | 21 | 52.5 | 5.7 |
| MP7 | 26 | 65 | 8.8 |
| FAMAS (burst round) | 30 (34) | 75 (85) | 11.3 (13.8) |
| AUG A2 | 32 | 80 | 12.5 |
| HK USP | 34 | 85 | 13.8 |
| Colt Python | 54 | 135 | 26.3 |
| AR-10 | 70 | 175 | 36.3 |
| Dragunov | 80 | 200 | 42.5 |
| AWP | 115 | 287.5, capped 200 | 42.5 |
| M3, one pull, 6 pellets | 6 × 15 = 90 | 225, capped 200 | 42.5 (3 pellets: 112.5 u/s, 20.6 u) |

A shot from standing at an item 100 u away comes in about 30 degrees down: about 0.87 of these speeds (slides about 15 % shorter).

## 7. Files to create / change

Fork `game/primext` (branch `tf/p13o-weapon-shot-push`):

- new `game_shared/weapons/tf_item_push.h`, `game_shared/weapons/tf_item_push.cpp` (4.1)
- new `server/tf_item_push_server.h`, `server/tf_item_push_server.cpp` (4.2, 4.4); `server/CMakeLists.txt` (add the file)
- `server/server_weapon_layer_impl.cpp` (the three hook calls)
- `server/physic.cpp` (`SV_Physics_TFItemSlide` and the branch in `SV_Physics_Toss`)
- `server/cbase.h` (the virtual `TF_ShotPushState`)
- `server/weapons.h` (`CWeaponBox`: member and override), `server/entities/armoury_entity.h` (`CArmoury`: member and override)
- `server/game.cpp` (three cvars), `server/world.cpp` (two `PRECACHE_SOUND`)
- `client/tf_weapons_selftest.cpp` (`TestItemPush`)
- `TACTICAL_FORCE.md` (a "Shot push (P13o)" section: behaviour, cvars, constants, the dev command)

hl (branch `features/p13o-weapon-shot-push`): the `game/primext` gitlink, `plans/.../p13o-weapon-shot-push/implementation-plan.md` and
`evidence/`. No FGD change (no new weapon), no back-weapon row (no new primary), no sustained-accuracy row. The sprint `architecture.md`
is being edited by another session; its P13o line is added once that session has merged.

## 8. Risks

- **R1 Herding (Q3).** Sustained fire can move an item anywhere while it keeps being hit. Bounded per hit, not in total. A leash is the
  fallback if the human wants it.
- **R2 Model in the wall.** The weaponbox slides as a point, so its `w_` model can poke into a wall it stops against (the P11d throw
  already does this). Wall damping keeps the overlap small. A box hull would change pickup and is not proposed.
- **R3 Shot box vs model.** The 24 × 24 × 9 u box is axis-aligned and does not follow the model; a long rifle lying diagonally can be
  missed at its tips, and a shot within the box near a pistol counts. Accepted for determinism (the plugin's 20 u sphere is looser).
- **R4 Cost.** One classname scan of the edict list per `FireBullets` call (not per pellet), plus a slab test per pellet and candidate.
  Negligible at TF fire rates.
- **R5 Physics regression.** The new branch runs only for entities that return a non-null `TF_ShotPushState()` and are grounded with a
  horizontal velocity; every other `MOVETYPE_TOSS` / `MOVETYPE_BOUNCE` entity takes the unchanged path.
- **R6 Moving ground.** An item on a moving platform: the slide sets the ground entity from the probe; it is not carried by the platform
  while sliding (the existing toss path does not carry it either). Rare on the target maps.

## 9. Contract summary

Signatures are in 4.1 to 4.4. Log tags: `TFPUSH hit`, `TFPUSH stop`, `TFPUSH skipped` (more than 64 candidates, once per map).

## 10. Done when

The self-test passes (including `TestItemPush`); clean x64 build (`scripts\build-game.bat`); the in-game checks of 5.2 are logged with
screenshots in `evidence/`; no `Host_Error`; fork PR merged and tagged; the hl PR bumps the gitlink.
