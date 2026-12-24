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

---

## P15cf: bot tuning, the dropped-bomb fetch, and the Ghost game play

- **Request (human, relayed by the coordinator 2026-12-23, verbatim):**

  > Bot:
  > - Previously, I wanted to buff bot accuracy and damage to player, now I want to reduce the buff for accuracy by 25%, while decrease buff of weapon
  >   damage by 50% in all level.
  > - Bot now will base on weapon to attack, for shotguns & sub machine guns, bot tends to approach as near as possible to utilize the damage at the
  >   close range. For assault rifles, bot will utilize the semi-auto or burst (if weapon supports) at the medium range while prefer auto at the close
  >   range. For sniper rifles, bot will try to zoom to have more accuracy than shoot without scope. Only shoot without scope when he is attacked at the
  >   closed range.
  > - For hard & expert bots, in the gun fight, he will try to crouch to utilize the accuracy. Hard & expert bot will throw grenades more often than
  >   normal bots.
  > - In bomb defuse map, I held a bomb and be killed. The bomb dropped but Bot didn't try to pick up the bomb. They kept running to the bomb site
  >   without a bomb. Now, I want that, if the bomb is dropped, Rebel bot will be noticed and try to find and pick up the bomb. If a Special Force bot
  >   see that dropped bomb, he will notice to his friendly so Special Force bot will find a safe position to guard the bomb to try to prevent Rebel bot
  >   from picking it up.
  >
  > Ghost game play:
  > - Like default gameplay, there will be 2 teams: Special Force & Rebel.
  > - Rebel will be the ghost who can only be equipped melee weapon (Like fy_ map). Rebel cannot use any weapon except knife & flash grenade or shield
  >   (this depends on the map rule).
  > - When Rebel does not move, he will be completely hidden (prevent wallhack player from seeing this ghost)
  > - When rebel moves, he will be partially invisible, the opacity should be about 5 - 10% (depends on the speed), if he runs it will be 10%, it will
  >   be at minimum 5% if he walks.
  > - Ghost will move 10% faster then Special Force.
  > - Ghost game play only supports: de_, cs_, as_ maps
  > - There will be no shadow for ghost, so later when I fully implement PrimeXT light effect in map, his shadow will not be exposed by the light.
  > - Since ghost gameplay will support de_, cs_, as_ map, so the mission of those map will be preserved. That means, the rebel must place the bomb,
  >   keep the hostages (in future), or kill the VIP.
  > - For bot, they still respect their mission, but the behavior will be a bit different:
  > - For Special Force, since they can use any weapon but they cannot see the enemy clearly (due to invisibility), so they tends to shoot to check.
  >   That means whenever they hear footsteps or being attacked but cannot see the enemy clearly, they will shoot in semi-auto mode to check, once they
  >   feel that they are damaging the enemy, they will start attacking the enemy.
  > - For Rebel, because they cannot use the full weapon so they still respect the mission but they tend to attack from the back, that means they will
  >   walk more often than run, only run when they feel safe. When they feel it is safe to attack (from behind or front), they will run to the target and
  >   attack. If they are attacked and they feel that there is no chance to win the fight, they will flee to a safe position and try to accomplish the
  >   mission later when they are ready.

- **Status:** **26 of 26 questions resolved. APPROVED** by the human 2026-12-23 ("Approve. I only care about the final result", relayed by the
  coordinator with the answers below). Features in `features.md` (section P15cf), task folders `p15cf1-*` to `p15cf10-*`.
- **Author:** product-owner agent, 2026-12-23. Code facts below come from the architect's reading (relayed by the coordinator) and only word the
  stories; nothing below is a design.

### Goal

Make bots fight like soldiers who know their weapon and their mission, and add a fourth multiplayer game play, **Ghost**, in which the Rebel team are
near-invisible knife fighters who still have to win the map's mission against a fully armed Special Force. Three outcomes:

1. **Fairer bots.** The bot aim and knife bonus against humans (P15bb.3, P15as.4) is toned down, so a bot is beaten by playing well rather than by
   luck.
2. **Smarter bots.** A bot picks its distance and fire mode from the weapon it holds (close in with a shotgun or SMG, burst or single shots at medium
   range with a rifle, scoped with a sniper or marksman rifle); hard and expert bots crouch to aim and throw more grenades; and a dropped bomb is
   fetched by the Rebels and guarded by the Special Force (today the Rebels ignore it: a bug).
