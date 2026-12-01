# P14f — NPC mission (Hunt, Patrol, Defend): architecture design

- **Task:** P14f (`plans/2026-11-30_2026-12-04/p14f-npc-mission/`). Given directly by the human (relayed by the coordinator,
  2026-12-01). No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F14.6).
- **Depends on:** P14b (`tf_nav`, `tf_nav_world`), P14c (`CNpcBase`, `CNpcHuman`, spawner), P14d as built (`tf-base-77`: chase,
  search, investigate, `tf_npc_goto`, `tf_npc_patrol_run`, `TeamWasSet`, the heard-sound filter), P14e (test build). Fork branch
  `tf/p14f-npc-mission` from `tf-base-77`, tag `tf-base-78`; hl branch `features/p14f-npc-mission`.
- **Status:** **APPROVED 2026-12-01, READY for the developer** (Q1 to Q10 approved by the human at their defaults). No existing test changes.
- **Author:** architect agent, 2026-12-01. No production code. Sources: fork `tf-base-77` (`server/npc/npc_base.h`,
  `npc_human.cpp` `GetSchedule` / `TASK_TF_PICK_PATROL_GOAL`, `tf_npc_spawner.cpp`, `game_shared/nav/tf_nav_graph.h`,
  `tf_nav_search.h`), `p14d-npc-gun-combat/implementation-plan.md` section 7.

## 0. Questions (all approved by the human at their defaults on 2026-12-01)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | What does each combination mean? | Table in 4.2. In short: **Defend is a constraint** (an area every goal and every chase is kept inside), **Hunt and Patrol are activities** (what to do with no enemy). Hunt alone hunts all the time; **Patrol + Hunt patrols and starts hunting after `hunt_after` seconds without contact** (default 20 s); Defend + Hunt hunts only enemies inside the area. |
| Q2 | No bit set (mission 0). | **Guard**: the NPC stays at its anchor, turns to sounds and to enemies, fires at what it can hit, never moves except to return to the anchor. |
| Q3 | How does Hunt know where an enemy it has not seen is? Options: (a) the real position, blurred and refreshed every few seconds ("radio intel"); (b) only the last heard / last seen position (no omniscience). | **(a), blurred**: every **5 s** the hunter takes each living enemy's position, snaps it to that enemy's nearest waypoint, adds a random waypoint within **384 u** of it, and heads there; on arrival with no contact it re-plans. Heard sounds still take priority (investigate). Fair enough for a home game and it guarantees contact; option (b) makes hunters as blind as patrols. |
| Q4 | Which enemy does a hunter pick? | The **lowest path cost** (P14b A*, ability mask of the NPC) among at most **4** enemies nearest in straight line; ties: lower entity index. An enemy with no path is skipped. Kept for **15 s** unless it dies, becomes unreachable, or another enemy is seen. |
| Q5 | Defend radius and anchor. | Radius **512 u** (`defend_radius`, clamp 128 .. 4096), anchor = the floor point where the NPC spawned (a map keyvalue `defend_anchor` naming an entity can override it later; not in P14f). Leash = radius + **128 u**: a chase, search or investigate goal outside the area is replaced by the area node nearest to it; an NPC beyond the leash walks back. It still fires at any enemy it can see and hit from inside. |
| Q6 | Default mission of the test spawner (`tf_npc_test_mission`). | **Hunt \| Patrol (3)** as the coordinator suggested: NPCs walk the map, and after 20 s without contact they come for the players, so contact is guaranteed. |
| Q7 | Default mission of a map-placed NPC (`npc_blackops` without a `mission` keyvalue; the type row default). | **Patrol (2)**, the P14c behaviour, so nothing placed today changes. |
| Q8 | Hunters move at run speed, patrol and defend at walk speed (`tf_npc_patrol_run` still makes patrol run in test builds)? | **Yes.** |
| Q9 | **Still open from P14d:** sniper sight range 4 096 u (approved) or the P14d developer's 2 500 u on de_dust2_cz? | **Keep 4 096 u** (the approved value) and make it a real server setting `tf_npc_sniper_sight` (500 .. 8192) so it can be lowered per map without a rebuild. Option: 2 500 u default. |
| Q10 | Do mission and hunt settings exist in the real build? | **Yes for the settings** (`mission`, `defend_radius`, `hunt_after` keyvalues; `tf_npc_test_mission`, `tf_npc_defend_radius`, `tf_npc_hunt_after`, `tf_npc_sniper_sight` cvars; the test spawner is in both builds per P14c Q17). **Test build only** for `tf_npc_mission`, the drawing and the self-tests (P14e). |

