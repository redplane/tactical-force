# 83. P15cx.7 Rescue leaders survive the walk out - architecture design

- **Task:** folder 83, P15cx.7, feature F64. Decisions H177-H181 (approved by the human 2027-01-01, "One more fix round"), with the
  architect's choices for the open details (below; recorded in `hostage-rescue-p15cx/proposal.md` section 5b).
- **Depends on:** 76 (merged, PrimeXT `tf-base-482`). **Needed by:** 73.
- **Status:** ready. The human: "I care about the final result"; the open details are the architect's choices.
- **Code read:** PrimeXT `tf-base-482`: `game_shared/bot/tf_bot_escort.{h,cpp}` (`GuardsWanted`, `RescueGuardRoles`, `kLeadFightMaxStopS`,
  `kLeadFightStopDist`), `server/bot/tf_bot_escort_run.cpp` (`LeadFightMove`, the 2 s stop), `game_shared/tf_hostage_follow.{h,cpp}`
  (`kHandoverReach` 10 m, `PickHandover`), `server/npc/npc_hostage.cpp` (`TryHandover`), `server/bot/tf_bot_flank_run.cpp` (roles,
  `UpdateGuards`, the rescuer regroup when his group has no living hostage, `at30`), `server/bot/tf_bot_hostage_run.cpp` (the rescuer's
  group restriction `skip`). Task 76's evidence (`D:\big-projects\hl-p15cx2\plans\...\76. ...\evidence.md`): 7 rescued / 3 rescue wins in 9
  rounds; the leader dies on the walk in 5 of 7 lost rounds; collects end `why=none-left` with 1 follower (hostages in different rooms).
- **Collisions:** P15cz (77-82, Gun game) has descriptions only; it will touch bot loadout / brain code. This task keeps its changes in the
  hostage / escort files listed below and adds its self-tests as new functions at the end of the escort block of `client/tf_bot_selftest.cpp`, so a
  rebase on a P15cz merge is a plain text merge.
- **Conventions followed:** as tasks 70 and 76.

## Goal

More Special Force bots attack, a leader keeps walking under fire, his hostages go to a teammate within 20 m when he falls, and a rescuer
goes back for the hostages in other rooms, so Special Force win rounds by rescue.

## Choices (architect)

| Point | Choice | Why |
|---|---|---|
| H177: which rescuer a single guard covers | **Dynamic, every 2 s with a 5 s hold:** the rescuer who leads followers now; both leading: the one with more followers (tie: the one farther from his zone by route); neither leading: the one named at Live (the rescuer of the group with more living hostages; tie: the longer escort route). A human rescuer (H136) counts like a bot rescuer. Log `TFBOTH guard-cover slot=%d for=%d why=leading|more-followers|farther|assigned`. | The guard is needed on the walk out (where leaders die), not beside a rescuer still walking to a room. |
| H177: guard count | `GuardsWanted( players, rescuers )` = rescuers >= 2 -> 1; rescuers == 1 -> 1 only when players - 1 >= 2 (at least one attacker left), else 0; 0 rescuers -> 0. Bots only; drop order attackers, then the guard, never the rescuer (unchanged). 5 v 5: 2 / 1 / 2. | H177 as written. |
| H178: what "never stops" means | A leader with followers never stands for a fight: the 2 s stop (`kLeadFightMaxStopS`) is removed; he aims and fires while his legs keep the lead walk (the existing `LeadFightMove` without the stop branch). The non-fight pauses stay: the 6 s wait for a lagging follower (`LeaderLagAction`) and the in-zone wait / walk-through of task 76. He never chases and never turns back for a fight (H111 kept). | "he shoots while he walks the route"; a straggler wait is not a fight. |
| H179: hand-over | The hand-over reach becomes **20 m** (feet to feet), the rest of H104 unchanged: a line of sight from the hostage's eyes, the nearest qualifying member, the 2 s late window, no roll, any trait. Ties at equal distance: the first found (straight line, as the description says). A bot that receives hostages becomes a rescuer of that group (attacker or guard alike; logged `TFBOTH handover-role slot=%d from=attacker|guard to=rescuer followers=%d`). | H179 as written; the guard (within 8 m) and attackers on the route now qualify. |
| H180: when a second trip starts | A rescuer **with followers always leads them out first** (no train through the map). A rescuer with **no followers** whose group is **done** (every living hostage of it follows somebody, is rescued or dead) takes the next group: the nearest by path among the groups with at least one hostage **Held or Lost** that no other rescuer or human leader is fetching (a group claimed by another rescuer is skipped). Positions: the live hostage positions Special Force know (H128). No such group: he hunts ("every Special Force bot hunts" once nothing is left to fetch). "When his group is complete" therefore means: done with it, and free. | The leaders die on the walk; a longer walk with a train of followers would make that worse. |
| H181: "walking to his hostages and not hunting" | At Live + 30 s a bot rescuer passes when he is within 15 m of his group, **or** his path distance to it fell by at least 5 m in the last 5 s **and** since Live he ran no Hunt / chase task and fought no enemy beyond the leash of H173 (the flag `m_rescuerStrayed`, set by those). Log `TFBOTFLANK at30 slot=%d role=rescuer state=at-group|walking|strayed group-dist=%.1f`; summary `rescuers-strayed=%d` (the pass is `rescuers-strayed=0`). | Task 76 deviation accepted: rescuers are often still walking to a far room at 30 s. |

