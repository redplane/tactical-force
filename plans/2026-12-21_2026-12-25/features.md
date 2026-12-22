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
