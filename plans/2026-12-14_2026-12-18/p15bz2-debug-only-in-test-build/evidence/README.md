# P15bz.2 evidence (developer, 2026-12-17)

Worktree dist only (`.claude/worktrees/p15bz1/dist/x64`, the worktree of P15bz.1 reused with a new branch), never the human's `dist\x64`. `TF_LOADOUT_DIR` = scratch folder, `TF_NO_MOUSE=1` start-unfocused runs. Scratch `config.cfg` (the dist's own, restored afterwards) with `s_show "1"`, `r_speeds "1"`, `cl_showerror "1"`, `cl_showevents "1"`, `cl_showpos "1"`, `net_speeds "1"`, `developer "2"` (all forced off) and `cl_showfps "1"` (player-facing, must stay). Screenshots are 1120x630 JPEGs of the 1600x900 window.

| Run | Files | Verdict (screenshots looked at) |
|---|---|---|
| E1 real build, SP `fy_dust_c11`, `TF_NO_MOUSE=1` | `e1-real-sp-config-s_show-0..2.jpg`, `e1-real-sp-echo.txt`, engine.log | no overlay: no `room_type`, no `chan`, no r_speeds block, no position text, no net_speeds; only the game HUD, the minimap, and the `60 fps` counter top-right (cl_showfps, kept on purpose) |
| E2 real build, MP `de_dust2_cz`, 8 players with bots, `TF_NO_MOUSE=1 TF_DEV_LOG=1` | `e2-real-mp-config-s_show-0..5.jpg`, `e2-real-mp-echo.txt`, engine.log (70 lines, 0 `TF` lines) | play screens clean (HUD, score, minimap, the FPS counter). The loading screen shows engine lines for missing assets of this dist (`Could not load sound ... m4a1 / c4 / awp / famas`), the same lines P15bz.1 documented: they are `Con_Printf` errors of the engine's multiplayer loading screen, not the s_show overlay |
| E3 test build, same config, SP | `e3-test-sp-config-s_show-0..2.jpg`, `e3-test-sp-echo.txt` | the overlays appear: `room_type: 0 (0) ----(0)---- painted: 465068`, the r_speeds block (solid faces ...), position and velocity text, net_speeds block (Updaterate, Client FPS, Game Time, Total received), plus `TF...` debug lines top-left |
| E4 test build `tf_hud_selftest` | `e4-selftest-engine.log` | `tf_hud_selftest: 239 passed, 0 failed`; 9 `debug cvars:` checks PASS |
| E5 `run.bat` echo, real build | `e5-echo-real-*.txt` | `TF_DEV_LOG=1`, `TF_NO_MOUSE=1`, both, `TF_DEV_LOG=0` and none all echo `run: log=quiet (kind=game: always quiet)` (the first three also print the NOTE line) |
| E6 real-build smoke, `scripts\smoke-map.bat de_dust2_cz 40` | `e6-real-smoke-map.txt`, `e6-real-smoke-engine.log` | `smoke-map: build kind=game`, `logcheck: engine log OK (0 warnings)`. Before the change to smoke-map / logcheck the same run failed ("missing required line world lights", "map de_dust2_cz was never loaded") because the real game is quiet |
| E7 logcheck unit tests | `e7-logcheck-unittests.txt` | 17 tests, OK |