3. **Ghost.** A new team game play on de_, cs_ and as_ maps: Rebels carry only melee, flashbangs and (where the map allows) a shield, vanish when
   still, show as a faint shimmer when moving, cast no shadow and run 10 % faster; bots on both sides play it with their own tactics (Special Force
   "shoot to check", Rebels stalk from behind and flee a lost fight).

### What exists (so the stories do not repeat done work)

- Bot accuracy per difficulty (P15bb.3): easy 40-60 %, normal 60-70 %, hard 70-85 %, expert 85-90 %, expert with the AWP or Scout 85-100 %; pinned
  by a self-test.
- The only bot damage bonus is the knife against a human: x1.4 (P15as.4, 35 -> 49), every difficulty. No gun damage bonus exists, so "decrease the
  weapon damage buff by 50 %" applies to the knife bonus only (decision 2).
- A dropped-bomb fetch already exists for Rebel bots, but it fires only for a bot that saw the drop itself; that is the probable cause of the human's
  report (Rebels who did not see it keep running to the site without the bomb). P15cf.1 is therefore a bug fix plus the new Special Force guard.
- Game plays (P15bs.2): Default, Team Deathmatch, Free For All, "only three". Ghost is a fourth (decision 13 reverses "only three").
- The map rule behind the Create Server map list and the end-of-match vote (P15cd.1, `MapFits`); the fy_ / aim_ melee-only spawn rule (P15as.5); the
  as_ VIP ban of shields, sniper rifles and explosive grenades (P15ba.4); the shield (P15az.5); the knife (P15as); the bot grenade carry cap 2
  (P15bv.4).

### Scope and assumptions

- **In:** bot accuracy and knife bonus (every game play), bot weapon tactics, hard / expert crouch and grenades, the dropped bomb (fetch, guard, the
  human Rebel's cue), the Ghost game play (rules, equipment, visibility, no shadow, speed, both sides' bots).
- **Out:** Ghost in single-player (decision 14: later); hostages on cs_ (cs_ is elimination until hostages exist, decision 15); a side swap (decision
  16); gun damage bonuses (none exist, none added); PrimeXT map lighting itself (only the ghost's "no shadow" is in scope, so it is ready when lights
  come).
- **Single-player / multiplayer.** Bots exist only in multiplayer (the "bots multiplayer only" exception to SP/MP parity, 2026-12-03), so P15cf.3 to
  P15cf.5, P15cf.9 and P15cf.10 have no single-player side; Ghost is multiplayer only (decision 14). The dropped-bomb HUD cue for a human Rebel is a
  multiplayer bomb-round rule (single-player has no bomb round). Single-player must be unchanged by every P15cf task (a smoke check in its evidence).
- **Anti-wallhack (P13q) is kept everywhere,** and Ghost strengthens it: a still ghost is never sent to a Special Force client at all.

### Constraints that affect the stack

- None new: everything fits PrimeXT game code, the mod's menu and the stock engine. A fourth game play also travels in the client / server handshake;
  `tf_version.h` is never changed by an agent (P15ax.1): if the architect finds that the minimum client version must change, that is a question for the
  human, not a decision.

### Open questions (all answered by the human 2026-12-23)

Bot buffs
- [x] **Q1 Accuracy.** **Answer:** multiply today's ranges by 0.75: easy 30-45 %, normal 45-53 %, hard 53-64 %, expert 64-68 %, expert with the AWP /
  Scout 64-75 %.
- [x] **Q2 Damage.** **Answer:** the knife bonus against a human goes from +40 % to +20 % (35 -> 42 instead of 49). No gun damage bonus.
- [x] **Q3 Where.** **Answer:** every game play including Ghost; bot against human only, as today (bot against bot has no bonus).

Bot tactics by weapon
- [x] **Q4 Ranges.** **Answer:** close < 8 m, medium 8-30 m, long > 30 m. A shotgun bot tries to get within 5 m, an SMG bot within 10 m. A sniper fires
  unscoped only when the enemy is closer than 8 m.
- [x] **Q5 Marksman rifles and pistols.** **Answer:** marksman rifles (AR-10, Dragunov) behave as sniper rifles (zoom first). Pistols unchanged.
- [x] **Q6 Rifle fire modes.** **Answer:** medium range: burst if the rifle has it, else semi-auto; an auto-only rifle fires short bursts of 2-3. Close
  range: auto.
