# P14d — the human NPC fights with its gun: architecture design

- **Task:** P14d (`plans/2026-11-30_2026-12-04/p14d-npc-gun-combat/`). Given directly by the human (relayed by the coordinator,
  2026-12-01). No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F14.4).
- **Depends on:** P14c (`CNpcHuman`, `CNpcBlackOps`, animation set, weapon id and clip, route plumbing), P14b (paths), P10a / P12u /
  P12w (`tf_accuracy`: profiles, `ConsumeShot`, `SustainedFor`), P11c (`tf_ballistics`), P13o (`tf_item_push_server::ShotScan`).
  Fork branch `tf/p14d-npc-gun-combat` from P14c's tag (likely `tf-base-73`), tag `tf-base-N+1` (likely `tf-base-74`); hl branch
  `features/p14d-npc-gun-combat`.
- **Status:** **APPROVED 2026-12-01, READY for the developer** (after P14c). Every question is decided: Q1, Q4, Q5, Q7, Q8 by the
  human; Q15, Q16, Q17 accepted as proposed; Q2, Q3, Q6, Q9, Q10, Q11, Q12, Q13 approved at their defaults; Q14 is the project rule.
  No existing test changes.
- **Amended 2026-12-01 for the test-build rule (P14e)**: see the Amendment section; the fork tags shift by one; the amendment
  was **approved by the human on 2026-12-01** (with P14e).
- **Author:** architect agent, 2026-12-01. No production code. Sources (read only): fork `tf-base-71`
  (`server/server_weapon_layer_impl.cpp` `FireBullets`, `game_shared/weapons/mp7.{h,cpp}`, `tf_accuracy.h`, `tf_ballistics.h`,
  `server/basemonster.h`, `server/monsters/hgrunt.cpp` as the HL reference for squad-less ranged monsters).

