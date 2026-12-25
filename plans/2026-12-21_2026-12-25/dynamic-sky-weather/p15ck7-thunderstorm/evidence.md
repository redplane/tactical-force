# P15ck.7 evidence (test build, TF_EXPECT_KIND=test, scripts\run.bat 1600x900, TF_NO_MOUSE=1, TF_LOADOUT_DIR scratch, own worktree dist)

Files are in `evidence/` next to this file: `shots/` (JPEG screenshots and `sheet_*.jpg` contact sheets, 2x2), the `ev-*.cfg` console scripts and the log excerpts (`*-log.txt`).
Fork branch `tf/p15ck7-thunderstorm` (PR redplane/PrimeXT#375, tag `tf-base-375`), merged with master at `tf-base-374` (P15ck.6, fog), rebuilt and re-tested. Both builds succeed
(`scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`).

## Tests
- `tf_weather_selftest` (client): **92 passed, 0 failed** (85 before the merge with P15ck.6: 63 of P15ck.1 to .5 plus 22 new `storm:` cases; the merge adds 7 fog cases). `evidence/selftest-storm-cases-log.txt` holds the 22 storm cases:
  the TFThunder message round-trips for every seed 0..65535, bad length refused with the seed untouched, 10000 seeds in range (1 to 3 pulses, pulse 0.08-0.25 s, pause 0.05-0.20 s, map boost 0.30-0.50, sky boost 2-3,
  thunder 0..2, delay 0.3-3.0 s), every pulse count and thunder sound occurs, the same seed gives the identical strike, different seeds differ, the flash curve (0 before, between and after, 1 at the peak, never outside 0..1),
  `NextGap` 6 to 25 s over 10000 draws, a strike with no plan or in a rain plan is ignored, at the peak the map light is x(1 + worldBoost) and the sky x skyBoost, the thunder is due at its delay,
  **after the strike the light factor equals the time-of-day factor exactly and the sky term is exactly 1**, a map change drops the strike.
- `tf_test_weather` (server): 145 passed, 0 failed (121 before the merge; the task adds none). `tf_weather_selftest` gives 85 passed, 0 failed (before the merge) in single-player and in a Ghost and a Zombie match too (`evidence/singleplayer-log.txt`, `ghost-log.txt`, `zombie-log.txt`).
- Existing tests touched: none (`git diff` of `tf_weather_selftest.cpp` has no removed line).

## What a strike looks like (de_dust2, `evidence/shots/de_dust2_*`, `sheet_de_dust2_0..2.jpg`)
A frozen strike (`tf_dev_thunder_at <t>`, test build) so the screenshot hits the exact moment; seed 2173 (3 pulses, thunder clap after 2.27 s). Mean luma of the whole picture, before / peak / falling / after (the pictures `01` to `04` dusk, `05` to `08` night):
| plan | before | peak (flash 1.0) | falling (0.12 s) | after |
|---|---|---|---|---|
| dusk storm | 55.2 (sky 41.8, ground 64.6) | 68.1 (+23 %; sky 55.4, ground 77.4) | 62.0 | 56.9 |
| night storm | 28.6 | 34.5 (+21 %) | 31.3 | 27.6 |
| flashbang (`09_flashbang_night_for_comparison`) | | 254.6 (full white) | | |
Judged by eye: the storm clouds light up and the rain streaks catch the light, the walls and floor brighten a little and the picture is back to its dark mood in the next frames; the walls keep their colour and nothing turns white. A flashbang is a full white-out (luma 254.6); a strike never exceeds +25 % and has no overlay, so the two cannot be confused. The night strike returns to night darkness (27.6 against 28.6 before, the small difference is the auto exposure and the rain). After the merge with P15ck.6 (fog) the same run gives 55.6 / 67.4 / 61.9 / 56.9 and 28.4 / 34.3 / 31.2 / 28.2.
Honest note for tuning (P15ck.10): the sky boost of 2 to 3 reads as a clear but moderate brightening of the cloud layer (sky band +30 %); the map boost 0.30 to 0.50 reads as "a little". `kMinSkyBoost` / `kMaxSkyBoost` and `kMinWorldBoost` / `kMaxWorldBoost` in `game_shared/tf_weather_storm.h` are the knobs if the human wants a harder flash.

## Outdoors and indoors (`tf_weather` test map, `evidence/shots/tf_weather_*`, `sheet_tf_weather_*.jpg`)
Courtyard (open sky) `10` to `12`: before, peak, after. Roofed room with a window `20` to `22` (night) and `30` to `32` (dusk): the walls inside brighten too (accepted, Q13: they use the same style-0 light), the rain seen through the window and the sky in it flash. Room luma at night 8.4 -> 11.8 (peak) -> 9.8; the window and sky band 27.8 -> 31.3.

## Two clients and a late joiner (`evidence/two-clients-and-late-joiner-log.txt`, `ev-mp-host.cfg`, `ev-mp-client.cfg`)
A listen server with `+tf_weather storm +tf_weather_time dusk` (natural strikes only, no test command), client B (`TF_INSTANCE=clientB`) joined at the start, client C (`clientC`) joined after the fourth strike. The server logged 8 strikes (`TFTHUNDER seed=16319 next=12.8`, ...). The `TFWEATHERCL thunder seed= pulses= thunder= delay=` lines:
- B (5 strikes before it left): 16319, 11945, 11820, 54293, 40822, each with the same pulses, thunder choice and delay as the host's client.
- C (late joiner): 40822, 49573, 47007, 49215 only: the past strikes (16319 ... 54293) are not replayed; from the moment it joined it gets every strike with the same seed, pulses, thunder and delay as the host and B.
Gaps between strikes in the server log: 12.8, 10.2, 22.6, 22.4, 14.2, 10.0, 13.9, 11.9 s (all inside 6 to 25).

## Thunder sound (`evidence/sound-log.txt`, `ev-thunder-sound.cfg`)
`TFWEATHERCL thunder-play sample=weather/thunder_clap.wav volume=0.600 openness=1.00` in the courtyard; in the roofed room `sample=weather/thunder1.wav volume=0.240 openness=0.20` (volume 0.6 x `OpenCurve( openness )`, a quarter at the least). `soundlist` shows `sound/weather/thunder_clap.wav` and `thunder1.wav` registered by the engine. Missing file (`evidence/sound-missing-log.txt`, `thunder_clap.wav` renamed away): one `TFWEATHERCL sound-missing=weather/thunder_clap.wav`, the strike still flashes, no error. No recording: the machine has no audio capture, the log lines are the proof; P15ck.10 makes the final video.

## Single-player, Ghost, Zombie
- Single-player (`evidence/singleplayer-log.txt`, `shots/sp_01_no_storm_no_strike.jpg`): `TFWEATHER map=de_dust2 family=sp`, `tf_dev_weather` and `tf_dev_thunder` refused (`why=singleplayer`), a strike fed straight to the client is ignored (`TFWEATHERCL thunder seed=1234 ignored (no storm plan)`), the picture is the plain map.
- Ghost (`evidence/ghost-log.txt`, `shots/ghost_*`, `sheet_ghost_0.jpg`) and Zombie (`evidence/zombie-log.txt`, `shots/zombie_*`, `sheet_zombie_0.jpg`): Dark family, `time=night sky=tf_storm1 precip=rain storm=1`; before / peak / after with the HUD on (scoreboard, "Zombies appear in", minimap, knife and hands are drawn unchanged over the flashed world), `tf_weather_selftest` 85 passed (before the merge with fog, 92 after) in both.

## Real build (`evidence/real-mp-engine.log`, `evidence/real-sp-engine.log`, `shots/real_mp_storm_01_quiet_hud.jpg`)
`TF_EXPECT_KIND=game`: a listen server with `+tf_weather storm +tf_weather_time night` run for about 100 s (a strike every 6 to 25 s) and `scripts\smoke-map.bat de_dust2 40` (single-player): `logcheck engine --quiet`: `engine log OK (0 warnings)` for both, no Host_Error / Sys_Error / crash. (Built and run before the merge with fog; the merge adds nothing here and the test build was rebuilt and re-run after it.)

## Network
One `TFThunder` message of 2 bytes per strike, `MSG_ALL` reliable, every 6 to 25 s (about 0.2 bytes/s). Late joiners get the next strikes only. A bot client gets no message (`MSG_ALL` skips fake clients).

## Notes for P15ck.10 (acceptance) and later
- Files: `game_shared/tf_weather_storm.{h,cpp}` (rules, both DLLs), `server/tf_weather_server.cpp` (`Frame`, `SendStrike`), `client/tf_weather_storm_client.{h,cpp}`. The flash is `tf_weather_client::SetLightFlash( 1 + flash x worldBoost )` and `GetSkyBrightness() x SkyFlashTerm()`; both are exactly 1 outside a pulse.
- Test build: `tf_dev_thunder [seed]` / `tf_dev_thunder_seed <n>` (server, refused in single-player and without a storm plan: `TFWEATHER refuse cmd=tf_dev_thunder why=singleplayer|nostorm`), `tf_dev_thunder_at <seconds>|off` (client: freezes the current strike at that moment; useful for screenshots because a screenshot frame lasts 0.2 s and a pulse 0.1 to 0.25 s). Seed 2173 has 3 pulses, thunder clap, delay 2.27 s; at 0.02 s the flash is exactly 1.
- Natural strikes also arrive in evidence runs (the storm schedule keeps running while a frozen test strike is shown; a new strike replaces the one on screen).
- Strikes also run during freeze time, the intermission and the vote; the screens and the HUD are not touched (no overlay exists to draw).
- Single-player has no weather, so no strike; Ghost and Zombie storms behave as Open ones.
