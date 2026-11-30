# P14e implementation plan: test build vs real game

Phase: PLAN ONLY, awaiting human approval. Design: `architecture-design.md` (approved 2026-12-01, defaults Q1 to Q8).
No database, no HTTP API, no engine change, no existing test changed.

## 1. Branches and PRs

1. **Fork** `redplane/PrimeXT`: branch `tf/p14e-test-build-flag` from tag `tf-base-71`; PR into `master`; merge (merge commit); tag **`tf-base-72`**.
2. **hl**: branch `features/p14e-test-build-flag` from `main`; PR into `main` (not stacked: P14a is not a dependency); gitlink bump to `tf-base-72`; merge after tests pass.
3. Stacking afterwards: P14b = `tf-base-73` on P14a + P14e, P14c 74, P14d 75.

## 2. Changes

### Fork (`game/primext`)

| File | Change |
|---|---|
| `CMakeLists.txt` | `option(TF_TEST_BUILD ... OFF)`; when ON `add_compile_definitions(TF_DEV_TESTS=1 TF_TEST_BUILD=1)` (client and server targets; verified no definition exists today) |
| `game_shared/tf_build.h` (new) | `TF_BUILD_KIND_NAME`, `tf_build::kTestBuild`, `KindName()`, `DebugLevel` declaration (contract of design section 5) |
| `client/tf_build_client.cpp`, `server/tf_build_server.cpp` (new, added to the CMake source lists) | `tf_build::DebugLevel(cvar)` (0 when `!kTestBuild` or null cvar, else `cvar->value`); `TFBUILD kind=<kind> side=<client/server>` log line from client `Initialize` and server `GameDLLInit` |
| `client/hud_test_build_tag.cpp` (new) + registration in `client/hud.cpp` | "TEST BUILD" top-right tag, whole file under `#ifdef TF_DEV_TESTS` |
| Q4 cvars/commands, registration guarded by `#ifdef TF_DEV_TESTS`, readers switched to `tf_build::DebugLevel`: `tf_anim_debug`, `tf_anti_wallhack_debug`, `tf_backweapon_debug`, `tf_groundweapon_debug`, `tf_minimap_debug`, `tf_minimap_dump`, `tf_muzzle_debug`, `tf_netmodel_debug`, `tf_tracer_debug`, `tf_spread_debug` (+ HUD drawing `hud_spread_debug.cpp`), `tf_spread_log`, `tf_weapondata_reload` | `client/tf_back_weapon_draw.cpp`, `tf_ground_weapon_draw.cpp`, `render/gl_minimap.cpp`, `entity.cpp`, `hud_spread_debug.cpp`, `events/game_event_utils.cpp`, `tf_weapon_data.cpp`, `server/tf_occlusion.cpp`, `server/game.cpp` (exact list confirmed by grep at implementation; the design list is the starting point) |
| `TACTICAL_FORCE.md` | new section "Test build and real game (P14e)"; replaces the `CXXFLAGS=-DTF_DEV_TESTS` advice |

Unchanged: the 41 files already guarded by `TF_DEV_TESTS`; PrimeXT upstream debug cvars (Q5); real-game settings (`tf_minimap*`, `tf_radar*`, `tf_crosshair_*`, `tf_item_push*`, ...).

### hl repository

| File | Change |
|---|---|
| `scripts/build-game.bat` | usage `[x64] [game\|test]`; env `TF_BUILD_KIND` (argument wins; default `game`); anything else exits 1 before configure; `BLD` = `primext-x64` or `primext-x64-test`; cmake gets `-DTF_TEST_BUILD=OFF\|ON` explicitly; after install writes `dist\x64\tactical-force\bin\BUILD_KIND.txt`; prints `build-game: kind=<kind>` |
| `scripts/run.bat` | print `run: build kind=<BUILD_KIND.txt or unknown>`; if `TF_EXPECT_KIND` is set and differs, print message and exit 1 |
| `README.md` | build section: real vs test build, `TF_BUILD_KIND`, `TF_EXPECT_KIND` (Environment Variables table rows: name, purpose, optional, default, example) |
| `CLAUDE.md`, `.claude/agents/product-owner.md`, `architect.md`, `developer.md` (wiring blocks) | build command `scripts\build-game.bat [x64] [test]` and the identical convention line of design section 8 |
| `plans/.../p14e-test-build-flag/evidence/` | logs, TEST BUILD screenshot (small) |
| `game/primext` | gitlink to `tf-base-72` |

FGD / back-weapon / ground rows: not applicable (no weapon added). Environment variables: `TF_BUILD_KIND` (build-game.bat), `TF_EXPECT_KIND` (run.bat); no committed secrets, no `.env.example` exists.

### Rebase notes (P14a is editing the same working tree now)

