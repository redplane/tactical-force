# P15ct.7 Hostages follow their rescuer strictly - architecture design

- **Task:** 45, P15ct.7, feature F28 (to be added by the product owner to section P15ct of `features.md`; the product owner writes `description.txt`).
- **Follow-up answers (human 2026-12-29, verbatim, relayed by the coordinator):** "1. As long as the rescuer alive, hostage will follow him and ignore other rescuer 2. Hostage will follow rescuer, the coward ones just run randomly when rescuer dies and there is no other special force member nearby 3. Special force will prioritize rescueing hostage and take them to the rescue zone 4. I dont see hostages run to the rescue zone when it is safe, I want them to be more active". Answer 1 approves H97 and the `takeover` stage change; answer 2 adds the hand-over H104 below (section 2a); answer 3 is designed in task 43 (H110-H112); answer 4 is the new task 46 (P15ct.8, H105-H109).
- **Request (human 2026-12-29, verbatim):** "I saw that the hostages didnt follow the special force member well. So now, I want them to follow strictly to the one who rescued them." And: "I only care about the final result" (the architect picks the defaults; they are listed as decisions H96-H104 below).
- **Depends on:** 41 (P15ct.3 reversed spawns: the escort starts beside the hostages, which is the situation to show; branch from the `tf-base-N` that holds it). **Task 46 (P15ct.8, the zone run) and task 43 (P15ct.5) depend on this task:** its Special Force escort bots lead hostages that follow by these rules, and its leader pacing reads the follower lag defined here (`CNpcHostage::TrailLag`). Task 42 (P15ct.4) does not depend on it (Rebel side), but its hunters' evidence is best taken after it. Task 44 (P15ct.6) adds this task's checks to its acceptance runs. **Recommended order: 39, 40, 41, 45, 46, 42, 43, 44.**
- **Code read:** PrimeXT `tf-base-445` + 1 (worktree `D:\big-projects\hl-p15cs6`): `server/npc/npc_hostage.{h,cpp}` (`TypeThink`, `ServiceFight`, `StartFlee`, `ServiceMove`, `MoveTo`, `GetSchedule`, `BuildRoute`, `WaitForTurn`, `OnBodyInTheWay`, `HopToward`, `KeepLeaderCrouch`, `WantedSpeed`, `UpdateGaitRate`, `Call`, `StartFollowing`, `ServiceLeader`), `server/npc/npc_base_nav.cpp` (`BuildRoute`, `Replan`, `Move`, `FillRouteFromFollower`), `server/npc/npc_base_ai.cpp` (`TASK_TF_BUILD_PATH`), `game_shared/nav/tf_nav_follow.cpp` (`PathFollower::Start`), `game_shared/tf_hostage_rules.{h,cpp}` (`FollowStep`, `ReactToFight`, `DecideCall`, `LinkTurns`, `YieldsTo`, `NoRouteHop`), `game_shared/tf_hostage_control.{h,cpp}`, `server/bot/tf_bot_hostage_run.cpp` (`HostageLeadStep`, `LeaderLagAction`, the claim of a followed hostage), `game_shared/bot/tf_bot_hostage.h`, `server/tf_hostage_test.cpp` (stages `takeover`, `gunfight-neutral`, `lead`, `blocked*`, `link-*`), `client/tf_hostage_selftest.cpp`; the P15cm.6 evidence logs `plans/2026-12-21_2026-12-25/hostage-rescue/p15cm6-hostage-bots/evidence/extract-rounds-cs_italy.txt`.
- **Scope:** multiplayer only (the hostage round is multiplayer only, H3: single-player removes the hostages, so the SP/MP parity rule has nothing to run in SP; this is the named H3 exception, not a new one). Human and bot leaders alike. Default and Ghost game plays on cs_ maps and `tf_mode hostage`.
- **Branches:** PrimeXT `tf/p15ct7-strict-follow`; `hl` `features/p15ct7-strict-follow`.

## Goal

A hostage that a Special Force member called stays on him until it is rescued, he stops it (second Use) or he dies or leaves: it walks the path he actually walked, a short fixed distance behind him, at his pace (walking, running, crouching), catches up when it falls behind, never waits for a re-plan, a gunfight or another hostage, and gets moving again within about a second when something blocks it.

## Root cause (why a led hostage follows badly today)

Code evidence, `tf-base-445`; the numbers in brackets are the constants in force.

