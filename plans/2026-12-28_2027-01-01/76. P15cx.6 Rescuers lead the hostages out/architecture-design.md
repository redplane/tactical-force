# 76. P15cx.6 Rescuers lead the hostages out - architecture design

- **Task:** folder 76, P15cx.6, feature F57. Fixes 1-5 of `hostage-rescue-p15cx/rescue-rate-diagnosis.md` and decisions H173-H176 (recorded in
  `hostage-rescue-p15cx/proposal.md` section 5b with the architect's choices for H175's open defaults, below).
- **Depends on:** 69-72 (merged, PrimeXT `tf-base-481`). **Needed by:** 73 (acceptance) and through it 74 (P15cy).
- **Status:** ready. The human said "Do it, I care about the final result": the open defaults of H175 and the fate of the middle hold are the
  architect's choices (section "Choices"), recorded in the proposal. `TestDecideHostageTask` may change under H176.
- **Code read:** PrimeXT `tf-base-481` (`game_shared/bot/tf_bot_hostage.{h,cpp}` `DecideHostageTask`, `server/bot/tf_bot_hostage_run.cpp`
  `HostageMissionStep` / `HostageMoveStep` / `HostageCallStep` / `HostageLeadStep`, `server/bot/tf_bot_attack_run.cpp` `RescueRouteStep`,
  `server/bot/tf_bot_flank_run.cpp` roles / replacement / `at30`, `game_shared/bot/tf_bot_escort.{h,cpp}`).
- **Conventions followed:** as tasks 70-72 (pure rules in `game_shared/bot`, checked by `client/tf_bot_selftest.cpp`; server code in
  `server/bot`; `TF...` logs in both builds; test code under `#ifdef TF_DEV_TESTS`; `tf_dev_sf_old 1` stays the P15ct.5 behaviour).

## Goal

Special Force bot rescuers reach the hostages, gather them without stalling, leave at once with guards around them, and bring every follower
into the zone, so natural 5:00 rounds end in rescues.

## Choices (architect, under "Do it, I care about the final result"; recorded in the proposal as part of H175 / H174)