- [x] **Q7 Approach.** **Answer:** a shotgun / SMG bot approaches cover to cover and rushes only the last metres.

Hard and expert
- [x] **Q8 Crouch.** **Answer:** crouch and stand still while firing at medium / long range; a shotgun / SMG bot closing in does not crouch; when hit
  while the enemy has the better position, stand up and move to cover.
- [x] **Q9 Grenades.** **Answer:** throw chance x1.5 for hard, x2 for expert. The carry cap stays 2.

Dropped bomb
- [x] **Q10 Rebels.** **Answer:** every Rebel bot learns the drop spot at once (like a "bomb dropped" radio); human Rebels get a HUD message and a
  minimap marker (Rebel team only, anti-wallhack kept).
- [x] **Q11 Special Force guard.** **Answer:** up to 2 Special Force bots guard (1 when the team has 3 or fewer players), from cover with line of sight
  to the bomb; the rest keep defending the sites; they guard until the bomb is picked up or the round ends.
- [x] **Q12 Human spotter.** **Answer:** a dropped bomb seen by a human Special Force player is shared with the Special Force bots too.

Ghost rules
- [x] **Q13 Where.** **Answer:** a fourth game play in Create Server and in the end-of-match vote (reverses P15bs.2 "only three"), de_ / cs_ / as_ maps
  only.
- [x] **Q14 Single-player.** **Answer:** multiplayer only (single-player later).
- [x] **Q15 cs_ maps and rounds.** **Answer:** cs_ is elimination until hostages exist. Round time and win conditions as Default.
- [x] **Q16 Sides.** **Answer:** the Rebels are always the ghosts; no side swap.

Rebel equipment
- [x] **Q17 Equipment.** **Answer:** the shield is allowed on de_ and cs_, banned on as_ (the existing VIP ban). A human Rebel's profile loadout is
  filtered to its melee weapon, its flashbangs and the shield where allowed; everything else is removed. Rebel bots: the knife and 1 flashbang, no
  shield.
- [x] **Q18 Pick-ups and the C4.** **Answer:** ghosts cannot pick up guns; they can carry and plant the C4.

Visibility
- [x] **Q19 Opacity.** **Answer:** linear from 5 % at walk speed or below to 10 % at full run; crouch-moving 5 %. "Still" = horizontal speed below 5 u/s
  and on the ground: the ghost is not sent to Special Force clients at all. A knife slash shows him at 10 % for 1 s.
- [x] **Q20 Special Force bots' senses.** **Answer:** they never know a still ghost's position; they notice a moving ghost only with line of sight within
  10 m, or within 3 m, or when hit by him; they hear his running (running audible, walking silent). Their aim against a ghost is worse than normal.
- [x] **Q21 Gear, flashbang, blood.** **Answer:** carried gear (shield, C4 on the back, back weapon) follows the body's visibility; a thrown flashbang is
  visible normally. Blood shows when he is hit (the "I am damaging him" cue).
- [x] **Q22 Teammates, spectators, kill cam.** **Answer:** Rebel teammates see ghosts at about 40 % opacity. Spectators and the kill cam see what their
  own team sees.

Speed
- [x] **Q23 Speed.** **Answer:** +10 % on the run: 162.25 u/s, derived from `tf_speed` (the multiplier applies after the weapon / shield penalty; the
  crouch speed is also +10 %). The walk stays 68.75 u/s (still silent, below the run threshold 75).

Ghost bots
- [x] **Q24 Special Force "shoot to check".** **Answer:** 2-3 single shots at the noise or the hit direction; an auto-only weapon taps single shots; a
  shotgun fires one shot. One hit (blood) = "damaging": attack around the last hit point for 3 s, extended while hits keep landing.
- [x] **Q25 Rebel flee.** **Answer:** flee when health < 40 and the enemy has seen him, or when 2 or more Special Force are aware of him; the safe spot
  is out of their sight and more than 15 m away along the waypoints; resume the mission after 10 s without seeing or hearing a Special Force player.
- [x] **Q26 Rebel "safe to run".** **Answer:** no Special Force seen or heard within 20 m and not in their view.

Order (human): the dropped-bomb fix first (a bug), then the Ghost game play, then the bot tuning, then the rest of Ghost: **P15cf.1** (dropped bomb),
**P15cf.2** (Ghost game play), **P15cf.3 to P15cf.5** (bot tuning), **P15cf.6 to P15cf.10** (Ghost equipment, visibility, speed, Special Force bots,
Rebel bots).

