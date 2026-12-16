# P15bs.1: Create server: game play first, maps of that game play, its settings and bots: architecture design

- **Task:** P15bs.1 (`plans/2026-12-14_2026-12-18/p15bs1-create-server-game-play/`). Feature: F15bs.1 (not yet in `features.md`; the product-owner adds it).
- **Depends on:** none open. Builds on done work: P15ax.4 / P15ax.7 (the form, `menu/tf_create_server_menu.cpp`, `game_shared/tf_create_server.{h,cpp}`, `tf_create_server_selftest`, `tf_dev_createserver`), P15ax.3 (locked rules, best of N, map change keeps the mode), P15az.7, P15ba.1 (game plays by prefix), P15s / P15y (TDM / FFA limits), P15f (round time), P15o (bot quota), P15ba.4 (`BanContextForCreate`).
- **Branches:** fork `tf/p15bs1-create-server-game-play` from `tf-base-252` (or the latest `tf-base-N`), PR into `master`, tag `tf-base-N+1`; hl `features/p15bs1-create-server-game-play` (gitlink, plan, evidence, README). **No mainui fork change** (a TF screen in PrimeXT `menu/`; the widgets used exist: `CMenuField`, `CMenuDropDownStr`, `CMenuCheckBox`, `CMenuSwitch`, `Show` / `Hide`). No engine change. **No new server cvar.**
- **Status: READY for the developer once the human confirms Q1-Q5** (section 10; defaults are written into the design, so a "yes to all" needs no redesign). No existing test must change (the rules module is extended additively; section 7.2).
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

The Create server form asks for the game play first, lists only that game play's maps by name, shows the game play's own settings (round time, or kill and time limits), offers bots, and starts the server by setting the existing server cvars.

## 2. Today (read at `tf-base-252`)

- Form rows: Room name, Mode (Default / Team Deathmatch / Free for all), Map (`"<map>: <what Default plays>"`, `cs::MapEntry`), Type (a "Rounds" checkbox, always checked), Target (5..13), Players, Password. OK sets `hostname`, `sv_password`, `tf_mode` ("" / tdm / ffa), `tf_rounds_target` (round maps only), `public 1`, `sv_nat 0`, `maxplayers`, then `map`. Remembered in archived menu cvars `ui_tf_cs_room`, `_mode`, `_map`, `_target`, `_players`.
- Server cvars that already carry every new value (no new cvar needed):

