# P15cg.1: A bot stuck for a long time finds another route to its target: architecture design

- **Task:** P15cg.1 (`plans/2026-12-21_2026-12-25/p15cg1-bot-stuck-reroute/`), feature F15cg.1, decisions Q1 to Q6 and Q14 (goal.md, P15cg).
- **Depends on:** none. Build order Q14: third; may run in parallel with P15cg.2 / P15cg.3 (no shared files).
- **Branches:** fork `tf/p15cg1-bot-stuck-reroute` from the latest `tf-base-N`; hl `features/p15cg1-bot-stuck-reroute` (or the sprint branch).
- **Status: ready.** No existing self-test changes. No `.pwf` / `.tfnav` is ever written. Bots only (multiplayer); single-player NPCs unchanged (Q5).
- **Author:** architect agent, 2026-12-23. Code read at fork `519c3c0d` (`tf-base-338`); the de_dust2_cz waypoint file and BSP read with throw-away
  scripts (scratch folder, read-only). No production code.

## Goal

Every bot walk toward a goal has one "no progress" rule (remaining route not 1 m shorter in 8 s of meaning to move); on it the bot avoids the failed
stretch for the round, reroutes to the same target, else takes another target of the mission, else retries once and waits 5 s, forever; two different
bots failing the same link block it for the map with a `TFNAV` line; and the two bot-side bugs behind the de_dust2_cz T-spawn failure are fixed.

## Findings (code and map, confirmed)

1. **The short stuck rule never reaches its second stage.** `PathFollower::Update` returns `Stuck` and sets `m_active = false`
   (`game_shared/nav/tf_nav_follow.cpp:206-213`). `CTfBot::HandleStuck` stage 1 (`server/bot/tf_bot.cpp:439-451`) only queues a jump and a strafe;
   the next `StepWalk` gets `Idle` (the follower is inactive), which a task walk reads as **arrival** (`m_arrived = true`, `:540-546`) and the roam
   reads as "pause, then a new goal" (`:547-552`); the next `PlanTo` resets `m_stuckSteps = 0` (`:404`). So stage 2 (`ReportStuck`, the 30 s avoid,
   the re-plan, the P15bc.2 roam counter) is unreachable for bots. Evidence: across every bot log under `plans/`, 58 `TFBOT stuck ... jump and
   strafe` lines and **no** bot `re-planning` line (the `re-planning` hits are NPC logs).
2. **A mission walk that hits a stuck becomes a fake arrival.** `MoveStep` (`server/bot/tf_bot_mission_run.cpp:518-527`) takes `WalkTo` true as
   arrival and, for a carrier or a rusher outside the zone, walks **straight** at the site centre for 6 s (`m_directUntil`), then plans the same route
   again: an endless loop that keeps the bot moving near the spot.
3. **The de_dust2_cz node 396 failure is the takeoff rule, not the waypoint.** Link 221 -> 396 is a jump link (`kLinkJump`, SyPB velocity
   (-12 207 0)); node 221 floor z 128, node 396 is a mid-air waypoint (origin z 178, floor 142, radius 0) over the lower ground (node 397, floor 96).
   The BSP profile between them shows a **lip 32 u high** (z 128 -> 160) and 16 u thick at y -141 .. -125, then the drop to z 96. `TakeoffReady`
   (`server/nav/tf_nav_world.cpp:219-237`) computes the rise from the node floor (142 - 128 = **14 u**), so its "clear above" probe (hull bottom at
   feet + 16) is blocked by the 32 u lip and the probe rule never says "jump"; the near rule needs 40 u from node 396 but a bot pressed against the
   lip is 43 u from it. The bot walks into the lip, the 1 s rule makes it jump from a standstill (it cannot clear 32 u with no run-up), then finding 1
   and 2 loop it. Also the probe distance uses `tf_speed::kBaseMaxSpeed` whatever the bot's real speed. Physics check (sv_gravity 800, jump 268.3
   u/s): a takeoff with the hull front 23 to 76 u from the lip at 147.5 u/s clears it (lands on the lip, then drops to node 397).
4. **The P15cf.10 / .11 evidence ran with `tf_bot_debug 0`**, so the absence of `TFBOT stuck` lines there says nothing (those lines print only at
   debug >= 1, `tf_bot.cpp:448, 463`).
