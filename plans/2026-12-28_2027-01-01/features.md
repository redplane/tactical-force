# Sprint 2026-12-28 to 2027-01-01: features (product owner)

## P15cn: vote for your team at the end of the match, with auto-balance

Source: `goal.md` (approved by the human 2026-12-28, 14 of 14 questions resolved). Multiplayer only; single-player is unaffected (no vote, no
teams). Bots never vote and never get a message, but they count for balance.

Vote order after this phase: result -> Game play -> Map -> **Team** (only for a winning game play with teams) -> Weather (unless the host's
weather is Off) -> the winning choices shown -> level change.

### F1 (P15cn.1) The Team stage of the end-of-match vote — Must

**User story:** As a human player at the end of a multiplayer match, I want to vote for the team I will play on in the next match, so that I do
not have to go back to the menu or take whatever team I am given.

**Acceptance criteria**
- Given the game play that won stage 1 is Default, Team Deathmatch or Ghost, when the Map stage closes, then a "Team" stage opens before the
  Weather stage (or before the winning choices when the Weather stage is skipped).
- Given the winning game play is Free For All, classic or Zombie, when the Map stage closes, then no Team stage runs and the vote goes on to
  Weather (or to the winning choices) exactly as today.
- Given the Team stage is open, then it shows three tiles, Rebel, Special Force and Random, each with its live vote count; for Ghost the first
  two read "Ghosts (Rebel)" and "Special Force"; there is no Spectator tile.
- Given the Team stage is open, when 10 s pass, then it closes; when every connected human has voted, then it closes 1 s later and the later
  stages move up by the same time (as the other stages do).
