# P15co.3 Mute a player: implementation plan

Developer agent, 2026-12-27. The human pre-approved the intermediate gates ("I care about final result"): this plan is written and then implemented without a stop.
Design: `architecture-design.md` (D3.1 to D3.9). Branches: fork `tf/p15co3-chat-mute` from the `tf-base-N` that contains P15co.2; hl `features/p15co3-chat-mute`.

## Changes

Fork `redplane/PrimeXT` (game/primext):

| File | Change |
|---|---|
| `game_shared/tf_chat_mute.{h,cpp}` | new: `MuteSet`, `ParseCommand`, `Resolve`, the grey-green note texts |
| `game_shared/tf_chat.{h,cpp}` | `RosterOp`, `RosterEntry`, `RosterMsg`, `EncodeRoster` / `DecodeRoster` (the `TFChatRoster` wire: identity op 0, put op 1, remove op 2) |
| `game_shared/tf_chat_bridge.{h,cpp}` | `RosterRow`, `EncodeRoster` / `DecodeRoster` (cvar `tf_chat_roster`) |
| `game_shared/tf_chat_history.{h,cpp}` | mute-aware `Shows`, `Muted`, `View` and `History::Floating` overloads (the old signatures stay: no existing test changes) |
| `server/tf_chat_server.{h,cpp}` | roster: `SendIdentity` sends op 0 then every connected player as op 1; `OnPutInServer` / `OnDisconnect` broadcast op 1 / op 2 to the other humans |
| `server/client.cpp` | the two hooks in `ClientPutInServer` and `ClientDisconnect` (before the game-over return) |
| `client/tf_chat_client.{h,cpp}` | the roster, the mute set per connection (cleared with the identity), `tf_chat_mute` / `tf_chat_unmute`, the slash commands, the local notes, no tick for a muted sender, `tf_chat_roster` published while open, `mutedCount` in the state, `Floating` wrapper, `tf_dev_chat roster` |
| `client/hud_chat.cpp` | the floating lines come from the mute-aware `tf_chat_client::Floating` |
| `menu/tf_chat_menu.cpp` | the "Players and mute" button and panel (`CTFChatPlayersView`), the name click and its bar, dev sub-commands `players`, `mute`, `clickname`, `bar` |
| `CMakeLists.txt`, `client/CMakeLists.txt` | `tf_chat_mute.cpp` joins the menu and client sources |
| `client/tf_chat_selftest.cpp` | `TestMuteSet`, `TestParseCommand`, `TestResolve`, `TestHiddenByMute`, `TestRosterBridge`, `TestRosterWire` |
| `TACTICAL_FORCE.md` | mute: client-side, identity rules, three ways, notes |

hl repository: the `game/primext` gitlink bump and this folder. No weapon (no FGD, loadout, back-weapon, ground or ballistics row), no new environment variable, no database.

Deviations from the architect's design (the requirement does not change):
- `TFChatRoster` op 0 carries no entries: a user message holds 192 bytes, so a full roster of 32 players does not fit; the players follow as op 1 messages of at most 24 entries.
- The test server command `tf_test_chat rename` is not added: a bot's chat id is the hash of its name, so renaming a bot would change its id by definition; the name-change case is proved with a human client (`name <new>` on the second client) whose chat id is the engine user id.
- The listen host gets the constant chat id 1 (`ChatIdOf`): the engine gives him a new user id at every map change, which would have cleared his mutes (and his filter) at every level. Found in the P15co.2 evidence run.
- The Team only / mute panels do not need the history to be re-sent: the mute set filters the view the client writes (`View` with the mute set), republished on every mute change.

## Test cases

`tf_chat_selftest`: mute set (add, again, id 0, remove, not muted, CountAmong, Clear), parse (`/mute Ox`, letter case and trim, `/unmute`, name with a space, usage, unknown, lone slash, ordinary chat, `/mutex`), resolve (exact over contained, unique part, ambiguous, not found, self, empty, twins, left player, texts), hidden by mute (view, filter combined, unmute order, new chat id shown, floating skip, old and null), roster bridge (round trip, tab cleaned, malformed skipped, empty), roster wire (ops 0 / 1 / 2, full chunk, size limit, over a chunk, small and null buffer, truncated, unknown op).
Evidence runs: see `evidence/`.

## Existing tests touched

None.

## Result (2026-12-27)

- Fork PR: redplane/PrimeXT #410 (branch `tf/p15co3-chat-mute`, master `tf-base-407` merged in), tag `tf-base-408`. hl PR: `features/p15co3-chat-mute`, gitlink = `tf-base-408`.
- Tests: `tf_chat_selftest` 149 passed, 0 failed (101 + 48 new). Single-player smoke: Chat key does nothing. Real build: `logcheck engine --quiet` OK, no Host_Error.
- Evidence (`evidence/`): players panel, a bot muted from the panel (its old lines vanish, new ones do not float or tick: `tick=0`; the server log still lists the muter in `slots=`), name-click bar (enemy), slash notes (not found, usage, self, unknown), `/mute zed` matching the renamed `Zedd` (name change keeps the mute), `/unmute ZED` brings the lines back, the muter's reconnect clears mutes, the reconnecting player gets a new chat id.
- Not shown on a screenshot: the "More than one player matches" note (bot names are random; pinned by `TestResolve`); a real mouse click on a Mute button (the dev command runs the same `MuteSlot` path the click calls); a mute surviving a map change of a bot with the same name (the id is the hash of the name, `BotChatId`, pinned by P15co.1 tests).
- Runs of a second client died now and then with a silent exit code 1 when other agents' tools were active on this machine; those runs were repeated, none is used as evidence.
