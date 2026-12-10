# P15ay.4 implementation plan

Branches: fork `tf/p15ay4-galil-semi` from `tf-base-198`, PR into `master`, tag `tf-base-199`; hl `features/p15ay4-galil-semi` from main with the gitlink bump.

## Changes
- Fork: `game_shared/weapons/galil.h` (mode macro + comments), `galil.cpp` / `tf_accuracy.cpp` (comments), `client/tf_trigger_selftest.cpp`, `client/tf_weapons_selftest.cpp`, `TACTICAL_FORCE.md`.
- hl: `README.md`, `features.md` (F15ay.4), this folder, `game/primext` gitlink.
- FGD, catalogue, data rows, import script: unchanged (no new weapon).

## Test cases
- Changed (they pinned the old rule, as the human's request supersedes it): `TestModeTable` Galil row (Semi|Full-Auto, default Full-Auto, no burst), `TestGalilContext`
  (modes mask, SetMode accepts Semi / Full-Auto and refuses Burst / 0 / 3, T cycle Full-Auto -> Semi -> Full-Auto, armoury gives Full-Auto), `TestGalil` registry row.
- New: `TestGalilSemiMode` (shared `SemiModeChecks`: born in Full-Auto, SetMode, T cycle, armoury, save state, switch only when idle, Semi held = 1 round, release + press = next,
  empty = one dry click, fast clicking never under the cycle, one sustained drop per click, slow clicks recover, moving pauses recovery).
- Runs: self-tests green on the test build; SP and MP log runs (T toggles, one round per pull in Semi, HUD screenshot of each mode); real-build smoke.

## Database impact / env vars: none.
