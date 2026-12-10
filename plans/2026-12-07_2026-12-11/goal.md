# Goal: P15ax - a simpler Tactical Force main menu

Status: **APPROVED by the human on 2026-12-10.** Open questions: **36 of 36 resolved.**
Feature list: `features.md` (P15ax, F15ax.1-F15ax.6). Task folders: `p15ax1-...` to `p15ax6-...` in this sprint.
Planning location: repo files in `plans/2026-12-07_2026-12-11/` (this sprint; the per-task folders
of this sprint keep their `p15xx-<slug>/` names, so this one will be `p15ax-...`).

Requested by the human on 2026-12-10, from a screenshot of the current main menu with five items
underlined in red (Console, New Game, Training Room, Load Game, Change game). His points, verbatim
in substance:

1. Remove the underlined items from the main menu: Console, New Game, Training Room, Load Game,
   Change game.
2. Change game: the game must always be Tactical Force; the user must not be able to switch to
   another game.
3. Remove Previews as well.
4. Move Loadouts into the multiplayer screen. Rename "multiplayer game" to "Multiplayer".
   **Changed by the human on 2026-12-10:** Loadouts moves into the **Create server** screen, not the
   Multiplayer screen. Join server will get its own, separate loadouts later (future work, out of
   scope here).
5. Entering Multiplayer shows 2 options: "Create server" (creates a LAN server) and "Join server"
   (Internet game). A server made with Create server is visible on the LAN; Join server is only for
   searching for and joining other servers.
   **Changed by the human on 2026-12-10 (D4):** Create server is not LAN-only: by default the server
   is exposed on both the LAN and the Internet. This replaces "creates a LAN server" above.
6. Remove the existing "LAN games" and "Multiplayer games" (Internet games) options from the menu.
7. In the Create server screen, remove the Adv. Opts page and all its options from the game:
   Realistic fall damage, Weapons stay after pick-up, Force respawn, Footstep sounds (footsteps must
   always be ON in the game), Auto crosshair. Also remove Frag limit and Time limit (minutes).

## Decided by the human (2026-12-10, after the first draft)

- **D1. Loadouts sits in the Create server screen** (not the main menu, not the Multiplayer screen).
  Join server gets its own, separate loadouts later (future work).
  **Extended by the human on 2026-12-10:** the Loadouts menu stays **exactly as it is today**: the same
  screen, contents and behaviour (P15aq.2 profiles and loadouts editor, the in-game read-only view
  with B of P15aq.3, the loadout a player spawns with, the profile file). The only change is where it
  is opened from: the Create server screen instead of the main menu. Every proposal or question that
  would change the loadout screen itself is resolved as "unchanged from today"; the one exception is
  its wording that names the main menu, which now names the new path (OQ36, answered).
- **D2. The Create server screen is a form of labelled rows**, laid out like the human's reference
  image (a Vietnamese game's "create room" form; translation by the coordinator). Rows, top to bottom:
  1. **Room name**: text field (example "Trinh dien tuyet voi" = "Awesome show").
  2. **Mode**: drop-down list (the reference shows "Bomb plant").
  3. **Type**: checkbox "Rounds".
  4. **Target**: one choice of 5 / 7 / 9 / 11 / 13 rounds.
  5. **Players**: one choice of 2 / 4 / 6 / 8 / 10 / 12 / 14 / 16.
  6. **Password**: text field.
  7. **Spectator mode**: checkbox "Yes" plus a drop-down list.
  8. **View all**: one choice of Confirm / Deny.
  The reference is the layout to follow (labels on the left, controls on the right, one row per
  setting). Which rows we keep and what each does is still open (OQ15 to OQ21). Reference image
  (local, not committed):
  `C:\Users\TECHBA~1\AppData\Local\Temp\claude\20dfbc2e00a5f591\4b650175-7aab-49a8-8429-35470b0941e2\images\2.png`.
- **D3. The Mode list is exactly: Default, Team Deathmatch, Free for all** (human, 2026-12-10;
  corrected the same day: bomb defuse and hostage rescue are **not** separate entries of the Mode
  list, now or later).
  - **Default: the map's name prefix decides the game play.** A `de_` map plays bomb defuse, a `cs_`
    map plays hostage rescue (future work, OQ33; classic until then), a `fy_` or `aim_` map plays the fy / aim game play already recorded
    (melee-only spawns, P15as.5). Other prefixes, or no prefix: OQ34.
  - **Team Deathmatch and Free for all ignore the prefix:** the host may pick any map, including a
    `de_` or `cs_` map; the match is then Team Deathmatch or Free for all on that map.
- **D4. Create server exposes the server on the LAN and the Internet by default** (human,
  2026-12-10). A created server is listed for players on the same LAN and on the Internet server
  list. This replaces the "LAN server" wording of point 5 and answers OQ10. Whether the host can turn
  the Internet listing off is OQ22.
- **D5. Join server shows each server's game play** (human, 2026-12-10): every row of the server
  list shows the server's mode (Default, Team Deathmatch or Free for all; what a Default server on a
  `de_` or `cs_` map shows: OQ35).