## 1. Goal

A `mission` bit mask on `CNpcBase` that, through one pure rule set shared with future bots, chooses an NPC's path goal when it has
no enemy (guard, wander, patrol, hunt) and limits how far combat takes it (defend leash), so hunters reliably reach players.

## 2. Findings

- Today the idle/alert behaviour is one schedule, `SCHED_TF_PATROL` (`TASK_TF_PICK_PATROL_GOAL`: `tf_nav::PickRandomNode`, >= 512 u,
  walk). Combat (`SCHED_TF_ENGAGE`, `_CHASE`, `_SEARCH`, `_INVESTIGATE`) starts only from sight, a heard sound (combat sounds and a
  player sound of volume >= 400) or damage; nothing ever sends an NPC toward a player it has not perceived. In the P14d real-build run
  (16 NPCs, about 3 min) no NPC reached the standing player: contact is by chance.
- `tf_nav_world::FindPath` (budget 8 searches per frame) and `NearestReachableNode` give everything a hunter needs: the path cost of
  a candidate enemy is the `Path::cost` of a search to its nearest node.
- `CNpcBase` already holds team and max health with the `TeamWasSet` pattern for "set by a keyvalue or the spawner, else the type
  default"; the mission follows the same pattern.

## 3. Database / API / environment

- Database: none. HTTP API: none. Network: none.
- **Map keyvalues** (`CNpcBase::KeyValue`): `mission` (decimal mask or names `hunt|patrol|defend`, case-insensitive; unknown names
  are logged and ignored), `defend_radius` (u), `hunt_after` (s).
- **Server cvars** (both builds, registered next to the other `tf_npc*` cvars in `tf_npc_spawner.cpp`):

| Name | Purpose | Default | Values |
|---|---|---|---|
| `tf_npc_test_mission` | mission of NPCs the test spawner creates | `3` (Hunt \| Patrol, Q6) | 0 .. 7 (unknown bits dropped) |
| `tf_npc_defend_radius` | default defend radius when the NPC has none | `512` | 128 .. 4096 |
| `tf_npc_hunt_after` | seconds without contact before a Patrol + Hunt NPC starts hunting | `20` | 0 .. 600 |
| `tf_npc_sniper_sight` | sniper sight range (Q9) | `4096` | 500 .. 8192 |

