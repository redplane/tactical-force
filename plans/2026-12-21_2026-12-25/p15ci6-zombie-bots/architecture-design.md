# P15ci.6: Zombie bots (surprise, swarm, flee, last stand, skill): architecture design

- **Task:** P15ci.6 (`plans/2026-12-21_2026-12-25/p15ci6-zombie-bots/`).
- **Depends on:** P15ci.3, P15ci.4, P15ci.5 (shared bot files).
- **Branches:** fork `tf/p15ci6-zombie-bots` from P15ci.5's tag; hl `features/p15ci6-zombie-bots`.
- **Status: ready.** Z31-Z33 (and Z23, Z24 they rely on) approved as recommended by the human, 2026-12-24.
- **Author:** architect agent, 2026-12-24. Code read at fork `2e89c58b` (`tf-base-347`). No production code.

## Goal

A Zombie-side bot layer: a team phase from the counts (surprise / swarm), per-bot states (stalk, gather, rush, flee, heal, last stand) built on the
Ghost Rebel bot rules, and a class-driven skill use rule.

## Findings

- The Ghost Rebel bots (P15cf.10 / .11, `game_shared/bot/tf_bot_ghost.h`) already have `InSfView`, `SafeToRun`, `GhostAttackSafe`, `ShouldFlee`,
  `FleeSpotOk` (path > 15 m, unseen), `ShouldResume`, `GhostStepRuns` (a flee runs). They are written for "Rebel vs Special Force"; the zombie layer
  calls the same pure functions with "zombie vs human" inputs (no copy).
- Zombie bots hold only the knife; the melee approach of the P15cf.10 Rebel bot is the attack.
- Healing (P15ci.2) needs "still": a healing bot stands still at its spot.
- `kNodeZmHmCamp` spots (P15ci.5) are where human groups stand: the swarm target is a group, not a single human.

## Decisions

| # | Decision |
|---|---|
| D6.1 | **Team phase (Z31).** `ZombiePhaseFor( zombiesAlive, livingPlayers )` -> Surprise when zombiesAlive < `kSwarmShare` 0.40 x livingPlayers (humans + zombies alive), else Swarm; recomputed each second with a 1-player hysteresis (no flip-flop). Log `TFBOTZ phase=<surprise|swarm> zombies=<z> living=<n>`. |
| D6.2 | **Surprise.** Target = `PickIsolatedHuman`: the human with the fewest humans within 6 m, ties by the shortest path. State Stalk: path chosen to avoid the target's and his mates' view (`InSfView` with the humans as viewers; the P15cf.10 detour cost); within `kStalkWalkM` 20 m and unseen: walk or crouch (silent); Rush when within `kRushM` 5 m, or seen by the target, or `GhostAttackSafe`-style "busy" (reloading, facing away). |
| D6.3 | **Swarm.** One shared target group per zombie team (`PickSwarmTarget`: the group with the fewest humans, ties by the summed path); a gather point = the nearest node out of that group's sight, 10-25 m from it; zombie bots go Gather; the rush starts for all at once when `kSwarmMinAtGather` 3 are within 6 m of the point or `kGatherMaxSeconds` 10 pass since the first arrived (`SwarmGo`). A human player zombie is counted when he stands at the point. |
| D6.4 | **Flee and heal (Z32).** `ZombieShouldFlee( health, startHealth )` below `kFleeShare` 0.30; the spot by `FleeSpotOk` (path > 15 m, seen by no known human); state Flee (always runs, P15cf.11 D30) then Heal (stands still, so P15ci.2 heals it) until `kHealResumeShare` 0.80 of start health or a human comes within 10 m (then flee again or last stand). |
| D6.5 | **Last stand (Z32).** `LastStand( fleeSpotFound, pathPassesNearHumanU, nearestHumanU, wayOutBlocked )`: no spot, or every path passes within `kNoFleePassM` 5 m of a human, or a human within `kCorneredM` 3 m with the way out blocked -> fight to the death (Rush the nearest human, no flee until it dies). Log `TFBOTZ laststand bot=<n> why=<nospot|path|cornered>`. |
| D6.6 | **Skill (Z33).** `SkillUseFor( kind, state, distToTargetU, health, startHealth, cost, ready )`: Sprint: ready, and health - cost >= `kFleeShare` x start health (Flee: health - cost >= 1), and (Rush within `kSprintRushM` 15 m, a swarm Rush, or Flee); calls `tf_zombie_server::TryUseSkill`. `SkillKind::None` -> never. A future class adds its row here. |
| D6.6a | **Grenades (Z17, 2026-12-24).** Every human grenade now hurts zombies. A zombie bot treats a live frag within its blast radius (8 m) as danger: it leaves the radius when it can (the existing grenade-danger avoidance, if a bot has none it steps away along the nav path), unless in LastStand or within 2 m of its rush target. A flashbang (15 HP at most) is not avoided for its damage; its blind is handled by the existing blind rules (`tf_bot_blind`). Grenade damage counts as "hurt" for the flee rule (D6.4) like any damage. |
| D6.7 | **Priority per tick:** LastStand > Flee / Heal > Rush > Gather (swarm) / Stalk (surprise) > roam toward the nearest known human. Knowledge: `KnowSource::Server` as today (bots exemption, P13q). |

