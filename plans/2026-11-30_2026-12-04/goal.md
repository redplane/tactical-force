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

## P11n, P11p and P11o addition — test map, Counter-Strike move speeds, AWP (2026-11-29)

Status: **APPROVED by the human on 2026-11-29** (relayed by the coordinator). Open questions: **16 of 16 resolved (the crosshair-while-zoomed decision added during P11o, 2026-11-29).**
Features: F11.14 (P11n), F11.16 (P11p), F11.15 (P11o) in `features.md`. Tasks, in delivery order:
`p11n-fy-dust-c11/`, `p11p-cs-move-speed/`, `p11o-awp/`. Design: each task's `architecture-design.md`.

Requested by the human on 2026-11-29 (relayed by the coordinator; full wording in each `description.txt`):

> Bring the CS map fy_dust_c11 into the game and use it to test the AWP. Missing resources may come from the
> Counter-Strike install, to the dev install only, never committed.
> A new weapon `weapon_awp`, primary, HUD slot 1, with a CS-style one-level scope; while moving the scoped view is
> a bit blurred, standing still or crouched it is sharp.
> "I want to change the speed of Half life to Counter strike, apply to other weapons as well."

## Goal

Give the team a Counter-Strike test map with long sight lines, make every player move at Counter-Strike speeds
(a base of 250 that a heavy weapon lowers, never to a standstill), and add the first Tactical Force primary weapon, the AWP, with a CS-style
scope whose picture blurs while the player moves, so sniping rewards standing still or crouching.

## Scope & assumptions

In scope: `fy_dust_c11` and its missing textures and sky on the dev install; a base top speed of 250 that a held
weapon can only reduce (by its penalty, down to a minimum walking-speed floor); the AWP, its `.338 Lapua Magnum` ammo,
its scope overlay with the `scope_awp.spr` reticle, its mandatory overlay movement blur and its speed penalty (210 unscoped, 150 scoped).

Out of scope: CS pick-up entities on maps; CS acceleration, stopping and walk speeds; any wider change to
`hud_draw`; wall penetration; a chambered round for the AWP; a second zoom level; committing any third-party file.
The P11 out-of-scope item "per-weapon movement speed" (2026-11-28) is superseded by P11p.

## Constraints that affect the stack

- The map and the AWP assets are third-party (a download with no licence and the local CS install): dev install
  only, through the import script (personal use, OQ-P5).
- The scope-overlay blur must not depend on any player setting (human requirement; since 2026-11-29 only the overlay
  blurs, not the world view).
- The speed change affects every player's movement in single-player and multiplayer, including client prediction.

## Open questions

All answered by the human on 2026-11-29 (relayed by the coordinator).

P11n (test map):
- [x] **OQ-N1 — Import `cstrike.wad`?** **Answer:** no; the map uses none of its textures.
- [x] **OQ-N2 — CS pick-up entities on the map?** **Answer:** ignored (as any unknown CS entity); the AWP is given
  with `give awp`.
- [x] **OQ-N3 — Where the map lives?** **Answer:** the dev install only; never committed.
- [x] **OQ-N4 — The author's `.log` note?** **Answer:** not copied (it holds personal contact data).

P11p (Counter-Strike move speeds):
- [x] **OQ-S0 — Separate task?** **Answer:** yes, P11p, delivered before P11o.
- [x] **OQ-S1 — Speed with no weapon?** **Answer:** 250 ("250 = base speed"), not CS's 240.
- [x] **OQ-S2 — Colt Python speed?** **Answer:** 250 ("since it is a pistol"). HK USP and the dev primary 250 too.
- [x] **OQ-S3 — Other movement settings?** **Answer:** top speed only. HL acceleration, stopping speed and walk speed
  stay; `sv_maxspeed` stays 320. Dead players and observers have no limit.
- [x] **OQ-S4 — Speed model (changed by the human on 2026-11-29, replacing absolute per-weapon speeds):**
  **Answer:** the base speed is 250. Weapons do not set a speed of their own; the held weapon *reduces* the top speed
  from the base by its penalty: USP, Colt and dev primary no reduction (250), no weapon 250, AWP to 210 unscoped and
  150 scoped. A minimum-speed floor applies: however large the reduction, the player always keeps at least a walking
  speed and is never stopped from moving. The exact floor value and the penalty form are the architect's decision.

P11o (AWP):
- [x] **Zoom and fire (OQ-W1, W2, W3, W4, W13):** **Answer:** one zoom level, field of view 40; a scoped shot drops
  the zoom and it returns after the 1.45 s bolt; unscoped spread +0.08; no crosshair unscoped; a dry fire while
  scoped keeps the zoom.
- [x] **Movement (OQ-W5, W15, OQ-S4):** **Answer:** the AWP reduces the base 250 to 210 unscoped and 150 scoped (P11p).
- [x] **Blur (OQ-W6, W7, W8, W16):** **Answer:** soft, fading in and out over 0.15 s, shown while moving: in the air
  or on a ladder, or upright and faster than 10 u/s; crouched is always sharp. Mandatory: no setting can turn it off.
  **Changed by the human during implementation (2026-11-29):** only the scope overlay (the circle and the reticle
  sprite) blurs; the field of view (the world) and the rest of the HUD stay sharp. The blurred overlay never goes
  below 0.25 opacity and the black surround is always fully opaque. The earlier whole-view blur, its
  `gl_posteffects` wording and the 0.45 veil fallback no longer apply.
- [x] **Drawing (OQ-W9, W17, W18) and the view model:** **Answer:** the circle and the black surround are drawn by the
  game and the overlay is always drawn whatever `hud_draw` says; only the overlay ignores `hud_draw`, the rest of the
  HUD is unchanged (OQ-W18 option a). While zoomed the `v_` model is hidden (explicit human requirement).
  **Changed by the human during implementation (2026-11-29):** the reticle is `scope_awp.spr` from the high-resolution
  scopes pack, replacing the code-drawn thin cross lines (and not CS's `ch_sniper`).
- [x] **Crosshair while zoomed (human, during implementation, 2026-11-29):** **Answer:** the Half-Life/dynamic
  crosshair is never drawn while zoomed.
- [x] **Numbers (OQ-W10, W11, W12):** **Answer:** CS values: 115 damage with falloff, 10 rounds plus 30 carried,
  `.338 Lapua Magnum` (`338mag`), 2.9 s reload, no chambered round; one shell 0.55 s after the shot; the model's
  built-in sound names are kept.
- [x] **Existing tests (OQ-W14):** **Answer:** the four existing self-test changes are confirmed. **Added by the human
  during implementation (2026-11-29):** a fifth change, the AWP branch in `TestBoxFate` (`client/tf_weapons_selftest.cpp`).

- [x] Approved by the human on 2026-11-29 (relayed by the coordinator).

## P12 addition — HUD colour and box, minimap rim labels, M3 shotgun, armoury_entity, DefaultMagazines (2026-11-29)

Status: **APPROVED by the human on 2026-11-29** ("accept all", relayed by the coordinator). Open questions:
**38 of 38 resolved**, each with the recommended answer.
Features: F12.1 to F12.5 in `features.md`. Tasks, in delivery order: `p12a-hud-colour-box/` and
`p12b-minimap-no-rim-labels/` (in parallel), then `p12c-default-magazines/`, `p12d-m3-shotgun/`, `p12e-armoury-entity/`.
Task split approved in advance by the human on 2026-11-29 ("just do, I only care about the final result", relayed
by the coordinator).

**Follow-up added 2026-11-29: P12f HUD corner panels (F12.6, `p12f-hud-corner-panels/`).** The human asked:
"Wrap the HP and ammo in the gradient grey box, but it must be like the bottom left (for HP) and bottom right for
Ammo. For now, just leave AC (Armor capacity) at 0 like the screenshot. Make the number smaller, and make sure the
number and icon are aligned at the middle of the gradient grey box." (with a layout-only reference screenshot from
another game). Approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"; earlier
"accept all recommendations"), relayed by the main session. No new open questions: the product-owner's readings
(AC a fixed 0, corner margins, text labels as the row "icon", smaller digits, optional weapon name and silhouette,
P12a look and visibility kept) are recorded as assumptions A1 to A9 in the task's `description.txt`. Depends on
P12a (merged, tf-base-25); the fork branch is cut from the latest tf-base tag when work starts (expected tf-base-28,
after P12e).

**Follow-up added 2026-11-29: P12g AWP recoil and accuracy (F12.7, `p12g-awp-recoil-accuracy/`).** The human
said, after P11o was merged: "I don't see any recoil on the AWP (perhaps the recoil is small). The recoil and spread
of a sniper rifle should be big, to stop the user from spamming bullets. If the user crouches and zooms, the accuracy
will be 95%–98%. If he is standing and zooms, the accuracy will be 92%–98%. Moving will decrease the accuracy to
70%–85%." Approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"), relayed by
the main session. No new open questions: the product-owner's readings are recorded as assumptions A1 to A11 in the
task's `description.txt` (accuracy = 1 - spread / 0.25; worst right after a shot, settling linearly from the end of
the 1.45 s bolt to fully settled at 2.45 s; moving range at the 150 u/s zoomed top speed; unscoped = scoped + 0.08;
air unchanged; an 8-degree upward kick that recovers by the end of the bolt, zoomed or not). Supersedes F11.15's "CS
recoil" and the AWP's CS-tier spreads. Risk flagged to the human: the existing `tf_accuracy_selftest` TestAWP
expectations change. Depends on P11o (merged, tf-base-23) and P10a; delivered after P12f, with the fork branch cut
from the latest tf-base tag when work starts (expected tf-base-29 or later).

