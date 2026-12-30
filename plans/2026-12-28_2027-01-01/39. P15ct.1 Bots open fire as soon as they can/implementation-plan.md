# P15ct.1 Bots open fire as soon as they can - implementation plan

Task 39, feature F22. Design: `architecture-design.md` (approved 2026-12-29). Phase 1: plan only, no code written yet.

## Branches, worktree, dist

- `hl` worktree `D:\big-projects\hl-p15ct1`, branch `features/p15ct1-bot-fire` from `main`. The PrimeXT submodule is checked out inside that worktree; branch `tf/p15ct1-bot-fire` from the latest tag (`tf-base-445`; verified with `git tag` before starting). The main checkout's `game/primext` and its `core.worktree` are never touched; after `git worktree add` I re-check `core.worktree` of the main checkout and restore it if changed.
- Builds and runs: `scripts\build-game.bat x64 test` and `x64` (real) inside the worktree, so output goes to the worktree's own `dist`, never `D:\big-projects\hl\dist\x64`. Evidence runs set `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, no mouse capture, no focus steal.
- PR order: PrimeXT PR `tf/p15ct1-bot-fire` -> `master`, merge, tag `tf-base-N+1` (N+1 taken at merge time, since tasks 40 and 41 also tag); then `hl` PR bumps the `game/primext` gitlink with evidence notes and this plan.

## Changes (PrimeXT, `game/primext/`)

Create:
- `game_shared/bot/tf_bot_trace_budget.{h,cpp}`: `tf_bot::TraceBudget` (R3).
- `game_shared/bot/tf_bot_fire_hold.{h,cpp}`: `HoldWhy`, `HoldWhyName`, `ContactLog`.
- `server/bot/tf_bot_reaction_test.cpp`: `tf_test_botreact` (`#ifdef TF_DEV_TESTS`).
(CMake files glob these; confirm and add to the lists if a list is explicit.)

Change:
- `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}`: `kModeSwitchQuietS`, `ModeSwitchState/In/Out`, `ModeEvent`, `StepModeSwitch` (R1).
- `game_shared/bot/tf_bot_combat.{h,cpp}`: `BurstMaxPause`, `kBurstPauseMoving`, `FireInput::maxPause` (default `kBurstMaxPause`), `DecideFire` uses it (R2).
- `game_shared/bot/tf_bot_react.{h,cpp}`: `kFirstSightConeDeg`, `kFirstSightWindowS`, `FirstSightTurnScale` (R6).
- `game_shared/bot/tf_bot_knowledge.{h,cpp}`: `Entry::kept`, `Memory::KeepSeen`, `Note` resets `kept` (R3).
- `server/bot/tf_bot.h`: `WantTriggerMode(..., targetInSight)`, `ModeUpkeep`, `GuardLeashMove` (replaces `GuardLeashStep`), members `m_modeSw`, `m_contact`, `m_firstSightAng`, `m_firedFor`.
- `server/bot/tf_bot_tactics_run.cpp`: `WantTriggerMode` becomes an adapter over `StepModeSwitch` (keeps `TFBOT firemode` lines, `m_tac` counters, logs `abandoned`); `ModeUpkeep`.
- `server/bot/tf_bot_brain.cpp`: `FightStep` (R1 call, R2 `maxPause`, R6 `lookScale`, hold classification, `GuardLeashMove` after the fire decision), `ModeUpkeep` from the 10 Hz tick when no enemy is Seen.
- `server/bot/tf_bot_ghost_run.cpp`: the two `WantTriggerMode` calls get `targetInSight`.
- `server/bot/tf_bot_hostage_run.cpp`: `GuardLeashStep` -> `GuardLeashMove` (R4; `FireWhileClosing`: shotgun 15 m, SMG 30 m, others unlimited; log gains `fire=`).
- `server/bot/tf_bot_perception.{h,cpp}`: `SightResult`, `SeeCheck`, `Sees` wrapper, `TakeTrace(bot, priority)` over the shared `TraceBudget`, `StartFrame` with the `TFBOT trace-budget` line (both builds), target-first priority check in `Update`, `Unknown` -> `KeepSeen`, default `tf_bot_trace_budget` 2000, test-only `tf_dev_bot_perception_time` (`TFBOTPERF perception` line, `steady_clock`).
- `server/bot/tf_bot_manager.cpp`: call `StartFrame`, register `tf_dev_botfire_old` and `tf_dev_bot_perception_time` (test build only).
- `server/bot/tf_bot_tactics_test.cpp`: `check mode` rewritten, new `hide <s>` stage.
- `client/tf_bot_selftest.cpp`: new tests registered in the run list.
- `TACTICAL_FORCE.md`: short "P15ct.1" note (bot firing rules, budget, log lines). Full CLAUDE.md rule text is task 44's.

