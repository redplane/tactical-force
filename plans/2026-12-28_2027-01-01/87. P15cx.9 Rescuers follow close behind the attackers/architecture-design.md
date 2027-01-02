# 87. P15cx.9 Rescuers follow close behind the attackers - architecture design

- **Task:** folder 87, P15cx.9, feature F68. Decision H183 (human 2027-01-01, "Keep rule, speed it up") with the architect's choices
  (below; recorded in `hostage-rescue-p15cx/proposal.md` section 5b), and the "leader stuck in one spot" defect.
- **Depends on:** 86 (merged, PrimeXT `tf-base-486`). **Needed by:** 73.
- **Status:** ready ("I care about the final result": the open details are the architect's choices).
- **Read:** task 86 `evidence.md` (after 4 rescued / 1 rescue win; task 83 code in the same build 7 / 3; gaps rescuer -> front up to
  80-180 m on cs_italy; clearers held 30+ m ahead and died alone; 110-194 hold lines per round) and its raw log
  `D:\big-projects\hl-p15cx2\.tools\runs6\p8_after_cs_italy_cz.log`; code at `tf-base-486` (`server/bot/tf_bot_attack_run.cpp`
  `RescueRouteStep`, `server/bot/tf_bot_brain.cpp` `WalkTo`, `game_shared/bot/tf_bot_replan.cpp` `PlanForWalk`, `server/bot/tf_bot_flank_run.cpp`
  fronts and clearers, `game_shared/bot/tf_bot_escort.*` `FrontAlong`, `RescuerFollow`, `ClearerHolds`).
- **Collisions:** 77-82, 84-85 (P15cz) do not touch these files as far as their folders show; this task's brain change is inside
  `WalkTo`'s straight branch guard for leaders only (3.3).
- **Conventions followed:** as tasks 70, 76, 83, 86.

## Why task 86 was slow (its evidence and log)

1. **The front was a 20 s memory of the farthest point** (`FrontAlong`: the greatest along reached in the last 20 s), so the rescuer walked
   toward a point attackers had passed (or died at) long ago, and stopped when he reached it; the attackers held only beyond 30 m and went on
   within 20 m, so the group stretched to 80-180 m on cs_italy and the clearers fought alone.
2. **The leader stuck in one spot (the route trap) - cause:** in cs_italy_cz round 3 slot 11 leads hostage 326 and logs
   `rescuer-walk ... along=7.6 ... pos=(624 2270 190)` about 50 times (minutes) with `follow ... move=walk`, the aim growing `ahead=10 / 20 / 30`
   and back to 8, and **exactly one path search** (`TFLEARN plan slot=11 ... nodes=4`) at the start of the lead, none after. `RescueRouteStep`
   calls `WalkTo( pl, pointOnRoute, dt, false, loose = true )`; with `loose` the goal node is `NodeNearPoint( point, 300 u )`, and when that
   is the node the leader stands on, `PlanForWalk` returns `Straight` ("the path would be this one node") and `WalkTo` steers **straight at
   the point with no path and no unstuck**. The route point lies below and behind geometry there (the leader's feet at z 154 on a step, the
   route and his follower at z 128), so he presses into it forever; the task-76 stall response only moves the aim farther along the same
   straight line. No path search, no stuck watchdog: the same trap as task 76's "28 m of cs_italy".

## Goal

The escort moves as one group down the route: the attackers 12-20 m ahead, the rescuer with his hostages close behind them, no waiting on an
old front, no leader standing in a trap; at least as fast as task 83's lead.

## Choices (architect)

| # | Point | Choice |
|---|---|---|
| D1 | The front (live) | For a rescuer on his route: the along position **now** of the nearest living clearer **ahead** of him within 8 m of the route (his dealt attackers, any Special Force attacker or human on that route, the other rescuer's clearers on a shared route). No memory: a clearer who dies or leaves the route stops being the front at once; the next one ahead (or none) is the front. |
| D2 | Spacing (inside 10-15 m) | The rescuer's walk target is **front - 12 m**: he walks (at his lead pace) whenever that point is more than 1 m ahead of him, so he moves as soon as the front moves; he holds only when the front is within 12 m of him and not moving. |
| D3 | The attackers' advance limit | A clearer walks to **rescuer + 18 m** along the route and holds there (cover, facing forward, fighting what it sees) while it is more than **20 m** ahead of the rescuer; it goes on at once when the rescuer is within **15 m**. So the gap runs 12-20 m. Clearers are dispatched at the rescuer's **first follower** and first walk to `rescuer + 15 m` (they start from wherever they are; the rescuer may start walking as soon as one is ahead of him). |
| D4 | Clearers split or die | Dealing as H182 (by followers, at least one each). A rescuer whose last clearer dies: the nearest living Special Force bot without followers (an attacker of the other rescuer if it has 2 or more, then the guard) is sent to him at once (`clearer-borrow`); while it comes he holds at most **10 s**, then his **guard** walks 12 m ahead as the front; with no guard and no bot that can come he goes on alone (`why=no-clearer-left`), or as the last living Special Force player (`why=last-alive`). Both logged. |
| D5 | The guard | With clearers ahead the guard walks **4 m behind the last follower** (rear cover, the side the ambushes of task 71 hit after the front passes); as the front (D4) he walks 12 m ahead. One guard for two rescuers (H177): he covers the rescuer H177 picks. |
| D6 | Long-rifle hall hold (H154) | The hold at a hall's near end is kept only while **another** clearer of the same rescuer is ahead (the front is that one); a long-rifle attacker who is a rescuer's only clearer does not hold (the group never stops for the hall). |
| D7 | A leader's stop | A leader with followers stands still at most **5 s** without one of the named reasons: calling, the follower-lag wait (6 s), the in-zone wait / walk-through, D2's hold behind a front that is within 12 m. D2's hold itself is capped at **15 s** while the front is fighting (then the borrow of D4 adds a clearer). Every stop over 5 s is logged with its reason. |
| D8 | The trap fix | The leader's route walk never walks straight at a route point beyond 2 m: it takes the next **route node** ahead of his projection (the route's own node list), plans to it with the hostage mask (`PlanTo`, forced search even when the node is the one under him: then the next node after it), and a **stuck watchdog** (less than 0.5 m moved in 3 s while `move=walk`) forces a new plan from his nearest reachable node; 6 s: the existing unstuck moves (strafe, jump, crouch) and the next node after that. Logs `TFBOTH lead-stuck slot=%d along=%.1f pos=(...) action=replan|unstuck|skip-node`. |
| D9 | Before / after | `tf_dev_rescue_86 1` = task 86 as merged (the before); task 83's 7 / 3 (its run with `tf_dev_rescue_83 1` in task 86) shown alongside. |

## Database changes

None.

## API changes

None.

## Environment variables

None. New test-build cvar `tf_dev_rescue_86` (1 = task 86 as merged), registered in `server/bot/tf_bot_hostage_test.cpp`.

## Design

### 1. Pure rules (`game_shared/bot/tf_bot_escort.{h,cpp}`)

```cpp
namespace tf_bot_escort
{
constexpr float kFollowGapU = 12.0f * kUnitsPerMeter;					// D2
constexpr float kClearerAimU = 18.0f * kUnitsPerMeter, kClearerHoldU = 20.0f * kUnitsPerMeter, kClearerGoU = 15.0f * kUnitsPerMeter;	// D3
constexpr float kBorrowWaitS = 10.0f, kFrontHoldMaxS = 15.0f, kLeaderStopMaxS = 5.0f;	// D4, D7
constexpr float kGuardRearU = 4.0f * kUnitsPerMeter, kGuardFrontU = 12.0f * kUnitsPerMeter;	// D5
struct LiveMark { float along; float lateralU; bool alive; bool clearing; };
// D1: the smallest along greater than myAlong among living clearing marks within kFrontLateralU; -1 none
float LiveFrontAlong( const LiveMark *m, int n, float myAlong );
// D2: the walk target (front - kFollowGapU) and whether to walk (target more than 1 m ahead of myAlong)
bool RescuerWalksNow( float myAlong, float frontAlong, float *targetAlong );
// D3: a clearer's target along and hold (hysteresis: holding = last state)
float ClearerTargetAlong( float rescuerAlong );
bool ClearerHoldsNow( float aheadOfRescuerU, bool holding );
// D4
enum class NoFrontAct : unsigned char { WaitBorrow = 0, GuardFront, GoAlone };
enum class AloneWhy : unsigned char { None = 0, NoClearerLeft, LastAlive };
NoFrontAct NoFrontAction( float sinceNoFrontS, bool borrowComing, bool hasGuard, bool lastAlive, AloneWhy *why );
// D6
bool HallHoldAllowed( bool anotherClearerAhead );
// D7: a stop is allowed when it has a reason, else for at most kLeaderStopMaxS; D2's hold at most kFrontHoldMaxS
enum class StopWhy : unsigned char { None = 0, Call, FollowerLag, InZone, FrontClose, Stuck };
bool LeaderStopAllowed( StopWhy why, float stoppedS );
const char *StopWhyName( StopWhy w );		// "none" "call" "lag" "in-zone" "front-close" "stuck"
// D8: the stuck watchdog
enum class StuckAct : unsigned char { None = 0, Replan, Unstuck };
StuckAct LeaderStuck( float movedU, float windowS );	// movedU < 0.5 m: 3 s -> Replan, 6 s -> Unstuck
}
```

`FrontAlong`, `RescuerFollow`, `ClearerHolds` stay for `tf_dev_rescue_86`.

### 2. The plan (`server/bot/tf_bot_flank_run.{h,cpp}`)

- Fronts: every 0.25 s per leading rescuer, `LiveMark`s of every living Special Force player on his route (along, lateral) ->
  `LiveFrontAlong`; `FrontOf( slot )` returns the live value (no 20 s memory); `FrontSlot( slot )` the clearer that is the front.
- Clearers: dispatched at the rescuer's first follower (H182's dealing), their target `ClearerTargetAlong( rescuer along )` and
  `ClearerHoldsNow`; a long-rifle clearer's hall hold only when `HallHoldAllowed`.
