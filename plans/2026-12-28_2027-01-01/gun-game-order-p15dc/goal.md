# P15dc: Gun game - the gun is kept on respawn, and a weapon order (Sequential / Random) (goal, architect draft)

- **Status:** **APPROVED by the human 2027-01-01** (Q1-Q16 answered, 16 of 16 resolved; decisions **O1-O16**, O<n> = Q<n>, in the table
  "Decisions (final, 2027-01-01)" below). Product-owner readings **R1-R9** follow from the answers and are listed for the human to confirm with
  the feature list. Features **F80-F82** (F74-F79 are reserved by the P15db proposal) and tasks **99-101** in `features.md` section P15dc.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal in its own folder, like `gun-game-p15cz/`). Task id **P15dc** is free (checked
  2027-01-01: the last used are P15da (tasks 90-92) and P15db (the weapon-variants proposal, tasks 93-98 proposed); no P15dc in `plans/` or the
  git log). Task folders would follow the last one reserved by then (99 if P15db takes 93-98).
- **Builds on:** P15cz (Gun game, G1-G23, R1-R12, `gun-game-p15cz/goal.md`), merged; PrimeXT `tf-base-496`.
- **Order:** independent of P15da / P15db (it touches `server/tf_gungame_server`, `game_shared/tf_gungame_rules`, `game_shared/tf_deathmatch_type`
  and the Create Server screen, not the loadout files), except that the Create Server screen is shared with nobody else in flight.

## Request (human, 2027-01-01, verbatim)

> "As I checked, I need the weapon not to change when I respawn. That means if I'm given M4A1 and I haven't killed anymore and got killed, when I
> respawn, M4A1 must be equipped again instead of another random weapon.
> Also, in the gun game, I want another sub menu which will be: Sequential, Random
> Sequential means when the game starts, game will build a list of weapons to give player after each kill, so player will receive the same
> sequence of weapon. Random is like what we have right now, each kill will give a random weapon to user"

## Goal

