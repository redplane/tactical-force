# A missing zombie asset refuses the server and sends the host back to the menu

Developer, 2026-12-25. Pre-approved by the human ("I only care about the final result"). Decision (2026-12-25): "The server refuses to start at all and sends you back to the menu, if a crash-style error screen is acceptable. I prefer this one." Follows `zombie-model-missing-error` (PrimeXT #378, `tf-base-378`, hl #431).

## Mechanism chosen and why

Engine APIs available to the game DLL, checked in `engine/xash3d-fwgs` (not edited):

| Option | Result |
| --- | --- |
| `Host_Error` (`GAME_EXPORT`, or the console command `host_error`) | `host_error` exists only at developer 2. `Host_Error` itself shows an operating-system `Platform_MessageBox` (developer 0) or drops into the console (developer > 0): never a menu screen. Before the third frame it is a `Sys_Error`. Rejected. |
| `pfnAlertMessage( at_error )` | Prints only at developer >= 1 (`pfnAlertMessage`); never shows anything and never stops anything. That is also why the previous task's line missed the quiet `engine.log`. |
| `SERVER_COMMAND( "disconnect" )` / `shutdownserver` | Clean: `disconnect` is `Host_EndGame` (server shutdown plus `CL_Disconnect`, which opens the main menu), the process keeps running. It carries no message. Chosen for the stop. |
| Message to the menu | The engine's `UI_ShowMessageBox` is reachable only from the menu DLL, and the menu DLL is ours (`menu_amd64.dll`): the game DLL puts the text in a cvar the menu registers (`tf_menu_error`, `CVAR_SET_STRING`), and the menu's frame hook shows a `UI_ShowMessageBox` once the client is out of the game. A cvar registered by the menu survives the server unload (a game-DLL cvar would be unlinked with the DLL); a command was rejected because the cbuf tokenizer cuts at `;` and `//`. |

Result: `disconnect` plus the `tf_menu_error` cvar for a listen server, `shutdownserver` for a dedicated one. No engine edit, no `Host_Error`, no `Sys_Error`, no crash dump, the process stays.

Logging: `Con_Printf` (what `ServerPrint` calls) is dropped while `host.allow_console` is false, and in the quiet real game it is false at map load; a connected multiplayer client switches it on (`CL_ParseServerData`). So the error is printed when the host is in the game (just before the `disconnect`): it reaches the real `engine.log`. A dedicated server has its console always on and prints it at once.

## Behaviour

- `InstallGameRules` (once per map load: Create Server, `tf_mode zombie` + `map`, `changelevel`, a vote that picks Zombie all end here) calls `tf_zombie_server::CheckAssets` before `Resolve`. A missing file makes no Zombie match (`TFZOMBIE match=off`) and starts a refusal. `Resolve` still returns the map's own mode with `zombieAssetsMissing`, only as a placeholder rules object for the few frames before the stop runs. The fallback game play is never played, and the periodic chat and centre notices are removed.
- `tf_zombie_server::RefuseFrame` (from `Frame`) asks the pure `tf_zombie_assets::RefuseAction( dedicated, humanInGame, waited )`: dedicated -> stop at once; listen -> wait for the host to be in the game (at most `kHostWait` 20 s), then go back to the menu.
- Listen server: `ServerPrint( "TFZOMBIE error: ..." )`, `CVAR_SET_STRING( "tf_menu_error", text )` (only if the menu registered it), `SERVER_COMMAND( "disconnect" )`. The menu (`TF_MenuErrorPoll`, registered in `MenuInit` and also called by the test build's `DevFrame`) waits for `ClientInGame()` false, shows `^3Server not started^7` + the text in `UI_ShowMessageBox` (which also opens the main menu), and clears the cvar.
- Dedicated server: `TFZOMBIE error: ...` on the console and in the log, then `shutdownserver` ("Server was killed due to shutdownserver command"): the process stays up at its console with no map; install the files and `map` again.
- Text: `Zombie mode cannot start on <map>: the zombie player model models/player/zombie/zombie.mdl is not installed. Run scripts\import-dev-assets.bat, then start the server again.` With both files missing: `... the zombie player model <path> and the zombie hand model (v_ knife) <path> are not installed. ...` (`ErrorText` names every missing file).

## Changes

PrimeXT fork, branch `tf/zombie-assets-error-to-menu` from `tf-base-378`, PR #379, tag `tf-base-379`:

- `game_shared/tf_zombie_assets.{h,cpp}`: `ErrorText( buf, size, req, present, n, map )` (every missing file, new wording); `ChatLine` and `ShortText` removed; new `Refuse` enum, `kHostWait`, `RefuseAction`; `kErrorMax` 1024.
- `game_shared/tf_game_mode.h`: comment of `zombieAssetsMissing`.
- `server/tf_zombie_server.{h,cpp}`: `CheckAssets` (no chat state), `RefusePending`, `RefuseFrame` replaces `NoticeFrame`.
- `server/gamerules/gamerules.cpp`: comment; the `TFMODE zombie refused ... reason=assets` line stays.
- `menu/tf_menu_hooks.cpp`: registers `tf_menu_error`, sets the frame hook, `TF_MenuErrorPoll`; `menu/tf_menu_entry.cpp`: `DevFrame` calls it.
- Tests: `client/tf_zombie_selftest.cpp` `TestZombieAssets` (the `ErrorText` checks rewritten for the new signature and wording, ChatLine and ShortText checks removed, 4 `RefuseAction` checks and the multi-file and three-file text checks added); `server/tf_zombie_test.cpp` `TestMatch` (one added check: a refusal is pending only for a missing file; the existing checks are unchanged).
- `TACTICAL_FORCE.md`: the "A missing zombie model is an error" bullet rewritten.
- hl: this plan and `evidence/`, the `game/primext` gitlink bump to `tf-base-379`.

No weapon (no FGD, loadout, back or ground row), no database, no environment variable, no new setting; `tf_version.h` untouched; the engine submodule untouched.

## Evidence (2026-12-25, scratch dist `D:\big-projects\hl-botstuck`, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, files hidden by renaming and restored)

`evidence/run_refuse.sh <name> <none|model|hand|both> [map] [map|changelevel]`, `run_real_refuse.sh`, `run_selftests.sh`.

- Model hidden (`model.txt`, `menu-model-missing.jpg`), hand hidden (`hand.txt`, `menu-hand-missing.jpg`), both hidden (`both.txt`, `menu-both-missing.jpg`): `TFZOMBIE match=off`, the error line, `TFZOMBIE refuse action=return-to-menu`, `TFMENU server-error shown`; the screenshot shows the main menu with the "Server not started" box; the process is alive (`process-count: 1`), the menu is usable: `tf_mode classic` + `map` starts a normal game (`back-in-game.jpg`); the run ends with a clean `quit` (`Stopped with reason "command"`).
- changelevel (`changelevel.txt`): a Classic game, then `tf_mode zombie` + `changelevel` with the model hidden: same refusal and menu box.
- Files present (`present.txt`): `TFZOMBIE match=on`, countdown, `tf_test_zombie match` ok, `tf_zombie_selftest` 234 passed, 0 failed.
- Dedicated server, real build (`dedicated-real.txt`): error printed and logged, `Server was killed due to shutdownserver command`, the process kept running until the test's timeout ended it.
- Real build, model hidden (`engine-real-hidden.log`, `menu-real-model-missing.jpg`): same menu box, process alive, the quiet `engine.log` holds `TFZOMBIE error: Zombie mode cannot start on de_dust2_cz: ...`; `logcheck --quiet` says `engine log OK (0 warnings)` (it flags only `Host_Error`, `Sys_Error` and crash lines, so a clean refusal is not a failure). Real build, files present (`engine-real-present.log`): no error line, logcheck OK; `smoke-map.bat de_dust2_cz 40`: `engine log OK (0 warnings)`.
- Self-tests (`selftests.txt`, test build): `tf_zombie_selftest` 234 passed (was 227), `tf_bot_selftest` 1517, `tf_nav_selftest` 211, `tf_navmesh_selftest` 233, `tf_create_server_selftest` 135, `tf_mode_selftest` 270, every suite 0 failed.

## Gaps

- The Create Server screen still does not check the files before the host presses OK (it would need the file rule in `menu_amd64.dll`); the host sees the refusal a few seconds later at the menu.
- A map vote that picks Zombie still offers it; the refusal then runs on the next map load. (Not offering it would need the file check in the vote; not asked.)
- The listen host sees the map for about a second before the menu appears (the stop needs the host connected so the error reaches `engine.log`).
