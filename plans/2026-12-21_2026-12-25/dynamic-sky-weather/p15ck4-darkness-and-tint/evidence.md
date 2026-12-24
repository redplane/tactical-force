# P15ck.4 evidence (test build, TF_EXPECT_KIND=test, scripts\run.bat 1600x900, TF_NO_MOUSE=1, TF_LOADOUT_DIR scratch, own worktree dist)

Files are in `evidence/` next to this file: `shots/` (full-size JPEGs, `times_` / `hud_` / `zombie_` / `ghost_` / `sp_` / `real_`), the contact sheets (`sheet-*.jpg`), the `ev-*.cfg` console scripts and the run logs.
Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both succeed on the branch merged with `master` at `tf-base-370` (P15ck.8).

## Tests
- `tf_weather_selftest`: `34 passed, 0 failed` (was 15; 19 new cases in `TestWeatherLight`: the four levels, the gamma factor and Original exactly 1, the player floor at night / dawn / prop / Original / tuning override, the minimap rule, the tint identity and direction per time, `TintApplies` with `r_postfx_enable` 0 and 1, and the runtime check on the real `tr.lightstyle` arrays: at Night style 0 = base x factor within 1 % and a lamp style (40) untouched, the lightning boost, Reset and an inactive single-player plan restore the base, the tuning override and its clearing). Same 34 in single-player.
- `tf_test_weather` (server): `119 passed, 0 failed` (unchanged). `tf_create_server_selftest` (P15ck.8): `135 passed, 0 failed` after the merge (`evidence/post-merge-tests-log.txt`).
- Existing tests touched: none (the new cases are additions; an accidental edit of the P15ck.3 sky cases was caught and reverted, `git diff` of `tf_weather_selftest.cpp` has no removed line).

## Tuning (by eye and by measurement against the unweathered picture)
- First attempt, a plain `factor` on style 0 (0.80 / 0.60 / 0.38): the picture hardly changed. Two causes. The renderer applies a display gamma after the lighting (so the factor is a power: the shader factor is level^1.6, measured; the sky needs 2.2). And the HDR eye adaptation (`generate_exposure_fp.glsl`, `r_tonemap` on by default) brightens a dark scene back toward day (measured: Night came out at 0.45 of Original instead of 0.32). The exposure shader now divides the measured luminance by the new uniform `u_WeatherLight` (the same factor), so the exposure stays the day one: a dusk or night stays dark and a muzzle flash still lights the scene.
- Final: level Original 1.00 / Dawn 0.85 / Dusk 0.62 / Night 0.32, pixel brightness of the floor and walls (mean luma of a crop, same view, 1600x900): Original 90.9, Dawn 78.7 (0.87; 73.2 = 0.80 with another dawn sky: the exposure follows the sky picture a little), Dusk 58.5 (0.64; 0.56 in another run), Night 33.8 (0.37). The human's "about 0.80 / 0.60 / 0.38" is met within the sky-dependent spread; the final values are for the human to approve in P15ck.10.
- Tint: Dawn (1.10, 0.96, 0.98, sat 1.00) warm pink, Dusk (1.12, 0.94, 0.80, 0.95) orange, Night (0.72, 0.88, 1.22, 0.55) blue and less saturated. The first night tint (0.85, 0.92, 1.10, 0.80) left sand and stone brown; three tints were compared with `tf_dev_weather_tint` and the third read as a cool early night.

## Same view at Original / Dawn / Dusk / Night (`evidence/sheet-original-dawn-dusk-night.jpg`, `shots/times_de_dust2_shot0000..0003.jpg`)
de_dust2, multiplayer, same player position, two paused bots. Verdict (judged against what real dusk and early night look like, side by side): Dawn is a slightly cooler, pinker light with the pink dawn sky; Dusk is a low warm orange light with a purple-pink sky, long shade, clearly dimmer than noon but every wall still readable; Night is a dark blue-grey scene lit by the moon, stone desaturated and cool, edges still readable, not a flat grey dim. The sky pictures come from P15ck.3.

