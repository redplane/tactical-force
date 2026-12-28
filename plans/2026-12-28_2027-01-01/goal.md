# Sprint 2026-12-28 to 2027-01-01: goal (product owner)

## P15cn: vote for your team at the end of the match, with auto-balance

- **Status:** APPROVED by the human 2026-12-28 (14 of 14 questions resolved). Human's answer: "2. After gameplay and map selection. About the
  rest, I approve." Q2 changed (the Team stage sits between Map and Weather); Q1 and Q3 to Q14 approved as proposed.

### Request (human, verbatim)

> "When the game ends, for now, we have vote options to vote for map or weather, ... I want user to vote for team they want to be in the next
> round. If he does not vote, the team will be assigned randomly. Even he votes, if the team is not balanced, auto-balance will be done and
> notify to that user when map loaded."

### Goal

At the end of a multiplayer match every human already votes for the next game play, the next map and the next weather. With this change he
also votes for the **team he wants to play on next**, so he does not have to go back to the menu or accept whatever team the server gives him.
The server still keeps the match fair. A human who does not vote is placed on a team at random. A human who votes gets his team unless that
would leave the teams unbalanced; then the server moves him and tells him why when the next map has loaded.

### What exists (facts for the architect to confirm)

- **The end-of-match vote** (`tf_map_vote`, server `tf_map_vote_server`, client `tf_map_vote_client`, menu `tf_vote_menu`): the result (4 s),
  stage "Game play" (10 s), stage "Map" (12 s, the map just played first, P15cd.1), stage "Weather" (10 s, two rows, P15ck.9; skipped when the
  host's weather is Off), the winning choices shown (3 s), then the level changes. A stage closes 1 s after every human has voted. Bots never vote.
  The Weather result reaches the next map only through a one-shot server value (`tf_weather_vote`); the map after it uses the host's settings again.
- **Choosing a team today** (P15ca.16): Create Server and Join Server have a Team row (Auto, Rebel, Special Force; remembered by the menu). The
  server reads it at the player's first spawn on each map and gives him that team **with no balance check**; Auto (and every bot) goes to the
  smaller team, a tie to Rebel. A human cannot change team in game. Teams are not kept across a map change: every player is assigned again on
  the new map.
- **Game plays and sides:** Default (team rounds; de_ bomb, as_ VIP, cs_ / fy_ / aim_ elimination) and Team Deathmatch have Rebel and
  Special Force. Free For All (and the classic mode) has no teams. Ghost: the Rebels are always the ghosts, the Special Force hunts them (P15cf,
  Q16, no side swap). Zombie: every player joins the Human side and the zombies are picked by infection; the Rebel / Special Force choice only
  picks the **look** of the human.
- **No automatic team balance exists** today (no `mp_autoteambalance` / `mp_limitteams` equivalent, no mid-match rebalancing). The host can force
  bots onto one team (`tf_bot_join_team`); bots are added and removed by the bot quota.
- The vote is multiplayer only. **Single-player is unaffected** (no vote, no teams).

### Scope and assumptions

- **In:** a team stage in the end-of-match vote (for the game plays that have teams, see Q1); its options, timer and early close like the other
  stages; random placement of a human who did not vote; one balance step that may move voters; a message to every moved human after the next map
  has loaded; the server log line for each placement (the `TFTEAM` style), so evidence runs can check it; the result applies to the **next map
  only**, like the weather vote.
- **Out (proposed):** changing team during a match; a team-change menu in game; balancing in the middle of a match or between rounds; Spectator as
  a team (it does not exist today); any change to Free For All; single-player; bots voting.
- **Assumption:** "the next round" in the request means the next match (the map the vote leads to), since the vote only runs when a match ends.
  See Q14.

### Constraints that affect the stack

- Multiplayer only; the stage must reach every human client the same way the other stages do and fit the existing vote message size.
- Players reconnect on the map change, so the team decided at the end of the vote must survive the level change for each human, and the new map
  must cope with a voter who never comes back and with a human who joins late.
- Bots count for balance (the caller's note) but never vote and never get a message.

### Open questions (14 of 14 resolved)

Each question has a proposed default; answering "defaults" accepts all of them.

- [x] **Q1 Which game plays get the team stage?**
  Proposed: **Default, Team Deathmatch and Ghost** only. Free For All (and classic): no stage (no teams). Zombie: no stage (everyone starts on the
  Human side and the zombies come from infection; a vote for the human's look is not worth a stage). The stage is chosen by the **winning** game
  play of stage 1, so a match of Free For All that votes for Team Deathmatch does get the team stage.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q2 Where in the vote order, and how long?**
  Proposed: a fourth stage **"Team"** after Weather (or after Map when the Weather stage is skipped) and before the winning choices are shown;
  **10 s**, closing 1 s after every human has voted, like the other stages. The final screen ("next: map, weather") also shows "your team: X".
  Alternative: a third row inside the Weather stage, to keep the vote short.
  **Answer (human 2026-12-28, changed):** "After gameplay and map selection." The Team stage comes right after the game-play and map
  stages and before the Weather stage: game play -> map -> team -> weather -> show. When the team stage does not apply (Free For All, classic,
  Zombie) the vote goes straight from map to weather, as today. Kept from the default: 10 s, closing 1 s after every human has voted, and "your
  team" on the final results screen.

- [x] **Q3 Which options?**
  Proposed: three tiles: **Rebel**, **Special Force**, **Random**. No Spectator. Each tile shows its vote count like the other stages.
  Picking Random is the same as not voting (Q5).
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q4 Do the names depend on the winning game play?**
  Proposed: yes. Default and Team Deathmatch: "Rebel" / "Special Force". Ghost: **"Ghosts (Rebel)"** / **"Special Force"**, so a player knows he
  is voting to be a ghost. (On as_ maps the VIP is picked from the Special Force as today; no separate VIP option.)
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q5 What does "assigned randomly" mean for a human who did not vote (or picked Random)?**
  Proposed: these humans are shuffled at random and each goes to the team that is smaller at that moment (a coin flip on a tie). So "random" never
  unbalances the teams on its own and voters are only moved when the voters alone are unbalanced. Alternative: a pure 50/50 coin per player, then
  the balance step (Q6) fixes the result.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q6 What does "balanced" mean?**
  Proposed: the two teams differ by **at most 1 player**, counting humans and bots together. Ghost uses the same rule (there is no other team
  ratio in Ghost today).
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q7 How do bots count, and who moves first?**
  Proposed: bots are moved first: they fill the smaller team, so humans are only moved when humans alone cannot be balanced by placing the bots
  (for example 6 humans all vote Rebel and there are only 2 bots). Example: 4 humans vote Rebel, 4 bots: all bots go Special Force, 4 v 4, nobody
  is moved. Alternative: balance the **humans** among themselves first (at most 1 apart), then place the bots, so humans are never all on one side.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q8 Which voter is moved when humans must move?**
  Proposed: from the bigger team, the humans who did **not** vote / picked Random are placed first (Q5), so only voters remain; among voters the
  one who **voted last** (or changed his pick last) is moved first, and so on. First come, first served, which a player can understand.
  Alternative: a random voter of the bigger team.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q9 When is the balance decided?**
  Proposed: when the vote ends, from the players connected at that moment (humans and bots). On the new map each returning human gets the team
  decided for him. Bots joining the new map fill the smaller team as today. A voter who does not come back is simply missing (the bots and late
  joiners fill his slot); nobody already placed is moved again because of it.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q10 How does the moved human learn it, and when?**
  Proposed: at his **first spawn on the new map**, a centre-screen text for about **5 s**: "Teams were uneven: you were moved to Special Force"
  plus the same line in chat (so it can be read again). A human who got the team he voted for, or who did not vote, gets no message (his team
  shows on the HUD as today). Text strings are final only when the human approves a screenshot.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q11 Late joiners on the voted map, and the Create / Join Server team row.**
  Proposed: a human who did not take part in the vote (joined late, or a new player) is placed as today: his Create / Join Server team choice, else
  the smaller team. The vote result overrides the menu's team choice **for the next map only**; the map after it uses the menu choice again (like
  the weather vote).
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q12 Should the balance rule also apply to the Create / Join Server team choice?**
  Today a human who picks a team in the menu always gets it, even onto a team that is 3 players bigger. Proposed: **no, not in this phase**
  (only the voted placement is balanced); a later phase may add it. Alternative: the same balance rule (with the same message) applies to every
  human's chosen team at his first spawn.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q13 The host forcing bots onto one team (`tf_bot_join_team`).**
  Proposed: the host's setting wins: bots stay on the forced team and the balance is done with the humans only around them (so with "bots on
  Rebel", humans who vote Rebel may be moved to Special Force). Alternative: on a voted map the balance ignores the host setting.
  **Answer (human 2026-12-28):** approved as proposed.

- [x] **Q14 "Next round" = next match?**
  Proposed: yes, the team voted for holds for the whole next match (all its rounds, no swap between rounds), exactly as today's team assignment
  does. There is still no team change in the middle of a match.
  **Answer (human 2026-12-28):** approved as proposed.

### Approval

- [x] The human approves this goal (all questions answered), 2026-12-28.

---

## P15co: in-game text chat (Everyone / Teammates, history, mute, bots that talk)

- **Status:** APPROVED by the human 2026-12-27 (13 of 13 questions resolved; Q13 was added from the human's Q10 answer). Features and task
  folders: `features.md` (F4 to F9) and task folders 4 to 9.
- **Mock-up the human has seen:** https://claude.ai/artifact/AiKNXBjwT4K4sm9ydMkxf9 (local source, git-ignored:
  `.tools/chat-design/project/Main.dc.html`, `HowItWorks.dc.html`). The behaviour it shows is part of this goal unless a question below changes it.

### Request (human, 2026-12-27, verbatim)

> "I want to have a chat box in game. When user press Enter, a chat box will be visible, user can select to talk to Everyone or Teammates. User
> can mute another user (not receive message from the selected user). User can see the historical message which sent globally or from
> teammates, the color of sender will be the same as color of the team. Bot can use chat too (refer SyPB bot source code), they can notify their
> plan like flanking a position, retreating or just joking."

### Goal

In a multiplayer match players can talk to each other in text without leaving the game: press Enter, choose Everyone or Teammates, type, press
Enter. Every line shows who said it in his team's colour, so a reader knows at a glance whether a friend or an enemy is talking. A player can read
back what was said on this map and can silence anyone who annoys him, for himself only. Bots take part: they tell their team what they are really
doing (flanking, falling back, enemy spotted, reloading) so a human can play with them as a team, and now and then they react or joke to everyone,
which makes a server full of bots feel alive, without ever flooding the chat or giving their plan away to the enemy.

### What exists (facts for the architect to confirm)

- **Stock Half-Life chat is still in the code:** the server's `say` / `say_team` commands (`Host_Say`, `server/client.cpp`; one message per
  `CHAT_INTERVAL` = 1.0 s, `server/player.h`), the `SayText` message and the HUD's `CHudSayText` (`client/saytext.cpp`, lines fade after
  `hud_saytext_time` 5 s). The engine's `messagemode` / `messagemode2` text entry is what `y` / `u` open today.
