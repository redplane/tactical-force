# P14b — common waypoint navigation: implementation plan

Phase: PLAN, approved; amended 2026-12-01 for P14e (test-build rule, section 6). Implementation HELD until P14e is merged and the coordinator gives the go. Contract: `architecture-design.md` (APPROVED 2026-12-01), sections 4-7.
Nothing is created, branched or committed yet.

## 1. Branch / PR plan

1. Fork `redplane/PrimeXT`: branch `tf/p14b-waypoint-navigation` from P14e's tag `tf-base-72` (re-check the latest tag at start); P14b tags `tf-base-73`. All
   code below. Commits touching ported files carry `Ported-from: CCNHsK-Dev/SyPB@4c364fb <file>`. PR into the fork's `master`,
   merge, tag `tf-base-73`.
2. `hl`: branch `features/p14b-waypoint-navigation` from `main` (stacked on P14a and P14e, which merge first, since the smoke runs need `maps/de_dust2_cz.pwf`). Changes: `game/primext` gitlink bump, `NOTICE.txt`, evidence, this plan.
   PR ready for review, then merge once tests pass (merge authorization on file).

## 2. Changes (exact paths)

### Fork (`game/primext/`)

New, pure and engine-free (compiled into both DLLs):

| File | Content | SyPB source ported (`4c364fb`) |
|---|---|---|
| `game_shared/nav/tf_nav_types.h` | `Vec3`, `Ability` bits and masks, `AbilityName`, `FormatAbilities` (header-inline or in graph.cpp), node / link / derived flags, `MoveStyle`, constants | flag values from `Project SyPB/version.h:49`, `core.h` |
| `game_shared/nav/tf_nav_pwf.{h,cpp}` | `Parse` of a `.pwf` buffer (byte-wise little-endian reads), `LoadError`, `LoadErrorName`, `Header`; ignores self / out-of-range / duplicate links, counts `pathNumber` mismatches | `core.h` `WaypointHeader` / `Path`; `waypoint.cpp` `Waypoint::Load :1250` (checks: magic, version 7, count 1..1024, size, map name case-insensitive) |
| `game_shared/nav/tf_nav_graph.{h,cpp}` | `Graph` (nodes, links, `NodeAllowed`, `LinkAllowed`, `NearestCandidates`, `Analyse` via iterative Tarjan SCC, `Report`), `StyleFor`, `PickRandomNode` | `Waypoint::FindNearest :174` (candidate scan by distance); rules are new (abilities) |
| `game_shared/nav/tf_nav_search.{h,cpp}` | A* with binary heap, ability mask, `IEdgeFilter`, crouch cost x3, `SearchScratch`, `EdgeBlacklist`, `SearchResultName` | `navigate.cpp:648` `PriorityQueue`, `Bot::FindPath :886`, `GF_Cost` family (distance part only, no team danger) |
| `game_shared/nav/tf_nav_follow.{h,cpp}` | `PathFollower`, `Steer`, `AgentState`, `FollowParams`, `IReachProbe`; reach, advance, corner skip, wayzone offset (seeded LCG, no global RNG), stuck detection, re-plan counter, `RemainingWindow` | `Bot::DoWaypointNav :425`, `SetWaypointOrigin :1215`, `HeadTowardWaypoint :1647`, `CheckTerrain :2302` |

New, server adapter (engine calls):

| File | Content | SyPB source ported |
|---|---|---|
| `server/nav/tf_nav_world.{h,cpp}` | cvars (`tf_nav`, `tf_nav_show`, `tf_nav_show_radius`, `tf_nav_debug`), `LevelInit` (load `maps/<map>.pwf` via `fs::LoadFileToBuffer`, parse, derive floor point by down trace, `InWater` by `POINT_CONTENTS`, `DropLink`, log the `TFNAV load` line), `LevelShutdown`, `StartFrame` (search budget 8 per frame), `NearestReachableNode` (graph candidates + `TRACE_HULL`), `FindPath` (filter = learned table + agent blacklist), `ReportStuck` (per ability mask, 2 failures = blocked until map change), `HullProbe`, `ToVector` / `FromVector`, commands `tf_nav_info`, `tf_nav_nearest`, `tf_nav_path <from> <to> [mask]`, `tf_nav_reload` | `Waypoint::IsNodeReachable :1491`, `IsDeadlyDrop :2077` (re-expressed as hull probe and drop test) |
| `server/nav/tf_nav_debug.{h,cpp}` | `tf_nav_show` drawing (`TE_BEAMPOINTS`, max 64 per 0.5 s, host only, colours per flag, blocked links white at level 2), last-path drawing for 10 s | none |

New, self-test:

