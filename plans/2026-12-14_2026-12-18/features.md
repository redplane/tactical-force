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
| 11 | p15ba11-bot-grenade-tuning | (human request 2026-12-13, "Allow to tune"; tunes F15ba.10) | Should | P15ba.10, P15ba.8 | done (PrimeXT #223, tf-base-222; hl PR number in the PR) |
Tasks 3 and 5 can run in parallel after 2.

### Open questions
None. Both assumptions (VIP disconnecting or changing team mid-round ends the round as a Rebel win;
the weapon ban is multiplayer only) were approved by the human on 2026-12-13.