- **Keys today:** the dev install's `config.cfg` binds `ENTER` to `+attack`, `y` to `messagemode` and `u` to `messagemode2` (Half-Life defaults;
  the mod ships no key-default file of its own). The human decided only Enter opens the chat (decision 4 below).
- **Team colours:** `tf_tdm_rules::HudColour` (Rebel 255 110 90, Special Force 110 165 255), already used by the score and the kill feed; Free For
  All and the classic mode have no teams (HUD yellow).
- **Bots:** the SyPB port in `server/bot/` (P15o and later) has **no chat** today; only the navigation and bot logic were ported (see
  `content/tactical-force/licenses/NOTICE.txt`). SyPB itself (https://github.com/CCNHsK-Dev/SyPB, GPL-3.0, like its YaPB / POD-bot parents) has
  a bot chat system: a chat file of lines grouped by event (a kill, being killed, the bomb planted, a welcome, waiting, keyword replies), a random
  chance and a timer per bot. No local copy of the SyPB source was found on this machine; the architect fetches it for reference. Any SyPB text or
  logic ported keeps the GPL-3.0 notice like the earlier ports.
- **Bots know what they do:** the bot brain already has flanking (`m_flankUntil`), retreat (`tf_bot_retreat.cpp`), reaction and perception
  (`tf_bot_perception`), reload and cover logic, which the plan lines must follow.
- **Related open work:** P15cn (team vote, above) proposes that the "you were moved to balance the teams" note also appears in the chat (its Q10).

### Human decisions already made (2026-12-27, not re-asked)

1. Dead players chat exactly like living ones: same channels, same readers, no *DEAD* tag.
2. A mute lasts until the muter leaves the server (it is not saved).
3. Every bot line shows a **BOT** tag (in the lines, the history and the players list).
4. Only Enter opens the chat; no Y / U keys.
5. Flood limit: at most **10 messages in 5 s** per player; extra messages are refused with a short note to the sender only.

### Behaviour this goal covers (from the request and the mock-up)

- **Open, write, send:** Enter opens the box on the channel last used (Everyone the first time on a server); Tab or the "To:" button switches
  Everyone / Teammates; Enter sends and closes (an empty message just closes); Esc closes without sending; at most 127 characters. While the box
  is open the keys type text, so the player stops moving and shooting; the game and the round go on, and the mouse cursor is free for the buttons.
- **Who receives what:** Everyone: every player on both teams and spectators. Teammates: only the sender's team, the line starts with **(TEAM)**.
  The **server** decides who receives a line: an enemy's game is never sent a team line (anti-wallhack principle). In Free For All and the classic
  mode there are no teams: the Teammates choice is greyed out and everything goes to everyone.
- **Lines on screen:** box closed: the last 6 lines float bottom-left above the health HUD and fade 12 s after they arrive. Box open: the
  history of the current map (the last 100 lines) with a time column, scrollable, filter **All** / **Team only**.
- **Colours:** the sender's name in his team's HUD colour (Rebel 255 110 90, Special Force 110 165 255); Free For All: everyone in HUD yellow;
  server notes in grey-green italics.
- **Mute:** from the "Players and mute" list in the open box, by clicking a sender's name in the history (Mute / Cancel bar), or by typing
  `/mute <name>` and `/unmute <name>`. A muted player's past and future lines are hidden for the muter only; unmuting shows them again (within the
  100 lines kept); the muted player is not told; bots can be muted; a player cannot mute himself.
