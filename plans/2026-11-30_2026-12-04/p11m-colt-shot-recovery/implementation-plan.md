# P11m - Implementation plan: Colt Python per-shot spread penalty and recovery

Authority: `description.txt` and `architecture-design.md` (final; OQ-M1..M4 at their defaults). The human asked for no stops.

## 1. Changes (fork `tf/p11m-colt-shot-recovery` from `tf-base-20`, tag `tf-base-21`)
- `game_shared/weapons/colt_python.h`: four constants (ACC_MAX 0.875, ACC_MIN 0.625, RECOVERY_RATE 0.5, RECOVERY_TIME 1.0), `COLTPYTHON_CONE` comment (rest cone);
- `game_shared/weapons/tf_accuracy.cpp`: `kColtPython` becomes a `Pistol` profile with base = cone / 0.125 (the only block touched; `static_assert` pins the exact rest cone and compiles under MSVC); `tf_accuracy.h`: one documentation line; `colt_python.cpp`: a comment;
- `client/tf_accuracy_selftest.cpp`: `TestColtPython` rewritten (the three P11i assertions replaced; `TestUSP` untouched); `client/crosshair_selftest.cpp`: `TestColtPythonGap`; `TACTICAL_FORCE.md`.
`hl`: gitlink to `tf-base-21`, this folder (docs, plan, evidence), the `features.md` change.

## 2. Tests
Self-tests: Colt kind and numbers, exact rest in every tier, 1x/2x/3x/3x/cap burst, recovery after 1 and 3 shots (exact at the end), first shot after recovery exact, partial recovery, fast fire while moving capped, movement off, frame-rate independence (23/45/108/750 steps within 0.0001), prediction round trip, constants; crosshair gaps 6.79 / 9.59 / 12.38 from the profile, increasing, below 15.
Smoke E1-E8 (see evidence). Screenshots stay in git-ignored `dist\x64\tactical-force\scrshots`.

## 3. Deviations
- E3/E4 were paced at about 0.8 s (60 fps frame waits) because the weapon cycle is 0.75 s; the pass criterion is the formula check on each logged acc and age, as the design says (R3).
- With `cl_lw 0` the client prints no `TFSPREAD` line (as for the USP); the crosshair's `TFCROSS shot ... last_spread` lines (the message path) were compared with the server's `TFSPREAD`.
- E2-E8 evidence for single-player is a summary copied from the run output (the engine log was overwritten by the next run).

## 4. Database / env
None.
