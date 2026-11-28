# Tactical Force

A free (non-commercial) Half-Life modification built on the PrimeXT game code and the stock Xash3D FWGS
engine. Windows x64 only for now (x86 is deferred, see `plans/2026-11-23_2026-11-27/primext-investigation.md`).

## Clone and submodules

```
git clone --recursive https://github.com/redplane/tactical-force.git
cd tactical-force
git submodule update --init --recursive   # if you cloned without --recursive
```

| Submodule | What |
|---|---|
| `engine/xash3d-fwgs` | Xash3D FWGS engine (upstream, unmodified, pinned) |
| `game/primext` | `redplane/PrimeXT` fork (PrimeXT game code, pinned tag `tf-base-1` or later) |
| `game/primext/external/vcpkg`, `external/tracy` | nested submodules of PrimeXT (dependencies) |

`game/primext/external/vcpkg` needs its git history (vcpkg resolves versions from it), so do not shallow-clone it.

## Requirements

- Windows 10/11 x64, Visual Studio 2022 Build Tools (C++ workload; CMake and Ninja come with it).
- Python 3 for the engine build (waf), SDL2 development files in `.tools\SDL2_VC` (see `scripts\build-engine.bat`).
- A Half-Life installation (the `valve` folder), read-only. Default `D:\Games`, override with `HL_ROOT`.
- An OpenGL 3.x class GPU with GLSL (the PrimeXT renderer needs it).
- Internet access for the first game build (vcpkg downloads and builds PhysX, about 5 to 10 minutes).

## Build and run (x64)

```
scripts\build-engine.bat x64      REM run from a plain cmd, without vcvars
scripts\build-game.bat            REM PrimeXT DLLs + runtime data into dist\x64\tactical-force
scripts\run.bat x64 +map <map>    REM e.g. +map de_crossfire
scripts\build-tools.bat           REM optional: map/model compilers into dist\x64\tactical-force\devkit
```

Multiplayer on one PC: `scripts\run.bat x64 +maxplayers 4 +map <map>`, then start a second instance from
a second copy of `dist\x64` with `-port 27016 +connect 127.0.0.1`.

Everything is written to git-ignored folders (`dist\`, `.tools\`). Half-Life data is never copied into the repo.

## Environment Variables

| Name | Purpose | Required | Default | Example |
|---|---|---|---|---|
| `HL_ROOT` | Folder containing the Half-Life `valve` directory (`run.bat`) | optional | `D:\Games` | `D:\Games` |
| `VCPKG_ROOT` | vcpkg used by `build-game.bat` / `build-tools.bat` | optional | the one set by the VS environment, else `game\primext\external\vcpkg` (bootstrapped) | `C:\vcpkg` |
| `VCPKG_DEFAULT_BINARY_CACHE` | vcpkg binary cache directory | optional | `.tools\vcpkg-cache` | `D:\cache\vcpkg` |
| `PYTHON` | Python for the engine build (`build-engine.bat`) | optional | `%LOCALAPPDATA%\Programs\Python\Python314\python.exe` | `C:\Python312\python.exe` |

No secrets are used.

## Licences

The mod is free to distribute only. The licence texts (Valve Half-Life 1 SDK licence, GNU GPL v3, PhysX
BSD-3, Dear ImGui and fmt MIT) are in `content/tactical-force/licenses/` and are copied next to the game
(`dist\x64\tactical-force\licenses`). See `NOTICE.txt` there. Half-Life game data belongs to Valve and is not
part of this repository.
