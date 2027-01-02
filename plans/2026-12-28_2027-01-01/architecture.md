# Sprint 2026-12-28 to 2027-01-01: architecture (architect)

The stack is the decided one (PrimeXT fork on stock Xash3D FWGS, x64, SP + MP; see the "Project wiring" block). No stack decision is
needed. No database: no entity model or ER diagram. Each phase has a section; the P15co (chat) section is added by its own design pass.

## P15cn: vote for your team at the end of the match, with auto-balance

Author: architect agent, 2026-12-27. Sources: `goal.md` (approved 2026-12-28, 14 of 14), `features.md` F1 to F3, task folders 1 to 3.
Designs: `1. P15cn.1 .../architecture-design.md`, `2. P15cn.2 .../architecture-design.md`, `3. P15cn.3 .../architecture-design.md`.

### 1. Findings (verified in the code at `tf-base-392`)

- **The vote** (`game_shared/tf_map_vote.{h,cpp}`, pure; `server/tf_map_vote_server.{h,cpp}`; `client/tf_map_vote_client.cpp`; `menu/tf_vote_menu.cpp`):
  `enum class Stage { None, Result, Play, Map, Show, Finished, Weather = 6 }` with `Order()` for chronology (never `<` / `>`), `Timeline { begin,
  playEnd, mapEnd, weatherEnd, showEnd }`, `MakeTimeline( now, hold[, weatherStage] )`, `CloseStage`, `EarlyClose`, the `TFVote` message
  (`Encode` / `Decode`, 192 bytes, `KnownStage` = 0..6), the cvar bridge `tf_vote_state` / `tf_vote_options`. The server walks the stages in
  `Frame()` (`NextStage`), enters each with `EnterPlay` / `EnterMap` / `EnterWeather` / `EnterShow`, sends **per player** (`SendTo`, so a
  per-player context is possible), refuses bot votes (`TryVote`: `why=bot`), drops a leaver's vote (`OnDisconnect`), and returns an `Outcome`
  that `CHalfLifeMultiplay::Think` passes to `ChangeLevel( map, tfMode, weatherVote )`; the weather result reaches the next map through the
  one-shot cvar `tf_weather_vote`, read and cleared in `tf_weather_server::BeginMap` (called by `InstallGameRules`).
- **Teams** (`server/gamerules/tf_team_mode.cpp`): `CTeamModeBase::AssignTeam` (called first in `CBasePlayer::Spawn` while the player is
  `Unassigned`) reads the hidden user-info key `_tfteam` (`tf_team_choice`) and gives that team with no balance check, else
  `tf_teams::AutoAssign( rebels, sf )` (smaller team, tie Rebel) over `CountTeams`. Bots go through `RequestTeam( pl, arg, "bot" )` from
  `tf_bot_manager::Add` with `tf_bot_join_team` (`any` / `rebel` / `sf`, `tf_bot::ParseTeamArg`). Default (bomb, VIP, elimination), Team
  Deathmatch and Ghost (an overlay on the Default mission modes; Rebel = ghost) all use `CTeamModeBase::AssignTeam`; Zombie and FFA override it.
- **Level change:** the server DLL stays loaded; a human keeps his client slot (entity index) and his **user id** across `changelevel`
  (engine `SV_New_f` calls `ClientConnect` again for the same `client_t`; `userid` is set only on a new connection). **Every bot is dropped**
  and the bot quota re-adds bots about 2 s after the level start (`tf_bot_manager::LevelStart`, `g_expectedBack`, `tf_bot::kReturnWindow` 60 s).
- **Centre text and chat today:** `UTIL_HudMessage` (`hudtextparms_t`, any hold time) and `ClientPrint( HUD_PRINTTALK )` -> `CHudSayText`.
  The P15co chat (tasks 4 to 9) is not in yet; P15co.4 rewires server notes, including this phase's moved line.

### 2. Approach

```
Frame():  Result -> Play -> Map -> Team (10 s; only when the next map will have teams) -> Weather (unless host Off) -> Show (per-player "Your team: X") -> Finished
                                    |  close: tf_team_vote::Decide( humans' picks + order, bots, tf_bot_join_team, seed )  (P15cn.2)
Outcome.teamPlan --> tf_team_vote_server::Commit( plan )  (static in the server DLL, survives changelevel)
InstallGameRules --> tf_team_vote_server::BeginMap( res, multiplayer ): plan active only for the voted map, multiplayer, a team mode; else dropped
CTeamModeBase::AssignTeam --> PlannedTeam( slot + userid ) first; CountTeams adds the planned humans not arrived yet (60 s) so early bots stay fair
first time alive + HUD ready --> moved human: centre text 5 s + chat line, once (P15cn.3)
```

### 3. Module map (fork `redplane/PrimeXT`)

| Module | Kind | Owner task | Role |
|---|---|---|---|
| `game_shared/tf_map_vote.{h,cpp}` | pure, changed | P15cn.1 | `Stage::Team = 7`, `Timeline::teamEnd`, `SkipStage`, `IsVoteStage` / `IsScreenStage`, Team context, "your team" suffix |
| `game_shared/tf_team_vote.{h,cpp}` | pure, new | P15cn.1 (stage rules, labels), P15cn.2 (`Decide`, reservation), P15cn.3 (`MovedText`, `ShouldNotify`) | every rule of this phase, engine-free; compiled into server, client (self-test) and menu |
| `server/tf_map_vote_server.{h,cpp}` | changed | P15cn.1, P15cn.2 | the Team stage, picks with order, decision at close, `Outcome::teamPlan` |
| `server/tf_team_vote_server.{h,cpp}` | new | P15cn.2, P15cn.3 | the plan across the level change, apply, reservation, notify |
| `server/gamerules/tf_team_mode.cpp`, `gamerules.cpp`, `multiplay_gamerules.cpp`, `client.cpp` | changed | P15cn.2, P15cn.3 | hooks |
| `client/tf_map_vote_client.cpp`, `menu/tf_vote_menu.cpp` | changed | P15cn.1 | the screen |
| `client/tf_team_vote_selftest.cpp` | new (test build) | P15cn.1 to 3 | `tf_team_vote_selftest` |

### 4. Cross-cutting

- **Logging (both builds):** `TFVOTE stage=team ...`, `TFVOTE vote ... stage=team`, `TFVOTE team player=<i> pick=<rebel|sf|random|none> order=<n>`,
  `TFVOTE close stage=team why=<time|all-voted>`; `TFTEAMVOTE decide|place|commit|plan|apply|reserve|notify ...`; `TFTEAM assign ... why=vote|vote-random|vote-moved`.
- **Test build only:** `tf_team_vote_selftest` (client), new cases in `tf_map_vote_selftest`, `tf_test_mapvote` additions, `tf_test_teamvote` (server).
- **SP:** no vote, so no plan; `BeginMap` drops any pending plan in single-player (`why=singleplayer`). Bots never vote and never get a message.
- **Config:** no new cvar, no environment variable. The plan is process memory, not a cvar (several players, slot + user id keys).
- **Compatibility:** a client older than this build refuses the unknown stage byte 7 (`TFVOTE client bad message`) and simply shows no
  Team screen; its player is placed as a non-voter. `tf_version.h` is not changed (agents never change it unasked).

### 5. Task order and status

| Order | Task | Depends on | Status |
|---|---|---|---|
| 1 | P15cn.1 Team stage | none | **BLOCKED - awaiting human confirmation** of two existing self-test assertions (stage byte 7 becomes known) and one existing dev-test walk |
| 2 | P15cn.2 Placement and auto-balance | 1 | ready (after 1) |
| 3 | P15cn.3 Moved-player message | 2 | ready (after 2) |

## P15co: in-game text chat (Everyone / Teammates, history, mute, bots that talk)

Author: architect agent, 2026-12-27. Sources: `goal.md` section P15co (approved 2026-12-27, 13 of 13), `features.md` F4 to F9, task folders 4 to 9.
Designs: `4. P15co.1 .../architecture-design.md` to `9. P15co.6 .../architecture-design.md`. The human pre-approved the designs of this feature
("I care about final result"); the points the requirement did not settle are listed in section 6 below and in each design's "Choices" table.

### 1. Findings (verified in the code at `tf-base-392` and the engine submodule)

- **Stock chat:** `Host_Say` (`server/client.cpp`) answers the client commands `say` / `say_team`, one message per `CHAT_INTERVAL` 1.0 s
  (`player.h`, `m_flNextChatTime`), receivers chosen with `PlayerRelationship == GR_TEAMMATE`, sent as `SayText` (byte sender, string
  "\x02name: text"); the client draws it with `CHudSayText` (`client/saytext.cpp`, 5 lines, `hud_saytext_time` 5 s, `misc/talk.wav` at full
  volume). `HUD_PRINTTALK` text (`ClientPrint`, `TextMsg`) lands in the same element (`client/text_message.cpp`). Today `HUD_PRINTTALK` carries
  only the loadout notices (`tf_loadout_server.cpp`) and the as_ ban notice (`tf_vip_server.cpp`); `ClientDisconnect` sends "- X has left the
  game" and the name change "* X changed name to Y" as `SayText`; `CHalfLifeMultiplay::InitHUD` prints "X has joined the game" as `HUD_PRINTNOTIFY`.
- **Engine `say` on a dedicated server** is the engine's own `SV_ConSay_f` (registered only on a dedicated host, not overridable): it
  `svc_print`s "<hostname>: text" to every client console. Neither DLL sees it, and the engine may not be edited (see section 6, Q-A).
- **Keys:** in `key_menu` the engine sends key-up events to the menu only (`in_keys.c` `Key_Event`), so a `+forward` held when a menu opens
  stays down; the client must release its buttons itself when it opens the chat. Options > Controls (mainui `menus/Controls.cpp`) lists
  `gfx/shell/kb_act.lst` and resets to `gfx/shell/kb_def.lst`; the mod ships neither, so Half-Life's `valve/gfx/shell/*.lst` are used
  (ENTER `+attack`, y `messagemode`, u `messagemode2`). `config.cfg` is executed after both DLLs are loaded, and mainui's frame hook
  (`ModHooks::SetFrameCallback`, `UI_UpdateMenu`) runs every frame whether a menu is shown or not.
- **Menu / client bridge:** the menu DLL cannot read user messages; every TF in-game screen (vote, loadout) reads client cvars the client DLL
  writes and answers with console commands (`tf_map_vote_client.cpp`). A cvar holds a string of any length unless it is flagged
  `FCVAR_PRINTABLEONLY` / `FCVAR_NOEXTRAWHITESPACE` (`cvar.c`). A screen shown with `ui_renderworld 1` keeps the game and the HUD drawn behind
  it (`CTFVoteMenu::Show`).