Note (human, decisions 1-2): P15cf.3 changes the self-tests that pin the P15bb.3 accuracy table and the P15as.4 knife value (35 -> 49 becomes
35 -> 42); the human approves those test changes.

### Approval

- [x] Goal approved by the human, 2026-12-23 ("Approve. I only care about the final result", relayed by the coordinator with the answers above).

### Follow-up P15cf.11: the ghost runs at 250 u/s (2026-12-23)

- **Request (human, 2026-12-23, verbatim):** "fleeing Rebel bot often dies -> I want to use speed 250 for ghost, so it can move faster"
- **Context:** in the P15cf.10 match evidence a fleeing Rebel bot walks while the Special Force have it in view (decision 26), so most flees end in
  death (23 flees, 2 resumes in `p15cf10-ghost-rebel-bots/evidence/run-b-match.log`).
- **Status:** no open question. Decisions 27-31 were taken by the main session on the human's behalf (the human delegated approvals: "I only care
  about the final result"); the human may correct them. Task folder `p15cf11-ghost-run-250`.
- [x] **D27 Run speed.** The ghost's full run (knife) is 250 u/s: a factor 250 / 147.5 on his max speed after the weapon / shield penalty (shield
  about 199 u/s). Supersedes the run part of decision 23. A human-named exception to "never a CS number"; the speed rule in CLAUDE.md says so.
- [x] **D28 Walk and crouch.** Walk 68.75 u/s, silent. Crouch keeps today's +10 % (about 54 u/s), not the new factor: silent, below 75.
- [x] **D29 Opacity.** 10 % at the new full run (250 u/s), linear from 5 % at walk speed (supersedes "full run" = 162.25 in decision 19).
- [x] **D30 Fleeing bots run.** A fleeing Rebel bot always runs to its safe spot (overrides "walk unless safe" during a flee only; decision 26 stays
  otherwise).
- [x] **D31 Unchanged.** Special Force, the other game plays and single-player; client prediction matches the server; the self-tests that pin
  162.25 change to the new values (approved).

---

## P15cg: a stuck bot finds another route; the ghost hidden from his teammates; the view model takes the player's opacity

- **Request (human, relayed by the coordinator 2026-12-23, verbatim):**

  > Check the current repository, I want that:
  > - If bot is stuck for a long time, it must find another route to reach the mission target
  > - In ghost mode, I want the player to be completely hidden (even with his teammate), only display name & HP - Armor to the teammate
  > - Base on player's opacity, the opacity of v_ model must be set

- **Status:** **14 of 14 questions resolved. APPROVED** by the human 2026-12-23 ("approve": every recommended answer exactly as written, relayed by
  the coordinator). Features in `features.md` (section P15cg), task folders `p15cg1-*` to `p15cg3-*`. The human authorised the main session to approve
  the feature list.
- **Author:** product-owner agent, 2026-12-23. Code read at fork `519c3c0d` (tf-base-338) only to word the stories; nothing below is a design.

### Goal

Three small outcomes, independent of each other:

1. **Bots never stand stuck.** A bot that makes no progress toward where it is going for a long time (today: Rebel bots on de_dust2_cz stay at the
   spawn exit when their plan is site A) gives up the route it is failing on and reaches its mission target another way, on every map and in every
   game play.
2. **A ghost is a ghost for his own team too.** In a Ghost match no one sees a ghost's body any more, his teammates included; a Rebel teammate sees only
   his name and his health and armour, so the team still knows where its ghosts are and how they are doing.
3. **The ghost feels as invisible as he looks.** His own first-person weapon and arms (the v_ model) are drawn at the same opacity as his body, so he
   sees himself as the enemy sees him.

### What exists (so the stories do not repeat done work; facts for the architect to confirm)

- **Bot stuck handling today** (`server/bot/tf_bot.cpp`, SyPB port): the path follower calls a bot "stuck" when it moves less than 8 u in 1 s on a
  link (3 s while waiting for a teammate); the first time it jumps and strafes, the second time it reports the link to the map's learned failures
  (`tf_nav_world::ReportStuck`: after a few failures the link is blocked for every bot of that ability for the map), avoids the link for 30 s itself
  and re-plans to the same goal. Only a **roam** walk also has a "no progress" rule (within 64 u of one spot for 15 s -> abandon that destination,
  P15bc.2). Mission walks (go to a site, fetch the bomb, hunt the VIP, flee, guard) have no such rule.
