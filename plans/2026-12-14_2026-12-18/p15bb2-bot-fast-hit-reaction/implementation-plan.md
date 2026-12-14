
---

## Implementation result (2026-12-15)

Fork PR: see the hl PR description (PrimeXT PR into `master`, merged, tag `tf-base-225`). The fork branch `tf/p15bb2-bot-fast-hit-reaction` was cut from `tf-base-224` (P15bb.1a, which exists since the plan was approved); no rebase was needed. hl branch `features/p15bb2-bot-fast-hit-reaction` from `origin/main` (f9259d1).

Files as planned (section 2): `game_shared/bot/tf_bot_react.{h,cpp}` (new), `tf_bot_types.h` (`TaskId::AnswerHit`), `tf_bot_tasks.cpp` (desire 97), `server/bot/tf_bot.{h,cpp}`, `tf_bot_brain.cpp`, `tf_bot_manager.{h,cpp}`, `server/player.cpp` (passes the damage to `OnDamaged`), new `server/bot/tf_bot_react_run.cpp` (the reaction; both builds) and `tf_bot_react_test.cpp` (test build), `tf_bot_grenade_test.cpp` (the `group` stage rule and the new `groupshield` stage), `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`. No FGD, weapon, loadout, version, environment-variable, cvar or database change. The new files are picked up by the CMake globs.

### Self-tests (test build, final code; `evidence/extract-p15bb2_selftests.txt`)
`tf_bot_selftest` 694 passed, 0 failed (651 before: +43 checks in `TestBotHitReactRows`, `TestBotHitAttribution`, `TestBotPickHitAttacker`, `TestBotStepHitReact`, `TestBotAnswerTaskDesire`); `tf_grenade_selftest` 181, `tf_weapons_selftest` 1147, `tf_loadout_selftest` 211, `tf_vip_selftest` 72, `tf_mode_selftest` 179, all 0 failed. No existing test changed.

### Reaction time (test build, MP de_dust2_cz, `tf_test_bothit`, seconds from the first hit to the first aimed shot back, `TFBOT hit-answer first-shot`; `evidence/extract-times.txt`)
Attacker placed 500 u away, victim turned away (behind = 180 degrees), 10 trials behind and 4 side (90 degrees) and front per difficulty; the hit is a real bullet trace (TraceAttack, ApplyMultiDamage) by a bot, and by the host (a human slot), every max inside its budget:

| difficulty | budget | behind min / mean / max | side max | front max |
|---|---|---|---|---|
| easy | 1.2 | 0.855 / 0.855 / 0.856 (host 0.857) | 0.555 | 0.401 |
| normal | 0.8 | 0.555 / 0.556 / 0.560 (host 0.601) | 0.361 (0.383) | 0.251 |
| hard | 0.5 | 0.325 / 0.326 / 0.329 | 0.228 | 0.121 (0.125) |
| expert | 0.5 | 0.235 / 0.235 / 0.236 (host 0.267) | 0.185 (0.210) | 0.080 (0.085) |