- **Identities:** a human keeps his engine user id through a level change and gets a new one on every new connection; every bot is dropped
  at a level change (`SV_InactivateClients`, before `ServerDeactivate`) and the quota re-adds new bots about 2 s later (`tf_bot_manager`).
- **Colours:** `tf_tdm_rules::HudColour` / `HudColourForTeamName` (Rebel / Zombie 255 110 90, Special Force / Human 110 165 255); a player
  on no team is drawn in `TF_NoTeamColor()` (`client/death.cpp`), the player's HUD colour (default soft white 235 235 235 since the HUD
  recolour), by the kill feed and the scoreboard.
- **Bots:** no chat in the port. SyPB (`CCNHsK-Dev/SyPB` @4c364fb, `SyPB_BOT/source/chatlib.cpp`, `basecode.cpp`, `control.cpp`) chats from
  a file of lines per event (`g_chatFactory[CHAT_KILL|DEAD|HELLO|PLANTBOMB|...]`), a per-bot talkativeness (`chatDelay` 3.8 to 10 s,
  `chatProbability`), a per-bot 10 s and a server-wide 5 s gap (`m_lastChatTime`, `g_lastChatTime`), a list of recently used lines it does not
  repeat, a 20 % greeting on join, and a message queue processed in the bot's think. The real decisions the plan lines follow exist:
  `BeginRetreat( why )` (`tf_bot_retreat.cpp`), the shield flank (`FlankStep`, `m_flankUntil`), `DecideAmmo` (`tf_bot_ammo.cpp`), the task
  stack (`TaskId::PlantBomb`, `DefuseBomb`), the mission roles (`Role::Fetch`, `Escort` with `m_vipActive`), the Zombie human groups
  (`TFBOTZ group-join`, `upgrade-go`), perception (`tf_bot_perception`).

### 2. Approach

```
 Enter (bind "tf_chat")             client DLL: tf_chat_client                       menu DLL: menu_tfchat_ingame (CTFChatMenu)
   MP only, in game  ------------>  release every +button, write tf_chat_state /  --> reads the cvars, text field (127, Latin only),
                                    tf_chat_history / tf_chat_roster, open menu       Tab / "To:", Enter, Esc, history, filter, players, mute
                                    <-- tf_chat_send <ch> (text in cvar tf_chat_input), tf_chat_closed <ch>, tf_chat_filter, tf_chat_mute <id>
   "/mute name" handled here (P15co.3); otherwise  pfnServerCmd( say | say_team "text" )
                                                         |
 server DLL: tf_chat_server::Say  -- sanitize, flood gate 10 / 5 s, receivers (tf_chat::Receives, team at send time) --> TFChat to each receiver
            tf_chat_server::Note  -- server notes (flood, joins, leaves, loadout, moved player, tf_say)                --> TFChat (kind Note)
            tf_bot_chat_server    -- bot reactions (P15co.5) and team plan lines (P15co.6) through the same Say path
 client: TFChat --> history ring (100, P15co.2), floating lines (6, 12 s, CHudChat), tick misc/talk.wav, mute filter (P15co.3)
```

Single-player never takes this path: `tf_chat` does nothing, the server keeps the stock `Host_Say` / `SayText`, and `CHudSayText` keeps
drawing `HUD_PRINTTALK` exactly as today.

### 3. Module map (fork `redplane/PrimeXT`; `game_shared` modules are pure, engine-free and checked by `tf_chat_selftest`)

| Module | Kind | Task | Role |
|---|---|---|---|
| `game_shared/tf_chat.{h,cpp}` | new | P15co.1 | constants, `Channel`, `LineKind`, `Sanitize`, `TeamChannelAllowed`, `Receives`, `FloodGate`, the `TFChat` / `TFChatRoster` wire, `FloatAlpha`, chat ids |
| `game_shared/tf_chat_bridge.{h,cpp}` | new | P15co.1 (state), P15co.2 (history), P15co.3 (roster) | the client-to-menu cvar texts, encode / decode |
| `game_shared/tf_chat_history.{h,cpp}` | new | P15co.1 (ring, floating), P15co.2 (filter, view, scroll) | the per-map line store and its views |
| `game_shared/tf_chat_mute.{h,cpp}` | new | P15co.3 | mute set, slash commands, name resolve, confirmation texts |
| `game_shared/tf_chat_notes.{h,cpp}` | new | P15co.4 | join / leave / loadout texts and who gets them |
| `game_shared/bot/tf_bot_chat.{h,cpp}` | new | P15co.5, P15co.6 | setting, events, gates, the line file, picking and filling lines, landmarks, backup rule |
| `server/tf_chat_server.{h,cpp}` | new | P15co.1, P15co.3 (roster), P15co.4 | say / note / roster / `tf_say` / logs / `tf_test_chat` |
| `server/bot/tf_bot_chat_server.{h,cpp}` | new | P15co.5, P15co.6 | file load, event hooks, queue, gates, logs, `tf_dev_bot_chat` |
| `client/tf_chat_client.{h,cpp}`, `client/hud_chat.cpp` | new | P15co.1 to P15co.3 | messages, commands, the cvar bridge, the floating lines |
| `client/tf_chat_selftest.cpp` | new (test build) | every task | `tf_chat_selftest` |
| `menu/tf_chat_menu.{h,cpp}` | new | P15co.1 to P15co.3 | the chat box screen |
| `menu/tf_menu_hooks.cpp`, `menu/tf_create_server_menu.cpp`, `game_shared/tf_create_server.{h,cpp}` | changed | P15co.1 (keys), P15co.5 (Bot chat row) | |
| hl `content/tactical-force/gfx/shell/kb_act.lst`, `kb_def.lst` | new | P15co.1 | the Chat row, Enter = `tf_chat`, no `messagemode` rows |
| hl `content/tactical-force/data/bots/chat.json` | new | P15co.5, P15co.6 | our English bot lines (human-approved) |

### 4. Network messages, cvars, commands

| Name | Kind | Task | Contract |
|---|---|---|---|
| `TFChat` | user message, variable (<= 170 bytes) | P15co.1 | byte kind (0 player line, 1 note), byte flags (bit0 team channel, bit1 bot), byte sender slot (0 = none), long chat id (sender or note subject, 0 = none), byte team (0 none, 1 Rebel, 2 Special Force), string name (<= 31), string text (<= 150) |
| `TFChatRoster` | user message, variable | P15co.1 (session, self), P15co.3 (entries) | byte op (0 full, 1 put, 2 remove), [full: long session, byte your slot, long your chat id], then entries: byte slot, long chat id, byte flags (bit0 bot) |
| `tf_bot_chat` | server cvar, `FCVAR_SERVER` | P15co.5 | `on` (default) / `plans` / `off`; read at every bot line |
| `ui_tf_cs_bot_chat` | menu cvar, archived | P15co.5 | the Create Server row, saved like the others |
| `ui_tf_keys_rev` | menu cvar, archived | P15co.1 | 1 once the one-time key change ran |
| `tf_chat_state`, `tf_chat_history`, `tf_chat_roster`, `tf_chat_input`, `tf_chat_open` | client cvars, not archived | P15co.1 to P15co.3 | the bridge (section 2) |
| `tf_chat`, `tf_chat_send`, `tf_chat_closed`, `tf_chat_filter`, `tf_chat_mute`, `tf_chat_unmute` | client commands | P15co.1 to P15co.3 | |
| `menu_tfchat_ingame`, `menu_tfchat_close` | menu commands | P15co.1 | |
| `say`, `say_team` | client-to-server commands (kept) | P15co.1 | multiplayer: `tf_chat_server::Say` |
| `tf_say <text>` | server console command | P15co.1 | a grey-green server note to everyone (Q-A) |
| `tf_test_chat`, `tf_dev_chat`, `tf_dev_chat_menu`, `tf_dev_bot_chat`, `tf_chat_selftest`, `tf_dev_bot_chat_chance` | test build only | all | |

### 5. Cross-cutting

- **Logging (both builds, `ALERT( at_console )` / client `Con_DPrintf`):** `TFCHAT say|refuse|note|roster|tfsay`, `TFCHAT client recv|send|mute`,
  `TFCHATMENU open|close|send`, `TFKEYS migrate`, `TFBOTCHAT line|file` (and `TFBOTCHAT skip` at `at_aiconsole`).
- **Security / trust:** the server never trusts the client's text: it sanitises again (Latin 32..126, trim, 127), chooses the receivers itself
  and refuses a team line from a player with no team; the menu passes the text through a cvar (never through a parsed command line), the
  client sends it with `pfnServerCmd` (one command, no `;` split), a typed `"` becomes `'`.
- **SP / MP:** every server path checks `g_pGameRules->IsMultiplayer()`; the client checks `GetMaxClients() > 1`. Bots are multiplayer only.
- **Config:** no environment variable. The only real-game settings are `tf_bot_chat` and its Create Server row.
- **Compatibility:** an older client ignores the two new messages (it shows no chat); `tf_version.h` is not changed.
- **Docs:** each task adds its part to `TACTICAL_FORCE.md` ("In-game chat (P15co)"); P15co.6 (the last) adds one Conventions sentence to hl
  `CLAUDE.md` and the three agent wiring blocks (kept identical).

### 6. Points the requirement did not settle (decided here; the human may overrule)