| Value | Cvar (file) | Server range / default |
|---|---|---|
| Round time | `mp_roundtime` minutes, float (`server/gamerules/tf_mode.cpp:66`; read by `CTeamRoundModeBase`, shared by bomb defuse, elimination, VIP) | `tf_round_rules::ClampRoundTime` 1..9, default 2.5 |
| Rounds best of N | `tf_rounds_target` | 5/7/9/11/13, default 9 |
| TDM kill / time limit | `mp_tdm_killlimit`, `mp_tdm_timelimit` (`tf_tdm_mode.cpp:28-29`, latched at match start) | 50..150 (100), 10..30 min (10) |
| FFA frag / time limit | `mp_ffa_fraglimit`, `mp_ffa_timelimit` (`tf_ffa_mode.cpp:33-34`) | 10..100 (30), 10..30 min (10) |
| Bots | `tf_bot_quota`, `tf_bot_quota_mode` ("normal" / "fill"), `tf_bot_difficulty` 0..3, `tf_bot_keep_slot` 1 (`server/bot/tf_bot_manager.cpp:51-54`) | fill: humans + bots = quota, clamped to `maxplayers - keep_slot` |
| Game play | `tf_mode` ("" = by map prefix; `tdm`, `ffa`) | `tf_game_mode::Resolve` |

  All requested choices fall inside the server ranges (TDM 50/100/150 in 50..150; FFA 15/30/60 in 10..100; time 10/15/30 in 10..30; round time 1:00-9:00 = 1..9 min).

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Game plays | New `tf_create_server::GamePlay { BombDefuse, TeamRounds, VipAssassination, TeamDeathmatch, FreeForAll }` with labels "Bomb Defuse", "Team Rounds", "VIP Assassination", "Team Deathmatch", "Free For All" (Q1: no classic "Deathmatch" entry by default). Default for a fresh install: Bomb Defuse. |
| D2 | Maps of a game play | `MapFits( GamePlay, map )` from the existing `DefaultPlayFor` (one prefix rule, letter case ignored): Bomb Defuse = `BombDefuse` (de_); Team Rounds = `TeamRounds` or `MeleeTeamRounds` (cs_, fy_, aim_); VIP = `VipRounds` (as_); TDM and FFA = every non-empty map (as P15ax.4 allowed). The list shows **the map name only** (`AddItem( name, name )`); `MapEntry` stays for the `TFCREATESTATE` log line only. |
| D3 | `tf_mode` per game play | Round game plays write **`""`** (the map prefix decides; the list guarantees the prefix matches the game play, so the result equals the choice, and the P15ax.3 map change at match end picks a map of the same prefix, so the game play carries on); TDM `tdm`, FFA `ffa` (as today). `ModeFor( GamePlay )` maps to the existing `Mode` (Default / TeamDeathmatch / FreeForAll), so `Plan`, `RoundsActive` and `BanContextForCreate` are reused unchanged. |
| D4 | Round time input | A `CMenuField` (max 5 chars), prefilled from the saved text (default `2:30`). `ParseRoundTime`: trim spaces; `m` (1-9, one or two digits with a leading 0) or `m:ss` (ss exactly two digits 00-59); total 60..540 s; empty -> 150 s. Result `Ok / BadFormat / OutOfRange`. Written as `mp_roundtime` = seconds / 60 as text (`RoundTimeSetting`: "2.5" for 150 s, up to 6 decimals, trailing zeros cut). Refusal message: "Round time: type minutes:seconds from 1:00 to 9:00, for example 2:30." The field is a typed text (Q3: rather than a list) because the human asked for an input. |
| D5 | Kill and time limits | `CMenuSwitch` rows like Target: `kTdmKills { 50, 100, 150 }` default 100, `kFfaKills { 15, 30, 60 }` default 30 (two widgets, only the game play's one shown), `kMatchMinutes { 10, 15, 30 }` default 10 (one widget, one saved value for both modes, as the request says "time for both"). OK writes `mp_tdm_killlimit` + `mp_tdm_timelimit` for TDM, `mp_ffa_fraglimit` + `mp_ffa_timelimit` for FFA. |
| D6 | Rounds (best of N) | The Target row stays for the three round game plays, labelled **"Rounds"** (best of 5..13, default 9); the old Type "Rounds" checkbox (always checked, no effect) is **removed** (Q2). |
| D7 | Bots | `CMenuCheckBox` "Fill with bots" (default off) and a `CMenuDropDownStr` Bot difficulty Easy / Normal / Hard / Expert (default Normal, greyed when unchecked). OK writes: checked -> `tf_bot_quota_mode fill`, `tf_bot_quota <Players>`, `tf_bot_difficulty <0..3>`; unchecked -> `tf_bot_quota 0`, `tf_bot_quota_mode normal` (so bots of a previous game are not kept), `tf_bot_difficulty` still written. The server's quota rule keeps `tf_bot_keep_slot` (1) slot free: Players 8 gives host + 6 bots. The menu's names and values agree with `tf_bot::ParseDifficulty` / `tf_bot::Name` (pinned by the client self-test, which links both). Bots are multiplayer only; the form only starts multiplayer servers. |
| D8 | Show / hide | Rows 3 and 4 are shared slots: round plays show Round time + Rounds, TDM shows TDM kill limit + Time limit, FFA shows FFA kill limit + Time limit (label texts swap with the widgets; hidden widgets with `Hide()`). `OnGamePlay()` rebuilds the map list, swaps the rows and greys Bot difficulty. Layout (rows of 52 from y 210): 0 Room name, 1 Game play, 2 Map, 3 Round time / Kill limit, 4 Rounds / Time limit, 5 Bots (checkbox), 6 Bot difficulty, 7 Players, 8 Password (last row ends at y 662). **Draw order** (P15ax.7: a drop-down's open list covers only items added before it): plain controls first, then Bot difficulty, then Map, then Game play last. |
| D9 | "Game play first" | The Game play drop-down always holds a value (the remembered one, else Bomb Defuse), so the Map list always belongs to a game play; there is no empty "choose a game play" state (Q4). |
| D10 | Saved values | New archived menu cvars (registered with `FCVAR_ARCHIVE` in `_Init`, as today): `ui_tf_cs_play` (a GamePlay label), `ui_tf_cs_roundtime` (the typed text, default "2:30"), `ui_tf_cs_tdm_kills` ("100"), `ui_tf_cs_ffa_kills` ("30"), `ui_tf_cs_time` ("10"), `ui_tf_cs_bots` ("0"), `ui_tf_cs_botdiff` ("1"). Kept: `ui_tf_cs_room`, `_map`, `_target`, `_players`. **Migration:** `ui_tf_cs_play` empty or unknown -> `GamePlayFromOld( ui_tf_cs_mode, ui_tf_cs_map )`: "Team Deathmatch" -> TDM, "Free for all" -> FFA, "Default" -> by the saved map's `DefaultPlayFor` (de_ Bomb Defuse, cs_/fy_/aim_ Team Rounds, as_ VIP, anything else Bomb Defuse). `ui_tf_cs_mode` is no longer written. A saved value outside its list falls back to its default (`*FromSaved`, like `TargetFromSaved`). |
| D11 | Start | `PlanGame( GameForm, mapInstalled, GamePlan & )` checks in this order: `NoMap` (empty or not installed), `MapNotForPlay` (`!MapFits`), `BadPassword`, `BadRoundTime` (round plays only; TDM / FFA ignore the field). Ok fills the existing `StartPlan` part (via `Plan`) plus an ordered list of server settings `settings` (name, value) the menu applies **after** `exec lservercfgfile` (the form wins over a config file, as today): `tf_mode`; round plays `tf_rounds_target`, `mp_roundtime`; TDM `mp_tdm_killlimit`, `mp_tdm_timelimit`; FFA `mp_ffa_fraglimit`, `mp_ffa_timelimit`; then `tf_bot_quota_mode`, `tf_bot_quota`, `tf_bot_difficulty`. Kept from today: `hostname`, `sv_password`, `public 1`, `sv_nat 0`, `maxplayers`, `deathmatch 1`, the confirm-leave box, the 3-wait map start. The menu code only loops over `settings` (`CvarSetString`), so the rule of what is set lives in the pure, tested module. |
| D12 | Logs | Real and test build: `TFCREATE start map=<m> play=<label> mode=<setting|default> target=<n|-> roundtime=<m:ss|-> kills=<n|-> time=<n|-> bots=<fill|off> botdiff=<easy..expert> players=<n> room="<r>" password=<set|empty>`; refusals `TFCREATE start refused <no-map|map-not-for-play|bad-password|bad-round-time>`. |
| D13 | SP / MP | The form starts multiplayer only (as P15ax.4; there is no single-player start in the menu). The values it sets are existing shared server rules, unchanged and already SP/MP-consistent (round modes, TDM and FFA run only under the multiplayer rules; `Resolve` downgrades them in SP). Bots are multiplayer only (human 2026-12-03, the documented exception). So the parity check of this task is: the same form in test and real builds, and a server started from it behaves exactly as one started with the same cvars from the console. |

## 4. Contract

### 4.1 `game_shared/tf_create_server.h` (extended; everything existing stays with the same signature)

```
enum class GamePlay : unsigned char { BombDefuse = 0, TeamRounds, VipAssassination, TeamDeathmatch, FreeForAll, Count };
const char *GamePlayName( GamePlay g );	// "Bomb Defuse", "Team Rounds", "VIP Assassination", "Team Deathmatch", "Free For All"; "" out of range
bool GamePlayFromSaved( const char *saved, GamePlay &out );	// a GamePlayName (case-insensitive); false and BombDefuse otherwise
GamePlay GamePlayFromOld( const char *savedMode, const char *savedMap );	// D10 migration
constexpr GamePlay kDefaultGamePlay = GamePlay::BombDefuse;
bool IsRoundBased( GamePlay g );	// BombDefuse, TeamRounds, VipAssassination
Mode ModeFor( GamePlay g );		// round plays -> Mode::Default, TDM -> TeamDeathmatch, FFA -> FreeForAll
bool MapFits( GamePlay g, const char *map );	// D2; nullptr / "" -> false

constexpr int kKillChoiceCount = 3, kTimeChoiceCount = 3;
constexpr int kTdmKills[kKillChoiceCount] = { 50, 100, 150 };	constexpr int kDefaultTdmKills = 100;
constexpr int kFfaKills[kKillChoiceCount] = { 15, 30, 60 };	constexpr int kDefaultFfaKills = 30;
constexpr int kMatchMinutes[kTimeChoiceCount] = { 10, 15, 30 };	constexpr int kDefaultMatchMinutes = 10;
int TdmKillsFromSaved( const char *saved ); int FfaKillsFromSaved( const char *saved ); int MatchMinutesFromSaved( const char *saved );	// one of the list, else its default

constexpr int kDefaultRoundSeconds = 150, kMinRoundSeconds = 60, kMaxRoundSeconds = 540;
enum class RoundTimeCheck : unsigned char { Ok = 0, BadFormat, OutOfRange };
RoundTimeCheck ParseRoundTime( const char *typed, int &seconds );	// D4; seconds set only on Ok (empty / nullptr -> Ok, 150)
std::string FormatRoundTime( int seconds );	// "2:30"
std::string RoundTimeSetting( int seconds );	// mp_roundtime text: "2.5", "2.333333"

constexpr int kBotDifficultyCount = 4;	constexpr int kDefaultBotDifficulty = 1;
const char *BotDifficultyName( int d );	// "Easy", "Normal", "Hard", "Expert"; "" out of range
int BotDifficultyFromSaved( const char *saved );	// "0".."3", else 1

struct GameForm { std::string room; GamePlay play; std::string map; int target; int players; std::string password;
                  std::string roundTime; int kills; int matchMinutes; bool fillBots; int botDifficulty; };
struct Setting { std::string name, value; };
struct GamePlan { StartPlan base; GamePlay play; int roundSeconds; int kills; int matchMinutes; bool fillBots; int botDifficulty; std::vector<Setting> settings; };
// StartCheck gains (appended): MapNotForPlay, BadRoundTime
StartCheck PlanGame( const GameForm &f, bool mapInstalled, GamePlan &out );	// D11 order; kills / minutes / difficulty outside their lists fall back to the defaults
```

### 4.2 `menu/tf_create_server_menu.cpp` (the screen)

Widgets: `room`, `password` (as today); `play`, `map`, `botDiff` (`CMenuDropDownStr`); `roundTime` (`CMenuField`); `target` (label "Rounds"), `tdmKills`, `ffaKills`, `matchTime`, `players` (`CMenuSwitch`); `bots` (`CMenuCheckBox` "Fill with bots"); `type` removed. Handlers (the widgets and `tf_dev_createserver` call exactly these): `OnGamePlay()`, `OnBots()`, `SetGamePlay( const char * )`, `SetMap`, `SetTarget`, `SetPlayers`, `SetRoundTime( const char * )`, `SetKills( int )` (the shown game play's list), `SetMatchMinutes( int )`, `SetBots( bool )`, `SetBotDifficulty( const char * )` (name or 0..3), `Start( bool confirmed )`, `State()`. `RefreshMaps( GamePlay, selectMap )` keeps the installed list from `maps.lst` and adds only `MapFits` maps, name only; none -> one item "No map for this game play" (value ""). `OpenLoadouts` keeps `BanContextForCreate( ModeFor( play ) == Mode::Default, map )`. `Start` builds a `GameForm`, calls `PlanGame`, shows the refusal messages (D4, "No map for this game play: choose another game play or install a map.", the existing ones), then applies `base` as today and every `settings` entry, and logs D12. `State()` (`TFCREATESTATE`) gains `play=`, `roundtime=`, `kills=`, `time=`, `bots=`, `botdiff=`, the shown rows (`rows=round|tdm|ffa`) and loses `type=`.

`menu/tf_menu_entry.cpp`: the `tf_dev_createserver` help comment lists the new actions: `play <label>`, `roundtime <text>`, `kills <n>`, `time <n>`, `bots 0|1`, `botdiff <name|0..3>`, `opendrop play|map|botdiff` (`mode` stays as an alias of `play` for old scripts: `Default` -> Bomb Defuse).

### 4.3 Docs

`game/primext/TACTICAL_FORCE.md` "Create server (P15ax.4)" section: the new rows, the game play -> map rule, the cvars written (D11), the saved cvars and migration (D10), the logs (D12). `README.md`: the Create server paragraph.

## 5. Database / API

None.

## 6. Environment variables

None (menu cvars are archived engine settings, not environment variables).

## 7. Tests

### 7.1 New (test build), in `client/tf_create_server_selftest.cpp` (new test functions; the existing ones untouched)

| Function | Covers |
|---|---|
| `TestGamePlays` | each `GamePlayName`, out of range ""; `GamePlayFromSaved` each label, upper case, "", nullptr, "junk", "Default" (false, BombDefuse); `IsRoundBased` and `ModeFor` for each; `kDefaultGamePlay` |
| `TestGamePlayFromOld` | "Team Deathmatch" + any map -> TDM; "Free for all" -> FFA; "Default" + de_dust2 / cs_office / fy_x / AIM_x / as_oilrig / crossfire / "" -> BombDefuse / TeamRounds / TeamRounds / TeamRounds / VIP / BombDefuse / BombDefuse; nullptr mode -> BombDefuse |
| `TestMapFits` | de_dust2_cz, DE_Nuke only Bomb Defuse (+ TDM / FFA); cs_office, fy_dust_c11, AIM_map only Team Rounds (+ TDM / FFA); as_oilrig only VIP (+ TDM / FFA); crossfire, es_x only TDM / FFA; "" and nullptr none |
| `TestRoundTime` | Ok: "2:30" 150, " 3:00 " 180, "02:30" 150, "1:00" 60, "9:00" 540, "3" 180, "" 150, nullptr 150; BadFormat: "2:5", "2:60", "2:3a", "abc", ":30", "2:", "1:00:00", "-2:30", "2.5"; OutOfRange: "0:59", "9:01", "10", "0"; `FormatRoundTime` 150 "2:30", 60 "1:00", 545 "9:05"; `RoundTimeSetting` 150 "2.5", 180 "3", 140: `atof( s ) * 60` within 0.01 of 140; seconds untouched on a refusal |
| `TestLimitsAndBots` | the three lists and defaults; each `*FromSaved` with a listed value, an unlisted one, "", nullptr, "100x"; `BotDifficultyName` 0..3 and 4 / -1 ""; `BotDifficultyFromSaved`; **agreement with the server:** for d 0..3 `tf_bot::ParseDifficulty( std::to_string( d ).c_str(), x )` gives `(int)x == d` and `tf_bot::Name( x )` equals `BotDifficultyName( d )` ignoring case |
| `TestPlanGame` | Bomb Defuse on de_dust2_cz, "2:20", target 7, bots on Hard, players 8 -> Ok, settings exactly `tf_mode ""`, `tf_rounds_target 7`, `mp_roundtime` (140 s), `tf_bot_quota_mode fill`, `tf_bot_quota 8`, `tf_bot_difficulty 2` in that order, no `mp_tdm_*` / `mp_ffa_*`; TDM on fy_x, kills 150, 15 min, bots off -> `tf_mode tdm`, `mp_tdm_killlimit 150`, `mp_tdm_timelimit 15`, `tf_bot_quota 0`, `tf_bot_quota_mode normal`, no `mp_roundtime` and a bad round-time text ignored; FFA kills 60, 30 min -> `ffa`, `mp_ffa_fraglimit 60`, `mp_ffa_timelimit 30`; FFA kills 100 (not in its list) -> 30; refusal order: not installed -> NoMap before MapNotForPlay; Bomb Defuse on cs_office -> MapNotForPlay; bad password + bad round time -> BadPassword first; VIP with "9:01" -> BadRoundTime; `base` equals what `Plan` gives for `ModeFor( play )` |

### 7.2 Existing tests that must change

None. `TestModes`, `TestDefaultPlay` (incl. `MapEntry`, `RoundsActive`), `TestSaved`, `TestRoomName`, `TestPassword`, `TestPlan` keep their functions and results (the module is only extended; `StartCheck` values are appended). Checked: no other self-test uses the module or `tf_dev_createserver`; old evidence configs (`p15ba4_menu.cfg`) use `mode Default`, which stays an accepted alias. If the developer finds a test that must change, stop and report.

### 7.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`; menu driven by `tf_dev_createserver` from a cfg, as P15ax.4)

1. `tf_create_server_selftest`: 0 failures (old and new).
2. Screenshots of the form for each game play (Bomb Defuse, Team Rounds, VIP, TDM, FFA): only that game play's maps, names only; round plays show Round time 2:30 and Rounds; TDM shows 50 / 100 / 150 and 10 / 15 / 30; FFA 15 / 30 / 60; bots unchecked with difficulty greyed, then checked; each drop-down open (Game play, Map, Bot difficulty) drawn over the rows below it.
3. Refusals: round time "9:01" and "abc" (message, `TFCREATE start refused bad-round-time`, no server), a game play with no installed map.
4. Starts (each from the form, log checked): Bomb Defuse `de_dust2_cz`, "2:20", Rounds 7, bots on, Hard, Players 6 -> `TFCREATE start ...`, `TFROUND live ... clock=140`, round clock screenshot at round start, `TFBOT` adds 4 bots at difficulty hard; TDM 150 / 15 min with bots Easy -> `TFTDM start ... timelimit=15 killlimit=150`; FFA 15 / 10 min, bots off -> `TFFFA start ... timelimit=10 fraglimit=15` and no bot; Team Rounds on `fy_dust_c11` (melee-only spawn kept).
5. Remembered values: close and reopen the form (and restart the game): every value except the password is back; a `config.cfg` with only the old `ui_tf_cs_mode "Default"` / `ui_tf_cs_map "as_oilrig"` opens on VIP Assassination.
6. Real-build smoke: the form opens, starts a TDM with bots, no `Host_Error`, `tf_dev_*` absent.

## 8. Files to create / change

Fork: `game_shared/tf_create_server.h`, `game_shared/tf_create_server.cpp`, `menu/tf_create_server_menu.cpp`, `menu/tf_menu_entry.cpp` (help text, `mode` alias), `client/tf_create_server_selftest.cpp` (new functions only), `TACTICAL_FORCE.md`. hl: gitlink, `README.md`, this plan, `implementation-plan.md`, `evidence/`. No mainui, engine, content or server code change.

## 9. Done when

The form works as the description says in the test and real builds; every start sets exactly the planned cvars and the server plays them (logs); `tf_create_server_selftest` passes; x64 test and real builds succeed; evidence in `evidence/`.

## 10. Open questions for the human (defaults applied in this design)

| # | Question | Default |
|---|---|---|
| Q1 | Game play list: Bomb Defuse (de_), Team Rounds (fy_ / aim_ / cs_), VIP Assassination (as_), Team Deathmatch, Free For All (every map). Also offer the classic **Deathmatch** (no limits, no rounds; today Default on a map with no prefix, e.g. `crossfire`, `es_`)? Without it, such maps are playable only as TDM or FFA. | **Not offered** |
| Q2 | Keep the **Rounds** (best of 5 / 7 / 9 / 11 / 13) row for round game plays, and remove the old always-checked "Type: Rounds" checkbox? | **Keep Rounds, remove Type** |
| Q3 | Round time as a typed `m:ss` text (accepted 1:00 to 9:00, the server's range; whole minutes like "3" accepted too)? | **Yes** |
| Q4 | "Game play first": the Game play row always holds a value (the last one, else Bomb Defuse) and the map list follows it; or should the Map row stay empty and greyed until the host picks a game play each time? | **Always holds a value** |
| Q5 | Bots: "Fill with bots" off by default; when on, bots fill up to the Players count leaving one slot free for a joining player (today's quota rule); difficulty default Normal. | **As stated** |

## 11. Risks, noted

- **R1 round-time rounding:** 2:20 is written as `2.333333` minutes; the server's clock is `minutes x 60` = 139.99998 s. The `TFROUND live clock=` line prints 140; evidence 7.3.4 checks the HUD clock at the round start reads 2:20. If it reads 2:19 the developer reports it (a server-side rounding fix would be a separate, human-approved change of the server rule).
- **R2 config overrides:** a host's `listenserver.cfg` that sets `tf_bot_quota` or the limits is overridden by the form (the P15ax.4 rule "the form wins"); a console change after the start still works as today.