5. **Every path walk goes through `StepWalk`** (roam `RunNormal` `:250`; `WalkTo` `server/bot/tf_bot_brain.cpp:130-170` used by the mission, VIP,
   hunt, pickup, fetch, flee, shield-follow walks; `CoverStep` `:948`; the retreat `server/bot/tf_bot_retreat.cpp:503`). A direct walk (`WalkTo(
   direct )`, the last steps inside a zone) has no route.
6. **Learning today:** `tf_nav_world::ReportStuck` counts failures per ability mask and link (`kLearnFailures` 2, any agent, the same bot twice
   included) and the search filter skips a learned link for the map (`LearnedFilter`, `:80-95`). The bot's own `EdgeBlacklist` holds 4 entries
   (pinned by `client/tf_nav_selftest.cpp:565-583`) and is cleared at every spawn (`tf_bot.cpp:170`). `FindPath` is capped at
   `kSearchesPerFrame` 8 per frame (`Busy`).
7. Existing narrower rules stay: P15cf.10's flee (no nearer to its spot for 5 s -> another spot), P15cf.1's fetch give-up (10 s, a team rule).

## Decisions

| # | Decision |
|---|---|
| D1.1 | **No-progress watch** (Q1, Q2): per bot, `tf_bot_reroute::Watch`, fed by `StepWalk` on every path walk. The measure is the **remaining route length** to the follower's goal (`PathFollower::RemainingLength`: feet to the current target, plus the node-to-node lengths left, plus the last node to the final goal point, 3D, so climbing a ladder, swimming and falling toward the goal shrink it). Progress = the length drops at least `kNoProgressDistance` 39.37 u (1 m) below the best seen; then the best and the counted time restart. **No progress** = `kNoProgressSeconds` 8 s of counted time without that. Time counts only in a `StepWalk` frame whose status is `Moving` and whose command moves (forward or side not 0), and not while the bot fights (an enemy seen this tick, or the task is FightEnemy, AnswerHit or ThrowGrenade), waits for a teammate (the P15bb.5 spacing hold, `now - m_spaceHoldAt < 2.5`), or stands on / at a lift node (`kNodeLift` on the current or previous node). Frames that do not walk (hold, camp, guard, plant, defuse, pause, the ghost's wait or stalk, a breakable being shot, a direct walk) do not count and do not reset. A **goal change** (another goal node; a moving goal re-planned to another node) restarts the watch; an arrival resets it; any re-plan to the same goal re-bases the best length to the new route and keeps the counted time (a bot that keeps re-planning the same failing route is still caught). The watch is updated at most every 0.1 s per bot. |
| D1.2 | **The failed stretch** (Q3): the link the bot was on when it last made progress and the link it is on at detection (at most 2, deduplicated; a link with no start node, the walk to the first node, is not a stretch). |
| D1.3 | **Another route** (Q3): the failed links enter the bot's own blacklist **until the round ends** (`until` = far future; the list is cleared at the bot's spawn, at the new-round branch of `MissionStep`, and by `OnNavChanged`). In the game plays without rounds (team deathmatch, free for all, classic) "the round" is the bot's life (cleared at its respawn). The blacklist grows to 16 entries for bots (`EdgeBlacklist( 16 )`; the NPC default stays 4); the 30 s entries of the short rule share it. The bot then searches a route to the **same goal** at once. |
| D1.4 | **Shared learning** (Q3): each failed link is reported with `tf_nav_world::ReportNoProgress( kMask, from, to, reporterIndex )`; a pure ledger (`tf_nav::NoProgressLedger`) keeps the set of **distinct** reporting player indexes per link; at 2 different bots the link is blocked for the bot ability mask for the rest of the map (the learned table the search filter already reads) and the server logs, in both builds: `TFNAV no-progress from=<a> to=<b> at=(x y z)->(x y z) bots=<i>,<j> source=<waypoints|mesh> blocked`. The first report logs the same line with `reports=1` and no `blocked`. One bot failing a link many times never blocks it for others (edge case "a long block by a player"). Cleared at the map change (`LevelShutdown`). No file is written. The short rule's `ReportStuck` is unchanged. |
| D1.5 | **The fallback ladder** (Q4), pure (`tf_bot_reroute::Ladder::Next`), per bot and goal: on no progress -> **Reroute** if a route to the same goal avoids the failed stretch; else **OtherTarget** if the walk kind has another target of the same mission (D1.6); else **Retry** once: the bot's round entries for this goal's failed links are removed and the original route is searched with the map-level learned blocks ignored (`FindPath( ..., ignoreLearned = true )`), so the jump is tried again; on the next no progress for the same goal after a retry -> **Wait** 5 s (`kRetryWaitSeconds`: the bot stands, still fights), then the cycle restarts at Reroute. A `Busy` search defers the decision to the next frame (never read as "no route"). A goal change or an arrival resets the ladder. Never a teleport, never a suicide, never "give the mission up". Log, both builds: `TFBOT no-progress slot=<n> kind=<walk> goal=<node> remaining=<u> best=<u> counted=<s> links=<a>-><b>[,<c>-><d>] pos=(x y z)` and `TFBOT reroute slot=<n> step=<reroute|other-target|retry|wait> goal=<node> target=<node|-> nodes=<n>`. |
| D1.6 | **Another target of the same mission**, one handler per walk kind (`tf_bot_reroute::WalkKind`, a table of member handlers in `tf_bot_reroute_run.cpp`, no `if` chain spread through the tasks): **Site** (carry, rush, escort to a site, defend / camp walk, search): the bot vetoes that site for the round (`m_siteVeto` bit) and `MissionStep` replaces a vetoed `m_missionSite` by the nearest site not vetoed (the team plan is not changed; with every site vetoed the veto is cleared and the ladder goes on to Retry). **VipZone** (the VIP route to an escape zone): the zone is vetoed, `VipMoveStep` takes the nearest zone node not vetoed (`tf_bot_map::NearestVipZoneNodeExcept`). **Roam**: `AbandonRoamGoal( "no-progress" )` (the P15bc.2 pick-another, avoided 90 s). **Escape** (from the bomb): `m_escapeNode = -1` (re-picked away from the failed links). **Flee** (ghost): the P15cf.10 "another spot" pick. **Cover, Hunt, Pickup, Fetch, Guard, Retreat, FollowShield, VipFollow**: none (the goal is a person or an item, or the task re-chooses it every few seconds): the ladder goes to Retry / Wait. A new walk kind adds one row. |
| D1.7 | **The P15bc.2 roam rule is folded in** (Q2): `RunNormal` no longer calls `m_roamProgress.Note`; the roam walk is watched by D1.1 like every walk and its other target is D1.6 Roam. The pure `RoamProgress` type and its self-test stay unchanged (unused by the bot; removing them would change an existing test). `RoamStuckCount` stays in the short rule's stage 2. |
| D1.8 | **Fix 1, the short rule reaches its second stage** (finding 1): stage 1 of `HandleStuck` calls the new `PathFollower::Resume( now )` (re-activates the follower on the same path and node, restarts its progress clock), so a second stuck on that link within the window reaches stage 2 (report, 30 s avoid, re-plan) as documented; a follower status `Idle` right after a stuck is no longer read as arrival. The NPCs do not call `Resume` (unchanged). |
| D1.9 | **Fix 2, the takeoff finds the real ledge** (finding 3, Q6), bots only (`TakeoffReady( ..., findLedgeTop = true, runSpeed )`; NPCs keep the old call): when the step-height wall probe hits and the clear probe at the node rise fails, the clear probe is repeated at heights from node rise + 2 upward in 4 u steps up to the jump reach (`kJumpReachStand` 44 u, `kJumpReachCrouch` 62 u for a crouch-jump link); the first clear height minus 2 is the **true rise**; the bot takes off when the hull's gap to the face (from the wall probe's fraction at the longest look, 72 u) is below `TakeoffProbeDistance( trueRise, crouchJump, gravity, runSpeed )` with `runSpeed` = the bot's horizontal speed (at least `tf_speed::kMinMaxSpeed`). A ledge higher than the reach keeps today's behaviour (no takeoff; the rules above handle it). The pure decision is `tf_nav::TakeoffAtLedge`. |
| D1.10 | **Navigation sources** (P15cb, R1): the rule works on the graph whatever its source; waypoints still win (`tf_nav_source::Choose` untouched, `TestNavSourcePriority` unchanged); the `TFNAV` line names the source. |
| D1.11 | **Load:** each no-progress costs at most 2 searches (reroute, retry) under the existing per-frame cap; many bots stuck at once queue through `Busy`. |

