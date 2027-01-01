# 86. P15cx.8 Attackers clear the route, rescuers follow - architecture design

- **Task:** folder 86, P15cx.8, feature F67. Decision H182 (human 2027-01-01: "Attackers will attack to clean the route, the rescuer will
  follow. Rescuers should not go alone") with the architect's choices (below; recorded in `hostage-rescue-p15cx/proposal.md` section 5b),
  and the `rescuers-strayed` defect.
- **Depends on:** 83 (merged, PrimeXT `tf-base-483`). **Needed by:** 73.
- **Status:** ready ("I care about the final result": the open details are the architect's choices).
- **Read:** task 83 `evidence.md` (6 rescued / 3 rescue wins in 9 rounds; leaders die before the first zone in 6 of 9 with no teammate
  within 20 m; `rescuers-strayed` in 5 of 9) and its raw logs `D:\big-projects\hl-p15cx2\.tools\runs6\p7_after_*.log`; code at `tf-base-483`
  (`server/bot/tf_bot_flank_run.cpp`, `tf_bot_attack_run.cpp`, `tf_bot_escort_run.cpp`, `tf_bot_hostage_run.cpp`, `tf_bot_brain.cpp`,
  `game_shared/bot/tf_bot_escort.*`).
- **Collisions:** 77-82 and 84-85 (P15cz, Gun game) touch loadout / brain code for Gun game; this task's brain change is one gate in the
  task-push path for hostage rescuers (section 3.4) and its self-tests are new functions at the end of the escort block.
- **Conventions followed:** as tasks 70, 76, 83.

## The `rescuers-strayed` defect: the cause in task 83's logs

Two causes, both visible in `p7_after_cs_italy_cz.log` round 3 (slots 7 and 11, `state=strayed` at 52.8 and 55.4 m):
1. **The general "answer a shot / hunt the last known position" chain still reaches a rescuer.** Slot 11: `task=goto ent=322`, then
   `task=answer goal=419`, `task=cover`, `task=hunt goal=286`, `task=move`: the H173 gate sits in the fight step (`RescuerMayFight`), but the
   tasks pushed by hearing a shot or by losing sight of an enemy (`answer`, `hunt` of the last-known spot, `cover` after a hit) are pushed by
   the brain for every bot. The `hunt` push sets `m_rescuerStrayed`.
2. **A permitted fight stops the walk to the hostages, so the 5 m-in-5 s gain fails.** Slot 7: on its way to hostage 324 (a 60 m path that
   leaves the Special Force spawn area and comes back round: `goto ... flat=2465`), a Rebel 7.7 m away (`rescuer-leash ... action=fight`,
   allowed by H173) shot it; it stood and fought (`task=fight`, `cover`), so at 30 s it was 52.8 m from its group with no gain.

Fix: the rescuer task gate (3.4) and the walk-and-shoot approach (3.3) below; the H181 check then passes. The check itself is unchanged
except one added passing state for the H182 hold (choice C6).

## Goal

While a rescuer leads (or is about to lead) hostages, the attackers walk his chosen route ahead of him and clear it, and he, his hostages and
his guard follow behind them, never walking a stretch no teammate went through first; before he leads, a rescuer walks to his hostages without
being pulled away by fights or hunts.

## Choices (architect)

| # | Point | Choice |
|---|---|---|
| C1 | The cleared front | For each rescuer on his route: `front` = the greatest along-route position (m from the route start at the hostages) reached in the last 20 s by a **living clearing teammate** (an attacker, a human Special Force player, another rescuer's attacker, or the guard when he is the clearer, C4) who was within 8 m of the route there. A teammate who died or left stops counting at once (where he died is not clear). |
| C2 | Spacing | The rescuer walks to `front - 8 m` and no farther (the band: he moves while the front is more than 8 m ahead); the attackers on his route hold when they are more than **30 m** ahead of him (they wait in cover facing forward and fight what they see) and go on when he is within 20 m. So the front runs 8-30 m ahead of the hostages. |
| C3 | Sharing the attackers | When a rescuer starts leading (his first follower) the attackers are sent to **his** chosen route (H158's best route, as he picks it). Two leading rescuers: attackers dealt by followers (more followers first; tie: the longer route), at least one each when there are 2 or more attackers; a rescuer who is still collecting gets none until he leads. Two rescuers on the same route share one front. With no rescuer leading the attackers sweep as H137 (toward the zone end, holding its entrances). |
| C4 | No attacker for a rescuer | His **guard** (H177) becomes the clearer: he walks **15 m** ahead (instead of 5 m) and the rescuer follows 8 m behind him. No guard either: the nearest living Special Force bot without followers (an attacker of another rescuer, a free rescuer) is sent to him as clearer (`TFBOTH clearer-borrow`). |
| C5 | The front stalls or every clearer dies | The rescuer holds in cover with his followers (crouched, at a cover node within 6 m of the route) behind the stall point. After **10 s** of stall he asks for more: every attacker not clearing for a leading rescuer is sent to his route. He re-routes (H138 junction rule) only to a route that has a living clearer ahead. **He never walks ahead of the front**, with two exceptions: (a) he is the **last living Special Force player** (nobody can ever clear: he goes on, `why=last-alive`); (b) every other living Special Force player is a human and none has come within the band for **20 s** (`why=no-bot-teammate`). Both logged. |
| C6 | The 30 s check (H181) | Unchanged, plus one passing state: a rescuer **held behind the front** by C5 at 30 s passes as `state=held` (it is H182's rule, not straying). |
| C7 | The walk to the hostages (no followers yet) | Not behind attackers (they are sweeping); the rescuer walks and shoots (H178's walking fight, extended to the approach): an enemy within the H173 leash is fought **while he keeps walking his path**; he stops only to call. His guard (if he is the one covered) walks with him. |
| C8 | Fit with H178, H179, H180, H158 | H178: a leader never stops for a fight; the only stops on the lead are the C2 band, the C5 hold, the follower-lag wait and the zone walk-through. H179: unchanged; with the front 8-30 m ahead and the guard near, a hand-over target is usually within 20 m. H180: a second trip is an approach (C7) and its lead out follows C1-C5. H158: the route the attackers clear is the rescuer's own pick (best value); the record is updated as today. |
| C9 | Before / after | `tf_dev_rescue_83 1` = task 83 as merged (test build only). |

## Database changes

None.

## API changes

None.

## Environment variables

None. New test-build cvar `tf_dev_rescue_83` (1 = task 83 as merged; the before of AC1), registered in `server/bot/tf_bot_hostage_test.cpp`.

## Design

### 1. Pure rules (`game_shared/bot/tf_bot_escort.{h,cpp}`)

```cpp
namespace tf_bot_escort
{
constexpr float kFrontKeepS = 20.0f, kFrontLateralU = 8.0f * kUnitsPerMeter;		// C1
constexpr float kBehindFrontU = 8.0f * kUnitsPerMeter;					// C2: the rescuer stays this far behind the front
constexpr float kFrontHoldAheadU = 30.0f * kUnitsPerMeter, kFrontResumeU = 20.0f * kUnitsPerMeter;	// C2: attackers hold beyond 30 m ahead, go on within 20 m
constexpr float kGuardClearAheadU = 15.0f * kUnitsPerMeter;				// C4
constexpr float kStallS = 10.0f, kHumanOnlyWaitS = 20.0f;				// C5
struct FrontMark { float along; float ageS; bool alive; bool clearing; float lateralU; };
// C1: the greatest `along` of the marks that are alive, clearing, within kFrontLateralU of the route and younger than kFrontKeepS; -1 none
float FrontAlong( const FrontMark *m, int n );
enum class FollowMove : unsigned char { Walk = 0, Hold, GoAlone };
enum class GoAloneWhy : unsigned char { None = 0, LastAlive, NoBotTeammate };
struct FollowIn { float myAlong; float frontAlong; bool lastAlive; bool onlyHumansLeft; float humansAbsentS; };
// C2, C5: Walk while frontAlong - myAlong > kBehindFrontU (the walk target is frontAlong - kBehindFrontU); else Hold; GoAlone only for the two exceptions
FollowMove RescuerFollow( const FollowIn &in, GoAloneWhy *why = nullptr );
float FollowTargetAlong( float frontAlong );			// frontAlong - kBehindFrontU, never < 0
// C2: an attacker on a leading rescuer's route holds while aheadOfRescuerU > kFrontHoldAheadU and goes on when <= kFrontResumeU (hysteresis: holding = the last state)
bool ClearerHolds( float aheadOfRescuerU, bool holding );
// C3: the attackers dealt over the leading rescuers: more followers first (tie: longer route), at least one each while attackers last; returns the count dealt
int DealClearers( const int *followers, const float *routeLenU, int leaders, int attackers, int *outPerLeader );
// C5: stalled = the front has not moved forward by 1 m for kStallS
bool FrontStalled( float sinceFrontGainS );
// C6: H181 plus the held state
enum class At30State2 : unsigned char { AtGroup = 0, Walking, Held, Strayed };
At30State2 RescuerAt30H182( float groupDistU, float gainedLast5sU, bool strayedSinceLive, bool heldBehindFront );
}
```

### 2. The plan (`server/bot/tf_bot_flank_run.{h,cpp}`)

- **Fronts:** every 0.5 s, for each rescuer with followers, the marks of C1 (the along and lateral distance of every living Special Force
  player to the rescuer's route polyline, with the time each last advanced) -> `FrontAlong`; kept per rescuer
  (`float FrontOf( int rescuerSlot )`, `float FrontSince( int rescuerSlot )` = the time of the last 1 m gain).
- **Clearers:** at the first follower of a rescuer (and whenever the set of leading rescuers changes) `DealClearers` re-assigns the attackers:
  `Role::Attacker` gains a `clearFor` slot; an attacker with `clearFor` walks the rescuer's route from where it joins it, with `ClearerHolds`
  pacing, and fights along it (the existing sweep code with the route swapped and the hold rule). Log
  `TFBOTH clearers rescuer=%d route=%d slots=%s why=lead-start|leader-change|stall|borrow`. C4 (guard or borrowed clearer) and C5's request
  for more after 10 s go through the same call.
- **Rescuer without attacker:** the guard gets `clearFor` with `kGuardClearAheadU`; none: borrow (C4).
- **At 30 s:** `RescuerAt30H182` (the held flag from 3.2); log `state=held` added; summary `rescuers-strayed`.
- The H137 sweep stays for attackers with no `clearFor`.

### 3. The bots (`server/bot/tf_bot_attack_run.cpp`, `tf_bot_escort_run.cpp`, `tf_bot_hostage_run.cpp`, `tf_bot_brain.cpp`, `tf_bot.h`)

1. **The leader's walk (H182):** `RescueRouteStep` walks to `FollowTargetAlong( FrontOf( me ))` instead of the next route hop when that is
   nearer; `RescuerFollow` Hold -> the leader holds at a cover node within 6 m of the route (or stands, crouched) with the view forward; the
   followers stop by the strict-follow rule. Logs every 2 s while leading: `TFBOTH follow slot=%d route=%d my=%.1f front=%.1f gap=%.1f move=walk|hold|alone why=%s`
   (the AC2 cadence line). `GoAlone` logs once with its reason.
2. **The clearer's walk:** `AttackStep` with `clearFor`: its route is the rescuer's; `ClearerHolds` -> hold in cover facing forward; fights by
   the normal rules (no leash change for attackers).
3. **The approach (C7):** a rescuer with no followers walking to a hostage uses the walking fight of H178 (`LeadFightMove` without the stop,
   the walk being `HostageMoveStep`); a stop happens only for the call.
4. **The rescuer task gate (the defect):** while the bot is a rescuer in the new mode and has not led out yet, the brain does not push `Hunt`,
   `Answer` (the heard-shot investigation) or `Search` tasks for it, and a `Cover` after a hit lasts at most 2 s before the walk resumes
   (`TFBOTH rescuer-gate slot=%d refused=hunt|answer|search|cover-cut`). The same gate applies to a leader (H178 already keeps him walking).
   `m_rescuerStrayed` is set only by a task that passes this gate and leads away (it should then stay 0).

### 4. Edge cases

- One Special Force bot and no human: he is the last alive -> he goes (C5 a). One bot plus humans: C5 b after 20 s.
- Two rescuers on different routes: C3; a route with no clearer is not walked (C4, C5).
- A human walking ahead on the route counts (C1).
- His route turns unsafe behind the front: the front is what decides; re-route only to a route with a clearer ahead.
- Second trip: approach by C7, lead by C1-C5.
- Clock near its end: unchanged (the clock decides).

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`** (new):
- `TestFrontAlong`: dead, not clearing, beyond 8 m lateral, older than 20 s ignored; the greatest kept; none -> -1.
- `TestRescuerFollow`: walk / hold at the 8 m edge; `FollowTargetAlong` floor 0; GoAlone only for last-alive and for only-humans after 20 s
  (19.9 s holds); never GoAlone otherwise.
- `TestClearerHolds`: 30 m hold, 20 m resume, hysteresis.
- `TestDealClearers`: one leader takes all; two leaders 3 attackers -> 2 / 1 by followers; tie by route length; 1 attacker 2 leaders -> the one
  with more followers.
- `TestFrontStalled`: 9.9 / 10 s.
- `TestRescuerAt30H182`: at-group, walking, held, strayed.
- **Changed existing tests:** none of the pure tests of tasks 76 / 83 change (the old paths stay for `tf_dev_rescue_83` / `tf_dev_rescue_76`);
  the task-83 `lead-under-fire` stage now also shows the follow band (listed in the evidence, H182).

**Server test-build stages** (`tf_test_bot_hostage`):
- `follow-front` (new, AC2): a rescuer with 2 followers on cs_italy's route and 2 attackers: the attackers start first, the rescuer starts only
  when the front is more than 8 m ahead; the `follow` lines every 2 s show `gap` between 8 and 30 m; no point of the route passed before a
  clearer (the tally compares `my` with the running maximum `front`).
- `follow-stall` (new, AC3): the attackers held by a parked Rebel: the rescuer holds (`move=hold`), after 10 s `clearers ... why=stall`; the
  attackers killed (`kill` of the test build): the guard becomes the clearer (`why=guard`) and walks 15 m ahead; guard killed too: a borrowed
  clearer; nobody else alive: `move=alone why=last-alive`.
- `rescuer-gate` (new, AC4): a shot fired 12 m from a rescuer on his approach: no `answer` / `hunt` task (`rescuer-gate refused=answer`), he
  keeps walking and shooting; at 30 s `state=walking|at-group`.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx8-clear-then-follow`, from the latest `tf-base-N`)

- `game_shared/bot/tf_bot_escort.h`, `game_shared/bot/tf_bot_escort.cpp`
- `server/bot/tf_bot_flank_run.h`, `server/bot/tf_bot_flank_run.cpp`, `server/bot/tf_bot_attack_run.cpp`, `server/bot/tf_bot_escort_run.cpp`,
  `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot.h`
- `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`
- hl repo: `plans/2026-12-28_2027-01-01/86. P15cx.8 .../evidence.md`, `evidence/` (the task 83 driver and tally, extended with the `follow`
  columns), gitlink PR. Documents in task 73 (H182 added there).

## Evidence (tasks 76 / 83 protocol and target, unchanged)

- Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, `TF_NO_MOUSE=1`; `mp_roundtime 0` (5:00), `tf_bot_quota 10`, the
  host a team-less spectator (`tf_test_bot_hostage host-spectator on`, no god, no notarget), Default, cs_italy, cs_italy_cz, cs_office, **3
  complete rounds each** with 10 players, `tf_dev_route_learn_reset` per map, `sys_timescale 3`; the task 83 driver and tally.
- **Before:** `tf_dev_rescue_83 1` in the same build; **after:** 0. About 3 Ghost rounds on cs_italy after. No repeat batches.
- **Per round** (task 76 / 83 form plus): for each lead, the gap to the nearest clearer ahead (min / median / max of the `follow` lines), the
  time held, `GoAlone` cases, clearers re-dispatched, leader deaths before the first zone and whether a teammate was within 20 m.
- **Target (AC5, unchanged):** at least **8 hostages rescued** and at least **2 rounds won by `hostages-rescued`** in the 9 Default after
  rounds, next to the before numbers; a miss is reported with the per-round reasons (H52) for the human to decide; no re-runs to chase it.
- **Mechanics, every after round (a miss is a defect fixed here):** `rescuers-strayed=0` at 30 s (AC4); no `follow ... my` beyond the
  running front except `move=alone` with a logged reason (AC2, AC3); task 76 / 83 mechanics (collect limits, no wait line other than the H182
  hold, every lead reaching a zone ends with every follower rescued, the H177 roles, no `lead-fight stop=1`).

## Done when

The self-tests pass, the stages pass on cs_italy and cs_office, the before / after table with the target and the mechanics is reported, the
x64 test and real builds succeed, the PrimeXT PR is merged and tagged and the hl PR is merged.
