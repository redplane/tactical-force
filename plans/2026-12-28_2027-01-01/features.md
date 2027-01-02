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

## P15cr: Zombie Survivor, zombie healing and the free sprint, spare and bought magazines (APPROVED by the human 2026-12-29)

Source: `zombie-survivor-p15cr/goal.md` (18 of 18 questions resolved; every default approved, Q13 changed: extra magazine costs rifle 3,
marksman 3, sniper 4). The human: "Go ahead and I only care about the final result": this division is approved under that authorisation.
Everything Zombie is multiplayer only (as today). The magazine rule is a gameplay rule outside Zombie, so it is built and shown in
**single-player and multiplayer** (SP/MP parity). Every task is built in its own worktree; evidence uses the test build, every PR also gets a
real-build smoke run; agent runs set `TF_LOADOUT_DIR` to a scratch folder.

### F10 (P15cr.1) Zombie healing up to half health and a free sprint with a screen effect — Must

**User story:** As a zombie player, I want my sprint to cost nothing and to feel fast on my screen, and as a human player I want a wounded zombie
to recover only part of his health, so that zombies cannot sit out damage and the sprint is a clear, free burst.

**Acceptance criteria**
- Given a living zombie of a Live Zombie round (Classic or Survivor) whose health is below half of his start health, when he is still, has not
  attacked and has not been hurt for 3 s, then he regains 300 HP every 3 s, never above half of his start health (start 2500: from 1100 he
  stops at 1250; a first zombie with 5000 stops at 2500).
- Given a zombie at or above half of his start health, then he never heals.
- Given the red low-health blink (below 20 % of the start health), then it is unchanged.
- Given a living zombie with any health (also 1 HP), when he presses the skill key with the skill ready, then the sprint starts (275 u/s, 10 s,
  20 s cooldown after it ends) and his health does not change; "NOT ENOUGH HEALTH" never shows; the press does not block his healing.
- Given the sprint starts, then on his own screen the view widens by 15 degrees over 0.3 s and light speed streaks show at the screen edges;
  when it ends (time out, death, round end, turning human) the view narrows back over 0.5 s and the streaks fade: the screen is exactly as before.
- Given a spectator watching that zombie in first person, then he sees the same effect; every other player sees nothing new (the sprint sound
  stays).
- Given a zombie bot, then it sprints whenever the sprint helps it, whatever its health.
- Given any other game play or single-player, then nothing changes.

**Edge cases:** the sprint effect never stacks with a scope or other FOV change left behind (a zombie has none; the view returns to the player's
own FOV setting); a round that ends during the sprint leaves no wide view on the next round; the heal cap uses the start health of the current
zombie life (a new infection starts again at 2500).

**Out of scope:** new skills, the sprint's speed, duration or cooldown.

### F11 (P15cr.2) Spare magazines at spawn and per-ammo carry limits — Must

**User story:** As a human player, I want to start with a small, fixed number of spare magazines for my weapons, so that ammunition is limited
and worth planning.

**Acceptance criteria**
- Given a human spawns with a loaded gun, then his reserve of its ammo type is the gun's **spare magazines x its magazine size**: rifle 2
  (AK-47, FAMAS G2, Galil, M4A1, SG 552), marksman rifle 2 (AUG A3), sniper rifle 2 (AWP, Scout, AR-10, Dragunov), SMG 3 (MAC-10, MP5, MP7,
  P90, UMP-45, TMP), pistol 5 (HK USP, Colt Python with a magazine of 6, Glock 18, Desert Eagle, Five Seven, Beretta M9, P228), Primary
  shotgun 3 full tubes (M3 24, XM1014 21 shells), Serbu 5 full tubes (15 shells). The gun itself is loaded as today (the spare count does not
  include the magazine in the gun).
- Given two carried weapons share an ammo type (USP and UMP-45: .45 ACP), then the reserve is the sum of what each brings (5 x 12 + 3 x 25 =
  135) and both use it.
- Given a human's reserve, then his carry limit of that ammo type is what his loadout gave at spawn: an ammo box or a dropped gun of that type
  refills only up to it.
- Given a human picks up a gun whose ammo type his loadout did not give, then his limit for that type rises by that gun's default spare
  magazines (a picked-up AK-47: at most 60 rounds more).