## Database changes / API changes / Environment variables

None. Test-build cvar `tf_dev_bot_zombie_log` (P15ci.5) covers these lines too.

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (adds)
namespace tf_bot
{
constexpr float kSwarmShare = 0.40f, kStalkWalkM = 20.0f, kRushM = 5.0f, kSprintRushM = 15.0f;
constexpr float kFleeShare = 0.30f, kHealResumeShare = 0.80f, kNoFleePassM = 5.0f, kCorneredM = 3.0f, kGatherMaxSeconds = 10.0f;
constexpr int kSwarmMinAtGather = 3;
enum class ZombiePhase : unsigned char { Surprise = 0, Swarm };
enum class ZombieState : unsigned char { Roam = 0, Stalk, Gather, Rush, Flee, Heal, LastStand };
ZombiePhase ZombiePhaseFor( int zombiesAlive, int livingPlayers, ZombiePhase previous );
struct HumanSeen { int id; int matesWithin6m; float pathU; };
int PickIsolatedHuman( const HumanSeen *h, int n );			// -1 none
struct GroupSeen { int id; int humans; float summedPathU; };
int PickSwarmTarget( const GroupSeen *g, int n );			// -1 none
bool SwarmGo( int zombiesAtGather, float sinceFirstArrived );
bool ZombieShouldFlee( int health, int startHealth );
bool ZombieResume( int health, int startHealth, float nearestHumanU );
enum class LastStandWhy : unsigned char { None = 0, NoSpot, Path, Cornered };
LastStandWhy LastStand( bool fleeSpotFound, float pathPassesNearHumanU, float nearestHumanU, bool wayOutBlocked );
bool SkillUseFor( int skillKind, ZombieState s, bool swarmRush, float distToTargetU, int health, int startHealth, int cost, bool ready );
const char *ZombieStateName( ZombieState s );
}

// server/bot/tf_bot.h (CTfBot adds)
tf_bot::ZombieState m_zState; int m_zTarget; float m_zSince;
void ZombieThink( void );	// tf_bot_zombie_run.cpp
```

## Files to create / change (fork)

- `game_shared/bot/tf_bot_zombie.{h,cpp}`, `server/bot/tf_bot_zombie_run.cpp`, `server/bot/tf_bot_zombie_server.h` (the team phase, the swarm
  target and gather point, shared per round), `server/bot/tf_bot_brain.cpp` (call `ZombieThink` when `IsZombie`), `server/bot/tf_bot.{h,cpp}`,
  `server/bot/tf_bot_zombie_test.cpp` (stage `zombie`). Reuses `tf_bot_ghost` pure functions unchanged.
- Tests: `client/tf_bot_selftest.cpp` (new functions only). `TACTICAL_FORCE.md`.

## Tests to define

Client `tf_bot_selftest`: `TestZombiePhase` (1 of 10 -> surprise, 4 of 10 -> swarm, the hysteresis at 3 / 4 of 9, 0 living); `TestPickIsolatedHuman`
(fewest mates, ties by path, empty); `TestPickSwarmTarget`; `TestSwarmGo` (2 / 3 at gather, 9.9 / 10 s); `TestZombieFleeResume` (29 / 30 / 31 %,
resume at 80 % or a human within 10 m); `TestLastStand` (each why, none); `TestSkillUseFor` (ready / not, cost keeps above 30 %, flee only needs
1 HP after, Rush at 14 / 16 m, swarm rush, Kind None never, NaN distance false).

Server `tf_test_botzombie zombie` (test build, de_dust2_cz with `.pwf`): with dev-forced zombies (`tf_dev_zombie_pick`): one zombie bot vs 7 humans
-> `phase=surprise`, it stalks the isolated human; 4 zombies of 10 -> `phase=swarm`, gather then a common rush (rush start times within 0.5 s);
a zombie dropped to 25 % -> flee, heal lines, resume; a zombie boxed in by humans -> `laststand`; `skill` lines on a rush and a flee.
`TestNavSourcePriority` still passes.

Existing tests that must change: none.

## Evidence (test build)

1. A full Zombie match with 8+ bots on de_dust2_cz: the `TFBOTZ phase / state / laststand / skill` lines; at least one surprise infection, one swarm
   rush, one flee-heal-resume, one last stand.
2. Screenshots of a swarm gathering and rushing.
3. Real-build smoke; single-player unchanged.

## Done when

Self-tests and `tf_test_botzombie zombie` pass; the evidence shows each state; builds and smoke runs clean.