- Given a human picks a tile and then another, then only his last pick counts and the time of his last pick is kept (used by F2's "voted last").
- Given a human picks Random, then he is treated as if he had not voted.
- Given the vote reaches the winning-choices screen after a Team stage, then each human sees "your team: <team>" (the team decided for him by
  F2, including a move) beside the next map and weather; a human who reached it with no Team stage sees no team line.
- Given bots are in the match, then bots never vote and are not counted when deciding that "every human has voted".
- The server logs the stage opening and closing and each human's final pick, so an evidence run can check them.

**Edge cases**
- No human connected: the stage closes at once (or is skipped) like the other stages with no voters.
- A human disconnects during the stage: his pick is dropped; the early close counts only connected humans.
- A human connects during the vote: he can vote in the Team stage if it is still open.
- A Ghost / Team Deathmatch / Default vote whose Weather stage is skipped (host weather Off): Team still runs, then the winning choices.

**Out of scope:** changing team during a match; Spectator; a team vote in Free For All, classic or Zombie; single-player.

### F2 (P15cn.2) Team placement and auto-balance for the next match — Must

**User story:** As a human player, I want to get the team I voted for when the teams stay fair, and to be placed fairly when I did not vote, so
that the next match starts with even teams.

**Acceptance criteria**
- Given the Team stage closes, then the server decides one team for every human connected at that moment, from the players connected at that
  moment (humans and bots).
- Balanced means the two teams differ by at most 1 player, humans and bots counted together (Ghost included).
- Given humans who did not vote or picked Random, then they are shuffled at random and each goes to the team that is smaller at that moment
  (a coin flip on a tie); a non-voter alone never unbalances the teams.
- Given bots in the match (and the host does not force bots onto one team), then bots are placed on the smaller team first, so humans keep their
  vote whenever bots can even the teams (4 humans vote Rebel + 4 bots -> 4 v 4, nobody moved).
- Given the teams cannot be balanced by placing bots and non-voters (for example 6 humans vote Rebel, 2 bots), then voters of the bigger team are
  moved to the other team one at a time, the one who made his final pick last first, until the teams are balanced.
- Given the host forces bots onto one team (`tf_bot_join_team`), then the bots stay on that team and the humans are balanced around them.
- Given the next map loads, when a human who took part in the vote spawns for the first time, then he is on the team decided for him; that team
  holds for the whole match (every round, no swap).
- Given a voter does not come back after the map change, then nobody already placed is moved again; bots and late joiners fill his place.
- Given a human who did not take part in the vote joins the voted map (late joiner, new player), then he is placed as today (his Create / Join
  Server team choice, else the smaller team).
- Given the next map after that one is reached (by a new vote with no Team stage, or by the host), then the vote's placement no longer applies;
  the menu team choice is used again (the placement is for the next map only).
- Given Ghost wins, then the decided team is the side: Rebel = ghost, Special Force = hunter.
- The server logs, per human, the vote, the decided team and why (voted, random, moved for balance), so an evidence run can check it.

**Edge cases**
- Every human votes the same team and there are no bots: they are split to within 1 by the "voted last" order.
- An odd total: the extra player may be on either team (difference 1 is balanced).
- The vote ends but the host changes the map by hand before the level change: the placement applies only to the map the vote chose.
- Bot quota changes on the new map: bots join the smaller team as today; voters are not moved again.
- The Create / Join Server team choice outside a voted map keeps today's behaviour (no balance, goal Q12).

**Out of scope:** balancing the Create / Join Server team choice; balancing during a match or between rounds; Zombie looks.

### F3 (P15cn.3) Telling a moved player why — Must

**User story:** As a human who voted for a team but was moved, I want to be told on the new map that I was moved to keep the teams even, so that
I am not confused about my team.

**Acceptance criteria**
- Given a human was moved by F2's balance step, when he first spawns on the new map, then a centre-screen text shows for about 5 s, for example
  "Teams were uneven: you were moved to Special Force" (Ghost: the side names), and the same line appears in his chat.
- Given a human got the team he voted for, or did not vote, then he gets no such message.
- Given the message has been shown once, then it is not shown again on later rounds or respawns of that match.
- Bots never get the message; single-player never shows it.
- The final text is approved by the human on a screenshot.

**Edge cases:** a moved human who joins the new map while a round is already running sees the message at his first spawn, not before; a moved
human who does not come back gets nothing.

### Priority and order

| Order | Feature | MoSCoW | Depends on |
|---|---|---|---|
| 1 | F1 (P15cn.1) Team stage | Must | none |
| 2 | F2 (P15cn.2) Placement and balance | Must | F1 |
| 3 | F3 (P15cn.3) Moved-player message | Must | F2 |

Every task's evidence runs are multiplayer with bots (test build, `TF_LOADOUT_DIR` set) and cover Default, Team Deathmatch, Ghost, and a Free
For All / Zombie win (no Team stage); every PR also gets a real-build smoke run. Single-player is checked to be unchanged.

### Open questions

None (all resolved in `goal.md`).


---

## P15co: in-game text chat (Everyone / Teammates, history, mute, bots that talk)

Source: `goal.md` section P15co (approved by the human 2026-12-27, 13 of 13 questions resolved). Multiplayer only; single-player: the Chat key
does nothing. Task folders 4 to 9, one `description.txt` each.

Shared terms and rules (every P15co task):
- **Multiplayer only.** In single-player Enter (or the Chat key) does nothing, no chat line is ever drawn, and nothing else changes (a smoke check
  in every task). Bots exist only in multiplayer.
- **Channels:** Everyone (every player on both teams and spectators) and Teammates (the sender's team only; the line starts with (TEAM)). In Free
  For All and the classic mode there are no teams: Teammates is greyed out and everything goes to everyone. A spectator or a player with no team
  reads and sends Everyone only. Dead players chat exactly like living ones (same channels, same readers, no tag).
- **The server chooses the receivers**: an enemy's game is never sent a team line or a team-only note (anti-wallhack principle).
- **Colours:** the sender's name in his real team's HUD colour (`tf_tdm_rules::HudColour`: Rebel 255 110 90, Special Force 110 165 255; the same
  colours as the score and the kill feed in every game play, Ghost and Zombie included); Free For All and classic: HUD yellow for everyone;
  server notes grey-green italics. Every bot line carries a **BOT** tag.
- **Builds:** the chat, mute, notes and bot chat are in the real game; commands that make a bot speak, fill the history or fake a player exist
  only in the test build. Evidence runs: test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` at 1600x900, `TF_LOADOUT_DIR` set to a scratch
  folder, multiplayer with bots; every PR also gets a real-build smoke run (quiet `engine.log`, no Host_Error). The engine is never edited.
- Text strings and the look of the box are final only when the human approves screenshots (compare with the mock-up,
  https://claude.ai/artifact/AiKNXBjwT4K4sm9ydMkxf9; local source `.tools/chat-design/project/`).

### F4 (P15co.1) Send and receive chat — Must

**User story:** As a multiplayer player, I want to press Enter, choose Everyone or Teammates, type and send a line that the right players read in my team's colour, so that I can talk to the others without leaving the game.

**Acceptance criteria**
- Given a multiplayer game, when the player presses Enter (the default key of the Chat action), then the chat box opens on the channel he used last on this server (Everyone the first time), with the cursor in the text field.
- Given Options > Controls, then it has a rebindable "Chat" row (default Enter); after rebinding, the new key opens the chat and Enter does nothing more for the chat. Enter no longer fires (`+attack` is no longer on Enter in the mod's defaults and is removed from Enter in an existing config); the `y` / `u` chat binds (`messagemode`, `messagemode2`) are removed and those keys no longer open any chat.
- Given the box is open, when he presses Tab or clicks the "To:" button, then the channel switches Everyone / Teammates; in Free For All, classic, or as a spectator / player with no team, Teammates is greyed out and cannot be chosen.
- Given the box is open, when he presses Enter, then the text is sent and the box closes; an empty or blank text just closes; Esc closes without sending. At most 127 characters can be typed (a counter shows n/127). Only Latin text (English letters, digits, punctuation) is accepted in this phase.
- Given the box is open, then his keys type text only: he stops moving and shooting, the mouse cursor is free for the box's buttons, and the round goes on; when the box closes, control returns to the game (no key stuck down, no shot fired by the Enter that sent the line).
- Given a line is sent to Everyone, then every connected player receives it; given a line is sent to Teammates, then only the sender's teammates receive it, starting with (TEAM); the server never sends it to an enemy (checked from the server log of receivers).
- Given the box is closed, then the last 6 received lines float bottom-left above the health HUD and each fades out 12 s after it arrived.
- Given a line arrives from another player (not his own), then a quiet tick (`misc/talk.wav`) plays.
- Given a player sends more than 10 messages within 5 s, then the extra ones are refused and only he sees a short grey-green note ("You are sending messages too fast (at most 10 in 5 s). Wait a moment."); the old one-message-per-second limit is gone.
- Given a bot line (made by a test-build command in this task), then it shows the BOT tag after the name.
- Given a dedicated host types the new server command `tf_say <text>`, then it shows to everyone as a grey-green server note in the chat; the engine's own `say` keeps its stock console-only print (changed 2026-12-27: the engine owns `say` on a dedicated server and cannot be overridden without editing the engine).
- The server writes one log line per chat line (sender, channel, number of receivers) in both builds.

**Edge cases**
- A line of exactly 127 characters is sent whole; pasting a longer text is cut at 127.
- Text made only of spaces is not sent; leading / trailing spaces are trimmed.
- Characters outside the accepted set are dropped (never shown as garbage, never crash).
- A player who changes team mid-match: his next team line goes to his new team.
- The box open while the player dies, a round restarts, the kill cam plays or the end-of-match vote opens: the box stays usable or closes cleanly, the text is never sent by accident, no key stays stuck.
- Opening the chat with the console or the Esc menu open does nothing.
- A player alone on the server can send to Everyone (he reads his own line).

**Out of scope:** The open-box history and filter (P15co.2), mute (P15co.3), join / leave / loadout notes (P15co.4), bot chat logic (P15co.5, P15co.6); private messages; voice; Vietnamese input (later phase).

### F5 (P15co.2) Chat history — Must

**User story:** As a multiplayer player, I want to read back what was said on this map, all of it or only my team's, so that I do not miss a call I did not see.

**Acceptance criteria**
- Given the chat box is open, then it shows the history of the current map: the last 100 lines the player received (lines, BOT tags, (TEAM) marks, server notes), each with the time it arrived, newest at the bottom, scrolled to the newest line when it opens.
- Given more lines than fit, then the history scrolls (mouse wheel and scroll bar); a new line arriving while he has scrolled up does not jump the view unless he is at the bottom.
- Given the filter All / Team only, when he picks Team only, then only (TEAM) lines (and his own team lines) are shown; All shows everything. The filter is kept while he stays on the server.
- Given a 101st line arrives, then the oldest is dropped.
- Given a map change (or reconnect), then the history starts empty.
- Given the box is closed, then the history is not drawn (only the 6 floating lines of P15co.1).

**Edge cases**
- In Free For All / classic, or as a spectator, Team only shows nothing (an empty list, not an error).
- A very long line wraps inside the box and never overlaps the time column.
- The history never holds a line the player was not sent (an enemy's team line never appears, even in the history).

**Out of scope:** Saving history across maps or to a file; searching; copy and paste out of the game.

### F6 (P15co.3) Mute a player — Must

**User story:** As a multiplayer player, I want to mute another player, bots included, so that I no longer see his messages, without him knowing.

**Acceptance criteria**
- Given the box is open, when he presses "Players and mute", then a list of every other connected player shows (name in team colour, BOT tag for bots, "(you)" for himself without a button) with Mute / Muted beside each, and the count of muted players.
- Given he clicks a sender's name in the history, then a bar shows the name, "teammate" / "enemy" / "player" (and "bot"), and Mute (or Unmute) / Cancel.
- Given he types `/mute <name>` or `/unmute <name>` and presses Enter, then that player is muted / unmuted and nothing is sent to anyone; the name match ignores letter case.
- Given a player is muted, then all his lines already in the history and every new line he sends are hidden for the muter only (floating lines too, no tick sound); unmuting shows the kept lines again.
- Given a mute or unmute, then only the muter sees a grey-green confirmation ("You muted Ox. Their messages are hidden." / "Ox is no longer muted."); the muted player is never told and nothing else changes for him.
- Given the muted player changes his name, then he stays muted; given he leaves and joins again, then he is a new player and is not muted (his old lines stay hidden). Given the muter leaves the server, then all his mutes are gone (not saved).
- Bots can be muted like humans.

**Edge cases**
- `/mute` with a name that matches nobody: a grey-green note "No player named X." and nothing else happens; a name matching several players: a note asking for a longer name; `/mute` with no name: a short usage note.
- `/mute` of himself is refused with a note; any other unknown `/command` gives a note "Unknown command" and is not sent as chat.
- Muting everyone, then a new player joins: the new player is not muted.
- A muted player's server notes (P15co.4) are hidden too.

**Out of scope:** Muting voice; saving mutes; a server-wide mute or kick by the host.

### F7 (P15co.4) Server notes: joins, leaves and loadout changes — Must

**User story:** As a multiplayer player, I want to see in the chat who joined, who left, and when my teammates (or I) change loadout, so that I know who I am playing with and what they carry.

**Acceptance criteria**
- Given a player or bot joins, then everyone sees a grey-green note "<name> joined <team>." (no team in Free For All / classic: "<name> joined."); given a player or bot leaves, then everyone sees "<name> left the game."
- Given a human changes loadout and the change is applied now ("Use now" near the spawn point), then he sees "You now use Loadout <n>: <weapons>" (the weapons by their display names, grenades with their count, the melee weapon), and his teammates see "<name> changed loadout: <primary and secondary weapons>". Enemies are sent nothing.
- Given the change is refused or chosen for the next spawn (or while dead), then only he sees "Loadout <n> will be used at your next spawn"; teammates are sent nothing.
- Given Free For All or the classic mode, then only the player himself gets his loadout notes.
- Bots never change loadout, so they make no loadout note.
- Given the note's player is muted by a reader, then his loadout notes are hidden for that reader like his lines.
- Given P15cn.3 (moved-player message) is in the game, then its "you were moved" line appears in the moved human's chat as a grey-green note (to him only). Kills and round results never appear in the chat.

**Edge cases**
- A player who joins and leaves within a second still gets both notes, in order.
- A map change does not produce leave / join notes for everybody (players carried to the next map are not announced again); a player who does not come back after a map change gets a leave note.
- Choosing the loadout already in use makes no note.
- A double confirm (two applies within 0.5 s) makes one note.

**Out of scope:** Kill messages, round results, name-change notes, announcing a bot's weapons.

### F8 (P15co.5) Bot chat: the host setting, rationing, reactions and zombie taunts — Must

**User story:** As a player on a server with bots, I want the bots to react and joke now and then in the chat, never flooding it, and as a host I want to turn that down or off, so that a bot match feels alive.

**Acceptance criteria**
- Given the host setting "Bot chat" (On / Team plans only / Off, default On) as a Create Server row saved like the others and as a server setting for a dedicated server, then On allows plans and reactions, Team plans only allows only team plan lines (P15co.6), Off silences every bot line. There is no client setting.
- Given On, then bots say reactions to Everyone, each with the BOT tag: a kill or a lucky kill, being killed, round won / lost, "gg" at the end of a match, a greeting when it joins, a joke now and then while waiting, a weather remark when the map's plan has rain, snow or night.
- Given an event that could make a bot react, then it speaks only with a chance of about 1 in 4, at most 2 reactions per minute for the whole server, and never in its first 5 s after spawn.
- Given a Zombie match, then zombie-side bots say only a few short zombie-flavoured taunts to Everyone (no tactical plan lines, no human-style reactions); human-side bots react as usual.
- Given the lines, then they are our own English lines in a data file of the mod (several per event, picked at random, the same line not twice in a row by the same bot); SyPB's chat (https://github.com/CCNHsK-Dev/SyPB) is the reference for when and how bots chat, not for its text. The full list is approved by the human before it ships.
- Bots never answer what humans type in this phase.
- The rates are tuned on a 10-bot match; the tuned numbers and a chat log of a whole match are shown to the human.

**Edge cases**
- The data file missing or broken: bots stay silent, the game runs, one log line says why.
- A setting changed during a match applies from the next line.
- 32 players with many bots: the server-wide limit still holds.
- A muted bot's reactions are hidden for the muter (P15co.3).

**Out of scope:** Team plan lines (P15co.6); replies to humans; voice lines; translations.

### F9 (P15co.6) Bot team plan lines — Must

**User story:** As a human playing with bots on my team, I want each bot to tell the team what it is really doing, so that I can play with them as a team.

**Acceptance criteria**
- Given Bot chat is On or Team plans only, then a bot sends a plan line to its Teammates only (never to an enemy, (TEAM) mark, BOT tag) when it really: starts flanking; falls back / retreats; spots enemies; reloads in a fight ("Reloading, cover me."); needs backup; plants the bomb / is defusing; picks up the dropped bomb; follows the VIP; and, on the human side in Zombie, falls back to high ground.
- Given a bot says a plan, then that is what it does at that moment (evidence: the log of the bot's real decision next to its line).
- Given "enemy spotted", then the line always gives the count ("Enemy spotted at bombsite B, 3 of them") and names a landmark when one is near (bombsite A / B, the hostages, our spawn, their spawn, the VIP), otherwise "near me" (teammates see the bot on the minimap); never a compass or relative direction.
- Given the rates, then a bot says at most one plan line per 20 s, a team gets at most 4 plan lines per minute, and a bot says nothing in its first 5 s after spawn.
- Zombie-side bots say no plan lines; Free For All / classic bots (no team) say no plan lines.

**Edge cases**
- A bot that changes its mind right after a plan line does not send a second one within 20 s.
- A map with no bombsite, hostage or VIP: landmarks are spawns only, otherwise "near me".
- A bot that dies right after spotting: its line is still sent if the spot happened while alive; never a plan line from a dead bot.
- Every navigation source keeps working (`TestNavSourcePriority` keeps passing).

**Out of scope:** Bots reacting to or obeying humans' messages; radio commands; voice.

### Priority and order (P15co)

| Order | Feature | MoSCoW | Depends on |
|---|---|---|---|
| 4 | F4 (P15co.1) Send and receive chat | Must | none |
| 5 | F5 (P15co.2) Chat history | Must | F4 |
| 6 | F6 (P15co.3) Mute a player | Must | F5 |
| 7 | F7 (P15co.4) Server notes: joins, leaves, loadout changes | Must | F6 |
| 8 | F8 (P15co.5) Bot chat: setting, rationing, reactions, zombie taunts | Must | F4 |
| 9 | F9 (P15co.6) Bot team plan lines | Must | F8 |

F8 and F9 can run in parallel with F5 to F7 once F4 is in. P15co is independent of P15cn (tasks 1 to 3); P15cn.3's chat line appears in the
chat once both F7 and P15cn.3 are in (whichever lands second wires it).

### Open questions (P15co)

None (all resolved in `goal.md`).

## P15cq: hostage rescue, second pass (APPROVED by the human 2026-12-28, with changes)

Drafted by the architect (2026-12-28); decisions H54-H80 in `hostage-rescue-p15cq/proposal.md` section 8. One task folder per feature,
acceptance criteria in each `description.txt`:

| # | Id | Feature | Depends on | Priority |
|---|---|---|---|---|
| 15 | P15cq.1 | Weapon rules of a hostage round: Rebels frag only, Special Force no frag, Rebels pick up anything, Rebel bots take a stronger weapon | - | Must |
| 16 | P15cq.2 | New hostage models per characteristic, with their crouch and scared animations | - | Must |
| 17 | P15cq.3 | Hostage control: a Rebel leads a hostage home, and who controls a hostage | 16 | Must |
| 18 | P15cq.4 | Killing a hostage: next-round punishments and the last-hostage round result | 17 | Must |
| 19 | P15cq.5 | When its leader is killed: coward, neutral and brave hostages | 16, 17 | Must |
| 20 | P15cq.6 | Hostages run to a rescue zone they see, and take cover in a fight near it | 19 | Should |
| 21 | P15cq.7 | Hostages on the minimap of the team that controls them | 17 | Must |
| 22 | P15cq.8 | Hostages in the kill cam | 16 | Must |
| 23 | P15cq.9 | Rebel bots defend the hostages, hunters chase a rescue, guards take strays home | 15, 17, 18, 19 | Must |
| 24 | P15cq.10 | Special Force bots attack by different routes | 23 | Must |
| 25 | P15cq.11 | Acceptance and documents | all | Must |

Nothing open: H78 (the hunters may shoot the Special Force leader or the hostage he leads) and H79 (guards lead strays home) resolved by the human 2026-12-28.