- Given grenades, the knife, the shield or the C4, then nothing changes.
- Given a bot, then it keeps today's full reserve and today's limits in every game play.
- Given a human in any game play (Default, Team Deathmatch, Free For All, Ghost, Classic Zombie, a hostage round, the VIP's kit) and in
  single-player, then the same amounts apply; on fy_ / aim_ maps only the melee weapon is given (unchanged).
- Given a new weapon is added later, then it must have its kind's spare count (a self-test fails for a gun with no entry).

**Edge cases:** a loadout whose weapon is cleared at spawn (hostage-round bans, fy_ / aim_) brings no reserve; the test-build `give` and
`tf_test_give` keep working for evidence; a weapon dropped and picked up again does not add more limit than its first time.

**Out of scope:** buying extra magazines (F12), survivors' unlimited reserve (F13).

### F12 (P15cr.3) Buying extra magazines in the loadout — Must

**User story:** As a human player, I want to spend loadout points on extra magazines for my primary and secondary weapon, so that I can trade
weapons or armour for more ammunition.

**Acceptance criteria**
- Given the loadout screen, then the Equipment tab shows two rows, **Primary magazines** and **Secondary magazines**, each with +/- buttons
  like the grenade count, starting at +0.
- Given a weapon in the slot, then each extra magazine costs: pistol 1, SMG 2 (TMP included), rifle 3, marksman rifle 3, sniper rifle 4,
  Primary shotgun 2, Serbu 1; the cost counts against the same 10-point budget as weapons, grenades and armour; + is refused when the points
  are not enough (no other limit).
- Given no weapon in the slot, then its magazine row is greyed at +0.
- Given the player changes or removes the weapon in a slot, then that slot's extra magazines go back to 0.
- Given the slot's row, then it shows the weapon with its spare total (for example "AK-47 - 2 + 1 spare magazines").
- Given a saved profile, then the counts are saved and load again; an older profile loads with +0; a profile over budget is refused as today.
- Given a human spawns (or changes loadout near his spawn), then his spare magazines are the free count of F11 plus the bought ones, and his
  carry limit rises with them.
- Given a weapon of the slot is cleared at spawn (a hostage-round or VIP ban, fy_ / aim_), then its bought magazines give nothing.
- Given single-player and multiplayer, then both behave the same.
- A self-test pins every magazine cost (as `TestLoadoutCosts` pins the weapon costs).

**Out of scope:** a bigger budget; bot loadouts; magazines for grenades, the knife or the shield.

### F13 (P15cr.4) The Survivor round — Must

**User story:** As a player of a Zombie match, I want rounds where a few unstoppable survivors with endless ammunition hold out against
everybody else as zombies, so that Zombie has a second, different kind of round.

**Acceptance criteria**
- Given the host's zombie type is Survivor, when the 20 s countdown ends with at least 2 living players, then the survivor count is 1 for 2-8
  living players, 2 for 9-15, 3 for 16-29, 4 from 30, picked at random preferring players who were not survivors in the previous round;
  every other living player becomes a zombie in place with 2500 health (no first-zombie bonus).
- Given fewer than 2 living players, then "Waiting for players" shows as in Classic.
- Given the countdown of a Survivor round, then the centre text reads "Survivors are chosen in N"; at the pick each player sees "You are a
  SURVIVOR" or "You are a ZOMBIE" for 3 s; the scoreboard names the sides Survivor and Zombie.
- Given a zombie hits a survivor, then the survivor is damaged like a knife hit (slash 35, stab up to 80; armour takes 10 %), never infected;
  a killed survivor stays dead (spectates) and does not become a zombie; the kill feed uses the zombie hand icon and the zombie gets the frag.
- Given a killed zombie, then he waits for the next round (no respawn).
- Given a survivor, then he keeps his loadout (the shield removed, as in every Zombie round), has 100 HP and his loadout's armour; the reserve of
  every gun he carries (also picked up) never goes down (reloads take their time, the HUD shows the reserve as unlimited); grenades are not
  unlimited; bought magazines make no difference.
- Given every survivor dead (or disconnected), then the Zombies win; every zombie dead -> the Survivors win; the clock (3:00 unless the host
  set a time) runs out with a survivor alive -> the Survivors win; the Classic win sounds and pictures are used.
- Given a player joins after the pick, then he spectates until the next round; before the pick he spawns as a human candidate.
- Given zombies of a Survivor round, then the healing cap, the free sprint, the knockback, the blink and the speeds are those of Classic.
- Given bots, then survivor bots play the human side's tactics with the unlimited reserve and zombie bots hunt the survivors.
- Given Classic (the host's zombie type Classic), then the round is exactly as today.
- Logs (`TFZOMBIE` lines for the type, the pick, the wins) and test-build stages let an evidence run check every item.

**Edge cases:** the last survivor disconnecting ends the round at once; a survivor killed by the world counts as dead; 2 players gives 1 vs 1;
the previous round's survivors fill in only when too few others remain.

**Out of scope:** Mix and choosing the type in menus (F14); new models or weapons for survivors.

### F14 (P15cr.5) Classic, Survivor or Mix: Create Server, the vote and the server list — Must

**User story:** As a host and as a voter, I want to choose Classic, Survivor or Mix for a Zombie match, so that we play the kind of zombie
rounds we like.

**Acceptance criteria**
- Given Create Server with Zombie as the game play, then a row "Zombie type: Classic / Survivor / Mix" shows (hidden for other game plays),
  Classic by default, remembered like the other rows, and used for every map reached without a vote; a dedicated server sets it in its config.
- Given Mix, when each round starts, then the server picks Classic or Survivor 50 / 50, independently each round, and announces it to every
  player during the countdown ("Classic round" / "Survivor round").
- Given the end-of-match vote's Game play stage, when a voter clicks Zombie, then a second row of tiles Classic, Survivor, Mix shows under it
  (same stage, same 10 s); Zombie wins on its total votes as today; if it wins, the kind with the most votes among the Zombie voters wins (tie
  at random; a Zombie voter with no kind counts for Mix); a Zombie voter counts as voted for the early close only after picking a kind; the
  result reads "Zombie (Survivor)" and so on; the voted kind applies to the voted map only (the map after it uses the host's setting).
- Given the server list, then a Zombie server shows "Zombie (Classic)", "Zombie (Survivor)" or "Zombie (Mix)".
- Given bots, then they never vote. Single-player is unaffected.

**Edge cases:** a Zombie vote when no zombie map is installed (Zombie is not offered, as today); an older client in the list still sees
"Zombie".

**Out of scope:** per-round voting; any other game play.

### F15 (P15cr.6) Acceptance and documents — Must

**User story:** As the human, I want every part shown working together and the rules written down, so that later work keeps them.

**Acceptance criteria**
- Every item of F10-F14 shown together with bots: Classic, Survivor and Mix matches (MP), the vote and Create Server, and the magazine rule in
  single-player and multiplayer (test build); a real-build smoke run clean.
- CLAUDE.md, the agent wiring blocks and `TACTICAL_FORCE.md` updated: the Zombie sections (type, Survivor, heal cap, free sprint) and a new
  rule "New weapon -> its magazine kind" (spare count and extra-magazine cost) next to the loadout catalogue rule.

### Priority and order (P15cr)

| Task | Feature | Title | Depends on | MoSCoW |
|---|---|---|---|---|
| 27 | F10 (P15cr.1) | Zombie healing up to half health and a free sprint with a screen effect | none | Must |
| 28 | F11 (P15cr.2) | Spare magazines at spawn and per-ammo carry limits | none | Must |
| 29 | F12 (P15cr.3) | Buying extra magazines in the loadout | 28 | Must |
| 30 | F13 (P15cr.4) | The Survivor round | none (uses 27's rules once merged; 28 not needed) | Must |
| 31 | F14 (P15cr.5) | Classic, Survivor or Mix: Create Server, the vote and the server list | 30 | Must |
| 32 | F15 (P15cr.6) | Acceptance and documents | 27-31 | Must |

Parallel lanes (separate worktrees): **27**, **28 -> 29** and **30 -> 31** can run at the same time. 30 does not wait for 27: its zombies use
whatever healing and skill rules are in the fork when it merges (the shared rule applies to both kinds). 31 needs the zombie-type host setting
that 30 adds; its menu and vote parts may start once the architecture names that setting. 29 needs 28's per-weapon spare counts and carry
limits. Merge conflicts in the shared Zombie files (27 and 30) are resolved by whichever lands second.

### Open questions (P15cr)

None: all 18 resolved by the human 2026-12-29.

## P15cs: Zombie Nemesis, a third kind of Zombie round (APPROVED by the human 2026-12-29, with changes)

Source: `zombie-nemesis-p15cs/goal.md` (20 of 20 questions resolved). The human: "Q16. No unlimited spare ammo. About the gravity, only change
to 0.8 when nemesis uses skill, otherwise, it will be normal. About the rest, I approve". So: Q16 takes the alternative (humans keep the normal
spare magazines, bought magazines and carry limits of P15cr.2 / P15cr.3); Q11 is changed (gravity 0.8 x the server gravity only while the
nemesis's sprint runs); every other default is approved. Everything is **multiplayer only** (the Zombie match exists only in multiplayer). Every
task is built in its own worktree; evidence uses the test build, every PR also gets a real-build smoke run; agent runs set `TF_LOADOUT_DIR` to a
scratch folder. Words: a **Nemesis round** is a round of kind Nemesis; a **nemesis** is a player picked as the super zombie; the other side are
**humans**.

### F16 (P15cs.1) The Nemesis round and the nemesis — Must

**User story:** As a player of a Zombie match, I want rounds where a few very strong nemeses hunt and kill the humans instead of infecting them,
so that Zombie has a "boss" round that plays differently from Classic and Survivor.

**Acceptance criteria**
- Given the host's zombie type is Nemesis (the host setting accepts `nemesis`), when the 20 s countdown ends with at least 2 living players,
  then the nemesis count is 1 for 2-8 living players, 2 for 9-15, 3 for 16-29, 4 from 30, picked at random preferring players who were not
  nemesis in the previous round; every other living player stays human (no ordinary zombie exists in a Nemesis round).
- Given fewer than 2 living players, then "Waiting for players" shows as in Classic.
- Given the countdown of a Nemesis round, then the centre text reads "Nemesis appears in N"; at the pick a nemesis sees "You are the NEMESIS"
  and every human "The Nemesis has appeared" for 3 s; the scoreboard names the sides Human and Nemesis; a nemesis's name tag reads Nemesis.
- Given a nemesis, then he has **10000 HP** whatever the number of players or nemeses, no armour; the Classic zombie's player model, hand and
  sounds; run 250 u/s, walk 68.75 u/s, crouch 54 u/s (walk and crouch silent); the free sprint skill (275 u/s, 10 s, 20 s cooldown, the
  P15cr.1 screen effect).
- Given a wounded nemesis who is still, has not attacked and has not been hurt for 3 s, then he regains 300 HP every 3 s up to **7500** (75 % of
  his start health) and never above; above 7500 he never heals; below 2000 (20 %) he blinks red for humans.
- Given a nemesis hits a human, then the human is **never infected**; the hand does double knife damage (slash 70, stab up to 160; armour takes
  10 % of melee), so two slashes or one full stab kill a 100 HP human; the kill feed shows the zombie hand icon and the nemesis gets the frag.
- Given a human's bullet, knife or explosion hits a living nemesis, then he is shoved at **half** the zombie shove (2.25 m/s bullet and melee at
  30 damage, 3.0 m/s explosion at 100, linear below, never below a quarter, at most once per 0.75 s, none during a climb) and is **never
  staggered**; a flashbang affects him like a Classic zombie.
- Given the humans, then each keeps his own loadout (the shield removed, as in every Zombie round) with the normal spare magazines, bought
  magazines and carry limits (P15cr.2, P15cr.3): no unlimited reserve.
- Given a killed human, then he stays dead (spectates) until the next round; he never comes back as a zombie or a nemesis. A killed nemesis
  also waits for the next round.
- Given every human dead (or disconnected), then the Nemesis side wins (`humans-killed`); every nemesis dead (or disconnected) -> the Humans win;
  the clock (3:00 unless the host set a time) runs out with a human alive -> the Humans win; the Classic win sounds and pictures are used.
- Given a player joins after the pick, then he spectates until the next round; before the pick he spawns as a human candidate.
- Given a human kills a nemesis, then he gets the frag of a zombie kill.
- Given the host's zombie type Classic or Survivor, then those rounds are exactly as today.
- `TFZOMBIE` log lines (the type, the round kind, the pick, the health, the heal steps, the wins) and test-build stages let an evidence run check
  every item.

**Edge cases:** 2 players gives 1 nemesis against 1 human; the previous round's nemeses are picked again only when too few others remain; the last
nemesis disconnecting ends the round at once (Humans win), no new nemesis is picked; a human killed by the world (a fall) counts as dead; a
nemesis at exactly 7500 does not heal; a heal step that would pass 7500 stops at 7500; several nemeses never hurt each other (the teammate rule).

**Out of scope:** the gravity (F17), the minimap (F18), bots (F19), choosing Nemesis in menus, the vote and Mix (F20); a distinct nemesis model
or sounds (later, when the human provides them); nemesis-only weapons.

### F17 (P15cs.2) Lighter gravity while the nemesis sprints — Must

**User story:** As a nemesis, I want my sprint to also make me lighter, so that the burst lets me leap further and reach humans.

**Acceptance criteria**
- Given a living nemesis whose sprint is not running, then he falls with the normal server gravity (jumps and falls exactly like any player).
- Given a nemesis starts his sprint, then for its 10 s he falls with **0.8 x the server gravity** (a standing jump reaches about 25 % higher);
  when the sprint ends he falls with the normal gravity again.
- Given the switch happens in mid-air (the sprint starts or ends during a jump or a fall), then his current velocity is kept and only the gravity
  changes from that moment (no jolt, no hop).
- Given he dies, the round ends or he disconnects during the sprint, then the sprint ends and normal gravity is restored at once; his body falls
  with normal gravity; the next round starts with normal gravity.
- Given his own client, then his movement is predicted with the same gravity as the server (no jitter or rubber-banding at the switch, also at
  high ping).
- Given fall damage, then it is computed as today from his landing speed.
- Given every other player (humans, Classic and Survivor zombies, ghosts) and every other game play, then gravity is unchanged.
- A `TFZOMBIE` log line at each switch and a test-build stage show the jump height with and without the sprint.

**Edge cases:** the sprint started on a ladder or in water (gravity there behaves as today; the factor applies when he leaves it while the sprint
runs); the server gravity changed by the host during the round (0.8 x the current value); a spectator watching him in first person sees the same
movement.

**Out of scope:** gravity for any other player or zombie type; a change of the sprint's speed, duration or cooldown.

### F18 (P15cs.3) The nemesis sees every human on his minimap — Must

**User story:** As a nemesis, I want to see where every living human is on my minimap, so that I can hunt them anywhere on the map.

**Acceptance criteria**
- Given a living nemesis, then his minimap shows every living human as a red marker at the human's real position, updated continuously (as often
  as teammate markers), whatever the distance or the walls.
- Given a human dies, disconnects or the round ends, then his marker disappears.
- Given the human's model behind a wall, then it is still never sent to the nemesis (the anti-wallhack model culling stays); only the radar
  position is sent. This is a human-named exception to the anti-wallhack radar rule, for a living nemesis only.
- Given a human, a dead nemesis, a spectator, a player of a Classic or Survivor round, or any other game play, then the minimap is exactly as
  today (humans see a nemesis only by the normal heard-shooter rule).
- Given the messages, then no client other than a living nemesis ever receives the humans' live positions (checked in an evidence log of what
  each client is sent: a `TFRADAR...` line).
- Given the flashbang, then a flashed nemesis's minimap behaves as a flashed player's minimap does today.

**Edge cases:** 30+ players (up to 4 nemeses, many humans: the update stays within the network budget); a human on another floor (shown as on the
minimap's existing floor rules).

**Out of scope:** showing the nemesis to the humans; positions of items or hostages.

### F19 (P15cs.4) Bots in a Nemesis round — Must

**User story:** As a player with bots, I want nemesis bots that hunt the humans and human bots that fight a nemesis, so that a Nemesis round plays
well with bots on both sides.

**Acceptance criteria**
- Given a nemesis bot, then it uses the zombie bot tactics (rush, climb to high ground, go for lone humans), knows every living human's position
  (like the nemesis minimap), goes for the nearest reachable human, sprints whenever the skill is ready (with the sprint's lighter gravity once
  F17 is in), and heals under the nemesis rule (up to 7500).
- Given human bots, then they play the human-side tactics of a Zombie match (stay together, retreat, focus fire on the nemesis) with the normal
  spare magazines a bot gets (bots keep their full reserve, as everywhere).
- Given bot chat, then a nemesis bot uses the existing zombie taunts (no new lines) and human bots chat as in a Zombie match, under the host's
  `tf_bot_chat` setting.
- Given a 5 v 1 and a 10 v 2 bot match, then both sides win rounds at times in the evidence runs (no side that can never win).

**Edge cases:** a nemesis bot whose nearest human is unreachable (it picks the next reachable one); a nemesis bot with no living human left (the
round is already over).

**Out of scope:** new bot chat lines; tuning of other zombie bot tactics.

### F20 (P15cs.5) Nemesis in Create Server, the vote, the server list and Mix — Must

**User story:** As a host and as a voter, I want to choose Nemesis as a Zombie type, and Mix to include it, so that we can play Nemesis rounds.

**Acceptance criteria**
- Given Create Server with Zombie as the game play, then the "Zombie type" row offers **Classic / Survivor / Nemesis / Mix** (Classic by
  default), remembered like the other rows and used for every map reached without a vote; a dedicated server sets `nemesis` in its config.
- Given Mix, when each round starts, then the server picks Classic, Survivor or Nemesis **one third each**, independently every round, and
  announces it during the countdown ("Classic round" / "Survivor round" / "Nemesis round").
- Given the end-of-match vote's Game play stage, when a voter clicks Zombie, then the kind row shows Classic, Survivor, Nemesis, Mix; the
  winning kind follows the P15cr.5 rules (a tie at random, a Zombie voter with no kind counts for Mix); the result reads "Zombie (Nemesis)";
  the voted kind applies to the voted map only.
- Given the server list, then a Zombie server with the Nemesis type shows "Zombie (Nemesis)".
- Given bots, then they never vote. Single-player is unaffected.

**Edge cases:** a saved Create Server choice from before this change loads as before; an older client in the list sees "Zombie"; the tiles fit
the vote screen at 1600x900 and smaller windows.

**Out of scope:** per-round voting; weights other than equal thirds.

### F21 (P15cs.6) Acceptance and documents — Must

**User story:** As the human, I want every part shown working together and the rules written down, so that later work keeps them.

**Acceptance criteria**
- Every item of F16-F20 shown together with bots and at least one human client: Nemesis matches of several sizes (1 and 2 nemeses), a Mix match
  that rolls all three kinds, Create Server and the vote (test build); Classic and Survivor rounds unchanged; a real-build smoke run clean.
- CLAUDE.md, the agent wiring blocks and `TACTICAL_FORCE.md` updated: the Zombie types bullet (Nemesis, Mix thirds), the nemesis rules (10000 HP,
  heal to 75 %, double knife hand, half shove and no stagger, gravity 0.8 only during the sprint, the minimap exception to the anti-wallhack
  radar rule).

### Priority and order (P15cs)

| Task | Feature | Title | Depends on | MoSCoW |
|---|---|---|---|---|
| 33 | F16 (P15cs.1) | The Nemesis round and the nemesis | none | Must |
| 34 | F17 (P15cs.2) | Lighter gravity while the nemesis sprints | 33 | Must |
| 35 | F18 (P15cs.3) | The nemesis sees every human on his minimap | 33 | Must |
| 36 | F19 (P15cs.4) | Bots in a Nemesis round | 33 (uses 34 and 35 once merged) | Must |
| 37 | F20 (P15cs.5) | Nemesis in Create Server, the vote, the server list and Mix | 33 | Must |
| 38 | F21 (P15cs.6) | Acceptance and documents | 33-37 | Must |

Parallel lanes (separate worktrees): after 33 merges, **34**, **35**, **36** and **37** can run at the same time. 36 does not wait for 34 or 35:
the bots use the sprint gravity and their own knowledge of human positions whatever is merged (bots are exempt from the radar rule); conflicts in
the shared Zombie files are resolved by whichever lands second.

### Open questions (P15cs)

None: all 20 resolved by the human 2026-12-29.

## P15ct: hostage rescue - reversed spawns, zone defence, bots that fire at once, armour like Counter-Strike (APPROVED by the human 2026-12-29) - DONE: F22-F30 merged (tasks 39-47; acceptance task 44, game/primext tf-base-466)

Source: `hostage-rescue-p15ct/goal.md` (15 of 15 questions resolved, decisions H81-H95) and the architect's design
`hostage-rescue-p15ct/proposal.md`. The human: Q12 "I want the penetration like counter strike"; the TF-only guns "Take the nearest"; "about the
rest, I approve" (every other default, the overrides of proposal section 6 and the listed test changes). Bots and the hostage round are
**multiplayer only**; the armour change applies in single-player and multiplayer alike. Every task is built in its own worktree; evidence uses
the test build, every PR also gets a real-build smoke run; agent runs set `TF_LOADOUT_DIR` to a scratch folder. One task folder per feature,
acceptance criteria, edge cases and out of scope in each `description.txt`:

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 39 | F22 (P15ct.1) | Bots open fire as soon as they can: no hold for a fire-mode switch, a short burst pause while moving, a fair sight-trace budget with a counter, a guard fires while walking back, a fast first turn (every game play) | As a player with bots, I want a bot that sees an enemy to shoot as soon as its difficulty allows | - | Must |
| 40 | F23 (P15ct.2) | Armour penetration per weapon as in Counter-Strike (TF-only guns take their nearest twin), and a test-build hit-box overlay | As a player, I want an armoured enemy to die from a believable number of hits | - | Must |
| 41 | F24 (P15ct.3) | Reversed spawns in a hostage round: Special Force at the hostages, Rebels at random points near the zone (our spawn file, CSDM, points generated at map load and saved, CT spawn; H113), the spawn file tool | As a player, I want Special Force to start at the hostages and escort them to the zone through the Rebels | - | Must |
| 42 | F25 (P15ct.4) | Rebel bots: zone holders and hunters (ambush, then chase the rescue), the escort routes, the hostage line-of-fire geometry | As a Special Force player, I want Rebels defending the zone and hunting my escort | 41, 39 | Must |
| 43 | F26 (P15ct.5) | Special Force bots escort the hostages to the zone: leader, escorts ahead, flankers | As a player with Special Force bots, I want them to escort the hostages to the zone, rescue first (H110-H112) | 41, 42, 45, 46 | Must |
| 44 | F27 (P15ct.6) | Acceptance and documents | As the human, I want every part shown together and the rules written down | 39-43, 45, 46, 47 | Must |
| 45 | F28 (P15ct.7) | Hostages follow their rescuer strictly: only the Special Force member who called them (no take-over, no gunfight pause or flight while they follow him), on his own path in single file 1.5 m + 1.1 m per place behind him, at his pace with a 4.31 m/s catch-up, never stuck more than 3 s; hand-over to the nearest other Special Force member within 10 m in sight when he dies (H96-H104; added 2026-12-29) | As a Special Force player, I want the hostages I called to stay right behind me on my path until they are rescued | 41 | Must |
| 46 | F29 (P15ct.8) | Hostages run to the rescue zone when it is safe: a hostage nobody leads (Held or Lost, also cowering) runs by its route (80 / 50 / 30 m by trait, no sight of the zone needed) when it is safe (no fight near, no Rebel seen or near, no Rebel watching the route or the zone), not in the first 10 s, not while a Special Force member it sees is within 20 m; hides or scatters on the way when it is not (H105-H109; added 2026-12-29) | As a Special Force player, I want a hostage nobody leads to run to the zone by itself when it is safe | 41, 45 | Must |
| 47 | F30 (P15ct.9) | Hit boxes follow the drawn player pose: a shot hits a player where the shooter's screen showed him when he fired (gait layer, upper-body blend, torso twist, cross-fades, at the time his client drew him; bots, NPC shots and single-player at the current pose), a zombie's back box traced again, the engine hull cache replaced (H114; added 2026-12-30) | As a player, I want my shot to hit an enemy exactly where I saw him | 40 | Must |

Parallel lanes (separate worktrees): **39**, **40** and **41** have no dependency and can run at the same time (39 first if only one lane: it is
the quickest win and every game play gains from it); **45** after 41; **46** after 45; **42** after 41 and 39; **43** after 42, 45 and 46; **47** after 40 (independent of 39 and 41: a parallel lane); **44** last.
Recommended order (one lane): **39, 40, 41, 45, 46, 42, 43, 47, 44** (47 may run any time after 40).

### F28 (P15ct.7) Hostages follow their rescuer strictly - Must (added 2026-12-29)

Request (human 2026-12-29, verbatim): "I saw that the hostages didnt follow the special force member well. So now, I want them to follow strictly
to the one who rescued them." With "I only care about the final result", the architect's defaults are the decisions H96-H103 (recorded in
`hostage-rescue-p15ct/goal.md`); design `45. P15ct.7 Hostages follow their rescuer strictly/architecture-design.md`; acceptance criteria, edge
cases and out of scope in that folder's `description.txt`. Multiplayer only (the hostage round, H3).

- **User story:** As a Special Force player leading hostages, I want the hostages I called to stay right behind me, on the path I take and at my
  pace, until they are rescued, so that an escort is not lost to hostages that trail, stall, wander off or get taken by a teammate.
- **Acceptance (summary):** only the rescuer leads it (another member's call: `taken`, H97); no gunfight pause or flight while it follows him
  (H98; a flashbang still blinds it); it walks his trail and leaves it only where a hostage cannot go (H99); single file 1.5 m + 1.1 m per place,
  lag p95 <= 1.5 m and max <= 4 m beyond its place while he moves, closed up within 2 s after he stops (H100); his pace, catch-up 169.6 u/s
  standing / 56.5 u/s crouched (H101); stuck less than 3 s, never a teleport (H102); a Rebel-led hostage moves the same way but keeps H21 / H22
  (H103); everything else of the hostage round unchanged.
- **Hand-over (H104, the human's follow-up answer 2, 2026-12-29):** when the rescuer dies, leaves or changes team, a hostage that was following
  him follows the nearest other living Special Force member within 10 m in its sight (no roll, every trait, within 2 s of the death); only
  when nobody qualifies is it Lost and acts by its trait (a coward runs randomly, H70). Stage `strict-handover`, self-test `TestHandover`.
- **Changed stages (APPROVED):** `tf_test_hostage takeover` and `gunfight-neutral` (the human's follow-up answer 1 confirms them, 2026-12-29).
- **Dependencies:** after 41; tasks 46 and 43 depend on it (43's leader pacing reads the follower trail lag); task 44 runs its checks.

### F29 (P15ct.8) Hostages run to the rescue zone when it is safe - Must (added 2026-12-29)

Request (human 2026-12-29, verbatim, follow-up answer 4): "I dont see hostages run to the rescue zone when it is safe, I want them to be more
active". With "I only care about the final result", the architect's defaults are the decisions H105-H109 (recorded in
`hostage-rescue-p15ct/goal.md`); design `46. P15ct.8 Hostages run to the rescue zone when it is safe/architecture-design.md`; acceptance
criteria, edge cases and out of scope in that folder's `description.txt`. Multiplayer only (the hostage round, H3).

- **User story:** As a Special Force player in a hostage round, I want a hostage that nobody leads to run to the rescue zone by itself when the
  way there is safe, and to hide when it is not, so that hostages take part in their own rescue instead of standing still.
- **Acceptance (summary):** reach by hostage route, 80 m brave / 50 m neutral / 30 m coward, no sight of the zone needed (H105); Held or Lost,
  also cowering, not following, not blinded, not stopped by its rescuer, not while a Special Force member it sees is within 20 m (H106); safe =
  no fight within 15 m for 3 / 5 / 8 s, no Rebel seen in that time or within 8 m, no Rebel within 10 m of the route or 12 m of the zone with a
  line of sight (H107); on the way a fight, a Rebel seen within 15 m or a watched route / held zone sends a brave or neutral to cover and a
  coward scattering, and the run goes on when safe again; rescued alone with no frag (H108); never in the first 10 s of Live (H109); one
  `zone-run ... hold why=` line at most every 10 s; everything else of the hostage round unchanged.
- **Changed tests (APPROVED as a direct consequence of answer 4, flagged for the human's veto):** `TestSeesZone` is replaced by `TestRunReach`
  and `TestMayRun`; the out-of-range step of `tf_test_hostage zonerun-<trait>` moves beyond the new route reach.
- **Dependencies:** after 41 and 45; task 43 depends on it (its escorts cover a hostage running alone, H112); task 44 runs its checks.

### F30 (P15ct.9) Hit boxes follow the drawn player pose - Must (added 2026-12-30)

Request: the follow-up of task 40's hit-box overlay finding (the server traced a player's boxes in a different pose from the one drawn:
legs off by up to 36 u running, arms 7-26 u, head 1-9 u). The human (2026-12-30, verbatim): "Ok, approve"; behind it the complaint "enemies
are nearly impossible to kill"; defaults, no questions, only the final result. Decision H114 (recorded in `hostage-rescue-p15ct/goal.md`);
design `47. P15ct.9 Hit boxes follow the drawn player pose/architecture-design.md`; acceptance criteria, edge cases and out of scope in that
folder's `description.txt`. Single-player and multiplayer (every game play).

- **User story:** As a player, I want my shot to hit an enemy (human or bot) exactly where my screen showed him when I fired, head, chest,
  arms and legs as drawn, running, crouched or crouch-walking, so that enemies are no longer nearly impossible to kill.
- **Acceptance (summary):** drawn-vs-traced box gap p90 <= 2 u core / <= 4 u limbs for every stance, human and bot target, 0 and 100 ms
  shooter latency, n >= 30 per cell, beside the old engine-pose table; the shared pose equals the renderer within 0.05 u; >= 9 of 10 headshots
  on the drawn head of a running, crouched and crouch-walking target; drawn limbs outside the player box are hit; the ballistic shield
  unchanged; SP and MP alike (bots, NPCs and SP at the current pose, humans rewound); kill cam on the drawn body; <= 0.5 ms average / 2 ms
  p99 per server frame with 32 players and fps within 5 %; a zombie's back box traced again; no engine change.
- **Existing tests:** none changes by design. Only if `tf_test_botaim ray` leaves its +-5 points is the bot aim calibration table
  (`ModelAccuracy`) re-measured (the approved hit shares stay); any other existing expectation that fails is a stop-and-report to the human,
  never an edit.
- **Reported to the human, not changed:** `zombie.mdl` has no head hit group (zombies take no headshots).
- **Dependencies:** after 40 (merged); independent of 39 and 41; task 44 runs its checks.

### F24 (P15ct.3) addendum: generated Rebel spawn points (H113, added 2026-12-29)

The human (verbatim): "if the spawn point are very few near hostage rescue zone (to spawn Rebel), during the map load, calculate and generate randomly, then update the spawn point for future use". When our spawn file and the CSDM points near a zone give fewer than 8 Rebel points, the map load generates checked points near the zone up to 12 and saves them to `maps/<map>.hostage-spawns.cfg` (marked generated, regenerated when the map changes; a hand-recorded file is never overwritten); the second load reads the file and does not generate again; under 50 ms; log `rebel=zone-gen` plus `file-kind=`; a file is committed only where the generated points look poor in screenshots (check cs_siege at least). Design: task 41 `architecture-design.md` ADDENDUM A; criteria in its `description.txt`.

### F26 (P15ct.5) addendum: rescue first (H110-H112, added 2026-12-29)

The human's follow-up answer 3 (verbatim): "Special force will prioritize rescueing hostage and take them to the rescue zone". While a hostage
needs rescue no Special Force bot hunts, two of every three spare bots escort (H110); a leader never leaves his route to fight (shoots while
walking, stops at most 2 s for an enemy within 15 m, never more than 3 m off the route, H111); every hostage that needs rescue gets a fetcher
within 0.5 s and a hostage running alone gets an escort as cover (H112). Task 43 now depends on 41, 42, 45 and 46.

### Open questions (P15ct)

None: all 15 resolved by the human 2026-12-29.

## P15cu: hostage HP bar, Ghost rebalance, no Special Force snipers in Ghost, ammo bought by calibre (APPROVED by the human 2026-12-30) - DONE: F31-F39 merged (tasks 48-57; acceptance task 56, game/primext tf-base-464)

Source: `p15cu-hostage-hp-ghost-ammo/goal.md` (24 of 24 questions and 6 of 6 sub-questions resolved; hostage decisions H115-H120). The human's
last answer (verbatim): "7b. Agree, in addition, when the knife hits the shield, the hit shield sound must be emitted. For the rest, defaults are
ok". Overrides P15cf.6 (ghost shield, ghost without armour), P15cg.4 (no shield for Special Force in Ghost), P15cg.7 (one-hit ghost knife),
P15cj.1 (70 % shield ghost bots and the shield approach styles), parts of P15cf.10 (ghost bot approach and targets) and P15cr.3 (extra magazines
per slot). The hostage bar, the Ghost parts and the bots are **multiplayer only**; the ammo packs and the knife-on-shield sound apply in
**single-player and multiplayer alike**. Every task is built in its own worktree; evidence uses the test build with `TF_LOADOUT_DIR` set to a
scratch folder; every PR also gets a real-build smoke run. Acceptance criteria, edge cases and out of scope are in each task's
`description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 48 | F31 (P15cu.1) | Hostage HP bar while a hostage is led: above its head, for the leader's team only (H115-H118, H120) | As a player escorting or guarding a hostage, I want to see how hurt it is | - | Must |
| 49 | F32 (P15cu.2) | Hostage HP bar in the personal and the final kill cam, by the watcher's team (H119) | As a killed player, I want the replay to show the health of the hostage my team was leading | 48 | Must |
| 50 | F33 (P15cu.3) | Ghost equipment: no shield for ghosts, ghost armour (loadout and bots), the ghost-bot shield removed | As a ghost, I want armour instead of a shield | - | Must |
| 51 | F34 (P15cu.4) | Special Force in a Ghost match: the shield allowed again, no sniper or marksman rifle (loadout, pick-up, note) | As a Special Force player in Ghost, I want rifles, shotguns, SMGs and the shield, and nobody sniping ghosts | 50 | Must |
| 52 | F35 (P15cu.5) | The ghost knife: plain knife damage, x 1.5 from behind (rear 90 degrees); a knife on a shield always plays the shield-hit sound (every game play, SP and MP) | As a ghost, I want a sneak attack from behind to pay off | - | Must |
| 53 | F36 (P15cu.6) | Ghost bots sneak: attack from behind, never charge a group, flank with the flashbang, mission first, avoid a shield's covered side | As a player against ghost bots, I want them careful and sneaky | 50, 51, 52 | Must |
| 54 | F37 (P15cu.7) | Ammo packs by calibre: 12 types at 1 point each, kept whatever the guns, carry limit, pick-up, death, profile and wire migration (SP and MP) | As a player, I want to buy ammunition by type for any gun I may use | - | Must |
| 55 | F38 (P15cu.8) | Ammo packs in the Equipment tab: a card per type, "-" / "+", the "(No gun compatible)" warning | As a player, I want to choose my ammunition in the loadout menu | 54 | Must |
| 56 | F39 (P15cu.9) | Acceptance and documents | As the human, I want every part shown together and the rules written down | 48-55 | Must |

Parallel lanes (separate worktrees): **48**, **50**, **52** and **54** have no dependency on each other and can start at the same time; **49**
after 48; **51** after 50 (same Ghost loadout filters); **55** after 54; **53** after 50, 51 and 52; **56** last. Recommended order (one lane):
**54, 55, 50, 51, 52, 53, 48, 49, 56**. Shared files only (CMake lists, `TACTICAL_FORCE.md`, the loadout catalogue): 50, 51 and 54 all touch the
loadout filters and should merge one at a time. Tasks 48 and 49 touch the hostage code that the open P15ct tasks 45 and 46 change: start them
after 45 and 46 merge, or rebase on them.

### F31 (P15cu.1) Hostage HP bar while a hostage is led - Must

- **User story:** As a player whose team leads a hostage, I want to see its health above its head, so that the escort knows when to protect it and
  the guards know when theirs is in danger.
- **Acceptance (summary):** a hostage led by a Rebel shows a pale-yellow health bar (P15ca.20 tag look, one bar, no name) to every Rebel (alive,
  dead, spectating) and a team-less spectator, never to Special Force; led by Special Force the reverse; Held, Going home, Lost, Escaping alone,
  cowering, rescued or dead: no bar; a take-over moves it in the same frame; the health reaches only the clients allowed (message log per client);
  drawn only when visible (packet, line of sight, 52 m, not scoped, not flashed); ghosts on cs_ hostage maps lead like any Rebel; MP only.

### F32 (P15cu.2) Hostage HP bar in the kill cam - Must

- **User story:** As a killed player, I want the replay to show the health of a hostage my team was leading, so that I see what happened to it.
- **Acceptance (summary):** personal and final kill cam: a replayed hostage shows the bar with its recorded health while, at that moment, it was
  led by the watcher's team; never for a hostage the other team led; a hostage the killer could not see is not in the replay (P15cq.8 unchanged).

### F33 (P15cu.3) Ghost equipment - Must

- **User story:** As a ghost, I want to wear Kevlar or Kevlar + Helmet instead of carrying a shield, so that I survive a little longer but must
  sneak.
- **Acceptance (summary):** no ghost (human or bot) spawns with, picks up or is given a shield on any map; a ghost keeps the armour of his loadout;
  ghost bots get armour by the bot rule; the ghost-bot shield (70 %) and its approach styles are gone; flashbang tactics and concussion immunity
  unchanged; armour changes nothing in speed, opacity, shadow or sound.

### F34 (P15cu.4) Special Force weapons in a Ghost match - Must

- **User story:** As a Special Force player in Ghost, I want rifles, shotguns, SMGs and the shield, and no sniping, so that the ghosts are fought
  up close.
- **Acceptance (summary):** AWP, Scout, AR-10, Dragunov and AUG A3 cleared at spawn (no refund) and never picked up or given (humans, bots, the
  VIP); a cleared human gets one chat note per map; Special Force humans may carry the shield (loadout, pick-up, armoury; as_ VIP ban kept);
  Special Force bots never carry a shield; other game plays unchanged.

### F35 (P15cu.5) The ghost knife and the knife on a shield - Must

- **User story:** As a ghost, I want my knife to hurt more from behind, so that a sneak attack pays off; as any player, I want to hear a knife
  strike a shield.
- **Acceptance (summary):** the one-hit kill is gone; a ghost's slash / stab on Special Force does the plain knife damage, x 1.5 when he is in the
  victim's rear 90 degree arc at the hit (a full stab from behind kills a 100 HP armoured player, a slash does not); other knives unchanged; every
  knife hit a shield stops or reduces (in hand or on the back) plays the shield-hit sound at the contact point, SP and MP, every game play.

### F36 (P15cu.6) Ghost bots sneak and play the mission - Must

- **User story:** As a player against ghost bots, I want them to sneak up from behind, avoid groups, flank with the flashbang and play the
  mission, so that they are dangerous instead of running straight into the guns.
- **Acceptance (summary):** ghost bots approach from behind and out of view; never approach while 2 or more Special Force players can see the way
  in; use the flashbang to flank a held position (cs_ maps included); mission first (as_ the VIP, de_ the bomb, cs_ the escort leader, then any
  Special Force player), ambush where there is no mission; against a shield holder they go for the uncovered side; measured over bot rounds.

### F37 (P15cu.7) Ammo packs by calibre - Must

- **User story:** As a player, I want to buy ammunition packs by calibre with my loadout points, kept whatever my guns, so that I can carry ammo
  for my own guns or for a gun I plan to pick up.
- **Acceptance (summary):** 12 ammo types, 1 point per pack (.338 10, 7.62 NATO 10, 5.56 30, 7.62x39 30, 9 mm 30, .45 ACP 30, 4.6x30 30, 5.7x28
  30, .357 SIG 26, .50 AE 14, .357 Magnum 12, 12-gauge 8), several packs, the 10-point budget only; packs kept when a gun changes or is removed
  by a rule; carry limit = free spare magazines + bought rounds; a picked-up gun adds its spare magazines and its own ammo on top; at death the
  gun drops its type's reserve, unused types vanish; old `primaryMags` / `secondaryMags` and the v4 wire converted (no version change); bots
  unchanged; SP and MP alike; every gun's ammo type has a pack row (self-test).

### F38 (P15cu.8) Ammo packs in the Equipment tab - Must

- **User story:** As a player, I want a card per ammo type with "-" / "+" and a warning when no gun of mine uses it, so that I choose my ammo
  easily.
- **Acceptance (summary):** the two magazine cards are replaced by 12 cards (the loadout's types first), each "5.56 NATO - 30 rounds - 1 point",
  "-" / "+", "Packs: N", "(No gun compatible)" when neither Primary nor Secondary uses the type; the Primary / Secondary rows read "M4A1 - 2 spare
  magazines + 60 rounds"; over-budget "+" refused with a reason; read-only in a game.

### F39 (P15cu.9) Acceptance and documents - Must

- **User story:** As the human, I want every part shown working together and the rules written down, so that later work keeps them.
- **Acceptance (summary):** F31-F38 shown together (Ghost on de_, cs_ and as_ with bots and a human; a hostage round; the loadout menu in SP and
  MP); `CLAUDE.md`, the agent wiring blocks and `TACTICAL_FORCE.md` updated; real-build smoke run clean.

### Open questions (P15cu)

None: all resolved by the human 2026-12-30.

## P15cv: hostage rescue - Rebels hunt the hostages, rescue or kill half wins, spawns by distance, hostages and zones on the minimap (APPROVED by the human 2026-12-31)

Source: `hostage-rescue-p15cv/goal.md` (11 of 11 questions resolved, Q12 derived; hostage decisions H121-H132). Q1-Q8 and Q10 take their
defaults; Q9 changed by the human (verbatim: "Rebel cannot know how many hostages are alive, only special force can know": the hostage counters
go to Special Force and team-less spectators only); Q11: no frag grenade for the Rebels in a hostage round; Q12 (derived): Rebels get no kill-feed row of
a hostage death; Q13 (H133, later human decision): Special Force may carry the frag grenade in a hostage round (replaces H55), bots never throw
one whose blast would reach a hostage. Overrides P15ct.3 (always-swapped spawns, Rebels near the zone), the win order H25-H27 / H60 / H61, the Rebel control of
P15cq.3 (H57, H75-H77, H103), the Rebel parts of P15cq.5 (H70-H72), the punishments P15cq.4 (H58, H59, H62), the hostage memory H30-H33, the
Rebel bot roles of P15ct.4 (H87, H88: protect, hold fire), the minimap rule P15cq.7 (H75), the Rebel case of the HP bar (P15cu.1) and the Rebel
frag grenade of H54. **Multiplayer only** (single-player has no hostages, H3). Ghost on cs_ maps: the ghosts are the Rebels, every rule binds
them. **Speed (human):** few tasks, short evidence (about 3 rounds per map, test build, `TF_LOADOUT_DIR` scratch), one real-build smoke for the
batch (task 64). Acceptance criteria, edge cases and out of scope are in each task's `description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 59 | F40 (P15cv.1) | Spawns by distance: Special Force swapped beside the hostages only when their own spawns are over 60 m of route (or no route); Rebels in a band 15-40 m of route from a zone, away from Special Force and the hostages (H121, H122) | As a Rebel, I want to start where I must both defend the zone and hunt; as Special Force, I want my own spawn when it is close enough | - | Must - **done 2026-12-31 (PR #534)** |
| 60 | F41 (P15cv.2) | Rebels lose control of the hostages: no Use, no Rebel leading or going home, no punishments, no hostage memory, no frag grenade for Rebels and the frag allowed for Special Force in a hostage round, HP bar for Special Force only (H125, H126, H130, H131, H133) | As a Rebel, I want to kill hostages freely; as Special Force, I want hostages that wait for me | - | Must - **done 2026-12-31 (PR #532)** |
| 61 | F42 (P15cv.3) | Rescue or kill half wins: the count rule, frags, kill-feed row and counters for Special Force only, round-end texts (H123, H124, H129, H132) | As either team, I want a clear target that decides the round | 60 | Must - **done 2026-12-31 (PR #533)** |
| 62 | F43 (P15cv.4) | Minimap: Special Force see every living hostage, Rebels none; both teams see the rescue zones (H128) | As Special Force, I want to know where every hostage is; as anyone, I want to see the zones | 60 | Must - **done 2027-01-01 (PR #535)** |
| 63 | F44 (P15cv.5) | Rebel bots hunt the hostages (zone holders and hostage hunters, no hold fire for hostages, ghosts too) (H127) | As a player against Rebel bots, I want them to go for the hostages | 59, 60, 61 | Must - **done 2027-01-01 (PR #536)** |
| 64 | F45 (P15cv.6) | Acceptance and documents | As the human, I want it shown working together and written down | 59-63 | Must - **done 2027-01-01 (task 64)** |

Parallel lanes (separate worktrees): **59** and **60** can start at the same time; **61** and **62** after 60 (they can run in parallel); **63**
after 59, 60 and 61; **64** last. Recommended order (one lane): **60, 61, 59, 62, 63, 64**. All touch the hostage code: merge one at a time.

### F40 (P15cv.1) Spawns by distance - Must

- **User story:** As a Rebel, I want to start away from the rescue zone and from Special Force, so that I must both defend the zone and hunt; as
  Special Force, I want to start at my own spawns unless they are too far from the hostages.
- **Acceptance (summary):** once per map load the average route from the Special Force spawns to the nearest hostage decides: at most 60 m ->
  own spawns, over 60 m or no route -> beside the hostages (P15ct.3 rule), logged; Rebels at a random free point 15-40 m of route from the nearest
  zone, outside every zone, >= 30 m (route and straight line) from and out of sight of every Special Force spawn in use, >= 20 m from every hostage;
  fewer than 8 points -> limits relax step by step (Special Force distance to 20 m, then the band to 10-60 m), never inside a zone or beside the
  Special Force spawns; generated spawn files regenerated, hand points outside the band skipped; waypoints always win.

### F41 (P15cv.2) Rebels lose control of the hostages - Must

- **User story:** As a Rebel, I want to kill any hostage without punishment; as Special Force, I want hostages that wait for me to rescue them.
- **Acceptance (summary):** a Rebel's Use on a hostage does nothing; states Held, Led by Special Force, Lost, Escaping alone, Rescued, Dead (Going
  home and Led by a Rebel gone); a Lost hostage takes cover by its trait and waits for Special Force; zone run alone kept and counts as rescued;
  scared pose and gunfight reactions kept; no punishment loadout; H30-H33 memory gone (call rolls kept); no frag grenade for the Rebels in a
  hostage round (loadout cleared, pick-up refused); Special Force may carry it (loadout and pick-up, humans and bots; H55 replaced by H133) and a
  Special Force bot never throws a frag whose blast would reach a hostage; HP bar only for Special Force-led hostages, never to Rebels.

### F42 (P15cv.3) Rescue or kill half wins - Must

- **User story:** As either team, I want a clear target that decides the round.
- **Acceptance (summary):** N hostages at round start; Rebels win at killed >= ceil(N / 2) (every death counts), Special Force at rescued >=
  ceil(N / 2) or every Rebel dead; every Special Force dead or the clock out -> Rebels; a map with no hostage: elimination; frags Rebel +1, Special
  Force -1, world 0; kill-feed row and ALIVE / RESCUED / DEAD counters with targets sent only to Special Force and team-less spectators; new
  round-end texts shown to everyone.

### F43 (P15cv.4) Minimap: hostages for Special Force, zones for both - Must

- **User story:** As Special Force, I want to see every hostage on my minimap; as any player, I want to see the rescue zones.
- **Acceptance (summary):** Special Force (alive, dead, spectating) and team-less spectators get every living hostage's marker live through walls
  (positions only, a human-named anti-wallhack exception); Rebels never (no message holds a hostage position); every player sees the zones in
  their real shape all round; `TFRADARHOSTAGE` with no leak line.

### F44 (P15cv.5) Rebel bots hunt the hostages - Must

- **User story:** As a player against Rebel bots, I want them to go for the hostages while some hold the zone.
- **Acceptance (summary):** holders / hunters split kept; hunters go to the nearest reachable hostage group first and kill hostages (start
  positions known, moved hostages tracked by sight or sound only), led hostages and leaders shot when seen, then Special Force; holders stay within
  15 m of their zone and shoot Special Force and any hostage in sight; no hold fire for hostages; ghost bots on cs_ the same with their sneak.

### F45 (P15cv.6) Acceptance and documents - Must

- **User story:** As the human, I want the new hostage round shown working together and written down.
- **Acceptance (summary):** F40-F44 together on 2-3 cs_ maps (Default and Ghost), about 3 rounds per map with bots and a human client; one
  real-build smoke; `CLAUDE.md`, the agent wiring blocks and `TACTICAL_FORCE.md` updated, the replaced H-decisions marked.

### Open questions (P15cv)

None: all resolved by the human 2026-12-31.

## P15cx: hostage rescue - Special Force rescuers and attackers, Rebels ambush the escort routes, hostages run to a zone they see (APPROVED by the human 2027-01-01)

Source: `hostage-rescue-p15cx/proposal.md` (22 of 22 questions answered by the human 2027-01-01, verbatim: "17. Yes, look for more. About the
rest, I approve" and "18. Ok, also, bots can use markman rifle like aug a3. 19. At least 40m. About the rest, I approve"; hostage decisions
H135-H156 in its section 5b, and the later human inputs of 2027-01-01: H157 on ghost bots and near hostages, H158 (Q23) on routes chosen from experience). Q1-Q16 and Q20-Q22 take their defaults; Q17 against the default (widen the route search, 4 x route 1 in a
hostage round); Q18 adds the marksman rifles (AUG A3) to the long-range attacker's draw; Q19 a long hall is at least 40 m (and the Q21 hard
limit moves to 40 m). Overrides the zone-run reach and holds H105, H106, H107 (zone check), H109; the strict follow (H96-H104) only for a
following hostage that sees a zone; the Special Force escort plan H89, H110, H112 (H111 kept for the rescuers); the Rebel holders / hunters
(H87, H88, H127) in Default; the ghost part of H127 and the P15cu.6b cs_ mission; the P15cq.10 / H68 route limit in hostage rounds only.
**Multiplayer only** (hostages and bots). No rule for human players changes (the human Special Force get a team chat hint, the human Rebels an
alarm line). Ghost on cs_ maps: the Special Force split applies (H140), the long-rifle part does not (H156). **Speed (human):** short evidence
(about 3 rounds per map, test build, `TF_LOADOUT_DIR` scratch), one real-build smoke for the batch (task 73). F46-F49 are left for P15cw
(tasks 65-68, no section here yet). Acceptance criteria, edge cases and out of scope are in each task's `description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 69 | F50 (P15cx.1) | Hostages run to a rescue zone they see: line of sight and 50 m straight line, route at most 75 m, every trait, a following hostage too (leader keeps +1), simpler safe rule (H144-H147) | As a player, I want hostages that see a zone close by to run in when it is safe | - | Must |
| 70 | F51 (P15cx.2) | Special Force bots: 1-2 rescuers, the rest attackers that clear the routes and hunt, the clear-route report (and a team chat hint for humans), a wider route search, sniper / marksman attackers down long halls, routes chosen from experience (H135-H140, H149-H154, H158) | As Special Force with bots, I want the team to attack and clear the way while one or two lead the hostages | - | Must |
| 71 | F52 (P15cx.3) | Rebel bots ambush the escort routes at close range, weighted by past Special Force use, and answer a zone alarm (H141, H143, H155, H156, H158) | As a player against Rebel bots, I want them in short-range ambushes on the routes and rushing to a threatened zone | 70 | Must |
| 72 | F53 (P15cx.4) | Ghost bots ambush on a hostage map, never the hostage start area, a near hostage first (H142, H143, H157) | As Special Force in Ghost, I want the ghosts to ambush the escort, not storm the hostage spawn | 71 | Must |
| 73 | F54 (P15cx.5) | Acceptance and documents (H148; decisions table H135-H158, H173-H176, H177-H181, H182, H183 (cancelled) and H184-H195) | As the human, I want it shown working together and written down | 69-72, 76, 83, 86, 88, 89 | Must |
| 76 | F57 (P15cx.6) | Rescuers lead the hostages out: collect without thrash, call where the walk stalls, walk through a small zone, the middle hold never restarts, measured at 5:00 with a real 5 v 5; rescuer leash, no wait, guards (diagnosis fixes 1-5, H173-H176) | As a player with Special Force bots, I want the rescuers to gather the hostages fast, stay with them, leave at once with guards and bring every follower in | 69-72 | Must (added 2027-01-01) |
| 83 | F64 (P15cx.7) | Rescue leaders survive the walk out: 1 guard for 2 rescuers, the leader walks on and shoots, a 20 m hand-over, a second trip for hostages in other rooms, the 30 s check for a rescuer walking to his hostages (H177-H181) | As a player with Special Force bots, I want the leaders to survive the walk out and more hostages brought in | 76 | Must (added 2027-01-01) |
| 86 | F67 (P15cx.8) | Attackers clear the route, rescuers follow: the attackers push down the rescuer's chosen route ahead of him, the rescuer with his hostages and guard follows, never alone; the rescuers-strayed fix (H182) | As a player with Special Force bots, I want the route cleared ahead of the rescuer so the hostages reach the zone | 83 | Must (added 2027-01-01) |
| 87 | F68 (P15cx.9) | **CANCELLED 2027-01-01** (replaced by 88 and 89; the stuck-leader fix of its work in progress is reused by 89). Rescuers follow close behind the attackers: the rescuer about 10-15 m behind the live front, moving when the attackers move; the attackers advance with the rescuer group; the stuck-leader route-trap fix; task 86 gate kept (H183) | As a player with Special Force bots, I want the rescuer group and the attackers to move down the route together | 86 | Must (added 2027-01-01) |
| 88 | F69 (P15cx.10) | One rescue wins, every hostage dead loses: Special Force win at the first rescue (a zone run too) or with every Rebel dead; the Rebels only with every hostage dead, every Special Force player dead, or the clock with no rescue; HUD RESCUED x / 1, DEAD x / N, new round-end texts; Rebel bots keep one post per zone (H184, H187-H189) | As a player, I want one rescue to win the round and the Rebels to need every hostage dead | 86 | Must (added 2027-01-01; description.txt pending) |
| 89 | F70 (P15cx.11) | The escort walks out as one group: rescuers call the hostages, the attackers join them, then the group walks out with the attackers in front, the hostages following the front attacker (the guide), the rescuer last covering the rear; the stuck-leader fix; nobody left at the hostage spawn at 30 s unless forming; in a Ghost match the whole team as one tight group (H185, H186, H190-H196) | As a player with Special Force bots, I want the attackers, the hostages and the rescuer to walk out together in that order | 88 | Must (added 2027-01-01; description.txt pending) |

Parallel lanes (separate worktrees): **69** and **70** can start at the same time; **71** after 70; **72** after 71; **76** after 69-72;
**83** after 76; **86** after 83; **87 cancelled** (2027-01-01); **88** after 86; **89** after 88; **73** last (after 76, 83, 86, 88 and 89; numbering
exception: 76, 83, 86, 88 and 89 were the next free numbers, and P15cy task 74 also waits for 73). Recommended order (one lane): **69, 70, 71, 72, 76, 83, 86, 88, 89, 73**. All touch the hostage or bot code: merge one at a time.

### F50 (P15cx.1) Hostages run to a rescue zone they see - Must

- **User story:** As a player in a hostage round, I want a hostage that sees a rescue zone close by to run in when it is safe, so that hostages
  really run to zones in real games.
- **Acceptance (summary):** a hostage (Held, Lost, cowering or following) runs when it has a line of sight to any point of a zone within 50 m
  straight line and a hostage route of at most 75 m, for every trait (H144, H145); safe = no shot / impact / blast within 15 m in the trait's
  3 / 5 / 8 s window, no Rebel seen in it or within 8 m, no Rebel with a line of sight within 10 m of the run; the 20 m Special Force hold and
  the first 10 s of Live are gone (H147); a following hostage leaves its leader, counts as rescued and the leader keeps +1 frag (H146); before
  and after diagnostic counts; self-tests and stages rewritten.

### F51 (P15cx.2) Special Force bots: rescuers and attackers - Must

- **User story:** As a player with Special Force bots, I want one or two to lead the hostages and the rest to attack, clear the routes and say
  which one is clear, so that Special Force no longer stand stuck at the hostage spawn.
- **Acceptance (summary):** rescuers 1 (1-4 living Special Force) or 2 (5 or more), a human leader counts, only rescuers fetch, a dead rescuer
  replaced after 2 s (H135, H136); attackers dealt over the routes, fight, chase at most 15 m off, hold the zone entrances, then hunt (H137);
  rescuers lead by the best-valued clear route, at most 20 s wait, re-route on unsafe (H138 as changed by H158); route clear / unsafe by H149, team chat hint for
  human Special Force (H150); route search up to 4 x in hostage rounds (H151); long halls >= 40 m, one attacker in three a sniper or marksman
  rifle in Default, leap-frog hold up to 8 s (H152-H154); Ghost too except the long rifles (H140, H156); target: on cs_italy_cz and cs_italy no
  non-rescuer Special Force bot within 15 m of the hostage spawn 30 s after Live (H148); **H158 (Q23, human 2027-01-01: "calculate multiple routes, depends on the experience in the past, pick the best ones (at least 1) for the current route"):** up to
  5 candidate routes per hostage group, a per-map route record `maps/<map>.tfroutes` (saved and reloaded, discarded when broken or when the
  map or navigation changed, never committed), each round uses the best routes from experience (at most 3, at least 1) while an untried route
  is still tried.

### F52 (P15cx.3) Rebel bots ambush the escort routes - Must

- **User story:** As a player against Rebel bots, I want them to ambush at close range on the routes Special Force use and to answer a zone
  alarm, so that they fight where their short-range guns win.
- **Acceptance (summary):** every Default Rebel bot on an ambush spot 3-12 m from a route, >= 15 m from every hostage start, outside every zone,
  no holders or hunters (H141); spots seeing <= 15 m down the route first, 15-40 m only as fallback, 40 m or more refused, fire only inside the
  weapon's useful range (H155); hostages in sight still shot; zone alarm on seeing a Special Force leader with hostages within 30 m of a zone,
  2 nearest free bots answer (1 with 3 or fewer), stay while the escort is there plus 10 s, one alarm per zone per 15 s, team line for human
  Rebels (H143); Rebel pool unchanged (H156); the ambushers watch every candidate route, more on the routes Special Force used most in past
  rounds (H158).

### F53 (P15cx.4) Ghost bots ambush on a hostage map - Must

- **User story:** As Special Force in a Ghost match on a hostage map, I want the ghosts to ambush on the way to the zone, not storm the hostage
  spawn.
- **Acceptance (summary):** ghost bots take spots on the hostage-to-zone routes only, never within 15 m of a hostage start, strike the passing
  Special Force player (the leader first) by the sneak / from-behind code, keep the flashbang flank, raise and answer zone alarms (H142,
  H143); **H157 (later human input 2027-01-01: "I didn't see ghost prioritized killing hostages when the hostages were near them"):** a
  living hostage within 10 m of a ghost bot (clear line, walking route at most 15 m, no view cone, never through a wall) is its first target,
  ahead of every Special Force player; the ghost-wait and the other gates do not apply to it (replaces H142's target order).

### F54 (P15cx.5) Acceptance and documents - Must

- **User story:** As the human, I want the reworked hostage round shown working together and written down.
- **Acceptance (summary):** F50-F53 together on cs_office, cs_italy and cs_italy_cz, Default and Ghost, about 3 rounds each, 5 v 5 bots; the
  H148 target measured; one real-build smoke; `CLAUDE.md`, the agent wiring blocks and `TACTICAL_FORCE.md` updated, the replaced decisions
  marked, the decisions table extended with H135-H158.

### F57 (P15cx.6) Rescuers lead the hostages out - Must (added 2027-01-01)

- **Source:** `hostage-rescue-p15cx/rescue-rate-diagnosis.md` (Natural bot rounds after tasks 69-72 rescued almost no hostage: task 70 0 in 9 rounds, task 71 1 in 8) and the human's
  answers of 2027-01-01. Decision ids H173-H176 (the coordinator named them H159-H162, but H159-H172 are the P15cy decisions).
- **User story:** As a player with Special Force bots, I want the rescuers to gather the hostages quickly, stay with them, leave at once with
  guards around them and bring every follower into the zone, so that Special Force win rounds by rescue.
- **Acceptance (summary):** fixes 1-5 of the diagnosis: a rescuer with followers keeps his collect target, measures near by path with a
  margin, leads out a short time after the first follower, gives up an unreachable hostage per hostage; a stalled walk calls from where it
  stands (same rolls); a leader walks through a zone too small for his file so every follower enters (cs_italy, cs_italy_cz); the middle hold
  never restarts; before and after natural rounds at 5:00 with a real 5 v 5 (host a team-less spectator). **H173** ("Stay with hostages";
  changes H139 for rescuers): a rescuer fights only near himself or the hostages and never hunts until he leads out. **H174** ("Leave at
  once"; replaces H138's 20 s wait): lead out at once on the best route, switch when an attacker reports trouble on it. **H175** ("Some
  members from special force must guard and cover the rescuers"): guards stay close to the rescuers and cover them, the rest attack; guard
  count, distances and their part in the replacement / hand-over are open defaults for the architect to propose and the human to confirm.
  **H176** ("Yes, change it"): `TestDecideHostageTask` may change its expectation.
- **Decisions (architect's choices, `hostage-rescue-p15cx/proposal.md` section 5b, task 76 `architecture-design.md`):**
  - **H173** ("Stay with hostages"; changes H139 for rescuers): until he leads out, a rescuer fights only an enemy within 15 m of him or of the
    hostage group, or one that hit him in the last 2 s; no hunt, no chase, no grenade throw; he walks back to the group after a fight;
    attackers unchanged.
  - **H174** ("Leave at once"; replaces H138's 20 s wait and its middle hold): when collecting ends the rescuer leads out at once on the
    best-valued route (H158), clear or not; he switches at a junction when his route turned unsafe and another is not unsafe and valued at
    least as high; the middle-of-route hold is removed too.
  - **H175** ("Some members from special force must guard and cover the rescuers"; architect's choices, human: "Do it, I care about the final
    result"): guards = min( rescuers, living Special Force players - rescuers ) (5 v 5: 2 rescuers, 2 guards, 1 attacker), bots only, one per
    rescuer (a human rescuer gets one too); with few bots the attackers are dropped first, then the guards, never the rescuer; a guard stays
    within 8 m of the group (a cover spot 4-8 m toward the threat while collecting, 5 m ahead on the route while leading), fights an enemy
    within 20 m of the group or one that hit him, chases at most 8 m beyond, never hunts; a dead rescuer's guard takes his role at once and a
    new guard comes from the attackers after 2 s; H104 unchanged; guards count with the rescuers in the H148 30 s check.
  - **H176** ("Yes, change it"): TestDecideHostageTask may change an expectation where fix 1 changes the rule (the collect ring by path with
    hysteresis, the kept target, the 8 s cap); each change listed with its reason.

### F64 (P15cx.7) Rescue leaders survive the walk out - Must (added 2027-01-01)

- **Source:** task 76 merged short of its rescue target (7 hostages rescued and 3 rescue wins in 9 rounds, against at least 8 and 2):
  leaders die on the walk out, only 1 of 5 Special Force bots attacks, a rescuer usually leads one hostage because the hostages start in
  different rooms. The human chose "One more fix round" (2027-01-01), all four changes approved. Task folder 83, depends on 76; 73 waits
  for it.
- **User story:** As a player with Special Force bots, I want more of them attacking, the leader walking on under fire, his hostages going to
  a teammate nearby when he falls, and a rescuer going back for hostages in other rooms, so that Special Force win by rescue.
- **Decisions:** **H177** (replaces H175's count) one guard for two rescuers (5 v 5: 2 rescuers, 1 guard, 2 attackers); with 1 rescuer, 1
  guard only when at least 2 other Special Force players are left. **H178** (replaces H111's stop of up to 2 s) the leader keeps walking and
  shoots while walking. **H179** (replaces H104's 10 m) the hand-over goes to any living Special Force member within 20 m in the hostages'
  sight. **H180** second trip: after a rescue or when his group is complete, a rescuer goes back for hostages still held in other rooms.
  **H181** (replaces task 76's 'within 15 m at 30 s') the 30 s check passes for a rescuer walking to his hostages with no hunt.
- **Acceptance (summary):** task 76's protocol (5:00, real 5 v 5 with the host a team-less spectator, 3 complete rounds on cs_italy,
  cs_italy_cz and cs_office; before = the task 76 code); the roles, the no-stop lead, the 20 m hand-over, the second trips and the 30 s check
  logged and self-tested; target as task 76: at least 8 hostages rescued and at least 2 rescue wins in the 9 after rounds (if missed, the
  numbers and per-round reasons go to the human, H52); task 76's mechanics still hold.

### F67 (P15cx.8) Attackers clear the route, rescuers follow - Must (added 2027-01-01)

- **Source:** task 83 merged short of its rescue target (6 hostages rescued and 3 rescue wins in 9 rounds, against at least 8 and 2):
  leaders die before the first zone in 6 of 9 rounds with no teammate within 20 m, and the Live + 30 s check found rescuers 55-75 m from
  their hostages in 5 of 9 rounds (rescuers-strayed). The human (2027-01-01, verbatim): "Attackers will attack to clean the route, the
  rescuer will follow. Rescuers should not go alone". Task folder 86, depends on 83; 73 waits for it.
- **User story:** As a player with Special Force bots, I want the attackers to clear the rescuer's route ahead of him and the rescuer to
  follow them, never alone, so that the hostages reach the zone.
- **Decisions:** **H182** (replaces H174's 'leave at once' and H137's independent sweep while a rescuer leads) the attackers push along the
  rescuer's chosen route ahead of him and clear it; the rescuer with his hostages and guard follows behind on the same route and never walks
  a stretch no teammate has gone through ahead of him; spacing and the stall / no-attacker cases are the architect's design. Plus the
  rescuers-strayed fix (H173 leash, H181 check pass in every round).
- **Acceptance (summary):** the task 76 / 83 protocol (before = task 83 code in the same build); attackers sent down the rescuer's route and
  the rescuer never ahead of the cleared point (logged distance to the nearest attacker ahead); stall and no-attacker cases shown; no
  rescuers-strayed line; target as tasks 76 and 83: at least 8 hostages rescued and at least 2 rescue wins in the 9 after rounds (if missed,
  the numbers and per-round reasons go to the human, H52).

### F68 (P15cx.9) Rescuers follow close behind the attackers - CANCELLED 2027-01-01 (replaced by F69 and F70, tasks 88 and 89)

- **Source:** task 86 made rescues worse (4 hostages rescued and 1 rescue win in 9 rounds, against 7 and 3 for the task 83 code in the same
  build; target at least 8 and 2): the rescuer lagged 80-180 m behind a stale front on cs_italy, attackers died on the route, the clock ran
  out, and in 2 rounds a leader stood in one spot for minutes. The human chose "Keep rule, speed it up" (2027-01-01). Task folder 87,
  depends on 86; 73 waits for it.
- **User story:** As a player with Special Force bots, I want the attackers and the rescuer group to move down the route together, the
  rescuer close behind the attackers, so that he is never alone, never left far behind, and the hostages arrive before the clock ends.
- **Decisions:** **H183** (refines H182) the rescuer never walks a stretch alone, keeps about 10-15 m behind the attackers and moves when
  they move, never waiting on a stale front; the attackers advance together with the rescuer group instead of running far ahead; plus the
  'leader stuck in one spot' route-trap fix; the task 86 rescuers-stay-with-hostages gate is kept.
- **Acceptance (summary):** the task 76 / 83 / 86 protocol (before = the task 86 behaviour behind a test-build switch in the same build);
  rescuer-to-front distance logged and near 10-15 m, never ahead of the cleared point; attackers never beyond the design's limit ahead; no
  leader standing beyond the design's limit; no rescuers-strayed line; target as before: at least 8 hostages rescued and at least 2
  rescue wins in the 9 after rounds (if missed, the numbers and per-round reasons go to the human, H52).

### F69 (P15cx.10) One rescue wins, every hostage dead loses - Must (added 2027-01-01)

- **Source:** the human 2027-01-01, verbatim: "As I see, the rescuer stuck in the hostage spawn zone, here's the plan, some rescuers will get
  the hostages, then the attacker will group with rescuer. The attacker will lead the way while the rescuer will cover the back. Change the
  winning condition so that: Rebel can only win when they kill all Special Force member or kill all hostages; Special Force will win when they
  can rescue at least 1 hostage or kill all the rebel", and his answers 1-2 (the clock with no rescue: Rebels; the first rescue ends the round;
  the Rebels need every hostage dead). Task folder 88 (description.txt to be written from the architect's design); replaces task 87 with F70.
- **Decisions:** H184 (the rule), H187 (a zone run also wins; to confirm), H188 (HUD and texts), H189 (one Rebel keeper per zone; to confirm).
- **Acceptance (summary):** `DecideHostage` by the new rule in Default, Ghost on cs_ and `tf_mode hostage`; RESCUED x / 1 and DEAD x / N;
  the new round-end texts; Rebel keepers at the zones; stages for first rescue, all dead, the clock; self-tests rewritten (changed by H184).

### F70 (P15cx.11) The escort walks out as one group - Must (added 2027-01-01)
- H197 (human 2027-01-01, replaces H195): the target of task 89 is balance: Special Force win 40-60 % of the decided rounds, Default (12+ rounds) and Ghost (9+ rounds) separately; the values are tuned and every step reported.
- H198 (human 2027-01-01): a Held or Lost hostage that sees a living Special Force member walks (within 8 m) or runs (beyond) to him and stops 2 m away; out of sight for 3 s it stops; not a follow, the Use call is still needed; Default and Ghost.
- H199 (human 2027-01-01): in a Ghost match Special Force bots never leave the group to chase a ghost, a lost ghost or a sound while a hostage needs rescue (every role); hunting only when no hostage is left.
- DONE 2027-01-01 (task 73, F50-F54, F57, F64, F67, F69, F70): PrimeXT tags tf-base-491 (88), tf-base-494 (89), tf-base-495 (documents); H200 accepted the task 89 residuals; task 87 and H183 cancelled.

- **Source:** the same input and the human's answers 3-4 (formation attackers, hostages, rescuer last; sequence: rescuers Use the hostages,
  the attackers group with the rescuer, then the group walks out). Task folder 89 (description.txt to be written from the architect's
  design); depends on 88.
- **Decisions:** H185, H186 (human); H190 (the hostages walk behind a guide, the front attacker; to confirm), H191 (group forming, the guard
  folded into the attackers; to confirm), H192 (spacing), H193 (the stuck fix, reused from task 87's work), H194 (the 30 s check), H195
  (target: at least 4 of 9 Default rounds won by rescue; to confirm).
- **Ghost variant (H196, human 2027-01-01):** in a Ghost match on a hostage map the whole Special Force bot team moves as one tight group
  (to the hostages, in the collect, on the walk out), guns covering every side, nobody alone; details (7 m ring, sectors, straggler hold,
  the check) in task 89's design section 4b, to confirm.
- **Acceptance (summary):** the tasks 76-86 protocol (before = the task 86 behaviour behind a test-build switch, both runs under F69's rule);
  formation order on the walk, guide hand-overs, nobody at the hostage spawn at 30 s unless forming, no unexplained stop over 5 s, the target.

### Open questions (P15cx)

None blocking (the human: "Do it, I care about the final result"). To confirm afterwards: H187, H189 (F69), H190, H191, H195 and H196's details (F70); see
`hostage-rescue-p15cx/proposal.md` section 5b.

## P15cy: hostage rescue - hostages start at random points near Special Force, Special Force always at the far spawn (APPROVED by the human 2027-01-01)

Source: `hostage-rescue-p15cy/goal.md` (human 2027-01-01, verbatim: "In addition, I don't want to use default hostage spawn point, same as
Rebel, I want the hostages to spawn randomly, but near the Special Force." and "I mean the new spawn point of Special Force, not the old one").
Hostage decisions H159-H172: Q1-Q4 answered by the human (10-25 m by route, scattered, Special Force always at `info_player_deathmatch`
replacing H121, a batch after P15cx); Q5-Q14 product-owner defaults approved under the human's speed instruction. Appended after P15cx
(tasks 69-73 untouched); starts when task 73 is merged. **Multiplayer only.** Speed: short evidence (about 3 rounds per map), one real-build
smoke (task 75). Acceptance criteria, edge cases and out of scope are in each task's `description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 74 | F55 (P15cy.1) | Hostages start at random scattered points 10-25 m by route from the Special Force spawn, at least 5 m apart, far from zones, drawn every round; Special Force always at the far spawn; Rebel band filtered by this round's hostages; relax steps and the mapper spots last; spawn file v3; P15cx bots read this round's positions (H159-H172) | As a player, I want the hostages at new places near Special Force every round | 73 | Must |
| 75 | F56 (P15cy.2) | Acceptance and documents (H172; decisions table H159-H172) | As the human, I want it shown working and written down | 74 | Must |

Order: **74, then 75** (one lane; both touch the hostage spawn and bot code).

### F55 (P15cy.1) Hostages start at random points near Special Force - Must

- **User story:** As a Special Force player I start at the far spawn with the hostages scattered a short walk away, at new places every round;
  as a Rebel I must find them.
- **Acceptance (summary):** Special Force always at `info_player_deathmatch` (fallback `info_player_start`, H161, H170); each hostage at its own
  random point 10-25 m by route from the nearest Special Force spawn in use, at least 5 m from another, route to a zone at least 40 m (straight
  25 m), never in a zone, walkable with a route to a zone (H159, H160, H163-H165); per round order Special Force, hostages, then the Rebel band
  filtered (20 m from every hostage, no line of sight, the draw keeps 8 Rebel points; H166); relax steps 0-4, the mapper's spots last, `why=no-nav`
  without navigation (H167, H169); candidates from the navigation source in the spawn file v3, positions drawn every round (H168); the P15cx
  bot code reads this round's positions, the route record kept per hostage area (H171); `TFHOSTAGE place` / `place-summary` logs and test-build
  tools (H172).

### F56 (P15cy.2) Acceptance and documents - Must

- **User story:** As the human, I want it shown working together and written down.
- **Acceptance (summary):** cs_office, cs_italy, cs_italy_cz, Default and Ghost, about 3 rounds each, 5 v 5 bots; H148 re-measured on the new
  positions; one real-build smoke; `CLAUDE.md`, the agent wiring blocks and `TACTICAL_FORCE.md` updated (H121 and the fixed start positions
  marked replaced), the decisions table extended with H159-H172; features.md section P15cy marked done.

### Open questions (P15cy)

None: Q1-Q4 answered by the human 2027-01-01; Q5-Q14 defaults (goal.md).

## P15cz: Gun game, a sub game play of Team Deathmatch and Free For All (goal APPROVED by the human 2027-01-01; **DONE 2027-01-01: tasks 77-82, 84 and 85 merged; acceptance in `82. P15cz.6 Acceptance and documents/evidence.md`, PrimeXT tag tf-base-493, hl PR #558**)

Source: `gun-game-p15cz/goal.md` (human 2027-01-01, verbatim request in the goal). Decisions G1-G19 = the architect's defaults Q1-Q19, all
approved by the human; Q6 is option A with the human's clarification ("only knife kill from the team which reaches the final number could end
the game"; time out: more kills, then the team with the first kill). Product-owner readings R1-R4 (goal.md) follow from the answers and are
listed for the human to confirm. **Multiplayer only** (Team Deathmatch and Free For All); single-player unchanged. An independent batch (no
hostage code); may run beside P15cx / P15cy. Speed: short evidence, one real-build smoke (task 82). Acceptance criteria, edge cases and out of
scope are in each task's `description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 77 | F58 (P15cz.1) | Gun game rules: host setting `tf_deathmatch_type` default / gungame; knife + one random catalogue gun (no shield) at every spawn and per counting kill, never the same twice; the knife stage at limit - 1 (FFA per player, TDM per team, living members stripped at once); only a knife kill of the player / team at limit - 1 ends the match; time-out results; loaded gun + its normal spare magazines, carry limit reset per roll (G1, G5-G15, R1-R3) | As a player, I want a new random gun per kill and a knife finish | none | Must |
| 78 | F59 (P15cz.2) | No grenades, armour or ammo packs from the loadout (no refund, one chat note); Drop does nothing, no death drop, floor / armoury / map armour refused, `give` refused in the real game, map ammo boxes refill to the limit (G16, G17) | As a player, I want everybody to fight only with the gun the game gave | 77 | Must |
| 79 | F60 (P15cz.3) | Choosing Gun game: Random (50 / 50 per match, announced, logged), the Create Server row "Sub game play", the vote kind rows under Team Deathmatch and Free For All (one-shot `tf_deathmatch_type_vote`), the server list labels (G1-G4, R4) | As a host and voter, I want to choose Default, Gun game or Random | 77 | Must |
| 80 | F61 (P15cz.4) | Bots under the same rules; a bot fights with every gun of the pool (per-gun check); knife-stage bots rush as knife fighters (G18) | As a player, I want bots that play Gun game well | 77, 78 | Must |
| 81 | F62 (P15cz.5) | "New weapon: <name>" on each roll; "Knife only: one kill to win" and the chat note "<name> / <team> is on the knife" (G19) | As a player, I want to know my gun and who is one kill from winning | 77 | Should |
| 82 | F63 (P15cz.6) | Acceptance (TDM and FFA with bots, Random, Create Server, vote, server list, no extras, per-gun bot check, Default and single-player unchanged, one real-build smoke) and documents (CLAUDE.md, the agent wiring blocks, TACTICAL_FORCE.md); also the floors everywhere (84) and bots stabbing (85), added 2027-01-01 | As the human, I want it shown working and written down | 77-81, 84, 85 | Must |
| 84 | F65 (P15cz.7) | The spare-round floors of P15cw.2 in every game play: at least 90 spare rounds of 5.56 NATO, 7.62x39 and 7.62 NATO, 120 of 9x19, 56 of 12-gauge, max( normal sum, floor ), packs on top, a pick-up raises the limit to the floor; Gun game's rolled gun gets the floor, reset per roll (G23, R6-R8, R12; added 2027-01-01) | As a player, I want enough spare rounds in every game play | none | Must |
| 85 | F66 (P15cz.8) | Bots slash and stab in every game play; a stab that would kill in one hit is preferred; replaces "a bot never stabs" (2026-12-09) (G20, R9-R11; added 2027-01-01) | As a player, I want bots that use the knife like a player | none | Must |

Order: **77 first**; then **78, 79 and 81 in parallel**; **80** after 78; **84** and **85** (added 2027-01-01, no dependency, in parallel with
any of 77-81); **82** last. 84 changes the shared spare rule that 77 uses for every roll; 85 changes the bot melee attack that 80's knife rush
uses. Whichever of 77 / 84 (80 / 85) merges second keeps the other working; 82 shows the combined result.

### F58 (P15cz.1) Gun game rules - random guns and the knife stage - Must

- **User story:** As a Team Deathmatch or Free For All player in a Gun game match, I want a random gun at every spawn and a new one after every
  kill, and the last kill made with the knife.
- **Acceptance (summary):** `tf_deathmatch_type gungame` plays Gun game in TDM and FFA only; knife + one random Primary / Secondary catalogue gun
  (shield, C4, tools, dev weapons excluded; equal chance; never the same twice in a row) at every spawn and per counting kill, deployed at once,
  knife kills included; suicide, world, team kills and kills outside the live match change nothing; a multi-kill rolls per kill; at limit - 1
  the knife stage (FFA: the player; TDM: the whole team, living members at once), kept through death; only a knife kill of the player / team at
  limit - 1 ends the match, other kills capped (R1); time out: FFA higher score then first reach, TDM higher score then the team with the first
  kill (R3); gun loaded with its normal spare magazines, no ammo packs, carry limit reset per roll; pure rules with self-tests and log lines.

### F59 (P15cz.2) No loadout extras, pick-up or drop in Gun game - Must

- **User story:** As a Gun game player, I want nobody to bring grenades, armour or extra ammo or to pick up or drop guns.
- **Acceptance (summary):** no grenade, armour or ammo pack of the loadout given, no refund, one chat note per match to the human; Drop does
  nothing; no weaponbox or ammo left at death; floor, `armoury_entity` and map armour refused; `give` refused in the real game (kept in the test
  build); map ammo boxes refill only up to the carry limit; bots alike; Default TDM / FFA unchanged.

### F60 (P15cz.3) Choosing Gun game - Must

- **User story:** As a host and as a voter, I want to pick Default, Gun game or Random for a TDM or FFA match.
- **Acceptance (summary):** `tf_deathmatch_type` default / gungame / random; the Create Server row "Sub game play" only for TDM and FFA, saved;
  Random drawn 50 / 50 at each map load, announced (centre text and chat note) and logged; the vote's kind rows under the TDM and FFA tiles (no
  pick = Random, tie at random, early close only after a kind, result "Team Deathmatch (Gun game)", voted map only, the Zombie kind row
  unchanged); the server list labels with the resolved kind; bots never vote.

### F61 (P15cz.4) Bots in Gun game - Must

- **User story:** As a player with bots, I want them to play Gun game by the same rules and fight with any gun.
- **Acceptance (summary):** bots under every rule of F58 and F59; a per-gun check shows a bot fighting with every pool gun; knife-stage bots rush
  their nearest reachable enemy; a re-roll mid-fight keeps them fighting; the bots-fire-at-once rules hold.

### F62 (P15cz.5) Gun game notes on the HUD and in chat - Should

- **User story:** As a Gun game player, I want to see which gun I got and who is one knife kill from winning.
- **Acceptance (summary):** "New weapon: <name>" for about 2 s per roll (last of a multi-kill); "Knife only: one kill to win" for the players
  concerned and one chat note to everyone "<name> is on the knife" (FFA) / "<team> is on the knife" (TDM) per entry; score frames and kill feed
  unchanged; nothing in Default; bots get no message.

### F63 (P15cz.6) Acceptance and documents - Must

- **User story:** As the human, I want Gun game shown working and written down.
- **Acceptance (summary):** TDM and FFA Gun game with bots (rolls, knife stage, knife finish, time-out tie-breaks), Random, Create Server, vote,
  server list, no extras, the per-gun bot check; Default TDM / FFA and single-player unchanged; one real-build smoke; CLAUDE.md, the agent wiring
  blocks (in sync) and TACTICAL_FORCE.md updated; this section marked done. **Added 2027-01-01:** the Gun game rolls show the floored spare
  (M4A1 then FAMAS: 90, 90), the knife-stage bots stab for a one-hit kill; the documents also carry F65 and F66.

### F65 (P15cz.7) Spare-round floors in every game play - Must (added 2027-01-01)

- **Source:** goal.md G23 (human 2027-01-01, verbatim: "B, check the previous tasks about backpack ammo, I want that to be applied in every game
  play"). Extends P15cw.2 (task 66), which gave the floors only in a Zombie match.
- **User story:** As a player of any game play, I want at least 90 spare rounds for my 5.56 / 7.62 rifle, 120 for my 9 mm gun and 56 shells
  for my shotgun, so that I do not run dry after two magazines.
- **Acceptance (summary):** in every game play a human spawns with max( the normal sum, the floor ) spare rounds per ammo type: 90 for 5.56
  NATO, 7.62x39 and 7.62 NATO (Scout and Dragunov included), 120 for 9x19, 56 for 12-gauge; other types unchanged; bought packs on top and in
  the carry limit; a picked-up gun of a type the loadout did not give raises the limit to at least the floor; Gun game: the rolled gun's spare
  and limit are the floor where one exists, reset per roll; the Zombie match keeps exactly the P15cw.2 amounts; the Survivor unlimited reserve
  unchanged; single-player alike (R6, to confirm); bots unchanged outside Gun game (R7, to confirm); the loadout screen per R8 (to confirm).

### F66 (P15cz.8) Bots slash and stab in every game play - Must (added 2027-01-01)

- **Source:** goal.md G20 (human 2027-01-01, verbatim: "Bot can slash and stab, if stab could kill enemy in one hit, they will prefer stabbing";
  "Every game play"). REPLACES the rule of 2026-12-09 (P15as.4) that a bot never stabs.
- **User story:** As a player fighting bots, I want a bot with a knife to stab when a stab finishes me, so that bots use the knife like a
  player.
- **Acceptance (summary):** a bot holding a melee weapon in any game play may slash or stab; when a stab would kill its target in one hit (R10)
  and the target is in stab reach, it stabs; otherwise it slashes (R11, to confirm); applies to every melee attack of a bot (knife, ghost
  knife, Survivor zombie hand, nemesis hand; R9, to confirm), a Classic infecting hit unchanged; the stab wind-up never freezes the bot or
  breaks the bots-fire-at-once rules; single-player has no bots; a log line per stab decision; self-tests.

### Open questions (P15cz)

None blocking: Q1-Q19 answered by the human 2027-01-01. For the human to confirm with this list: readings **R1** (kills beyond limit - 1 that
are not a knife kill are not counted), **R2** (a player joining a TDM team at limit - 1 spawns knife-only), **R3** (the time-out tie-break is the
team that scored the first kill of the match, not the first to reach the tied score), **R4** (Random is drawn again at every map load).

Follow-up 2027-01-01 (goal.md G20-G23): the human answered the architect's Q-GG1 (bots slash and stab, every game play: F66, task 85), Q-GG2
(older clients: "Update client", accepted, G21) and the vote self-test change 9 -> 15 options (G22), and asked for the P15cw.2 spare floors in
every game play (F65, task 84). **Still to confirm:** readings R5 (the vote self-test change), R6 (floors in single-player too), R7 (bots'
reserves unchanged outside Gun game), R8 (the loadout screen shows the floored spare in rounds), R9 (the stab preference for every bot melee:
knife, ghost knife, Survivor zombie and nemesis hands; a Classic infecting hit unchanged), R10 (the bot judges one hit from the real health,
armour and multipliers), R11 (otherwise it slashes), R12 (a gun removed by a ban rule brings no floor; packs still come). F65, F66 and tasks
84-85 wait for the human's approval.

## P15da: change the loadout profile in a game, twice per map (goal APPROVED by the human 2027-01-01) - DONE 2027-01-02: tasks 90, 91, 92 merged (PrimeXT tf-base-496, 497, 498; hl #562, #563, #564); evidence in the three task folders (task 92: "92. P15da.3 Acceptance and documents/evidence.md")

Source: `loadout-profile-change-p15da/goal.md` (human 2027-01-01, verbatim request in the goal). Decisions L1-L17 in its "Decisions (final,
2027-01-01)" table: L1-L6 and L8-L16 are the architect's defaults, approved; **L7 changed** (B always opens the loadout screen in a game,
REPLACING the human's 2026-12-09 rule that B does nothing when the loadout cannot be changed); **L17 added** (the Change confirm box previews
the target profile's 3 loadouts). **Single-player and multiplayer alike** (L13, the SP/MP parity rule). An independent batch (loadout code
only; it reads the Gun game state); may run beside P15cx / P15cy. Speed: short evidence, one real-build smoke (task 92). Full acceptance
criteria, edge cases and out of scope are in each task's `description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 90 | F71 (P15da.1) | The server keeps the player's profile (its 3 loadouts and selected tab, never the name) and a count of 2 changes per map load: the joining profile free, a different profile counted, refusals (0 left, invalid, Gun game), any loadout outside the registered profile ignored, reconnect keeps the count, map change resets it, old clients unchanged, the chat notes, the state sent to the client, logs and self-tests, SP and MP (L1-L5, L8, L10-L16) | As a player, I want the server to allow exactly two profile changes per map and nobody to get around it | none | Must |
| 91 | F72 (P15da.2) | The in-game loadout screen: B always opens it (L7), the profile name at the top with "Change (N left)", the profile list, the confirm box with the preview of the 3 loadouts (L17), the greyed states, saving the accepted profile, the client sends the profile at join and map change (L6, L7, L9, L12, L14, L17) | As a player, I want to see my profile and switch it with a Change button | 90 | Must |
| 92 | F73 (P15da.3) | Acceptance (MP with two instances, reconnect, map change, single-player, Gun game, old-client path, one real-build smoke) and documents (CLAUDE.md, the three agent wiring blocks, TACTICAL_FORCE.md) | As the human, I want it shown working and written down | 90, 91 | Must |

Order: **90 first**, then **91**, then **92**.

### F71 (P15da.1) The server keeps the profile and the count - Must

- **User story:** As a player in a game (single-player or multiplayer), I want to switch to another of my saved loadout profiles up to twice per
  map, and the server to refuse a third change and any trick around it, so that every player has the same limited chance to adapt.
- **Acceptance (summary):** the profile a current client joins with (or re-sends after a map change) is registered free; a switch to a
  different set of 3 loadouts is counted (2 per map load, a constant; the name never reaches the server); the same set again is not a change; a
  change with 0 left, a profile with an invalid loadout (reason, no kick, no count) and any change in Gun game are refused; a loadout sent by
  any other path that is not one of the registered profile's 3 is ignored and the current loadout kept (no kick); the tabs of the registered
  profile stay free under today's gate; an accepted change is equipped at once when the gate allows (alive, within 10 m of the spawn, no weapon
  used), else at the next spawn, counted in both cases; a new map load (vote, `changelevel`, restart; an SP level transition or loaded save)
  resets the count to 2, a new round does not; a player who leaves and comes back on the same map keeps his count and profile (two players from
  one address at the same time are kept apart); with 0 left and another profile on return the server keeps the registered one; old clients
  keep today's behaviour and are logged; bots unaffected; the chat notes of L15 (never the profile name, enemies nothing); the client is told
  the changes left and each result; log lines for every register, change, same, refusal, lock, legacy and reset; self-tests for the rule;
  test stages in SP and MP.

### F72 (P15da.2) The Change button on the in-game loadout screen - Must

- **User story:** As a player in a game, I want B to open the loadout screen, with my profile's name at the top and a Change button beside it
  that shows how many changes I have left, so that I can pick another profile without spending a change on the wrong one.
- **Acceptance (summary):** B always opens the loadout screen in a game (alive or dead, anywhere; replaces "B does nothing" of 2026-12-09), the
  same screen as Esc -> Loadouts; Use now and the tabs keep today's gate; the top bar shows the profile in use (the one the server registered;
  "Previous profile (locked on this map)" when no local profile matches) and "Change (2 left)" / "(1 left)" / "(0 left)" greyed with "No
  profile changes left on this map", or greyed with "Loadouts are not used in Gun game"; Change lists the saved profiles ("In use" marked,
  invalid ones greyed with the reason, not editable); a pick opens the confirm box "Change to <name>? N changes left on this map" with its
  Loadout 1 / 2 / 3 (primary, secondary and the rest) and Yes / No; Yes sends it, the button waits for the server's answer; an accepted change
  shows the new profile and its tabs and selects it in the saved file; a refused one changes nothing and shows the reason; the client sends the
  selected profile at join and at every map change; test-build menu commands drive every step; SP and MP.

### F73 (P15da.3) Acceptance and documents - Must

- **User story:** As the human, I want profile changes shown working in multiplayer and single-player and written down, so later work keeps
  the rule.
- **Acceptance (summary):** MP listen server with a second game instance (scratch loadout folders): two changes, the third refused and the
  button greyed (screenshots), the confirm preview (screenshot), B opening the screen while dead and far from the spawn, a change applied at
  once and one kept for the next spawn, a console loadout of another profile ignored, reconnect keeps 0 left, a map change gives 2 again;
  single-player two changes, the third refused, a level change resets; Gun game greyed; the old-client path by its test stage; one real-build
  smoke; CLAUDE.md, the three agent wiring blocks (in sync) and TACTICAL_FORCE.md updated, the 2026-12-09 B rule replaced wherever stated;
  this section marked done.

### Open questions (P15da)

None: L1-L17 decided by the human 2027-01-01 (goal.md, "Decisions (final, 2027-01-01)").

## P15db: weapon variants and the ACOG scope (goal APPROVED by the human 2027-01-02) - DONE 2027-01-02: tasks 93-98 merged (PrimeXT tf-base-500, 501, 502, 504, 506, 507 and 508; hl #566, #567, #568, #570, #572 and #573); evidence in the task folders (task 98: "98. P15db.6 Acceptance and documents/evidence.md")

Source: `weapon-variants-p15db/goal.md` (human request 2027-01-01 verbatim; architect draft `weapon-variants-p15db/proposal.md`, human answers
in its section 9, 2027-01-02). Decisions V1-V20 and V-TEST in the goal's "Decisions (final, 2027-01-02)" table: **changed by the human:** V3
(variants shared by all profiles), V9 (the ACOG works exactly like the AUG A3's scope), V10 (the ACOG weighs 0.45 kg), V11 (attachments cost no
loadout points for now), V17 + V18 (one pool of random variants per map load for bots and Gun game, removed at map change), V19 (the teammates'
note uses the variant name, so the name reaches the server); the rest approved as proposed, with the three-screen UI (no attachment text on a
variant card or a loadout row). Product-owner readings R1-R8 (goal.md) are listed for the human to confirm. **Single-player and multiplayer
alike** for everything a human does; bots, Gun game and the teammates' note are multiplayer only by nature. **Started after P15da (tasks 90-92) merged.** Speed: short evidence, one real-build smoke (task 98). Full acceptance criteria, edge cases and out of scope are in each task's
`description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 93 | F74 (P15db.1) | The attachment table (slot Scope, item ACOG, the six guns), the loadout carrying attachments (wire v6, only when an attachment is set) and the variant names to the server, the server check (refusals as P15bv.5), the gun instance keeps its ACOG (given, dropped, picked up, SP save), the teammates' note with the variant name, 0 points, bans unchanged, logs, self-tests, test give (V4-V6, V11, V15, V16, V19, V-TEST, R7, R8) | As a player, I want the server to give me my gun with its ACOG and my teammates to read my variant's name | P15da merged (90-92) | Must |
| 94 | F75 (P15db.2) | Variants in the player's file: one list per weapon shared by all profiles, create / rename / delete with the name rules and the cap of 10, a loadout slot naming its variant, fallbacks when a variant is missing or no longer valid, the client sending the attachments and names with every loadout (V3, V7, V8, V12) | As a player, I want my variants saved once and usable in every profile | 93 | Must |
| 95 | F76 (P15db.3) | The Variants and Create pages: Variants button on every gun card, the gun's page (Default + Equip, player variants with Equip / Rename / Delete, Create), the Create page (slot column, scope list None / ACOG, 24-character name), loadout rows with the variant name, no attachment text, the in-game read-only screen and P15da's preview showing variant names, test-build menu hooks (V1, V2, V12, V14, UI) | As a player, I want to build and equip variants from the loadout screen | 94 | Must |
| 96 | F77 (P15db.4) | The ACOG drawn on the gun: the models installed, the missing `scope_mount` bones added, the ACOG on the v_ model, the p_ in hand, on the back, on the floor, in the kill cam and for spectators, faded with a ghost's gun, fitted per gun by screenshot (V5, V13, V16, V20) | As a player, I want to see the ACOG on my gun and on other players' guns | 93 | Must |
| 97 | F78 (P15db.5) | The ACOG in play: the right button zooms like the AUG A3's scope (FOV, overlay, sound, accuracy and speed rule), the 0.45 kg weight, and the per-map variant pool that bots and Gun game draw from beside the Default (V9, V10, V17, V18, R1-R6) | As a player, I want the ACOG to work like a real optic and to meet ACOG guns on bots and in Gun game | 93, 96 | Must |
| 98 | F79 (P15db.6) | Acceptance (SP and MP: the three pages, the six guns with the ACOG in first and third person, back, floor, kill cam, spectator, a second client seeing it, the zoom, the weight, drop and pick-up, SP save, the note with the variant name, bots and Gun game with pool variants, an old-wire client, the refusal of a hand-made wire, one real-build smoke) and documents (CLAUDE.md, the three agent wiring blocks, TACTICAL_FORCE.md) | As the human, I want it shown working and written down | 93-97 | Must |

Order: **93 first**, then **94** and **96** (they can run in parallel: different files), then **95** (after 94) and **97** (after 96), then
**98**.

### F74 (P15db.1) The attachment table, the loadout with attachments and names, and the server - Must

- **User story:** As a player, I want the loadout I send to carry each gun's attachments and variant name, and the server to check them and
  give me the gun with its ACOG, so that my variant is what I play with and my teammates know it by its name.
- **Acceptance (summary):** one table names the slot (Scope), the item (ACOG) and the six guns that take it (MP5, MP7, TMP, Galil, M4A1, SG
  552); a loadout with an attachment reaches the server (a new wire version only when an attachment is set; a loadout without one is sent byte
  for byte as today); the variant names of the Primary and Secondary reach the server too (the carrier is the architect's); an attachment on a
  gun that does not take it, on an empty slot or malformed is refused like any invalid loadout today; attachments cost 0 points; the server
  gives the gun with its ACOG; the ACOG stays with that gun through drop and pick-up (any player) and single-player save and load; the
  teammates' note reads "<name> changed loadout: M4A1 (Long range), TMP"; the hostage, Ghost, as_ and fy_ / aim_ rules treat an ACOG gun as the
  plain gun; armoury items, map weapons and `give` give a plain gun; a new client with an ACOG on an old server is refused at connect, an old
  client plays as today; log lines; self-tests (the four version-6 checks changed as approved); a test-build give with the ACOG; SP and MP.

### F75 (P15db.2) Variants in the player's profile file - Must

- **User story:** As a player, I want my variants saved once per weapon and usable in every profile and loadout, so that I build a variant
  once and use it anywhere.
- **Acceptance (summary):** one list per weapon shared by all profiles; create (name 1-24 profile-name characters, unique per weapon in any
  letter case, "Default" reserved, at least one attachment, only on a gun that takes it, at most 10 per weapon), rename (same rules), delete
  (every loadout using it falls back to Default); a loadout slot remembers its variant; reading the file drops an unknown or no longer valid
  variant and turns a missing one into Default (counted and saved at once); an older file without variants reads unchanged; the client sends
  each loadout with its attachments and variant names at join, Use now and a P15da profile change; the P15da registration sees a variant change
  as a different loadout; self-tests; SP and MP.

### F76 (P15db.3) The Variants and Create pages - Must

- **User story:** As a player, I want a Variants button on every gun card that opens the gun's page where I equip the Default or one of my
  variants and create new ones, so that building and choosing a variant is quick.
- **Acceptance (summary):** every Primary and Secondary gun card shows Variants (a click on the card opens the same page); the page shows
  Default first and the player's variants, each with Equip (Rename and Delete on a player variant); Create (greyed with its reason for a gun
  with no slot, at the cap, with no profile) opens the Create page: the slot column (Scope, showing the chosen scope or "None"), the scope list
  (None, ACOG), the name field (24 characters), Create and Cancel; Create saves and returns to the page with the new variant focused, not
  equipped; the loadout rows show "M4A1 (Long range)"; no attachment text anywhere on a card or row; the in-game read-only screen and P15da's
  Change preview show variant names; status lines for every refusal; test-build menu hooks; screenshots; SP and MP.

### F77 (P15db.4) The ACOG drawn on the gun - Must

- **User story:** As a player, I want to see the ACOG on my gun in first person and on every ACOG gun in the world, so that a variant is
  visible to everyone.
- **Acceptance (summary):** the ACOG models installed by the import (never committed; the hand-copied folder removed); the p_ MP7 and the v_ and
  p_ Galil get the mount point (their other attachments unchanged); the ACOG is drawn on the v_ model (with the gun's view settings), the p_ in
  a player's hands, on his back, on the floor, in both kill cams and for first- and third-person spectators, fading with a ghost's gun, lit as
  the gun; a plain gun shows no ACOG; every other player sees the right gun with the right ACOG (hand and back apart); a model without a mount
  point draws no ACOG and logs it once; each of the six guns fitted by screenshot (first person idle and reload; third person right side and
  behind-right; back; floor) with the iron sights kept (V20); self-tests; SP and MP.

### F78 (P15db.5) The ACOG in play: zoom, weight, and variants for bots and Gun game - Must

- **User story:** As a player, I want the ACOG to zoom like the AUG A3's scope and to weigh what it weighs, and to meet ACOG guns carried by
  bots and rolled in Gun game, so that the attachment matters in play.
- **Acceptance (summary):** the right button of an ACOG gun zooms exactly like the AUG A3's scope (same FOV, reticle overlay, blur, hidden view
  model and crosshair, sound, zoom kept through shots, dropped by reload and holster, accuracy and speed rule; R1); a plain gun's right button
  does nothing as today; the ACOG adds 0.45 kg to the gun's weight (R2); at each map load the game builds the variant pool (an ACOG variant for
  each of the six guns, R3) and removes it at map change; a bot given one of the six guns and a Gun game roll of one of them draw Default or a
  pool variant with equal chance (R4); bots zoom as with the AUG A3 (R5); Gun game kept-gun respawn keeps the variant, the centre line names it
  (R6); the fy_ / aim_ knife-only rule still wins; logs; self-tests; SP and MP for the zoom and the weight.

### F79 (P15db.6) Acceptance and documents - Must

- **User story:** As the human, I want weapon variants and the ACOG shown working in single-player and multiplayer and written down, so later
  work keeps the rules.
- **Acceptance (summary):** evidence in SP and MP of every feature F74-F78 (screenshots of the three pages, the six guns with the ACOG in every
  view, a second client seeing it, the zoom overlay, the note with the variant name, drop and pick-up, SP save, bots and Gun game with pool
  variants, an old-wire client, the refusal of a hand-made wire); one real-build smoke; CLAUDE.md and the three agent wiring blocks (in sync)
  get a "New weapon -> attachment row" rule and a weapon-variants bullet; TACTICAL_FORCE.md gets a section; this section marked done.

### Open questions (P15db)

None. V1-V20 and V-TEST were answered by the human 2027-01-02; the readings R1-R8 (R1 no zoomed speed penalty for the ACOG because the AUG A3 has none, R2 the 0.45 kg counts while the gun is in hand, R3 the pool is one ACOG variant per gun per map load named "ACOG", R4 Default or a pool variant at equal chance, R5 bots zoom as with the AUG A3, R6 Gun game draws per player and keeps the variant on respawn, R7 the note "M4A1 (Long range), TMP", R8 a picked-up gun keeps the ACOG but not the name) are **accepted with their defaults (human 2027-01-02: run to the end)**.


## P15dc: Gun game - the gun is kept on respawn, and a weapon order Sequential / Random (goal APPROVED by the human 2027-01-01) - DONE 2027-01-02: tasks 99, 100, 101 merged (PrimeXT tf-base-499, 503, 505; hl #565, #569, acceptance in `101. P15dc.3 Acceptance and documents/evidence.md`)

Source: `gun-game-order-p15dc/goal.md` (human 2027-01-01, verbatim request and answers in the goal). Decisions O1-O16 in its "Decisions (final,
2027-01-01)" table: O1-O5, O7-O10, O15, O16 are the architect's defaults (O2 "Still count", O5 "Shuffled each map load", O9 "First gun");
**changed by the human:** O6 (a new shuffle at the end of the list instead of a wrap), O11 (the server list always names the order), O12 (no
step counter in the centre note), O13 (a new order row in the vote, Random by default), O14 (older clients must update; the minimum client
version may be raised). Product-owner readings R1-R9 (goal.md) are listed for the human to confirm. **Multiplayer only** (Gun game is);
single-player unchanged. Builds on P15cz (tasks 77-82, merged). Features F80-F82 (F74-F79 are reserved by the P15db proposal). Speed: short
evidence, one real-build smoke (task 101). Full acceptance criteria, edge cases and out of scope are in each task's `description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 99 | F80 (P15dc.1) | Gun game rules: the gun changes only on a counting kill (a respawn gives back the same gun, freshly loaded); host setting `tf_gungame_order` random (default) / sequential, read per map load; Sequential: one shuffled pass of the whole pool per map, the same for every player and bot, one step per own counting kill, a new shared shuffle after the last gun (never the same gun across the join), late joiner and reconnect at step 1; kills made at or after death still count; team change keeps the gun / step; restart on the same map = step 1 of the same list; bots alike (O1-O9, O15, O16, R1, R8, R9) | As a Gun game player, I want to keep my gun when I die and, in Sequential, everybody to fight through the same guns in the same order | none | Must |
| 100 | F81 (P15dc.2) | Choosing the order: the Create Server row "Weapon order" (Sequential / Random, Random by default), the vote's new order rows under the Team Deathmatch and Free For All tiles (no pick = Random, tie at random, voted map only), the server list "(Gun game, Random)" / "(Gun game, Sequential)", the Random sub game play note names the order, no step counter; the build and minimum client versions raised so older clients must update (O10-O14, R2-R7) | As a host and a voter, I want to choose Sequential or Random and see which one a server plays | 99 | Must |
| 101 | F82 (P15dc.3) | Acceptance (TDM and FFA Gun game with bots in both orders: kept gun on respawn, the shared list, the new shuffle at the end, late joiner, Create Server, the vote with the order row, the server list, an older client refused, Default TDM / FFA and single-player unchanged, one real-build smoke) and documents (CLAUDE.md, the agent wiring blocks, TACTICAL_FORCE.md) | As the human, I want it shown working and written down | 99, 100 | Must |

Order: **99 first**, then **100**, then **101**. Independent of P15da (loadout profiles) and of the P15db proposal, except that P15db may add guns
to the pool (a new catalogue gun joins the Sequential list automatically).

### F80 (P15dc.1) The gun is kept on respawn, and the Sequential order - Must

- **User story:** As a Team Deathmatch or Free For All player in a Gun game match, I want my gun to change only when I make a counting kill, and
  in a Sequential match everybody to walk the same list of guns, so that dying never takes away (or hands me) a gun and the match is fair and
  readable.
- **Acceptance (summary):** a respawn gives back the gun held at death, fully loaded with fresh spare rounds (floors included); only the first
  spawn of the match (or of a new / reconnected player) gets a new gun; host setting `tf_gungame_order` random / sequential (unknown = random,
  logged), read once per map load; Random = today's rolls per counting kill; Sequential = one pass of every pool gun shuffled at the map load,
  the same for every human and bot of both teams, one step per own counting kill (a multi-kill moves one step per kill), a late joiner or
  reconnect at step 1; after the last gun of a pass the next pass is a new shuffle, built once and shared by everybody, whose first gun differs
  from the last gun of the pass before; a counting kill made at the moment of death or by a grenade after death still moves the player on (next
  gun or the knife stage at respawn); a team or spectator change and back keeps the gun / step (P15cz R2 still wins); a map change starts over
  with a new list, a restart on the same map starts everybody at step 1 of the same list; the knife stage, win, time-out, pool, ammunition, no
  extras / pick-up / drop and notes of P15cz unchanged; bots alike; log lines and self-tests.

### F81 (P15dc.2) Choosing the weapon order - Create Server, the vote, the server list and the client version - Must

- **User story:** As a host and as a voter, I want to choose Sequential or Random for a Gun game match and see on the server list which one a
  server plays.
- **Acceptance (summary):** Create Server row "Weapon order" (Sequential / Random, Random the first time) shown only when Sub game play is Gun
  game or Random, saved, used for every map reached without a vote; the vote's Play stage gets an order row (Sequential / Random) under the Team
  Deathmatch and under the Free For All tile, shown when the voter's kind is Gun game or Random; tallied among that tile's Gun game / Random
  voters, no pick = Random, tie at random, no such voter = the host's setting; the voter counts as voted for the early close only after an order
  pick; the result reads e.g. "Team Deathmatch (Gun game, Sequential)"; the voted order applies to the voted map only; the Play stage holds up to
  19 options and stays readable; the server list shows "(Gun game, Random)" / "(Gun game, Sequential)", a Default match unchanged; the Random
  sub game play note names the order, the centre "New weapon" line has no step counter; the build version and the minimum client version are
  raised together (1.1.0 proposed, R7) so a client built before P15dc is refused at connect with the version message; bots never vote.

### F82 (P15dc.3) Acceptance and documents - Must - DONE 2027-01-02

- **User story:** As the human, I want the kept gun and the weapon order shown working and written down, so later work keeps the rule.
- **Acceptance (summary):** TDM and FFA Gun game with bots in Random and in Sequential: a death without a kill gives back the same gun, a kill
  at death still counts, two players (a human and a bot) walk the same list, the end of a pass starts a new shuffle, a late joiner starts at the
  first gun; Create Server, the vote with the order row, the server list labels; an older client refused; Default TDM / FFA and single-player
  unchanged; one real-build smoke; CLAUDE.md, the agent wiring blocks (in sync; the Gun game bullet: "a random gun at every spawn" replaced)
  and TACTICAL_FORCE.md updated; this section marked done.

### Open questions (P15dc)

None blocking: Q1-Q16 answered by the human 2027-01-01 (O1-O16). **For the human to confirm:** readings R1 (the next pass after the end of the
list is one shared shuffle for everybody), R2 (the server list always names the order; a Default match unchanged), R3 (the Random sub game
play note names the order), R4 (where the vote's order row shows and how it is tallied), R5 (the Play stage grows to 19 options and the vote
message changes), R6 (Random is the default of the host setting, Create Server and the vote), R7 (build and minimum client version both to
1.1.0), R8 (the kept gun is the same kind given new; Random rolls only on a counting kill), R9 (in Random a late joiner gets a random gun).

## P15db.7: the ACOG at its true size on the Galil (human bug report 2027-01-02; decisions D1-D3 by the human 2027-01-02, all defaults)

Source: the human's bug report 2027-01-02 ("the ACOG scope was shrunk into the Galil's Picatinny tiny rail. So the designer agent must edit the
Galil model to make the ACOG not shrunk on the weapon."); architect findings in `102. P15db.7 The ACOG at its true size on the Galil/architecture-design.md`
(nothing scales the ACOG: the Galil's mount point is 0.5 u above the rail, the first-person row sinks the ACOG about 1 u into it, the third-person
view floats it about 0.3 u above; the other five ACOG guns are fine). Decisions: D1 keep the rail, move only the mount point; D2 the rear aperture
sight stays for now; D3 the ACOG keeps its one true size (slightly smaller look on the Galil accepted for now). Full criteria in the task's
`description.txt`.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 102 | F83 (P15db.7) | The Galil's v_ and p_ mount point moved onto the rail top by the designer (preview beside the M4A1 and SG 552, approved by the human), the Galil's fit rows back to zero or a nudge, the ACOG seated within 0.02 u in first and third person, on the back and on the floor, never scaled; new self-tests (rows are nudges, every installed ACOG gun seats the ACOG unscaled); zoom unchanged in SP and MP; one real-build smoke | As a player, I want the ACOG on my Galil at its full size on the rail, like on the other ACOG guns | 96, 98 | Must |

### Open questions (P15db.7)

None: Q1-Q3 of the architect's design answered by the human 2027-01-02 (D1-D3, the defaults).

## P15dd: the AWP without a scope (the ACOG on the AWP), a crosshair on every gun, every zoomed weapon 15 % slower (goal APPROVED by the human 2027-01-02)

Source: the human's request 2027-01-02 ("I have updated the model of the AWP using Blender. By default the AWP will not have a scope; it can
attach the ACOG scope and zoom like the AUG. Every weapon has a dynamic crosshair now, including sniper rifles."); goal, decisions D1-D10,
answers Q1-Q3 and readings R1-R5 in `awp-acog-crosshair-p15dd/goal.md`. Key numbers: the AWP 75 % accurate not zoomed, 85 % zoomed with the
ACOG (points on accuracy = 1 - spread / 0.25, standing settled; spread 0.0625 / 0.0375); weight 6.5 kg (+ 0.45 kg ACOG); zoomed speed = speed
not zoomed x 0.85 for every zoomed weapon (replacing the snipers' fixed 39.3 u/s), never below the walk 68.75 u/s; the shield and the C4 keep no
crosshair. Single-player and multiplayer alike for every human behaviour; bots, Gun game and the per-map pool multiplayer only.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 103 | F84 (P15dd.1) | A dynamic crosshair on every gun when not zoomed (the AWP, Scout, AR-10 and Dragunov too); the reticle replaces it while zoomed; shield and C4 none | As a player, I want a crosshair on every gun I hold unzoomed, so I can aim any gun the same way | none | Must |
| 104 | F85 (P15dd.2) | Every zoomed weapon 15 % slower (the four built-in scopes and every ACOG gun), never below the walk speed | As a player, I want one clear speed cost for zooming, the same for every scope | none (parallel with 103) | Must |
| 105 | F86 (P15dd.3) | The AWP on its new models with no scope, 6.5 kg, 75 % / 85 % accuracy, the seventh ACOG gun (variants, drawing, zoom like the AUG, wire, server checks), bots that know whether they can zoom, Gun game and the per-map pool | As a player, I want a plain AWP by default and an ACOG AWP as a variant | 103, 104 | Must |
| 106 | F87 (P15dd.4) | Acceptance and documents | As the human, I want it shown working and written down | 103-105 | Must |

### F84 (P15dd.1) A dynamic crosshair on every gun when not zoomed - Must

- **User story:** As a player, I want every gun to show the dynamic crosshair when it is not zoomed (the snipers too), so that I aim every gun
  the same way; zoomed, the scope reticle as today.
- **Acceptance (summary):** the AWP, Scout, AR-10 and Dragunov show the dynamic crosshair unzoomed, sized by their real spread like every gun;
  zooming hides it and shows the reticle / overlay, unzooming brings it back; the AUG A3, the ACOG guns and every other gun unchanged; the knife
  and the grenades keep it; the ballistic shield and the C4 keep none; a first-person spectator sees the spectated player's crosshair rule; SP and
  MP alike; self-tests updated.

### F85 (P15dd.2) Every zoomed weapon 15 % slower - Must

- **User story:** As a player, I want zooming to cost the same 15 % of my speed with any scope, never slower than walking.
- **Acceptance (summary):** zoomed speed = speed not zoomed x 0.85 for the Scout, AR-10, Dragunov, AUG A3 and every gun zoomed with the ACOG
  (the snipers' fixed 39.3 u/s extra removed); never below 68.75 u/s; unzoomed speeds unchanged; the run threshold 75 stays between the walk and
  the slowest run; client prediction matches the server (no jitter); crouch and walk rules unchanged; the ghost and zombie speeds unchanged; SP
  and MP alike.

### F86 (P15dd.3) The AWP without a scope, with the ACOG - Must

- **User story:** As a player, I want the AWP plain by default and zoomable with an ACOG variant like the AUG, on its new model.
- **Acceptance (summary):** the new v_ / p_ AWP models (named 11-animation set, `scope_mount` on both) installed by `import-dev-assets.bat`;
  back and ground rows re-fitted on screenshots; a Default AWP has no zoom (right button does nothing) and 75 % accuracy; the AWP is the seventh
  ACOG gun (0 points, + 0.45 kg, `mounts` row, Variants / Create / Equip, wire v6, server checks, drop / pick-up keeps the ACOG, SP save / load,
  drawn in hand, on the back, on the floor, kill cam and spectators); an ACOG AWP zooms like the AUG (stays zoomed after a shot) at 85 %
  accuracy; weight 6.5 kg; an old profile's AWP becomes a Default AWP; bots: a Default AWP bot fires unzoomed and never waits for a zoom, an ACOG
  AWP bot zooms like the AUG, the long-hall sniper role works with either; per-map pool and Gun game draw Default / ACOG 50 / 50 ("New weapon: AWP
  (ACOG)"); NPC AWP unchanged; every other sniper rule unchanged (R1).

### F87 (P15dd.4) Acceptance and documents - Must

- **User story:** As the human, I want the change shown working in SP and MP and written down, so later work keeps the rules.
- **Acceptance (summary):** screenshots / logs for F84-F86 in SP and MP with bots; one real-build smoke; `TACTICAL_FORCE.md`, `CLAUDE.md` and
  the agent wiring blocks updated (in sync) after the human approves the finished work; this section marked done.

### Open questions (P15dd)

None: Q1-Q3 answered by the human 2027-01-02; readings R1-R5 accepted (no objection).

## P15de: the 8x scope, and the AUG A3 and the Scout without built-in scopes (goal APPROVED by the human 2027-01-02) - DONE 2027-01-02: task 107 merged (PrimeXT tf-base-515, #516); evidence in "107. P15de.1 ... /evidence.md"

Source: the human's request 2027-01-02 ("tell designer to remove scope from models: aug-a3, scout. Take the scope from scout that named it as:
8x_scope. Update the game that by default, aug-a3 will not have scope, but player can equip the scope. For now, we will support 2 types of scope:
acog and 8x. Acog will behave has the current while 8x will behave like scout's one"); goal, decisions D1-D3, answers Q1-Q4 and readings R1-R8 in
`scope-attachments-p15de/goal.md`. Key numbers: two optics, ACOG (FOV 55, 0.45 kg) and 8x (FOV 40, 0.3 kg), both 0 points, both on 9 guns (MP5,
MP7, TMP, Galil, M4A1, SG 552, AWP, AUG A3, Scout); the bare Scout 3.3 kg, the AUG A3 4.0 kg; the 8x drops and resumes after a shot only on the
bolt actions (Scout, AWP); the accuracy tier follows the zoom only on the Scout and the AWP. Single-player and multiplayer alike for every human
behaviour; bots, Gun game and the per-map pool multiplayer only.

| # | Id | Feature | User story (short) | Depends on | Priority |
|---|---|---|---|---|---|
| 107 | F88 (P15de.1) | The AUG A3 and the Scout on their new scope-less models; the 8x attachment (Scout zoom); the ACOG and the 8x on 9 guns (variants, drawing and fit per optic, zoom, accuracy, weight, wire, server checks, bots, Gun game, pool); the HK USP import fix; documents and acceptance | As a player, I want a plain AUG A3 and Scout by default and the choice of an ACOG or an 8x on any scope-capable gun | none | Must |

### F88 (P15de.1) The 8x scope, and the AUG A3 and the Scout without built-in scopes - Must

- **User story:** As a player, I want every scope to be an attachment I choose (the ACOG or the 8x) on any gun that can take one, with the AUG A3
  and the Scout plain by default, so that I pick the optic for the range I play.
- **Acceptance (summary):** the designer's new AUG A3 and Scout models (no scope, `scope_mount` on v_ and p_) and the 8x models installed by
  `import-dev-assets.bat`; a bare AUG A3 / Scout cannot zoom (right button does nothing) and shows the hip crosshair; the Create page lists None,
  ACOG, 8x on the 9 guns; the ACOG zooms exactly as today (FOV 55, the old AUG overlay and click), the 8x exactly like the old Scout scope (FOV 40,
  the Scout reticle and click, view model hidden), the 8x drops and resumes after a shot on the Scout and the AWP only; accuracy by R3 (Scout 8x =
  today's scoped Scout, AWP either optic 85 % zoomed, every other gun by its firing mode); weights by Q4; zoomed speed 0.85 x with the walk floor;
  each optic seated on each gun in first and third person (hand, back, floor), judged on screenshots; wire v6 code `b`, server refusal of an
  unsupported optic, drop / pick-up and SP save / load keep the optic; old profiles load bare; the pool holds 18 variants (an ACOG and an 8x per
  gun), bots and Gun game draw Default / ACOG / 8x 1/3 each ("New weapon: AUG A3 (8x)"); a bare AUG A3 / Scout bot never waits for a zoom; every
  Scout sniper rule unchanged; the HK USP models come only from the skins folder; `TACTICAL_FORCE.md` updated and the `CLAUDE.md` / agent wiring
  wording prepared; self-tests pass; x64 real and test builds clean; evidence SP and MP.
- **Out of scope:** the AR-10 and Dragunov scopes; NPC weapons; `tf_version.h`; a second slot or a third optic.

### Open questions (P15de)

None: Q1-Q4 answered by the human 2027-01-02; readings R1-R8 taken with their defaults.

### F89 (P15de.2) The bolt actions drop and resume the zoom with either optic - Must (human follow-up 2027-01-02) - DONE: task 108

- **User story:** As a player, I want the AWP and the Scout to leave the scope while the bolt is worked and come back to it afterwards, with the ACOG as
  well as the 8x ("I dont see awp behaves like scout. It kept zoom after a shot and pull the bolt").
- **Acceptance (summary):** the four bolt-action cases drop and resume; every other gun keeps the zoom while firing (the AUG A3 + 8x full-auto);
  nothing else changes.