- **Flood:** more than 10 messages in 5 s are refused with a short grey-green note to the sender ("You are sending messages too fast ...").
  The old 1-message-per-second rule is replaced by this one.
- **Bots:** plan lines go to their **Teammates only** and are said only when the bot really does it (flanking, falling back / retreating, enemy
  spotted, reloading / cover me); reactions and jokes go to **Everyone**; bot chat is rationed so it never floods. Every bot line has the BOT tag.
- **Both builds:** the chat, the bot chat and the mute are in the real game; test commands that make a bot speak or fill the history exist only
  in the test build. Evidence runs use the test build and set `TF_LOADOUT_DIR`; every PR also gets a real-build smoke run.

### Scope and assumptions

- **In:** multiplayer chat (listen server and dedicated server, humans and bots), the two channels, the open / closed views, the history with
  filter, mute in three ways, the flood rule, team colours, server notes, bot plan lines and bot reactions / jokes in every multiplayer game play
  (Default, Team Deathmatch, Free For All, Ghost, Zombie, classic).
- **Assumed (say so if wrong):** English text only for bot lines; no word filter (home use); the history is per map and empty after a map change;
  a dedicated-server host sends a grey-green server note with the new server command `tf_say <text>` (the engine's own `say` keeps its stock
  console-only print; changed 2026-12-27: the engine owns `say` on a dedicated server and is never edited); the server writes one log line per chat line (sender, channel,
  receivers count) for evidence, in both builds; the engine is not edited (the chat box is our own client / menu UI, not the engine's
  `messagemode`).
