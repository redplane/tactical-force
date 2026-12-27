# P15co.1: Send and receive chat: architecture design

- **Task:** `4. P15co.1 Send and receive chat`, feature F4 (P15co.1); goal P15co decisions 1, 4, 5 and Q1, Q2, Q8, Q12.
- **Depends on:** none. Tasks 5 (P15co.2) and 8 (P15co.5) build on this one.
- **Branches:** fork `tf/p15co1-chat` from the latest `tf-base-N`; hl `features/p15co1-chat` (gitlink bump + the two key list files + docs).
- **Status: ready.** One requirement-level point goes back to the human (Q-A, dedicated `say`); nothing else waits for it. No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code. Sprint overview: `architecture.md` section "P15co".

## Goal

In a multiplayer game Enter opens our own chat box (a menu screen over the running game); the player picks Everyone or Teammates, types up to
127 Latin characters and sends; the server picks the receivers (never an enemy for a team line), refuses more than 10 lines in 5 s, and every
receiver sees the line floating bottom-left in the sender's team colour for 12 s with a quiet tick.

## Findings that shape the design

See `architecture.md` P15co section 1. In short: the stock `Host_Say` / `SayText` / `CHudSayText` path stays for single-player only; the
menu DLL reads client cvars (as the vote and loadout screens do); key-up events go to the menu while it is open, so the client releases its
own buttons when it opens the box; mainui reads the mod's own `gfx/shell/kb_act.lst` / `kb_def.lst` before Half-Life's.

## Decisions

