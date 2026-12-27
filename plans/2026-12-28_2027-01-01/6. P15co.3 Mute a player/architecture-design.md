# P15co.3: Mute a player: architecture design

- **Task:** `6. P15co.3 Mute a player`, feature F6 (P15co.3); goal decisions 2, 3 and Q11.
- **Depends on:** `5. P15co.2 Chat history` (the history view, the panel, the bridge), hence P15co.1 (chat ids, `TFChatRoster`, identity).
- **Branches:** fork `tf/p15co3-chat-mute` from the `tf-base-N` that contains P15co.2; hl `features/p15co3-chat-mute`.
- **Status: ready** (after P15co.2). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

A player can mute anyone else (bots too) from the players list, by clicking a name in the history, or with `/mute <name>` / `/unmute <name>`;
the muted player's past and future lines (and his server notes) disappear for the muter only, nobody else is told, and the mute ends when the
muter leaves the server, follows a name change, and does not apply to a new connection of the muted player.

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Mute is a client-side filter.** The server keeps sending every line as before (P15co.1), so nothing changes for the muted player or anyone else, and unmuting shows the kept lines again (within the 100). The muter's client holds `tf_chat_mute::MuteSet` (a set of chat ids). |
| D3.2 | **Identity.** A mute is keyed by the sender's chat id (P15co.1 D1.10): a human's engine user id (unchanged through a name change and a level change, new on every new connection), a bot's id from its name. So: a name change keeps the mute; a muted human who leaves and joins again comes back with a new id (not muted) while his old lines keep the old id and stay hidden; a muted bot re-created by the quota on the next map with its name stays muted (Q-D). The set is cleared when the muter's identity changes (P15co.1 D1.8: a new connection or another server). Never saved. |
| D3.3 | **Roster.** The server fills `TFChatRoster`: op 0 (full: session, your slot, your chat id, then one entry per connected player: slot, chat id, flags bit0 bot) to a client at `ClientPutInServer` and after a level change; op 1 (put: one entry) to every human when a player enters the game (`ClientPutInServer`) and when a bot is added; op 2 (remove: slot) to every human in `ClientDisconnect`. The client keeps `slot -> { chatId, bot }`; the name and the team are read live (`GetPlayerInfo`, `g_PlayerExtraInfo[slot].teamname`), so a renamed player shows his new name. `TFCHAT roster op=<full|put|remove> slot=<n> chatid=<id>` at `at_aiconsole`. |
| D3.4 | **Hidden everywhere.** `tf_chat_history::View` and `Floating` take the mute set: an entry whose `chatId` is muted is skipped (player lines and, from P15co.4, notes whose subject is muted). The tick of P15co.1 does not play for a muted sender. A note with subject 0 (a server note about nobody, a local confirmation) is never hidden. |
| D3.5 | **Players and mute panel.** A button "Players and mute (<n> muted)" in the box toggles a panel beside the history (mock-up: 300 px wide to the right): one row per connected player from the roster, sorted by team then name: the name in his team colour, `BOT` tag, "(you)" for himself with no button, else "Mute" or "Muted" (a toggle). `<n>` = muted players among the connected ones. Bridge: cvar `tf_chat_roster` = `tf_chat_bridge::EncodeRoster`: `"<slot>\t<chatId>\t<flags>\t<teamId>\t<relation>\t<muted>\t<name>\n"` per player (relation: 0 player, 1 teammate, 2 enemy, 3 you), republished while open on every roster, team, name (checked twice a second while open) or mute change. Clicks run `tf_chat_mute <chatId>` / `tf_chat_unmute <chatId>`. |
| D3.6 | **Click a name in the history.** A click on a line's name (player lines only, not his own, not notes) shows a bar above the input: the name in its colour, "teammate" / "enemy" / "player" (relation from the roster by chat id; a player who left: "left the game"), "bot" for a bot, a red "Mute" (or "Unmute") and "Cancel". Mute / Unmute run the same commands; the bar closes after the choice or Cancel. Lines of a muted player are not in the view, so the bar shows Unmute only when the clicked player was muted by another way while the bar was open. |
| D3.7 | **Slash commands** (client, `tf_chat_send` before anything is sent): pure `tf_chat_mute::ParseCommand( text )`: `/mute <name>`, `/unmute <name>` (the command word letter case ignored, the rest is the name, spaces trimmed); `/mute` or `/unmute` with no name -> usage; any other `/word` -> unknown. Nothing of a slash text is ever sent to the server. Name match `tf_chat_mute::Resolve( query, roster, ownSlot )` over the connected players, letter case ignored: an exact name wins; else a unique name containing the query; several -> ambiguous; none -> not found; the muter himself -> self. |
| D3.8 | **Notes to the muter only** (local client notes, kind Note, subject 0, added to his history, never sent): "You muted <name>. Their messages are hidden." / "<name> is no longer muted." / "No player named <query>." / "More than one player matches <query>: type more of the name." / "Usage: /mute <name> or /unmute <name>" / "You cannot mute yourself." / "<name> is already muted." / "<name> is not muted." / "Unknown command: /<word>". Texts final after the human approves the screenshot. Log `TFCHAT client mute op=<mute|unmute> chatid=<id> result=<ok|already|not-muted|not-found|ambiguous|self>`. |
| D3.9 | **New players are never muted**: a new connection has a new chat id that is not in the set, even after "mute everyone". |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| User message | `TFChatRoster` | changed | entries filled; ops 1 (put) and 2 (remove) added |
| Client commands | `tf_chat_mute <chatId>`, `tf_chat_unmute <chatId>` | new | D3.5, D3.6 |
| Client cvar | `tf_chat_roster` | new (not archived) | D3.5 |
| Client cvar | `tf_chat_state` | changed | `mutedCount` used |
| Chat input | `/mute <name>`, `/unmute <name>`, other `/word` | new (client only) | D3.7 |
| Logs | `TFCHAT roster`, `TFCHAT client mute` | new | |