- **D6. Join server reaches Tactical Force servers only** (human, 2026-12-10): servers of other games
  or mods (Counter-Strike, Half-Life, ...) are never listed and can never be joined from the menu, by
  any path: the list, a typed address / Add server, the history, the favourites.
- **D7. A Tactical Force handshake decides what is a Tactical Force server** (human, 2026-12-10).
  Before connecting, the client sends a handshake request to the server. A server that does not
  answer it is not a Tactical Force server and is refused. A Tactical Force server's answer tells the
  client:
  1. the server's Tactical Force version, a semantic version (major.minor.patch; there will be more
     releases over time);
  2. which client versions it accepts: each build carries its minimum allowed client version; for now
     the accepted clients are **>= 1.0.0 and < 2.0.0**;
  3. the game play (mode) the server is hosting (the source of the D5 mode column).
  This answers OQ23. The rule a client applies is: join only a server that answered and whose
  accepted range holds the client's own version.

## Goal

Make the first screen of Tactical Force show only what a Tactical Force player needs: play
multiplayer, set up options, quit. Today the menu is the stock Half-Life one plus a Loadouts button:
ten items, half of them single-player or engine leftovers (Console, New Game, Training Room, Load
Game, Change game, Previews) that either do nothing useful for this mod or let the player leave it
(Change game). The outcome is a short, mod-specific menu where every item works, the game is always
Tactical Force, and starting or finding a match is two clicks: Multiplayer, then Create server or
Join server. The server options a host can no longer choose get one fixed, sensible value for every
match (footsteps always on).

## Today (facts, for reference)

- Main menu, top to bottom: Console, New Game, Training Room, Options, Load Game, Multiplayer,
  Loadouts, Change game, Previews, Quit. While a game is running the menu also shows Resume Game and
  Disconnect (and Save Game in single-player).
- The Multiplayer screen holds: Internet game, LAN game, Customize (player name and model),
  Controls, Done.
- LAN game leads to the LAN server list and its Create game screen (server name, max players,
  password, map list, NAT bypass, Adv. Options, OK, Cancel). Adv. Options is the server options page:
  Frag limit, Time limit, Realistic fall damage, Weapons stay after pick-up, Force respawn, Footstep
  sounds, Auto crosshair (it also repeats server name, max players and password).
- Loadouts (P15aq.2) opens the profile and loadout editor; loadouts can also be changed in game with B
  (P15aq.3).

## Scope & assumptions

In scope:
- The main menu keeps only: Options, Multiplayer, Quit (plus the in-game items, see OQ3). Removed:
  Console, New Game, Training Room, Load Game, Change game, Previews; Loadouts moves (point 4).
- The player cannot switch to another game from the menu; the game is always Tactical Force.
- The Multiplayer screen offers Create server and Join server (what else stays: OQ9); it does not
  hold Loadouts. The old Internet game and LAN game entries are gone.
- Loadouts (the existing profile and loadout editor) is reached from the Create server screen (human,
  2026-12-10); it is no longer on the main menu or the Multiplayer screen.
- Create server starts a server that players on the same LAN and on the Internet can see and join
  (D4; a private option: OQ22).
- Join server searches for and joins other servers (which lists: OQ7). Every listed server is a
  Tactical Force server and shows its mode (D5, D6); a non-Tactical Force server cannot be joined
  from the menu (D6).
- The Create server screen is the row form of D2 (Room name, Mode, ...) with the modes of D3 and a
  Loadouts entry (D1); the exact rows: OQ15 to OQ21.
- The Create server screen has no Adv. Options page; the seven options listed in point 7 can no
  longer be chosen, and each gets one fixed value (OQ4, OQ5). Footstep sounds are always on.
- Single-player and multiplayer still behave the same for every gameplay rule (CLAUDE.md); this
  requirement is about menu reachability, not gameplay (but see OQ1).

