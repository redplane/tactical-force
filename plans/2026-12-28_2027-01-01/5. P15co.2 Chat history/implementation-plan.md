# P15co.2 Chat history: implementation plan

Developer agent, 2026-12-27. The human pre-approved the intermediate gates ("I care about final result"): this plan is written and then implemented without a stop.
Design: `architecture-design.md` (D2.1 to D2.7). Branches: fork `tf/p15co2-chat-history` from `tf-base-405`; hl `features/p15co2-chat-history`.

## Changes

Fork `redplane/PrimeXT` (game/primext):

| File | Change |
|---|---|
| `game_shared/tf_chat_history.{h,cpp}` | `Filter`, `Shows`, `View`, `ScrollView` (offset from the bottom, `Added`, `Wheel`, `SetOffset`, `Thumb`, `DragTo`), `TextColumnWidth`, `WrapRows` |
| `game_shared/tf_chat_bridge.{h,cpp}` | `Record`, `EncodeHistory`, `DecodeHistory` (cvar `tf_chat_history`) |
| `client/tf_chat_client.cpp` | `tf_chat_filter`, the filter per connection (reset with the identity), `tf_chat_history` published while the box is open (on open, on a new line, on a filter change; the history is written before the state so the menu never sees a new seq with an old history), the 101st-line drop log, `tf_dev_chat fill <n> [team]` |
| `menu/tf_chat_menu.cpp` | the history panel: `History` label, All / Team only buttons, `CTFChatHistoryView` (time column, wrapped text, name colours, BOT / (TEAM) tags, italic grey-green notes, wheel, scroll bar), `tf_dev_chat_menu filter|scroll|history` |
| `CMakeLists.txt` | `tf_chat_history.cpp` joins the menu sources |
| `client/tf_chat_selftest.cpp` | `TestHistoryRing`, `TestFilter`, `TestHistoryBridge`, `TestScrollView`, `TestWrapRows` |
| `TACTICAL_FORCE.md` | the history (100 lines per map, time column, filter, scrolling) |

hl repository: the `game/primext` gitlink bump, this folder (plan, evidence). No weapon: no FGD, loadout, back-weapon, ground or ballistics row. No new environment variable, no database.

Choices (the human may overrule):
- The Team only button stays enabled in Free For All, classic and as a spectator: it shows the empty list with the hint "No team messages" (the acceptance criterion says "an empty list, not an error"; the mock-up greys the button there).
- A note and an Everyone line are hidden under Team only; the list is top-aligned when it holds fewer rows than fit (as the mock-up), newest at the bottom.

## Test cases

- `tf_chat_selftest` (test build): history ring (100 kept in order, 101st drops the oldest, Clear), filter (All, Team only incl. bots, notes hidden, empty in no-team games, caps), history bridge (round trip of 100 mixed records, size, tab / newline cleaned, malformed records skipped, empty), scroll view (open, follow at the bottom, stay in place when scrolled up, clamp, wheel, filter change, short list, shrinking totals, scroll bar thumb and drag), wrap (short, long at word boundaries, exact fit, 127-letter word, capacity, bad arguments, text column width without the time column).
- Menu `tf_dev_chat_menu filter|scroll|history`, client `tf_dev_chat fill`, and the log lines `TFCHATMENU filter=`, `TFCHAT client filter=`, `TFCHAT client history drop`.
- Evidence runs (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900): see `evidence/`.

## Existing tests touched

None.

## Result (2026-12-27)

- Fork PR: redplane/PrimeXT #408 (branch `tf/p15co2-chat-history` from `tf-base-405`; master had moved to `tf-base-406` (P15cn.2), merged in before the PR, no conflict), merged, tag `tf-base-407`.
- hl PR: `features/p15co2-chat-history`, gitlink `game/primext` = `tf-base-407`, plus this folder (plan, evidence).
- Tests: `tf_chat_selftest` 101 passed, 0 failed (60 of P15co.1 + 41 new), before and after the merge of master.
- Evidence in `evidence/` (JPEG screenshots, `log-excerpts.txt`): history open with times, BOT tags, (TEAM) marks and notes; Team only; box closed (floating lines only); the enemy client's history without the host's team line; fill 120 -> 100 kept; scrolled up 10 rows and 3 lines arrive (same first row, offset 10 -> 15); back at the bottom the view follows; wheel; a 120-character line wrapping clear of the time column; Free For All Team only -> "No team messages"; map change on the listen host -> empty history, filter kept; reconnect -> empty history, filter back to All, new identity; single-player: the Chat key does nothing.
- Real build: built after the merge, listen server with `say` / `say_team`, `logcheck engine --quiet` OK, no Host_Error.
- Found and fixed on the way: the engine gives a listen host a new user id at every map change (he reconnects to his own server), which restarted his per-connection chat state (filter, channel; the mutes of P15co.3 too). The listen host now has chat id 1 for good (`tf_chat_server::ChatIdOf`).
- Not shown by script (no mouse in the unattended runs): a real mouse wheel and a mouse drag of the scroll bar; the dev commands `tf_dev_chat_menu wheel` / `scroll` drive the same handlers (`KeyDown( K_MWHEELUP )`, `ScrollView::SetOffset`) and the thumb math is covered by the self-test.