| Point | Choice | Why |
|---|---|---|
| Guards by team size | `GuardsWanted = min( rescuers, players - rescuers )` over the **living Special Force players** (bots and humans) counted at the first live tick: 1 player -> 0; 2 -> 1; 3-4 -> 1; 5-6 -> 2; 7+ -> 2 (one per rescuer). Guards are bots. | One guard per leader covers each walking group; in a 5 v 5 this gives 2 rescuers, 2 guards, 1 attacker (Special Force win by rescue, the human's stated aim). |
| Which role is dropped first when bots are few | **attackers first, then guards**; a rescuer is never dropped. H135's "at least one non-rescuer" is met by the guard. | The rescue is the win condition; the guard protects it. |
| Guard distance | collecting: within **8 m** of the group (rescuer + his followers + the hostages he collects), standing at a cover spot 4-8 m toward the nearest threat (the last known Rebel, else the route ahead); leading: **5 m ahead** of the leader on his route (the first to meet an ambush), never more than **8 m** from the group. | The ambushes of task 71 sit 3-12 m off the route; a guard ahead meets them first. |
| Guard fight leash | fights an enemy within **20 m** of the group or one that hit him in the last 2 s; follows at most **8 m** beyond the 8 m ring (the guard leash of P15cq.9), then walks back shooting. Never hunts, never throws a frag farther than 20 m from the group (the frag-near-hostage rule still applies). | "guard and cover the rescuers", not a hunt. |
| Replacement of a dead rescuer | **his guard** takes his role at once (the guard is at the hostages); a new guard is the nearest attacker after 2 s (H136's timing). With no guard, H136 as today (nearest attacker after 2 s). | The guard is already there; the attacker walk back was a cause of C3. |
| Guard and the hand-over (H104) | **no change to H104**: a guard is a Special Force member, so a hostage whose leader died follows the nearest member within 10 m in sight, which is normally the guard (within 8 m); the guard then takes the rescuer role (the row above). | Keeps one rule; the guard's distance makes H104 work. |
| A human rescuer (H136) | each human leader **gets a bot guard** like a bot rescuer (logged `guard-for=human`). | "guard and cover the rescuers" names no exception. |
| The middle-of-route hold | **removed** in the new mode (H174: leave at once, clear or not). `RescuerMayPassMiddle` stays only for `tf_dev_sf_old 1`. Fix 4's limit is then met by construction; AC5 is shown by the log having no `rescuer-wait at=middle`. | H174 replaces the wait for "clear"; a mid-route hold is the same wait later. |
| Fix 1-3 numbers | confirmed as the diagnosis proposes: ring enter 8 m / leave 10 m by path, a hostage counts only with path <= 12 m and <= 2 x its straight distance, collect cap 8 s after the first follower, per-hostage give-up after 8 s with no progress, forget 30 s; stall = less than 0.5 m gained in 2 s with the hostage in sight within 15 m; small zone: walk through when the file does not fit or after 3 s of `lead-wait` with a follower outside. | Measured in the diagnosis' traced rounds. |

## Database changes

None.

## API changes

None (no network message, no cvar in the real game).

## Environment variables

None. Test-build cvar kept: `tf_dev_sf_old` (1 = P15ct.5). New test-build cvar `tf_dev_rescue_old` (1 = tasks 69-72 as merged:
no guards, no leash, the 20 s wait, the old collect; the **before** of AC1 on the same build), registered in `server/bot/tf_bot_hostage_test.cpp`
like `tf_dev_sf_old`.

## Design

### 1. Pure rules

**`game_shared/bot/tf_bot_hostage.{h,cpp}` (fix 1, fix 2, fix 3):**

```cpp
namespace tf_bot
{
constexpr float kCollectEnterU = 8.0f * kHostageUnitsPerMeter, kCollectLeaveU = 10.0f * kHostageUnitsPerMeter;	// fix 1: the ring, by path, with hysteresis
constexpr float kCollectPathMaxU = 12.0f * kHostageUnitsPerMeter, kCollectPathFactor = 2.0f;	// a hostage whose path is longer, or over 2 x its straight distance, is not in the ring
constexpr float kCollectCapS = 8.0f;		// fix 1: collecting ends this long after the first follower
constexpr float kGotoGiveUpNewS = 8.0f, kUnreachableForgetNewS = 30.0f;	// fix 1: per hostage, not restarted by a target switch
constexpr float kStallGainU = 0.5f * kHostageUnitsPerMeter, kStallWindowS = 2.0f, kStallCallRangeU = 15.0f * kHostageUnitsPerMeter;	// fix 2
// the ring test: path known (>= 0), path <= kCollectPathMaxU and <= kCollectPathFactor x straight, and path <= kCollectEnterU (not in the ring before) or <= kCollectLeaveU (in it before)
bool InCollectRing( float pathU, float straightU, bool inRingBefore );
// fix 2: call from here: the walk gained < kStallGainU in the last kStallWindowS, the hostage is in sight (a trace that counts monsters and bodies) and within kStallCallRangeU
bool CallFromStall( float gainedU, float windowS, bool inSight, float straightU );
// fix 3: the file of n followers behind a leader: 1.5 m + 1.1 m x ( n - 1 ) (the strict-follow spacing H96-H104), n <= 0 -> 0
float FileLengthU( int followers );
bool FileFitsZone( float zoneDepthAlongU, float leaderDepthU, int followers );	// the file behind the leader's stop stays inside: FileLengthU <= leaderDepthU (the depth of the leader inside the zone along his way in)
float WalkThroughPastEdgeU( int followers );	// how far past the zone's far edge the leader walks: FileLengthU( followers ) + 0.5 m
}
```

`HostageView` gains `bool ringBefore` (the hostage was in this bot's collect ring last think). `HostageSelfIn` gains `int collectKeepEnt` (the
hostage the rescuer is collecting now), `float sinceFirstFollowerS` (< 0 = no follower yet) and `bool newRules` (false = today's rule, for
`tf_dev_rescue_old` / `tf_dev_sf_old`). `DecideHostageTask`, branch "followers > 0", new rule:
1. `sinceFirstFollowerS >= kCollectCapS` or followers >= `kMaxLeadFollowers` -> `LeadOut` (the collect ends; the rest is another trip's);
2. else the kept collect target when it is still callable and `InCollectRing( ..., true )` -> Call (inside `callRange`) or GoTo;
3. else the nearest callable hostage with `InCollectRing` (by path, `ringBefore` for the hysteresis), not unreachable -> Call / GoTo;
4. else `LeadOut`.
The no-follower branch is unchanged (its `keepEnt` / `strongKeep` already keep the target).

**`game_shared/bot/tf_bot_escort.{h,cpp}` (H173, H174, H175):**

```cpp
namespace tf_bot_escort
{
// ---- H175: guards ----
int GuardsWanted( int sfPlayersAlive, int rescuers );		// min( rescuers, players - rescuers ), never < 0
struct RoleSplit3 { int botRescuers; int guards; int attackers; };
// the bots of the plan: botRescuers as RescueRoles (H135, H136); guards = min( GuardsWanted( players, botRescuers + humanLeaders ), bots - botRescuers ); attackers = the rest.
// Few bots: attackers are dropped first, then guards; a rescuer never (a lone bot rescues)
RoleSplit3 RescueGuardRoles( int sfPlayersAlive, int humanLeaders, int sfBots );
constexpr float kGuardRingU = 8.0f * kUnitsPerMeter, kGuardAheadU = 5.0f * kUnitsPerMeter, kGuardFightU = 20.0f * kUnitsPerMeter, kGuardChaseU = 8.0f * kUnitsPerMeter;
enum class GuardMove : unsigned char { Cover = 0, Ahead, Return };
// collecting (leader not leading): Cover (a spot 4-8 m from the group toward the threat); leading: Ahead (kGuardAheadU ahead on his route); beyond kGuardRingU + kGuardChaseU from the group: Return
GuardMove GuardAction( bool leaderLeading, float distToGroupU );
bool GuardMayFight( float enemyToGroupU, bool hitRecently );	// enemyToGroupU <= kGuardFightU || hitRecently
// the dead rescuer's successor: his guard (alive) first, else the nearest attacker (H136); returns the slot index in the candidates, -1 none
int PickSuccessor( const int *guardOfDead, int nGuards, const float *attackerDistU, int nAttackers, bool *isGuard );

// ---- H173: the rescuer's leash before he leads ----
constexpr float kRescuerLeashU = 15.0f * kUnitsPerMeter;	// an enemy within this of him or of the hostage group is fought
constexpr float kRescuerHitS = 2.0f;				// or one that hit him this recently
bool RescuerMayFight( float enemyToMeU, float enemyToGroupU, float sinceHitS, bool leading );	// leading: always (H111 governs the walk); else within the leash or hit
bool RescuerMayThrow( bool leading );				// before he leads: no grenade throw (no throw at range)
bool RescuerMustReturn( float toGroupU, bool leading );		// not leading and farther than kRescuerLeashU from the group

// ---- H174: no wait ----
// the best-valued route (H158 value; a tie within kValueTie: the shorter), Clear or not; -1 only for n <= 0
int PickRescueRouteNow( const RouteChoiceIn &in );
// while leading: switch at the next junction when his route turned Unsafe and another route is not Unsafe and its value is >= his (H174; H138's junction rule kept)
bool RescuerSwitchesNow( RouteState mine, RouteState other, float myValue, float otherValue, bool atJunction );
}
```

`PickRescueRoute`, `RescuerMayPassMiddle` and `RescueRoles` stay (old modes, and `RescueGuardRoles` reuses `RescueRoles`).

### 2. The plan (`server/bot/tf_bot_flank_run.{h,cpp}`)

- `tf_bot_flank_server::Role` gains `Guard` (appended). `BuildEscort` (new mode) uses `RescueGuardRoles`; guards are the bots nearest (path) to
  their rescuer's hostage group after the rescuers are named; each guard is bound to one rescuer (bot or human) (`GuardOf( slot )` returns the
  rescuer's player slot). Log `TFBOTH roles rescuers=%d guards=%d attackers=%d humans-leading=%d players=%d long-rifles=%d` and per bot
  `TFBOTH role slot=%d role=guard for=%d guard-for=bot|human`.
- `UpdateEscort`: a human who starts leading gets a guard (the nearest attacker, else none); a dead rescuer's guard takes the rescuer role at
  once (`TFBOTH rescuer-replace dead=%d new=%d from=guard after=0.0`), a new guard is named from the attackers after 2 s; a dead guard is
  replaced by the nearest attacker after 2 s (`TFBOTH guard-replace ...`). Long-rifle roles (H152) are only for attackers.
- `at30`: the per-bot line gains `group-dist=%.1f` (to his hostage group for rescuers and guards); the summary counts `near-non-rescuer`
  without guards (AC8) and adds `rescuers-far=%d` (a bot rescuer farther than `kRescuerLeashU` from his group: AC6).
- New accessors: `bool IsGuard( int slot )`, `int GuardOf( int slot )`, `bool GuardedBy( int rescuerSlot, int guardSlot )`.

### 3. The rescuer (`server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_attack_run.cpp`, `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot.h`)

- **Fix 1:** `HostageMissionStep` fills `ringBefore`, `collectKeepEnt`, `sinceFirstFollowerS` (the time of the first `sf-follow` of this
  lead, reset when the followers drop to 0); the give-up clock moves from `m_gotoEnt` to a per-hostage table `m_gotoProgress[16]` (ent, best
  distance, time of last gain) that a target switch never resets; no gain for `kGotoGiveUpNewS` -> unreachable for `kUnreachableForgetNewS`.
  A task change with followers no longer calls `m_follower.Clear()` when only the collect target changes (the lead plan survives). Logs:
  `TFBOTH collect slot=%d keep=%d ring=%d followers=%d since-first=%.1f` on a change (rate-limited 1 s), `TFBOTH collect-end slot=%d followers=%d why=cap|full|none-left`,
  `TFBOTH unreachable slot=%d ent=%d (no progress for 8 s) forget=30`.
- **Fix 2:** `HostageMoveStep` keeps the gain over the last 2 s; `CallFromStall(...)` -> `HostageCallStep` from where the bot stands (aim at the
  chest, the same Use press, the normal roll: beyond 2 m the trait's chance, H15-H19). The direct / sight trace counts monsters
  (`dont_ignore_monsters`, the bot and the target excluded) so a body or a follower in the way blocks the approach. Log
  `TFBOTH stall-call slot=%d ent=%d dist=%.1f gained=%.2f`.
- **Fix 3:** `HostageLeadStep`, at the zone: when `!FileFitsZone( ... )` or after 3 s of `lead-wait in-zone` with a follower outside the zone, the
  leader walks on along his way through the zone to `WalkThroughPastEdgeU( followers )` past its far edge (a hull trace; where that point is
  not walkable he turns back and walks across the zone the other way, at most twice); each follower is rescued on entry as today. A zone with a
  waypoint inside or a large brush zone where the file fits: the stop as today. Logs `TFBOTH lead-through slot=%d zone=%d followers=%d past=%.1f why=file|wait`.
- **H173:** new role state "collecting" (a rescuer before `LeadOut`): the fight step asks `RescuerMayFight` (enemy distance to him and to the
  group centre, the last hit); a refused enemy is watched, not engaged; `RescuerMayThrow( false )` blocks grenade tasks; hunt and chase tasks are
  not pushed for him; `RescuerMustReturn` pushes the walk back to the group (the existing `GuardLeashMove` with the group centre). Log
  `TFBOTH rescuer-leash slot=%d target=%d dist=%.1f group=%.1f action=ignore|fight|return`.
- **H174:** `RescueRouteStep` (new mode) uses `PickRescueRouteNow` at the collect end (`TFBOTH rescuer-route ... why=best|switched`; never
  `why=waited`), no middle hold, and `RescuerSwitchesNow` at junctions. Removed code paths stay for `tf_dev_rescue_old` / `tf_dev_sf_old`.

### 4. The guard (new `CTfBot::GuardStep`, in `server/bot/tf_bot_attack_run.cpp`; `Role::GuardRescue` appended to `tf_bot::Role`)

- `GuardAction`: Cover -> a cover / camp node 4-8 m from the group toward the threat (`tf_bot_cover` pick, the view to the threat); Ahead -> the
  rescuer's route point `kGuardAheadU` ahead of him (the route of `RescueRouteStep`, the pace of the leader, run when the leader runs);
  Return -> walk back. `GuardMayFight` gates the fight step like the rescuer leash; a frag throw only at an enemy within `kGuardFightU` of the
  group and never one whose blast reaches a hostage (the existing rule). The hold-fire rule for hostages applies (unchanged).
- Logs `TFBOTH guard slot=%d for=%d move=cover|ahead|return dist-group=%.1f` (on a change) and `TFBOTH guard-fight slot=%d target=%d dist-group=%.1f`.
- The guard never fetches or calls a hostage (only rescuers fetch, H136); it becomes a rescuer only by succession or hand-over.

### 5. Edge cases (description, refined)

- One Special Force bot alive (no human): rescuer; no guard, no attacker (`RescueGuardRoles( 1, 0, 1 )`).
- Too few bots: attackers dropped first, then guards; logged `TFBOTH roles ... dropped=attackers|guards`.
- A guard's rescuer dies: the guard takes his role (hostages follow him by H104 when within 10 m; else he calls them as a rescuer).
- A human leads: a bot guard covers him (`guard-for=human`).
- A large zone or a zone with a waypoint inside where the file fits: the stop as today; walk-through only when it does not fit.
- Every route Unsafe at the collect end: he leaves at once on the best-valued route.
- Followers that refused or fled while collecting: left (the cap ends the collect); the second rescuer or a later trip takes them.

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`:**
- `TestDecideHostageTask` (changed under H176; each changed expectation listed in the evidence with its reason): the case "a leader with
  followers calls the nearest callable hostage within 8 m (straight)" becomes "within the path ring" (reason: fix 1, C1a: straight distance let
  an unreachable hostage 7.7-8 m away flip the task); new cases with `newRules = true`: two callable hostages at nearly the same path distance ->
  the kept target stays; a hostage at 9 m path in the ring before stays, at 9 m not in the ring before does not enter; path 13 m or over 2 x
  straight -> not in the ring; `sinceFirstFollowerS` 8.0 -> LeadOut, 7.9 -> the call; 4 followers -> LeadOut; `newRules = false` -> every
  old expectation unchanged.
- `TestCollectRing` (new): `InCollectRing` edges (8 / 8.01 m entering, 10 / 10.01 m staying, 12 m cap, 2x factor, path -1, NaN).
- `TestCallFromStall` (new): gain 0.49 / 0.5 m, window, sight, 15 m edge.
- `TestFileThroughZone` (new): `FileLengthU` 0..4 followers (0, 1.5, 2.6, 3.7, 4.8 m); `FileFitsZone` on the 128 u box with 4 followers false,
  on a 10 m brush true; `WalkThroughPastEdgeU`.
- `TestGuardRoles` (new): `GuardsWanted` and `RescueGuardRoles` for players 1-10 x human leaders 0-2 x bots (the 5 v 5 row: 2 / 2 / 1; drop
  order attackers then guards; a lone bot rescues); `GuardAction`, `GuardMayFight` (20 m edge, hit), `PickSuccessor` (guard first, else the
  nearest attacker, none).
- `TestRescuerLeash` (new): `RescuerMayFight` (15 m to him, 15 m to the group, hit within 2 s, leading always), `RescuerMayThrow`,
  `RescuerMustReturn`.
- `TestPickRescueRouteNow` (new): best value whatever the state, tie within `kValueTie` -> shorter, n = 0 -> -1; `RescuerSwitchesNow` table.
- `TestPickRescueRoute`, `TestRescueRoles`: unchanged (old modes, reused).

**Server test-build stages** (`tf_test_bot_hostage`, `server/bot/tf_bot_hostage_test.cpp`):
- `collect-thrash` (new, AC2): two callable hostages placed 7.5 m and 7.9 m path from a rescuer with 1 follower: at most 2 task changes per
  hostage in 15 s; a hostage at the ring edge does not flip; after 8 s from the first follower `collect-end why=cap`; an unreachable hostage
  (behind a clip brush) given up after 8 s even while the target switched, not retried for 30 s.
- `stall-call` (new, AC3): a body / a follower placed in the rescuer's path to a hostage 5 m away in sight: `stall-call` within 3 s, the roll
  logged.
- `zone-through` (new, AC4; cs_italy and cs_italy_cz): a leader with 4 followers reaches the 128 u zone: `lead-through why=file`, all 4
  rescued; again with a Rebel bot firing 12 m from the zone (the run-ahead of H146 is unsafe then): all 4 rescued.
- `no-wait` (new, AC5, AC7): every route Unsafe at the collect end: `rescuer-route why=best` at once, no `rescuer-wait` line at all; a Rebel
  parked near his route while he walks and another route better: `why=switched` at the next junction.
- `rescuer-leash` (new, AC6): a Rebel bot 30 m from a collecting rescuer: not engaged (`action=ignore`); at 12 m: fought; after the fight he is
  back within 15 m of the group; no grenade throw.
- `guards` (new, AC8): 5 Special Force bots: 2 rescuers, 2 guards, 1 attacker; each guard within 8 m of its group while collecting and 5 m ahead
  on the lead; killing a rescuer makes his guard the rescuer at once (`from=guard`) and the followers follow the guard (H104 hand-over
  logged); a human leading gets a guard.
- Stages of tasks 69-72 that this touches (`roles`, `route-board`, `rescuer-wait` of task 70): `roles` expects the 3-role split in the new mode;
  `rescuer-wait` runs with `tf_dev_rescue_old 1` (listed in the evidence as changed by H174).

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx6-rescuers-lead-out`, from the latest `tf-base-N`)

- `game_shared/bot/tf_bot_hostage.h`, `game_shared/bot/tf_bot_hostage.cpp`
- `game_shared/bot/tf_bot_escort.h`, `game_shared/bot/tf_bot_escort.cpp`
- `game_shared/bot/tf_bot_types.h` (`Role::GuardRescue`)
- `server/bot/tf_bot_flank_run.h`, `server/bot/tf_bot_flank_run.cpp`
- `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_attack_run.cpp`, `server/bot/tf_bot_brain.cpp` (the fight and grenade gates for
  rescuers and guards), `server/bot/tf_bot.h`
- `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`
- hl repo: `plans/2026-12-28_2027-01-01/76. P15cx.6 .../evidence.md`, `evidence/` (cfgs, log extracts, a tally script run with `python -I`),
  gitlink PR. `TACTICAL_FORCE.md` and `CLAUDE.md` are written in task 73 (which gains H173-H176 and these choices).

## Evidence (the final result is the target)

**Protocol (fix 5, AC1 and AC10):** test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture;
`mp_roundtime 0` (5:00 for Default on cs_), `tf_bot_quota 10` with the host a **team-less spectator** (H134 keeps him out; no `god`, no
`notarget`), Default, **cs_italy, cs_italy_cz, cs_office, 3 complete rounds each** (a round cut by the run's end is not counted; the run lasts
until 3 rounds have ended). The route record is reset per map at the start of each run (`tf_dev_route_learn_reset`) so before and after start
equal. **Before** = the same build with `tf_dev_rescue_old 1` (tasks 69-72 as merged). **After** = `tf_dev_rescue_old 0`. Plus about 3 Ghost
rounds on cs_italy after. No repeat batches.

**Reported per round** (the diagnosis' section 3 form): hostages rescued (by a leader, by a run-ahead, alone), SF win by rescue / by
elimination / Rebel win and why, the round time of each rescue, the roles, `at30` (rescuers' and guards' group distance, `near-non-rescuer`),
collect time (first follower to `collect-end`), `lead-through` uses, leader deaths and hand-overs to a guard, and the reason each lead did not
finish.

**Targets for the after run (9 Default rounds):**
1. **Rescue target: at least 8 hostages rescued in the 9 rounds and at least 2 rounds won by `hostages-rescued`** (before: 1 hostage in 8-9
   rounds, 0 rescue wins).
2. **Mechanics (each must hold in every after round):** no collect longer than 20 s from the first follower to `collect-end` (cap 8 s plus the
   last call); at most 4 collect task changes per hostage; no `rescuer-wait` and no `why=waited` line; every lead that reaches a zone with
   followers ends with every follower rescued (no `lead-wait in-zone` longer than 5 s); at Live + 30 s every living bot rescuer within 15 m of
   his hostage group (`rescuers-far=0`) and `near-non-rescuer=0` (guards counted with the rescuers, H148 as amended).

Target 1 is a behaviour outcome (H52: bots decide fights): if it is missed, the report gives the numbers and the per-round reasons (for
example leader deaths on the walk, C3) and names the next lever (the diagnosis' fix 8 options not yet decided: a wider hand-over radius H104,
the leader's fight stop H111); no re-runs to chase the number. Target 2 is mechanical: a miss is a defect to fix in this task.

## Done when

The client self-tests pass (the changed `TestDecideHostageTask` expectations listed with their reasons), the new stages pass on cs_italy,
cs_italy_cz and cs_office, the before / after table is reported with targets 1 and 2 (target 2 met), the x64 test and real builds succeed, the
PrimeXT PR is merged and tagged, the hl gitlink PR is merged.
