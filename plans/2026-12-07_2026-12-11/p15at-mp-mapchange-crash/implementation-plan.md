# P15at implementation plan and results

Design: `architecture-design.md` (READY). The human delegated the gates ("Fix all"); implemented without a stop for approval.
Fork PR redplane/PrimeXT#186 merged as cefbcd6b, tag `tf-base-185`. Branches: fork `redplane/PrimeXT` `tf/p15at-mapchange-load-entity` from `tf-base-184` (tag `tf-base-185`); hl `features/p15at-mp-mapchange-crash`.

## Changes

Fork (`game/primext`):
- create `client/render/tf_load_entity.h`, `client/render/tf_load_entity.cpp` (`Fallback`, `WorldOrFallback`, `IsFallback`, `ForLoad`, `SiteName`, test-build `RegisterDevCvar`; `TFLOADENT` log line, deduplicated per site and model)
- `client/render/gl_studio_init.cpp` `ProcessUserData`: `RI->currententity = tf_load_entity::ForLoad( Studio, mod->name )`
- `client/render/gl_studio_draw.cpp` `ShaderSceneForward`: `e = RI->currententity ? RI->currententity : Fallback()` for the six reads
- `client/render/gl_world_new.cpp` `Mod_ShaderSceneForward`: `ForLoad( World, ... )` instead of `GET_ENTITY( 0 )`
- `client/render/gl_scene.cpp` `R_ClearScene`, `client/render/gl_backend.cpp` `GL_BackendStartFrame`: skip the entity-0 write when there is none
- `client/entity.cpp`: `RegisterDevCvar()` under `TF_DEV_TESTS` (next to the other tf_dev_ client cvars)
- `client/tf_studio_blend_selftest.cpp`: `TestLoadEntityFallback()` (9 checks, see below); `TACTICAL_FORCE.md`: P15at section
- No test accessor on `CStudioModelRenderer` (the design's optional shader-equality check): replaced by the D5 screenshot proof (E8/E9), as the design allows.

hl: `game/primext` gitlink -> `tf-base-185`; `scripts/run.bat` (no `-noch` in the `TF_NO_MOUSE` path; the powershell call moved out of the parenthesised block, because `exit /b %ERRORLEVEL%` inside it was expanded before powershell ran, so a crash always returned 0: found by E10); `scripts/start-unfocused.ps1` (crash-dialog watcher: Win32 child-window read of the `Sys_Crash` box -> `crash-dialog.txt`, BM_CLICK on OK (WM_CLOSE fallback), stack wait, `TerminateProcess` on its own child handle only, WerFault window close for our pid, foreground hand-back counter); `README.md` (`TF_NO_MOUSE` row); this folder (`evidence/`) and the four product-owner planning edits (`features.md`, `p15as-melee-knife/goal.md`, `p15as1.../description.txt`, `p15as3.../description.txt`).
- UI Automation found the box (title `Sys_Crash`) but exposes neither its text nor an invokable button for SDL's classic dialog, so the text and the OK button are read with `EnumChildWindows` / `GetWindowText` / `BM_CLICK` (design 4.4 allowed WM_CLOSE as a fallback; kept).
- No weapon added: no FGD, catalogue, back or ground file. No database, no environment variable (the README row of `TF_NO_MOUSE` changed meaning only). Existing tests: none touched (a new function in an existing self-test command).

## Audit (design 3.4), `grep -rn "GET_ENTITY( *0 *)" client` after the change
Remaining direct uses, all not on a load path: `gl_cull.cpp:160`, `gl_studio_draw.cpp:976/1047`, `gl_subview.cpp:100` (pointer compares), `gl_grass.cpp:1408`, `gl_rmain.cpp:647`, `gl_shadows.cpp:430`, `gl_sky.cpp:439`, `gl_world_new.cpp:2958` (world render only), `gl_rmisc.cpp:727` (`R_NewMap`, after the serverdata). No new site found.

## Test cases
Self-test `tf_studio_blend_selftest` `TestLoadEntityFallback`: `WorldOrFallback` returns a given entity; `nullptr` gives the fallback; fallback index 0, no model, normal render mode, no effects, not static; re-zero on every call; `IsFallback` false for a local entity and nullptr; `SiteName` both sites and `""`; `tf_dev_load_fallback 1` forces the fallback; with 0 and a map `ForLoad` returns entity 0 (SKIP counted when no map).

## Evidence (`evidence/`, cfgs in `evidence/cfg/`, logs in `evidence/logs/`; agent runs `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, own worktree dist, 1600x900)
| # | Result |
|---|---|
| E1 | MP `fy_dust_c11` -> `map de_dust2_cz`: test (`e1-test`) and real (`e1-real`) both load the new map, exit 0, no crash; `TFLOADENT fallback site=studio model=models/props/du_barl2.mdl reason=no-entities` (5 lines: du_barl2, 3 awnings, crategibs) |
| E2 | MP de -> fy: test and real, 0 `TFLOADENT` (no new studio model) |
| E3 | MP fy -> de -> fy -> de -> fy -> de (`e3-*`): 3 x 5 `TFLOADENT` lines, no crash, test and real |
| E4 | MP `tf_bot_quota 3`, both directions (`e4-*`): bots re-added after each change (`TFBOT add ... why=quota`) and fighting on the last map (`TFBOT aim/melee` lines), test and real |
| E5 | MP `changelevel` fy -> de -> fy (`e5-*`): no crash, 0 `TFLOADENT` (changelevel frees and re-creates the entities in one call, as the design expected) |
| E6 | SP (`+maxplayers 1`) fy -> de, de -> fy (`e6a/e6b`), `changelevel` both ways (`e6c`): no crash, 0 `TFLOADENT`, test and real. No map pair has a `trigger_changelevel`; the `changelevel` command is the closest case |
| E7 | `map fy_dust_c11` from `fy_dust_c11`, MP and SP (`e7-mp`, `e7-sp`): works, 0 `TFLOADENT` |
| E8 | `tf_dev_load_fallback 1`: SP and MP direct start of `de_dust2_cz` (`e8-sp`, `e8-mp`) and MP E1 (`e8-e1`): `reason=dev` lines, props look the same |
| E9 | `shots/e9-barrels-sheet.jpg`: du_barl2 barrels, same `tf_dev_setpos`, SP direct, SP fy->de, SP forced fallback, MP direct, MP fy->de (the crash case), MP forced fallback: identical barrels (only the knife idle frame differs). Also `shots/e1-test-*.jpg`, `e1-real-*.jpg` |
| E10 | `tf-base-179` (P15ar, before the knife work), test build, same MP fy -> de: **crashes** (`e10-179.log`, `e10-179.crash-dialog.txt`): `ShaderSceneForward (gl_studio_draw.cpp:3345)` <- `LoadStudioMaterials` <- `CreateStudioCache` <- `ProcessUserData` <- `CCyclerSprite::Spawn`. Same stack on unfixed `tf-base-184` real (`E11-unfixed-tf-base-184/`). The bug was always present |
| E11 | New `run.bat` agent mode on the crash: `CRASH DIALOG (Sys_Crash)` text printed and saved, `dismissed by bm_click`, stack in `engine.log`, `CRASH: ... exit code 3221225477 ... stack trace is in engine.log`, run.bat exit 1, 15 s from start (24 s on the unfixed real build, which keeps running and is ended by the watcher); no WerFault appeared; the foreground was handed back 1 time (startup only); no mouse capture (`m_ignore 1`) |
| E12 | Normal `run.bat` path not launched (a human run takes the mouse and focus; forbidden for agent runs): `git diff scripts/run.bat` shows the `start "" xash3d.exe ...` line byte for byte unchanged (it never had `-noch`) |
| E13 | Dedicated server works with our build (`xash3d.exe -dedicated`, copy of the dist in `.tools`): client `+connect 127.0.0.1` followed the server's `map de_dust2_cz`, no crash on either side (`e13-server.log`, `e13-client.log`), real build |
| E14 | Full self-test run, test build (`e14-*`: `e14` on fy_dust_c11, `e14b` on de_dust2_cz): `tf_studio_blend_selftest: 28 passed, 0 failed` including the 9 new checks; every other command 0 failed except one environment failure: `tf_weapons_selftest` "P13p precache: ... p_ model of every registry weapon" (1019 passed, 1 failed). Cause (diagnostic `e14c-diagnostic-missing-ptmodels.log`): this worktree's dev install lacks `p_awp`, `p_famas-g2` and `p_c4` (the import script found no source for them here); not related to this change, passes where those models are installed |
| E15 | Real-build smoke: SP and MP listen with bots (E1-E6 real runs), no `Host_Error` / `Sys_Error` / `Crash`; self-test commands do not exist in the real build |

Extra finding: on quit the engine reloads every model while the client entities are already freed, so `TFLOADENT` lines (about 62-67, one per studio model) also appear after `Issuing host shutdown` in every run; before this fix that path read a NULL entity too and passed only because nothing in it was dereferenced then (not verified further, harmless now). The counts above are before the quit line.

## Why it shows up only now (human's question)
The crash needs a multiplayer `map` change to a map with studio models not yet loaded: the engine disconnects the local client first (client entities NULL until the new serverdata) while the listen server already precaches. `fy_dust_c11` -> `de_dust2_cz` loads new props (du_barl2 and others); the reverse needs none, SP takes no disconnect, and every earlier evidence run either started directly on a map or changed in the working direction (`p15aq2_ingame_mp.cfg` changes to fy). P15as.5 was the first to run MP fy -> de (`p15as5_mapchange*.cfg`); it saw the crash on `tf-base-183` and logged it as pre-existing. `tf-base-179` crashes the same way (E10).
