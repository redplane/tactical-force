# P14e — test build vs real game (one build switch): architecture design

- **Task:** P14e (`plans/2026-11-30_2026-12-04/p14e-test-build-flag/`). Given directly by the human (relayed by the coordinator,
  2026-12-01). No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F14.5).
- **Depends on:** nothing. **Lands before P14b**: fork branch `tf/p14e-test-build-flag` from `tf-base-71`, tag `tf-base-72`;
  P14b stacks on P14a + P14e (`tf-base-73`), P14c `tf-base-74`, P14d `tf-base-75`. hl branch `features/p14e-test-build-flag`.
- **Status:** **APPROVED 2026-12-01, READY for the developer** (Q1 to Q8 approved at their defaults; lands before P14b). Already decided by the human (2026-12-01, via the P14b developer's
  questions): a real build ships no `tf_nav_*` command or cvar; the core navigation API and the `TFNAV load` log line stay in all
  builds; evidence runs use the test build; P14b stacks on P14a + P14e. No existing test changes (the self-tests keep their code;
  only the build that compiles them is formalised).
- **Author:** architect agent, 2026-12-01. No production code. Sources: fork `tf-base-71` (every `TF_DEV_TESTS` use, every command
  and cvar registration, classified with a scratch script), `scripts/build-game.bat`, `scripts/run.bat`, `.tools/*/build-dev.bat`
  (the ad-hoc dev builds), `TACTICAL_FORCE.md`.

