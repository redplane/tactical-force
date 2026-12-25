# P15cl.1 implementation plan - Ghost planted bomb decides the round (PLAN ONLY, awaiting approval)

## Human decision recorded (2026-12-25)
The human answered "Defaults OK" to every open question of P15cl.1 to P15cl.6. For this task:
- L1.2: a bomb explosion after every ghost died is a Rebel win (target-bombed; ghosts see mission_success).
- L1.3: no change to defuse difficulty.
- L1.1: nothing more known: reproduce live first; if the server already behaves correctly, send the evidence and the likely cause (a Special Force bot defuse) to the human.

## Approach
By reading, `tf_round_rules::Decide` already ignores "every Rebel dead" while the bomb is planted. So: (1) pin it with a self-test, (2) reproduce live with a test-build stage, (3) fix at the source only if the live run finds a defect, (4) add one log line. No production behaviour change is expected.

## Changes (branch `tf/ghost-planted-bomb-round` from `tf-base-379` in the fork; hl branch `features/p15cl1-ghost-planted-bomb-round-end`)
1. `game/primext/client/tf_bomb_selftest.cpp`: new `TestPlantedGhostsDead` (pure `Decide`).
2. `game/primext/server/tf_ghost_test.cpp` (test build only): new stage `tf_test_ghost bombround <a|b|real>`.
   - a/b: owner-less plant via `tf_bomb::DevPlant`, kill every living Rebel through the real `Killed` path (`tf_dev_kill` path), check each frame for 3 s: phase Live, no `EndRound`, bomb state planted, planted entity exists. Then (i) defuse through the real `CPlantedC4`/`OnBombDefused` path (small test-build helper inside the stage), check Special Force / bomb-defused and `mission_failed` for Rebel humans; (ii) let it explode, check Rebel / target-bombed and `mission_success`, with every ghost dead; (iii) variant with every Special Force dead too.
   - real: a ghost bot plants (planter-owned bomb), ghosts are killed afterwards (covers a planted C4 being removed when its planter dies and `tf_bomb_drop` resets).
   - Output lines `TFGHOSTTEST ok|FAIL bombround ...`.
3. `game/primext/server/gamerules/tf_team_round_mode.cpp` (or `tf_mode.cpp`): D4 log line, both builds, when the last Rebel dies with the bomb planted: `TFROUND rebels-dead bomb=planted left=<s>`.
4. Only if the live run finds a cause: the fix in the server at its source (never a Ghost special case in `tf_round_rules`), plus a matching self-test case.
5. `game/primext/TACTICAL_FORCE.md`: Ghost section, one sentence and the log line.
6. `hl` PR: bump `game/primext` gitlink to the new tag (`tf-base-380`), this plan, `evidence/`.
No FGD, loadout, weapon, data-file, DB or env-var changes. No version change.

## Test cases
`TestPlantedGhostsDead` (`Decide`): all Rebels dead + planted + clock expired -> None; + planted + exploded -> Rebel/TargetBombed; all Rebels and all SF dead + planted -> None; + exploded -> Rebel; all Rebels dead + defused -> SpecialForce/BombDefused; not planted + all Rebels dead -> SpecialForce/RebelsEliminated; lone-ghost planter dies -> None.
Live stage cases: bombround a, b, real; each with defuse end, explode end, every-SF-dead end; round does not end for 3 s after the last ghost dies; no `TFROUND end` before the bomb result; correct mission image per team.
Regression: default (non-Ghost) de_ bomb round same case; single-player map smoke.

## Existing tests touched
None.

## Evidence (worktree with its own dist, test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `scripts\run.bat` 1600x900, no mouse capture or focus steal; never the user's dist\x64 or running game)
`tf_mode ghost` on `de_dust2`, bots: `bombround a|b|real` log excerpts, a natural 5+ round match log of every planted round, screenshots (clock running after the last ghost died; mission_success after the blast), default-mode run, real-build smoke (`scripts\smoke-map.bat`, quiet engine.log, no Host_Error). Afterwards restore `game/primext` core.worktree in the main checkout.

## Needs the human
- Approval of this plan.
- L1.1 stays open: if the live run finds no defect, the cause is reported as a normal quick bot defuse; the human is asked which map/moment he saw.

---
## Outcome (implemented 2026-12-25)
- Human answers: plan approved; L1.1: seen on **de_dust2_cz**. Everything below was run on de_dust2_cz (test build, worktree `hl-ghostbomb` with its own dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`).
- **No defect found.** In a Ghost match with the bomb planted and every ghost dead the round stays Live (3 s watched, also with every Special Force dead), then: defuse -> Special Force / bomb-defused (ghosts: mission_failed), blast -> Rebel / target-bombed (ghosts: mission_success, every ghost dead). Checked with a synthetic bomb at site a and b and with a bomb planted by a ghost bot (planter killed with the rest). The default (non-Ghost) bomb-defuse round behaves the same.
- **Likely cause of the report:** the Special Force bots defuse a planted bomb quickly (natural 5-round Ghost match on de_dust2_cz: rounds 2 and 3 were planted by a ghost bot and defused by a Special Force bot with 21.6 s and 19.5 s left) and that ends the round with mission_failed for the ghosts; with every ghost dead nothing guards the bomb. No separate code path ends a planted round when the last ghost dies. L1.3 (defuse difficulty) unchanged by the human's default.
- Also noted (not a defect): in a test run round 1 starts with only the host, who got the C4 and did not plant, so round 1 ends target-saved.
- Changes (fork PR redplane/PrimeXT#382, tag `tf-base-382`; the tags 380 and 381 were taken by other tasks meanwhile): `client/tf_bomb_selftest.cpp` (`TestPlantedGhostsDead`, `tf_bomb_selftest` 333 passed, 0 failed), `server/tf_ghost_test.cpp` (stage `bombround <a|b|real> [defuse|explode|sfdead]`, works in any bomb-defuse round), `server/entities/tf_planted_c4.h` (`DevDefuseNow`, test build), `server/gamerules/tf_mode.h`, `tf_match_mode.h` (`DevRoundWinner`, test build), `server/gamerules/tf_mode.cpp` (log `TFROUND rebels-dead bomb=planted left=<s>`, both builds), `server/tf_ghost_server.cpp` (frame hook, test build), `TACTICAL_FORCE.md`.
- Evidence: `evidence/*.log` (synthetic a/b defuse, explode, sfdead; default-mode regression; real bot plant; natural match). Screenshots (kept in `.tools/runs/r7`, `r8`, not committed): bomb clock 00:43 with every ghost dead; MISSION SUCCESS with every ghost dead after the blast.
- Real build: `scripts\smoke-map.bat de_dust2_cz 45` logcheck OK; a real-build listen server (Ghost, bots, de_dust2_cz, about 100 s) shows no Host_Error / Sys_Error / crash. No FGD, loadout, weapon, data-file, DB or env-var change.
