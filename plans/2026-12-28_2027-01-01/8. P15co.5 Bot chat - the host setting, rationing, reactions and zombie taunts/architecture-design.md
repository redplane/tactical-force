# P15co.5: Bot chat (the host setting, rationing, reactions and zombie taunts): architecture design

- **Task:** `8. P15co.5 Bot chat - the host setting, rationing, reactions and zombie taunts`, feature F8 (P15co.5); goal Q3, Q4, Q5, Q7, Q9.
- **Depends on:** `4. P15co.1 Send and receive chat` (`tf_chat_server::BotSay`, the BOT tag, chat ids). Runs in parallel with P15co.2 to
  P15co.4. Mute of a bot (F8 edge case) works once P15co.3 is in (nothing to add here). P15co.6 (task 9) adds the plan lines on this frame.
- **Branches:** fork `tf/p15co5-bot-chat` from the `tf-base-N` that contains P15co.1; hl `features/p15co5-bot-chat` (gitlink, `chat.json`,
  `NOTICE.txt`).
- **Status: ready** (after P15co.1). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

Bots react and joke to Everyone now and then (a kill, being killed, round won / lost, "gg", a greeting, a joke while waiting, a weather
remark; zombie-side bots only short taunts), from our own English lines in a data file, rationed so they never flood (1 in 4 per event, at
most 2 per minute for the whole server, silent the first 5 s after a spawn), under one host setting Bot chat On / Team plans only / Off.

## SyPB reference (GPL-3.0, CCNHsK-Dev/SyPB @4c364fb)

