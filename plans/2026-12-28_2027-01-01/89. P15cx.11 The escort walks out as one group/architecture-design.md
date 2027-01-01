# 89. P15cx.11 The escort walks out as one group - architecture design

- **Task:** folder 89, P15cx.11 (feature number to be given by the product owner; proposed F70). Decisions **H185** (formation: attackers,
  hostages, rescuer last), **H186** (sequence), and the architect's **H190-H195** (`hostage-rescue-p15cx/proposal.md` section 5b). Replaces
  task 87 (cancelled 2027-01-01) together with task 88.
- **`description.txt`:** to be written by the product owner from this design and the proposal.
- **Depends on:** 88 (the one-rescue win rule: this task's target is measured under it), 86 (merged, `tf-base-486`). **Needed by:** 73.
- **Status:** ready ("Do it, I care about the final result"). **Ghost variant: H196, section 4b** (its details to confirm). **To confirm with the human (not blocking):** H190 (who the hostages trail),
  H191 (the guard folds into the attackers), H195 (the target).
- **Reuse:** the stuck-leader fix of task 87's work in progress (branch `tf/p15cx9-close-follow`: the node-by-node route walk, the replan
  after 3 s, the unstuck watchdog after 6 s; design 87 D8) is taken over **if its code is sound** (the developer reads it against design 87 D8
  and its `route-trap` stage); otherwise it is written here to that design. Nothing else of task 87 is kept.
- **Code read:** `tf-base-486`: `server/npc/npc_hostage.{h,cpp}` (`m_hLeader` = the player the hostage walks behind, `m_hCtlLeader` = the
  player the control state names, `StartFollowing`, `ServiceLeader`, `ServiceStrict`, the trail), `game_shared/tf_hostage_follow.*`,
  `server/bot/tf_bot_flank_run.cpp` (roles, clearers, fronts), `server/bot/tf_bot_attack_run.cpp` (`RescueRouteStep`, `AttackStep`),
  `server/bot/tf_bot_hostage_run.cpp`, `game_shared/bot/tf_bot_escort.*`; task 86 evidence (the rescuer far behind a stale front, the
  route trap).
- **Conventions followed:** as tasks 76, 83, 86.

## Goal

The rescuers (1-2) go and call the hostages; the attackers join the rescuer at the hostages; then the group walks out together on the best
route: the attackers in front, the hostages following the front, the rescuer last covering the rear; nobody is left at the hostage spawn.

## Decisions and choices