- D4 borrow: when `FrontOf` is -1, the nearest eligible bot is sent (`TFBOTH clearer-borrow rescuer=%d slot=%d from=attacker|guard`); after
  `kBorrowWaitS` with none ahead the guard becomes the front (`why=guard-front`); `GoAlone` logged.
- D5: the guard's target for a leading rescuer with a front: the last follower's position minus `kGuardRearU` along the route.

### 3. The bots

1. **`RescueRouteStep` (leader):** `RescuerWalksNow` -> walk to `targetAlong` by D8's node walk; else the hold (`StopWhy::FrontClose`), capped
   by `kFrontHoldMaxS` (then `clearer-borrow why=front-fighting`; the hold continues only while a front is within 12 m). The `follow` line every
   2 s keeps `my`, `front`, `gap`, `move` and adds `front-slot`.
2. **Clearers (`AttackStep` with `clearFor`):** target `ClearerTargetAlong`, hold by `ClearerHoldsNow`; they walk at a run, fight by the normal
   rules.
3. **D8, the node walk (the trap fix):** a new `CTfBot::RouteNodeWalk( CBasePlayer *pl, int routeNodeIdx, float dt )` used by the leader:
   the next route node ahead of his projection (by index), `PlanTo` with the current plan mask (a forced search; if that node is the one under
   him, the next index); `WalkTo(..., direct = true)` only when the point is within 2 m and a hull trace to it is clear. The watchdog
   `LeaderStuck` on the leader's position every 0.5 s. `WalkTo` / `PlanForWalk` themselves are unchanged for other bots.