## Environment variables

None.

## Tests to define

All in the test build.

- `client/tf_chat_selftest.cpp`, new functions:
  - `TestMuteSet()`: mute, already muted, unmute, not muted, `Clear`; count among a given roster.
  - `TestParseCommand()`: `/mute Ox`, `/MUTE ox ` (trimmed), `/unmute Ox`, `/mute` (usage), `/mute   ` (usage), `/kick Ox` (unknown),
    `/` alone (unknown), a text not starting with `/` (none).
  - `TestResolve()`: exact case-insensitive wins over a longer name containing it ("Ox" vs "Oxford"); a unique substring; two matches ->
    ambiguous; none -> not found; the muter's own name -> self; a name of a player who left is not found.
  - `TestHiddenByMute()`: `View` and `Floating` skip a muted sender's lines and notes whose subject is muted, keep notes with subject 0;
    unmute -> the kept lines come back in order; a reconnected player (new id) is shown while his old lines stay hidden.
  - `TestRosterBridge()`: `EncodeRoster` / `DecodeRoster` round trip (bot, you, teammate, enemy, muted); malformed rows skipped.
  - `TestRosterWire()`: the `TFChatRoster` ops 0 / 1 / 2 encode and decode; a truncated buffer and an unknown op are refused.
- Menu `tf_dev_chat_menu`: `players` (toggle the panel and print `TFCHATMENUPLAYERS muted=<n> rows=<name[bot,you,muted,relation]>|...`),
  `mute <slot>`, `clickname <line>` (prints the bar: name, relation, bot, action), `bar <mute|cancel>`.
- Server `tf_test_chat`: `rename <slot> <name>` (test build: renames a bot to prove the mute survives a name change).

### Existing tests that must change

None.

## Files to create / change (fork `redplane/PrimeXT`)