- **Test build only** (P14e): command `tf_npc_mission <index|all|nearest> <mask|names>`; `tf_npc_info` gains
  `mission=hunt|patrol goal=<guard|wander|patrol|hunt|return> target=<idx> anchor=(x y z) r=512 sinceContact=…`; cvar
  `tf_npc_show_mission` (1: draw each defend area as a ring of beams and each hunter's target line, to the host); `tf_npc_selftest`
  groups of section 7.1. `TFNPC mission` / `TFNPC hunt` log lines at `tf_npc_debug 1`.

## 4. Design

### 4.1 Bits (pure, `game_shared/npc/tf_npc_mission.h`)

`kMissionHunt 1<<0`, `kMissionPatrol 1<<1`, `kMissionDefend 1<<2`. Bits 3 .. 15 are **reserved** for later shared missions (named
in the header as planned: `Escort 1<<3`, `HoldArea 1<<4`, e.g. hold a bombsite = HoldArea with an anchor entity); bits 16 .. 31 for
type-specific missions. Unknown bits are kept in the property (forward compatible saves) but ignored by the rules.

### 4.2 Rules: what the NPC does with no enemy, and how far it may go

Activities in precedence order (first that applies wins); Defend only restricts:

| Mission | No enemy known (idle goal) | Combat movement (chase, search, investigate) |
|---|---|---|
| 0 | **Guard**: stay at the anchor; turn toward sounds | none beyond turning and firing; returns to the anchor |
| Patrol | **Patrol**: random reachable waypoint >= 512 u, walk, wait 2-5 s (P14c) | free (P14d) |
| Hunt | **Hunt** at once and always (4.3), run | free |
| Patrol \| Hunt | **Patrol**; after `hunt_after` s without contact **Hunt**; a contact (seen enemy, or damage taken / dealt) resets the timer | free |
| Defend | **Wander**: random node inside the area, 64 .. 256 u away, walk, wait 3-8 s | kept inside the area (leash, 4.4) |
| Defend \| Patrol | **Patrol inside the area**: random area node >= radius / 2 away | inside the area |
| Defend \| Hunt | **Hunt** only enemies whose (blurred) position lies inside the area + leash; else **Wander** | inside the area |
| Defend \| Patrol \| Hunt | Patrol inside the area; after `hunt_after`, Hunt enemies inside the area | inside the area |

Every mission keeps the P14d reactions: an enemy it sees is fought, a heard combat sound is investigated (inside the leash for
Defend), damage from an unseen attacker turns it. "Contact" = an enemy seen, or damage dealt or taken.

### 4.3 Hunt

- `TASK_TF_PICK_HUNT_GOAL` (budgeted): candidates = up to 4 living enemies (`IRelationship` = hate, players and other-team NPCs)
  nearest in straight line; for each, `NearestReachableNode` of the enemy and `FindPath` from the NPC's node with its ability mask
  (results reused if younger than 5 s); pick the lowest cost (Q4). Target position = the enemy's node, then a random allowed node
  within 384 u of it in the same component (`tf_npc_mission::BlurNode`) (Q3). No candidate: fall back to Patrol (or Wander with
  Defend) for 5 s.
- `SCHED_TF_HUNT`: `TASK_TF_PICK_HUNT_GOAL`, `TASK_TF_BUILD_PATH`, `TASK_RUN_PATH`, `TASK_WAIT_FOR_MOVEMENT`; interrupted by
  `NEW_ENEMY`, `SEE_ENEMY`, `HEAR_SOUND`, damage, and by a 5 s re-plan timer (the target moved).
- Cost: 16 hunters x 4 searches per 5 s = 12.8 searches/s, each well under 0.1 ms; inside the existing 8-per-frame budget (a busy
  frame defers, never stalls).

### 4.4 Defend area and leash

`CNpcBase` stores `m_vecTfAnchor` (floor point at spawn), `m_flTfDefendRadius`. Inside = 2D distance to the anchor <= radius and
height within 128 u. Every goal chosen while Defend is set goes through `tf_npc_mission::ClampGoal( graph, anchor, radius, desired )`
(the allowed area node nearest to the desired one; -1 if the area has no node: then Guard). The NPC beyond radius + 128 u (pushed,
knocked, or spawned outside) runs `SCHED_TF_RETURN` (path to the anchor node, walk).

### 4.5 Where the code goes

- **Pure** `game_shared/npc/tf_npc_mission.{h,cpp}`: bits, parse / format, `ChooseIdleGoal`, `ClampGoal`, `PickWanderNode`,
  `BlurNode`, `ChooseHuntTarget`, `InsideArea`, `LeashRadius`. No engine calls: a bot adapter later fills the same `Inputs`.
- **`CNpcBase`**: the property (`Mission()`, `SetMission()`, `MissionWasSet()`), anchor, defend radius, hunt-after, last-contact
  time, keyvalues, save/restore.
- **`CNpcHuman`**: `GetSchedule` idle/alert branch asks `ChooseIdleGoal`; new schedules `SCHED_TF_HUNT`, `SCHED_TF_WANDER`,
  `SCHED_TF_GUARD`, `SCHED_TF_RETURN`; chase / search / investigate goals pass through `ClampGoal` when Defend is set.
- **Spawner**: sets `mission` from `tf_npc_test_mission` unless a keyvalue set it; `tf_npc_spawn` gains an optional `mission=` arg
  (test build).

### 4.6 Extensibility

New shared missions are a reserved bit plus one row in the precedence table (`MissionRule { bit, priority, IdleGoal goal, bool
constrains }`) and, if needed, one schedule; Escort (follow an entity, leash around it) and HoldArea (anchor = a map entity) reuse the
area code with a moving or named anchor. Future NPC types inherit the property from `CNpcBase`; bots pass their own `Inputs`.

## 5. Contract (signatures only)

```cpp
// game_shared/npc/tf_npc_mission.h
namespace tf_npc_mission {
using MissionMask = uint32_t;
enum Mission : uint32_t { kHunt = 1u << 0, kPatrol = 1u << 1, kDefend = 1u << 2 /* reserved: kEscort 1u<<3, kHoldArea 1u<<4 */ };
constexpr MissionMask kKnown = kHunt | kPatrol | kDefend;
enum class IdleGoal : uint8_t { Guard, Wander, Patrol, PatrolInArea, Hunt };
const char *IdleGoalName( IdleGoal g );
bool Parse( const char *text, MissionMask &out );          // "3", "hunt|patrol", "HUNT | defend"; false if nothing valid
int Format( MissionMask m, char *out, int size );           // "hunt|patrol", "none"
struct Inputs { MissionMask mask; float sinceContact, huntAfter; bool huntTargetAvailable, huntTargetInArea; };
IdleGoal ChooseIdleGoal( const Inputs &in );                // table 4.2
bool InsideArea( const tf_nav::Vec3 &anchor, float radius, const tf_nav::Vec3 &p );
float LeashRadius( MissionMask m, float radius );          // radius + 128 with Defend, else a very large value
int ClampGoal( const tf_nav::Graph &g, const tf_nav::Vec3 &anchor, float radius, int desired, tf_nav::AbilityMask am );
int PickWanderNode( const tf_nav::Graph &g, int from, tf_nav::AbilityMask am, const tf_nav::Vec3 &anchor, float radius, float minDist, float maxDist, float roll );
int BlurNode( const tf_nav::Graph &g, int node, tf_nav::AbilityMask am, float radius, float roll );
struct HuntCandidate { int entIndex; float pathCost; bool reachable; bool inArea; };
int ChooseHuntTarget( const HuntCandidate *c, int n, bool requireInArea );   // index into c, -1 if none
}

// server/npc/npc_base.h (additions)
class CNpcBase : public CBaseMonster {
public:
	tf_npc_mission::MissionMask Mission( void ) const; void SetMission( tf_npc_mission::MissionMask m ); bool MissionWasSet( void ) const;
	float DefendRadius( void ) const; void SetDefendRadius( float r );
	float HuntAfter( void ) const; void SetHuntAfter( float s );
	const Vector &Anchor( void ) const; void SetAnchor( const Vector &floorPoint );
	void NoteContact( void );                               // seen enemy, damage taken or dealt
	float SinceContact( void ) const;
protected:
	uint32_t m_iTfMission; int m_bTfMissionSet; float m_flTfDefendRadius, m_flTfHuntAfter, m_flTfLastContact; Vector m_vecTfAnchor;
};
```

## 6. Files to create / change

| File | Change |
|---|---|
| fork `game_shared/npc/tf_npc_mission.{h,cpp}` | new, pure |
| fork `game_shared/npc/tf_npc_types.{h,cpp}` | type row `defaultMission` (Patrol, Q7) |
| fork `server/npc/npc_base.{h,cpp}` | property, anchor, keyvalues, save/restore |
| fork `server/npc/npc_human.{h,cpp}` | idle-goal selection, four schedules, hunt task, leash on chase / search / investigate, `NoteContact` calls |
| fork `server/npc/tf_npc_spawner.{h,cpp}` | four cvars, test-build `tf_npc_mission`, `tf_npc_show_mission`, `tf_npc_info` fields |
| fork `client/tf_npc_selftest.cpp` | groups of 7.1 |
| fork `TACTICAL_FORCE.md` | section "NPC missions (P14f)" |
| hl `plans/.../p14f-npc-mission/evidence/` | logs, screenshots, the contact measurement |

No FGD change (no weapon; `npc_blackops` enters the FGD with the spawn-entity task, where `mission` becomes an FGD flag field).

## 7. Tests

### 7.1 Pure self-test additions (`tf_npc_selftest`)

- `TestMissionParse`: numbers, names, mixed case and spaces, unknown names ignored, unknown bits kept by the property but outside
  `kKnown` for the rules; `Format` of 0 ("none") and each combination.
- `TestIdleGoal`: every row of table 4.2, both sides of `hunt_after` and of `huntTargetAvailable` / `huntTargetInArea`.
- `TestArea`: `InsideArea` edges (radius, height 128), `LeashRadius` with and without Defend, `ClampGoal` (inside unchanged, outside
  -> nearest area node, area with no node -> -1), `PickWanderNode` range 64..256 and inside the area, `BlurNode` within 384 u and in
  the same component.
- `TestHuntTarget`: lowest cost wins, unreachable skipped, tie -> lower index, `requireInArea`, empty list -> -1.

### 7.2 In-game checks (test build, de_dust2_cz, in the P14f worktree's own dist)

1. Each mission with `tf_npc_mission` on one NPC and `tf_npc_show_mission 1`: guard (stays), wander (stays in its ring), patrol,
   hunt (runs to the standing player across the map), Patrol | Hunt (patrols, hunts after 20 s), Defend | Hunt (ignores a player
   outside the area, fights one inside), leash (lure a defender: it stops at the ring edge and returns).
2. **Contact measurement:** 4 NPCs, default mission (Hunt | Patrol), player standing still at 3 spots (CT spawn, mid, B site), 5 runs
   each: time to first `TFSHOT hit player`. Target: every run under 60 s. Same with `tf_npc_test_mission 2` (patrol only) for the
   comparison.
3. Save and load mid-hunt: mission, anchor and radius kept; hunting resumes.
4. Listen server + second client: hunters split across both players by path cost; no `Host_Error`.
5. Real build: NPCs hunt with the default mission; `tf_npc_mission` answers `Unknown command`.
6. Existing tests that must change: **none**.

## 8. Developer handoff (binding for this task)

- **Work in a separate git worktree** (for example `git worktree add D:\big-projects\hl-p14f -b features/p14f-npc-mission`, the
  fork submodule initialised inside it). Build the engine, the game (both kinds) and import the dev assets into **that worktree's own
  `dist\x64`** (the scripts resolve `ROOT` from their own folder). **Never build into, run from or write logs to
  `D:\big-projects\hl\dist\x64`**: the human plays from it.
- **Never kill a `xash3d.exe` you did not start.** Record the PIDs present before launching (`tasklist /fi "imagename eq xash3d.exe"`),
  and stop only the new PIDs your run created (`taskkill /pid <pid>`), never by image name.
- Use `-rodir D:/Games` (forward slash) for any second instance (P14d finding).

## 9. Risks

- Hunt with blurred intel is a form of omniscience; if it feels unfair the human can pick Q3 (b) or raise the blur.
- Many hunters converge on one player: the 15 s target hold and the path-cost choice spread them only a little; a later squad task
  could assign targets.

## 10. Done when

Self-tests pass; both builds clean; 7.2 logged in the worktree's dist with the contact measurement; `TACTICAL_FORCE.md` updated; fork
PR merged and tagged `tf-base-78`; hl PR (gitlink, evidence) merged.
