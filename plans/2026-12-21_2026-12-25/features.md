# Features - sprint 2026-12-21 to 2026-12-25

The P15cb navigation work in this sprint went straight to the architect (`architecture.md`) and has no section here.

## P15cc - kill cam fixes and the player model's look up / look down

Goal: `goal.md` (approved by the human 2026-12-22, 7 of 7 questions resolved, relayed by the coordinator). Task folders: `p15cc1-...` to
`p15cc6-...`, one `description.txt` each.

Shared terms:
- **Kill cam / replay**: the P15ca.14 replay a dead human watches of the killer's last seconds (the **personal** kill cam) and the round- or
  match-winning **final** kill cam everybody watches. Multiplayer only: single-player has no kill cam (P15ca.14 K10), so P15cc.1 to P15cc.5 have
  nothing to mirror in single-player.
- **Death hold**: the 1.5 s between the victim's death and the start of his replay (P15ca.14 K3).
- **Watcher**: a client for whom a replay is playing.
- **Anti-wallhack** (P13q, P15ca.14 K9 / F8): a client is never sent a player, grenade or other entity he could not see, and a replay holds only what
  the killer could see (plus the victim). Every story keeps it.
- **Evidence**: test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` at 1600x900, `TF_LOADOUT_DIR` set to a scratch folder; every PR also gets a
  real-build smoke run (quiet `engine.log`, no Host_Error).

Priority: all **Must**. Build order (human, Q7): **P15cc.6, P15cc.2, P15cc.3, P15cc.5, P15cc.4, P15cc.1**. None depends on another; P15cc.6, .2 and .3
can run in parallel with the kill cam stories where their files do not overlap (P15cc.1, .4 and .5 all change the replay and are best done one after
the other).

### F15cc.1 - The kill cam shows the grenade (Must)
As a player killed by a grenade, I want to see the grenade in the replay so that I understand what killed me and where it came from.
- Given a human is killed by another player's explosive grenade (human or bot thrower), when his replay plays, then the grenade is drawn from the
  moment it leaves the thrower's hand, through its flight and every bounce, to its explosion, at the positions it really had.
- Given that replay, then the grenade's bounce sounds and explosion sound are heard from where they happened, and the explosion effect is seen where
  it went off.
- Given the killing grenade was out of the killer's sight for part of its flight (behind a wall, around a corner), then it is still shown for its whole
  flight (it is the cause of death, as the victim's own body is).
- Given another grenade (another player's frag, a flashbang, any other grenade type) was in the air during the replay window, then it is shown only
  while the killer could see it (the anti-wallhack rule used for players), with its sounds and effect when seen.
- Given a flashbang goes off in the killer's view during the replay, then the watcher sees the flash's world effect but is not blinded.
- Given the final kill cam ends a round with a grenade kill, then every watcher sees the grenade the same way.
- Given the thrower dies or disconnects before his grenade explodes, then the replay still shows it.
- Edge: the grenade was thrown before the replay window began: it is shown from the window's start at its recorded position. A grenade kill by a
  grenade thrown by the victim himself is a suicide: no kill cam (unchanged).
- Out: other projectiles (none exist today); a dropped C4 or bomb; the P15r view tilt during the pin pull and throw.

### F15cc.2 - The killer stays visible during the death hold (Must)
As a player who was looking at my killer when I died, I want to keep seeing him until my replay starts so that the picture does not jump.
- Repro (human): Team Deathmatch, a bot killer; the killer disappears the moment the victim dies, then the replay shows.
- Given a human who could see his killer dies, when the death hold plays, then the killer stays drawn and keeps moving and animating as the live game
  shows him, until the replay starts.
- Given other players were visible to the victim at his death, then they too stay drawn during the death hold.
- Given a player was not visible to the victim (behind a wall), then he is not sent during the death hold either (anti-wallhack unchanged).
- Given the kill cam is off (`tf_killcam 0`), or the death has no kill cam (a suicide, a fall, the world, an NPC, the bomb blast, P15ca.14
  K5), then the dead player's live view also keeps showing the players he can see: a death never hides a visible player.
- Given the replay starts, then the replay's "only the past" rule (P15ca.18.3 / .18.4) applies as today.
- Covered in every multiplayer mode with a kill cam (TDM, FFA, classic, round modes) and for a human killer as well as a bot.
- Edge: the killer dies or disconnects during the death hold: he is shown as the live game shows him (dead or gone), with no error.

### F15cc.3 - No shell casings from nowhere (Must)
As a player, I want shell casings to appear only from a weapon that really fired so that the world does not show casings from nowhere.
- Repro (human): normal live play on `de_dust2_cz`, at random places, not during a replay. The kill cam may not be the cause; the cause is found and
  named in the plan.
- Given normal play (single-player and multiplayer, with bots and with a second client), then every shell casing appears at the ejection port of a
  weapon that fired that moment (the shooter's view model for his own shots, the shooter's p_ model for other players), never at another place or
  time.
- Given a replay ended (naturally or skipped), then no casing held back or queued during it appears afterwards in the live game.
- Given a replay plays, then the replay itself makes no casing away from a replayed shooter.
- Given a shooter dies, switches weapon, drops his weapon or leaves view while a delayed casing is due, then no casing appears from a wrong place.
- Edge: weapons that eject no shells (grenades, melee, the shield, the Colt Python) never make one.

### F15cc.4 - The kill cam shows the killer's scope (Must)
As a player killed by a scoped shot, I want the replay to show the scope as my killer saw it so that I see what he saw.
- Given the killer was scoped (any weapon with a scope, at any zoom level), when the replay reaches that moment, then the watcher sees the scope
  overlay, the zoomed field of view and the view model hidden, exactly as the live game shows a scoped player.
- Given the killer zoomed in, changed zoom level or zoomed out during the window, then the replay switches at the same moments.
- Given the killer was not scoped, then the replay is unchanged.
- Given the scope is up, then the kill cam banner, the "YOU" marker and the "SPACE: skip" line and progress bar stay drawn on top of it.
- Given the replay ends or is skipped while the killer's scope is up, then the watcher's own view comes back with no scope overlay and his normal field
  of view.
- Covered for the personal and the final kill cam.

### F15cc.5 - Kill cam shots are heard from where they were fired (Must)
As a player watching the replay, I want every shot to sound from where it was fired so that my own gun is not loud next to the killer's ear.
- Repro (human): the victim fired and was killed; in the replay his own gun sounded very loud, not from his position.
- Given a replay, then every replayed shot (the victim's, every other replayed player's) is heard from the shooter's recorded position, with the
  direction and distance falloff the live game uses as heard from the killer's camera.
- Given the killer's own shots, then they sound as he heard them in first person in the live game.
- Given a far shooter, then his shots are quieter than a near one's, as in the live game; the victim's own shots are never louder than the same shot
  at that distance in the live game.
- No new sounds are added (footsteps, reloads and impacts are not replayed).
- Covered for the personal and the final kill cam, and for a silenced weapon if one fires in the window.

### F15cc.6 - A player's body looks up and down the right way (Must)
As a player, I want another player's body to aim where he really looks so that I can read where he is aiming.
- Repro (human): another human player in live multiplayer play looked down and his model was drawn looking up, and the other way round.
- Given a player looks down (or up), then every view that draws his body shows him looking down (or up), with his held weapon following the aim:
  other clients in live multiplayer (human and bot players), the kill cam puppets, the spectator view (every mode that draws a body), and the player's
  own body where it is seen (third person, mirrors) in single-player and multiplayer.
- Given a player looks straight ahead, then his body aims level.
- Given the full range of look angles (straight down to straight up), then the drawn aim follows in the same direction over the whole range.
- Given human NPCs, then their aim is unchanged.
- Edge: a crouched player, a player on a ladder, a dead body: no wrong pitch. Single-player and multiplayer behave the same.

## P15cf - bot tuning, the dropped-bomb fetch, and the Ghost game play

Goal: `goal.md`, section P15cf (approved by the human 2026-12-23, 26 of 26 questions resolved, relayed by the coordinator). Task folders:
`p15cf1-...` to `p15cf10-...`, one `description.txt` each, holding the full acceptance criteria, edge cases and evidence; the summaries below are the
feature list.

Shared terms:
- **Range bands** (decision 4): close < 8 m, medium 8-30 m, long > 30 m.
- **Ghost**: a Rebel in the Ghost game play. **Still**: horizontal speed < 5 u/s and on the ground.
- **Bots multiplayer only** (2026-12-03): every bot story has no single-player side; Ghost is multiplayer only (decision 14). Single-player is
  unchanged by every P15cf task.
- **Anti-wallhack** (P13q): kept everywhere; a still ghost is never sent to a Special Force client.
- **Evidence**: test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` at 1600x900, `TF_LOADOUT_DIR` set to a scratch folder; every PR also gets a
  real-build smoke run (quiet `engine.log`, no Host_Error).

