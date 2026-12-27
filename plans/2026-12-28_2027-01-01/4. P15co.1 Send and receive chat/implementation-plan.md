# P15co.1 Send and receive chat: implementation plan

Developer agent, 2026-12-27. The human pre-approved the intermediate gates ("I care about final result"): this plan is written and then implemented without a stop.
Design: `architecture-design.md` (D1.1 to D1.16). Branches: fork `tf/p15co1-chat` from `tf-base-392`; hl `features/p15co1-chat`.

## Changes

Fork `redplane/PrimeXT` (game/primext):

| File | Change |
|---|---|
| `game_shared/tf_chat.{h,cpp}` | new: constants, `Sanitize`, `AcceptChar`, `TeamChannelAllowed`, `Receives`, `Audience` / `NoteReaches`, `FloodGate`, `Line` + `EncodeLine` / `DecodeLine`, `FloatAlpha`, `NameColour`, `BotChatId`, `MigrateKeys`, the two refusal notes |
| `game_shared/tf_chat_bridge.{h,cpp}` | new: `State`, `EncodeState`, `DecodeState` (cvar `tf_chat_state`) |
| `game_shared/tf_chat_history.{h,cpp}` | new: ring of 100, `Floating` (newest 6 younger than 12 s) |
| `server/tf_chat_server.{h,cpp}` | new: `Say`, `BotSay`, `Note`, `SendIdentity`, `ChatIdOf`, `tf_say`, test build `tf_test_chat` |
| `server/client.cpp` | `say` / `say_team`: multiplayer -> `tf_chat_server::Say`, single-player -> the stock `Host_SayStock`; flood gate reset in `ClientPutInServer` |
| `server/gamerules/multiplay_gamerules.cpp` | `InitHUD` sends `TFChatRoster` op 0 (every map load) |
| `server/player.h` | `tf_chat::FloodGate m_tfChatFlood` |
| `server/user_messages.{h,cpp}`, `server/game.cpp`, `server/CMakeLists.txt` | `TFChat`, `TFChatRoster`, `tf_say` registration, sources |
| `client/tf_chat_client.{h,cpp}` | new: messages, `tf_chat`, `tf_chat_send`, `tf_chat_closed`, bridge cvars, identity, tick, legacy text as notes, test `tf_dev_chat`, `tf_dev_chat_script` |
| `client/hud_chat.cpp`, `client/hud.{h,cpp}` | new `CHudChat`: floating lines, text baked from the console font 1.5x (true alpha fade), fallback to the console font |
| `client/saytext.cpp` | multiplayer: legacy `SayText` / `HUD_PRINTTALK` text becomes a chat note; single-player unchanged |
| `client/input.cpp` | `IN_ReleaseAllButtons` (every button, the scoreboard, the held drop key) |
| `client/tf_map_vote_client.cpp` | the vote screen closes an open chat box first |
| `client/tf_chat_selftest.cpp`, `client/hud_spread_debug.cpp`, `client/CMakeLists.txt` | `tf_chat_selftest` (test build) |
| `menu/tf_chat_menu.cpp` | new: `CTFChatMenu`, `CTFChatField`, `menu_tfchat_ingame`, `menu_tfchat_close`, test `tf_dev_chat_menu` |
| `menu/tf_menu_hooks.cpp` | `ui_tf_keys_rev` and the one-time key change (`TFKEYS migrate`) from the frame hook |
| `game_dir/gfx/shell/kb_act.lst`, `kb_def.lst` | the Chat row (`tf_chat`), Enter = `tf_chat`, the `messagemode` rows and the y / u defaults removed |
| `CMakeLists.txt` | menu target sources |
| `TACTICAL_FORCE.md` | "In-game chat (P15co.1)" section |

hl repository: the `game/primext` gitlink bump only. FGD: no weapon is added, no FGD change. No loadout, back-weapon, ground or ballistics row (no weapon).

Deviations from the architect's design, all found while reading the code (nothing the requirement says changes):
- The key lists are the fork's own `game_dir/gfx/shell/kb_act.lst` / `kb_def.lst` (they already exist there with the mod's rows, and the build copies them to the game folder); no copy in the hl `content` folder.
- `TFChatRoster` op 0 is sent from `InitHUD` (after the client's HUD is up, as `TFMode`), not from `ClientPutInServer`, where the client had not hooked the message yet.
- The key migration reads the bindings through the menu API (the client API cannot read key to command), in the menu's frame hook, as designed.
- `tf_dev_chat_script` (test build) drives the box from the frame: a cfg cannot, its waits hold back the menu command that `tf_chat` queues.

## Test cases

- `client/tf_chat_selftest.cpp` (`tf_chat_selftest`, 60 checks): Sanitize (plain, trim, spaces only, 127 whole, 200 cut, control bytes, UTF-8, quote, trim after cut, non-Latin only), AcceptChar, TeamChannelAllowed (3 teams x 2 modes), Receives and NoteReaches (every branch), FloodGate (10 allowed, 11th refused, exactly 5.0 s, refused not counted, clock back, note gap, Reset), wire (3 kinds round trip, max sizes, over-long, small capacity, truncated, bad kind, bad team), floating lines (6, order, 12 s, capacity, null, alpha curve, ring of 100, Clear), NameColour, MigrateKeys (every row), BotChatId, state text.
- Server `tf_test_chat say | flood | receivers | note` and the log lines `TFCHAT say|refuse|note|tfsay` (who received what).
- Menu `tf_dev_chat_menu open | type | typehex | tab | send | escape | state`.
- Evidence runs (test build, `TF_LOADOUT_DIR` scratch): Team Deathmatch and bomb-defuse rounds with bots and a second client on the other team; Free For All; held key at open; Options > Controls; flood; BOT tag; `tf_say`; fade; box open while dying, round restart, kill cam and vote; single-player smoke; real-build smoke.

## Existing tests touched

None.

## Database impact, environment variables

None.

## Result (2026-12-27)

- Fork PRs: redplane/PrimeXT #405 (tag `tf-base-404`, the chat) and #406 (tag `tf-base-405`, the test build's `tf_dev_chat state` also prints the fade alpha). Branch `tf/p15co1-chat` was cut from `tf-base-392`; master had moved to `tf-base-403` meanwhile, so master was merged in before the PR (conflicts only in the CMake source lists, the self-test registration and `TACTICAL_FORCE.md`; both sides kept).
- hl PR: `features/p15co1-chat`, gitlink `game/primext` = `tf-base-405`, plus this folder (plan, evidence).
- Tests: `tf_chat_selftest` 60 passed, 0 failed (before and after the merge); evidence in `evidence/` (JPEG screenshots of every visible behaviour, `log-excerpts.txt` with the server and client log lines).
- Real build: built after the merge, listen server with `say` and `say_team` sent once, `engine.log` passes `logcheck --quiet`, no Host_Error.
- Not shown on a screenshot: a real kill-cam replay behind the open box (the test kill-cam is skipped in these runs); the box is shown to stay open and usable after the death and across a round restart (log in `log-excerpts.txt`).
