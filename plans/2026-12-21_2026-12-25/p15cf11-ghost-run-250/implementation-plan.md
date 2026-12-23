# P15cf.11: implementation plan

Task: `plans/2026-12-21_2026-12-25/p15cf11-ghost-run-250/` (description.txt, architecture-design.md D11.1 - D11.9). Approval: the human delegated the gates to the main
session, which approved in advance a plan that follows description.txt and architecture-design.md, including the self-test changes of decision 31.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15cf11-ghost-run-250` from `tf-base-337`, PR into `master`, tag `tf-base-338` after the merge.
- hl: `features/p15cf11-ghost-run-250` from `main`, bumps the `game/primext` gitlink to `tf-base-338`, carries CLAUDE.md, the three agent wiring blocks, the plan files and the evidence.

## Changes (fork, `game/primext/`)
- `game_shared/weapons/tf_speed.{h,cpp}`: `kGhostRunSpeed` 250, `kGhostSpeedFactor` = 250 / 147.5, `kGhostCrouchFactor` 1.1, `kGhostCrouchSpeed`, `SpeedFactors`, `kPlainFactors`, `kGhostFactors`, `FactorsFromKey`,
  `GhostFactorFromKey` (= `.run`), `CrouchMoveScale` / `CrouchCommandScale` take `SpeedFactors` (no float overload), asserts.
- `game_shared/playermove.cpp`: `PM_Duck` reads `FactorsFromKey` once. `server/player.cpp`, `client/weapon_predicting_context.cpp`: comments only (calls unchanged).
- `game_shared/tf_ghost_rules.{h,cpp}`: `MaxSpeedCvarRaise`; opacity comment. `server/tf_ghost_server.cpp`: the once-a-second `sv_maxspeed` guard in `Frame` (log `TFGHOST maxspeed raised ...`).
- `game_shared/bot/tf_bot_ghost.{h,cpp}`: `GhostRunWhy`, `GhostStepIn`, `GhostStepRuns`, `GhostRunWhyName`, `Runs`.
- `server/bot/tf_bot_ghost_run.cpp`: `GhostRebelStep` uses `GhostStepRuns` (a fleeing bot is never walk-capped); `ghost-flee-walk` gets `cap=`. `server/bot/tf_bot.cpp`: `ghost-flee ... died state=` line (in `RunDead`).
- `TACTICAL_FORCE.md`: "Ghost speed", "Ghost visibility" (opacity) and "Rebel bots play as ghosts" bullets.
- No new weapon: no FGD, loadout, back-weapon, ground, ballistics rows. No new cvar or environment variable; no database.

## Changes (hl)
- `game/primext` gitlink -> `tf-base-338`.
- `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md`: the speed bullet gets the ghost exception (identical text in the four files).
- Plan files copied from the main working tree (uncommitted there): `plans/2026-12-21_2026-12-25/goal.md`, `features.md`, `architecture.md`, `p15cf11-ghost-run-250/description.txt` and `architecture-design.md` (not edited), this plan, `evidence/`.

## Test cases
Existing tests changed (decision 31; updated, not deleted): `tf_ghost_selftest` `TestEnemyOpacity`, `TestRenderAmt`, `TestGhostSpeed`; `server/tf_ghost_test.cpp` `tf_test_ghost view` (250 / 159.375 / 199.15) and `speed`
(comments; expected values follow the constant). `tf_weapons_selftest` crouch rows unchanged and still pass (plain factors are bit-identical).
New: `client/tf_ghost_selftest.cpp` `TestGhostSpeed` (250, shield 199.15, factors from the key, ghost crouch 54.03 under every load and below 75, plain crouch exactly as before, guard values, walk / footsteps, Special Force unchanged),
`TestMaxSpeedCvarRaise`; `client/tf_bot_selftest.cpp` `TestGhostStepRuns` (flee always runs, 16 non-flee combinations equal decision 26, reason words); `server/bot/tf_bot_ghost_rebel_test.cpp` stage `check fleerun`
(top speed while fleeing >= 200, no capped frame); `tf_test_ghost speed` also checks `sv_maxspeed` >= 250. `TestNavSourcePriority` (`tf_navmesh_selftest`) keeps passing.

## Existing tests touched
The ones listed above only, approved by decision 31.

## Results (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, de_dust2_cz with its `.pwf`, listen server, `+tf_mode ghost`, `scripts\run.bat` 1600x900, `TF_NO_MOUSE=1`)
Evidence in `evidence/` (cfgs `cf11_*.cfg`, filtered logs `run-*.log`, `flee-counts.txt` and the counting script `flee_count.py`, `shots/cf11-a-contact-sheet.jpg`).
- Self-tests (`run-a`): `tf_ghost_selftest` 67 passed / 0 failed (`TestGhostSpeed` rewritten, `TestMaxSpeedCvarRaise` new), `tf_bot_selftest` 1273 / 0 (`TestGhostStepRuns` new), `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority` passes),
  `tf_weapons_selftest` 1304 passed / 4 failed: the same four `P13l` / `P13p` "missing data file warning" checks that failed before this task (1254 / 4 in earlier runs; they depend on the engine's warning capture, unrelated to speed).
  `tf_test_ghost speed` 11 / 0, `tf_test_ghost view` 18 / 0 (250 -> 26, 199.15 -> 22, 159.375 -> 19-20, teammate 102).
- Measured speeds (`TFSPEEDLOG`, human host as ghost): knife run 250.0, shield run 199.0 (max 199.21), crouch 54.0 (knife and shield), walk 68.0 and diagonal walk 67.9; `TFSTEP played=0` for every walk and steady crouch sample
  (only the braking sample at 134 u/s while a run turned into a crouch was heard, accepted in D11.5); Special Force players 134 to 147. Turning / strafing while running overshoots maxspeed transiently (up to about 290, stock Half-Life acceleration, as at 162).
  Bots (`run-b`): Rebel bots run at 250 to about 275.
- Opacity (`run-b`, a Special Force host following a running Rebel bot, `tf_ghost_clientdump`): renderamt 26 at full run (520 samples), 13 walking (709), intermediate values on the ramp.
- `sv_maxspeed 200` before the match (`run-c`): `TFGHOST maxspeed raised from=200 to=250`, `sv_maxspeed` 250 afterwards, measured run 250.0.
- Prediction: `cl_showerror 1` on the listen host (which predicts its own movement) while running, stopping, turning, jumping, crouching: only the "player teleported" lines of the scripted `tf_dev_setpos` (`shots/`). A second-client run
  was attempted but its scripted inputs did not run in a usable way (inconclusive, not claimed); server and prediction use the same constants and the same physics key (D11.3).
- `tf_test_ghostrebel` (`run-d`): all 19 checks ok, including the new `fleerun`: top speed while fleeing 289.1 u/s (>= 200), 0 walk-capped frames of 147; walk, run (275), charge (267), nocharge, still, flee (path 17.1 m), spot, resume (10.0 s) ok.
  Two checks are timing-sensitive at 250 u/s: the `charge` check now also reads the top speed during the attack (`atkTop`), because a charge from 8 m ends inside the 2 s window `maxSpeed` skips; the first `walk` try of one run read 0.0 s (the bot had not met the dummy yet) and passed on the next run.
- Flee comparison (`flee_count.py` applied to every log, definitions in the script: a flee is a `ghost-flee ... spot=<n>` with n >= 0; unresolved = no `arrived` / `unreachable` before the slot's next flee or a `TFROUND start`; deaths while fleeing from the new `died state=fleeing` line):
  | log | flees | arrived | resumes | unreachable | died fleeing (new log line) | unresolved |
  |---|---|---|---|---|---|---|
  | P15cf.10 `run-b-match.log` (walking flee, 3 easy SF bots, 4 rounds) | 14 | 2 (14 %) | 2 (14 %) | 2 | n/a | 10 |
  | P15cf.11 same set-up (`run-match-same-setup.log`, 3 easy SF bots, 4 rounds) | 0 | - | - | - | - | - |
  | P15cf.11 `run-match2-normal-sf.log` (same, 3 normal SF bots, 12 rounds) | 11 | 3 (27 %) | 3 (27 %) | 1 | 7 | 7 |
  With the identical set-up the ghosts at 250 u/s won every round (3 wins to 0, "sf-eliminated"), so no flee began: the problem the flee comparison measures did not occur. Against normal Special Force bots over 12 rounds 11 flees began, each logged
  `ghost-move mode=run why=flee` (11 lines, none walk-capped), and the share that reached the spot doubled (27 % against 14 %), but 7 of 11 still died on the way (the trigger is health < 40 and seen, or two aware, so the bot is often already under fire). Small samples.
- `TFBOT stuck` lines: none in any log. Jumps: the running jump of the human at 250 passed over the scripted steps without leaving the map; no systematic exit search was run (the stock 45 u jump is the Counter-Strike jump).
