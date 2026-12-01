# P14k — remove the remaining weapon w_ models: architecture design

- **Task:** P14k (`plans/2026-11-30_2026-12-04/p14k-remove-weapon-w-models/`). Feature ID: none (suggested F14.11). `description.txt` is
  an architect DRAFT (approved as a process by the human on 2026-12-01). The P13p follow-up (P13p design Q4).
- **Depends on:** P13p (`tf-base-66`: no code loads a weapon w_ model). Fork branch `tf/p14k-remove-weapon-w-models` from `tf-base-82`
  (P14j), tag `tf-base-83`. hl branch `features/p14k-remove-weapon-w-models` (import script, README, plan, gitlink).
- **Status:** **APPROVED by the human on 2026-12-01, READY for the developer**. The existing-test change (section 7.2) and the dev-install deletion
  (section 4.3) were **confirmed by the human on 2026-12-01** (Q1, Q2), so the task is no longer blocked.
- **Author:** architect agent, 2026-12-01. No production code. Sources: `scripts/import-dev-assets.bat` (main, 2026-12-01), fork
  `tf-base-79` (`grep` of `w_*.mdl`, `TF_WEAPON_MODEL( ..., "w" )`), `README.md`, `game/primext/TACTICAL_FORCE.md`, P13p design Q3, Q4, Q10.

## 0. Questions

| # | Question | Answer |
|---|---|---|
| Q1 | Remove the 9 existing self-test checks that assert a weapon w_ path? | **[human 2026-12-01] Yes** (confirmed). |
| Q2 | Delete the 10 w_ files from the human's `dist\x64`? | **[human] Yes, by the human**, with the command this task prints (section 4.3). Agents never touch that folder. |
| Q3 | Ammo pick-up `models/ammo/<ammo>/w_<ammo>.mdl`? | **[human, default] They stay** (P13p Q3: not weapon models). |

## 1. Goal

The import script, the self-tests, the docs and the dev installs hold no weapon `w_` model; a weapon is a v_ and a p_ model only.

## 2. Findings (2026-12-01)

- **Fork code:** no `PRECACHE_MODEL` or `SET_MODEL` of a weapon `w_` model (P13p). The only weapon `w_` references are 9 operands in
  `client/tf_weapons_selftest.cpp`: lines 242 (USP), 536 (Colt), 579 (AWP) assert `sizeof( TF_WEAPON_MODEL( code, "w" )) < 64` inside a
  combined `Check`; lines 767 (FAMAS), 849 (AUG), 919 (AR-10), 994 (MP7), 1075 (P90), 1159 (Dragunov) assert
  `!strcmp( TF_WEAPON_MODEL( code, "w" ), "models/weapons/<code>/w_<code>.mdl" )` inside a combined `Check`. The M3 has none.
  The generic macro `TF_WEAPON_MODEL( code, prefix )` stays (it builds the v_ and p_ paths).
- **Other `w_` in the fork, out of scope:** the ammo pick-up macro `TF_AMMO_MODEL` (`models/ammo/<ammo>/w_<ammo>.mdl`) and its checks; the
  Half-Life items (`item_airtank` `w_oxygen`, `item_antidote`, `item_healthkit` `w_medkit`, `item_longjump`, `item_security`,
  `monster_snark` `w_squeak`, `ggrenade` `w_grenade`).
- **Import script** (`scripts\import-dev-assets.bat`): 10 weapon `w_` copy rows (lines 71 USP, 95 Colt, 115 AWP, 171 M3, 217 FAMAS, 258 AUG,
  297 AR-10, 336 MP7, 377 P90, 422 Dragunov) and 7 hash checks in the all-or-nothing blocks (lines 157 M3, 202 FAMAS, 243 AUG, 284 AR-10, 321
  MP7, 361 P90, 405 Dragunov). The header names `{v,p,w}_<code>.mdl` (line 4) and the folder contents of the M3, FAMAS and AUG downloads
  (lines 12, 17, 18), and the exit-code line counts 173 files and the block sizes M3 13, FAMAS 14, AUG 14, AR-10 12, MP7 14, P90 15,
  Dragunov 16; block comments repeat the counts ("all 16 sources ..."), and the Dragunov comment (line 400) talks about `w_g3sg1.mdl`.
- **Docs:** `README.md` lines 302-304 (env rows naming `w_m3.mdl`, `w_famas.mdl`, `w_aug.mdl` as folder contents); `TACTICAL_FORCE.md` line 637
  ("The w_ files stay on the dev installs ... a follow-up task") and the per-weapon "installs N files" sentences (for example line 552,
  Dragunov 16). `CLAUDE.md` and the agent wiring already say "no w_ model" and stay.