## Database changes / API changes / Environment variables

None. Test build only: cvar `tf_dev_bot_hold_move <player# | 0>` (the bot's `Send` drops forward / side while its walk still means to move: a
deterministic no-progress on any map) and command `tf_test_botreroute` (below).

## Contract

```cpp
// game_shared/bot/tf_bot_reroute.h (new, pure)
namespace tf_bot_reroute
{
constexpr float kNoProgressSeconds = 8.0f, kNoProgressDistance = 39.37f, kRetryWaitSeconds = 5.0f, kWatchTick = 0.1f;
constexpr int kMaxFailedLinks = 2, kMaxLadderLinks = 4;
enum class WalkKind : unsigned char { Roam = 0, Site, Bomb, VipZone, VipFollow, Guard, Hunt, Cover, Pickup, Flee, Escape, Retreat, FollowShield, Count };
const char *WalkKindName( WalkKind k );
struct LinkRef { int from = -1, to = -1; };
struct Watch
{
	int goal = -1; float best = 0.0f; float counted = 0.0f; bool started = false;
	LinkRef atBest, now;			// the link when the best was set, the link now
};
// returns true on "no progress" (then the watch restarts); counts: D1.1 conditions; remaining: RemainingLength; NaN remaining = no change
bool Note( Watch &w, int goal, float remaining, LinkRef link, bool counts, float dt );
void Rebase( Watch &w, float remaining );	// a re-plan to the same goal
void Reset( Watch &w );
int FailedStretch( const Watch &w, LinkRef out[kMaxFailedLinks] );	// D1.2: 0..2 links, no from < 0, deduplicated
enum class Step : unsigned char { None = 0, Reroute, OtherTarget, Retry, Wait };
const char *StepName( Step s );
struct Facts { bool searchBusy, routeAvoiding, otherTarget; };
struct Ladder { int goal = -1; bool retried = false; float waitUntil = 0.0f; LinkRef links[kMaxLadderLinks]; int nLinks = 0; };
Step Next( Ladder &l, int goal, const Facts &f, float now );	// D1.5; a goal change resets l first
bool Waiting( const Ladder &l, float now );
void AddLinks( Ladder &l, const LinkRef *links, int n );		// remembered for the Retry clean-up
}

// game_shared/nav/tf_nav_follow.h: add
void Resume( float now );					// D1.8: active again on the same path and node, progress clock restarted (no-op when the path is empty)
float RemainingLength( const Graph &g, const Vec3 &feet ) const;	// D1.1; 0 when inactive
bool CurrentLink( int &from, int &to ) const;			// PrevNode -> CurrentNode; false when there is no previous node

// game_shared/nav/tf_nav_search.h: EdgeBlacklist
explicit EdgeBlacklist( int capacity = 4 );			// 1..kMaxBlacklist (16)
void Remove( int from, int to );

// game_shared/nav/tf_nav_noprogress.h (new, pure)
namespace tf_nav
{
class NoProgressLedger
{
public:
	int Report( int from, int to, int reporter );		// reporter 1..64; returns the number of distinct reporters of that link (0 for a bad argument)
	int Reporters( int from, int to, int *out, int maxOut ) const;
	void Clear( void );
	static constexpr int kBlockReporters = 2;
};
}

// game_shared/nav/tf_nav_takeoff.h: add
constexpr float kJumpReachStand = 44.0f, kJumpReachCrouch = 62.0f, kLedgeStep = 4.0f, kLedgeLookMax = 72.0f;
bool TakeoffAtLedge( float gap, float trueRise, bool crouchJump, float gravity, float runSpeed );	// gap < TakeoffProbeDistance( trueRise, ... ); trueRise above the reach -> false
int LedgeHeights( float nodeRise, bool crouchJump, float *out, int maxOut );	// the clear-probe heights of D1.9, ascending

// server/nav/tf_nav_world.h: change / add
tf_nav::SearchResult FindPath( int from, int to, tf_nav::AbilityMask m, const tf_nav::EdgeBlacklist *own, float now, tf_nav::Path &out,
	const tf_nav::ILinkCost *cost = nullptr, int dangerTeam = -1, bool ignoreLearned = false );	// D1.5 Retry
bool ReportNoProgress( tf_nav::AbilityMask m, int from, int to, int reporter );	// D1.4: true when this report blocked the link
bool TakeoffReady( edict_t *agent, const Vector &feet, const Vector &target, bool crouchJump, bool findLedgeTop = false, float runSpeed = 0.0f );	// D1.9

// server/bot/tf_bot.h (CTfBot): add
tf_bot_reroute::Watch m_rrWatch; tf_bot_reroute::Ladder m_rrLadder; float m_rrNextTick = 0.0f;
unsigned m_siteVeto = 0, m_vipZoneVeto = 0;			// D1.6, per round
void NoteWalkProgress( CBasePlayer *pl, const tf_nav::Steer &s, float fwd, float side, float dt );	// end of StepWalk
void OnNoProgress( CBasePlayer *pl );				// D1.2 - D1.6
tf_bot_reroute::WalkKind CurrentWalkKind( void ) const;
bool OtherTarget( tf_bot_reroute::WalkKind k );			// the D1.6 table; false = none
tf_nav::SearchResult PlanToResult( CBasePlayer *pl, int goal, bool ignoreLearned );	// PlanTo keeps its bool wrapper
// m_blacklist becomes EdgeBlacklist( 16 ); m_roamProgress is no longer used

// server/bot/tf_bot_map.h: add
int NearestVipZoneNodeExcept( const Vector &from, unsigned zoneVeto );
```