**Follow-up added 2026-11-29: P12h ammo panel icon (F12.8, `p12h-ammo-panel-icon/`).** The human said, after P12f
was merged (tf-base-29, hl PR #40): "I don't want the text AMMO. Just display the icon of the ammo, that's enough."
Approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"), relayed by the main
session. No new open questions: the product-owner's readings are recorded as assumptions A1 to A8 in the task's
`description.txt` (the ammo-type icon from each weapon's existing HUD data replaces the "AMMO" label at the start of
the row, vertically centred in the row; soft white, additive, red with the numbers when the weapon is empty; native
size, fitted to the row; no icon -> nothing drawn, the label is not brought back; everything else in the panel
unchanged). All four current ammo icons (.45 ACP, .357 Mag, .338 Mag, 12 gauge) exist on the dev install. Risk flagged
to the human: the P12f `tf_hud_selftest` checks that pin the "AMMO" label geometry change (pre-approved). Depends on
P12f; the fork branch is cut from the latest tf-base tag when work starts (expected tf-base-30, after P12g, giving
tf-base-31).

**Follow-up added 2026-11-29: P12i firing modes (F12.9, `p12i-firing-modes/`).** The human first said: "In
CBasePlayerWeapon there must be a property for the current firing mode, which can be Semi, Full-Auto or Bolt action.
There must be a property for the available firing modes. The current firing mode must be in the supported list (using
bitwise operators). The AWP must be bolt action. For a bolt-action sniper, the player cannot shoot and then reload
immediately: he has to wait for the shoot animation to finish, then press reload." The same day the human revised it:
(1) drop Bolt as a mode: the modes are Semi and FullAuto only, the AWP is Semi, and the shoot-animation rule is not
tied to bolt action; (2) no reload during the shoot animation, for every weapon: a reload starts only once the shoot
animation has finished; (3) an early reload is queued, not dropped, and starts as soon as the animation finishes; any
weapon change before then cancels it, even away and back; (4) Semi means a fresh click for every shot. Both approved
in advance by the human on 2026-11-29 ("just do, I only care about the final result"), relayed by the main session.
No new open questions: the product-owner's readings are recorded as assumptions A1 to A16 in the task's
`description.txt` (single-bit mode flags, a supported mask per weapon type and a current mode per weapon instance;
an unsupported set is refused and an invalid incoming value falls back to the weapon's default; all four weapons Semi;
the block lasts for the shoot animation actually played, about HK USP 0.40 s, Colt 0.74 s, AWP 1.91 s, M3 1.08 s,
re-measured by the developer; several presses queue one reload; a new shot does not cancel the queue but moves it to
the end of its own animation; drop and death also cancel; a dry click and the draw animation block nothing; the
automatic reload of an empty weapon also waits for the animation; the AWP zoom does not resume while a reload is
queued; no mode-switch key or HUD indicator; modes kept across save/load and drop/pick-up, nothing queued survives a
load). Fits P12d: rule 2 only decides when the M3's reload may start; its shell-by-shell flow is unchanged and its "R
ignored during the pump" becomes "queued". Fits P12g: the next AWP shot is still possible at 1.45 s, unzoom on shot,
settle and kick unchanged; only the reload waits until 1.91 s. No interaction with P12h. Risks flagged to the human:
the M3 stops repeating while Fire is held and every weapon's reload after a shot is queued (direct consequences,
pre-approved); the automatic-reload timing and the AWP zoom-resume rule (product-owner readings). Depends on P12g
(code: both change the AWP) and is queued after P12h; the fork branch is cut from the latest tf-base tag when work
starts (expected tf-base-31, giving tf-base-32).

**Follow-up added 2026-11-29: P12j HUD icons and scale (F12.10, `p12j-hud-icons-scale/`).** The human said, after
P12h was merged (tf-base-31, hl PR #42): "Draw the HP and AC information with icons instead of text. The icon must
be aligned at the middle of each row. Also, the information on a wide screen is too small. Draw the HP & AC
information and the ammo information at a size of 25% width and 25% height of the user's current screen size; that
is the maximum size." Approved in advance by the human on 2026-11-29 ("just do, I only care about the final
result"), relayed by the main session. No new open questions: the product-owner's readings are recorded as
assumptions A1 to A11 in the task's `description.txt` (HL's existing health cross and suit icon replace the "HP" and
"AC" labels, ink-centred within 1 px like P12h; 25 % of screen width and height are hard caps, not the target; the
size is keyed to screen height with every row R = round(height / 22.5), i.e. 32 / 48 / 64 / 64 / 96 px at 720p,
1080p, 1440p, 3440x1440 and 4K, health panel 2R, ammo panel R, digits about 2/3 R, margins about height / 67.5;
one shared scale for both panels, shrinking together if a cap binds; equal row heights for every weapon; no visibly
blurry digits or icons, technique left to the architect; hud_scale above 1 multiplies within the caps; P12f/P12h
colours, box, visibility and fallbacks kept). Risks flagged to the human: the P12f/P12h `tf_hud_selftest`
exact-geometry checks change (pre-approved); F12.6's "make the number smaller" is reversed (digits about 32 px at
1080 against P12a's 24 px). Depends on P12f and P12h; queued after P12i, with the fork branch cut from the latest
tf-base tag when work starts (expected tf-base-32, giving tf-base-33).

**Follow-up added 2026-11-29: P12p-P12s firing mode on drop and armoury, scoped-weapon framework, AUG A2, AR-10
(F12.13 to F12.17).** The human asked (relayed by the main session) that a dropped weapon keeps its firing mode, that
a weapon taken new from an armoury starts in Full-Auto when it has it (else Semi), that every scoped weapon behaves
like the AWP when zoomed with its own reticle and only sniper rifles hide the crosshair when not zoomed, and for two
new weapons: the AUG A2 (marksman rifle, Semi and Full-Auto, CS `weapon_aug` armoury index) and the AR-10 (sniper
rifle, Semi only, 30 + 1, CS `weapon_sg550` armoury index), assets from third-party packs on the dev install only.
The architect drafted the tasks without a product-owner pass (`p12p-fire-mode-drop-and-armoury-default/`,
`p12q-scoped-weapon-framework/`, `p12r-aug-a2/`, `p12s-ar-10/`); the human approved their scope on 2026-11-29
("approve all"), including the architect's open-question defaults and the existing self-test changes listed in the
P12r and P12s designs. No open questions remain for the product-owner. Strict order P12p, P12q, P12r, P12s (expected
tf-base-40 to tf-base-43).

Requested by the human on 2026-11-29 (relayed by the coordinator, lightly cleaned up):

