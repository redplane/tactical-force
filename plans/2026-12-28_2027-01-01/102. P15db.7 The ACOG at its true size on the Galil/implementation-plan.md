# 102b implementation plan - P15db.7 the ACOG at its true size on the Galil

Approval: the human approved the designer's preview (2027-01-02, "Looks ok, bring it to game, then send me the video"); run to the end. Part 102a (the designer's `build_galil\v_galil.mdl` and `p_galil.mdl`, bone `scope_mount` on the rail top, attachment 6) is done.

## Changes
- `scripts\import-dev-assets.bat`: the two Galil `TF_REBUILT_DIR` rows removed (the plain `call :skin galil` installs the designer's models); comments updated; the p_ MP7 row stays.
- `scripts\assets\p15db4_mount_bones.py`: the Galil part removed; the p_ MP7 binary insert stays (CLI: `--work`, `--mp7`).
- `content\tactical-force\data\weapons\weapon_galil.json`: `mounts.scope.view.origin` [0, 0, -1.5] -> [0, 0, 0] (`player` stays zero); a nudge of at most 0.3 u / 3 degrees only if a screenshot needs it.
- `game\primext\client\tf_weapon_attach_selftest.cpp`: `TestAttachRowsAreNudges`, `TestAttachSeatInstalled` (fork branch `tf/p15db7-galil-acog-seat` from `tf-base-508`, tag `tf-base-509`).
- `game\primext\TACTICAL_FORCE.md`: the seat rule line.
- hl PR `features/p15db7-galil-acog-seat`: the above plus the gitlink bump, this folder (plan, evidence). No FGD change (no new weapon).
- Not changed: CLAUDE.md, the agents' wiring blocks, `designer.md` (wording proposed to the human, AC9).

## Tests
- `TestAttachRowsAreNudges` (six guns: view and player rows within 0.3 u / 3 degrees; fails before the Galil row change).
- `TestAttachSeatInstalled` (each installed v_ and p_ of the six guns: `scope_mount` bone with unit orthogonal axes; the gun's top under the ACOG footprint within 0.15 u of the row's seat; SKIP when models are missing).
- Existing tests unchanged; `tf_attach_selftest` 0 failed. Clean x64 test and real builds, one real-build smoke (`scripts\smoke-map.bat`).

## Existing tests touched: none. Database impact: none. New environment variables: none (`TF_REBUILT_DIR` stays for the p_ MP7).

## Evidence (test build, scratch `TF_LOADOUT_DIR`, 1600x900, no mouse capture, private worktree dist): screenshots first person idle / reload, third person right side and behind-right, back, floor, beside the M4A1, SG 552 and MP7; zoom SP + MP; the video clip under `.tools`.
