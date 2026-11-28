# P1 implementation plan: build and run PrimeXT on the pinned FWGS engine (x86 + x64), incl. multiplayer

Source of truth: section 7 "P1" of `../primext-investigation.md` (task description and design in
one). Approved 2026-11-28: Option A accepted, spike may run (Q1, Q8 = yes). Extra scope from the
human: Tactical Force must support single-player AND multiplayer, so the spike validates MP.

STATUS: PLAN ONLY. Nothing has been built or downloaded.

## 1. Changes

- **Committed files changed: none.** No fork, no submodule, no engine edit, no commit.
- Clone: `https://github.com/SNMetamorph/PrimeXT` `--recursive` at master `64fe05d5` (the commit the
  doc was written against; record the SHA actually used) into `d:\big-projects\hl\.tools\primext-spike\src`.
  `.tools\` and `dist\` are already ignored through `.git/info/exclude`, so `git status` stays clean.
- Build dirs: `.tools\primext-spike\build\x86`, `...\build\x64`.
- vcpkg binary cache: `.tools\vcpkg-cache` (set `VCPKG_DEFAULT_BINARY_CACHE`; `VCPKG_ROOT` unset so the
  submodule vcpkg is used).
- Install output: `dist\x86\primext\`, `dist\x64\primext\` (next to the existing engine, which is kept as
  is; a separate game folder, so `tactical-force\` is not touched). `game_dir\*` is copied into it.
- Throwaway scripts (not committed) in `.tools\primext-spike\scripts\` (`build.bat <arch>`, `run-*.bat`).
- Logs and evidence: `plans\2026-11-23_2026-11-27\p1-primext-spike\evidence\` (build logs, engine.log
  excerpts, console dumps, screenshots, numbers). These live in the plans folder, which is the
  deliverable; whether to commit them is the human's call (nothing is committed by me).
- Results report: `plans\...\p1-primext-spike\results.md` (new). Appending to `primext-investigation.md`
  section 8 is the architect's file and is being edited in parallel, so I do NOT touch it; the
  architect folds in `results.md`.
- Optional engine variant (build only, no source edit): a **dedicated-server engine** (`xashds.exe`,
  waf `-d`/`--dedicated`) in a scratch build dir `.tools\primext-spike\ds-engine\<arch>` from the
  unmodified pinned `engine\xash3d-fwgs`, output to `.tools\primext-spike\ds\<arch>`. It writes only
  the git-ignored waf `build` folder, as `build-engine.bat` already does (the waf `-o` option, so
  the existing `build\x86` is not disturbed). Existing `dist\<arch>` engine files are not overwritten.

No DB, no HTTP API, no env vars added to the repo (README/.env.example: no change). Optional runtime
vars used only by me: `VCPKG_DEFAULT_BINARY_CACHE`. No secrets involved.

## 2. Steps and commands

Toolchain: VS 2022 BuildTools at `C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools`
(MSVC 14.44, bundled CMake and Ninja; `cmake`/`ninja` are not on the plain PATH, so every command runs
after vcvars32/vcvars64, as `build-game.bat` does). Free disk: 186 GB on D:. HL data: `D:\Games\valve`.

0. **Preflight:** confirm vcvars paths, network reach to github.com, free disk, git status clean,
   `dist\x86\xash3d.exe` and `dist\x64\xash3d.exe` exist (they do). Record GPU/driver and OpenGL
   version (needs GLSL, VAO). Record the engine pin SHA `git -C engine/xash3d-fwgs rev-parse HEAD`
   (expect `bc1b4515`) and that the submodule is clean.
1. **Clone:** `git clone --recursive https://github.com/SNMetamorph/PrimeXT .tools\primext-spike\src`;
   record SHA; check that `external\vcpkg` and `external\tracy` are populated.
