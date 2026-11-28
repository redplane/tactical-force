# P3 plan: build scripts for PrimeXT (x64)

Source: `../primext-investigation.md` section 7 P3, `../p2-primext-fork/implementation-plan.md` section 4.
Human decision 2026-11-28: drive to completion, no plan gate. Stacked on `features/p2-primext-fork`.

## Changes
- `scripts/build-game.bat` (rewrite): x64 default, `x86` prints "deferred" and exits 1. Builds
  `game\primext` out of tree in `.tools\build\primext-x64`, install prefix `dist\x64`, GAMEDIR
  `tactical-force`, `RelWithDebInfo`, triplet `x64-windows-static`, PhysX on, utils and launcher off.
  Then copies `glsl gfx scripts sprites particles delta.lst *.fnt` from `game_dir` (no WADs: Q3
  redistribution permission pending), then `content\tactical-force` over it.
  Exit codes: 1 usage or x86, 2 configure, 3 build, 4 copy, 5 missing submodule or toolchain.
- `scripts/build-tools.bat` (new, optional): `BUILD_UTILS=ON`, client and server off, installs the map and model
  compilers to `dist\x64\tactical-force\devkit`.
- `README.md` (new): clone and submodules, requirements, build and run, Environment Variables table, licences.

## vcpkg choice
Default is the vcpkg that the VS environment provides (`VCPKG_ROOT` set by vcvars): P1 and P2 built with
it, no bootstrap download, and it honours the manifest baseline. If `VCPKG_ROOT` is empty the script falls
back to the pinned `game\primext\external\vcpkg` submodule and bootstraps it. Users can override
with `VCPKG_ROOT`. The PhysX overlay port is vendored in the fork, so no `VCPKG_OVERLAY_PORTS`.
Binary cache: `VCPKG_DEFAULT_BINARY_CACHE`, default `.tools\vcpkg-cache`, created if missing.

## Tests
1. `build-game.bat x86` prints deferred, exit 1. `build-game.bat foo` usage, exit 1.
2. `build-game.bat` from the repo with submodules: exit 0, `dist\x64\tactical-force\bin\{client,server}_amd64.dll`,
   data folders present, no `*.wad`, our `gameinfo.txt` wins.
3. Missing submodule (simulated by an absent `game\primext\CMakeLists.txt` path check) returns 5 (code path read, not run).
4. `build-tools.bat` produces `devkit` tools (or the failure is documented).
5. Incremental rerun succeeds.
No DB, no API, no existing tests touched.
