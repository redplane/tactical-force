# P14q — Shared NPC base (non-gun behaviour moves to CNpcBase) and the Idle mission: architecture design

- **Task:** P14q (`plans/2026-11-30_2026-12-04/p14q-npc-shared-base/`). Feature **F14.17**.
- **Depends on:** P14b, P14c, P14d, P14e, P14f, P14g, P14h, P14n, P14o (as built at `tf-base-90`). **Next:** P14r depends on this task.
- **Branches:** fork `tf/p14q-npc-shared-base` from `tf-base-90`, merge into the fork's `master`, tag **`tf-base-91`**; hl branch
  `features/p14q-npc-shared-base` bumps the `game/primext` gitlink.
- **Status:** READY. The human waived the intermediate approval gates for this feature (2026-12-02, "focus on coding, when everything
  finalize, I will verify"); the decisions below were made by the architect and are recorded in section 0. **No existing test changes**
  (section 7.3 explains how the new bit avoids touching `TestMissionParse` / `TestIdleGoal`).
- **Author:** architect agent, 2026-12-02. No production code. Read: `server/npc/*`, `game_shared/npc/*`, `game_shared/nav/*`,
  `server/saverestore.cpp`, the P14b / P14c / P14f / P14n designs, `TACTICAL_FORCE.md` sections P14c to P14o.

## 0. Decisions taken by the architect (gates waived; the human verifies the finished work)

| # | Point | Decision |
|---|---|---|
| D1 | Product-owner proposal "Idle combined with other bits" | **Adopted and made precise:** activities win. With Hunt or Patrol set, the Idle bit is ignored by the idle-goal table (the P14f row applies unchanged). Idle decides the goal only when it is the only activity: **Idle** alone and **Idle \| Defend** -> goal `Idle`; with Defend the idle spot is the Defend anchor (it already is: both use `Anchor()`), and combat movement is kept inside the area as for Defend. Mission 0 stays Guard. Table in 4.3. |
| D2 | Which bit is Idle | **`kIdle = 1u << 5` (32).** Bits 3 and 4 stay reserved for Escort / HoldArea (P14f header). Bit 3 (8) is used as an *unknown* bit by `TestMissionParse` ("3\|8" -> 11) and `kKnown == 7` is asserted by "\"7\" is all three": both tests stay valid because `kKnown` keeps its P14f value and a new `kAllKnown = kKnown \| kIdle` is added. |
| D3 | Where the shared code lives | In `CNpcBase`, split over three files (`npc_base.cpp` team/corpse as today, new `npc_base_nav.cpp` navigation + obstacle pipeline, new `npc_base_ai.cpp` schedules, missions, hearing). Gun specifics reach it through a small set of virtual hooks (5.1). No separate helper object: the code needs `CBaseMonster` state everywhere. |
| D4 | Obstacle breaking | The **planning and bookkeeping** (break search, roll memo, give-up, `SCHED_TF_BREAK`, facing the obstacle) move to `CNpcBase` because P14r needs them for the zombie (Q9). **Shooting the obstacle** (the per-think body of `TASK_TF_SHOOT_OBSTACLE`: magazine, reload, `TF_FireAt`) stays in `CNpcHuman` behind one virtual (`BreakAttackStep`). This satisfies AC1 ("shooting obstacles stay with CNpcHuman"). |
| D5 | Old saves | Fields that move from the `CNpcHuman` save block to the `CNpcBase` block are not found in an old save. `CNpcBase::Restore` repairs the only one that matters (`m_ability == 0` -> `DefaultAbilities()`); the hunt / investigate state simply restarts. Missions were already in `CNpcBase`: they load unchanged (the edge case). |
| D6 | "Hears gunfire close by" | The existing hearing rule unchanged (a combat / danger sound, or a player sound of volume >= 400, inside the sound's own radius). |
| D7 | "Searches the last seen spot for a short time" | The existing `SCHED_TF_SEARCH` (run to the last known position, look around 5 s, forget). |

## 1. Goal

Every `CNpcBase` type gets, in one copy, the ability mask, waypoint path following, the mission behaviour, the hearing rules and the
obstacle-breaking pipeline, so a non-gun NPC (the P14r zombie) can use them; the Black Ops behaves exactly as before; a new Idle
mission bit (stand at the spot, look around every 3 to 6 s, charge, search, walk back) works for every NPC type.

## 2. Findings (code at `tf-base-90`)

- `CNpcHuman` (2 322 lines) mixes three things: (a) gun behaviour (weapon pick and drop, accuracy state, magazine / reserve, reload,
  `TF_FireAt`, engage, aim pose and pitch, P14n firing legs, run-rate matching); (b) navigation (`BuildRoute`, `FRefreshRoute`,
  `FillRouteFromFollower`, `Move`, `HandleStuck`, `Replan`, `PlanPath`, the follower and blacklist); (c) AI (shared schedules patrol /
  chase / search / investigate / hunt / wander / guard / guard_turn / return / fail, `GetSchedule`, missions `EvalIdleGoal` /
  `IdleSchedule` / `TryPickHunt` / `HuntEnemies` / `IsHuntable` / leash, hearing `IgnoreConditions`, contact noting, `LogInfo`,
  `ApplyMission`, `DrawMission`). (b) and (c) touch gun code only at a few points: `Spec() && HasAmmoLeft() && AttackEnabled()`
  (can it fight), `bits_COND_CAN_RANGE_ATTACK1` (can it hit from here), `WeaponDps()` / `WantedSpeed()` (break context), the reload
  top-up in the idle branch, and the gun fields of the info line.
- Every nav query passes `GetAbsOrigin()` as the feet. That is right only because the Black Ops origin is at its feet (`mins.z == 0`);
  `FeetPos()` (origin + `mins.z`) already exists. P14r's player-model NPC has a centred origin, so the moved code must use `FeetPos()`
  (identical for the Black Ops).
- Save / restore (`saverestore.cpp`, `DoReadAll`) reads one block per class of the datadesc chain, matched by class name, then by field
  name. A field moved between classes is not found in an old save (zeroed).
- `m_iTfIdleGoal == 5` is used as the "return" sentinel; a new `IdleGoal` value 5 would collide.
- `TASK_TF_LOOK_AROUND` turns every 1 to 1.8 s (Guard, search); Idle needs 3 to 6 s per direction: a new task.
- The test commands in `tf_npc_spawner.cpp` iterate `"npc_blackops"` and `dynamic_cast<CNpcHuman *>`; P14r needs them on every
  `CNpcBase`.

## 3. Database / API / environment

- **Database:** none (no persistent data beyond the single-player save, covered in 4.6).
- **API:** none.
- **Environment variables:** none. **Settings:** no new cvar. `tf_npc_test_mission` (existing, both builds) now also accepts names
  (`idle`, `hunt|idle`, ...); a number keeps its old meaning (5.2 `SettingMask`).

## 4. Design

### 4.1 What moves where

| Piece | Today | After P14q |
|---|---|---|
| Ability mask `m_ability`, `Ability()` / `HasAbility()` / `SetAbility()`, keyvalue `ability` (same validation `0 < v <= 0x7F`) | `CNpcHuman` | `CNpcBase`; default from `virtual DefaultAbilities()` (CNpcHuman: `Type().abilities`) |
| Follower, blacklist, `BuildRoute`, `FRefreshRoute`, `FillRouteFromFollower`, `Move`, `HandleStuck`, `Replan`, `IsPatrolling` | `CNpcHuman` | `CNpcBase` (`npc_base_nav.cpp`), nav queries use `FeetPos()` |
| `PlanPath` (clear + break search, `Decide`, roll memo), `HandleObstacle`, `CheckBreakAhead`, `StartBreak`, `EndBreak`, `BreakWanted`, `PickAimPoint`, `MakeBreakContext`, `GoalKindNow`, break state fields | `CNpcHuman` | `CNpcBase` (`npc_base_nav.cpp`); `PickAimPoint` source = `FeetPos() + (0,0,26)`; context `dps = BreakDps()`, `runSpeed = WantedSpeed(true)`, `allowBreak = BreakEnabled() && BreakDps() > 0 && CanFight()` |
| `TASK_TF_SHOOT_OBSTACLE` | `CNpcHuman` | `CNpcBase` does the common part in order: target gone -> "broken"; `ShouldGiveUp` -> "gaveup"; then calls `BreakAttackStep()`. `CNpcHuman::BreakAttackStep` = today's remainder verbatim (no spec -> gave up; reloading; empty magazine -> `NoteMagazine` / reload; aim point; fire loop) |
| Shared schedules and tasks: patrol, chase, search, investigate, hunt, wander, guard, guard_turn, return, break, fail (`slTfFail`) and their tasks | `CNpcHuman` | `CNpcBase` (`npc_base_ai.cpp`). Enum values unchanged; the `SCHED_TF_*` / `TASK_TF_*` enums move to `npc_base.h` with **the same numbers** and two appended entries (`SCHED_TF_IDLE`, `TASK_TF_IDLE_LOOK`) before `LAST_TF_NPC_*` |
| Engage, reload schedules; `TASK_TF_AIM`, `TASK_TF_FIRE_BURST`, `TASK_TF_RELOAD` | `CNpcHuman` | stay |
| `GetSchedule` | `CNpcHuman` | `CNpcBase`, with hooks (4.2) |
| Missions: `EvalIdleGoal`, `IdleSchedule`, `TryPickHunt`, `HuntEnemies`, `IsHuntable`, `BeyondLeash`, `DistToAnchor`, `ClampedLkp`, `IdleGoalText`, `HuntTargetIndex`, `ApplyMission`, `DrawMission`, hunt state fields, the patrol/wander -> hunt check of `PrescheduleThink` | `CNpcHuman` | `CNpcBase` (`npc_base_ai.cpp`) |
| Hearing `IgnoreConditions`; investigate memory (`m_bTfInvestigate`, `m_vecTfInvestigate`); `TakeDamage` contact + "hurt by an unseen attacker -> investigate" | `CNpcHuman` | `CNpcBase` |
| `TraceAttack` (player hit-group multipliers, P14c Q9) | `CNpcHuman` | `CNpcBase` (Q8 of P14r wants it for the zombie; identical for the Black Ops) |
| Speed measure (`m_flTfSpeed`, `m_vecTfLastOrigin`, `m_flTfLastThink`), `m_flTfLastSeen`, `TFNPC ground` log | `CNpcHuman` | `CNpcBase` |
| `LogInfo` | `CNpcHuman` | `CNpcBase`; the gun fields come from `virtual InfoGun()`; **the line text is byte-identical for the Black Ops** |
| Weapon, accuracy, reserve, magazine, reload, `TF_FireAt`, `TF_DropNpcWeapon`, `CheckRangeAttack1/2`, `CheckAmmo`, `IRelationship` (out of ammo), `GetGunPosition`, `HandleAnimEvent`, `PlayPose`, `UpdateAimPitch`, `ApplyFireLegs`, `RateFor`, `SetActivity` / `MoveExecute` rate, `Killed` (drop) | `CNpcHuman` | stay |

### 4.2 `GetSchedule` in the base, with hooks

Same order as today; the gun-specific branches are hooks whose `CNpcHuman` override contains today's code verbatim:

1. dead / script -> `CBaseMonster`.
2. light / heavy damage and `now >= m_flNextFlinch` -> `FlinchSchedule()` (base: `SCHED_SMALL_FLINCH` with the 1 s limit; a type may
   return `nullptr` to skip).
3. `BeyondLeash() && !( combat && see enemy && CanHitFromHere())` -> `SCHED_TF_RETURN`. `CanHitFromHere()`: CNpcHuman =
   `HasConditions( bits_COND_CAN_RANGE_ATTACK1 )`.
4. `BreakWanted()`: if see enemy && `CanHitFromHere()` -> log "interrupted" once, else `SCHED_TF_BREAK`.
5. Combat clean-up (enemy dead -> next enemy or alert) unchanged.
6. Combat -> `CombatSchedule( pEnemy )` (pure virtual in the base). CNpcHuman: today's block verbatim, with one addition: the two places
   that return `SCHED_TF_CHASE` return `SCHED_TF_GUARD_TURN` (facing the enemy) when `ChaseBlocked()` (4.4); `ChaseBlocked()` is only ever
   true with the Idle bit, so a Black Ops without Idle is unchanged.
7. Idle / alert: heard sound -> investigate memory; `m_bTfInvestigate && CanFight()` -> guard turn (GuardMode) or investigate;
   then `IdleTopUpSchedule()` (CNpcHuman: today's "no enemy for 3 s and the magazine below half -> reload"; base: `nullptr`); alert ->
   idle.
8. `IdleSchedule()`.

`CanFight()`: CNpcHuman = `Spec() && HasAmmoLeft() && tf_npc_spawner::AttackEnabled()` (the exact expression used today by the
investigate branch, `EvalIdleGoal` and `MakeBreakContext`). `GuardMode()` becomes `( Mission() & kAllKnown ) == 0` (identical for every
mask without the Idle bit).

### 4.3 The Idle mission

Bits (pure, `tf_npc_mission.h`): `kIdle = 1u << 5`; `kKnown` stays `kHunt | kPatrol | kDefend` (the P14f combination table);
`kAllKnown = kKnown | kIdle` (what `Parse` / `Format` / settings understand). `IdleGoal` gains `Idle` (appended, value 5); the "return"
sentinel of `m_iTfIdleGoal` becomes a named constant `kIdleGoalReturn = 100` (not saved; `IdleGoalText` still prints `return`).

`ChooseIdleGoal` (one new rule before the table lookup): if `( mask & ( kHunt | kPatrol )) == 0` and `( mask & kIdle )` -> `Idle`;
otherwise the P14f table on `mask & kKnown`, unchanged.

| Mission | Idle goal | Combat movement |
|---|---|---|
| Idle | **Idle**: stand at the anchor (the floor under the spawn point); every 3 to 6 s turn to a new random direction (45 to 180 degrees left or right); on each turn a 1-in-3 chance of the type's `IdleSound()` (none for the Black Ops). Away from the anchor by more than 96 u: walk back (`SCHED_TF_RETURN`) | free (it chases, searches, investigates like Patrol) |
| Idle \| Defend | Idle at the Defend anchor | inside the area (the Defend rules) |
| Idle with Hunt and / or Patrol (with or without Defend) | the P14f row without Idle | the P14f row without Idle |
| 0 (none) | Guard, unchanged | none, unchanged |

Behaviour sequence (AC5): idle -> sees a player (`NEW_ENEMY` / `SEE_ENEMY` interrupt) or hears gunfire (`HEAR_SOUND` with the
combat / danger mask) -> combat (`CombatSchedule`: the Black Ops engages or chases; GuardMode is false) -> loses him -> `SCHED_TF_SEARCH`
(5 s) -> `IdleSchedule` -> farther than 96 u from the anchor -> `SCHED_TF_RETURN` -> at the anchor -> `SCHED_TF_IDLE` again.

New schedule `SCHED_TF_IDLE` = { `TASK_STOP_MOVING`, `TASK_SET_ACTIVITY ACT_IDLE`, `TASK_TF_IDLE_LOOK` }, interrupts
`LIGHT_DAMAGE | HEAVY_DAMAGE | NEW_ENEMY | SEE_ENEMY | HEAR_SOUND`, sounds `bits_SOUND_COMBAT | bits_SOUND_DANGER`, name `"TfIdle"`,
log name `idle`. `TASK_TF_IDLE_LOOK`: on start, `ideal_yaw = IdleLookYaw( current, roll1, roll2 )` and the end time
`now + IdleLookDelay( roll )`; run: `ChangeYaw`, complete at the end time (the schedule then repeats: a new direction each time).

### 4.4 Idle edge cases

- **Spawned off the waypoints:** the idle task needs no node; a return path that cannot be built (no node near it) is the next case.
- **Cannot path back to its spot:** when `SCHED_TF_RETURN` fails for an NPC with the Idle bit (`TASK_TF_BUILD_PATH` fails or the follower
  reports `Failed`), set `m_bTfIdleHere = 1`, log once `TFNPC idle idx=<n> return failed: idling here dist=<u>` (both builds), and
  `IdleSchedule` gives `SCHED_TF_IDLE` instead of a return while the flag is set. The flag clears when a new enemy is acquired (so after
  the next fight it tries to go back again). Not saved (a load tries again). Mission 0 (Guard) keeps today's behaviour.
- **Sees a player it cannot reach:** when `TASK_GET_PATH_TO_ENEMY_LKP` fails for an NPC with the Idle bit (or a type whose
  `FacesUnreachable()` is true: P14r's zombie), `m_flTfChaseBlockedUntil = now + 3 s`; while `ChaseBlocked()` the combat branch turns to
  the enemy and holds (`SCHED_TF_GUARD_TURN`); the Black Ops still engages from there whenever `CAN_RANGE_ATTACK1` holds (that test comes
  first in its combat block). After 3 s it tries the chase again.
- **Old saves:** missions load unchanged (already in `CNpcBase`); 4.6.
- **Unknown bits:** kept, ignored (`ChooseIdleGoal` looks only at `kAllKnown` bits; `Format` writes known names only, as today).

### 4.5 Mission names, settings, commands, info

- `Parse` accepts `idle` (and `32`); `Format` writes `idle` last: `hunt|patrol|defend|idle` (so `Format(7)` is unchanged).
- Map keyvalue `mission=idle` (already parsed by `CNpcBase::KeyValue`).
- `tf_npc_test_mission`: `TestMission()` returns `SettingMask( cvar.string, cvar.value )` (5.2): names or a number; masked with
  `kAllKnown` (was `kKnown`: no difference for any value without bit 5).
- Test build: `tf_npc_mission ... idle`, `tf_npc_spawn mission=idle` (both parse through `Parse`; the usage text adds `idle=32`).
  `tf_npc_info` shows `mission=idle idlegoal=idle`. The test commands (`info`, `mission`, `goto`, `killall`, `setpos`, `place`,
  `camside`, `anim`) iterate every living `CNpcBase` (edicts with `FL_MONSTER`, `dynamic_cast<CNpcBase *>`); `anim` keeps its
  `CNpcHuman` cast (it drives `TfLegsForCurrentSequence`). With only Black Ops on the map the output is unchanged.

### 4.6 Save / restore

- Moved saved fields go to `CNpcBase`'s datadesc with **the same field names**: `m_ability`, `m_flNextFlinch`, `m_flTfLastSeen`,
  `m_flTfLastThink`, `m_flTfSpeed`, `m_bTfInvestigate`, `m_vecTfInvestigate`, `m_vecTfLastOrigin`, `m_hTfHuntTarget`,
  `m_flTfHuntUntil`, `m_flTfHuntNone`, `m_flTfHuntReplanAt`. Gun fields stay in `CNpcHuman`'s block.
- New saved field: none (`m_bTfIdleHere`, `m_flTfChaseBlockedUntil`, the idle look timer are not saved; a load re-plans).
- `CNpcBase::Restore` (new override): `BaseClass::Restore`, then `if( m_ability == 0 ) m_ability = DefaultAbilities();` (a pre-P14q save).

### 4.7 Body on the floor

Unchanged: `SettleCorpse` / `BodyRestClearance` stay in `CNpcBase`, no type overrides them. P14q only shows evidence (7.2).
(P14r makes the settle aware of a centred origin and of a model with fewer than 27 bones; not needed here.)

### 4.8 Extensibility

A new NPC type derives from `CNpcBase`, implements `CombatSchedule`, `CanFight`, `CanHitFromHere`, `DefaultAbilities`, `WantedSpeed`,
and, to break obstacles, `BreakDps` / `BreakAttackStep` / `BreakReach`; everything else (paths, missions, hearing, leash, idle,
corpse) is inherited. A new shared mission is a bit plus a rule in `tf_npc_mission` (P14f 4.6 unchanged).

## 5. Contract (signatures only)

### 5.1 `server/npc/npc_base.h` (additions; existing members unchanged)

```cpp
enum { SCHED_TF_PATROL = LAST_COMMON_SCHEDULE + 1, SCHED_TF_CHASE, SCHED_TF_ENGAGE, SCHED_TF_RELOAD, SCHED_TF_SEARCH, SCHED_TF_INVESTIGATE,
       SCHED_TF_HUNT, SCHED_TF_WANDER, SCHED_TF_GUARD, SCHED_TF_GUARD_TURN, SCHED_TF_RETURN, SCHED_TF_BREAK,
       SCHED_TF_IDLE,			// P14q, appended
       LAST_TF_NPC_SCHEDULE };		// moved from npc_human.h, values unchanged (ENGAGE / RELOAD stay in the enum, used by CNpcHuman)
enum { TASK_TF_PICK_PATROL_GOAL = LAST_COMMON_TASK + 1, /* ... unchanged order ... */ TASK_TF_SHOOT_OBSTACLE,
       TASK_TF_IDLE_LOOK,		// P14q, appended
       LAST_TF_NPC_TASK };

class CNpcBase : public CBaseMonster {
public:
	// abilities (moved)
	tf_nav::AbilityMask Ability() const; bool HasAbility( tf_nav::Ability a ) const; void SetAbility( tf_nav::AbilityMask m );
	bool IsPatrolling() const;
	Vector FeetPos() const;						// moved: origin + mins.z
	// missions (moved)
	const char *IdleGoalText() const; int HuntTargetIndex() const; bool BeyondLeash() const;
	void ApplyMission( tf_npc_mission::MissionMask m ); void DrawMission(); void LogInfo();
	// CBaseMonster overrides (moved)
	void KeyValue( KeyValueData *pkvd ) override;		// + "ability"
	int Restore( CRestore &restore ) override;			// P14q: m_ability fix-up for old saves
	BOOL BuildRoute( const Vector &vecGoal, int iMoveFlag, CBaseEntity *pTarget ) override;
	BOOL FRefreshRoute() override;
	void Move( float flInterval ) override;
	Schedule_t *GetSchedule() override; Schedule_t *GetScheduleOfType( int Type ) override;
	void StartTask( Task_t *pTask ) override; void RunTask( Task_t *pTask ) override;	// RunTask keeps the P14o/P14h TASK_DIE part
	int IgnoreConditions() override;
	int TakeDamage( entvars_t *pevInflictor, entvars_t *pevAttacker, float flDamage, int bitsDamageType ) override;
	void TraceAttack( entvars_t *pevAttacker, float flDamage, Vector vecDir, TraceResult *ptr, int bitsDamageType ) override;
	void PrescheduleThink() override;				// speed measure, TypeThink(), mission check, DrawMission
	CUSTOM_SCHEDULES;
protected:
	// hooks (base default in brackets)
	virtual tf_nav::AbilityMask DefaultAbilities() const;	// [kAbilityFootOnly]
	virtual bool CanFight() const = 0;				// may it attack at all now
	virtual bool CanHitFromHere() = 0;				// an attack condition holds (range or melee)
	virtual Schedule_t *CombatSchedule( CBaseEntity *pEnemy ) = 0;
	virtual Schedule_t *FlinchSchedule();			// [SCHED_SMALL_FLINCH]
	virtual Schedule_t *IdleTopUpSchedule();			// [nullptr]
	virtual float WantedSpeed( bool run ) const;		// [tf_npc::RunSpeed(0) / WalkSpeed(0)]
	virtual float BreakDps() const;				// [0: never breaks]
	virtual float BreakReach() const;				// [tf_npc_break::kReachBreakDist]
	virtual void BreakAttackStart();				// [nothing] called from TASK_TF_SHOOT_OBSTACLE start after the bookkeeping
	virtual void BreakAttackStep( CBaseEntity *target, float now );	// [give up] the per-think attack after the gone / give-up checks
	virtual bool FacesUnreachable() const;			// [false] P14q 4.4 (true with the Idle bit regardless)
	virtual void TypeThink( float dt );				// [nothing] the type's per-think work, run inside PrescheduleThink where CNpcHuman's code ran
	virtual void InfoGun( const char *&weapon, int &clip, int &reserve ) const;	// ["none", -1, -1]
	virtual void IdleSound();					// CBaseMonster's (empty)
	bool GuardMode() const;	bool Defends() const; bool ChaseBlocked() const;
	// moved helpers: FillRouteFromFollower, HandleStuck, Replan, PlanPath, HandleObstacle, CheckBreakAhead, StartBreak, EndBreak, BreakWanted,
	// PickAimPoint, MakeBreakContext, GoalKindNow, EvalIdleGoal, IdleSchedule, HuntEnemies, IsHuntable, TryPickHunt, DistToAnchor, ClampedLkp
	// moved fields (4.6) + not saved: m_navFollower, m_navBlacklist, break state, m_iTfIdleGoal, m_iTfLoggedGoal, m_iTfHuntPending, ...
	int m_bTfIdleHere = 0; float m_flTfChaseBlockedUntil = 0.0f; float m_flTfIdleLookEnd = 0.0f;	// P14q, not saved
};
```

`CNpcHuman` keeps its public API (`SmgChance`, `TfWeaponId`, `ForceWeapon`, accuracy, reserve, `Clip`, `TfLegsForCurrentSequence`)
and implements the hooks; `Type()` stays.

### 5.2 `game_shared/npc/tf_npc_mission.h` (additions)

```cpp
enum Mission : uint32_t { kHunt = 1u << 0, kPatrol = 1u << 1, kDefend = 1u << 2, kIdle = 1u << 5 /* reserved: kEscort 1u << 3, kHoldArea 1u << 4 */ };
constexpr MissionMask kKnown = kHunt | kPatrol | kDefend;	// unchanged: the P14f combination table
constexpr MissionMask kAllKnown = kKnown | kIdle;		// what Parse / Format / settings understand
enum class IdleGoal : uint8_t { Guard, Wander, Patrol, PatrolInArea, Hunt, Idle };	// Idle appended
constexpr float kIdleLookMin = 3.0f, kIdleLookMax = 6.0f, kIdleTurnMin = 45.0f, kIdleTurnMax = 180.0f, kIdleReturnDist = 96.0f;
float IdleLookDelay( float roll );				// kIdleLookMin + roll * (max - min); roll clamped to [0,1], NaN -> 0
float IdleLookYaw( float currentYaw, float rollSide, float rollTurn );	// current +- (45..180), rollSide < 0.5 = left; result in [0, 360); NaN rolls -> 0
bool IdleWantsReturn( float distToAnchor2d, bool idleHere );	// dist > kIdleReturnDist && !idleHere; NaN -> false
MissionMask SettingMask( const char *text, float numericValue );	// Parse(text) & kAllKnown when it parses; else numeric (NaN / < 0 -> 0) & kAllKnown
```

`ChooseIdleGoal`, `Parse`, `Format`, `IdleGoalName` keep their signatures (behaviour per 4.3 / 4.5).

## 6. Files to create / change (fork `game/primext`)

| File | Change |
|---|---|
| `server/npc/npc_base.h` | enums moved in, members and hooks of 5.1 |
| `server/npc/npc_base.cpp` | datadesc gains the moved fields; `KeyValue` "ability"; `Restore`; `TraceAttack`, `TakeDamage`; corpse code unchanged |
| `server/npc/npc_base_nav.cpp` (new) | navigation adapter and the obstacle pipeline (moved) |
| `server/npc/npc_base_ai.cpp` (new) | shared schedules, `DEFINE_CUSTOM_SCHEDULES( CNpcBase )` / `IMPLEMENT_CUSTOM_SCHEDULES( CNpcBase, CBaseMonster )`, `GetSchedule`, tasks, missions, idle, hearing, `PrescheduleThink`, `LogInfo`, `ApplyMission`, `DrawMission` |
| `server/npc/npc_human.h` / `.cpp` | gun-only remainder; hook overrides; `IMPLEMENT_CUSTOM_SCHEDULES( CNpcHuman, CNpcBase )` with engage + reload |
| `server/npc/tf_npc_spawner.h` / `.cpp` | `TestMission()` via `SettingMask`; commands iterate `CNpcBase`; usage texts mention `idle` |
| `game_shared/npc/tf_npc_mission.h` / `.cpp` | 5.2; `kNames` gains `{ "idle", kIdle }` last |
| `client/tf_npc_selftest.cpp` | new group `TestIdleMission` (7.1), registered after `TestMissionTypeRow`; no existing check edited |
| `TACTICAL_FORCE.md` | "NPC missions": Idle bit, the Idle rows of the table, the precedence rule, `idle` in the settings and commands; new short section "Shared NPC base (P14q)": the hooks of 4.8 and what stays in `CNpcHuman` |

New `.cpp` files are picked up by the existing `file(GLOB NPC_SOURCES "npc/*.cpp")` (re-run CMake configure). hl repo: the gitlink bump
and this plan folder's evidence only.

## 7. Tests

### 7.1 Self-test `TestIdleMission` (client `tf_npc_selftest`, test build only)

- Bits: `kIdle == 32`, `( kIdle & kKnown ) == 0`, `kAllKnown == ( kKnown | kIdle )`, `kKnown == 7` (P14f unchanged).
- `Parse`: `"idle"` -> `kIdle`; `"IDLE"`; `"32"`; `"hunt|idle"` -> 33; `"idle,defend"` -> 36.
- `Format`: `kIdle` -> `"idle"`; `kIdle | kDefend` -> `"defend|idle"`; `kAllKnown` -> `"hunt|patrol|defend|idle"`; `Format( 7 )` still
  `"hunt|patrol|defend"`.
- `ChooseIdleGoal`, every Idle combination: `kIdle` -> Idle; `kIdle | kDefend` -> Idle; `kIdle | kPatrol` -> Patrol; `kIdle | kHunt`
  with a target -> Hunt, without -> Patrol; `kIdle | kHunt | kPatrol` below / at `hunt_after`; `kIdle | kDefend | kHunt` in / out of the
  area; `kIdle | kDefend | kPatrol` -> PatrolInArea; `kIdle | 0x100` -> Idle; `0` -> Guard; `IdleGoalName( IdleGoal::Idle ) == "idle"`.
- `IdleLookDelay`: 0 -> 3, 1 -> 6, 0.5 -> 4.5, -1 -> 3, 2 -> 6, NaN -> 3.
- `IdleLookYaw`: every result in [0, 360); the turn magnitude (shortest arc) in [45, 180] for a grid of rolls; side < 0.5 turns left
  (+), >= 0.5 right (-); wrap from 350; NaN rolls -> a 45 degree left turn.
- `IdleWantsReturn`: 97 -> true, 96 -> false, 500 with idleHere -> false, NaN -> false.
- `SettingMask`: `"3"` -> 3; `"3.5"` (does not parse) with 3.5 -> 3; `"idle"` -> 32; `"hunt|idle"` -> 33; `"8"` -> 0 (unknown bit dropped,
  as before); `"-1"` with -1 -> 0; `""` with NaN -> 0.

### 7.2 In-game evidence (test build, own worktree and dist; logs and screenshots in `p14q-npc-shared-base/evidence/`)

1. **Regression, before (`tf-base-90` test build) and after**, same scenario script on de_dust2_cz, `tf_npc_debug 1`, 4 Black Ops:
   default spawner (mission 3); `mission=hunt`, `=patrol`, `=defend`, `=hunt|patrol|defend`, `=0` (guard); a breakable trial
   (`tf_npc_break_trial 40` on the P14g map or setup); a firing exchange with the host; corpse settle on flat ground and stairs
   (`tf_npc_place` / `tf_npc_camcorpse`); weapon drop. Compare per scenario: the sequence of `TFNPC sched` names, `TFNPC mission`
   goals, `TFNPC hunt` picks (count, held), `TFNPC path` results, run / walk speeds (`TFNPC anim` groundspeed), `TFNPC shot` /
   `reload` counts per minute, `TFNPC break` decisions (break / detour ratio within the P14g tolerance), `TFNPC corpse settled` and
   `corpse removed`, `TFNPC death ... box=`. A side-by-side table in the evidence README; any difference explained or fixed.
2. `tf_npc_selftest`: every existing group passes with the same PASS count as `tf-base-90` plus the new group.
3. **Death on the floor** (project rule): side screenshots of a Black Ops killed on flat ground, stairs, a ledge edge and a ramp,
   standing and crouched (sniper crouch), with the `TFNPC corpse settled` lines.
4. **Idle:** `tf_npc_spawn mission=idle`: 60 s of `TFNPC sched ... idle` with a new yaw every 3 to 6 s (log the yaw and time in a
   debug-2 line `TFNPC idlelook idx= yaw= next=`); the host steps into view -> chase / engage; the host hides -> search -> return ->
   idle (log excerpt); idle + defend (`mission=idle|defend radius=300`) stays inside the area while chasing; an Idle NPC spawned off
   the waypoints idles and fights with no error; an Idle NPC moved where it cannot path back (`tf_npc_setpos` onto a box) logs
   `return failed: idling here` once; a host on an unreachable ledge in view -> the NPC faces him and shoots from its spot.
5. Single-player save with an Idle NPC, load: `tf_npc_info` shows `mission=idle`; a save made with the `tf-base-90` build loads and its
   NPCs keep their missions and keep walking (the ability fix-up).
6. Listen server with a second client (`+maxplayers 4`), Black Ops and an Idle NPC; no `Host_Error`.
7. Real build: clean x64 build; smoke run on de_dust2_cz with a map-less Idle check (`tf_npc_test_mission idle` in the real build:
   spawner NPCs idle); `tf_npc_info` answers "Unknown command".

### 7.3 Existing tests that must change

**None.** Every existing self-test is kept unchanged; the Idle bit was chosen (D2) so that `TestMissionParse` ("7" is all three,
"3|8" keeps an unknown bit, Format drops 0x100) and `TestIdleGoal` stay true. Tests only move file if the code under test moves (it
does not: all P14q self-tests are of pure `game_shared` code).

## 8. Developer handoff (binding)

- Work in a separate git worktree with its own `dist`; never build into or run from `D:\big-projects\hl\dist\x64`; never kill a
  `xash3d.exe` you did not start. Launch with `scripts\run.bat`.
- Do the refactor as **pure moves first** (one commit that only moves code and adds the hooks, the Black Ops override holding the old
  code verbatim), run the regression (7.2.1) and self-tests, **then** add Idle in a second commit. This keeps any behaviour change
  bisectable.
- Keep every log line's text identical for the Black Ops (the regression compares logs).
- Backport trailers: none. GPL headers unchanged; new files carry the project header.

## 9. Risks

- **Silent behaviour change in the refactor** (statement order inside `PrescheduleThink` / `GetSchedule`). Mitigation: the hook bodies
  are today's code verbatim, `TypeThink` runs at the same point the gun code ran, the two-commit plan and the before / after log
  comparison.
- **Custom schedule chain:** `GetScheduleFromName` / restore walk `CNpcHuman` -> `CNpcBase` -> `CBaseMonster`; check that a save made
  while in a moved schedule (e.g. `TfHunt`) restores to it (or cleanly re-picks).
- **Old saves:** moved fields reset (4.6); only the ability needs the fix-up. Verified by 7.2.5.
- **`m_iTfIdleGoal` sentinel 5** collides with `IdleGoal::Idle` unless replaced (4.3).
- **FeetPos everywhere:** a missed `GetAbsOrigin()` nav call is invisible for the Black Ops but breaks P14r; grep the moved code for
  `NearestReachableNode( GetAbsOrigin()` before closing.

## 10. Done when

Self-tests pass (all old groups unchanged + `TestIdleMission`); clean x64 builds of both kinds; the evidence of 7.2 is in
`evidence/` with the regression table showing no Black Ops difference; listen server with a second client and a real-build smoke run
without `Host_Error`; `TACTICAL_FORCE.md` updated; fork PR merged and tagged `tf-base-91`; hl PR bumps the gitlink.
