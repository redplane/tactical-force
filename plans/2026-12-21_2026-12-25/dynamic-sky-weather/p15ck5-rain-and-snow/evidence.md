# P15ck.5 evidence (test build, TF_EXPECT_KIND=test, scripts\run.bat 1600x900, TF_NO_MOUSE=1, TF_LOADOUT_DIR scratch, own worktree dist)

Files are in `evidence/` next to this file: `shots/` (JPEG screenshots), the `ev-*.cfg` console scripts and the log excerpts (`*-log.txt`).
Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both succeed (fork branch `tf/p15ck5-rain-and-snow`; master of P15ck.4 and P15ck.9 merged in, rebuilt and re-tested).

## Tests
- `tf_weather_selftest` (client): 63 passed, 0 failed (44 of P15ck.1 to P15ck.5, 19 of P15ck.4). New P15ck.5 cases: `TestPrecipParams` (7), `TestGridMath` (15), `TestWeatherVolumes` (7).
- `tf_weather_columns_test` on the test map `tf_weather` (`evidence/tf-weather-log.txt`): `6 passed, 0 failed`:
  - `weather columns: 784 cells, 256 open, 0 mismatches` (the Open cells are exactly the 16 x 16 courtyard cells; the room, the tunnel and every solid are Closed);
  - `weather drops from the room: 432 of 2000 made, 0 in the room, 0 under the floor` (2000 candidate drops around a viewer in the room: none starts or ends inside the room);
  - openness 0 in the room and in the tunnel, 1 in the middle of the courtyard;
  - `weather trace through a player at z=36: normal trace ends z=64.1 (ent 2), world-only ends z=0.0 (ent 0)`: with a bot standing in the courtyard a normal trace stops on him, the weather's world-only trace ends on the floor.
- `python -m unittest discover -s scripts/maps/tests` 142 OK (8 new for `tf_weather`), `scripts/assets/tests` 106 OK.
- Existing tests touched: none.

