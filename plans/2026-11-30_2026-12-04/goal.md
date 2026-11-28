# Goal: P10 — Dynamic crosshair with a real accuracy model

Status: **APPROVED by the human on 2026-11-28.** Open questions: **9 of 9 resolved.**
Feature list: `features.md` (F10.1-F10.5). Tasks: `p10a-accuracy-model/`, then `p10b-dynamic-crosshair/`.

Requested by the human on 2026-11-28 (verbatim):

> "I want to have a dynamic crosshair instead of a static crosshair in half life. I want to have 3 type
> of crosshair: normal counter strike crosshair, Normal counter strike crosshair with dot at the center,
> a circle dynamic crosshair with dot at the center."

Task folders: `p10a-accuracy-model/` then `p10b-dynamic-crosshair/` in this sprint (P9 minimap shares
this sprint).

## Goal

Replace Half-Life's static crosshair with a Counter-Strike-style dynamic crosshair that tells the
player the truth about where their shots can land. Today every Tactical Force weapon fires with a fixed
spread cone, so standing still, running, jumping and spraying are equally accurate. The outcome is a
tactical shooting feel: being still, crouching and firing in short bursts are rewarded; running,
jumping and holding the trigger are punished. The crosshair shows the player that, live.

## Already decided (human answers to the architect's Q1-Q10, 2026-11-28)

1. **Real accuracy, not just visuals.** Bullet spread really grows while moving, while airborne/jumping
   and while firing, and shrinks while crouching. The crosshair displays that spread.
2. Per-weapon values (wording to confirm, see OQ1).
3. **Zoomed views** (crossbow scope, Python zoom in multiplayer, etc.) keep the stock zoom crosshair.
4. Crowbar, satchel, snark, tripmine, egon, gauss get a crosshair (what "dynamic" means for them, see OQ2).
5. **Three styles only:** (a) CS crosshair, (b) CS crosshair + centre dot, (c) dynamic circle + centre
   dot. No stock Half-Life crosshair fallback. Settings proposed by the architect: style, size,
   thickness, gap, colour, alpha, outline, dot size, dynamic on/off. Where they are set, see OQ3.
6. `crosshair 0` hides the new crosshair too.
7. Widen and recover amounts **copy Counter-Strike 1.6** behaviour and values. Refinement (P10a
   OQ-A1/A2/A4, 2026-11-28, human accepted the defaults): where CS has no term (MP5 Navy movement and
   crouch, M3 state and sustained fire), Tactical Force adds factors taken from CS's crosshair rules,
   and the Shotgun does not widen under sustained fire. See `p10a-accuracy-model/description.txt`.
8. Hidden while dead, spectating, and during intermission.
9. No "on target" / aim-assist indication.
10. Test on **de_crossfire** as a multiplayer listen server is enough.

## Scope & assumptions

In scope:
- An accuracy model for the player's bullet weapons that reacts to movement speed, being airborne,
  crouching and sustained fire, in **single-player and multiplayer**.
- The three crosshair styles, drawn on the HUD, reacting live to the current spread.
- Player settings for style and appearance, saved between sessions.
- Hiding rules: `crosshair 0`, dead, spectator, intermission, zoomed (stock zoom crosshair shown instead).

Assumptions (correct me if wrong; they are not questions):
- Only the local player's weapons change. NPC/monster accuracy (HGrunts, Barney, turrets, Apache) is untouched.
- In multiplayer the server decides where bullets go; the crosshair on each client must agree with
  what the server uses, including with client-side weapon prediction on.
- Settings are per player (client side); a server cannot force another player's crosshair style.
- No new art assets are required; the crosshair is drawn, not a sprite sheet.
- Windows x64 only, as for the rest of the mod.
- No change to the engine (stock Xash3D FWGS). Game-code changes go to `redplane/PrimeXT`
  (`tf/<slug>` from `tf-base-4`), then a gitlink bump PR in `hl`.

Out of scope:
- CS-style recoil / view-kick patterns (the camera jumping up while spraying), unless OQ6 says otherwise.
- New weapons, weapon balance beyond spread, damage changes.
- Hit markers, damage indicators, aim-assist feedback.
- Changing the stock zoom/scope overlays.

## Constraints that affect the stack

Facts only; the architect chooses the approach.
- Real accuracy affects shooting, which the server owns in multiplayer and the client predicts, so this
  is not a HUD-only change.
- Half-Life already uses **different fixed spreads in single-player and multiplayer** for some weapons
  (for example the MP5 is tighter in single-player than in multiplayer). See OQ5.
- Half-Life weapons are not CS weapons, so "copy CS 1.6 values" needs a mapping from each HL weapon to a
  CS weapon (or a generic profile). See OQ1.

## Open questions