Priority: all **Must**. Build order (human): **P15cf.1** (bug), **P15cf.2**, **P15cf.3, .4, .5**, **P15cf.6, .7, .8, .9, .10**. P15cf.3 and .4 are
independent of P15cf.1 / .2 (parallel where files do not overlap); P15cf.8 is independent of .6 / .7.

| ID | Title | Depends on |
|---|---|---|
| P15cf.1 | Rebels fetch a dropped bomb, Special Force guard it | none |
| P15cf.2 | The Ghost game play | none |
| P15cf.3 | Smaller bot aim and knife bonus against humans | none |
| P15cf.4 | Bots fight by the weapon they hold | none |
| P15cf.5 | Hard and expert bots crouch to aim and throw more grenades | P15cf.4 |
| P15cf.6 | Ghost equipment | P15cf.2 |
| P15cf.7 | Ghost visibility and no shadow | P15cf.2, P15cf.6 |
| P15cf.8 | Ghost speed | P15cf.2 |
| P15cf.9 | Special Force bots shoot to check | P15cf.4, P15cf.7, P15cf.8 |
| P15cf.10 | Rebel bots stalk, strike, flee | P15cf.1, P15cf.6, P15cf.7, P15cf.8, P15cf.9 |
| P15cf.11 | Ghost runs at 250 u/s; fleeing Rebel bots run (follow-up) | P15cf.7, P15cf.8, P15cf.10 |

