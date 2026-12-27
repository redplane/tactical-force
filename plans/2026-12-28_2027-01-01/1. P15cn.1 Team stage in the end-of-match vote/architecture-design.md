# P15cn.1: Team stage in the end-of-match vote: architecture design

- **Task:** `1. P15cn.1 Team stage in the end-of-match vote`, feature F1 (P15cn.1); goal Q1 to Q4, Q14.
- **Depends on:** none (builds on P15ca.17, P15cd.1, P15ck.9, all merged at `tf-base-392`).
- **Followed by:** P15cn.2 (fills the decision that the Show screen's "Your team" line displays), P15cn.3.
- **Branches:** fork `tf/p15cn1-team-vote-stage` from `tf-base-392` (or the latest `tf-base-N`); hl `features/p15cn1-team-vote-stage` (gitlink bump).
- **Status: BLOCKED - awaiting human confirmation** of the existing-test changes listed under "Existing tests that must change"
  (stage byte 7 becomes a known stage). Everything else is ready.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

A fourth vote stage, "Team", between Map and Weather (game play -> map -> team -> weather -> show), 10 s, three tiles (Rebel, Special Force,
Random; Ghost: "Ghosts (Rebel)", "Special Force", "Random") with live counts, only when the next map will be played with teams; each human's last
pick and the order of that pick are kept for P15cn.2; the Show screen can carry a per-player "Your team" line.

## Findings (code, `tf-base-392`)

- `game_shared/tf_map_vote.h`: `Stage { None=0, Result, Play, Map, Show, Finished, Weather=6 }`, `Order()` chronological, `KnownStage` 0..6,
  `Timeline { begin, playEnd, mapEnd, weatherEnd, showEnd }`, `MakeTimeline( now, hold )` / `( now, hold, weatherStage )`, `StageAt`,
  `CloseStage` (later stages move up), `EarlyClose`, `MaxOptionsFor`, wire `Encode` / `Decode` (192 bytes), `StateText` / `ParseStateText`,
  `WeatherShowContext` / `ParseWeatherShowContext` (exactly two `|`).
- `server/tf_map_vote_server.cpp`: `Frame()` computes `cur = StageAt()` once, then walks `NextStage()` (Map -> Weather -> Show) calling
  `EnterMap` / `EnterWeather` / `EnterShow`; `FinishMap()` runs inside `EnterWeather` or `EnterShow`; `early[3]`; `TryVote` (open stages listed by
  hand); `SendTo` is per player; `Counts`, `CountHumans` (bots and loading clients never count); dev `tf_test_mapvote` (`timeline` walks the
  stages and pins the two order strings), `tf_dev_mapvote_bots_vote`.
- `client/tf_map_vote_client.cpp` and `menu/tf_vote_menu.cpp` list the screen stages by hand (`Play || Map || Weather || Show`) in four places.
- The next map's mode is known only after the Map stage: `tf_game_mode::Resolve( setting, map, multiplayer, zombieAssets )` gives `mode` and
  `ghost`. A classic-mode match that votes Default keeps `tf_mode classic` (`setMode` is false because `CurrentPlay( "classic" )` is Default), so
  the decision must use the resolved mode, not only the winning game play.

## Decisions

| # | Decision |
|---|---|
| D1.1 | **Stage value:** `Stage::Team = 7` is appended (wire values 0..6 unchanged). `Order`: None 0, Result 1, Play 2, Map 3, **Team 4**, Weather 5, Show 6, Finished 7. `KnownStage` accepts 0..7. `MaxOptionsFor( Team )` = `kMaxOptions` (6; the stage sends 3). |
| D1.2 | **Timeline:** `Timeline` gains `teamEnd` between `mapEnd` and `weatherEnd` (= `mapEnd` when there is no Team window). New overload `MakeTimeline( now, hold, bool weatherStage, bool teamStage )`; the 2- and 3-argument overloads mean `teamStage = false`, so every pinned timeline stays. `kTeamSeconds = 10`. `StageAt` returns Team in `[mapEnd, teamEnd)`. `CloseStage` accepts Team. New `SkipStage( Timeline &, Stage s )` (Team or Weather): the window becomes empty at its start and every later end moves up by its length (no-op for other stages or an empty window). |
| D1.3 | **When the stage runs:** `Begin` always builds the timeline with `teamStage = true` (the winning play is unknown yet). When the walk leaves Map (`EnterTeam`), the server resolves the next map: `setting = winnerPlay != current ? ModeSetting( ModeFor( winnerPlay )) : tf_mode::Setting()`, `res = tf_game_mode::Resolve( setting, winnerMap, true, true )`, and calls the pure `tf_team_vote::StageApplies( res )`: true for BombDefuse, Elimination, VipAssassination and TeamDeathmatch (Ghost is the `ghost` overlay on the mission modes, so it is included); false for Classic, FreeForAll and Zombie. False -> `SkipStage( g.tl, Team )` and `TFVOTE stage=team skipped why=no-teams mode=<mode name>`; the vote goes on to Weather or Show at once, exactly as today. |
| D1.4 | **Frame walk:** `NextStage`: Map -> **Team** -> Weather -> Show. The walk recomputes `StageAt( g.tl, now )` on every step (an `Enter*` may change the timeline). Team is always walked through (entered or skipped), so `FinishMap()` moves to the start of `EnterTeam` and runs exactly once; `EnterWeather` and `EnterShow` no longer call it. `early[]` grows to 4 (play, map, team, weather) through one helper `EarlyIndex( Stage )`. The test-build freeze also holds the Team stage. |
| D1.5 | **Options and context:** options in this order: 1 `OptionLabel( Rebel, ghost )`, 2 `OptionLabel( SpecialForce, ghost )`, 3 `OptionLabel( Random, ghost )` = "Rebel" / "Ghosts (Rebel)", "Special Force", "Random". Context `TeamContext( winnerMap, winnerPlay )` = `"<map>|<game play name>"` (menu text "Your team on de_dust2 (Ghost)"). No Spectator. `winner` stays 0 (there is no team winner). |
| D1.6 | **Picks:** `tf_vote <n>` in the Team stage, n = 1..3 (`tf_team_vote::PickFromOption`). A new pick replaces the old one and takes a new **order number** (`g.voteSeq` counts up per accepted Team pick; `g.teamOrder[idx]`), so "voted last" is exact even inside one frame. Random is a pick (it counts for the early close, `CountHumans`) but P15cn.2 treats it as no vote. Bots: refused (`why=bot`) as today. A leaver's pick and order are dropped (`OnDisconnect`). A human whose HUD starts during the stage gets the full screen (`SendState`) and can vote. |
| D1.7 | **Close:** `FinishTeam()` at the start of `EnterWeather` or `EnterShow` when the Team stage ran: `TFVOTE close stage=team why=<time|all-voted>`, one `TFVOTE team player=<i> userid=<u> pick=<none|rebel|sf|random> order=<n>` per connected human, `TFVOTE result stage=team counts=<r>,<s>,<random>`. It stores `g.teamVoters` (`std::vector<tf_team_vote::Voter>`, connected humans only) and `g.nextRes` for P15cn.2. |
| D1.8 | **Show screen:** `EnterShow` always sets `options = { winnerMap }`, `winner = 0` and the context (`WeatherShowContext` after a Weather stage, else the game play name, as today). `SendTo` in the Show stage appends the player's team line with `tf_map_vote::WithYourTeam( ctx, label )` (suffix `"^<team label>"`) when `YourTeamLabel( idx )` is not empty. In this task `YourTeamLabel` returns "" (no decision exists yet); P15cn.2 makes it return the decided team. The menu splits the suffix with `SplitYourTeam` (it accepts only a known team label after the last `^`, so a map name with `^` still parses). Budget: map 23 + `"|Dusk|Thunderstorm"` + `"^Ghosts (Rebel)"` < 70 bytes of the 192. |
| D1.9 | **One list of screen stages:** pure `IsVoteStage( s )` (Play, Map, Team, Weather) and `IsScreenStage( s )` (+ Show) replace the hand-written lists in `tf_map_vote_server.cpp` (`VoteStage`, `TryVote`), `tf_map_vote_client.cpp` (`g_running`) and `tf_vote_menu.cpp` (`OnClick`, `Poll`). |
| D1.10 | **Menu** (`menu/tf_vote_menu.cpp`): the Team stage uses the big-tile geometry of the Play stage (3 tiles, no picture), title "Vote: your team", context "Your team on <map> (<game play>)", each tile its label and live count, the player's pick highlighted; tile sub-lines: Random "Placed on the smaller team"; Ghost: Rebel tile "Invisible, hunted", Special Force tile "Hunts the ghosts"; Default / TDM: none. The countdown uses `kTeamSeconds`. Show adds "Your team: <label>" (after the weather text when present). All strings are final only after the human approves the screenshots. |
| D1.11 | **SP and bots:** unchanged; the vote is multiplayer only, bots never vote and never count for the early close. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| User message | `TFVote` | changed (compatible) | stage byte 7 = Team; 3 options; context `"<map>|<game play>"`; Show context may end with `"^<team label>"` per player |
| Client command | `tf_vote <n>` | unchanged syntax | Team stage: 1 Rebel, 2 Special Force, 3 Random |
| Menu cvars | `tf_vote_state`, `tf_vote_options` | same format | carry stage 7 |
| Server log | `TFVOTE` | new lines | D1.3, D1.6 (`vote ... stage=team option=<n> order=<n>`), D1.7 |

An older client refuses stage byte 7 and shows no Team screen (its player is then a non-voter); `tf_version.h` is not changed.

## Environment variables

None.

## Tests to define

All in the test build (`TF_DEV_TESTS`).

- `client/tf_map_vote_selftest.cpp`, **new functions** `TestTeamTimeline()`, `TestTeamWire()`, `TestYourTeam()`, `TestScreenStages()`:
  - 4-argument timeline: team only 4 + 10 + 12 + 10 + 3 s (`teamEnd` 136, `showEnd` 139); team + weather (`teamEnd` 136, `weatherEnd` 146, `showEnd` 149); `StageAt` Team in `[126, 136)`, Weather in `[136, 146)`; the 3-argument overload has `teamEnd == mapEnd`.
  - `SkipStage( Team )`: `teamEnd == mapEnd`, weather and show 10 s earlier, `StageAt( mapEnd )` is Weather (or Show without weather); skipping an empty window is a no-op; `SkipStage( Map )` and `( Play )` are no-ops.
  - `CloseStage( Team, t )` moves Weather and Show up, never later; `CloseStage( Map )` keeps the Team length; `CloseStage( Play )` moves Team.
  - `Order` chain None < Result < Play < Map < Team < Weather < Show < Finished; `KnownStage( 7 )` true, `KnownStage( 8 )` false; `StageName( Team )` "team"; `(int)Stage::Team == 7`.
  - Wire: a Team stage with 3 labels and context round-trips; `Decode` refuses N = 7 in the Team stage; a Show context with the suffix round-trips; `ParseStateText` accepts stage 7 with 3 counts, refuses stage 8.
  - `WithYourTeam` / `SplitYourTeam`: empty label leaves the context unchanged; each known label round-trips; an unknown label after `^` is not split; a map name containing `^` with no team suffix is returned whole; `SplitYourTeam` on a weather Show context gives back a context that `ParseWeatherShowContext` accepts.
  - `IsVoteStage` / `IsScreenStage` for all 8 stages.
- `client/tf_team_vote_selftest.cpp` (**new**, command `tf_team_vote_selftest`, registered in `client/hud_spread_debug.cpp` beside `TF_MapVote_RegisterSelfTest`), this task's functions:
  - `TestStageApplies()`: Resolve results for `""` + de_ / cs_ / as_ / fy_ / aim_ (true), `tdm` (true), `ghost` + de_ (true, `ghost`), `ffa` (false), `classic` + de_ (false), `zombie` + zm_ / de_ (false), single-player resolutions (false).
  - `TestLabels()`: `OptionLabel` and `TeamLabel` for both ghost values, `IsTeamLabel` true for exactly the three team labels, `PickFromOption` 1..3 and out of range, `PickLogName`, `IsVote` (Rebel / SF true, None / Random false).
- `server/tf_map_vote_server.cpp`, `tf_test_mapvote` **new sub-commands**: `vote_as <slot> <n>` (any connected human slot; `TFMAPVOTETEST vote_as: ok|FAIL`), `check team <slot> <none|rebel|sf|random>` (the pick recorded at the Team close), `timeline` gains two **new** walks (team only, team + weather) with their order strings and `showEnd`; `status` prints the team picks. `tf_dev_mapvote_bots_vote` is reused in the Team stage (must report `accepted=0`).

### Existing tests that must change (BLOCKED - awaiting human confirmation)

1. `client/tf_map_vote_selftest.cpp`, `TestWeatherTimeline()`, case "weather stage: known stage bytes and option limits": `!KnownStage( 7 )` must become `KnownStage( 7 ) && !KnownStage( 8 )`, because 7 is now the Team stage.
2. `client/tf_map_vote_selftest.cpp`, `TestWeatherWire()`, case "Decode refuses unknown stage bytes (77, 7) and takes 6": the refused byte `s7` must become 8 (and the case name "(77, 8)").
3. `client/tf_map_vote_selftest.cpp`, `TestWeatherWire()`, case "... stage 7 refused": `!ParseStateText( "1 7 3 0 0", back )` must become `"1 8 3 0 0"` (and the case name "stage 8 refused").
4. `server/tf_map_vote_server.cpp`, `tf_test_mapvote timeline`: the walk must skip `Stage::Team` when the timeline has no Team window (as it already skips Weather), because `NextStage( Map )` is now Team. Its two expected order strings and `showEnd` values are **unchanged**.

Why: the stage enum grows by one value; these assertions pin "7 is unknown" and the old walk, not a behaviour the human decided.

## Files to create / change (fork `redplane/PrimeXT`)

| File | Change |
|---|---|
| `game_shared/tf_map_vote.{h,cpp}` | `Stage::Team`, `kTeamSeconds`, `Timeline::teamEnd`, 4-arg `MakeTimeline`, `StageAt`, `CloseStage`, `SkipStage`, `Order`, `KnownStage`, `StageName`, `IsVoteStage`, `IsScreenStage`, `TeamContext` / `ParseTeamContext`, `WithYourTeam` / `SplitYourTeam` |
| `game_shared/tf_team_vote.{h,cpp}` (new) | `Pick`, `Voter`, `StageApplies`, `OptionLabel`, `TeamLabel`, `IsTeamLabel`, `PickFromOption`, `PickLogName`, `IsVote` |
| `server/tf_map_vote_server.{h,cpp}` | `EnterTeam`, `FinishTeam`, walk changes (D1.4), picks with order, `EnterShow` (D1.8), `YourTeamLabel` hook, logs, dev sub-commands |
| `client/tf_map_vote_client.cpp` | `IsScreenStage` |
| `menu/tf_vote_menu.cpp` | Team stage layout and text, Show team line, `IsVoteStage` / `IsScreenStage` |
| `client/tf_map_vote_selftest.cpp` | new functions; the 3 assertion changes above |
| `client/tf_team_vote_selftest.cpp` (new), `client/hud_spread_debug.cpp` | the new self-test command |
| `server/CMakeLists.txt`, `client/CMakeLists.txt`, root `CMakeLists.txt` (menu sources) | add `game_shared/tf_team_vote.cpp`; client adds `tf_team_vote_selftest.cpp` |
| `TACTICAL_FORCE.md` | "End-of-match vote": the Team stage (order, applicability, tiles, picks, logs) |

## Contract

```cpp
namespace tf_map_vote {
enum class Stage : unsigned char { None = 0, Result, Play, Map, Show, Finished, Weather = 6, Team = 7 };
constexpr float kTeamSeconds = 10.0f;
struct Timeline { float begin, playEnd, mapEnd, teamEnd, weatherEnd, showEnd; };
Timeline MakeTimeline( float now, float holdUntil, bool weatherStage, bool teamStage );   // the 2- and 3-arg overloads: teamStage false
void SkipStage( Timeline &t, Stage s );            // Team or Weather only
bool IsVoteStage( Stage s );                        // Play, Map, Team, Weather
bool IsScreenStage( Stage s );                      // IsVoteStage or Show
std::string TeamContext( const std::string &map, tf_create_server::GamePlay play );        // "<map>|<game play name>"
bool ParseTeamContext( const std::string &ctx, std::string &map, std::string &playName ); // false without exactly one '|'
std::string WithYourTeam( const std::string &ctx, const char *teamLabel );                 // ctx + "^" + label; "" / null label: ctx
std::string SplitYourTeam( const std::string &ctx, std::string &teamLabel );               // base ctx; label "" when no known-label suffix
}
namespace tf_team_vote {
enum class Pick : unsigned char { None = 0, Rebel = 1, SpecialForce = 2, Random = 3 };
constexpr int kOptions = 3;
struct Voter { int slot; int userId; Pick pick; unsigned order; };   // order: larger = picked later; 0 = never picked
bool StageApplies( const tf_game_mode::Resolution &next );
const char *OptionLabel( Pick p, bool ghost );          // "Rebel" | "Ghosts (Rebel)", "Special Force", "Random"; "" for None
const char *TeamLabel( tf_teams::Team t, bool ghost );  // "Rebel" | "Ghosts (Rebel)", "Special Force"; "" for Unassigned
bool IsTeamLabel( const std::string &s );
Pick PickFromOption( int option );                      // 1..3; anything else None
const char *PickLogName( Pick p );                      // "none", "rebel", "sf", "random"
bool IsVote( Pick p );                                  // Rebel or SpecialForce
}
```

## Evidence plan

Test build (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), `run.bat` 1600x900, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, the
agent's own dist / worktree, no mouse capture. A listen host plus a second client instance, `tf_bot_quota 2`. End each match with
`tf_test_mapvote start`; drive the picks with `tf_dev_mapvote_script` on each client (or `tf_test_mapvote vote_as`).

1. Default (de_ map) -> vote Default: the Team screen after the map stage (screenshot), counts update live on both clients, the host changes
   his pick (only the last counts, `order` grows in the log), both picked -> closes 1 s later; then Weather; `TFVOTE` lines as D1.3 / D1.6 / D1.7.
2. Ghost win: tiles "Ghosts (Rebel)", "Special Force", "Random" (screenshot).
3. Team Deathmatch win with `tf_weather off`: Team then Show directly (log `stage=weather skipped why=off`).
4. Free For All win and Zombie win: `TFVOTE stage=team skipped why=no-teams mode=...`, Map -> Weather as today, no Team screen.
5. `tf_dev_mapvote_bots_vote 1` during the Team stage: `accepted=0`.
6. A human disconnecting during the Team stage (his pick is dropped, the early close counts only the one left) and a late joiner during the stage
   (`tf_test_mapvote freeze` / `on_connect`) who then votes.
7. `tf_map_vote_selftest` and `tf_team_vote_selftest`: 0 failed. Single-player `map` run: no `TFVOTE` line, nothing changed.
8. Real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log` clean).

The "Your team" line on the Show screen is evidenced in P15cn.2 (it needs the decision).

## Done when

The blocked test changes are confirmed by the human; the self-tests and the `tf_test_mapvote` stages pass; the evidence above matches; both
builds succeed; `TACTICAL_FORCE.md` describes the Team stage; fork PR merged and tagged, hl gitlink PR merged.