All nine were resolved by the human on 2026-11-28 with the reply "defaults are fine": each question
takes its suggested default.

- [x] **OQ1 — Per-weapon values and the CS mapping.** You answered "Yes" to per-weapon values. I read
  that as: each weapon has its own spread, widening and recovery, copied from the closest CS 1.6
  weapon. Is this mapping right, or do you want a different one?
  - Glock 9mm → CS Glock-18 (secondary rapid fire → Glock-18 burst/less accurate)
  - .357 Python → CS Desert Eagle
  - MP5 → CS MP5 Navy
  - Shotgun → CS M3 (pellet pattern still widens/shrinks with movement and crouch)
  - Default suggestion if you just say "yes": use this mapping.
  - **Answer (2026-11-28):** default. Use the mapping above.
- [x] **OQ2 — Crosshair on non-bullet weapons.** You answered "crosshair" for crowbar, satchel, snark,
  tripmine, egon, gauss. Which do you want?
  - (a) They show the chosen style but it **reacts to movement only** (widens when running/jumping,
    tighter when crouching), as a visual cue, with no accuracy change since they do not fire bullets.
  - (b) They show the chosen style **fixed at its resting size** (static, never moves).
  - Also: should the same rule cover the other projectile weapons not in your list (crossbow unzoomed,
    RPG, hornet gun, hand grenade, MP5 grenade launcher)? Suggestion: (a) for all of them.
  - **Answer (2026-11-28):** default. (a), for all of those weapons: the crosshair reacts to movement
    only, with no accuracy change.
- [x] **OQ3 — Where settings are changed.** Console variables only, or also a page/section in the
  in-game Options menu (style picker, sliders, colour)? Suggestion: console now, menu as a separate
  later task.
  - **Answer (2026-11-28):** default. Console only in this sprint; an Options menu page is deferred
    to a later task.
- [x] **OQ4 — Defaults.** Which style is the default for a new player, and which default colour?
  Suggestion: style (a) CS crosshair, CS green, dynamic on.
  - **Answer (2026-11-28):** default. Style (a) CS crosshair, CS green, dynamic on.
- [x] **OQ5 — Single-player vs multiplayer values.** HL today uses tighter spread in single-player.
  Should the new accuracy use the **same CS values in both modes**, or keep single-player more forgiving?
  Suggestion: same values in both (simpler, consistent); note that single-player campaign becomes harder
  when moving.
  - **Answer (2026-11-28):** default. The same CS values in single-player and multiplayer.
- [x] **OQ6 — CS recoil / view kick.** "Copy CS" for widen/recover: does that include CS's camera kick
  while spraying (view climbs up), or only the spread and crosshair? Suggestion: spread and crosshair
  only; keep HL's existing view punch.
  - **Answer (2026-11-28):** default. Spread and crosshair only; Half-Life's view punch is kept.
- [x] **OQ7 — How exact must the crosshair be?** In CS 1.6 the line crosshairs are an approximation of
  spread, not an exact boundary. Which do you want?
  - (a) All three styles are an **exact** indicator: nearly all shots land inside the gap/circle.
  - (b) Line styles **move like CS** (approximate); the circle style is exact.
  Suggestion: (b). Either choice becomes a measurable acceptance test (shots on a wall vs drawn size).
  - **Answer (2026-11-28):** default. (b): the line styles move like CS, the circle style is exact.
- [x] **OQ8 — Split into tasks.** Proposed order (each its own PrimeXT PR + gitlink bump):
  - P10a — Accuracy model: weapon spread reacts to movement, air, crouch and sustained fire (SP + MP),
    no HUD change yet; verifiable by shot groups on a wall.
  - P10b — Dynamic crosshair HUD: three styles, settings, hiding rules, driven by P10a's spread.
  - (P10c — Options menu page, only if OQ3 asks for it.)
  OK, or one combined task?
  - **Answer (2026-11-28):** default. P10a, then P10b. No P10c: the menu page is deferred (OQ3).
- [x] **OQ9 — Visual mockup gate.** For P9 you approved a mockup before code. Do you want a mockup of
  the three styles (resting, running, spraying) to approve before implementation? Suggestion: yes,
  quick and cheap.
  - **Answer (2026-11-28):** default. Yes, a mockup gate before P10b implementation.

## Approval

- [x] Approved by the human on 2026-11-28. Reply (verbatim): "defaults are fine". It resolved OQ1-OQ9
  with their suggested defaults and approved the goal.

---

# Goal: P11 — Counter-Strike-style weapons: remove the Half-Life weapons and the HEV suit, add the HK USP, drop and slots