Read for **when and how** bots chat, not for text (Q7): `SyPB_BOT/source/chatlib.cpp` (`PrepareChatMessage` placeholders, `ChatSay`),
`basecode.cpp` (`ChatMessage( type )`, the message queue `PushMessageQueue` / `CMENU_SAY` processed in the think, the dead-chat roll with a
per-bot 10 s gap `m_lastChatTime` and a server-wide 5 s gap `g_lastChatTime`, the recently used lines list), `control.cpp` (a per-bot
talkativeness `chatDelay` 3.8 to 10 s and `chatProbability`, the 20 % greeting on join). Ported ideas: events mapped to line groups, the
queue with a typing delay, per-bot and server-wide gaps, no repeat of recent lines, placeholders. Keyword replies (`ParseChat`,
`RepliesToPlayer`) are **not** ported (no replies to humans in this phase). The new files carry the notice "Timing and event model after SyPB
(CCNHsK-Dev), chatlib.cpp / basecode.cpp / control.cpp @4c364fb; SyPB is GPL-3.0: see licenses/NOTICE.txt", and `NOTICE.txt` lists them.

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Host setting** `tf_bot_chat` (server cvar, `FCVAR_SERVER`, registered with the bot cvars): `on` (default), `plans` (team plan lines only, P15co.6), `off` (no bot line). Parsed by `tf_bot_chat::ParseSetting` (letter case and spaces ignored; an unknown word = `on`, logged once `TFBOTCHAT setting unknown="<v>" -> on`). Read at every line, so a change during a match applies from the next line; queued reactions are dropped at send time when the setting no longer allows them. A dedicated server sets it in its config. No client setting (a player mutes a bot instead). |
| D5.2 | **Create Server row "Bot chat"** (On / Team plans only / Off), placed after "Bot difficulty", always active (bots can also be added by command), saved in the archived menu cvar `ui_tf_cs_bot_chat` (setting words `on` / `plans` / `off`; an older menu saved nothing -> On). `tf_create_server::GameForm::botChat` and `GamePlan::botChat` (one `Setting { "tf_bot_chat", word }`, kept apart from `settings` like `weather`, executed with it), `BotChatFromSaved`, `BotChatLabel`. |
| D5.3 | **Events (reactions to Everyone):** `Kill` (the bot killed a player; `LuckyKill` instead when the bot had at most 20 health or was flashed, `tf_bot_manager::IsFlashedBot`), `Killed` (killed by a player, not a suicide or the world), `RoundWon` / `RoundLost` (round modes, at the round result), `MatchEnd` ("gg", at the intermission start), `Greeting` (once per bot connection, 5 to 10 s after its first spawn), `Waiting` (a joke while dead waiting for the next round or in the freeze time: a check every 30 s per waiting bot), `Weather` (once per bot per map, at its first spawn, when the plan has rain, snow, a storm or Night: `tf_weather_server::Active()` and `CurrentPlan()`). **Zombie match, zombie side** (Rebel slot of a Zombie mode): only `ZombieTaunt` lines, at a zombie bot's kill / infection of a human, at its first zombie spawn of a round, and on the `Waiting` check; never the other reactions and never plan lines. The human side of a Zombie match reacts as usual. Bots never answer human lines. |
| D5.4 | **Rationing of reactions** (pure `tf_bot_chat::ReactionGate`): an event is a candidate only when the setting is `on`, the bot is connected, it spawned at least `kSpawnQuiet` 5 s ago (the Greeting is scheduled after it, D5.3), and the line group has lines; then a roll `kReactChance` 0.25 (`tf_bot_chat::Roll( seed )`, the server's random); then the server-wide window: at most `kReactPerMinute` 2 reactions in any 60 s (sliding window over the reserved times). A round result or "gg" event offers every bot in a random order, so the 2 places are not always the lowest slots. The place is reserved at the event and the line is queued with a typing delay `kTypingDelayMin` 1.0 to `kTypingDelayMax` 3.0 s (SyPB's queue); at send time the setting is checked again (dropped if no longer `on`, the place is not given back). A dead bot may still say its `Killed` line (dead players chat like living ones). |
| D5.5 | **Lines** live in `content/tactical-force/data/bots/chat.json` (our own English lines, several per group; the full list is shown to the human for approval before it ships): `{ "version": 1, "reactions": { "kill": [...], "lucky-kill": [...], "killed": [...], "round-won": [...], "round-lost": [...], "match-end": [...], "greeting": [...], "waiting": [...], "weather-rain": [...], "weather-snow": [...], "weather-night": [...], "zombie-taunt": [...] }, "plans": { ... } }` ("plans" is filled by P15co.6). Placeholders `{victim}`, `{killer}`, `{me}` (names) and, for P15co.6, `{place}`, `{count}`, `{site}`; a line with a placeholder that cannot be filled is skipped for another. Each line is Latin 32..126, at most 100 characters (the parser drops a longer or non-Latin line and logs it). Picking (`tf_bot_chat::PickLine`): random among the group, never the line this bot said last in that group (a group of one line may repeat). |
| D5.6 | **File load** at every level start (`tf_bot_chat_server::LevelStart`, from `tf_bot_manager::LevelStart`) with `LOAD_FILE( "data/bots/chat.json" )` and the pure `tf_bot_chat::ParseFile` (rapidjson, like `tf_weather_maps`). Missing or broken: every bot is silent, the game runs, one line `TFBOTCHAT file missing|broken why="<reason>"`; loaded: `TFBOTCHAT file ok groups=<n> lines=<n> dropped=<n>`. |
| D5.7 | **Sending** goes through `tf_chat_server::BotSay( bot, Channel::Everyone, text )` (P15co.1: BOT tag, all receivers, the `TFCHAT say ... bot=1` line). One log line per said line: `TFBOTCHAT line bot=<slot> kind=reaction event=<name> channel=all text="<text>"`; a skipped candidate `TFBOTCHAT skip bot=<slot> event=<name> why=<setting|spawn-quiet|chance|server-window|no-lines|disconnected>` at `at_aiconsole` (developer 2), counters in `tf_dev_bot_chat state`. |
| D5.8 | **Hooks** (server): `CHalfLifeMultiplay::PlayerKilled` -> `tf_bot_chat_server::OnKilled( victim, killer )` (Kill / LuckyKill for a bot killer, Killed for a bot victim, ZombieTaunt for a zombie bot killer); `CTeamModeBase::SendMissionResults` -> `OnRoundResult( winner )`; `CHalfLifeMultiplay::GoToIntermission` -> `OnMatchEnd()`; `tf_bot_manager::OnBotSpawn` and the round-start respawn (`OnRoundStart`) -> `OnBotSpawned( bot )` (spawn time, Greeting schedule, Weather, ZombieTaunt at the first zombie spawn); `tf_bot_manager::Frame` -> `tf_bot_chat_server::Frame()` (queue, Waiting checks); `tf_bot_manager::OnDisconnect` -> `OnBotGone( slot )` (its queue dropped). Multiplayer only (bots exist only there). |
| D5.9 | **Tuning.** The numbers above are the human's (Q3). Every number is a `constexpr` in `tf_bot_chat.h`. The developer runs a whole 10-bot match (Default `de_dust2`, and one Zombie match), keeps the `TFBOTCHAT line` log, and shows the human the measured rate (reactions per minute, per event) and the chat log with the line list; a change of a number is the human's. Test build only: cvar `tf_dev_bot_chat_chance` (-1 = the real 0.25; 0..1 overrides) for the evidence runs. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Server cvar | `tf_bot_chat` | new | `on` / `plans` / `off`, default `on`, `FCVAR_SERVER` |
| Menu cvar | `ui_tf_cs_bot_chat` | new (archived) | the Create Server row |
| Create Server | row "Bot chat", `GameForm::botChat`, `GamePlan::botChat` | new | D5.2 |
| Data file | `data/bots/chat.json` | new | D5.5 |
| Test build | `tf_dev_bot_chat <state|say <slot> <event> [force]|reload|reset>`, cvar `tf_dev_bot_chat_chance` | new | `say` raises the event for a bot through the gates (`force` skips the chance and the windows); `state` prints the windows, counters and queue; `reload` re-reads the file; `reset` clears the windows |
| Logs | `TFBOTCHAT setting|file|line|skip` | new | D5.1, D5.6, D5.7 |