No change to the difficulty table, `WantedMode`, wire messages, `tf_version.h`, FGD, loadout, magazine or other weapon tables (no weapon is added). No DB, no new environment variables (new cvars listed in the design). No README change.

`hl` repo: `game/primext` gitlink, `plans/.../39. .../evidence/` text notes (no big screenshots), this plan with final status.

## Test cases

All in `client/tf_bot_selftest.cpp` unless noted; every branch of each new pure function.
- `TestModeSwitchNoHold`: target in sight, wanted != current: `holdFire` false, no press, repeated ticks; switch active + target appears -> `Abandoned`, state cleared, no press; no target 0.5 s -> no press; 1.0 s -> press, next only after 0.6 s; wanted == current with active switch -> `Ok`, without active switch -> `None`; 1.5 s without success -> `GaveUp`, no press for the 3 s cooldown, press allowed after; deploy block and reload block restart the give-up clock; unsupported wanted mode -> nothing; wanted 0 -> nothing and a switch in progress ends; weapon id change ends the switch.
- `TestBurstPauseMoving`: `BurstMaxPause` for the four difficulties moving (1.0 / 0.6 / 0.35 / 0.2) and still (1.0 each); invalid difficulty -> normal row; `DecideFire` with `maxPause` 0.2: waited 0.19 waits, 0.2 fires; default `maxPause` keeps the 1 s rule.
- `TestTraceBudgetShare`: share 2000/20 = 100, floor 3, 0 bots counts 1; over-share bot refused while another still gets traces; priority granted over the share (also beyond `kPriorityPerThink` accounting); denials counted; new window after 1 s; time going backwards resets; `WindowClosed` true once for a window with denials, false without; `SetBudget` change takes effect.
- `TestSeenKeep`: keep a fresh Seen entry once (time refreshed, pos and `firstSeen` unchanged); second keep refused; stale entry refused; non-Seen entry refused; `Note` resets `kept`; `CanAimAt` after a keep uses the original `firstSeen`.
- `TestFirstSightTurn`: hard 2.0, expert 1.67 inside 30 deg and 1 s; 30.1 deg -> 1.0; at 1 s -> 1.0; after the first shot -> 1.0; easy and normal always 1.0; invalid difficulty 1.0.
- `TestFireHoldLog`: `ContactLog` dominant reason (burst longest wins; reaction and turn never dominant; nothing held -> `None`), `Begin` resets, `Fire` returns true once; `HoldWhyName` for every value.
- Stage `tf_test_botreact all` (test build): 18 cases (rifle/smg/pistol x 8/15/30 m x standing/moving), prints `TFBOTREACTTEST ... ok|FAIL`.
- Stage `tf_test_bottactics ... check mode` (changed, human-approved with Q10): ok when the bot fired at once in the mode its weapon had and, after `hide <s>` (>= 1 s out of sight), the weapon is in the expected mode.
- Perception paths covered by stages/evidence (need a world): denied trace keeps the entry one think, target-first trace, guard shoots while walking back (`TFBOTH leash ... fire=1`).

## Existing tests touched

