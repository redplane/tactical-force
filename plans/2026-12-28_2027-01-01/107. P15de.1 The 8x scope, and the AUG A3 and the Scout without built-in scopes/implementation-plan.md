# Implementation plan - 107. P15de.1 The 8x scope, and the AUG A3 and the Scout without built-in scopes

Status: approved with the goal (the human, relayed 2027-01-02: "I care about the final result, so do the work"; no stop at the gates).
Design: `architecture-design.md`. Goal: `../scope-attachments-p15de/goal.md`.

## Branch / PR plan
- PrimeXT: `tf/p15de1-8x-scope` from `tf-base-514`, PR into the fork's `master`, merge (merge commit) once the self-tests pass, tag `tf-base-515`.
- hl: `features/p15de1-8x-scope` from `main`: data files, `scripts/import-dev-assets.bat`, the plans (goal, features, this folder, evidence),
  the `game/primext` gitlink at the merged tag. PR into `main`, merge.
- Built in the main checkout (the human asked that `dist\x64` end with the new real build and models); the test build is installed only while
  the evidence runs, then `scripts\build-game.bat` (real) is run last. `TF_LOADOUT_DIR` = `.tools\p15de\loadout` for every run.

## Changes
PrimeXT: exactly the files of the design's "Files to create/change" (attachment table, scope rows, scoped base class, AWP / Scout / AUG,
fit rows with scale, the mounts parser, the pool, the client drawing and renderer, the server precache and test stage, the tests, `TACTICAL_FORCE.md`).
hl: 9 weapon data files (`mounts.scope.acog` / `.8x` with scale), `scripts/import-dev-assets.bat` (8x rows; HK USP addon model rows removed,
totals 512), plans. No FGD change (no new weapon), no catalogue / ammo / ballistics / armour rows (no new weapon), no `tf_version.h`.

## Test cases
As listed in the design ("Tests to define" and the table of existing tests that change). Run after the test build in SP on `de_dust2_cz`:
`tf_attach_selftest`, `tf_scope_selftest`, `tf_accuracy_selftest`, `tf_weapons_selftest`, `tf_crosshair_selftest`, `tf_trigger_selftest`,
`tf_killcam_selftest`, `tf_player_anim_selftest`, `tf_weapon_anim_selftest`, `tf_bot_selftest`, `tf_loadout_selftest`, `tf_gungame_selftest`,
`tf_npc_selftest`, `tf_viewmodel_style_selftest`.

## Evidence
SP and MP (listen server + bots), screenshots under the git-ignored `.tools\p15de\evidence\`, log excerpts in `evidence/` of this folder:
bare AUG A3 and Scout (right button, crosshair), each with the ACOG and the 8x (zoom FOV, overlay, first and third person), the 8x on the M4A1 and
the AWP, the Variants / Create page, pool n=18, a Gun game roll, a real-build smoke. A video clip (the coordinator's extra request) after the
evidence passes.

## Database / environment
None.

## Result (developer, 2027-01-02)

- PrimeXT #516 merged, tag `tf-base-515`; hl `features/p15de1-8x-scope` (data files, import script, plans, gitlink).
- Tests: see `evidence.md` (all green but the pre-existing MP7 p_ seat check). Existing tests changed as listed in the design (the rule changed).
- Decisions not in the goal: the fit schema is per optic with a `scale`; the ACOG is drawn at its true size on the Scout (scale 2.2 / 1.19: the Scout models are twice the common scale), the 8x at its true size on the smaller guns; the Scout back row re-fitted for its scope-less p_ model; the back / ground row savers write 3 decimals so they no longer round a mount row's scale.
