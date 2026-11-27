# Stack investigation — Xash3D FWGS + hlsdk-portable

- **Date:** 2026-11-28 (Saturday, filed under the week 2026-11-23 to 2026-11-27)
- **Author:** architect agent
- **Status:** **BUILT — x86 and x64, engine and game DLLs.** Runtime layout is ready in
  `dist\x86` and `dist\x64`. The game data (`valve\` from Steam Half-Life) is still to be added by
  the human (see §6).

## 0. Decisions (human, 2026-11-28)

| # | Decision |
|---|---|
| D1 | Toolchain approved and installed with winget: VS 2022 Build Tools (C++ workload) + Python 3.14. SDL2 2.32.10 (VC) kept project-local in `.tools\SDL2_VC`. |
| D2 | Game data: the human adds Steam Half-Life's `valve\` folder later. The layout is prepared now. |
| D3 | The product is a **free, non-commercial mod**, so the Valve HL1 SDK License is acceptable (free distribution only; ship the Valve LICENSE file). |
| D4 | Build **both x86 and x64**. They use separate build dirs (`build\x86`, `build\x64` in each clone) and separate outputs (`dist\x86`, `dist\x64`). |
| D5 | **Xash3D FWGS is NOT modified.** It is used as-is from upstream FWGS and pinned to an upstream commit, later as a submodule pointing **directly at FWGS, with no fork**. |
| D6 | **All development (game modes, weapons, HUD, entities) happens in `game\hlsdk-portable`.** It will be forked to **`https://github.com/redplane/hlsdk-portable`** and become a submodule pointing at that fork. The fork, remotes and submodules are **not created yet** and need a separate go-ahead. |
| D7 | hlsdk base branch: **`master`** (vanilla-compatible). |
| D8 | Until D5/D6 are executed: plain clones, ignored through `.git/info/exclude`. |

## 1. Stack summary

| Piece | Repo | Role in `hl` | Language / build | License |
|---|---|---|---|---|
| Engine | `FWGS/xash3d-fwgs` (pinned to master `bc1b4515e1f61ebdb76465b498aec1bedde12217`, 2026-11-24) | **Pinned, unmodified dependency.** GoldSrc-compatible engine: renderer, sound, input, VFS, networking, menu. It loads game DLLs that use the HLSDK ABI. | C, **waf** (Python), MSVC, SDL2 | **GPL-3.0-or-later** (per-file headers). We distribute it unmodified, with the corresponding source available upstream at the pinned commit. |
| Game code | `FWGS/hlsdk-portable` (master `b562490665c48d273f352d62228577cd003c4d92`, 2026-11-22). Future fork: `redplane/hlsdk-portable` | **Where we develop.** Server DLL (`hl.dll`, game rules, entities, weapons, AI) and client DLL (`client.dll`, HUD, prediction, VGUI). | C++, **CMake** (+ Ninja), MSVC | **Valve HL1 SDK License**: free distribution only, must ship the LICENSE. OK for our free mod. |

**How they fit:** `xash3d.exe` loads `xash.dll`, which loads `ref_gl.dll`, `filesystem_stdio.dll`,
`menu.dll`, `vgui.dll` (x86 only) and `SDL2.dll`. The engine then mounts `valve\` (or our mod dir)
and loads `dlls\hl[_amd64].dll` + `cl_dlls\client[_amd64].dll` from it.

**Architecture:** x86 is the engine's default and is compatible with Steam Half-Life DLLs and
existing mods. The x64 engine (`waf -8`) loads only 64-bit game DLLs
(`hl_amd64.dll` / `client_amd64.dll`, built with `-D64BIT=ON`). `vgui.dll` is built only for x86.

## 2. Toolchain (installed and verified on this machine)

| Tool | Version | How installed | Notes |
|---|---|---|---|
| Git | 2.56.0.windows.4 | pre-existing | |
| VS 2022 Build Tools | 17.14.45, MSVC **14.44.35207** (v143), Windows SDK **10.0.26100.0**, CMake + Ninja (bundled) | `winget install --id Microsoft.VisualStudio.2022.BuildTools -e --override "--quiet --wait --norestart --nocache --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"` | System-wide, approved (D1) |
| Python | 3.14.10 | `winget install --id Python.Python.3.14 -e --scope user` | Per-user, at `%LOCALAPPDATA%\Programs\Python\Python314` |
| SDL2 (VC dev) | 2.32.10 (same as engine CI) | `SDL2-devel-2.32.10-VC.zip` from the libsdl-org GitHub release, extracted to `d:\big-projects\hl\.tools\SDL2_VC` | sha256 `af347939…418a6e`, git-ignored |
| Rust / FFmpeg / YY-Thunks | — | not installed | Only for the optional `--enable-tui`, video playback, and WinXP support |

The earlier portable fallback downloads (`.tools\dl\`, llvm-mingw etc.) were deleted, unused.

## 3. Source layout

```
d:\big-projects\hl\
  engine\xash3d-fwgs\      upstream FWGS, full --recursive clone, pinned, NOT modified (D5)
                             future: submodule -> https://github.com/FWGS/xash3d-fwgs (no fork)
  game\hlsdk-portable\     upstream FWGS, full --recursive clone, branch master — OUR dev area (D6)
                             future: fork https://github.com/redplane/hlsdk-portable, submodule -> fork,
                             remote "upstream" -> FWGS/hlsdk-portable for rebases
  .tools\SDL2_VC\          SDL2 2.32.10 VC dev package
  dist\x86\  dist\x64\     install output / runtime folders (see §6)
  plans\
```

- `/engine/`, `/game/`, `/.tools/` and `/dist/` are listed in `.git/info/exclude` (local, not
  committed). `git status` of `hl` shows only `plans/`.
- Build dirs live in each clone's `build\x86` / `build\x64`. Both upstreams already ignore
  `build/`, so the clones stay clean.
- **Converting to submodules later** (needs a go-ahead; nothing done yet):
  1. Create the fork `redplane/hlsdk-portable` on GitHub.
  2. In `hl`: `git submodule add https://github.com/FWGS/xash3d-fwgs engine/xash3d-fwgs` and pin it to
     the tested commit. Then `git submodule add https://github.com/redplane/hlsdk-portable game/hlsdk-portable`.
  3. In the hlsdk submodule: `git remote add upstream https://github.com/FWGS/hlsdk-portable`.
  4. `.gitmodules` URLs stay credential-free. Move the existing clones aside before adding.
  5. Replace the `.git/info/exclude` entries with a committed `.gitignore` for `/.tools/` and `/dist/`.
- **Engine upgrades** are an explicit decision: bump the submodule pointer to a newer FWGS commit,
  rebuild both arches, smoke-test. Engine bugs we hit are reported upstream, not patched locally.
- Never use GitHub ZIP downloads: they lack the submodules.

## 4. Build commands that worked

### Engine (waf). Run from a plain `cmd`, **NOT** a Developer Command Prompt

```bat
cd /d d:\big-projects\hl\engine\xash3d-fwgs
set PY=%LOCALAPPDATA%\Programs\Python\Python314\python.exe

rem x86
"%PY%" waf configure -o build\x86 -s d:\big-projects\hl\.tools\SDL2_VC -T release
"%PY%" waf build
"%PY%" waf install --destdir=d:\big-projects\hl\dist\x86
copy /y d:\big-projects\hl\.tools\SDL2_VC\lib\x86\SDL2.dll d:\big-projects\hl\dist\x86\

rem x64
"%PY%" waf configure -o build\x64 -s d:\big-projects\hl\.tools\SDL2_VC -T release -8
"%PY%" waf build
"%PY%" waf install --destdir=d:\big-projects\hl\dist\x64
copy /y d:\big-projects\hl\.tools\SDL2_VC\lib\x64\SDL2.dll d:\big-projects\hl\dist\x64\
```

Pitfalls found and fixed:

1. **Do not run `vcvars32/64.bat` before waf.** vcvars sets `VSCMD_VER=17.0`, and waf 2.1.9
   turns that into a default `--msvc_version="msvc 17.0"`. vswhere reports the install as
   `msvc 17.14`, so configure fails with
   `msvc: Impossible to find a valid architecture for building ['msvc 17.0'] - ['msvc 17.14']`.
   Without vcvars, waf finds MSVC through vswhere itself, which is also how upstream CI does it.
   (Alternative: pass `--msvc_version="msvc 17.14"`.)
2. **Call Python directly instead of `waf.bat`.** `waf.bat` only searches the registry for Python
   up to 3.13 and would fall back to the Microsoft Store stub.
3. waf reconfigures per `-o` dir, and `build` / `install` act on the **last configured** arch. Run
   the arches sequentially as shown.
4. `-T release` maps to waf's `humanrights` build type (expected).

Timings on this machine: configure about 20–65 s, build about 50–55 s per arch.

### Game DLLs (CMake + Ninja). Run from an x86 or x64 **Developer Command Prompt**

```bat
cd /d d:\big-projects\hl\game\hlsdk-portable

rem x86  (after: "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars32.bat")
cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -B build\x86 -S . -DCMAKE_INSTALL_PREFIX=d:\big-projects\hl\dist\x86
cmake --build build\x86 --target install

rem x64  (after: "...\vcvars64.bat")
cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -B build\x64 -S . -DCMAKE_INSTALL_PREFIX=d:\big-projects\hl\dist\x64 -D64BIT=ON
cmake --build build\x64 --target install
```

`GAMEDIR` defaults to `valve` (`mod_options.txt`). For our own mod directory, add `-DGAMEDIR=<mod>`.

## 5. Build status (verified 2026-11-28; PE machine type checked per file)

| Arch | Engine (xash3d-fwgs) | Game DLLs (hlsdk-portable) |
|---|---|---|
| **x86** | **OK**: `dist\x86\xash3d.exe`, `xash.dll`, `ref_gl.dll`, `filesystem_stdio.dll`, `menu.dll`, `vgui.dll`, `SDL2.dll`, `valve\extras.pk3` (all PE i386) | **OK**: `dist\x86\valve\dlls\hl.dll`, `dist\x86\valve\cl_dlls\client.dll` (PE i386) |
| **x64** | **OK**: `dist\x64\xash3d.exe`, `xash.dll`, `ref_gl.dll`, `filesystem_stdio.dll`, `menu.dll`, `SDL2.dll`, `valve\extras.pk3` (all PE AMD64; no `vgui.dll` by design) | **OK**: `dist\x64\valve\dlls\hl_amd64.dll`, `dist\x64\valve\cl_dlls\client_amd64.dll` (PE AMD64) |

Not built (off by default): `ref_soft` (enable with `--enable-soft`), tests (`--enable-tests`,
run with `waf --alltests`), dedicated server (`--enable-dedicated`). Not launched yet: running
needs the game data.

## 6. How to run

**Where to put the Half-Life data:** copy the *contents* of Steam's
`...\steamapps\common\Half-Life\valve\` into **both**:

- `d:\big-projects\hl\dist\x86\valve\`
- `d:\big-projects\hl\dist\x64\valve\`

**Important (x86):** Steam's `valve\dlls\hl.dll` and `valve\cl_dlls\client.dll` have the same
names as ours and will **overwrite** them. After copying, restore ours by re-running the x86 install
(`cmake --build build\x86 --target install` in `game\hlsdk-portable`), or skip those two files when
copying. On x64 there is no clash (`*_amd64.dll`). The engine's library-suffix logic should pick the
`_amd64` names even though Steam's `liblist.gam` says `dlls\hl.dll`. This is **not yet verified by
a run**; check it on the first launch. Keep our `extras.pk3` (Steam has none).

**Launch:**

```bat
rem x86
cd /d d:\big-projects\hl\dist\x86
xash3d.exe -game valve -dev 2 -console -windowed

rem x64
cd /d d:\big-projects\hl\dist\x64
xash3d.exe -game valve -dev 2 -console -windowed
```

Then use the menu, or type `map c1a0` in the console. `-game valve` is the default and can be
dropped. `-ref gl` / `-ref soft` select the renderer. Run `xash3d.exe -help` for all options. For our
own mod later: create `dist\<arch>\<mod>\` with `gameinfo.txt` (see
`engine/xash3d-fwgs/Documentation/gameinfo.md`), build hlsdk with `-DGAMEDIR=<mod>`, and
launch with `-game <mod>`.

## 7. Licensing and asset caveats

- **Neither repo ships game data.** `valve\` must come from a legally owned Half-Life (Steam app 70).
  Valve's assets must **never be committed or redistributed**. A mod release ships only our DLLs,
  our assets and `gameinfo.txt`/`liblist.gam`, and requires players to own Half-Life.
- **hlsdk (Valve HL1 SDK License):** free, non-commercial mod (D3), so OK. Every distribution must
  be free and include the Valve LICENSE file. Commercial use would need Valve's permission.
- **Engine (GPLv3+):** we ship it unmodified (D5). When redistributing binaries, include the GPL
  notice and point to the exact upstream source commit. If we ever modify it, our changes must be
  published under the GPL.
- Only use official FWGS sources/binaries (the upstream README warns about malware-laden repacks).

## 8. Open questions for the human

1. **Fork and submodules:** when may we create `redplane/hlsdk-portable` and convert `engine\` and
   `game\` into submodules (§3)? Nothing has been created, added or pushed.
2. **Mod identity:** do we keep developing in `valve` (replacing HL's DLLs) or create our own game
   directory (e.g. `-game <ourmod>`)? A separate gamedir is recommended for a distributable mod.
3. **Primary arch for day-to-day testing:** x86 (Steam/mod compatible, has VGUI) or x64? Both build.
4. **CI:** should we add GitHub Actions on the hlsdk fork (MSVC x86+x64, mirroring upstream
   `build.yml`), plus a job that builds the pinned engine?

## 9. Proposed wiring text (NOT applied — awaiting approval)

### "Project wiring — hl" block (identical in `.claude/agents/product-owner.md`, `architect.md`, `developer.md`)

```markdown
# Project wiring — hl (READ FIRST — overrides the generic guidance below)

This agent runs inside the **hl** repository: a free, non-commercial Half-Life mod.

- **Stack:** game code = FWGS **hlsdk-portable** (C++, CMake + Ninja, MSVC v143 / VS 2022 Build
  Tools, Valve HL1 SDK license). Engine = **Xash3D FWGS** (C, waf/Python 3, SDL2 2.32.10, GPLv3+),
  used **as-is and pinned. Never modify the engine.** Targets: Windows **x86 and x64**. There is no
  database and no HTTP API. "Contracts" are entity classes and keyvalues, weapons, game rules,
  cvars, console commands, network messages, and `gameinfo.txt` keys.
- **Source layout:** `game/hlsdk-portable/` is **where all development happens** (`dlls/` server,
  `cl_dll/` client, `pm_shared/`, `game_shared/`, `common/`). Branch base `master`. Future
  submodule → `https://github.com/redplane/hlsdk-portable`, with remote `upstream` →
  FWGS/hlsdk-portable. `engine/xash3d-fwgs/` is a read-only pinned dependency (future submodule →
  `https://github.com/FWGS/xash3d-fwgs`, no fork). `.tools/SDL2_VC/` holds local build deps.
  `dist/x86/` and `dist/x64/` are runtime/install output (git-ignored; Valve data copied there,
  never committed).
- **Guidelines:** hlsdk-portable's existing code style and `mod_options.txt` conventions (new build
  options go there). Engine docs in `engine/xash3d-fwgs/Documentation/` are the reference for the
  engine API and `gameinfo.txt`. Never commit Valve assets.
