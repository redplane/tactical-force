# P15cs.4: Bots in a Nemesis round: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Do it, I only care about the final result"): no stop for approval. Design: `architecture-design.md` (D4.1 - D4.7).

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15cs4-nemesis-bots` from `tf-base-443`, PR into `master`, merge commit, next tag (checked on the remote).
- `hl`: `features/p15cs4-nemesis-bots` from `main` (worktree `D:\big-projects\hl-p15cs4`): this plan, evidence, gitlink bump.

## Changes (fork, `game/primext/`)
- `game_shared/bot/tf_bot_zombie.{h,cpp}`: `NemesisTargetIn`, `PickNearestReachable`, `NemesisPlanIn/Out`, `NemesisPlanFor`, `NemesisSkillUse`, `ZombieResume( health, start, nearestU, capPercent )` (the 3-argument one is unchanged).
- `server/bot/tf_bot_zombie_ai_run.cpp`, `server/bot/tf_bot.h` (`ZombieAi::nemLogged`): for a bot that `IsNemesis`, step 4 picks the nearest reachable human and uses `NemesisPlanFor`; step 2 resumes at the class heal cap; step 5 uses `NemesisSkillUse`; logs `TFBOTZ nemesis-target`, `skill ... nemesis=1`.
- `server/bot/tf_bot_zombie_test.cpp`: stages `tf_test_botzombie zombie nemesis-target | nemesis-sprint | nemesis-heal <bot>` (test build).
- `client/tf_bot_selftest.cpp`: `TestNemesisPickNearest`, `TestNemesisPlan`, `TestNemesisSkillUse`, `TestZombieResumeCap` (new tests, no existing test touched).
- **Flake fix (P15cs.1 `pick` stage):** `server/tf_zombie_server.{h,cpp}` records (test build) the living count the last nemesis pick saw and how many nemeses it made (`DevLastNemesisPick`); `server/tf_nemesis_test.cpp` `TestPick` checks the rule's count against the pick-time count (`made == NemesisCount( pickLiving )`, `nemeses <= want`) instead of the living count 0.2 s later. The flake: on a 30-player bot run a bot died or left in those 0.2 s (living=29) and `FAIL pick:` printed although the pick was right (count 4).
- `TACTICAL_FORCE.md`: "Nemesis bots (P15cs.4)".
No weapon, FGD, loadout, ballistics, back-weapon, ground change. Database: none. Env variables: none. No new cvar. `tf_version.h` untouched.

- **Test-build helper (evidence):** `tf_dev_nemesis_hostout` (cvar, `server/tf_nemesis_test.cpp`, read in `server/gamerules/tf_zombie_mode.cpp` under `TF_DEV_TESTS`): the host is killed at the end of a Nemesis countdown and spectates, so a bot-only match is played (the host is not a candidate).
- **Second flake in the `pick` stage, found while fixing the first:** a nemesis bot starts its sprint at once, so 0.2 s after the pick his physics key is `2s`, not `2` (`FAIL pick: a nemesis has the physics key tfzm 2`); the stage accepts `2` or `2s`.

## Deviations from the design (decided while building)
- The route length of `PickNearestReachable` is the straight line x 1.3, as today's isolated pick does (the nav route length is not exposed per human to the bot; `NemesisTargetIn::routeU` accepts either).
- `NemesisSkillUse` is true also while fleeing (design: "not Heal"), so a fleeing nemesis sprints away.

## Evidence
See `evidence/results.md`.
