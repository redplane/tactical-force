# P15cl.1 - In a Ghost match a planted bomb decides the round even when every ghost is dead - architecture design

**Status: AWAITING HUMAN CONFIRMATION** (questions L1.1 - L1.3). Nothing is implemented. No existing test changes.

- **Task:** `p15cl1-ghost-planted-bomb-round-end` (P15cl.1, item 4 of the human's 2026-12-25 Ghost feedback; feature F15cl.1, not yet in `features.md`).
- **Depends on:** P15f (bomb-defuse rules), P15az.1 (elimination rows), P15cf.2 (Ghost game play), P15cf.6 (ghost equipment).
- **Goal:** prove (and, if broken, fix) that in a Ghost match a planted bomb, not the death of the last ghost, decides the round.
- **Single-player / multiplayer:** Ghost is multiplayer only; the round rules are shared by every bomb-defuse round, so the default (non-Ghost) bomb rounds
  are checked too. Single-player has no rounds: a smoke run only.

---

## 0. QUESTIONS for the human

| # | Question | Architect's default |
|---|----------|---------------------|
| L1.1 | What exactly did you see? (a) the mission_failed image **at the moment the last ghost died**, the bomb still ticking; or (b) the image **a few seconds later**, after a Special Force bot defused the bomb (nobody guarded it any more). Which map? | Treat it as (a) until the reproduction shows otherwise; if the code already behaves correctly, (b) is the likely explanation and the evidence is sent to you. |
| L1.2 | "presumably win when it explodes": the ghosts **win** when the planted bomb explodes, even when every ghost is dead? | Yes (it is already the rule: target-bombed, Rebel win). |
| L1.3 | If it was (b): do you want the defuse to be harder in a Ghost match (for example the Special Force must find the planted bomb themselves instead of knowing its position, or a longer defuse time)? That would be a new request, not part of this task. | No change in this task; tell us if you want it. |

---

## 1. What the code does today (read at fork `tf-base-379`)

- `tf_round_rules::Decide` (`game_shared/tf_round_rules.cpp`): exploded -> Rebel / target-bombed; defused -> Special Force / bomb-defused; then
  `Eliminated( c, b.planted )`: **with the bomb planted the "every Rebel dead" rows 5 and 6 are skipped**; the clock is ignored while it is planted.
- `client/tf_bomb_selftest.cpp:370` already checks "all Rebels dead with the bomb planted -> no decision (the bomb decides)" and line 390 the lone-Rebel case.
- `CBombDefuseMode::DecideRound` (`server/gamerules/tf_mode.cpp:208`) builds `planted` from `m_bombState == tf_bomb::StatePlanted`, set by
  `OnBombPlanted` (called by `CPlantedC4`, `server/entities/tf_planted_c4.cpp:65`). `CTeamRoundModeBase::RoundThink` / `CheckRoundNow` are the only
  callers of `DecideRound`; `EndRound` is the only sender of the mission image. The Ghost overlay (`server/tf_ghost_server.cpp`) does not touch rounds.
- Ghost evidence logs of P15cf.10 (`p15cf10-ghost-rebel-bots/evidence/run-b-match.log`) show planted rounds ending only `bomb-defused` or
  `target-bombed`; none shows the last-ghost case.

So by reading, the rule is right. Candidate causes still to rule out live:
1. a path that resets `m_bombState` while the bomb is planted (for example the dropped-bomb code `tf_bomb_drop` or a plant aborted at its last frame
   reporting `OnBombPlanted` with no planted entity, or a planted C4 removed when its planter dies);
2. a Ghost-only path that ends the round (none found, but checked by a log of every `EndRound` caller);
3. the human's view: a quick defuse by an unopposed Special Force bot (the normal rule) read as "failed when all ghosts died".

## 2. Design

- **D1 (reproduce first).** A new stage of the existing live test `tf_test_ghost` (test build): `tf_test_ghost bombround <a|b>` on a de_ map in a Ghost
  match: plants an owner-less bomb at site a / b with the existing `tf_dev_bomb_plant` code path (`server/tf_bomb.cpp`), kills every living Rebel with the
  `tf_dev_kill` path (the real `Killed`), then over the next 3 s checks every frame: the phase is still Live, no `EndRound`, `m_bombState` is still
  planted, the planted entity still exists. Then it either lets the bomb run to its end or defuses it through the real `CPlantedC4` defuse path (a new test-build helper inside the stage; there is no `tf_dev_bomb_defuse` today) and checks the winner.
  A second run `bombround real` lets a ghost bot plant (the carrier, `tf_dev_ghost_...` drive or the normal mission) and kills the ghosts afterwards,
  because the owner-less plant does not cover a planter-owned bomb.
- **D2 (fix if needed).** If D1 finds a cause, it is fixed at its source in the server (never by a Ghost special case in `tf_round_rules`, which is
  right); the self-test gets the matching case. If D1 finds none, no production code changes and the evidence goes to the human with L1.1.
- **D3 (the ends).** The live stage also checks both ends with every ghost dead: defused (Special Force bot or a test defuse through the real
  `OnBombDefused`) -> Special Force / bomb-defused, every Rebel human sees `mission_failed`; exploded -> Rebel / target-bombed, every Rebel human sees
  `mission_success` (`TFMission` value sent per player, read through the existing `SendMissionResults` log).
- **D4 (log).** `TFROUND end` already carries `why`; add one line (both builds) when the last Rebel dies with the bomb planted:
  `TFROUND rebels-dead bomb=planted left=<s>` (so the human's next report can be matched to a log).

## 3. Database changes
None.

## 4. API changes
None (no user-message or wire change).

## 5. Environment variables
None. Evidence runs set `TF_LOADOUT_DIR` to `<worktree>\.tools\loadout` and `TF_EXPECT_KIND=test`.

## 6. Tests to define

- `client/tf_bomb_selftest.cpp`: add `TestPlantedGhostsDead` (pure, `Decide`): every Rebel dead + planted + clock expired -> None; every Rebel dead +
  planted + exploded -> Rebel / TargetBombed; every Rebel dead + every SF dead + planted -> None; + exploded -> Rebel; every Rebel dead + defused ->
  SpecialForce / BombDefused; not planted -> SpecialForce / RebelsEliminated (some cases overlap lines 359-392: the new test groups the Ghost reading).
- `server/tf_ghost_test.cpp`: new stage `bombround <a|b|real>` (D1, D3), lines `TFGHOSTTEST ok|FAIL bombround ...`.
- **Existing tests that must change:** none.

## 7. Files to create / change

- `game/primext/server/tf_ghost_test.cpp` (the stage), `game/primext/client/tf_bomb_selftest.cpp` (the test),
  `game/primext/server/gamerules/tf_mode.cpp` or `tf_team_round_mode.cpp` (the D4 log line; the fix of D2 where the cause is),
  `game/primext/TACTICAL_FORCE.md` (Ghost section: one sentence and the log line).
- Evidence: `plans/2026-12-21_2026-12-25/p15cl1-ghost-planted-bomb-round-end/evidence/`.

## 8. Contract

No new interface. `tf_round_rules::Decide` is unchanged. D4 log line: `TFROUND rebels-dead bomb=planted left=<seconds>`.

## 9. Evidence (test build, `scripts\run.bat x64 +maxplayers 8 +map de_dust2`, `tf_mode ghost`, bots)

1. `tf_test_ghost bombround a` and `bombround b` -> every line ok; the engine.log excerpt with `TFMODE bomb planted`, the Rebel deaths, no `TFROUND end`
   for at least 3 s, then `TFROUND end winner=rebel why=target-bombed` (and the defuse variant).
2. A natural match (5+ rounds) with the log of every planted round.
3. Screenshots: the bomb clock still running after the last ghost died; the mission_success image after the explosion.
4. A default (non-Ghost) de_ match: the same case unchanged. Real-build smoke run.

## 10. Done when
The live stage passes in both builds' sense (test build run, real-build smoke clean), the cause of the human's report is written down, the self-tests
pass, TACTICAL_FORCE.md is updated, and the human has answered L1.1 when no defect was found.
