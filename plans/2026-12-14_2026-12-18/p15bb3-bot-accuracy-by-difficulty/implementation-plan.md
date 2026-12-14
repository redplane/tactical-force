
## Implementation result (2026-12-15)

Fork `tf/p15bb3-bot-accuracy-by-difficulty` from `tf-base-225` (PR and tag: see the hl PR). Worktree `D:\big-projects\hl-wt-p15bb3`, own dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, evidence in `evidence/` (extracts; the cfgs that produced them sit beside them; full logs stay in the worktree `.tools/evidence-logs`).

### Done as planned
`tf_bot_aim.{h,cpp}` (new), `DeviateByCone` in `tf_npc_aim` (`Deviate` = one-line call, bit for bit), the four difficulty rows (40/60, 60/70, 70/85, 85/90), `FightStep` and the last-seen fire through `CTfBot::AimShot` (`BotAimAccuracy` + `BotAimDirection`), `AimDirection` kept for its self-test, test stage `tf_test_botaim`, `TACTICAL_FORCE.md` section, `TestBotProfile` columns changed (approved). No FGD, loadout, ballistics, back-weapon, ground, as_ ban, version, env or DB change.

### Self-tests (test build, `evidence/extract-selftests.txt`): all green
bot 718 (694 + the new `TestBotAccuracyTable`, `TestBotAimShare`, `TestNpcAimUnchanged`), npc 372, accuracy 374, grenade 181, weapons 1147, loadout 211, vip 72, mode 179, shield 79, melee 168, nav 145, corpse 35; 0 failed. SP NPC aim: `TestNpcAimUnchanged` compares `Deviate` with `DeviateByCone( ConeHalfAngleDeg )` bit for bit (memcmp) on 1000 inputs; the NPC self-tests (`TestNpcAim` ...) are unedited and pass; the only NPC-side files touched are `game_shared/npc/tf_npc_aim.{h,cpp}` (the refactor). No pre-change run of `tf_npc_selftest` exists in this worktree (the P15bb.2 dist is a real build), so "unchanged" rests on the bit-for-bit test plus the untouched NPC tests.

### Measured hit share, aim rays at 20 m (`tf_test_botaim ray`, 1000 rays per point, no shot fired; `evidence/extract-aim.txt`)
Standing rifle-holding target (bot and target hold the AK-47), start (0 s on target) / settled (aimIn):

| difficulty | target | measured |
|---|---|---|
| easy | 40 / 60 | 39.9 / 60.1 |
| normal | 60 / 70 | 60.1 / 69.7 |
| hard | 70 / 85 | 69.9 / 84.6 |
| expert (AK-47) | 85 / 90 | 84.5 / 90.3 |
| expert AWP, Scout | 85 / 100 | 84.7 / 99.9 (both) |
| expert AR-10, Dragunov | 85 / 90 | 84.7 / 90.6 (both) |

Crouched target, AK-47: easy 40.5 / 60.2, normal 60.2 / 70.1, hard 70.1 / 85.0, expert 84.8 / 90.2. Expert AWP / Scout against a crouched target: 84.9 / 90.5 (see deviation 3).

### Measured hit share, real shots (weapon cone, recoil, sustained-fire drop included; `evidence/extract-fire.txt`)
A bot fires at a still, god-mode target 20 m away for about 7 s per trial, 6 trials per difficulty, AK-47 (real hits = `TFSHOT hit player` with a body hit group over `TFSHOT fire`):

| difficulty | shots | hits | real share, all shots | first 3 shots of a trial | later shots |
|---|---|---|---|---|---|
| easy | 147 | 12 | 8.2 % | 50.0 % | 2.3 % |
| normal | 150 | 14 | 9.3 % | 55.6 % | 3.0 % |
| hard | 148 | 15 | 10.1 % | 66.7 % | 2.3 % |
| expert | 148 | 20 | 13.5 % | 88.9 % | 3.1 % |
| expert AWP | 32 | 8 | 25.0 % | 29.2 % | 12.5 % |
| expert Scout | 47 | 11 | 23.4 % | 16.7 % | 30.4 % |

The first shots of a trial follow the table; a held AK-47 trigger then sprays away from the target (recoil / spread of the weapon, sustained drop to 70 %): 2-3 % of the later rounds hit at 20 m on every difficulty. The bots' burst control is not part of P15bb.3 (reported to the human). AWP / Scout samples are small (bolt action: 4-6 shots per trial) and the first-shot share is below the table because the weapon's own cone and the scope / move rules apply on top.

### Real build and smoke (`evidence/extract-real-build.txt`)
`scripts\build-game.bat x64` OK (BUILD_KIND game). MP de_dust2_cz, 7 bots, 2 full rounds (round 3 started), `TFBOT fire` lines present, no `Host_Error` / `Sys_Error`; SP fy_dust_c11 loads and runs `status`.