## Files to create / change (fork `redplane/PrimeXT`)

- New: `game_shared/bot/tf_bot_reroute.{h,cpp}`, `game_shared/nav/tf_nav_noprogress.{h,cpp}`, `server/bot/tf_bot_reroute_run.cpp` (the bot
  side of D1.1 - D1.6), `server/bot/tf_bot_reroute_test.cpp` (test build); CMake lists of both DLLs (the pure files also in the client for the
  self-tests).
- `game_shared/nav/tf_nav_follow.{h,cpp}` (`Resume`, `RemainingLength`, `CurrentLink`), `game_shared/nav/tf_nav_search.{h,cpp}` (capacity,
  `Remove`), `game_shared/nav/tf_nav_takeoff.{h,cpp}` (`TakeoffAtLedge`, `LedgeHeights`).
- `server/nav/tf_nav_world.{h,cpp}` (`FindPath( ignoreLearned )`, `ReportNoProgress` with the ledger and the log, `TakeoffReady( findLedgeTop,
  runSpeed )`, the ledger cleared in `LevelShutdown`).
- `server/bot/tf_bot.{h,cpp}` (`StepWalk` hook and the bot's `TakeoffReady` call, `HandleStuck` stage 1 `Resume`, `RunNormal` without
  `m_roamProgress`, `PlanTo` re-bases the watch, the 16-entry blacklist), `server/bot/tf_bot_mission_run.cpp` (new-round clear, site veto in
  `MissionStep` / `MoveStep`, VIP zone veto in `VipMoveStep`, escape re-pick), `server/bot/tf_bot_map.{h,cpp}`
  (`NearestVipZoneNodeExcept`), `server/bot/tf_bot_ghost_run.cpp` (the flee handler hook only).