Assumptions (to confirm with the answers):
- The Options screen and its sub-screens are unchanged.
- The menu background, the Half-Life logo, fonts and the button style are unchanged (a visual
  restyle is a separate requirement).
- The in-game loadout change with B (P15aq.3) is unchanged.
- The architect's separate UI proposal (mockups) for this menu follows this goal; where the two
  differ, this document (once approved) is the requirement.

Out of scope:
- Any edit to the engine (`engine/xash3d-fwgs`); the engine's own console, command-line switches and
  game list are not the mod's to change (see OQ2, OQ11).
- New server features (game modes, map rotation editor, server browser filters beyond what exists).
- A dedicated-server front end.
- Bomb defuse and hostage rescue as entries of the Mode list: never (D3); they are reached through
  Default on a `de_` / `cs_` map.
- Hostage rescue itself (future work, human 2026-12-10, OQ33): until it exists, Default on a `cs_`
  map plays today's classic deathmatch.
- Loadouts for Join server: a separate loadout screen for a player joining another server is future
  work (human, 2026-12-10). Until then Join server has no Loadouts entry; the in-game B change
  (P15aq.3) is unchanged.

## Constraints that affect the stack

- The menu is the mod's own menu library (mainui fork plus TF screens); the engine must not be edited.
  So "the user cannot switch game" and "remove Console" can only be done by what the menu offers, unless
  the human wants more (OQ2, OQ11). Recorded as a constraint, not a technology choice.
- Windows x64 only; single-player and multiplayer (per the project wiring).
- Removing server options must not break a server started outside the menu (console `map`, a
  listen server from a config file, bots in multiplayer): the fixed values must hold there too, or the
  human must say they only apply to menu-started servers (OQ5).

## Open questions

- [x] **OQ1. Single-player after New Game, Load Game and Training Room are gone.** With these three
  removed, the menu has no way to start or continue a single-player game. Which do you want?
  (a) single-player is no longer offered from the menu at all (it stays reachable only from the
  console / command line for development; the SP/MP parity rule still applies to gameplay code);
  (b) single-player stays reachable some other way (for example a "Single player" or "Practice"
  entry, or inside Create server); (c) something else. Also: with Load Game gone, should in-game
  Save Game disappear too?
  **Answer (decided by the human 2026-12-10):** No single-player in the menu (reachable only from the console); the in-game Save Game item is removed too.

- [x] **OQ2. "Remove Console": the button only, or the console itself?** Options: (a) only the
  menu button goes; the console key (`~`) still opens the console in every build; (b) the button goes,
  and in the real game the console key does nothing unless the player enables it (for example with a
  launch option), while the test build keeps it; (c) the button goes in the real game only, the test
  build keeps the button. Agents' evidence runs depend on the console in the test build.
  **Answer (decided by the human 2026-12-10):** (a) Only the Console button goes; the `~` key keeps opening the console in every build.

- [x] **OQ3. The main menu while a game is running.** Today it adds Resume Game and Disconnect.
  Keep both? Any other in-game item (for example Loadouts directly on the in-game menu, since B
  already exists)?
  **Answer (approved by the human 2026-12-10 (proposal accepted), through OQ14):** while a game is running the main menu adds exactly Resume Game and Disconnect; no other in-game item.

