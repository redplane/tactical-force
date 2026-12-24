# P15ck.8: Create Server weather rows: implementation plan

Approved by the human 2026-12-25 (whole feature, every gate pre-approved). Design: `architecture-design.md` (decisions D8.1 to D8.9), unchanged.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15ck8-create-server-weather` from `tf-base-369`; PR into `master`; tag the next free `tf-base-N` at merge (checked with `git ls-remote --tags` because P15ck.4 runs in parallel; master merged into the branch first when it moved).
- hl: `features/p15ck8-create-server-weather` from `origin/main`; PR bumps the `game/primext` gitlink; CLAUDE.md and the three agent wiring blocks get the Create Server sentence.

## Changes (fork, `game/primext/`)
- `game_shared/tf_create_server.h/.cpp`: `GameForm::weather` / `weatherTime` (default Random), `GamePlan::weather` (`tf_weather`, `tf_weather_time`, always both; `settings` unchanged), `WeatherKindsFor`, `WeatherTimesFor`, `WeatherOffered`, `WeatherKindFromSaved`, `WeatherTimeFromSaved`, `FitWeatherToPlay`, `WeatherTimeActive`.
- `menu/tf_create_server_menu.cpp`: two `CTFDropDownStr` rows after Spectate (rows 7, 8; the bot rows move down; rows 40 high from y 180 so 14 rows fit 1024x768), lists rebuilt per game play, Time of day greyed while Weather is Off, archived cvars `ui_tf_cs_weather` / `ui_tf_cs_weather_time`, both added to `m_drops` (P15ce.8 first click), `plan.weather` executed after `plan.settings`, test-build `tf_dev_createserver` actions `weather`, `weathertime`, `opendrop`/`click weather|weathertime`, `TFCREATESTATE` and `TFCREATE start` fields.
- `client/tf_create_server_selftest.cpp`: new `TestWeatherRows` (no existing case changed).
- `TACTICAL_FORCE.md`: the rows and the dedicated-server cvars.

## Changes (hl)
- `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md`: Create Server sentence in the P15ck bullet.
- `plans/.../p15ck8-create-server-weather/`: this plan, `evidence.md`, evidence screenshots.
- gitlink bump.

## Tests
`tf_create_server_selftest` (test build) `TestWeatherRows`: list contents for all five game plays, Ghost/Zombie filtering, PlanGame words for every kind x time, Off keeps both words, Ghost/Zombie fall back to Random, `settings` still 8 with spectate last, `WeatherKindFromSaved` / `WeatherTimeFromSaved` (words, case, spaces, empty, nullptr, junk), `FitWeatherToPlay`, `WeatherTimeActive`. Existing tests touched: none. Menu behaviour (greying, filtering, first click, save/restore, started map) by evidence runs.

## Database / environment
None.
