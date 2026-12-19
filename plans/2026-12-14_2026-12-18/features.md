# Features - sprint 2026-12-14 to 2026-12-18

## P15ba - VIP assassination on as_ maps

Goal: `p15ba-vip-assassination/goal.md` (approved by the human 2026-12-13, 16 of 16 questions
resolved; Q7 changed: the VIP is picked at random). Task folders: `p15ba1-...` to `p15ba6-...`.
Status: **feature split APPROVED by the human on 2026-12-13**, including both added assumptions
(VIP leaving mid-round = Rebel win; the weapon ban is multiplayer only).

Shared terms: **as_ map** = a map whose name starts with `as_` (any letter case). **VIP round** = a
multiplayer team round on an as_ map. **VIP rules** apply only to VIP rounds: in single-player an
as_ map plays as a normal SP map with NPCs and none of the rules below (Q11; the weapon ban is a
VIP rule too, so it does not apply in SP either).

### F15ba.1 - as_oilrig and VIP assets on a dev install (Must)
As a player, I want Condition Zero's as_oilrig, the VIP model and the as_oilrig bot waypoints on my
install so that I can play VIP rounds with bots.
- Given a dev install, when `import-dev-assets` runs, then `as_oilrig` (map and its companion
  files), the CZ VIP player model and the SyPB waypoint for as_oilrig are installed; none of them is
  committed to any repository.
- Given the CZ install or the waypoint download is missing, when the import runs, then it reports
  which asset is missing and the rest of the import still completes.
- Given the imported map, when a multiplayer game starts on as_oilrig, then it loads with no crash
  and is judged playable from screenshots (spawns for both teams, escape zone present); CZ-only data
  the game does not support is ignored.
- Given as_oilrig, when the server starts it, then the map is no longer reported as a missing mode.
- Edge: missing textures or models found on the map become a separate follow-up task (not blocking).

### F15ba.2 - VIP rounds: VIP pick, escape and win rules (Must)
As a Special Force player, I want one of us chosen as the VIP each round and the round decided by
his fate so that as_ maps play like CS VIP assassination.
- Given a VIP round starts with at least one Special Force player, then exactly one Special Force
  player, picked at random (humans and bots alike), is the VIP for that round and wears the VIP
  model.
- Given Special Force is empty at round start, then there is no VIP and the round plays as team
  elimination; a VIP is picked at the next round start once Special Force has a player.
- Given the VIP dies (any cause, including suicide or falling), then the round ends at once and the
  Rebels win.
- Given the VIP enters the map's VIP escape zone alive, then the round ends at once and Special
  Force wins; any other player in the zone has no effect.
- Given every Rebel is dead, then Special Force wins at once, even if the VIP has not escaped.
- Given the round timer runs out with the VIP alive and not escaped, then the Rebels win.
- Given the VIP is the last Special Force player alive, then the round continues (no early end).
- Given the VIP disconnects or changes team mid-round, then the round ends as if the VIP died
  (Rebels win). *(Assumption: equivalent to Q6/Q4 defaults; the architect flags it if it conflicts.)*
- Given single-player on an as_ map, then no VIP is picked and no VIP rule applies.

### F15ba.3 - VIP equipment and restrictions (Must)
As the VIP, I want a fixed protective kit and no way to change it so that the round is balanced.
- Given a player becomes the VIP, then he spawns with exactly: ballistic shield, Desert Eagle with
  full spare ammo, 1 explosive grenade (M61), 1 flashbang, the knife and 200 armour; his own loadout
  profile is ignored for that round.
- Given the VIP, then his armour can be 200 (the 100 cap is raised for the VIP only); every other
  player keeps the 100 cap.
- Given the VIP, then he cannot open or change his loadout (menu and quick keys refused for the
  round), but he can switch in hand between shield + Desert Eagle (held together), the explosive
  grenade, the flashbang and the knife.
- Given the VIP, then he cannot drop any weapon and cannot pick up any weapon or item from the
  ground or an armoury.
- Given the VIP throws his grenades, then he does not get more during the round.
- Given the next round picks another VIP, then the former VIP spawns with his normal loadout and
  normal limits.

### F15ba.4 - Weapon ban on as_ maps (Must)
As a player on an as_ map, I want shields, explosive grenades and sniper rifles out of the game so
that the round is about escorting and hunting the VIP.
- Banned on VIP rounds, for everyone except the VIP: every shield, every explosive grenade, and the
  sniper rifles AWP, Scout, Dragunov and AR-10 (AUG A1 and SG552 stay allowed).
- Given a non-VIP player's loadout holds a banned weapon, when he spawns, then he spawns without it
  (the slot stays empty, no replacement) and keeps the rest of his loadout.
- Given a banned weapon on the ground or in an armoury, then a non-VIP player cannot pick it up.
- Given the loadout menu during a VIP round, then banned weapons are shown as unavailable and cannot
  be chosen for this map.
- Given a non-as_ map, then nothing is banned (behaviour unchanged).
- Edge: the VIP's own shield and M61 are not affected; a flashbang is not an explosive grenade.

### F15ba.5 - VIP feedback on HUD and scoreboard (Should)
As any player, I want to know who the VIP is and how the round ended.
- Given a VIP round starts, then every player sees a message naming the VIP.
- Given the scoreboard, then the current VIP has a VIP marker.
- Given the round ends, then every player sees "The VIP has escaped", "The VIP has been
  assassinated", or the existing team-wiped / time-out message.
- No radar marker for the VIP (out of scope; anti-wallhack culling unchanged).

### F15ba.6 - Bots play VIP rounds (Should)
As a player on a bot server, I want bots to play the VIP objective.
- Given as_oilrig with its imported waypoint, then bots move around the map.
- Given a bot is the VIP, then it heads along the waypoint route to the escape zone.
- Given Special Force bots, then they escort the VIP or move toward the escape zone.
- Given Rebel bots, then they hunt and fight as in team rounds, preferring the VIP as a target.
- Given bots, then they follow F15ba.3 and F15ba.4 (a bot VIP gets the VIP kit; other bots never
  carry or pick up banned weapons).
- Edge: without the waypoint file, bots still join and fight but may not reach objectives; this is
  reported in the log, not a crash.