| # | Point | Decision |
|---|---|---|
| Q-A | **Dedicated server `say`** (F4 AC) cannot become a chat note without an engine edit: the engine's own `SV_ConSay_f` owns `say` on a dedicated host and prints to the client consoles only. | The server DLL adds `tf_say <text>` (dedicated console, listen host console, rcon) which sends the grey-green note "<hostname>: <text>" to everyone. The engine `say` keeps its console-only print. **Requirement-level question for the human:** accept `tf_say` in place of `say` for this AC. |
| Q-B | "HUD yellow" for players with no team vs "the same colours as the kill feed" | The kill feed's no-team colour, `TF_NoTeamColor()` (the player's HUD colour, default soft white since the HUD recolour), so chat, score and kill feed agree. |
| Q-C | Italic notes | The open box draws notes in italics if the menu font can (else upright); the floating HUD lines use the engine console font, which has no italics: grey-green upright. Judged on screenshots. |
| Q-D | Bots are re-created at every map change | A bot's chat id comes from its name (bit 31 set), so a muted bot stays muted on the next map; a re-populating bot after a map change makes no join note; a bot's leave note only when the bot manager removed it. |
| Q-E | Box open when the vote screen opens | The chat box closes (text dropped, nothing sent) before the vote screen shows; death, a round restart and the kill cam keep it open. |
| Q-F | "Lucky kill", "needs backup", "flanking", "near" | Lucky kill: the bot had at most 20 health or was flashed. Backup: it sees at least 2 enemies, more than the teammates within 1500 u, and has at most 50 % health. Flank: the shield flank (FlankStep) and the push after its flash; the split attack is not announced. Landmark: within 20 m (787 u) of the spotted enemies' centre. |
| Q-G | Timing of bot lines | Plan lines are sent at once (the decision moment); reactions after a 1 to 3 s typing delay (SyPB's queue). |
| Q-H | The channel "used last" | The channel selected when the box last closed (Enter or Esc), per server connection. |

### 7. Task order and status

| Order | Task | Depends on | Status |
|---|---|---|---|
| 4 | P15co.1 Send and receive chat | none | ready (Q-A to be confirmed by the human; the rest of the task does not wait) |
| 5 | P15co.2 Chat history | 4 | ready (after 4) |
| 6 | P15co.3 Mute a player | 5 | ready (after 5) |
| 7 | P15co.4 Server notes | 6 | ready (after 6) |
| 8 | P15co.5 Bot chat: setting, rationing, reactions, taunts | 4 | ready (after 4; parallel with 5 to 7) |
| 9 | P15co.6 Bot team plan lines | 8 | ready (after 8) |

No existing test changes in any P15co task (each design lists why).

## P15cp: Zombie bots are braver, faster and harder to hold off (the human's Zombie feedback, 2026-12-28)

Author: architect agent, 2026-12-28. Source: the human's four items of 2026-12-28 and his addition about lone humans (quoted in each task's
`description.txt`, drafted by the architect; no product-owner pass yet). Code read at fork `tf-base-416`. Designs: tasks 10 to 14.
**Decisions approved by the human 2026-12-28** ("1. A", "About the rest, I approve"): Q4.1 = option A, Q2.1 = (b), Q3.1 = (b), the P15ci.6 rule
replacements and the listed existing test changes.

### 1. Findings (root causes in the code)

- **Grenade fear** (item 1): `ZombieDodgeFrag` steps out of every live frag's radius whatever the health (2500 HP vs 150 max frag damage);
  a flashbang blind starts the generic `Retreat` task; a blast hit from an unseen thrower starts `AnswerHit` (stand and turn) then `SeekCover`.
- **Hesitation** (item 2): the Swarm phase walks every zombie to a hidden gather point and waits for 3 zombies or 10 s; the Surprise stalk walks
  (68.75 u/s, half crouched) within 20 m straight line of any human; crouched 5 s waits when a plan fails; the hit reaction stops and turns;
  the knife approach waits for the reaction time; the flee / heal takes a zombie out for about 15 s at 30 % health.
- **High ground** (item 3): the stalk walk covers the whole balcony route (the human above is within 20 m straight line); a failed climb avoids
  the only route for 30 s, 60 s or the whole round; zombie failures under fire are fed to the per-map climb learning and can close the link for
  180 s; the shove pushes zombies off the 4 u moulding or out of a jump.
- **Knockback** (item 4): a running bot re-accelerates at once, so the old shove cost a zombie about 19 % of his run under one shooter.
- **Lone humans** (addition): no rule looks at what a zombie sees of a human's company or weapons; `PickIsolatedHuman` uses server positions
  only in the Surprise phase, and the Swarm phase ignores a lone human outside the target group unless he is within 10 m.

### 2. Module map (fork; pure rules in `game_shared`, checked by the client self-tests)

| module | P15cp change |
|---|---|
| `game_shared/bot/tf_bot_zombie` | `FragExpectedDamage`, `ZombieFragLethal` (cp.1); `ZombiePlanFor`, `ZombieMayFlee`, Gather removed (cp.2); `KitFromVisible`, `HumanAlone`, `PickHighValue` (cp.5) |
| `game_shared/bot/tf_bot_combat` | `MeleeFireInput::approachUnaimed` (cp.2) |
| `game_shared/bot/tf_bot_climb` | `ZombieLinkAvoidS`, `ZombieReportsLink`, `TryCounts` (cp.3) |
| `game_shared/tf_knockback` | the zombie constants, option A (cp.4); `InAirOnClimb`, `OnNarrowLedge`, `ShoveAllowedClimbing` (cp.3) |
| `server/bot/tf_bot_zombie_ai_run.cpp`, `tf_bot_zombie_team.cpp` | the zombie plan, swarm without gather, high-value targets |
| `server/bot/tf_bot_perception.cpp` | the visible kit of a seen player (cp.5) |
| `server/bot/tf_bot_react_run.cpp`, `tf_bot_retreat.cpp`, `tf_bot_brain.cpp` | zombie-bot gates: no hit reaction, no blind retreat, no low-health cover, approach before the reaction |
| `server/bot/tf_bot_climb_run.cpp`, `tf_bot.cpp`, `tf_bot_reroute_run.cpp` | zombie climb retry and report gates |
| `server/tf_zombie_server.cpp` | the climb-aware shove (cp.3; every zombie, bot or human player) |
| `server/bot/tf_bot_zombie_test.cpp`, `tf_bot_zreach_test.cpp`, `server/tf_zombie_test.cpp` | stages (test build) |

### 3. Cross-cutting

Multiplayer only (bots and the Zombie match). Waypoints always win (nothing added to a graph; `TestNavSourcePriority` kept). A bot judges
"sees" by its own perception; server positions only where the bot exemption (P13q) already allows them; nothing new is sent to clients.
Test build for evidence (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, own dist), a real-build smoke per PR. No database,
no API, no environment variable, no new real-game cvar, `tf_version.h` untouched, no weapon. CLAUDE.md and the three agent wiring blocks change
with P15cp.4 (new numbers) and P15cp.3 (the climb clause); the drafts are in those designs and are applied by the developer.

### 4. Open questions

None. P15cp.5's distances (alone 10 m / kept to 6 m, 40 m Light, 25 m Armed, keep the target within 3 m) are the architect's choices and can
be changed by the human at the design confirmation.

### 5. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 10 | P15cp.1 Zombie bots are not afraid of grenades | - | ready |
| 13 | P15cp.4 Stronger knockback on zombies | - | ready (approved by the human 2026-12-28; option A) |
| 11 | P15cp.2 Zombie bots rush and swarm without pauses | 10 | ready (approved by the human 2026-12-28) |
| 12 | P15cp.3 Zombie bots reach high ground faster | 11, 13 | ready after 11 and 13 (approved by the human 2026-12-28; Q3.1 = b) |
| 14 | P15cp.5 Zombie bots go for lone humans | 11 | ready after 11 (new 2026-12-28; design to confirm) |

## P15cq: hostage rescue, second pass (decisions H54-H80)

Originally `hostage-rescue-p15cq/architecture.md`, merged here by P15cq.11 (the standalone file now only points here).

Author: architect agent, 2026-12-28. Source: `proposal.md` (this folder), decisions H54-H80 approved by the human 2026-12-28 (nothing pending). Code read at fork `tf-base-416` (main checkout `game/primext`). This file is the sprint-level design of the P15cq series; it was merged into this file by P15cq.11. Per-task designs: tasks 15 to 25 of this sprint folder.

### 1. Stack, data, API, configuration

- Stack unchanged (PrimeXT fork on stock Xash3D FWGS, x64, multiplayer for every P15cq rule: hostage rescue is multiplayer only, H3).
- **Database:** none (no persistent data; the hostage memory is per map, in memory, H31). No ER diagram.
- **HTTP API:** none. **Network:** one new radar entry flag (P15cq.7) and one new kill cam message type (P15cq.8), both inside existing user
  messages; the hostage's characteristic is never sent (H14).
- **Environment variables:** two new optional variables read only by `scripts\import-dev-assets.bat` (P15cq.2): `TF_HOSTAGE_EP1_DIR` and
  `TF_HOSTAGE_CSO_DIR`. No game-side variable, no new real-game cvar. `tf_version.h` untouched.

### 2. Module map (fork `redplane/PrimeXT`; `game_shared` is pure and checked by the client self-tests)

| Module | P15cq change | Task |
|---|---|---|
| `game_shared/tf_hostage_ban.h` | loadout verdict per team (Rebel: + frag, - flashbang; Special Force: - frag) and the pick-up verdict (Rebel: nothing; Special Force: frag) | cq.1 |
| `server/gamerules/tf_mode.h`, `tf_hostage_mode.cpp`, `server/tf_vip_server.*` | `ITfGameMode::PickupBanned` (default `WeaponBanned`), used by the pick-up refusal and the bots' pick-up targets | cq.1 |
| `game_shared/bot/tf_bot_pickup.h` (new) | which visible weapon a bot goes for: the strongest reachable one (`PickBestItem`) | cq.1 |
| `server/bot/tf_bot_perception.cpp`, `tf_bot_brain.cpp` | the Rebel hostage-round pick-up (no cvar gate, guard role allowed, strongest within a 15 m route) | cq.1 |
| `game_shared/tf_hostage_rules.*` | `ModelFor( Trait, variant )`, `ModelVariants`, the new `Seq` roles and names, `DeathRoleFor`, `FlinchRoleFor` | cq.2 |
| `game_shared/tf_hostage_control.*` (new) | `Control` state, `Transition`, `BeingRescued`, `RadarTeam`, `RescuableInZone`, `DecideRebelUse` | cq.3 |
| `game_shared/tf_hostage_memory.*` | the penalty list (`Punish`, `IsPenalised`, `TakePenalised`), `PunishmentsFor`; H34 removed | cq.4 |
| `game_shared/tf_round_rules.*` | `HostageCounts::lastKilledLed`; `DecideHostage` row (a) (H60) | cq.4 |
| `game_shared/tf_hostage_lost.*` (new) | what a Lost hostage does per trait (`LostPlanFor`, `GoesHome`) and the zone seeking (`SeesZoneFor`, `ZoneRunReaction`, `CowardPick`) | cq.5, cq.6 |
| `server/npc/npc_hostage.*` | the model per trait, the new poses, the control state, the Rebel's Use, Lost / going-home / zone-run services | cq.2, 3, 5, 6 |
| `server/tf_hostage_server.*` | hold spots, control snapshot, punishments, round facts, radar list | cq.3, 4, 7 |
| `game_shared/tf_radar_rules.h`, `server/tf_radar.cpp`, `client/minimap_markers.*` | `kFlagHostage` (bit 7), per-team hostage entries, the marker | cq.7 |
| `game_shared/tf_killcam.*`, `server/tf_killcam_server.cpp`, `client/tf_killcam_client.cpp` | `MsgType::Npc` (12), `NpcSample`, the NPC track and its puppets | cq.8 |
| `game_shared/bot/tf_bot_hostage.*`, `server/bot/tf_bot_hostage_run.cpp`, `tf_bot_team.cpp`, `tf_bot_mission_run.cpp` | guard share 100 %, 15 m, the leash, hunters (`HunterPick`), strays home, protected hostages (hold fire, frag care) | cq.9 |
| `game_shared/bot/tf_bot_flank.*`, `server/bot/tf_bot_flank_run.cpp` | up to 3 routes (`RoutesDistinct`, `DealRoutes`), group holds and the joint push | cq.10 |
| `scripts/import-dev-assets.bat` (hl) | the four model rows, the CZ hostage rows removed | cq.2 |