> 1. HUD colour: "I don't like the color of the HUD. They are yellow (if I'm correct). I want to use white, or a
>    colour close to white like the one now used for the log text at the top right of the screen. To keep the
>    environment's lighting from affecting the HUD, the HP HUD and the ammo HUD must be drawn inside a grey gradient
>    box with rounded corners."
> 2. Minimap: "Remove the direction labels (North, South, West, East). I don't need them."
> 3. Add a shotgun, weapon_m3 (Counter-Strike's M3). Model and sounds:
>    `C:\Users\Techbank Software\Downloads\benelli_super_90` (third-party; never commit it).
>    - Unlike CS: if the player presses Fire while a shell is being inserted, let that insertion finish, then play
>      the after_reload animation. Once after_reload has finished, the player can click again to fire.
>    - Each shot fires 6 small traces. Within 15 m each trace deals about 15 HP. Damage falls off linearly until
>      50 m. Beyond 50 m each trace deals at least 1 HP.
> 4. Support armoury_entity. For now: weapon_hkusp, weapon_coltpython, weapon_awp and weapon_m3 (after the M3 is
>    added). Map the armoury item index to give the player the correct weapon. The Desert Eagle's index maps to
>    weapon_coltpython.
> 5. Each weapon has a property DefaultMagazines: 5 by default for every item, 3 for the AWP. When a weapon is given
>    to the player, the backpack ammo is clip ammo x DefaultMagazines.

## Goal

Make the HUD readable and neutral in any lighting, with near-white text on a grey rounded backing box instead of
Half-Life yellow. Declutter the minimap. Add the second Tactical Force primary weapon, the M3 pump shotgun, with a
Tactical Force reload interrupt and pellet damage that depends on distance. Let Counter-Strike maps hand out the
Tactical Force weapons through their `armoury_entity` pick-ups. Give every weapon a number of spare magazines, so a
newly obtained weapon comes with a sensible ammo reserve.

## Scope & assumptions

In scope:
- The HUD colour change, and a grey, rounded, gradient backing box behind the health and ammo read-outs, in SP and MP.
- Removing the N/E/S/W rim labels from the P9 minimap.
- `weapon_m3`: model, sounds, HUD sprites, ammo, firing, pellet damage with distance falloff, a shell-by-shell reload
  with the Tactical Force interrupt rule, an accuracy profile (P10a model) and a move-speed penalty (P11p model).
- `armoury_entity` on Counter-Strike maps (fy_dust_c11 is the test map) for the HK USP, Colt Python, AWP and M3.
- A DefaultMagazines value per weapon that sets the reserve ammo when the player obtains that weapon.

Out of scope (assumptions; correct me if wrong):
- Other CS weapons, grenades, armour and the shield from `armoury_entity` (what happens to them is OQ-R2).
- A buy menu, money, or team-based pick-up rules.
- Wall penetration for M3 pellets; a second fire mode for the M3.
- Committing any third-party file (the M3 download, files from the CS install). They reach the dev install only
  through `scripts\import-dev-assets.bat`.
- Any engine change (stock Xash3D FWGS).

## Constraints that affect the stack

- The M3 assets are a third-party download with no licence, and some files are missing. They go to the dev install
  only (personal use).
- The HUD box must keep the read-outs readable whatever the world lighting, in SP and MP.
- `armoury_entity` item numbers come from Counter-Strike maps the team does not author. The mapping must match the
  numbers CS map makers used (stock CS 1.6 plus the ReGameDLL extension for pistols).
- Two requirements change approved decisions, and one of them changes an existing test: the P9 minimap rim labels
  (OQ-C1) and the approved spawn reserve of 24 for the USP (OQ-C2).

## Open questions

All answered by the human on 2026-11-29 with "accept all" (relayed by the coordinator): each question takes the
answer marked **(rec.)**.

General:
- [x] **OQ-G1 — Which sprint folder?** This batch is recorded in `plans/2026-11-30_2026-12-04/`, the live sprint that
  already holds P9 to P11p. Keep it here **(rec.)**, or start a new sprint folder?
  **Answer:** keep it in `plans/2026-11-30_2026-12-04/`.
- [x] **OQ-G2 — Task order.** Proposed: the HUD colour and box, and the minimap labels (these two in parallel), then
  DefaultMagazines, then the M3, then armoury_entity. Accept **(rec.)** or reorder?
  **Answer:** accepted: P12a HUD colour and box and P12b minimap labels (in parallel), then P12c DefaultMagazines, then P12d M3, then P12e armoury_entity.

Conflicts with approved decisions:
- [x] **OQ-C1 — Minimap rim labels.** P9 approved "N/E/S/W on the rim" (`p9-minimap/description.txt`). Confirm they
  are removed in both the rotating and the north-up modes **(rec.: yes, both modes)**. The heading read-out under the
  circle was also approved in P9: does it stay **(rec.: it stays)** or go too?
  **Answer:** the N/E/S/W rim labels are removed in both the rotating and the north-up modes; the heading read-out under the circle stays. Supersedes that part of P9.
  Product-owner note (2026-11-29): P9 already removed the zone/heading label under the minimap on 2026-11-28 (human,
  after the first screenshot), and today's build draws none. "Stays" is therefore recorded as "no change": the label
  stays removed and is not brought back. Flagged to the human for confirmation in the P12 hand-off.
- [x] **OQ-C2 — Spawn reserve.** OQ-P1 approved "USP 12 loaded + 24 reserve", and a self-test checks for 24. With
  DefaultMagazines = 5 the reserve becomes 60. Confirm that the spawn loadout follows DefaultMagazines and that the
  self-test changes to the new value **(rec.: yes)**. The alternative is to keep 24 at spawn as an exception.
  **Answer:** the spawn loadout follows DefaultMagazines (USP 12 loaded + 60 reserve) and the self-test changes from 24 to 60. Explicitly confirmed by the human through this answer; supersedes that part of OQ-P1.

HUD colour and box (requirement 1):
- [x] **OQ-H1 — Which colour?** The "log text at the top right" could be the `tf_spread_debug` read-out (cream
  255/220/120, which is still yellowish), the multiplayer kill notices, or the engine's FPS/net graph. Pick one:
  (a) pure white 255/255/255; (b) soft white, about 235/235/235 **(rec.)**; (c) the exact colour of a text you name.
  **Answer:** (b) soft white, about 235/235/235.
- [x] **OQ-H2 — Warning colours.** Do the red "no ammo" and "low health" states stay red **(rec.: yes)**?
  **Answer:** yes, the red warning states stay red.
- [x] **OQ-H3 — How much of the HUD turns white?** (a) every HUD element that is yellow today: health, ammo, the
  weapon-selection buckets, pick-up history, flashlight, and so on **(rec.)**; (b) only health and ammo.
  **Answer:** (a) every HUD element that is yellow today turns soft white.
- [x] **OQ-H4 — Which elements get the box?** Only health and ammo, as written **(rec.)**. One box per element
  **(rec.)**, or one shared strip along the bottom of the screen?
  **Answer:** only health and ammo get a box, one box per element.
- [x] **OQ-H5 — Box look.** Gradient direction: (a) vertical, lighter grey at the top and darker at the bottom
  **(rec.)**; (b) horizontal; (c) other. Opacity about 60 % **(rec.)**. Corner radius about 8 px at 1080p, scaled with
  the resolution **(rec.)**. Give your own values if you prefer.
  **Answer:** vertical gradient, lighter grey at the top and darker at the bottom; about 60 % opacity; corner radius about 8 px at 1080p, scaled with the resolution.
- [x] **OQ-H6 — Existing installs.** The HUD colour setting is saved in `config.cfg`, so changing only the default
  would leave existing installs yellow. (a) Change the default and reset the saved value once, on the first run of the
  new build, so players can still pick another colour afterwards **(rec.)**; (b) force the colour and remove the
  setting; (c) change the default only.
  **Answer:** (a) change the default and reset the saved value once on the first run of the new build; players can pick another colour afterwards.

M3 assets (requirement 3):
- [x] **OQ-M1 — Missing files.** The download has no `m3_insertshell.wav` (the model asks for it) and no HUD sprites.
  Take the missing files from the local Counter-Strike install, to the dev install only, never committed **(rec.)**?
  **Answer:** yes, missing files come from the local Counter-Strike install, dev install only, never committed.
- [x] **OQ-M2 — Sound file names.** Keep the sound paths built into the model, as was done for the AWP **(rec.)**? The
  alternative is to rename them to the project convention `sound/weapons/m3/<role>_m3.wav`, which means remapping the
  model's sound events.
  **Answer:** keep the sound paths built into the model (AWP precedent).
- [x] **OQ-M3 — Shell ejection.** The view model has a muzzle attachment but no shell-ejection attachment, and the
  player model has no attachments. Use a fixed shell offset instead **(rec.)**? When is the shell ejected: at the pump
  after each shot, as in CS **(rec.)**, or at the moment of the shot?
  **Answer:** a fixed shell offset; the shell is ejected at the pump after each shot, as in CS.

M3 behaviour (requirement 3):
- [x] **OQ-M4 — Metres.** Use 1 m = 39.37 game units, so 15 m = 590 units and 50 m = 1969 units **(rec.)**?
  **Answer:** 1 m = 39.37 units (15 m = 590 units, 50 m = 1969 units).
- [x] **OQ-M5 — Damage curve.** Exactly 15 HP per pellet up to 15 m, falling linearly to 1 HP at 50 m, then 1 HP flat
  beyond 50 m **(rec.)**? Six pellets then deal at most 90 HP up close.
  **Answer:** 15 HP per pellet up to 15 m, linear to 1 HP at 50 m, 1 HP flat beyond.
- [x] **OQ-M6 — Hit zones.** Is 15 HP the value for a body hit, with the usual head and limb multipliers on top
  **(rec.)**, or 15 HP wherever the pellet lands?
  **Answer:** 15 HP is a body hit; the usual head and limb multipliers apply on top.
- [x] **OQ-M7 — Spread and range.** Use the P10a M3 spread cone (0.0675) **(rec.)**? Maximum pellet range: 3000 units
  as in CS, beyond which a pellet does nothing **(rec.)**, or unlimited, so the 1 HP floor applies at any distance?
  **Answer:** the P10a M3 cone (0.0675); maximum range 3000 units, beyond which a pellet does nothing.
- [x] **OQ-M8 — Fire at the start of a reload.** If Fire is pressed during start_reload, before any shell is in, does
  the M3 go straight to after_reload with no shell added **(rec.: yes)**, or must it insert one shell first?
  **Answer:** yes, straight to after_reload with no shell added.
- [x] **OQ-M9 — Clicks during after_reload.** Ignored, with no automatic shot when it ends, so the player must click
  again **(rec.)**? Or remember one click and fire as soon as after_reload ends?
  **Answer:** clicks during after_reload are ignored; no automatic shot; the player clicks again.
- [x] **OQ-M10 — Held Fire.** If Fire is held down during a reload (not a fresh press), does it count as an interrupt
  **(rec.: yes)**? After after_reload, does holding Fire shoot, or is a fresh press needed **(rec.: a fresh press)**?
  **Answer:** held Fire counts as an interrupt during a reload; after after_reload a fresh press is needed to shoot.
- [x] **OQ-M11 — Stats.** Counter-Strike values: 8 shells in the magazine, 0.875 s between shots, move speed 230 (a
  reduction of 20 from the base 250) **(rec.)**? No extra round in the chamber, so at most 8 loaded **(rec.)**?
  **Answer:** 8-shell magazine, 0.875 s between shots, move speed 230 (a reduction of 20), no chambered round.
- [x] **OQ-M12 — Ammo type.** A new ammo type `12gauge` with its own map pick-up `ammo_12gauge`, because Half-Life's
  `ammo_buckshot` is blocked by the map filter **(rec.)**. Carry limit 40 (8 x 5), because CS's 32 would cut the
  DefaultMagazines reserve **(rec.)**? How many shells does one `ammo_12gauge` give: 8 **(rec.)**?
  **Answer:** new ammo type `12gauge` with pick-up `ammo_12gauge` giving 8 shells; carry limit 40.
- [x] **OQ-M13 — HUD slot.** The primary slot (slot 1), like the AWP **(rec.)**?
  **Answer:** primary slot (slot 1).
- [x] **OQ-M14 — Reload rules.** A reload adds shells one at a time up to 8, and does nothing when the magazine is
  full or there is no reserve **(rec.)**?
  **Answer:** yes: one shell at a time up to 8; nothing happens with a full magazine or no reserve.
- [x] **OQ-M15 — Crosshair and accuracy.** The M3 gets the dynamic crosshair and the P10a shotgun accuracy behaviour
  (no widening under sustained fire, as already approved for the shotgun archetype) **(rec.)**?
  **Answer:** yes: dynamic crosshair and the P10a shotgun accuracy behaviour (no widening under sustained fire).

DefaultMagazines (requirement 5):
- [x] **OQ-D1 — On top of the loaded magazine?** A newly obtained USP has 12 loaded plus 60 in reserve **(rec.)**, or
  60 in total (12 loaded plus 48 in reserve)?
  **Answer:** on top of the loaded magazine (a new USP has 12 loaded + 60 reserve).
- [x] **OQ-D2 — Where the value is set.** Fixed per weapon in the game code (5, AWP 3) **(rec.)**, or can a map or a
  server setting override it?
  **Answer:** fixed per weapon in the game code (5 by default, AWP 3); no map or server override.
- [x] **OQ-D3 — Which ways of getting a weapon use it?** (a) map weapon pick-ups, the `give` command, the spawn
  loadout and armoury_entity **(rec.)**; (b) a subset (name it).
  **Answer:** (a) map weapon pick-ups, the `give` command, the spawn loadout and armoury_entity.
- [x] **OQ-D4 — Duplicate pick-up.** If the player already has that weapon, give its magazines again, capped by the
  carry limit, as Half-Life does with duplicates **(rec.)**, or give nothing?
  **Answer:** a duplicate pick-up gives the magazines again, capped by the carry limit.
- [x] **OQ-D5 — Dropped weapons.** A weapon dropped by a player carries only what is in its magazine, not a
  DefaultMagazines reserve **(rec.)**?
  **Answer:** yes, a dropped weapon carries only what is in its magazine.
  Product-owner note (2026-11-29): read with the approved F11.4 rule, this means picking up a weapon a player dropped
  never adds a DefaultMagazines reserve; F11.4 stays as delivered (the loaded rounds plus the reserve the player
  carried of that ammo type travel with the weapon). Flagged to the human for confirmation in the P12 hand-off.
- [x] **OQ-D6 — Carry limit.** The reserve is capped by the ammo type's carry limit **(rec.)**. With today's limits
  only the AWP is affected, and it fits exactly (3 x 10 = 30, limit 30); the USP (60 of 100), Colt (30 of 36) and
  M3 (40 of 40, if OQ-M12 is accepted) fit. Confirm the current limits stay **(rec.)**.
  **Answer:** the reserve is capped by the carry limit; current limits stay (USP 100, Colt 36, AWP 30, M3 40).
- [x] **OQ-D7 — Shared ammo types.** If two weapons use the same ammo type, each adds its own reserve, all capped by
  the one carry limit **(rec.)**?
  **Answer:** yes, each weapon adds its own reserve, capped by the one carry limit.

armoury_entity (requirement 4):
- [x] **OQ-R1 — Item numbers.** Stock CS 1.6 items 0 to 18 contain no pistols (10 = AWP, 11 = M3). The pistols exist
  only in the ReGameDLL extension (25 = USP, 29 = Desert Eagle). Confirm the mapping 10 -> `weapon_awp`,
  11 -> `weapon_m3`, 25 -> `weapon_hkusp`, 29 -> `weapon_coltpython` **(rec.)**.
  **Answer:** confirmed: 10 -> `weapon_awp`, 11 -> `weapon_m3`, 25 -> `weapon_hkusp`, 29 -> `weapon_coltpython`.
- [x] **OQ-R2 — Unmapped items.** fy_dust_c11 has 64 armoury entities (items 1 to 7, 10 to 13 and 15), and only 8 of
  them map to Tactical Force weapons. (a) Remove the unmapped ones when the map loads, with one log line naming them
  **(rec.)**; (b) keep them as invisible placeholders; (c) show their model but make them unusable.
  **Answer:** (a) unmapped armoury entities are removed when the map loads, with one log line naming them.
- [x] **OQ-R3 — The `count` key.** A CS armoury holds `count` items (default 1); each pick-up takes one, and the
  model disappears at zero. Same here **(rec.)**?
  **Answer:** yes, as in CS: each pick-up takes one, and the model disappears at zero.
- [x] **OQ-R4 — Respawn.** Does an emptied armoury come back in multiplayer? (a) Only when the map restarts, since
  Tactical Force has no rounds yet **(rec.)**; (b) after a delay (give the time); (c) never. In single-player it
  never comes back **(rec.)**.
  **Answer:** (a) multiplayer: only when the map restarts; single-player: never.
- [x] **OQ-R5 — Slot already full.** If the player already has a weapon in that slot, the pick-up is refused and the
  armoury stays, as in CS **(rec.)**, or is the held weapon dropped and replaced? Note that the USP and the Colt share
  the secondary slot, so a player holding the USP cannot take a Colt from an armoury without dropping the USP first
  under the recommended rule. If it is the same weapon the player already holds: take ammo only (per OQ-D4)
  **(rec.)**, or refuse?
  **Answer:** the pick-up is refused and the armoury stays when the slot holds a different weapon; the same weapon already held takes ammo only (per OQ-D4).
- [x] **OQ-R6 — Ammo from an armoury.** The weapon comes with a full magazine plus the DefaultMagazines reserve
  (OQ-D3) **(rec.)**?
  **Answer:** yes, a full magazine plus the DefaultMagazines reserve.

## Approval

- [x] Approved by the human on 2026-11-29 ("accept all", relayed by the coordinator).

## P14p addition — no weapon selection HUD, number keys switch at once (2026-12-02)

Status: **Q1 to Q8 answered by the human on 2026-12-02 (Q1 to Q7 "approve all", Q8 "I choose a"; relayed by the
coordinator).** Open questions: **8 of 8 resolved.** Task description APPROVED by the human on 2026-12-02 ("approve"). Feature: F14.16 in `features.md`. Task: `p14p-no-weapon-selection-hud/`.

Requested by the human on 2026-12-01 (in substance):

> "I don't want to have a weapon selection HUD (the one that relates to hud_fastswitch). That means I cannot scroll
> the mouse wheel to change weapon, and when the key 1, 2 or 3 is pressed, the weapon is switched
> immediately/automatically (if it can be switched)." Follow-up: "I want to remove the hud_fastswitch command as well."

### Goal

Weapon changes work as in Counter-Strike with no on-screen weapon menu: a number key puts the weapon of that slot in the
player's hands in one press, the mouse wheel does nothing, and the Half-Life slot/bucket selection menu and its
`hud_fastswitch` setting are gone. The outcome is a faster, uncluttered weapon change that cannot be opened by accident
in a fight.

### Scope & assumptions

In scope:
- The Half-Life weapon selection menu (slot/bucket list) is never drawn.
- Next/previous weapon (mouse wheel by default) is inert: no switch, no preview, no error, even with an old config that
  binds it. The player's own binds are not rewritten.
- slot1..slotN switch directly; repeated presses on a slot holding several weapons cycle among them (Q1).
- "If it can be switched": nothing happens when the slot is empty, its weapon is already in hand, the player is dead or
  observing, the weapon HUD is hidden, or the current weapon refuses to be put away; the server enforces this too (Q4).
- `hud_fastswitch` is removed completely.
- Unchanged: lastinv (Q), HUD text menus taking the number keys, the weapon/ammo pick-up history.
- Single-player and multiplayer (listen server with a second client), client prediction on.

Out of scope:
- Any new weapon-change UI, zoom or other action on the mouse wheel (Q6).
- Engine changes (the engine does not know `hud_fastswitch`).

### Constraints that affect the stack

None beyond the decided stack: client and server game code only; Windows x64; SP and MP.

### Open questions

- [x] **Q1 — Several weapons in one slot.** **Answer:** repeated presses cycle among them (CS-style), wrapping; if the
  cycle wraps back to the weapon already in hand, nothing happens.
- [x] **Q2 — Switch sound.** **Answer:** no HUD click sound (wpn_hudon / wpn_moveselect removed); the weapon's deploy is
  the feedback.
- [x] **Q3 — Empty weapon.** **Answer:** a weapon with an empty magazine and no reserve is still selectable by its key
  (CS behaviour).
- [x] **Q4 — "If it can be switched".** **Answer:** the server's weapon select and client prediction gain the same
  "can the current weapon be put away" check that the last-weapon swap already has, so the rule is enforced
  server-side.
- [x] **Q5 — Quick switch.** **Answer:** Q (lastinv) stays the quick switch, unchanged.
- [x] **Q6 — Mouse wheel.** **Answer:** simply inert; no zoom or other action.
- [x] **Q7 — Old config warning.** **Answer:** the one-time `Unknown command "hud_fastswitch"` console line on the
  first launch with an old config.cfg is accepted; no dummy command to silence it.
- [x] **Q8 — Controls menu and default key layout.** The Controls menu still lists "Previous weapon" and "Next weapon",
  and the default key layout binds the mouse wheel and `[` / `]` to them. Once they do nothing, should they (a) be
  removed from the Controls list and unbound in the default layout, as P13r did for the flashlight **(rec.)**, or
  (b) stay as they are? Either way, a player's existing binds are not rewritten.
  **Answer (2026-12-02, "I choose a"):** (a) "Previous weapon" / "Next weapon" are removed from the Controls list and
  their default binds (mouse wheel up/down, `[` and `]`) are removed from the default key layout; a player's existing
  binds are not rewritten.

### Approval

- [x] Q1 to Q7 and the acceptance criteria approved by the human on 2026-12-02 ("approve all", relayed by the
  coordinator).
- [x] Q8 answered by the human on 2026-12-02 ("I choose a", relayed by the coordinator).
- [x] Task description (`p14p-no-weapon-selection-hud/description.txt`) approved by the human on 2026-12-02 ("approve", relayed
  by the coordinator).

## P14q addition — player-model NPC base (CBaseNpcPlayer) and the zombie NPC (CBaseNpcPlayerZombie) (2026-12-02)

Status: **APPROVED by the human on 2026-12-02** ("About the rest, I approve. Focus on coding, when everything finalize,
I will verify."). Open questions: **19 of 19 resolved** (Q18 and Q19 answered one by one, Q1 to Q17 at the proposed
defaults; the class tree and the player visuals are decided below). The human waived the intermediate approval gates
(feature list, task descriptions) for this feature. Features: F14.17 and F14.18 in `features.md`. Tasks, in build
order: `p14q-npc-shared-base/` (P14q), then `p14r-npc-player-zombie/` (P14r).

Requested by the human on 2026-12-02 (verbatim, relayed by the coordinator):

> "Create a class named CBaseNpcPlayer which inherits CBaseNpc (if possible), create a CBaseNpcPlayerZombie which will
> use player model (zombie model could be found here: C:\Users\Techbank Software\Downloads\ZP-Special-Final-main\ZP-Special-Final-main\models\player).
> This type of npc will have movement like player (or Bot), but it is not counted as a BOT. For CBaseNpcPlayerZombie, it
> will be like a player with a knife, does melee attack, there will be a primary damage and secondary damage. I want to
> use the waypoint navigation of SyPB and zombie will use that to navigate to player. Same as the previous npc, this
> type of npc will have team too (by default -1). There must be a mission for this type of npc: Idle (look around and
> if it sees player, it runs and attack), Hunt (go through map and hunt players), Patrol (go around where it spawn and
> attack players in range). Zombie cannot use weapon, it just attacks by its bare hands."

### Goal

Add a second family of NPCs that look and move like players: a common base for NPCs that use a Counter-Strike-style
player model and player-like movement, and on top of it a zombie that fights with its bare hands. The zombie finds
players with the SyPB waypoint navigation already in the game (P14b), runs at them and hits them with a quick primary
blow or a stronger secondary blow, and follows one of three missions: wait and look around (Idle), roam the map hunting
players (Hunt), or patrol near its spawn point (Patrol). It has a team like the Black Ops NPC (default -1), never
uses or drops a weapon, and is an NPC, not a bot or a player. The outcome is a melee enemy that pressures players
differently from the gun-carrying Black Ops and that later player-model NPC types can reuse.

### Already decided (human, 2026-12-02, relayed by the coordinator)

- **Class tree.** `CBaseNpcPlayer` inherits from the NPC base class, which the human calls "CbaseNpc" and which is
  `CNpcBase` in the code (`game/primext/server/npc/npc_base.h`). It does **not** inherit from `CNpcHuman`.
  `CBaseNpcPlayerZombie` derives from `CBaseNpcPlayer`. The names `CBaseNpcPlayer` and `CBaseNpcPlayerZombie` are the
  human's and are kept. The architect carries this tree into the design unchanged.
- **A player-model NPC is drawn and dressed like a player** (human, 2026-12-02, verbatim: "CbaseNpcPlayer is using
  player model, so it is like a bot, but it is not counted as a bot, so the setting for players like p_ model, back
  weapon is still apply to it."). Every player-visual rule applies to `CBaseNpcPlayer` exactly as to a player:
  - the weapon in its hand is drawn with that weapon's p_ model (the weapon header's `<W>_P_MODEL`, the server's model
    index, P13m / P13p), as for a player;
  - it carries at most one weapon, held in hand. Back-weapon drawing is **not** supported for it in this task (human,
    2026-12-02, verbatim: "For now, no need to support back weapon for this type of npc because it will only hold 1
    weapon."); a back weapon on `CBaseNpcPlayer` is a possible later task;
  - the CS player-model animation sets per weapon class, including the scoped set while zoomed (P12z), and the
    third-person muzzle flash at the p_ model's muzzle (P13s / P13t) apply to it when it holds a weapon.
  Where these rules are wired to players only today, the architect extends them to `CBaseNpcPlayer`; the player
  behaviour does not change.
  Consequence for the zombie: it holds no weapon (bare hands), so it draws no p_ model, but `CBaseNpcPlayer` supports
  a weapon in hand drawn with its p_ model for future player-model NPC types, and a self-test or a test-build check
  shows a `CBaseNpcPlayer` with a weapon drawn in hand.
  Consistent with Q15 below (not a bot). Two player-visual points are still open: Q18 (anti-wallhack culling) and Q19
  (which model).

### What exists today (checked in the code, 2026-12-02)

- The common NPC base `CNpcBase` (derives `CBaseMonster`) holds the team (-1 = no team), max health (default 100), the
  mission bit mask, the corpse handling and the P14o "body rests on the floor" settle (`SettleCorpse`,
  `BodyRestClearance`). So a class derived from `CNpcBase` inherits the floor rule. `CNpcHuman` derives from it and adds
  the gun-carrying behaviour (weapon, accuracy, ammunition, reloads, obstacle shooting), the tf_nav ability mask and the
  waypoint path following; `CNpcBlackOps` (`npc_blackops`) is the only NPC type.
- Missions today (P14f, shared by every NPC): Hunt (find and kill an enemy), Patrol (walk the whole map along the
  waypoints), Defend (stay within a radius, default 512 units, of the spawn point). There is no Idle mission; with no bit
  set an NPC guards its spot.
- Team rules today (P14d): every living player is an enemy of every NPC; two NPCs are allies only when they share a
  team of 0 or more. So two NPCs of team -1 fight each other.
- Half-Life's own `monster_zombie` (class `CZombie`) is still in the code, though not in the minimal dev install.
- The zombie download holds one model, `models/player/zombie/zombie.mdl`: a Counter-Strike player model (24 bones,
  111 sequences: idle, walk, run, crouch, jump, swim, the per-weapon aim/shoot pairs including `ref_aim_knife`,
  `ref_shoot_knife`, `crouch_aim_knife`, `crouch_shoot_knife`, flinches, and the CS death sequences). There is one
  knife attack sequence, not two, and no ladder sequence. The download also has zombie pain, death, idle ("brains",
  "madness") and fall sounds under `sound/zombie_plague/`, a zombie view model (unused here) and no attack sounds. It is
  third-party and is never committed.

### Scope & assumptions

In scope:
- The player-model NPC base `CBaseNpcPlayer`, shared by every future player-model NPC: CS player model animation (legs
  and upper body), player-like movement (Q3), waypoint navigation, team, mission, death and the body-on-the-floor rule.
- The zombie NPC `CBaseNpcPlayerZombie`: bare-handed melee with a primary and a secondary attack, no weapon ever held,
  used or dropped, the three missions Idle, Hunt and Patrol, navigation by the P14b waypoints, team default -1.
- A way to place zombies on a map and to spawn them for tests (Q14), single-player and multiplayer.
- Self-tests and evidence in the test build, a real-build smoke run (project rule).

Out of scope (assumptions; correct me if wrong):
- Zombie Plague game modes: infection (a killed player turning into a zombie), rounds, special zombie classes,
  nemesis, knock-back, night vision, zombie view model for players. The zombie is an NPC only; players never become
  zombies.
- A player choosing the zombie model for himself.
- A back weapon on `CBaseNpcPlayer` (it carries at most one weapon, held in hand; human, 2026-12-02). Possible later
  task.
- Bots (fake clients). Nothing in this task creates a client slot.
- Changing how the Black Ops NPC behaves, except where a shared rule is extended (Idle mission, Q11; zombie team rule,
  Q10).
- Any engine change (stock Xash3D FWGS) and committing any third-party file.

### Constraints that affect the stack

- The model is a Counter-Strike player model. Players' legs and upper body are animated separately (a gait sequence
  plus an upper-body sequence, with aim blending); NPCs today play one whole-body sequence. Making the zombie look like
  a moving player may need the client to draw this NPC the way it draws players. The architect decides how; the product
  requirement is only how it must look (Q4).
- Several things the zombie needs live in `CNpcHuman` today, not in `CNpcBase` (the ability mask, the waypoint path
  following, the mission behaviour). Since `CBaseNpcPlayer` must not derive from `CNpcHuman`, the architect has to make
  them reachable from `CBaseNpcPlayer` (for example by moving shared, non-gun parts down into `CNpcBase`) without
  changing the Black Ops behaviour (Q2).
- The model and sounds are a third-party download (personal use, dev install only, never committed), brought in by
  `scripts\import-dev-assets.bat`.
- Every human NPC's corpse must rest on the floor (CLAUDE.md, decided 2026-12-01).
- Windows x64; single-player and multiplayer (listen server with a second client).

### Open questions

Each question has a proposed default marked **(rec.)**. "Accept all" takes every (rec.).

Base class and model:
- [x] **Q1 — Body on the floor.** Does the zombie count as a human NPC for the rule "the body rests on the floor"
  **(rec.: yes)**? The settle already lives in `CNpcBase`, so `CBaseNpcPlayer` inherits it and neither it nor the
  zombie overrides it; the zombie task shows side screenshots of zombie bodies killed on flat ground, stairs, a ledge
  edge and a ramp, standing and crouched.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** yes. The zombie counts as a human NPC for the floor rule; it inherits the settle from `CNpcBase` and neither `CBaseNpcPlayer` nor the zombie overrides it; side screenshots on flat ground, stairs, a ledge edge and a ramp, standing and crouched.
- [x] **Q2 — Human-NPC rules that live in `CNpcHuman`.** Rules and abilities that every human-like NPC should share but
  that sit in `CNpcHuman` today (the ability mask, waypoint path following and its grounding while moving, the mission
  behaviour, hearing combat sounds) reach `CBaseNpcPlayer` by being moved down into `CNpcBase` (or a shared helper),
  so the Black Ops and the zombie use one copy and the Black Ops behaves exactly as before **(rec.)**. Alternative:
  `CBaseNpcPlayer` gets its own copy. Gun-only parts (weapon, accuracy, ammunition, reloads, shooting obstacles) stay in
  `CNpcHuman`.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** the shared, non-gun parts of `CNpcHuman` (ability mask, waypoint path following and its grounding while moving, mission behaviour, hearing combat sounds) move down into `CNpcBase` or a shared helper; one copy serves the Black Ops and the zombie, and the Black Ops behaves exactly as before. Weapon, accuracy, ammunition, reloads and shooting obstacles stay in `CNpcHuman`.
- [x] **Q3 — "Movement like a player".** *Partly informed by the player-visuals decision ("it is like a bot"): it must
  look like a player moving; how it physically moves is still open.* (a) NPC movement along the waypoints at player
  speeds, with the player's moves the model can show: walk, run, crouch-walk, jump (jump links and gaps), drop down
  from ledges; swimming and ladders only if Q5 says so; on screen it is animated like a player (Q4), so a watcher sees
  player-like motion **(rec.)**; (b) the real player physics (acceleration, friction, air control, step-up, bunny-hop)
  run on the NPC, as a bot would move. (b) matches "like a bot" most literally but is much bigger and riskier; (a) is
  recommended because the visible result is the same at normal play distances.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** (a) NPC movement along the waypoints at player speeds (walk, run, crouch-walk, jump, drop; swim per Q5), animated like a player (Q4). Not the real player physics.
- [x] **Q4 — Animation look.** *Partly informed by the player-visuals decision: the p_ model in hand and the per-weapon
  animation sets follow the player rules, with no back weapon (decided above); the zombie draws no p_ model. Still open: how the bare-handed
  zombie is posed.* A `CBaseNpcPlayer` is animated the way a player model is: legs (gait) play idle / walk / run /
  crouch / jump to match its movement, the upper body plays the pose of what it holds with aim blending up and down
  at its target, and an attack or reload plays on the upper body without stopping the legs; the same player animation
  rules (P12z sets) are used, not a separate NPC copy **(rec.)**. The bare-handed zombie uses the model's knife set:
  `ref_aim_knife` / `crouch_aim_knife` as its pose and the only knife attack sequence (`ref_shoot_knife`,
  `crouch_shoot_knife` when crouched) for both attacks **(rec.)**.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** as proposed: animated the way a player model is (gait legs, upper-body pose with aim blending, attacks and reloads on the upper body without stopping the legs), using the same player animation rules (P12z sets), not a separate NPC copy; the zombie uses the knife set (`ref_aim_knife` / `crouch_aim_knife`, `ref_shoot_knife` / `crouch_shoot_knife` for both attacks); no back weapon (decided above).
- [x] **Q5 — Ladders and water.** Abilities: walk, run, crouch-move, jump, drop, swim; ladders not used (it routes
  around them, as the Black Ops does) **(rec.)**? Or also climb ladders with the run sequence, as CS players appear
  to?
  **Answer (human, 2026-12-02, "About the rest, I approve"):** abilities walk, run, crouch-move, jump, drop, swim; no ladders (it routes around them).
- [x] **Q6 — Asset paths.** The model goes to `models/npc/zombie/zombie.mdl` (P14c NPC convention, CLAUDE.md) through
  `import-dev-assets.bat`, never committed; "uses a player model" means the CS player model type, not the
  `models/player/` folder **(rec.)**. Sounds: pain and death from the download (`zombie_pain1..5`, `zombie_die1..5`),
  idle/alert from `zombie_brains1..2` / `zombie_madness1`, attack swing and hit sounds from the local Counter-Strike
  install's knife sounds; all dev install only, kept at their original paths unless the architect needs to rename
  **(rec.)**. Or name other sounds.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** model at `models/npc/zombie/zombie.mdl` through `import-dev-assets.bat`, never committed; pain, death and idle/alert sounds from the download, swing and hit sounds from the local Counter-Strike install's knife sounds; dev install only, original paths unless the architect needs to rename.

Zombie stats and attacks:
- [x] **Q7 — Primary and secondary attack.** CS knife values: primary (slash) 15 HP, reach 48 units, one every 0.4 s;
  secondary (stab) 65 HP, reach 32 units, one every 1.1 s **(rec.)**. Damage is flat wherever it lands (no head or
  limb multiplier) **(rec.)**. Which one it uses: the secondary when the target is within its reach and the secondary
  is ready, with a 1-in-3 chance per attack decision, otherwise the primary **(rec.)**. Give your own values or rule if
  you prefer (for example always primary, secondary only from behind).
  **Answer (human, 2026-12-02, "About the rest, I approve"):** primary 15 HP, reach 48 units, every 0.4 s; secondary 65 HP, reach 32 units, every 1.1 s; flat damage (no hit-zone multiplier); the secondary when the target is within its reach and it is ready, with a 1-in-3 chance per attack decision, otherwise the primary.
- [x] **Q8 — Health, speed, reaction, damage taken.** Max health 100 (the `CNpcBase` property, overridable by a map
  keyvalue) **(rec.)**; run 250 units/s (a CS player holding a knife), walk 120 units/s like players **(rec.)**; same
  sight range, field of view and reaction time as the Black Ops **(rec.)**; it takes damage from players, other NPCs
  and the world (falls, explosions, drowning) with the player body-part multipliers, like the Black Ops **(rec.)**.
  Zombies in Zombie Plague are much tougher (a few thousand HP) and faster; say so if you want that.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** 100 HP (map keyvalue override), run 250 units/s, walk 120 units/s, Black Ops sight range, field of view and reaction time, damage taken like the Black Ops (player hit-group multipliers). No Zombie Plague toughness.
- [x] **Q9 — Obstacles.** The Black Ops shoots breakables that block its path (P14g). The zombie hits a breakable that
  blocks its path with its primary attack until it breaks, and gives up and re-plans after the same time limit
  **(rec.)**? Or it never attacks obstacles and only re-plans around them.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** it hits a breakable blocking its path with the primary attack until it breaks, and gives up and re-plans after the P14g time limit.

Team:
- [x] **Q10 — Who fights whom.** Default team -1, as asked. Under today's rules two team -1 NPCs are enemies, so
  zombies would attack each other and the Black Ops. Proposed: zombies never attack other zombies, whatever their
  team; a zombie attacks every living player and every non-zombie NPC that is not on its team (team >= 0), and the
  Black Ops shoot zombies **(rec.)**. Alternatives: (b) keep today's rule as is (zombies of team -1 also attack each
  other); (c) zombies attack players only and NPCs ignore zombies.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** zombies never attack other zombies, whatever their team; a zombie attacks every living player and every non-zombie NPC not on its team (team >= 0); the Black Ops shoot zombies. Default team -1.