## 0. Questions (all approved by the human at their defaults on 2026-12-01)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | What does `scripts\build-game.bat` build when no kind is given? | **The real game.** The test game needs an explicit `test` argument (or `TF_BUILD_KIND=test`). This matches "only available when we build test game" and means a plain build is what you play. |
| Q2 | Where does a test build go? | **Same install (`dist\x64\tactical-force`), its own CMake build folder** (`.tools\build\primext-x64-test`, the real one stays `primext-x64`), so switching kinds is an incremental rebuild and the imported assets are shared. The last build installed wins; `bin\BUILD_KIND.txt`, `run.bat` and the `TFBUILD` log line say which one is installed. Option: a separate `dist\x64-test` tree (engine and assets copied or imported twice). |
| Q3 | Keep the macro name `TF_DEV_TESTS` (41 files use it) or rename it to `TF_TEST_BUILD`? | **Keep `TF_DEV_TESTS`** as the macro; the CMake option is `TF_TEST_BUILD`. New code may use `tf_build::kTestBuild` (constexpr) where an `if` reads better than `#ifdef`. No mass rename. |
| Q4 | The TF debug cvars and commands that are compiled in every build today (`tf_*_debug`, `tf_spread_log`, `tf_minimap_dump`, `tf_weapondata_reload`, the `tf_spread_debug` HUD): test or real? | **Test only** (list in 4.3). They are developer diagnostics. In a real build the code that reads them sees 0 (`tf_build::DebugLevel`). The `TF...` log lines printed at `developer 2` stay in both builds (they are how a real game's problem is diagnosed). |
| Q5 | PrimeXT's own upstream debug cvars and commands (`r_*_debug`, `gl_debug_verbose`, `gl_decals_debug`, `phys_debug`, `phys_qdebug`, `dump_entity_names`, `dump_entity_sizes`, `dump_strings`, `cl_debug_rain`). | **Unchanged** (upstream code; the fork keeps its changes to upstream files minimal). |
| Q6 | Should the test build look different in game? | **Yes, a small "TEST BUILD" text** in the top-right corner of the HUD (test build only), plus the `TFBUILD` line. A screenshot then always shows which build made it. |
| Q7 | Do test commands also need `sv_cheats 1`? | **Unchanged per command** (some already require it, e.g. `tf_dev_armoury`); the build kind is the gate, `sv_cheats` stays an extra gate where it exists. |
| Q8 | The ad-hoc `.tools\<task>\build-dev.bat` scripts (git-ignored scratch that passed `-DCMAKE_CXX_FLAGS=-DTF_DEV_TESTS`). | **Superseded** by `build-game.bat x64 test`; nothing to delete in the repository (they are not committed). |

## 1. Goal

One build switch decides whether the game is the real game or the test game; the real game contains no test or debug command, the
test game contains all of them, and every script, log and screenshot says which one is running.

## 2. Findings

- **The macro already exists.** `TF_DEV_TESTS` guards code in 41 files: every client `*_selftest.cpp`, `tf_test_*` server commands,
  `tf_dev_*` tuning tools, `weapon_tf_devprimary`, `tf_hud_test`, `tf_test_profile`, `tf_dev_vis_dump`, `tf_test_vis`,
  `tf_test_dynlight`, `tf_test_radar`. `TACTICAL_FORCE.md` documents it as "e.g. `CXXFLAGS=-DTF_DEV_TESTS` at first configure".
- **Nothing official defines it.** `scripts\build-game.bat` configures with `-DCMAKE_BUILD_TYPE=RelWithDebInfo` only, so the official
  build **is already a real build**; every test build so far was made by hand-written `.tools\<task>\build-dev.bat` scripts with
  `-DCMAKE_CXX_FLAGS="-DTF_DEV_TESTS"` into ad-hoc build folders (15 of them under `.tools\build\`). There is no CMake option, no
  record of the kind in the install, and no log line.
- **Not guarded today** (compiled in every build): the TF debug cvars and commands of 4.3 (`tf_anim_debug`, `tf_anti_wallhack_debug`,
  `tf_backweapon_debug`, `tf_groundweapon_debug`, `tf_minimap_debug`, `tf_minimap_dump`, `tf_muzzle_debug`, `tf_netmodel_debug`,
  `tf_spread_debug`, `tf_tracer_debug`, `tf_spread_log`, `tf_weapondata_reload`) and PrimeXT's upstream debug cvars (Q5).

## 3. Database / API / environment

- Database: none. HTTP API: none. Network: none.
- **CMake option (fork root `CMakeLists.txt`):** `option(TF_TEST_BUILD "Tactical Force test game: self-tests, tf_test_*, tf_dev_*, debug tools" OFF)`;
  when ON, `add_compile_definitions(TF_DEV_TESTS=1 TF_TEST_BUILD=1)` for the client and server targets.
- **Build script input (`scripts\build-game.bat`):** second argument `test` or `game` (default `game`, Q1), or env `TF_BUILD_KIND`
  (`test` / `game`; the argument wins). Anything else: usage error, exit 1. Validated before configure.

| Name | Purpose | Required | Default | Example | Read by |
|---|---|---|---|---|---|
| `TF_BUILD_KIND` | which game kind `build-game.bat` builds when no kind argument is given | optional | `game` | `test` | `scripts\build-game.bat` |

## 4. Design

### 4.1 Wiring

- `build-game.bat [x64] [game|test]`: build folder `.tools\build\primext-x64` (game) or `.tools\build\primext-x64-test` (test);
  configure adds `-DTF_TEST_BUILD=OFF|ON` explicitly (never relies on the cache); installs to `dist\x64` as today (Q2); then writes
  `dist\x64\tactical-force\bin\BUILD_KIND.txt` containing `game` or `test`. Prints `build-game: kind=<kind>`.
- `run.bat`: prints `run: build kind=<content of BUILD_KIND.txt>` (or `unknown`). New optional env `TF_EXPECT_KIND`: when set and
  different from the installed kind, `run.bat` exits 1 with a message (used by evidence scripts so a run never uses the wrong DLLs).
- `game_shared/tf_build.h` (new, pure, both DLLs): the macro and the constexpr helper (5).
- Start-up log line, server `GameDLLInit` and client `Initialize`: `TFBUILD kind=test side=server` (always printed, `at_console`).
- Test build only (Q6): `CHudTestBuildTag` draws "TEST BUILD" in the top-right corner (small, the HUD colour, 50 % alpha).

### 4.2 Rule for code

- A test-only **command, cvar, entity class, HUD element or self-test** is registered / linked only under `#ifdef TF_DEV_TESTS`
  (whole `*_selftest.cpp` files keep their file-level guard).
- Code that **reads** a test-only cvar uses `tf_build::DebugLevel( cvar )`, which is `0` in a real build (the cvar pointer is null
  there), so the reading code compiles in both builds without scattered `#ifdef`s.
- **Real-game code never depends on a test-only symbol.** Logic shared by both (e.g. the navigation API) is compiled in both; only
  its console front-end and drawing are test-only.
- Log lines (`TFNAV`, `TFNPC`, `TFDROP`, ...) are real-game features (both builds), gated by `developer` / their level as today.

### 4.3 Classification of what exists today

| Item | Where | Today | After P14e |
|---|---|---|---|
| `tf_accuracy_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest`, `tf_occlusion_selftest`, `tf_player_anim_selftest`, `tf_scope_selftest`, `tf_trigger_selftest`, `tf_weapons_selftest`, `tf_test_profile` | client `*_selftest.cpp` | guarded | **test** (unchanged) |
| `tf_test_usermsg`, `tf_test_tp`, `tf_test_give`, `tf_test_ammo`, `tf_test_kill`, `tf_test_drop`, `tf_test_health`, `tf_test_hurt`, `tf_test_vis`, `tf_test_dynlight`, `tf_test_radar` | server `game.cpp`, `tf_occlusion.cpp`, `tf_radar.cpp` | guarded | **test** (unchanged) |
| `tf_dev_backweapon_{id,ofs,ang,fit,print,start}`, `tf_dev_groundweapon_{id,ofs,ang,start,print}`, `tf_dev_muzzle_{dump,shot,life}`, `tf_dev_cam_{yaw,pitch}`, `tf_dev_firemode`, `tf_dev_scope_blur`, `tf_dev_model_pad`, `tf_dev_vis_dump`, `tf_dev_armoury`, `tf_dev_trigger`, `tf_dev_itemaim`, `tf_dev_itemview`, `tf_dev_setpos`, `tf_dev_itempush` (P13o), `tf_hud_test` | client / server (`ClientCommand` ones in `server/client.cpp`) | guarded | **test** (unchanged) |
| `weapon_tf_devprimary` (dev weapon, id 30) | server / shared | guarded | **test** (unchanged) |
| `tf_anim_debug`, `tf_anti_wallhack_debug`, `tf_backweapon_debug`, `tf_groundweapon_debug`, `tf_minimap_debug`, `tf_muzzle_debug`, `tf_netmodel_debug`, `tf_tracer_debug`, `tf_spread_debug` (+ its HUD drawing), `tf_spread_log` | client / server | **always** | **test** (Q4): registration guarded, readers use `DebugLevel` |
| `tf_minimap_dump`, `tf_weapondata_reload` | client | **always** | **test** (Q4) |
| `tf_minimap`, `tf_minimap_*` settings, `tf_minimap_rebake`, `tf_radar*`, `tf_crosshair_*`, `tf_hud_color_rev`, `tf_binds_version`, `tf_backweapon`, `tf_anti_wallhack` and its tuning cvars, `tf_item_push*`, `tf_tracer_{length,offset,speed}`, `tf_weapon_staytime`, `tf_hl_allow`, `give <code>` (P11j) | client / server | always | **real** (unchanged): player or server settings and game features |
| PrimeXT upstream debug cvars / commands (Q5) | upstream | always | **unchanged** |

The CLAUDE.md tuning procedures (`tf_dev_backweapon_*`, `tf_dev_groundweapon_*`) already need a test build; the convention line
(section 8) says so.

### 4.4 Evidence runs (every task from now on)

- Self-tests, `tf_test_*`, `tf_dev_*`, debug drawing and coverage reports: **test build** (`scripts\build-game.bat x64 test`, then
  `set TF_EXPECT_KIND=test` and `scripts\run.bat ...`); every evidence log starts with the `TFBUILD kind=test` line.
- Before a task's PR is merged: also a **real build** (`scripts\build-game.bat x64`) with one smoke run (the feature works, no
  `Host_Error`) and one check that a test command of that task answers `Unknown command`.

## 5. Contract

```cpp
// game_shared/tf_build.h
#pragma once
#if defined( TF_DEV_TESTS )
#define TF_BUILD_KIND_NAME "test"
#else
#define TF_BUILD_KIND_NAME "game"
#endif
namespace tf_build {
#if defined( TF_DEV_TESTS )
constexpr bool kTestBuild = true;
#else
constexpr bool kTestBuild = false;
#endif
constexpr const char *KindName( void ) { return TF_BUILD_KIND_NAME; }
}
// declared per DLL (client: cvar_t from gEngfuncs; server: cvar_t from CVAR_REGISTER); returns 0 when !kTestBuild or cvar == nullptr
int DebugLevel( const struct cvar_s *cvar );     // namespace tf_build, defined in client/tf_build_client.cpp and server/tf_build_server.cpp
```

`scripts\build-game.bat [x64] [game|test]` exit codes unchanged plus: 1 also for an unknown kind. `bin\BUILD_KIND.txt` content: one
word, `game` or `test`, no newline required.

## 6. Files to create / change

| File | Change |
|---|---|
| fork `CMakeLists.txt` | `option(TF_TEST_BUILD ...)`, compile definitions |
| fork `game_shared/tf_build.h` | new |
| fork `client/tf_build_client.cpp`, `server/tf_build_server.cpp` | `DebugLevel`, `TFBUILD` line |
| fork `client/hud_test_build_tag.cpp` (+ registration in `hud.cpp`) | "TEST BUILD" tag (Q6), test build only |
| fork: the files registering the 12 items of the Q4 rows (`client/tf_back_weapon_draw.cpp`, `tf_ground_weapon_draw.cpp`, `render/gl_minimap.cpp`, `entity.cpp`, `hud_spread_debug.cpp`, `events/game_event_utils.cpp`, `tf_weapon_data.cpp`, `server/tf_occlusion.cpp`, `server/game.cpp` for `tf_spread_log`) | guard the registration, read through `DebugLevel` |
| fork `TACTICAL_FORCE.md` | section "Test build and real game (P14e)" replacing the "`CXXFLAGS=-DTF_DEV_TESTS`" advice |
| hl `scripts/build-game.bat` | kind argument / env, build folder per kind, `-DTF_TEST_BUILD`, `BUILD_KIND.txt` |
| hl `scripts/run.bat` | prints the kind, `TF_EXPECT_KIND` check |
| hl `README.md` | build section: real vs test build |
| hl `CLAUDE.md` and the three agent wiring blocks (`.claude/agents/*.md`) | build command `scripts\build-game.bat [x64] [test]` and the convention line of section 8 (kept identical) |
| hl `plans/.../p14e-test-build-flag/evidence/` | logs, screenshots |

## 7. Tests

No automated suite; the self-tests run in the test build. Logged evidence:

1. `scripts\build-game.bat x64` and `scripts\build-game.bat x64 test`: both clean; `BUILD_KIND.txt` = `game` / `test`; `build-game.bat x64 foo`
   exits 1; `TF_BUILD_KIND=test` without argument builds test.
2. Test build, `fy_dust_c11`: `TFBUILD kind=test` on both sides; every existing self-test passes with the same counts as before
   (`tf_weapons_selftest`, `tf_accuracy_selftest`, ...); one `tf_dev_*` and one `tf_test_*` command work; the "TEST BUILD" tag
   screenshot; each Q4 cvar exists.
3. Real build, same map, single-player and listen server + second client: `TFBUILD kind=game`; a cfg typing every command and cvar of
   the "test" rows of 4.3 logs `Unknown command` / no such cvar for each; `give mp7`, crosshair and minimap settings still work; no
   "TEST BUILD" tag; no `Host_Error`.
4. `TF_EXPECT_KIND=test` with a real build installed: `run.bat` refuses with exit 1.
5. Existing tests that must change: **none** (no self-test changes code; they simply run in the test build, as they always did).

## 8. Convention line (proposed text for `CLAUDE.md` and the three wiring blocks)

> - **Test build vs real game:** `scripts\build-game.bat [x64]` builds the real game; `scripts\build-game.bat x64 test` (CMake
>   `TF_TEST_BUILD=ON`, macro `TF_DEV_TESTS`, `tf_build::kTestBuild`) builds the test game. Every self-test, `tf_test_*` / `tf_dev_*`
>   command, dev weapon, debug cvar and debug drawing is compiled only in the test build (`#ifdef TF_DEV_TESTS`; readers use
>   `tf_build::DebugLevel`); real-game settings, the game logic they exercise and the `TF...` log lines are in both. Evidence runs use
>   the test build (`TF_EXPECT_KIND=test`); every PR also gets a real-build smoke run.

## 9. Risks

- A real-game code path accidentally reading a test-only symbol breaks only the real build: hence the real-build step before every
  merge (4.4).
- Same install for both kinds (Q2): forgetting which is installed; mitigated by `BUILD_KIND.txt`, the log line, the tag and
  `TF_EXPECT_KIND`.

## 10. Done when

Both kinds build clean; the 7 evidence logged; `TACTICAL_FORCE.md`, README, CLAUDE.md and the wiring blocks updated; fork PR merged
and tagged `tf-base-72`; hl PR (scripts, docs, gitlink, evidence) merged.
