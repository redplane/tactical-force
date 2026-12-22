# Sprint 2026-12-21 to 2026-12-25: goal (product owner)

This file holds the product owner's goals for this sprint. The P15cb navigation work in this folder went straight to the architect (see
`architecture.md`) and has no goal section here.

---

## P15cc: kill cam fixes and the player model's look-up / look-down

- **Request (human, relayed by the coordinator 2026-12-22, verbatim):**

  > Kill cam:
  > - For now, I see that if the player is killed by grenade, in the kill cam, the grenade was not shown.
  > - Also, when user is seeing the killer then be killed, the killer disappear immediately then kill cam shown. Check it.
  > - Sometimes, while playing game, I see the shells ejected from nowhere, seems that it is caused by kill cam, check that.
  > - In the kill cam, I see that if the killer zooms in a scope, when kill cam plays, only the FOV was updated, the scope didn't shown up.
  > - In the kill cam, I shot the weapon and be killed, in killer's cam, I heard the my gun sound very loud, seemed that the gun sound was not played at
  >   my previous position, check that.
  >
  > Player model:
  > - As I see, when player is looking down, the player model is shown as looking up and vice versa.

- **Status:** **7 of 7 questions resolved. APPROVED** by the human 2026-12-22 (relayed by the coordinator). Features in `features.md` (section
  P15cc), task folders `p15cc1-*` to `p15cc6-*`.
- **Author:** product-owner agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307) only to word the stories; nothing below is a design.

### Goal

Make the kill cam a faithful replay of the killer's last seconds, and make every player body show where the player really looks. Today the kill cam
leaves out what killed you when it was a grenade, cuts the killer out of the picture before the replay starts, may leave stray shell casings in the live
game, drops the killer's scope picture, and plays the victim's own gunfire as if it were next to the camera. Separately, a player model's up / down aim
is drawn mirrored (looking down shows looking up). The outcome is a kill cam a player can trust to show "how was I killed", and player bodies whose aim
reads correctly in every view.

### What exists (so the stories do not repeat fixed work)