- [x] **OQ4. Fixed values for the removed server options.** Proposed defaults, please confirm or
  change each:
  - Realistic fall damage: **on** (damage grows with the fall speed) or **off** (stock flat 10 HP)?
    Today's default is off.
  - Weapons stay after pick-up: **off** (a weapon picked up is gone until it respawns).
  - Force respawn: **on** (a dead player respawns automatically) or **off** (he clicks to respawn)?
    Today's default is on.
  - Footstep sounds: **on, always** (your point 7).
  - Auto crosshair (Half-Life's aim assist): **off** or **on**? Today's default is on; aim assist
    usually does not fit a tactical shooter.
  - Frag limit: **none** (0).
  - Time limit: **none** (0), so a match never ends on its own and the map never changes by time.
    Or a fixed time limit (how many minutes) so the map rotation moves on?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** Weapons stay after pick-up **off**; Footstep sounds **always on**; Frag limit **none**; Time limit **none** (a Default match never ends on its own). **Still open (no proposal was given):** Realistic fall damage on or off; Force respawn on or off; Auto crosshair on or off.
  **Answer (decided by the human 2026-12-10):** Rest: realistic fall damage **off**, force respawn **on**, auto crosshair (aim assist) **off**.

- [x] **OQ5. Removed options: locked or only hidden?** (a) Locked: the game always uses the fixed
  values, whatever a console command, config file or server operator sets (for example footsteps can
  never be turned off); (b) hidden: the menu no longer shows them and sets the fixed values when it
  starts a server, but a console command or config file can still change them; (c) locked for some
  (say which, at least footsteps) and hidden for the rest.
  **Answer (decided by the human 2026-12-10):** (a) Locked: the server forces the fixed values; a config file or console command cannot change them.

- [x] **OQ6. "Rename 'multiplayer game' to 'Multiplayer'": which text?** The main-menu button already
  reads "Multiplayer". Do you mean the title shown at the top of the Multiplayer screen, the button's
  hint line, or another label (please point to it, a screenshot helps)?
  **Answer (decided by the human 2026-12-10):** Every multiplayer label reads "Multiplayer", including the Multiplayer screen title.

- [x] **OQ7. What Join server lists.** Since D4 a created server is on both lists, so a LAN friend
  can find it on the Internet list too, but only if the host's Internet connection lets players in (a
  server behind a home router often does not show up or cannot be joined from the Internet list) and
  the Internet master list is reachable. Should Join server list: (a) Internet servers and LAN
  servers (for example two tabs, or one combined list marking LAN servers) (proposed: a LAN game then
  always works at home); (b) Internet servers only, as you first wrote; (c) something else?
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** Join server lists Internet servers and LAN servers (option a). How the two are shown (two tabs or one combined list marking LAN servers) is left to the UI design.

- [x] **OQ8. Join by address.** Should Join server also let the player type a server address
  (IP:port) directly (Add server), and keep the history and favourites lists, or only pick from the
  server list? Whatever stays obeys D6: a typed, history or favourite address is joined only if it is
  a Tactical Force server (OQ24).
  **Answer (decided by the human 2026-12-10):** Keep Add server (typed address), History and Favorites; every one of them goes through the handshake (D7).

- [x] **OQ9. What the Multiplayer screen holds, and where Loadouts sits in Create server.** Already
  decided (2026-12-10): Loadouts is in the Create server screen, not the Multiplayer screen. Still
  open: (a) the Multiplayer screen order; proposed: Create server, Join server, Customize (player
  name and model), Controls, Done. Keep Customize and Controls there (Controls is also under
  Options)? (b) In Create server, is Loadouts a button next to OK / Cancel that opens the existing
  loadout editor (proposed), or a profile / loadout picker shown on the Create server screen itself?
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** (a) the Multiplayer screen holds, in order: Create server, Join server, Customize (player name and model), Controls, Done; (b) in Create server, Loadouts is a button next to the form's confirm / cancel buttons that opens the existing loadout editor.

- [x] **OQ10. Is a Create server game also reachable from the Internet?**
  **Answer (human, 2026-12-10):** yes. Not LAN-only: by default a created server is exposed on both
  the LAN and the Internet (listed for LAN players and on the Internet server list). Recorded as D4.
  Follow-ups: the NAT bypass checkbox (OQ21) and a private option (OQ22).

- [x] **OQ11. "Never switch to another game": how far?** Removing Change game removes the menu path.
  The engine can still be started for another game from outside the mod (command line, another
  shortcut), and the mod must not edit the engine. Is removing the menu path enough? (Proposed: yes.)
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** yes, removing the menu path (Change game) is enough; starting the engine for another game from outside the mod is not blocked.

- [x] **OQ12. The rest of the Create server screen.** After Adv. Options goes, it keeps: server name,
  max players, password, map list, NAT bypass (see OQ21), OK, Cancel. Keep all of these? Any default
  change (for example max players, today 8, range 1-32; server name "Tactical Force")?
  **Answer (decided by the human 2026-12-10):** Create server defaults unchanged; the server name (Room name) defaults to "Tactical Force".

- [x] **OQ13. Bots.** Multiplayer has SyPB bots. Today the Create server screen has no bot setting.
  Leave bots as they are (added by console / existing rules), or do you want a bot count on Create
  server in this same requirement? (Proposed: out of scope, as they are.)
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** out of scope; bots stay as they are (added by console and the existing rules); no bot setting on Create server.

