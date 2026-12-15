# Goal: P15bc - cap the shield bots by team size, and let deathmatch bots roam the map

Status: **APPROVED on 2026-12-15** by the main session, which the human authorized to approve the
goal and the feature split. Open questions: **16 of 16 resolved** (Q1-Q3 answered by the human,
Q4 the main session's reading of the human's table, Q5-Q16 decided by the main session, 2026-12-15).
Feature list: `../features.md` (P15bc, F15bc.1-F15bc.2). Task folders: `p15bc1-bot-shield-cap`,
`p15bc2-bot-deathmatch-roaming` (feature split approved by the main session 2026-12-15 on the
human's authorization).
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (this sprint). Numbering: P15bc is
the next free group after P15bb (P15bb.1-.7 are done, PrimeXT tag tf-base-231).

## Request (from the human, verbatim)

> "About the shield, I have tested and my team had 4 people (including me), there were 2 bots
> holding the shield. I want that: 4 - 8 people -> at most one bot holding shield; 8 - 16 -> at most
> 2; 16 - 24 -> at most 3; > 24 -> at most 4. In team death match (I tested in de_dust2_cz), bots
> mostly chose the shortest path to meet each other, I want they separate, run randomly on the map
> because the mission of map is kill opponents. Same to Free for all."

Follow-up answers from the human (relayed by the main session, 2026-12-15): within the cap the count
is random from 0 to the cap (a team may have no shield bot); a team of fewer than 4 people has at
most 1 shield bot, and "I don't want every round has shield holder, the rate of shield holder could
be 30%"; free-for-all and classic apply the table to the total player count on the server.

## Goal

1. **Fewer shield bots, scaled to the team.** P15bb.6 gives every team 1 or 2 shield bots whatever
   its size, so a team of 4 can have 2 shields (half the bots). Replace that with a cap that grows
   with the number of people on the team (humans and bots), with the count drawn at random from 0
   to the cap, so a shield bot is an occasional sight in small games and never dominates a team.
2. **Deathmatch bots spread out over the map.** In team deathmatch, free-for-all and classic the
   only mission is to kill opponents, yet the bots walk the shortest path toward the enemy (they
   meet in the same places every time). Make them split up and roam the whole map at random,
   fighting whoever they meet, so fights happen all over the map, as with human players.

## Facts found in the code today (for the architect's context)

- Shield count (P15bb.6, `TACTICAL_FORCE.md` "Bot shield carriers"): 1 for a roll below 0.5, else 2,
  per team (one server-wide group in classic and free-for-all). Round modes draw it at every round
  start; respawn modes (team deathmatch, classic, free-for-all) draw it once per map and keep it.
  Humans never count and are never picked. The human's report (team of 4, 2 shield bots) is that
  rule working as built.
- Why deathmatch bots head straight for each other: every bot knows every living enemy's position
  (the server note, P15o Q-B12, "bots may know hidden positions", human 2026-12-03). A bot with no
  mission role (every bot in team deathmatch, free-for-all and classic) that is not fighting walks
  to the best entry of its memory every 4 s, and the server note qualifies when the bot has no role,
  so it repeatedly walks toward the nearest enemy (every 2 s for a shield carrier, P15bb.6 D6).
  A random roam pick already exists (P15o phase A: a random waypoint at least 512 u away, weighted
  by personality) but this hunt keeps overriding it. The architect confirms the cause.

## Scope and assumptions

- In: the shield-bot cap (every mode where bots may carry a shield, P15bb.6) and roaming in team
  deathmatch, free-for-all and classic.
- Bots are multiplayer only (human 2026-12-03): the agreed exception to SP/MP parity; single-player
  NPCs and human players do not change.
- Unchanged project rules: on as_ maps only the VIP carries a shield (P15ba.4); on fy_ / aim_ maps
  nobody has a shield (melee-only, P15as.5); the P15bb.6 carrier behaviour, the P15bb.5 spacing and
  the P15bb.7 shield cover keep working.
- Out: the mission modes' movement (bomb defuse, VIP rounds and their P15bb.4 team split), new
  modes or settings for the human, the bots' aim, reaction and target choice, engine changes.

## Open questions

### 1. The shield cap
- [x] **Q1. Within the cap, how many?** **Answer (human):** random from 0 to the cap; a team may
  have no shield bot.
- [x] **Q2. A team of fewer than 4 people.** **Answer (human):** at most 1, and not every round:
  1 shield bot with a 30 % chance, else none.
- [x] **Q3. Modes without teams (free-for-all, classic).** **Answer (human):** the table applies to
  the total player count on the server (all bots form one group, as in P15bb.6).
- [x] **Q4. The overlapping boundaries (4-8, 8-16, 16-24, > 24).** **Resolved reading (main session,
  2026-12-15):** 1-3 people: the 30 % rule; 4-8: at most 1; 9-16: at most 2; 17-24: at most 3;
  25 or more: at most 4.
- [x] **Q5. Who counts as "people".** **Decided by the main session, 2026-12-15:** every human and
  bot on the team (in free-for-all and classic: every human and bot playing on the server); a
  spectator or a player not yet on a team does not count. Dead players count.
- [x] **Q6. What the cap limits.** **Decided by the main session, 2026-12-15:** bot shield carriers
  only (as in P15bb.6); a human holding a shield counts as a person but never uses up the cap. A bot
  that picked a shield up counts as a carrier.
- [x] **Q7. When the count is drawn.** **Decided by the main session, 2026-12-15:** round modes
  (bomb defuse, elimination): at every round start, from the team size at that moment; a join or a
  leave during the round changes nothing until the next round. Respawn modes (team deathmatch,
  free-for-all, classic): at the first bot kit of the map, and redrawn whenever the group's size
  moves into another row of the table (a bot or a human joins, leaves or changes team); within the
  same row the count is kept.
- [x] **Q8. More carriers than the new count** (the team shrank, or a redraw gave a smaller count).
  **Decided by the main session, 2026-12-15:** no shield is taken away from a living bot; no new
  bot takes or picks up a shield until the carriers are below the count.
- [x] **Q9. Picking a shield up from the ground.** **Decided by the main session, 2026-12-15:** the
  same cap; with a count of 0 no bot picks up a shield.
- [x] **Q10. as_ and fy_ / aim_ maps.** **Decided by the main session, 2026-12-15:** unchanged: on
  as_ maps only the VIP has a shield (the cap does not apply to him); on fy_ / aim_ maps no bot has
  a shield.

### 2. Roaming in deathmatch modes
- [x] **Q11. What "separate, run randomly on the map" means.** **Decided by the main session,
  2026-12-15:** a bot that has nothing to fight or check walks to a destination picked at random
  over the whole map, far from where it stands (at least about 13 m away when the map allows); bots
  of a team (every bot, in free-for-all and classic) pick destinations away from each other's
  destinations, so after a spawn they leave in different directions; on arrival it pauses briefly
  and picks another. The destination never depends on where an enemy is that the bot has not seen,
  heard or been hit by (the server-wide knowledge of enemy positions no longer drives its walk in
  these modes).
- [x] **Q12. What interrupts roaming.** **Decided by the main session, 2026-12-15:** seeing an enemy
  (it fights as today), being hit (it answers as P15bb.2), hearing a shot or footsteps or getting a
  teammate's report (it may go to check, as today). After the fight or the check it roams again
  with a new random destination.
- [x] **Q13. Which modes.** **Decided by the main session, 2026-12-15:** team deathmatch,
  free-for-all and classic. Not bomb defuse, VIP rounds or elimination (cs_ / fy_ / aim_ team
  rounds): they keep today's movement and the P15bb.4 split. Confirmed by the main session
  2026-12-15: the human named only team deathmatch and free-for-all, so elimination stays out (a
  possible follow-up).
- [x] **Q14. Difficulty and personality.** **Decided by the main session, 2026-12-15:** difficulty
  does not change roaming; personality keeps today's roam weighting (a rusher prefers goal places
  and pauses less, a careful bot prefers camp places and pauses longer).