- **The known case:** P15cf.10 / .11 evidence on de_dust2_cz (a `.pwf` map: waypoints win): Rebel bots planning site A fail the jump link at node 396
  (-1487 -225 128) at the T spawn exit; the base build does it too. Their logs hold **no** `TFBOT stuck` line, so the 8 u / 1 s rule does not see this
  failure (the bot keeps moving: probably tries the jump, falls back, tries again).
- **Ghost visibility today (P15cf.7, P15cf.11):** a Special Force client gets no packet for a still ghost and draws a moving ghost at 5 % (walk) to
  10 % (250 u/s run), 10 % for 1 s after a knife attack; a Rebel teammate (and a Rebel spectator, a Rebel kill-cam watcher) sees ghosts at 40 %, still
  or moving; no shadow for anyone; the ghost's own view model was left unchanged on purpose ("The ghost's own first-person view is unchanged").
- **Teammate name tags (P15ca.20):** above each living teammate's head: name, health bar, armour bar; within 52 m, on screen, not behind a wall, not in
  the kill cam or a scope; drawn **only when the body is in the client's packet** (today a teammate who is not sent has no tag). The minimap shows
  teammates as today.
- **The view model** is drawn opaque whatever the local player's render mode; the ghost's own client is not sent his opacity at all (his entity is
  untouched for himself). Today no other player in the game is drawn translucent, so the v_ rule touches only ghosts in practice.

### Scope and assumptions

- **In:** a "no progress" rule for every bot walk toward a goal and what the bot does then (P15cg.1); the ghost's body hidden from his teammates and
  his name, health and armour shown to them (P15cg.2); the local v_ model drawn at the local player's opacity (P15cg.3).
- **Out:** editing waypoint files (`.pwf` are third-party, never written by the game); the Special Force view of a ghost (unchanged unless Q7 says
  otherwise); bot senses against ghosts (P15cf.9 / .10 unchanged); NPC navigation in single-player (unless Q5 says otherwise).
- **Single-player / multiplayer.** Bots exist only in multiplayer (the 2026-12-03 exception), Ghost is multiplayer only (P15cf decision 14). The v_
  rule is a general rendering rule and holds in both; single-player shows no change because no player there is translucent (a smoke check).
