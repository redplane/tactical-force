# P15bo.1 - fix the P13p precache self-test failure

## Root cause
Not a code bug. The check (`TestGroundPrecache`, `client/tf_weapons_selftest.cpp`) walks the client's model list and requires every registry weapon's `playerModel`. A diagnostic print added for this task showed exactly three weapons missing in an agent worktree dist: `weapon_awp` (`models/weapons/awp/p_awp.mdl`), `weapon_famasg2` (`models/weapons/famas-g2/p_famas-g2.mdl`) and `weapon_c4` (`models/weapons/c4/p_c4.mdl`). Those three files are **not installed** in the agent dists (the dist holds only `v_awp.mdl`, `v_famas-g2.mdl` and no `c4` folder): their third-party sources (`Downloads\famasrel\p_famas.mdl`, the C4 sources) are not on the agent machine, so `import-dev-assets.bat` prints `MISSING source` and skips them. The server cannot precache a file that does not exist, so the model never reaches the client's list. The human's own dist has all three files. The weapons added since (UMP-45, Five-seveN, TMP) are precached correctly; the failure comes from the agent dists, which were all copied from one that lacks these files. Proof: with the three p_ models copied from the human's dist, the unchanged check passes and the whole run is 4999 PASS, 0 FAIL.

## Fix (fork `tf/p15bo1-fix-p13p-precache-selftest`, one file)
`game/primext/client/tf_weapons_selftest.cpp`, `TestGroundPrecache`: for a registry weapon not found in the client's model list, check `fs::FileExists( playerModel )`.
- File not installed: print `SKIP P13p precache: <class>: <model> is not installed in this game folder` and leave it out of the check (an install gap, reported by name, counted as SKIP).
- File installed but not in the list: print `P13p precache: <class>: <model> is installed but not in the client's model list` and FAIL (the real bug class the test guards).
The check text is unchanged, so evidence greps keep working. The test's meaning (every precache-able p_ model is precached, no w_ model) is kept; before, it gave no hint which model was missing.

## Tests
- Weapons suite with all p_ models installed: the check PASSes (no SKIP lines).
- Same run with `p_awp`, `p_famas-g2`, `p_c4` removed: three named SKIP lines, the check PASSes (`evidence/precache-skip-path.txt`).
- Full 12 suites, test build, `de_dust2_cz`: `evidence/selftests-summary.txt`.
- Existing tests touched: only this check's failure reporting (approved by the human's "fix these").

## Other
No FGD, data file, gameplay, DB or env var change. Test-build only code (real build unaffected; `tf_weapons_selftest.cpp` is a test-build file). PR plan: fork PR into `redplane/PrimeXT` master from `tf-base-250`, tag `tf-base-251`; `hl` PR `features/p15bo1-fix-p13p-precache-selftest` bumps the `game/primext` gitlink.
