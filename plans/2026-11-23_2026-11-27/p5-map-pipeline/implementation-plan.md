# P5 implementation plan: map pipeline and test map `tf_lighttest`

Source: `architecture-design.md` in this folder (the contract). Approved by the human on 2026-11-28 with the
decisions of the main session: OQ1 renormalise `flashlight.dds` into LFS, OQ2 build BSPs and do not commit them,
OQ3 dynamic sun stays off (tests pass `+r_sun_allowed 2`), OQ4 stdlib `unittest`, OQ5 no description.txt,
OQ6 studio models deferred, OQ7 no fork changes, OQ8 verify the normal-map convention by screenshot.

Branch `features/p5-map-pipeline` from `origin/main`; one PR to `main`; merged by the developer when green.

## Changes (as in design section 10)
- `.gitattributes`, `.gitignore`; a renormalise commit moves `content/tactical-force/gfx/flashlight.dds` to LFS.
- `scripts/maps/`: `mapgen.py`, `gen_lighttest_map.py`, `gen_textures.py`, `bspcheck.py`, `logcheck.py`, `tests/`.
- `scripts/build-maps.bat`, `scripts/smoke-map.bat` (CRLF).
- `content/tactical-force-src/maps/tf_lighttest.map`, `content/tactical-force-src/texgen/tf_dev.json`,
  `content/tactical-force/scripts/tf_dev.mat`.
- `docs/map-pipeline.md`, `README.md` (git-lfs, build-maps, PYTHON row).
- Unchanged: `build-game.bat`, `run.bat`, `build-tools.bat`, `game/primext`.

Deviations from the design, found while tuning the map (all inside the generator or recipe):
- `WORLDLIGHT_SIZE` is 60 bytes (measured from the pxrad size table: 180 bytes for 3 lights), not 64.
- `bspcheck` cannot count `env_cubemap` entities: `pxcsg` removes them from the entity lump. The cubemap lump is used.
- Hall lights: four baked `light` entities (intensity 500) instead of two (220); the hall was too dark.
- Added a vertical chrome mirror panel on the hall east wall next to the floor strip, and `tf_dev_chrome`
  `ReflectScale` 4.0 (the reflection term is multiplied by a Fresnel factor, so it only reads at grazing angles).
- Omni light radius 700, brightness 3.5.
- `logcheck engine --client` for the log of a joining client (the map is seen in `status`, not `Spawn Server`).

## Test cases
- Unit tests: `python -m unittest discover -s scripts\maps\tests` (53 tests: mapgen, generator, textures,
  bspcheck, logcheck, every branch and exception type listed in design 8.1). `coverage` is not installed here, so
  no percentage is measured.
- T1 clean `build-maps.bat tf_lighttest`; T2 `-fast` and a rerun (textures skipped); T3 negatives (leak 8,
  no cubemap 9, bad PYTHON 5, unknown map 1); T4 `gen_lighttest_map.py --check`; T5 `smoke-map.bat`;
  T6 listen server plus second client; T7 `build-game.bat` keeps maps and textures.
- Screenshot checks C0 to C12, see `results` in the PR description. Screenshots stay out of git.

## Database, API, environment variables
None. `PYTHON` (existing) is now also read by `build-maps.bat` and `smoke-map.bat`; `SMOKE_DIST` (optional) lets
`smoke-map.bat` run from a copy of `dist\x64`. README Environment Variables table updated for `PYTHON`.
