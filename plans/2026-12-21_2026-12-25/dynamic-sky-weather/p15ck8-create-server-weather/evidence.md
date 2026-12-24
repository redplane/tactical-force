# P15ck.8: Create Server weather rows: evidence

Fork PR: redplane/PrimeXT#370, merged, tag `tf-base-370`. Test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900 (one 1280x720 layout check), `TF_NO_MOUSE=1` (no mouse capture, no focus steal), `TF_LOADOUT_DIR` = a scratch folder. Own dist in this worktree. Screenshots (JPEG, quality 60) in `evidence/`.

## Self-test (test build)
`tf_create_server_selftest`: **135 passed, 0 failed** (24 new `TestWeatherRows` checks: the lists for all five game plays, the PlanGame words for every kind x time, Off keeps both words, Ghost / Zombie fall back to Random, `settings` unchanged (8, spectate last), saved words (case, spaces, empty, nullptr, junk), `FitWeatherToPlay`, `WeatherTimeActive`). No existing test changed.

## Create Server screen (`tf_dev_createserver`, TFCREATESTATE lines)
| Case | Result | Screenshot |
|---|---|---|
| E1 fresh form, nothing saved (an older setting without the rows) | `weather=random weathertime=random weathertimegrey=0` | `01_default_rows_random.jpg` |
| E2 Default Weather list | Random, Off, Clear, Rain, Snow, Fog, Thunderstorm | `02_default_weather_list.jpg` |
| E3 Default Time of day list | Random, Original, Dawn, Dusk, Night | `03_default_time_list.jpg` |
| E4/E5 first click (P15ce.8): real cursor move + KeyDown/KeyUp on the closed row, then on item 4 (Rain) and item 5 (Night) | each click worked at once: `open=weather` then `weather=rain open=none`; `open=weathertime` then `weathertime=night open=none` | `04_default_rain_night_after_clicks.jpg` |
| E6 Snow + Dawn chosen in Default, then Ghost selected | `weather=random weathertime=random` (visible fall-back) | `05_ghost_snow_dawn_fell_back_to_random.jpg` |
| E7 Ghost lists | Weather: Random, Off, Clear, Rain, Fog, Thunderstorm (no Snow); Time of day: Random, Dusk, Night (no Original, Dawn) | `06_ghost_weather_list.jpg`, `07_ghost_time_list.jpg` |
| E8 Ghost `weather snow`, `weathertime dawn` | `refused bad-weather`, `refused bad-weathertime`; rain / night accepted | |
| E9 Zombie, rain + night kept | `weather=rain weathertime=night` (same lists as Ghost) | `08_zombie_keeps_rain_night.jpg`, `09_zombie_weather_list.jpg` |
| E10 Default, Weather Off | `weather=off weathertime=dusk weathertimegrey=1`; the row is greyed, a click on it opens nothing (`open=none`) | `10_default_off_time_greyed.jpg` |
| E11 Weather back to Clear | `weathertimegrey=0`, `weathertime=dusk` (value kept) | `11_default_clear_time_active.jpg` |
| 1280x720 layout, Fill with bots on (the tallest form) | all rows fit; Weather list opens over the rows below | `15_1280x720_bots_on_layout.jpg`, `16_1280x720_weather_list.jpg` |

## Started server (S)
Default, `de_dust2_cz`, Weather Rain, Time of day Night, OK:
```
TFCREATE start team=auto map=de_dust2_cz play="Default" mode=default ... spectate=team weather=rain weathertime=night players=8 cap=32 ...
TFWEATHER map=de_dust2_cz family=open time=night sky=tf_overcast1 precip=rain fog=none storm=0 seed=8569 why=forced
TFWEATHERCL family=open time=night precip=rain fog=none storm=0 seed=8569 active=1
"tf_weather" is "rain"   "tf_weather_time" is "night"
```
Screenshot `12_started_rain_night_map.jpg` (the plan's overcast sky; the darkness and the rain particles are P15ck.4 / P15ck.5, not merged yet).

## Saved values (R)
The engine run uses `-nowriteconfig` (TF_NO_MOUSE=1 in `run.bat`), so a real process restart could not write `config.cfg`. The archived cvars were instead set after the first open (as the engine restores them from `config.cfg` at start) and the form opened again, which runs the same `LoadSaved` path:
- R0 nothing saved: Random / Random. R1 `ui_tf_cs_play Ghost`, weather `rain`, time `night`: the form shows Ghost, `weather=rain weathertime=night` (`13_restart_saved_ghost_rain_night.jpg`). R2 switch to Default: rain / night kept. R3 an unsaved edit (snow) is lost on reopen: rain / night.
- R4 junk words (`blizzard`, `midnight`): `weather=random weathertime=random`.
- R5 saved `snow` + `dawn` with Ghost: shown as Random / Random (`14_saved_snow_dawn_with_ghost_shows_random.jpg`).
The archived flag is the same one the other `ui_tf_cs_*` rows use; `SaveChoices` writes both cvars at OK (S shows them in the `start` line).

## Real-build smoke
- `scripts\smoke-map.bat de_dust2_cz 40` (real build): `logcheck: engine log OK (0 warnings)`.
- Real build multiplayer (`+maxplayers 4 +map de_dust2_cz`, `TF_EXPECT_KIND=game`): no Host_Error / Sys_Error; `logcheck engine --quiet`: `engine log OK (0 warnings)`.

## Notes for P15ck.9 (the vote stage)
- `tf_create_server::WeatherKindsFor( GamePlay )` / `WeatherTimesFor( GamePlay )` / `FitWeatherToPlay` are the pure filters; reuse them for the vote rows.
- The host's Create Server choice is in the server cvars `tf_weather` / `tf_weather_time` for the whole server run; the menu never touches `tf_weather_vote` (P15ck.9 owns it).
- The Create Server rows are 40 high from y 180 now (`kRowH`, `kFirstY`); `botdiffrow` in `TFCREATESTATE` is 11 / 10 (was 9 / 8).
- Dev commands: `tf_dev_createserver weather|weathertime <word>`, `opendrop|click weather|weathertime`, `click weatheritem<N>` / `weathertimeitem<N>`.
