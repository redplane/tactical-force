# P15ck.10 evidence: the finished weather end to end (test build `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, own worktree dist)

Fork: PR redplane/PrimeXT#376 (documentation only, merged, tag `tf-base-376`); the game binaries are the ones of `tf-base-375` (P15ck.1 to .9 merged). Everything below ran on that build.
Files are in `evidence/`: `sheet-*.jpg` (contact sheets of frames of the clips), `log-*.txt` (log excerpts), `scripts/` (every console script used; the clip scripts need `p10hdr.cfg`).

## How the clips were made (and a limit of this machine)
`scripts\record-clip.ps1` (ffmpeg `gdigrab` of the game window) exists, its exit codes 1 (usage), 2 (no ffmpeg) and 3 (no window) were exercised and `-WhatIf` prints the command, **but on this machine the desktop cannot be captured**: the display of the session is black (a desktop grab of the whole 1920x1200 screen is black, a window grab of the GL window is black), so a real window recording gives a black file. The clips were therefore made from the engine's own per-frame screenshots by the new `scripts\make-clip.py`:
the console script takes `screenshot` on every frame while `sys_timescale 0.15` and `fps_max 20` slow the game clock (a screenshot frame takes about 0.2 s of real time and so about 0.03 s of game time), the tool takes each picture's write time x 0.15 as its game time, cuts the gaps, resamples to 30 fps and writes H.264 (Main, yuv420p, 1280x720). Game time is exact (1 s of clip = 1 s of game), no focus, no mouse and no window are involved, the pictures are the game's own 1600x900 frames. **No clip has sound**: capture of the game's audio needs a real-time run, and this machine has only a virtual cable (`CABLE Output`, a DirectShow device `record-clip.ps1` can read through `TF_AUDIO_DEVICE`) that would need the system's default playback device switched. The sounds themselves are covered by the log lines of P15ck.5 and .7 (`TFWEATHERCL thunder-play`, `tf_dev_weather_stats` volumes).
Two limits found while recording (documented in `TACTICAL_FORCE.md`): `host_framerate` works only in single-player; a vote screen cannot be clicked from a waiting console script (`tf_dev_mapvote_menu click` is queued behind the script's waits), so the vote clip is driven by `tf_dev_mapvote_script "0.2:exec vcap.cfg"` and votes with the client command `tf_vote <n>`.

## Tests (final build)
| Command | MP (de_dust2, 4 slots) | SP (de_dust2) |
|---|---|---|
| `tf_weather_selftest` | 92 passed, 0 failed | 92 passed, 0 failed |
| `tf_test_weather` | 145 passed, 0 failed | 136 passed, 0 failed (plan cases skipped) |
| `tf_studio_blend_selftest` | 46 passed, 0 failed, 0 skipped | 46 passed |
| `tf_map_vote_selftest` | 137 passed, 0 failed | 137 passed |
| `tf_create_server_selftest` | 135 passed, 0 failed | 135 passed |
| `tf_test_mapvote timeline` / `options` | ok weather=0 and weather=1; Ghost de_dust2_cz `times=random,dusk,night kinds=random,clear,rain,fog,storm`; Default de_dust2 no Snow | |
| `tf_weather_columns_test` on `tf_weather` (with a bot) | 6 passed, 0 failed (784 cells, 256 open, 0 mismatches; 0 of 405 drops in the room) | |
(`evidence/log-selftests.txt`.) Python: `python -I scripts\assets\tests\test_tf_skies.py` Ran 26 tests OK; `python -m unittest discover -s scripts/maps/tests` Ran 142 tests OK; `python -m unittest discover -s scripts/assets/tests` Ran 106 tests OK. Existing tests touched: none. No retune was needed, so no pinned value changed.

## The cases of the description
| Case | What ran | Result |
|---|---|---|
| Default de_dust2: Original, Dawn, Dusk, Night | `tf_dev_weather <time> clear`, same view and route four times (`clip 01`) | `TFWEATHER ... time=original / dawn / dusk / night ... why=forced`; `sheet-1-times-original-dawn-dusk-night.jpg` |
| Rain outdoors, no rain indoors | `tf_weather` test map courtyard, tunnel, look back (`clip 02`) | rain stops at the tunnel mouth, none inside, seen again looking out; `sheet-2-rain-indoors.jpg` |
| Snow refused on de_dust2, shown elsewhere | `tf_dev_weather dawn snow none` on de_dust2 and on de_cbble (`clip 03`) | de_dust2: `fix=banned` (`bans=rain:0,snow:1`), a dawn clear plan; de_cbble: `precip=snow` dawn and night; `log-rules.txt`, `sheet-3-snow-dawn-night.jpg` |
| Light and dense fog | `tf_dev_weather original fog light|dense` with a bot walking out of it (`clip 04`) | `fog=light` and `fog=dense`; `sheet-4-fog-light-dense.jpg` |
| Thunderstorm | `tf_dev_weather night storm none`, strikes with seeds 2173, 40822, 11945 (`clip 05`) | three strikes (`TFTHUNDER seed=...`), clouds and walls flash and fall back; `log-storm.txt`, `sheet-5-storm-strike.jpg` |
| Fairness limits | `tf_dev_weather night fog dense`, `dusk storm none` | `fix=night-dense-to-light`; a storm is always rain (`precip=rain storm=1`); `log-rules.txt` |
| Team Deathmatch, Free For All (one random plan each) | `+tf_mode tdm`, `+tf_mode ffa`, bots | TDM `time=dusk`, FFA `time=night`, Default `time=night fog=light`; `log-weather-lines.txt`, `sheet-10-tdm-ffa-default-singleplayer.jpg` |
| Ghost: a moving ghost in rain and in fog, no outline | `+tf_mode ghost`, Rebel bot running at 250 u/s toward the Special Force player, night rain then dusk dense fog (`clip 06`) | `TFGHOST match=on`, `TFSTEP p=2 speed=250.0`; the ghost is invisible to the Special Force player except for his name tag (5 to 10 % opacity by design); nothing outlines him in the rain or the fog; the last 7 s of the clip repeat the run with the test reveal (`tf_dev_ghost_reveal 1`) to show where he runs; `sheet-6-ghost-rain-fog.jpg` |
| Zombie at night, HUD unchanged | `+tf_mode zombie` with bots, dusk then night (`clip 07`) | HUM / ZOM scoreboard, radar and "Zombies appear in N" countdown drawn over the dark world; `sheet-7-zombie-dusk-night.jpg` |
| Create Server forced plan, Weather Off | the Create Server screen (`clip 09`): Weather Rain, Time of day Night, Ghost game play (no Snow in the list), Thunderstorm, then Off (Time of day greyed) | P15ck.8's `S` run (a started server `weather=rain weathertime=night ... why=forced`) is unchanged; `sheet-9-create-server-rows.jpg`, `log-createserver.txt` |
| End-of-match vote with the weather stage | `tf_test_mapvote start`, votes Team Deathmatch, de_dust2, Night, Rain (`clip 08`) | `TFVOTE vote stage=weather option=5 / 8`, `weather row=time time=night`, `row=kind kind=rain`, `finished ... weather="night rain"`, next map `TFWEATHER vote time=night kind=rain` then `time=night sky=tf_storm1 precip=rain why=voted`; a vote with no weather votes giving a random plan: P15ck.9's runs B and C (again in the unvoted run of this session: `TFVOTE weather row=time ... why=none-random`, next map `why=random`); `log-vote.txt`, `sheet-8-vote-stages.jpg` |
| Single-player unchanged | `+map de_dust2` without `maxplayers` (`clip 10`) | `TFWEATHER map=de_dust2 family=sp time=original sky=map:des ... why=sp`, `tf_dev_weather` and `tf_dev_thunder` refused (`why=singleplayer`), original sky, light and fog; `sheet-10-tdm-ffa-default-singleplayer.jpg` (bottom right) |
| HUD, crosshair, scope, minimap | the clips at night | scoreboard, timer, health and ammo, radar, crosshair and name tags are identical by day and by night (`sheet-1`, `sheet-7`); the scope and the flashbang white-out at night are P15ck.4's evidence (unchanged) |
| No rain indoors | `tf_weather_columns_test` and `clip 02` | 0 of 405 drops start or end inside the room; `evidence/log-selftests.txt` |

## FPS budget (`evidence/log-fps.txt`, `scripts/ev-fps.cfg`; de_dust2, same view, `fps_override 1`, `fps_max 0`, `tf_dev_weather_fps 6`)
| plan | fps | weather CPU per frame |
|---|---|---|
| night clear | 432.2 | 0.001 ms |
| night storm | 416.2 (3.7 % lower) | 0.083 ms |
| night clear | 429.8 | 0.001 ms |
| night storm | 415.1 (3.4 % lower) | 0.105 ms |
| dusk clear | 427.0 | 0.001 ms |
| dusk storm | 403.5 (5.5 % lower) | 0.127 ms |
The budget (at most 10 % drop) holds with room. (A first run without `fps_override 1` was capped at 200 fps by the multiplayer soft limit and showed no difference; the weather code cost there was 0.14 to 0.155 ms per frame.) Another instance of the game from a different checkout ran on the machine during the later runs.

## Real build smoke (`BUILD_KIND` game, quiet, `scripts\run.bat`, run to `quit`, `logcheck engine --quiet`)
| Run | Result |
|---|---|
| single-player `+map de_dust2`, skies and sounds imported | `engine log OK (0 warnings)`, no Host_Error / Sys_Error, no `missed or incomplete skybox` |
| multiplayer `+maxplayers 4 +tf_weather storm +tf_weather_time night +map de_dust2`, imported | same |
| single-player, the 14 skies (`gfx\env\tf_*`) and `sound\weather` moved out | same |
| multiplayer storm night, skies and sounds moved out | same (the map's own sky is used, the sounds are silent) |
Logs: `evidence/real-*.log`.

## Values for the human to judge (all pinned by self-tests; one place each)
- Time of day: Original 1.00 / Dawn 0.85 / Dusk 0.62 / Night 0.32 (pixel brightness about 0.87 / 0.64 / 0.37 of Original); player light floor 0.5; tints dawn warm pink, dusk orange, night blue and less saturated (`tf_weather_light`).
- Fog: Light density byte 16 (half visible at about 1250 u), Dense 36 (about 555 u); colours by time of day; human cull at 98 % opaque (Light 7050 u, Dense 3135 u), bot sight at 90 % (4150 u, 1845 u) (`tf_weather_fog`).
- Rain and snow: storm 8500 drops per second, about 1300 alive; rain loop 0.35 outdoors, 0.0875 indoors; wind (`tf_weather_precip`, `tf_weather_sound`).
- Storm: a strike every 6 to 25 s, 1 to 3 pulses of 0.08 to 0.25 s; map light boost 0.30 to 0.50, sky boost 2 to 3 (the flash reads moderate, about +8 to +12 % mean picture brightness in the moving clip and +21 % at a frozen peak; `kMinWorldBoost` / `kMaxWorldBoost`, `kMinSkyBoost` / `kMaxSkyBoost` in `tf_weather_storm.h` if a harder flash is wanted); thunder 0.6 x openness (`tf_weather_storm`).
- Observation, not changed: in dense fog the name tag of a distant enemy still floats over a nearly invisible bot (the tag is the normal HUD name bar of a player that the server did send; the cull above is where he stops being sent). The human may want the tag to fade with the fog.
- Observation, not changed: the ghost is 5 to 10 % visible by design, so in a video he can hardly be seen; the clip says so.

## Clips (`D:\big-projects\hl\.tools\weather-videos\`, git-ignored, never committed; all H.264 Main 1280x720 30 fps, no audio)
| File | Caption |
|---|---|
| `p15ck10-01-dawn-dusk-night.mp4` | de_dust2: the same walk at Original, Dawn, Dusk and Night, HUD and minimap unchanged |
| `p15ck10-02-rain-outdoors-to-indoors.mp4` | Rain in the courtyard stops at the tunnel roof; looking back out, it falls only outside |
| `p15ck10-03-snow.mp4` | Snow on de_cbble at dawn and at night |
| `p15ck10-04-light-and-dense-fog.mp4` | Light fog then dense fog on de_dust2 with a bot walking out of it |
| `p15ck10-05-thunderstorm-night.mp4` | Night storm on de_dust2 with three lightning strikes |
| `p15ck10-06-ghost-rain-and-fog.mp4` | A running ghost in rain and in dense fog: nothing outlines him; last seconds with the debug reveal |
| `p15ck10-07-zombie-dusk-night.mp4` | Zombie match from dusk to night with the zombie HUD and countdown |
| `p15ck10-08-vote-weather-stage.mp4` | End-of-match vote: game play, map, the new Weather stage (Night, Rain), result and the next map with that weather |
| `p15ck10-09-create-server-weather-rows.mp4` | Create Server: Weather and Time of day rows, Ghost list without Snow, Off greys the time row |
| `p15ck10-10-singleplayer-no-weather.mp4` | Single-player de_dust2 keeps its own look; the night storm command is refused |
Sizes (MB) and durations (s): 01 3.80 / 13.9, 02 1.79 / 13.0, 03 5.47 / 12.8, 04 2.65 / 14.3, 05 5.58 / 23.3, 06 2.71 / 25.7, 07 0.96 / 26.7, 08 4.53 / 38.6, 09 0.24 / 22.0, 10 0.89 / 8.0.