| File | Content |
|---|---|
| `client/tf_nav_selftest.cpp` | `tf_nav_selftest` console command (client DLL, same registration pattern as `tf_occlusion_selftest.cpp`), prints `tf_nav_selftest: N passed, M failed` |

Changed:

| File | Change |
|---|---|
| `server/CMakeLists.txt` | `file(GLOB NAV_SHARED_SOURCES "${CMAKE_SOURCE_DIR}/game_shared/nav/*.cpp")`, `file(GLOB NAV_SOURCES "nav/*.cpp")`, appended to `SVDLL_SOURCES`; add `"nav"` to the include dirs (next to `"weapons"`, line ~119) |
| `client/CMakeLists.txt` | same shared glob appended to the client sources; add `"tf_nav_selftest.cpp"` next to `tf_occlusion_selftest.cpp` (line ~45); `game_shared/nav` include path |
| `server/game.cpp` | `tf_nav_world::RegisterCvars();` next to `TF_Occlusion_RegisterCvars();` (line ~738) |
| `server/client.cpp` | `ServerActivate` -> `tf_nav_world::LevelInit()` (after entities spawn), `StartFrame` hook -> `tf_nav_world::StartFrame()` (next to `TF_Occlusion_StartFrame`, ~859), `ServerDeactivate` -> `LevelShutdown()` |
| `client/` command registration | register `tf_nav_selftest` at the same place the other self-tests register |
| `TACTICAL_FORCE.md` | new section "Waypoint navigation (P14b)": `.pwf` format, abilities, cvars, commands, `TFNAV` log lines, bot readiness note |

No engine change, no `delta.lst`, no user message, no HL node graph use. No weapon, so no FGD / back-weapon / ground-row files apply.

### hl repo

| File | Change |
|---|---|
| `content/tactical-force/licenses/NOTICE.txt` | credit SyPB (CCNHsK-Dev, GPL-3.0) and its YaPB / POD-bot lineage; list the ported areas (file format, A*, nearest search, follower logic) |
| `game/primext` | gitlink bump to the new tag |
| `plans/2026-11-30_2026-12-04/p14b-waypoint-navigation/evidence/` | logs and screenshots (section 4) |
| this folder | `implementation-plan.md` |

Database impact: none. New environment variables: none (four server cvars only, documented in `TACTICAL_FORCE.md`).

## 3. Test cases

There is no automated suite; the tests are the pure self-test (`tf_nav_selftest`, the contract of design 7.1) plus logged runs. Each group is one function in `client/tf_nav_selftest.cpp`, and every branch of the pure module is hit:

- `TestPwfParse`: valid 3-node buffer round-trips every field (flags, origin, radius, camp floats, links, link flags, jump velocity, distance, header map and author); one case per `LoadError` (size < 80 = `TooShort`, bad magic, version 6 and 8, count 0 and 1025, size != 80 + n x 204, map mismatch; map match ignoring case = `None`); self-link, link index >= count and duplicate link ignored and counted; `pathNumber` mismatch counted; `LoadErrorName` for every value; null `Header*` accepted.
- `TestAbilityRules`: each row of design 4.2 with and without the ability (walk / run required, crouch, ladder, lift never, water via derived flag, jump and double-jump links, drop link, ignored links); `AbilityName` / `FormatAbilities` including empty mask and small output buffer.
- `TestSearch`: straight line; shorter of two routes; crouch route taken with `CrouchMove` when shorter after x3, avoided without; jump link only with `Jump`; one-way link; `NoPath` across a jump-only gap for `kAbilityFootOnly`; `BadStart` / `BadGoal` (out of range, disallowed node); `Disabled` (mask 0); start == goal = 1-node path with cost 0; `IEdgeFilter` blocking a link; distance <= 0 falls back to 3D distance; 1 024-node grid corner-to-corner count and cost; scratch reuse across calls gives identical results; `SearchResultName`.
- `TestCoverage`: SCC counts on a hand-made graph (two components, one-way bridge), empty graph, mask with no allowed nodes; `PickRandomNode` stays in the start component, honours `minDist`, -1 when no candidate, roll 0 = first and roll just below 1 = last candidate.
- `TestNearest`: sorted by distance, `maxDist` cutoff, `maxOut` cap, disallowed nodes skipped, empty graph.
- `TestFollower`: reach rule (2D distance and height limit, both sides of each); advance; corner skip allowed and refused by the fake probe; wayzone offset within 0.5 x radius, only for radius >= 32, rejected offset falls back to the floor point, deterministic for a seed; stuck after 1 s under 8 u, reported once with the link, not while on a jump link in the air; `Failed` after 3 failed `NoteReplan(false)`, counter reset by `NoteReplan(true)`; `Arrived` at the last node; `Idle` before `Start` and after `Clear`; `RemainingWindow` (clamped to max); `StyleFor` for `Run` / `Walk` / `Crouch` / `Jump` (with velocity) / `Ladder` / `Swim` / `Drop`.
- `TestBlacklist`: entry expires at its time, capacity 4 replaces the oldest, `Clear`.
- `TestRealFile`: reads `maps/de_dust2_cz.pwf` through the client file system if present (else prints `skipped`, not a failure): 477 nodes, 2 709 links, 23 jump, 35 crouch; foot-only largest component 419 (usable nodes 442).

