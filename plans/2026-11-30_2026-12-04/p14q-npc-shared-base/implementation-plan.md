# P14q implementation plan: shared NPC base (non-gun behaviour moves to CNpcBase) and the Idle mission

STATUS: IMPLEMENTED (fork PR redplane/PrimeXT#92 merged, tag `tf-base-91`; hl PR below). The human waived the intermediate approval gates for this feature on 2026-12-02: "focus on coding, when everything finalize, I will verify"; the plan was written and the work followed at once.
Task: `plans/2026-11-30_2026-12-04/p14q-npc-shared-base/` (`description.txt`, `architecture-design.md`, design READY). Feature F14.17.

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p14q-npc-shared-base` from `tf-base-90`; two commits (the design's bisect rule): **(1/2) pure moves** (no behaviour change, hooks hold today's gun code verbatim),
  **(2/2) the Idle mission**. PR into the fork's `master`, merge (merge commit), tag **`tf-base-91`**.
- `hl` repo: branch `features/p14q-npc-shared-base` from `main`; bumps the `game/primext` gitlink to `tf-base-91`, adds this plan folder and its evidence. PR into `main`, merge after the tests pass (standing authorization).
- Builds and runs in the separate worktree `D:\big-projects\hl-p14q` with its own `dist`; never `D:\big-projects\hl\dist\x64`; no `xash3d.exe` of anyone else is touched.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `server/npc/npc_base.h` | `SCHED_TF_*` / `TASK_TF_*` enums moved in (same numbers) plus `SCHED_TF_IDLE`, `SCHED_TF_IDLE_RETURN`, `TASK_TF_IDLE_LOOK` appended; the shared members, fields and hooks (`DefaultAbilities`, `CanFight`, `CanHitFromHere`, `CombatSchedule`, `FlinchSchedule`, `IdleTopUpSchedule`, `WantedSpeed`, `BreakDps`, `BreakFacePose`, `BreakAttackStart`, `BreakAttackStep`, `TypeThinkEarly`, `TypeThink`, `InfoGun`, `FacesUnreachable`) |
| `server/npc/npc_base.cpp` | datadesc gains the moved saved fields (same names), `KeyValue` "ability", `Restore` (ability fix-up for an old save), `TraceAttack`, `TakeDamage` (contact + hurt-by-unseen), `Killed` clears the path follower |
| `server/npc/npc_base_nav.cpp` (new) | `FillRouteFromFollower`, `BuildRoute`, `FRefreshRoute`, `HandleStuck`, `Replan`, `Move`, `MakeBreakContext`, `PlanPath`, `HandleObstacle`, `CheckBreakAhead`, `StartBreak`, `EndBreak`, `BreakWanted`, `PickAimPoint` (moved; every query takes `FeetPos()`) |
| `server/npc/npc_base_ai.cpp` (new) | shared schedules and the custom schedule list, `GetSchedule`, `GetScheduleOfType`, `StartTask` / `RunTask` (the shared tasks and the TASK_DIE corpse part), `IgnoreConditions`, `PrescheduleThink`, `LogInfo`, the mission functions, `GoalKindNow`, the hook defaults |
| `server/npc/npc_human.h` / `.cpp` | the gun remainder: weapon, accuracy, magazine, reload, `TF_FireAt`, engage and reload schedules, `CombatSchedule`, hook overrides, `BreakAttackStep` |
| `game_shared/npc/tf_npc_mission.h` / `.cpp` | `kIdle` (32), `kAllKnown`, `IdleGoal::Idle`, `IdleLookDelay`, `IdleLookYaw`, `IdleWantsReturn`, `SettingMask`, `kIdleGoalReturn`; `Parse` / `Format` know `idle`; `ChooseIdleGoal` rule |
| `server/npc/tf_npc_spawner.h` / `.cpp` | `TestMission()` through `SettingMask`; the test commands iterate every `CNpcBase`; usage texts |
| `client/tf_npc_selftest.cpp` | new group `TestIdleMission` (registered after `TestMissionTypeRow`) |
| `TACTICAL_FORCE.md` | the Idle rows of the mission table, the precedence rule, new section "Shared NPC base and the Idle mission (P14q)" |

No new weapon (no FGD change), no data file, no new cvar (the existing `tf_npc_test_mission` also takes names), no database, no environment variable.

## Deviations from the design (small, flagged)

1. **`SCHED_TF_IDLE_RETURN`** (a second return schedule with the same tasks): the design walks back with `SCHED_TF_RETURN`, whose interrupt mask has no `NEW_ENEMY`, so an Idle NPC returning from a search would ignore a player it sees until it could fire. The Idle return interrupts on a new enemy or a heard shot; `SCHED_TF_RETURN` (Defend leash, Guard) is untouched, so the Black Ops behaves as before.
2. **"Return failed: idling here"** is set after **two** failed returns in a row (not one), so one busy frame of the shared 8-per-frame path budget does not park the NPC for the rest of the fight-free time.
3. `BreakFacePose` hook (the design's list had `BreakAttackStart` only): `TASK_TF_FACE_OBSTACLE` plays the gun's aim pose.

## Tests

- `tf_npc_selftest` group `TestIdleMission` (test build): bits and `kKnown == 7` unchanged; `Parse` (`idle`, `IDLE`, `32`, `hunt|idle`, `idle,defend`); `Format` (`idle`, `defend|idle`, all four, `7` unchanged); `ChooseIdleGoal` for every Idle combination (alone, with Defend, Patrol, Hunt with and without target, Hunt|Patrol below and at `hunt_after`, Defend|Hunt in and out of the area, Defend|Patrol, an unknown bit, mission 0); `IdleGoalName`; `IdleLookDelay` (0, 1, 0.5, -1, 2, NaN); `IdleLookYaw` (a grid of rolls and headings: always in [0, 360), turn 45 to 180 degrees by the shortest arc, side by roll, wrap from 350, NaN); `IdleWantsReturn` (97, 96, idle-here, NaN); `SettingMask` (number, fraction, names, unknown bit dropped, negative, NaN, huge).
- **Existing tests touched: none** (the Idle bit is 32, so `TestMissionParse` "3|8" and "7 is all three" and `TestIdleGoal` stay true). All 12 self-test groups must pass with the old counts plus the new group.
- In-game evidence (test build, own worktree and dist, logs and screenshots in `evidence/`):
  1. Black Ops regression, before (`tf-base-90`) and after commit 1, same scenario scripts on `de_dust2_cz` (`evidence/cfg/p14q_reg.cfg`: default mission, hunt, patrol, defend, all three, guard, kill, trial) plus the breakable map `tf_breaktest` (`p14q_brk_trial.cfg`, `p14q_brk_whole.cfg`); the side-by-side table is `evidence/README.md`.
  2. `tf_npc_selftest` and the other self-test groups.
  3. Death on the floor (project rule), `p14q_death.cfg`: flat, stairs, ledge edge, ramp, standing (MP7, `tf_npc_attack 0`) and crouched (AWP killed while kneeling), before and after.
  4. Idle: `p14q_idle.cfg` and friends: looks (`TFNPC idlelook`), charge, search, return, idle + defend, off the waypoints, cannot path back, unreachable ledge.
  5. Single-player save with an Idle NPC and load; a save made with the `tf-base-90` build loads.
  6. Listen server with a second client, Black Ops and an Idle NPC; no `Host_Error`.
  7. Real build: clean x64 build, smoke run, `tf_npc_test_mission idle` makes the spawner NPCs idle, `tf_npc_info` is an unknown command.

## Database / environment

No schema change, no DB diagram. No new environment variable.

## Result (2026-12-02)

- Fork: commit 797b18b2 (pure moves) and 2a8ac89d (Idle), merged as f7fd3fb0 (`redplane/PrimeXT#92`), tag `tf-base-91`. Both x64 builds clean (`scriptsuild-game.bat x64 test` and `x64`).
- Existing tests touched: none. `tf_npc_selftest` 284 -> 310 (new group `TestIdleMission`), the other 11 groups unchanged and passing.
- Evidence and the before / after tables: `evidence/README.md` (index), `evidence/regression-table.txt`, `evidence/death-on-floor-table.txt`, `evidence/obstacle-breaking-before-after.txt`, `evidence/selftests-before-after.txt`, `evidence/idle-log-excerpts.txt`, `evidence/old-save-load.txt`, `evidence/shots/`, run configs in `evidence/cfg/`.
- Deviations: the three listed above. Open: the stairs / crouched body could not be photographed (numbers only, see the evidence README).
- No FGD change (no weapon), no database, no environment variable.