| File | Change |
|---|---|
| `game_shared/tf_chat_mute.{h,cpp}` | new: `MuteSet`, `ParseCommand`, `Resolve`, note texts |
| `game_shared/tf_chat.{h,cpp}` | `RosterOp`, `RosterEntry`, `EncodeRoster` / `DecodeRoster` (the wire) |
| `game_shared/tf_chat_bridge.{h,cpp}` | `RosterRow`, `EncodeRoster` / `DecodeRoster` (the cvar text) |
| `game_shared/tf_chat_history.{h,cpp}` | `View` / `Floating` take the mute set |
| `server/tf_chat_server.{h,cpp}`, `server/client.cpp`, `server/bot/tf_bot_manager.cpp` | roster ops 0 / 1 / 2 at put-in-server, bot add, disconnect; `tf_test_chat rename` |
| `client/tf_chat_client.{h,cpp}` | the roster, the mute set per connection, the commands, the slash commands, the local notes, the tick filter, the `tf_chat_roster` publish |
| `client/tf_chat_selftest.cpp` | new cases |
| `menu/tf_chat_menu.{h,cpp}` | the players panel, the name click and its bar, dev sub-commands |
| `TACTICAL_FORCE.md` | mute: client-side, identity rules, three ways, notes |

## Contract

```cpp
namespace tf_chat_mute {
class MuteSet { public: bool Add( unsigned id ); bool Remove( unsigned id ); bool Has( unsigned id ) const; void Clear(); int CountAmong( const unsigned *ids, int n ) const; };
enum class Command : unsigned char { None, Mute, Unmute, Usage, Unknown };
struct Parsed { Command cmd; std::string name; std::string word; };
Parsed ParseCommand( const char *text );
struct Candidate { int slot; unsigned chatId; std::string name; };
enum class Match : unsigned char { Found, NotFound, Ambiguous, Self, Empty };
Match Resolve( const char *query, const std::vector<Candidate> &roster, int ownSlot, int &foundIndex );
std::string MutedText( const char *name ); std::string UnmutedText( const char *name );   // ... one per D3.8 note
}
namespace tf_chat {
enum class RosterOp : unsigned char { Full = 0, Put = 1, Remove = 2 };
struct RosterEntry { int slot; unsigned chatId; bool bot; };
struct RosterMsg { RosterOp op; unsigned session; int yourSlot; unsigned yourChatId; std::vector<RosterEntry> entries; };
int EncodeRoster( const RosterMsg &m, unsigned char *buf, int cap );  bool DecodeRoster( const unsigned char *buf, int len, RosterMsg &out );
}
namespace tf_chat_history {   // changed
int View( const History &h, Filter f, const tf_chat_mute::MuteSet &m, const Entry **out, int cap );
int Floating( const History &h, float now, const tf_chat_mute::MuteSet &m, const Entry **out, int cap );
}
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, listen host, bots, a second client.

1. `tf_chat_selftest`: 0 failed.
2. Players panel: rows with colours, BOT tags, "(you)", the muted count (screenshot); mute a bot -> its old lines vanish from the history and
   its new lines (`tf_test_chat say`) neither float nor tick (log); the bot / the second client's log shows they were still sent (`TFCHAT say
   ... slots=` includes the muter) and nothing else changed.
3. Click a name in the history -> bar with "enemy, bot" and Mute / Cancel (screenshot).
4. `/mute ox` (letter case), `/unmute Ox`, `/mute` (usage), `/mute nobody`, `/mute O` with two O-names (ambiguous), `/mute <own name>`,
   `/kick x` (unknown): each note to the muter only; the server log shows no `TFCHAT say` for any of them.
5. `tf_test_chat rename <bot> Newname` -> still muted. The host mutes the second client, then the second client disconnects and connects again ->
   he is not muted any more for the host, his old lines stay hidden. The muter reconnects -> no mutes. A map change -> the muted bot (same name) still muted.
6. Single-player: Enter does nothing. Real-build smoke run.

## Done when

The self-tests pass, the evidence matches and the human approved the panel, bar and notes on screenshots, both builds succeed,
`TACTICAL_FORCE.md` updated; fork PR merged and tagged, hl gitlink PR merged.