## Database changes

None.

## API changes

None.

## Environment variables

None. New test-build cvar `tf_dev_rescue_76` (1 = task 76 as merged: 2 guards rule, the 2 s leader stop, 10 m hand-over, no second trip;
the **before** of AC1 on the same build). Registered in `server/bot/tf_bot_hostage_test.cpp`; the hostage side reads it through a
`tf_hostage_server::Rescue76()` accessor (test build only; always false in the real game).

## Design

### 1. Pure rules

**`game_shared/bot/tf_bot_escort.{h,cpp}`:**

```cpp
namespace tf_bot_escort
{
// H177: one guard for two rescuers; with one rescuer a guard only when at least 2 other players are left
int GuardsWanted( int sfPlayersAlive, int rescuers );		// rescuers >= 2 -> 1; == 1 -> ( players - 1 >= 2 ? 1 : 0 ); else 0
int GuardsWanted76( int sfPlayersAlive, int rescuers );		// task 76's min( rescuers, players - rescuers ) for tf_dev_rescue_76
// H177 choice: which rescuer the single guard covers
struct CoverCand { int followers; float routeToZoneU; bool assignedAtLive; };
int PickCoveredRescuer( const CoverCand *c, int n, int current, float sinceLastSwitchS );	// leading first, more followers, farther; none leading: assigned; a switch only after 5 s; -1 n <= 0
// H178: the leader's fight never stops his walk
bool LeaderStopsForFight( bool rescue76, float enemyDistU, float sinceFightStartS );	// false unless rescue76 (then the old 2 s within 15 m)
// H180: the next group of a free rescuer
struct GroupCand { int fetchable; bool claimedByOther; float pathU; };	// fetchable = hostages Held or Lost (not following anybody); pathU < 0 unknown (straight distance used by the caller)
bool GroupDone( int livingNotFollowingAnybody );		// == 0
int PickNextGroup( const GroupCand *c, int n );		// the nearest (pathU) with fetchable > 0 and not claimed; -1 none
// H181
constexpr float kAt30NearU = 15.0f * kUnitsPerMeter, kAt30GainU = 5.0f * kUnitsPerMeter, kAt30GainWindowS = 5.0f;
enum class At30State : unsigned char { AtGroup = 0, Walking, Strayed };
At30State RescuerAt30( float groupDistU, float gainedLast5sU, bool strayedSinceLive );
const char *At30StateName( At30State s );			// "at-group" "walking" "strayed"
}
```

`RescueGuardRoles` calls `GuardsWanted` (or `GuardsWanted76`); its drop order and fields are unchanged.

**`game_shared/tf_hostage_follow.{h,cpp}`:** `kHandoverReach` becomes 20 m (`kHandoverReach76` 10 m kept for `tf_dev_rescue_76`);
`PickHandover( c, n )` gains `float reach` (the caller passes one of the two). The sight rule is unchanged.