(Values in brackets: the host runs, where they differ.) The `live` runs (the attacker is a bot shooting with its own gun; the time runs from the victim's first hit) agree: every trial that was hit answered inside the budget (hard behind max 0.367, expert behind max 0.268, expert side 0.201); easy and normal attackers rarely hit a victim facing away within 5 s (their own accuracy, P15bb.3), so those rows hold 2 to 4 trials and the rest are listed as no-hit. A 0.000 entry means the victim was already firing at that attacker.

### Cases (test build; `evidence/extract-p15bb2_cases.txt`, `_mission.txt`, `_group.txt`)
- **Hidden attacker (AC3):** `hidden` x2: turned, faced the point 0.4 s, `hit-cover` after 0.70 s and 0.68 s, `attacks=0` (no blind shot).
- **World / fall and a teammate (AC5):** `hit-ignored why=world` and `why=teammate`, phase idle, view moved 0.0 degrees.
- **Blast:** unknown thrower: no turn (`hit-ignored why=unknown-thrower`); known thrower: `hit-react kind=blast`, first aimed shot 0.24 s (hard).
- **Flash (D8):** a Blind bot ignores the hit, the P15ba.9 retreat runs.
- **Several attackers (D6):** one hidden behind a wall, one in view: it fights the one in view (0.33 s).
- **Mission bots (AC4):** an escort (2 of 2) and a defender (2 of 2) were shot from behind, answered (0.335 s, hard), the attacker left, and the task was `move` (escort) / `camp` (defender) again within 3.5 s; every other bot paused so nothing else drew the victim into a fight.
- **Group frags (the human's two additions):** `group`: two plain enemies 100 u apart are shot (`thrown=0`, `TFBOT fire` lines, `throw-skip why=gun-target`), the stage now expects that; new `groupshield`: two crouching ballistic-shield holders 100 u apart, 700 u away, the bot with an AK-47 (nothing hurts them): `throw-plan kind=frag why=group`, `thrown=1`.
- **Screenshots (checked by eye):** `evidence/p15bb2_expert_turn_and_fire.jpg`, 9 frames at 5-frame spacing of an expert bot hit from behind: it turns round (frame 1), then fires (muzzle flash in frames 3, 5, 7); camera beside the bot (`tf_dev_bot_cam`), the attacker is out of frame. In that run the screenshots slowed the frames and the time was 0.455 s (still inside 0.5).
- **Match (real build, `evidence/extract-p15bb2_match.txt`):** 8 bots (2 per difficulty), de_dust2_cz, 7 rounds of 1 minute, no Host_Error: 23 `hit-react`, 21 `hit-answer` (every one inside its budget, the longest 0.684 s for a normal bot turned 152 degrees), 0 `hit-cover`; the 2 without an answer: one `holdfire why=teammate-in-line` then cover (the never-fire-with-a-teammate-in-line rule), one bot disconnected by the end of the run. `hit-ignored`: 10 teammate, 3 self, 2 unknown-thrower.
- **Real build smoke (`evidence/extract-p15bb2_real_mp.txt`, `_real_oilrig.txt`, `_real_sp.txt`):** MP de_dust2_cz 3 rounds, 6 bots: 3 `hit-react`, 3 `hit-answer`; MP as_oilrig 2 rounds; SP fy_dust_c11 loads: no Host_Error or Sys_Error in any.

### Deviations from the plan / design
- **No `hostshot` stage with the host's gun.** The host as attacker is `shot host ... trace`: the same server path a bullet takes (a trace from the attacker's eye, `TraceAttack`, `ApplyMultiDamage`) with the host's entvars, not a shot from the host's weapon. The `live` stage covers the gun path with a bot attacker.
- **Blast** is a `TakeDamage` with a non-player inflictor owned by the thrower, not a thrown M61 (same `OnDamaged` path).
- **The target pick is forced to the attacker** while a reaction runs and he is in view (`ReactForcedTarget`), so the first aimed shot is always at him (design D5 pushes FightEnemy 97 for him; the pick had to agree).
- **The attacker's death is latched** (`attackerDied`): a respawned attacker is a new life, not the one that hit.
- `NoteHit` now stores the attacker's eye (was: the inflictor's origin); an unknown thrower's blast keeps the old inflictor-origin note (no turn).
- The test-only stand-still (`SetStand`) now lets `AnswerHit` run (the existing exceptions list).
- Extra `hit-ignored` reason `gone` (a dead attacker); `hit-turn` debug line (test build only).
- **Not covered by a live stage:** `frozen` (a hit in the freeze: `OnHit` logs `hit-ignored why=frozen` and the frozen bot does nothing; code path only) and `defuse` (a defuser with 1 s or less left keeps defusing: the pure `StepHitReact` test covers it; no bot defuser was staged). The planned 5-round match ran as 7 rounds on the real build (hit logs are in both builds), not on the test build.
- Run-to-run variation of the test stages: the `hidden` and `mission` stages need a clear spot and a free bot; some runs reported `FAIL` for a placement reason (listed in the logs) and were re-run; the results above are the final runs on the final code.