- **P15ca.14** (kill cam and final kill cam, multiplayer only, K1 to K10, F1 to F9). **K7** said grenades in flight are *not* drawn ("projectiles are
  out of scope"); the first report below lifts that exclusion. K9 / F8: the replay holds only what the killer could see (anti-wallhack, P13q). K3: the
  victim sees his own death for 1.5 s (the "death hold"), then the replay.
- **P15ca.18** (the victim drawn in the replay, the "YOU" marker), **.18.1** (puppets on the floor), **.18.2** and **.18.5** (legs animate and walk
  where the player moves, the upper body twists to the aim), **.18.3** and **.18.4** (nothing of the live game reaches a watcher; live temp entities,
  shells included, are held back during the replay; the live game returns only when the replay really ended on the client).
- Facts read in the code (for the architect to confirm, not decisions): the replay records, per player, position, view pitch / yaw, animation, weapon
  models and view-model animation, and the shots (time and weapon); it records no field of view, no scope state and no grenade or other projectile.
  Every replayed shot sound is played at full volume tied to that player's slot, and the victim's slot is the local player, which would make his own
  shots sound as if fired by the listener. These explain reports 1, 4 and 5 but the architect owns the diagnosis.

### Proposed stories (one line each; the feature list follows only after approval)

| ID | Story |
|---|---|
| **P15cc.1** | Kill cam shows the grenade: a grenade kill's replay draws the grenade from the throw through its flight and bounces to its explosion, with its sounds and blast effect (lifts K7). |
| **P15cc.2** | The killer does not vanish at the moment of death: a victim who could see his killer keeps seeing him through the 1.5 s death hold until the replay starts. |
| **P15cc.3** | No shell casings from nowhere: a casing only ever appears from a weapon that really fired at that moment and place, during the replay, after it, and in normal play (find whether the kill cam is the cause). |
| **P15cc.4** | Kill cam shows the scope: when the killer was scoped, the replay shows the scope overlay and the scoped view as the killer saw it (view model hidden as in the live scoped view), zooming in and out when he did. |
| **P15cc.5** | Kill cam sounds come from where they were made: every replayed shot, the victim's own included, is heard from the shooter's recorded position relative to the killer's camera, as loud as the live game would have played it there. |
| **P15cc.6** | Player model pitch: a player looking down is drawn looking down and one looking up is drawn looking up, wherever his body is seen (other players live, bots, the kill cam, the spectator view). |

### Scope and assumptions

- **In:** the six reports above, each with its own self-test where the rule is pure and an evidence run in the test build (`TF_EXPECT_KIND=test`,
  `TF_LOADOUT_DIR` scratch folder, `run.bat` 1600x900), plus a real-build smoke run per PR.
- **Kill cam stories (P15cc.1 to .5) are multiplayer only.** Single-player has no kill cam (P15ca.14 K10: single-player has no player killer), so there
  is nothing to mirror in single-player; this is the recorded parity reason, not an exception to the rule. Both personal and final kill cams are covered.
  Bots count as killers like humans (most evidence uses bots).
- **P15cc.3 (shells)** may not be caused by the kill cam. Whatever the cause, the fix applies to single-player and multiplayer alike (SP/MP parity), and
  the evidence covers both.
- **P15cc.6 (pitch)** is a live-game rendering rule: it applies to single-player and multiplayer (a player body seen in single-player: third person, a
  mirror; human NPCs are checked too and must not regress), and to every viewer in multiplayer.
- **Anti-wallhack (P13q, K9 / F8) stays:** nothing in these stories may send a client a player, grenade or other entity he could not see. P15cc.1 and
  P15cc.2 must say how they keep it (see Q1, Q2).
- **Unchanged:** the kill cam's length and timeline (K2, K3), skip, the banner, the final kill cam rules, the P15ca.18.3 / .18.4 "only the past" rule,
  tf_killcam 0.
- **Out (unless an answer adds it):** replaying footsteps, reload or impact sounds that the replay does not play today; other projectiles (none exist
  besides grenades today); the P15r view tilt during the replay (P15ca.14 out of scope); slow motion.

### Constraints that affect the stack

None. Everything fits the decided stack (PrimeXT game code on stock Xash3D FWGS, Windows x64). The engine is not edited.

### Open questions (7 of 7 resolved)

- [x] **Q1 (P15cc.1) Which grenades does the replay show?** Default: the grenade that killed is always shown for its whole flight (it is the cause of
  death, even where the killer lost sight of it, as the victim's own track is today); every other grenade (another player's, a flashbang, a smoke) is
  shown only while the killer could see it, by the same anti-wallhack rule as players. Its bounce and explosion sounds and the explosion effect play
  in the replay; a flashbang going off in the killer's view does not blind the watcher. Alternative: show only the killing grenade.
  - **Answer (human, 2026-12-22): "I approve suggestion": the default.** The killing grenade is always shown for its whole flight; other grenades
    only while the killer could see them; bounce and explosion sounds and the blast play; a replayed flashbang does not blind the watcher.
- [x] **Q2 (P15cc.2) What should the victim see during the 1.5 s death hold?** Default: the live game as he saw it before dying: the killer (and every
  other player he could see) keeps being drawn and keeps moving until the replay starts. Helpful detail if you remember: was the killer a bot or a
  human, and which mode (TDM, FFA, a round mode)?
  - **Answer (human, 2026-12-22): "Team death match, the killer was a bot".** Default kept: the live view continues until the replay starts.
    Repro context: Team Deathmatch, bot killer.
  - **Follow-up (human, 2026-12-22, on the two product-owner additions): "In single play, I don't need kill cam. About the rest, I approve".**
    Kept: a death with no kill cam (tf_killcam 0, a suicide, a fall, the world, an NPC, the bomb blast) never hides a player the dead player could
    see. Dropped: the single-player NPC criterion; P15cc.2 is multiplayer only, with no single-player death in its evidence.
- [x] **Q3 (P15cc.3) Where were the stray shells?** Any detail helps the investigation: while alive in normal play or right after a kill cam; near the
  spot where you died, where your killer stood, or somewhere else; single-player too? Default if you do not remember: the story covers every case
  (during the replay, after it, normal play, single-player and multiplayer) and the architect finds the cause.
  - **Answer (human, 2026-12-22): "Some random location from de_dust2_cz, saw it myself, not in kill cam".** The stray shells appear in normal
    live play on de_dust2_cz at random places, not during the replay; the kill cam may not be the cause. The story still covers every case
    (normal play, after a replay, during it; single-player and multiplayer) with this as the primary repro.
- [x] **Q4 (P15cc.4) The scope in the replay.** Default: the replay shows exactly the killer's scoped picture (the scope overlay, the zoomed field of
  view, the view model hidden as the live game does when scoped), switching when he zoomed in or out; the kill cam banner, the "YOU" marker and the
  "SPACE: skip" line and progress bar stay drawn on top of the scope. Alternative: the banner is hidden while the scope is up.
  - **Answer (human, 2026-12-22): "I approve suggestion": the default.** The banner, marker, skip line and progress bar stay on top of the scope.
- [x] **Q5 (P15cc.5) Which sounds are fixed?** Default: every replayed shot sound (the killer's, the victim's, every other replayed player's) is heard
  from where that player was, with the live game's distance falloff and direction from the killer's camera; the killer's own shots sound as he heard
  them in first person. No new sounds are added. Alternative: also replay the footsteps, reload and impact sounds of the replayed players (more work,
  the kill cam then sounds like the live game).
  - **Answer (human, 2026-12-22): "I approve suggestion": the default.** Only the shot sounds' position and loudness are fixed; no new sounds.
- [x] **Q6 (P15cc.6) Where did you see the inverted pitch?** Other players live (bots, humans), the kill cam puppets, the spectator view, or all of them?
  Default: the story requires the correct look up / down everywhere a player body is drawn (live other players and bots, kill cam puppets, spectator
  first and third person, single-player third person), and the held weapon follows the aim; human NPCs keep their current (correct) aim.
  - **Answer (human, 2026-12-22): "That player was a real player, not in the kill cam".** Seen on another human player in live multiplayer
    play (primary repro). Default scope kept: correct everywhere a player body is drawn.
- [x] **Q7 Order.** Default: all six are Must; build order P15cc.6 (pitch, seen in every match), P15cc.2, P15cc.3, P15cc.5, P15cc.4, P15cc.1 (the
  largest: a new kind of recorded object). P15cc.6, .2 and .3 can run in parallel with the kill cam ones where files do not overlap.
  - **Answer (human, 2026-12-22): "I approve suggestion": the default.** All Must; order P15cc.6, .2, .3, .5, .4, .1.

### Approval

- [x] Goal approved by the human, 2026-12-22 (relayed by the coordinator with the answers above).