The server adapter (engine calls) cannot run in the pure self-test. Its branches are covered by logged runs (design 7.2), recorded in `evidence/`:

1. Single-player `+map de_dust2_cz`: `TFNAV load` line with expected counts; `tf_nav_info` for `walk|run` and for mask 127; `tf_nav_show 2` screenshots (CT spawn, mid, B tunnels with crouch nodes); `tf_nav_path 0 <B-site node> 3` logs and draws; same with mask 127 uses jump links; `tf_nav_nearest`; `tf_nav_reload`; `tf_nav 0` gives "not loaded".
2. `+map fy_dust_c11` (no `.pwf`): `result=missing`, `tf_nav_info` says "not loaded", no error.
3. Copy of the file with a changed map name in the header: `result=MapNameMismatch`; a truncated copy: `result=SizeMismatch` (temporary files, not committed).
4. Listen server (`+maxplayers 4`) with a second client on de_dust2_cz: no `Host_Error`, drawing only on the host.
5. Budget and stuck paths: `tf_nav_path` issued more than 8 times in one frame via a console alias returns `Busy` for the surplus; `ReportStuck` called twice (via a dev command in `tf_nav_world`, `tf_nav_stuck <from> <to> [mask]`, hidden behind `tf_nav_debug 1`) lists the link as blocked in `tf_nav_info` and routes around it.

Existing tests touched: none. Gate: clean x64 build (`scripts\build-game.bat`), `tf_nav_selftest` shows 0 failed, logged runs show no `Host_Error`.

## 4. Decisions in this plan beyond the design (please confirm or correct)

- Added a small dev command `tf_nav_stuck` (only active with `tf_nav_debug >= 1`) so the learned-walkability branch can be exercised before P14c exists. Not in the design's command list; drop it if you prefer.
- SyPB sources: I plan to read them in a temp-folder clone (outside the repo) while porting; the design's line references are used as the starting points and will be re-checked against `4c364fb`.
- `TestRealFile` runs from the client DLL, so it needs the `.pwf` readable by the client file system; if that fails in practice, the real-file counts move to the server `tf_nav_info` evidence instead.
- Both ability-mask arguments of `tf_nav_path` accept decimal or `0x` hex.

## 5. Questions for the human

None blocking. The only open dependency is that P14a's `maps/de_dust2_cz.pwf` must exist before the smoke runs (not before coding and the self-test).

## 6. Amendment 2026-12-01: test build vs real game (P14e) - delta

Source: `p14e-test-build-flag/architecture-design.md` and the "Amendment" in this task's `architecture-design.md`. Mechanism: CMake
option `TF_TEST_BUILD` (default OFF) defines the existing macro `TF_DEV_TESTS`; `game_shared/tf_build.h` gives `tf_build::kTestBuild`
and `tf_build::DebugLevel( cvar )` (0 in a real build). Test-only code is registered under `#ifdef TF_DEV_TESTS`.

**Gating (changes to section 2):**

| Item | Build |
|---|---|
| `game_shared/nav/*`, `tf_nav_world::LevelInit / LevelShutdown / StartFrame / Loaded / Graph / NearestReachableNode / FindPath / ReportStuck / HullProbe`, learned walkability, search budget, the `TFNAV load` line | both |
| cvars `tf_nav`, `tf_nav_show`, `tf_nav_show_radius`, `tf_nav_debug` | test only. `RegisterCvars` registers them under `#ifdef TF_DEV_TESTS`; the real build always navigates and reads them through `tf_build::DebugLevel` / a constant (null cvar = defaults: on, no display, no debug) |
| commands `tf_nav_info`, `tf_nav_nearest`, `tf_nav_path`, `tf_nav_reload`, `tf_nav_stuck` | test only (`AddServerCommand` under `#ifdef TF_DEV_TESTS`). `tf_nav_stuck` no longer needs `tf_nav_debug >= 1`: the build kind is the gate |
| `server/nav/tf_nav_debug.{h,cpp}` | file body under `#ifdef TF_DEV_TESTS`; `tf_nav_world::StartFrame` calls the drawing only inside the same guard |
| `client/tf_nav_selftest.cpp` | file-level `#ifdef TF_DEV_TESTS`; client `CMakeLists.txt` entry stays (empty object in a real build, same as the other self-tests) |
| `TFNAV` path / follower log lines (debug levels 1-2) | test build only (via `DebugLevel`); the `TFNAV load` line stays in both |

