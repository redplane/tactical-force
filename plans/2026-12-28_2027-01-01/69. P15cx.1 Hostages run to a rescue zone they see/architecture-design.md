# 69. P15cx.1 Hostages run to a rescue zone they see - architecture design

- **Task:** folder 69, P15cx.1, feature F50. Decisions H144-H147 (`hostage-rescue-p15cx/proposal.md` section 5b; analysis in section 3).
- **Depends on:** none. **Needed by:** 73.
- **Status:** ready. The rewrite of `TestRunReach`, `TestSafe`, `TestMayRun` and the `saferun-*` / `zonerun-*` stages was approved by the human
  on 2027-01-01 ("About the rest, I approve", proposal section 6).
- **Conventions followed:** `CLAUDE.md` (fork workflow `tf/<slug>` from the latest `tf-base-N`, test build for evidence, `TF...` log lines in
  both builds, test-only code under `#ifdef TF_DEV_TESTS`), the existing hostage code layout (pure rules in `game_shared/tf_hostage_*`, checked
  by `client/tf_hostage_selftest.cpp`; server code in `server/npc/npc_hostage.*` and `server/tf_hostage_server.*`). No guidelines submodule
  is installed.

## Goal

A hostage (Held, Lost, cowering or following a Special Force player) that sees a rescue zone within 50 m in a straight line, has a hostage
route of at most 75 m to it and is safe runs into it by itself.

## Why it never happened (summary of proposal section 3)

