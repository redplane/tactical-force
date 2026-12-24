# P15ci weapon self-test fix (plan note)

Cause 1 (4 checks): P15bz.1 moved the `Warning: TFDATA ...` lines of `client/tf_weapon_data.cpp` from `Con_Printf` to `Con_DPrintf`; the tests only swapped `Con_Printf` for the capture. Swapping the `Con_DPrintf` pointer bypasses the engine's developer filter, so the capture is independent of the `developer` cvar.
Fix: `client/tf_weapons_selftest.cpp` saves, swaps and restores `Con_DPrintf` as well (2 test functions, 4 capture sites). Game code unchanged; the log-level rule stays.

Cause 2 (M4A1): the human replaced the installed M4A1 v_ model on 2026-12-19 with a CS:S conversion carrying the viewmodel block (fov 74, znear 1) and new sequence lengths. The tests were stale:
- `client/tf_viewmodel_style_selftest.cpp`: pin `m4a1` 74 / 1 in `TestInstalledViewModelProfiles`.
- `client/tf_weapon_anim_selftest.cpp`: M4A1 lengths draw 0.9667, shoot 0.8, reload 2.0625, reload_empty 2.5938 (draw_initial 1.3 and holster 0.433 unchanged).
The near-clip check for the M4A1 passes (nearest 1.80 u >= 1.5), the model has every named sequence.

Files: the three test files above (PrimeXT fork, branch `tf/p15ci-weaponselftest-fix`), then the hl gitlink bump.
Verify: test build, tf_weapons_selftest / tf_weapon_anim_selftest / tf_viewmodel_style_selftest 0 failed; real-build smoke run.
No DB, no env variables, no existing-test semantics weakened (expectations updated to the installed model).