Real-game code (the NPC adapter of P14c) must not depend on any test-only symbol; the core API above is compiled in both builds.

**Other deltas:**
- Branch base `tf-base-72` (P14e), new tag `tf-base-73`; hl PR stacked on P14a + P14e.
- Build / evidence: `scriptsuild-game.bat x64 test`, then `set TF_EXPECT_KIND=test` and `scriptsun.bat x64 +map ...`; every evidence log starts with the `TFBUILD kind=test` line. Self-test and all 7.2 runs (info, show, path, nearest, reload, stuck, budget, corrupted copies) use the test build.
- Real-build check before merge (extra evidence): `scriptsuild-game.bat x64` (clean), single-player and listen-server smoke run on de_dust2_cz with the `TFNAV load` line and no `Host_Error`; a cfg typing `tf_nav_info`, `tf_nav_nearest`, `tf_nav_path`, `tf_nav_reload`, `tf_nav_stuck`, `tf_nav_selftest` and the four cvars answers `Unknown command` / no such cvar for each. Also confirm the real build links (no test-only symbol referenced from real code).
- Tests: no change to the test cases of section 3 (the pure self-test and the logged runs, now in the test build). `TestRealFile` still skips without the `.pwf`.
- Files: no new file; guards added to those already listed. `TACTICAL_FORCE.md` notes which `tf_nav_*` items are test-only.
- Existing tests touched: none. DB / env vars: none.

## 7. Implementation result (2026-12-01)

Fork branch `tf/p14b-waypoint-navigation` (from `tf-base-72`), tag `tf-base-73`. Files exactly as in section 2; no file outside the plan was added.

**Verification** (evidence in `evidence/`):
- `build-test.log`: `scripts\build-game.bat x64 test`, clean. `build-game.log`: `scripts\build-game.bat x64` (real build), clean, links without any test-only symbol.
- `run-test-sp-dust2.log` (TF_EXPECT_KIND=test, de_dust2_cz, single-player): `tf_nav_selftest: 125 passed, 0 failed` (real file included); the `TFNAV load` line; `tf_nav_info` with coverage for walk|run, +jump, +crouch/jump/drop and all abilities; `tf_nav_nearest`; `tf_nav_path 0 300` for masks 3, 11, 127 and `here`; budget (`Busy` for the 9th and 10th search in one frame); `tf_nav_stuck` twice routes around the link (`blocked=1`, path 30 -> 31 nodes); `tf_nav_reload`.
- `run-test-corrupt.log`: `result=MapNameMismatch` (copy of the file renamed to another map) and `result=SizeMismatch` (truncated copy). `run-test-missing.log`: `result=missing`, `tf_nav_info: not loaded`. The temporary copies were deleted.
- `run-test-mp.log`: listen server (`+maxplayers 4`) with a second client, `players : 2 active`, `tf_nav_show 2` and `tf_nav_path here` on the host, no `Host_Error`.
- `run-game-sp.log`, `run-game-mp.log`: real build, `TFBUILD kind=game`, the `TFNAV load` line present, every `tf_nav_*` command and cvar answers `Unknown command`; listen server with a second client, no `Host_Error`.
- Screenshots (`show2-ct-spawn.jpg`, `show2-crouch-nodes-yellow.jpg`, `path-magenta.jpg`): `tf_nav_show 2` (nodes and links green, crouch yellow) and a path drawn by `tf_nav_path`; JPEG copies of 1200 x 675.

**Deviations from the design (all small):**
1. The real file has **2 708 links and 22 jump links** after the load rules, not 2 709 / 23: waypoint 366 has a jump-flagged **self-link** (slot 4 -> 366), which the design says to ignore (`ignored=1`). `TestRealFile` asserts 2 708 / 1 ignored / 22 jump.
2. The **drop** rule is a floor walk along the link (a point trace down every 16 u: no floor within a step below = a ledge), not "target floor more than 18 u lower". The simple rule marked 366 slope and stair links as drops (foot-only largest component 180 of 442). The walk marks 162 links; in-game foot-only coverage: 442 usable waypoints, 25 components, largest 412 (pure file 419; the 7 waypoints difference are the genuine drops).
3. The cvar variable is `tf_nav_on` (its name is `tf_nav`) because `tf_nav` is the namespace; the debug drawing namespace is `tf_nav_draw` for the same reason.
4. `tf_nav_path` accepts `here` for the nearest reachable waypoint to the host (for screenshots); `TFNAV load` has an extra `drop=` field.
5. The listen-server second client ran from a second instance of the same install (a stale `.tools\p11o\client2` copy stalls at "Verifying resources").