| Id | Source | Rule |
|---|---|---|
| H185 | human answer 3 | Formation on the walk out: attackers in front, then the hostages, the rescuer **last**, covering the rear. |
| H186 | human answer 4 | Sequence: the rescuers go and Use the hostages; the attackers group with the rescuer at the hostages; the group walks out together with the attackers leading. |
| H190 | architect | **The hostages trail a guide.** The control leader (the Special Force player whose call made it follow: frag, HP bar, strict-follow ownership, H96-H104) is unchanged; the player the hostage **walks behind** (`m_hLeader`) becomes the group's **guide**: the front attacker of the group. The strict-follow file (1.5 m, then 1.1 m each), the trail, the crouch and the never-stall ladder are kept, with the guide's trail. **Guide hand-over:** the guide dies or leaves -> the next living attacker of the group (the nearest ahead on the route) becomes guide at once (no roll: the control is unchanged); no attacker left -> the **rescuer** becomes the guide (the file trails him, rescuer in front). **Rescuer dies:** the control hand-over of H179 (20 m, in sight; a group attacker normally qualifies) names the new control leader; that bot takes the rescuer role and walks last; the guide stays. **Humans:** a human is never made a guide; a human rescuer's hostages follow him as today (he leads), and the bot attackers of his group walk ahead of him on his route. |
| H191 | architect | **Group forming.** At the first live tick the attackers are dealt over the rescuers by the rescuers' hostage groups (most hostages first, at least one each while attackers last) and walk to their rescuer (not along the route). The H177 guard is not used in this mode: it is one more attacker of the group. The group **leaves** when its rescuer's collect has ended (task 76 rules) and at least min( 2, living attackers of the group ) attackers are within 10 m of him, or **15 s** after the collect ended, whatever is there. Log `TFBOTH group rescuer=%d state=forming|moving attackers=%d near=%d`. |
| H192 | architect | **Formation spacing.** The guide walks the route (H158's best route, the rescuer's pick) at the lead pace; the first hostage 1.5 m behind him (the strict file); the other attackers 6-10 m **ahead** of the guide on the route (the point of the group, clearing); the rescuer 3-5 m behind the last hostage, facing back when no enemy is seen ahead (covering the rear). The guide never stops for a fight (H178 applies to the guide) and waits for a lagging hostage as a leader did (the 6 s lag rule, moved to the guide). |
| H193 | architect | Replaces H182 / H183 (clear ahead, follow a front) for the walk out; the group moves together, no front. The stuck fix (node walk, replan 3 s, unstuck 6 s) applies to the guide and the rescuer. A guide or rescuer stands still at most 5 s without a named reason (call, hostage lag, in-zone walk-through, forming). |
| H194 | architect (coordinator's mechanical check) | At Live + 30 s no rescuer and no hostage is within 8 m of its start position unless its group is `forming` (logged `TFBOTFLANK at30 ... state=forming`); forming lasts at most 15 s after the collect ends. |
| H195 | architect | The target of the after run (the win rule is H184): **at least 4 of the 9 Default rounds won by `hostages-rescued`**, plus the mechanics below. |
| H196 | human 2027-01-01 ("As I inspect, in Ghost mode, the Special Force must go together because they can use gun while ghost can only use knife. It is a bit different from default hostage rescue mode") | **Ghost match on a hostage map: the whole Special Force bot team moves as one tight group** (to the hostages, during the collect, on the walk out); no attacker roams, clears ahead or hunts alone; the group's guns cover every side. Section 4b gives the rules; the details marked **to confirm** are the architect's. Default keeps H185-H195 as they are. |

Kept: collect, stall call, lead-through a small zone (done by the guide), H179's 20 m control hand-over, H180's second trip (only if the round
goes on: one rescue wins), the rescuer gate of task 86 (no hunt / answer before the walk), the route record H158, the hold-fire rule for
hostages, the call rolls.

## Database changes

None.

## API changes

None.

## Environment variables

None. New test-build cvar `tf_dev_rescue_86` (1 = the task 86 behaviour as merged: the before), registered in `server/bot/tf_bot_hostage_test.cpp`.

## Design

### 1. Pure rules

**`game_shared/bot/tf_bot_escort.{h,cpp}`:**

```cpp
namespace tf_bot_escort
{
// H191
constexpr float kGroupNearU = 10.0f * kUnitsPerMeter, kFormMaxS = 15.0f;
int DealGroupAttackers( const int *hostagesPerRescuer, int rescuers, int attackers, int *outPerRescuer );	// most hostages first, >= 1 each while they last
enum class GroupState : unsigned char { Gathering = 0, Forming, Moving };
GroupState GroupStateFor( bool collectEnded, int attackersNear, int attackersAlive, float sinceCollectEndS );	// Moving when collectEnded and ( near >= min( 2, alive ) or since >= kFormMaxS ); Forming when collectEnded; else Gathering
// H190: the guide among the group's living attackers (the nearest ahead of the first hostage along the route; none ahead: the nearest); -1 none -> the rescuer guides
int PickGuide( const float *alongOfAttacker, const bool *alive, int n, float firstHostageAlong );
// H192
constexpr float kPointMinU = 6.0f * kUnitsPerMeter, kPointMaxU = 10.0f * kUnitsPerMeter;	// point men ahead of the guide
constexpr float kRearMinU = 3.0f * kUnitsPerMeter, kRearMaxU = 5.0f * kUnitsPerMeter;		// the rescuer behind the last hostage
float PointTargetAlong( float guideAlong );		// guideAlong + 8 m
float RearTargetAlong( float lastHostageAlong );	// lastHostageAlong - 4 m (never < 0)
bool RearFacesBack( bool enemySeenAhead );		// true unless an enemy is seen ahead
// H193: the stop rule (reused from design 87 D7 without the front)
enum class StopWhy : unsigned char { None = 0, Call, HostageLag, InZone, Forming, Stuck };
bool GroupStopAllowed( StopWhy why, float stoppedS );	// a reason: allowed; None: at most 5 s
// H194
bool At30AtSpawn( float distToStartU, bool forming );	// true = a failure: within 8 m of its start and not forming
}
```

**`game_shared/tf_hostage_follow.{h,cpp}`:** `bool GuideMayBe( bool isBot, bool alive, bool specialForce )` (bots only, H190), and the guide
hand-over choice `int NextGuide( ... )` mirroring `PickGuide` for the hostage side when the server board has none (the rescuer).

### 2. The hostage (`server/npc/npc_hostage.{h,cpp}`)

- New `void SetGuide( CBasePlayer *guide, const char *why )`: sets `m_hLeader` (the player walked behind) while `m_hCtlLeader` and the control
  state are untouched; the trail switches to the guide's trail the way a hand-over switches it today (the rejoin ladder of P15ct.10 covers the
  jump); `guide == nullptr` -> back to the control leader. Log `TFHOSTAGE guide ent=%d guide=%d ctl=%d why=group|guide-dead|no-attacker|human`.
