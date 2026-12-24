# P15ck.9: End-of-match vote: the weather stage: architecture design

- **Task:** P15ck.9 (`dynamic-sky-weather/p15ck9-vote-weather-stage/`), feature F15ck.9 (goal.md Q5, D2, D3, D4). Builds on P15ca.17 and P15cd.1.
- **Depends on:** P15ck.2 (rules, `tf_weather_choice`, the one-shot `tf_weather_vote` cvar, the maps file). Independent of P15ck.8.
- **Branches:** fork `tf/p15ck9-vote-weather-stage` from the latest `tf-base-N` that contains P15ck.2; hl `features/p15ck9-vote-weather-stage`.
- **Status: ready.** No existing self-test changes (D9.1 keeps the two-argument timeline and the wire values).
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

A third vote stage, "Weather", after the map stage: two rows of tiles (Time of day, Weather) with Random, filtered for the winning game play and map,
tallied per row, whose result is handed to the next map load (that map only); skipped when the host's weather is Off.

## Findings (code)

- `game_shared/tf_map_vote.{h,cpp}`: `Stage { None, Result, Play, Map, Show, Finished }` (wire values 0..5), `Timeline { begin, playEnd, mapEnd, showEnd }`,
  `MakeTimeline( now, holdUntil )`, `StageAt`, `CloseStage`, `EarlyClose`, `Tally( votes, voters, options, currentOption, roll )` (`TallyWhy` Votes,
  TieCurrent, TieRandom, NoneCurrent, NoneRandom), message `TFVote` Encode / Decode (byte stage, seconds x4, myVote, winner, N, N counts, strings;
  `Decode` refuses a stage above `Finished` and N above `kMaxOptions` 6), and the client cvar bridge `tf_vote_state` / `tf_vote_options`.
- `server/tf_map_vote_server.cpp`: `EnterPlay`, `EnterMap`, `EnterShow`, `Close`, `ClientCommand( "tf_vote <n>" )`, `SendState`, the TFVOTE log lines;
  `Outcome { map, setMode, tfMode }`; `CHalfLifeMultiplay::ChangeLevel( map, tfMode )` applies it (`multiplay_gamerules.cpp:1228`). Buffer 192 bytes.
- `menu/tf_vote_menu.cpp`: one row of tiles per stage, `tf_vote <n>`, Escape closes, `tf_vote_menu` reopens; stage lengths `kPlaySeconds` 10, `kMapSeconds` 12, `kShowSeconds` 3.
- Existing tests pin the two-argument timeline (`client/tf_map_vote_selftest.cpp:43-73`: 4 + 10 + 12 + 3 s) and reject stage byte 77.

## Decisions

