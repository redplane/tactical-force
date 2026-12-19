# P15ca.16: Team choice in Create server and Join server, no team change in game: architecture design

- **Task:** P15ca.16 (`plans/2026-12-14_2026-12-18/p15ca16-team-choice/`). Feature F15ca.16 (not in `features.md`; `description.txt` by the architect from the human's request of 2026-12-19).
- **Depends on:** none. **Merges first** of P15ca.14 to .17. Builds on P15c / P15o (`tf_teams`, `CTeamModeBase::AssignTeam` / `ClientCommand` / `RequestTeam`), P15ax.4 / P15ax.6 / P15bs.2 / P15bt.1 (the two screens), the handshake (`tf_handshake::Gameplay` per server row), P15o (`tf_bot::QuotaInput`).
- **Branches / worktree:** `D:\big-projects\hl-p15ca16`; fork `tf/p15ca16-team-choice` from **`tf-base-284`**; hl `features/p15ca16-team-choice` from `main`. Expected tag: `tf-base-285`.
- **Status: READY.** No existing test changes (8.2). T1 to T7 of `description.txt` are architect defaults.
- **Author:** architect agent, 2026-12-19. No production code.

## Goal

The player's team preference (Auto / Rebel / Special Force), chosen on either screen, travels as a hidden user-info key and decides his first team on every map of a team game; a human cannot change team afterwards.

## 1. Transport: a hidden user-info key

`_tfteam` (values `0` Auto, `1` Rebel, `2` Special Force: the `jointeam` numbers and `tf_bot::TeamArg`) is a menu-registered cvar with `FCVAR_USERINFO | FCVAR_ARCHIVE`. A key starting with `_` reaches the server but is not sent to other clients (the `_tfver` precedent, `tf_handshake::kUserinfoKey`). Both screens set it before they connect / start, so the server has it at the first spawn. A user-info change during the game is read only at a first spawn (AssignTeam of an Unassigned player), so changing it in the console does nothing in game.

## 2. Behaviour

### 2.1 Server (`server/gamerules/tf_team_mode.cpp`)

- `AssignTeam( pl )` (first spawn of the map, `m_tfTeam == Unassigned`): for a human, `tf_team_choice::FromUserInfo( INFOKEY_VALUE( GET_INFOKEYBUFFER( pl->edict()), "_tfteam" ))` -> Rebel / Special Force is applied with why `"choice"`; Auto, empty or invalid -> today's `AutoAssign` (why `"auto"`). Bots keep their path (`RequestTeam( ..., "bot" )` before the spawn). Log: `TFTEAM assign player=<i> team=<rebel|sf> why=<choice|auto> pref=<0|1|2|none>`.
- `ClientCommand( "jointeam" )`: when `tf_team_choice::JoinTeamAllowed( isBot, currentTeam, devOverride )` is false (a human already on a team, `tf_dev_team_change` 0 or not a test build), print `jointeam: changing team is not allowed` and return true (handled), log `TFTEAM refuse cmd=jointeam player=<i>`. An Unassigned human (never spawned yet) may still use it. `RequestTeam( ..., "bot" | "test" )` is not affected (the lock sits in the command, not in `RequestTeam`). The intermission refusal in `gamerules.cpp` runs first, unchanged. `CClassicMode` and `CFfaMode` answers are unchanged.
- Test build: cvar `tf_dev_team_change` (default 0) restores the old jointeam.

### 2.2 Bot quota (`game_shared/bot/tf_bot_quota.{h,cpp}`, `server/bot/tf_bot_manager.cpp`)

`QuotaInput` gains two fields **at the end** (aggregate initialisers of existing tests leave them 0): `int playersRebel, playersSf;` (humans + bots per team). `removeTeam` uses them when their sum is above 0 (the team with more players; a tie keeps the bot-count rule), else the current bot-count rule. `Input()` in the manager fills them. Result: a human joining the Rebels on a full fill server makes the quota remove a Rebel bot.

### 2.3 Menu (menu DLL)

- New pure helpers `game_shared/tf_team_choice.{h,cpp}` (compiled into menu, client and server).
- `menu/tf_create_server_menu.cpp`: label "Team", `CTFDropDownStr team` with the three names, `m_drops.Add( team, "team" )`, row 3 (after Map), the rows below move down one; `kRowH` 52 -> **48** (P15ca.15 makes the same change: identical lines); active / greyed by `tf_team_choice::RowActiveForCreate( play )` (Default, TDM) with the `OnBots` grey style; `LoadSaved` reads `_tfteam`; `Start` sets `_tfteam` (Auto when the row is greyed) before the `map` command; `State` adds `team=<auto|rebel|sf|grey>`; dev actions `team <name|0|1|2>`, `opendrop team`, `click team`. Draw order: added after `map` and before `play` (a list opens downward: the Team list must draw over the rows below it, the Map and Game play lists over it).
- `menu/tf_join_server_menu.cpp`: label "Team" and `CTFDropDownStr team` right of the Mode filter (same row, same height), in `m_drops` as `"team"`; active by `tf_team_choice::RowActiveForJoin( row.state == Answered, row.answer.gameplay )` for the selected row (refreshed when the selection or the row's answer changes); `Connect` sets `_tfteam` (Auto when greyed, so a team game joined from History or the console uses Auto unless the row was selected); log `TFJOIN team=<auto|rebel|sf> active=<0|1>`; dev actions in the Join screen's existing dev command (`team`, `click team`, `state` gains `team=`).

## 3. Contract

### 3.1 `game_shared/tf_team_choice.h` (new, pure)

```cpp
namespace tf_team_choice
{
enum class Choice : unsigned char { Auto = 0, Rebel = 1, SpecialForce = 2, Count };
constexpr const char *kUserInfoKey = "_tfteam";
const char *Name( Choice c );				// "Auto", "Rebel", "Special Force"; "" out of range
const char *LogName( Choice c );			// "auto", "rebel", "sf"
const char *UserInfoValue( Choice c );			// "0", "1", "2"
bool FromSaved( const char *s, Choice &out );		// "0".."2" or a Name (case-insensitive); false and Auto otherwise
Choice FromUserInfo( const char *value );		// exactly "1" or "2" -> that team, anything else (null, "", "0", junk) Auto
bool RowActiveForCreate( tf_create_server::GamePlay g );	// Default, TeamDeathmatch
bool RowActiveForJoin( bool answered, tf_handshake::Gameplay g );	// answered and BombDefuse, TeamRounds, TeamDeathmatch
bool JoinTeamAllowed( bool isBot, bool hasTeam, bool devOverride );	// isBot || !hasTeam || devOverride
}
```

### 3.2 Other signatures

```cpp
// game_shared/bot/tf_bot_quota.h: appended members
struct QuotaInput { /* existing fields unchanged */ int playersRebel, playersSf; };
```

### 3.3 Cvars and commands ("API")

| Item | Contract |
|---|---|
| `_tfteam` (menu-registered, `FCVAR_USERINFO | FCVAR_ARCHIVE`, default `0`) | the preference; hidden from other clients |
| `jointeam <0|1|2>` (existing client command) | refused for a human already on a team (message above); unchanged otherwise |
| `tf_dev_team_change` (server cvar, test build) | `1` lifts the lock |
| `tf_test_teamchoice <stage>` (server, test build) | `pref` (prints the host's `_tfteam` and team), `jointeam` (asserts the refusal: team, frags, deaths unchanged), `quota` (adds bots in fill mode and asserts the team sizes differ by at most one); prints `TFTEAMCHOICETEST <stage>: ok|FAIL <what>` |

No database, no environment variable.

## 4. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_team_choice.{h,cpp}` | new |
| `server/gamerules/tf_team_mode.{h,cpp}` | `AssignTeam`, `ClientCommand` (2.1) |
| `server/game.cpp` | `tf_dev_team_change`, `tf_test_teamchoice` (test build) |
| `game_shared/bot/tf_bot_quota.{h,cpp}`, `server/bot/tf_bot_manager.cpp` | 2.2 |
| `menu/tf_create_server_menu.cpp`, `menu/tf_join_server_menu.cpp` | 2.3 |
| `CMakeLists.txt` (menu sources), `server/CMakeLists.txt`, `client/CMakeLists.txt` | `tf_team_choice.cpp` |
| `client/tf_team_choice_selftest.cpp` | new `tf_team_choice_selftest` |
| `TACTICAL_FORCE.md` | section "Team choice (P15ca.16)" |
| hl: `README.md`, this folder, `implementation-plan.md`, `evidence/` | |

## 5. Single-player / multiplayer

Single-player runs no team mode: `AssignTeam` of `CTeamModeBase` is never reached, nothing changes. The rule sits in the team base class shared by every team mode under the multiplayer rules (single-player has no team mode).

## 6. Tests

### 6.1 New

- `client/tf_team_choice_selftest.cpp`: `Name` / `LogName` / `UserInfoValue` for each choice and out of range; `FromSaved` (digits, names any case, junk, null); `FromUserInfo` ("1", "2", "0", "", null, "3", " 1", "1x"); `RowActiveForCreate` for the three plays; `RowActiveForJoin` for every `Gameplay` answered / not answered; `JoinTeamAllowed` truth table; `tf_bot::Quota` with `playersRebel / playersSf` (more Rebels -> removeTeam 1, more SF -> 2, tie -> the bot-count rule, both 0 -> the old rule unchanged).
- `tf_test_teamchoice` stages in TDM (`tf_mode tdm`) and bomb defuse.

### 6.2 Existing tests that change

None (the quota fields are appended and default to 0; the FFA `jointeam` test and the intermission refusal test are unchanged).

### 6.3 Evidence (test build, own `dist`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch)

Create server screenshots (Team active for Default / TDM, greyed for FFA, the list open); host with Special Force on a `de_` map and in TDM (`TFTEAM assign ... why=choice`); a second client via Join server with Rebel; Join screen with an FFA row selected (greyed); jointeam refused in game; fill bots balance log; Auto unchanged; a map change keeps the choice; single-player smoke; real-build smoke run.

## 7. Overlap and merge

Merges first. P15ca.15 rebases on it and resolves the Create server form (final order in `description.txt`). Shared otherwise only `TACTICAL_FORCE.md` and CMake lists.

## Done when

Builds succeed; `tf_team_choice_selftest` and every existing suite pass; `tf_test_teamchoice` passes; evidence in `evidence/`; fork PR merged and tagged; hl PR bumps the gitlink.