- **Out:** voice chat, private messages to one player, saving mutes, chat moderation / kicking, a saved chat log for the player, radio-command
  menus, translations.

### Constraints that affect the stack

- Bots exist only in multiplayer (CLAUDE.md, "Bots multiplayer only"); the chat is a multiplayer feature (single-player behaviour: Q1).
- The server, never the client, chooses the receivers of a team line; an enemy client must not receive it at all.
- Never edit the engine submodule; Enter is today an engine key binding in the user's `config.cfg`.
- Windows x64 only; real vs test build split as in CLAUDE.md.

### Open questions (13 of 13 resolved; answers by the human 2026-12-27)

- [x] **Q1 What does Enter do in single-player?**
  There are no other players and no bots in single-player. Proposed: **nothing** (the chat box never opens in single-player; Enter no longer
  fires either, see Q2). Alternative: the box opens showing only server notes, with sending disabled.
  **Answer (human 2026-12-27):** Enter does nothing in single-player; the chat is multiplayer only.

- [x] **Q2 Enter is bound to "fire" today. Does the chat take Enter from it, and can a player move the chat to another key?**
  The Half-Life default config binds `ENTER` to `+attack` (and `y` / `u` to the engine chat). Proposed: the mod's default and the existing
  configs give Enter to the chat and drop the `y` / `u` binds; Enter is **fixed** for the chat (not listed in Options > Controls), as decided
  ("only Enter opens the chat"). Alternative: Enter by default, but a "Chat" row in Options > Controls lets the player choose another key.
  **Answer (human 2026-12-27):** Enter opens the chat by default **and** Options > Controls gets a rebindable "Chat" row; Enter no longer fires; the `y` / `u` chat binds are removed.

