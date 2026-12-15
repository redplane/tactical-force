# P15bk.1 implementation plan: CSDM spawn point files in team deathmatch and free-for-all

Developer agent, 2026-12-16. Phase 1 (plan only). Contract: `architecture-design.md` (approved by the human 2026-12-16, point limit 128) and `description.txt`. Section numbers (D1-D14, 3.x, 7.x, 8) refer to the design.

## 1. Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15bk1-csdm-spawn-files` from tag `tf-base-244` (latest today). PR into `master`, merge, tag `tf-base-246` (245 was taken meanwhile by P15bi.1).
- hl: branch `features/p15bk1-csdm-spawn-files` from `main`, in its own worktree with its own `dist` (never the human's `dist\x64`). Holds: the `game/primext` gitlink bump to `tf-base-246`, `scripts/import-dev-assets.bat`, this plan, the committed planning files (`description.txt`, `architecture-design.md`, the `features.md` change already in the working tree) and `evidence/`.
- Nothing from the CSDM download is committed in either repo (checked with `git status` and `git ls-files '*.spawns.cfg'` before each push).

## 2. Changes

### Fork `game/primext`

| File | Change |
|---|---|
| `game_shared/tf_spawn_file.h`, `.cpp` | new, pure (no engine calls): constants, `Point`, `ParseStats`, `LineError`, `Parse`, `FileName`, `ModeUsesFile`, `TeamAllows`, `NormalizeAngle`, `ViewFor`/`SpawnView`, `Decide`, `ReasonName`, `LineErrorName` (3.1). Parser is bounded: takes (text, length), never reads past `length`, no `strtod` on unterminated text (own token copy into a 32-char buffer), whole-token numeric check, rejects nan/inf. |
| `server/tf_spawn_file_server.h`, `.cpp` | new: `CTfSpawnFilePoint` + `LINK_ENTITY_TO_CLASS( tf_spawnfile_point )`, `CheckPoint` (D7), `OnLevelStart`, `LoadText`, `Clear`, `Active`, `Count`, `Pick` (D11-D13, reuses `tf_ffa_rules::PickSpawn`), `IsFilePoint`, `ApplySpawnView`, `TFSPAWNFILE` log lines (3.5, both builds), and under `#ifdef TF_DEV_TESTS`: `tf_test_spawnfile`, `tf_dev_spawnfile_load`, `tf_dev_spawnfile_list`, `RegisterCommands`. File read via `g_engfuncs.pfnLoadFileForMe` / `pfnFreeFile`. |
| `server/CMakeLists.txt` | add `game_shared/tf_spawn_file.cpp`, `server/tf_spawn_file_server.cpp` (beside `tf_ffa_rules.cpp`, line ~106) |
| `client/CMakeLists.txt` | add `game_shared/tf_spawn_file.cpp` (beside `tf_ffa_rules.cpp`, line ~143) |
| `server/client.cpp` | after `Mode()->OnLevelStart()` in `ServerActivate`: `tf_spawn_file_server::OnLevelStart( Kind(), IsMultiplayer() != FALSE )` |
| `server/gamerules/gamerules.cpp` | `CGameRules::GetPlayerSpawnSpot`: file-point branch calling `ApplySpawnView` instead of the two angle lines; map spots unchanged |
| `server/gamerules/tf_ffa_mode.cpp` | `GetPlayerSpawnSpot`: `Pick( pl, false )` first, else existing `PickSpot` (unchanged) |
| `server/gamerules/tf_tdm_mode.cpp` | new `GetPlayerSpawnSpot` override: team assigned and `Pick( pl, true )` non-null -> use it; else `CTeamModeBase::GetPlayerSpawnSpot`; `RegisterCommands()` call beside `tf_test_tdm` (confirm exact place when coding) |
| `client/tf_mode_selftest.cpp` | the pure cases of 7.1 |
| `TACTICAL_FORCE.md` | new subsection "Spawn point files (P15bk.1)" under "Game modes (P15b)" (3.7) |

### hl

- `scripts/import-dev-assets.bat`: header line, `rem Env` entry `TF_CSDM_SPAWNS_DIR` with default, exit-code comment 352 -> 353 and the unpinned-bulk note, pinned row `de_dust2_cz.spawns.cfg` (SHA-256 `8960de46...a6b4` from the design; I re-verify the hash against the source file before writing it), new subroutine `:csdmspawns` (3.6: only `*.spawns.cfg`, <= 65536 bytes, plain `copy` without `/y`, kept/copied/skipped counters, `MISSING source` handling, writes only to `%DST%\maps\`).
- gitlink bump `game/primext`.
- No FGD, weapon, loadout, ballistics, back-weapon, ground-row, asset-data or `tf_version.h` change. Not a weapon task, so the weapon-checklist items do not apply.

## 3. Database / environment variables

- Database: none (no diagram).
- New environment variable `TF_CSDM_SPAWNS_DIR` (optional, default `%USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm`), read only by the import script. Documented in the script's `rem Env` list; the repo `README.md` has no import-env table today, so I add one row to whichever environment table `README.md` holds for `TF_*` variables, or create a short "Environment Variables" section if none exists (to confirm when coding).

## 4. Test cases

### 4.1 Pure, `client/tf_mode_selftest.cpp` (test build), exactly as design 7.1

`TestSpawnFileName`, `TestSpawnFileModes`, `TestSpawnFileParse`, `TestSpawnFileDecide`, `TestSpawnFileTeam`, `TestSpawnFileAngles`. Every branch of `Parse` (comment kinds, BOM, CRLF/LF, 6 vs 10 columns, each `LineError`, the 4-bad-lines log limit, the 128 cap, `maxOut`, length-bounded text), `FileName`, `Decide` (each `Reason`, priority order), `TeamAllows`, `NormalizeAngle`, `ViewFor` (view vs body, pitch clamp, roll, disagree). Synthetic numbers only, no CSDM data in source.

### 4.2 Live, `tf_test_spawnfile` (test build, server)

All 15 cases of design 7.2 (`mode gate`, `sp uses no file`, `points match the load`, `picks are file points`, `the spawn places the player`, `view pitch from the file`, `map spots keep the level view`, `world checks`, `occupied point skipped`, `all occupied -> map spawn`, `team filter`, `team fallback`, `invalid text falls back`, `off modes keep map spawns`, `restored`), with SKIP where the case does not apply. Run in TDM, FFA, elimination and SP.

### 4.3 Branch coverage notes

`CheckPoint` branches (ok / lifted / solid / no-floor) and `Pick` (unassigned, team fallback, full, free) are exercised by the live cases above. The `pfnLoadFileForMe` null / oversize paths are exercised by `tf_dev_spawnfile_load` in the evidence run (missing file, scratch bad file). The one branch not unit-testable is a file over 64 KiB through the engine loader; it is covered through `Decide( ..., bytes > kMaxFileBytes )` in 4.1 and one scratch 70 KB file in the evidence run.

## 5. Existing tests touched

None changed. Re-run and kept green: `tf_mode_selftest` (old cases), `tf_test_tdm`, `tf_test_ffa`, `tf_test_round`, `tf_test_intermission`, `tf_bot_selftest`, `tf_test_botroam`.

## 6. Evidence (design section 8, summarised)

Own worktree dist; `scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, then the real build. Env: `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`; launched with `run.bat x64` (1600x900), no mouse capture or focus steal. Runs: (1) import run, re-run, missing-source run; (2) TDM on de_dust2_cz; (3) FFA; (4) bomb defuse and elimination `result=off`; (5) SP `tf_mode tdm`; (6) fallbacks (fy_dust_c11 missing, scratch 1-line file too-few, 70 KB file too-large); (7) self-tests in TDM, FFA, elimination, SP; (8) real-build smoke in TDM (`TF_EXPECT_KIND=game`, `tf_test_spawnfile` unknown). Logs and small screenshots (standing view of 4 respawns paired with their `spawn` lines, a pitched-view one, a side view of a player on a point) go to `evidence/`.

## 7. Order of work

1. Pure module + 4.1 tests, build test game, run `tf_mode_selftest`.
2. Server module, hooks, commands, 4.2 tests.
3. Import script and import evidence.
4. TDM / FFA / fallback / SP evidence runs, real-build smoke.
5. `TACTICAL_FORCE.md`; fork PR, merge, tag `tf-base-245`; hl PR with the gitlink bump.

## 8. Points for the human

- `tf-base-245` is the tag I will create at merge, assuming nobody tags first.
- I could not find an obvious existing README env table for `TF_*` variables; unless told otherwise I add a minimal "Environment Variables" section/row for `TF_CSDM_SPAWNS_DIR`.
- Nothing blocks the design; no questions beyond approval of this plan.

## 9. Implementation record (developer, 2026-12-16, plan approved by the human the same day: "approve all")

Done as planned; the files changed are exactly those of section 2, plus a `README.md` row (`TF_CSDM_SPAWNS_DIR`, in the existing Environment Variables table, as the coordinator asked).

- Fork `redplane/PrimeXT`, branch `tf/p15bk1-csdm-spawn-files`: `game_shared/tf_spawn_file.{h,cpp}`, `server/tf_spawn_file_server.{h,cpp}`, `server/CMakeLists.txt`, `client/CMakeLists.txt`, `server/client.cpp`, `server/game.cpp` (test-build command registration only), `server/gamerules/{gamerules,tf_ffa_mode,tf_tdm_mode}.cpp`, `client/tf_mode_selftest.cpp`, `TACTICAL_FORCE.md`.
- hl: `scripts/import-dev-assets.bat`, `README.md`, the gitlink, this folder, `features.md`.
- Deviations from the design text (behaviour unchanged): (1) the spawn log line (`TFSPAWNFILE spawn`) is written when the spawn is placed (`ApplySpawnView`), with the nearest-enemy and free counts of the pick that chose the point; (2) the live self-test parks every other living player on the host before the occupancy and team cases, so a bot standing on a point cannot make a case flaky; (3) the world-check "Lifted" case uses a point 18 units below the floor rest origin (which is what the 18-unit lift repairs); (4) an empty file that the engine loader returns as null is reported as `missing`, an empty text as `empty`.
- Evidence: `evidence/` (summaries, self-test logs, screenshots with the spawn line of each). Test results: `tf_mode_selftest` 230/0, `tf_test_spawnfile` 21/0 (TDM), 19/0 (FFA), 3/0 (team rounds, bomb defuse), 5/0 (SP), `tf_test_tdm` 11/0, `tf_test_ffa` 39/0, `tf_test_round` 8/0, `tf_bot_selftest` 964/0, `tf_intermission_selftest` 12/0, `tf_test_intermission` 6/0 (1 premise SKIP, as before). Real-build smoke: TDM on de_dust2_cz, `result=used`, 10 file spawns, no `Host_Error`, no test command compiled in.
- Known limitation: the third-person screenshots use the engine's default close camera (`cam_idealdist` had no effect), so they show the host from behind rather than a true side view.

- Fork PR: redplane/PrimeXT#247, merged, tagged `tf-base-246` (master was merged into the branch first: P15bi.1 had become `tf-base-245`; the self-tests were re-run green on the merged code).
