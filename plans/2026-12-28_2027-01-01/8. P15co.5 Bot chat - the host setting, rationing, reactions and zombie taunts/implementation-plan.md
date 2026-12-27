# P15co.5 Bot chat: implementation plan

Developer agent, 2026-12-27. The human pre-approved the intermediate gates ("I care about final result"): this plan is written and then implemented without a stop.
One gate stays: the bot line list (`content/tactical-force/data/bots/chat.json`) must be approved by the human before it ships, so the PRs are opened and **not merged**.
Design: `architecture-design.md` (D5.1 to D5.9). Branches: fork `tf/p15co5-bot-chat` from `tf-base-405`; hl `features/p15co5-bot-chat` (own worktree `.claude/worktrees/p15co5`, own dist).

## Changes

Fork `redplane/PrimeXT` (game/primext):

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_chat.{h,cpp}` | new, the pure rules (SyPB notice): `Setting`, `ParseSetting`, `Event` (the design's list plus `WeatherStorm`, placed before `ZombieTaunt` and the plan events), `EventName`, `ForSide`, `KillEvent`, `ReactionGate`, `Roll`, `TypingDelay`, `ChatFile` / `ParseFile`, `Fill` / `Expand` / `PickLine` |
| `server/bot/tf_bot_chat_server.{h,cpp}` | new (SyPB notice): `tf_bot_chat` cvar, file load, per-bot state, scheduled greeting / weather / taunt, Waiting checks, typing queue, `OnKilled`, `OnInfected`, `OnRoundResult`, `OnMatchEnd`, `OnBotGone`, test build `tf_dev_bot_chat` + `tf_dev_bot_chat_chance` |
| `server/bot/tf_bot_manager.cpp` | `RegisterCvars`, `LevelStart`, `Frame`, `OnDisconnect` hooks |
| `server/gamerules/multiplay_gamerules.cpp` | `PlayerKilled` -> `OnKilled`; `GoToIntermission` -> `OnMatchEnd` |
| `server/gamerules/tf_team_mode.cpp`, `tf_zombie_mode.cpp` | `SendMissionResults` -> `OnRoundResult` (the Zombie override does not call the base) |
| `server/tf_zombie_server.cpp` | `Infect` -> `OnInfected` (a zombie bot's taunt) |
| `game_shared/tf_create_server.{h,cpp}` | `BotChat`, `BotChatFromSaved` / `Label` / `Word`, `GameForm::botChat`, `GamePlan::botChat` (apart from `settings`, like `weather`) |
| `menu/tf_create_server_menu.cpp` | the "Bot chat" row (`CTFDropDownStr`) under Bot difficulty, `ui_tf_cs_bot_chat`, executing `plan.botChat`; rows start at y 170 so 15 rows fit; test hooks (`tf_dev_createserver botchat <word>`, click / opendrop `botchat`, `TFCREATESTATE botchat=`) |
| `client/tf_bot_chat_selftest.cpp` (new), `client/tf_create_server_selftest.cpp`, `client/CMakeLists.txt`, `client/hud_spread_debug.cpp` | self-tests (`tf_bot_chat_selftest`, `TestCreateServerBotChat`) |
| `TACTICAL_FORCE.md` | "Bot chat (P15co.5)" section |

hl repository: `content/tactical-force/data/bots/chat.json` (new, human-approved lines), `content/tactical-force/licenses/NOTICE.txt` (SyPB chat model reference), the gitlink bump, this folder.
No weapon is added: no FGD, loadout, back-weapon, ground or ballistics row. Server settings: `tf_bot_chat` (`on` default, `plans`, `off`).

Deviations from the design, found while reading the code (nothing the requirement says changes):
- Spawns are found by polling the bots in `tf_bot_chat_server::Frame` (a bot that became alive; a bot that became a zombie) instead of an `OnBotSpawned` hook: it covers every spawn path (round restart, late join, respawn mode, Zombie infection) with one rule.
- `WeatherStorm` is a group of its own ("weather-storm"): a storm plan has its own lines; rain, snow, night come as designed (priority storm, snow, rain, night).
- `OnInfected`: a zombie's infection of a human is not a death (no `PlayerKilled`), so `tf_zombie_server::Infect` calls it.
- The self-tests are in their own file (`tf_bot_chat_selftest.cpp`, command `tf_bot_chat_selftest`), not in `tf_chat_selftest.cpp`, which the history task edits in parallel.
- The Create Server rows start at y 170 (was 180), kRowH stays 40: 15 rows end at 766.

## Test cases

- `tf_bot_chat_selftest` (new file, client test build): setting parse (on, ` ON `, plans, off, quoted, empty, null, unknown, the allow rules), event names round trip, `ForSide` (zombie side, human side, plan lines, Count), `KillEvent` (20 / 21 / flashed), `ReactionGate` + `SpawnQuietOver` (4.99 / 5.0 s, 2 per 60 s, 60.0 s boundary, clock back, 32 offers, 1000 s sliding scan), `Roll` (1 in 4 over 20000 seeds, 0 / 1, range), `ParseFile` (valid, version missing / 2, not JSON, array, bad group, 101 / 100 characters, non-Latin, unknown placeholder, empty line, wrong section), `Expand` / `PickLine` (1000 picks never repeating, one-line group repeats, unfillable skipped, none usable, only usable line repeats), `TypingDelay` (1.0 to 3.0), constants.
- `tf_create_server_selftest` `TestCreateServerBotChat`: `BotChatFromSaved` (words, case, spaces, label, nullptr, empty, unknown), labels, words, the default form, every value sent and `settings` / `weather` unchanged, five game plays, Fill off, out-of-range, no map.
- Server evidence (test build): `tf_dev_bot_chat say <slot> <event> [force]` per group; `state` counters; a 10-bot match; the log rate script (`TFBOTCHAT line` times).

## Existing tests touched

None. The plan test that pins `settings` (8 names, spectate last) keeps passing: the bot chat word is the separate `botChat` field.

## Database impact, environment variables

None.

## Evidence plan

As in the design (evidence plan 1 to 10): self-tests; a whole Default match of 10 bots with the measured rate; `tf_dev_bot_chat_chance 1` cap; Zombie match; weather; `plans` / `off` and a change mid-match; Create Server row saved and restored; `chat.json` missing and broken; single-player smoke; real-build smoke. Screenshots, logs and the chat log of a whole match go to `evidence/`.

## Result (2026-12-27)

- Fork PR `redplane/PrimeXT` `tf/p15co5-bot-chat` (cut from `tf-base-405`, `origin/master` merged in before the PR: it had moved to the P15cn.2 merge, one include conflict in `tf_team_mode.cpp`, both sides kept). **Not merged and not tagged**: the bot line list (`chat.json`) needs the human's approval first. After approval: merge the fork PR, tag `tf-base-407`, point the hl gitlink at the tag, merge the hl PR.
- hl PR `features/p15co5-bot-chat`: gitlink = the fork branch head (to be moved to the tag), `chat.json`, `NOTICE.txt`, this folder.
- Tests: `tf_bot_chat_selftest` 103 passed, 0 failed; `tf_create_server_selftest` 156 passed, 0 failed (before and after merging master). No existing test changed.
- Builds: test build and real build both compile (the real build after the master merge); real-build smoke: listen server with 4 bots, rounds played, `logcheck --quiet` OK, no Host_Error / Sys_Error.
- Evidence (`evidence/`): `log-excerpts.txt` (every behaviour: the groups, the zombie match, weather once per bot, the setting changed in the match, the file missing / broken / empty, the Create Server row, single-player, real-build smoke), `bot-chat-rates-and-match-log.txt` (the measured rates and the chat log of a whole 5-round 10-bot match), screenshots 01 to 13.
- Changes found while tuning on the 10-bot match (the human's numbers are untouched, 1 in 4, 2 per minute, 5 s, typing 1 to 3 s):
  - with 10 bots the 1-in-4 roll gives about 3.8 candidates a minute against 2 places: the window, not the roll, sets the rate, and the frequent events (kills) took the places so "gg" and round results were almost never said. So: of the 2 places at most 1 goes to a frequent event (`kLowPriorityPerMinute`), the final round's result is replaced by "gg" (a round result is offered 0.5 s late and dropped when the intermission starts), and no bot repeats a line any bot said among the last 3 of the group (`kRecentLines`). Measured after: 1.2 lines a minute, never more than 2 in any 60 s, "gg" said.
  - the Create Server rows are 37 high from y 168 (the Password field is not drawn when its top is within 40 px of the screen bottom: `CMenuField::Draw`); the Bot chat row is a segmented switch (On | Team plans only | Off), not a drop-down (a drop-down list ran off the screen under Bot difficulty).

## Human decisions (2026-12-27)

- Rates: the 1-in-4 chance stays. The three tuning additions above (at most 1 of the 2 places per 60 s for frequent events, the final round's result replaced by gg, no repeat of the last 3 lines of a group) are approved (human 2026-12-27).
- `chat.json` edited as the human asked (human 2026-12-27): natural contractions throughout ("Let's regroup", "I'm here", "That's how it's done", "I didn't see that coming...", "I'll take it", "I'd tell a joke about waiting, but you'd have to wait for it.", "I can't build a snowman", "It's dark out here", "I don't like it", "Don't jump", "You can't run forever" ...); the greeting "Evening, all." removed; the joke "Why did the bot cross the map?..." replaced by "My reaction time is fine. It's the rest of me that's slow." (89 lines now). An apostrophe survives the chat text rules end to end (`tf_chat::Sanitize` keeps `'`, only a typed `"` becomes `'`): `evidence/14-apostrophes-bot-and-typed-lines.jpg`, `evidence/log-apostrophes.txt`.
