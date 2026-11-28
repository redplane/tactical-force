# Tactical Force

A free (non-commercial) Half-Life modification built on the PrimeXT game code and the stock Xash3D FWGS
engine. Windows x64 only for now (x86 is deferred, see `plans/2026-11-23_2026-11-27/primext-investigation.md`).

## Clone and submodules

Install Git LFS once (`git lfs install`) before cloning: binary assets under `content/` are stored in LFS.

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
scripts\build-tools.bat           REM map/model compilers into dist\x64\tactical-force\devkit (needed for maps)
scripts\build-maps.bat            REM compile content\tactical-force-src\maps\*.map into dist (see docs\map-pipeline.md)
scripts\run.bat x64 +map <map>    REM e.g. +map de_crossfire, or +r_sun_allowed 2 +map tf_lighttest
```

Multiplayer on one PC: `scripts\run.bat x64 +maxplayers 4 +map <map>`, then start a second instance from
a second copy of `dist\x64` with `-port 27016 +connect 127.0.0.1`.

Everything is written to git-ignored folders (`dist\`, `.tools\`). Half-Life data is never copied into the repo.

## Minimap

A circular HUD minimap is drawn in the top-left corner on every map (generated at load from the BSP, no
overview image needed). Console variables (client, saved): `tf_minimap` (0/1), `tf_minimap_size` (0 = auto,
else 128..480 px), `tf_minimap_zoom` (units from the centre to the rim, default 1500), `tf_minimap_rotate`
(1 rotates with the view, 0 is north-up), `tf_minimap_alpha`, `tf_minimap_texel`, `tf_minimap_slice_step`,
`tf_minimap_slice_above`, `tf_minimap_slice_below`, `tf_minimap_cache`, `tf_minimap_debug` (1 logs, 2 shows
the unsliced map). Server: `tf_radar`, `tf_radar_hz`, `tf_radar_fov` (teammate and spotted-enemy data).
Commands: `tf_minimap_rebake`, `tf_minimap_dump` (writes `minimap_dump\<map>_full.tga` and the current
slice into the game folder, for checking only). With `gl_renderer 0` (engine renderer) the minimap is hidden.
Objectives come from `func_bomb_target`, `info_bomb_target` and `info_tf_objective` (key `label`); see
`game\primext\TACTICAL_FORCE.md`. The minimap has no text label.

## Accuracy (bullet spread)

Bullet spread now reacts to movement, being airborne, crouching and sustained fire, with the same values in
single-player and multiplayer. Values come from Counter-Strike 1.6 (Glock primary/secondary = Glock-18
semi/burst, Python = Desert Eagle, MP5 bullets = MP5 Navy, Shotgun = M3). CS has no moving/crouch term for the
MP5 and none at all for the M3, so those use CS's own crosshair factors, and the CS Glock burst (secondary) has a moving spread tighter than standing, so its moving value is set to standing x1.5 (a TF extension, not CS). Moving factors are x1.5 blended by speed up to
250 u/s, crouched x0.5, Shotgun airborne x2). The MP5 first shot has zero spread (CS behaviour). The Python does
not widen at its 0.75 s fire rate and the Glock primary barely does; the Shotgun does not widen (CS values at
Half-Life's fire rates). View punch is unchanged. Client prediction uses the same shared code as the server.

Tester cvars: `tf_spread_debug 1` (client) draws the current spread readout at the top right (`[predicted]` or
`[server]` with `cl_lw 0`) and logs one `TFSPREAD client ...` console line per predicted shot; `tf_spread_log 1`
(server) logs `TFSPREAD server ...` per counted shot and per reset. Shot-group method: `sv_cheats 1`, `sv_aim 0`,
`tf_spread_log 1`, stand 256 units from a flat wall, compare the RMS and maximum of `(dx, dy)` from the log per
`tier` (`stand`, `duck`, `walk`, `move`, `air`). A dev build (`-DTF_DEV_TESTS`) also has `tf_accuracy_selftest`.

Adding a weapon's accuracy profile: profiles are data, not code paths. In
`game\primext\game_shared\weapons\tf_accuracy.cpp` add one `constexpr Profile` (archetype `Pistol` = Glock/Desert
Eagle formula, `Shots` = MP5/rifle formula, `Fixed` = constant cone; tiers air/moving/ducking/standing, accuracy
range, window and rate or shots divisor/base/max/decay) and one row in `kRegistry` (weapon id plus profile, plus
the weapon's header include). In the weapon's fire code call `ConsumeShotSpread( tf_accuracy::FireMode::Primary )`
(after the empty, underwater and clip checks) and pass the result to `FireBullets`, then `NoteShotResult( dir )`.
The model, networking, prediction, the `tf_spread_debug` readout and the P10b crosshair need no change. A
documentation-only M1911 (Pistol) and M4A1 (Shots) example is in the comment at the top of `tf_accuracy.h`.

## Environment Variables

| Name | Purpose | Required | Default | Example |
|---|---|---|---|---|
| `HL_ROOT` | Folder containing the Half-Life `valve` directory (`run.bat`) | optional | `D:\Games` | `D:\Games` |
| `VCPKG_ROOT` | vcpkg used by `build-game.bat` / `build-tools.bat` | optional | the one set by the VS environment, else `game\primext\external\vcpkg` (bootstrapped) | `C:\vcpkg` |
| `VCPKG_DEFAULT_BINARY_CACHE` | vcpkg binary cache directory | optional | `.tools\vcpkg-cache` | `D:\cache\vcpkg` |
| `PYTHON` | Python for the engine build (`build-engine.bat`) and for the map pipeline (`build-maps.bat`, `smoke-map.bat`) | optional | `%LOCALAPPDATA%\Programs\Python\Python314\python.exe` | `C:\Python312\python.exe` |
| `SMOKE_DIST` | Copy of `dist\x64` that `smoke-map.bat` runs from (so a running game is not disturbed) | optional | the repo's `dist\x64` | `D:\p5-run\x64` |

No secrets are used.

## Licences

The mod is free to distribute only. The licence texts (Valve Half-Life 1 SDK licence, GNU GPL v3, PhysX
BSD-3, Dear ImGui and fmt MIT) are in `content/tactical-force/licenses/` and are copied next to the game
(`dist\x64\tactical-force\licenses`). See `NOTICE.txt` there. Half-Life game data belongs to Valve and is not
part of this repository.
