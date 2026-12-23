# P15cg.6 - implementation plan (bug fix, approved by the human 2026-12-24 via the main session)

## Changes
- Fork `redplane/PrimeXT` branch `tf/p15cg6-shield-ghost-invisible` from `tf-base-344`, PR #345, tag `tf-base-345`:
  `game_dir/glsl/forward/light_studio_fp.glsl` (scale the light pass by `u_RenderColor.a`), `client/tf_back_weapon_draw.cpp` (test-build `TFBACK ent` log), `TACTICAL_FORCE.md`.
- `hl` branch `features/p15cg6-shield-ghost-invisible`: gitlink to `tf-base-345`, this folder, `goal.md` / `features.md` rows.
- No FGD, weapon, data-file, loadout, environment variable or database change. Existing tests touched: none.

## Tests
- No pure code is involved (a shader line); the evidence is the two-client run below. Existing self-tests unchanged.

## Results (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, own dist, de_dust2_cz, `scripts\run.bat`; driver `evidence/run_cg6.sh` + `drv.sh`)
- Reproduced: `evidence/run-before-j1.log` (`TFBACK ent ... renderamt=13`, rendermode 2: the server and the entity are right) and `shots/before-shield-lit-walk.jpg`
  (Special Force view, ghost walking, shield on his back, dynamic light: the plate and its window clearly visible, the body at 5 %).
- Fixed: `evidence/run-after-j1.log`, `shots/after-shield-lit-walk.jpg` (same scene and frame: only a faint trace of the plate), `shots/after-full-walk.jpg`.
- Still ghost (not sent): no entity and no shield in the shot; no-light scenes: shield on the back, shield in hand and knife-only ghosts look alike (5 %).
- Limits: the Rebel teammate view and the ghost's own view model were not re-shot (the code path is the same entity state, P15cg.2 / P15cg.3, unchanged); real-build smoke run: see the P15cg.8 section (one real build and smoke for the three bug fixes).
