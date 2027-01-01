# P15cz: Gun game, a sub game play of Team Deathmatch and Free For All (goal, product owner)

- **Status:** **19 of 19 questions resolved; goal APPROVED by the human 2027-01-01** (the architect proposed a default for every question;
  the human approved all of them, with one clarification on Q6, relayed by the coordinator). Decisions are numbered **G1-G19** (Gun game;
  G<n> = Q<n>). Features: `features.md` section P15cz (F58-F63); tasks 77-82. **Follow-up 2027-01-01 (after the architect's designs):** the
  human answered the architect's open questions and added two changes that reach beyond Gun game: decisions **G20-G23**, features **F65-F66**,
  tasks **84-85** (P15cz.7, P15cz.8). **Readings R5-R12 of the follow-up wait for the human's confirmation; the new features and tasks wait for
  the human's approval** before the architect starts 84 and 85.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal in its own folder, like `zombie-survivor-p15cr/`). Task id **P15cz** is free
  (the last used is P15cy, checked 2027-01-01). Task folders from **77** (the last existing folder is 76, P15cx.6).
- **Order:** an independent batch; it touches Team Deathmatch, Free For All, Create Server, the end-of-match vote, the server list and the bots,
  not the hostage code of P15cx / P15cy. It may run in parallel with them.

## Request (human, 2027-01-01, verbatim)

> "In Team death match or Free for all, I want a sub game play (like zombie) whose name is Gun game. That means there will be 2 sub gameplays:
> Default & Gun game. The sub menu will have 3 options: Default, Gun game and Random (Will randomly pick the game play). For gun game, each time
> player kills other player, the current weapon will be stripped and given a random primary or secondary weapon. In this mode, player cannot
> equip grenades, armor, ammo pack from the inventory. Game will randomly gives him random weapon (as mentioned above). But for the last kill,
> player can only have a knife. That means if round kill target is 100, at kill 99, player will be stripped all weapon except knife.
> In this game play, player cannot pick up or drop weapon. Once he is killed, the weapon will disappear as well"

Clarification on Q6 (human, 2027-01-01, verbatim): "Make sure that only knife kill from the team which reaches the final number could end them
game. If time ends but kills are not enough, compare the number of kill then the team which has the first kill."

## Goal

Team Deathmatch and Free For All each get a second sub game play, **Gun game**, beside today's **Default**. In Gun game nobody brings his own
kit: every player always holds the knife and one random gun, every kill swaps that gun for another random one, and the last kill before the
target must be made with the knife. Why: a fast, fair, always-changing deathmatch where the loadout and the economy do not matter and every
player must be able to fight with any gun.

## Scope and assumptions

- **In:** the sub game play choice (host setting, Random, Create Server row, the end-of-match vote, the server list); the Gun game rules in Team
  Deathmatch and Free For All (random gun on spawn and per kill, the knife stage, the win and the time-out results, no loadout extras, no pick-up,
  drop or death drop); bots under the same rules; the short HUD and chat notes; evidence and documents.
- **Unchanged:** Default Team Deathmatch and Free For All (the sub game play `default` plays exactly as today); the limit settings and their
  ranges (`mp_tdm_killlimit` 100, `mp_ffa_fraglimit` 30, the time limits); the maps each game play allows (`tf_create_server::MapFits`); the
  weather, chat, team vote and kill cam; the Default, Ghost and Zombie game plays; the weapons themselves (damage, accuracy, chamber, magazines).
- **Out:** single-player (Team Deathmatch and Free For All are multiplayer only; single-player unchanged); a fixed weapon ladder (the guns are
  random, not an ordered list); per-weapon scores or progress bars beyond the notes of G19; new weapons; the Ballistic Shield in Gun game.

## Constraints

Multiplayer only. Windows x64. No engine change. The real game behaves the same as the test build (test tools and dev cvars only in the test
build). Evidence short (human: "go faster": about 3 rounds / one short match per case, one real-build smoke).

## Questions and decisions (all answered by the human 2027-01-01: "approved", Q6 with a clarification)

- [x] **Q1 (G1). How is Gun game chosen?** **Answer:** one host setting `tf_deathmatch_type` = `default` | `gungame` | `random` (default
  `default`), read by Team Deathmatch and Free For All only. Create Server has a row "Sub game play" (Default / Gun game / Random) shown only
  when the game play is Team Deathmatch or Free For All, saved like the other rows. A dedicated server sets the cvar in its config.
- [x] **Q2 (G2). What does Random do?** **Answer:** it picks Default or Gun game **once per match** (at map load), 50 / 50, announces the result
  at the match start to everyone (centre text and a chat note) and logs it.
- [x] **Q3 (G3). The end-of-match vote.** **Answer:** a kind row (Default, Gun game, Random) under the Team Deathmatch tile and under the Free
  For All tile of the Game play stage, like the Zombie kind row; a voter of that game play with no kind counts Random; a tie among kinds is
  broken at random; the voted kind applies to the voted map only (through a one-shot `tf_deathmatch_type_vote`, the map after it uses the
  host's setting again); the result reads e.g. "Team Deathmatch (Gun game)".
- [x] **Q4 (G4). The server list.** **Answer:** the server info carries `sv_tf_deathmatch_type`; the list shows "Team Deathmatch (Gun game)" /
  "Free for all (Gun game)" (a Default match keeps today's label); a Random match shows what it resolved to.
- [x] **Q5 (G5). Free For All progress.** **Answer:** a player's own frags drive it. At frag limit - 1 he keeps only the knife; his next kill (a
  knife kill) wins the match.
- [x] **Q6 (G6). Team Deathmatch progress.** **Answer: option A.** When a team's score reaches kill limit - 1, every member of that team is
  stripped to the knife at once (living members lose their gun immediately) and respawns knife-only from then on. Before that point each
  member's own kills re-roll his own gun (a teammate's kill does not re-roll mine). **Clarification (human, verbatim above):** only a knife kill
  by a member of the team at limit - 1 ends the match; when the time ends with no team at the limit, the team with more kills wins, and with equal
  kills the team that has the first kill of the match wins (see G9).
- [x] **Q7 (G7). Limits.** **Answer:** the same limit cvars, ranges and Create Server rows as plain Team Deathmatch and Free For All
  (`mp_tdm_killlimit` default 100, `mp_ffa_fraglimit` default 30).
- [x] **Q8 (G8). Death in the knife stage.** **Answer:** a player (FFA) or team (TDM) in the knife stage who dies stays in it and respawns
  knife-only. Scores never go down.
- [x] **Q9 (G9). Time out.** **Answer:** the normal time result of the game play. Free For All: the higher score, then the one who reached it
  first. Team Deathmatch: the higher score, then (equal scores) the team with the first kill of the match (Q6 clarification); with no kill at
  all, as plain Team Deathmatch today.
- [x] **Q10 (G10). The gun pool.** **Answer:** every Primary and Secondary gun of the loadout catalogue (sniper and marksman rifles, shotguns,
  the Serbu, the TMP included), equal chance each; the Ballistic Shield excluded; never the C4, tools or dev weapons. A gun added to the
  catalogue later joins the pool.
- [x] **Q11 (G11). Repeats.** **Answer:** never the same gun twice in a row for the same player.
- [x] **Q12 (G12). Spawn.** **Answer:** a random gun on every spawn, the first spawn included; the loadout's Primary and Secondary are never
  used.
- [x] **Q13 (G13). What a player holds.** **Answer:** always the knife plus exactly one random gun (until the knife stage). Each counting kill
  removes the gun and gives a new one, deployed at once, even when the kill was made with the knife.
- [x] **Q14 (G14). Which kills count.** **Answer:** every kill of an enemy player in the live match counts, knife kills included. Suicide,
  world and fall deaths, team kills and kills outside the live match change nothing (no re-roll, no score). A multi-kill (one shot or one blast
  killing several) re-rolls once per kill and the last roll is kept; the kill that reaches limit - 1 gives the knife stage instead of a gun.
- [x] **Q15 (G15). Ammunition.** **Answer:** the random gun comes loaded plus the normal spare magazines of its kind (P15cr.2: rifle 2, marksman
  2, sniper 2, SMG 3, pistol 5, Primary shotgun 3 tubes, the Serbu 5 tubes); bought ammo packs are not given. The carry limit is reset to the new
  gun's amount on each re-roll; it never piles up over rolls. Map ammo boxes still refill up to the carry limit.
- [x] **Q16 (G16). The loadout's extras.** **Answer:** grenades, armour and ammo packs of the loadout are never given and never refunded; the
  human gets one chat note per match "Gun game: your loadout is not used".
- [x] **Q17 (G17). Pick-up, drop, death.** **Answer:** the Drop key does nothing; a death leaves no weaponbox (the weapons disappear); floor and
  `armoury_entity` pick-ups are refused; `give` is refused outside the test build; map armour items are refused; map ammo boxes still refill up
  to the carry limit (G15).
- [x] **Q18 (G18). Bots.** **Answer:** bots follow exactly the same rules (random gun, re-roll per kill, the knife stage, no pick-up); in the
  knife stage they rush as knife fighters; it is checked that a bot fights with every gun of the pool.
- [x] **Q19 (G19). HUD and notes.** **Answer:** the score frames and the kill feed are unchanged; on each re-roll the player sees a short centre
  line "New weapon: <name>"; on entering the knife stage he sees "Knife only: one kill to win" and everyone gets a chat note "<name> is on the
  knife" (FFA) or "<team> is on the knife" (TDM).

## Product-owner readings of the answers (derived, not new decisions; listed for the human to confirm with the feature list)

- **R1 (from G6 / G5).** Because only a knife kill can end the match, a player or team at limit - 1 scores nothing more until a knife kill:
  the extra kills of the same shot or blast that reached limit - 1 are not counted (the score stays at limit - 1). A team at limit - 1 has no
  gun, so its only counting kill is a knife kill.
- **R2 (from G6).** In Team Deathmatch a player who joins or switches into a team already at limit - 1 spawns knife-only; a player who leaves
  that team for the other spawns with a random gun of the other team's state.
- **R3 (from G9).** "The team which has the first kill" is read as the team that scored the first counting kill of the match (not the team
  that first reached the tied score). If the human meant the latter, task 77 changes only this tie-break.
- **R4 (from G2).** Random is drawn again at every map load (each match), including a map reached by the vote with the kind Random.

## Follow-up decisions (human, 2027-01-01, after the architect's designs of tasks 77-82)

- [x] **G20 (the architect's Q-GG1, task 80). Bots slash and stab, in every game play.** Human, verbatim: "Bot can slash and stab, if stab
  could kill enemy in one hit, they will prefer stabbing"; asked whether Gun game only or everywhere: "Every game play". **REPLACES the human's
  rule of 2026-12-09 that a bot never stabs** (P15as.4, the comment and `MeleeFireOutput` in `tf_bot_combat.h`). A bot holding a melee weapon
  may use both attacks and prefers the stab when the stab would kill its target in one hit. Task 85 (P15cz.8, F66) builds it for every game
  play; task 80's knife rush (AC3 "slashes and stabs") uses it and builds no attack rule of its own.
- [x] **G21 (the architect's Q-GG2, task 79). Older clients and the vote.** Human, verbatim: "Update client". Accepted: a client built before
  P15cz loses the vote's Play stage (it can still vote the map, the team and the weather); no compatibility work, no capability flag.
- [x] **G22 (task 79). The vote self-test.** The four checks in `client/tf_map_vote_selftest.cpp` that pin the 9-option Play stage may change to
  15 options (the two kind rows of Gun game). The human asked what it was; the coordinator explained it and relays it as approved (see R5).
- [x] **G23 (new, F65, task 84). The spare-round floors of P15cw.2 apply in every game play.** The human expected an M4A1 or FAMAS to get 90
  spare rounds in Gun game; the 90 came from P15cw.2 (task 66, PR #538), which is Zombie-only. Human, verbatim: "B, check the previous tasks
  about backpack ammo, I want that to be applied in every game play". So in **every game play** a human spawns with at least **90 spare rounds
  of 5.56 NATO, 7.62x39 and 7.62 NATO (the Scout and the Dragunov included), 120 of 9x19 and 56 of 12-gauge**: rounds, not magazines;
  max( the normal sum of the loadout's guns of that type, the floor ); the bought pack rounds on top; a picked-up gun of a type the loadout did
  not give raises that type's limit to at least the floor; every other ammo type keeps the normal sum. In Gun game (task 77) the rolled gun's
  spare is the floor where one exists and the limit is still reset per roll: an M4A1 then a FAMAS gives 90, then 90 (never 180); a Glock 120.
  The Survivor round's unlimited reserve is unchanged.

## Readings of the follow-up (proposed defaults, for the human to confirm; not decided by the product owner alone)

- [ ] **R5 (G22).** The vote self-test change from 9 to 15 Play options is approved (relayed by the coordinator after explaining it).
  **Proposed: yes.**
- [ ] **R6 (G23). Single-player.** The floors apply in single-player too (the SP/MP parity rule: one rule in shared code, the same amounts).
  **Proposed: yes**, single-player and multiplayer alike.
- [ ] **R7 (G23). Bots' reserves.** Outside Gun game bots keep today's rule: the full reserve of the ammo type and no carry limit (the floor
  does not touch them; note 9x19 stays at its 90 maximum for a bot). In Gun game bots are already limited like humans (task 77), so a bot's
  rolled gun gets the floored spare too. **Proposed: yes** (bots unchanged outside Gun game).
- [ ] **R8 (G23). The loadout screen.** Today a gun row reads "M4A1 - 2 spare magazines + 60 rounds" (P15cu.8; P15cw.2 kept the normal
  magazines because the floor was Zombie-only). Now the floor is everywhere, so **proposed: the row shows the real spare in rounds when a floor
  raises it** ("M4A1 - 90 spare rounds + 60 rounds"; a gun with no floor keeps "N spare magazines"); when the Primary and the Secondary share an
  ammo type the row shows the type's total (the same number on both rows, marked shared). Alternative: keep the magazines text and let the
  floor be a silent bonus.
- [ ] **R9 (G20). Which melee attacks.** The stab preference applies to **every melee attack a bot makes**: the knife of any player, a ghost's
  knife (its x 1.5 from behind counted), a zombie's hand in a Survivor round and the nemesis hand (double damage counted). A Classic zombie's
  hit that infects a human instead of killing him keeps today's attack (the infection, not the kill, is what the hit does). **Proposed: yes.**
- [ ] **R10 (G20). How the bot judges "one hit".** The bot uses its target's real current health and armour and every multiplier the server
  would apply (the bot x 1.2 against a human, the ghost's rear x 1.5, the nemesis x 2, armour letting 90 % of melee through), with the stab's
  damage at the reach it will strike from (the stab is "up to" its maximum). Bots may know what a player cannot (the anti-wallhack rule exempts
  bots). **Proposed: yes.**
- [ ] **R11 (G20). When a stab cannot kill in one hit.** The bot slashes as today (the faster attack). **Proposed: yes.** Alternative: mix
  slashes and stabs.
- [ ] **R12 (G23). Rules that take or give back rounds.** Where a rule removes a gun and its rounds today (the hostage round's Rebel ban, the
  Ghost Special Force sniper ban, the as_ ban, the fy_ / aim_ melee-only spawn), the floor is counted only for a gun the player really gets;
  the bought packs still come (packs are never lost). **Proposed: yes.**

## Handoff

Goal approved. The feature list (F58-F63) and tasks 77-82 are in `features.md` section P15cz and the task folders; the human approves the list
before the architect starts. Follow-up 2027-01-01: G20-G23, F65-F66, tasks 84-85 and the readings R5-R12 wait for the human's confirmation and
approval; the architect does not start 84 or 85 before it.