- [x] **OQ14. The final main menu.** Previews goes (your point 3). Confirm the final main menu is exactly: Options, Multiplayer, Quit (plus Resume Game / Disconnect while
  playing, OQ3), in that order, or give the order you want.
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** the main menu is exactly Options, Multiplayer, Quit, in that order, plus Resume Game and Disconnect while a game is running.

### Questions raised by the Create server form (D2, D3)

Facts from the game code today, for these questions: when no mode is forced, the map prefix picks the
game play: `de_` plays bomb defuse (P15c-P15f, multiplayer only); `cs_` (hostage), `as_` (VIP) and
`es_` (escape) are **not implemented** and play classic (plain deathmatch, no teams) with a log line;
every other map, `fy_` and `aim_` included, plays classic. Team deathmatch (P15s) and free for all
(P15y) are reached only by forcing the mode (no prefix gives them). Team deathmatch ends on a time limit (10-30 min, default 10) or
a team kill limit (50-150, default 100); free for all on a time limit (10-30 min, default 10) or a
frag limit (10-100, default 30); bomb defuse plays rounds (default 9 rounds, 2.5 min each). Today the
mode is chosen by a server setting or the map-name prefix, not in the menu. Stock Half-Life spectator
(observer) code is in the game; Tactical Force has no spectator rules of its own.

