# P15cg.8 - implementation plan (bug fix, approved by the human 2026-12-24 via the main session)

## Changes
- Fork `redplane/PrimeXT` `tf/p15cg8-model-instance-crash` from `tf-base-346`, PR #347, tag `tf-base-347`: the files of the architecture design plus `TACTICAL_FORCE.md`.
- `hl`: gitlink `tf-base-347`, this folder, `goal.md` / `features.md` rows. No FGD, weapon, loadout, data file, `tf_version.h`, environment variable or database change. Existing tests touched: none (a new test in an existing self-test file).

## Tests
- `tf_studio_blend_selftest` `TestInstanceHandle`: live owned slot; invalid handle; stale handle (slot gone); zeroed entity (handle 0, slot owned by another); slot without entity; negative handle; `SweepEnd` on a sparse list.

## Results
- Test build (`TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, own dist, driver `evidence/run_cg8.sh` + `drv.sh`): Ghost listen server, host = Rebel ghost with the shield on his back and the knife,
  a Special Force client `j1`, two bots; a ghost knife kill of `j1` (kill cam replay played: `TFKILLCAM client begin ... over`), then 6 map changes (de_dust2_cz <-> as_oilrig, back weapon given again after each), `quit` of both:
  no `Error`, `Mem_Free`, `double freed`, `Host_Error`, `Sys_Error` or crash line in either `engine.log` (`evidence/cg8-test-filtered.log`). `tf_studio_blend_selftest`: 35 passed, 0 failed; `tf_ghost_selftest`: 112 / 0.
- **Not reproduced on the unfixed build:** the test runs above were made with the fix in place; the unfixed build was not run to a crash. The fix removes the definite defects found by reading the code (stale / zero handles of the game DLL's
  entities, the sparse-index sweeps). If the human sees the error again, the next step is a debug build with an `ASSERT` in `DestroyInstance` for `materials` ownership.
- Real build smoke (`TF_EXPECT_KIND=game`, quiet): see `evidence/cg8-real-smoke.txt`.