### 3. Cross-cutting

- **Same rules for humans and bots** (bots go through the same `Call` / `Use`, the same punishments and the same pick-up verdict).
- **Single-player:** hostages are removed there (H3); no P15cq rule runs. The weapon rules apply only in `Mode::HostageRescue`.
- **Ghost on cs_ maps:** the Ghost weapon rule (P15cf.6) is checked first and wins; ghost Rebel bots keep their P15cf behaviour (no guard /
  hunter change); the hostage behaviour and the punishments apply as in Default.
- **Anti-wallhack:** hostage radar entries go only to the controlling team; the H24 culling of a following hostage is unchanged; the kill cam
  gates hostages by the killer's view like players.
- **Waypoints always win:** every new route (Lost runs, zone runs, Rebel leads, Special Force routes) uses `tf_nav_world` on the source
  `tf_nav_source::Choose` picked; nothing is added to a graph; `TestNavSourcePriority` kept.
- **NPC death on the floor:** every new death sequence goes through the shared NPC corpse rule; P15cq.2 shows it.
- **Logs:** `TFHOSTAGE` (control, penalty, lost, zone-run), `TFLOADOUT hostage-ban` (loadout and pick-up), `TFBOTH` (guard, leash, hunt,
  stray, pickup), `TFBOTFLANK` (routes), `TFRADARHOSTAGE`, `TFKILLCAM npcs`.
- **Build / evidence:** test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, own dist; one real-build smoke per PR.
- **Self-tests that change** are approved by the human (H80); each design lists them.

### 4. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 15 | P15cq.1 Weapon rules of a hostage round | - | done |
| 16 | P15cq.2 New hostage models per characteristic | - | done |
| 17 | P15cq.3 Hostage control | 16 | done |
| 18 | P15cq.4 Killing a hostage: punishments and the round result | 17 | done |
| 19 | P15cq.5 When its leader is killed | 16, 17 | done |
| 20 | P15cq.6 Hostages run to a rescue zone they see | 19 | done |
| 21 | P15cq.7 Hostages on the minimap | 17 | done |
| 22 | P15cq.8 Hostages in the kill cam | 16 | done |
| 23 | P15cq.9 Rebel bots defend the hostages | 15, 17, 18, 19 | done |
| 24 | P15cq.10 Special Force bots attack by different routes | 23 | done |
| 25 | P15cq.11 Acceptance and documents | all | done (P15cq.11) |

All eleven tasks (and P15cq.2a, the corpse on a ledge) are merged; the acceptance is `25. P15cq.11 Acceptance and documents/evidence.md`.


## P15cr: Zombie Survivor, zombie healing and the free sprint, spare and bought magazines

Author: architect agent, 2026-12-29. Source: `zombie-survivor-p15cr/goal.md` (APPROVED by the human 2026-12-29, 18 of 18; Q13 changed: an extra
magazine costs rifle 3, marksman 3, sniper 4) and `features.md` F10-F15. The human's standing authorisation ("Go ahead and I only care about the
final result") covers this design, its decisions and the existing self-tests it changes (each design lists them). Code read at fork
`tf-base-433` (`d911bbe9`). Per-task designs: tasks 27 to 32.

### 1. Stack, data, API, configuration

- Stack unchanged (PrimeXT fork on stock Xash3D FWGS, x64). Everything Zombie is multiplayer only; the magazine rule is single-player and
  multiplayer (one code path: `tf_loadout_server::Equip`, called by both rules classes).
- **Database:** none. **HTTP API:** none. **Environment variables:** none new. `tf_version.h` untouched.
- **New real-game server cvars (task 30):** `tf_zombie_type` (`classic` | `survivor` | `mix`, default `classic`, `FCVAR_SERVER`) and the
  internal one-shot `tf_zombie_type_vote` (`""`, set only by the end-of-match vote, read and cleared at the next map load). **New menu cvar
  (task 31):** `ui_tf_cs_zombie_type` (archived). **New published key (task 31):** `sv_tf_zombie_type` (the server list; optional, an older
  menu ignores it).