- [x] **OQ15. Mode and map.** The reference form has no map row. (a) Where does the host pick the
  map: a map row or list added to the form (proposed), a random map, or a fixed map per mode?
  (b) Does every mode list every installed map (proposed, since D3 lets Team Deathmatch and Free for
  all run on any map and Default works by prefix), or does Default hide maps it cannot play (for
  example `as_` / `es_`, or `cs_` while hostage rescue does not exist, OQ33)? Should the map row show
  what Default will play on the chosen map (for example "de_dust2: bomb defuse")? (c) D3 says Team
  Deathmatch and Free for all may use a `de_` or `cs_` map; may they also use a `fy_` / `aim_` map,
  and does the melee-only spawn rule of `fy_` / `aim_` still apply then (today it applies to every
  `fy_` / `aim_` map whatever the mode)?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** (a) the host picks the map in a map row added to the form; (b) every mode lists every installed map (Default hides none, `as_` / `es_` / `cs_` included). **Still open:** should the map row show what Default will play on the chosen map; (c) may Team Deathmatch and Free for all use a `fy_` / `aim_` map, and does the melee-only spawn still apply then.
  **Answer (decided by the human 2026-12-10):** Rest: the map row shows what Default plays on that map (for example "de_dust2: bomb defuse"); Team Deathmatch and Free for all may use `fy_` / `aim_` maps, and the melee-only spawn still applies there (today's rule).

- [x] **OQ16. Type and Target per mode.** In the reference, Type "Rounds" and Target "5-13 rounds" fit
  a round-based game play. Since D3, rounds matter for **Default on a `de_` map** (bomb defuse plays
  rounds; today 9 by default) and on a `cs_` map once hostage rescue exists. Team Deathmatch and Free
  for all end on a time limit or a kill / frag limit, and Default on any other map has no rounds.
  What do Type and Target mean in each case? Options: (a) Type "Rounds" and Target 5 / 7 / 9 / 11 /
  13 apply to Default on a `de_` / `cs_` map only, and are hidden or greyed for every other choice
  (proposed); (b) Type also offers other choices for the other modes (for example "Kills" / "Time")
  and Target lists values that fit them (for example 50 / 100 / 150 team kills, 10 / 20 / 30
  minutes); (c) something else. Is Target the number of rounds played (the match ends after N rounds)
  or the rounds a team must win (first to N)? Which Target is selected by default? This also touches point 7 and OQ4: you
  removed Frag limit and Time limit. Does that mean no limit at all in Default (an endless match),
  while Team Deathmatch and Free for all keep their built-in limits? Or does Target bring a win limit
  back into the form?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** Type "Rounds" and Target 5 / 7 / 9 / 11 / 13 apply to Default on a `de_` map only (and a `cs_` map once hostage rescue exists) and are hidden or greyed for every other choice; Team Deathmatch and Free for all keep their built-in limits; Default elsewhere has no limit (OQ4). **Still open:** is Target the rounds played or the rounds a team must win; which Target is selected by default.
  **Answer (decided by the human 2026-12-10):** Rest: Target = best of N rounds (5 / 7 / 9 / 11 / 13; the first team to win the majority wins the match); default 9.

- [x] **OQ17. Players: 2 to 16 in steps of 2.** Today the server allows 1 to 32 (default 8), and team
  deathmatch has been tested at 32 players with bots. Is 16 the new maximum for a menu-started server,
  and are an odd count and 1 (a host alone, with bots) no longer offered? Which choice is selected by
  default?
  **Answer (decided by the human 2026-12-10):** Players 2 to 16 in steps of 2, default 8; 16 is the new maximum; 1 and odd counts are dropped.

- [x] **OQ18. Spectator mode row.** Keep it? If yes: what does the checkbox "Yes" allow (players may
  join as spectators, or dead players watch the living), and what does its drop-down list choose (for
  example free camera / follow a player / first-person view)? Tactical Force has no spectator rules of
  its own today, so this would be new work.
  **Answer (decided by the human 2026-12-10):** The Spectator mode row is left out now (future work).

- [x] **OQ19. View all row.** We guess it decides whether dead players and spectators may watch every
  player (both teams) or only their own team. Is that right? Keep it? In Default and Free for all (no
  teams) it would change nothing; show it only in Team Deathmatch?
  **Answer (decided by the human 2026-12-10):** The View all row is left out now (future work).

- [x] **OQ20. Loadouts on the form.** Where does the Loadouts entry sit: a row of the form (for example
  "Loadout: [profile drop-down] [Edit]"), or a button beside the form's confirm / cancel buttons that
  opens the existing loadout editor? And what are the form's own buttons (for example Create / Cancel)?
  **Answer (approved by the human 2026-12-10 (proposal accepted), through OQ9 b):** Loadouts is a button beside the form's confirm and cancel buttons (today OK / Cancel) and opens the existing loadout editor.

- [x] **OQ21. Rows not in the reference.** The current Create game screen also has the map list (OQ15)
  and "NAT bypass" (an engine option meant to let Internet players reach a server behind a home
  router). Since D4 puts every created server on the Internet list: (a) keep NAT bypass as a row on
  the form, (b) always on with no row, or (c) always off with no row (the host opens a port on his
  router himself)? Add the map row? Anything else to add (for example bots,
  OQ13)? Is "Room name" the server name players see in Join server? This question replaces OQ12 for
  the field list (OQ12 stays only for the defaults).
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** the map row is added (OQ15 a); no bot row (OQ13). **Still open:** NAT bypass (a row, always on, or always off); is Room name the server name players see in Join server.
  **Answer (decided by the human 2026-12-10):** Rest: NAT bypass always off, no row (the host forwards the port himself); Room name is the server name shown in Join server.

- [x] **OQ22. A private server ("by default").** D4 says a created server is on the LAN and the
  Internet "by default". Does the form offer a way to change that? Options: (a) no option, every
  created server is always on both (the Password row is the only way to keep strangers out);
  (b) a row such as "Visibility: LAN and Internet (default) / LAN only"; (c) something else. If (b),
  does "LAN only" hide the server from the Internet list only, or also refuse Internet players who
  join by address?
  **Answer (decided by the human 2026-12-10):** (a) No private option: every created server is on both the LAN and the Internet lists; the password is the only protection.

### Questions raised by Join server (D5, D6, D7)

D7 fixes what the handshake carries; how it is built is the architect's design. These questions are
about what the player sees and the rules around it.

- [x] **OQ23. What counts as a Tactical Force server.**
  **Answer (human, 2026-12-10):** a server that answers the Tactical Force handshake (D7). No answer
  = not Tactical Force, refused. A server that answers but does not accept the client's version is a
  Tactical Force server the client may not join (what the player sees: OQ25).

- [x] **OQ24. Typing the address of a non-Tactical Force server** (Add server, join by address if
  OQ8 keeps it, an old history or favourite entry), that is a server giving no handshake answer
  (D7). Proposed: the menu refuses to join and shows "This is not a Tactical Force server (no
  answer)." A server that is simply offline gives no answer either, so the message cannot tell the
  two apart; agree with one message for both, or do you want "The server did not answer" instead?
  The entry is not added to the list (or is
  removed from history / favourites?). Agree? Also: the engine's console `connect <address>` command
  is the engine's, which the mod must not edit; is it acceptable that a player who opens the console
  (see OQ2) could still type `connect` to another server, or must that be blocked too (it may not be
  possible without an engine change)?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** the menu refuses to join a server giving no handshake answer and shows one message for both a non-Tactical Force and an offline server, "This is not a Tactical Force server (no answer)."; the entry is not added to the list. **Still open:** is the entry also removed from history / favourites; is it acceptable that the console `connect` can still reach another server (the server-side check of OQ29 does not stop a client joining a non-Tactical Force server).
  **Answer (decided by the human 2026-12-10):** Rest: a refused address is also removed from History and Favorites; it is accepted that the console `connect` command cannot be blocked without an engine change (the server-side version check of OQ29 still applies to Tactical Force servers).

