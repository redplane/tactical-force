# P15ck.8: Create Server weather rows: architecture design

- **Task:** P15ck.8 (`dynamic-sky-weather/p15ck8-create-server-weather/`), feature F15ck.8 (goal.md Q5, D1, D4, D5).
- **Depends on:** P15ck.2 (cvars `tf_weather`, `tf_weather_time`; `game_shared/tf_weather_choice`). Independent of P15ck.3 to .7 and .9.
- **Branches:** fork `tf/p15ck8-create-server-weather` from the latest `tf-base-N` that contains P15ck.2; hl `features/p15ck8-create-server-weather`.
- **Status: ready.** No existing self-test changes (D8.4 keeps the pinned settings list unchanged).
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

Two new Create Server rows, "Weather" and "Time of day", saved like the other rows, filtered for Ghost and Zombie, that set the server's `tf_weather` and
`tf_weather_time` when the server starts.

## Findings (code)

- `menu/tf_create_server_menu.cpp`: drop-down rows are `CTFDropDownStr` (`play, map, botDiff, team, spectate`, `:117`), placed with `at( item, row )`,
  greyed with `SetGrayed`, saved in archived menu cvars `ui_tf_cs_*` (`:171-184`, read `:539-566`, written `:575-589`), and listed in `m_drops` for the
  P15ce.8 option-click handling. The test-build command `tf_dev_createserver` drives the form (`click`, `opendrop`, `spectate`, ... `:800-1040`) and the
  `TFCREATESTATE` / `TFCREATE start` log lines (`:892`, `:980`).
- `game_shared/tf_create_server.{h,cpp}`: `PlanGame( GameForm, mapInstalled, GamePlan & )` fills `GamePlan::settings`, executed in order by the menu
  (`:973`). Existing self-tests pin `settings.size() == 8` and its names, and that `tf_spectate_mode` is the last setting
  (`client/tf_create_server_selftest.cpp:223-226, 331-334, 400-402`).
- The menu DLL compiles `tf_create_server.cpp`; P15ck.2 adds `tf_weather_choice.cpp` to the menu target.

## Decisions

| # | Decision |
|---|---|
| D8.1 | **Rows:** "Weather" (Random, Off, Clear, Rain, Snow, Fog, Thunderstorm; default Random) and "Time of day" (Random, Original, Dawn, Dusk, Night; default Random), labels from `tf_weather_choice::Label`, placed after the Spectate row in the form's existing grid (the form grows by one line pair; the layout is checked on screenshots at 1600x900 and 1280x720). Both rows are shown for every game play. |
| D8.2 | **Filtering:** for Ghost and Zombie the lists hold only the choices `tf_weather_choice::OfferedInDark` allows (no Snow; no Original, Dawn). When the game play changes and the selected value is not offered, the row selects Random (visibly). Pure helper `tf_create_server::WeatherKindsFor( GamePlay )` / `WeatherTimesFor( GamePlay )` returns the ordered lists. |
| D8.3 | **Off:** when Weather is Off, Time of day is greyed out (`SetGrayed`) and keeps its value (restored when Weather is switched back). |
| D8.4 | **Settings:** `GameForm` gains `HostKind weather = Random; HostTime weatherTime = Random;`. `GamePlan` gains a **separate** `std::vector<Setting> weather` = `{ "tf_weather", SettingWord( kind ) }, { "tf_weather_time", SettingWord( time ) }` (Off still sends both). The menu executes `plan.settings` and then `plan.weather`, both before the map command. Keeping them out of `settings` leaves the pinned list (8 names, spectate last) unchanged: no existing test changes. |
| D8.5 | **Saved values:** archived menu cvars `ui_tf_cs_weather` (default `random`) and `ui_tf_cs_weather_time` (default `random`), stored as setting words; a missing or unknown saved value (an older menu) loads as Random. Pure `tf_create_server::WeatherKindFromSaved` / `WeatherTimeFromSaved`. |
| D8.6 | **Option-click:** both drop-downs are added to `m_drops` (P15ce.8 first-click rule) and to `tf_dev_createserver`: `click weather|weathertime`, `opendrop weather|weathertime`, `weather <word>`, `weathertime <word>`; `TFCREATESTATE` adds `weather=<word> weathertime=<word> weathertimegrey=<0|1>`; `TFCREATE start` adds `weather=<word> weathertime=<word>`. |
| D8.7 | **Dedicated server:** no menu; the host sets `tf_weather` / `tf_weather_time` in `server.cfg` or on the command line (documented in TACTICAL_FORCE.md). |
| D8.8 | **Precedence:** the host settings apply to every map reached without a vote (P15ck.2 reads them at each map load); a voted map uses `tf_weather_vote` once (P15ck.9). A forced kind banned on the map is re-drawn by P15ck.2 and logged. |
| D8.9 | CLAUDE.md "Dynamic sky and weather (P15ck)" bullet gets the sentence: "Create Server has Weather (Random, Off, Clear, Rain, Snow, Fog, Thunderstorm) and Time of day (Random, Original, Dawn, Dusk, Night) rows, filtered for Ghost / Zombie, setting `tf_weather` / `tf_weather_time` for maps reached without a vote" (with the three wiring blocks). |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Menu cvars (archived) | `ui_tf_cs_weather`, `ui_tf_cs_weather_time` | new | setting words; unknown -> random |
| Server cvars | `tf_weather`, `tf_weather_time` | set by the menu at start | P15ck.2 |
| Test-build menu command | `tf_dev_createserver` | changed | new sub-commands of D8.6 |