Today's start rule (`CNpcHostage::TryStartZoneRun`, `tf_hostage_lost::MayRun`) needs a route within 80 / 50 / 30 m, no Special Force member
within 20 m, 10 s of Live and a zone with no Rebel within 12 m, and it never applies to a following hostage. On the stock cs_ maps the
hostages start 60-110 m of route from the zones (`hold why=far` dominated task 46's natural rounds) and since P15cv the Rebels stand near the
zones. This task changes the trigger (sight and distance, every trait alike, following hostages too) and the safety rule (H147).

## Database changes

None.

## API changes

None (no network message, no user message, no cvar in the real game). The `TFHostage` / `TFHostHP` messages are unchanged; the HP bar goes
by itself because the control state leaves Led by Special Force.

## Environment variables

None. Existing test-build cvar kept: `tf_dev_hostage_zonerun` (0 stops every run start, for stages that pin other behaviour).

## Design

### 1. Pure rules (`game_shared/tf_hostage_lost.{h,cpp}`)

Replace the P15ct.8 reach rule. Removed: `kRunReachBrave/Neutral/Coward`, `RunReach`, `kWaitForSf`, `kRoundStartHold`, `kZoneRebelRadius`,
`SafetyIn::zoneHeld`, `RunIn::sfSeenNear`, `RunIn::liveFor`. Kept unchanged: `QuietWindow`, `kQuietRadius`, `kRebelHeard`,
`kRouteRebelRadius`, `kRouteSampleStep`, `kRunRebelSeen`, `ZoneRunReactionFor`, `RunReaction` (H108), the scatter constants, `LostPlan*`.

```cpp
namespace tf_hostage_lost
{
constexpr float kSeeReach = 50.0f * 39.37f;	// H144: straight line from the eyes to the nearest point of the zone
constexpr float kRouteCap = 75.0f * 39.37f;	// H144: the hostage route to that zone
constexpr float kRejoinRadius = 10.0f * 39.37f;	// a run-ahead that ends without the rescue: back to its leader when he is this near and in sight

bool ZoneInReach( bool lineOfSight, float straightU );		// lineOfSight && 0 <= straightU <= kSeeReach (NaN -> false)
bool RouteWithinCap( float routeU );				// 0 <= routeU <= kRouteCap (< 0 = no route -> false; NaN -> false)

struct SafetyIn
{
	float sinceFight;	// s since the last shot, impact or blast within kQuietRadius of the hostage or of the route's goal (1e9 = never)
	float sinceRebelSeen;	// s since it last saw a living Rebel (H9 rule: line of sight, 25 m, never a ghost)
	float nearestRebel;	// u, any living Rebel, ghosts included
	bool routeWatched;	// a living Rebel (ghosts included) within kRouteRebelRadius of a route sample with a line of sight to it (the old zone check folded in: the route ends in the zone)
};
bool Safe( tf_hostage_rules::Trait t, const SafetyIn &s );		// H147: window met for fight and Rebel seen, nearestRebel > kRebelHeard, !routeWatched
const char *UnsafeWhy( tf_hostage_rules::Trait t, const SafetyIn &s );	// first failing of "fight" "rebel-seen" "rebel-near" "route"; nullptr when safe

struct RunIn
{
	tf_hostage_rules::Trait trait;
	tf_hostage_control::Control control;	// Held, Lost or LedBySf may run; EscapingAlone, Rescued, Dead never
	bool cowerWalking;			// a coward on its way to cover (m_coverPhase 1 or 2) does not start yet
	bool blinded;
	bool lineOfSight;			// a clear line from its eyes to a sampled point of the zone
	float straightU;			// eyes to the nearest point of the zone's box (u)
	float routeU;				// hostage route to the zone's goal (u); < 0 none
	bool safe;				// Safe( trait, ... )
};
enum class HoldWhy : unsigned char { None = 0, Control, Blinded, NotSeen, Far, NoRoute, RouteLong, Fight, RebelSeen, RebelNear, Route };
// the first reason in the enum order (Control, Blinded, NotSeen, Far, NoRoute, RouteLong; then the safety reason the caller passes); None = may run
HoldWhy HoldWhyFor( const RunIn &in, const char *unsafeWhy );
bool MayRun( const RunIn &in );						// HoldWhyFor( in, in.safe ? nullptr : "fight" ) == None
const char *HoldWhyName( HoldWhy w );					// "" "control" "blinded" "not-seen" "far" "no-route" "route-long" "fight" "rebel-seen" "rebel-near" "route"

// H146: a run that started from Led by Special Force (a run-ahead) and ended without the rescue (cover too long, stuck, no route)
enum class AfterRunAhead : unsigned char { Rejoin = 0, Lost };
AfterRunAhead AfterRunAheadFor( bool leaderAliveSf, float leaderDistU, bool leaderSeen );	// Rejoin when alive on Special Force, within kRejoinRadius and in sight; else Lost
// H146: the frag of a run-ahead rescue goes to the leader it left while he is connected and still on Special Force (alive or dead)
bool RunAheadFragTo( bool leaderConnected, bool leaderOnSf );
}
```

Every trait uses the same 50 m (H145); the traits still differ by `QuietWindow` (3 / 5 / 8 s) and by `RunReaction` on the way (H108).

### 2. Control table (`game_shared/tf_hostage_control.{h,cpp}`)

- New event `Event::RunAhead` (appended before `Count`, name `"run-ahead"`): `Transition( LedBySf, RunAhead ) = EscapingAlone`; every other
  state keeps itself.
- `ControlState` gains `int runAheadLeader = 0`: `Apply` stores the leader it had when `RunAhead` moves it to Escaping alone, keeps
  `beforeRun = LedBySf`, and clears it on `RoundStart`, `Rescued`, `Killed` and `SfFollow`.
- `ZoneRunEnd` with `beforeRun == LedBySf` goes to **Lost** in the table; the server then applies `SfFollow` with the old leader when
  `AfterRunAheadFor` says Rejoin (so the strict follow continues, no roll, as the hand-over does).
- `RescuableInZone` is unchanged (Escaping alone is rescued on arrival).

### 3. Zone sight (`server/tf_hostage_server.{h,cpp}`)

```cpp
struct SeenZone { int zone; float straightU; Vector point; };	// point = the zone's floor point (its rescue goal) for logs
// the zones whose box is within range of `eye` (straight line to the nearest box point) and to which a clear line exists from `eye` to at least one
// sampled point of the zone: the nearest box point (pulled 8 u inside), the floor rescue point + 36 u, the centre and the four upper box corners pulled
// 8 u inside (at most 7 traces per zone, stopping at the first clear one; ignore_monsters, ignore_glass as today, so a window counts and a wall does not);
// sorted by straightU; returns the count written (at most cap)
int ZonesSeenFrom( const Vector &eye, float range, SeenZone *out, int cap );
```

`ZoneSeenFrom` (used by today's logs) becomes a wrapper that returns the first of `ZonesSeenFrom`. The circle zone (4 m round an
`info_player_start`) is already stored as its box; the 50 m is measured to the box (edge case "far corner of a large brush": the distance is
to the nearest point, the sight to any sampled point).

### 4. Hostage (`server/npc/npc_hostage.{h,cpp}`)

- `PlanZoneRoute( feet, now, maxStraight, out )` gains `unsigned zoneMask` (bit i = zone i may be used; `~0u` keeps today's callers). The
  zone-run start passes the mask of the seen zones within 50 m; the search keeps the shortest route among them. Edge case "several zones in
  sight": taking the shortest route among all seen zones in reach covers "the nearest fails the cap, try the next".
- `TryStartZoneRun( now )` rewritten in this order (cheap first, every `kZoneCheckGap` 1 s as today, still at most 2 route searches per frame
  for all hostages via `TakeRunSearch`):
  1. control Held, Lost or Led by Special Force (following or stopped by its rescuer), not blinded, not a coward still walking to cover;
  2. `ZonesSeenFrom( eyes, kSeeReach, ... )`: none -> `hold why=not-seen` (when a zone box is within 50 m but unseen) or `far`;
  3. the quiet / Rebel facts (`SinceFight`, `m_lastRebelSeen`, `NearestRebelDist`) -> `fight` / `rebel-seen` / `rebel-near`;
  4. the route search with the zone mask: none -> `no-route`; longer than `kRouteCap` -> `route-long`;
  5. `RebelsWatch( route samples, kRouteRebelRadius )` -> `route`;
  6. start. From Held / Lost: `RaiseControl( ZoneRunStart )` as today. From Led by Special Force: `StopFollowing( "run-ahead" )` without
     the stop voice and the leader's lock, `RaiseControl( RunAhead )`, keep the leader in a new `EHANDLE m_hRunAheadLeader`.
  The holds `round-start` and `sf-near` are removed (H147). Log:
  `TFHOSTAGE zone-run ent=%d trait=%s zone=%d len=%.0f start (from %s) goal=(...) inside=%d safe-for=%.1f sees-zone=1 dist=%.1f leader=%d`.
- The think: today a following hostage never reaches `TryStartZoneRun` (the call sits behind `!m_bFollowing`). Add one call in the follow
  branch (same 1 s gap) so a following hostage is checked too; the hold log is rate-limited as today (10 s per hostage).
- `EndZoneRun( why, retryIn )`: when the control's `beforeRun` was Led by Special Force, apply `AfterRunAheadFor( leader alive on Special
  Force, distance, line of sight )`: Rejoin -> `SetLeader( leader )` + `RaiseControl( SfFollow, leader )` with no roll
  (`TFHOSTAGE zone-run ent=%d end why=%s after=rejoin leader=%d`), Lost -> the Lost plan as today (`after=lost`).
- `Rescue()`: when the hostage was Escaping alone and `m_hRunAheadLeader` is a connected player still on Special Force
  (`RunAheadFragTo`), he gets `AddPoints( 1, TRUE )` and the log reads `TFHOSTAGE rescue ent=%d leader=%d trait=%s frag=1 why=zone-run run-ahead=1`;
  `OnHostageRescued( this, player )` gets that player (the RESCUED count and the round result are unchanged: an alone rescue already counts,
  H124).
- A Special Force call on a running hostage keeps working (strict follow takes it: `SfFollow` from Escaping alone, today's code).
- Edge cases handled here: several followers of one leader each decide alone (each runs its own check); a leader's Use on a hostage that
  just ran ahead is a normal call (the hostage is no longer his follower); a hostage killed while running counts for the Rebels as any death;
  a map with no hostage route to any zone (cs_assault) logs `hold why=no-route` at most once per round per hostage (a per-round flag instead of
  the 10 s gap for this reason only).

### 5. Logs (both builds)

`TFHOSTAGE zone-run ... hold why=<HoldWhyName> len=<m> dist=<m>`; `... start ... sees-zone=1 dist= leader=`; `... end why= after=rejoin|lost`;
`TFHOSTAGE rescue ... run-ahead=1`; the existing round summary line (`zone-runs-last-round= alone=`) gains `ahead=<n>` (runs that started
from Led by Special Force) and `holds=<why>:<n>,...` (the hold reasons of the round), which gives the AC1 / AC11 numbers without a script.

## Tests to define

**Client self-test `client/tf_hostage_selftest.cpp`** (registered where the current tests are):
- `TestSeeReach` (replaces `TestRunReach`): `ZoneInReach` true at 0 and exactly 50 m with sight, false at 50.01 m, false without sight, NaN
  false; `RouteWithinCap` true at 0 and 75 m, false at 75.01 m, -1 and NaN; `QuietWindow` 3 / 5 / 8 s and out of range 5 s (kept checks);
  constants 50 m, 75 m, 10 m rejoin, 15 m quiet radius, 8 m heard, 10 m route radius, 15 m on-the-way sight.
- `TestSafe` (rewritten): per trait, calm is safe; fight inside the window -> `fight`; Rebel seen inside the window -> `rebel-seen`; Rebel
  at 8 m -> `rebel-near`; watched route -> `route`; window exactly met and Rebel at 8.01 m safe; all bad -> `fight` first (order).
- `TestMayRun` (rewritten): Held, Lost and Led by Special Force with sight, 50 m, route 75 m and safe may run; Escaping alone, Rescued, Dead,
  out of range control -> `control`; blinded -> `blinded`; coward walking to cover -> `control`; no sight -> `not-seen`; 50.01 m -> `far`;
  route -1 -> `no-route`; 75.01 m -> `route-long`; unsafe -> the passed reason; every trait the same 50 m (H145); `HoldWhyName` for every
  value and "" out of range.
- `TestAfterRunAhead` (new): alive on Special Force, 10 m, seen -> Rejoin; 10.01 m, not seen, dead or not on Special Force -> Lost;
  `RunAheadFragTo` true only when connected and on Special Force.
- The control table test (today's every-pair check of `Transition`): add the `RunAhead` column (LedBySf -> EscapingAlone, others unchanged)
  and the `Apply` cases: `runAheadLeader` kept, `ZoneRunEnd` after a run-ahead -> Lost, cleared by `SfFollow`, `Rescued`, `Killed`,
  `RoundStart`. Additive: no existing row changes.

**Server test-build stages `server/tf_hostage_test.cpp` (`tf_test_hostage`)**, rewritten (approved):
- `saferun-<coward|neutral|brave>`: other players parked out of sight; the hostage (forced trait) is placed (a) with a zone in sight at
  more than 50 m -> `hold why=far` for 10 s; (b) within 50 m behind a wall -> `hold why=not-seen`; (c) within 50 m in sight with a route over
  75 m where the map has one (`--` otherwise) -> `route-long`; (d) within 50 m in sight with a route of at most 75 m -> run starts, rescued
  alone, `sees-zone=1`. Same 50 m for every trait.
- `saferun-unsafe [trait]`: a fight inside the window (`fight`), a Rebel bot seen (`rebel-seen`), a Rebel at 6 m (`rebel-near`), a Rebel
  watching the route (`route`), then: a Special Force bot in sight within 15 m and the first 10 s of Live **no longer hold** (AC7: the run
  starts).
- `saferun-follow` (new): a Special Force bot leads a neutral hostage; both are placed so the zone is in sight 30-45 m away; the hostage
  leaves him (`start (from led-sf) ... leader=<bot>`), is rescued alone, the leader's frags +1, the `TFHostHP` bar for that hostage is
  removed when it leaves (log of the HP send), RESCUED +1 in `TFHostage`; a second variant parks a Rebel on the route so the run turns to
  cover and ends with `after=rejoin` (leader within 10 m) or `after=lost`.
- `saferun-cower`: kept (a coward in hiding comes out and runs when safe), now with a zone in sight within 50 m.
- `zonerun-<trait> [fight]`: the out-of-range step uses 55 m in sight instead of reach + 5 m; the reactions on the way (H108) as today.

**Existing tests that must change:** `TestRunReach`, `TestSafe`, `TestMayRun`, the stages `saferun-*` and `zonerun-*` (approved by the human
2027-01-01). Not deleted without the replacements above.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx1-zone-run-sight`)