1. **It walks to a stale goal (the main cause).** `ServiceMove` calls `MoveTo( mv, leaderFeet )`, but `MoveTo` only re-plans when the goal moved more than `kReplanMove` [5 m] or every `kReplanGap` [10 s] (`npc_hostage.cpp` anonymous namespace). Between re-plans the hostage walks to where the leader *was*; when it gets there, `GetSchedule` keeps returning the walk schedule to the same old goal, which completes at once, so it stands until the leader is 5 m past that spot. A leader running at 147.5 u/s triggers a re-plan about every 1.3 s: the hostage moves in stop-go spurts and trails 5-10 m behind.
2. **It cannot catch up.** Its run is exactly `tf_speed::kBaseMaxSpeed` (147.5 u/s, `WantedSpeed`), the same as an unloaded leader's run; any gap it opens (a re-plan, a turn, a body) never closes while he keeps running.
3. **It walks while he runs.** `FollowStep` walks (68.75 u/s) from 3 m up to 5 m and only runs beyond 6 m (hysteresis): a running leader 4 m ahead pulls away at 79 u/s until the 6 m switch. The P15cm.6 evidence shows the bot leader's pace flapping between walk and run at a 6 m lag (`TFBOTH lead-pace ... lag=237` / `lag=133`, 30 times in 6 cs_italy rounds).
4. **It does not walk his path.** Every re-plan is a fresh graph route from the waypoint nearest the hostage (`CNpcBase::BuildRoute`, `PathFollower::Start` at index 0), which may lie behind it (it steps back first) and which takes the waypoint graph's way, not the leader's: off the graph, on stairs or ledges with no near waypoint, it waits with "no route" (`FollowStep` Wait, `kPathFailMemory` 1 s, then a 160 u `HopToward` only after `kNoRouteGrace` 2.5 s). Evidence: `TFHOSTAGE wait ... why=no-route dist=4.4m ... 6.8m`, 30 times in the same cs_italy rounds, all within 7 m of a leader who was in plain sight.
5. **A gunfight takes it off its rescuer.** `ServiceFight` / `ReactToFight`: a following neutral stands (`Paused`) for the whole fight plus 3 s of quiet (H21); a following coward is unfollowed (`StopFollowing( "gunfight" )`) and runs to cover, then cowers until a member presses Use within 2 m (H22). An escort is a gunfight by nature, so this fires exactly when following matters. Evidence: `TFHOSTAGE unfollow ... why=gunfight` then `flee ... trait=coward` in the same rounds.
6. **Its fellow followers stall it.** Followers of the same leader each plan their own route and meet in doorways: the narrow-link queue (H51: hold up to `kTurnHoldMax` 6 s, wait up to `kTurnWaitMax` 8 s), the body tie-break (H43: `kYieldAfter` 2 s, then step back 96 u and hold `kYieldHold` 3 s) and the blocked wait (`m_blockWaitUntil` 1 s per try). Evidence: `TFHOSTAGE blocked`, 44 times in the same rounds.
7. **Another member can take it over.** `DecideCall` lets any Special Force member's call take a following hostage (the `takeover` stage pins it): a teammate's stray Use moves it off its rescuer.

Causes 1-4 are a movement problem of every follower (bot or human leader); a bot leader hides some of it by walking, waiting and turning back (`LeaderLagAction`), a human leader does not, which is what the human saw. Causes 5-7 are rules that this request overrides for a hostage being rescued.