- [x] **OQ25. A Tactical Force server that does not accept the player's version** (D7: the client's
  version is outside the server's accepted range, for example a 2.0.0 client and a 1.x server).
  What does the player see in the list: (a) the row greyed out with the reason ("Your version 2.0.0
  is too new for this server (1.0.0 to 1.x)" / "... too old ...") and Join refused with the same
  message (proposed); (b) the row hidden; (c) something else? Does the list show a version column
  (the server's version)?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** the row is greyed out with the reason (too new / too old, with the versions) and Join is refused with the same message. **Still open:** does the list show a version column.
  **Answer (decided by the human 2026-12-10):** Rest: the list has a Version column (columns: Name, Mode, Map, Version, Players, Ping).

- [x] **OQ26. Filter and sort by mode.** Should the server list let the player filter by mode (for
  example a "Mode: All / Default / Team Deathmatch / Free for all" choice) and sort by the mode column?
  Which other columns does the list show (today: server name, map, players, ping)? And how is the
  mode labelled for a server whose handshake answer has not arrived yet (for example "..." until it
  arrives, then the row disappears if no answer comes, per D6)?
  **Answer (decided by the human 2026-12-10):** List columns Name, Mode, Map, Version, Players, Ping; a mode filter and sort by mode; a row shows "..." while its handshake is pending and disappears if no answer comes.

- [x] **OQ27. Mode names in the list.** Use exactly the Create server names (Default, Team
  Deathmatch, Free for all), or short forms (for example DM / TDM / FFA) to fit the column? (For a
  Default server on a `de_` / `cs_` map, see OQ35.)
  **Answer (decided by the human 2026-12-10):** Full mode names (no short forms).

- [x] **OQ28. The first version number.** Is the current build Tactical Force **1.0.0**? Who raises
  the version and when (every release the human names, or every merged change)? Should the player see
  his own version somewhere (for example the corner of the main menu, where the engine version is
  shown today)?
  **Answer (decided by the human 2026-12-10):** The current build is **1.0.0**; the human decides when the version is raised; the player's own version is shown in a corner of the main menu.

- [x] **OQ29. Two-way check.** D7 has the client check the server's accepted range. Does the server
  also check the joining client's version and refuse a client outside its range (proposed: yes, so a
  modified or old client that skips the menu, for example through the console `connect`, is still
  refused), with a message the player sees on refusal?
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** yes, two-way: the server also checks the joining client's version and refuses a client outside its accepted range, with a message the player sees.

- [x] **OQ30. Minimum client version per build.** "Each build carries its minimum allowed client
  version": does the upper bound always follow the semantic-version rule (accept up to, not
  including, the next major version), with only the minimum set by hand per release? Who sets the
  minimum when a release breaks older clients?
  **Answer (decided by the human 2026-12-10):** The accepted upper bound is always below the next major version; only the minimum is set by hand, by the human, when a release breaks older clients.

- [x] **OQ31. No-answer timeout.** How long does the client wait for a handshake answer before it
  treats the server as not Tactical Force (proposed: 2 seconds, with one retry, since Internet packets
  can be lost)? Is the same wait used for the list and for Join?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** the client waits 2 seconds for a handshake answer, with one retry. **Still open:** is the same wait used for the list and for Join.
  **Answer (decided by the human 2026-12-10):** Rest: the same 2 s wait (one retry) for the list and for Join.

- [x] **OQ32. When the handshake runs.** (a) For every server in the list, to fill the Mode (and
  version) columns and to hide the servers that do not answer (proposed: D5 needs the mode on every
  row and D6 hides non-Tactical Force servers, so the list must ask each one); and (b) again when the
  player presses Join, to check the server has not changed (mode, version) since the list was filled?
  If the mode changed, does the player see a notice before joining?
  **Partly resolved (approved by the human 2026-12-10 (proposal accepted)):** (a) the handshake runs for every server in the list, to fill the Mode (and version) columns and to hide the servers that do not answer. **Still open:** (b) does it run again on Join, and does the player see a notice if the mode or version changed since the list was filled.
  **Answer (decided by the human 2026-12-10):** Rest: the handshake runs again on Join, with a notice if the mode or version changed since the list was filled.