- [x] **Q3 How much do bots talk?**
  Proposed: a **team plan line** at most once per 20 s per bot and at most **4 per team per minute**; a **reaction / joke** to everyone at most
  **2 per minute for the whole server**, and only with a chance (about 1 in 4) when an event happens; nothing at all from a bot in its first 5 s
  after spawn. The numbers are tuned on a 10-bot match and shown to the human before they are final.
  **Answer (human 2026-12-27):** As proposed: 1 plan line per bot per 20 s, at most 4 per team per minute; jokes at most 2 per minute server-wide at about 1 in 4 per event; silent for the first 5 s after spawn; tuned on a 10-bot match.

- [x] **Q4 Can the host turn bot chat off?**
  Proposed: yes, one host setting "Bot chat" (On / Team plans only / Off, default On), a Create Server row saved like the other rows, and a
  server setting for a dedicated server. No client setting (a player who does not want them mutes the bots). Alternative: always on.
  **Answer (human 2026-12-27):** Host setting On / Team plans only / Off, default On, a Create Server row and a dedicated-server cvar; no client setting (a player can still mute a bot).

- [x] **Q5 Which events make a bot speak?**
  Proposed, **Teammates** (plans, only when really done): starts flanking; falls back / retreats; spots enemies (with how many); reloading in a
  fight ("cover me"); plants the bomb / defuses / picks up the dropped bomb; follows the VIP; in Zombie, a human bot falls back to high ground.
  **Everyone** (reactions, rare): a kill or a lucky kill, being killed, round won / lost, a good match at the end ("gg"), a greeting when it
  joins, a joke now and then while waiting; a mention of the weather when the plan has rain, snow or night (the mock-up's "the rain is in my
  eyes"). Bots do **not** answer what humans type in this phase (SyPB's keyword replies are left out). Please add or remove events.
  **Answer (human 2026-12-27):** Events as proposed, plus "need backup" and "bomb planted / defusing"; no replies to what humans type in this phase.

- [x] **Q6 Where does a bot say "enemy spotted at ..."?**
  GoldSrc maps have no place names (CS:CZ names places only in its own navigation files, which we do not use). Proposed: the bot names the
  nearest known spot it can: "bombsite A / B", "the hostages", "our spawn", "their spawn", "the VIP"; otherwise only a direction from the bot
  ("ahead", "on my left", "behind me") and the count ("Enemy spotted ahead, 3 of them"). Alternative: count only, no place.
  **Answer (human 2026-12-27):** Name a landmark when one is near (bombsite, hostages, spawn, VIP), otherwise "near me" (teammates see the bot on the minimap); always the enemy count. No compass or relative directions.

- [x] **Q7 Who writes the bot lines?**
  SyPB's chat file lines are short, crude and in places not English (written by its community). Proposed: we write our own English lines in a
  data file in the mod (several variants per event, picked at random, no repeat of the last one); SyPB is used for **how** bots chat (events,
  chance, timers), not for its text. The full list of lines is shown to the human for approval before it ships.
  **Answer (human 2026-12-27):** Our own English lines in a data file; the human approves the list; SyPB only as the reference for when and how bots chat.

- [x] **Q8 What do spectators and players without a team see and send?**
  A player who has not spawned yet or is only watching. Proposed: he reads Everyone lines; his own messages go to Everyone only (Teammates is
  greyed out for him), and his Team-only filter shows nothing. A dead player on a team is not a spectator (decision 1).
  **Answer (human 2026-12-27):** As proposed: spectators and players with no team read and send Everyone only.

- [x] **Q9 Ghost and Zombie names and colours.**
  Proposed: colours follow the player's real team exactly as the score and the kill feed do (Zombie side and human side, Rebels and Special
  Force in Ghost), and a ghost's team line reaches his whole team like any other team line (it reveals nothing to the enemy). A Zombie-side bot's
  plan and joke lines fit a zombie ("Going for the ones on the roof", growls as jokes). Alternative: zombie bots stay silent.
  **Answer (human 2026-12-27):** Colours follow the real team. Zombie-side bots get a few short zombie-flavoured taunts to Everyone and **no** tactical plan lines.