## Environment variables

None.

## Tests to define

All in the test build. Client self-test `tf_chat_selftest` (the bot chat module is pure and compiled into the client like the other
`game_shared/bot` rules), new functions in `client/tf_chat_selftest.cpp` (or `client/tf_bot_selftest.cpp`, which already checks bot rules):

- `TestBotChatSetting()`: `on`, ` ON `, `plans`, `Plans`, `off`, `""` and an unknown word (-> on); `AllowsReactions` true only for on;
  `AllowsPlans` true for on and plans.
- `TestReactionGate()`: inside the 5 s spawn quiet refused (4.99 s), allowed at 5.0 s; the chance roll below / above 0.25; the third
  reaction inside 60 s refused, allowed when the first is 60 s old; a clock that went back resets; 32 bots offering one event never get more
  than 2 places in a minute.
- `TestEventsByTeam()`: a zombie-side bot maps Kill / Killed / RoundWon / Waiting / Greeting to ZombieTaunt or nothing (never a human
  reaction); a human-side Zombie bot keeps them; Free For All bots keep the reactions.
- `TestLuckyKill()`: health 20 -> lucky, 21 -> plain kill, flashed -> lucky.
- `TestParseChatFile()`: a valid file; version missing / 2 -> broken; not JSON -> broken; a group that is not an array of strings -> that
  group ignored; a 101-character line and a non-Latin line dropped (count); unknown groups ignored.
- `TestPickLine()`: never the same line twice in a row for a bot (1000 picks over a 3-line group); a 1-line group repeats; placeholders
  filled; a line whose placeholder has no value is skipped; all lines unusable -> none.
- `TestTypingDelay()`: every drawn delay within 1.0..3.0 s.
- `TestCreateServerBotChat()` (in `client/tf_create_server_selftest.cpp`): `BotChatFromSaved` (`on`, `plans`, `off`, nullptr, unknown ->
  on); `PlanGame` sends `tf_bot_chat <word>` in `botChat` and leaves `settings` unchanged (count and order).
- Server `tf_dev_bot_chat say <slot> kill` with chance 1 and an empty window -> one `TFBOTCHAT line`; with the window full -> `skip
  why=server-window`.

### Existing tests that must change