1. **The gun is kept on respawn.** In a Gun game match a player's gun changes only on a counting kill. Dying and respawning gives back the same
   gun. The first spawn of the match still gets a gun (Random: a random one; Sequential: the list's first).
2. **Weapon order: Sequential / Random.** A new Gun game setting. **Random** is today's rule (each counting kill draws a random gun). **Sequential**:
   at the map load the server builds one shuffled list of guns from the pool; every player (humans and bots) walks the same list, one step per
   counting kill.

Why: a player should not lose a gun he likes (or gain a better one) just by dying, and Sequential makes a match fair and readable: everybody
fights through the same guns in the same order.

## What this changes in P15cz

- **G12 "a random gun on every spawn, the first spawn included"** -> only the **first** spawn of the match gets a new gun; a later spawn gives
  back the gun he held (Q1). Code today: `tf_gungame_server::EquipSpawn` draws on every spawn.
- **G13 / G14 "each counting kill gives a new random gun"** -> in Sequential the next gun of the list instead of a random one (the swap, the
  multi-kill and the knife-stage rules stay).
- **P15cz "Out: a fixed weapon ladder (the guns are random, not an ordered list)"** -> Sequential adds an ordered list (shuffled per map).
- **G11 "never the same gun twice in a row"** stays, in both orders (Q5).
- **G4 server list label** gains the order when it is Sequential (Q11).
- **Unchanged:** the knife stage at limit - 1 and the win / time-out rules (G5, G6, G8, G9, R1-R3), the pool (G10), what counts as a kill (G14),
  ammunition per roll (G15, G23 floors), no loadout extras / pick-up / drop (G16, G17), bots under the same rules (G18), the HUD notes (G19)
  except Q12, Default Team Deathmatch and Free For All, single-player (no Gun game there).

## Questions (each with the proposed default)

- [x] **Q1. Kept gun on respawn: how loaded?** **Proposed:** fully loaded with fresh spare rounds (the same amount a new roll gives, floors
  included: an M4A1 90 spare), as if it were given new. It is the same gun, not the one he dropped.
- [x] **Q2. A kill made just before or after dying.** Today a roll still waiting when the player dies is thrown away. **Proposed:** every
  counting kill still moves him on: a kill in the same moment as his death, or by his grenade after he died, gives him the next gun at his
  respawn (the knife stage if it took him / his team to limit - 1).
- [x] **Q3. Team change, spectator and back (same connection).** **Proposed:** he keeps his gun (Random) or his step (Sequential). The TDM rule
  R2 still wins: joining a team at limit - 1 gives the knife only, leaving it gives back his kept gun / step.
- [x] **Q4. Reconnect and map change.** **Proposed:** a reconnect starts over (a new player: Random a new gun, Sequential step 1). A map change
  starts everybody over, and Sequential builds a new list. A match restart on the same map (warm-up to live, restart) starts everybody over
  on the same list.
- [x] **Q5. Sequential list: how it is built.** **Proposed:** every gun of the pool once (26 guns today: 17 primaries without the shield and 9
  secondaries), shuffled at random at each map load; no gun twice in one pass. Alternative: a fixed order by kind (e.g. SMGs, rifles, snipers,
  shotguns, pistols), the same on every map.
- [x] **Q6. A player with more kills than the list is long.** The knife stage comes at limit - 1 (FFA 29 frags by default, more than 26 guns;
  in TDM one player may get many of his team's 99 kills). **Proposed:** the list starts again from the top (wrap), and the build makes sure the
  last gun and the first differ (G11). Alternatives: reshuffle at each wrap; or stay on the last gun.
- [x] **Q7. Same list for everyone?** **Proposed:** yes, one list per map for every human and bot, both teams (human: "the same sequence").
- [x] **Q8. TDM: whose kills move the step?** **Proposed:** each player's own counting kills (as today, a teammate's kill does not change my
  gun, G6). The knife stage still comes for the whole team at the team's limit - 1.
- [x] **Q9. A late joiner in Sequential.** **Proposed:** he starts at step 1 (the first gun of the list). Alternative: start at the lowest step
  of the players already in the match.
- [x] **Q10. Where the setting lives.** **Proposed:** host setting `tf_gungame_order` = `random` (default, today's play) or `sequential`, read
  once per map load, used whenever the map plays Gun game (chosen directly or drawn by a Random sub game play). Create Server gets a row
  "Weapon order" (Sequential / Random) shown only when Sub game play is Gun game or Random, saved like the other rows. A dedicated server sets
  the cvar in its config. An unknown value plays Random and is logged.
- [x] **Q11. The server list.** **Proposed:** a new server key `sv_tf_gungame_order`; the list shows "Free for all (Gun game, Sequential)" /
  "Team Deathmatch (Gun game, Sequential)"; a Random order keeps today's "(Gun game)".
- [x] **Q12. Notes for the player.** **Proposed:** in Sequential the centre line shows the step: "New weapon: M4A1 (5 / 26)"; Random keeps
  "New weapon: M4A1". The "Sub game play: Gun game" note of a Random match adds the order when it is Sequential. No other new note.
- [x] **Q13. The end-of-match vote.** **Proposed:** no new row (the Play stage already has 15 tiles). A voted Gun game (or a voted Random that
  draws Gun game) plays the host's weapon order. Alternative: a second row (Sequential / Random) under the Gun game tile.
- [x] **Q14. Older clients.** **Proposed:** no update needed to play: the order runs on the server only and the notes are server text. An older
  client just does not show the new Create Server row or the "Sequential" label in the server list. `tf_version.h` unchanged.
- [x] **Q15. Multi-kill in Sequential.** **Proposed:** one step per counting kill (a double kill moves 2 steps, he gets the gun he lands on),
  as the Random multi-kill re-rolls once per kill and keeps the last (G14). The kill that reaches limit - 1 gives the knife stage as today.
- [x] **Q16. Bots.** **Proposed:** bots follow the same rules: they keep their gun on respawn and walk the same Sequential list; no bot tuning.

### Answers (human, 2027-01-01, verbatim)

> "Q1. Correct Q2. Still count Q3. Correct Q4. Correct Q5. Shuffled each map load Q6. New shuffle at each start Q7. Correct Q8. Correct Q9. First
> gun Q15. Correct Q16. Correct Q10. Correct Q11. Show Gun game (Random) Q12. No need (5 / 26) Q13. New row for Sequential or Random, (Random by
> default) Q14. No, must update"

## Decisions (final, 2027-01-01)

"Default" = the proposed default above, accepted. Where the human chose something else the decision says so.

| # | Topic | Decision |
|---|---|---|
| O1 | Kept gun on respawn | Default: the same gun, fully loaded, with fresh spare rounds (the amount a new roll gives, floors included: M4A1 90). |
| O2 | A kill made just before or after dying | Human: "Still count" = the default: every counting kill moves him on (a kill in the same moment as his death, or by his grenade after he died); he gets the next gun (or the knife stage) at his respawn. |
| O3 | Team change, spectator and back | Default: he keeps his gun (Random) or his step (Sequential); R2 of P15cz still wins (joining a team at limit - 1 = knife only; leaving it gives back the kept gun / step). |
| O4 | Reconnect, map change, restart | Default: a reconnect starts over as a new player; a map change starts everybody over and Sequential builds a new list; a match restart on the same map starts everybody over on the same list. |
| O5 | How the Sequential list is built | Human: "Shuffled each map load" = the default: every gun of the pool once (26 today), shuffled at random at each map load, no gun twice in one pass. |
| O6 | More kills than the list is long | Human: "New shuffle at each start" (CHANGED from the default "wrap to the top"): at the end of the list a NEW shuffle of the whole pool starts; its first gun is never the last gun of the pass before (G11 across the join). See R1. |
| O7 | Same list for everyone | Default: yes, one list per map for every human and bot, both teams. |
| O8 | TDM: whose kills move the step | Default: each player's own counting kills; the knife stage still comes for the whole team at the team's limit - 1. |
| O9 | A late joiner in Sequential | Human: "First gun" = the default: he starts at step 1. |
| O10 | Where the setting lives | Default: host setting `tf_gungame_order` = `random` (the default) / `sequential`, read once per map load, used whenever the map plays Gun game (chosen or drawn by Random); the Create Server row "Weapon order" (Sequential / Random) shown when Sub game play is Gun game or Random, saved; a dedicated server sets the cvar; an unknown value plays Random and is logged. |
| O11 | The server list | Human: "Show Gun game (Random)" (CHANGED from the default): the label always names the order, also when it is Random. See R2. |
| O12 | Notes for the player | Human: "No need (5 / 26)" (CHANGED): the centre line stays "New weapon: M4A1" in both orders, no step counter. See R3. |
| O13 | The end-of-match vote | Human: "New row for Sequential or Random, (Random by default)" (CHANGED from the default "no new row"): a new order row (Sequential / Random) for Gun game; a voter with no pick counts Random. See R4-R6. |
| O14 | Older clients | Human: "No, must update" (CHANGED): older clients must update; the minimum client version in `tf_version.h` may be raised for P15dc. See R7. |
| O15 | Multi-kill in Sequential | Default: one step per counting kill (a double kill moves 2 steps); the kill that reaches limit - 1 gives the knife stage. |
| O16 | Bots | Default: bots follow the same rules (keep the gun on respawn, walk the same list); no bot tuning. |

## Product-owner readings of the answers (derived, not new decisions; for the human to confirm with the feature list)

- [ ] **R1 (O6, O7). The next pass is shared.** The list is one endless list for the whole map built pass by pass: the first time any player
  goes past the end of a pass, the server shuffles the next pass once and every player uses that same pass (O7: one sequence for everybody).
  Pass 2's first gun differs from pass 1's last gun. A restart on the same map (O4) starts everybody at step 1 of the same pass 1.
- [ ] **R2 (O11).** The server list shows "Team Deathmatch (Gun game, Random)" / "Team Deathmatch (Gun game, Sequential)" and the same for Free
  for all; a Default match (chosen, or Random drawn to Default) keeps "Team Deathmatch" / "Free for all". The order shown is the one the match
  really plays.
- [ ] **R3 (O12).** The "Sub game play" note of a Random sub game play that draws Gun game names the order: "Sub game play: Gun game
  (Sequential)" / "Sub game play: Gun game (Random)". No other new note.
- [ ] **R4 (O13). Where the order row shows.** Under the kind row of the Team Deathmatch tile and of the Free For All tile (one order row per
  tile, tiles Sequential and Random), shown when the voter's kind is Gun game or Random (a Random kind may draw Gun game); hidden for Default.
  The order is tallied among the voters of the winning tile whose kind is Gun game or Random (a voter with no kind counts Random, so he counts
  too); a voter with no order pick counts Random; most votes wins, a tie is broken at random; no such voter: the host's setting. The voted
  order applies to the voted map only (one-shot, like the kind), and the map after it uses the host's setting. Such a voter counts as voted for
  the early close only after picking an order too (as the kind row). Result text e.g. "Team Deathmatch (Gun game, Sequential)".
- [ ] **R5 (O13). What must change in the vote.** The Play stage holds at most 15 options today (5 game plays + 4 Zombie kinds + 2 x 3
  deathmatch kinds); two order rows of 2 tiles make it **19**, and the kind rows 3 -> up to 5 rows. A voter's Play picks travel packed in one
  byte today (the game play and the kind), so the order pick needs room of its own in the vote message (a new message shape, hence O14). The
  vote self-test checks that pin 15 Play options change to 19. The vote screen with every row shown at once (Zombie kinds, both deathmatch
  kind rows, both order rows) must stay readable at 1600x900 and smaller windows.
- [ ] **R6 (O10, O13).** "(Random by default)" is read as: the host setting and the Create Server row default to Random, and Random is what a
  voter with no order pick counts for. Both agree with O10.
- [ ] **R7 (O14). Which versions.** The build refuses a client older than its minimum, and the minimum may never be above the build's own
  version, so P15dc raises **both** the build version and the minimum client version in `tf_version.h` to the same new value (proposed
  **1.1.0**, from 1.0.0); an older client is refused at connect with the existing version message and must update. The human names the number
  if not 1.1.0.
- [ ] **R8 (O1, O3).** "Kept gun" means the same weapon kind, given new: whatever he did with the old one (it is never dropped in Gun game)
  does not matter. The Random order rolls only on a counting kill, never on a respawn, a team change or a spectator return.
- [ ] **R9 (O9, O4).** In Random order a late joiner or a reconnecting player gets a random gun at his first spawn, as the first spawn of the
  match does today.

## Constraints

Multiplayer only (Gun game is). Windows x64. No engine change. Test tools and dev cvars only in the test build. Evidence short (human: "go
faster": one short match per case, one real-build smoke).

## Handoff

Answered 2027-01-01. The product owner wrote section P15dc of `features.md` (F80-F82) and the task folders 99-101 with their
`description.txt`; the architect designs them (the architect never edits `description.txt`).