- [x] **Q10 Which server notes appear in the chat?**
  Proposed, grey-green: a player (or bot) joined / left and his team; your own mute / unmute confirmation; the flood refusal; "no such player"
  for a wrong `/mute` name; an unknown `/command`; the P15cn balance note when that lands. **Not** in the chat: kills (the kill feed shows them),
  round results (already on screen).
  **Answer (human 2026-12-27):** As proposed (joins / leaves, mute confirmations, flood refusal, `/mute` errors, the P15cn balance note; no kills or round results). **Added by the human:** "the message about who just joined, disconnected and loadout change also displayed in this chat area too": joins, disconnects **and** a player's loadout change are server notes in the chat (who sees the loadout note and what it says: Q13).

- [x] **Q11 Does a mute follow a player who leaves and joins again, or who changes his name?**
  Proposed: the mute follows the player for as long as he stays connected, **through a name change**; if he leaves and joins again he is a new
  player and is no longer muted (his old lines stay hidden). Alternative: keep the mute by name until the muter leaves.
  **Answer (human 2026-12-27):** The mute follows the player through a name change and ends when he reconnects.

- [x] **Q12 A sound and the text that can be typed.**
  (a) Sound: proposed, a short quiet tick (Half-Life's `misc/talk.wav`, already in the base game) when a line arrives, not for your own lines or
  muted players; alternative: silent. (b) Characters: proposed, plain Latin text (English letters, digits, punctuation) in this phase; Vietnamese
  letters with accents only if the game's font shows them correctly, otherwise a later phase. Please say if typing Vietnamese is needed now.
  **Answer (human 2026-12-27):** (a) Yes, a quiet `misc/talk.wav` tick. (b) Latin text only in this phase; Vietnamese input and fonts in a later phase.

- [x] **Q13 (new, from the Q10 answer) Who sees a loadout-change note, and what does it say?**
  A loadout change is the in-game "Use now" near the spawn point (P15aq.3) or a new loadout taken at the next spawn. An enemy must not learn a
  loadout he could not see. Proposed:
  - **The player himself:** "You now use Loadout 2: AK-47, Glock 18, 2 x M61, knife" (when it is applied now) or "Loadout 2 will be used at
    your next spawn" (when the change was refused or chosen while dead).
  - **His teammates:** "Hawk changed loadout: AK-47, Glock 18" (name and weapons; teammates can see his weapons anyway and it helps them plan).
  - **Enemies:** nothing at all (the server never sends it to them). In Free For All and the classic mode (everyone is an enemy) only the
    player himself gets the note.
  - Only an applied change is announced to teammates (not a refused one, not a choice for the next spawn); bots never change loadout, so they
    make no note; a muted player's loadout notes are hidden like his lines.
  Alternative: teammates get the name only ("Hawk changed loadout"), without the weapons.
  **Answer (human 2026-12-27):** Approved as proposed: the player gets the full note (applied, refused or next-spawn); teammates get name + weapons for an
  applied change only; enemies nothing; Free For All / classic only the player himself; bots make none; a muted player's notes are hidden.

### Approval

- [x] The human approves this goal (all questions answered), 2026-12-27.

## P15cq: hostage rescue, second pass (the human's feedback of 2026-12-28)

- **Status:** APPROVED by the human 2026-12-28 with changes (decisions H54-H80 in `hostage-rescue-p15cq/proposal.md` section 8). Nothing is
  pending (H78 and H79 resolved by the human the same day). Drafted by the architect in place of the product owner.
- **Goal:** the Rebels defend the hostages instead of going out to attack: every Rebel bot guards from within 15 m and hunters split off only
  to stop a rescue (they may shoot the rescuer or the hostage he leads, never a hostage under Rebel control or a Lost one); the Rebels get the frag grenade back and may pick up any weapon (their bots take a stronger one they can reach); the
  Special Force lose the frag for the hostages' safety; a Rebel can lead a hostage home. Killing a hostage is punished in the next round by
  who did it and whether a Special Force member was leading it (replacing H34), and a Rebel who kills the last hostage while it is being led
  out wins the round. The Special Force bots attack by different routes. Hostages get per-characteristic models with crouch animations,
  react by characteristic when their leader dies and when they see a rescue zone, show on the minimap of the team that controls them and
  appear in the kill cam.
- **Detail:** `hostage-rescue-p15cq/proposal.md`; one task folder per feature (tasks 15 to 25), each with its `architecture-design.md`.