4. **Stops:** every leader stop over `kLeaderStopMaxS` logs `TFBOTH lead-stop slot=%d why=%s for=%.1f`; a stop with `why=none` over 5 s
   is a defect (the tally counts them).
5. Kept unchanged: the rescuer gate of task 86 (no hunt / answer / long cover before the lead), the walking fight (H178), the approach
   (no followers), hand-over H179, second trip H180 (its lead uses this follow).

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`** (new):
- `TestLiveFront`: the nearest living clearing mark ahead; dead / not clearing / lateral > 8 m / behind ignored; none -> -1; a dead front
  replaced at once by the next one.
- `TestRescuerWalksNow`: front - 12 m; walk when more than 1 m ahead; hold inside; target never behind 0.
- `TestClearerPace`: target rescuer + 18 m; hold > 20 m, go <= 15 m, hysteresis.
- `TestNoFrontAction`: wait while a borrow comes (up to 10 s), guard front after 10 s, go alone only with no guard and no borrow or last alive.
- `TestHallHoldAllowed`, `TestLeaderStopAllowed` (each reason; `none` 5 s edge; front-close 15 s edge), `TestLeaderStuck` (0.49 / 0.5 m, 3 s,
  6 s).
- **Changed existing tests:** none (the task 86 functions stay for `tf_dev_rescue_86`).

**Server test-build stages** (`tf_test_bot_hostage`):
- `route-trap` (new, AC4): cs_italy_cz: a leader with one follower placed at (624 2270 190) on route 0 (task 86's trap spot; the stage prints
  `--` if that spot is not on the round's route), `lead-stuck action=replan` within 3 s, he leaves the spot within 10 s, no `lead-stop
  why=none` over 5 s.
- `close-follow` (new, AC2, AC3): cs_italy, a leader with 2 followers and 2 clearers: `follow` gap between 10 and 20 m on 90 % of the lines,
  never `my` beyond the front; a clearer killed: the other is the front at once; both killed: `clearer-borrow`, then `guard-front` after
  10 s.
- `follow-kill` of task 86: run with `tf_dev_rescue_86 1` (unchanged).

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx9-close-follow`, from the latest `tf-base-N`)

