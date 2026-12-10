# P15ax.6: Join server, Tactical Force servers only (LAN and Internet, mode and version columns, Add server / History / Favorites through the handshake): architecture design

- **Task:** P15ax.6 (`plans/2026-12-07_2026-12-11/p15ax6-join-server/`). Feature: F15ax.6. Goal: `../goal.md` (approved 2026-12-10; points 5-6, D5-D7,
  OQ7, OQ8, OQ24-OQ27, OQ31, OQ32, OQ35).
- **Depends on:** P15ax.2 (the Multiplayer screen and the `menu_tfjoinserver` entry command), P15ax.5 (`tf_handshake`, `CTFHandshakeQueue`).
- **Status: READY** (after P15ax.2 and P15ax.5). No existing test changes.
- **Branches:** mainui fork `tf/p15ax6-server-list-sink` (one generic hook), tag `tf-menu-base-N+1`; PrimeXT `tf/p15ax6-join-server`, tag
  `tf-base-N+1`; hl `features/p15ax6-join-server`.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Where the screen lives | A new TF screen in PrimeXT `menu/` (`CTFJoinServerMenu`, `ADD_MENU( menu_tfjoinserverlist, ... )`); `menu_tfjoinserver` (P15ax.2) opens it. The engine hands every found server to mainui's `UI_AddServerToList`; the fork gets one generic hook so the TF screen receives them: `ModHooks::SetServerListSink( void (*)( netadr_t, const char *info ) )` (in the fork's `ModHooks` of P15ax.1); when a sink is set, `UI_AddServerToList` forwards to it and the stock browser gets nothing. The stock browsers stay in the fork, unreachable from the menu. | architect |
