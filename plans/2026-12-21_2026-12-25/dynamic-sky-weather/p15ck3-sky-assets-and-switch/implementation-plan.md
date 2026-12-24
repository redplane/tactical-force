# P15ck.3 implementation plan: imported skies and the sky swap, with a safe fallback

Approved by the human on 2026-12-25 (whole feature, every gate). Contract: `description.txt`, `architecture-design.md` (unchanged).

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ck3-sky-assets-and-switch` from `tf-base-367`; PR into `master`, merge, tag the next free `tf-base-N` (checked with `git ls-remote --tags` at merge time).
- hl: `features/p15ck3-sky-assets-and-switch` from `origin/main`: manifest, helper, tests, import block, plan and evidence, the `game/primext` gitlink bump.

## Changes
Fork (`game/primext`)
- NEW `game_shared/tf_weather_skies.{h,cpp}`: catalogue (14 slots), `PoolFor`, `Pick`, `SkyBrightness`, `FindSlot`, `SideName`; added to `server/CMakeLists.txt` and `client/CMakeLists.txt`.
- `server/tf_weather_server.{h,cpp}`: `ListInstalledSkies` (`GET_FILES_LIST "gfx/env/tf_*"`, once per map load), `ApplySky` (called by `BeginMap` and `DevApply`), `TFWEATHER sky=<slot|map:name>` with `fallback=1`, `TFWEATHER sky-missing=<slot>` once per slot per map, flag `kFlagSkyDarkened` in `WritePlan`, `NoteSkyWritten` on every write, restoring a stale written sky in `RememberMapSky`; accessors `SkyName`, `SkyDarkened`, `SkyFallback`; test build `SkyInstalled`, `DevForceSky`.
- `server/tf_weather_test.cpp` (test build): `TestSkyPools`, `TestSkyPick`, `TestSkyInstalled` in `tf_test_weather`; command `tf_dev_weather_sky <slot|map>`; `sky=` in `tf_dev_weather_info`.
- `client/render/gl_sky.cpp`, `gl_shader.{h,cpp}`, `game_dir/glsl/forward/skybox_fp.glsl`: uniform `u_SkyBrightness` (`UT_SKYBRIGHTNESS`), 1.0 without a plan; the old no-shader sky path darkens by its colour.
- `client/tf_weather_selftest.cpp`: `TestSkyBrightness`.
- `TACTICAL_FORCE.md`: section "Sky slots and the sky switch (P15ck.3)".

hl
- NEW `scripts/assets/tf-skies.tsv` (names and SHA-256 only, 87 rows + header), `scripts/assets/tf_skies.py` (`install`, `verify`, `generate`; standard library only, `python -I`), `scripts/assets/tests/test_tf_skies.py`.
- `scripts/import-dev-assets.bat` (CRLF kept): `TF_SKY_PACK_DIR`, `TF_7ZIP`, block `:skies` (exit 6 / 7 set the existing flags; a missing pack folder prints one line and skips).
- `plans/.../p15ck3-.../implementation-plan.md`, `evidence.md`; `game/primext` gitlink bump; one convention sentence (Skies, P15ck.3) in `CLAUDE.md` and the three agent wiring blocks (the existing "Dynamic sky and weather" bullet).

No weapon, loadout, FGD, back-weapon or ground change (not a weapon task). No database. No `description.txt` change.

## Tests
- `python -I scripts\assets\tests\test_tf_skies.py` (unittest, no game): TGA type 2 / type 10 / 32-bit / top-left, BMP 24-bit, writer header, install all-or-nothing, never overwrite, re-run KEEP, hash mismatch -> 6, missing source -> 7, missing pack -> 5, no 7-Zip skips only the archive skies, verify writes nothing, manifest vs the catalogue table (six faces per slot, no extra slot, archive rows exactly for the 1024 px slots), no image next to the manifest.
- `tf_test_weather` (server, MP map and SP map): pools for every plan class, urban night3, Snow + Original safe, 4000 random plans, brightness factors, Pick (modulo, missing never picked, empty pool, fallback, out-of-range), installed slots have six valid faces, the running plan's sky.
- `tf_weather_selftest` (client): brightness per time with and without `darkened`, flag read from the wire.
- Existing tests touched: none.

## Evidence (test build, 1600x900, own worktree dist, `TF_LOADOUT_DIR` scratch)
Import output first run and re-run; one screenshot per installed slot on de_dust2 (`tf_dev_weather_sky`); the storm sky at dawn, dusk, night; missing-sky run (faces of one slot deleted in the worktree dist) with `TFWEATHER sky-missing=` and a clean `engine.log`; a run with no skies at all (fallback to the map's sky); single-player keeps the map's sky; real-build smoke run with and without the skies.

## Environment variables
`TF_SKY_PACK_DIR` (default `%USERPROFILE%\Downloads\counter_strike_sky`), `TF_7ZIP` (default `C:\Program Files\7-Zip\7z.exe`): documented in the header of `import-dev-assets.bat` (this repo has no README table for import variables).
