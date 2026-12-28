# P15co.6: Bot team plan lines: architecture design

- **Task:** `9. P15co.6 Bot team plan lines`, feature F9 (P15co.6); goal Q3, Q5, Q6, Q9.
- **Depends on:** `8. P15co.5 Bot chat` (setting, line file, `tf_bot_chat_server`, `PickLine`, logs), hence P15co.1 (`BotSay`, the team channel).
- **Branches:** fork `tf/p15co6-bot-plans` from the `tf-base-N` that contains P15co.5; hl `features/p15co6-bot-plans` (gitlink, the
  `plans` part of `chat.json`, docs, the CLAUDE.md sentence).
- **Status: ready** (after P15co.5). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

A bot tells its teammates (team channel only, BOT tag) what it is really doing at that moment: flanking, falling back, enemies spotted (with
the count and a landmark or "near me"), reloading in a fight, needing backup, planting / planted / defusing, picking up the dropped bomb,
sticking with the VIP, and (human side of a Zombie match) falling back to high ground; at most one line per bot per 20 s, 4 per team per
minute, none in the first 5 s after a spawn, never from a dead bot, never in Free For All / classic, never from a zombie-side bot.

## Decisions

| # | Decision |
|---|---|
| D6.1 | **One entry point at the decision.** Each real decision calls `tf_bot_chat_server::Plan( CTfBot &bot, tf_bot_chat::Event e, const PlanDetail &d )` at the moment the bot commits to it (the same code path that writes its `TFBOT` decision log line); `Plan` decides at once and, when allowed, sends at once (no typing delay: the line describes this moment, Q-G), so "a bot that dies right after spotting" still has its line out. The decision log and the chat log sit next to each other (`TFBOT retreat slot=4 why=outmatched ...` then `TFBOTCHAT line bot=4 kind=plan event=plan-retreat ...`). |
| D6.2 | **Allowed** (pure `tf_bot_chat::PlanAllowed( facts )`): setting `on` or `plans`; multiplayer; the mode has teams and the bot is on a team (not Free For All, not classic); not the zombie side of a Zombie match; the bot is alive; its spawn was at least 5 s ago (`kSpawnQuiet`); its own last plan line at least `kPlanBotGap` 20 s ago (a bot that changes its mind right after a line says nothing new within 20 s); its team's window has fewer than `kPlanTeamPerMinute` 4 lines in the last 60 s (`tf_bot_chat::TeamPlanWindow`, one per team, reset at the level start). No chance roll: a plan is said whenever it is allowed (the gates ration it). |
| D6.3 | **The events and where they fire** (every hook is in the server bot code; the text groups in `chat.json` "plans"): |
| | `plan-flank` - `CTfBot::FlankStep` picks a new flank node (`m_flankNode` set, `tf_bot_shield_run.cpp`) and the shield-flank push after its flash (`m_flankUntil` set, `tf_bot_grenade_run.cpp`). The split attack of bomb defuse is a site split, not a flank: not announced (Q-F). |
| | `plan-retreat` - `CTfBot::BeginRetreat( why )` (`tf_bot_retreat.cpp`) when the retreat really starts (a node found, not the `no-node` / `no-waypoints` outcomes); `why=blind` uses the variant group `plan-retreat-blind` ("I'm blind, falling back!"). |
| | `plan-spotted` - perception (`tf_bot_perception::Update`): the bot's count of enemies it sees now (`Seen` entries younger than 0.5 s) goes from 0 to at least 1 after at least `kSpotQuiet` 8 s without seeing one; the count and the place are taken at that tick (D6.4). |
| | `plan-reload` - `DecideAmmo` result changes to `Reload` or `Cover` (`tf_bot_ammo.cpp`) while the bot saw a target within the last 3 s ("in a fight"): "Reloading, cover me." |
| | `plan-backup` - pure `tf_bot_chat::NeedsBackup( seenEnemies, matesWithin1500u, healthPercent )` turns true (at least 2 enemies seen, more than the living teammates within 1500 u, health at most 50 %), checked on the perception tick, said on the false -> true change only (Q-F). |
| | `plan-planting` - the bot's current task becomes `TaskId::PlantBomb` (`tf_bot.cpp`, the task change); `plan-planted` - the bomb this bot planted is armed (`tf_bomb` plant complete with the bot as planter); `plan-defusing` - the task becomes `TaskId::DefuseBomb`. |
| | `plan-bomb-pickup` - the bot gets the C4 while the bomb was dropped (`HoldsC4` false -> true with `BombKind::Dropped` known, `tf_bot_mission_run.cpp`). |
| | `plan-follow-vip` - the bot's role becomes `Role::Escort` while `m_vipActive` (a VIP round, `tf_bot_mission_run.cpp`). |
| | `plan-high-ground` - a human-side bot of a Zombie match starts walking to its group's spot and that spot is high (`TFBOTZ group-join` / `upgrade-go` with the group's `isHigh`, `tf_bot_zombie_run.cpp`). |
| D6.4 | **Spotted: count and place.** `{count}` = the enemies seen at that tick ("Enemy spotted at bombsite B, 3 of them"; "1 of them" reads "Enemy spotted near me, 1 of them" or the group's singular variant). `{place}` = pure `tf_bot_chat::NearestLandmark( landmarks, enemyCentre, kLandmarkRadius )`: the nearest landmark within 20 m (787 u) of the centre of the seen enemies, else "near me" (teammates see the bot on the minimap). Landmarks, gathered once per round by `tf_bot_chat_server` (and when the VIP moves, from the VIP's current position): "bombsite A" / "bombsite B" (`tf_bot_map::Centre( s )`, `SiteName( s )`), "the hostages" (the centre of the living hostage entities, when the map has any), "our spawn" / "their spawn" (the centre of the spawn points of the bot's team / the other team, `tf_teams::SpawnClass`), "the VIP" (a living VIP's position in a VIP round). Never a compass word or a direction relative to the bot. A map with none of the mission landmarks: spawns only, else "near me". |
| D6.5 | **Sending:** `tf_chat_server::BotSay( bot, Channel::Team, text )` (P15co.1): the server's team receivers only (never an enemy), `(TEAM)` and BOT on every reader's screen. Lines from `chat.json` "plans" groups (`plan-flank`, `plan-retreat`, `plan-retreat-blind`, `plan-spotted`, `plan-reload`, `plan-backup`, `plan-planting`, `plan-planted`, `plan-defusing`, `plan-bomb-pickup`, `plan-follow-vip`, `plan-high-ground`), our own English, several per group, `{place}`, `{count}`, `{site}` placeholders, picked by `PickLine` (no repeat in a row); the human approves the list before it ships. A missing group: that event is silent (`skip why=no-lines`). |
| D6.6 | **Logs:** `TFBOTCHAT line bot=<slot> kind=plan event=<name> channel=team team=<rebel|sf> detail="<count=3 place=bombsite B|why=outmatched|...>" text="<text>"`; `TFBOTCHAT skip bot=<slot> event=<name> why=<setting|no-team|zombie|dead|spawn-quiet|bot-gap|team-window|no-lines>` at `at_aiconsole`. |
| D6.7 | **No change to the decisions.** The hooks only read; no bot behaviour, timing or navigation changes; `TestNavSourcePriority` and every bot self-test keep passing. |
| D6.8 | **Conventions sentence** (this is the last P15co task; added to hl `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks, kept identical): "**In-game chat (P15co):** multiplayer only (single-player: the Chat key does nothing). Enter (the rebindable Chat row, `tf_chat`) opens our own chat box (`menu_tfchat_ingame`); Everyone / Teammates, 127 Latin characters, the server picks the receivers (an enemy is never sent a team line or a team-only note), at most 10 lines in 5 s; lines float 6 at a time for 12 s, the history keeps the last 100 of the map (All / Team only); mute is client-side by chat id (`/mute`, `/unmute`, the players list, a click on a name); grey-green server notes for joins, leaves and loadout changes (teammates get name + primary / secondary of an applied change, enemies nothing); bots chat from `data/bots/chat.json` under the host setting `tf_bot_chat` (on / plans / off, a Create Server row): reactions to Everyone at 1 in 4, at most 2 per minute server-wide; team plan lines only when the bot really does it, at most 1 per bot per 20 s and 4 per team per minute, none in the first 5 s after a spawn; zombie-side bots only taunt. A dedicated host uses `tf_say` for a chat note." |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Data file | `data/bots/chat.json` "plans" groups | new content | D6.5 |
| Logs | `TFBOTCHAT line kind=plan`, `TFBOTCHAT skip` (plan reasons) | new | D6.6 |
| Test build | `tf_dev_bot_chat plan <slot> <event> [count place]`, `tf_dev_bot_chat landmarks` | new | raise a plan event through the gates; print the landmarks of the round and each bot's nearest one |

## Environment variables

None.

## Tests to define

All in the test build (`tf_chat_selftest` or `tf_bot_selftest`, as P15co.5 chose):

- `TestPlanAllowed()`: each refusal alone (setting off, no teams mode, no team, zombie side, dead, 4.99 s after spawn, 19.9 s after its last
  plan, team window full) and the allowed case; `plans` and `on` both allow; exactly 20.0 s and 5.0 s allowed.
- `TestTeamPlanWindow()`: 4 lines in 60 s allowed, the 5th refused, allowed again when the first is 60 s old; the two teams are separate;
  reset clears.
- `TestNearestLandmark()`: the nearest within 787 u wins; 788 u -> "near me"; no landmarks -> "near me"; only spawns -> a spawn or "near
  me"; equal distance -> the first in the list (stable).
- `TestNeedsBackup()`: 2 seen, 0 mates, 50 % -> true; 1 seen -> false; 2 seen, 2 mates -> false; 51 % -> false.
- `TestSpotTrigger()` (pure `SpotEdge( seenNow, lastSeenAt, now )`): 0 -> 3 after 8 s quiet -> event with count 3; after 7.9 s -> none;
  staying at 3 -> no new event.
- `TestPlanLines()`: every "plans" group of the shipped `chat.json` parses, has at least 3 lines (the human's list), every `plan-spotted` line
  uses `{count}`, no line has a compass word ("north", "south", "east", "west") or a relative direction ("left", "right", "behind").
- Server `tf_dev_bot_chat plan <slot> plan-spotted 3 "bombsite B"` -> one team line; repeated at once -> `skip why=bot-gap`.
- `TestNavSourcePriority` (existing) keeps passing; every existing bot self-test keeps passing.

### Existing tests that must change

None.

## Files to create / change

Fork `redplane/PrimeXT`:

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_chat.{h,cpp}` | `PlanFacts`, `PlanAllowed`, `TeamPlanWindow`, `Landmark`, `NearestLandmark`, `NeedsBackup`, `SpotEdge`, the plan group names, constants |
| `server/bot/tf_bot_chat_server.{h,cpp}` | `Plan`, `PlanDetail`, the landmarks per round, the per-bot plan state, `tf_dev_bot_chat plan|landmarks` |
| `server/bot/tf_bot_retreat.cpp`, `tf_bot_shield_run.cpp`, `tf_bot_grenade_run.cpp`, `tf_bot_perception.cpp`, `tf_bot_ammo.cpp`, `tf_bot.cpp`, `tf_bot_mission_run.cpp`, `tf_bot_zombie_run.cpp`, `server/tf_bomb*.cpp` (planter hook) | one `Plan( ... )` call at each decision (D6.3) |
| `server/bot/tf_bot.h` | per-bot plan state fields (last plan time, last seen-enemy time, backup flag) |
| test self-test file (P15co.5's choice) | new cases |
| `TACTICAL_FORCE.md` | plan lines: events, gates, landmarks, logs |

hl repository: `content/tactical-force/data/bots/chat.json` ("plans" groups, human-approved), `CLAUDE.md` and the three `.claude/agents/*.md`
wiring blocks (D6.8), the gitlink bump.

## Contract

```cpp
namespace tf_bot_chat {   // added
constexpr float kPlanBotGap = 20.0f, kPlanTeamWindow = 60.0f, kSpotQuiet = 8.0f, kLandmarkRadius = 787.0f, kInFightSeconds = 3.0f, kBackupMateRadius = 1500.0f;
constexpr int kPlanTeamPerMinute = 4, kBackupMinEnemies = 2, kBackupMaxHealthPct = 50;
struct PlanFacts { Setting setting; bool multiplayer, modeHasTeams, onTeam, zombieSide, alive; float now, spawnAt, lastPlanAt; int teamLinesInWindow; };
enum class PlanRefusal : unsigned char { None, Setting, NoTeam, Zombie, Dead, SpawnQuiet, BotGap, TeamWindow };
PlanRefusal PlanAllowed( const PlanFacts &f );
class TeamPlanWindow { public: bool Reserve( float now ); int InWindow( float now ) const; void Reset(); private: float m_t[kPlanTeamPerMinute]; int m_n; };
struct Landmark { const char *name; float x, y, z; };
const char *NearestLandmark( const Landmark *l, int n, float x, float y, float z, float radius );   // "near me" when none
bool NeedsBackup( int seenEnemies, int matesNear, int healthPercent );
bool SpotEdge( int seenNow, float lastSeenAt, float now );
}
namespace tf_bot_chat_server {   // added
struct PlanDetail { int count = -1; const char *place = nullptr; const char *site = nullptr; const char *why = nullptr; };
void Plan( CTfBot &bot, tf_bot_chat::Event e, const PlanDetail &d );
}
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, the host on a team with 4 bot teammates and 5 bot enemies, a second client on the
enemy team.

1. Self-tests: 0 failed (with `TestNavSourcePriority`).
2. Default `de_dust2`, two whole rounds with `tf_bot_chat on`: screenshots of team plan lines with `(TEAM)` and BOT on the host; each
   `TFBOTCHAT line kind=plan` next to its `TFBOT` / `TFBOTZ` decision line in the log (a table in the report: event, decision line, chat line);
   the second client's log never has the host team's plan lines (`TFCHAT say ... slots=` lists only the host's team).
3. Spotted lines with a landmark ("at bombsite B, 3 of them") and with "near me" (screenshots); `tf_dev_bot_chat landmarks` output.
4. Rates over the log: never 2 lines from one bot within 20 s, never 5 lines from one team within 60 s, none within 5 s of a spawn, none
   from a dead bot.
5. `as_` map: "Sticking with the VIP" from an escort; `cs_` / `de_` map without a mission landmark nearby: "near me"; a map without bombsites:
   spawns only.
6. Zombie match: human bots "Falling back to high ground" at the group walk; zombie bots no plan line. Free For All and classic: no plan line.
7. `tf_bot_chat plans`: plan lines yes, reactions no; `off`: none. Single-player: nothing. Real-build smoke run.
8. To the human: the plan line list and the decision-vs-line table.

## Done when

The self-tests pass (bot and navigation tests included), the evidence matches, the human approved the plan lines, both builds succeed,
`TACTICAL_FORCE.md`, hl `CLAUDE.md` and the three wiring blocks carry D6.8; fork PR merged and tagged, hl PR merged.