Missions:
- [x] **Q11 — How the three missions map onto the existing ones.** The words differ from P14f: the human's "Patrol (go
  around where it spawns)" is P14f's Defend, and P14f's Patrol walks the whole map. Proposed: keep one shared mission
  bit mask for every NPC; add a new **Idle** bit (usable by every NPC type, Black Ops included); for the zombie,
  Hunt = P14f Hunt (it roams the map along the waypoints when no player is reachable), Patrol = P14f Defend (walks
  around its spawn point); the zombie's map keyvalue and test command accept the names idle / hunt / patrol with
  this meaning **(rec.)**. Alternative: rename the shared missions everywhere (Patrol -> Roam, Defend -> Patrol), which
  changes Black Ops keyvalues already in use.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** one shared mission bit mask; a new Idle bit usable by every NPC type (Black Ops included); for the zombie Hunt = P14f Hunt (roams when no player is reachable) and Patrol = P14f Defend; the zombie's keyvalue and test command accept idle / hunt / patrol with this meaning. No existing mission is renamed.
- [x] **Q12 — Default mission.** A zombie with no mission set hunts (Hunt) **(rec.)**, or idles, or patrols?
  **Answer (human, 2026-12-02, "About the rest, I approve"):** Hunt.
- [x] **Q13 — Mission details.**
  - Idle: stands where it spawned, turns to look in a new random direction every 3 to 6 s, plays an idle sound now and
    then; when it sees a player (or hears gunfire close by, as the Black Ops does) it runs at him and attacks; when it
    loses him it searches the last seen spot for a short time, then walks back to its spot and idles again
    **(rec.)**.
  - Hunt: the P14f hunt rules (picks the enemy with the lowest path cost, goes to an approximate position, re-plans
    every 5 s); it never gives up on a player while one is alive and reachable **(rec.)**.
  - Patrol: walks between waypoints within 512 units of its spawn point (the P14f Defend radius, settable by a
    keyvalue); attacks a player who comes within sight inside that area, chases at most to the area edge plus
    128 units, then walks back **(rec.)**.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** as proposed (Idle: look around every 3 to 6 s, charge on sight or close gunfire, search, return; Hunt: P14f rules, never gives up while a player is reachable; Patrol: within 512 units of spawn, leash = radius + 128 units, walk back).