### 2. Server

- `server/bot/tf_bot_flank_run.cpp`:
  - roles at Live with the new `GuardsWanted` (log unchanged: `TFBOTH roles rescuers= guards= attackers=`);
  - `UpdateGuards`: a single guard is bound by `PickCoveredRescuer` every 2 s (`guard-cover` log); the guard-succession of H175 stays (a dead
    rescuer's guard takes his role; the remaining rescuer goes without a guard until a new one is named from the attackers after 2 s);
  - the rescuer regroup (today: only when his group has no living hostage, by straight distance to any group with a living hostage)
    becomes H180: `GroupDone` on "not following anybody", `PickNextGroup` over the fetchable, unclaimed groups by path (one path search per
    rescuer per second), only for a rescuer with 0 followers; log `TFBOTH second-trip slot=%d from=%d to=%d fetchable=%d path=%.1f`, none:
    `TFBOTH second-trip slot=%d none -> hunt`; a claimed group is one a living rescuer is assigned to or whose hostage a human leads;
  - an attacker or guard who receives hostages by a hand-over becomes a rescuer of that group (a guard's place is refilled from the attackers
    after 2 s);
  - `at30`: `RescuerAt30` per bot rescuer (the 5 s path gain kept in a small ring per rescuer; `m_rescuerStrayed` read from the bot).
- `server/bot/tf_bot_escort_run.cpp` `LeadFightMove`: `stop = LeaderStopsForFight( Rescue76(), dist, now - m_leadFightSince )`; with stop false
  the lead walk moves every tick while the aim and the trigger follow the fight; the `lead-fight` log keeps `stop=0|1` (AC3 counts
  `stop=1` lines: 0 in the new mode) and adds `moved=%.1f` (the metres walked during the fight).
- `server/bot/tf_bot_hostage_run.cpp`: the rescuer's `skip` follows his current group (set by the regroup above); `m_rescuerStrayed` is set
  when a Hunt / chase task is pushed for a rescuer or he fights an enemy beyond `RescuerMayFight`'s leash (cleared at round start).
- `server/npc/npc_hostage.cpp` `TryHandover`: the candidate filter and `PickHandover` use the reach (20 m, or 10 m with `Rescue76()`); the
  log keeps `dist=` (AC4 reads it). Applies to every leader, human or bot (it is the hostage rule).

### 3. Edge cases (description, refined)

- 2 players: rescuer + attacker (no guard). 3 players: rescuer, guard, attacker.
- The single guard's rescuer dies: the guard takes his role; the other rescuer has no guard until one is named from the attackers (2 s).
- A leader shot in a narrow door: he keeps walking (no fight stop); the file keeps the strict-follow spacing.
- Hand-over ties: the first found at the nearest straight distance; the receiving bot becomes a rescuer.
- A second trip to a group another rescuer or a human is fetching: skipped, the next group.
- Little round time left: the trip is still made.

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`** (new functions after the task-76 escort tests):
- `TestGuardsWantedH177`: players 1-8 x rescuers 0-2 x human leaders 0-2 through `RescueGuardRoles`: 5 bots -> 2 / 1 / 2; 1 rescuer with 2
  players -> no guard, with 3 -> 1 guard; drop order; `GuardsWanted76` kept.
- `TestPickCoveredRescuer`: leading first, more followers, farther, assigned when none leads, the 5 s hold.
- `TestLeaderNoStop`: `LeaderStopsForFight` false at any distance and time; true only with `rescue76` within 15 m and 2 s.
- `TestNextGroup`: `GroupDone`; `PickNextGroup` nearest fetchable unclaimed, skips claimed and empty, -1 none.
- `TestRescuerAt30`: at-group at 15 m edge, walking (5 m gain, not strayed), strayed (a hunt since Live), names.
- **Changed existing tests (listed in the evidence with the decision):** `TestGuardRoles` (task 76: the 5 v 5 row 2 / 2 / 1 becomes 2 / 1 / 2,
  H177); the hand-over test of `client/tf_hostage_selftest.cpp` (`PickHandover` at 10 m: the edge moves to 20 m, H179; the 10 m case kept with
  the explicit reach); the task-76 leader fight check if one pins the 2 s stop (H178).

**Server test-build stages** (`tf_test_bot_hostage`):
- `roles` (changed, H177): 5 bots -> 2 / 1 / 2; 3 bots -> 1 / 1 / 1; 2 bots -> 1 / 0 / 1.
- `lead-under-fire` (new, AC3): a leader with 2 followers on cs_italy's route meets a Rebel bot placed 12 m ahead: `lead-fight ... stop=0`
  only, `moved` grows every line, no stand still over 1 s except a lag wait.
- `handover-20` (new, AC4): a bot leader with 2 followers is killed with a Special Force bot 15 m away in sight -> `TFHOSTAGE handover ...
  dist=15.x`; with him 15 m away behind a wall -> Lost; with a human leader (the host on Special Force with a scripted lead) -> the same.
- `second-trip` (new, AC5): a rescuer rescues his one hostage; another hostage Held 40 m away in another room -> `second-trip`, the call, the
  lead, the rescue; with every other hostage led by the second rescuer -> `none -> hunt`.
- `guard-cover` (new, AC2 choice): two rescuers, one guard: the guard moves to the one who starts leading.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx7-leaders-survive`, from the latest `tf-base-N`)

