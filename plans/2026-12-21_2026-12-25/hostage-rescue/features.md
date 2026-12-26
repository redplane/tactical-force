# P15cm - hostage rescue on cs_ maps (features)

Drafted by the architect 2026-12-26 from `proposal.md` (accepted by the human 2026-12-26; decisions in its section 8, H1 to H40). There was no
product-owner pass: the product owner may reword these features and the task `description.txt` files without changing their meaning.
Multiplayer only (H3). Sides: Special Force (the CS Counter-Terrorist side), Rebel (the CS Terrorist side).

### F15cm.1 - Hostage rescue rounds on cs_ maps (Must)
As a player on a `cs_` map, I play rounds where Special Force must rescue the hostages and the Rebels must stop them.
- Given a multiplayer server in the Default or Ghost game play on a `cs_` map (or `tf_mode hostage` on any map), then the rounds are hostage rescue rounds (H1, H2).
- Given Team Deathmatch, Free For All, Zombie, any other mode, or single-player, then the map's hostages and rescue zones are removed at load (H2, H3).
- Given a round, then (in this order) every hostage dead -> the team of the player who killed the last one loses; every living hostage rescued (at least one) -> Special Force; every Rebel dead -> Special Force; every Special Force dead -> Rebels; the clock runs out with a living hostage not rescued -> Rebels (H25, H26, H27).
- Given the last hostage is killed by the world (a fall, a hazard), then nobody is penalised: a draw when every hostage is dead (H27).
- Given a hostage-rescue map with no hostage, then the round is decided as today's elimination rounds (H1).
- Given a new round, then every hostage is back at its map position, alive and not following.
- Given a map with no rescue zone entity, then the area within 4 m of a Special Force spawn point is the rescue zone (H29).

| ID | Title | Depends on |
|---|---|---|
| P15cm.1 | Hostage rescue mode on cs_ maps | none |