## 0. Questions (all decided by the human on 2026-12-01; a row without a DECIDED / APPROVED / CHANGED note was approved at its default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | Who does the NPC fight? | **DECIDED (human, 2026-12-01): a team property** (integer) on the NPC **base class** `CNpcBase` (P14c), so every future NPC type has it. NPCs on the **same team** (team >= 0) never attack each other, and their stray bullets do not damage each other. Team **-1 = no team**: such an NPC is hostile to every other NPC (also other no-team NPCs) and to players. NPCs of different teams fight each other. The test NPCs all spawn on team **1** (the type row default), so they cooperate. Players: see Q15. |
| Q2 | Senses. | View cone **120 degrees** (`m_flFieldOfView 0.5`), sight range **2 048 u** with an SMG, **4 096 u** with a sniper rifle; hears combat sounds (gunfire, impacts) in HL's sound radius and turns / goes to look. A player who hurts it from out of view is searched for in the shot's direction. |
| Q3 | Reaction time (fairness). | First shot **0.4 to 0.7 s** after first sight (SMG), **0.8 to 1.2 s** (sniper: aim settle); every re-acquisition after losing sight costs the same. |
| Q4 | SMG tactics. | **APPROVED (human, 2026-12-01).** Chase by waypoints (run) while the target is out of sight or farther than **1 200 u**; when in sight and within range: **stop** (HL monsters cannot move and shoot: no layered animation), fire bursts of **3 to 6** rounds at the weapon's cycle time, pause **0.25 to 0.5 s**, re-check; move again when the target leaves sight. |
| Q5 | Sniper tactics. | **APPROVED (human, 2026-12-01).** Stop where it sees the target (any range up to 4 096 u), **crouch** (`crouching_m40a1`), settle, fire single shots at the weapon's cycle time; if the target is closer than **400 u** it still fires (no melee). It moves (by waypoints) only when it has no line of sight. |
| Q6 | Sniper rifle accuracy: zoomed or not? A player's unzoomed AWP is very inaccurate. | The NPC fires as a **zoomed** player (the weapon's scoped spread), standing still or crouched. |
| Q7 | Aim error added to the weapon spread (difficulty). | **DECIDED (human, 2026-12-01): min-accuracy and max-accuracy properties** (percent 0 to 100, on `CNpcHuman`; map keyvalues `min_accuracy`, `max_accuracy`; type-row defaults **60** and **97**). **100 %** = the aim goes straight to the target; **0 %** = the aim deviates up to **45 degrees** in any direction (up, down, left, right). The aim cone half-angle is `45 x ( 1 - accuracy / 100 )` degrees. How the current accuracy is chosen between min and max: Q16. The weapon's own spread and the sustained-fire rule are applied **on top**, unchanged (4.5). The fixed `tf_npc_aim_error` cvar is dropped. No leading of moving targets. |
| Q8 | Ammunition. | **DECIDED (human, 2026-12-01): a reserve-ammo property** (`reserve_ammo`, rounds, on `CNpcHuman`; default **-1 = unlimited**; type-row default -1). A reload takes `min( magazine size - rounds loaded, reserve )` from a limited reserve. **Reload when the magazine is empty**, or when no enemy is seen for 3 s and the magazine is below half; reload time = the weapon's `<W>_RELOAD_TIME`; the round-in-chamber rule (P11f) is ignored for NPCs. |
| Q9 | Muzzle flash sprite (P13t draws it for the local player's view model; the third-person flash for players is backlog P13s). | Server side only: `EF_MUZZLEFLASH` (engine muzzle light) on every shot, the weapon's fire sound on `CHAN_WEAPON`, a `TE_TRACER` from the gun for weapons whose `<W>_TRACER` is true. The third-person sprite flash for NPCs comes with P13s (one code path for players and NPCs). |
| Q10 | Where the bullet starts. | The NPC's **attachment 0** (right hand, model offset 35 u forward: about the muzzle of a rifle-length gun), aimed at the target's `BodyTarget`. |
| Q11 | Target lost. | Run to the last known position by waypoints, look around **5 s**, then back to patrol. |
| Q12 | Grenades. | **None now.** The schedule selection has one extension point (`CheckRangeAttack2` returns FALSE; a `GrenadeStrategy` slot in the NPC type row is reserved, null today). |
| Q13 | Does an NPC shot count toward a player's death in the scoreboard / death notice? | The death notice shows the NPC as the killer (HL monster path); no frag changes for anyone. |
| Q14 | Sustained-fire accuracy rule for NPC-held weapons. | **Project rule (CLAUDE.md), not open:** the NPC's shots go through the weapon's own `SustainedFor( weaponId )` row (drop per shot, minimum accuracy, recovery while still; the AR-10 drops 5 % per shot; snipers keep no accuracy). No NPC override. |
| Q15 | **ACCEPTED (human, 2026-12-01).** Players have no NPC team yet. How do players and NPC teams relate? | **Assumption:** to an NPC, **every player counts as team -1 (no team)**, so every NPC, whatever its team, is hostile to every living player, and an NPC's bullets damage every player (as today). One function, `tf_npc_team::TeamOf( CBaseEntity * )`, gives a player's NPC team; a later co-op or player-team task changes only that function (for example: players on team 0, NPCs on team 0 become their allies). Spectators and dead players are never targets. |
| Q16 | **ACCEPTED (human, 2026-12-01).** How is the NPC's current accuracy chosen between min and max? | **Per engagement, rising with aim-in time:** `accuracy = min + ( max - min ) x clamp( tAim / aimInTime, 0, 1 )`. `tAim` counts while the current enemy is **visible inside the NPC's view cone** (120 degrees, Q2) and the NPC is standing still (it always stops to fire, Q4 / Q5); it **pauses** while the enemy is briefly hidden (< 1 s) or outside the view cone (the NPC turns first), and **resets to 0** on a new enemy or after 1 s without sight. `aimInTime` = **2 s** with an SMG, **3 s** with a sniper rifle (combat style rows). The reaction delay (Q3) still holds the first shot. **No distance term** (an angular error already grows with distance in world units) and **no damage penalty**. **The deviation is drawn per shot**: a random direction inside the cone of half-angle `45 x ( 1 - accuracy / 100 )` degrees (uniform over the cone's disc), so a 0 % NPC sprays inside 45 degrees and a 100 % NPC aims at the target's body centre. |
| Q17 | **ACCEPTED (human, 2026-12-01).** An NPC with a limited reserve runs dry (magazine and reserve 0). | It **stops attacking** (no `CheckRangeAttack1`), goes back to patrol (Q11 search first) and is still a target; there is no ammunition pick-up for NPCs yet. On death it drops the weapon with the rounds left in the magazine only, as a player (P12m); **the reserve is not dropped**. |

## Amendment 2026-12-01: test build vs real game (P14e)

P14d now stacks on P14c (likely `tf-base-75`). Following P14e (awaiting approval):

| Item | Build |
|---|---|
| Combat, teams, accuracy, reserve, `TF_FireBullets`, `tf_npc_reaction` (difficulty setting) | **both** |
| `tf_npc_attack` (navigation-testing switch), the `TFNPC shot / reload / enemy` lines (`tf_npc_debug` 1), the 7.1 self-test groups | **test only** |

Evidence runs on the test build (`TF_EXPECT_KIND=test`); before merge, one real-build run: an NPC engages the player, no `Host_Error`.

## 1. Goal

`CNpcHuman` detects enemies (players, and NPCs of another team), gets into a firing position along P14b paths, and fires its one weapon with the weapon's real damage
and accuracy model (sustained fire included), reloading and searching like a soldier; grenades are a reserved extension point.

## 2. Findings

- **Player bullets** go through `CServerWeaponLayerImpl::FireBullets` (`server_weapon_layer_impl.cpp:139`): seeded gaussian
  spread, `tf_ballistics::DamageAtDistance` for TF bullet types, `TraceAttack`, texture sound, decal, P13o item push. It reads the
  shooter from `m_pWeapon->m_pPlayer`, so it cannot be called for a monster as is.
- **Accuracy:** `tf_accuracy::GetProfile( weaponId )`, `ConsumeShot( profile, mode, state, movement, &sustained )` returns the
  spread of this shot and updates the state; `AdvanceAge` / `AdvanceSustained` recover between shots (P10a, P12u). These are pure
  and take a `Movement { onGround, ducking, speed2D }`, so an NPC can drive them exactly like a player's weapon context.
- **Weapon constants** live in each weapon header (`<W>_MAX_CLIP`, `<W>_CYCLE_TIME`, `<W>_RELOAD_TIME`, `<W>_DISTANCE`,
  `<W>_TRACER`, `<W>_SPEED_PENALTY`); the bullet type is passed in each weapon's fire code (e.g. `BULLET_PLAYER_46X30_MP7` in
  `mp7.cpp:129`).
- **HL ranged monsters** (`hgrunt.cpp`) stop to shoot, use `CheckRangeAttack1` and `SCHED_RANGE_ATTACK1`, chase with
  `TASK_GET_PATH_TO_ENEMY` / `TASK_RUN_PATH` (which now go through P14b via the virtual `BuildRoute`, P14c).

## 3. Database / API / environment

- Database: none. HTTP API: none. Network: none new (temp entities `TE_TRACER` and the engine `EF_MUZZLEFLASH` exist).
- **Server cvars** (new):

| Name | Purpose | Default | Values |
|---|---|---|---|
| `tf_npc_reaction` | scale of the reaction times of Q3 | `1.0` | 0.25 .. 4 |
| `tf_npc_attack` | NPCs attack (0 = they patrol and never fire, for navigation testing) | `1` | 0, 1 |

  `tf_npc_debug 1` adds `TFNPC shot`, `TFNPC reload`, `TFNPC enemy` lines (format in 4.6).

## 4. Design

### 4.0 Teams (Q1, Q15; pure `game_shared/npc/tf_npc_team.{h,cpp}`)

| Self (NPC) team | Other | Relationship | Bullet damage |
|---|---|---|---|
| t >= 0 | NPC with team t | ally (`R_AL`): never targeted | none |
| t >= 0 | NPC with team u != t (u may be -1) | enemy (`R_HT`) | yes |
| -1 | any other NPC | enemy | yes |
| any | living player (`TeamOf` = -1, Q15) | enemy | yes |
| any | dead player, spectator, non-TF monster | ignored (`R_NO`) / HL `Classify` table | as HL |

`CNpcBase::IRelationship` calls `tf_npc_team::Relationship( Team(), TeamOf( other ), otherIsNpc )`; the bullet filter (4.2) calls
`tf_npc_team::SameTeam( a, b )` (true only when both teams are equal and >= 0).

### 4.1 Weapon spec for NPCs (pure)

`game_shared/npc/tf_npc_weapon.{h,cpp}`: one row per NPC-usable weapon, built from the weapon header constants (no duplicated
numbers): `{ weaponId, bulletType, pellets, cycleTime, clip, reloadTime, distance, tracer, burstMin, burstMax, firePose }`. The
fire sound path is `TF_WEAPON_SOUND( code )` (the asset convention `sound/weapons/<code>/<code>.wav`; the developer reuses the
weapon's existing sound constant if there is one). `SpecFor( weaponId )` returns nullptr for a weapon an NPC cannot use; the P14c
loadout refuses a weapon without a spec (so a new SMG is NPC-usable only once it has a row; the self-test lists the rows).

### 4.2 Shared bullet function (server)

Extract the body of `CServerWeaponLayerImpl::FireBullets` into `TF_FireBullets( CBaseEntity *shooter, int bullets, const Vector
&origin, const matrix3x3 &orientation, float distance, float spread, int bulletType, uint32_t seed, int damage, CBaseEntity
*filter )` in `server/tf_bullets.{h,cpp}`; the layer calls it with the player (behaviour and `TFSHOT` log unchanged). The NPC
calls it with itself and a team filter (an `IBulletDamageFilter`) so a trace that hits a same-team NPC applies no damage (Q1). P13o item push and
texture sounds come with it. The NPC's filter skips damage when `tf_npc_team::SameTeam( shooter, hit )` (4.0).

### 4.3 Combat state (in `CNpcHuman`, saved where noted)

`m_tfAccuracy` (`tf_accuracy::State`, saved), the NPC aim-in time `m_flTfAimTime` and the time the enemy was last in sight (Q16),
`m_iTfReserve` (saved, -1 unlimited, Q8), `m_flTfMinAccuracy` / `m_flTfMaxAccuracy` (saved, Q7), `m_flTfNextShot`, `m_iTfBurstLeft`, `m_flTfReactionUntil`, `m_flTfReloadDone`
(saved), `m_flTfLastSeen`. Each think: `AdvanceSustained( su, state, dt, movement )` then `AdvanceAge( state, dt )` with the NPC's
real movement (speed2D from velocity, `ducking` from the crouch pose) so recovery pauses while it moves (the rule).

### 4.4 Schedules and tasks (HL schedule system; names are the contract)

| Schedule | Tasks | Used when |
|---|---|---|
| `SCHED_TF_PATROL` (P14c) | wait, pick goal, path, walk | idle / alert, no enemy |
| `SCHED_TF_CHASE` | `TASK_GET_PATH_TO_ENEMY_LKP` (P14b path), `TASK_RUN_PATH`, `TASK_WAIT_FOR_MOVEMENT` | enemy known, not in sight or out of range |
| `SCHED_TF_ENGAGE` | `TASK_STOP_MOVING`, `TASK_FACE_ENEMY`, `TASK_TF_AIM` (reaction / settle wait, aim pose), `TASK_TF_FIRE_BURST` | `CheckRangeAttack1` true |
| `SCHED_TF_RELOAD` | `TASK_STOP_MOVING`, `TASK_TF_RELOAD` (reload sequence, `reloadTime`) | magazine empty (interrupt) or Q8 idle top-up |
| `SCHED_TF_SEARCH` | path to last known position (run), `TASK_TF_LOOK_AROUND` 5 s | enemy lost (Q11) |
| `SCHED_TF_INVESTIGATE` | face the sound / damage direction, path to it (walk) | heard combat / hurt by unseen attacker |

`CheckRangeAttack1( dot, dist )`: enemy visible, `dot >= 0.9`, `dist <= range` (SMG 1 200, sniper 4 096), clear line from the gun
(attachment 0) to the target's `BodyTarget` (world and same-team NPCs block), magazine not empty, `tf_npc_attack 1`. `CheckRangeAttack2`
returns FALSE (grenade extension point, Q12). Interrupts: `bits_COND_NEW_ENEMY`, `bits_COND_ENEMY_DEAD`, `bits_COND_LIGHT_DAMAGE`,
`bits_COND_HEAVY_DAMAGE`, `bits_COND_HEAR_SOUND`, `bits_COND_NO_AMMO_LOADED`.

### 4.5 One shot (`CNpcHuman::TF_FireOnce`)

1. `spec = tf_npc_weapon::SpecFor( m_iTfWeaponId )`, `profile = tf_accuracy::GetProfile( id )`, `su = tf_accuracy::SustainedFor( id )`.
2. `movement = { onGround, ducking (crouched pose), speed2D }`; mode = `ModeForTrigger( profile, fullAuto )`; for a sniper the
   zoomed spread (Q6).
3. `spread = tf_accuracy::ConsumeShot( *profile, mode, m_tfAccuracy, movement, &su )` (applies the sustained term and the drop once
   per shot; a multi-pellet weapon would still count once).
4. Direction (Q7, Q16): `accuracy = tf_npc_aim::CurrentAccuracy( min, max, m_flTfAimTime, style.aimInTime )`; aim axis = from
   attachment 0 to `enemy->BodyTarget( src )`, rotated by `tf_npc_aim::Deviate( axis, accuracy, rollA, rollB )` (random direction
   inside the cone of half-angle `45 x ( 1 - accuracy / 100 )` degrees). **Then** the weapon spread of step 3 is applied around that
   axis by `TF_FireBullets`, so the bullet's error = NPC aim error + the weapon's own spread including the sustained-fire term. A
   100 % NPC still loses accuracy under sustained fire (the rule): the weapon's `SustainedFor` drop, floor and recovery act on the
   spread whatever the NPC accuracy, and the two never cancel.
5. `TF_FireBullets( this, spec.pellets, src, orientation, spec.distance, spread, spec.bulletType, seed, 0, &teamFilter )`.
6. `EMIT_SOUND( CHAN_WEAPON, fireSound )`, `pev->effects |= EF_MUZZLEFLASH`, `TE_TRACER` if `spec.tracer`, `m_iTfClip--`,
   `CSoundEnt::InsertSound( bits_SOUND_COMBAT, origin, 384, 0.3 )` (other NPCs hear it), next shot at `now + spec.cycleTime`.
7. Log at `tf_npc_debug 1`: `TFNPC shot idx=… weapon=… clip=… reserve=… acc=%.1f cone=%.2f spread=%.4f sustained=%.2f dist=…
   hit=<class|world|none>`.

### 4.6 Reload

`TASK_TF_RELOAD`: play the pose's reload sequence (`reload_mp5` / `reload_m40a1`), finish at `now + spec.reloadTime`, then
`tf_npc_weapon::Reload( spec.clip, m_iTfClip, m_iTfReserve )` (unlimited reserve -1 fills the magazine; otherwise takes
`min( clip - loaded, reserve )` and lowers the reserve), `tf_accuracy::ResetState( profile, state )` (as a player's reload). Nothing to
load (reserve 0): no reload; with an empty magazine the NPC is out of ammunition (Q17). Log `TFNPC reload idx=… weapon=…`.

### 4.7 Extensibility

Weapons: a row in `tf_npc_weapon`. Tactics per weapon pose (SMG / sniper) are two small `CombatStyle` rows (ranges, burst sizes,
reaction, crouch) in `tf_npc_weapon`, not `if` chains in the NPC. Grenades: the reserved `CheckRangeAttack2` + a strategy slot in
the type row. Bots will use the same `tf_npc_weapon` specs and `TF_FireBullets` only if they do not run a real player weapon (a
fake-client bot would normally use the player's weapon code directly).

## 5. Contract (signatures only)

```cpp
// game_shared/npc/tf_npc_weapon.h
namespace tf_npc_weapon {
enum class Pose : uint8_t { Smg, Sniper };
struct CombatStyle { float engageRange, sightRange, reactionMin, reactionMax, burstPauseMin, burstPauseMax, aimInTime; int burstMin, burstMax; bool crouchToFire; bool zoomed; };
struct Spec { int weaponId; int bulletType; int pellets; float cycleTime; int clip; float reloadTime; float distance; bool tracer; Pose pose; const char *fireSound; };
const Spec *SpecFor( int weaponId );            // nullptr = not NPC-usable
const CombatStyle &StyleFor( Pose p );
int Count( void ); const Spec &At( int i );
constexpr int kUnlimitedReserve = -1;
// fills clip from reserve; returns rounds loaded; reserve -1 = unlimited (unchanged); a negative reserve other than -1 counts as 0
int Reload( int clipSize, int &clip, int &reserve );
bool OutOfAmmo( int clip, int reserve );                  // clip == 0 && reserve == 0
}

// game_shared/npc/tf_npc_aim.h (Q7, Q16)
namespace tf_npc_aim {
constexpr float kMaxDeviationDeg = 45.0f;                 // at 0 % accuracy
float ClampPercent( float p );                            // [0,100]; NaN -> 0
float CurrentAccuracy( float minAcc, float maxAcc, float aimTime, float aimInTime );   // min > max is swapped; aimInTime <= 0 -> max
float ConeHalfAngleDeg( float accuracy );                 // 45 x ( 1 - acc / 100 )
tf_nav::Vec3 Deviate( const tf_nav::Vec3 &axis, float accuracy, float rollA, float rollB );   // unit result, angle <= cone
float AdvanceAimTime( float aimTime, float dt, bool enemyVisibleInCone, bool selfStill, float sinceSeen );   // pause / reset rules of Q16
}

// game_shared/npc/tf_npc_team.h (Q1, Q15)
namespace tf_npc_team {
constexpr int kNoTeam = -1;
enum class Relation { Ally, Enemy, Ignore };
Relation Relationship( int selfTeam, int otherTeam, bool otherIsNpc, bool otherAliveTarget );
bool SameTeam( int a, int b );                            // a == b && a >= 0
}

// server/tf_bullets.h
class IBulletDamageFilter { public: virtual ~IBulletDamageFilter() {} virtual bool ApplyDamage( CBaseEntity *shooter, CBaseEntity *hit ) const = 0; };
Vector TF_FireBullets( CBaseEntity *shooter, int bullets, const Vector &origin, const matrix3x3 &orientation, float distance, float spread,
                       int bulletType, uint32_t seed, int damage, const IBulletDamageFilter *filter = nullptr );

// server/npc/npc_human.h (additions)
class CNpcHuman : public CBaseMonster {
	// ...P14c...
	float MinAccuracy( void ) const; float MaxAccuracy( void ) const; void SetAccuracyRange( float minPercent, float maxPercent );
	int ReserveAmmo( void ) const; void SetReserveAmmo( int rounds );                  // -1 = unlimited
	void KeyValue( KeyValueData *pkvd ) override;    // adds "min_accuracy", "max_accuracy", "reserve_ammo"
	BOOL CheckRangeAttack1( float flDot, float flDist ) override;
	BOOL CheckRangeAttack2( float flDot, float flDist ) override;   // FALSE: grenade extension point
	// IRelationship lives in CNpcBase (team table 4.0); TeamOf( player ) = -1 (Q15)
	void CheckAmmo( void ) override;                                  // sets bits_COND_NO_AMMO_LOADED
	Vector GetGunPosition( void ) override;                           // attachment 0
protected:
	void TF_FireOnce( CBaseEntity *pEnemy );
	tf_accuracy::Movement TF_Movement( void ) const;
	tf_accuracy::State m_tfAccuracy;
	float m_flTfNextShot, m_flTfReactionUntil, m_flTfReloadDone, m_flTfLastSeen, m_flTfAimTime;
	float m_flTfMinAccuracy, m_flTfMaxAccuracy;
	int m_iTfBurstLeft, m_iTfReserve;
};

// server/npc/npc_base.h (addition to P14c)
class CNpcBase : public CBaseMonster {
	// ...P14c: team, max health...
	int IRelationship( CBaseEntity *pTarget ) override;               // tf_npc_team::Relationship
};
```

## 6. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/npc/tf_npc_weapon.{h,cpp}`, `tf_npc_aim.{h,cpp}`, `tf_npc_team.{h,cpp}` | new, pure |
| `game_shared/npc/tf_npc_types.{h,cpp}` | type row gains `minAccuracy 60`, `maxAccuracy 97`, `reserveAmmo -1` |
| `server/npc/npc_base.{h,cpp}` | `IRelationship` by team |
| `server/tf_bullets.{h,cpp}` | new (extracted bullet loop) |
| `server/server_weapon_layer_impl.cpp` | `FireBullets` calls `TF_FireBullets` (no behaviour change) |
| `server/npc/npc_human.{h,cpp}` | combat schedules, tasks, senses, shot, reload, relationship |
| `game_shared/npc/tf_npc_loadout.cpp` | refuse weapons without a `tf_npc_weapon` row |
| `server/game.cpp` | two cvars |
| `client/tf_npc_selftest.cpp` | the 7.1 groups |
| `TACTICAL_FORCE.md` | section "NPC combat (P14d)" |
| hl `plans/.../p14d-npc-gun-combat/evidence/` | logs, screenshots |

## 7. Tests

### 7.1 Pure self-test additions to `tf_npc_selftest`

- `TestNpcWeaponSpecs`: a row for MP7, P90, AWP, AR-10, Dragunov; each row's clip, cycle, reload, distance, tracer equal the
  weapon header constants; no row for USP, Colt, M3, FAMAS, AUG; `SpecFor( 0 )` nullptr; every `PickWeapon` result has a spec.
- `TestCombatStyles`: SMG and sniper rows have `reactionMin <= reactionMax`, `burstMin <= burstMax`, sniper `burstMax == 1`,
  `zoomed` true for sniper only.
- `TestNpcTeam`: every row of the 4.0 table, `SameTeam( -1, -1 )` false, `SameTeam( 2, 2 )` true.
- `TestNpcAim`: `CurrentAccuracy` at aim time 0 (= min), half (midpoint), full and beyond (= max), min > max swapped, NaN clamped;
  `ConeHalfAngleDeg( 0 )` = 45, `( 100 )` = 0, `( 50 )` = 22.5; `Deviate` keeps the angle <= the cone for roll corners (0, 1) and
  returns the axis at 100 %; `AdvanceAimTime` grows while visible in cone and still, pauses when hidden < 1 s or out of cone, resets
  after 1 s unseen.
- `TestNpcReserve`: `Reload` with reserve -1 (full, reserve stays -1), reserve 100 (takes the deficit), reserve 5 (takes 5, reserve
  0), reserve 0 (loads nothing), clip already full; `OutOfAmmo`.
- `TestNpcSustained` (pure, reuses `tf_accuracy`): 10 NPC-style shots with the MP7 row drop 1 % each and floor at 70 %; the AR-10
  drops 5 % per shot; recovery to 100 % after the stable time while still (1.2 s crouched), no recovery while moving.

### 7.2 In-game checks (logged evidence, de_dust2_cz)

1. Single-player, `tf_npc_spawn 1 mp7` in view: reaction delay, bursts with pauses, `TFNPC shot` lines with growing `spread` and
   falling `sustained`, recovery after the pause; damage to the player matches `TFSHOT` falloff; reload after 30 rounds.
2. `tf_npc_spawn 1 awp` at long range: crouch, settle, single shots 1.45 s apart, sustained accuracy falling per shot.
3. Hide behind cover: the NPC runs a P14b path to the last known position (`tf_nav_show 1` screenshot), searches, returns to patrol.
4. Fire a shot near an idle NPC out of its view: it turns and investigates.
5. Two team-1 NPCs in a line of fire: no damage between them, they never target each other. `tf_npc_spawn` one NPC with `team 2`
   (and one with `team -1`): they fight the team-1 NPCs and each other.
5b. Accuracy: `min_accuracy 0`, `max_accuracy 0` sprays inside 45 degrees (screenshot of decals); `min 100`, `max 100` lands every
   first shot on the target, and the `TFNPC shot` lines still show `spread` growing and `sustained` falling under a long burst (the
   rule); default 60 / 97 shows `acc` rising over 2 s of sight.
5c. `reserve_ammo 45` with an MP7: 30 + 15 rounds, then no attack, back to patrol (Q17); the dropped weapon has the magazine only.
6. `tf_npc_attack 0`: NPCs only patrol.
7. Kill an NPC mid-magazine: the dropped weapon has the remaining rounds.
8. Listen server + second client: both players are targets; NPCs are always sent (P14c Q12) while a dropped weapon is still culled; no `Host_Error`.

### 7.3 Existing tests that must change

None (`FireBullets` extraction keeps the player path and its `TFSHOT` lines identical).

## 8. Risks

- NPC difficulty is a feel question: the defaults (Q3, Q4, Q7) will likely be tuned after the first play session.
- Stopping to shoot looks dated next to CS bots; layered upper-body shooting would need PrimeXT monster gait / blend work (a later
  task if wanted).
- `EF_MUZZLEFLASH` gives a light but no sprite until P13s.

## 9. Done when

Self-tests pass; clean x64 build; the 7.2 evidence logged; fork PR merged and tagged; hl PR (gitlink, evidence) merged.