| D2 | LAN and Internet | One list, tab "Servers": Refresh sends both `localservers` (LAN broadcast) and `internetservers <filter>` (the master list, filter `\gamedir\tactical-force` plus today's map / empty / full filters); a server found on the LAN shows "LAN" after its name. Other tabs: Favorites, History (as today). | [human] OQ7 (presentation left to the design) |
| D3 | Rows and handshake | Each new address becomes a row with Mode and Version "..."; a server whose info `gamedir` is not `tactical-force` is dropped at once (no handshake needed); every other row is handshaked (P15ax.5, 2 s, one retry, at most 16 at once). Answered and accepted: a normal row. Answered, not accepted: a greyed row; selecting it shows the reason in the status line. No answer: the row is removed. | [human] OQ26, OQ32; D6 |
| D4 | Same server twice | After the handshake, two rows with the same `sv_tf_id` are one server: the LAN row is kept (else the lower ping), the other removed. | architect (edge case) |
| D5 | Columns | lock (password), favourite mark, Name, Mode, Map, Version, Players, Ping; all sortable (the table's sort, as today). Mode is the full game-play name of the answer: "Bomb defuse", "Deathmatch", "Team Deathmatch", "Free for all". | [human] OQ25-OQ27, OQ35 |
| D6 | Filters | Today's filters stay (ping, empty, full, map, protocol), plus "mode": All, Bomb defuse, Deathmatch, Team Deathmatch, Free for all (the values the column can show; a pending row passes the filter until its answer arrives). | [human] OQ26; protocol kept (not removed by the description) |
| D7 | Version refusal text | "Your version 2.0.0 is too new for this server (it accepts 1.0.0 to below 2.0.0)." / "Your version 0.9.0 is too old for this server (it accepts 1.0.0 to below 2.0.0)." Shown in the status line when the greyed row is selected and in a message box when Join is pressed on it. | [human] OQ25; wording architect |
| D8 | Join | Join runs the handshake again ("Checking the server..." in the status line, the buttons greyed). No answer: message box "This is not a Tactical Force server (no answer)." and nothing joins (a History / Favorites row is also removed, D10). Not accepted: the D7 message. Game play or version differs from the row: a yes / no box "This server now plays <new> (was <old>) and runs Tactical Force <new> (was <old>). Join anyway?" (only the changed parts named). Else: today's flow: "Join a network game will exit any current game, OK to exit?" when a game runs, the password box when the row is locked, `connect "<address>" "<protocol>"`, the address added to History. | [human] OQ24, OQ32 |
| D9 | Add server | The typed text: spaces trimmed; no port -> `:27015`; a text the engine cannot read as an address (`StringToAdr` fails): "Invalid address" before any request. Else a handshake: no answer -> "This is not a Tactical Force server (no answer)." and the address is not added; answered -> added to Favorites (today's Add server behaviour) and shown with its values. | [human] OQ8, OQ24 |
| D10 | History and Favorites | The same files and format as today (`favorite_servers.lst`, `history_servers.lst`: address and protocol pairs; History keeps the last 20), so existing entries carry over. Opening either tab handshakes its rows; a row with no answer is removed from the list and from both files, and the status line says "<n> removed: not a Tactical Force server (no answer)." (one line, not a box per row). An offline Tactical Force server is removed too (decided by the human); it can be added again. | [human] OQ24, description |
| D11 | Empty list | When the refresh has finished (the master answered or 5 s passed, and no handshake is pending) and no row is left: the note "No Tactical Force servers found" in the list area. | description |
| D12 | Other buttons | Join game, View game info (the stock server-info screen, `UI_ServerInfo_Menu`), Favorite, Refresh, Add server, Done (Escape = Done, back to Multiplayer). No Create server button, no Loadouts (future work). | [human]; UI proposal |
| D13 | Test-build driver | `tf_dev_joinserver <action> [args]`: `open`, `refresh`, `tab <servers|favorites|history>`, `filter <mode|ping|empty|full|map|protocol> <value>`, `sort <column>`, `select <address>`, `join`, `add <text>`, `favorite`, `state`. Logs `TFJOIN <action> ok|refused <reason>` and `TFJOINSTATE tab=<t> rows=<n> pending=<n> note=<"..."|none>` plus one `TFJOINROW addr=<a> name="..." mode="..." map=... version=... players=a/b ping=n state=<pending|ok|greyed> lan=<0|1>` per row. | architect |

## 1. Goal

Multiplayer > Join server lists only Tactical Force servers from the LAN and the Internet, with Name, Mode, Map, Version, Players, Ping, a mode filter
and sort, greys servers that do not accept the player's version, and joins (by the list, Add server, History, Favorites) only after a fresh handshake.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none beyond P15ax.5's handshake. **Environment variables:** none.
- Files: `favorite_servers.lst`, `history_servers.lst` in the game folder (unchanged format).

## 3. Design

### 3.1 Pure list rules (new): `game_shared/tf_server_list.{h,cpp}` (menu and client DLLs; the client self-test runs it)

```cpp
namespace tf_server_list
{
enum class RowState : unsigned char { Pending = 0, Ok, Greyed };
struct Row { std::string address, protocol, name, map; int players, maxPlayers, ping; bool lan, password, favorite;
             RowState state; tf_handshake::Answer answer; tf_version::Verdict verdict; };

class Model
{
public:
	void Found( const char *address, const char *info, bool lan, int ping );	// D3: new row (Pending) or update; dropped when gamedir is not tactical-force
	void Handshake( const char *address, bool answered, const tf_handshake::Answer &a, tf_version::Verdict v );	// D3, D4
	void Remove( const char *address );
	int Count() const; const Row &At( int i ) const;
	bool Passes( const Row &r, const char *modeFilter ) const;	// D6 mode filter ("" / "All" = every row; Pending passes)
	int Removed() const;						// rows removed for no answer since the last Clear
	void Clear();
};

enum class JoinCheck : unsigned char { Join = 0, NoAnswer, NotAccepted, Changed };
JoinCheck CheckJoin( const Row &listed, bool answered, const tf_handshake::Answer &now, tf_version::Verdict v );	// D8
int ChangeText( const Row &listed, const tf_handshake::Answer &now, char *out, int size );	// D8 notice, only the changed parts
int VersionReason( const char *clientVersion, tf_version::Verdict v, const tf_version::Range &r, char *out, int size );	// D7
bool NormalizeAddress( const char *typed, std::string &out );	// D9: trim, add :27015 when there is no port; false on empty or spaces inside
constexpr const char *kNoAnswerText = "This is not a Tactical Force server (no answer).";
constexpr const char *kEmptyText = "No Tactical Force servers found";
}
```

### 3.2 The screen (new): `menu/tf_join_server_menu.{h,cpp}`

- `CTFJoinServerMenu : CMenuFramework`; a `CMenuTable` over a model adapter of `tf_server_list::Model` (columns of D5, `bAllowSorting`); the tab switch,
  the filter row (today's widgets plus the mode `CMenuSpinControl`), the buttons of D12, the message boxes (no answer, version, change notice, join
  confirm, password, Add server).
- `Show`: registers the sink (D1), loads the two files, refreshes the Servers tab. `Hide`: saves the files, `CancelAll()`, clears the sink.
- The sink receives `( adr, info )` -> `Model::Found` (LAN when the refresh was `localservers` and the address is private) -> queue the handshake.
- Each `Draw` calls `CTFHandshakeQueue::Frame()`; finished handshakes update the model; D11 note.
- History and Favorites: each `favlist` entry is a row (`Found` with a minimal info) and is handshaked; D10.
- Join, Add server: D8, D9 (the `connect` command and the History append as the stock `JoinGame`).

### 3.3 mainui fork

`menus/ModHooks.{h,cpp}` (from P15ax.1): `SetServerListSink` / `ServerListSink`; `menus/ServerBrowser.cpp` `UI_AddServerToList`: forward to the sink when
one is set, else the stock path.

### 3.4 Docs

`TACTICAL_FORCE.md`: section "Join server (P15ax.6)": tabs, rows, the handshake states, filters, the texts, the files, the dev command.

## 4. Tests to define

1. New client self-test `tf_server_list_selftest` (`client/tf_server_list_selftest.cpp`, test build):
   - `Found`: a `tactical-force` info adds a Pending row; `gamedir\valve` is dropped; the same address twice is one row (updated players / ping).
   - `Handshake`: no answer removes the row and counts it in `Removed()`; accepted -> Ok with mode / version; TooNew / TooOld -> Greyed.
   - Dedupe (D4): two addresses with the same id -> the LAN one stays; two Internet rows -> the lower ping stays; different ids stay two.
   - `Passes`: "" and "All" pass every row; "Bomb defuse" passes only bomb-defuse rows and Pending rows.
   - `CheckJoin`: same answer -> Join; no answer -> NoAnswer; verdict TooNew -> NotAccepted; game play changed -> Changed; version changed -> Changed.
   - `ChangeText`: only the game play; only the version; both.
   - `VersionReason`: the two D7 texts for 2.0.0 and 0.9.0 against today's range.
   - `NormalizeAddress`: "192.168.1.20" -> "192.168.1.20:27015"; " 10.0.0.1:27016 " -> "10.0.0.1:27016"; "host.example:27015" kept; "", "   ", "1.2.3.4 5"
     -> false.
2. Evidence (test build; real-build smoke; `TF_LOADOUT_DIR` scratch; instances A (listen server) and B (client) on one machine, both with
   `TF_WINDOW_SIZE` default; `tf_dev_joinserver` on B):
   - A: listen server, Default on a `de_` map, room "P15ax evidence", password "abc", bots. B: `open`, `refresh`: `TFJOINROW ... name="P15ax evidence"
     mode="Bomb defuse" ... version=1.0.0 state=ok lan=1` (rows first show `pending`). Screenshot of the list with the columns.
   - Filter `mode Team Deathmatch`: the row is hidden; `All`: back. Sort by Mode and by Ping (the `TFJOINSTATE` order).
   - A restarted with `tf_dev_server_version 2.1.0` and `tf_dev_server_min 2.0.0`: B's row is greyed with the too-old text; `join` -> the message box
     (screenshot), nothing connects.
   - Change notice: B lists A (Bomb defuse); A runs `tf_mode tdm; changelevel <de_ map>`; B `join` -> the notice naming Team Deathmatch (screenshot);
     yes -> the password box -> joins (A's log `TFHANDSHAKE accept`).
   - Add server: `add 127.0.0.1:27999` -> "This is not a Tactical Force server (no answer)." and Favorites unchanged; `add 127.0.0.1` with A on 27015 ->
     added to Favorites with its values; `add 1.2.3.4 5` -> "Invalid address", no request in the log.
   - History: a scratch `history_servers.lst` with A's address and `127.0.0.1:27999`: tab History -> the dead entry removed from the list and the file,
     the status line "1 removed: ..."; A's entry stays.
   - No server running, network on: refresh -> "No Tactical Force servers found" (screenshot), no error box.
   - Another game's server (stock FWGS dedicated `-game valve`, if the dev install has a multiplayer map): never listed, Add server refused.
   - Real build: one refresh and one join to a real-build listen server by screenshot.

No existing test changes.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| PrimeXT | `game_shared/tf_server_list.{h,cpp}` | new (3.1) |
| PrimeXT | `menu/tf_join_server_menu.{h,cpp}` | new (3.2) |
| PrimeXT | `menu/tf_menu_entry.cpp` | `menu_tfjoinserver` opens the new screen |
| PrimeXT | `client/tf_server_list_selftest.cpp` | new (4) |
| PrimeXT | `CMakeLists.txt`, `client/CMakeLists.txt`, `TACTICAL_FORCE.md` | |
| mainui fork | `menus/ModHooks.{h,cpp}`, `menus/ServerBrowser.cpp` | 3.3 |
| hl | gitlink; `implementation-plan.md`, `evidence/` | |

## 6. Done when

Clean x64 builds (test and real); `tf_server_list_selftest` PASS; the evidence of section 4; the fork, PrimeXT and hl PRs merged and tagged.