2. **Configure + build x64 first** (it is the lower-risk arch, and it proves the pipeline), from a
   vcvars64 prompt:
   ```
   cmake -G Ninja -S src -B build\x64 -DCMAKE_BUILD_TYPE=RelWithDebInfo ^
     -DVCPKG_TARGET_TRIPLET=x64-windows-static -DGAMEDIR=primext -DBUILD_GAME_LAUNCHER=OFF ^
     -DENABLE_PHYSX=ON -DBUILD_UTILS=OFF -DCMAKE_INSTALL_PREFIX=d:\big-projects\hl\dist\x64
   cmake --build build\x64 --target install
   ```
   Time the whole run with timestamps (cold build, vcpkg cache empty). Keep the full log.
   Then repeat from a vcvars32 prompt for x86 (`x86-windows-static`, `build\x86`, prefix `dist\x86`).
   Then a warm re-build of each (vcpkg cache hit) to give the incremental number.
   Go/no-go note: if `-DENABLE_PHYSX` / `BUILD_UTILS` option names differ, read `CMakeLists.txt`
   and use the actual names; record the deviation. Utils are built once on x64 (`-DBUILD_UTILS=ON`)
   only if time allows, as a bonus data point for P3/P5, not a pass criterion.
3. **Runtime data:** `xcopy game_dir\* dist\<arch>\primext\` (with `/e /y`, but NOT over the DLLs).
   Check `primext\gameinfo.txt` (`gamedll "bin/server.dll"`, `dllpath "bin"`), `glsl\`, `gfx\`, `scripts\`.
4. **Static checks:** PE machine type of `bin\client[_amd64].dll` / `bin\server[_amd64].dll` via
   `dumpbin /headers` (x86 = `14C`, x64 = `8664`); DLL dependency scan (`dumpbin /dependents`) for
   missing runtime DLLs (the static CRT and static PhysX should leave none); file sizes.
5. **Single-player runs (each arch):**
   `cd dist\<arch> && xash3d.exe -rodir D:\Games -game primext -dev 2 -console -windowed +map c1a0`.
   Capture `engine.log` / console. Checks in section 3 (SP).
6. **Multiplayer runs (x64 first, then x86; details in section 3 MP).**
7. **Write `results.md`** with a per-check pass / fail / not-testable-headless table, evidence paths,
   the measured numbers and a verdict: A both arches / A x64-only / C.

## 3. Test cases, evidence, pass criteria

"Headless" here means: I can drive the engine through its console / command line and read logs, but I
cannot look at the screen. Anything that needs a visual judgement is recorded as
**not-testable-headless** unless I can prove it from logs or a screenshot file. Screenshots may be
taken with the engine `screenshot` command and read back as images, which makes several visual checks
testable. The human is asked to eyeball the rest in a short checklist (section 5).

### 3.1 Build (x86 RelWithDebInfo, x64 RelWithDebInfo; same criteria)

| ID | Check | Evidence | Pass | Fail |
|---|---|---|---|---|
| B1 | vcpkg bootstrap + deps (fmt, imgui, PhysX 4.1.2) build | build log tail | exit code 0 for the arch | any vcpkg error (record the package and port log) |
| B2 | Configure + compile + link + install | build log, `dist\<arch>\primext\bin\` listing | `server` and `client` DLLs installed, exit 0 | compile or link error |
| B3 | PE machine type | `dumpbin` output | x86: `14C` for both DLLs; x64: `8664` | mismatch |
| B4 | Library naming | file names | `client.dll`/`server.dll` (x86), `*_amd64.dll` (x64), matches what the engine loads | engine cannot find them (see R1 below) |
| B5 | First (cold) build time | timestamps | recorded (no threshold) | n/a |
| B6 | Warm rebuild time | timestamps | recorded | n/a |
| B7 | Repo untouched | `git status --porcelain` in `hl`, and in the engine and game submodules | empty | any change (report it, revert my own change) |

**x86 Release specifics:** the build type is RelWithDebInfo (what upstream calls "release"). The
doc's R1 risk (PhysX `x86-windows-static` is only proven in upstream Debug). A genuine
`-DCMAKE_BUILD_TYPE=Release` variant is tried only if RelWithDebInfo fails or is suspected to hide a
problem (optional B8). Result per arch: **PASS** only if B1 to B4 and B7 pass.

### 3.2 Single-player run (per arch, `+map c1a0`, then `c1a1`, `c2a5`)

| ID | Check | Evidence | Pass | Fail |
|---|---|---|---|---|
| S1 | Engine loads PrimeXT game DLLs | console log | no `Host_Error`, no "can't load" / `LoadLibrary` failure, map reaches in-game state | any error / crash |
| S2 | Custom renderer active | console log, `engine.log`, screenshot | no "Custom renderer disabled"; renderer banner / GL feature lines present | disabled or fallback to classic |
| S3 | PhysX initialised (server) | server console log lines mentioning PhysX | init line present, no error | missing or error |
| S4 | Map `c1a0`, 5 min idle + scripted movement: no crash, no error flood | log, `engine.log` size, process alive | alive 5 min, log not spamming | crash or error flood |
| S5 | `c1a0` to `c1a1` level transition | log (`changelevel` / `Loading map`) | arrives in `c1a1` | crash or hang |
| S6 | Save / load | `save s1`, `load s1` via console, log | state restores, no error | crash or error |
| S7 | Flashlight shadows | screenshot with `impulse 100` in a dark spot | shadow visible in the image | none (if unclear: not-testable-headless, human check) |
| S8 | x86 memory after `c2a5` | Working Set and Private Bytes from `Get-Process`, taken after load and after 2 min | recorded; **pass** if well below the 2 GB (non-LAA) / 4 GB (LAA) ceiling and stable | out of memory, or steady growth to the ceiling |
| S9 | x64 memory after `c2a5` | same | recorded, no pass bar | n/a |
| S10 | Frame time | `fps_max`/engine `r_speeds` / `net_graph` fps readout | recorded | n/a |

### 3.3 Multiplayer (the new scope)

Setup: all on one machine (two or three processes), loopback. The listen server is the first client
(`xash3d.exe ... -game primext +maxplayers 4 +map <map>` or `map <m>` after `maxplayers 4` in console);
the second client is a second `xash3d.exe` instance with a different `-port` and `+connect 127.0.0.1:27015`.
(Two instances share `dist\<arch>`; the second gets its own `-port 27006` to avoid port clashes.)
Map choices: a vanilla HL deathmatch map from `D:\Games\valve` (e.g. `crossfire`, `stalkyard`
if present; `c1a0` as a coop-less fallback) and, for PhysX and lights, **a PrimeXT demo map is not
available** (the content pack is a manual Drive download). So the sync tests use entities spawned by
console commands (`impulse 101`, `give`, `ent_create`-style or physics prop spawn) if PrimeXT
exposes any; if none exist the PhysX and lights sync is reported **not-testable** with the reason.
I'll check `game_dir` and `server` sources for such commands in step 0 and list them.

| ID | Check | Evidence | Pass | Fail / other |
|---|---|---|---|---|
| M1 | PrimeXT reports multiplayer capability (`maxplayers` accepted, `gameinfo` MP keys, deathmatch `mp_`/`deathmatch 1` cvar path in server code) | console, source grep | `map` with `maxplayers 4` starts with `deathmatch 1` and no error | refuses to start, or SP-only |
| M2 | **Listen server** starts (x64, x86) | server log "Server started", client in-game | player spawns, runs 2 min without error | crash / error |
| M3 | **Second client joins** a listen server | second console `connect 127.0.0.1`; first console `status` | `status` lists 2 players; the second reaches `active` state; no delta / resource mismatch ("bad delta", "Host_Error", "Overflow"), entities visible in a screenshot taken from client 2 | any of those. Note mixed arch (x86 client on x64 server) is also tried once: should work (same protocol and `delta.lst`), informational |
| M4 | Both players see each other / movement replicates | screenshot from client 2 shows player 1 model; `status` positions; `net_graph` | model visible, position matches within noise | invisible / frozen |
| M5 | **Dedicated server** | Does PrimeXT produce one? Server DLL is a game DLL, so a dedicated server is the engine (`xashds` or `xash3d -dedicated`) loading `bin\server*.dll`. Test: build `xashds` per section 1 (unmodified engine), run `xashds -game primext +maxplayers 4 +map <m>`, join with a normal client. Check that PrimeXT's server DLL needs nothing client-side (renderer, ImGui) | server log, `status` from client | server runs headless, client joins and plays 2 min: PASS. If the server DLL needs GL/client code, or crashes without a renderer: FAIL with the reason. If the upstream project documents that dedicated mode is unsupported: FAIL (documented) |
| M6 | **PhysX state sync** between two clients | spawn a movable PhysX prop (as above), push it on client 1, then `screenshot` on both clients at several times, compare the prop pose in the two images and the entity origin by a server-side query (`ent_*` / `status`/`dumpents` if available) | both clients show the prop within a small tolerance after it settles; no jitter flood in the log | divergence or the prop is client-invisible. If no spawnable physics entity can be reached without a map: **not-testable** (human spot check with a physics map) |
| M7 | **Dynamic lights sync** | `env_dynlight` / projected light entity is needed; same note as M6. The flashlight (`impulse 100`) of player 1 should appear on client 2 | player 1's flashlight light and shadow visible in client 2's screenshot | missing: FAIL (if the light entity works in SP but not in MP); no entity available: **not-testable** |
| M8 | **Bandwidth** | `net_graph 3` (in/out kb/s) on client and server with 1, 2 players, idle and moving; engine `net_speeds` / `sv_` `status` rate counters, plus `cl_updaterate`, `rate` cvars, and `net_graph` snapshots via screenshot | numbers recorded (idle, moving, with the physics prop active) at 1 and 2 clients and a note whether `rate`/`sv_maxrate` limits clip (choke / loss) ; **pass** if steady-state per-client < 50 kB/s and no choke at the default `rate` (heuristic, adjustable by the human) | choke, loss, or overflow at 2 players. A rough guide only: no 16-player load test is possible on one machine, so the per-entity cost is extrapolated and labelled as such |
| M9 | `delta.lst` custom fields (extended entity data) do not break the join to a vanilla-client or a version mismatch | log | join OK | "bad delta" |
| M10 | Disconnect / reconnect and map change with two clients | log | both follow, no crash | crash |
| M11 | x86 listen server memory with 2 clients | process counters | recorded | OOM |

Per arch: M2 to M4 and M8 are run on x64 and x86. M5 is run with the x64 engine, then repeated on
x86 if the x64 run passes. M6 and M7 are run on x64, and repeated on x86 only if they were testable.

### 3.4 Verdict rules

- **x64: PASS** = B1 to B4, B7, S1 to S6 pass. **x86 Release: PASS** = same plus S8 pass.
- **MP pass** (per arch) = M2, M3, M4 pass; M5, M6, M7, M8 reported with their own result. A FAIL
  on M5 (dedicated) is **not** fatal for the spike, it is a finding that the human weighs against the
  need for a dedicated server. M6/M7 FAIL is a significant finding for Option A.
- Not-testable items are listed with the exact reason and what the human needs to do.

## 4. Existing tests touched

None. There is no automated test harness; no test is changed.

## 5. Risks, blockers, assumptions

1. **First build is long and needs network** (vcpkg + PhysX per arch, the doc says 15 to 40 min each).
   Runs in the background, one arch at a time. Needs github.com and vcpkg mirror access; I'll stop and
   report if it is blocked (proxy, firewall).
2. **Interactive GUI.** The engine opens a window, so S7, M4, M6, M7 rely on screenshots read back as
   images; a visual judgment beyond that is **not-testable-headless**, given to the human as a
   checklist (about 10 min).
3. **Two or three engine instances on one GPU** compete; timings and bandwidth are then only
   indicative.
4. **No PrimeXT demo content** (Google Drive download is a manual human step, and its licence is
   unstated, so I won't fetch it). PhysX and dynamic-light sync need a map with those entities. If you
   can drop the demo pack (or any compiled PrimeXT map) into `d:\big-projects\hl\.tools\primext-spike\content\`,
   M6 and M7 become testable; otherwise they stay limited to what console-spawnable entities allow.
   **This is the one thing I'd like you to decide:** provide a PrimeXT map, or accept "not-testable".
5. **Spirit-lineage `deathmatch`**: HL MP maps and weapons in PrimeXT may behave differently from
   vanilla; I report observations but do not fix anything.
6. **Dedicated engine build** needs an extra waf configure with `-d` (an unmodified engine build,
   scratch output). It will not change `dist\` or the pinned submodule. Confirm that is OK (the doc
   only mentions the normal engine build).
7. **Disk/time:** ~5 to 10 GB for vcpkg and build trees, within the 186 GB free.
8. The doc names `-game primext` and `GAMEDIR=primext` for the spike; the final name
   `tactical-force` is P3/P4, so no rename now.

## 6. Report back from the spike (when it runs)

Phase, files created (all under `.tools\`, `dist\` and this plans folder), DB diagram: unchanged, env
vars: none added, test summary as the table in `results.md`, build and lint: n/a beyond the PrimeXT
build, PR: none (no commit, per constraints).