## Screenshots (`evidence/shots/`)
- Heavy rain outdoors, de_dust2: `00_dust2_clear` (same view, clear), `01_dust2_rain_dusk`, `02_dust2_storm_night`, `03_dust2_storm_night_lookup`. Open ground with snow on de_cbble (snow is banned on the desert maps): `10_cbble_snow_dawn`, `11_cbble_snow_dawn_lookup`, `12_cbble_snow_night`, rain `13_cbble_rain_dusk`, storm `14_cbble_storm_night`. `60_militia_indoor_snow_none`: a spawn inside a building on cs_militia while it snows outside: no flake falls inside.
- `tf_weather` (a sky-open courtyard, a roofed room with a window, a tunnel; test build only): `21_weather_courtyard_rain` / `29_..._after_p15ck4_merge`; `22_weather_tunnel_mouth_roof_edge` and `23_..._cells` (rain falls in the courtyard and stops at the tunnel mouth, none inside; the overlay shows the resolved cells, green Open, red Closed, the tunnel cells red); `24_weather_room_window_close`, `25_..._lookup_sky` (rain seen falling outside through the window), `26_..._cells`; `27_weather_room_inside_no_rain` (inside the room: no rain, red cells only); `28_weather_tunnel_looking_out` (looking out of the tunnel to the courtyard rain).
- A player and a ghost in rain: `20_weather_bot_in_rain` (a bot standing in the courtyard: drops fall on both sides and in front of him, no dry shape), `30_ghost_storm_still`, `31_ghost_storm_walking`, `32_ghost_storm_zoom` (a revealed ghost, `tf_dev_ghost_reveal 2`, in a Ghost match in storm rain; the ghost is drawn without writing depth since P15ck.1 and every weather trace is world-only, proved by the test above). A moving-ghost shot is hard to frame (the follow camera of `tf_test_ghostrebel cam` leaves the street when the Rebel walks); the still ghost and the walking one are the shots kept.
- Real build (`50_real_build_mp_storm_night`): `+tf_weather storm +tf_weather_time night` on a listen server, HUD and knife drawn, storm rain.
- Single-player has no rain (`40_singleplayer_storm_refused_no_rain`, `evidence/singleplayer-log.txt`): `TFWEATHER map=de_dust2 family=sp`, `tf_dev_weather` refused (`why=singleplayer`), `TFWEATHERSTATS tf=0 ... drops=0`.
- Judged by eye: the rain reads as real rain (slanted by the plan's wind, denser and harder in a storm, streaks crossing the sky and the walls), the snow as real snowfall (soft flakes, thick in the open, none under the eaves).

## Sound volumes (`evidence/sound-log.txt`, `tf_dev_weather_stats`, tf_weather map, storm)
| place | openness | rain loop | wind loop |
|---|---|---|---|
| courtyard (open) | 1.00 | 0.350 | 0.250 |
| roofed room | 0.00 | 0.087 (a quarter) | 0.062 |
| walking from the courtyard into the room, then 0.1 s, 0.2 s later | 1.00 target, smoothed 0.18, 0.03, 0.00 | 0.134, 0.097, 0.087 | 0.096, 0.070, 0.062 |
| snow plan in the room | 0.00 | 0 (no rain loop) | 0.062 (cold wind) |
| clear plan | | 0 | 0 (loops stopped) |
The engine registered the files (`soundlist`: `sound/weather/rain.wav` 2.29 Mb, `sound/weather/wind.wav`). Missing files (`evidence/sound-missing-log.txt`, the wavs renamed away): `TFWEATHERCL sound-missing=weather/rain.wav` and `...wind.wav` once each, volumes stay 0, no error in the log.
Volumes of the real game's loops: 0.35 outdoors, 0.0875 indoors (moderate overall: footsteps and gunfire stay audible, Q9).

## FPS and CPU cost (`evidence/fps-log.txt`, `evidence/ev-fps.cfg`; de_dust2, same view, `fps_max 0`)
`tf_dev_weather_fps 4` (4 s of client time, frames and the CPU time spent in the weather code), clear vs `dusk storm` (the heaviest plan: 8500 drops/s, about 1300 drops alive):
```
A clear                 151.2 fps   weather CPU 0.001 ms/frame
B storm 8500            151.1 fps   weather CPU 0.138 ms/frame (spawn + update 0.055, draw 0.082)
G storm 6000 (override) 187.7 fps   weather CPU 0.123 ms/frame
H clear                 188.0 fps
```
The weather code costs 0.14 ms per frame, about 2 % of a 6.6 ms frame; back-to-back clear / storm runs differ by 0.07 % and 0.2 %. The machine's own frame rate drifts between runs (130 to 188 fps for the same clear view), so the pairs next to each other are the comparison. The first attempt (8 s, further apart) read 12 %, which was that drift: the measured CPU cost of the weather is the stable number. At most 10 % drop holds.

## Real build
- `scripts\smoke-map.bat de_dust2 40` (single-player, real): `logcheck: engine log OK (0 warnings)`.
- Real build multiplayer (`+tf_weather storm +tf_weather_time night +maxplayers 4 +map de_dust2`, quiet): `logcheck engine --quiet`: `engine log OK (0 warnings)`, no Host_Error / Sys_Error / crash.

## Notes for P15ck.6 (fog) and P15ck.7 (thunderstorm)
- Per frame the weather runs from `R_DrawWeather` -> `ProcessRain` -> `TF_FrameUpdate` (`client/render/r_weather.cpp`): the plan comes from `tf_weather_client::Current()`; the openness (0..1, smoothed) is `tf_weather_sound::CurrentOpenness()`, the per-cell cache is `tf_weather_columns::Resolve( x, y, viewZ, skyZ )` / `Openness()`.
- P15ck.7: the thunder files are installed as `sound\weather\thunder1.wav`, `thunder2.wav`, `thunder_clap.wav` (no cue loop; play them once with `EV_PlaySound` from `tf_weather_sound`, scale the volume with `OpenCurve( openness )` so a clap is quieter indoors; copy the missing-file rule of `Present()` in `client/tf_weather_sound.cpp`: check the file once, one `sound-missing` line, then silence). A storm already plays the wind loop and its rain has `kStormDrips` 8500, `kStormAlpha` 2.8, wind x1.5.
- P15ck.6: rain and snow are drawn additively (`kRenderTransAdd`) after the translucent pass in `R_DrawWeather` (`DrawRain`); if the fog pass does not already cover them, dense fog may want them fainter: `RainParams::alphaScale` is the one knob per plan (`ParamsFor`).
- Test build tools: `tf_dev_weather_stats`, `tf_dev_weather_cells 1`, `tf_dev_weather_fps <s>`, `tf_dev_weather_drips / _radius / _alpha / _size` (0 or 1 = the plan's value), test map `tf_weather` (`scripts\build-maps.bat tf_weather`), `tf_dev_eye_goto <x> <y> <z> <yaw>` for the viewpoints.
- A `tf_weather_selftest` run replaces the client's plan with its own test plans: re-issue `tf_dev_weather` after it in an evidence script.
