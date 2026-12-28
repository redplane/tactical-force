# P15cp.2: Zombie bots rush and swarm without pauses: architecture design

- **Task:** `11. P15cp.2 Zombie bots rush and swarm without pauses` (the human's item 2, 2026-12-28).
- **Depends on:** P15cp.1 (the hit-reaction gate it widens). Fork `tf/p15cp2-zombie-rush` from P15cp.1's tag; hl `features/p15cp2-zombie-rush`.
- **Status: ready. Approved by the human 2026-12-28** ("About the rest, I approve"): replacing the P15ci.6 rules (no gather, the stalk runs,
  rush from 20 m), Q2.1 = (b) (flee only in the Surprise phase and only with no other zombie within 15 m), and the existing test changes below.
- **Followed by:** P15cp.5 (lone humans are high-value targets) adds one input to `ZombiePlanFor`; design the function so a new priority row can
  be added above D2.2 without changing the others.
- **Author:** architect agent, 2026-12-28. Code read at fork `ad1cd0b1` (`tf-base-416`). No production code.

## Goal

A zombie bot always closes in on a reachable human at full speed; in the Swarm phase the whole zombie team rushes one target group at once.

## Root causes of "delay then they approach" (found in the code)

| # | Where | What makes the zombie wait or slow down |
|---|---|---|
| R2.1 | `tf_bot_zombie_team.cpp` `PickTarget` / `SwarmTick`, `ZombieMove` case `Gather` | **The swarm gather.** In the Swarm phase (zombies >= 40 % of the living) every zombie bot first walks to a gather point 10-25 m from the target group, out of its sight, then **waits there** (crouched on odd slots) until 3 zombies are there or 10 s have passed since the first arrived (`SwarmGo`). A zombie in Gather walks past a human it sees unless he is within 5 m or it was hit in the last 1.5 s. Each swarm cycle ends 25 s after its go (`kSwarmCycleMax`) and a new gather starts for every zombie not already rushing. |
| R2.2 | `ZombieMove` case `Stalk`, `SafeToRun` (`tf_bot_ghost`) | **The silent stalk.** In the Surprise phase a zombie within 20 m (straight line) of **any** human, or seen by any human, walks at 68.75 u/s (`walkSpeed`) instead of 250, and the odd slots crouch (54 u/s); it rushes only within 5 m, when seen by its target, when he is busy or after a hit. 20 m straight line can be a 40 m route (a balcony, a wall), all of it walked. |
| R2.3 | `ZombieMove` Stalk / Gather `blocked`, Roam `allBlocked` | **Crouched waits.** 15 failed plans -> crouch still for 5 s (`kBlockedRetry`); no reachable human -> crouch still until one is reachable. |
| R2.4 | `ReactTick` / `AnswerStep` / `CoverStep`, `BrainDecide` (health < 30 -> `SeekCover`) | **The hit reaction.** A hit from an unseen human (behind, above) makes the zombie stand still and turn (`AnswerHit`, 0.5-1.2 s budget + extra), then seek cover when he is still unseen. P15cp.1 removes it for blasts only. |
| R2.5 | `MeleeFightStep` -> `DecideMeleeFire` | **The reaction time stops the approach.** `approach` needs `canAim` (seen for at least the difficulty's reaction, 0.12-0.50 s, restarted each time the target is out of sight for 0.25 s): until then the zombie stands still. Around corners and in a crowd this repeats. |
| R2.6 | `ZombieThink` flee (Z32) | **Flee and heal.** Below 30 % of the start health (750 of 2500) the zombie runs to a hidden spot and stands still until 80 %; with 300 HP every 3 s that is about 15 s out of the fight per flee. Frags and focused fire reach 30 % often in a swarm. |

## Decisions (approved by the human 2026-12-28)

| # | Decision |
|---|---|
| D2.1 | **Swarm without gather.** The Swarm phase keeps one shared target group (`PickSwarmTarget`, fewest humans first, ties by the summed distance) and the phase rule (40 %, Z31). Every zombie bot not in Flee / Heal / LastStand is in Rush on that group at once: no gather point, no wait, no cycle timeout (the cycle ends when the group is gone or every member is unreachable; the next pick is immediate). Each zombie's own target is the nearest reachable member. Removed: `Gather` state, gather point, `SwarmGo`, `kSwarmMinAtGather`, `kGatherMaxSeconds`, `kGatherNearM`, `kGatherMin/MaxFromGroupM`, `kSwarmCycleMax`. |
| D2.2 | **Engage on the way.** A zombie bot (any phase) that sees a reachable human within `kEngageM` 10 m takes him as its target and rushes him (its swarm target comes back when he is dead or unreachable). |
| D2.3 | **Surprise without the slow walk.** The Surprise phase keeps the target choice (`PickIsolatedHuman`) and the hidden route (the `StalkCost` detour), but the zombie **runs** the route; it switches to Rush within `kZombieRushM` (now **20 m**, was 5), when seen by its target, when he is busy, or after a hit. No crouch. `kStalkWalkM` and the silent-walk counters go. |
| D2.4 | **No crouched waits.** A stalk with no path becomes a Rush (`why=no-hidden-path`), never a 5 s wait. With no reachable human (`allBlocked`) the zombie walks to the reachable node nearest the nearest human (`ApproachNode`) and hops under him (`HopUnderStep`), never a crouched stand. |
| D2.5 | **No hit reaction for zombie bots.** The P15cp.1 gate covers every damage kind: no `AnswerHit`, no `SeekCover` (the reaction one and the `health < 30` one in `BrainDecide`). A hit from a reachable human with no fight target makes that human its target (`why=hit`, already the P15ci.6 rule) and the hunt goes to his server-known position. |
| D2.6 | **Approach before the reaction.** For a zombie bot `MeleeFightStep` moves toward a seen target at once; the reaction time gates only the swing (`MeleeFireInput::approachUnaimed`). |
| D2.7 | **Flee (Q2.1 = b, approved).** A zombie bot flees below 30 % only in the Surprise phase and only when no other living zombie is within `kPackM` 15 m; in the Swarm phase or with the pack it fights on to the death (the heal of P15ci.2 still works whenever it stands still unhurt). A flee already running when the phase turns to Swarm or a zombie comes within 15 m continues to its spot (no flip-flop); the heal ends as today (Z32 resume rule). |
| D2.8 | **Unchanged.** The phase rule (40 %), `PickIsolatedHuman`, `PickSwarmTarget`, the last stand, the skill rule (`SkillUseFor`: it now sprints at the start of every swarm rush, still keeping the health above the flee level), the P15ci.5 human bots, the P15cp.1 grenade rule. |
| D2.9 | **Logs.** `TFBOTZ state ...` as today (new whys `swarm`, `engage`, `no-hidden-path`, `approach-under`); `TFBOTZ swarm cycle=<c> target-humans=<n> ...` without the gather fields; `TFBOTZ pause bot=<n> what=<...> s=<secs>` in the test build whenever a living zombie bot with a reachable human moves under 60 u/s for more than 1.0 s (the evidence metric; attacks in reach excluded). |

Single-player / multiplayer: multiplayer only (bots, Zombie match).

## Database changes / API changes / Environment variables

None. No new real-game cvar. `tf_version.h` untouched.

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (changes; pure)
namespace tf_bot
{
constexpr float kZombieRushM = 20.0f, kEngageM = 10.0f, kPackM = 15.0f;		// D2.3, D2.2, D2.7 (b)
enum class ZombieState : unsigned char { Roam = 0, Stalk, Rush, Flee, Heal, LastStand };	// Gather removed (D2.1); ZombieStateName follows
// D2.1 - D2.5: the plan of one zombie bot for this tick (step 4 of ZombieThink as a pure function)
struct ZombiePlanIn
{
	ZombiePhase phase; ZombieState current; bool currentRushIsSwarm;
	bool haveTarget; float targetU; bool targetSeesMe; bool targetBusy;
	float hurtAgoS; bool swarmActive; bool swarmTargetReachable;
	float engageU;			// the nearest reachable human this bot sees (1e9 none)
	bool stalkPathFound;	// false after kPlanTries failed plans
};
struct ZombiePlanOut { ZombieState state; bool swarmRush; const char *why; bool retargetToEngage; };
ZombiePlanOut ZombiePlanFor( const ZombiePlanIn &in );	// NaN distances count as far; never returns Flee / Heal / LastStand (those stay in ZombieThink)
// D2.7 (b): ZombieShouldFlee( health, start ) && phase == Surprise && zombiesWithinPackM == 0
bool ZombieMayFlee( int health, int startHealth, ZombiePhase phase, int zombiesWithinPackM );
// removed: SwarmGo, kSwarmMinAtGather, kGatherMaxSeconds, kGatherNearM, kGatherMinFromGroupM, kGatherMaxFromGroupM, kStalkWalkM
}

// game_shared/bot/tf_bot_combat.h: MeleeFireInput gains `bool approachUnaimed;` (default false: every other bot unchanged).
// DecideMeleeFire: when !canAim and approachUnaimed and reachDist > reach -> approach (never attack).
// server/bot/tf_bot_zombie_server.h: struct Swarm loses haveGather / gatherNode / gatherPos / go / goAt / goWhy / atGather / firstArrivedAt / tallied.
// server/bot/tf_bot.h: ZombieAi loses the stalk walk counters and the gather fields.
```

## Files to create / change (fork `game/primext/`)

`game_shared/bot/tf_bot_zombie.{h,cpp}`, `game_shared/bot/tf_bot_combat.{h,cpp}`, `server/bot/tf_bot_zombie_ai_run.cpp`, `server/bot/tf_bot_zombie_team.cpp`,
`server/bot/tf_bot_zombie_server.h`, `server/bot/tf_bot.h`, `server/bot/tf_bot_brain.cpp` (`MeleeFightStep`, the `health < 30` cover gate),
`server/bot/tf_bot_react_run.cpp` (gate widened), `server/bot/tf_bot_zombie_test.cpp`, `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`
("Zombie bots (P15ci.6)" rewritten as P15cp.2).

## Tests to define

Client `tf_bot_selftest` (new):
- `TestZombiePlanFor`: Swarm active + reachable target -> Rush / swarm; Swarm with no target yet -> Roam; Surprise far, unseen, path found ->
  Stalk; Surprise at 19.9 / 20.1 m -> Rush / Stalk; seen by target -> Rush; busy -> Rush; hurt 1.4 / 1.6 s ago; engage at 9.9 m -> Rush +
  retarget, 10.1 m -> not; a Rush on a non-swarm target stays Rush; no stalk path -> Rush `no-hidden-path`; NaN target distance -> far.
- `TestZombieMayFlee`: 29 % Surprise alone -> true; 29 % Surprise with a zombie within 15 m -> false; 29 % Swarm -> false; 31 % -> false;
  negative count = 0.
- `TestDecideMeleeApproachUnaimed`: !canAim + approachUnaimed + out of reach -> approach, no attack; in reach -> nothing; flag false ->
  today's result (nothing).

Server `tf_test_botzombie zombie` (test build, de_dust2_cz and cs_italy_cz):
- `force 1` with 4 zombie bots and 6 humans: within 1.0 s of the swarm pick every zombie bot is in `rush` (new stage `swarmrush`).
- `force 0`: a zombie 30 m from an isolated human: `stalk` at > 200 u/s, `rush` from 20 m (new stage `stalkrun <bot>`).
- `pausecheck <secs>` (new): the `TFBOTZ pause` lines in the window; ok when none lasted more than 1.0 s outside an attack in reach.
- A zombie shot in the back by an unseen human: no `hit-react` / `hit-cover`, it targets him (`why=hit`).

**Existing tests that change (approved by the human 2026-12-28):**
- `client/tf_bot_selftest.cpp` `TestSwarmGo`: **deleted** with `SwarmGo` (the gather is gone).
- `server/bot/tf_bot_zombie_test.cpp` stage `rushspread` (rush start spread after the gather): **replaced** by `swarmrush`.
- stage `stalk` (pins the stalk at the walk, 68.75 u/s within 20 m): **replaced** by `stalkrun`.
- stage `state <bot> <name>`: the name `gather` is no longer valid.
- `TestZombieFleeResume`: unchanged (`ZombieShouldFlee` stays as the base of `ZombieMayFlee`).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`)

1. Before / after, 6 natural rounds each on de_dust2_cz and cs_italy_cz, 10 bots + host spectating: per round the summed `TFBOTZ pause`
   seconds of zombie bots, the time from round live to the first and to the 50 % infection, the infections per round, the round winner.
   Target: pause seconds down by at least 80 %; time to 50 % infection shorter.
2. The stage runs above (logs); two screenshots of a swarm rush (several zombies arriving at one group).
3. Real-build smoke (as P15cp.1). Self-tests 0 failed (`TestNavSourcePriority` kept).

## Done when

New self-tests and stages pass; the evidence meets the targets; TACTICAL_FORCE.md updated;
fork PR merged and tagged; hl gitlink bumped.
