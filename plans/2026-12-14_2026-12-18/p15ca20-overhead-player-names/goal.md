# Goal: P15ca.20 - teammate names above their heads, no more crosshair name readout

Status: **APPROVED on 2026-12-20** by the human ("Approve"). Open questions: **6 of 6 resolved** (human, 2026-12-20).
Feature list: `../features.md` (P15ca.20, F15ca.20). Task folder: this folder (`description.txt`).
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (the sprint of today, Sunday 2026-12-20, by the Monday-to-Friday
rule; the P15ca series lives here). Numbering: P15ca.20 (P15ca.19 is the latest). Once approved, this folder becomes the task
folder (`description.txt` added here) and `../features.md` gets F15ca.20.

## The human's request (2026-12-20), verbatim

"I want to display the player's name above his head when the player is in my view. So remove the player's name behavior when
I point the crosshair at him. In short, from now on, I don't want to point the crosshair at a player just to know his name.
The player's name color must be the same as team color. In FFA, we will not see the player's name like that."

## Answers the human already gave (2026-12-20, to the architect's questions)

1. Enemies: **teammates only.** Only teammates get an overhead name; enemies show nothing.
2. Classic deathmatch (Default game play on a map with no known prefix, or `tf_mode classic`; no teams): first answered "names in
   the plain HUD colour", **replaced on 2026-12-20 by Q1: no names at all in classic** (like FFA).
3. The teammate "Health: x% / Armor: y%" text shown today when the crosshair is on a teammate: **"Health as progress bar"**:
   the teammate's health is shown as a progress bar with his overhead name, instead of the crosshair text (Q4: armour too).
4. Distance: **52 m cutoff** (2048 u, the old crosshair trace range): only players within it get a name.

## Facts found in the code today (for the architect, who confirms them)

- The crosshair readout is built on the server in `CBasePlayer::UpdateStatusBar` (`game/primext/server/player.cpp` ~1694): a
  2048 u trace from the eyes; on a player it sends the name and, for a teammate, "Health: x%" and "Armor: y%". The client draws it
  in `client/statusbar.cpp`.
- The team colours already exist and are shared by the kill feed, score display and scoreboard (P15ca.4):
  `tf_tdm_rules::HudColour` / `HudColourForTeamName` (Rebel 255 110 90, Special Force 110 165 255).
- P13q (anti-wallhack) culls players a human client cannot see, but it does not promise the client receives only visible players,
  so "behind a wall" must be decided on the client too.

## Goal

A player never has to aim at a teammate to know who he is: every teammate he can actually see nearby carries his name above his
head in his team's colour, with health and armour bars, and the old crosshair name / health / armour readout is gone for good. Enemies stay
anonymous, and free-for-all and classic deathmatch show no names at all.

## Scope and assumptions

- In: the overhead name with health and armour bars for teammates in every team mode (bomb defuse de_, team rounds on fy_ / aim_ / cs_, VIP
  as_, TDM); bots count as teammates like humans; the VIP is a teammate like any other for his team; the removal of the crosshair
  readout (name, health, armour) for every target, in SP and MP.
- The bars: under the name, a health bar and an armour bar (two bars or one split bar: the architect picks and shows it in
  screenshots), in the teammate's team colour, with a dark empty part so the level reads (Q4, Q5).
- Watching: a dead player on a team sees exactly what a living player of his team would (his teammates' names and bars only). A pure
  Spectator (on no team) sees every player's name in that player's team colour, with health and armour bars, under the same
  visibility and 52 m rules (Q6).
- Shown only when the teammate is alive, on screen, in front of the camera, not hidden by the world (walls, floors, closed doors),
  and within 52 m (2048 u). Never for oneself, dead players or spectators (as targets).
- Hidden while the sniper scope mask is up, during the killcam and the intermission, while the viewer is flashbang-blinded, and
  when the HUD is off (`hud_draw 0`).
- Free-for-all and classic deathmatch: no overhead names, no bars, no crosshair readout (Q1).
- Single-player: nothing (NPCs have no names); the crosshair readout is gone in SP too. This is a SP/MP-parity-compliant rule:
  the removal is identical in both; the overhead names exist only where there are other players (MP).
- Assumptions (kept by the human 2026-12-20, not corrected; the look is tuned by screenshot, per the human's visual-tuning rule): the name keeps a
  readable constant on-screen size at any distance within 52 m; overlapping names in a crowd are simply drawn over each other (no
  stacking or decluttering); "hidden by the world" is judged at the head (a teammate whose head is behind cover shows no name).
- Out: font or size options; a client setting to turn names off; names on enemies; names on NPCs; changes to the kill feed,
  scoreboard or minimap; engine changes.

## Constraints that affect the stack

None beyond the decided stack: client HUD drawing in PrimeXT, Windows x64, SP and MP. Real-game and test builds both carry the
feature (it is gameplay HUD, not debug output).

## Open questions (6 of 6 resolved)

- [x] **Q1. Classic deathmatch: whose names?** Classic deathmatch has no teams, so nobody is a teammate. You said "teammates
  only" and also "names in the plain HUD colour" for classic. Which do you mean?
  (a) classic shows the name of **every** visible player within range, in the HUD colour (every player is treated like a
  teammate there); or (b) classic shows **no** names at all (like FFA).
  *Recommendation: (a), since you gave classic its own colour.*
  **Answer (human 2026-12-20): (b) no names at all in classic, like FFA.** This replaces the earlier answer "names in the plain
  HUD colour".
- [x] **Q2. Classic deathmatch: health bar?** If classic shows names (Q1 a), does it also show each player's health bar under the
  name, or only the name? *Recommendation: name only. Showing an opponent's health would be a gift in a game where everyone is
  an opponent.*
  **Answer (human 2026-12-20): moot; classic shows no names, so no bar.**
- [x] **Q3. Classic deathmatch: 52 m cutoff?** If classic shows names, does the same 52 m (2048 u) limit apply?
  *Recommendation: yes, the same limit everywhere.*
  **Answer (human 2026-12-20): moot; classic shows no names.**
- [x] **Q4. What the bar shows.** The old crosshair text showed health and armour. The new bar shows:
  (a) health only (one bar); or (b) health and armour (two thin bars, or one bar with an armour strip).
  *Recommendation: (a) health only, as you said "Health as progress bar".*
  **Answer (human 2026-12-20): (b) health and armour; two bars or one split bar, the architect picks and shows it in screenshots.**
- [x] **Q5. The bars' colour and place.** (a) the team colour (same as the name), or (b) green when healthy fading to red as health
  drops, or (c) the HUD colour; and is it drawn just under the name (or just above it)?
  *Recommendation: (a) team colour, just under the name, with a dark empty part so the level is readable.*
  **Answer (human 2026-12-20): (a) team colour, under the name, with a dark empty part so the level reads.**
- [x] **Q6. Spectators and dead players watching.** A player who is dead (after the killcam) or who chose Spectator watches the
  match (P15ca.15). What do they see above players' heads?
  (a) the same as a living player of their team: their teammates' names only (a pure spectator, with no team, sees none); or
  (b) every player's name in his own team colour, with health bars (a spectator overview); or (c) nothing while spectating.
  *Recommendation: (a) for a dead teammate (no extra information about enemies), (b) for a pure Spectator who is on no team.*
  **Answer (human 2026-12-20): a dead player on a team sees what a living teammate would; a pure Spectator with no team sees
  every player's name in his team colour with health and armour bars.**

## Approval

- [x] The human approves this goal (Q1 to Q6 answered and the goal approved by the human, 2026-12-20).