- `game_shared/tf_hostage_lost.h`, `game_shared/tf_hostage_lost.cpp`
- `game_shared/tf_hostage_control.h`, `game_shared/tf_hostage_control.cpp`
- `server/tf_hostage_server.h`, `server/tf_hostage_server.cpp`
- `server/npc/npc_hostage.h`, `server/npc/npc_hostage.cpp`
- `client/tf_hostage_selftest.cpp`
- `server/tf_hostage_test.cpp`
- `TACTICAL_FORCE.md` is updated in task 73 (not here).
- hl repo: `plans/2026-12-28_2027-01-01/69. P15cx.1 .../evidence.md` and `evidence/`; the gitlink bump PR.

## Evidence

Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture. AC1 "before": cs_office and cs_italy,
Default, 9 bots + host as spectator, about 3 rounds each on today's tree (round summary lines and hold counts). Stages above on cs_office and
cs_italy. AC11 "after": the same run on the new tree. Observations, not targets (H52).

## Done when

The client self-tests pass (`tf_hostage_selftest` 0 failed), the new and rewritten stages pass on cs_office and cs_italy (a `--` only where
the map has no such placement, stated), the before / after numbers are reported, the x64 test and real builds succeed, the PrimeXT PR is
merged and tagged and the hl gitlink PR is merged.
