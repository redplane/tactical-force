# P15bx.1 - Five-seveN v_ model at the CS:S position: implementation plan

Status: PLAN, awaiting human approval. Human decisions (2026-12-16): Q1 approved (pin the Five-seveN), Q2 approved (docs wording), Q3: p_ NOT updated, keep p_ and ground row.

## Changes

### Fork `redplane/PrimeXT` (branch `tf/p15bx1-five-seven-css-viewmodel` from `tf-base-264`; PR into `master`; tag `tf-base-265`)
- `client/tf_viewmodel_style_selftest.cpp`: `TestInstalledViewModelProfiles` pinned list gains `{ "five-seven", 74.0f, 1.0f }`.
- `game_shared/weapons/fiveseven.h`: `FIVESEVEN_SHELL_UP/FORWARD/RIGHT` (-10 / 13 / 5) re-tuned by eye ONLY if the shot-frame screenshots show the shell off the ejection port (start from the Glock 18 values -1.5 / 16 / 3.6).
- `TACTICAL_FORCE.md`: Five-seveN section (CS:S placement, block); P15bu.1 section pinned list becomes `{ galil, glock-18, five-seven }`.

### Repo `hl` (branch `features/p15bx1-five-seven-css-viewmodel`, PR into `main`)
- `game/primext` gitlink -> `tf-base-265`.
- `scripts/import-dev-assets.bat`: comment on the Five-seveN skin line only (no row change, no hash pin).
- `CLAUDE.md` and the "Project wiring - hl" blocks of every agent file in `.claude/agents/` that has the P15bu.1 bullet: "today the Galil, fov 74" -> "today the Galil, the Glock 18 and the Five-seveN, fov 74" (kept in sync; I will grep for all occurrences, including the "pins which installed v_ models" wording).
- `plans/.../p15bx1-five-seven-css-viewmodel/`: this plan, `evidence/`, plan result section.
- No FGD, catalogue, registry, ground-row, back-row, ballistics or accuracy change (p_ and weapon unchanged). No database, env var, version change.
- Never committed: models, anything from the skins folder.

## Test cases
No new test function.
- `TestInstalledViewModelProfiles` (existing, one assertion flips, approved Q1): Five-seveN row now asserts block present, fov 74, znear 1, and that no skinned vertex of any of the 11 sequences is nearer than znear + 0.5 u (bone-weighted, uses `poseToBone`, so run inside a map). The old "no block" assertion for it goes away; Galil and Glock 18 rows and the "all others have no block" rule are unchanged. Branches: block present / absent (fail message with the "rebuild / re-import" hint), near-clip pass / fail, SKIP only without `poseToBone`.
- Must pass, not SKIP, with the new model installed: `TestFiveSevenNamedSet`, `TestMigratedModelsComplete`, `TestMuzzleFlash`, `TestSkinFrameBoneWeights`, `TestFiveSeven`, `TestFiveSevenContext`, `TestFiveSevenProfile`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`, then the full self-test set of the test build.

## Evidence (test build, worktree's own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)
1. Init submodule, build engine/game (test), run `import-dev-assets.bat`; log the new v_ hash (`e987189f...`).
2. Self-tests in a map; record the near-clip nearest depth.
3. `developer 2` log shows `TFVIEWMODEL ... v_five-seven.mdl profile=model fov=74`.
4. Screenshots SP (`fy_dust_c11`, `tf_dev_melee_only 0`, `tf_test_give weapon_fiveseven`) and MP listen server (`+maxplayers 4`, `tf_mode classic`): idle, draw_initial, reload, reload_empty, holster, a shot frame with `tf_muzzle_debug 2`.
5. Side-by-side old (`v_five-seven_before_cssplace.mdl`) vs new, checked before relaying.
6. Real-build smoke run (SP + listen server, no `Host_Error`).

## Existing tests touched
`TestInstalledViewModelProfiles` only (flipped assertion, approved).

## Database / env vars
None.

## Open questions
None blocking. Note: self-test requires the new v_ model installed in the worktree dist via the import; the p_ stays as is (Q3).

## Result (2026-12-17)

- **Overlap:** while this task ran, a parallel PR (fork #266, hl #306, tag `tf-base-266`) already added the `{ five-seven, 74, 1 }` pin row. This PR therefore adds what was left: fork #267 (tag `tf-base-267`, doc-only: Five-seveN section note, the "omit the block" list no longer names the Five-seveN), the gitlink bump to `tf-base-267`, the P15bu.1 wording in `CLAUDE.md` and the three agent wiring blocks (the Galil, the Glock 18 and the Five-seveN), the comment on the Five-seveN line of `scripts/import-dev-assets.bat`, and the evidence.
- **Tests (test build, own worktree dist):** all 35 client self-test commands `0 failed` (`evidence/selftests-all.txt`); `TestInstalledViewModelProfiles`: block fov 74 znear 1 present, near clip nearest 4.28 u (sequence 7 frame 6, limit 1.5); `TestMigratedModelsComplete` (11 animations), `TestFiveSevenNamedSet`, ground tests pass, Five-seveN rows not skipped.
- **Log:** `TFVIEWMODEL model=models/weapons/five-seven/v_five-seven.mdl profile=model fov=74.00 ... znear=1.00` (`evidence/extract-test-shots-viewmodel.txt`); the old model (`v_five-seven_before_cssplace.mdl`) logs `profile=goldsrc`.
- **Real build smoke** (`evidence/extract-real-smoke-sp.txt`, `-mp.txt`): SP map fy_dust_c11 and a listen server (`+maxplayers 4`, `tf_mode classic`): Five-seveN given, 2 shots (clip 19, 18), reload to 21 / 57, model sounds played, profile=model, no `Host_Error` / `Sys_Error` / crash.
- **Visual (not committed, `D:\big-projects\hl\.claude\worktrees\p15bx1\.tools\shots\`):** `new\` and `old\` hold the same 11-shot script (draw early / late, idle x2, shoot, after shot, reload mid / late, reload-empty mid / late, holster); `cmp_*.png` and `grid_a.png`, `grid_b.png` are old (left) beside new (right); `shell2\grid.png` is five frames after a shot. New model: gun centred as in CS:S, fully drawn in every frame, no near-plane cut in the draw, reload and holster frames; muzzle flash at the muzzle end of the slide; the shell leaves to the right of the slide a few frames after the shot. The shell offsets (-10 / 13 / 5) were left unchanged: on the shot-frame screenshots the shell starts beside the slide and flies up and right, so no re-tune.
- **Note (not fixed here):** in this worktree `build-game.bat x64 test` kept re-running `import-dev-assets.bat` in a loop (135 passes, the import overwrote `v_five-seven.mdl` during my first old-model run); I stopped it after the DLLs were installed and built the real build by calling cmake directly with the same arguments.
- **Not verified:** a second real network client (listen server with the host only).