- Tests: `client/tf_bot_selftest.cpp` and `client/tf_nav_selftest.cpp` (new rows only).
- `TACTICAL_FORCE.md` (bots: the no-progress rule, the ladder, the map learning; the takeoff ledge rule).
- hl: gitlink bump, `implementation-plan.md`, evidence.

## Tests to define

Client self-test `tf_bot_selftest` (pure, `tf_bot_reroute`):
- `TestNoProgressWatch`: 8.0 s counted with the remaining length within 39 u of the best -> true at 8.0, not at 7.9; a 40 u drop at 7 s restarts the
  clock (no trigger at 8 s, trigger at 15 s); `counts` false for 20 s -> no trigger and the counted time is kept (paused, not reset); a goal change
  at 7.5 s -> restarts; `Rebase` to a longer route keeps the counted time (trigger at 8 s total); a NaN remaining changes nothing; a falling bot whose
  remaining shrinks 50 u/s never triggers.
- `TestFailedStretch`: the same link at best and now -> 1 link; two links -> 2; a link with from -1 -> dropped; no link -> 0.
- `TestLadder`: route avoiding -> Reroute; no route + another target -> OtherTarget; no route + none -> Retry, then (same goal) Wait with
  `waitUntil = now + 5`, `Waiting` true until then, then the next no progress -> Reroute check again (the cycle restarts); Busy -> None and the ladder
  unchanged; a goal change resets `retried`; `AddLinks` keeps at most 4 (oldest dropped).
- `TestWalkKindNames`: every `WalkKind` below `Count` has a distinct non-empty name.

Client self-test `tf_nav_selftest` (pure):
- `TestFollowerRemaining`: a 3-node path: feet to target plus the two links plus the final goal offset; inactive -> 0; after reaching node 2 the
  length drops by the first link.
