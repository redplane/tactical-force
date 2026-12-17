# P15ca.5: no more missing material sounds: architecture design

- **Task:** P15ca.5 (`plans/2026-12-14_2026-12-18/p15ca5-missing-material-sounds/`). Feature: F15ca.5.
- **Depends on:** none open.
- **Branches:** fork `tf/p15ca5-missing-material-sounds`, hl `features/p15ca5-missing-material-sounds`. Stack position 6th (`tf-base-276`), see `../p15ca-execution.md`.
- **Status: READY.** The human's named source does not hold the files; the design replaces the references instead of importing (O1, not blocking).
- **Author:** architect agent, 2026-12-17. No production code.

## 1. Goal

Every sound the material table names exists in a normal install, so no "Could not load sound" line appears and default / wood surfaces have footsteps.

## 2. Why the game asks for them (read 2026-12-17)

- `game/primext/game_dir/scripts/materials.def` is PrimeXT's sample table, copied into every install by `scripts\build-game.bat:54` (`scripts` folder; our `content\tactical-force` is copied after it and has no `scripts\materials.def`, only `tf_dev.mat`). Its `"default"` material (lines 3-9) has `impact_sound` `debris/concrete1..4.wav` and `step_sound` `materials/pstep_1..6.wav`; `"wood"` (19-25) has the same `pstep` list.
- `COM_InitMatdef` (`game_shared/material.cpp:168`) loads the table; `COM_PrecacheMaterialsSounds` (`material.cpp:146-158`, called from `server/world.cpp:749`) precaches every impact and step sound of every material at map load -> the engine logs `Could not load sound` for each missing file.
- They are played: `game_shared/playermove.cpp:250-256` plays `pMaterial->step_sounds[irand]` for any surface without a special step type (the "default" material is the most common surface), so footsteps on default and wood surfaces are silent today; bullet impacts pick one of the `impact_sounds`.
- The built-in fallback `COM_CreateDefaultMatdef` (`material.cpp:46-65`) names `debris/concrete4.wav` and `player/pl_beton1..4.wav` (Paranoia names): `pl_beton` does not exist either.
- Where the files exist: **nowhere**. Not in `C:\Games\Counter-Strike Condition Zero\cstrike\sound` (no `materials\` or `debris\` folder at all), not in its `valve\sound\debris` (concrete1-3 only), not in `D:\Games\valve\sound\debris` (concrete1-3), not in the Downloads folder or `D:\big-projects\tactical-force`. Half-Life and Counter-Strike ship `debris/concrete1-3.wav` only, and `pstep_*` / `pl_beton*` are PrimeXT / Paranoia mod sounds. So **the import cannot cover them** (O1).
- Every other sound of the table exists in the HL base folder (`D:\Games\valve\sound`: `debris/metal1-6, wood1-4, glass1-4, flesh1-3,5-7`, `player/pl_metal1-4, pl_tile1-5, pl_dirt1-4, pl_slosh1-4, pl_step1-4`, checked 2026-12-17), and the clean-up tool keeps what `materials.def` names (`scripts/assets/hl_unused_assets.py:388` scans it; `hl-asset-scope.txt:140` covers `sound/debris/*.wav`).

## 3. Decisions

| # | Decision |
|---|---|
| D1 | `game_dir/scripts/materials.def` (fork): `"default"` `impact_sound` -> `"debris/concrete1.wav" "debris/concrete2.wav" "debris/concrete3.wav"`; `"default"` and `"wood"` `step_sound` -> `"player/pl_step1.wav" "player/pl_step2.wav" "player/pl_step3.wav" "player/pl_step4.wav"` (the Counter-Strike / Half-Life concrete footsteps; CS has no wood footsteps, it walks wood as concrete). A comment line above `"default"`: `// P15ca.5: only sounds that Half-Life / Counter-Strike ship (pstep_* and concrete4 never existed in our installs)`. Every other entry is unchanged. |
| D2 | `COM_CreateDefaultMatdef` (`material.cpp`): impact `debris/concrete1-3.wav` (three entries, the fourth slot left null), steps `player/pl_step1-4.wav`. |
| D3 | The fix lives in the fork (the table is PrimeXT data in `game_dir`, copied by the build), not as an override in `content\tactical-force\scripts\` (one file, no shadowing). |
| D4 | `playermove.cpp:253` clamps `irand` with `pmove->chtexturetype - 1`; with four sounds per list nothing changes; the developer confirms no list is shorter than the index the code can pick (log one footstep per material in the evidence). |
| D5 | No `scripts\import-dev-assets.bat` change: the sounds come from the HL base folder the engine mounts read-only (`run.bat -rodir %HL_ROOT%`). README gets one line in the dev-install section: the material sounds come from the Half-Life base folder; the clean-up tool keeps them because `materials.def` names them. |

## 4. Contract

No new type or function besides the self-test.

## 5. Database / API / Environment variables

None.

## 6. Files to create / change

Fork: `game_dir/scripts/materials.def`, `game_shared/material.cpp`, a client self-test (7.1), `TACTICAL_FORCE.md` (one line).
hl: gitlink, `README.md` (D5), this folder, `evidence/`.

## 7. Tests

### 7.1 New
- **`TestMaterialSoundsInstalled`** (test build, client): for every material in the loaded table (`com_matdef[0 .. com_matcount)`, shared code also compiled into the client) and for the fallback `COM_CreateDefaultMatdef()`, every non-null `impact_sounds[i]` and `step_sounds[i]` is found as `sound/<name>` through the engine file system (`gEngfuncs.COM_LoadFile( path, 5, &len )` then `COM_FreeFile`, or the client's existing "file exists" helper if one is used by other self-tests). Message names the missing file. It also asserts no entry names `materials/pstep_` or `debris/concrete4` (regression pin). Host it in an existing suite that already checks installed assets (for example the suite that holds `TestWeaponDataFiles`) or a new `client/tf_material_selftest.cpp` registered like `tf_viewmodel_style_selftest.cpp` (`TF_..._RegisterSelfTest` + a `tf_test_*`/`*_selftest` command). If `com_matdef` is not loaded on the client, the test loads `scripts/materials.def` itself with the same parser (`COM_InitMatdef`).
- The test fails on the base build (pstep / concrete4 missing).

### 7.2 Existing tests that must change
None.

### 7.3 Evidence (test build, own worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)
- Before / after `engine.log` of a map load in SP (`de_dust2_cz`) and MP: before, the seven `Could not load sound` lines; after, none for any material sound (grep `Could not load sound` and list what remains, if anything, with its cause).
- SP and MP: walk and run on a default-material floor and a wood floor (`developer 1` shows the played step names, or `s_show 1` in the test build): `player/pl_step*` plays; shoot a default-material wall: `debris/concrete1-3`.
- Self-test green (and red on the base build, recorded).
- Real-build smoke: quiet `engine.log` has no `Could not load sound` for material sounds.

## 8. Done when

No missing material sound in SP and MP, default and wood footsteps audible, the regression self-test passes, both builds succeed, evidence in `evidence/`.

## 9. Open points

| # | Question | Default |
|---|---|---|
| O1 | The files do not exist in the CZ install (or anywhere on this PC). If you want the PrimeXT / Paranoia `pstep` footsteps specifically, name a folder that holds them and a follow-up imports them; otherwise default and wood surfaces use the CS concrete footsteps. | **Use the CS / HL sounds (D1)** |
