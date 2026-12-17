# P15bz.2 - implementation plan (developer, 2026-12-17; the human gave the instruction directly, no approval stop)

No database, no new environment variable (the `TF_DEV_LOG` / `TF_NO_MOUSE` README rows change wording). No weapon, so no FGD / catalogue / back / ground rows. No existing test changed.

## Changes

PrimeXT fork (`tf/p15bz2-debug-only-in-test-build` from `tf-base-269`, PR #270, tag `tf-base-270`):
- `client/tf_debug_cvars.h` (new, pure): `kForcedOff` list (engine, renderer, ours), `IsForcedOff`, `Applies( testBuild )`, `NeedsReset`, `Due` (0.5 s recheck).
- `client/tf_debug_cvars.cpp`, `client/tf_debug_cvars_client.h` (new): `TF_DebugCvars_Init` / `TF_DebugCvars_Frame`, no-op when `tf_build::kTestBuild`.
- `client/cdll_int.cpp`: `TF_DebugCvars_Init()` in `HUD_Init`, `TF_DebugCvars_Frame( time )` in `HUD_Frame`. `client/CMakeLists.txt`: the new .cpp.
- `client/hud_panels_selftest.cpp`: `TestDebugCvars`. `TACTICAL_FORCE.md`: section "Debug only in the test build (P15bz.2)".

hl (`features/p15bz2-debug-only-in-test-build`):
- `scripts/run.bat`: kind `game` is always quiet (checked first); `TF_DEV_LOG` / `TF_NO_MOUSE` only steer the test / unknown kind; a NOTE line when they are set on the real game.
- `scripts/smoke-map.bat`: reads `BUILD_KIND.txt`; real game = quiet engine arguments and `logcheck --quiet`. `scripts/maps/logcheck.py`: `--quiet` (needs `Game started at`, fails on Host_Error / Sys_Error / Crash / Fatal Error, no map-load or world-lights line) and `scripts/maps/tests/test_logcheck_quiet.py`.
- `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md` ("Log level" sentence), `README.md` (`TF_NO_MOUSE`, `TF_DEV_LOG` rows), `game/primext` gitlink -> `tf-base-270`, this folder.

Why smoke-map needed a change: in the real build the client forces `developer 0`, so the verbose `Spawn Server:` / `world lights` lines the old check required are never logged (verified: the old check failed on the real build with "map was never loaded").

## Test cases

- `tf_hud_selftest` `TestDebugCvars` (test build): s_show, r_speeds, r_showtree, developer in; cl_showerror, cl_showevents, net_speeds, r_show_viewleaf, tf_spread_debug in; cl_showfps, net_graph, net_graphpos, crosshair, hud_draw, dev_overview, r_drawentities, r_drawviewmodel, volume, gamma not in; null / empty / near / upper-case name not in; no duplicate, lower case, at least 30; `Applies` real vs test; `NeedsReset`; `Due` (first, within 0.5 s, after 0.5 s, clock gone back).
- `scripts/maps/tests`: `test_logcheck_quiet.py` (quiet log passes without map-load / world lights, default still demands them, Host_Error / Sys_Error / Crash fail, no `Game started` fails); existing logcheck tests unchanged and green (17 tests).
- Evidence runs: `evidence/README.md`.

## Existing tests touched

None.
