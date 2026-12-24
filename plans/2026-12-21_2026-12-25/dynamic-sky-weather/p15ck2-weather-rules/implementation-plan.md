# P15ck.2 implementation plan: one weather plan per map, chosen by fixed rules

Approval: the human approved the whole feature on 2026-12-25 and pre-approved every gate ("I only care about the final result"); this plan is written and implemented in the same run.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ck2-weather-rules` from `tf-base-364`, PR into `master`, merge, tag `tf-base-365`.
- hl: `features/p15ck2-weather-rules` from `main`: bumps the `game/primext` gitlink to the tag, CLAUDE.md and the three `.claude/agents` wiring blocks (D2.14), the data file `content/tactical-force/data/weather/maps.json`, the whole `plans/2026-12-21_2026-12-25/dynamic-sky-weather/` folder and the sprint-level goal.md / features.md additions.

## Changes (fork, `game/primext`)
- New `game_shared/tf_weather_rules.{h,cpp}` (enums, chance tables, PRNG, `Pick`, corrections, `Encode` / `Decode`, names), `tf_weather_choice.{h,cpp}` (HostKind / HostTime, words, labels, `OfferedInDark`, `Bans`, `ParseVote` / `FormatVote`; also compiled into the menu target), `tf_weather_maps.{h,cpp}` (maps.json parser and lookup, rapidjson).
- New `server/tf_weather_server.{h,cpp}` (`RegisterCvars`, `BeginMap`, `NoteMapFog`, plan and map sky / fog / bans accessors, `SendTo`, `Broadcast`, `NoteSkyWritten`), `server/tf_weather_test.cpp` (test build: `tf_test_weather`, `tf_dev_weather`, `tf_dev_weather_seed`, `tf_dev_weather_info`).
- Changed `server/gamerules/gamerules.cpp` (call in `InstallGameRules`), `server/world.cpp` (`NoteMapFog`), `server/player.cpp` (`SendTo` in `SendInitHUD`), `server/user_messages.{h,cpp}` (`gmsgTFWeather`, 10 bytes), `server/game.cpp` (cvars, dev commands), `server/CMakeLists.txt`, `client/CMakeLists.txt`, root `CMakeLists.txt` (menu target gets `tf_weather_choice.cpp`).
- New `client/tf_weather_client.{h,cpp}`, `client/tf_weather_selftest.cpp`; changed `client/hud_msg.cpp` (hook), `client/hud.cpp` (Reset at VidInit), `client/hud_spread_debug.cpp` (register the self-test).
- `game/primext/TACTICAL_FORCE.md`: new section "Dynamic sky and weather (P15ck.2)".
- Deviation from the design: the wire's reserved byte 9 carries the family (Off / Sp / Open / Dark) so a client can tell Open from Dark; `ParseVote` / `FormatVote` live in `tf_weather_choice` (pure, usable by the menu). Unknown ban words in maps.json are ignored.

## Content (hl)
- `content/tactical-force/data/weather/maps.json` (new): snow banned on `de_dust*`, `fy_dust*`, `de_torn*`; urban: `cs_assault*`, `cs_office*`, `cs_downed*`, `cs_backalley*`, `de_vertigo*`, `de_train*`, `de_stadium*`.

## Test cases
- `tf_test_weather` (server, test build): `TestChances` (table pinned; per family over seeds 1..10000 time, precipitation, fog and storm share within 2 points; after the fairness limits the shifted table), `TestDark` (never Original, Dawn or snow; forced snow / Original / Dawn refused and re-drawn; forced Night kept), `TestFairness` (Night + Dense, Snow + Original, storm needs rain; invariants over 2000 seeds x every choice x both families), `TestHostChoices` (every HostKind, Off, unknown words, words round-trip, Dark offers), `TestVoted` (vote text, why = Voted, fairness on a voted plan), `TestMapsFile` (parser good / broken / wrong version / missing parts, prefix and exact matches, letter case, united bans, rain bans storm, urban, no ban for a missing map, all precipitation banned still gives time and fog, forced banned kinds re-drawn), `TestSingleplayer`, `TestWire` (round trip over every enum value, bad length, version 0 / 2, out-of-range values), `TestShippedFile` (installed data file parses, bans snow on de_dust2 / de_dust2_cz, urban marks).
- `tf_weather_selftest` (client, test build): decode path, refused message keeps the previous plan, inactive plan, Reset on map change, the client's rules agree with the table.
- Existing tests touched: none.

## Evidence / verification
- Test build and real build (x64) both built; `tf_test_weather` and `tf_weather_selftest` pass; TFWEATHER lines over several map loads in Default, Ghost and Zombie, a forced plan, a refused value, banned snow on de_dust2, a late joiner (second instance, `TFWEATHERCL`), single-player `family=sp`; real-build smoke run (quiet engine.log, no Host_Error).

## Database / environment
- No database. No new environment variables (two new server cvars `tf_weather`, `tf_weather_time` and the internal `tf_weather_vote`).