- `game_shared/bot/tf_bot_escort.h`, `game_shared/bot/tf_bot_escort.cpp`
- `server/bot/tf_bot_flank_run.h`, `server/bot/tf_bot_flank_run.cpp`, `server/bot/tf_bot_attack_run.cpp` (`RescueRouteStep`, `AttackStep`,
  `RouteNodeWalk`), `server/bot/tf_bot.h`
- `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`
- hl repo: `plans/2026-12-28_2027-01-01/87. P15cx.9 .../evidence.md`, `evidence/` (the task 86 driver and tally with the gap distribution and
  `lead-stop` columns), gitlink PR. Documents in task 73 (H183).

## Evidence (tasks 76 / 83 / 86 protocol and target, unchanged)

- Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, `TF_NO_MOUSE=1`; `mp_roundtime 0` (5:00), `tf_bot_quota 10`, the host
  a team-less spectator (no god, no notarget), Default, cs_italy, cs_italy_cz, cs_office, **3 complete rounds each** with 10 players, the route
  record reset per map, `sys_timescale 3`; the task 86 driver and tally.
- **Before:** `tf_dev_rescue_86 1` in the same build; **after:** 0; task 83's 7 / 3 from task 86's evidence shown alongside. About 3 Ghost
  rounds on cs_italy after. No repeat batches.
- **Per round:** the task 76 / 83 / 86 columns, plus the gap distribution rescuer -> front (p10 / median / p90 / max of the `follow` lines),
  clearers dead and borrowed, guard-front and go-alone cases, `lead-stop` reasons and durations, `lead-stuck` actions, the lead time from the
  first follower to the zone (compared with task 83's leads in task 86's before run).
- **Target (AC6, unchanged):** at least **8 hostages rescued** and at least **2 rounds won by `hostages-rescued`** in the 9 Default after
  rounds; a miss is reported with the per-round reasons (H52); no re-runs to chase it.
- **Mechanics, every after round (a miss is a defect fixed here):** median gap 10-20 m in every lead and no `follow` line with a gap over 30 m
  while a clearer is alive on the route; never beyond the front except a logged go-alone; no `lead-stop why=none` over 5 s and no leader in one
  spot (0.5 m) for more than 10 s; `rescuers-strayed=0` (AC5); task 76 / 83 mechanics (AC7).

## Done when

The self-tests pass, the stages pass (the trap stage on cs_italy_cz), the before / after table with task 83 alongside and the target and
mechanics is reported, the x64 test and real builds succeed, the PrimeXT PR is merged and tagged and the hl PR is merged.