- **Dev installs:** each has 10 files `models\weapons\<code>\w_<code>.mdl`.
- **Old single-player saves** holding a weaponbox or armoury with a `w_` model (made before P13p): after the files are deleted, such an
  item is invisible until picked up (accepted in P13p Q10).

## 3. Database / API / environment

None. The env var names in `import-dev-assets.bat` and the README do not change, only their descriptions.

## 4. Design

### 4.1 Import script (hl)

- Delete the 10 `w_` `:row` lines and the 7 `:check` lines. Nothing else in a block changes (the all-or-nothing flags stay).
- Update the header: line 4 `{v,p}_<code>.mdl`; the env lines 12, 17, 18 name only the files the script reads; the exit-code line's total
  (173 -> 163) and the block counts (M3 12, FAMAS 13, AUG 13, AR-10 11, MP7 13, P90 14, Dragunov 15), and the same counts in each block
  comment; the Dragunov comment no longer mentions `w_g3sg1.mdl`. The developer recounts the total by running the script into its worktree
  dist and uses the printed count, not this arithmetic.
- The script never deletes files (unchanged rule).

### 4.2 Fork

- `client/tf_weapons_selftest.cpp`: remove the `"w"` operand from the 9 checks (section 7.2) and update each check's message text.
- `TACTICAL_FORCE.md`: line 637 becomes "The `w_` files were removed in P14k"; the per-weapon install counts are updated.

### 4.3 The human's dev install (printed in the plan and the PR, run by the human only)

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

The developer deletes the same 10 files only in its own worktree dist, after the fork PR is merged, and records it in the evidence.

## 5. Contract

No new types or signatures. The asset convention is unchanged: `TF_WEAPON_MODEL( code, "v" | "p" )`.

## 6. Files to create / change

- Fork (`tf/p14k-remove-weapon-w-models` from `tf-base-82`): `client/tf_weapons_selftest.cpp`, `TACTICAL_FORCE.md`.
- hl (`features/p14k-remove-weapon-w-models`): `scripts/import-dev-assets.bat`, `README.md` (lines 302-304), gitlink `tf-base-83`, plan,
  evidence.

## 7. Tests

### 7.1 New checks

None in code. Evidence `grep` (in the plan): no `"w"` weapon model path and no `w_<code>` of a weapon code in the fork or the import script;
the ammo `w_` rows remain.

### 7.2 Existing tests that must change (confirmed by the human on 2026-12-01, Q1)

| # | Test (`client/tf_weapons_selftest.cpp`) | Change |
|---|---|---|
| 1 | line 242 (USP asset path sizes) | drop the `"w"` `sizeof` operand |
| 2 | line 536 (Colt) | drop the `"w"` `sizeof` operand |
| 3 | line 579 (AWP) | drop the `"w"` `sizeof` operand |
| 4 | line 767 (FAMAS) | drop the `w_famas-g2` `strcmp` operand |
| 5 | line 849 (AUG) | drop the `w_aug-a2` operand |
| 6 | line 919 (AR-10) | drop the `w_ar-10` operand |
| 7 | line 994 (MP7) | drop the `w_mp7` operand |
| 8 | line 1075 (P90) | drop the `w_p90` operand |
| 9 | line 1159 (Dragunov) | drop the `w_dragunov` operand |

(Line numbers at `tf-base-79`; P14i and P14j do not touch this file, so they should still match at `tf-base-82`.)

### 7.3 Runs (test build, own worktree dist)

1. `import-dev-assets.bat x64` into the worktree dist after deleting its 10 `w_` files: exit 0, the new total, no `w_<code>.mdl` recreated.
2. SP: `give` each of the 10 weapons, drop it, pick it up; every one lies as its p_ model (ground row); `tf_dev_armoury` for items 0, 2, 7, 9,
   10, 11, 20, 21, 25, 29. No missing-model line in the console.
3. Listen server with a second client; real-build smoke run; no `Host_Error`.

## 8. Developer handoff

P14f section 8 rules apply. Never touch `D:\big-projects\hl\dist\x64`; the human runs section 4.3.

## 9. Done when

The self-tests pass with the 9 changed checks; clean x64 builds of both kinds; the runs of 7.3 logged; no `Host_Error`; fork PR merged and
tagged `tf-base-83`; the hl PR (script, README, gitlink) merged; the plan and PR print the section 4.3 command for the human.
