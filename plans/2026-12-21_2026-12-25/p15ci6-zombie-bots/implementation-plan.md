# P15ci.6: Zombie bots: implementation plan

Developer, 2026-12-24. Follows `architecture-design.md` (D6.1 to D6.7, D6.6a) and the human's decisions Z31 (surprise below 40 % zombies, swarm from 40 %), Z32 (flee below 30 % to heal to 80 %, fight to the death with no way out), Z33 (sprint whenever ready if the health after the cost stays above the flee level), D6.6a (step out of a live frag's radius) and "reuse the Ghost Rebel bot rules as they are". The human approved the whole P15ci design ("I only care about the final result"), so the plan was written and then implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15ci6-zombie-bots` from `tf-base-354`; PR into `master`, merge, tag the next free `tf-base-N` (tags fetched again before tagging).
- `hl`: `features/p15ci6-zombie-bots` from `main`: the `game/primext` gitlink bump, this plan, the evidence.
- Worktree `D:\big-projects\hl-p15ci7` (own `dist`); the user's `dist\x64` is never used, no game was killed, runs use `TF_NO_MOUSE=1` and `TF_LOADOUT_DIR=<worktree>\.tools\loadout`.

## Changes (fork, `game/primext/`)

- `game_shared/bot/tf_bot_zombie.{h,cpp}` (pure, both DLLs): constants, `ZombiePhase`, `ZombieState`, `ZombiePhaseFor`, `PickIsolatedHuman`, `PickSwarmTarget`, `SwarmGo`, `ZombieShouldFlee`, `ZombieResume`, `LastStand` (+ `LastStandWhy`), `SkillUseFor`, the name functions. The health shares are compared in whole percent (`kFleePercent` 30, `kHealResumePercent` 80) so 30 % is exact.
- New `server/bot/tf_bot_zombie_team.cpp`: the team (counts and phase twice a second, the swarm's target group and gather point, `SwarmGo`, the cycle end), the per-node "a human sees it" cache (`SeenByHumans`, 1.5 s) and the part-of-the-graph reachability (`ComponentReaches`). `server/bot/tf_bot_zombie_server.h`: the `Swarm` struct and the accessors; `tf_bot_zombie_run.cpp` calls `TeamFrame` / `TeamLevelStart` from `Frame` / `LevelStart`.
- New `server/bot/tf_bot_zombie_ai_run.cpp`: `CTfBot::ZombieThink` (10 Hz, from `BrainDecide`: the state, the target, the skill, the frag), `ZombieMove` (every frame, from `RunAlive` before the P15ci.5 hold: the dodge, flee, heal, gather and stalk take the command; rush, last stand and roam use the normal `HuntEnemy` / `FightEnemy` tasks), `ZombieSetState`, `ZombieHunt`, `ZombieDodgeFrag`.
- `server/bot/tf_bot.{h,cpp}`: `ZombieAi` state, `m_planCost` (a plan may use a link cost: `PlanToResult` takes it instead of the break cost), the `ZombieMove` call. `server/bot/tf_bot_brain.cpp`: `ZombieThink` in `BrainDecide`, `m_za` reset in `ResetLife`.
- `server/bot/tf_bot_ghost_run.cpp`: `PickFleeSpot` (the Rebel bot's flee spot search, reused) rejects, for a zombie only, a spot whose way leads within 5 m of a human it approaches (`PathApproachU`; sets `m_za.pathRejected`). No other change to the Rebel bot.
- Tests (test build): `client/tf_bot_selftest.cpp` (new functions only), `server/bot/tf_bot_zombie_test.cpp` (`tf_test_botzombie zombie ...`).
- `TACTICAL_FORCE.md`: "Zombie bots (P15ci.6)".

No weapon is added (no FGD, catalogue, ballistics, back or ground row). No database, no environment variable, no new cvar in the real game, `tf_version.h` untouched, no engine change.

## Test cases

- `tf_bot_selftest` (client, pure): phase (1 / 10, 3 / 10, 4 / 10, 3 / 9, 4 / 9, the hysteresis 3 / 9 and 2 / 9 from swarm, 0 living, negative counts, 1 / 2, names, the design constants), isolated human (fewest mates, ties by path, NaN and negative paths, one, none, no list, a full tie), swarm target (fewest humans, ties by sum, an empty group, NaN, none), swarm go (2 / 3 at the point, 9.9 / 10 s, nobody, nobody arrived, NaN), flee and resume (29 / 30 / 31 %, exact 750 of 2500, dead, no start, 80 %, a human at 9.9 / 10.1 m, NaN), last stand (each why, none, the first reason wins, NaN, names), skill use (ready or not, 14 / 16 m, swarm rush, the 30 % line after the cost, flee needs 1 HP, no skill kind, NaN distance, the states that never sprint, no start health, a free skill).
- `tf_test_botzombie zombie` (test build, de_dust2_cz with a `.pwf`): `phase` (the team phase against the rule), `stalk` (fastest step within 20 m at the walk), `rushspread` (the bots that rush from the gather start within 0.5 s), `hurt` + `healed` + `state` (flee, heal, resume), `surround` + `state` (last stand), `frag` + `fragcheck` (the step out of a live frag), `skill`, `freezehumans`.
- Evidence runs (test build, 9 bots): the surprise stalk, the swarm gather and rush, flee / heal / resume, a flee that sprints, the last stand, the frag step-out, the stay-in-the-frag exemption, sprint uses; screenshots; then the real-build smoke run.

## Existing tests touched

None.

## Database / environment

No schema, no new environment variable, no new real-game cvar. The test-build cvar `tf_dev_bot_zombie_log` of the design was not added: the `TFBOTZ` lines carry what the evidence needs (as in P15ci.5).

## Design decisions beyond the architect's text (deviations)

- **`kRushM` is `kZombieRushM`:** `tf_bot::kRushM` already exists (the weapon tactics' 4 m); the zombie's 5 m is `kZombieRushM`.
- **Health shares in whole percent:** `ZombieShouldFlee` and friends compare `health * 100` with `30 * start` (an exact 30 % is not below the line).
- **Straight line for the path:** `PickIsolatedHuman` and `PickSwarmTarget` take the straight-line distance times 1.3 as the path (the world answers only a few path searches a frame); the walk itself is a real path.
- **View cost of the stalk:** the stalk plans with a link cost (`StalkCost`: +800 u into a node a living human sees, a cached 50-degree-cone-and-trace test) instead of the Ghost bot's flee-leg rule; the run / walk / crouch choice is `SafeToRun` and `GhostStepRuns` as they are. Every second bot (odd slot) crouches instead of walking within 20 m.
- **Reachability:** a human in a part of the waypoint graph the bot cannot walk to (`ComponentReaches`, one-way drops respected) is no target; with none reachable the bot waits crouched where it stands (`TFBOTZ blocked`).
- **Rush stays within its phase:** a rush begun in the Surprise phase ends when the phase turns Swarm and the reverse; a swarm rush ends with its cycle.
- **Skill in the last stand:** counts as a rush (a sprint at the nearest human).
- **Frag step-out:** the clearest of 12 directions away from the frag (a hull trace), not a nav-path step.
- **Cornered:** a human within 3 m and no progress for 1 s on the way out (speed below 30 u/s).

## Results

Test build (`TF_EXPECT_KIND=test`), own dist in `D:ig-projects\hl-p15ci7`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, `de_dust2_cz` (`.pwf` valid, `TFNAV source=waypoints`), `tf_mode zombie`. Rebased on `tf-base-355`. Scripts `run_ci6a.sh` to `run_ci6d.sh`, `run_ci6_real.sh`, `run_all.sh`, the engine logs (`raw/run-<x>-host.log`) and screenshots (`shots/`) are in `evidence/`.

- **Self-tests** (`raw/run-a-host.log`): `tf_bot_selftest` 1396 passed 0 failed (1346 + 50 new), `tf_zombie_selftest` 177, `tf_navmesh_selftest` 233 (keeps `TestNavSourcePriority`), 0 failed.
- **Surprise** (run a, 6 bots + the host a standing zombie, 1 first zombie): `TFBOTZ phase=surprise zombies=1 living=7`, `target ... mates=0`, `state roam->stalk why=isolated`, `stalk ... pace=safe` (running while unseen, more than 20 m) then `pace=walk speed=69` within 20 m, `stalk-end ... frames-within-20m=15 fastest-step=68.8 u/s (the walk is 68.75)`, then `stalk->rush why=seen|unaware|hit|within-5m`. Natural run d: fastest steps 57.6 to 77.1 u/s within 20 m (slopes add a little to the 68.75 cap).
- **Swarm** (run b, 4 of 10): `phase=swarm`, `swarm cycle=1 target-humans=2 gather-node=.. gather-dist=10.4 m`, gathering states, `swarm-go ... zombies-at-gather=3 why=count`, every gathering bot `gather->rush why=swarm-go`; `TFBOTZ swarm-rush rushers-from-the-gather=<n> start-spread=0.05s` (also `stage=rushspread ... 0.10s ok` in an earlier run); `swarm-end why=group-gone`. Screenshots `shots/swarm-*.jpg`, `shots/stalk-1.jpg`.
- **Flee and heal** (run c): a 1000 HP zombie hurt to 25 %: `flee ... spot=.. path=..`, `heal`, `+300` heal ticks, `resume ... why=healed` at 850/1000, then the plan goes on (`stage=healed ... ok`). A flee spot that does not get nearer on the path in 5 s is dropped and another picked.
- **Flee with a sprint:** 2500 HP hurt to 25 % (625 HP): `skill ... state=flee result=started` (the 500 HP cost leaves 125; `SkillUseFor` Flee needs 1 HP).
- **Last stand** (run c): every human boxed round a zombie at 2.5 m, hurt to 20 %: `laststand why=path` (also seen: `nospot`, `cornered`), `stage=state ... laststand ok`.
- **Frag** (run c): a live M61 4 m away: `grenade ... action=step-out`, the bot ends 9.6 m from it (`fragcheck ... ok`); a bot in the last stand or within 2 m of its target logs `action=stay`.
- **Sprint:** `TFBOTZ skill ... state=rush|flee|laststand result=started` lines in every run (rush within 15 m, swarm rush at any distance).
- **Natural match** (run d, 9 bots, 3 rounds, nothing forced): phases surprise to swarm, stalk-ends, swarm cycles with `swarm-go`, infections, round ends; no `FAIL`, no Host_Error.
- **Real build** (`BUILD_KIND game`): a Zombie match with 8 bots for about 100 s: `smoke-real-zombie-engine.log` holds no Host_Error / Sys_Error / crash; single-player `scripts\smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`); single-player never reaches this code (`MatchOn()` is false).
- `import-dev-assets.bat` did not hang here; it was not stubbed.

## Gaps

- The scene runs freeze the human bots and hide the scene zombies (`tf_test_botzombie zombie hide|freeze|freezehumans`) so a scene is not decided by chance; the natural run d shows the same states without any of that.
- A zombie that stands below a human on a ledge (the melee approach of the existing fight step does not reach him) can stand still under fire; this is the existing `MeleeFightStep`, not changed here.
- The stalk screenshot is from an earlier run of the same rules; the stalk-end lines and the run-a log are the evidence of the pace.