- **Where tasks & planning documents live:** `plans/<Monday>_<Friday>/` (unchanged).
- **Database diagram:** not applicable (no database). Diagrams of entity/weapon classes, if
  needed, go in `docs/`.
- **Build / test / lint commands:**
  - game, x86 (x86 Developer Command Prompt / `vcvars32.bat`), in `game/hlsdk-portable`:
    `cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -B build\x86 -S . -DCMAKE_INSTALL_PREFIX=d:\big-projects\hl\dist\x86`
    → `cmake --build build\x86 --target install`
  - game, x64 (`vcvars64.bat`): same with `build\x64`, `dist\x64`, `-D64BIT=ON`
  - engine (only when bumping the pin; plain cmd, **no vcvars**), in `engine/xash3d-fwgs`:
    `python waf configure -o build\<arch> -s ..\..\.tools\SDL2_VC -T release [-8 for x64]`
    → `python waf build` → `python waf install --destdir=..\..\dist\<arch>`, then copy `SDL2.dll`
  - test: build both arches with zero errors, then smoke-run
    `dist\<arch>\xash3d.exe -game <gamedir> -dev 2 -console -windowed +map <map>`. An automated
    test harness is TBD.
  - lint: none upstream for hlsdk; follow the surrounding style.
- **Pull requests:** GitHub (`gh`) against `redplane/hlsdk-portable` (once forked); the `hl` repo
  then bumps the submodule pointer. Branch convention `feature/<task-number>-<slug>`.
```

### `CLAUDE.md` → Conventions

```markdown
- **Stack:** free, non-commercial Half-Life mod. Game code = hlsdk-portable (C++, CMake, MSVC
  v143), developed in `game/hlsdk-portable` (fork: `redplane/hlsdk-portable`, branch base
  `master`). Engine = Xash3D FWGS, an **unmodified, pinned** upstream dependency in
  `engine/xash3d-fwgs` (submodule → FWGS, no fork). Targets Windows x86 and x64. See
  `plans/2026-11-23_2026-11-27/stack-investigation.md`.
- **Engine policy:** never patch the engine. Engine issues are reported upstream. Upgrading means
  bumping the pinned commit, rebuilding both arches, and smoke-testing.
- **Outputs:** `dist/x86` and `dist/x64` (git-ignored). Valve's `valve/` data is copied there
  locally and is **never committed or redistributed**.
- **Licensing:** hlsdk-derived DLLs are distributed free only, with the Valve LICENSE. The engine
  is shipped unmodified under GPLv3+ with a pointer to its source commit.
- **Planning artifacts:** `plans/<Monday>_<Friday>/` at the repository root.
```