## A player in shade at night (`evidence/sheet-bots-night-floor.jpg`, `shots/times_de_dust2_shot0003..0006.jpg`)
Two bots at night, far and close, with the default floor (left) and with the floor off (`tf_dev_weather_light 0.32 0`, right): the bots are visible and readable in both, the floor lifts a bot from 0.56 to 0.71 of its day pixel brightness (crop of two bots, day 20.5 / night with floor 14.5 / without 11.4; a perceived floor of 1.0 gives 19.6). A bot is never black. Players, bots, their held weapon and (by the same entity test) spectated players take the floor; props, NPCs and floor weapons take the plain factor.

## HUD, crosshair, scope, minimap and the flashbang at night (`evidence/sheet-hud-scope-flash.jpg`)
Same player with a scout, day beside night: the scoreboard, timer, health and ammo panels, the radar and its markers, the crosshair and the scope overlay are identical (the minimap image is as bright at night as by day: baked at the normal light); the flashbang at night is the same full white-out (`TFFLASH draw white=1.00`, crop luma 169.7). The view model keeps its light (it is not a player entity).

## Ghost and Zombie matches (`evidence/sheet-zombie-ghost.jpg`)
`+tf_mode zombie`: Dark family plan `time=dusk` then `tf_dev_weather night`: the zombie scoreboard (HUM / ZOM), "Zombies appear in" message, minimap and hands are drawn unchanged over the darkened world. `+tf_mode ghost`: dusk and night views with the HUD. A ghost's opacity is untouched (the floor lifts colour only).

## Single-player (`evidence/singleplayer-log.txt`, `shots/sp_de_dust2_shot0000.jpg`, `evidence/sheet-singleplayer-vs-multiplayer-original.jpg`)
`TFWEATHER map=de_dust2 family=sp time=original ...`; `tf_dev_weather night` is refused (`why=singleplayer`); the single-player picture has mean luma 91.5 against 90.9 of multiplayer Original at the same spot (no darkening, no tint); `tf_weather_selftest` 34 passed in single-player too.

## Log line
`TFWEATHERCL light time=night factor=0.162 floor=0.330 tint=0.72,0.88,1.22,0.55` (shader factors = level^1.6) in `evidence/*-run-log.txt`.

## Real build (`evidence/real-mp-engine.log`, `evidence/real-sp-engine.log`, `shots/real_mp_quiet_hud.jpg`)
`scripts\run.bat x64 +maxplayers 4 +map de_dust2` and single-player `+map de_dust2` on the real build (`BUILD_KIND` game), merged with tf-base-370: `logcheck engine --quiet`: `engine log OK (0 warnings)` for both, no Host_Error / Sys_Error / crash; the quiet screenshot shows the HUD without debug text.

## Notes for later tasks
- **Style-0 factor API (P15ck.7):** `tf_weather_client::LightFactor()` = `StyleShaderFactor( time )` x the flash boost; `tf_weather_client::SetLightFlash( boost )` (1.0 = none, reset by `Reset`). `R_ApplyWeatherLight()` writes `tr.lightstyle[0] = tr.lightstyleBase[0] * LightFactor()` every frame, the exposure shader reads the same factor (`u_WeatherLight`), so a boost above 1 shows as a real flash (exposure does not cancel it). The sky takes its flash through `GetSkyBrightness()` (P15ck.3). The studio path lifts a player to `ModelLightFactor( true )`.
- **Fog (P15ck.6):** a dark scene needs the fog colour to follow the time of day; the tint is applied after the fog in the post pass, so a fog colour is tinted too.
- The weather factors are level^1.6 for the world and level^2.2 for the sky picture; `kStyleGamma` is the one constant to change if the lightmap shader changes.
- Test build: `tf_dev_weather_light <level> [floor level] | off`, `tf_dev_weather_tint <r> <g> <b> <sat> | off`.
