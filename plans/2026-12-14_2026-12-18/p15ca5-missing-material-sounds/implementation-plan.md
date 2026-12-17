# P15ca.5 implementation plan

Re-check (2026-12-17): `C:\Games\Counter-Strike Condition Zero` holds no `pstep*` or `concrete4*` file (its cstrike\sound has ambience, de_torn, events, hostage, items, misc, music, plats, player, radio, storm, weapons). The design (remap onto existing sounds) is followed; no import.

Approved in advance by the human (hands-off batch); implemented without a stop.

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15ca5-missing-material-sounds` from `tf-base-270` (PR into `master`, tag next free `tf-base-N`):
- `game_dir/scripts/materials.def`: default impacts concrete1-3, default and wood steps `player/pl_step1-4.wav`, comment line.
- `game_shared/material.cpp`: fallback material -> concrete1-3 and `pl_step1-4`; accessors `COM_MatdefCount`, `COM_MatdefAt`.
- `game_shared/material.h`: declares them and `COM_CreateDefaultMatdef`.
- `client/tf_material_selftest.cpp` (new, test build): `tf_material_selftest`; `client/CMakeLists.txt`, `client/hud_spread_debug.cpp` (registration).
- `TACTICAL_FORCE.md`: one section.
hl `features/p15ca5-missing-material-sounds`: gitlink bump, `README.md` (one line), this folder, `evidence/`.
No FGD, weapon, catalogue, version, import-script change.

## Tests
`tf_material_selftest` (test build): table loaded; per material every impact/step sound found via `COM_LoadFile`; fallback material; no `materials/pstep_`, `debris/concrete4`, `pl_beton`; default/wood steps are pl_step1-4 (4 entries), default impacts concrete1-3. Red on the base build. Existing tests touched: none.

## Evidence
Test build in own worktree dist, SP and MP map loads: `engine.log` has no "Could not load sound"; real-build smoke run via `scripts\smoke-map.bat`. TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1.

## Database / env vars
None.