None. The Create Server plan test that pins `settings` (8 names, spectate last) keeps passing: the bot chat word goes to the separate
`botChat` field (like P15ck.8's `weather`).

## Files to create / change

Fork `redplane/PrimeXT`:

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_chat.{h,cpp}` | new: `Setting`, `ParseSetting`, `Event`, `EventName`, `GroupFor`, `ReactionGate`, `Roll`, `ChatFile`, `ParseFile`, `PickLine`, `Fill`, `TypingDelay`, constants (SyPB notice) |
| `server/bot/tf_bot_chat_server.{h,cpp}` | new: `RegisterCvars`, `LevelStart`, `Frame`, `OnKilled`, `OnRoundResult`, `OnMatchEnd`, `OnBotSpawned`, `OnBotGone`, the per-bot state (spawn time, last line per group, queue), `tf_dev_bot_chat` (SyPB notice) |
| `server/bot/tf_bot_manager.cpp` | registration, `LevelStart`, `Frame`, spawn, round start and disconnect hooks |
| `server/gamerules/multiplay_gamerules.cpp`, `server/gamerules/tf_team_mode.cpp` | `OnKilled`, `OnMatchEnd`, `OnRoundResult` hooks |
| `game_shared/tf_create_server.{h,cpp}` | `BotChat` enum, `GameForm::botChat`, `GamePlan::botChat`, `BotChatFromSaved`, `BotChatLabel`, `BotChatWord` |
| `menu/tf_create_server_menu.cpp` | the "Bot chat" row (`CTFDropDownStr`), `ui_tf_cs_bot_chat`, executing `GamePlan::botChat` |
| `client/tf_chat_selftest.cpp` (or `tf_bot_selftest.cpp`), `client/tf_create_server_selftest.cpp` | new cases |
| `TACTICAL_FORCE.md` | bot chat: setting, events, rationing numbers, the data file, the SyPB reference |

hl repository: `content/tactical-force/data/bots/chat.json` (new; the reactions part; lines human-approved), `content/tactical-force/licenses/NOTICE.txt`
(the SyPB chat model reference), the gitlink bump.

## Contract

```cpp
namespace tf_bot_chat {
constexpr float kSpawnQuiet = 5.0f, kReactChance = 0.25f, kReactWindow = 60.0f, kTypingDelayMin = 1.0f, kTypingDelayMax = 3.0f;
constexpr int kReactPerMinute = 2, kMaxLineChars = 100, kVersion = 1;
constexpr float kWaitingCheck = 30.0f, kGreetingDelayMin = 5.0f, kGreetingDelayMax = 10.0f;
constexpr int kLuckyHealth = 20;
enum class Setting : unsigned char { On = 0, PlansOnly, Off };
Setting ParseSetting( const char *v, bool *known = nullptr );
bool AllowsReactions( Setting s ); bool AllowsPlans( Setting s );
enum class Event : unsigned char { Kill, LuckyKill, Killed, RoundWon, RoundLost, MatchEnd, Greeting, Waiting, WeatherRain, WeatherSnow, WeatherNight, ZombieTaunt,
  /* P15co.6 */ PlanFlank, PlanRetreat, PlanRetreatBlind, PlanSpotted, PlanReload, PlanBackup, PlanPlanting, PlanPlanted, PlanDefusing, PlanBombPickup, PlanFollowVip, PlanHighGround, Count };
const char *EventName( Event e );          // "kill", "lucky-kill", ... (the JSON group names)
bool IsPlan( Event e );
// the event a bot of this side really reacts with (a zombie-side bot: ZombieTaunt or Count = nothing)
Event ForSide( Event e, bool zombieSide );
class ReactionGate { public: bool Reserve( float now ); void Reset(); int InWindow( float now ) const; private: float m_t[kReactPerMinute]; int m_n; };
bool SpawnQuietOver( float now, float spawnAt );
bool Roll( float chance, unsigned seed );
struct ChatFile { std::vector<std::string> group[(int)Event::Count]; int dropped = 0; };
bool ParseFile( const char *json, size_t len, ChatFile &out, std::string &error );
struct Fill { const char *victim = nullptr, *killer = nullptr, *me = nullptr, *place = nullptr, *site = nullptr; int count = -1; };
// -1 = none usable; lastIndex = the index this bot said last in this group (-1 none)
int PickLine( const std::vector<std::string> &g, int lastIndex, const Fill &f, unsigned seed, std::string &out );
float TypingDelay( unsigned seed );
}
namespace tf_bot_chat_server {
void RegisterCvars( void ); void LevelStart( void ); void Frame( void );
void OnKilled( CBasePlayer *victim, CBasePlayer *killerOrNull ); void OnRoundResult( int winnerTeam ); void OnMatchEnd( void );
void OnBotSpawned( CBasePlayer *bot ); void OnBotGone( int slot );
tf_bot_chat::Setting CurrentSetting( void );
}
namespace tf_create_server {
enum class BotChat : unsigned char { On = 0, PlansOnly, Off, Count };
BotChat BotChatFromSaved( const char *saved ); const char *BotChatLabel( BotChat b ); const char *BotChatWord( BotChat b );
// GameForm gains: BotChat botChat = BotChat::On;  GamePlan gains: Setting botChat;  (PlanGame fills it)
}
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, listen host, 10 bots.

1. Self-tests: 0 failed.
2. A whole Default match on `de_dust2` with 10 bots and `tf_bot_chat on`: screenshots of reaction lines with the BOT tag; the `TFBOTCHAT
   line` log of the match; the measured rate never above 2 per 60 s (a short script over the log), none within 5 s of that bot's spawn.
3. `tf_dev_bot_chat_chance 1`: still at most 2 per minute (the cap holds with 10 bots); `tf_dev_bot_chat say <slot> greeting force` etc. for
   each group (one screenshot per group shows the line in game).
4. Zombie match: zombie bots say only taunts; human bots react (log).
5. Weather: a forced rain map (`tf_weather rain`) -> a weather remark appears at most once per bot (log).
6. `tf_bot_chat plans` -> no reaction lines (`skip why=setting`); `off` -> none; switched during the match -> from the next line.
7. Create Server: the row, saved and restored (screenshot), the server started with `tf_bot_chat off` from the row.
8. `chat.json` renamed -> `TFBOTCHAT file missing`, bots silent, game runs; a broken file -> `broken`.
9. The host mutes a bot -> its reactions hidden for him (once P15co.3 is in). Single-player: no bot, nothing. Real-build smoke run.
10. To the human: the full line list, the measured rates and the match chat log.

## Done when

The self-tests pass, the evidence matches, the human approved the line list and the measured rates, both builds succeed, `TACTICAL_FORCE.md`
and `NOTICE.txt` updated; fork PR merged and tagged, hl PR (gitlink, `chat.json`, `NOTICE.txt`) merged.
