# P15cs.4: Bots in a Nemesis round: architecture design

- **Task:** `36. P15cs.4 Bots in a Nemesis round`, feature F19 (P15cs.4).
- **Depends on:** 33 (the Nemesis round, `tf_zombie_server::IsNemesis`, the class row with `heal.capPercent` 75). Uses 34 (gravity) and 35
  (minimap) once merged but does not wait for them: a bot's movement gets the sprint gravity from the shared movement code, and bots know human
  positions without the radar (bots are exempt from the anti-wallhack rule). Fork branch `tf/p15cs4-nemesis-bots` from the `tf-base-N` that
  contains 33; hl branch `features/p15cs4-nemesis-bots`. Own worktree and own dist. Runs in parallel with 34, 35, 37.
- **Status: ready after 33.** Approved under the human's standing authorisation of 2026-12-29 (goal Q17-Q19).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-440` (`9c6a8a25`). No production code.

## Goal

Nemesis bots hunt the nearest reachable human, sprint whenever they can and heal to 75 %; human bots fight a nemesis with the Zombie-match human
tactics; both sides win rounds in bot matches.

## What exists

- Every bot on the Zombie side runs `CTfBot`'s zombie think (`server/bot/tf_bot_zombie_ai_run.cpp`): the team phase (`ZombiePhaseFor`:
  Surprise below 40 % zombies of the living, else Swarm), the list `hs[]` of every living human with `reach` (a route exists), `los`, `sees`,
  distance; priority last stand > flee / heal > (P15cp.5 high-value lone human) > engage (seen within 10 m) > swarm / surprise rush or stalk >
  roam (`tf_bot::ZombiePlanFor`); the skill step (`SkillUseFor`); flee below 30 % (`ZombieMayFlee`: Surprise only and no other zombie within
  15 m), heal to `kHealResumePercent` (= `tf_zombie_rules::kHealCapPercent` 50).
- Human bots of a Zombie match (`tf_bot_zombie_run.cpp`): high ground, groups, back away, focus fire, the fire modes; their reserve is full
  (bots), no shield. Bot chat: zombie-side bots only taunt (P15co.5), under `tf_bot_chat`.
- A Nemesis round has 1-4 nemeses against many humans, so the phase is always Surprise: today's surprise row would make a nemesis pick the most
  isolated human and stalk on routes no human sees, against the approved "goes for the nearest reachable human".

## Decisions