Spawning, multiplayer, evidence:
- [x] **Q14 — Spawning.** A map entity `npc_zombie` with keyvalues team, mission, health and patrol radius, plus an FGD
  entry in `content/tactical-force/tactical-force-cs.fgd` **(rec.)**. Test build: the existing test spawner gains a
  setting for how many zombies to spawn (default 0 so today's Black Ops runs do not change) and the existing
  `tf_npc_*` test commands work on zombies **(rec.)**. Respawn and count follow the Black Ops test spawner rules
  (no respawn by default) **(rec.)**.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** map entity `npc_zombie` (team, mission, health, patrol radius, model keyvalues) with an FGD entry; test spawner zombie count (default 0); `tf_npc_*` test commands work on zombies; no respawn by default.
- [x] **Q15 — "Not counted as a bot".** The zombie is a server entity, not a client: it takes no player slot, is not on
  the scoreboard, not in the player count or the server browser, does not trigger "player joined/left" messages, and
  killing it gives no frag (as P14c Q13 for the Black Ops) **(rec.)**. Should killing a zombie give a frag instead?
  **Answer (human, 2026-12-02, "About the rest, I approve"):** not a client: no slot, not on the scoreboard, not in the player count or server browser, no join/leave messages, no frag for killing it.
- [x] **Q16 — Corpse and drops.** It drops nothing on death (no weapon, no ammo) **(rec.)**; its body follows the same
  removal rules as the Black Ops corpse (P14h) **(rec.)**.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** drops nothing; corpse removal as the Black Ops (P14h).
- [x] **Q17 — Evidence.** Test build: self-tests for the class tree, attack choice and damage, the team rule and the
  three missions; logged runs on de_dust2_cz of each mission (an idle zombie reacting to a player, a hunter reaching
  a standing player, a patroller staying near its spawn), screenshots of a zombie running, attacking (both attacks),
  and dead on the floor seen from the side (flat, stairs, ledge, ramp; standing and crouched); a listen server with a
  second client; a Black Ops regression run (unchanged behaviour after Q2); a real-build smoke run; no Host_Error
  **(rec.)**. Add anything you want to see.
  **Answer (human, 2026-12-02, "About the rest, I approve"):** as proposed (self-tests, logged mission runs on de_dust2_cz, screenshots of running, both attacks and side views of bodies on the floor, listen server with a second client, Black Ops regression run, real-build smoke run, no Host_Error).

Player visuals (follow-ups to the player-visuals decision):
- [x] **Q18 — Anti-wallhack culling.** Players are culled by the anti-wallhack (P13q: the server does not send a player
  the client cannot see), but NPCs are never culled (P14c Q12, chosen to save about 12.8 k traces/s). Does
  `CBaseNpcPlayer` follow the player rule (culled, its in-hand weapon with it) because it is "like a player"
  **(rec.)**, sharing the players' trace budget, or stay never-culled like the Black Ops?
  **Answer (human, 2026-12-02, verbatim: "No need to prevent wallhack for npc."):** `CBaseNpcPlayer` (and the zombie) is
  never culled by the P13q anti-wallhack visibility rule, the same as the Black Ops NPCs (P14c Q12); its in-hand weapon
  is never culled either.
- [x] **Q19 — Which model.** Each `CBaseNpcPlayer` type names its own player model (the zombie: `zombie.mdl`); a type that
  names none uses the player's model (`terror.mdl`, P12z); a map keyvalue can override the model per entity **(rec.)**?
  Or every `CBaseNpcPlayer` type always uses its own fixed model with no override.
  **Answer (human, 2026-12-02, verbatim: "For now, just use zombie.mdl. Map setting can override the model per
  entity."):** for now the only `CBaseNpcPlayer` model is `zombie.mdl` (`models/npc/zombie/zombie.mdl` unless Q6 says
  otherwise); no per-type model naming and no `terror.mdl` fallback in this task. A map keyvalue can override the model
  per entity.

### Approval

- [x] Class tree decided by the human on 2026-12-02 (see "Already decided").
- [x] Player visuals (p_ model in hand, no back weapon, the other player-visual rules) decided by the human on 2026-12-02 (see
  "Already decided").
- [x] Open questions Q1 to Q19 answered by the human (Q18, Q19 individually; Q1 to Q17 at the proposed defaults,
  2026-12-02).
- [x] This section approved by the human on 2026-12-02; the intermediate approval gates (feature list, task
  descriptions) are waived for this feature; the human verifies the finished work.

## P14v / P14w addition — AK-47 and MAC-10 (2026-12-02)

Requirement (the human's words, 2026-12-02, relayed by the coordinator):

> "I want to bring the ak47 to this game (resource found at: C:\Users\Techbank Software\Downloads\avto_kalash_47\Avto_Kalash_47).
> Bring mac10 (model located at: C:\Users\Techbank Software\Downloads\m10new2\normal-sling\V_models\1_CSCZ\czero_addon), sound
> located at: C:\Users\Techbank Software\Downloads\m10new2\normal-sling\V_models\SOUNDS\czero_addon\sound
> In addition, tell architect that the mp7 will be held like tmp in Counter strike, mac10 is similar, for now, mp7 is held like MP5.
> Check aug a2 too."

Status: **13 of 13 resolved.** Approved by the human on 2026-12-02.

### Goal

Two more Counter-Strike weapons in Tactical Force: the AK-47 assault rifle (task P14v) and the MAC-10 sub-machine gun (task P14w),
each following every new-weapon convention in CLAUDE.md, so that a player can pick them up from a CS map's AK-47 / MAC-10 display
(armoury_entity) or with `give`, and use them in single-player and multiplayer. The human also asked for a check of the AUG A2's
third-person hold.

### Architect notes from the human (verbatim intent, carry into the task descriptions)

1. The MP7 will eventually be held like the TMP in Counter-Strike (one-handed SMG hold); **for now the MP7 stays held like the MP5**
   (no MP7 change in this round).
2. The MAC-10 is held similarly (TMP-like, one-handed SMG hold).
3. Check the AUG A2's hold too (today it deploys the "ak47" hold with the Rifle set; CS 1.6 uses "carbine" for the AUG): the architect
   checks it and reports / proposes.

### What exists today (checked 2026-12-02)

- AK-47 pack: `models/{v,p,w}_ak47.mdl`, readme, pictures. **No sounds.** The CS install (`CS_ROOT`, `cstrike\sound\weapons`) has
  `ak47-1.wav`, `ak47-2.wav`, `ak47_boltpull.wav`, `ak47_clipin.wav`, `ak47_clipout.wav`; Counter Strike RED has the same three reload
  sounds plus `ak47_draw.wav`.
- MAC-10 (normal-sling, 1_CSCZ): `models/{v,p,w}_mac10.mdl`; sounds `mac10-1.wav`, `mac10_boltpull.wav`, `mac10_clipin.wav`,
  `mac10_clipout.wav`, `dryfire_pistol.wav`, `holster-1.wav`. A suppressor-stock variant in the same download is not used.
- No `w_` model is used (P13p / P14k); third-party files reach a dev install only through `scripts\import-dev-assets.bat`, never committed.
- Primary-slot positions in use: 0 dev primary, 1 AWP, 2 M3, 3 FAMAS, 4 AUG, 5 AR-10, 6 MP7, 7 P90, 8 Dragunov, 9 XM1014.
- Ammo types: .45 ACP exists (HK USP: max carry 100, box 12); 7.62 NATO exists (Dragunov: max carry 90, box 10); no 7.62x39mm.
- FGD armoury items: 3 (MAC-10) and 4 (AK-47) are currently removed at map load.
- Third-person holds: MP7 "mp5" (SMG set), P90 "carbine", AUG A2 "ak47" (Rifle set), pistols "onehanded". CS 1.6: AK-47 "ak47",
  TMP and MAC-10 "onehanded", AUG "carbine".

### Scope & assumptions

- In: weapon_ak47 and weapon_mac10 (code, class, HUD name, stats, ammo, sustained-fire accuracy, last-shot rule P14i, assets via the
  import script, FGD armoury item, back-weapon and ground rows in their data file, self-tests, evidence runs, real-build smoke run);
  the AUG A2 hold check (report and proposal).
- Out: any MP7 hold change (human: "for now, mp7 is held like MP5"); the MAC-10 suppressor-stock variant; NPCs carrying either weapon
  (unless Q12 says otherwise); buy menu; the `w_` models.

### Constraints that affect the stack

- None new: both are ordinary PrimeXT weapons on the decided stack; Windows x64, SP and MP.

### Open questions

- [x] **Q1 — Names.** AK-47: code `ak47`, class `weapon_ak47`, HUD "AK-47"; MAC-10: code `mac10`, class `weapon_mac10`, HUD "MAC-10"
  **(rec.)**?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: AK-47 code `ak47`, class `weapon_ak47`, HUD "AK-47"; MAC-10 code `mac10`, class `weapon_mac10`, HUD "MAC-10".
- [x] **Q2 — AK-47 sounds (the pack has none).** Fire sound `ak47-1.wav` from the CS install (`CS_ROOT`), placed at
  `sound/weapons/ak47/ak47.wav`; the model's baked reload sounds (clip out / in, bolt pull) from the CS install at their baked paths
  **(rec.)**. Or another source (Counter Strike RED, a different download)? Is a draw sound wanted (RED has `ak47_draw.wav`)?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: fire sound `ak47-1.wav` from the CS install at `sound/weapons/ak47/ak47.wav`; the baked reload sounds from the CS install at their baked paths; no other source, no extra draw sound.
- [x] **Q3 — MAC-10 sounds.** Fire sound: the pack's `mac10-1.wav` (at `sound/weapons/mac10/mac10.wav`); the pack's other sounds
  (bolt pull, clip in / out, dry fire, holster) at the paths the model asks for **(rec.)**?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: the pack's `mac10-1.wav` at `sound/weapons/mac10/mac10.wav`; the pack's other sounds at the paths the model asks for.
- [x] **Q4 — HUD slot.** Both in the Primary slot, as in CS: AK-47 position 10, MAC-10 position 11 **(rec.)**. Each then also needs a
  back-weapon (`backWeapon` slot 0) row and a ground row in its data file, hand-tuned on screenshots and approved by you.
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: both Primary; AK-47 position 10, MAC-10 position 11; each with a backWeapon slot 0 row and a ground row, hand-tuned on screenshots and approved by the human.
- [x] **Q5 — AK-47 stats.** The CS AK-47 values: 30 rounds, base damage 36, 0.0955 s between shots, CS spread and recoil, CS range
  modifier **(rec.)**. Firing modes: Full-Auto only as in CS **(rec.)**, or Semi + Full-Auto (selectable, P12i)?
  Chambered round (30 + 1, a closed-bolt rifle) **(rec.)** or not?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: the CS AK-47 values (30 rounds, base damage 36, 0.0955 s, CS spread, recoil and range modifier); Full-Auto only; a chambered round (30 + 1).
- [x] **Q6 — AK-47 ammo.** A new ammo type 7.62x39mm (`ammo_762x39`), max carry 180 (2 x the CS 90, the P12m pattern), box 30
  **(rec.)**; or share the existing 7.62 NATO of the Dragunov (max carry 90, box 10)? How much reserve does a new AK-47 bring
  (rec.: the P12c default-magazine rule)?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: a new ammo type 7.62x39mm (`ammo_762x39`), max carry 180, box 30; reserve per the P12c default-magazine rule.
- [x] **Q7 — MAC-10 stats and ammo.** The CS MAC-10 values: 30 rounds, base damage 29, 0.07 s between shots, Full-Auto only, CS spread
  and recoil and range modifier; ammo the existing .45 ACP shared with the HK USP (max carry 100, box 12) **(rec.)**. No chambered
  round (the MAC-10 fires from an open bolt) **(rec.)**? Reserve per the P12c rule **(rec.)**?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: the CS MAC-10 values (30 rounds, base damage 29, 0.07 s, Full-Auto only, CS spread, recoil and range modifier); the existing .45 ACP shared with the HK USP; no chambered round (open bolt); reserve per the P12c rule.
- [x] **Q8 — Sustained-fire accuracy.** Both use the defaults (drop 1 % per shot, min 70 %, stable 1.5 s / 1.2 s crouched; no
  SustainedFor row) **(rec.)**, or does either get a named override (as the AR-10's 5 %)?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** **changed:** the AK-47 drops **2 % per shot** (a named override; min accuracy 70 % and stable time 1.5 s / 1.2 s crouched stay at the defaults). The MAC-10 uses all three defaults (no SustainedFor row).
- [x] **Q9 — Third-person holds.** AK-47: "ak47" with the Rifle set, as in CS **(rec.)**. MAC-10: the CS one-handed SMG hold of the TMP
  / MAC-10 (your note 2) **(rec.)**; the architect checks the player model offers it and reports if not. MP7 unchanged (your note 1).
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: AK-47 "ak47" with the Rifle set; MAC-10 the CS one-handed TMP / MAC-10 hold (the architect reports if the player model lacks it); MP7 unchanged.
- [x] **Q10 — The AUG A2 check.** A separate small task P14x "AUG A2 third-person hold check": the architect compares today's hold
  ("ak47") with CS ("carbine") on screenshots and proposes; nothing changes until you approve **(rec.)**. Or only a note in the AK-47
  task?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: a separate small task P14x "AUG A2 third-person hold check"; the architect compares and proposes on screenshots; nothing changes until the human approves.
- [x] **Q11 — FGD.** armoury item 4 relabelled "weapon_ak47 (CS AK-47) [TF]", item 3 "weapon_mac10 (CS MAC-10) [TF]", both added to the
  header's kept-items list **(rec.)**?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: item 4 "weapon_ak47 (CS AK-47) [TF]", item 3 "weapon_mac10 (CS MAC-10) [TF]", both added to the header's kept-items list (CRLF kept).
- [x] **Q12 — NPCs.** Neither weapon is carried by NPCs in this round **(rec.)**?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: neither weapon is carried by NPCs in this round.
- [x] **Q13 — Flow and order.** Order: P14v AK-47, then P14w MAC-10 (same registry / import / self-test files), then P14x AUG check
  (independent, can run in parallel) **(rec.)**. Same approval flow as P14q: the feature-list and task-description gates are waived
  and you verify the finished work **(rec.)**, or review each step?
  **Answer (human, 2026-12-02, relayed by the coordinator: every recommended answer approved, one change at Q8):** as recommended: order P14v AK-47, P14w MAC-10, P14x AUG check (independent, may run in parallel); the feature-list and task-description gates are waived as for P14q; the human verifies the finished work.

### Approval

- [x] Open questions Q1 to Q13 answered by the human on 2026-12-02 (all as recommended except Q8: AK-47 drop 2 %).
- [x] This section approved by the human on 2026-12-02; the feature-list and task-description gates are waived (as for P14q); the human verifies the finished work.

## P14y addition — XM1014 back-weapon re-tune (2026-12-02)

### Goal

The XM1014's back-weapon row (`content/tactical-force/data/weapons/weapon_xm1014.json`, `backWeapon` slot 0) makes the shotgun on
the player's back sink into the body in two poses: crouch-walk (torso -3.07) and jump (torso -1.60, head 7.10); the
TestBackPenetration limit is -1.0. P14v found this when it tried to add `xm1014` to the test's Primary-weapon code list and left it
out. Re-tune the row so the XM1014 looks right on the back and no longer penetrates, then add `xm1014` to the test list so it stays
right.

### Scope and assumptions

- In: a hand-tuned XM1014 `backWeapon` row, made with the dev tools named in CLAUDE.md (`tf_dev_backweapon_*`) and judged from
  screenshots (right side and behind-right, standing), compared side by side with the old row and with the M3 as a reference;
  `xm1014` added to the TestBackPenetration code list, and the test passes.
- Out: any other weapon's row or behaviour; the XM1014's ground row; the back-weapon drawing code; the test's limit.

### Open questions

None. The human said yes to this separate task on 2026-12-02 and approved the requirement, scope and acceptance.

### Approval

- [x] This section approved by the human on 2026-12-02; the feature-list and task-description gates are waived (as for P14q); the
  human verifies the finished work.

## P15z addition — first-person camera at the player model's eyes (2026-12-04)

Status: **Q1 to Q12 answered by the human on 2026-12-04 ("accept all": every recommended answer).** Open questions: **12 of 12
resolved.** Section APPROVED by the human on 2026-12-04. Task: `p15z-eye-height-camera/` (feature-list and description gates waived, Q12).

Requested by the human on 2026-12-04 (in conversation, relayed by the coordinator): the first-person camera must be at the player
model's eyes.

### Goal

Today the first-person camera sits at the stock Half-Life heights (28 above the hull centre standing, 12 crouched): standing, that is
64 units above the feet, above the top of the terror / sas head (about 62), so the player looks out from over his own head. The
outcome: in every player state the camera (which is also where shots start) sits at the eyes of the model the player is wearing,
wherever the collision hull allows it, with heights that come from the model itself, so a new or changed player model needs no
hand-typed numbers.

### Already decided (human, 2026-12-04; not reopened here)

1. **Fixed heights per player state, no live bone tracking** (no view sway). States: standing, crouched, swimming / in water,
   jumping / falling.
2. **Heights calculated from the model, at precache.** When a player model is precached (the server's player precache step loads
   `terror.mdl`, `sas.mdl` and the `models/player.mdl` fallback), the game reads that model's pose for each state at level pitch
   (the middle blend of the 9-blend aim sequences), takes the eye as the `Bip01 Head` bone plus an eye offset in that bone's frame,
   and keeps the result per model (each model computed once). Setting a model on a player (spawn, team change, model change) only
   looks up the stored result. Movement uses the stored height for the current state; changes between states stay smooth, like the
   duck blend today. (Updated by the human 2026-12-04: "calculate at precache", not when the model is set on a player.)
3. **Collision hulls unchanged** (standing 72, crouched 36). Map clip hulls are baked at compile time and the engine is stock;
   deriving the hull from hitboxes is impossible.
4. **Hull rule:** if a state's computed eye is above the top of that state's hull, that state keeps the stock height. Measured today:
   crouched eyes about 47 above the feet are above the 36 hull, so crouched keeps 12 (30 above the feet); standing, jumping and
   swimming eyes about 58 above the feet fit the 72 hull, so they move to the eyes (view offset about 22 instead of 28).
5. **Server and client prediction use identical numbers** (the view origin is also the shot origin). The coordinator proposed that
   the server computes and sends them to the client; the mechanism is the architect's, the identical-numbers rule is a constraint.

### What exists today (checked 2026-12-04)

- Stock heights in two places: the server's `VEC_VIEW` / `VEC_DUCK_VIEW` and the shared player movement's own copies (also a dead
  view height of -8). The player spawn, the NPC player base (`CBaseNpcPlayer`: Black Ops, zombie) and two stock HL monsters use the
  server values.
- Things that read the eye height today and will follow the change unless the human says otherwise: where shots and traces start,
  the PVS / anti-wallhack visibility origin (P13q), AI sight of the player, the movement code's "eyes under water" test (water level
  3: drowning, underwater view), first-person spectating of another player.
- terror.mdl / sas.mdl: no eye bone or eye attachment, model eye position (0,0,0), `Bip01 Head` present (head hitbox on it). Nose
  tip in the head-bone frame: terror about (7.8, 4.1, 0), sas about (7.1, 3.6, 0). Swim / tread-water and jump poses not measured yet.

### Scope & assumptions

In scope:
- Players (human clients and SyPB bots, which are players) in single-player and multiplayer: the per-model, per-state eye heights
  computed at precache, the hull rule, smooth changes between states, identical numbers on server and client.
- Test-build self-tests for the stored per-model results and the per-state heights (including the hull rule); evidence runs in the
  test build in SP and MP (side / third-person screenshots comparing the camera position with the model's head, standing, crouched,
  jumping, in water, for terror and sas); a real-build smoke run. Judged by eye on screenshots; no measured-fit criterion beyond the
  hull rule. Game runs only through `scripts\run.bat` in an agent worktree / separate dist, never the user's `dist\x64`.

Out of scope (unless an answer below moves it in):
- Collision hulls, maps, the engine.
- Per-frame head tracking, view bob or sway changes.
- New player models or editing the models.

### Constraints that affect the stack

None beyond the decided stack: game code only (server, shared movement, client), stock engine, Windows x64, SP and MP. The
precache-time calculation depends on the server being able to read a precached model's bones at that moment, and the client must
have the same numbers before it predicts its first move (see Q2).

### Open questions

- [x] **Q1 — Model without `Bip01 Head`, or a pose missing.** If a precached player model lacks `Bip01 Head` or the sequence for a
  state (e.g. an HL `models/player.mdl` with different sequence names), what happens? Recommended: every state that cannot be
  computed keeps the stock height, and a `TF...` log line names the model and state; nothing fails.
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: every state that cannot be computed keeps the stock height; a `TF...` log line names the model and state; nothing fails.
- [x] **Q2 — Cases where "calculate at precache" may not work.** (a) A model set on a player that was never precached (a client
  model key the server did not precache, or a model added later): recommended, the stock heights apply and a log line says so (no
  late calculation). (b) The client needs the numbers before its first predicted move; if the server's numbers reach the client
  only after it spawns, recommended, the client predicts with the stock heights until they arrive, and the architect makes them
  arrive before the first spawn if the engine allows. (c) If the stock engine does not expose a model's bone data at precache time
  on the server, the architect reports it and the human decides (no silent switch to "calculate on set"). Agree?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: (a) a never-precached model gets the stock heights and a log line; (b) the client predicts with the stock heights until the server's numbers arrive, and the architect makes them arrive before the first spawn if the engine allows; (c) if the server cannot read a precached model's bones at precache time, the architect reports it and the human decides (no silent switch to "calculate on set").
- [x] **Q3 — Eye offset in the head-bone frame.** One offset shared by every player model (recommended; terror and sas have nearly
  the same nose position), chosen by the architect a little above / behind the nose tip and judged by the human on screenshots; or
  a per-model value?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: one offset shared by every player model, chosen by the architect a little above / behind the nose tip, judged by the human on screenshots.
- [x] **Q4 — Jumping while ducked, and the jump pose.** A ducked jump uses the crouched hull. Recommended: a player who is ducked
  uses the crouched height whether on the ground or in the air; the jumping / falling height applies only with the standing hull.
  The jump pose is the model's jump sequence at its middle frame (architect to confirm the sequence). Agree?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: a ducked player uses the crouched height on the ground and in the air; the jumping / falling height applies only with the standing hull; the jump pose is the model's jump sequence at its middle frame (architect confirms the sequence).
- [x] **Q5 — Swimming and the "eyes under water" test.** The swim state uses the swim / tread-water pose. The movement code decides
  "head under water" (drowning, underwater view) from the eye height, so lower eyes go under water a little later when wading
  deeper. Recommended: that test follows the new eye (it is where the camera is), and the architect makes sure the switch between
  the in-water and standing heights cannot flicker at the surface. Agree?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: the swim state uses the swim / tread-water pose; the "head under water" test follows the new eye; the switch between the in-water and standing heights must not flicker at the surface.
- [x] **Q6 — Ladder.** No ladder state was listed. Recommended: on a ladder the standing (or crouched, if ducked) height applies.
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: on a ladder the standing height applies (crouched if ducked).
- [x] **Q7 — Dead and spectator views.** Recommended: the dead view (-8) and free / chase spectator views stay as today; first-person
  spectating of another player shows that player's new eye height automatically.
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: the dead view (-8) and free / chase spectator views stay as today; first-person spectating of another player shows that player's new eye height.
- [x] **Q8 — Everything that uses the eye follows it.** Shots, traces, the PVS / anti-wallhack origin and AI sight of the player all
  start about 6 units lower when standing (so a player sees and shoots over slightly less cover). Recommended: accept; no separate
  shooting height. Agree?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: accepted: shots, traces, the PVS / anti-wallhack origin and AI sight of the player all follow the new eye; no separate shooting height.
- [x] **Q9 — View model (v_) position.** The v_ model is drawn at the camera, so it moves down with it and its place on screen does
  not change. Recommended: no v_ re-tune in this task; if the human sees something wrong on the screenshots, a separate task.
  Scope zoom / reticles are screen-space and unaffected.
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: no v_ re-tune in this task; anything wrong seen on the screenshots becomes a separate task.
- [x] **Q10 — SyPB bots.** Bots are players, so their camera and aim origin get the same heights through the same movement code.
  Recommended: no bot-specific change; the architect checks the bot code has no own hard-coded eye height and, if it has, makes it
  use the player's eye. Agree?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: no bot-specific change; the architect checks the bot code for its own hard-coded eye height and, if found, makes it use the player's eye.
- [x] **Q11 — NPC players (Black Ops, zombie).** They use the stock heights for their sight and shot origin; they have no camera.
  (a) Leave them unchanged in this task **(rec.)**: the requirement is the first-person camera, and touching NPC eyes would also
  pull in the NPC death-on-the-floor evidence rule; or (b) give them their own model's computed heights with the same rule.
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: (a) NPC players (Black Ops, zombie) are unchanged in this task.
- [x] **Q12 — Flow.** Recommended: as for P14q / P14v, the feature-list and task-description gates are waived; the product owner
  writes `p15z-eye-height-camera/description.txt` from this section and the human verifies the finished work (screenshots in SP and
  MP). Or review each step?
  **Answer (human, 2026-12-04, "accept all", relayed by the coordinator):** as recommended: the feature-list and task-description gates are waived; the product owner writes `p15z-eye-height-camera/description.txt` from this section; the human verifies the finished work (screenshots in SP and MP).

### Approval

- [x] Open questions Q1 to Q12 answered by the human on 2026-12-04 ("accept all", relayed by the coordinator).
- [x] This section approved by the human on 2026-12-04; the feature-list and task-description gates are waived (Q12); the human
  verifies the finished work.