### F15cm.2 - The hostage (Must)
As a player, I see hostages that look and sound like Counter-Strike hostages, react to me and can be hurt by anything.
- Given a hostage, then it uses `models/npc/hostage/hostage.mdl` (the CZ hostage, imported, never committed; H5, H6) and the CS RED hostage voices (H7).
- Given it sees a Special Force member (line of sight, 25 m), then it turns to him, waves and says an "over here" line, at most once per member per 10 s; it does not move (H8, H9).
- Given it sees a Rebel, then it plays the scared pose and a "don't hurt me" line (H10).
- Given a living player holds a gun on it (within 10 degrees, 15 m, line of sight, 0.3 s), then it plays the scared animation while aimed at and 1 s after (H11).
- Given any damage (gunshot, explosion, flashbang concussion, knife, other), then it loses health (100 HP, no armour), from either team, whatever `mp_friendlyfire` (H12, H13).
- Given it dies anywhere (stairs, ledge, crouched, mid-move), then its body rests on the floor (the human-NPC rule).
- Given a round start, then each hostage is coward, neutral or brave (one third each, or the mapper's `trait` key); the players are not told (H14).
- It never flees on its own except the coward's flight from a gunfight (F15cm.3).

| ID | Title | Depends on |
|---|---|---|
| P15cm.2 | The hostage NPC | P15cm.1 |

### F15cm.3 - Calling a hostage and leading it out (Must)
As a Special Force member, I point at a hostage and press Use to call it, then lead it to the rescue zone.
- Given my crosshair on a hostage within 15 m and I press Use, then: a coward does not come (it yields); a neutral comes with 50 %; a brave comes with 80 % (H15, H16).
- Given a failed roll, then my next call to that hostage can work only after 5 s (H16).
- Given I am within 2 m and press Use, then every hostage follows me (no roll), unless it refuses me (F15cm.4) (H17).
- Given a hostage follows me and I press Use on it again, then it stops and stays; another Special Force member may call it to him (H18).
- Given a Rebel presses Use on a hostage, then it only plays the scared pose (H19).
- Given a gunshot, bullet impact or explosion within 10 m of a hostage in the last 3 s, then a coward flees to the nearest cover out of sight (at most 15 m) and cowers until a Special Force member comes within 2 m and presses Use; a neutral refuses calls, and a following neutral stops and crouches until 3 s of quiet; a brave ignores it (H21, H22).
- Given a hostage follows me, then it runs 1.5 to 3 m behind me on the navigation, waits when there is no route to me (amended by H42: at any distance; was beyond 25 m), and stays where it is if I die (H23).
- Given a following hostage enters a rescue zone, then it is rescued, disappears and I get +1 frag (H28, H29).
- Given a following hostage is out of a human's sight, then it is not sent to him (anti-wallhack, H24).

| ID | Title | Depends on |
|---|---|---|
| P15cm.3 | Calling and following | P15cm.2 |

### F15cm.3b - The hostage navigates on waypoints and on the navigation mesh (Must)
Added 2026-12-26 (human: "the hostage can use waypoint and nav mesh to navigate as well"). Task folder `p15cm3b-hostage-nav-sources/`. Decisions H41 to H44.
As a Special Force player, I want a hostage to follow me along any route a person could take, on a map with waypoints and on a map with only the navigation mesh.
- Given a valid .pwf, then the hostage routes on the waypoints; else on the navigation mesh, saved or generated at map load (the rule of every bot and NPC; waypoints win) (H41).
- Given its leader crouches through a vent, drops at most 210 u or jumps a small gap or low ledge (at most 46 u up, 96 u across), then the hostage follows over the same link (H42).
- Given the leader takes a link a person cannot (a ladder, a crouch-jump, a boost jump, a longer jump or higher drop, deep water), then the hostage finds its own way or waits where it is; it never walks off a ledge (H42).
- Given a player who is not its leader, or another hostage, blocks its way, then it slides past, else goes round, else waits (H43).
- Given a Special Force bot leads hostages, then its route to the zone uses only links the hostages can take (H44, applied in P15cm.6).

| ID | Title | Depends on |
|---|---|---|
| P15cm.3b | Hostage navigation on both sources, with crouch, drop and small jump links | P15cm.3 (built after P15cm.4, before P15cm.6) |

### F15cm.4 - Hostages remember (Must)
As a player, what happened to hostages in earlier rounds of the map changes how they behave.
- Given a Special Force player killed a hostage earlier on this map, then at each round start every hostage refuses him with 50 % (his calls never work, even at 2 m) and backs away when he comes within 5 m (H30, H31, H32). Players are keyed by name plus the engine's auth id when it is a real id (there is no handshake client id), bots by name.
- Given a hostage died while following, then in every later round of the map every hostage's obey chance is 10 points lower (stacking), never below brave 30 % / neutral 10 %; cowards are unchanged (H33).
- Given a player killed the last hostage of a round, then his team lost the round, and next round he spawns with 80 % chance with only his secondary (HK USP if none) and his melee weapon; bots and Rebels included (H34).
- Given a hostage is killed, then the killer loses 1 frag (H28; the kill-feed line is F15cm.5).
- Given the map changes, then the memory is cleared (H31).

| ID | Title | Depends on |
|---|---|---|
| P15cm.4 | Hostage memory across rounds | P15cm.3 |

### F15cm.5 - Hostage HUD (Should)
As a player, I see how many hostages are left, rescued and dead, and why the round ended.
- Given a hostage-rescue round, then the round HUD shows the hostages alive, rescued and dead to both teams.
- Given a round ends by a hostage reason, then a centre text says it ("All hostages have been rescued", "The hostages have not been rescued", "The last hostage was killed", "Every hostage is dead") and the mission-result images work as in every team round.
- Given a player kills a hostage, then the kill feed shows "<name> killed a hostage" to everybody (H28).
- No minimap hostage markers (not decided by the human).

| ID | Title | Depends on |
|---|---|---|
| P15cm.5 | Hostage HUD and round-end texts | P15cm.1, P15cm.3 |

### F15cm.6 - Bots play hostage rescue (Must)
As a player with bots, the Special Force bots rescue the hostages and the Rebel bots guard them.
- Given a Special Force bot, then it goes to the hostages, calls them with the human rules and rolls, leads its followers to the nearest rescue zone and goes back for a refused or fled hostage (H38).
- Given Rebel bots, then they split over the hostage groups like the bomb-site defence and hold near them; a ghost Rebel bot keeps its Ghost behaviour (H37).
- Given a hostage is in a bot's line of fire, then the bot does not fire (both teams; H37).

| ID | Title | Depends on |
|---|---|---|
| P15cm.6 | Bots play hostage rescue | P15cm.3, P15cm.3b |

### F15cm.7 - Special Force bots flank and distract (Should)
As a player with bots, the Special Force bots attack an objective from two sides when they can.
- Given a second route reaches the objective from another side (the last 15 m share no link), then 1/3 to 1/2 of the team flanks by it, the rest press the main route and distract, and they push in when the flankers arrive or after 20 s (H35).
- Given no other side exists, then the whole team takes the main route in two waves (H35).
- Given bomb defuse with the bomb planted, then Special Force retakes the site with the same plan (H36).

| ID | Title | Depends on |
|---|---|---|
| P15cm.7 | Flank and distract | P15cm.6 |

### F15cm.8 - Acceptance (Must)
- Every part shown working together on `cs_office` and `cs_italy` with bots in Default and Ghost, a single-player smoke run (no hostages), a real-build smoke run, and clips for the human's phone (H39).

| ID | Title | Depends on |
|---|---|---|
| P15cm.8 | Hostage rescue acceptance | P15cm.1 to P15cm.7, P15cm.3b |
