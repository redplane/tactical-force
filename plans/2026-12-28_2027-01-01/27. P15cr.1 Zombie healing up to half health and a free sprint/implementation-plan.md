# P15cr.1: Zombie healing up to half health and a free sprint: implementation plan

Approved under the human's standing authorisation of 2026-12-29 ("Go ahead and I only care about the final result"): no stop for approval.
Design: `architecture-design.md` (decisions D1.1 to D1.8, followed as written).

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15cr1-zombie-heal-sprint` from `tf-base-433` (rebased onto the newest `tf-base-N` before the tag).
- new: `game_shared/tf_sprint_fx.{h,cpp}` (pure ramp and streak geometry), `client/tf_sprint_fx_client.{h,cpp}` (flag, FOV add, streak draw, reset)
- changed: `game_shared/tf_zombie_rules.{h,cpp}` (`kHealCapPercent`, `HealCap`, `HealStep` cap), `game_shared/tf_zombie_class.cpp` (Classic cost 0, `SkillTry`),
  `server/tf_zombie_server.cpp` (`TryUseSkill`, the two log lines), `server/client.cpp` + `server/tf_spectate.cpp` (`vuser2.y`),
  `client/entity.cpp` (read the flag), `client/hud_update.cpp` (FOV), `client/hud_redraw.cpp` (streaks), `client/hud.cpp` (Reset),
  `client/CMakeLists.txt`, `game_shared/bot/tf_bot_zombie.{h,cpp}` (`SkillUseFor`, `ZombieResume`, `kHealResumePercent`),
  `server/bot/tf_bot_zombie_ai_run.cpp` (resume log), `TACTICAL_FORCE.md`.
- tests: `client/tf_zombie_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_zombie_test.cpp`.
hl: branch `features/p15cr1-heal-sprint`, the `game/primext` gitlink only, PR into `main`.
No database, API, environment variable, cvar, FGD, weapon or `tf_version.h` change.

## Test cases
As listed in the design "Tests to define": `TestHealCap`, `TestHealStep`, `TestSkillClock`, `TestClassTable`, `TestSprintFx` (client self-test);
`TestSkillUseFor`, the zombie constants line, `ZombieResume` (bot self-test); `tf_test_zombie skill | heal | regen | sprintfx` (server).

## Existing tests touched (approved, design and goal Q7 / Q8)
`TestHealStep` and `TestHealInputs` (starting health 1000 / 1300 of 2500 would now meet the cap: the inputs become 900 / 600 so the unchanged cases still
assert +300; the "capped at his start health" case is replaced by the cap cases), `TestSkillClock` (NoHealth lines use a test row with a cost), `TestClassTable` (0 HP),
`TestSkillUseFor` constants, the `ZombieResume` line (80 % -> the cap), `tf_test_zombie skill` ("500 HP were paid", NoHealth at low health) and `heal` (arm at 1100).

## Evidence
Test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `tf_mode zombie`; screenshots and logs under `.tools\evidence\p15cr1`; real-build smoke run.