### F15cf.1 - Rebels fetch a dropped bomb, Special Force guard it (Must, bug)
As a Rebel, I want my bots to fetch the dropped bomb; as a Special Force player, I want my bots to guard it.
- Given the bomb is dropped, then every living Rebel bot knows the spot at once and one goes to pick it up; no Rebel bot runs to a site without it.
- Given a human Rebel, then he gets a HUD message and a minimap marker at the drop spot (Rebel team only).
- Given a Special Force bot or human sees the dropped bomb, then the Special Force bots know it; up to 2 (1 when the team has 3 or fewer) guard it from
  cover with line of sight until it is picked up or the round ends; the others defend the sites.
- Edge: unreachable bomb (give up, no loop), guard dies (replaced), round reset clears the knowledge, works in Default and Ghost.

### F15cf.2 - The Ghost game play (Must)
As a host, I want a fourth game play, Ghost, in Create Server and the end-of-match vote.
- Given Create Server, then it lists Default, Team Deathmatch, Free For All, Ghost (reverses P15bs.2); Ghost's map list is de_ / cs_ / as_ only.
- Given a Ghost match, then Special Force vs Rebel, Rebels always the ghosts, no side swap; rounds and win conditions as Default (de_ bomb, as_ VIP,
  cs_ elimination until hostages exist). Multiplayer only.
- Edge: old saved settings load; a non-fitting saved map is corrected; tf_version.h is not changed by an agent.

### F15cf.3 - Smaller bot aim and knife bonus against humans (Must)
- Given a bot, then its accuracy is today's x 0.75: easy 30-45, normal 45-53, hard 53-64, expert 64-68, expert AWP / Scout 64-75 %.
- Given a bot knifes a human, then the bonus is +20 % (35 -> 42); bot vs bot no bonus; every game play. Self-tests updated (approved).

### F15cf.4 - Bots fight by the weapon they hold (Must)
- Shotgun bots close to 5 m, SMG bots to 10 m, cover to cover, rushing the last metres.
- Rifles: medium range burst if available, else semi-auto, auto-only rifles 2-3 round bursts; close range auto.
- Sniper and marksman rifles (AR-10, Dragunov) zoom before firing; unscoped only when the enemy is < 8 m. Pistols unchanged.