### Questions raised by the D3 correction (Default plays by map prefix)

- [x] **OQ33. Hostage rescue.** D3 says Default on a `cs_` map plays hostage rescue, but hostage rescue
  does not exist in the game code: today a `cs_` map plays classic deathmatch (no teams, no hostages)
  with a log line. Is building hostage rescue part of this goal (a large piece of game work: hostages,
  rescue zones, teams, rounds, bots), or out of scope, with Default on a `cs_` map playing what it
  plays today until a later goal adds it (proposed: out of scope here)? If out of scope, should the
  map list mark or hide `cs_` maps under Default meanwhile?
  **Answer (human, 2026-12-10):** "Hostage rescue will be for future." Out of scope for this goal. Meanwhile Default on a `cs_` map plays what it plays today (classic deathmatch), and `cs_` maps stay in the map list under Default (OQ15 b, proposal accepted). Whether the map row marks what Default plays there is still open in OQ15.

- [x] **OQ34. Default on a map with another prefix or no prefix.** What does Default play on a map that
  is not `de_`, `cs_`, `fy_` or `aim_` (for example `as_` VIP, `es_` escape, `dm_`, `awp_`, or a map
  with no prefix)? Proposed: today's classic (plain deathmatch, every player for himself, no teams).
  Is that right, and is "classic" then the same game play as on `fy_` / `aim_` maps apart from the
  melee-only spawn?
  **Answer (approved by the human 2026-12-10 (proposal accepted)):** Default on any map that is not `de_`, `cs_`, `fy_` or `aim_` (including `as_`, `es_`, `dm_`, `awp_` and no prefix) plays today's classic: plain deathmatch, every player for himself, no teams; the same game play as on `fy_` / `aim_` maps apart from the melee-only spawn.

- [x] **OQ35. What the Join server Mode column shows for Default.** For a Default server on a `de_`
  map: (a) "Default"; (b) the game play it really runs, "Bomb defuse" (and "Hostage rescue" on a
  `cs_` map, "Deathmatch" or similar elsewhere) (proposed: the player cares what he will play);
  (c) both, for example "Default (Bomb defuse)"? The same question for the mode the D7 handshake
  reports.

  **Answer (approved by the human 2026-12-10 (proposal accepted)):** the Mode column shows the game play the server really runs: "Bomb defuse" for Default on a `de_` map, a deathmatch label for Default elsewhere ("Hostage rescue" on a `cs_` map once it exists); the D7 handshake reports the same.

### Question raised by the Loadouts decision (D1)

- [x] **OQ36. Loadout texts that name the main menu.** The loadout screen's in-game read-only texts
  say where to edit: "Edit weapons and profiles in the main menu." and status lines such as
  "Read-only in a game: change your weapons in the main menu" (also "pick the profile / profiles are
  made / changed / deleted in the main menu"). After D1 the editor is no longer on the main menu: it
  is opened from Multiplayer > Create server. Options: (a) keep the texts unchanged ("main menu" read
  loosely as "the menu outside a game"); (b) change only these words to the new path, for example
  "... in Multiplayer > Create server > Loadouts" (the only change to the loadout screen); (c) other
  wording you give.
  **Answer (human, 2026-12-10): (b).** Change only the "main menu" words in the in-game read-only
  loadout texts to the new path, for example "... in Multiplayer > Create server > Loadouts".
  Everything else on the loadout screen stays unchanged (D1).

## Decisions after approval

- **D8. End of a match and the next map** (human, 2026-12-10, answering the architect's P15ax.3 drawn-round question: "For now,
  when rounds reaches [the target], change to a random de_, cs_, ... map, depending on the game play the server is hosting.").
  A best-of-N match ends when N rounds have been played (drawn rounds count as played), or earlier as soon as one team has won the
  majority (N / 2 + 1); at equal wins after N rounds the match is a draw. When any match ends (bomb defuse by its rounds, Team
  Deathmatch and Free for all by their built-in limit), the server changes to a random installed map of the same prefix as the
  current map (`de_` -> `de_`, `cs_` -> `cs_`, `fy_` -> `fy_`, `aim_` -> `aim_`, any other prefix -> the same prefix), never the
  same map twice in a row if another exists; if no other map of that kind is installed it restarts the same map. The mode
  (Default / Team Deathmatch / Free for all) stays. Recorded in `p15ax3-locked-server-rules/description.txt`.