A test-build run was not needed to find the causes (the code paths and the old evidence agree); the developer measures the same numbers before and after the change (`tf_dev_hostage_strict 0` = today's follow), see Evidence.

## Decisions (architect defaults, per the human's "I only care about the final result"; recorded as H96-H103, the later decision wins over H1-H95)

| No. | Decision | Overrides |
|---|---|---|
| H96 | **Who is "the one who rescued it":** the Special Force member whose call made it follow (control state `LedBySf` and following him), or the member it was handed over to (H104). Strict follow lasts until it is rescued, he stops it (second Use), he dies, leaves or changes team (then the hand-over H104, else Lost H70-H72). | - |
| H97 | **No take-over while it follows its rescuer:** another Special Force member's call (human or bot) gets a new call result `Taken` (the hostage shakes its head, no lock); after the rescuer's stop (second Use, the hostage stands and stays his, H59) any Special Force member may call it again as today. A Rebel still cannot take a Special Force-led hostage (H76). | H18 / H20 / CLAUDE.md "another Special Force member can take over" (for a following hostage only) |
| H98 | **No gunfight reaction while it follows its rescuer:** a following neutral no longer pauses and a following coward no longer leaves him for cover; it keeps following (it plays the scared follow pose while a fight is near, as today). A hostage not following, or led by a Rebel, keeps H21 / H22. The call rules are unchanged (a neutral still refuses a call during a gunfight, a coward still yields beyond 2 m). A flashbang still blinds it and it stands while blinded (the flash is a weapon the Rebels may use on an escort). | H21 / H22 for a hostage that follows its Special Force rescuer |
| H99 | **It walks his path:** it follows a trail of the rescuer's own positions (recorded every 16 u while he leads, with his crouch, air, ladder and water state), not a fresh graph route; it may cut straight to a later point of the trail when the straight walk is clear; it uses the hostage graph (today's route machinery, H41-H44, H50-H53) only where the trail cannot be walked by a hostage (a jump or drop beyond H42's limits, a ladder, water, a crouch-jump, a teleport) and then rejoins the trail. | H23's "plan a route to the leader" (P15cm.3b) |
| H100 | **Distance and order:** the followers of one rescuer walk in single file on his trail, in the order they were called: the first 1.5 m behind him (along the trail), each next one 1.1 m further back. They stop at their place when he stops and move off as soon as he moves. | H23's 1.5-3 m band; H43's tie-break and H51's turn queue **between followers of the same rescuer** (the file order replaces them; both stay for every other body and for the graph fallback) |
| H101 | **Pace:** it matches his speed (walk when he walks, run when he runs, crouch-walk where and while he crouches, H69 kept) and, when behind its place, catches up at up to 1.15 x a man's run = **169.6 u/s (4.31 m/s, a hard run)** standing and 56.5 u/s crouched (`tf_speed::kBaseMaxSpeed` x 1.15 and `kMinCrouchSpeed` x 1.15; real units derived from `tf_speed`, no CS number). The walk / run animation follows the speed (`tf_speed::kRunThreshold` 75 u/s). | H23's "walks up to 5 m, runs beyond" |
| H102 | **Never stands stuck:** when it makes less than 16 u of progress in 1 s while it should move, it slides past the obstacle (the H43 slide), then after 1 more second takes the graph to a trail point 3 m further on, then (still stuck after 3 s in all) the straight hop toward him (P15cm.6b); a bot rescuer's turn-back (H50) stays as the last resort. No teleport, ever. | P15cm.6b's 2.5 s grace before a hop (for a strict follower) |
| H104 | **Hand-over when the rescuer dies (human answer 2):** at his death (or leaving / team change) and for the next 2 s, a hostage that followed him follows the nearest other living Special Force member (human or bot) within **10 m** of the hostage with a line of sight from its eyes to his body, at once, with no roll and whatever its trait (a coward too); a member it refuses (H32) is skipped; followers handed to the same member join the end of his file in their old order. Only when nobody qualifies does it become Lost and act by its trait as today: a coward makes its random runs (H70, "the coward ones just run randomly"), a neutral or brave hostage takes cover near the death spot (H71, H72 kept). A Lost hostage is called again by the normal call (H15-H17). | H70-H72 (they now apply only when no Special Force member is within 10 m in sight); the "never pick a new leader" consequence of the first version of this design |
| H103 | **Every led hostage moves this way** (H99-H102 also for a hostage a Rebel leads home: one movement code); the rule overrides H97 and H98 apply only to a hostage that follows its **Special Force** rescuer. | - |

Consequence the human accepted by "strictly" (answer 1: "As long as the rescuer alive, hostage will follow him"): a rescuer who stands still or goes AFK keeps his hostages with him until he is killed or stops them.

## Database changes

None.

## API changes

None (no HTTP API; no wire message change: the trail, the file order and the call result `Taken` are server-only; the characteristic still never leaves the server, H14).

## Environment variables

None. One test-build cvar (not a real-game setting): `tf_dev_hostage_strict` (default 1; 0 = today's follow, for the before / after evidence only; registered under `#ifdef TF_DEV_TESTS`, read through `tf_build::DebugLevel`-style accessor `tf_hostage_server::StrictFollowOn()`, always true in the real game).

## Design

### 1. Pure rules: `game_shared/tf_hostage_follow.{h,cpp}` (new, globbed by the client, server and menu CMake files like `tf_hostage_rules`; no engine calls)

```cpp
namespace tf_hostage_follow
{
constexpr float kUnitsPerMeter = 39.37f;
// H100: the file of followers
constexpr float kSlotFirst = 1.5f * kUnitsPerMeter;		// the first follower's place behind the rescuer, along his trail
constexpr float kSlotGap = 1.1f * kUnitsPerMeter;		// each next follower this much further back
constexpr int kMaxSlots = 8;					// order >= kMaxSlots takes the last place + kSlotGap per extra (no cap on followers, H20)
constexpr float kSlotTolerance = 0.3f * kUnitsPerMeter;	// within its place +/- this: it stands (when the rescuer stands)
// H99: the trail
constexpr float kTrailSpacing = 16.0f;				// a point every 16 u of the rescuer's movement (or at once when his state bits change)
constexpr int kTrailPoints = 512;				// a ring: 8192 u (208 m) of trail, more than the longest escort (cs_italy 108 m)
constexpr float kTrailCut = 96.0f;				// two samples farther apart than this (a teleport, a respawn, a test's PutPlayer): the trail restarts at the new point
constexpr float kShortcutReach = 3.0f * kUnitsPerMeter;	// it may cut to a later trail point within this when the straight walk is clear and no flagged segment lies between
constexpr float kDirectReach = 6.0f * kUnitsPerMeter, kDirectRise = 18.0f;	// the rescuer this near, on its floor, with a clear straight walk: it walks straight to its place
// H101: the pace
constexpr float kCatchUpFactor = 1.15f;				// x tf_speed::kBaseMaxSpeed (169.6 u/s) standing, x tf_speed::kMinCrouchSpeed (56.5 u/s) crouched
constexpr float kCatchUpGain = 1.5f;				// u/s of extra speed per u of excess distance (a 1 m excess: +59 u/s, capped)
// H102: stuck
constexpr float kStallProgress = 16.0f, kStallTime = 1.0f;	// less than 16 u of trail progress in 1 s while it should move: stalled
constexpr float kSlideFor = 1.0f, kGraphAheadFor = 2.0f, kHopAfter = 3.0f;	// the recovery ladder: slide, then the graph to a point kGraphAhead further on, then the hop
constexpr float kGraphAhead = 3.0f * kUnitsPerMeter;

enum TrailFlag : unsigned char { kTrailDucked = 1, kTrailAir = 2, kTrailLadder = 4, kTrailWater = 8 };
struct TrailPoint { float pos[3]; float time; unsigned char flags; };

class Trail
{
public:
	void Clear( void );
	// adds when the rescuer moved >= kTrailSpacing from the newest point or his flags changed; a sample farther than kTrailCut from the newest point clears the trail first (returns 2); 1 added, 0 not
	int Sample( const float feet[3], float time, unsigned char flags );
	int Count( void ) const;
	const TrailPoint &At( int i ) const;			// 0 = the oldest kept point, Count() - 1 = the newest
	float LengthFrom( int i, const float from[3] ) const;	// the walk from `from` to point i, then along the trail to the newest point
	int Nearest( const float p[3], int hint, float maxDist ) const;	// the trail point nearest p searching forward from hint (then the whole trail); -1 none within maxDist
	int PointBehindHead( float along ) const;		// the oldest point whose trail distance to the newest point is <= along (its place); -1 empty
	void DropBefore( int i );				// forget the points before i (the last follower has passed them)
	bool SegmentFlagged( int from, int to, unsigned char mask ) const;	// any point in [from, to] carries a flag of mask
};

float SlotDistance( int order );			// kSlotFirst + order x kSlotGap (order < 0 counts 0)
int FileOrder( const float *followStartTimes, int n, int me );	// its rank among the rescuer's followers by the time each started following (ties: the lower index first)

enum class Mode : unsigned char { Stand = 0, Direct, Trail, Graph };
struct ModeIn
{
	float excess;		// its trail distance to the rescuer minus its SlotDistance (u; negative = ahead of its place)
	bool leaderMoving;	// his horizontal speed > kStallProgress / kStallTime (16 u/s)
	bool directClear;	// the rescuer within kDirectReach and kDirectRise and the straight hull walk to its place is clear
	bool onTrail;		// a trail point within kShortcutReach of its feet with a clear straight walk to it
	bool nextSegmentWalkable;	// the trail from that point to its place carries no kTrailAir / kTrailLadder / kTrailWater flag that HostageMayTake refuses (a small hop or a drop within H42 is walkable)
	bool trailCut;		// the trail restarted after its current point (a teleport) or is empty
};
// excess <= kSlotTolerance and !leaderMoving -> Stand; directClear -> Direct; onTrail && nextSegmentWalkable && !trailCut -> Trail; else Graph
Mode DecideMode( const ModeIn &in );
// the speed it moves at (u/s): 0 for Stand; else leaderSpeed + kCatchUpGain x max( excess, 0 ), at least the walk (kMinMaxSpeed; crouched kMinCrouchSpeed) when excess > kSlotTolerance,
// at most kCatchUpFactor x the run (crouched: x kMinCrouchSpeed); excess < -kSlotTolerance (ahead of its place) -> the leader's speed x 0.8 (it lets the gap open)
float FollowSpeed( float leaderSpeed, float excess, bool ducked );
bool RunGait( float speed );				// speed > tf_speed::kRunThreshold
enum class Recover : unsigned char { None = 0, Slide, GraphAhead, Hop };
Recover RecoverStep( float stalledFor );		// < kStallTime None; < kStallTime + kSlideFor Slide; < kHopAfter GraphAhead; else Hop (then the ladder starts again)
// H97, H98: the overrides of a hostage that follows its Special Force rescuer
bool StrictRescue( bool following, bool ledBySf );	// following && ledBySf
const char *ModeName( Mode m );				// "stand" "direct" "trail" "graph"
const char *RecoverName( Recover r );			// "none" "slide" "graph-ahead" "hop"
}
```

`tf_hostage_rules` gets one new call fact and one new result (appended, so no existing value moves):

```cpp
// CallFacts: bool followsOtherSf = false;	// H97: it follows a living Special Force member who is not the caller (set by the server; the rescuer's own Use is callerIsLeader)
// CallResult: ..., RebelLead, Taken, Count	// CallResultName( Taken ) = "taken"
// DecideCall, Special Force rows: callerIsLeader -> StopFollow; OutOfReach as today; then followsOtherSf -> Taken (before Refused and the 2 m rule); the rest unchanged. A Rebel caller: unchanged (controlLedBySf -> ScaredOnly)
```

`ReactToFight`, `FollowStep`, `LinkTurns`, `YieldsTo`, `NoRouteHop` keep their meaning and their tests: `ReactToFight` still decides a hostage that is not a strict rescue (a Rebel-led or idle one), `FollowStep` / `NoRouteHop` / `LinkTurns` drive the graph fallback (Mode::Graph), `YieldsTo` every body that is not in the same file.

### 2. The hostage (`server/npc/npc_hostage.{h,cpp}`)

- **State (not saved: a hostage is created again at every round start):** `tf_hostage_follow::Trail m_trail; float m_followStart; tf_hostage_follow::Mode m_followMode; int m_trailIdx; float m_progressAt, m_progressAlong, m_stallSince; int m_recoverStep; float m_leaderSpeed;` plus the counters for the stats line.
- **Recording (every think, 0.1 s, while it follows):** `m_trail.Sample( leaderFeet, now, flags )` with `kTrailDucked` = `FL_DUCKING`, `kTrailAir` = not `FL_ONGROUND` and not on a ladder, `kTrailLadder` = `MOVETYPE_FLY` on a ladder, `kTrailWater` = `waterlevel >= 2`. `StartFollowing` clears the trail and samples the leader at once; the hostage's first stretch (it may be up to 15 m away, H15) is Direct or Graph to the oldest point. `m_leaderSpeed` = his horizontal speed, smoothed over 0.3 s. Each hostage keeps its own trail of its rescuer (a few kB; the rescuer's followers record the same points), so no new server-wide state is needed; `DropBefore` keeps it to the part still ahead of it.
- **`ServiceMove`, the following branch (replaces the `FollowStep` / `MoveTo( mv, lf )` tail when `StrictFollowOn()`):** after the existing early-outs (blinded, cowering, body yield, back-away, zone run, going home, Lost, not following), and without the `m_bPaused` early-out for a strict rescue:
  1. order = `FileOrder` over the living hostages that follow the same leader (by `m_followStart`); place = the trail point `PointBehindHead( SlotDistance( order ) )`; excess = `m_trail.LengthFrom( m_trailIdx, feet ) - SlotDistance( order )` (Direct mode: the straight distance).
  2. `DecideMode`; the speed is `FollowSpeed( m_leaderSpeed, excess, ducked )`, applied through `WantedSpeed` (`m_movementActivity` = `RunGait` ? `ACT_RUN` : `ACT_WALK`; `UpdateGaitRate` and `MoveAgent().stanceSpeed` already read `WantedSpeed`).
  3. **Stand:** stop, face the way he faces (the doorway step-aside stays as today).
  4. **Direct:** a single-segment route straight to its place (`BaseClass::BuildRoute` with the local move), refreshed when the place moved more than 16 u or every 0.3 s.
  5. **Trail:** the route window (`m_Route`, `ROUTE_SIZE` points, `bits_MF_TO_LOCATION`, the last one `bits_MF_IS_GOAL` = its place) is filled from the trail points from `m_trailIdx` on, every think (as `FillRouteFromFollower` fills it from the graph follower; the graph follower is cleared). Before filling, the shortcut: the newest trail point within `kShortcutReach` with a clear straight hull walk (at most 4 hull traces per think, never across a flagged segment) becomes `m_trailIdx`. `m_trailIdx` advances when its feet pass a point (projection). The hostage ducks on a `kTrailDucked` stretch and while the rescuer is ducked (`KeepLeaderCrouch` keeps H69; `SetDucked( false )` only off a ducked stretch and when he stands).
  6. **Graph:** today's code with the stale-goal fix: the goal is the first walkable trail point after the flagged or cut stretch (the **rejoin point**), else its place, else his feet; `MoveTo` re-plans a following goal when it moved more than **1 m** or every **0.5 s** while the walk has ended short of it (the 5 m / 10 s values stay for the cover, Lost, zone-run and home walks); `WaitForTurn` (H51) and the H43 tie-break apply here as today, and `FollowStep`'s Wait with no route plus `NoRouteHop` stay the fallback's answer. Back on the trail (`onTrail` and the segment walkable) it switches to Trail.
  7. **Stuck (H102):** while Mode is Direct / Trail / Graph and excess > `kSlotTolerance`, progress along the trail (or toward the goal) of less than `kStallProgress` in `kStallTime` starts `RecoverStep`: Slide = `tf_npc_move::WalkToward` sideways past the blocking body or corner toward the next trail point (the H43 slide); GraphAhead = Graph mode to the trail point `kGraphAhead` beyond its place-side current point; Hop = `HopToward( leaderFeet )`. Any progress resets the ladder. One `TFHOSTAGE stuck ent= leader= mode= step=<slide|graph-ahead|hop> for=<s>` line per step.
- **File order (H100):** a hostage behind another of the same file never runs the H43 tie-break or the H51 queue against it: when that hostage blocks it, it simply holds (Stand) until it moves; the one ahead never yields to the one behind. `OnBodyInTheWay` / `ResolveBlock` skip a body that follows the same leader; `WaitForTurn` is not called in Trail or Direct mode.
- **Gunfight (H98):** `ServiceFight`: when `tf_hostage_follow::StrictRescue( m_bFollowing, m_control.now == LedBySf )`, the reaction is None (no `StartFlee`, no pause); `m_lastFightSeen` is still noted, so the pose is `ScaredFollow`. A pause already running when the hostage is called is ended by `StartFollowing` (as today).
- **Call (H97):** `Call` sets `f.followsOtherSf = m_bFollowing && leader alive && leader is Special Force && leader != pl`; `CallResult::Taken` plays the `No` gesture, no voice lock, no caller lock, and logs as every call (`result=taken`). `StartFollowing` records `m_followStart = now`, clears the trail and the recovery state.
- **Accessors (for task 43 and the tests):** `float TrailLag( void ) const` (its excess, u; 0 when not following), `tf_hostage_follow::Mode FollowMode( void ) const`, `int FileOrderNow( void ) const`; test build: `DevTrailCount()`, `DevStallCount()`, `DevRecoverCount( Recover )`, `DevModeTime( Mode )`.
- **Log:** at the end of every follow (`StopFollowing`, rescue, death): `TFHOSTAGE follow-stats ent=<n> leader=<n> secs=<s> lag-avg=<m> lag-p95=<m> lag-max=<m> stand-behind=<s> modes=direct:<s>,trail:<s>,graph:<s> stalls=<n> recover=slide:<n>,graph-ahead:<n>,hop:<n> why=<rescued|called-off|leader-dead|...>` (lag = excess while the leader moves, from 0.1 s samples, kept in a 64-bucket histogram per hostage for the p95). Test build at `DebugLevel() >= 2`: a `TFHOSTAGE trail` line per second (mode, excess, speed, order).

### 2a. The hand-over (H104, `server/npc/npc_hostage.cpp` `ServiceLeader`, pure rule in `tf_hostage_follow`)

```cpp
constexpr float kHandoverReach = 10.0f * kUnitsPerMeter;	// H104: the other member must be within 10 m of the hostage (feet to feet)
constexpr float kHandoverWindow = 2.0f;				// s after the rescuer's death (a teammate arriving just behind still gets it)
struct HandoverCand { float dist; bool lineOfSight; bool alive; bool specialForce; bool refusedByHostage; bool isOldLeader; };
// the nearest candidate that is alive, Special Force, not the old leader, not refused, with a line of sight, dist <= kHandoverReach (edge inside); -1 none
int PickHandover( const HandoverCand *c, int n );
```

- `ServiceLeader`: when the reason is `leader-dead`, `leader-left` or `leader-team` and the control state was `LedBySf` **and it was following** (a hostage he had stopped is not handed over: it stays where he left it and is Lost as today), it builds the candidates from the living players (line of sight: a trace from its eyes to his body centre, ignoring monsters) and calls `PickHandover`. A pick -> `StartFollowing( newLeader, true )` (control `SfFollow`, no roll, the `Yes` gesture, the `Obeyed` voice), its trail starts again at the new leader, and one line `TFHOSTAGE handover ent=<n> from=<old> to=<new> dist=<m> trait=<t>`. No pick -> Lost as today, but the hostage keeps checking for `kHandoverWindow` s (every think) before its Lost plan starts (`m_handoverUntil`); a pick within the window cancels the Lost state (control `SfFollow` from Lost is already in the transition table).
- The bots need nothing new: a bot that finds a hostage following it adds it to its followers (`m_mine`, `HostageLeadStep`). Task 43 uses it: the escort walking 6-12 m ahead or the flanker near the leader is usually within 10 m and takes the hostages over at once.
- Log at the round's hostage summary: hand-overs per round.

### 3. The bots (`server/bot/tf_bot_hostage_run.cpp`), minimal in this task

- A bot never calls a hostage that follows a living Special Force member (already true: `DecideHostageTask` takes only callable hostages not following anybody); a `taken` result is counted like `refused` in the bot's call judging (no lock, it looks for another hostage).
- `HostageLeadStep` measures its lag from the followers' `TrailLag()` instead of the straight distance (a follower around a corner is not "lagging"); `LeaderLagAction`, `LeaderWalking` and their constants are unchanged (with strict follow they rarely fire; they stay the safety net). Task 43 builds the escort on this.

### 4. Server helpers (`server/tf_hostage_server.{h,cpp}`)

`bool StrictFollowOn( void );` (true in the real game; the test-build cvar `tf_dev_hostage_strict`), `int FollowersOf( int leaderIndex, CNpcHostage **out, int cap );` (the living hostages following him, for the file order and the stats).

## Tests to define

- `client/tf_hostage_selftest.cpp` (`tf_hostage_selftest`, every branch of the pure code):
  - **`TestFollowTrail` (new):** `Sample` below / at `kTrailSpacing`, a flag change adds at once, a sample beyond `kTrailCut` restarts (returns 2), the ring wraps after `kTrailPoints` and keeps order; `LengthFrom` on a straight and a bent trail; `Nearest` from a hint, from the start, none within reach (-1); `PointBehindHead` at 0, mid-trail, beyond the trail length (the oldest point), empty (-1); `DropBefore`; `SegmentFlagged` hit and miss.
  - **`TestFollowSlots` (new):** `SlotDistance` 0, 1, 7, 8, -1; `FileOrder` by start time, ties by index, a single follower 0.
  - **`TestFollowMode` (new):** every row of `DecideMode` in order (stand only when within tolerance and the leader still; a moving leader with excess 0 is not Stand; direct beats trail; trail needs onTrail, walkable and no cut; everything else Graph).
  - **`TestFollowSpeed` (new):** the leader standing and excess 0 -> 0; leader running 147.5 and excess 0 -> 147.5; excess 1 m -> capped at 169.6; leader walking 68.75 and excess 0.5 m -> 68.75 + 29.5; crouched cap 56.5; ahead of its place -> 0.8 x; excess above tolerance with a still leader -> at least the walk; `RunGait` at 75.0 (false) and 75.1 (true).
  - **`TestHandover` (new):** `PickHandover`: the nearest qualifying one wins; 10.0 m in, 10.01 m out; no line of sight, dead, Rebel, refused, the old leader each skipped; empty list -1; ties -> the first.
  - **`TestFollowRecover` (new):** `RecoverStep` at 0.99, 1.0, 1.99, 2.0, 2.99, 3.0 s; `StrictRescue` four combinations.
  - **`TestDecideCall`:** new cases only: a Special Force caller at 1 m on a hostage that follows another member -> `Taken`; the same out of reach -> `OutOfReach`; the rescuer himself -> `StopFollow` (the leader row first); a Rebel on it -> `ScaredOnly`; `followsOtherSf` false with `controlLedBySf` (a stopped hostage) -> the old rows (`Follow` at 1 m). `CallResultName( Taken )` = "taken". The existing cases are unchanged.
  - Unchanged and still passing: `TestReactToFight`, `TestFollowStep`, `TestLinkTurns`, the `YieldsTo`, `OnBlocked`, `NoRouteHop` and `BlocksLeader` tests.
- `client/tf_bot_selftest.cpp`: unchanged (`TestLeaderLagAction`, `TestLeaderWalk` keep passing).
- `server/tf_hostage_test.cpp` (`tf_test_hostage`, test build), **new stages:**
  - **`strict-follow [walk|run|crouch|mixed] [n]`:** a Special Force bot calls `n` (default 1, up to 4) hostages and then drives itself (its own `WalkTo`, real player movement, no teleport) along the hostage route to the zone that the `lead` stage builds, at the given pace (`mixed`: run, walk, a 5 m crouch stretch, run, two stops of 3 s); every 0.1 s it samples each follower's excess while the leader moves. **ok when**, for every follower: the 95th percentile of the excess <= 1.5 m and the maximum <= 4 m; it never stood still for more than 1.0 s while its excess was above 1 m and it was not blinded; after each stop of the leader it was within its place + 0.5 m within 2 s; the file order held (no follower passed another); it crouched on the crouch stretch; every follower was rescued. Prints the `follow-stats` numbers.
  - **`strict-fight`:** a neutral and a coward follow a Special Force bot that walks; five shots and impacts 8 m away (as `gunfight-coward`): ok when both still follow him, neither paused nor cowered, and both kept within the `strict-follow` lag limits for the next 10 s.
  - **`strict-takeover`:** a second Special Force bot (and then a second Special Force human-like caller: the host) calls the hostage that follows the first: ok when the result is `taken` and it still follows the first; the first stops it (second Use), the second calls at 1.7 m: `follow`.
  - **`strict-handover`:** two Special Force bots, one leads a hostage of each trait in turn, the second walks 5 m behind; the leader is killed (`tf_test_hostage` kill helper): ok when the hostage follows the second within 0.5 s (`handover` line, control `led-sf`, no Lost line), for a coward too; then the same with the second parked 15 m away out of sight: the hostage is Lost and acts by its trait (a coward makes a random run: `lost ... plan=runs`).
  - **`strict-stuck`:** a standing bot is put on the trail in the narrowest spot of a corridor just after the leader passed it (`blocked` stage geometry): ok when the follower's stall lasted less than 3 s before it moved on (slide, graph-ahead or hop: the `TFHOSTAGE stuck` lines), and it reached its place within 10 s.
  - **`strict-jump`:** the leader's route has a drop or a hop that `HostageMayTake` refuses on cs_ map geometry where one exists (else the stage `--` skips with the reason): ok when the hostage left the trail for the graph (`mode=graph` in the stats), rejoined it (`trail` time after the graph time) and never stood more than 3 s.
  - `cam strict` for the screenshots (behind and above the file).
- **Existing tests that must change** (approved: the human's answer 1 confirms `takeover`; the coordinator recorded `gunfight-neutral` as approved with it, 2026-12-29):
  1. `server/tf_hostage_test.cpp` stage **`takeover`**: today it passes when a second Special Force member's call takes over a following hostage (H18 / H20). With H97 that call must give `taken`. Change: the stage expects `taken` and the hostage still following the first member, then the first member's stop, then the second member's call -> `follow` (a take-over of a stopped hostage, still allowed).
  2. `server/tf_hostage_test.cpp` stage **`gunfight-neutral`**: today a neutral that follows a Special Force member pauses in a gunfight (H21). With H98 it no longer pauses for its rescuer. Change: the stage's leader becomes a Rebel bot within 2 m (`RebelLead`), so it keeps pinning H21 for a hostage that is not a strict rescue; the Special Force case moves to the new `strict-fight` stage.
  - Every other stage keeps passing unchanged: `lead` (its leader is moved node to node: a sample beyond `kTrailCut` restarts the trail, so the hostage uses Direct / Graph as today), `doorway`, `blocked`, `blocked-hostage` (standing hostages, not a file), `link-*` (the leader is put on the far side: Graph), `link-refused` (no route: the fallback still waits), `leader-duck`, `leader-dead` and the `lost-*` stages (they need no other Special Force member within 10 m in sight of the hostage when the leader dies: if a stage leaves the second bot nearby, the developer parks it farther away, a set-up change only, the expectations stay), `cull`, `gunfight-coward` (the coward is not following), `real-shot`, the memory, radar, kill-cam and control stages.

## Files to create / change (PrimeXT)

- Create: `game_shared/tf_hostage_follow.{h,cpp}`.
- Change: `game_shared/tf_hostage_rules.{h,cpp}` (`CallFacts::followsOtherSf`, `CallResult::Taken`, `DecideCall`, `CallResultName`), `server/npc/npc_hostage.{h,cpp}` (trail, modes, file order, speed, stuck ladder, `ServiceFight` override, `Call`, accessors, `follow-stats`, the `MoveTo` follow re-plan values), `server/tf_hostage_server.{h,cpp}` (`StrictFollowOn`, `FollowersOf`, the test-build cvar), `server/bot/tf_bot_hostage_run.cpp` (`taken` judging, lag from `TrailLag`), `server/tf_hostage_test.cpp` (new stages, the two changed stages), `client/tf_hostage_selftest.cpp` (new tests), the CMake source lists of client, server and menu if they list `game_shared` files by name, `TACTICAL_FORCE.md` ("Hostage rescue on cs_ maps": a subsection "Strict follow (P15ct.7, H96-H103)").
- `hl`: this design, `evidence.md` and small images in this folder, the gitlink. `CLAUDE.md` and the three agent wiring blocks are updated by task 44 (P15ct.6) with the rest of P15ct: in the "Hostage rescue" bullet, "Call and follow" becomes "the followers of a Special Force rescuer walk his trail in single file 1.5 m + 1.1 m per place behind him at his pace (catch-up 4.31 m/s), the graph only where a hostage cannot walk his trail; no take-over while it follows him; no gunfight pause or flight while it follows him; when he dies it follows the nearest other Special Force member within 10 m in sight, else it is Lost (H96-H104)".

## Contract summary

The `tf_hostage_follow` block above; `tf_hostage_rules::CallFacts::followsOtherSf`, `CallResult::Taken`; `CNpcHostage::TrailLag`, `FollowMode`, `FileOrderNow`; `tf_hostage_server::StrictFollowOn`, `FollowersOf`; log lines `TFHOSTAGE follow-stats`, `TFHOSTAGE stuck`, `TFHOSTAGE trail` (test build), `TFHOSTAGE call ... result=taken`.

## Draft acceptance criteria (for the product owner's `description.txt`)

1. A hostage called by a Special Force member follows only him until it is rescued, he stops it, or he dies, leaves or changes team; another member's Use on it does nothing but a head shake (`taken`) while it follows him.
2. It walks his path: around the same corners, through the same doors, crouched where he crouched; it leaves his path only where a hostage cannot go (a jump or drop beyond its limits, a ladder, water) and rejoins it.
3. With one to four followers, while he moves: each follower stays at its place in a single file (1.5 m behind him, then 1.1 m apart), at most 1.5 m further back 95 % of the time and never more than 4 m; when he stops they close up within 2 s; when he runs they run, when he walks they walk.
4. A gunfight does not stop or scatter hostages following their rescuer (no pause, no flight to cover); a flashbang still blinds them for its time.
5. When the rescuer dies, his hostages follow the nearest other Special Force member within 10 m in sight at once (every trait); with nobody there they are Lost, and a coward runs off at random.
6. Blocked by a body or a corner, a follower is moving again within 3 s (slide, a short detour or the hop), never by teleport.
7. Everything else of the hostage round is unchanged (calls and their rolls, refusals, the Rebel lead home, Lost after the leader's death, the zone run, rescues and frags, the bots' hold-fire rule).
8. The new and changed stages and self-tests pass on cs_office, cs_italy, cs_assault and cs_siege; the before / after numbers are in the evidence; clean x64 real and test builds; a real-build smoke run.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

- **Before / after:** `tf_test_hostage strict-follow run 3` and `mixed 3` with `tf_dev_hostage_strict 0` (today's follow) and 1 on cs_office, cs_italy, cs_assault and cs_siege: a table per map of lag p95 / max, standing-behind seconds, stalls; the "before" rows show the root cause numbers (stop-go, 5-10 m lag).
- The `strict-fight`, `strict-takeover`, `strict-handover`, `strict-stuck` and `strict-jump` stages, and every existing hostage stage (with the two changed ones) on cs_office and cs_italy; `tf_hostage_selftest` and `tf_bot_selftest` all pass; `TestNavSourcePriority` passes and one stage runs on a map with a `.pwf` (waypoints win: the graph fallback uses the waypoints).
- Natural rounds (with task 41 merged; task 43 not required, today's bot lead is enough): Default 5 v 5 bots + the host spectating on cs_office and cs_italy, at least 3 rounds each in which a Special Force bot leads hostages: the `follow-stats` lines (average, p95, max lag; stalls; modes) per escort, and screenshots of a file of hostages behind a running and a crouching leader (side and behind views, small images). The human-leader case is covered by the `strict-follow` stage, whose leader moves with real player movement, not teleports.
- A real-build smoke run (`scripts\smoke-map.bat` on cs_office, quiet `engine.log`, no `Host_Error`).

## Done when

The tests above pass, the evidence shows the strict follow on the four maps with the before / after numbers, the two changed stages are confirmed by the human, `TACTICAL_FORCE.md` holds the H96-H104 rules, clean x64 real and test builds, PRs merged, `tf-base-N+1` tagged and the gitlink bumped.

## Status

**Ready** (2026-12-29): the two existing test changes are approved (the human's answer 1 and the coordinator's record); H96-H104 are decided. The developer starts once task 41 is merged.