- **Anti-wallhack (P13q)** stays: P15cg.2 makes it stronger (a ghost's body is sent to nobody); a teammate's position is already his team's knowledge
  (minimap), so sending it for the label is no new leak to the enemy.
- **Waypoints always win (P15cb, R1):** the reroute works on both navigation sources (a `.pwf` and the navigation mesh); the evidence shows the
  waypoints-win case (de_dust2_cz) and keeps `TestNavSourcePriority` passing.

### Constraints that affect the stack

- None new: PrimeXT game code and the stock engine; no menu change; `tf_version.h` is not changed by an agent (if the architect finds that the minimum
  client version must change, that is a question for the human).

### Open questions (14 of 14 resolved by the human 2026-12-23; the recommendation under each was approved as written)

Bot: stuck -> another route (P15cg.1)
- [x] **Q1 "A long time".** When is a bot "stuck for a long time"?
  **Answer (human 2026-12-23, the recommendation):** a bot walking toward a goal whose remaining route to that goal has not shrunk by at least 1 m (39 u) for **8 s**, while it means to
  move (not while it holds, camps, guards, plants / defuses, fights, waits for a teammate, or stands at its goal). This sits beside today's short
  8 u / 1 s rule (jump and strafe, then avoid the link), which stays.
- [x] **Q2 Which walks.** **Answer (human 2026-12-23, the recommendation):** every walk toward a goal, in every game play and on every map: mission walks (to a bomb site, the dropped
  bomb, the VIP, a hostage later, a rescue / escape zone), roam, hunt, flee, guard and cover moves. The P15bc.2 roam rule (15 s within 64 u) is folded
  into the new rule.
- [x] **Q3 "Another route".** What does the bot avoid, for how long, and who learns it?
  **Answer (human 2026-12-23, the recommendation):** the bot avoids the stretch of route it failed on (the link or links where it lost progress) **for the rest of the round** and plans a
  route to the **same target** that does not use it. The failure is also reported to the map's shared learning that exists today, so when two
  different bots fail the same spot, every bot avoids it **for the rest of the map** (a `TF...` log line names it so a waypoint can be fixed by hand).
  The waypoint file itself is never changed.
- [x] **Q4 No other route.** If there is no route to that target without the failed stretch?
  **Answer (human 2026-12-23, the recommendation):** the bot picks **another target of the same mission** when one exists (the other bomb site, another VIP escape route, another
  spawn exit); if none exists, it tries the original route again once (a fresh attempt at the jump), and after a second failure waits 5 s and repeats
  the whole cycle, never giving up the mission. No teleport, no suicide.
- [x] **Q5 NPCs too?** Single-player NPCs walk on the same navigation. **Answer (human 2026-12-23, the recommendation):** **bots only** in this task (the human's words say "bot"); NPCs
  later if the human wants it.
- [x] **Q6 The de_dust2_cz jump at node 396.** The reroute hides the symptom; the jump itself may be a bot-side jump bug. **Answer (human 2026-12-23, the recommendation):** the architect
  also finds why the jump fails; if the cause is in the bot's jumping (not the waypoint), fixing it is in scope; the reroute rule is required either
  way. Pass mark: no Rebel bot stays near the T spawn exit of de_dust2_cz for more than 8 s + re-plan time with a site A plan; each reaches a site.

Ghost: hidden from his teammates (P15cg.2)
- **CHANGE (human 2026-12-24, verbatim): "I don't want the teammate completely hidden to Rebel, the rebel will see the same thing as Special force sees".** Q7, Q9 and Q10 below are
  superseded: a Rebel (teammate, spectator, dead, kill-cam watcher) sees a ghost exactly as the Special Force do; the 40 % view is replaced by that rule, not by "not sent". Q8 (the name,
  health and armour tag at the ghost's head, also while he is not drawn) stays. The 40 % / 102 test pins now expect the Special Force amounts.
- [x] **Q7 Who no longer sees the body.** **Answer (human 2026-12-23, the recommendation):** the body of a living ghost (with his weapon in hand, shield, C4 on the back, back weapon) is
  **sent to no human client except himself**, still or moving: Rebel teammates no longer see him at 40 %. The **Special Force view is unchanged**
  (not sent when still, 5-10 % when moving, 10 % after a knife attack): "completely hidden" applies to his own team. Blood, a thrown flashbang, a
  dropped or planted C4 stay visible to everyone as today. No shadow, as today.
- [x] **Q8 Where the name and HP / armour show.** **Answer (human 2026-12-23, the recommendation):** the **existing overhead teammate tag** (P15ca.20: name, health bar, armour bar) at
  the hidden ghost's head position, the server sending his position, health and armour to his **Rebel teammates only**. Same rules as any teammate's
  tag: within 52 m, on screen, hidden behind a wall, not in the kill cam or a scope; it moves smoothly with him and goes away when he dies. (Other
  options: a tag shown through walls, or a HUD list of the ghost teammates with their health and armour.) The minimap shows teammates as today.
- [x] **Q9 Spectators, dead players, the kill cam.** **Answer (human 2026-12-23, the recommendation):** a Rebel spectator or dead Rebel sees ghosts as a Rebel teammate (no body, the
  tag); a Special Force spectator and a pure spectator (no team) see them as the Special Force do (unchanged); in the kill cam and the final kill cam no
  watcher sees a ghost's body except under the Special Force rule (5-10 % when moving), and there is no tag (the kill cam has none today). A spectator
  watching a ghost in the chase camera sees no body (the spectator bar names the watched player as today).
- [x] **Q10 Tests that change.** The self-tests that pin the teammate opacity 40 % (renderamt 102, P15cf.7) change to "not sent". **Answer (human 2026-12-23, the recommendation):**
  approve the change.

Ghost: the view model takes the player's opacity (P15cg.3)
- [x] **Q11 Which opacity.** The ghost's body is not drawn at all when still, 5-10 % when moving. **Answer (human 2026-12-23, the recommendation):** the v_ model (arms and weapon, the
  shield or flashbang in hand too) takes **exactly the opacity the Special Force see** at that moment: **not drawn when still**, 5 % at walk speed or
  below to 10 % at a full run, 10 % for 1 s after a knife attack; the change follows his speed at once, as the body does. Warning: a still ghost then
  sees no weapon at all and a moving one barely sees it (the crosshair stays). No floor for now (human 2026-12-23); the documented fallback if it plays
  badly is a floor (the v_ never below 20 %).
- [x] **Q12 Only ghosts or any translucent player.** **Answer (human 2026-12-23, the recommendation):** a **general rule**: the local v_ model is drawn at the local player's own opacity,
  whatever makes him translucent (today only a ghost; a future effect or a map that makes a player translucent gets it for free). A player drawn
  opaque keeps an opaque v_ model (no change for anyone else, in single-player or multiplayer).
- [x] **Q13 Watching a ghost's first-person view.** **Answer (human 2026-12-23, the recommendation):** a spectator in the first-person (in-eye) view of a ghost, and a kill-cam watcher
  whose killer was a ghost, see the ghost's v_ model at the opacity the ghost himself saw at that moment (recorded in the kill cam).

Order
- [x] **Q14 Build order.** The three are independent. **Answer (human 2026-12-23, the recommendation):** **P15cg.3** (view model opacity, smallest), **P15cg.2** (ghost hidden from
  teammates, uses the same per-viewer opacity code), then **P15cg.1** (bot reroute: needs the investigation of the node 396 jump); P15cg.1 may run in
  parallel with the other two (no shared files expected). All **Must**.

### Approval

- [x] Goal approved by the human, 2026-12-23 ("approve", relayed by the coordinator). Feature list approval delegated to the main session.

### P15cg.4 addition (2026-12-24): in a Ghost match only the ghosts may use a shield

- **Request (human 2026-12-24, verbatim):** "In addition, in Ghost gameplay, Special Force cannot use Shield, only Ghost can"
- **Status:** **6 of 6 questions resolved. APPROVED.** Q15 to Q17 were answered to the human by the main session and are treated as approved; Q18 to
  Q20 are product-owner defaults, approved by the main session on 2026-12-24 (the human authorised the main session to approve the goal and the
  feature list). Feature F15cg.4 in `features.md`, task folder `p15cg4-ghost-shield-rebels-only/`.
- **Goal:** the shield becomes a ghost's tool only. In a Ghost match no Special Force player (human, bot or the VIP) carries or uses a shield, so the
  Special Force fight the ghosts with guns and cannot turtle behind a shield; the Rebels keep the shield exactly as P15cf.6 gives it.
- **What exists (facts for the architect to confirm):** P15cf.6 filters a Rebel's loadout at spawn (`tf_ghost_rules::FilterLoadout`) and refuses his
  pick-ups (`tf_ghost_server::WeaponBanned`, through the mode's `WeaponBanned`, the same hook as the as_ ban list `tf_vip_rules`); it returns "not
  banned" for every Special Force player. Special Force bots may be drawn as shield carriers (P15bb.6 / P15bc.1, the shield kit). The VIP's fixed kit
  on as_ maps holds the ballistic shield (P15ba.3). The shield is allowed for the Rebels on de_ and cs_ maps, not on as_ maps (P15cf.6).
- **Scope:** Ghost matches only, multiplayer only (Ghost is multiplayer only). Default, Team Deathmatch, Free For All and single-player are unchanged.
  No change to the loadout menu, the points or the Rebels' rules.

Open questions (6 of 6 resolved)
- [x] **Q15 The Special Force loadout at spawn.** **Answer (main session to the human 2026-12-24, approved):** a shield in a Special Force player's
  loadout is removed at spawn in a Ghost match; its points are not refunded and nothing is added in its place.
- [x] **Q16 Pick-ups.** **Answer (main session to the human 2026-12-24, approved):** a Special Force player cannot pick up a shield from the ground
  (a dropped shield, a weaponbox) or a map armoury, including a shield a dead ghost dropped.
- [x] **Q17 Bots and the Rebels.** **Answer (main session to the human 2026-12-24, approved):** Special Force bots never take a shield (no shield
  carriers drawn, none picked up); the Rebels (ghosts) keep the shield as now; every other game play is unchanged.
- [x] **Q18 What the Special Force player gets instead.** **Answer (product-owner default, approved by the main session 2026-12-24):** the rest of his
  loadout unchanged: his secondary, his grenades (explosive and flashbangs, with their counts), his armour and his melee weapon (the knife when the
  melee entry is missing or rejected); his Primary slot stays empty. He spawns holding the weapon he would hold today when his loadout has no primary.
  A `TFGHOST equip` log line names the removed shield, as P15cf.6 does for the Rebels.
- [x] **Q19 The menus.** **Answer (product-owner default, approved by the main session 2026-12-24):** no menu change. The loadout menu does not know the
  game play or the team (P15cf.6 left it unchanged too): a player can still choose the shield in his profile, which every other game play uses, and the
  rule applies at spawn. Create Server is unchanged (it has no per-team weapon setting). No on-screen message.
- [x] **Q20 The VIP.** On an as_ map the VIP is a Special Force player whose fixed kit holds the shield. **Answer (product-owner default, approved by
  the main session 2026-12-24):** the human's rule covers every Special Force player, so in a Ghost match the VIP's kit has **no shield** (the rest of
  his kit is unchanged, and he cannot pick one up). Outside Ghost the VIP keeps his shield as today. The ghosts have no shield on as_ maps either
  (P15cf.6), so an as_ Ghost match has no shield at all. If the human wants the VIP exempt, that is a one-line change of this decision.

- [x] P15cg.4 goal approved by the main session on 2026-12-24 (authorised by the human).

### P15cg.5 addition (2026-12-24): a player is never killed by another player's spawn

- **Request (human 2026-12-24):** "Fix that" (to the main session's diagnosis: the human joined the Rebels in Ghost on de_dust2_cz with 16 players and was killed as
  the round started). Bug fix, approved by the human via the main session; no product-owner or architect pass. Task folder `p15cg5-spawn-no-telefrag/`.
- **Goal:** no spawn ever damages a player. A spawn spot counts as taken only while a living player is within 64 u; when every spot is taken the least crowded one is
  used and nobody is hurt. Multiplayer only (single-player has no deathmatch spawn pick); every team game play, the classic deathmatch and Free For All follow it.
- [x] P15cg.5 goal approved by the main session on 2026-12-24 (authorised by the human).

### P15cg.6 addition (2026-12-24): a ghost holding the shield is as invisible as a ghost holding the knife

- **Request (human 2026-12-24):** "Why I cannot be invisible when hold the shield (I'm ghost)", then "I use knife and shield at my back, but I cannot be invisible." Bug fix, approved by the human via the main session; no product-owner or architect pass. Task folder `p15cg6-shield-ghost-invisible/`.
- **Goal:** a faded ghost and the gear he holds or carries (the ballistic shield on his back) stay at 5 - 10 % (not drawn when still) even under a dynamic light; the studio dynamic-light pass scales by the entity opacity.
- [x] P15cg.6 goal approved by the main session on 2026-12-24 (authorised by the human).

### P15cg.7 addition (2026-12-24): a ghost's knife hit kills at once

- **Request (human 2026-12-24):** "I want ghost to 1 hit one kill because game is unbalance." Reading approved by the main session on the human's behalf: in a Ghost match any hit from a ghost's melee weapon kills the Special Force player or bot it hits. Task folder `p15cg7-ghost-one-hit-kill/`.
- **Goal:** slash and stab, human or bot ghost, kill through any health and armour; teammates, other game plays and the Special Force knife unchanged; the shield bash is not included (it is not a melee hit yet).
- [x] P15cg.7 goal approved by the main session on 2026-12-24 (authorised by the human).

### P15cg.8 addition (2026-12-24): no "Mem_FreeBlockBig: not allocated or double freed" on a map change or quit

- **Request (human 2026-12-24, real game screenshot):** Xash Error "Mem_FreeBlockBig: not allocated or double freed (free at ...\client\render\gl_studio_init.cpp:349)"; "If it is the bug, fix it". Bug fix, approved by the main session; no product-owner or architect pass. Task folder `p15cg8-model-instance-crash/`.
- **Goal:** the renderer's model instances are never shared, stale or missed across a map change: the game DLL's entities (back weapons, kill cam replay) drop their handles when the instances are destroyed, a handle is used only by its owner, and every sweep of the sparse instance list reaches every live element. Not reproduced on the unfixed build; the definite defects are fixed.
- [x] P15cg.8 goal approved by the main session on 2026-12-24 (authorised by the human).

---

## P15ck: dynamic sky and weather

- **Status:** APPROVED by the human 2026-12-25 (13 of 13 questions resolved, decisions D1 to D9 made by the product owner under the human's
  pre-approval). Goal, answers and decisions: `dynamic-sky-weather/goal.md`; design basis: `dynamic-sky-weather/proposal.md`; features:
  `dynamic-sky-weather/features.md`; task folders `dynamic-sky-weather/p15ck1-*` to `p15ck10-*`.