- `game_shared/bot/tf_bot_escort.h`, `game_shared/bot/tf_bot_escort.cpp`
- `game_shared/tf_hostage_follow.h`, `game_shared/tf_hostage_follow.cpp`
- `server/bot/tf_bot_flank_run.h`, `server/bot/tf_bot_flank_run.cpp`, `server/bot/tf_bot_escort_run.cpp`, `server/bot/tf_bot_hostage_run.cpp`,
  `server/bot/tf_bot.h`
- `server/npc/npc_hostage.cpp`, `server/tf_hostage_server.h`, `server/tf_hostage_server.cpp` (`Rescue76()`)
- `client/tf_bot_selftest.cpp`, `client/tf_hostage_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`
- hl repo: `plans/2026-12-28_2027-01-01/83. P15cx.7 .../evidence.md`, `evidence/`, gitlink PR. Documents in task 73 (H177-H181 added there).

## Evidence (task 76's protocol and target, unchanged)

- Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, `TF_NO_MOUSE=1`; `mp_roundtime 0` (5:00),
  `tf_bot_quota 10`, the host a team-less spectator (`tf_test_bot_hostage host-spectator on`, no god, no notarget), Default, cs_italy,
  cs_italy_cz, cs_office, **3 complete rounds each** with 10 players (task 76's driver and tally, `tally_rescue.py` extended with the
  columns below), `tf_dev_route_learn_reset` at the start of each run, `sys_timescale 3` as in task 76.
- **Before (AC1):** the same build with `tf_dev_rescue_76 1`. **After:** `tf_dev_rescue_76 0`. Plus about 3 Ghost rounds on cs_italy after.
  No repeat batches.
- **Per round** (task 76 form plus): roles, `guard-cover`, `lead-fight` lines and `stop=1` count (0 after), leader deaths, hand-overs with
  their distances (how many beyond 10 m), second trips, `at30` states, the hostages rescued and by whom, result and why, rescue times, why
  each lead did not finish.
- **Target (AC7, the final result, as task 76):** the 9 Default after rounds rescue **at least 8 hostages** and win **at least 2 rounds by
  `hostages-rescued`**, reported next to the before numbers. A miss is reported with the numbers and the per-round reasons (H52) for the
  human to decide; no re-runs to chase it.
- **Mechanics (AC6, AC8), each in every after round:** task 76's (collect at most 20 s from the first follower, at most 4 collect task
  changes per hostage, no wait line, every lead that reaches a zone with followers ends with every follower rescued), `rescuers-strayed=0`
  at 30 s, `near-non-rescuer=0` (guards counted with rescuers), and no `lead-fight ... stop=1` line. A miss is a defect fixed in this task.

## Done when

The self-tests pass (changed expectations listed), the stages pass on cs_italy and cs_office, the before / after table with the target and the
mechanics is reported, the x64 test and real builds succeed, the PrimeXT PR is merged and tagged and the hl PR is merged.