Status: **APPROVED by the human on 2026-11-28** (confirmed by the human 2026-11-28). Open questions:
**19 of 19 resolved** (OQ-P1 to OQ-P11, OQ-E1 to OQ-E4 for the P11e addition, and OQ-F1 to OQ-F4
for the P11f addition).
Feature list: `features.md` (F11.1-F11.6). Tasks, in order: `p11a-remove-hl-weapons/`,
`p11b-remove-hev-suit/`, `p11c-hk-usp/`, `p11d-weapon-drop-and-slots/`, `p11e-hkusp-tracer/`,
`p11f-chambered-round/`. Design: the P11 section of
`architecture.md` and each task's `architecture-design.md`.

Requested by the human on 2026-11-28 (verbatim extracts; the full wording is in each task's
`description.txt`):

> "Remove all Half-Life weapons."
> "Remove the HEV suit feature. Players start with 100 HP by default. That means no suit pickup or
> requirement, no HEV armor or charger dependency, no HEV voice/HUD gating."
> "Damage, recoil and spread match the CS 1.6 HK USP (unsilenced)." "It sits in the Secondary slot (key 2)."
> "Pressing G (a `drop` command) drops the current weapon on the ground, and it can be picked up again."
> "A player can carry one primary weapon and one secondary weapon."

## Goal

Turn Tactical Force from a Half-Life arsenal into a Counter-Strike-style loadout. The Half-Life weapons,
their ammo and the HEV suit go away, so every player starts like a CS player: 100 HP, no armour, a pistol.
The first Tactical Force weapon, the HK USP, plays like the CS 1.6 USP. Players can drop and pick up
weapons and carry at most one primary and one secondary, so loadouts stay tactical. The weapon, ammo and
slot rules are reusable, so later weapons are added as data and assets, not new systems.

## Already decided (human, 2026-11-28)

1. **All Half-Life player weapons and their ammo are removed**, in single-player and multiplayer. The game
   removes their entities from maps at load, on purpose, from an explicit list (OQ-P6). Wall-mounted
   tripmines, snarks placed as monsters and rocket turrets are world entities and stay.
2. **The HEV suit is removed entirely.** Players have 100 HP and no armour. No suit pickup, no suit
   requirement, no HEV voice, no HUD gating by the suit.
3. **HK USP** in the Secondary slot (key 2), CS 1.6 unsilenced behaviour, using the downloaded addon model
   (which replaces the CS P228 and uses its animation sequences). It uses a new **.45 ACP** ammo type,
   designed as data. Players spawn with it (OQ-P1).
4. **G drops the current weapon**; it can be picked up again. One primary and one secondary per player.
   On death in **multiplayer** both weapons drop (OQ-P7). **Single-player** has no death drop (OQ-P10).
5. **Personal home use (OQ-P5).** Valve/CS-derived and addon assets stay on dev installs only, reached
   through an import script, and are never committed.

## Scope & assumptions

In scope:
- Removing the 14 Half-Life player weapons and their ammo pickups from every way of getting them (maps,
  `give`, impulse 101, map equipment entities, multiplayer spawn, NPC drops).
- Removing the HEV suit, its armour, its voice and every suit requirement (HUD, flashlight, pickups).
- The HK USP and the .45 ACP ammo type and pickup.
- Drop (G), pick-up, the one-per-slot rule, and the multiplayer death drop.
- A dev-only asset import step for the USP, ammo and HUD files.

Assumptions (not questions):
- Half-Life maps must keep loading and playing with no engine error, even though they place removed items.
- NPC weapons, NPC damage and NPC accuracy are unchanged. NPCs no longer drop Half-Life weapons.
- The P10a accuracy model and the P10b crosshair stay and serve the USP and future weapons.
- Windows x64 only; no engine change; game code through the PrimeXT fork (`tf-base-10` to `tf-base-13`).

Out of scope:
- Primary weapons themselves (only the slot rule is built for them).
- CS Kevlar/helmet armour, buy menus, money, the silenced USP, per-weapon movement speed.
- A "use" key pick-up, dropping ammo or grenades on their own.
- Redistributable replacement assets (personal use, OQ-P5).

## Constraints that affect the stack

Facts only; the architect chose the approach.
- The assets come from third parties (a downloaded addon with no licence, and a local Counter-Strike
  install), so they can only live on a developer's own install.
- Half-Life maps place the removed weapons, ammo and suit, and some map logic may wait for a pickup that
  no longer exists (accepted, OQ-P6).

## Open questions

All eleven were resolved on 2026-11-28 (confirmed by the human 2026-11-28). OQ-P1, P3, P4, P8, P9, P10 and P11
take the architect's default; OQ-P2, P5, P6 and P7 were answered.

- [x] **OQ-P1 — Spawn loadout.** **Answer:** default. Every spawn in SP and MP gives the USP with 12 rounds
  loaded and 24 in reserve.