- `ServiceLeader`: a guide who dies or leaves (not the control leader) calls the server's next-guide (section 3) instead of `LeaderDied`;
  the control leader's death keeps H179.
- The rescue frag, the HP bar and the strict-follow "taken" rule read the control leader (unchanged); the lag report (`TrailLag`) is read
  by the guide's bot.

### 3. The plan (`server/bot/tf_bot_flank_run.{h,cpp}`)

- In the new mode: roles = rescuers (H135) and attackers (the guard folded in, H191); `DealGroupAttackers`; each attacker's `groupOf` = its
  rescuer; `GroupStateFor` per group every 0.25 s; at `Moving`: `PickGuide` -> each follower of the rescuer `SetGuide( guide, "group" )`;
  a guide's death -> `PickGuide` again at once (`why=guide-dead`), none -> `SetGuide( nullptr, "no-attacker" )`.
- The H182 / H183 clearers and fronts are off in the new mode (kept for `tf_dev_rescue_86`).
- `at30`: per rescuer and per hostage: `At30AtSpawn` -> `TFBOTFLANK at30 ... state=forming|moving|at-spawn`, summary `at-spawn=%d` (pass: 0).

### 4. The bots (`server/bot/tf_bot_attack_run.cpp`, `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot.h`)

- **Attacker, Gathering / Forming:** walk to the rescuer (by path, the node walk), hold within 10 m of the group at a cover node facing the
  way out; fight by the normal rules within 20 m of the group (no hunt).
- **Guide (Moving):** `RouteNodeWalk` along the rescuer's chosen route; the lag wait for the last hostage (6 s, then on); walking fight (H178);
  the lead-through of a small zone (task 76) done by the guide. Log every 2 s `TFBOTH group-walk guide=%d rescuer=%d along=%.1f last-hostage=%.1f rescuer-along=%.1f`.
- **Point attackers:** `PointTargetAlong( guide along )`, fight by the normal rules, never more than 15 m ahead of the guide.
- **Rescuer (Moving):** `RearTargetAlong( last hostage along )`, the view back by `RearFacesBack`, fights what threatens the rear; before
  Moving: today's collect, then hold with his followers until `Moving` (no walk out alone).
- **No attacker at all** (one Special Force bot, or all dead): the rescuer is the guide and leads as in task 83 (walking leader, no wait).
- **Stops:** `GroupStopAllowed`; a stop over 5 s with no reason logs `TFBOTH group-stop slot=%d why=none for=%.1f` (a defect).
- **Stuck fix:** the reused node walk and watchdog for the guide, the rescuer and the attackers walking to the group
  (`TFBOTH lead-stuck ... action=replan|unstuck|skip-node`).

### 4b. Ghost match variant (H196)

