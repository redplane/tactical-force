# P15ca.17: End-of-match vote (game play, then map) on a graphical menu screen: architecture design

- **Task:** P15ca.17 (`plans/2026-12-14_2026-12-18/p15ca17-map-vote/`). Feature F15ca.17 (not in `features.md`; `description.txt` by the architect from the human's request of 2026-12-19).
- **Depends on:** none. Merges last (any position is allowed). Builds on P15ax.3 (`GoToIntermission`, `Think` while `g_fGameOver`, `ChangeLevel` with `tf_next_map::Choose`), P15be.1 / P15bi.2 (intermission, held late joiners), P15bs.2 (`tf_create_server::GamePlay`, `MapFits`, `ModeFor`, `ModeSetting`), P15aq.3 (the in-game menu screen `menu_tfloadout_ingame` and the client-cvar bridge `tf_loadout_state`).
- **Branches / worktree:** `D:\big-projects\hl-p15ca17`; fork `tf/p15ca17-map-vote` from **`tf-base-284`**; hl `features/p15ca17-map-vote` from `main`. Expected tag: `tf-base-288`.
- **Status: READY.** No existing test changes (8.2). V1 to V10 of `description.txt` are architect defaults.
- **Author:** architect agent, 2026-12-19. No production code.

## Goal

During the intermission the server runs a two-stage vote (game play, then a map of it) among the humans, shown on a mouse-driven menu screen; the result sets `tf_mode` and the next map.

## 1. Design

```
match end -> GoToIntermission -> tf_map_vote_server::Begin (or skip: tf_map_vote 0 / no human)
  Result 4 s -> Play stage 10 s (early close) -> Map stage 12 s (early close) -> Show 3 s -> ChangeLevel( voted map ), tf_mode set
server --TFVote (stage, options, counts, seconds left)--> client --sets cvars tf_vote_state / tf_vote_options, opens menu_tfvote_ingame--> menu screen
menu click --tf_vote <n> (client command, forwarded with ServerCmd)--> server ClientCommand --> tally --> TFVote counts to all humans
```

The engine and the menu library are not changed. The menu screen cannot read user messages, so the client DLL bridges them through two client cvars, exactly as the loadout screen does (`tf_loadout_state`).

## 2. Behaviour

### 2.1 Server (`server/tf_map_vote_server.cpp`)

- `CHalfLifeMultiplay::GoToIntermission` calls `tf_map_vote_server::Begin( now, holdUntil )` after setting `g_fGameOver`. `holdUntil` is the end of P15ca.14's final killcam (the match-winning kill replayed to everyone, the human's addition of 2026-12-19): the timeline's `begin` (the 4 s result stage) is `max( now, holdUntil )`; it is 0 until P15ca.14 is merged, and this task's rebase on P15ca.14 passes `tf_killcam_server::FinalHoldUntil()` (and removes P15ca.14's interim intermission hold in `Think`). It skips (log `TFVOTE skip why=<off|no-human|no-option>`) when `tf_map_vote` is 0, no human is connected, or no game play has an installed map; otherwise `m_flIntermissionEndTime` is no longer used while the vote runs.
- `CHalfLifeMultiplay::Think` while `g_fGameOver`: if the vote runs, `tf_map_vote_server::Frame( now )` advances the stages, and the level changes when it returns `Finished` (with the voted map); otherwise today's `mp_chattime` path.
- Options: the installed maps (`GET_FILES_LIST( "maps/*.bsp" )`, `IS_MAP_VALID`, as `ChangeLevel` does today), stage 1 = the plays with at least one fitting map (`tf_create_server::MapFits`), stage 2 = `tf_map_vote::PickMaps` (up to 6, random, not the current map unless alone, sorted by name).
- Votes: `tf_vote <n>` from a human during an open stage (n = 1..option count); a bot, a closed stage or an out-of-range n is ignored (log `TFVOTE refuse player=<i> why=<bot|closed|range>`). A vote replaces the player's previous vote of that stage. A disconnecting player's vote is removed.
- Early close: when every connected human has voted, the stage end becomes `min( end, now + 1 )`.
- Results: `tf_map_vote::Tally` (V5). The play's `tf_mode` value is `tf_create_server::ModeSetting( ModeFor( play ))`; `ChangeLevel` gains an optional "chosen map" argument: when set and `IS_MAP_VALID`, `CVAR_SET_STRING( "tf_mode", ... )` then `CHANGE_LEVEL( map )`; else today's random pick (never without a map). Log `TFNEXTMAP ... why=vote`.
- Broadcast: `TFVote` to every human client (not bots) at each stage start, each vote change (at most once per 0.25 s, coalesced) and the stage end; to a client that connects or is held during the vote (from `InitHUD`), the full current state.
- The current game play (for V5) is `tf_map_vote::CurrentPlay( tf_mode::Setting())`: "" or "de" or any round setting -> Default, "tdm" -> TDM, "ffa" -> FFA.
- Log lines (both builds): `TFVOTE begin humans=<n> plays=<names>`, `TFVOTE stage=<play|map> options=<list> seconds=<n>`, `TFVOTE vote player=<i> stage=<...> option=<n>`, `TFVOTE close stage=<...> why=<time|all-voted>`, `TFVOTE result stage=<...> winner=<name> counts=<list> why=<votes|tie-current|tie-random|none-current|none-random>`.

### 2.2 Client DLL (`client/tf_map_vote_client.cpp`)

- `TFVote` handler: writes `tf_vote_state` = `"<seq> <stage> <secondsLeft x10> <myVote> <count1> ... <countN>"` and `tf_vote_options` = the option names joined by `;` (map names never contain `;`), then, at a new stage, `pfnClientCmd( "menu_tfvote_ingame\n" )`. `seq` grows on every message (the loadout bridge rule).
- `tf_vote <n>`: a client command that forwards to the server (`gEngfuncs.pfnServerCmd`). `tf_vote_menu`: reopens the screen while a vote runs.
- My vote: the client keeps the last `n` it sent for the current stage and the server echoes it back in the state (the authoritative value).

### 2.3 Menu screen (`menu/tf_vote_menu.cpp`, `menu_tfvote_ingame`)

- Opens only while a game runs (`InGameNow()`, as `menu_tfloadout_ingame`). Polls `tf_vote_state` / `tf_vote_options` every frame (`Draw`), rebuilds its tiles when `seq` changes.
- Layout (1024 x 768 virtual, scaled like every TF screen): title ("Vote: next game play" / "Vote: next map" / "Next: <map> - <play>"), a countdown bar under it, then the tiles: stage 1 three tiles in a row (about 280 x 260) with the play name (big font), one line of description ("Rounds; the mission comes from the map", "Two teams, first to the kill limit", "Everyone for himself"), the vote count; stage 2 up to 6 tiles in two rows of three (about 280 x 200) with the map name, the Default label of `tf_create_server::DefaultPlayLabel` on a Default stage ("bomb defuse", "team rounds" ...), the count, and the map picture (`levelshots/<map>` through the menu's image loader when the file exists; otherwise a plain tile in the TF menu colours of `tf_menu_style.h`). Hover highlight; the player's vote has a coloured frame; the winning tile is highlighted in the Show stage.
- Click: `EngFuncs::ClientCmd( false, "tf_vote <n>\n" )`. Escape: hides the screen (the vote continues). The screen closes itself at the level change.
- Menu log lines (`Con_DPrintf`): `TFVOTEMENU open stage=<...> options=<n>`, `TFVOTEMENU click option=<n>`, `TFVOTEMENU close why=<escape|end>`.

## 3. Contract

### 3.1 `game_shared/tf_map_vote.h` (new, pure; compiled into server, client and menu)

```cpp
namespace tf_map_vote
{
constexpr float kResultSeconds = 4.0f, kPlaySeconds = 10.0f, kMapSeconds = 12.0f, kShowSeconds = 3.0f, kEarlyCloseSeconds = 1.0f;
constexpr int kMaxMapOptions = 6, kMaxPlayOptions = 3, kMaxVoters = 32;
enum class Stage : unsigned char { None = 0, Result, Play, Map, Show, Finished };
const char *StageName( Stage s );				// "none", "result", "play", "map", "show", "finished"
struct Timeline { float begin, playEnd, mapEnd, showEnd; };	// built at Begin; playEnd / mapEnd move earlier on an early close
Stage StageAt( const Timeline &t, float now );
float EarlyClose( float end, float now, int humans, int voted );	// min( end, now + kEarlyCloseSeconds ) when humans > 0 and voted == humans

std::vector<tf_create_server::GamePlay> PlayOptions( const std::vector<std::string> &installedMaps );	// plays with at least one fitting map, enum order
std::vector<std::string> PickMaps( tf_create_server::GamePlay g, const std::vector<std::string> &installedMaps, const char *currentMap, unsigned seed );	// <= 6, random, current excluded unless alone, sorted (case-insensitive)
tf_create_server::GamePlay CurrentPlay( const char *tfModeSetting );

enum class TallyWhy : unsigned char { Votes = 0, TieCurrent, TieRandom, NoneCurrent, NoneRandom };
struct TallyResult { int winner; TallyWhy why; };		// winner = option index (0-based)
// votes[i] = the option index of voter i, -1 = no vote; currentOption = the index of the current play (stage 1) or -1 (stage 2); roll in [0, 1)
TallyResult Tally( const int *votes, int voters, int options, int currentOption, float roll );
const char *TallyWhyName( TallyWhy w );

// wire of TFVote: byte stage, byte secondsLeft x 4 (0..255), byte myVote (0 = none, 1..N), byte N, N x byte count, N x string option (only at a stage start: flag bit 0x80 on the stage byte)
int Encode( Stage s, float secondsLeft, int myVote, const int *counts, const std::vector<std::string> *options, int n, unsigned char *out, int cap );
bool Decode( const unsigned char *in, int len, Stage &s, float &secondsLeft, int &myVote, std::vector<int> &counts, std::vector<std::string> *options );
// the client cvar text and its parse (the menu side)
std::string StateText( int seq, Stage s, float secondsLeft, int myVote, const std::vector<int> &counts );
bool ParseStateText( const char *text, int &seq, Stage &s, float &secondsLeft, int &myVote, std::vector<int> &counts );
std::vector<std::string> SplitOptions( const char *text );	// ';' separated
}
```

### 3.2 `server/tf_map_vote_server.h` (new)

```cpp
namespace tf_map_vote_server
{
void RegisterCvars( void );			// tf_map_vote (FCVAR_SERVER, "1")
bool Begin( float now, float holdUntil );	// false = skipped (the caller keeps mp_chattime, extended to holdUntil + mp_chattime); holdUntil = the final killcam's end (P15ca.14), 0 = none
enum class FrameResult : unsigned char { Running = 0, Finished };
FrameResult Frame( float now, std::string &mapOut, std::string &tfModeOut );
bool Running( void );
void ClientCommandVote( CBasePlayer *pl, int option );	// "tf_vote <n>"
void SendState( CBasePlayer *pl );		// InitHUD of a client that arrives during the vote
void OnDisconnect( CBasePlayer *pl );
void Reset( void );				// level start
#ifdef TF_DEV_TESTS
void RegisterDevCommands( void );		// tf_test_mapvote, tf_dev_mapvote_bots_vote <option>
#endif
}
```

### 3.3 Messages, cvars, commands ("API")

| Item | Contract |
|---|---|
| `TFVote` (new user message, size -1, at most 2048 bytes: 6 names of 31 bytes fit) | server -> every human, wire of 3.1 |
| `tf_vote <n>` (client command, forwarded) | n 1..option count of the open stage |
| `tf_vote_menu` (client command) | reopens the screen while a vote runs |
| `menu_tfvote_ingame` (menu command) | opens the screen in game only |
| `tf_vote_state`, `tf_vote_options` (client cvars, not archived) | the bridge of 2.2 |
| `tf_map_vote` (server cvar, real game) | `1` default, `0` off |
| `tf_test_mapvote <stage>` (server, test build) | `start` (ends the match: the existing `tf_dev_match_end`), `vote <n>` (the host votes), `check <stage> <winner>`, `ties` (runs the Tally cases on the live server state); prints `TFMAPVOTETEST <stage>: ok|FAIL <what>` |
| `tf_dev_mapvote_menu <action>` (menu, test build) | `open`, `state`, `click <n>`, `escape`: the menu's real dispatch path, as `tf_dev_createserver` |

No database, no environment variable.

## 4. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_map_vote.{h,cpp}` | new (3.1) |
| `server/tf_map_vote_server.{h,cpp}` | new (3.2) |
| `server/gamerules/multiplay_gamerules.{h,cpp}` | `GoToIntermission` -> `Begin`; `Think` while game over -> `Frame`; `ChangeLevel( const char *chosenMap = nullptr, const char *tfMode = nullptr )`; `InitHUD` -> `SendState` during a vote; level start -> `Reset` |
| `server/gamerules/gamerules.cpp` (or wherever the shared `ClientCommand` handles the intermission refusal) | `tf_vote` |
| `server/client.cpp` | `ClientDisconnect` -> `OnDisconnect` |
| `server/user_messages.{h,cpp}` | `gmsgTFVote` |
| `server/game.cpp` | cvar, dev commands |
| `server/CMakeLists.txt` | `tf_map_vote.cpp`, `tf_map_vote_server.cpp`, and `game_shared/tf_create_server.cpp` (pure; the server now needs `MapFits`, `ModeFor`, `ModeSetting`) |
| `client/tf_map_vote_client.{h,cpp}`, `client/CMakeLists.txt` | 2.2 |
| `menu/tf_vote_menu.cpp`, `CMakeLists.txt` (menu sources) | 2.3 |
| `client/tf_map_vote_selftest.cpp` | new `tf_map_vote_selftest` |
| `TACTICAL_FORCE.md` | section "End-of-match vote (P15ca.17)" |
| hl: `README.md`, this folder, `implementation-plan.md`, `evidence/` | |

## 5. Single-player / multiplayer

The vote is in the multiplayer rules' intermission, the only place a match ends; single-player never ends a match, so it has no vote (V10). The single-player smoke run shows no `TFVOTE` line.

## 6. Tests

### 6.1 New

- `client/tf_map_vote_selftest.cpp`: `StageAt` at every border; `EarlyClose` (not all voted, all voted, no humans, already earlier); `PlayOptions` (only round maps -> Default, TDM, FFA; no round map -> TDM, FFA; empty -> none); `PickMaps` (fewer than 6, exactly 6, more than 6 with two seeds, current excluded, current alone kept, case-insensitive sort, Default excludes non-round maps); `CurrentPlay` ("", "de", "tdm", "ffa", "classic" -> Default, junk); `Tally` (clear winner, tie with current, tie without current with roll 0 and 0.99, no votes stage 1 -> current, no votes stage 2 -> random by roll, votes out of range ignored); `Encode` / `Decode` round trip with and without options, 6 names of 31 bytes, truncated buffer rejected; `StateText` / `ParseStateText` round trip and junk; `SplitOptions`.
- `tf_test_mapvote` in TDM with bots and in bomb defuse: start, the host votes FFA, then a map, `check`, the level changes with `tf_mode ffa` (`TFMODE` line on the new map).

### 6.2 Existing tests that change

None. `tf_next_map` and its tests are unchanged (the vote bypasses it; it remains the fallback).

### 6.3 Evidence (test build, own `dist`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, 1600x900; low limits for a quick match end)

Screenshots of both stages and the Show stage (and at `TF_WINDOW_SIZE=1280x1024`); TDM -> vote FFA -> the FFA map loads; Default (bomb defuse) -> vote Default -> a de_/cs_ map; a second client votes the other way (counts on both screens; the tie rule in the log); early close; Escape and `tf_vote_menu`; a late joiner during the vote; bot-only server skip; `tf_map_vote 0`; single-player smoke; real-build smoke run.

## 7. Overlap and merge

Shares `server/user_messages.*` (append), CMake lists (append), `TACTICAL_FORCE.md` (own section), `server/client.cpp` `ClientDisconnect` (one line, next to the lines of P15ca.14 / .15) and, since the final killcam of P15ca.14 (2026-12-19), `server/gamerules/multiplay_gamerules.cpp` (`PlayerKilled` and `Think` while game over: P15ca.14 adds `OnMatchWinningKill` and an interim intermission hold; this task's rebase keeps the first and replaces the hold by `Begin( now, tf_killcam_server::FinalHoldUntil())`). Merges last (after P15ca.14); if moved before it, P15ca.14's rebase does that wiring. The vote's evidence after the rebase shows the vote starting after the match-winning final killcam.

## Done when

Builds succeed; `tf_map_vote_selftest` and every existing suite pass; `tf_test_mapvote` passes in TDM and bomb defuse; evidence in `evidence/`; fork PR merged and tagged; hl PR bumps the gitlink.