Only `tf_test_bottactics ... check mode` (`server/bot/tf_bot_tactics_test.cpp`), already approved by the human with Q10. `TestWantedMode`, `TestBotCombat` and the difficulty row tests stay unchanged (new field defaults to today's value). `TestNavSourcePriority` untouched. All other bot self-tests must still pass.

## Files shared with tasks 40 and 41 (parallel developers)

- Task 40 (armour) touches `game_shared/tf_armour*`, `client/tf_armour_selftest.cpp`, `server/tf_armour_test.cpp`, `server/CMakeLists.txt`, `server/tf_shield_server.h`, `TACTICAL_FORCE.md` (armour section). Overlap with mine: `server/CMakeLists.txt` only if source lists are explicit (my new .cpp files; adjacent-line edit, trivial merge) and `TACTICAL_FORCE.md` (I add a separate bot section).
- Task 41 (reversed spawns) is likely to touch hostage/round code and `client/tf_bot_selftest.cpp` if it adds a test; overlap with mine: `client/tf_bot_selftest.cpp` (run-list registration, append-only) and `TACTICAL_FORCE.md`. I append at the end of the run list and in a separate doc section; whoever merges second rebases.
- Also shared: the PrimeXT `tf-base-N` tag number and the `hl` `game/primext` gitlink (each PR bumps it; the later PR rebases onto master and re-tags). `features.md` is updated by the owner, not by me.
- I do not touch `tf_bot_hostage_run.cpp` beyond `GuardLeashMove`; task 42 builds on it later.

## Evidence plan (test build, notes under `evidence/`)

1. `tf_bot_selftest` all pass. 2. `tf_test_botreact all` for expert, and one easy bot for contrast. 3. Natural 5 v 5 rounds before (`tf_dev_botfire_old 1`) and after: hostage rounds on cs_office and cs_italy, Team Deathmatch on de_dust2_cz; per-difficulty median / p90 `delay` and `why-held` counts; after: no mode, burst, budget. 4. CPU with 20 bots (`maxplayers 21`) via `tf_dev_bot_perception_time 1`, after at most +0.2 ms per frame; count of `TFBOT trace-budget` lines. 5. Real-build `scripts\smoke-map.bat`, quiet `engine.log`, no `Host_Error`.

## Open points for the approver

- Before-measurement of the 0.2 ms CPU limit uses `tf_dev_botfire_old 1` (old 600 budget); the budget default change (600 -> 2000) means the "after" does more traces by design; the limit is judged on the measured difference as the acceptance states.
- Everything else follows the approved design; no contract problems found.

## Delivered (differences from the plan above)

Delivered as planned (files, names and signatures as in the design) with these additions found while measuring (see `evidence/evidence.md`):
- **Burst pause carried over**: a new target or a new sighting no longer starts with the burst pause (`m_fbWait`) of the last fight, and a switch to a weapon with another magazine no longer counts the magazine difference as rounds fired (`m_fbWid`): both put a `burst` hold on the first shot of a contact. Not in `tf_dev_botfire_old` (the "before" keeps them).
- **Hold reasons**: `HoldWhy` also has `zoom`, `tap`, `release`, `frozen`, `nogun` (weapon mechanics that are not holds the task removes), so `other` is rare.
- **Contacts**: a contact is one sighting (`ContactLog` per target and `firstSeen`, a short history for a bot that flips between two enemies); `TFBOTREACT` also logs `angle` and `turn-held`.
- **Perception timing**: `tf_bot_perception::UpdateTimed` (test build) feeds `TFBOTPERF`.
- **Stage helpers**: `TF_Bot_TacticsSetup` (the reaction stage reuses the setup of `tf_test_bottactics`), `hide` puts the target and the bot back where the setup put them, `check nohold`.
- **Existing live stage touched**: `tf_test_bot_hostage leash-far / leash-near` (`server/bot/tf_bot_hostage_test.cpp`) refills the guard's magazine every frame: the guard now shoots while it walks back, and with a dry magazine the ammo rules (cover, reload) took it away from the walk the stage measures. No assertion changed. (`tf_test_bottactics ... check mode` is unchanged; `check nohold` and `hide` are new.)
- **Files shared with tasks 40 and 41**: only `TACTICAL_FORCE.md` (own section appended at the end) and `client/tf_bot_selftest.cpp` (own tests and run-list lines).