Applies when `tf_ghost_server::MatchOn()` and the round is a hostage round (Ghost on a cs_ map); Default keeps sections 1-5. The escort
rules of sections 2-5 still hold inside the group (the guide, the strict file, the rescuer's call, the stuck fix), with these changes
(every number **to confirm**):

| # | Point | Choice (to confirm) |
|---|---|---|
| G1 | Roles | Rescuers as H135 (1 for 1-4 Special Force players, 2 for 5 or more); **every other bot is an escort of one single group** (no attacker split, no point men, no guard role, no clearers, no sweep, no hunt). With two rescuers, the group collects the **nearest** rescuer's hostages first, then walks to the other's; the second rescuer stays in the group (he is not sent alone to another room). |
| G2 | The first stage | **No separate "attackers go to the hostages" stage:** at the first live tick the whole team forms at the spawn (at most 5 s, then goes with whoever is there) and walks to the hostages as the group, the rescuer in the middle. |
| G3 | Spacing | Every member within **7 m of the group's centre** (the mean of the living members and the hostages that follow); members keep at least **1.5 m** from each other (no bunching in a doorway). On the move the guide walks the route at the group's pace (the slowest member's, with followers the lead pace). |
| G4 | Facings (cover every side) | The members' view sectors are dealt around the group's direction of travel: 1 member -> front; 2 -> front, rear; 3 -> front, left-rear, right-rear; 4 -> front, left, right, rear; 5+ -> the 4 sectors, the extra ones front. The **rescuer takes the rear** while his hostages follow (H185 kept: he walks last, facing back). A member fights an enemy in his sector or one who hit him; he **never leaves the group** to chase (at most 7 m from the centre, then back). Pure: `int tf_bot_escort::GhostSectorFor( int memberIdx, int members, bool isRescuer )` (degrees offset from the travel direction). |
| G5 | A member who falls behind | The group **slows** (the guide walks at half pace) while a member is farther than 10 m from the centre; beyond **15 m for 5 s** the whole group **stops and holds** (members face out) until he is within 10 m, at most **10 s**; then it goes on and the straggler runs to it (he never hunts on his way). A dead member is dropped from the count at once. |
| G6 | The collect | While the rescuer calls, the others stand around him within 7 m, facings by G4 (the rescuer's sector is free while he calls: the front member turns to cover it). |
| G7 | The ghost near a hostage (H157) | Unchanged on the Rebel side; inside the group the hostages are within the ring of guns, which is the point of H196. |
| G8 | Check (Ghost rounds) | Logged every 2 s: `TFBOTH ghost-group size=%d centre=(...) spread-max=%.1f members=<slot:dist,...>`; per round the **median distance of each Special Force bot to the group centre** (pass: at most 7 m for every bot) and **no Special Force bot more than 15 m from the centre for more than 5 s** except while dead, during G2's first 5 s or inside G5's hold (a straggler running back counts as a failure only past the 10 s hold). |

Pure rules (in `game_shared/bot/tf_bot_escort.{h,cpp}`):

```cpp
namespace tf_bot_escort
{
constexpr float kGhostRingU = 7.0f * kUnitsPerMeter, kGhostMinGapU = 1.5f * kUnitsPerMeter;
constexpr float kGhostSlowU = 10.0f * kUnitsPerMeter, kGhostStopU = 15.0f * kUnitsPerMeter, kGhostStopAfterS = 5.0f, kGhostHoldMaxS = 10.0f, kGhostFormS = 5.0f;
bool GhostGroupMode( bool ghostMatch, bool hostageRound );			// both
float GhostSectorFor( int memberIdx, int members, bool isRescuerLeading );	// G4: offset in degrees from the travel direction (0 front, 180 rear)
enum class GhostPace : unsigned char { Walk = 0, Slow, Hold };
GhostPace GhostGroupPace( float farthestMemberU, float farthestSinceS, float heldS );	// G5
bool GhostMayChase( float distFromCentreU );					// <= kGhostRingU
}
```

Server: `server/bot/tf_bot_flank_run.cpp` builds the one group (roles logged `TFBOTH roles mode=ghost-group rescuers=%d escorts=%d`), keeps
its centre and the sectors every 0.25 s; `server/bot/tf_bot_attack_run.cpp` gains the escort member step (position on the ring by sector,
the G5 pace); the rescuer and guide steps read `GhostGroupPace`. Tests: `client/tf_bot_selftest.cpp` `TestGhostSectors`, `TestGhostGroupPace`,
`TestGhostMayChase`; stage `ghost-group` (new, `tf_test_bot_hostage`, Ghost on cs_italy): the team forms, walks to the hostages as one group,
collects, walks out; a member held back by the stage makes the group slow, then hold at most 10 s; the G8 numbers printed.

### 5. Edge cases

- One Special Force bot: rescuer and guide in one (task 83 lead). Two: 1 rescuer, 1 attacker = the guide.
- Two rescuers: two groups, the attackers dealt; the first group moving may win the round.
- A human rescuer: his hostages follow him; the bot attackers of his group walk 6-10 m ahead of him on his route; no guide.
- The hostages of a rescuer scattered in rooms (P15cy later): the collect cap still ends the collect; the group leaves with who follows.
- Guide and point attacker dead in one fight: the rescuer becomes the guide at once (`why=no-attacker`).

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`** (new): `TestDealGroupAttackers`, `TestGroupState` (the 10 m, min( 2, alive ) and 15 s
edges), `TestPickGuide` (nearest ahead; none ahead; none alive -> -1), `TestFormationTargets` (point +8 m, rear -4 m floor 0, faces back),
`TestGroupStopAllowed` (each reason; none at 5 s), `TestAt30AtSpawn` (8 m edge, forming passes). **`client/tf_hostage_selftest.cpp`**:
`TestGuideMayBe`, `TestNextGuide`. **Changed existing tests:** none (the task 83 / 86 functions stay for the old modes).

**Server test-build stages** (`tf_test_bot_hostage`, `tf_test_hostage`):
- `group-form` (new): cs_italy: 1 rescuer, 2 attackers: the attackers walk to the rescuer, `forming` then `moving` when both are within 10 m;
  with one attacker held away the group moves 15 s after the collect.
- `formation` (new): during the walk the logs show the guide first, the hostages 1.5-5 m behind him, the point attacker 6-10 m ahead, the
  rescuer 3-5 m behind the last hostage on 90 % of the `group-walk` lines.
- `guide-handover` (new): kill the guide -> the next attacker guides at once (`TFHOSTAGE guide ... why=guide-dead`), the hostages follow him;
  kill every attacker -> the rescuer guides; kill the rescuer -> the control hand-over (H179) to a group attacker, the guide unchanged.
- `route-trap` (from task 87's work, AC of H193): cs_italy_cz trap spot: replan within 3 s, moving within 10 s.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx11-group-escort`, from the latest `tf-base-N`)

- `game_shared/bot/tf_bot_escort.h`, `game_shared/bot/tf_bot_escort.cpp`, `game_shared/tf_hostage_follow.h`, `game_shared/tf_hostage_follow.cpp`
- `server/npc/npc_hostage.h`, `server/npc/npc_hostage.cpp`
- `server/bot/tf_bot_flank_run.h`, `server/bot/tf_bot_flank_run.cpp`, `server/bot/tf_bot_attack_run.cpp`, `server/bot/tf_bot_hostage_run.cpp`,
  `server/bot/tf_bot.h`
- `client/tf_bot_selftest.cpp`, `client/tf_hostage_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`, `server/tf_hostage_test.cpp`
- hl repo: evidence folder (the task 86 driver and tally with the group columns), gitlink PR. Documents in task 73.

## Evidence (the tasks 76-86 protocol)

- Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, `TF_NO_MOUSE=1`; `mp_roundtime 0` (5:00), `tf_bot_quota 10`, the host
  a team-less spectator (no god, no notarget), Default, cs_italy, cs_italy_cz, cs_office, **3 complete rounds each** with 10 players, the route
  record reset per map, `sys_timescale 3`; about 3 Ghost rounds on cs_italy after (the H196 group; before = `tf_dev_rescue_86 1` is not
  re-run for Ghost). Both runs under task 88's win rule.
- **Before:** `tf_dev_rescue_86 1` in the same build; **after:** 0. No repeat batches.
- **Per round:** result and why, the time of the first rescue, group forming time (collect end to `moving`), formation distances (the
  `group-walk` lines), guide hand-overs, control hand-overs, rescuer and guide deaths, `at30` states, `group-stop` and `lead-stuck` lines.
- **Target (H195):** at least **4 of the 9 Default after rounds won by `hostages-rescued`**, next to the before; a miss is reported with the
  per-round reasons (H52) for the human; no re-runs to chase it.
- **Mechanics, every after round (a miss is a defect fixed here):** `at30 ... at-spawn=0` (H194); no `group-stop why=none` over 5 s and no
  guide or rescuer in one spot (0.5 m) for more than 10 s; the formation order on 90 % of the `group-walk` lines; every group that reaches a
  zone ends the round with a rescue; `rescuers-strayed=0` (task 86's gate). **Ghost rounds (H196, G8):** every Special Force bot's median
  distance to the group centre at most 7 m, and no bot more than 15 m from it for more than 5 s outside the named exceptions.

## Done when

The self-tests pass, the stages pass on cs_italy (and the trap stage on cs_italy_cz), the before / after table with the target and the
mechanics is reported, the x64 test and real builds succeed, the PrimeXT PR is merged and tagged, the hl PR is merged.