- [x] **OQ-P2 — USP fire sound.** **Answer:** the CS stock unsilenced USP sound, renamed to
  `hk-usp.wav` in the hk-usp weapon sound folder.
- [x] **OQ-P3 — Hitgroup multipliers.** **Answer:** default. CS player multipliers (head x4, stomach x1.25,
  legs x0.75, chest and arms x1) for bullets hitting players; NPC hitgroups unchanged.
- [x] **OQ-P4 — The model's inspect animation.** **Answer:** default. Not used.
- [x] **OQ-P5 — Release assets.** **Answer:** personal home use. Assets stay dev-install only; no task for
  redistributable assets.
- [x] **OQ-P6 — Half-Life weapon and ammo entities in maps.** **Answer:** removed by code at map load,
  from an explicit list (the suit and batteries use the same list).
- [x] **OQ-P7 — Multiplayer death drop.** **Answer:** both the primary and the secondary drop, each with its
  ammo, each staying for the server's weapon stay time.
- [x] **OQ-P8 — Walking over a weapon whose slot is full.** **Answer:** default. Nothing is picked up,
  ammo included; the weapon stays on the ground (CS behaviour).
- [x] **OQ-P9 — Default G bind.** **Answer:** default. G is bound to `drop` once, only if nothing is bound
  to `drop` yet.
- [x] **OQ-P10 — Single-player death drop.** **Answer:** default. Nothing drops on death in single-player.
- [x] **OQ-P11 — Reserve ammo that no dropped weapon uses, on a multiplayer death.** **Answer:** default.
  It is lost, as in CS; the player respawns with the default loadout.

## Approval

- [x] Approved by the human on 2026-11-28 ("approve both"): the P11 feature set, the architect's design,
  and the defaults OQ-P1 to OQ-P11, with OQ-P5 resolved as personal use.

## P11e addition — HK USP tracer (2026-11-28)

Reported by the human on 2026-11-28 (verbatim): "the bullet trace does not come from the HK USP barrel
(v model); the tracer line is long, I want it shorter and the start position should be a bit further
from the pistol barrel".

Goal: each USP tracer visibly leaves the pistol's barrel, a little in front of the muzzle, as a short
streak to the impact point, in first person, third person and for other players. Feature F11.5, task
`p11e-hkusp-tracer/`, after P11d. Out of scope: tracer colour and width, the shell ejection origin, and
the engine's own tracer settings.

Open questions: **4 of 4 resolved** (the human approved the design and its defaults on 2026-11-28,
"approve").

- [x] **OQ-E1 — Tracer frequency.** **Answer:** a tracer on every shot.
- [x] **OQ-E2 — Default values.** **Answer:** start offset 32 units, length 64 units, speed 6000, as the
  console settings `tf_tracer_offset`, `tf_tracer_length` and `tf_tracer_speed`. The human tunes them
  live.
- [x] **OQ-E3 — Shell ejection origin.** **Answer:** out of scope (a possible follow-up).
- [x] **OQ-E4 — Attachment convention.** **Answer:** yes. "Attachment 0 = muzzle, attachment 1 = shell
  ejection" is added to the asset convention in `CLAUDE.md`.

- [x] Approved by the human on 2026-11-28 ("approve").

## P11f addition — round in the chamber (2026-11-28)

Requested by the human on 2026-11-28 (verbatim; the message was cut off at the end): "in
CBasePlayerWeapon, there must be a protected readonly property to specify that the weapon could have one
bullet in chamber or not. If the value is true, when weapon has bullet in clip and it is reloaded, the
number of bullet will add 1 more because of 1 bullet in chamber. For HK USP, it has"

Goal: weapons can keep one round in the chamber, set per weapon and fixed. A chamber weapon reloaded with
rounds still loaded holds magazine + 1; reloaded from empty it holds the magazine. The HK USP has a chamber,
so it holds up to 12 + 1. This is a deliberate deviation from CS 1.6, which has no chambered round (see
the F11.3 change note). Feature F11.6, task `p11f-chambered-round/`, after P11e. Out of scope: separate
tactical and empty reload animations, magazine-based ammo, a chamber-check key.

Open questions: **4 of 4 resolved** (the human approved the design and its defaults on 2026-11-28,
"approve").

- [x] **OQ-F1 — The cut-off message ("For HK USP, it has …").** **Answer:** the USP has a chamber: 12 + 1.
- [x] **OQ-F2 — Fresh weapons and the spawn loadout.** **Answer:** a fresh USP has 12 loaded; one reload
  tops it up to 13.
- [x] **OQ-F3 — Tactical vs empty reload.** **Answer:** one reload animation and the same 2.7 s for both.
- [x] **OQ-F4 — Existing tests.** **Answer:** no existing test changes.

- [x] Approved by the human on 2026-11-28 ("approve").