### F15cf.5 - Hard and expert bots crouch to aim and throw more grenades (Must)
- Hard / expert bots crouch and stand still while firing at medium / long range; not while a shotgun / SMG bot closes in; stand and take cover when
  hit from a better position.
- Grenade throw chance x1.5 hard, x2 expert; carry cap 2 unchanged.

### F15cf.6 - Ghost equipment (Must)
- Human Rebels: loadout filtered to melee + flashbangs + shield (de_ / cs_ only, not as_). Rebel bots: knife + 1 flashbang.
- Ghosts cannot pick up guns; they carry and plant the C4. Special Force: normal loadout.

### F15cf.7 - Ghost visibility and no shadow (Must)
- Still ghost: not sent to Special Force clients. Moving: 5 % at walk speed or below to 10 % at full run, crouch-moving 5 %, a knife attack 10 % for 1 s.
- Carried gear follows the body; a thrown flashbang and blood are visible normally. No shadow ever.
- Rebel teammates see ghosts at about 40 %; spectators and the kill cam see what their own team sees; no ghost marker on the Special Force minimap.

### F15cf.8 - Ghost speed (Must)
- Ghost run 162.25 u/s (+10 % via tf_speed, after weapon / shield penalty; crouch +10 %); walk stays 68.75 u/s and silent. Special Force unchanged.

### F15cf.9 - Special Force bots shoot to check (Must)
- Never know a still ghost; notice a moving one with sight within 10 m, within 3 m, or when hit; hear only his running; worse aim against him.
- On a noise or a hit from an unseen ghost: 2-3 single shots (auto-only taps, shotgun one shot); a hit (blood) -> attack around the last hit point
  for 3 s, extended per hit. Mission roles kept.

### F15cf.10 - Rebel bots stalk, strike, flee (Must)
- Walk unless safe to run (no Special Force seen or heard within 20 m and not in their view); run in and knife a target when the attack is safe.
- Flee when health < 40 and seen, or 2+ Special Force aware; safe spot out of sight and > 15 m away; resume after 10 s without seeing / hearing a
  Special Force player. Mission kept (plant, hunt the VIP, eliminate).

Open questions: none (all 26 answered by the human 2026-12-23).