| # | Decision |
|---|---|
| D9.1 | **Stage and timeline:** `Stage::Weather = 6` is appended (old wire values unchanged; the stage range check becomes "known value"). `Timeline` gains `weatherEnd` (= `mapEnd` when there is no weather stage). New overload `MakeTimeline( now, holdUntil, bool weatherStage )`; the existing two-argument call means no weather stage, so the pinned tests still hold. Order: Result 4 s, Play 10 s, Map 12 s, **Weather 10 s** (`kWeatherSeconds`), Show 3 s. `StageAt` returns Weather in `[mapEnd, weatherEnd)`. Because the value 6 is not chronological, no code may compare stages by `<` / `>`; the existing comparisons are checked and replaced by explicit tests (`tf_map_vote_server.cpp`, `tf_vote_menu.cpp`, `tf_map_vote_client.cpp`). `CloseStage` accepts Weather (Show moves up). `EarlyClose` as for the other stages (1 s after every human has picked **both** rows). |
| D9.2 | **Options:** pure `tf_map_vote::WeatherOptions( GamePlay g, const tf_weather_rules::Bans &bans )` -> `{ times, kinds }`: times = Random, Original, Dawn, Dusk, Night (Dark: Random, Dusk, Night); kinds = Random, Clear, Rain, Snow, Fog, Thunderstorm minus Snow in Dark, minus a banned kind (rain banned also hides Thunderstorm). Random is always first. The server gets the bans of the winning map from P15ck.2's maps file (`tf_weather_server::BansFor( map )`). |
| D9.3 | **Wire:** the Weather stage sends one option list = times then kinds (N = T + K <= 11; `kMaxOptions` becomes 11; the 192-byte buffer holds the short labels). The context string is `"<map>|<T>"` (the winning map and the number of time options), so the menu knows where the second row starts. `myVote` packs the two picks in one byte: low nibble = time pick (0 none, 1..T), high nibble = kind pick (0 none, 1..K). `winner` stays 0 until Show; in Show, the result context becomes `"<map>|<timeLabel>|<kindLabel>"`. Pure helpers `PackWeatherVote` / `UnpackWeatherVote`, `WeatherContext` / `ParseWeatherContext`. |
| D9.4 | **Voting:** `tf_vote <n>` keeps its meaning (1..N over the combined list): n <= T is the time row, else the kind row; a new pick in a row replaces the old one in that row. Bots never vote. A late joiner gets the full state (`SendState`). |
| D9.5 | **Tally per row** with the existing `Tally` (no current option): `NoneRandom` (no votes) or a winner that is the Random tile -> the row is "random"; a real winner -> that value (why votes, or tie-random when a tie was broken at random among the tied tiles). Pure `TallyWeather( ... )` -> `{ HostTime time; bool timeVoted; HostKind kind; bool kindVoted; TallyWhy whyTime, whyKind }`. Log: `TFVOTE weather time=<word> kind=<word> why=<votes|tie-random|none-random|random-tile>` per row (two lines, `row=time` / `row=kind`). |
| D9.6 | **Handoff:** `Outcome` gains `weatherVote` (`"<timeWord> <kindWord>"`, a word may be `random`). `ChangeLevel` sets the internal cvar `tf_weather_vote` to it before `CHANGE_LEVEL`. P15ck.2 reads and clears it at the next map load, applies fairness corrections (D3) and the map bans, and logs `why=voted` (or random for a random row) plus `fix=`. The map after it, reached without a vote, uses the host settings again. |
| D9.7 | **Skip:** when `tf_weather` is `off` at vote begin, `MakeTimeline( ..., false )`: no Weather stage; `TFVOTE stage=weather skipped why=off`. A bot-only server skips the whole vote as today (host settings apply). |
| D9.8 | **Menu** (`menu/tf_vote_menu.cpp`): in the Weather stage, two labelled rows of tiles ("Time of day", "Weather") with live counts, the player's picks highlighted, Random highlighted until he picks in that row; the Show screen shows the map and the weather ("de_dust2 - Night, Rain"). Escape and `tf_vote_menu` work as today. The stage length shown is `kWeatherSeconds`. |
| D9.9 | **Intermission:** the total grows by up to 10 s; the final kill cam order (P15ca.14) is unchanged (the vote still starts after it). |
| D9.10 | **Test build:** `tf_test_mapvote` gains `weather` checks (`check weather`, a staged run through all stages), and `tf_dev_mapvote_bots_vote` is unchanged (bots never vote in the real game). |
| D9.11 | CLAUDE.md bullet sentence: "the end-of-match vote has a Weather stage after the map (Time of day and Weather rows, each with Random; no votes or Random -> the P15ck.2 rules; skipped when the host's weather is Off; applies to the next map only)" (with the three wiring blocks). |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| User message | `TFVote` | changed (compatible) | stage 6 = Weather; up to 11 options; packed `myVote` and the context in the Weather stage (D9.3) |
| Client command | `tf_vote <n>` | unchanged syntax | n over the combined list in the Weather stage |
| Server cvar (internal) | `tf_weather_vote` | written here | P15ck.2 |
| Menu cvars | `tf_vote_state`, `tf_vote_options` | same format | carry the Weather stage |

## Environment variables

None.

## Tests to define

