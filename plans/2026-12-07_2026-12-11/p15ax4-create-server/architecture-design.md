# P15ax.4: the Create server form, and Loadouts moved into it: architecture design

- **Task:** P15ax.4 (`plans/2026-12-07_2026-12-11/p15ax4-create-server/`). Feature: F15ax.4. Goal: `../goal.md` (approved 2026-12-10; point 7, D1-D4,
  OQ9, OQ12, OQ15-OQ22, OQ33, OQ34, OQ36).
- **Depends on:** P15ax.2 (the Multiplayer screen and the `menu_tfcreateserver` entry command), P15ax.3 (the locked rules, `tf_rounds_target`).
- **Status: READY** (after P15ax.2 and P15ax.3). No existing test changes.
- **Branches:** mainui fork `tf/p15ax4-loadouts-off-main` (one change: Loadouts leaves the main menu), tag `tf-menu-base-N+1`; PrimeXT
  `tf/p15ax4-create-server`, tag `tf-base-N+1`; hl `features/p15ax4-create-server` (gitlink, `settings.scr`, docs).
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Where the screen lives | A new TF screen in PrimeXT `menu/` (`CTFCreateServerMenu`, `ADD_MENU( menu_tfcreateserverform, ... )`); P15ax.2's `menu_tfcreateserver` command now opens it. The stock create-game screen and its Adv. Options page stay in the fork, unreachable from the menu. | architect |
| D2 | Layout | The human's reference: a framed table of labelled rows, label column left, control right: Room name, Mode, Map, Type, Target, Players, Password; the buttons OK, Loadouts, Cancel in the left button column like the other screens. Title "Create server". Exact positions from the UI proposal (`.tools/menu-ui-proposal.html`, section 3). | [human] D2; architect |
| D3 | Button labels | OK (not "Start"), Loadouts, Cancel. | description |
| D4 | Controls | Room name and Password: `CMenuField`. Mode and Map: `CMenuDropDown`. Type: `CMenuCheckBox` "Rounds", always ticked (bomb defuse is always played in rounds; clicking does not untick it), greyed when inactive. Target (5 / 7 / 9 / 11 / 13) and Players (2 ... 16): `CMenuSwitch` (one choice in a row). | architect |
| D5 | Map labels | Each map entry reads `<map>: <what Default plays>`: `bomb defuse` for a `de_` map, `deathmatch, melee only` for `fy_` / `aim_`, `deathmatch` for every other map (`cs_`, `as_`, `es_`, no prefix). Prefix by the server's rule (`tf_game_mode::FromMapName`, `tf_map_loadout::RuleForMap`, letter case ignored). The labels are the same whatever Mode is chosen (the row says what Default plays). Every map from the engine's `maps.lst` is listed in every mode, sorted by name; there is no "Random map" entry. | [human] OQ15; architect |
| D6 | Type / Target active | Only when Mode is Default and the chosen map's Default game play is bomb defuse; otherwise both rows are greyed and the value is not used (the server still gets the remembered target, harmless outside bomb defuse). | [human] OQ16 |
| D7 | Room name | Control characters removed, `\` and `"` replaced by a space (the engine's server list does the same), spaces trimmed at both ends; empty after that: "Tactical Force". The field stops at 32 bytes (cut at a UTF-8 character boundary): it fits the Join server Name column and the engine's server-info string. | architect (edge case) |
| D8 | Password | Up to 32 characters, each printable ASCII `!` to `~` except `\`, `"` and `;` (no spaces, no non-ASCII). Anything else: OK refused with "The password may use up to 32 letters, digits and symbols, without spaces, \\, \" or ;." The password is never changed silently. Empty = no password. | architect (edge case) |
| D9 | What is remembered | Room name, Mode, Map, Target and Players, in archived menu cvars `ui_tf_cs_room`, `ui_tf_cs_mode`, `ui_tf_cs_map`, `ui_tf_cs_target`, `ui_tf_cs_players` (saved on OK). The password is **not** remembered: the field is empty each time the form is opened from Multiplayer (it keeps its text while the host visits Loadouts and comes back). A remembered map that is no longer installed falls back to the first map; an invalid remembered value falls back to its default. | architect (edge case) |
| D10 | No map installed | The Map row shows "No map installed", OK is refused with "No map installed: add a map to tactical-force/maps." (message box), the form keeps working (Loadouts, Cancel). | architect (edge case) |
| D11 | Starting the server | As today's create-game screen: confirm leaving a running game; `exec listenserver.cfg`, then set `deathmatch 1`, `hostname`, `maxplayers`, `sv_password`, `tf_mode` (Default "", Team Deathmatch "tdm", Free for all "ffa"), `tf_rounds_target`, `public 1`, `sv_nat 0` (after the config, so the form wins over a config file), then `disconnect; menu_connectionprogress localserver; wait; wait; wait; maxplayers N; latch; map <map>`. The locked rules are the server's (P15ax.3). | [human] D4, OQ21, OQ22; architect |
| D12 | Loadouts | The button runs `menu_tfloadout` (today's screen, unchanged); Back returns to the form, entries kept. Loadouts leaves the main menu (fork `Main.cpp`). The in-game read-only texts that name "the main menu" name "Multiplayer > Create server > Loadouts" (the six strings in 3.4); nothing else in the loadout screen changes. | [human] D1, OQ36 |
| D13 | Test-build driver | `tf_dev_createserver <action> [value]` (actions `open`, `room`, `mode`, `map`, `target`, `players`, `password`, `ok`, `loadouts`, `cancel`, `state`): each calls the handler the widget calls and logs `TFCREATE <action> ok|refused <reason>` and a `TFCREATESTATE room="..." mode=... map=... label="..." type=<on|grey> target=<N|grey> players=N password=<set|empty>` line. | architect |

## 1. Goal

Multiplayer > Create server shows the row form (Room name, Mode, Map, Type, Target, Players, Password; Loadouts, OK, Cancel), and OK starts a listen
server listed on the LAN and the Internet with those choices and the locked rules; Loadouts opens today's loadout screen.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none. **Environment variables:** none (evidence runs set `TF_LOADOUT_DIR`).
- Menu cvars (archived, real game): the five `ui_tf_cs_*` of D9.

## 3. Design

### 3.1 Pure rules (new): `game_shared/tf_create_server.{h,cpp}` (menu and client DLLs; the client self-test runs it)

```cpp
namespace tf_create_server
{
enum class Mode : unsigned char { Default = 0, TeamDeathmatch, FreeForAll };
const char *ModeName( Mode m );			// "Default", "Team Deathmatch", "Free for all"
const char *ModeSetting( Mode m );		// "", "tdm", "ffa" (the server cvar tf_mode)
bool ModeFromSaved( const char *saved, Mode &out );	// the ui_tf_cs_mode text; false -> Default

enum class DefaultPlay : unsigned char { BombDefuse = 0, Deathmatch, MeleeDeathmatch };
DefaultPlay DefaultPlayFor( const char *map );	// D5
const char *DefaultPlayLabel( DefaultPlay p );	// "bomb defuse", "deathmatch", "deathmatch, melee only"
int MapEntry( const char *map, char *out, int size );	// "de_dust2: bomb defuse"
bool RoundsActive( Mode m, const char *map );	// D6

constexpr int kTargets[] = { 5, 7, 9, 11, 13 };	constexpr int kDefaultTarget = 9;
constexpr int kPlayers[] = { 2, 4, 6, 8, 10, 12, 14, 16 };	constexpr int kDefaultPlayers = 8;
int TargetFromSaved( const char *saved );	// one of kTargets, else 9
int PlayersFromSaved( const char *saved );	// one of kPlayers, else 8

constexpr int kNameMaxBytes = 32, kPasswordMaxChars = 32;
constexpr const char *kDefaultRoomName = "Tactical Force";
std::string RoomName( const char *typed );	// D7
enum class PasswordCheck : unsigned char { Ok = 0, TooLong, BadChar };
PasswordCheck CheckPassword( const char *typed );	// D8; nullptr / "" -> Ok

struct Form { std::string room; Mode mode; std::string map; int target; int players; std::string password; };
struct StartPlan { std::string hostname, password, modeSetting, map; int target, players; };
enum class StartCheck : unsigned char { Ok = 0, NoMap, BadPassword };
StartCheck Plan( const Form &f, bool mapInstalled, StartPlan &out );
}
```

### 3.2 The screen (new): `menu/tf_create_server_menu.{h,cpp}`

- `CTFCreateServerMenu : CMenuFramework`, `ADD_MENU( menu_tfcreateserverform, CTFCreateServerMenu, UI_TFCreateServer_Menu )`.
- `_Init`: the rows of D2 / D4, the map list from `EngFuncs::CreateMapsList( true )` + `maps.lst` (as the stock `CMenuMapListModel::Update`), the
  `CMenuYesNoMessageBox` "Starting a new game will exit any current game, OK to exit?".
- `Show` from the entry command: load D9 values, clear the password, refresh the map list, apply D6.
- `onChanged` of Mode and Map: D6 (grey / active Type and Target).
- OK: `tf_create_server::Plan`; on `NoMap` / `BadPassword` the message of D10 / D8; when a game runs, the confirm box; then D11 and save D9. Logs
  `TFCREATE start map=<map> mode=<setting> target=<N> players=<N> room="<name>" password=<set|empty>` (both builds).
- Cancel / Escape: back to Multiplayer.
- `menu/tf_menu_entry.cpp` (P15ax.2): `menu_tfcreateserver` opens `menu_tfcreateserverform`.

### 3.3 mainui fork

`menus/Main.cpp`: the `loadouts` item is no longer added (the main menu becomes exactly Options, Multiplayer, Quit, plus Resume Game / Disconnect in a
game).

### 3.4 Loadout screen wording (`menu/tf_loadout_menu.cpp`; only these strings)

| Today | New |
|---|---|
| "...Edit weapons and profiles in the main menu." (read-only note) | "...Edit weapons and profiles in Multiplayer > Create server > Loadouts." |
| "Read-only in a game: change your weapons in the main menu" (2 places) | "Read-only in a game: change your weapons in Multiplayer > Create server > Loadouts" |
| "... pick the profile in the main menu" | "... pick the profile in Multiplayer > Create server > Loadouts" |
| "... profiles are made / changed / deleted in the main menu" (3) | "... in Multiplayer > Create server > Loadouts" |

The read-only note box is checked by screenshot (the longer line may need the note box one line taller; that is a layout fit, not a content change).

### 3.5 Content and docs

- `content/tactical-force/settings.scr`: the seven Adv. Options entries (`mp_fraglimit` ... `mp_autocrosshair`) are removed; hostname, maxplayers and
  sv_password stay (the stock screen that reads it is unreachable; the file stays consistent with the locked rules). CRLF kept as the file has it.
- `TACTICAL_FORCE.md`: section "Create server (P15ax.4)": rows, labels, remembered cvars, the start sequence, the dev command.

## 4. Tests to define

1. New client self-test `tf_create_server_selftest` (`client/tf_create_server_selftest.cpp`, test build):
   - `ModeName` / `ModeSetting` for the three modes; `ModeFromSaved` with "Default", "Team Deathmatch", "Free for all", "", "junk".
   - `DefaultPlayFor` / `MapEntry`: `de_dust2` "de_dust2: bomb defuse", `DE_Nuke` bomb defuse, `cs_office` deathmatch, `as_oilrig`, `es_trinity`,
     `awp_map`, `crossfire` deathmatch, `fy_dust_c11`, `AIM_map` "deathmatch, melee only", "" and nullptr deathmatch.
   - `RoundsActive`: Default + `de_dust2` true; Default + `cs_office` / `fy_x` false; Team Deathmatch + `de_dust2` false; Free for all + `de_dust2` false.
   - `TargetFromSaved` / `PlayersFromSaved`: every valid value; "8" / "3" / "" / "abc" -> defaults 9 / 8.
   - `RoomName`: "" and "   " -> "Tactical Force"; "  My room  " -> "My room"; `a\b"c` -> "a b c"; a tab removed; a 40-byte name cut to 32 bytes; a
     name with a 2-byte UTF-8 character at byte 31-32 cut before it.
   - `CheckPassword`: "" Ok; "abc!#9" Ok; 32 chars Ok; 33 TooLong; "a b", `a\b`, `a"b`, "a;b", "é" BadChar.
   - `Plan`: no map -> NoMap; bad password -> BadPassword; a full form -> the plan (hostname normalised, mode setting, target, players, map).
2. Evidence (test build; `TF_LOADOUT_DIR` scratch; `tf_dev_createserver`):
   - Main menu `tf_dev_menudump`: `items=Options|Multiplayer|Quit`.
   - Form screenshot (1600x900): the seven rows, OK / Loadouts / Cancel; Default + `de_dust2` (Type / Target active) and Team Deathmatch (greyed).
   - Map drop-down screenshot with the labels.
   - OK with Default + a `de_` map, target 5, players 4, room "P15ax evidence", password "abc": log `TFCREATE start ...`, `TFGAMERULES ... mode=bomb-defuse`,
     `TFROUND target=5`; a second client sees "P15ax evidence" in today's (or P15ax.6's) list and is asked for the password; `public` is 1.
   - OK with Team Deathmatch on a `de_` map (`mode=team-deathmatch`), Free for all on a `fy_` map (melee-only spawn: `TFLOADOUT ... melee-only`).
   - Empty room name -> hostname "Tactical Force"; password "a b" -> the refusal message, nothing starts.
   - Reopen the form: the last room, mode, map, target, players are shown, the password is empty.
   - Loadouts -> the loadout screen -> Back: the form with its entries; in a game, Loadouts shows the read-only note with the new wording (screenshot).
   - A scratch install with no map: "No map installed" and the refusal, no crash.
   - Real build: the form and one OK start by screenshot.

No existing test changes.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| PrimeXT | `game_shared/tf_create_server.{h,cpp}` | new (3.1) |
| PrimeXT | `menu/tf_create_server_menu.{h,cpp}` | new (3.2) |
| PrimeXT | `menu/tf_menu_entry.cpp`, `menu/tf_loadout_menu.cpp` | entry command, wording (3.4) |
| PrimeXT | `client/tf_create_server_selftest.cpp` | new (4) |
| PrimeXT | `CMakeLists.txt` (menu target: the new files, `game_shared/tf_game_mode.cpp`, `game_shared/weapons/tf_map_loadout.cpp`), `client/CMakeLists.txt`, `TACTICAL_FORCE.md` | |
| mainui fork | `menus/Main.cpp` | 3.3 |
| hl | `content/tactical-force/settings.scr`, gitlink, `implementation-plan.md`, `evidence/` | 3.5 |

## 6. Done when

Clean x64 builds (test and real); `tf_create_server_selftest` PASS; the evidence of section 4; the fork, PrimeXT and hl PRs merged and tagged.