| # | Decision |
|---|---|
| D4.1 | **Nemesis plan row:** when the bot `IsNemesis`, `ZombiePlanFor` is replaced by `tf_bot::NemesisPlanFor` (pure): the P15cp.5 high-value lone human it sees keeps the first priority; else the engage row (a seen reachable human within 10 m); else **Rush** the **nearest reachable** living human (`PickNearestReachable`: the shortest route, the nav route length when known, else 1.3 x the straight line as today; an unreachable human is skipped, ties by index); never Stalk on a hidden route. With no reachable human: Roam toward the nearest human (as today's roam). Logs `TFBOTZ nemesis-target bot=<b> human=<h> dist=<m> why=<nearest\|highvalue\|engage>` on a change. |
| D4.2 | **Sprint:** `tf_bot::NemesisSkillUse( ready, haveTarget, state )` = ready and a target and not Heal; used instead of `SkillUseFor` for a nemesis (the sprint is free, `SkillTry` still refuses when not ready). With task 34 merged the sprint's 0.8 gravity applies by itself. The skill log adds `nemesis=1`. |
| D4.3 | **Flee and heal:** the existing rules with the class cap: `ZombieMayFlee` unchanged (30 % = 3000 HP, Surprise, no other nemesis within 15 m), and `tf_bot::ZombieResume( health, startHealth, nearestHumanU, capPercent )` (new overload; the old one = `kHealResumePercent`) ends the heal at the class's `heal.capPercent` (75 % = 7500) or when a human comes within 10 m. Classic and Survivor zombie bots keep 50 %. |
| D4.4 | **Climb and high ground:** the P15cp.3 climb tries are used as they are (a higher jump during the sprint only helps); no change. |
| D4.5 | **Human bots:** no code change: a nemesis is a zombie for every human-bot rule (focus fire, back away, groups, grenade guard); their magazines are the bot rule (full reserve). Shown in the evidence. |
| D4.6 | **Chat:** no change: a nemesis bot is on the Zombie side, so it only taunts (existing lines); human bots chat as in a Zombie match. Shown in the evidence with `tf_bot_chat on`. |
| D4.7 | **Balance check:** the evidence plays a 6-player (1 nemesis : 5 humans) and a 12-player (2 : 10) bot match of at least 10 rounds each; both sides must win at least one round in each. If one side never wins, the developer tunes only these two values, in this order, and records it: the nemesis flee share (30 % -> 20 % or 40 %) and the engage distance of the nemesis row (10 m -> 15 m); anything beyond that is reported, not changed. |

## Database / API / Environment variables

None. No new cvar. `tf_version.h` untouched.

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (additions, "P15cs.4")
struct NemesisTargetIn { int id; bool reachable; float routeU; };	// routeU: the route length (NaN / negative = unknown -> last)
int PickNearestReachable( const NemesisTargetIn *h, int n );		// the reachable one with the shortest route, ties by the lower id; -1 none
struct NemesisPlanIn { bool haveNearest; float nearestU; float engageU; int highValueId; float currentTargetU; };
struct NemesisPlanOut { ZombieState state; const char *why; bool retargetToEngage; bool retargetToHighValue; };	// state Rush or Roam only
NemesisPlanOut NemesisPlanFor( const NemesisPlanIn &in );			// D4.1
bool NemesisSkillUse( bool ready, bool haveTarget, ZombieState s );		// D4.2
bool ZombieResume( int health, int startHealth, float nearestHumanU, int capPercent );	// D4.3 (the 3-argument one keeps kHealResumePercent)
```

## Files to create / change

Fork: `game_shared/bot/tf_bot_zombie.{h,cpp}`, `server/bot/tf_bot_zombie_ai_run.cpp` (the nemesis branch of step 4, step 5 and the heal
resume), `server/bot/tf_bot_zombie_test.cpp` (stages below), `client/tf_bot_selftest.cpp` (tests below), `TACTICAL_FORCE.md` ("Zombie bots"
gains "Nemesis bots (P15cs.4)"). hl: the gitlink only.

**Shared:** none with 34, 35, 37 except `TACTICAL_FORCE.md` (own subsection). If 34 or 35 merges first, rebase and re-run the evidence.

## Tests to define

Client `tf_bot_selftest` (new tests):
- `TestNemesisPickNearest`: the shortest reachable route wins; an unreachable nearer one skipped; unknown route last; ties by id; none -> -1.
- `TestNemesisPlan`: high-value first, then engage within 10 m, then Rush the nearest; no reachable -> Roam; never Stalk, Flee, Heal or
  LastStand from the plan.
- `TestNemesisSkillUse`: ready and a target -> true; not ready, no target or Heal -> false.
- `TestZombieResumeCap`: 7499 / 10000 with no human near -> keep healing; 7500 -> resume; a human at 9 m -> resume; the 3-argument overload
  still ends at 50 %.

Server `tf_test_botzombie` (new stages, test build):
- `nemesis-target`: a nemesis bot and three human bots at known distances, the nearest one behind a door with no route: the bot targets the
  nearest **reachable** one (`TFBOTZ nemesis-target`), switches when he dies.
- `nemesis-sprint`: the bot starts the sprint as soon as it is ready with a target, again after each cooldown (count of `skill ... result=started`
  over 70 s >= 3).
- `nemesis-heal`: a nemesis bot hurt to 2500 with no human near flees, heals and resumes at 7500 (`TFZOMBIE heal ... cap=7500`).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, `tf_zombie_type nemesis`, `tf_bot_chat on`)

1. Self-tests 0 failed; every new stage ok.
2. A 6-bot match (1 nemesis) and a 12-bot match (2 nemeses) on `de_dust2_cz` (and one more map with a waypoint file, the waypoints-win case of
   `tf_nav_source::Choose` in the log), at least 10 rounds each: the round-end table (winner, why, time), both sides winning at times; the
   nemesis bots' `nemesis-target`, sprint and heal lines; human bots' focus-fire lines; chat lines (zombie taunts only from nemeses).
3. With the host spectating: screenshots of a nemesis bot leaping during the sprint (with 34 merged) and of human bots grouped firing at it.
4. Single-player: no change. Real-build smoke (Zombie, `tf_zombie_type nemesis`, bots).

## Done when

The tests pass; the evidence shows every acceptance item (both sides win at times); fork PR merged and tagged; hl PR merged.
