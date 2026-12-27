# P15co.2: Chat history: architecture design

- **Task:** `5. P15co.2 Chat history`, feature F5 (P15co.2).
- **Depends on:** `4. P15co.1 Send and receive chat` (the `History` ring, `TFChat`, the box, the bridge cvars, the connection identity).
- **Branches:** fork `tf/p15co2-chat-history` from the `tf-base-N` that contains P15co.1; hl `features/p15co2-chat-history`.
- **Status: ready** (after P15co.1). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

While the chat box is open it shows the lines this player received on the current map (the last 100), with the time each arrived, scrollable,
filtered All or Team only; closed, only the 6 floating lines of P15co.1 show.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **What is kept.** The client's `tf_chat_history::History` (P15co.1) is the only store: every `TFChat` line and note this client was sent, plus the client's own local notes (P15co.3). The server never sends a line to a reader who may not read it (P15co.1 D1.9), so the history can never hold an enemy's team line. 100 entries; the 101st drops the oldest (`TFCHAT client history drop seq=<n>` at developer 2). Cleared at every `VidInit` (each map change and each connection): "the history of the current map". |
| D2.2 | **Time column.** The local wall clock when the line arrived, "HH:MM" (`localtime`, the mock-up's `pad(hours):pad(minutes)`), stored in the entry by P15co.1 (`Entry::clock`). |
| D2.3 | **Filter.** `tf_chat_history::Filter { All = 0, TeamOnly = 1 }`; `Shows( entry, filter )`: All -> every entry; Team only -> player lines with the team flag (his own team lines included, they carry the flag); notes and Everyone lines hidden. In Free For All, classic, or as a spectator no line carries the team flag, so Team only shows an empty list (a one-line hint "No team messages" in the box, not an error). The filter belongs to the connection: kept through map changes, reset with the identity (P15co.1 D1.8). The menu's All / Team only buttons send `tf_chat_filter <all|team>`; the client stores it and republishes. |
| D2.4 | **Bridge.** The client publishes the history to the menu only while the box is open (`tf_chat_open` 1) and once when it opens: cvar `tf_chat_history` = `tf_chat_bridge::EncodeHistory( view )`, where `view` = the entries `Shows` (and, from P15co.3, not muted) in order, oldest first. One record per line `"<seq>\t<clock>\t<kind>\t<flags>\t<teamId>\t<chatId>\t<senderSlot>\t<name>\t<text>\n"`; names have tab, newline and bytes below 32 replaced by a space (texts are already Latin 32..126). At most 100 x ~200 = ~20 KB (a cvar holds any length; written only on a change while open). `tf_chat_state.seq` is bumped after every write so the menu rebuilds once. |
| D2.5 | **The history panel** in `CTFChatMenu` (above the input row, mock-up: "History" label, All / Team only buttons, a 280 px high list in 1600 x 900): a custom list item `CTFChatHistoryView` (a `CMenuBaseItem` subclass drawing the decoded records with the menu font): the time column in grey 143 150 161 (fixed width, the text never overlaps it), `(TEAM)` grey, the name in `NameColour` (P15co.1), the `BOT` tag, the text wrapped inside the column at word boundaries (a word longer than the column breaks at the edge); notes grey-green (italic only if the font allows, Q-C). Newest at the bottom. |
| D2.6 | **Scrolling.** Mouse wheel (3 rows per notch) and a scroll bar (drag and click) over the wrapped rows. Pure `tf_chat_history::ScrollView`: `offset` = rows scrolled up from the bottom (0 = at the bottom). Opening sets 0 (newest visible). When rows are added: at the bottom (offset 0) the view follows the new line; scrolled up, `offset += addedRows` so the same lines stay in place (no jump). Clamp 0..max( 0, total - visible ). A filter change goes back to the bottom. |
| D2.7 | **Closed box.** Nothing of the history is drawn (the menu screen is hidden); `CHudChat` draws the floating lines of P15co.1 again. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Client command | `tf_chat_filter <all|team>` | new | D2.3 |
| Client cvar | `tf_chat_history` | new (not archived) | D2.4 |
| Client cvar | `tf_chat_state` | changed | the `filter` field now used |
| Logs | `TFCHATMENU filter=<all|team>`, `TFCHAT client history drop` | new | |

## Environment variables

None.

## Tests to define

All in the test build.

- `client/tf_chat_selftest.cpp`, new functions:
  - `TestHistoryRing()`: 100 kept in order; the 101st drops the first; `Clear` empties; seq numbers rise.
  - `TestFilter()`: All shows lines, team lines and notes; Team only shows only team-flagged player lines (bot team lines too), hides notes
    and Everyone lines; an all-Everyone history under Team only is empty.
  - `TestHistoryBridge()`: `EncodeHistory` / `DecodeHistory` round trip of 100 mixed records (every field); a name with a tab and a newline
    comes back with spaces; a malformed record is skipped, the others decode; an empty view encodes to an empty string.
  - `TestScrollView()`: open -> 0; add at the bottom keeps 0; scrolled up 5 rows + 3 added -> 8; clamp at the top; wheel up / down; filter
    change -> 0; total smaller than visible -> 0 always.
  - `TestWrapRows()` (pure `tf_chat_history::WrapRows( textWidthFn, text, width )`): a short line 1 row; a long line several rows at word
    boundaries; one 127-letter word breaks at the edge; the time column width never counted into the text width.
- Menu `tf_dev_chat_menu`: new sub-commands `filter <all|team>`, `scroll <rows>`, `history` (prints the decoded view and the scroll offset:
  `TFCHATMENUHISTORY count=<n> offset=<n> atBottom=<0|1> first="<..>" last="<..>"`).
- Client `tf_dev_chat`: new sub-command `fill <n> [team]` (test build: adds n local test lines, every 5th a team line and a note, to fill
  the history without a crowd; never sent to the server).

### Existing tests that must change

None.

## Files to create / change (fork `redplane/PrimeXT`)

| File | Change |
|---|---|
| `game_shared/tf_chat_history.{h,cpp}` | `Filter`, `Shows`, `View`, `ScrollView`, `WrapRows` |
| `game_shared/tf_chat_bridge.{h,cpp}` | `Record`, `EncodeHistory`, `DecodeHistory` |
| `client/tf_chat_client.{h,cpp}` | `tf_chat_filter`, the filter per connection, the `tf_chat_history` publish while open, `tf_dev_chat fill` |
| `client/tf_chat_selftest.cpp` | new cases |
| `menu/tf_chat_menu.{h,cpp}` | the history panel, `CTFChatHistoryView`, All / Team only, wheel and scroll bar, dev sub-commands |
| `TACTICAL_FORCE.md` | the history (100 lines per map, time column, filter, scrolling) |

## Contract

```cpp
namespace tf_chat_history {
enum class Filter : unsigned char { All = 0, TeamOnly = 1 };
bool Shows( const Entry &e, Filter f );
// P15co.3 adds a mute-set parameter; the view is oldest first
int View( const History &h, Filter f, const Entry **out, int cap );
struct ScrollView { int offset = 0; int total = 0; int visible = 0;
  void Open(); void Added( int rows ); void Wheel( int notches ); void SetTotals( int total, int visible ); bool AtBottom() const; };
// rows of `text` wrapped to `width` pixels; widthOf( const char *s, int n ) measures n characters
int WrapRows( int ( *widthOf )( const char *, int, void * ), void *ctx, const char *text, int width, int *breaks, int cap );
}
namespace tf_chat_bridge {
struct Record { int seq; char clock[6]; tf_chat::LineKind kind; bool team, bot; int teamId; unsigned chatId; int senderSlot; std::string name, text; };
std::string EncodeHistory( const tf_chat_history::Entry *const *view, int n );
int DecodeHistory( const char *text, std::vector<Record> &out );   // records decoded; malformed ones skipped
}
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, listen host with bots and a second client.

1. `tf_chat_selftest`: 0 failed.
2. A Team Deathmatch round with chat from both clients and `tf_test_chat say` bot lines: open the box -> history with times, BOT tags,
   `(TEAM)` marks and notes, newest at the bottom (screenshot, compare with the mock-up).
3. `tf_dev_chat fill 120` -> 100 kept (`history count=100`), the oldest dropped; scroll up 10 rows, then a new line arrives -> the view does
   not move (`atBottom=0`, same `first`); scroll to the bottom -> follows new lines (screenshots).
4. Team only -> only team lines; in Free For All and as a spectator -> empty list with the hint (screenshots); the second client (enemy) never
   has the host's team lines in its history (`tf_dev_chat_menu history` on both).
5. A 127-character line wraps and never covers the time column (screenshot).
6. Map change (`changelevel`) -> history empty; filter kept; reconnect -> history empty, filter reset.
7. Box closed -> only the floating lines. Single-player: Enter does nothing. Real-build smoke run.

## Done when

The self-tests pass, the evidence matches and the human approved the history look on screenshots, both builds succeed, `TACTICAL_FORCE.md`
updated; fork PR merged and tagged, hl gitlink PR merged.