- **Network changes:** `TFZombie` state message gains two trailing bytes (task 30: round kind, type flags); clientdata `vuser2.y` carries "the
  viewed player's sprint is running" (task 27); the physics info key `tfsv` marks a living survivor (task 30); `AmmoX` carries a short instead
  of a byte (task 28: a reserve can pass 254); the loadout wire gains version 4 with two extra-magazine fields (task 29, written only when a
  count is not 0); the `TFVote` Play stage may carry a second row (task 31, packed like the Weather stage's two rows).
- **Profile file:** `loadouts.json` gains optional `primaryMags` / `secondaryMags` per loadout (task 29); a file without them loads with 0;
  `kFormat` stays 1.

### 2. Module map (fork `redplane/PrimeXT`; `game_shared` is pure and checked by the client self-tests)

| Module | P15cr change | Task |
|---|---|---|
| `game_shared/tf_zombie_rules.*` | `kHealCapPercent` 50, `HealCap`, `HealStep` capped at half the start health | 27 |
| `game_shared/tf_zombie_class.*` | the Classic sprint costs 0 HP; `SkillTry` refuses on health only for a row with a cost | 27 |
| `game_shared/tf_sprint_fx.*` (new) | the screen effect's ramp (15 degrees, 0.3 s in, 0.5 s out) and the streak geometry | 27 |
| `client/tf_sprint_fx_client.*` (new), `client/hud_update.cpp`, `client/hud_redraw.cpp`, `client/entity.cpp` | the wider view and the streaks, from clientdata `vuser2.y` | 27 |
| `server/client.cpp`, `server/tf_spectate.cpp` | `vuser2.y` = the (watched) zombie's sprint is running | 27 |
| `server/tf_zombie_server.cpp` | no payment for the skill; the heal log shows the cap (27); survivors, the round kind, `SelectSurvivors`, `SurvivorFrame` (30) | 27, 30 |
| `game_shared/bot/tf_bot_zombie.*` | `SkillUseFor` ignores health when the skill is free; the heal resume at the cap (50 %) | 27 |
| `game_shared/weapons/tf_magazines.*` (new) | the magazine kind of every gun, spare magazines at spawn (28), the extra-magazine cost and the slot text (29) | 28, 29 |
| `server/tf_magazines_server.*` (new), `server/player.*`, `server/gamerules/gamerules.cpp`, `server/entities/armoury_entity.cpp`, `server/tf_loadout_server.cpp` | per-player ammo limits, the spare reserve at spawn, the pick-up raise | 28, 29 |
| `server/user_messages.cpp`, `server/player.cpp`, `client/ammo.cpp` | `AmmoX` short | 28 |
| `game_shared/tf_loadout_choice.*`, `tf_loadout_profile.*`, `menu/tf_loadout_menu.*`, `client/tf_loadout_client.cpp` | `Loadout::extraMags`, wire v4, the cost, the profile keys, the two Equipment rows | 29 |
| `game_shared/tf_zombie_type.*` (new) | Classic / Survivor / Mix, the round kind, words and labels (menu, client, server) | 30 (used by 31) |
| `server/tf_zombie_type_server.*` (new) | `tf_zombie_type`, `tf_zombie_type_vote`, the type of the map, the kind of each round (Mix 50 / 50) | 30 |
| `game_shared/tf_survivor_rules.*` (new), `game_shared/tf_round_rules.*` | the Survivor pick, damage, win (`Why::SurvivorsKilled`), unlimited reserve, the texts | 30 |
| `server/gamerules/tf_zombie_mode.cpp`, `multiplay_gamerules.cpp` (kill icon), `game_shared/weapons/tf_gun_weapon.cpp` | the Survivor round; the reserve never goes down for a survivor | 30 |
| `client/tf_zombie_hud.*`, `client/scoreboard.cpp`, `client/hud_panels_draw.cpp` | countdown and pick texts, the Mix announcement, the side label, the unlimited reserve mark | 30 |
| `game_shared/tf_create_server.*`, `menu/tf_create_server_menu.cpp` | the Zombie type row | 31 |
| `game_shared/tf_map_vote.*`, `server/tf_map_vote_server.*`, `menu/tf_vote_menu.cpp`, `multiplay_gamerules.cpp` (`ChangeLevel`) | the kind row under the Zombie tile, its tally, the one-shot handoff | 31 |
| `game_shared/tf_handshake.*`, `server/tf_handshake_server.cpp`, `menu/tf_join_server_menu.cpp`, `game_shared/tf_server_list.cpp` | `sv_tf_zombie_type`, "Zombie (Survivor)" in the list | 31 |

### 3. Cross-cutting

- **Parallel lanes (the human: "Make sure to work on different worktrees"):** 27 | 28 -> 29 | 30 -> 31, then 32. Each task has its own hl
  worktree, its own fork branch `tf/p15cr<n>-<slug>` from the latest `tf-base-N` at its start, its own `dist` (never `dist\x64` of the human,
  never the human's checkout).
- **Shared files and merge order** (details in each design):
  - **27 and 30** both edit `server/tf_zombie_server.cpp` (27: `TryUseSkill` and the heal lines of `Frame`; 30: `OnMeleeHit`, `SendState`,
    one call at the end of `Frame`, new functions in a `// ---- P15cr.4 ----` block at the end of the namespace), the client and server
    `CMakeLists.txt` (each adds its own lines) and `TACTICAL_FORCE.md` (each its own subsection). Every other file of 27 is 27's only; 30 puts
    its pure rules and tests in new files (`tf_survivor_rules`, `tf_survivor_selftest.cpp`, `tf_survivor_test.cpp`) so it does not touch
    `tf_zombie_rules`, `tf_zombie_class`, `tf_zombie_selftest.cpp` or `tf_zombie_test.cpp`. **Rule:** whichever merges second rebases onto the
    new `tf-base-N` and keeps both changes (the edits are additive; never reformat or reorder the other task's lines); its evidence is re-run
    on the rebased build (Survivor zombies show the half-health cap and the free sprint once 27 is in).
  - **30 and 31** share `game_shared/tf_zombie_type.*` and the cvars of section 1: **30 creates them** (with all three values and the Mix
    roll); 31 only reads `tf_zombie_type::*` and writes `tf_zombie_type_vote` (in `ChangeLevel`). 31 may start before 30 merges: its fork
    branch starts from 30's branch head (`tf/p15cr4-survivor`) and is rebased onto the `tf-base-N` that contains 30; **31 merges after 30**.
    `server/gamerules/multiplay_gamerules.cpp` is touched by 30 (`DeathNotice`, one line) and 31 (`ChangeLevel`): different functions.
  - **28 and 29** share `server/tf_magazines_server.*`, `game_shared/weapons/tf_magazines.*` and `server/tf_loadout_server.cpp`: 29 starts from
    28's merged tag (or 28's branch head) and merges after 28.
  - **28/29 and 30** both touch the reserve: 28/29 in `tf_loadout_server` / `tf_magazines_server` / `CBasePlayer::GiveAmmo`, 30 in
    `CBasePlayerGun::SetReserveAmmo` and `tf_zombie_server`. No shared file.
- **Single-player / multiplayer:** Zombie tasks (27, 30, 31) are multiplayer only and show a single-player check (nothing changed). The
  magazine tasks (28, 29) show SP and MP with the same loadout, including two weapons on one ammo type.
- **Bots:** keep today's reserve and limits (28); never buy magazines (29); never vote (31). Survivor bots get the unlimited reserve (30).
- **Logs (both builds):** `TFZOMBIE heal ... cap=`, `TFZOMBIE skill ... cost=0` (27); `TFMAG spawn`, `TFMAG raise`, `TFMAG cap` (28, 29);
  `TFZOMBIE type=`, `TFZOMBIE round-kind`, `TFZOMBIE survivor-select`, `TFZOMBIE round-end ... kind=` (30); `TFVOTE zombie-type` (31). Client:
  `TFZOMBIE sprintfx on|off` (27, `Con_DPrintf`).
- **Test build:** every new self-test and `tf_test_*` / `tf_dev_*` command is `#ifdef TF_DEV_TESTS`. Evidence uses the test build
  (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`); one real-build smoke run per PR.
- **Existing self-tests that change** are listed in each design; they change because the approved rules change (Q7, Q8, Q12-Q17), and are
  covered by the human's standing authorisation of 2026-12-29.

### 4. Decisions taken by the architect (within the approved defaults)

| # | Decision |
|---|---|
| A1 | The heal cap is `startHealth * 50 / 100` (integer): 2500 -> 1250, 5000 -> 2500, 8000 -> 4000. |
| A2 | The sprint flag reaches the client through clientdata `vuser2.y` (1 while the zombie in view sprints), so the zombie and his first-person spectator get the same effect with no new message. The widening is added to the world FOV only (`cdata->fov`), never to `m_iFOV`, so mouse sensitivity and zoom are untouched. |
| A3 | The zombie bot's heal now ends at the cap (`kHealResumePercent` 80 -> 50): at 80 % a capped zombie would wait forever. |
| A4 | A human's ammo limit is per player and per ammo type (`CBasePlayer::m_tfAmmoLimit`), set at every Equip; bots keep -1 (the ammo type's carry limit). Every `GiveAmmo` and `CanHaveAmmo` uses `tf_magazines_server::CapFor`. |
| A5 | A gun picked up raises the limit only when its ammo type is not one his loadout gave, once per weapon class per life (description of task 28 wins over the looser goal wording). |
| A6 | Wire v4 is written only when an extra-magazine count is not 0, so every existing v3 wire and test keeps its text. |
| A7 | The Survivor side keeps the team name "Human" on the wire (chat notes, `FromDisplayName`, bots unchanged); only the scoreboard row label reads "Survivor" in a Survivor round. |
| A8 | The Mix roll per round and the "Classic round / Survivor round" text are implemented in task 30 (they live in the files 30 owns: `tf_zombie_type_server`, `tf_zombie_hud`); task 31 owns the menus, the vote, the list and the Mix evidence. |
| A9 | A Zombie vote won with no Zombie voter (current play kept, nobody voted) hands over no type: the next map uses the host's `tf_zombie_type`. |
| A10 | The survivor's "unlimited" reserve: `SetReserveAmmo` never lowers it (physics key `tfsv`, the same rule in the client prediction), and the server keeps every carried gun's type at least one full load. |

### 5. Open questions

None (18 of 18 answered; A1-A10 are within the approved defaults and can be changed by the human).

### 6. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 27 | P15cr.1 Zombie healing up to half health and a free sprint | - | done |
| 28 | P15cr.2 Spare magazines at spawn and carry limits | - | done |
| 30 | P15cr.4 The Survivor round | - (27's rules apply once both are in) | done |
| 29 | P15cr.3 Buying extra magazines in the loadout | 28 | done |
| 31 | P15cr.5 Classic, Survivor or Mix in Create Server and the vote | 30 (may start on 30's branch) | done |
| 32 | P15cr.6 Acceptance and documents | 27-31 | done (acceptance run 2026-12-29, see 32/evidence.md) |

## P15cs: Zombie Nemesis, a third kind of Zombie round

Author: architect agent, 2026-12-29. Source: `zombie-nemesis-p15cs/goal.md` (APPROVED by the human 2026-12-29, 20 of 20; Q11 changed: gravity
0.8 x only while the nemesis's sprint runs; Q16 changed: humans keep the normal spare and bought magazines, no unlimited reserve) and
`features.md` F16-F21. The human's standing authorisation ("Do it, I only care about the final result") covers this design, its decisions and the
existing self-tests it changes (each design lists them). Code read at fork `tf-base-440` (`9c6a8a25`). Per-task designs: tasks 33 to 38.

### 1. Stack, data, API, configuration

- Stack unchanged (PrimeXT fork on stock Xash3D FWGS, x64). **No engine edit.** Everything is multiplayer only (a Zombie match exists only in
  multiplayer); single-player is checked unchanged.
- **Database:** none. **HTTP API:** none. **Environment variables:** none new. **`tf_version.h` untouched.**
- **Cvars:** no new real-game cvar. `tf_zombie_type` gains the value `nemesis` (task 33); `tf_zombie_type_vote` and `sv_tf_zombie_type` carry it
  too (tasks 33 and 37). Test build only: `tf_dev_nemesis_pick` (task 33), `tf_dev_nemesis_cmd` (task 33).
- **Network changes (all within the existing messages; an older client degrades, never breaks):**
  - `TFZombie` state message: the existing round-kind byte may now be **2 = Nemesis** (task 33; an older client reads it as Classic).
  - Physics key **`tfzm`** gains the values **`2`** (a living nemesis) and **`2s`** (a living nemesis whose sprint runs) (task 33); the shared
    player movement reads `2s` as "gravity 0.8 x" on the server and in the client prediction (task 34). No new key, no `pev->gravity`.
  - `TFRadar`: a living nemesis's message gains one entry per living human, flag `SPOTTED` without `LASTKNOWN` (the live red enemy marker the
    client already draws, task 35). No other client's message changes.
  - `game_dir/delta.lst` (mod content, not the engine): clientdata `health` **14 -> 15 signed bits** (max 16383) so 10000 HP reaches the client
    (task 33). The engine sends the server's delta tables to every client (`svc_deltatable`), so client and server always agree.
  - The vote's Play stage carries 4 kind options (Classic, Survivor, Nemesis, Mix) instead of 3 (tasks 33 and 37); the options are labels sent
    by the server, so a vote index always means the server's kind.

### 2. Module map (fork `redplane/PrimeXT`; `game_shared` is pure and checked by the client self-tests)

| Module | P15cs change | Task |
|---|---|---|
| `game_shared/tf_zombie_type.*` | `ZombieType` Classic, Survivor, **Nemesis**, Mix (Mix moves 2 -> 3); `RoundKind::Nemesis` (2); words, labels, announce | 33 (Mix thirds: 37) |
| `game_shared/tf_zombie_class.*` | `ClassId::Nemesis` row; `Def` gains `heal.capPercent`, `handDamageScale`, `shoveScale`, `staggers`, `skillGravity`; `GravityFactorFromPhysKey` | 33 (gravity reader used by 34) |
| `game_shared/tf_zombie_rules.*` | `kMaxWireHealth` 16383; `HealCap( start, percent )`; `HealStep` caps at `row.capPercent` | 33 |
| `game_shared/tf_nemesis_rules.*` (new) | count, pick, damage and win rules, texts, the tag name | 33 |
| `game_shared/tf_survivor_rules.*` | the round-kind dispatchers (`InfectsOnHit`, `SidesMayHurt`, `CentreText`, `PickText`, `SideLabel`, `MixLine` colour) route Nemesis to `tf_nemesis_rules` | 33 |
| `game_shared/tf_round_rules.*` | `Why::HumansKilled` ("humans-killed", appended last) | 33 |
| `game_shared/tf_knockback.*` | `ShoveIn::strength` (1) and `ShoveIn::stagger` (true), default member values | 33 |
| `game_dir/delta.lst`, `client/hud_panels*.{h,cpp}`, `client/tf_zombie_hud.cpp` | 15-bit health; 5 health cells while the local max health is above 9999 | 33 |
| `server/tf_zombie_server.*`, `server/gamerules/tf_zombie_mode.cpp` | `SelectNemeses`, `IsNemesis`, `HandDef` damage scale, `Shove` scale / stagger, Nemesis pick / win / texts | 33 |
| `client/tf_zombie_hud.*`, `client/scoreboard.cpp`, `client/tf_name_tags_client.cpp` | Nemesis countdown and pick texts, "Nemesis" row, "Nemesis <name>" tag | 33 |
| `game_shared/playermove.cpp` | `PM_TfGravityScale()` in `PM_AddCorrectGravity`, `PM_FixupGravityVelocity`, `PM_AddGravity` | 34 |
| `server/tf_zombie_server.cpp` (`SyncClassKey`, `EndNemesisSprints`), `tf_zombie_mode.cpp` (`OnRoundEnded`) | gravity log, sprint ends at the round end | 34 |
| `game_shared/tf_radar_rules.*`, `server/tf_radar.cpp` | `TracksLivingHumans`, the tracked entries, `TFRADARNEMESIS` | 35 |
| `game_shared/bot/tf_bot_zombie.*`, `server/bot/tf_bot_zombie_ai_run.cpp`, `server/bot/tf_bot_zombie_test.cpp` | the nemesis bot plan (nearest reachable human, sprint when ready, heal to 75 %) | 36 |
| `game_shared/tf_map_vote.*`, `menu/tf_vote_menu.cpp`, `menu/tf_create_server_menu.cpp`, `game_shared/tf_handshake.*`, `server/tf_map_vote_server.cpp`, `server/tf_zombie_type_server.cpp` | Mix thirds, the 4-kind row and hint, tolerant parse, list label | 37 (the enum itself: 33) |

### 3. Cross-cutting

- **Lanes (the human: separate worktrees):** 33 first (it defines every shared contract: the enum, the class row fields, the wire, the
  helper names). After 33 is merged and tagged, **34, 35, 36 and 37 run in parallel**, each in its own hl worktree, its own fork branch
  `tf/p15cs<n>-<slug>` from the `tf-base-N` that contains 33, its own `dist` (never the human's checkout or `dist\x64`). 38 last.
- **Shared files and merge order:**
  - `server/tf_zombie_server.cpp`: 33 (the Nemesis functions in a `// ---- P15cs.1 ----` block at the end of the namespace, edits in
    `HandDef`, `Shove`, `OnMeleeHit`, `SendState`, `Frame`'s heal log), 34 (`SyncClassKey`'s log and a new `EndNemesisSprints` in a
    `// ---- P15cs.2 ----` block). 35 and 36 do not edit it (they call `IsNemesis`). 36 calls `SkillReady` / `TryUseSkill` as today.
  - `server/gamerules/tf_zombie_mode.cpp`: 33 (pick branch, `DecideRound`, `FPlayerCanTakeDamage` through the dispatcher, previous nemeses),
    34 (one line in `OnRoundEnded`). Different functions.
  - `game_shared/tf_zombie_type.*`: 33 creates the 4-value enum and `RoundKind::Nemesis`; 37 changes only `RoundKindFor( Mix, roll )`.
  - `game_shared/tf_map_vote.h`: 33 sets `kZombieKinds = (int)tf_zombie_type::ZombieType::Count` (4) so the vote is never inconsistent
    after 33; 37 owns everything else in the vote and the menus.
  - `client/CMakeLists.txt`, `server/CMakeLists.txt`, root `CMakeLists.txt` (menu sources), `TACTICAL_FORCE.md`: additive edits only.
  - **Rule:** whichever of 34-37 merges later rebases onto the new `tf-base-N`, keeps both changes (never reformat or reorder the other task's
    lines) and re-runs its self-tests and its evidence on the rebased build.
- **Single-player:** every task shows that single-player is unchanged (no Zombie mode, gravity rule inert because no key is ever `2s`).
- **Bots:** nemesis bots and human bots (36); bots never vote (37); bots are exempt from the radar rule and already know positions (35 sends
  nothing to bots, as today).
- **Logs (both builds):** `TFZOMBIE type=nemesis`, `TFZOMBIE round-kind ... kind=nemesis`, `TFZOMBIE nemesis-select ...`,
  `TFZOMBIE zombify ... class=nemesis health=10000 why=nemesis`, `TFZOMBIE heal ... cap=7500`, `TFZOMBIE shove ... scale=0.50 stagger=0`,
  `TFZOMBIE round-end ... kind=nemesis` (33); `TFZOMBIE gravity player=<n> factor=<0.80|1.00> why=<sprint|end|death|round-end|gone>` (34);
  `TFRADARNEMESIS client=<c> tracked=<n> ids=<...>` on change (35); `TFBOTZ nemesis-target`, `TFBOTZ skill ... nemesis=1` (36);
  `TFVOTE zombie-type ... counts=<c,s,n,m>` (33 format, 37 behaviour). Client: `TFZOMBIE gravity-pred` (34, test build `Con_DPrintf`).
- **Test build:** every new self-test and `tf_test_*` / `tf_dev_*` command is `#ifdef TF_DEV_TESTS`. Evidence uses the test build
  (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`); one real-build smoke run per PR (`scripts\smoke-map.bat` with
  `tf_mode zombie`, `tf_zombie_type nemesis`).
- **Anti-wallhack:** the nemesis minimap (35) is the only, human-named exception, for the radar position of a living human sent to a living
  nemesis only; the model culling (P13q) is unchanged and checked in 35's evidence.

### 4. Decisions taken by the architect (within the approved defaults)

| # | Decision |
|---|---|
| N1 | The nemesis is a **zombie class row** (`tf_zombie_class::ClassId::Nemesis`, name "Nemesis", the Classic's code, model, hand and sounds): health 10000, no first-zombie bonus, heal 300 HP / 3 s after 3 s quiet up to **75 %** (`heal.capPercent`), run 250 / walk 68.75 / crouch +10 %, the free sprint (275 u/s, 10 s, 20 s), `skillGravity` 0.8, `handDamageScale` 2.0, `shoveScale` 0.5, `staggers` false, physics key `2` / `2s`. The Classic row gains the same fields with neutral values (50 %, 1.0, 1.0, true, 1.0). The goal's "a new class is one row plus its skill handler" holds: no per-class `if` outside the row. |
| N2 | `ZombieType` becomes **Classic 0, Survivor 1, Nemesis 2, Mix 3** (the order of every menu and of the vote row). Every saved or published value is a word (`ui_tf_cs_zombie_type`, `tf_zombie_type`, `tf_zombie_type_vote`, `sv_tf_zombie_type`), so the renumbering never reaches a file or another build; the vote's kind options are labels sent by the server. `RoundKind` gains **Nemesis = 2** (appended). |
| N3 | **10000 HP on the wire:** clientdata `health` goes to 15 signed bits in `game_dir/delta.lst` (max 16383; mod content, shipped by `build-game.bat`), `tf_zombie_rules::kMaxWireHealth` 16383. The HUD health field shows 5 digit cells only while the local player's max health is above 9999 (a nemesis), 4 otherwise, so no human's HUD moves. |
| N4 | **Mix thirds** (task 37): `RoundKindFor( Mix, roll )`: roll < 1/3 Classic, < 2/3 Survivor, else Nemesis; NaN Classic. Task 33 keeps Mix at Classic / Survivor 50 / 50 until 37 merges. |
| N5 | **Gravity through the physics key, never `pev->gravity`:** the shared player movement multiplies its gravity by `tf_zombie_class::GravityFactorFromPhysKey( tfzm )` (0.8 for `2s`, 1 for anything else) in the three gravity steps, so the server and the client prediction compute the same fall from the same key, a mid-air switch only changes the acceleration, ladders and water (no gravity step) are untouched, fall damage follows the landing speed, and a dead body (key `0`) falls normally. The sprint key changes at the same moment as the 275 u/s speed does today. |
| N6 | The round end ends a running sprint of every class whose `skillGravity` is not 1 (the nemesis only): Classic and Survivor zombies keep today's behaviour exactly. |
| N7 | **Nemesis minimap:** a living nemesis receiver gets one `SPOTTED` entry (no `LASTKNOWN`) per living human, at the radar rate (`tf_radar_hz`, 5 Hz, the teammate rate), whatever the distance; flashed or not (like teammate markers: the white-out covers the screen as today). The client already draws a `SPOTTED` player entry as a live red marker, so no client change. Nothing to a dead nemesis, a spectator, a human or a bot. |
| N8 | **Name tag:** a nemesis's overhead tag (seen only by a fellow nemesis, the tag rule is teammates-only) reads "Nemesis <name>"; the scoreboard's Zombie row reads "Nemesis" in a Nemesis round; the team name on the wire stays "Zombie" (chat notes, bots unchanged), like P15cr's A7. |
| N9 | **Win:** a new `Why::HumansKilled` ("humans-killed", appended last); every nemesis dead -> Human / `ZombiesEliminated`; clock -> Human / `TimeUp`. Classic sounds and pictures. |
| N10 | **Nemesis bots:** the zombie bot code with a nemesis plan row: a high-value lone human it sees (P15cp.5) first, else the **nearest reachable** living human (route length), always Rush / Roam toward him (no stalk on a hidden route), sprint whenever the skill is ready and it has a target, flee at 30 % (3000) only under the existing Surprise / pack rule and heal until 75 % (7500). |
| N11 | The nemesis count and pick reuse `FirstZombieCount` / `PickFirstZombies` with the previous round's nemeses as `previous`. |
| N12 | Every human of a Nemesis round keeps the normal magazine rule (P15cr.2 / P15cr.3): no `tfsv`, no reserve floor (`SurvivorFrame` stays Survivor-only). |

### 5. Open questions

None (20 of 20 answered; N1-N12 are within the approved defaults and can be changed by the human).

### 6. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 33 | P15cs.1 The Nemesis round and the nemesis | - | done |
| 34 | P15cs.2 Lighter gravity while the nemesis sprints | 33 | done |
| 35 | P15cs.3 The nemesis sees every human on his minimap | 33 | done |
| 36 | P15cs.4 Bots in a Nemesis round | 33 (34, 35 once merged, does not wait) | done |
| 37 | P15cs.5 Nemesis in Create Server, the vote, the server list and Mix | 33 | done |
| 38 | P15cs.6 Acceptance and documents | 33-37 | done |

## P15cw: Zombie knockback, spare rounds and the infection drop (human 2027-01-01)

The human's request (verbatim): "in zombie game play: - Weapon knock back is too weak, I want to increase the knockback power by 50% and the
distance of knockback by 25% - The rifle which uses 5.56 and 7.62 should give player 90 backpack ammo instead of 60 (2 mags) - 9mm will give
player 120 backpack ammo". Answers the same day (verbatim): "Q1. Push back more, shotguns must have stronger push back than smg, rifle, ...
Q2. Yes Q3. 80%, not half Q4. Yes, 5.56 is applied to all Q5. Yes Q6. Yes Q7. Yes Q8. Yes. In addition, for classic zombie game play, instead
of stripping user weapon when he is infected, drop the weapons like default game play". It came straight to the architect; the task
descriptions were drafted by the architect (no product-owner pass); `features.md` is not updated (product-owner owned).

### 1. Stack, data, API, configuration

Stack unchanged. No database, no network message, no cvar, no profile or wire change, `tf_version.h` unchanged. Multiplayer only (a Zombie
match is multiplayer only).

### 2. Module map (fork `redplane/PrimeXT`)

- `game_shared/tf_knockback` (pure): x 1.5 shove, 0.3125 s stagger, a per-gun-kind bullet table (`GunShove`, keyed by `tf_magazines::Kind`),
  `ShoveIn::gun`; `game_shared/tf_zombie_class` Nemesis `shoveScale` 0.8; `server/tf_zombie_server::Shove` passes the attacker's gun kind.
  Task 65.
- `game_shared/weapons/tf_magazines` (pure): `Context`, `SpareFloor` (by ammo type), `TypeSpareAfter`; `server/tf_magazines_server` passes
  `tf_zombie_server::MatchOn()` as the context in `GiveSpare` and `BeforeNewGun`. Task 66.
- `server/player` `TF_DropLoadoutWeapons` (the death drop, shared); `game_shared/tf_zombie_rules` `ZombifyCause`, `DropsWeaponsOnZombify`;
  `server/tf_zombie_server::Zombify` drops before it strips. Task 68.

### 3. Decisions (approved by the human 2027-01-01: "Approve all")

- Task 65: Q1a shotgun scale 1.75 (full at 60 damage per pull); Q1b sniper 1.2 / rifle and marksman 1.0 / SMG 0.9 / pistol 0.8; Q1c per
  pull (pellets summed); Q1d the same 0.3125 s stagger for every kind; nemesis 0.8, never staggered; the P15cp.4 / nemesis 0.5 tests change.
- Task 66: Q4b the 7.62 NATO Scout and Dragunov get 90. Addition (verbatim): "In addition, for gauge, by default, they should be given by 56":
  read as Zombie only, a floor of 56 for the 12-gauge type (M3, XM1014, Serbu), like the 9x19 rule.
- Task 68: Q9 infection and the first zombies of a Classic round drop, Survivor and Nemesis do not; Q10 exactly the death drop; Q11 a pin-out
  grenade goes back in; Q12 no extra box limit.

### 4. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 65 | P15cw.1 Stronger and longer zombie knockback, shotguns hardest | - | ready (approved) |
| 66 | P15cw.2 More spare rounds in a Zombie match | - | ready (approved) |
| 68 | P15cw.4 An infected human drops his weapons | - (66 for the pick-up limit) | ready (approved) |
| 67 | P15cw.3 Acceptance and documents | 65, 66, 68 | ready after 65, 66, 68 |

## P15cz: Gun game, a sub game play of Team Deathmatch and Free For All (human 2027-01-01)

Source: `gun-game-p15cz/goal.md` (G1-G19 approved, readings R1-R4 approved with the task division, reply "Approve", 2027-01-01),
`features.md` section P15cz (F58-F63), tasks 77-82. Code read at PrimeXT `tf-base-481` (`0efa53e3`). Designs: the `architecture-design.md` of
folders 77-82. **Follow-up 2027-01-01** (human reply "Approve"): decisions G20-G23 and readings R5-R12 as proposed in the goal, features F65
(P15cz.7, task 84: the P15cw.2 spare-round floors in every game play) and F66 (P15cz.8, task 85: bots slash and stab in every game play);
designs of folders 84 and 85; 77, 79, 80 and 82 updated to match.

### 1. Stack, data, API, configuration

Stack unchanged. No database, no profile or loadout wire change, `tf_version.h` unchanged. Gun game is multiplayer only (Team Deathmatch and
Free For All do not exist in single-player); tasks 84 and 85 reach every game play (84 single-player too; 85 every game play with bots). New server cvars: `tf_deathmatch_type` (`default` | `gungame` | `random`, `FCVAR_SERVER`, default
`default`; `random` from task 79), the one-shot `tf_deathmatch_type_vote` (task 79), the published `sv_tf_deathmatch_type` (task 79); menu
cvar `ui_tf_cs_deathmatch_type` (archived, task 79). Test build only: `tf_dev_gungame_force`, `tf_dev_gungame_roll`, `tf_test_gungame`;
`tf_dev_bot_stab`, `tf_dev_bot_stab_force`, `tf_test_botstab` (task 85); the stage `tf_test_loadout floors` (task 84).
Network: the `TFVote` Play stage grows from 9 to 15 options and gets a three-part context (task 79); no new user message (the notes use
`UTIL_HudMessage` and the chat note path).

### 2. Module map (fork `redplane/PrimeXT`; `game_shared` is pure and checked by the client self-tests)

- `game_shared/tf_deathmatch_type.{h,cpp}` (new, task 77; Random added by 79): the sub game play enum, words, labels, display labels,
  `AppliesTo( Mode )`, the Random roll. Compiled into the server, the client and the menu DLL (like `tf_zombie_type`).
- `game_shared/tf_gungame_rules.{h,cpp}` (new, task 77; 78 adds `PickupRefused`): the gun pool from the loadout catalogue, the no-repeat
  draw, the kill verdict (which kills count, the cap at limit - 1, the knife finish, the knife-stage entry), the knife-stage test.
- `server/tf_gungame_server.{h,cpp}` (new, task 77; 78, 79, 81 extend it): the host setting and the match type per map load, the spawn
  equip (knife + one gun, or knife only), the deferred re-rolls and knife-stage strips applied in `Frame()`, the refusals (78), the Random
  announcement (79), the centre lines and chat notes (81), the test-build tools and `tf_test_gungame`.
- `server/gamerules/tf_mode.h`: `ITfGameMode::PlayerKilled` gains the inflictor; new `GunGameStanding`. `tf_tdm_mode.cpp`,
  `tf_ffa_mode.cpp`: the kill verdict in Gun game, `AllowsLoadoutChange`, `PickupBanned` (78).
- `server/tf_magazines_server`: `BeginGunGame` (the carry limit reset per roll, bots included; the rolled gun's spare is the shared rule's).
- Task 84: `game_shared/weapons/tf_magazines` (the floor without a `Context`: `SpareFloor( ammo )`, `TypeSpareAfter( fromGuns, gun )`),
  `server/tf_magazines_server` (no Zombie switch), `game_shared/weapons/tf_ammo_packs` (`GunRowSpare`, `GunRowSpareText`),
  `menu/tf_loadout_menu.cpp` (the gun row).
- Task 85: `game_shared/bot/tf_bot_melee.{h,cpp}` (new, pure: `JudgeStab`, `DecideMeleeButtons`), `server/bot/tf_bot_brain.cpp`
  (`MeleeFightStep`), `server/bot/tf_bot_ghost_run.cpp`, read-only queries `tf_shield_server::MeleeShieldQuery`,
  `tf_zombie_server::WouldInfect`, new stage file `server/bot/tf_bot_stab_test.cpp`.
- `server/tf_loadout_server.cpp`, `server/bot/tf_bot_manager.cpp`: the spawn path hands a Gun game match to `tf_gungame_server`.
- Task 79: `game_shared/tf_map_vote`, `server/tf_map_vote_server`, `menu/tf_vote_menu.cpp`, `game_shared/tf_create_server`,
  `menu/tf_create_server_menu`, `game_shared/tf_handshake`, `server/tf_handshake_server`, `multiplay_gamerules.cpp` (`ChangeLevel`).
- Task 80: `game_shared/bot/tf_bot_gungame.{h,cpp}` (new, pure: the rush target and the strafe), `server/bot/tf_bot_gungame_run.cpp`
  (new), `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot_manager.cpp`.
- Self-tests: `client/tf_gungame_selftest.cpp` (new command `tf_gungame_selftest`), `client/tf_map_vote_selftest.cpp`,
  `client/tf_create_server_selftest.cpp`, `client/tf_handshake_selftest.cpp`, `client/tf_bot_selftest.cpp`, server `tf_test_gungame`.

### 3. Cross-cutting

- **No weapon change inside the weapon code.** A re-roll or a knife-stage strip never runs inside a weapon's attack (a shot that kills
  removes its own gun: a use-after-free). Kills only queue work; `tf_gungame_server::Frame()` applies it at the start of the next server frame
  (`CHalfLifeMultiplay::Think`, before any player thinks), so the new gun is in hand one frame (about 10-16 ms) after the kill.
- **State, not events, for the knife stage.** Every frame a living player whose standing is at limit - 1 and who still carries a gun is
  stripped to the knife. This covers the team entry (living members at once), a joiner (R2), the test-build score tools and a multi-kill.
- **One equip routine.** Spawn, re-roll and knife stage all call the same re-equip (strip everything, reset the carry limits, give the knife,
  then the gun and its spare magazines inside a grant scope, select the gun instantly), so no weapon is ever left half-switched.
- **Bots follow the same rules.** The bot spawn kit, the unlimited-reserve refill, the armour and grenade rolls and the pick-up walks are
  off in a Gun game match; bots are carry-limited like humans there (an exception to "a bot keeps the full reserve", named by G15 / G18).
- **One spare rule (G23, task 84).** Every spare amount (spawn, pick-up, Gun game roll, the loadout screen) comes from
  `tf_magazines::TypeSpareAfter`, which floors 5.56 NATO / 7.62x39 / 7.62 NATO at 90, 9x19 at 120 and 12-gauge at 56 in every game play and
  in single-player; only `Limited` players get it (humans; bots only in Gun game, R7). A Gun game roll resets the type sums first, so the
  floor never piles up over rolls (77 D1.13).
- **One bot melee rule (G20, task 85).** Every melee attack a bot makes goes through `tf_bot_melee::DecideMeleeButtons`: the slash, or a stab
  when `JudgeStab` says one stab kills the current target (the server's own damage order and multipliers); a started stab is finished,
  never cancelled; the bot keeps moving.
- **Logs (both builds):** `TFGUNGAME type|equip|roll|kill|knife-stage|refuse|note|announce|carry ...`, `TFVOTE deathmatch-type`,
  `TFBOTGG rush|botgun`, `TFMAG floor` (84, was `TFMAG zombie-floor`), `TFBOT stab` / `TFBOT stab-step` (85). Self-tests and dev tools only
  in the test build.

### 4. Decisions taken by the architect (within the approved G1-G19 and R1-R4)

- D-GG1: the knife kill is the existing kill-mark rule (`inflictor == killer` and a melee weapon in hand), moved into the header of
  `tf_kill_mark_server` so both features use one rule.
- D-GG2: the pool is built from the loadout catalogue rows of the Primary and Secondary slots whose registry class is a gun (pistol,
  shotgun, rifle, marksman, sniper, SMG): 26 guns today (17 Primary without the shield, 9 Secondary).
- D-GG3: the "no repeat" memory is per player slot and survives death and the knife stage; cleared at map load and disconnect.
- D-GG4: on an `fy_` / `aim_` map (reachable only with `tf_mode tdm|ffa` by hand; Create Server and the vote never offer them for TDM / FFA)
  the human's melee-only map rule wins: knife only, logged `why=melee-only-map`.
- D-GG5: the "Knife only: one kill to win" centre line also shows at every knife-only respawn (the chat note stays once per entry).
- D-GG6: a knife-stage bot follows its rush target's server position (as the zombie bots do), a narrow exception to the roam modes' "no
  Server follow" (P15bc.2 D2), allowed by the 2026-12-03 rule that bots may know hidden positions.
- D-GG7: an older client (built before P15cz) cannot decode a Play stage with 15 options and sees no Play stage (the Map stage and the rest
  work). No capability flag: every player runs the same build (tf_version 1.0.0). Accepted by the human (G21: "Update client").
- D-GG8 (task 84): the `tf_magazines::Context` switch is removed rather than kept with both values floored; the amounts keep the P15cw.2
  numbers (no double floor in a Zombie match). `OnGunRemoved` (no caller since P15cv) is made floor-consistent.
- D-GG9 (task 84, R8): the loadout row shows "N spare rounds" (with "(shared)" when the Primary and the Secondary share the type) only when
  the floor raises the type's total; otherwise today's "N spare magazines". `GunRowText` is kept; new `GunRowSpare` / `GunRowSpareText`.
- D-GG10 (task 85, R10): the one-hit prediction reproduces the server's order (hand Def, x 1.2 bot bonus, x 1.5 ghost rear, shield, infection,
  armour 90 %, the integer truncation of `CBasePlayer::TakeDamage`) at the strike distance (the reach clamped to 16-48 u); a test-build
  stage compares it with the dealt damage.
- D-GG11 (task 85, AC5): the judgement is made at the wind-up start and the stab is finished (release in reach, or after 0.5 s in the Hold,
  or at once when the target is gone or beyond 160 u); never a cancel, never a stop: the rule only sets the buttons.

### 5. Questions

Answered 2027-01-01 (human "Approve"):
- **Q-GG1 -> G20:** bots slash and stab in every game play, preferring a one-hit-kill stab (task 85; replaces the 2026-12-09 never-stab rule).
  Task 80 builds no attack rule.
- **Q-GG2 -> G21:** accepted; older clients must update (D-GG7).
- **Task 79's test changes -> G22 / R5:** the four `tf_map_vote_selftest` checks change from 9 to 15 options. Task 79 is unblocked.

Open (for the human; defaults proposed, the designs follow the defaults):
- **Task 84, existing test changes (AC13 asks for the list):** `TestZombieSpareRounds` -> `TestSpareRoundFloors` (the two checks that pin the
  Zombie-only context removed), the outside-Zombie values of `tf_test_zombie ammo`, and the expected values of 14 `tf_test_loadout` stages
  (60 -> 90, 100 -> 120, 75 / 90 -> 120, 15 / 21 / 24 / 39 -> 56, with packs on top). All are G23's arithmetic. **Default: confirm.**
- **Task 85, existing test changes (AC7 asks for the list):** the comment and the `static_assert` message of `TestBotMelee` ("a bot never
  stabs"), and `tf_test_melee botreport`'s `stabs == 0` -> "no flesh stab that left the target alive". **Default: confirm.**

### 6. Task order and status

| # | Task | Depends on | Status |
|---|---|---|---|
| 77 | P15cz.1 Gun game rules - random guns and the knife stage | - | ready |
| 84 | P15cz.7 Spare-round floors in every game play | - | BLOCKED: existing test changes listed (awaiting the human's OK, default confirm); may run in parallel with 77 |
| 85 | P15cz.8 Bots slash and stab in every game play | - | BLOCKED: existing test changes listed (awaiting the human's OK, default confirm); may run in parallel |
| 78 | P15cz.2 No loadout extras, pick-up or drop in Gun game | 77 | ready after 77 |
| 79 | P15cz.3 Choosing Gun game - Random, Create Server, the vote and the server list | 77 | ready after 77 (G21, G22 answered) |
| 81 | P15cz.5 Gun game notes on the HUD and in chat | 77 | ready after 77 |
| 80 | P15cz.4 Bots in Gun game | 77, 78 | ready after 78 (the attack is 85's rule; not a dependency) |
| 82 | P15cz.6 Acceptance and documents | 77-81, 84, 85 | ready after all of them |

The developer starts with 77 (ready now). 84 and 85 touch other files (the spare rule, the bot melee glue) and can be built in parallel once
the human confirms their test lists; whichever of 77 / 84 and of 80 / 85 merges second shows the combined case (floored roll; knife-stage
stab).

## P15dc: Gun game - the gun is kept on respawn, and a weapon order Sequential / Random (human 2027-01-01, approved 2027-01-02)

Source: `gun-game-order-p15dc/goal.md` (O1-O16 answered 2027-01-01; features F80-F82 and readings R1-R9 approved 2027-01-02, "approve"),
`features.md` section P15dc, tasks 99-101. Code read at PrimeXT `tf-base-496` (`5372466e`). Designs: the `architecture-design.md` of folders
99, 100, 101. Builds on P15cz (tasks 77-82).

### 1. Stack, data, API, configuration

Stack unchanged, no engine change, no database, no loadout or profile change. Multiplayer only (Gun game is). New server cvars:
`tf_gungame_order` (`random` default | `sequential`, `FCVAR_SERVER`, read once per map load; task 99), the one-shot `tf_gungame_order_vote`
(task 99 reads it, task 100's vote writes it), the published `sv_tf_gungame_order` (task 100); menu cvar `ui_tf_cs_gungame_order` (archived,
task 100). Network (task 100): the `TFVote` Play stage grows from 15 to 19 options, gets a four-part context and a new `myVote` packing for the
Play stage; the server's vote buffer grows from 192 to 256 bytes (`tf_map_vote::kMaxMessageBytes`; stock FWGS carries variable user messages up
to 2047 bytes with a 16-bit size). **Version:** `tf_version.h` `kVersion` and `kMinClient` both 1.1.0 (O14, R7), so a client built before
P15dc is refused at connect.

### 2. Module map (fork `redplane/PrimeXT`)

- `game_shared/tf_gungame_order.{h,cpp}` (new, task 99): the order enum (Sequential, Random), words, labels, `FromWord` / `FromSaved`.

## P15dd: the AWP without a scope and with the ACOG, a crosshair on every gun, 15 % slower zoomed (human 2027-01-02, approved)

Goal and decisions: `awp-acog-crosshair-p15dd/goal.md` (D1-D10, Q1-Q3, R1-R5). Tasks 103-106, designs beside each `description.txt`.

- **Crosshair (103):** the hip exception is removed at its three places (`tf_scope::ScopeDef::hideHipCrosshair`, `crosshair_math::VisState::hipHidden`,
  `tf_weapon_registry::HidesHipCrosshair`); `HidesCrosshair` (Equipment, Shield) is the only class rule; zoomed -> the reticle as today; observers see
  no crosshair for any weapon (unchanged).
- **Zoomed speed (104):** one pure rule `tf_speed::ZoomedSpeed( unzoomed ) = max( unzoomed x 0.85, 68.75 )`, applied as a penalty
  (`tf_speed::ZoomPenalty`) through a non-virtual `CBaseWeaponContext::ExtraSpeedPenalty()`; who is zoomed is the virtual `SlowsAsZoomed()`
  (`CScopedWeaponContext`: `IsZoomed()`, `CBasePlayerGun`: `IsMountZoomed()`, the test-build meter: false). `kScopeZoomExtraPenalty` and
  `tf_attach_zoom` are removed. Server and client prediction share the code.
- **AWP (105):** `CAWPWeaponContext` derives from `CBasePlayerGun` (the M4A1 pattern), its `tf_scope` row is removed, it is the seventh `kSupport`
  row of `tf_weapon_attach`, so the ACOG zoom is the AUG A3's by `ScopeFor`. Accuracy: new AWP tiers (Q1), the Scout keeps the old ones
  (`kSniperScopeBest` / `Worst`), NPCs keep today's AWP profile (`tf_accuracy::NpcProfile`, D8); the tier follows the mounted zoom through
  `tf_scope::TierFollowsZoom` (table `{ WEAPON_AWP }`), used by the shot and the client crosshair alike. Bots ask `CBasePlayerGun::CanZoomNow()`
  instead of the weapon class before waiting for a zoom. Weight 6.5 kg; the speed calibration constant stays 7.0 kg.
- **Data / API / env:** no database, no new message, no new environment variable; `weapon_data_t.iuser3` of the AWP no longer carries a resume flag.

## P15dg: one accuracy percentage per gun (human 2027-01-02, approved)

Requirement, readings R1-R10, open questions Q1-Q4: `weapon-accuracy-p15dg/requirement.md`. Tasks 112-115 (after P15df, 109-111), designs
beside each `description.txt`.

- **Model (112, `game_shared/weapons/tf_accuracy`):** per gun type `WeaponAccuracy { max, min, drop, burstDrop, restoreTime }` (table
  `AccuracyFor`, header constants `<W>_MAX_ACCURACY` ...); per instance `AccuracyState { deficit, crouchIdle, shots, age }`; cap = min( 100,
  max + optic bonus while zoomed ) (`tf_scope::OpticFor`, `kItemScopes[].accuracy`); current = max( min, cap - deficit ), the deficit floored at
  5 while not crouched; shot accuracy = current - movement penalty (5 / 20 / 40); spread = 0.25 x ( 1 - accuracy ); restore only for the part of
  a step after the gun's next shot is ready (`ReadySeconds` from `m_flNextPrimaryAttack`), 1 point per 0.15 s to a deficit of 5, then after 1 s
  crouched idle at 0.8 x that time to 0 (the restore time is per gun: handguns 0.10 / 0.12 s, the rest 0.15 s; final table 2027-01-03). Pure, shared by the server, the client prediction, the HUD, the bots and the NPCs.
- **Player guns (113):** `CBasePlayerGun::SetAccuracy` / `ConsumeShotSpread()` / `AdvanceAccuracy( dt )` (both sides, after the timer
  countdown); shotguns turn the pellet pattern by an aim error (`AimWithError`, `tf_pellets::AimSeed`); `tf_scope` loses the accuracy-tier
  functions; network reuses `m_fReloadTime` (deficit) and `fuser1` (crouch idle), `iuser1` / `fuser4` stay for recoil, no `delta.lst` change; the
  `TFAccuracy` message gets a new layout; the crosshair drops the movement factor; bots read `RecoveredPercent`. **Version:** 1.2.0 build and minimum client (Q1, approved).
- **NPCs and clean-up (114):** NPCs use the same table with no optic; Part A, the sustained term and `NpcProfile` are deleted.
- **Documents (115):** the CLAUDE.md convention "Weapon accuracy (every gun, always)" replaces "Sustained-fire accuracy".
- **Shotgun damage (116, independent):** pellet damage x2.5 (M3 / Serbu 38, XM1014 30), full damage to 8 m (315 u), linear to 1 at 50 m;
  `tf_ballistics` rows and the shotgun headers only.
- **Order:** 112-115 wait for P15df (109-111) to merge; 116 does not.
- No database, no environment variable, no HTTP API.
