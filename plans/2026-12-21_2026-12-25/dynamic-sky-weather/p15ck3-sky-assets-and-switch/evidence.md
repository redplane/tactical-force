# P15ck.3 evidence (test build, TF_EXPECT_KIND=test, scripts\run.bat 1600x900, TF_NO_MOUSE=1, TF_LOADOUT_DIR scratch, own worktree dist)

Files are in `evidence/` next to this file: `shots/` (one screenshot per sky slot, contact sheets), `shots-missing/`, the `ev-*.cfg` console scripts, and the log excerpts (`*-log.txt`, `import-output.txt`).
Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both succeed (fork branch `tf/p15ck3-sky-assets-and-switch`).

## Tests
- `python -I scripts\assets\tests\test_tf_skies.py`: `Ran 26 tests ... OK` (TGA type 2 / 10 / 32-bit / top-left, BMP, writer header, archive-face turning, install all-or-nothing, never overwrite, re-run KEEP, hash mismatch -> 6, missing source -> 7, missing pack -> 5, no 7-Zip skips only the archive skies, verify writes nothing, manifest vs the catalogue table in `tf_weather_skies.cpp`).
- `tf_test_weather` (server, multiplayer map and single-player): `tf_test_weather: 119 passed, 0 failed` (was 93: new `TestSkyPools`, `TestSkyPick`, `TestSkyInstalled`; the same 119 pass with a slot partly or wholly missing).
- `tf_weather_selftest` (client): `tf_weather_selftest: 15 passed, 0 failed` (was 11 + the P15ck.1/2 additions: new `TestSkyBrightness`).

## Import (`evidence/import-output.txt`)
First run into an empty folder: `skies: 14 installed, 0 kept, 0 skipped`, exit 0, 84 files. Re-run: `0 installed, 14 kept`, exit 0. With a wrong 7-Zip path: `11 installed, 3 skipped` (`SKIP tf_dusk4 no-7zip ...`, same for tf_overcast1 and tf_snow3), exit 0. `verify`: 14 OK. The bat block (`call :skies`) was run through `scripts\import-dev-assets.bat`: `skies: 0 installed, 14 kept` in the worktree dist (the human's dist was not touched).

## One screenshot per slot (de_dust2, same view, `tf_dev_weather_sky <slot>`, `evidence/shots/`)
`sheet-clear-skies.jpg` (dawn1, dawn2, dusk1, dusk2, dusk3, dusk4, night1, night2, night3), `sheet-storm-snow-map.jpg` (storm1, overcast1, snow1, snow2, snow3, the map's own sky `des`), full-size JPEGs `00_tf_dawn1.jpg` ... `14_map_sky_des.jpg`. Every slot loads: the engine prints `SKY: tf_<slot>rt, ...bk, ...lf, ...ft, ...up, ...dn. done` and `tf_test_weather` logs `sky slot tf_<slot>: six faces 256x256 (1024x1024) 24-bit valid` for all 14.
Known limit of two third-party sources: the up face of the 1024 px overcast1 and snow3 skies is not seamless with the side faces in any orientation (the pack's faces are not exact cube faces): a faint seam shows on the ceiling of those two. The orientation used (`fix_archive_face`: side faces turned by 180 degrees, up and down flipped horizontally) was found by matching face edges against the 256 px sets. The human may swap the source in the manifest later.

## Storm sky by time of day (`evidence/shots/sheet-storm-by-time.jpg`, 15 to 18)
`tf_dev_weather <original|dawn|dusk|night> storm`: the same `tf_storm1` image drawn at 1.00, 0.85, 0.60, 0.32 perceived brightness. The first attempt multiplied by the plain factor and the picture hardly changed (the renderer applies a display gamma after the sky); the shader now multiplies by factor^2.2 (`SkyShaderFactor`), mean luminance of the same sky crop 47.3 / 44.3 / 30.2 / 11.8.

## Missing sky (`evidence/shots-missing/`, `evidence/missing-run-log.txt`)
Worktree dist with `tf_dusk2bk.tga` deleted and `tf_night1*`, `tf_night2*` removed:
```
TFWEATHER sky-missing=tf_dusk2                      (once, at the map load; a random dusk plan picked tf_dusk1)
8 x tf_dev_weather dusk clear -> sky=tf_dusk4, tf_dusk1, tf_dusk4, tf_dusk3, tf_dusk4, tf_dusk4, tf_dusk3, tf_dusk1   (tf_dusk2 never)
TFWEATHER sky-missing=tf_night1
TFWEATHER sky-missing=tf_night2
TFWEATHER map=de_dust2 family=open time=night sky=map:des precip=none fog=none storm=0 seed=49603 why=forced fallback=1
```
`missing-night-pool-map-sky-darkened-dusk.jpg`: the map's own sky `des`, drawn dark (0.32). `engine.log` of the run: no `missed or incomplete skybox`, no `desert`, no sky warning (the two `alpha_sky` / `solid_sky` lines are in every run before this change).

## Single-player (`evidence/singleplayer-log.txt`, `shots-missing/singleplayer-keeps-map-sky.jpg`)
`TFWEATHER map=de_dust2 family=sp time=original sky=map:des ...`; `tf_dev_weather` and `tf_dev_weather_sky` refuse (`why=singleplayer`); `sv_skyname` is `des`; `tf_test_weather: 119 passed, 0 failed` in single-player.

## Late joiner (`evidence/late-joiner-log.txt`)
Host: `tf_dev_weather night storm` -> `sky=tf_storm1`; a second instance connects 45 s later: `SKY: tf_storm1rt, ... done` and `TFWEATHERCL ... time=night ... storm=1 seed=52592` (the same seed). The sky travels in `sv_skyname` (movevars), so every client, a late one included, loads the plan's sky before the world is drawn.

## Real build
- `scripts\smoke-map.bat de_dust2 40` (single-player): `logcheck: engine log OK (0 warnings)`.
- Real build multiplayer (`+maxplayers 4 +map de_dust2`), with the 14 skies installed and again with every `gfx\env\tf_*` removed: both `logcheck engine --quiet`: `engine log OK (0 warnings)`, no Host_Error / Sys_Error / crash, no engine sky warning. Without the skies the map's own sky is shown (`shots-missing/real-build-no-skies-installed-map-sky.jpg`); with them a random plan picks installed slots (`real-build-with-skies-random-plan.jpg`).

## Notes for later tasks
- `tf_weather_server::SkyName()` ("" = the map's own sky), `SkyDarkened()`, `SkyFallback()`; `tf_weather_skies::PoolFor / Pick / SkyBrightness / SkyShaderFactor`; client `u_SkyBrightness` (P15ck.7 multiplies the flash into `GetSkyBrightness()` in `gl_sky.cpp`; use `SkyShaderFactor` or keep the 2.2 gamma in mind).
- A fallback map sky (empty pool) sets `kFlagSkyDarkened` when the time is not Original, so P15ck.4 only darkens the world and models.
- Test build: `tf_dev_weather_sky <slot|map>` shows any slot now; `tf_dev_weather_info` prints `sky=`.