- `TestFollowerResume`: after `Stuck` the follower is inactive; `Resume` makes it active on the same node; the next `Update` without movement for
  1 s gives `Stuck` again with the same `blockedFrom` / `blockedTo`; `Resume` on an empty follower stays inactive.
- `TestBlacklistCapacity`: `EdgeBlacklist( 16 )` holds 16, the 17th replaces the oldest; capacity 0 or 40 is clamped to 1 / 16; `Remove` drops
  one entry and leaves the rest; the default (4) behaves exactly as `TestBlacklist` (unchanged).
- `TestNoProgressLedger`: one reporter twice -> 1; two reporters -> 2; per link and direction; bad arguments -> 0; `Clear`.
- `TestTakeoffLedge`: `TakeoffAtLedge` with true rise 32 at 147.5 u/s: gap 38 -> true, 40 -> false; rise 14 -> the old probe distance; rise 50
  standing (above 44) -> false, crouch-jump 50 -> true within its distance; run speed 68.75 -> a shorter distance than 147.5; `LedgeHeights( 14,
  false )` = 16, 20, ... 44.

Server in-game test `tf_test_botreroute` (test build, `server/bot/tf_bot_reroute_test.cpp`, `TFREROUTETEST <stage> PASS|FAIL <what>`):
- `hold <bot#>`: with `tf_dev_bot_hold_move` on a walking bot, `TFBOT no-progress` within 8.0-8.6 s (counted time), the failed links added to
  its blacklist, a `TFBOT reroute` line; a fighting bot (an enemy in sight) and a bot in the spacing hold do not trigger in 12 s.
- `ledger`: two bots held on the same link -> the link blocked for the map (`LinkBlocked` true, the `TFNAV no-progress ... blocked` line); one bot
  held twice -> not blocked.
- `ladder`: a held bot whose goal has no other route and no other target -> Retry then Wait 5 s then the cycle again; the bot is alive and on its
  mission throughout.
- `jump` (de_dust2_cz): a bot placed at node 221 ordered to node 397 takes off between 23 and 76 u from the lip (logged gap and horizontal speed),
  reaches node 396 and then 397 in at most 3 attempts; `TFBOTJUMP` lines per attempt (takeoff gap, speed, apex, landing z, result).
- `newround`: the round-avoid entries and the site veto are gone after a round restart; the map-level block stays.

Existing tests that must change: **none** (`TestBlacklist` keeps the default capacity 4; `RoamProgress` and `RoamStuckCount` tests unchanged;
`TestNavSourcePriority` unchanged).

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, `tf_bot_debug 1`)

- **de_dust2_cz** (a `.pwf` map: waypoints win; the log shows the source line), a Default match and a Ghost match with bots, before (base build) and
  after: counts of `TFBOT stuck`, `TFBOT no-progress`, `TFBOT reroute`, `TFNAV no-progress` lines; for each Rebel bot with a site A plan, the time it
  spends within 300 u of node 221 (-1499 -233) and the time it reaches a site (pass mark: never more than 8 s plus its re-plan time; each reaches a
  site); the `tf_test_botreroute jump` attempts; a screenshot of a bot taking the jump and one of a bot on another route.
- **cs_assault** (no `.pwf`: the navigation mesh `.tfnav`): `tf_test_botreroute hold` and `ledger` PASS, a bot rerouting around a held spot.
- Server frame time during a run with 8 bots held at one spot at once (`tf_test_botreroute stats`: max and mean frame gap).
- Self-test PASS lines (`TestNavSourcePriority` included); a real-build smoke run (quiet `engine.log`, no `Host_Error`); a single-player smoke run.

## Risks

- **Fix 1 changes live behaviour:** the short rule's documented second stage now runs, so `ReportStuck` blocks links more often (two failures of any
  agents, the same bot twice included, as designed in P14b). A transient block (a teammate in a doorway twice) can now close a link for the map; the
  existing P14r `ForgetNear` (an NPC death) is the only un-block. If the evidence shows good links closed, the follow-up is to count distinct
  reporters there too (not in scope without the human).
- Fix 2 is judged on de_dust2_cz and the `jump` stage; other `.pwf` maps may have other jump shapes (the no-progress rule covers what it does not).

## Done when

The new self-tests and every `tf_test_botreroute` stage pass with all existing tests unchanged, both builds compile, the de_dust2_cz evidence meets
the pass mark in a Default and a Ghost match, the navigation-mesh run passes, the smoke runs are clean, and `TACTICAL_FORCE.md` documents the rules.
