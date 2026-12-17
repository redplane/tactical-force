# P15bz.1 evidence (developer, 2026-12-17)

Worktree dist only (`.claude/worktrees/p15bz1/dist/x64`), never the human's `dist\x64`. `TF_LOADOUT_DIR` = scratch folder. Maps: `fy_dust_c11` (SP, `+maxplayers 1`), `de_dust2_cz` (MP: `+deathmatch 1 +maxplayers 8 +tf_bot_quota_mode fill +tf_bot_quota 8`, the settings Create server writes for TDM with bots).
Screenshots are 1120x630 JPEGs of the 1600x900 window. My dist lacks some third-party assets (AWP, FAMAS, M4A1, C4, no audio device on this PC): the 49 `Could not load ...` and the two voice lines in the MP quiet log come from that, not from the game code.

Launch note: plain `scripts\run.bat x64` (no `TF_NO_MOUSE`) takes the foreground and grabs the mouse, so the quiet screenshot runs use `TF_NO_MOUSE=1 TF_DEV_LOG=0` (start-unfocused): the same engine arguments as the human's plain run apart from `+m_ignore 1 -nowriteconfig`. A plain run is only read for its echo (E2 plain, E6) with `+quit`.

| Run | Files | Verdict |
|---|---|---|
| E1 test build `tf_hud_selftest` (`TF_NO_MOUSE=1 TF_EXPECT_KIND=test`) | `e1-echo.txt`, `e1-selftest-engine.log` | `run: log=verbose (TF_NO_MOUSE=1)`; `tf_hud_selftest: 230 passed, 0 failed`, the 8 `box log:` checks (`TestBoxLogOnce`) PASS, 0 FAIL |
| E2 plain real run, echo only | `e2-plain-run-echo.txt` | `run: log=quiet (kind=game)` |
| E2 real SP quiet (`TF_DEV_LOG=0`), spawn, after a knife attack, after walking, and an early shot at the loading screen | `e2-sp-quiet-a-*.jpg`, `e2-sp-quiet-early-*.jpg`, `*-engine.log`, `*-echo.txt` | clean: loading image only, no text top-left, no console; engine.log 9 lines (header and footer), 0 `TF` lines |
| E3 real MP quiet with 8 players (bots), spawn, play, `kill`, respawn, ~25 s of game time | `e3-mp-quiet-*.jpg`, `e3-mp-quiet-engine.log` | play screens clean (no text top-left; the player list, HUD and minimap are the game's); the loading screen shows engine lines (see below); engine.log 70 lines (49 missing-asset errors of this dist), 0 `TF` lines, 0 `TFHUD` lines |
| E4 real, `TF_DEV_LOG=1` | `e4-devlog1-sp-*` | `run: log=verbose (TF_DEV_LOG=1)`; `TFBUILD kind=game side=server`, `side=client`, `TFVERSION server / menu / client` present; 975 lines, 290 `TF` lines |
| E5 real smoke as agents do (`TF_NO_MOUSE=1 TF_EXPECT_KIND=game`), SP and MP | `e5-real-verbose-sp-*`, `e5-e7-real-verbose-mp-*` | `run: log=verbose (TF_NO_MOUSE=1)`; TFBUILD / TFVERSION present; no `Host_Error`, `Sys_Error` or crash in either log |
| E5 contrast, same MP run, verbose, no change to the screen setup | `e5-verbose-contrast-mp.jpg` | `TFBOT ...` lines scroll top-left (the human's complaint), absent in `e3-mp-quiet-2.jpg` |
| E6 test build, plain `run.bat` | `e6-test-plain-run-echo.txt` | `run: log=verbose (kind=test)` |
| E7 verbose real MP, ~2 min game time (`bz_mp_long.cfg`: 11 000 frames, a kill and a respawn) | `e5-e7-real-verbose-mp-engine.log` | 3 842 lines, 3 071 of them `TF` lines, **5 `TFHUD box` lines** (the human's run: 11 935 lines, 10 392 `TFHUD box`) |
| E8 crash path, test build, `crash` console command, `TF_NO_MOUSE=1` | `e8-crash-engine.log`, `e8-crash-dialog.txt` | `start-unfocused: CRASH: the game exited with code 3221225477; the stack trace is in engine.log`; `Crash: address ... Host_Crash_f` stack in engine.log |

## engine.log line counts

| Run | Lines |
|---|---|
| Human's plain run before (`-dev 2`, TDM with bots) | 11 935 (10 392 `TFHUD box`) |
| Real SP, quiet | 9 |
| Real MP, quiet, 8 players | 70 (49 are this dist's missing assets) |
| Real SP, verbose | 975 |
| Real MP, verbose, 2 min | 3 842 (5 `TFHUD box`) |

## What still prints (engine code, not editable)

- Quiet level, **multiplayer only**: the engine switches its console on when a multiplayer map is parsed (`cl_parse.c` 904), and it draws the console text over the loading screen regardless of `con_notifytime`. What shows there: `FS_AddGameHierarchy`, `Adding directory`, `Setting up renderer...`, `Cvar_Set: variable 'room_type' not found`, the voice-capture lines on a PC without a microphone, and `Could not load ...` for any missing asset. It stays up only while the map loads; every play screenshot is clean (`+con_notifytime 0` hides the in-play lines).
- Single-player has no such lines: without `-console` the engine allows no console, so the loading screen is the plain LOADING image and nothing is printed to engine.log either (a crash stack is still written, E8 path; `Host_Error` text in SP does not reach engine.log in the quiet level).
- The engine version text bottom-right appears only on screenshots (`Con_DrawVersion`, drawn for `screenshot`), not in normal play.
- Quiet-level side effect: the engine saves `con_notifytime 0` in the player's `config.cfg`; the verbose level passes `+con_notifytime 3` again.