### F15cf.11 - The ghost runs at 250 u/s; a fleeing Rebel bot always runs (Must, follow-up 2026-12-23)
Folder `p15cf11-ghost-run-250`; depends on P15cf.7, P15cf.8, P15cf.10 (merged). Decisions 27-31 in `goal.md` (main session on the human's behalf).
- Ghost run 250 u/s with the knife (factor 250 / 147.5 after the weapon / shield penalty, shield about 199); walk 68.75 silent; crouch stays about
  54 (+10 %) silent; Special Force, other game plays and single-player unchanged; prediction matches the server.
- Opacity 5 % at walk speed -> 10 % at 250 u/s.
- A fleeing Rebel bot runs all the way to its safe spot; outside a flee decision 26 stays. Evidence: more flees reach the spot than in the P15cf.10
  match (2 resumes of 23 flees).

## P15cg - a stuck bot finds another route; the ghost hidden from his teammates; the view model takes the player's opacity

Goal: `goal.md`, section P15cg (approved by the human 2026-12-23, 14 of 14 questions resolved, relayed by the coordinator; the feature list approval is
delegated to the main session). Task folders `p15cg1-...` to `p15cg3-...`, one `description.txt` each with the full acceptance criteria, edge cases and
evidence; the summaries below are the feature list.

Shared terms:
- **Ghost**: a living Rebel in the Ghost game play (P15cf). **Still**: as P15cf.7 (horizontal speed below 5 u/s and on the ground).
- **Enemy opacity**: what the Special Force see of a ghost (P15cf.7 / P15cf.11): not sent when still, 5 % at walk speed or below to 10 % at 250 u/s,
  5 % crouch-moving, 10 % for 1 s after a knife attack.
- **No progress**: a bot walking toward a goal whose remaining route to it has not shrunk by at least 1 m (39 u) for 8 s while it means to move.
- **Bots multiplayer only** (2026-12-03) and **Ghost multiplayer only** (P15cf decision 14). Single-player is unchanged by every P15cg task (a smoke check).
- **Anti-wallhack** (P13q) kept and, for the ghost, strengthened. **Waypoints always win** (P15cb): `TestNavSourcePriority` keeps passing.
- **Evidence**: test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` at 1600x900, `TF_LOADOUT_DIR` set to a scratch folder; every PR also gets a
  real-build smoke run (quiet `engine.log`, no Host_Error).

Priority: all **Must**. Build order (decision Q14): **P15cg.3**, **P15cg.2**, then **P15cg.1**; P15cg.1 may run in parallel with the other two.

| ID | Title | Depends on |
|---|---|---|
| P15cg.1 | A bot stuck for a long time finds another route to its target | none |
| P15cg.2 | The ghost is hidden from his teammates; they see his name, health and armour | none (follows P15cg.3 in the build order) |
| P15cg.3 | The view model takes the player's opacity | none |

### F15cg.1 - A bot stuck for a long time finds another route (Must)
As a player, I want a bot that cannot get through somewhere to go another way, so that the bots always play the mission instead of standing stuck.
- Given a bot walking toward any goal (mission, roam, hunt, flee, guard, cover) makes no progress for 8 s while it means to move, then it avoids the
  stretch it failed on for the rest of the round and plans another route to the same target; today's 1 s jump-and-strafe rule stays; the P15bc.2 roam
  rule folds into this one.
- Given two different bots fail the same spot, then every bot avoids it for the rest of the map, and a `TF` log line names it; the waypoint file is
  never changed.
- Given no route to the target avoids the failed stretch, then the bot takes another target of the same mission; with none, it retries the original
  route once, then after a second failure waits 5 s and repeats; never a teleport or suicide.
- The de_dust2_cz jump at node 396 is investigated, and a bot-side jump bug is fixed. Pass mark: no Rebel bot with a site A plan stays at the T spawn
  exit; each reaches a site. Bots only (no NPCs); every game play, both navigation sources.

### F15cg.2 - The ghost is hidden from his teammates (Must)
**CHANGE (human 2026-12-24):** "I don't want the teammate completely hidden to Rebel, the rebel will see the same thing as Special force sees". A Rebel (teammate, spectator, dead, kill-cam
watcher) sees a living ghost exactly as the Special Force do (not shown when still, 5-10 % moving, 10 % after a knife attack); the 40 % view goes away; the tag (name, health, armour) at the
ghost's head stays, also while he is still. The bullets below that say "not sent to a Rebel" are superseded; the 40 % self-tests now expect the Special Force amounts.
As a Rebel, I want my ghost teammates to be as invisible to me as to the enemy, but still know where they are and how they are doing.
- Given a living ghost, then his body and gear are sent to no human client except himself, still or moving (teammates no longer see 40 %). The
  Special Force view is unchanged. Blood, a thrown flashbang, a dropped or planted C4 stay visible; no shadow.
- Given a Rebel teammate, then he sees the ghost's existing overhead tag (name, health bar, armour bar) at his head position with the usual tag rules
  (within 52 m, on screen, hidden behind a wall, not in the kill cam or a scope); the position, health and armour go to Rebel teammates only.
- Rebel spectators and dead Rebels see ghosts as teammates do; Special Force and pure spectators unchanged; in the kill cam only the Special Force rule
  shows a body, no tag; the chase camera on a ghost shows no body. The 40 % self-tests change to "not sent" (approved).

### F15cg.3 - The view model takes the player's opacity (Must)
As a ghost, I want my own weapon and arms drawn as faint as my body, so that I see myself as the enemy sees me.
- Given the local player is drawn translucent (whatever the cause), then his v_ model (arms and weapon, shield or flashbang in hand too) is drawn at
  the same opacity; an opaque player keeps an opaque v_ model.
- Given a ghost, then his v_ model takes the enemy opacity: not drawn when still, 5-10 % when moving, 10 % for 1 s after a knife attack, following
  his speed at once. No floor for now (the documented fallback is a 20 % floor).
- Given an in-eye spectator of a ghost or a kill-cam watcher killed by a ghost, then the ghost's v_ model is drawn at the opacity the ghost saw then.

Open questions: none (all 14 answered by the human 2026-12-23).

### F15cg.4 - In a Ghost match only the ghosts may use a shield (Must)
Added 2026-12-24. Request (human, verbatim): "In addition, in Ghost gameplay, Special Force cannot use Shield, only Ghost can". Goal: `goal.md`,
section P15cg, "P15cg.4 addition" (Q15 to Q20 resolved; approved by the main session 2026-12-24, authorised by the human). Task folder
`p15cg4-ghost-shield-rebels-only/`. Depends on: none (P15cf.6 and the bot shield carriers are merged). Independent of P15cg.1 to P15cg.3; may run in
parallel with them. Multiplayer only (Ghost is multiplayer only); single-player and the other game plays are unchanged.
As a Special Force player in a Ghost match, I fight the ghosts without a shield, so that the shield stays the ghosts' tool.
- Given a Special Force player (human) spawns in a Ghost match with a shield in his loadout, then the shield is removed (no refund, nothing in its
  place); his secondary, grenades, armour and melee weapon are given as today.
- Given a Special Force player touches a shield on the ground, in a weaponbox or in a map armoury (a shield a dead ghost dropped too), then he does not
  pick it up; any other way to get a shield mid-round is refused the same way.
- Given a Special Force bot in a Ghost match, then it is never a shield carrier and never picks up a shield.
- Given the VIP of an as_ Ghost match, then his kit has no shield (default Q20); outside Ghost he keeps it.
- Given a Rebel (ghost), then his shield rules are those of P15cf.6, unchanged (de_ / cs_ yes, as_ no; he may pick up a dropped shield).
- Given any other game play (Default, Team Deathmatch, Free For All) or single-player, then nothing changes for anyone.
- No menu change; the rule applies at spawn and at pick-up.

| ID | Title | Depends on |
|---|---|---|
| P15cg.4 | In a Ghost match only the ghosts may use a shield | none |

### F15cg.5 - A player is never killed by another player's spawn (Must, bug fix)
Added 2026-12-24. Bug fix, approved by the human 2026-12-24 via the main session. Task folder `p15cg5-spawn-no-telefrag/`. Depends on: none. Multiplayer only.
As a player, I am never killed by another player spawning on me, so that a round never starts with a teammate dead.
- Given a team game play (Default, Team Deathmatch, Ghost, VIP), then a spawn spot is taken only while a living other player stands within 64 u; dead players never block a spot.
- Given every spot of the class is taken, then the least crowded spot is used (the nearest living player the farthest away), nobody is damaged, and a log line says so.
- Given the classic deathmatch or Free For All, then the same: dead players do not block, and a spawn never damages anybody.
- Given the CSDM spawn file path, then it is unchanged (it never killed).

| ID | Title | Depends on |
|---|---|---|
| P15cg.5 | A player is never killed by another player's spawn | none |
| P15cg.6 | A ghost holding the shield is as invisible as a ghost holding the knife | P15cf.7, P15cg.3 |
| P15cg.7 | A ghost's knife hit kills at once | P15cf.2 |
| P15cg.8 | No Mem_FreeBlockBig error on a map change or quit (model instance handles) | none |

## P15ch - player marks under the top-centre score display

### F15ch.1 - Player marks under the score display and a DEAD tag in the Tab scoreboard (Must)

One plain square per player of each team under the top-centre SF / REB score frames (team colour alive, gold for the VIP, grey with a red X dead), a fixed place per player, and a red DEAD tag on the Tab scoreboard row of every dead player. Multiplayer team game plays only (Default team rounds, Team Deathmatch, Ghost). Task folder `p15ch1-player-marks/`. It was planned as P15cg.1 and renumbered to P15ch.1 because P15cg.1 is the bot stuck-reroute task.

| ID | Title | Depends on |
|---|---|---|
| P15ch.1 | Player marks under the score display and a DEAD tag in the Tab scoreboard | none |

---

## P15ck - dynamic sky and weather

The feature list lives in `dynamic-sky-weather/features.md` (F15ck.1 to F15ck.10), with the goal in `dynamic-sky-weather/goal.md` and the task
folders `dynamic-sky-weather/p15ck1-*` to `p15ck10-*`.