## Environment variables

None.

## Tests to define

- `client/tf_create_server_selftest.cpp` (**new cases only**): `WeatherKindsFor` (Default / TDM / FFA: 7 kinds; Ghost / Zombie: Random, Off, Clear, Rain, Fog, Thunderstorm); `WeatherTimesFor` (all 5; Ghost / Zombie: Random, Dusk, Night); `PlanGame` fills `weather` with both settings and the right words for each combination, including Off; `settings` is unchanged (size 8 in the existing cases still hold); `WeatherKindFromSaved` / `WeatherTimeFromSaved` (each word, letter case, empty, junk, an old saved form without the cvars -> Random); a saved `snow` with Ghost selected falls back to Random (`FitWeatherToPlay`).
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_create_server.{h,cpp}` | `GameForm` fields, `GamePlan::weather`, the pure helpers |
| `menu/tf_create_server_menu.cpp` | two rows, filter on game-play change, greying, save / restore, execution of `plan.weather`, dev command and log fields |
| `client/tf_create_server_selftest.cpp` | the new cases |
| `TACTICAL_FORCE.md` | the rows and the dedicated-server cvars |
| hl `CLAUDE.md` + `.claude/agents/*.md` | D8.9 sentence |

## Contract

```cpp
namespace tf_create_server {
// GameForm: + tf_weather_choice::HostKind weather = Random; tf_weather_choice::HostTime weatherTime = Random;
// GamePlan: + std::vector<Setting> weather;   // tf_weather, tf_weather_time (executed after `settings`)
std::vector<tf_weather_choice::HostKind> WeatherKindsFor( GamePlay g );
std::vector<tf_weather_choice::HostTime> WeatherTimesFor( GamePlay g );
tf_weather_choice::HostKind WeatherKindFromSaved( const char *saved );
tf_weather_choice::HostTime WeatherTimeFromSaved( const char *saved );
void FitWeatherToPlay( GamePlay g, tf_weather_choice::HostKind &k, tf_weather_choice::HostTime &t );   // not offered -> Random
}
```

## Evidence plan

Test build, 1600x900, `TF_LOADOUT_DIR` scratch: the Create Server screen with both rows for Default and for Ghost (filtered lists), Off greying Time of day;
a server started with Night + Rain (`TFCREATE start ... weather=rain weathertime=night`, then `TFWEATHER ... why=forced` and a screenshot); the menu
reopened after a restart showing the saved rows; the first-click check of both drop-downs. Real-build smoke run.

## Done when

The self-tests pass, the evidence matches, both builds succeed, the CLAUDE.md sentence and wiring blocks are in sync.
