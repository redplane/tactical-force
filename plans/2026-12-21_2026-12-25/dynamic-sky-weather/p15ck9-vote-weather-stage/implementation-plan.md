# P15ck.9: End-of-match vote, the weather stage: implementation plan

Approved by the human 2026-12-25 (whole feature, every gate pre-approved; "In map vote, player can vote for weather after map selection, if no vote, weather will be randomized."). Design: `architecture-design.md` (D9.1 to D9.11).

## Branches
- Fork `redplane/PrimeXT`: `tf/p15ck9-vote-weather-stage` from `tf-base-370`; PR into `master`; the next free `tf-base-N` at merge (checked with `git ls-remote --tags`; P15ck.4 and P15ck.5 run in parallel; master merged into the branch first when it moved).
- hl: `features/p15ck9-vote-weather-stage` from `origin/main`; PR bumps the `game/primext` gitlink; CLAUDE.md and the three agent wiring blocks get the vote sentence.

## Changes (fork, `game/primext/`)
- `game_shared/tf_map_vote.{h,cpp}`: `Stage::Weather = 6`, `Order`, `KnownStage`, `MaxOptionsFor`, `Timeline::weatherEnd`, `MakeTimeline( now, hold, weatherStage )`, `CloseStage( Weather )`, `WeatherOptions`, `PackWeatherVote` / `UnpackWeatherVote`, the two contexts, `TallyWeather`, Encode / Decode / ParseStateText with 11 options in the Weather stage.
- `server/tf_map_vote_server.{h,cpp}`: `EnterWeather`, `FinishWeather`, per-row picks, early close on both rows, `Outcome::weatherVote`, skip on Off, logs, test commands `check weather`, `options`, `timeline`.
- `server/gamerules/{gamerules.h,multiplay_gamerules.cpp}`: `ChangeLevel` gets a last parameter `weatherVote` and sets `tf_weather_vote`.
- `server/tf_weather_server.{h,cpp}`: `BansFor( map )`, `HostWeatherOff()`; `BeginMap`: when a vote ran, both rows are the vote's (a Random row is random by the chance table, not the host's setting); log `TFWEATHER vote time= kind=`.
- `client/tf_map_vote_client.cpp`: the Weather stage keeps the screen reopenable.
- `menu/tf_vote_menu.cpp`: two-row Weather stage (labels, picks, Random highlighted until a pick), Show text with the weather.
- `client/tf_map_vote_selftest.cpp`, `server/tf_weather_test.cpp`: new cases only.
- `TACTICAL_FORCE.md`: the Weather stage.

## Deviations from the design (and why)
- `kMaxOptions` stays 6; the Weather stage has its own limit 11 (`kMaxWeatherOptions`, `MaxOptionsFor( stage )`). The design said 11 for every stage, but the existing self-test cases "too many options refused" (9 options in the Play stage) and "more than 6 counts" in the cvar text would then fail, and the design says no existing test changes. Behaviour is the same for the player.
- A vote that ran makes both rows the vote's (D9.6 / acceptance: "with no votes at all the weather is fully random by those rules" and "the voted weather applies to that one next map; the map after it ... uses the host's settings again"): a Random row is random by the chance table, not the host's forced value.

## Tests
- `tf_map_vote_selftest` (test build) new cases only: weather timeline (4 + 10 + 12 + 10 + 3 s, StageAt, off = old timeline, CloseStage of Weather / Map / Play, early close, `Order`, stage values); options per game play (Default, TDM, FFA, Ghost, Zombie) and bans (snow, rain -> no Thunderstorm, storm, fog, every precipitation, everything); pack / unpack; both contexts; `TallyWeather` (votes, ties, no votes, Random tile, one row only, out of range, Ghost lists, no options, handoff texts); wire (11 options in 192 bytes, counts only, N = 12 refused, 9 options refused in the map stage, stage bytes 77 and 7 refused, Show with the weather context); cvar text with 11 counts.
- `tf_weather_selftest` new case: a voted Snow on a snow-banning map is re-drawn with `fix=banned`; the Snow + Original correction is reported.
- Server `tf_test_mapvote timeline|options|check weather` and staged runs (evidence): votes -> `night rain`, no votes -> `random random`, Random tile, Off skipping the stage.
- Existing tests touched: none.

## Database / environment
None.
