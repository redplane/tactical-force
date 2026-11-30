# P13h evidence (fork `tf/p13h-back-fit-crouch-jitter`, from tf-base-58; merged as tf-base-59 with the back-fit criteria unmet (human decision 2026-11-30); back fit continues in P13i)

Dev build (`TF_DEV_TESTS`) for self-tests and runs, map `tf_lighttest`; the tf-base-56 baseline is a worktree build of tf-base-56 plus the `tf_anim_debug` log only (no fix). Screenshots were looked at, not committed.

| File | What |
|---|---|
| E1-self-tests.txt | Self-test summaries and every P13h check, failures verbatim. Accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380: 0 failed. Weapons 538 passed, 1 known-fail (P13i) (`TestSlingRows`: the FAMAS, AUG and AR-10 rows do not step the blade anchor off the arm: the solver found no such shift). Player_anim 120 passed, 17 known-fail (P13i) (all in `TestSlingLive`, the section 3.4 criteria). |
| E2-crouch-stand.txt | Crouch -> stand regression. **Reproduces at tf-base-56** (stair +-17, foot up to 64 off, 170 of 400 frames beyond +-3 after a hull change). P13h: stair 0, foot within 0.23 of the floor height, 0 frames beyond +-3, for the local player in single-player and for a remote player on a listen server (cl_lw 1 and 0). |
| E3-shot-leg-jitter.txt | Shots, single-player and listen server. tf-base-56: leg spikes up to 84 u per gait frame, 52 spike frames in the matrix, up to 14 per weapon on a remote player, remote origin snaps up to 20.8 u. P13h: <= 6.1 u per gait frame in every shot window (the same as no shots), 5 spike frames in the matrix, remote leg spikes 1 to 2 per run. |
| E4-listen-reload.txt | Listen-server reload re-check after the delta fix: the observer's `framerate` equals the server rate within 1/256 and the pose lasts the reload time (by frame coverage within +0.05 s) for USP, MP7, AWP and M3, standing, crouch-then-stand and stand-then-crouch, cl_lw 1 and 0; the stance swap keeps the frame. |
| E5-solver-*.txt, E7-poses-in-game.txt, backweapon_rows.txt | The in-client solver (`tf_dev_backweapon_solve`) rows and the section 3.4 measurements, reference pose and every shown pose (static posing) and in game (live poses). |

## What did not work (stop-and-report)

The two-point sling (design 3.2) and the torso-frame measurement (3.3) are implemented as designed, with the committed in-client solver, on the **p_ models** (human: "I accept to switch to p_ model"). **The section 3.4 criteria are not met**, so the PR is left open and unmerged:

- Reference pose (p_ models, solver rows): median gap 1.9 to 3.2 (limit 2.0), P90 4.1 to 5.8 (limit 4.0 + relief over 2), blade-contact gap -0.98 to 0.65 (limit 0.25 to 0.75), right-arm clip up to 1.4 for the AWP and Dragunov (limit 0.5). A flat rigid gun lying between the two prominent skin points (butt, blade) bridges the lumbar hollow: the sag alone is about 2 to 3 units, so median <= 2 and P90 <= 4 are not reachable with this model; the `relief` allowance covers only the gun's own surface.
- Shown poses: crouched `gapMin` -0.4 (MP7) to -4.9 (FAMAS): the straight S->B gun penetrates the more curved crouched back; legs <= 0.5 holds.
- The solver is sensitive to the pose it runs on: the in-game rows (live pose) and the static reference pose give different rows for the same weapon (E5 vs backweapon_rows.txt); the FAMAS row in game leaves no footprint in the stock band (stock gap 99).
- Not verified: head clip in every shown pose beyond the numbers above; pitch -45 / +45; the 3 order check in game (the solver is a pure function: identical rows for any order, `TestSlingLive`); crouched leg overlap in game.

Improvements that are real: crouched median 1.4 to 2.1 (P13g: 5 to 7) and P90 3.1 to 5.5 (P13g: 9 to 14); the back weapon follows the bending torso; it uses the p_ size.

## Findings that changed the design (see implementation-plan.md)

EF_NOINTERP set in PostThink never reached clients (SV_PrepWorldFrame clears it before the snapshot, and the snapshot rate is below the server frame rate: the flag is now set in StartFrame and held 0.12 s); the engine interpolates a remote player's origin (client smoothing held off 0.3 s after a hull change); `CBaseBoneSetup::GetAnimSourceData` reads `RI->currentmodel` and the renderer's `m_pStudioHeader`, and players are drawn with `SetupPlayerModel`, a different `model_t`. Side finding (not fixed): `PickGait` flips walk/run at the 135 u/s threshold, which `+speed` walking (about 137) straddles with some weapons.