| # | Decision |
|---|---|
| D1.1 | **Multiplayer only.** Client: `tf_chat` returns at once when `gEngfuncs.GetMaxClients() <= 1` or the client is not in a game (`TFCHAT client open refused why=singleplayer|not-in-game`, `Con_DPrintf`). Server: `say` / `say_team` in single-player keep the stock `Host_Say` (renamed `Host_SayStock`, unchanged, including `CHAT_INTERVAL` for SP only, see D1.9). `CHudSayText` keeps drawing in single-player exactly as today. |
| D1.2 | **Keys.** The hl repo ships `content/tactical-force/gfx/shell/kb_act.lst` (our own list: Half-Life's actions, the two `messagemode` rows removed, a row `"tf_chat" "Chat"` in the Communication group) and `kb_def.lst` (Half-Life's defaults with `ENTER` = `tf_chat` and no `y` / `u` rows), so Options > Controls has a rebindable Chat row and "Use defaults" gives Enter to the chat. **Existing configs** are changed once by the menu DLL (`tf_menu_hooks.cpp`, the frame hook, first frame after `config.cfg` ran) while the archived menu cvar `ui_tf_keys_rev` < 1: the pure rule `tf_chat::MigrateKeys` decides from the current bindings: Enter bound to `+attack` or unbound -> `tf_chat` (unless another key already holds `tf_chat`); `y` bound to `messagemode` -> unbound; `u` bound to `messagemode2` -> unbound; any other binding is left as the player chose it. Then `ui_tf_keys_rev 1` (saved), one `TFKEYS migrate enter=<kept|chat> y=<kept|unbound> u=<kept|unbound>` line. A player who later binds Enter to `+attack` again keeps it. |
| D1.3 | **Open.** `tf_chat` (client command): refused (D1.1); else `IN_ReleaseAllButtons( "chat" )` (new in `client/input.cpp`: every `kbutton_t` and `+tfdrop` released as if its key went up, so no move, shot or scoreboard stays held), writes `tf_chat_state` (D1.7), sets `tf_chat_open 1` and runs `menu_tfchat_ingame`. Opening while the console, the Esc menu or the vote screen is up cannot happen: the key goes to them, not to the binding (after Esc hides the vote screen the chat opens normally: "gg" during the intermission is allowed). |
| D1.4 | **The box** is `CTFChatMenu` (`menu/tf_chat_menu.{h,cpp}`, `ADD_MENU( menu_tfchat_ingame, ... )`), a `CMenuFramework` like `CTFVoteMenu`: `ui_renderworld 1` while shown (the game and the HUD stay drawn and the round goes on), the mouse cursor free, laid out bottom-left over the floating lines area (mock-up: 640 x ~400 of 1600 x 900, the TF virtual 1024 x 768 grid). Widgets in this task: the "To: Everyone / To: Teammates" button, the text field (`CTFChatField : CMenuField`, `iMaxLength` 127, `Char` override drops every character `tf_chat::AcceptChar` refuses, so pasted or typed non-Latin text never appears), the counter "n/127", the help line ("Enter send - Tab switch Everyone / Teammates - Esc close - max 10 messages in 5 s"). History, filter and players come in P15co.2 / P15co.3. |
| D1.5 | **Keys in the box.** `KeyDown`: Esc -> close, nothing sent; Tab -> toggle the channel (refused, with the menu's buzz sound, when Teammates is greyed); Enter / keypad Enter -> send: the field text goes into the client cvar `tf_chat_input` with `CvarSetString` (never on a command line), then `ClientCmd( "tf_chat_send <0|1>\n" )`, the field is cleared and the box closes; a blank text just closes. Every other key goes to the field. On close (any way) the menu sets `tf_chat_open 0` and runs `tf_chat_closed <channel>`. Because the box acts on key-down and Enter's binding (`tf_chat`) has no `-` half, the Enter that sends never reaches the game as a shot. |
| D1.6 | **Channel.** Teammates is allowed only when `tf_chat::TeamChannelAllowed( modeHasTeams, ownTeam )`: the mode has teams (`tf_game_mode::HasTeams( gHUD.m_tfMode )`) and the reader is on Rebel / Special Force (Zombie / Human included); Free For All, classic, a spectator or a player with no team: greyed, Everyone forced. The box opens on the channel selected when it last closed on this connection (Q-H), Everyone the first time and whenever Teammates is not allowed now; the client resets it on a new connection (D1.8). |
| D1.7 | **Bridge cvars (client, not archived, registered by the client):** `tf_chat_open` (0/1, the menu writes it), `tf_chat_input` (the text the menu hands over), `tf_chat_state` = `tf_chat_bridge::EncodeState`: `"<seq> <channel> <teamAllowed> <filter> <mutedCount> <ownChatId>"` (filter and muted count are 0 until P15co.2 / P15co.3). The menu polls `tf_chat_state` in `Draw` and rebuilds when `seq` changes (the vote screen's pattern). |
| D1.8 | **Connection identity.** The server sends `TFChatRoster` op 0 (full) to a client in `ClientPutInServer` and after every level change (D1.10): a session id (random 32-bit, made once per server DLL load) and the receiver's own slot and chat id. The client resets the per-connection state (the channel; P15co.2 the filter; P15co.3 the mutes) when `(session, own chat id)` differs from the last one, i.e. on a new connection or another server, never on a map change of the same connection. The roster entries are filled in P15co.3; this task sends op 0 with zero entries. |
| D1.9 | **Server: say.** `ClientCommand` `say` / `say_team` in multiplayer -> `tf_chat_server::Say( pl, channel, CMD_ARGS(), "client" )` (outer quotes stripped as before). `Say`: (1) `tf_chat::Sanitize` (drop every byte outside 32..126, `"` -> `'`, trim both ends, cut at 127); empty -> drop, `TFCHAT refuse ... why=empty`. (2) Team channel and `!TeamChannelAllowed( HasTeams( mode ), sender team )` -> refused with the note "You have no team: your message was not sent. Use Everyone." to him only (`why=no-team`). (3) Flood: the player's `tf_chat::FloodGate` (a member of `CBasePlayer`, replacing `m_flNextChatTime` in multiplayer) refuses an 11th line inside 5 s: note `tf_chat::kFloodNote` "You are sending messages too fast (at most 10 in 5 s). Wait a moment." to him only, at most one such note per second, `why=flood`; a refused line does not count. (4) Receivers: every connected human client slot (net client, not `FL_FAKECLIENT`; dead, alive and spectators alike) for which `tf_chat::Receives( channel, teamsExist, senderTeam, readerTeam )` holds, the sender included; teams are read now (a player who changed team sends to his new team). (5) One `TFChat` per receiver (`MSG_ONE`, reliable). (6) One log line: `TFCHAT say from=<slot> chatid=<id> bot=<0|1> channel=<all|team> team=<rebel|sf|none> to=<n> slots=<a,b,..> len=<n> text="<text>"` (both builds) and the stock `UTIL_LogPrintf` say / say_team line kept for server logs. |
| D1.10 | **Chat ids.** Human: the engine user id (`GETPLAYERUSERID`). Bot: `0x80000000 | ( FNV-1a 32 of the bot name & 0x7FFFFFFF )` (`tf_chat::BotChatId`), so a bot keeps its id when the quota re-creates it with its name on the next map (Q-D). 0 = none. |
| D1.11 | **Bot lines in this task** go through `tf_chat_server::BotSay( bot, channel, text )` (no flood gate; the P15co.5 / P15co.6 gates ration them). Only the test-build command `tf_test_chat say <slot> <all|team> <text>` calls it here, which proves the BOT tag. |
| D1.12 | **Server notes.** `tf_chat_server::Note( const tf_chat::Audience &, const char *text, int subjectSlot = 0 )`: `TFChat` kind 1 to the humans the audience picks (`Audience::All`, `One( slot )`, `Team( team, exceptSlot )`; pure `tf_chat::NoteReaches`). Used here by the flood and no-team notes and by `tf_say`; P15co.4 adds joins, leaves and loadout notes. **`tf_say <text>`** (server command, registered in `GameDLLInit`; dedicated console, listen-host console, rcon): `Note( All, "<hostname>: <text>" )`, log `TFCHAT tfsay text="..."` (Q-A). |
| D1.13 | **Client: receive.** `TFChat` -> `tf_chat_client::OnLine( Line )`: decode (`tf_chat::DecodeLine`; a bad message is dropped with `TFCHAT client bad message`), stamp the local wall clock "HH:MM" and the client time, store in `tf_chat_history::History` (the ring of 100, cleared at every `VidInit` = every map and every connection), tick `misc/talk.wav` at volume `tf_chat::kTickVolume` 0.4 for a player line whose sender slot is not the local player (bot lines included, notes never), log `TFCHAT client recv kind=<line|note> from=<slot> channel=<all|team>`. Legacy texts in multiplayer: `CHudSayText::SayTextPrint` (both `SayText` and `HUD_PRINTTALK` `TextMsg`) hands the text to `tf_chat_client::OnLegacyText( text )`, which stores it as a note (the leading `\x02` and a trailing newline removed) and returns; in single-player it draws as today. |
| D1.14 | **Floating lines.** New HUD element `CHudChat` (`client/hud_chat.cpp`, class in `hud.h`, multiplayer only, drawn also during the intermission like `CHudSayText`): while `tf_chat_open` is 0 it draws `History::Floating( now )`: the newest 6 lines younger than 12 s, oldest on top, bottom row just above the health panel (`hud_panels::LayoutHealth` top minus one gap), left edge = the health panel's, wrapped at word boundaries to 40 % of the screen width; alpha `tf_chat::FloatAlpha( age )` = 1 until 11 s, linear to 0 at 12 s. A line is drawn `(TEAM) ` grey 211 215 221, the name in the colour of `tf_chat::NameColour( team )` (Rebel / Special Force `HudColour`; team 0 `TF_NoTeamColor()`, Q-B), then a grey `BOT` tag for a bot, then `: ` and the text in 235 235 235; a note is the whole text in grey-green `tf_chat::kNoteRgb` 150 200 150 (upright: the console font has no italics, Q-C). Look and colours are final after the human approves screenshots. |
| D1.15 | **Send.** `tf_chat_send <channel>` (client): reads `tf_chat_input`, clears it, `tf_chat::Sanitize`; empty -> nothing. Remembers the channel (D1.6). A text starting with `/` is a command (P15co.3; in this task every `/` text gets the note "Unknown command: /<word>" locally and is not sent). Else `gEngfuncs.pfnServerCmd( "say \"<text>\"" )` or `say_team` (the Teammates channel only when allowed now, else Everyone). Log `TFCHAT client send channel=<all|team> len=<n>`. |
| D1.16 | **Closing cleanly.** The box closes (text dropped, nothing sent, `TFCHATMENU close why=<escape|sent|empty|vote|level|disconnect>`): Esc; Enter; the vote screen opening (`tf_map_vote_client` runs `menu_tfchat_close` before `menu_tfvote_ingame`, Q-E); a level change or disconnect (`TF_Chat_VidInit` runs `menu_tfchat_close`; `Draw` also closes when `CL_IsActive()` is false). Dying, a round restart and the kill cam leave it open and usable. While open nothing is sent by accident: only Enter in the field sends. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| User message | `TFChat` | new | `architecture.md` P15co section 4; kind 0 player line, kind 1 note |
| User message | `TFChatRoster` | new | op 0 only in this task: session, your slot, your chat id, no entries |
| Client command to server | `say`, `say_team` | changed (multiplayer) | `tf_chat_server::Say`; single-player unchanged |
| Server command | `tf_say <text>` | new | D1.12 |
| Client commands | `tf_chat`, `tf_chat_send <0|1>`, `tf_chat_closed <0|1>` | new | D1.3, D1.15, D1.5 |
| Menu commands | `menu_tfchat_ingame`, `menu_tfchat_close` | new | D1.4, D1.16 |
| Cvars | `tf_chat_open`, `tf_chat_input`, `tf_chat_state` (client), `ui_tf_keys_rev` (menu, archived) | new | D1.7, D1.2 |
| Key lists | `gfx/shell/kb_act.lst`, `kb_def.lst` | new in the mod | D1.2 |
| Removed | `CHAT_INTERVAL` 1 msg/s in multiplayer | changed | replaced by the 10 in 5 s flood gate (single-player keeps the stock path) |
| Logs | `TFCHAT say|refuse|note|tfsay`, `TFCHAT client recv|send|open`, `TFCHATMENU open|close`, `TFKEYS migrate` | new | both builds |

## Environment variables

None.

## Tests to define

All in the test build. Client self-test command `tf_chat_selftest` in `client/tf_chat_selftest.cpp` (new; prints `TFCHATTEST ... passed=<n> failed=<n>`):

- `TestSanitize()`: plain text kept; leading / trailing spaces trimmed; only spaces -> empty; 127 characters kept whole; 200 -> 127; bytes
  below 32, 127 and above (UTF-8 letters, tabs, newlines) dropped, never replaced by garbage; `"` -> `'`; an empty and a null input -> empty.
- `TestAcceptChar()`: 32..126 accepted, everything else refused.
- `TestTeamChannelAllowed()`: every mode (`HasTeams` true and false) x every team (Unassigned, Rebel, Special Force).
- `TestReceives()`: Everyone reaches every reader (team or no team); Team reaches the same team only, never the other team, never an
  Unassigned reader; Team from an Unassigned sender reaches nobody; no-teams mode Team reaches nobody (the server refuses before).
- `TestFloodGate()`: 10 lines inside 5 s allowed, the 11th refused, allowed again once the oldest is 5 s old (exactly 5.0 s: allowed); a
  refused line is not counted; a clock that went back resets the gate; the one-note-per-second limit of the refusal note.
- `TestWireRoundTrip()`: `EncodeLine` / `DecodeLine` of a player line, a team bot line and a note (every field), a 31-character name and a
  127-character text, the encoded size <= 170; a truncated buffer, an unknown kind and a team byte > 2 decode as false.
- `TestFloatingLines()`: `History::Floating` gives at most 6, newest last, none older than 12 s; `FloatAlpha` 1 at 0 and 10.99 s, 0.5 at
  11.5 s, 0 at 12 s and after; the ring drops the oldest at 101.
- `TestNameColour()`: Rebel 255 110 90, Special Force 110 165 255, team 0 = the no-team colour; note colour 150 200 150.
- `TestMigrateKeys()`: Enter `+attack` -> chat; Enter unbound -> chat; Enter `+jump` kept; Enter `+attack` but `F1` already `tf_chat` ->
  Enter kept; `y` `messagemode` -> unbound; `y` `+use` kept; `u` `messagemode2` -> unbound.
- `TestBotChatId()`: deterministic, bit 31 set, never 0, two names differ.
- `TestStateBridge()`: `EncodeState` / `DecodeState` round trip; a malformed text decodes as false.

Server test command `tf_test_chat` (`server/tf_chat_server.cpp`, test build), each sub-command prints `ok` / `FAIL` lines:
- `say <slot> <all|team> <text>`: speaks for a player or a bot through `Say` / `BotSay` (the BOT tag evidence); prints the receivers.
- `flood <slot> <n>`: n lines at once from that player: `ok sent=10 refused=<n-10> notes=1`.
- `receivers <slot> <all|team>`: the receiver slots `Say` would pick now, without sending (the enemy-never-sent evidence).
- `note <all|slot> <text>`: a server note.

Menu (test build): `tf_dev_chat_menu <open|state|type <text>|tab|send|escape>` drives `CTFChatMenu` through the same handlers the keys use
and prints `TFCHATMENUSTATE visible=<0|1> channel=<all|team> teamAllowed=<0|1> text="<field>" count=<n>`.

Client (test build): `tf_dev_chat state` prints the history count, the floating lines, the channel and the identity.

### Existing tests that must change

None. `tf_test_usermsg saytext` (a robustness probe that sends a 1000-byte `SayText`) still must not crash: in multiplayer it now becomes a
note cut to the note limit (the run checks no crash, as before). The intermission rule test (`RefuseCommand( true, "say" )` false) is
unchanged: chat stays allowed during the intermission.

## Files to create / change

Fork `redplane/PrimeXT`:

| File | Change |
|---|---|
| `game_shared/tf_chat.{h,cpp}` | new: constants, enums, `Sanitize`, `AcceptChar`, `TeamChannelAllowed`, `Receives`, `Audience` / `NoteReaches`, `FloodGate`, `Line` + `EncodeLine` / `DecodeLine`, `FloatAlpha`, `NameColour`, `BotChatId`, `MigrateKeys`, texts |
| `game_shared/tf_chat_bridge.{h,cpp}` | new: `State`, `EncodeState`, `DecodeState` |
| `game_shared/tf_chat_history.{h,cpp}` | new: `Entry`, `History` (ring 100, `Add`, `Clear`, `Floating`) |
| `server/tf_chat_server.{h,cpp}` | new: `RegisterMessages`, `RegisterCommands`, `Say`, `BotSay`, `Note`, `SendIdentity`, `tf_say`, `tf_test_chat` |
| `server/client.cpp` | `say` / `say_team` route by single / multiplayer; stock `Host_Say` kept as the single-player path; `ClientPutInServer` sends the identity |
| `server/player.h`, `server/player.cpp` | `tf_chat::FloodGate m_tfChatFlood` (reset in the connect path); `m_flNextChatTime` kept for the single-player path only |
| `server/user_messages.{h,cpp}` | `gmsgTFChat`, `gmsgTFChatRoster` |
| `server/game.cpp` | registration (`tf_say`, test command) |
| `client/tf_chat_client.{h,cpp}` | new: message hooks, `tf_chat`, `tf_chat_send`, `tf_chat_closed`, the bridge cvars, the identity, the tick, `OnLegacyText`, `TF_Chat_Init` / `TF_Chat_VidInit` |
| `client/hud_chat.cpp`, `client/hud.h`, `client/hud.cpp` | new `CHudChat` element, registered and initialised with the others |
| `client/saytext.cpp` | multiplayer: hand the text to `tf_chat_client::OnLegacyText`; single-player unchanged |
| `client/input.cpp` | `IN_ReleaseAllButtons( const char *why )` |
| `client/tf_map_vote_client.cpp` | `menu_tfchat_close` before `menu_tfvote_ingame` |
| `client/tf_chat_selftest.cpp`, client `CMakeLists.txt` | new self-test; new sources in the client (and the menu for `tf_chat*`, `tf_chat_bridge`) |
| `menu/tf_chat_menu.{h,cpp}` | new: `CTFChatMenu`, `CTFChatField`, `menu_tfchat_ingame`, `menu_tfchat_close`, `tf_dev_chat_menu` |
| `menu/tf_menu_hooks.cpp` | `ui_tf_keys_rev`, the one-time key change (D1.2), chained into the frame hook (and the test build's `DevFrame`) |
| `TACTICAL_FORCE.md` | "In-game chat (P15co)": keys, channels, receivers, flood, colours, floating lines, `tf_say`, logs, test commands |

hl repository: `content/tactical-force/gfx/shell/kb_act.lst`, `content/tactical-force/gfx/shell/kb_def.lst` (new, our own lists, CRLF like the
other content text files), the gitlink bump.

## Contract

```cpp
namespace tf_chat {
constexpr int kMaxText = 127, kMaxNoteText = 150, kMaxName = 31;
constexpr int kFloodCount = 10; constexpr float kFloodWindow = 5.0f, kFloodNoteGap = 1.0f;
constexpr int kFloatLines = 6; constexpr float kFloatSeconds = 12.0f, kFloatFadeSeconds = 1.0f, kTickVolume = 0.4f;
constexpr int kWireMaxBytes = 170;
struct Rgb { unsigned char r, g, b; };
constexpr Rgb kNoteRgb = { 150, 200, 150 }, kTagRgb = { 211, 215, 221 }, kTextRgb = { 235, 235, 235 };
extern const char *const kFloodNote;     // "You are sending messages too fast (at most 10 in 5 s). Wait a moment."
extern const char *const kNoTeamNote;    // "You have no team: your message was not sent. Use Everyone."
enum class Channel : unsigned char { Everyone = 0, Team = 1 };
enum class LineKind : unsigned char { Player = 0, Note = 1 };
bool AcceptChar( int c );                                   // 32..126
std::string Sanitize( const char *text );                   // D1.9 (1)
bool TeamChannelAllowed( bool modeHasTeams, tf_teams::Team own );
bool Receives( Channel c, bool modeHasTeams, tf_teams::Team sender, tf_teams::Team reader );
struct Audience { enum class Kind : unsigned char { All, One, Team } kind; int slot; tf_teams::Team team; int exceptSlot; };
bool NoteReaches( const Audience &a, int readerSlot, tf_teams::Team readerTeam );
class FloodGate { public: bool Allow( float now ); bool NoteDue( float now ); void Reset(); private: float m_t[kFloodCount]; int m_n; float m_lastNote; };
struct Line { LineKind kind; bool team, bot; int senderSlot; unsigned chatId; int teamId; std::string name, text; };
int EncodeLine( const Line &l, unsigned char *buf, int cap );   // bytes written, 0 on overflow
bool DecodeLine( const unsigned char *buf, int len, Line &out );
float FloatAlpha( float ageSeconds );
Rgb NameColour( int teamId, Rgb noTeam );
unsigned BotChatId( const char *name );
struct KeyFacts { const char *enter, *y, *u; bool chatBoundElsewhere; };
struct KeyChange { bool enterToChat, unbindY, unbindU; };
KeyChange MigrateKeys( const KeyFacts &f );
}
namespace tf_chat_bridge {
struct State { int seq; int channel; bool teamAllowed; int filter; int mutedCount; unsigned ownChatId; };
std::string EncodeState( const State &s );  bool DecodeState( const char *text, State &out );
}
namespace tf_chat_history {
struct Entry { tf_chat::Line line; char clock[6]; float at; int seq; };
class History { public: void Add( const tf_chat::Line &l, const char *clock, float at ); void Clear(); int Count() const;
  int Floating( float now, const Entry **out, int cap ) const;   // P15co.3 adds the mute filter
  const Entry &At( int i ) const; static constexpr int kCapacity = 100; };
}
namespace tf_chat_server {
void RegisterMessages( void ); void RegisterCommands( void );
void Say( CBasePlayer *pl, tf_chat::Channel c, const char *rawText, const char *why );
void BotSay( CBasePlayer *bot, tf_chat::Channel c, const char *text );
void Note( const tf_chat::Audience &a, const char *text, int subjectSlot = 0 );
void SendIdentity( CBasePlayer *pl );       // TFChatRoster op 0
unsigned ChatIdOf( CBasePlayer *pl );       // D1.10
}
void IN_ReleaseAllButtons( const char *why );   // client/input.cpp
```

## Evidence plan

Test build, agent dist / worktree, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, a listen host with `+maxplayers 6` and bots, and a second
client instance on the other team for the team-line proof.

1. `tf_chat_selftest`: 0 failed.
2. Team Deathmatch `de_dust2`: Enter opens the box on Everyone (screenshot, cursor free, HUD still drawn); Tab -> Teammates; type and send:
   the host's floating line in his colour with `(TEAM)` (screenshot); the second client (enemy) receives nothing (`TFCHAT say ... to=<n>
   slots=...` lists only teammates; the second client's log has no `TFCHAT client recv` for it); Everyone line received by both.
3. Free For All: Teammates greyed, Tab refused (screenshot); names in the no-team colour.
4. Keys: held W when pressing Enter -> the player stops (no running while typing), after close no key stuck; the Enter that sends fires no
   shot (ammo count unchanged in the screenshot); Options > Controls shows the Chat row bound to Enter; rebind to `K`: K opens, Enter does
   nothing; y / u do nothing; `TFKEYS migrate` once on a config with Enter `+attack`, never again on the next start.
5. 127 / 200 / non-Latin / only-spaces inputs (`tf_dev_chat_menu type ...`); flood: `tf_test_chat flood <slot> 15` -> 10 sent, 5 refused,
   one grey-green note to that player only.
6. `tf_test_chat say <bot> all hello` -> BOT tag (screenshot); `tf_say hello` -> grey-green note for everyone.
7. Lines fade 12 s after arrival (screenshots at 2 s and 13 s); a 7th line pushes the oldest out; tick heard for others' lines (log).
8. Box open while dying, at a round restart, while the kill cam plays: usable; the vote opens: box closes, nothing sent.
9. Single-player `c0a0`-style map: Enter does nothing, `CHudSayText` still shows a loadout notice; no `TFCHAT` line.
10. Real-build smoke run (quiet `engine.log`, no `Host_Error`), with the chat sent once on a listen server.

## Done when

The self-tests pass, the evidence matches, the human approved the box and the line look on screenshots, both builds succeed,
`TACTICAL_FORCE.md` has the chat section; fork PR merged and tagged, hl PR (gitlink, key lists) merged.
