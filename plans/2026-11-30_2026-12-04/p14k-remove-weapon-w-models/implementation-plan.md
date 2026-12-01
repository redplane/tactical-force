# P14k implementation plan: remove the remaining weapon w_ models

STATUS: PLAN, waiting for the human's approval (developer, 2026-12-01). Contract: `description.txt`, `architecture-design.md` (APPROVED,
questions Q1 to Q3). Human approvals of 2026-12-01 apply: Q9 (remove the 9 self-test operands, existing-test change confirmed), Q10 (the human
deletes the 10 files from his own dist), Q11 (ammo pick-up `w_<ammo>.mdl` and the HL item models stay).

## 1. Branch / PR plan and workspace

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14k-remove-weapon-w-models` | tag `tf-base-82` | PR into fork `master`, merge, tag `tf-base-83` |
| `redplane/tactical-force` (hl) | `features/p14k-remove-weapon-w-models` | `origin/main` | gitlink -> `tf-base-83`, script, README, plan with result, evidence; PR into `main` |

Nothing unmerged to stack on. No Backport trailer. Workspace: worktree `D:\big-projects\hl-p14k` (created, fork submodule at `tf-base-82`).
Engine, both game kinds and the import script run in that worktree's own `dist\x64`. I never touch `D:\big-projects\hl` or its `dist\x64`,
record `xash3d.exe` PIDs before each launch and kill only my own. The engine submodule is never edited.

## 2. Changes

Fork (`game/primext`):
- `client/tf_weapons_selftest.cpp`: drop the weapon `"w"` operand from 9 existing checks (lines at `tf-base-82` verified):
  242 USP, 536 Colt, 579 AWP (the `sizeof( TF_WEAPON_MODEL( code, "w" )) < 64` operand); 767 FAMAS, 849 AUG, 919 AR-10, 994 MP7, 1075 P90,
  1159 Dragunov (the `!strcmp( TF_WEAPON_MODEL( code, "w" ), "models/weapons/<code>/w_<code>.mdl" )` operand). The other operands of each
  combined `Check` stay; message texts are adjusted only where they name the w_ path. The M3 has none. `TF_AMMO_MODEL` checks, the
  `TF_WEAPON_MODEL( code, prefix )` macro and the P13p "no weapon w_ model is precached" check (line 2777) stay.
- `TACTICAL_FORCE.md`: line 637 becomes "The `w_` files were removed in P14k (tf-base-83); the `"w"` macro checks are gone"; the per-weapon "installs N
  files" sentences (lines 524 M3 12, 552 Dragunov 15, 570 AUG 13 (and FAMAS if it has one), 584 P90 14, plus AR-10 and MP7 if present) get the new
  counts; the sentence on line 552 about the pack's `w_` model being p_-type is removed. I take the final counts from the script run, not from arithmetic.

hl:
- `scripts/import-dev-assets.bat`: delete the 10 weapon `w_` `:row` lines (USP, Colt, AWP, M3, FAMAS, AUG, AR-10, MP7, P90, Dragunov) and the 7 `:check`
  lines (M3, FAMAS, AUG, AR-10, MP7, P90, Dragunov); the all-or-nothing flags stay. Header: `{v,p}_<code>.mdl`, the env lines for the M3, FAMAS and AUG
  folders, the exit-code total (173 -> 163 expected) and block counts (M3 12, FAMAS 13, AUG 13, AR-10 11, MP7 13, P90 14, Dragunov 15), the same
  counts in each block comment, the Dragunov comment without `w_g3sg1.mdl`. The ammo `w_` rows stay. The script still never deletes files.
- `README.md` lines 302-304: the M3, FAMAS and AUG env rows no longer list `w_*.mdl`; FAMAS and AUG file counts 14 -> 13; any other row quoting a block count is checked.
- gitlink `game/primext` -> `tf-base-83`; this plan with a result section; evidence folder.

Not changed: `CLAUDE.md` and agent wiring (already "no w_ model"), `description.txt`, `architecture-design.md`, ammo and HL item w_ models.
Files created: none besides this plan and evidence. Database: none. Environment variables: none new (names unchanged, only descriptions).
FGD: not touched (no weapon is added).

## 3. Test cases

Existing tests touched (confirmed by the human, Q9): the 9 combined `Check`s above, each only loses its `"w"` operand; no check is deleted whole.
New tests: none in code (nothing new to assert; the P13p no-w_-precache check already covers the load side). Verification:
1. Clean x64 builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`; engine unchanged.
2. Self-tests in the test build (`tf_weapons_selftest` and the whole `tf_test_*` set the P14j plan ran): all pass, the 9 changed checks included.
3. Evidence greps (in `evidence/`): no `"w"` weapon macro operand and no `w_<weapon code>` in the fork or the script; `TF_AMMO_MODEL` and ammo
   `w_` rows still present; no `PRECACHE_MODEL` / `SET_MODEL` of a weapon w_ model.
4. Delete the 10 w_ files in the worktree dist only (after the fork PR merges), run `import-dev-assets.bat x64`: exit 0, new total printed
   (expected 163), no `w_<code>.mdl` recreated (file listing).
5. SP run (test build): `give` each of the 10 weapons, drop and pick up each (p_ model on the floor, ground row), `tf_dev_armoury` items 0, 2, 7, 9,
   10, 11, 20, 21, 25, 29; no missing-model line in the log.
6. Listen server (`+maxplayers 4`) with a second client, plus a real-build smoke run; no `Host_Error`.
7. P14f section 8 rules: log files kept, own PIDs only.

## 4. Command for the human (not run by me)

To remove the 10 files from his own install (exactly these, nothing else):

```bat
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\hk-usp\w_hk-usp.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\colt-python\w_colt-python.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\awp\w_awp.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\m3\w_m3.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\famas-g2\w_famas-g2.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\aug-a2\w_aug-a2.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\ar-10\w_ar-10.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\mp7\w_mp7.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\p90\w_p90.mdl"
del "D:\big-projects\hl\dist\x64\tactical-force\models\weapons\dragunov\w_dragunov.mdl"
```

The PR description repeats it. Old saves with a pre-P13p weaponbox or armoury show the item invisible until picked up (accepted, P13p Q10).

## 5. Open points

None blocking. Note: the architect's section 0 numbers the questions Q1 to Q3 while the coordinator's relay calls them Q9 to Q11; same content.