P14a has uncommitted edits to `README.md`, `scripts/run.bat`, `scripts/import-dev-assets.bat`, and the sprint `architecture.md`. My edits to `scripts/run.bat` and `README.md` will conflict textually: I will start from `main` in a clean worktree, and rebase on P14a when it merges (or take P14a's run.bat/README and re-apply my small hunks: kind print and `TF_EXPECT_KIND` at the top of run.bat; one README build subsection plus two table rows). `scripts/build-game.bat` is not currently modified by P14a, but it calls `import-dev-assets.bat` (line 47); I do not touch that call. `CLAUDE.md` and the three wiring blocks: P14a is not expected to touch them; if it does, my change is one added bullet plus the build command, easy to rebase. P14b stacks on this task and will rebase on both.

## 3. Test cases (logged evidence; no automated suite exists; no existing test touched)

1. **Build script.** (a) `build-game.bat x64` builds clean, `BUILD_KIND.txt`=`game`, folder `primext-x64`. (b) `build-game.bat x64 test` clean, `test`, folder `primext-x64-test`. (c) `build-game.bat x64 foo` exits 1, no configure. (d) `TF_BUILD_KIND=test` with no argument builds test; with argument `game` the argument wins. (e) `TF_BUILD_KIND=bad` exits 1. (f) x86 still "deferred", exit 1.
2. **Test build, `fy_dust_c11`, single-player.** `TFBUILD kind=test side=server` and `side=client`; every existing self-test passes with the same counts as before (`tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest`, `tf_occlusion_selftest`, `tf_player_anim_selftest`, `tf_scope_selftest`, `tf_trigger_selftest`); one `tf_dev_*` and one `tf_test_*` command work; each Q4 cvar exists and the debug output still works; "TEST BUILD" tag screenshot; `weapon_tf_devprimary` exists.
3. **Real build, same map, single-player and a listen server (`+maxplayers 4`) with a second client.** `TFBUILD kind=game`; a cfg that types every command and cvar of the "test" rows of design 4.3 logs "Unknown command" / no such cvar for each; `give mp7`, crosshair and minimap settings work; no tag; no `Host_Error`.
4. **`TF_EXPECT_KIND`.** `=test` with a real build installed: `run.bat` exits 1; `=game` with real build runs; unset prints the kind only; missing `BUILD_KIND.txt` prints `unknown`.
5. **Branches of `DebugLevel`.** Test build with cvar set: returns the value; test build, null cvar: 0; real build: 0 (checked by a logged call at start-up in the test build for the first two, by compile in the real build for the third).
6. **Real-build compile check.** The real build compiling is itself the proof that no real-game code reads a test-only symbol.

## 4. Existing tests touched

None.

## 5. Open points for the human

- Branch/PR flow as in section 1 is assumed (fork PR merged and tagged `tf-base-72` before the hl PR); say if you want the fork PR left unmerged.
- Q4 file list is from the design; the exact set will be fixed by grep during implementation and listed in the PR.

## 6. Implementation result (2026-12-01)

Fork PR redplane/PrimeXT#73 merged, tag `tf-base-72` (merge commit fb88c9a). Deviation from the plan: `tf_build::DebugLevel` is a header-only template in
`game_shared/tf_build.h` (both DLLs have a `value` field), so `client/tf_build_client.cpp` and `server/tf_build_server.cpp` were not needed; the `TFBUILD`
line is printed from `client/cdll_int.cpp` (`Initialize`) and `server/game.cpp` (`GameDLLInit`). Readers of the debug cvars were left as they are: they read by
name or through a null pointer, which is 0 when the cvar is not registered. Q4 file list (grep): `client/entity.cpp`, `client/events/game_event_utils.cpp`,
`client/hud_spread_debug.cpp`, `client/render/gl_minimap.cpp`, `client/tf_back_weapon_draw.cpp`, `client/tf_ground_weapon_draw.cpp`, `client/tf_weapon_data.cpp`,
`server/game.cpp`, `server/tf_occlusion.cpp`. `build-game.bat` also accepts and ignores extra arguments after the kind.

Evidence (`evidence/`): `build-test.log`, `build-game.log` (both clean, exit 0, `kind=` lines), `build-script-negative.txt` (unknown kind, bad `TF_BUILD_KIND`, x86, env
and argument precedence), `run-test-sp.log` (test build, `TFBUILD kind=test` both sides, self-tests: accuracy 300, crosshair 197, hud 147, minimap 48, occlusion 54,
player_anim 126, scope 127, trigger 380, weapons 743, all 0 failed; the 10 debug cvars exist; TEST BUILD tag seen in a screenshot, not committed: 4.6 MB),
`run-test-mp.log` / `run-game-mp.log` (listen server `+maxplayers 4`, second client connected, 2 players active, no Host_Error), `run-game-sp.log` (real build:
all 53 test/dev/debug names answer `Unknown command`, real settings and `give mp7` work), `run-expect-mismatch.txt` (`TF_EXPECT_KIND=test` with a real build: exit 1),
`p14e_probe.cfg`, `p14e_mp.cfg`. Builds and runs were made from a separate worktree (`D:\big-projects\hl-p14e`), its own `dist\x64` and build folders.