- [x] **Q15. Spacing, shield cover and shield carriers.** **Decided by the main session,
  2026-12-15:** a shield carrier roams like any bot (in these modes "leading the push" means it
  roams and answers news first); a shield follower (P15bb.7) stays with its holder instead of
  roaming; the P15bb.5 spacing is unchanged (it only applies near a fight).
- [x] **Q16. A map with no waypoints.** **Decided by the main session, 2026-12-15:** behaviour as
  today (the bot holds); no roaming is possible.

### P15bc.2 evidence thresholds: human decision (2026-12-15)
Measured on de_dust2_cz, 3 matches of 8 min per configuration (see `../p15bc2-bot-deathmatch-roaming/implementation-plan.md`, "Implementation result"). **Accepted by the human
2026-12-15:** cells-per-bot-min (the 1.3x target of `architecture-design.md` 5.4; measured 0.93x in team deathmatch and 0.94x in free-for-all: roaming bots pause on arrival, the baseline
hunters run straight lines, so the cells crossed per minute do not rise; the distinct places visited do: 1.95x) and the free-for-all contact-cells (1.3x target, measured 1.16x:
free-for-all first contacts were already spread over the map). The stuck criterion stays; a stuck fix was added (drop a roam destination after 3 stuck re-plans or 8 s without progress).