### Deviations from the design (all reported to the main session)
1. **Calibration layer.** The plain rectangle model (D3) could not give the measured share on the real hit boxes within +-5 at both ends of every row (an off-centre arm, seams between hit boxes; first try with 12 x 32 u: 31.7 / 50.8 for easy). Final model: half-width 10 u, half-height 28 u standing / 22 u crouched (not 12 / 32 / 20), plus `ModelAccuracy( p, crouched )`, a measured piecewise-linear table (`tf_bot_aim.cpp`) that gives the accuracy to ask of the rectangle so that the real share equals p; from 90 % to 100 % the radius runs linearly down to a core radius (`kBodyCoreRadius` 7 u standing, 6 u crouched) because the rectangle's own minimum half size (10 u) only reaches about 91 % on the real model. `TestBotAimShare` compares the roll grid with the model accuracy (`ModelAccuracy( p )`), not with p itself; its other checks are as designed.
2. **Pose dependence.** The share depends on the pose of the target, i.e. on the weapon he holds: calibrated for a rifle-holding player (the AK-47 / AWP / Scout poses are identical), a pistol- or SMG-holding target reads about 9 points lower (hard with the HK USP: 60.5 / 75.7 for 70 / 85) and a shotgun-holding one 4-8 lower (M3: 66.4 / 77.2). Calibrating on the mean of the poses would put the rifle +4..5 above the table and could not reach 90 % at all. Open for the human: a per-hold factor (follow-up).
3. **Crouched target, 100 %.** A crouched player's hit boxes have a seam at the aim point (hit groups 6 / 7, the two legs): even a perfect aim lands about 9 rays in 10, so expert AWP / Scout against a crouched target settle at about 90 %, not 100 (the `ray` stage reports FAIL for that row; standing is the spec).
4. **Test stage.** `tf_test_botaim` has `place [dist] [crouch] [weapon <code>] [tweapon <code>]`, `ray [n]`, `rayacc <n> <p>...` (calibration), `sil` (silhouette dump), `fire start [dist]` / `fire stop` (the real hit share is read from the `TFSHOT` log lines by `.tools/firesum.py`), not the `fire <s>` argument of the design 6.2.
5. **Self-test sizes.** 718 bot self-tests (the design did not pin a count).

## P15bb.3a: bot burst control (follow-up, approved by the main session 2026-12-15)

Why: with the P15bb.3 aim table the real fight share at 20 m was about 15 % on every difficulty (AK-47, normal fight logic: no tap below `kTapDist` 1000 u, a full magazine sprayed; the spray left the target after about 3 rounds).

Change (fork `tf/p15bb3a-bot-burst-control` from `tf-base-226`, PrimeXT #228, tag `tf-base-227`): `DifficultyRow` columns `burstRounds` and `burstResume` (easy 5 / 95 %, normal 4 / 96 %, hard 3 / 98 %, expert 3 / 99 %); `DecideFire` (full-auto, non-scoped, non-semi, non-burst-mode guns only) releases the trigger after `burstRounds` and returns `wait` until the weapon's own sustained accuracy is at or above `burstResume`, at most `kBurstMaxPause` 1 s (recovery runs only while standing). `CTfBot` counts rounds from the clip (`m_fbRounds`, `m_fbWait`). The weapon's accuracy drop and recovery are not touched; `kTapDist` stays; one rule for all ranges and for the hit answer (no longer burst needed in the tests).

Tests: `TestBotProfile` columns 9-10 pinned, 13 new `DecideFire` burst checks (limit, pause, resume edge, max pause, off at 0, semi / scoped / burst-mode / no-sighting unchanged, tap rule on top, difficulty ordering): bot self-tests 731 pass, the other 11 suites unchanged and green.

Fight measurement (test build, de_dust2_cz, AK-47 vs a standing rifle-holding target at 787 u, the bot's own fight logic, 6 x 10 s per difficulty; `evidence/extract-burst-fight.txt`):

| difficulty | before: all / first 3 / later | after: all / first 3 / later | trigger runs after (mean length) |
|---|---|---|---|
| easy | 14.6 / 61 / 9.9 % | 37.2 / 39 / 37.0 % | 33 (4.7, max 5) |
| normal | 16.3 / 89 / 9.2 % | 54.3 / 78 / 51.4 % | 43 (3.5, max 4) |
| hard | 15.6 / 78 / 10.6 % | 65.3 / 72 / 64.4 % | 48 (3.0, max 3) |
| expert | 13.5 / 50 / 9.6 % | 70.0 / 67 / 70.5 % | 48 (3.0, max 3) |

Before: 8-10 trigger runs of 17-24 rounds (full magazines), no taps. After: ordered easy < normal < hard < expert, all clearly above 15 %. Hard and expert stay below the aim table (70-85 / 85-90) because the AK-47's own cone applies on top of the aim ray (first shot of a burst about 71 % on expert); N and X were not tuned further (the first-3 columns are 18 shots each, noisy). Real build smoke: MP de_dust2_cz 2 rounds with 7 bots, SP fy_dust_c11 loads, no Host_Error.