- `client/tf_map_vote_selftest.cpp` (**new cases only**, command as today): the three-argument timeline (4 + 10 + 12 + 10 + 3 s; `StageAt` returns Weather in its window; `weatherStage=false` equals the old timeline); `CloseStage( Weather )` moves Show up; `WeatherOptions` for Default, Ghost, Zombie and with bans (snow, rain -> no Thunderstorm, all precip banned -> Random, Clear, Fog); `PackWeatherVote` / `UnpackWeatherVote` round-trip; `WeatherContext` round-trip; Encode / Decode of a Weather stage with 11 options; Decode still refuses unknown stage bytes (77) and N = 12; `TallyWeather`: votes, ties (random among tied), no votes (none-random), Random tile winning (random-tile), one row voted and the other not.
- `server/tf_map_vote_server.cpp` test commands (`tf_test_mapvote`): a staged run through Play, Map, Weather, Show with two simulated voters (Night + Rain) ending with `tf_weather_vote = "night rain"`; a run with Off skipping the stage; a run with no weather votes ending with `"random random"`.
- `server/tf_weather_test.cpp` (P15ck.2 file, new case): `tf_weather_vote "night snow"` on a desert map -> snow banned and re-drawn, `fix=banned`; `"original snow"` -> Dawn (`fix=snow-original-to-dawn`).
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_map_vote.{h,cpp}` | Stage::Weather, timeline overload, options, packing, context, TallyWeather, kMaxOptions 11 |
| `server/tf_map_vote_server.{h,cpp}` | EnterWeather, the Weather close and tally, Outcome::weatherVote, skip on Off, logs, tests |
| `server/gamerules/multiplay_gamerules.cpp`, `gamerules.h` | `ChangeLevel` sets `tf_weather_vote` (new last parameter `const char *weatherVote = nullptr`; the other callers are unchanged) |
| `server/tf_weather_server.{h,cpp}` | `BansFor( const char *map )` (P15ck.2's maps file lookup for another map) |
| `client/tf_map_vote_client.cpp` | nothing beyond the shared code (the bridge format is unchanged); checked |
| `menu/tf_vote_menu.cpp` | two-row Weather stage, Show text |
| `client/tf_map_vote_selftest.cpp`, `server/tf_weather_test.cpp` | new cases |
| `TACTICAL_FORCE.md` | the Weather stage |
| hl `CLAUDE.md` + `.claude/agents/*.md` | D9.11 sentence |

## Contract

```cpp
namespace tf_map_vote {
enum class Stage : unsigned char { None = 0, Result, Play, Map, Show, Finished, Weather = 6 };
constexpr float kWeatherSeconds = 10.0f;
constexpr int kMaxOptions = 11;
struct Timeline { float begin, playEnd, mapEnd, weatherEnd, showEnd; };
Timeline MakeTimeline( float now, float holdUntil );                       // no weather stage (as today)
Timeline MakeTimeline( float now, float holdUntil, bool weatherStage );
struct WeatherChoices { std::vector<tf_weather_choice::HostTime> times; std::vector<tf_weather_choice::HostKind> kinds; };
WeatherChoices WeatherOptions( tf_create_server::GamePlay g, const tf_weather_choice::Bans &bans );
unsigned char PackWeatherVote( int timePick, int kindPick );                // 0 = none, 1..15
void UnpackWeatherVote( unsigned char v, int &timePick, int &kindPick );
std::string WeatherContext( const std::string &map, int timeCount );
bool ParseWeatherContext( const std::string &ctx, std::string &map, int &timeCount );
enum class WeatherWhy : unsigned char { Votes, TieRandom, NoneRandom, RandomTile };
struct WeatherTally { tf_weather_choice::HostTime time; tf_weather_choice::HostKind kind; bool timeVoted, kindVoted; WeatherWhy whyTime, whyKind; };
WeatherTally TallyWeather( const WeatherChoices &c, const int *timeVotes, const int *kindVotes, int voters, float rollTime, float rollKind );
}
namespace tf_map_vote_server { /* Outcome: + std::string weatherVote; */ }
```

## Evidence plan

Test build, 1600x900, `TF_LOADOUT_DIR` scratch, host + a second instance + bots: the Weather stage screen for Default and for Ghost (filtered tiles);
both humans vote Night + Rain, the next map plays it (screenshot and `TFWEATHER ... why=voted`); a vote with no weather votes (`none-random`, random
plan); `tf_weather off` skipping the stage; the TFVOTE lines. Real-build smoke run.

## Done when

The self-tests and the staged `tf_test_mapvote` run pass, the evidence matches, both builds succeed, the CLAUDE.md sentence and the wiring blocks are in sync.