### Out of scope / assumptions
Other as_ maps than as_oilrig, CS money/buy menu, VIP voice lines, a VIP radar marker, smarter bot
tactics, engine changes. Bots stay multiplayer only.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15ba1-as-oilrig-import | F15ba.1 | Must | none | done (hl #244, PrimeXT #213, tf-base-212) |
| 2 | p15ba2-vip-rounds | F15ba.2 | Must | 1 | done (hl #245, PrimeXT #214, tf-base-213) |
| 3 | p15ba3-vip-equipment | F15ba.3 | Must | 2 | done (hl #246, PrimeXT #215, tf-base-214) |
| 4 | p15ba4-as-weapon-ban | F15ba.4 | Must | 2, 3 | done (hl #248, PrimeXT #217, tf-base-216) |
| 5 | p15ba5-vip-hud | F15ba.5 | Should | 2 | done (hl #247, PrimeXT #216, tf-base-215) |
| 6 | p15ba6-vip-bots | F15ba.6 | Should | 1, 2, 3, 4 | done (hl #249, PrimeXT #218, tf-base-217) |
| 7 | p15ba7-hud-armour | (human request 2026-12-13, no feature row) | Should | 3 | done (PrimeXT #219, tf-base-218; hl PR number in the PR) |
| 8 | p15ba9-bot-blindness | F15ba.9 (split from p15ba8, human 2026-12-13) | Should | P15ag, 6 | done (PrimeXT #220, tf-base-219; hl PR number in the PR) |
| 9 | p15ba10-bot-grenades | F15ba.10 (split from p15ba8, human 2026-12-13) | Should | P15ba.9, P15ac, P15ag | done (PrimeXT #221, tf-base-220; hl PR number in the PR) |
| 10 | p15ba8-bot-shield-tactics | F15ba.8 | Should | P15ba.9, P15ba.10, 3, 4, 6 | done (hl #254, PrimeXT #222, tf-base-221) |
| 11 | p15ba11-bot-grenade-tuning | (human request 2026-12-13, "Allow to tune"; tunes F15ba.10) | Should | P15ba.10, P15ba.8 | done (hl #255, PrimeXT #223, tf-base-222) |
Tasks 3 and 5 can run in parallel after 2.

### Open questions
None. Both assumptions (VIP disconnecting or changing team mid-round ends the round as a Rebel win;
the weapon ban is multiplayer only) were approved by the human on 2026-12-13.

## P15bb - bots aim better, answer fire fast, split across targets and use the shield

Goal: `p15bb-bot-aim-reaction-shields/goal.md` (approved by the human 2026-12-14, 23 of 23 questions
resolved; Q16 "the VIP first" confirmed). Task folders: `p15bb1-...` to
`p15bb7-...`. Status: **feature split approved by the human 2026-12-14** (task 4 redefined the same day).

Shared terms: **bot** = a Tactical Force multiplayer bot (P15o); bots are multiplayer only, the agreed
exception to SP/MP parity, and single-player NPCs do not change. **Difficulty** 0 easy, 1 normal,
2 hard, 3 expert. **Gun target** = an enemy in view that the bot's current gun can hurt (not hidden
behind a shield with nothing exposed, P15ba.8). **Team tactics** = spacing and shield cover: hard and
expert bots only (Q20); the mission team split (F15bb.4) applies at every difficulty. Every feature keeps the project rules: the weapon's spread
and the sustained-fire accuracy rule still apply, the as_ ban (P15ba.4) and the fy_ / aim_
melee-only rule (P15as.5) still hold, and a bot never fires with a teammate in its line of fire.

### F15bb.1 - Bots shoot the enemy they can hurt; no needless grenade (Bug B1 and request 4) (Must)
As a player, I want a bot to shoot an enemy its gun can hurt instead of switching to a grenade
because of a shield holder, so that fights with a shield on the field play sensibly.
- Given a bot sees a shield holder and another enemy without a shield, then it attacks the one
  without a shield, unless the shield holder is very close, is the only enemy shooting at it, or
  the bot's gun hurts him through the shield (Q15).
- Given a gun target in view, then the bot never switches to a grenade or stops shooting because
  another enemy holds a shield.
- Given a teammate holds a shield, then the bot never applies its vs-shield tactic to him.
- Given a gun target in plain view at gun range, then the bot keeps shooting; it may use a grenade
  instead only when 2 or more enemies are bunched together or the enemy is behind cover (Q18).
- Given the human's scene (a human holding a shield, a friendly bot beside him, an enemy bot), then
  the two bots shoot each other with guns.
- Given an as_ map, the VIP holding his shield and a Rebel bot sees the VIP and an escort without a
  shield, then it attacks the VIP first (Q16, confirmed by the human 2026-12-14).
- Edge: only shield holders in view: P15ba.8 tactics as today. The friendly bot's grenade switch has
  no known cause: the architect investigates and names it.

### F15bb.2 - Bots answer an attack fast, also from behind (Must)
As a player, I want a bot I shoot to turn and fire back quickly, so that attacking from behind is not
a free kill on hard and expert.
- Given a bot is hit by an enemy's shot, then its first aimed shot back comes within 0.5 s of the
  first hit on hard and expert, 0.8 s on normal, 1.2 s on easy, when the attacker is in its line of
  sight after it turns.
- Given the attacker is behind or beside the bot (outside its view), then the bot turns toward where
  the shot came from (it does not only remember the position), and fights if it then sees him.
- Given the attacker stays hidden after the bot turns, then the bot takes cover and fires no blind
  shots.
- Given a bot on a mission (bomb carrier, defuser, VIP, escort), then it also shoots back, then
  resumes its task.
- Given damage with no shooter (a fall, world damage), then the bot does not turn.
- Given the bot reacts, then its first shots back start at its low accuracy and rise as today.
- Edge: a flashbanged bot keeps its P15ba.9 blind behaviour; hit by several attackers, it turns to
  one it can fight.

### F15bb.3 - Bot accuracy by difficulty (Must)
As a player, I want a bot's accuracy to match its difficulty, so that hard and expert bots are a real
threat and easy bots are not.
- Given a bot fires an aimed gun shot, then its accuracy reads as the share of aimed shots that land
  on the target's body at normal fighting range, before the weapon's spread and the sustained-fire
  drop.
- Given its difficulty, then the accuracy rises from the low to the high value while it stays on a
  target: easy 40-60 %, normal 60-70 %, hard 70-85 %, expert 85-90 %.
- Given an expert bot with the AWP or the Scout (bolt-action), then its accuracy goes from 85 to
  100 %; every other gun (AR-10 and Dragunov included) is capped at 90 %.
- Given any gun (pistol, shotgun, SMG, rifle, sniper), then the same table applies; a shotgun pull is
  one aimed shot.
- Given knife attacks, grenade throws, the headshot share or tap-fire, then they are unchanged.
- Given single-player NPCs, then their aim is unchanged.
- Edge: a self-test measures the hit share per difficulty at normal range on a still target.

### F15bb.4 - Bots split the team across bomb sites and escape zones (Should)
Changed by the human on 2026-12-14 (Q19): "split up" means the mission-level split below; the
earlier reading (spread fire over enemies, flank one enemy) is withdrawn.
As a player, I want the bot team to decide each round whether to stack on one bomb site or escape
zone or split across them, learning from past rounds, so that a map with several targets is played
like a team that remembers where it lost.
- Given a de_ map with 2 or more bomb sites, then each round the defending bots (CT) decide whether
  to guard one site with most of the team or split across the sites, and the attacking bots (T)
  decide which site to attack (all together or split).
- Given an as_ map with 2 or more escape zones, then each round the Rebel bots decide whether to
  guard one zone or split across the zones.
- Given past rounds on this map, then the decision uses per-map experience in the style of SyPB's
  experience tables (deaths, plants, defuses, VIP escapes and kills at each site / zone), so the
  bots shift toward the targets where their team lost.
- Given a map with a single bomb site or escape zone, then the bots behave as today.
- Given a new map, then experience starts empty and the first rounds use an even split.
- Edge: too few bots to split (1 bot): it picks one target; the bomb carrier and VIP roles and the
  P15ba VIP behaviour keep working.
- Assumptions (approved with the change 2026-12-14): experience is per map, kept in memory and reset
  on map change (not saved to disk); every difficulty uses it (team strategy, not a team tactic of
  Q20); SyPB (CCNHsK-Dev, GPL-3.0, 4c364fb) is a reference, any ported part is credited.

### F15bb.5 - Hard and expert bots keep apart in a fight (Should)
As a player, I want bots not to bunch up, so that one grenade cannot take out several of them.
- Given a fight, or an enemy known nearby, then hard and expert bots of a team keep about 4 m from
  each other.
- Given a narrow passage or doorway, then the spacing relaxes so the bots can pass.
- Given no fight and no known enemy nearby, then no spacing rule applies.
- Given a bot following a shield holder (F15bb.7), then it is the one exception.
- Edge: bots never block each other or get stuck while spacing; easy and normal unchanged.

### F15bb.6 - Bots carry and use the ballistic shield (Should)
As a player, I want some bots to carry a shield in normal modes, so that they use the same equipment
as human players.
- Given team rounds, then at each round start each team gets 1 or 2 shield bots (drawn at random),
  picked at random among its bots; given classic, the count is drawn at map start and a bot that
  spawns while its team has fewer living shield carriers than the count takes the shield.
- Given an as_ map, then only the VIP carries a shield (P15ba.4 ban unchanged); given an fy_ or aim_
  map, then no bot has a shield (melee-only).
- Given a shield bot, then it raises the shield while moving, lowers it to shoot with its pistol, and
  leads the push toward the objective or the enemy (like the bot VIP).
- Given a shield on the ground, a bot with a free Primary slot and its team under its count, then the
  bot may pick it up (never on as_ maps).
- Edge: any difficulty may carry one; human players do not count toward the bots' number.

### F15bb.7 - Shield cover: a teammate follows the shield holder (Should)
As a player, I want a bot to use a teammate's shield as cover, so that a shield push is a team move.
- Given a shield holder (bot or human) and a hard or expert bot teammate nearby, then one bot
  follows close behind him and fires past him, never through him.
- Given the holder dies, then the follower fights normally.
- Given a holder already has a follower, then no second bot follows him (spacing, F15bb.5).
- Edge: as_ maps: the VIP's escort may follow the VIP's shield; easy and normal bots do not follow.

### Out of scope / assumptions
Single-player NPC changes, new weapons or shields, new difficulty levels, a bot buy menu, engine
changes. Evidence runs are test-build multiplayer runs (with `TF_LOADOUT_DIR` set), plus a real-build
smoke run per PR.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bb1-bot-target-hurtable-enemy | F15bb.1 (Bug B1, request 4) | Must | P15ba.8, P15ba.10 | done (hl #257, PrimeXT #224, tf-base-223) |
| 2 | p15bb2-bot-fast-hit-reaction | F15bb.2 | Must | none | done (hl #260, PrimeXT #226, tf-base-225) |
| 3 | p15bb3-bot-accuracy-by-difficulty | F15bb.3 | Must | none | done (PrimeXT #227, tf-base-226; P15bb.3a burst control PrimeXT #228, tf-base-227) |
| 4 | p15bb4-bot-mission-team-split | F15bb.4 (changed by the human 2026-12-14) | Should | P15ba.2, P15ba.6 (VIP), P15o phase C (bomb defuse) | done (PrimeXT #229, tf-base-228) |
| 5 | p15bb5-bot-team-spacing | F15bb.5 | Should | none | done (PrimeXT #230, tf-base-230) |
| 6 | p15bb6-bot-shield-carriers | F15bb.6 | Should | 1 | done (PrimeXT #231, tf-base-229) |
| 7 | p15bb7-bot-shield-cover | F15bb.7 | Should | 5, 6 | done (PrimeXT #232, tf-base-231) |
Tasks 2, 3, 4 and 5 can run in parallel. The target preference (request 4) moved into task 1 because
Bug B1's acceptance needs it; the mission team split stays at position 4 (Q17 order otherwise kept).

### Open questions
Q16 (VIP vs an escort without a shield): "the VIP first", confirmed by the human 2026-12-14
(none open).

## P15bc - shield bots capped by team size; deathmatch bots roam the map

Goal: `p15bc-bot-shield-cap-and-roaming/goal.md` (approved by the main session 2026-12-15 on the
human's authorization, 16 of 16 questions resolved). Task folders:
`p15bc1-bot-shield-cap`, `p15bc2-bot-deathmatch-roaming`. Status: **feature split approved by the
main session 2026-12-15** (on the human's authorization; elimination stays out of roaming).

Shared terms: **bot** = a Tactical Force multiplayer bot (P15o); bots are multiplayer only, the
agreed exception to SP/MP parity, and single-player NPCs and human players do not change.
**People** = every human and bot on the team (in free-for-all and classic: every human and bot
playing on the server); spectators and players not yet on a team do not count. **Respawn modes** =
team deathmatch, free-for-all, classic; **round modes** = bomb defuse, elimination (VIP rounds
never have shield bots). Every feature keeps the project rules: the as_ ban (P15ba.4, only the VIP
has a shield) and the fy_ / aim_ melee-only rule (P15as.5) still hold.

### F15bc.1 - The number of shield bots follows the team size (Must)
As a player, I want only a few bots to carry a shield, more on a big team and sometimes none, so
that a small team is not half shields.
- Given a team (or, in free-for-all and classic, the whole server) of 1-3 people, then it has 1
  shield bot with a 30 % chance, else none.
- Given 4-8 people, then the count is drawn at random from 0 to 1; 9-16 people: 0 to 2; 17-24:
  0 to 3; 25 or more: 0 to 4 (every whole number in the range equally likely).
- Given the human's case (a team of 4 people, 1 of them human), then at most 1 bot of it carries a
  shield, in every round.
- Given round modes, then the count is drawn per team at every round start from the people on the
  team at that moment; a join or leave during the round changes nothing until the next round.
- Given respawn modes, then the count is drawn at the first bot kit of the map and redrawn when the
  group's size moves into another row of the table; within the same row it is kept.
- Given the count, then bot carriers (handed out at the round start or spawn, or picked up from the
  ground) never exceed it: a bot takes or picks up a shield only while the group's living bot
  carriers are fewer than the count; a count of 0 means no bot takes or picks up one.
- Given more living bot carriers than a new, smaller count, then nobody loses a shield; no new bot
  gets one until the carriers are below the count.
- Given a human holding a shield, then he counts as a person but does not use up the bots' count.
- Given an as_ map, then only the VIP has a shield (outside the count); given an fy_ or aim_ map,
  then no bot has a shield.
- Edge: a group with fewer eligible bots than the count gives a shield to every eligible bot; the
  count log line shows the people count, the row and the drawn count; self-tests cover every row
  and boundary (3/4, 8/9, 16/17, 24/25), the 30 % rate over many draws, the redraw on a row change
  and the pick-up cap.

### F15bc.2 - Bots roam the map in team deathmatch, free-for-all and classic (Must)
As a player, I want the bots of a deathmatch to split up and roam the map, so that fights happen
all over the map instead of on the shortest path between the teams.
- Given a respawn mode and a bot with nothing to fight or check, then it walks to a destination
  picked at random over the whole map, at least about 13 m (512 u) from where it stands when the
  map allows, pauses briefly on arrival (by personality, as today) and picks another.
- Given two bots of a team (any two bots in free-for-all and classic), then they pick destinations
  away from each other's destinations when another choice exists, so bots leaving the same spawn
  head in different directions.
- Given an enemy the bot has not seen, heard or been hit by, then his position never chooses the
  bot's destination or route (the server-wide knowledge of enemy positions does not drive its walk
  in these modes).
- Given the bot sees an enemy, then it fights as today; hit, it answers as P15bb.2; hearing a shot
  or footsteps, or a teammate's report, it may go and check as today; afterwards it roams again with
  a new random destination.
- Given a shield carrier (P15bb.6), then it roams like any bot; given a shield follower (P15bb.7),
  then it stays with its holder; the P15bb.5 spacing is unchanged.
- Given bomb defuse, VIP rounds or elimination, then the bots move as today (P15bb.4 split kept).
- Given any difficulty, then roaming is the same; personality keeps today's roam weighting.
- Edge: a map without waypoints: the bot holds as today. Evidence on de_dust2_cz team deathmatch
  and a free-for-all run (test build, `TF_LOADOUT_DIR` set) compared with today's baseline: the
  bots visit clearly more distinct places of the map, first contacts are spread over the map rather
  than on the line between the spawns, and fights still happen (kills per minute not below half the
  baseline). Self-tests cover the destination pick (distance, spread between bots, independence
  from unseen enemy positions).

### Out of scope / assumptions
Single-player NPC changes, the mission modes' movement, the bots' aim, reaction and target choice,
new human-facing settings, engine changes. Evidence runs are test-build multiplayer runs (with
`TF_LOADOUT_DIR` set), plus a real-build smoke run per PR.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bc1-bot-shield-cap | F15bc.1 | Must | P15bb.6 | done (PrimeXT #233, tf-base-232) |
| 2 | p15bc2-bot-deathmatch-roaming | F15bc.2 | Must | P15bb.5, P15bb.7 | done (PrimeXT #234, tf-base-233) |
Tasks 1 and 2 are independent and can run in parallel.

### Open questions
None open. Elimination (cs_ / fy_ / aim_ team rounds) stays out of roaming (Q13; confirmed
2026-12-15: the human named only team deathmatch and free-for-all); a possible follow-up.

#### F15bc.2 evidence thresholds: human decision (2026-12-15)
Measured on de_dust2_cz, 3 matches of 8 min per configuration (see `p15bc2-bot-deathmatch-roaming/implementation-plan.md`, "Implementation result"). **Accepted by the human
2026-12-15:** cells-per-bot-min (the 1.3x target of `architecture-design.md` 5.4; measured 0.93x in team deathmatch and 0.94x in free-for-all: roaming bots pause on arrival, the baseline
hunters run straight lines, so the cells crossed per minute do not rise; the distinct places visited do: 1.95x) and the free-for-all contact-cells (1.3x target, measured 1.16x:
free-for-all first contacts were already spread over the map). The stuck criterion stays; a stuck fix was added (drop a roam destination after 3 stuck re-plans or 8 s without progress).

## P15bd - dropped weapons never exhaust the server's edicts

Goal: `p15bd-dropped-weapon-cleanup/goal.md` (approved by the main session 2026-12-15 on the human's
authorization, 12 of 12 questions resolved, all decided by the main session). Task folder:
`p15bd1-dropped-weapon-cleanup`. Bug found in P15bc.2: a classic deathmatch (de_dust2_cz, 8 bots)
dies with `Host_Error: SV_AllocEdict: no free edicts (max is 2048)` because dropped weapons pile up;
the legacy bot movement crashes too, so the bug predates P15bc.

Shared terms: **dropped item** = a weapon, grenade or ammunition lying on the ground that a player, a
bot or an NPC dropped (G drop, death drop, give-replace, NPC death drop); a map-placed item is not one
until someone picks it up and drops it again. **Respawn modes** = team deathmatch, free-for-all,
classic; **round modes** = bomb defuse, elimination, VIP rounds.

### F15bd.1 - Dropped items are bounded; a long match never runs out of edicts (Must)
As a player or a server host, I want a long match to keep running however many weapons are dropped,
so that the server never drops everyone back to the menu.
- Given team deathmatch or free-for-all, then a dropped item still disappears after 15 s; given
  classic or a round mode, then after `tf_weapon_staytime` (default 300 s; 0 = never) as today.
- Given 128 dropped items in the world (any mode, SP and MP), when another item is dropped, then the
  oldest dropped item (by its latest drop time) is removed, so never more than 128 lie in the world.
- Given the free edicts fall below about 10 % of the limit for any reason, then the oldest dropped
  items are removed until the margin is back, with a log line; in the long-run evidence this
  backstop never fires.
- Given single-player, then dropped items never expire (unchanged) but the cap and the backstop
  apply.
- Given a weapon in anyone's inventory, a map-placed armoury item or weapon not yet picked up, the
  C4 (dropped or planted), the VIP's equipment or a live thrown grenade, then it is never removed by
  this rule.
- Given an item removed by expiry, cap or backstop, then it simply disappears and a log line names it
  and the reason; an item picked up in the same moment is picked up or removed, never both, never
  duplicated, never a crash.
- Given the classic overflow, then the root cause (too many items within the stay time, items the
  expiry does not free, or another leak) is found and stated; every other source of entities that
  grows during a long match (bodies, gibs, grenades and their effects, shields, bot helpers, kit
  entities, anything the measurement shows) is audited and each leak fixed or recorded as a
  follow-up with its growth rate.
- Edge: the engine limit (`max_edicts 2048`) is unchanged; no new human-facing setting. Self-tests
  cover the cap order (oldest first, re-drop resets the age), the never-removed list, the SP/MP
  rule, and the pickup/removal race. Evidence (test build, `TF_LOADOUT_DIR` set): a 30-minute
  classic match on de_dust2_cz with 8 bots logging the edicts in use at least once a minute, no
  `Host_Error`, the count never above 1024 and the highest count of the last 20 minutes at most 10 %
  above that of the first 10 minutes; 15-minute team deathmatch and free-for-all runs; a bomb-defuse
  run of several rounds; a stress run dropping far more than 128 items; SP runs with more than 128
  drops and with another weapon carried while dropping; a real-build smoke run.

### Out of scope / assumptions
Raising the engine edict limit, engine changes, new settings, changes to what or how a player drops
(P11d, P12m, P15t), the bots' behaviour, the stay-time values.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bd1-dropped-weapon-cleanup | F15bd.1 | Must | P11d, P15s2 (done) | done (PrimeXT #235 and #236, tf-base-234 and tf-base-235) |

### Open questions
None open (all 12 decided by the main session 2026-12-15; see the goal).

## P15be - the end of a match never crashes the client

Goal: `p15be-intermission-crash/goal.md` (approved by the main session 2026-12-15 on the human's
authorization, 8 of 8 questions resolved). Task folder: `p15be1-intermission-view-crash`. Bug seen
once in the P15bd.1 evidence run `ffa15` (free-for-all, de_dust2_cz, bots, test build): when the kill
limit ended the match and the intermission began, the client crashed (access violation in
`V_CalcIntermisionRefdef`, `client/r_view.cpp:684`). de_dust2_cz has no intermission spot, so the
likely cause is the fallback or a spot pointer kept from an earlier intermission or map; the
architect confirms it.

Shared terms: **intermission** = the pause after a match (or a single-player level change) during
which the scoreboard shows and the view is fixed; **intermission spot** = a place the map maker set
for that view (`info_intermission`).

### F15be.1 - The intermission view is always valid; a match end never crashes (Must)
As a player, I want the end of a match to show the intermission and go on to the next match, so that
the game never crashes when a match is won.
- Given a map with one or more intermission spots, when an intermission begins, then the view goes to
  one of them, chosen at random (each equally likely, never an invalid one), looking the way the spot
  looks.
- Given a map with no intermission spot (or a spot that cannot be read), when an intermission begins,
  then the view stays at the player's own position and angles at that moment (idle sway, weapon
  hidden); if even the player cannot be read, the view keeps the previous frame; never a crash.
- Given a second intermission (the next match on the same map, a new map, a reconnect), then the spot
  is chosen afresh and never reused from an earlier intermission or map; within one intermission the
  view does not jump.
- Given a map with intermission spots, then the spots reach the client (invisible, the anti-wallhack
  culling P13q intact), unless the architect finds that a large change, in which case it is recorded
  as a follow-up and the fallback above holds.
- Given any match end (free-for-all, team deathmatch, classic on the kill limit and on the time
  limit, a round mode at its map end), then neither the client nor the server crashes at the start,
  during or at the end of the intermission, including the map change after it; any other crash cause
  the architect finds at intermission is fixed or recorded as a follow-up.
- Edge: maps with 0, 1 and several (more than 16 too) spots; two intermissions and map changes in a
  row in one client session. Self-test (test build): the spot choice as a pure function (0 spots ->
  player view, 1 -> it, n -> always one of them, every one reached over many draws, never out of
  range, never NULL; a new intermission chooses again). Evidence (test build, `TF_LOADOUT_DIR` set):
  at least 5 consecutive match ends with bots, each through the intermission and the map change, with
  an intermission followed by a map change twice in a row; a log line per intermission naming the
  spot or "player view"; screenshots of the view on a map with spots and one without; a single-player
  level-change intermission only if a stock map in the dev install has one (else stated as skipped);
  a real-build smoke run.

### Out of scope / assumptions
Engine changes, a new intermission screen or scoreboard, the match limits, the intermission length
(`mp_chattime`), the map-change rules, the server's death-camera spot unless found involved.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15be1-intermission-view-crash | F15be.1 | Must | none (P15bd.1 done) | done (PrimeXT #243, tf-base-242) |

### Open questions
None open (all 8 decided by the main session 2026-12-15; see the goal).

## P15bf - the UMP-45 (Counter-Strike 1.6 spread and damage)

Goal: `p15bf-ump45/goal.md` (approved by the main session 2026-12-15 on the human's authorization, 12 of
12 questions resolved, every recommendation accepted). Task folder: `p15bf1-ump45`. The human's request
(2026-12-15): "I have D:\big-projects\tactical-force\skins\build_ump45, create UMP-45 (based on CS 1.6
spread and damage), sound could be found at: C:\Users\Techbank Software\Downloads\acogump\sound". The
human's models already hold every sequence the rules require (v_: the named 11-animation set; p_: idle,
idle_empty); no model gap.

### F15bf.1 - The UMP-45 sub-machine gun (Must)
As a player, I want to choose and fight with a UMP-45 that shoots like the Counter-Strike 1.6 UMP45, so
that I have a hard-hitting .45 sub-machine gun in my loadout.
- Given a UMP-45 in hand, when I fire, then each hit does the CS UMP45 damage (30, range modifier 0.82,
  distance 8192) with the CS UMP45 spread (0.04 x accuracy on the ground, 0.24 x accuracy in the air,
  accuracy shotsFired^2 / 210 + 0.5 capped at 1.0) and the CS UMP45 recoil (air, moving, ducking and
  standing tables), 0.1 s between rounds in Full-Auto; the values are verified against the pinned
  ReGameDLL source and cited.
- Given Full-Auto (the mode it is born in, and the mode of an armoury UMP-45), when I press T, then it
  switches to Semi, and T again back to Full-Auto; one pull in Semi fires one round.
- Given a 25-round magazine with at least one round left, when I reload, then it holds 25 + 1; from
  empty, 25. Rounds come from the shared .45 ACP reserve (carry limit 100, with the HK USP and the
  MAC-10); a new UMP-45 brings 25 loaded + 75 reserve.
- Given sustained fire, then it loses accuracy with the defaults (1 % per round, min 70 %, stable 1.5 s,
  1.2 s crouched); it has no rate-of-fire range.
- Given it is carried, then the player's speed drops by its real weight (3.0 kg) through the real-life
  speed rules, never a CS speed.
- Given the human's v_ model, then all 11 named animations play (draw_initial the first time, draw,
  draw_empty, shoot, shoot_empty, reload, reload_empty, idle, idle_empty, holster, holster_empty) and
  the view tilts by its target_view bone; the model's reload and bolt sounds play, the fire sound is the
  download's UMP-45 shot, an empty pull clicks.
- Given the loadout menu, then the UMP-45 can be chosen in the Primary slot and is given at spawn from
  it; it is dropped, picked up and carried on the back like every primary, and lies on the ground with
  its p_ model; the back and ground placement is tuned by eye and approved from screenshots.
- Given a map's armoury item 23 (or a `weapon_ump45` placed or given by game_player_equip), then it
  gives the UMP-45; the FGD lists item 23 and the "Give UMP-45 [TF]" key.
- Given a multiplayer match, then bots of the sub-machine gunner class can carry and use it.
- Given single-player and multiplayer, then everything above behaves the same, including dropping it
  while a secondary is carried (the secondary is selected).
- Edge: on fy_ / aim_ maps it is not given at spawn (melee only) but can be picked up; picking it up
  while another primary is carried follows the slot rule; it is not on the as_ ban list; a Full-Auto
  burst that empties the magazine ends with shoot_empty and one dry click on the next press; a missing
  sound file only prints a warning. Evidence (test build, `TF_LOADOUT_DIR` set): self-tests green; SP
  and MP runs showing the animations, both modes, a 25 + 1 and a 25 reload, holster, drop and pick-up,
  armoury item 23; back and ground screenshots compared with the MP5's; a bot using it; a real-build
  smoke run.

### Out of scope / assumptions
The ACOG and any sight, suppressor or attachment; NPCs carrying the UMP-45; editing or recompiling the
human's models; the unused download sounds (ump45_boltback, boltpull, boltrelease); wall penetration; a
fire-mode switch sound.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bf1-ump45 | F15bf.1 | Must | P15aw, P15ay.2, P15az.5 (done) | done (PrimeXT #241, tf-base-240) |

### Open questions
None open (all 12 decided by the main session 2026-12-15; see the goal).

## P15bg - Loadouts on the Multiplayer screen; Customize with a Crosshair section

The human's direct request to the architect (2026-12-15; first numbered P15be, renumbered because P15be and P15bf were taken on main meanwhile), implemented by the architect on the human's instruction. Task folder:
`p15bg1-customize-crosshair` (the request verbatim in its `description.txt`).

### F15bg.1 - Loadouts on Multiplayer; Customize trimmed, with crosshair type, colour and size (Must)
- Given the Multiplayer screen, then it shows Create server, Join server, Loadouts, Customize, Controls, Done, and Loadouts opens the
  loadout screen; the Create server form no longer has a Loadouts button.
- Given the Customize screen, then the model viewer and model choice, the colour sliders, the voice options (enable, transmit and
  receive volume, the Opus notice), Show 3D preview, Game options and Adv. Options are gone; their settings keep their values.
- Given the Crosshair section, when the player picks a type (Cross, Cross with dot, Circle), a colour or a size, then the in-game
  crosshair changes the same way in single-player and multiplayer and the choice is kept after a restart.

### F15bg.2 - Customize follow-up (Must)
- The circle type is labelled "Circle with dot" (drawing unchanged); "Use high quality models" is removed from Customize and
  what `cl_himodels` does today is explained (the human's answers to the P15bg.1 decisions, 2026-12-15).

### F15bg.3 - The game never switches a player to a high-detail body (Must)
- The client renderer no longer reads `cl_himodels`; team models draw exactly as before (the human, 2026-12-15).

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bg1-customize-crosshair | F15bg.1 | Must | P15ax.2, P15ax.4, P10b (done) | done (PrimeXT #237 and #238, tf-base-236 and tf-base-237) |
| 2 | p15bg2-customize-followup | F15bg.2 | Must | P15bg.1 (done) | done (PrimeXT #239, tf-base-238) |
| 3 | p15bg3-remove-himodels | F15bg.3 | Must | P15bg.2 (done) | done (PrimeXT #240, tf-base-239) |

### Open questions
None blocking; see the task's implementation plan for the decisions taken.

## P15bh - tf_trigger_selftest no longer crashes the game

The human's request (2026-12-15). Task folder: `p15bh1-trigger-selftest-crash`.

### F15bh.1 - A self-test message never crashes the game (Must)
- Given `tf_trigger_selftest` run with a model it cannot read (main menu, or the asset missing), then it reports FAIL lines and its
  summary instead of ending the game with 0xC0000409; with a map it passes in SP and MP.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bh1-trigger-selftest-crash | F15bh.1 | Must | none | done (PrimeXT #244, tf-base-243) |

## P15bi - the follow-ups left open by P15be.1 (round armoury test on fy_ maps, a player joining during the intermission)

Goal: `p15bi-intermission-followups/goal.md` (approved by the main session 2026-12-15 on the human's
authorization, 7 of 7 questions resolved; the human said "Fix the still open issues"). Task folders:
`p15bi1-round-armoury-fy`, `p15bi2-intermission-late-joiner`. Source: the "Result (implemented)"
section of `p15be1-intermission-view-crash/implementation-plan.md`.

Shared terms: **intermission** = as in P15be; **armoury item** = a weapon the map maker placed on the
floor (`armoury_entity`); **late joiner** = a player who connects, or finishes loading, while an
intermission runs.

### F15bi.1 - Armoury items on fy_ / aim_ maps are pickable and reset per round; the round test is right on every map kind (Must)
As a player on a fy_ or aim_ map, I want to pick up the weapons lying on the map and find them back
at the next round, so that the knife-only spawn still leads to a fight for the armoury weapons.
- Given a fy_ or aim_ map (knife-only spawn, P15as.5), when a player touches an armoury item he can
  take, then he gets the weapon and the item is hidden and not solid, as on every other map.
- Given an armoury item taken during a round, when the next round starts, then it is back at its
  place; an untaken item stays as it is; the same on every map kind.
- Given `tf_test_round` failing 2 cases on fy_dust_c11 today ("taking the armoury hides it", "the
  reset reports a taken armoury"), then the cause is found and stated: the game is fixed if the game
  is wrong, the test if its premise does not hold on fy_ maps; the build before P15be.1 (tf-base-241)
  is checked so the result states whether it is a regression.
- Given `tf_test_round` in MP on de_dust2_cz, fy_dust_c11, an aim_ or cs_ map (only if one is
  installed, else stated as skipped) and as_oilrig, then it passes with 0 failures; the pick-up and
  reset are also shown in SP on fy_dust_c11.
- Edge: the knife-only spawn itself is unchanged; an item a player cannot take (for example a weapon
  of a slot he cannot hold, or a banned one on as_ maps) is left as today. Evidence (test build,
  `TF_LOADOUT_DIR` set): the self-test runs above plus an in-game run on fy_dust_c11 with bots: a
  player picks up a map armoury item, the next round starts, the item is back; a real-build smoke run.

### F15bi.2 - A player who joins during the intermission sees the end-of-match view (Must)
As a player who joins a server while a match has just ended, I want to see the same end-of-match
screen as everyone else until the next map, so that I join cleanly and nothing breaks.
- Given an intermission running, when a client connects, or finishes loading, then from the moment he
  can see the game until the map change he sees the scoreboard and the fixed intermission camera like
  everyone else: no weapon, no HUD beyond what the others see, he cannot move, shoot or spawn; his log
  shows a `TFINTERMISSION client` line for that intermission.
- Given a map with intermission spots, then his camera follows the P15be.1 rule (a random map spot,
  not necessarily the one others see); given a map with none, the place he would be put at on
  joining, standing still; never an invalid place, never a crash.
- Given the intermission, then no team, class or loadout menu opens for him (it opens after the map
  change, as for any new player); he is listed on the scoreboard with 0 kills; a bot added during the
  intermission (bot quota) does not spawn or act until the map change.
- Given the map change after the intermission, then the joiner and the players already in go on into
  the next match normally, with no crash on either side; a joiner who disconnects during the
  intermission leaves no crash.
- Multiplayer only by nature (single-player has no second client): not a parity gap. Evidence (test
  build, `TF_LOADOUT_DIR` set): a second client (a) connects during the intermission and (b)
  connects before it and finishes loading during it, on a map with intermission spots and on one
  without, each with its client log line and a screenshot of its view, through the map change with no
  crash; a disconnect during the intermission; a real-build smoke run with one late join.

### Out of scope / assumptions
Engine changes, a new intermission screen or scoreboard, the intermission length (`mp_chattime`),
the knife-only spawn rule, the map-change rules, the P15be.1 spot choice (reused, unchanged).

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bi1-round-armoury-fy | F15bi.1 | Must | none (P15be.1 done) | done (PrimeXT #246, tf-base-245) |
| 2 | p15bi2-intermission-late-joiner | F15bi.2 | Must | none (P15be.1 done); independent of task 1, can run in parallel | done (hl PR, PrimeXT #248, tf-base-247) |

### Open questions
None open (all 7 decided by the main session 2026-12-15; see the goal).

## P15bj - no sprays

The human's request (2026-12-15). Task folder: `p15bj1-remove-spray`.

### F15bj.1 - Sprays are not supported (Must)
- Given the Customize screen, then it shows the player name and the Crosshair section only (no spray image, no logo colour).
- Given a player in SP or MP who presses the spray key (`impulse 201`), then nothing is painted and nothing is played; an uploaded
  custom logo is never used; the Controls list has no spray row.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bj1-remove-spray | F15bj.1 | Must | P15bg.1 (done) | done (PrimeXT #245, tf-base-244) |

## P15bk - CSDM spawn point files

The human's request (2026-12-15) and decisions (2026-12-16, relayed by the coordinator; the design was approved as a whole). Task
folder: `p15bk1-csdm-spawn-files` (its `architecture-design.md` section 10 records the decisions).

Shared terms: **spawn file** = `maps/<map>.spawns.cfg`, a CSDM 2.1.2 spawn point file kept with the map; **point** = one line of
it: 10 numbers (origin, body angles, team, view angles) or 6 numbers (origin, body angles); **file modes** = team deathmatch (TDM)
and free-for-all (FFA), both multiplayer only; **map spawns** = the spawn points the map itself defines (today's behaviour).

### F15bk.1 - Team deathmatch and free-for-all spawn players at random points from the map's CSDM spawn file (Must)
As a player in a team deathmatch or free-for-all match, I want to spawn at varied points spread over the whole map, taken from the
map's CSDM spawn file, so that respawns are not always in the same two team areas and spawn camping is harder.
- Given MP in TDM or FFA and a valid spawn file for the current map, when any player (human or bot) spawns or respawns, then he
  appears at a point of the file chosen at random among the free points (no other player on it), preferring points away from living
  enemies, standing on the floor and not in a wall; the log shows a `TFSPAWNFILE spawn` line naming the file line used.
- Given a file spawn, then the player looks where the file says: a 10-number line gives the view angles (columns 8-10, pitch
  included, limited to [-89, 89]); a 6-number line uses its body angles (columns 4-6) as the view; roll is always applied as 0.
- Given TDM, then a point marked team 0 is used by both teams, a point marked 1 or 2 only by that team; when a team has no point of its
  own kind, it uses every point and the log says so once. Given FFA, every point is used by everyone.
- Given every allowed point occupied at one spawn, then that one spawn uses the map spawns as today; nobody is killed for it
  (no telefrag) and the log has a `full` line; the next spawn tries the file again.
- Valid file = found, at most 64 KiB, at least 2 good points. Given a file with a bad line (wrong count of numbers, not a number, an
  absurd coordinate, a team other than 0, 1, 2, a line over 256 characters) is skipped and counted, the first 4 logged with their line
  number; a point inside a wall or out of the world, or with no floor beneath it, is dropped (a point just too low, recorded crouched,
  is raised 18 units and kept); comment and blank lines are ignored. At most 128 points are used: further points are ignored and counted.
- Given TDM or FFA with no file, an empty file, a file over 64 KiB, fewer than 2 good points, or a map name that cannot name a file,
  then every player spawns at the map spawns as today and one `TFSPAWNFILE ... result=fallback reason=<why>` line is logged.
- Given classic (the default), bomb defuse, team rounds on fy_ / aim_ / cs_ maps, or VIP rounds on as_ maps, then the map spawns are
  used and the file is never read (`result=off`), even when a file exists.
- SP/MP parity: TDM and FFA are multiplayer-only modes (single-player downgrades them to classic), so single-player always spawns at
  the map's start point and never reads a file (`result=off`), whatever `tf_mode` says; the rule lives in shared spawn code both rules
  classes use, so it cannot differ by rules class. SP is covered by the self-test and an evidence run (SP, `tf_mode tdm`, a map that
  has a file: no file use). Bots are multiplayer only and follow the same rule as humans.
- Given a map load, then only that map's file is read, once (65 files installed, one load line per map); the points last the whole
  map, through match restarts.
- Given `scripts\import-dev-assets.bat`, then it copies every `*.spawns.cfg` of the CSDM folder (`TF_CSDM_SPAWNS_DIR`, default the
  human's download) into the dev install's `maps\` (65 today), never overwrites a file already there, skips a file over 64 KiB,
  reports `copied / kept / skipped`; de_dust2_cz's file is pinned by hash; a missing source folder is reported and the rest of the
  import completes. No CSDM file is ever committed.
- Edge: a TDM player not on a team, spectators and the intermission view keep today's behaviour; a file with only the other team's
  points (team fallback above); CRLF and LF line ends, a UTF-8 BOM, decimals and negatives accepted; a text with garbage only is
  `empty`; spawn protection, the respawn delay and the match restart are unchanged. Evidence (test build, `TF_LOADOUT_DIR` set): the
  import run; TDM and FFA on de_dust2_cz with bots (>= 30 file spawns, both teams, >= 10 distinct points, screenshots of the spawn
  view incl. a pitched one and a side view of a player on a point); bomb defuse and elimination (`result=off`); SP (`result=off`);
  fallbacks (missing file, a scratch file with 1 good line); `tf_mode_selftest` and `tf_test_spawnfile` in TDM, FFA, elimination and
  SP, `tf_test_tdm`, `tf_test_ffa` with 0 failures; a real-build smoke run in TDM.

### Out of scope / assumptions
Engine changes; a spawn point editor; using the files in classic, bomb defuse, team rounds or VIP rounds; any other CSDM feature
(weapon menus, items, protection settings); a server setting to switch the files off (always on in TDM and FFA when a valid file
exists); committing or redistributing the CSDM files; the body columns shown apart from the view (the engine has one angle channel at
spawn; they are the view on 6-number lines and a consistency check on 10-number lines, design D9).

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bk1-csdm-spawn-files | F15bk.1 | Must | none (builds on P15b, P15s, P15y, done) | to do |

### Open questions
None open (6 of 6 decided by the human 2026-12-16; see the design, section 10).

## P15bl - the FN Five-seveN (Counter-Strike 1.6 handling)

The human's direct request (2026-12-16), designed by the architect, decisions by the human 2026-12-16 (3 of 3, recorded in the
design, section 10). Task folder: `p15bl1-five-seven` (the request verbatim in its `description.txt`). The human's models hold the
named 11-animation set (v_) and idle / idle_empty (p_); the human's model folder is not edited.

### F15bl.1 - The Five-seveN pistol (Must)
As a player, I want to choose and fight with an FN Five-seveN that shoots like the Counter-Strike 1.6 Five-SeveN, so that I have a
light, fast 5.7 mm pistol in my loadout.
- Given a Five-seveN in hand, when I fire, then each hit does the CS Five-SeveN damage (20, range modifier 0.885, distance 4096),
  one round per pull (Semi only: a held trigger fires once, T is refused), at most one round per 0.15 s, with the CS spread
  (1.5 / 0.255 / 0.075 / 0.15 x (1 - accuracy) in the air / moving / ducking / standing), accuracy 0.92 at rest and per shot
  acc -= (0.275 - dt) x 0.25 clamped to [0.725, 0.92], a 2-degree view kick up per shot; an empty pull clicks (0.2 s).
- Given a 20-round magazine with at least one round left, when I reload, then it holds 20 + 1; from empty, 20. Rounds come from the
  5.7x28 mm reserve shared with the P90 (carry limit 100); a new Five-seveN brings 20 loaded + 60 reserve.
- Given sustained fire, then it loses accuracy with the defaults (1 % per round, min 70 %, stable 1.5 s, 1.2 s crouched); it has no
  rate-of-fire range.
- Given it is in hand, then the player's speed drops by its real weight (0.75 kg, 144.7 u/s) through the real-life speed rules.
- Given the human's v_ model, then all 11 named animations play and the view tilts by its target_view bone during draw, reload and
  holster; the fire sound is the download's Five-seveN shot, the model's reload sounds play (installed under the model's own sound
  paths, an accepted deviation as for the Galil, TMP and UMP-45).
- Given the loadout menu, then "Five-seveN" can be chosen in the Secondary slot (key 2, HUD bucket 2, after the Desert Eagle); the
  HUD names it "FIVE-SEVEN"; it is held one-handed in third person; it lies on the ground with its p_ model (ground row); it is never
  drawn on the back.
- Given a map's armoury item 27 (or a `weapon_fiveseven` placed or given by game_player_equip), then it gives the Five-seveN; the FGD
  lists item 27 and the "Give Five-seveN [TF]" key.
- Given bots, then they never get the Five-seveN at spawn (their secondary is the HK USP, or the TMP since P15bn.1).
- Given single-player and multiplayer, then everything above behaves the same, including picking it up while another secondary is
  carried (the slot rule) and dropping it with a primary carried.
- Edge: on fy_ / aim_ maps it is not given at spawn (melee only) but armoury item 27 stays; it is not on the as_ ban list; the
  ballistics table has its row (its own bullet type, 1 pellet); the ejected shell is the 5.7 mm shell the P90 ejects (TF keys
  shells by ammo type; recorded, not a defect). Evidence (test build, `TF_LOADOUT_DIR` set): self-tests green apart from the
  known P13p precache failure; SP and MP runs (Semi, kick, dry click, 0 -> 20 and 15 -> 21 reloads, shared reserve, drop and
  pick-up, a second client seeing the hold, armoury item 27, fy_dust_c11 melee-only spawn); first-person, third-person and ground
  screenshots; real-build SP and MP smoke runs.

### Out of scope / assumptions
NPCs carrying it, the CS tactical-shield variant, editing the human's models, a buy menu or price, wall penetration.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bl1-five-seven | F15bl.1 | Must | P15ay.1, P15bf.1, P13c (done) | done (PrimeXT #250, tf-base-249; hl #287) |

### Open questions
None open (3 of 3 decided by the human 2026-12-16; see the design, section 10).

## P15bm - dead bodies vanish quickly in team deathmatch and free-for-all

The human's direct request (2026-12-16), designed by the architect, decisions by the human 2026-12-16 (4 of 4, the recommended
reading; design section 10). Task folder: `p15bm1-tdm-ffa-corpse-cleanup` (the request verbatim in its `description.txt`).

### F15bm.1 - In TDM and FFA a dead body disappears 5 s after the death (Must)
As a player in a team deathmatch or free-for-all match, I want dead bodies to go away a few seconds after the death, so that the map
does not stay littered with corpses from earlier deaths.
- Given MP in team deathmatch or free-for-all, when a player (human or bot) dies, then his body disappears instantly (no fade) 5 s
  after the moment of death, before his 7 s respawn, so a player never has more than one body in the world; the log has a
  `TFCORPSE hide ... age=5.0 why=time mode=<tdm|ffa>` line before that player's respawn line.
- Given a body whose death animation is still playing at 5 s (a long fall), then it is not cut mid-animation and no body is left
  when the animation ends (`why=late`).
- Given classic deathmatch, bomb defuse, team rounds (fy_ / aim_ / cs_) or VIP rounds, then bodies behave as today (no `TFCORPSE
  hide` line; round modes still clear them at the round start).
- Given single-player, then nothing changes (there is no player body copy; TDM and FFA are multiplayer-only modes). The rule is per
  mode in shared game-mode code both rules classes reach, so it cannot differ by rules class.
- Edge: the body ring keeps its 4 slots (with many deaths within 5 s the oldest body can still be taken over by the newest, as
  today); a reused slot never inherits the older body's timer; no server setting. Evidence (test build, `TF_LOADOUT_DIR` set):
  TDM and FFA runs with bots on de_dust2_cz (every hide at 5.0 s, before the respawn), classic, team rounds and SP runs (no
  hides), `tf_mode_selftest`, `tf_test_tdm`, `tf_test_ffa`, `tf_test_corpse` with 0 failures, a real-build smoke run in TDM.
  The evidence is logs only (no screenshot pair was taken).

### Out of scope / assumptions
NPC corpses (the "body lies on the floor" rule is unchanged), gibs, dropped weapons (P15bd.1), a server setting for the time, a
bigger body ring, a fade-out.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bm1-tdm-ffa-corpse-cleanup | F15bm.1 | Must | none (P15s, P15y, P15o done) | done (PrimeXT #249, tf-base-248; hl #286) |

### Open questions
None open (4 of 4 decided by the human 2026-12-16; see the design, section 10).

## P15bn - the TMP is a Secondary-slot machine pistol

The human's direct request (2026-12-16), designed by the architect, decisions by the human 2026-12-16 (Q1-Q4 and T5; design
section 10). Task folder: `p15bn1-tmp-secondary` (the request verbatim in its `description.txt`). Built after P15bl.1.

### F15bn.1 - The TMP moves from the Primary SMG slot to the Secondary slot (Must)
As a player, I want the TMP in my Secondary slot (key 2) so that I can carry it next to a primary weapon, as the machine pistol it is.
- Given the TMP, then it is in the Secondary slot: key 2, HUD bucket 2 (after the Five-seveN), the loadout menu's Secondary list;
  it can be chosen with any primary.
- Given a player with the TMP, then he carries the TMP or a pistol, never both (one weapon per slot): a floor pick-up of another
  secondary is refused, a `give` of a pistol swaps them (the TMP is dropped).
- Given a primary and the TMP carried, then the primary is in hand at spawn, and the TMP is never drawn on the player's back (only a
  Primary-slot weapon is).
- Given a saved loadout profile with the TMP in the Primary slot, when it is read, then the TMP moves to the Secondary slot,
  replacing the stored pistol, and the Primary slot is empty; the file is rewritten on the next save.
- Given its handling, ammo (9 mm shared with the Glock 17 and the MP5), fire modes, chamber, sounds, models, muzzle flash (the
  pistol-size flash) and armoury item 1, then they are unchanged.
- Given bots, then they no longer roll the TMP as a sub-machine-gunner primary; at each spawn a bot's secondary is the HK USP, or the
  TMP 25 % of the time (an architect default the human may change); the Five-seveN and the other pistols are never bot
  secondaries. A bot never picks up a TMP from the floor to swap its secondary; the VIP bot and the melee-only fy_ / aim_ spawn keep
  their own kits.
- Given single-player and multiplayer, then everything above behaves the same (picking up another secondary with the TMP carried is
  refused; dropping it with a primary carried); bots are multiplayer only.
- Edge: not banned on as_ maps (unchanged). Evidence (test build, `TF_LOADOUT_DIR` set): self-tests green apart from the known
  P13p precache failure; SP M3 + TMP with screenshots (M3 in hand and no TMP on the back, TMP in hand and the M3 on the back),
  give swap and pick-up refusal, profile migration, fy_dust_c11 melee-only spawn, MP bot rolls (13 TMP of 51 spawns) and a bot
  firing the TMP, real-build SP and MP smoke runs. Not done: a second human client's view and an as_oilrig run.

### Out of scope / assumptions
Changing the TMP's numbers, model or suppressor; NPCs; letting bots carry the Five-seveN.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15bn1-tmp-secondary | F15bn.1 | Must | P15bl.1 (HUD position), P15aw (done) | done (PrimeXT #251, tf-base-250; hl #288) |

### Open questions
None open (decided by the human 2026-12-16; the 25 % bot chance is one constant if he wants another value).

## P15by - Condition Zero maps with SyPB waypoints, de_crossfire retired, tf_ test maps only in the test build

The human's direct request (2026-12-17), designed by the architect; the human approved the design and all open-question defaults
(OQ-1 to OQ-7) on 2026-12-17. Task folder: `p15by1-cz-waypoint-maps` (the request verbatim in its `description.txt`).

### F15by.1 - Every CZ map with a SyPB waypoint is playable; no de_crossfire; no tf_ test map in the real game (Must)
As a player, I want the Condition Zero maps that SyPB has a waypoint for, so that I can play them with bots (MP) and NPCs (SP).
As the human, I want de_crossfire gone and the real game free of tf_ test maps.
- Given the CZ install, then the 41 new maps (43 with as_oilrig and de_dust2_cz) are installed with their `.pwf`, WADs, sky, models, sprites and
  sounds, all-or-nothing per map, never overwriting an existing file; nothing from the CZ install or SyPB is committed (names and SHA-256 only).
- Given each map, then it loads in MP with bots and in SP, with `TFNAV load map=<m> result=ok` and no Host_Error.
- Given the clean-up tool, then de_crossfire (and its overview files) is retired to the P11k quarantine by the human's `--apply retired`.
- Given the real build, then no tf_ map is installed; the test build installs them all; SP and MP behave the same.

### Out of scope / assumptions
Missing skies (4 maps), quarantined HL files and 12 absent CZ sounds are left out (maps load without them); .nav, briefings, overviews,
detail textures, .res; game-code changes.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15by1-cz-waypoint-maps | F15by.1 | Must | none open | implemented (PR in review) |

### Open questions
None open (OQ-1 to OQ-7 decided by the human 2026-12-17).

## P15ca.20 - Teammate names above their heads; no crosshair name readout

The human's request (2026-12-20), goal and answers in `p15ca20-overhead-player-names/goal.md` (approved by the human 2026-12-20).
Task folder: `p15ca20-overhead-player-names`.

### F15ca.20 - Overhead teammate names with health and armour bars; the crosshair readout removed (Must)
As a player in a team match, I want to see my visible teammates' names above their heads in their team colour, with their health
and armour, so that I never have to point my crosshair at someone to know who he is.
- Given a team mode (de_, team rounds on fy_ / aim_ / cs_, as_, TDM) and a living teammate (human or bot) on screen, in front of the
  camera, within 52 m (2048 u) and whose head is not hidden by the world, then his name is drawn above his head in his team colour
  (Rebel 255 110 90, Special Force 110 165 255), with health and armour bars under it in the team colour with a dark empty part.
- Given an enemy, oneself, a dead player, a spectator, a teammate behind a wall, off screen, behind the camera or beyond 52 m, then
  nothing is drawn for him.
- Given free-for-all or classic deathmatch, then no names and no bars are drawn for anyone.
- Given any player or NPC under the crosshair, in SP or MP, then no name, health or armour text is shown (the readout is gone).
- Given the scope mask, the killcam, the intermission, a flashbang blind or `hud_draw 0`, then no names or bars are drawn.
- Given a dead player on a team, then he sees what a living player of his team sees; given a pure Spectator (no team), then he sees
  every visible player within 52 m with his name in his team colour and health and armour bars.
- Given single-player, then no overhead names are drawn (NPCs have no names).

### Out of scope / assumptions
Font or size options; a setting to turn names off; names on enemies or NPCs; kill feed, scoreboard and minimap changes; engine
changes. Assumptions kept by the human: constant on-screen size, overlapping names drawn over each other, hidden judged at the head;
the look is tuned by screenshot.

### Priority and build order
| Order | Task | Feature | MoSCoW | Depends on | Status |
|---|---|---|---|---|---|
| 1 | p15ca20-overhead-player-names | F15ca.20 | Must | P15ca.4 (team colours, done), P15ca.15 (spectator mode, done) | to design |

### Open questions
None open (Q1 to Q6 answered by the human 2026-12-20).
