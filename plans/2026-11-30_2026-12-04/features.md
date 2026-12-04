# Features — sprint 2026-11-30 to 2026-12-04

P9 (circular HUD minimap) is in this sprint too; its scope lives in `p9-minimap/description.txt`.
This file adds P10 and P11. Goal and decisions: `goal.md` (P10 approved 2026-11-28, OQ1-OQ9 resolved;
P11 approved 2026-11-28, OQ-P1 to OQ-P11 resolved).

Note (2026-11-28, P11): P11a removes every Half-Life player weapon. The P10 text below that names the
Glock, Python, MP5, Shotgun or the "other weapons" describes what shipped in P10a/P10b; F10.1's
per-weapon criteria are retired (see F10.1). The accuracy model, its archetypes and the crosshair stay and
apply to the HK USP (F11.3) and future weapons.

## P10 — Dynamic crosshair with a real accuracy model

Terms used below:
- **Bullet weapons:** at P10 time, Glock (primary and secondary fire), .357 Python, MP5 (bullets),
  Shotgun (primary and secondary fire). From P11 on, every weapon with an accuracy profile (today the HK
  USP, F11.3).
- **Other weapons:** crowbar, satchel, snark, tripmine, egon, gauss, crossbow (unzoomed), RPG, hornet
  gun, hand grenade, MP5 grenade launcher.
- **Spread:** how far from the aim point a shot can land. **Resting spread:** the spread of a first
  shot while standing still on the ground.
- **CS profile:** the CS 1.6 weapon whose accuracy a bullet weapon copies: Glock → Glock-18,
  Python → Desert Eagle, MP5 → MP5 Navy, Shotgun → M3 (OQ1).
- **Shot-group test:** stand a fixed distance from a flat wall on de_crossfire and fire a fixed number
  of shots in a given state. Then measure the spread of the impact marks. "Tighter" or "wider" in the
  criteria below means a group measured this way.

### Priority & sequencing

| ID    | Feature                               | MoSCoW            | Task                    | Depends on |
|-------|---------------------------------------|-------------------|-------------------------|------------|
| F10.1 | Movement-, stance- and fire-based accuracy | Must          | P10a accuracy model     | none       |
| F10.2 | Three dynamic crosshair styles        | Must              | P10b dynamic crosshair  | F10.1      |
| F10.3 | Crosshair console settings            | Must              | P10b dynamic crosshair  | F10.2      |
| F10.4 | Crosshair visibility rules            | Must              | P10b dynamic crosshair  | F10.2      |
| F10.5 | Crosshair page in the Options menu    | Won't (this sprint) | later task, not planned | F10.3    |

Build order: P10a, then P10b. P10b reads the spread that P10a produces, so they cannot run in
parallel. P10b starts with a mockup that the human approves (OQ9). Either task can run alongside P9
work because they share no behaviour.

---

### F10.1 — Movement-, stance- and fire-based accuracy (P10a)

**User story.** As a player, I want my shots to be accurate when I stand still, crouch or fire in short
bursts, and inaccurate when I run, jump or hold the trigger, so that careful tactical play is rewarded.

**Acceptance criteria** (generic; they apply to every weapon with an accuracy profile, today the HK USP)
- Given a bullet weapon, when I fire a first shot standing still on the ground, then it lands within
  that weapon's CS-profile resting spread.
- Given a bullet weapon, when I fire while running, then the shot group is wider than at rest.
  Walking speed falls between resting and running.
- Given a bullet weapon, when I fire while airborne (jumping or falling), then the shot group is wider
  than when running.
- Given a bullet weapon, when I fire while crouched and still, then the shot group is tighter than
  standing still.
- Given a bullet weapon, when I hold fire at its fire rate, then the spread widens per CS's real-time
  formula, up to the CS-profile maximum.
- Given I stop firing, when the CS-profile recovery time has passed, then the next shot is back to
  resting spread. Recovery after a partial burst is partial.
- Given each bullet weapon, then its resting spread, widening per shot, maximum and recovery match its
  CS profile. The architect's design documents the values and where they came from.
- Given single-player and multiplayer, then the same weapon in the same state has the same spread (OQ5).
- Given multiplayer with client-side weapon prediction on, then the impact marks the player sees
  match where the server put the shots. A shot-group test gives the same result with prediction on and
  off.
- Given a tester, then they can read the current spread in-game, so shot-group results can be checked
  against the expected value.
- Given any weapon, then the camera view punch is unchanged from today. No CS view kick is added (OQ6).
  (From P11c the HK USP adds its own CS recoil, F11.3; that is a weapon feature, not a model change.)
- Given a future bullet weapon (for example a Colt M1911 or M4A1), when it is added, then it needs only
  one accuracy profile of an existing archetype (pistol, rifle/SMG, or fixed cone), one registry row,
  and the standard spread call in its fire code. It needs no change to the model, networking,
  prediction, the spread readout or the crosshair. A documented M1911/M4A1 example is in the README
  "Accuracy" section. (Human, 2026-11-28: "make sure these type of weapons could be re-used in future
  when I want to add more weapons.")
- Given the archetypes (pistol, rifle/SMG, fixed cone), then the self-tests keep covering each of them
  after the Half-Life weapons are removed (P11a keeps the former CS profiles as test fixtures).

**Retired criteria (historical, 2026-11-28, P11a).** They held when P10a shipped. The weapons they name
are removed by F11.1, so they are no longer tested:
- ~~MP5: for the running, airborne and crouched criteria, compare the shots after the first; the CS MP5
  first shot has zero spread in every state.~~
- ~~Sustained fire per weapon: the Glock secondary maxes out after about 9 shots and the MP5 from the
  10th shot. The Glock primary widens slightly and does not max out within one magazine. The Python does
  not widen, because its CS recovery (0.4 s) is shorter than its 0.75 s cycle. The Shotgun does not
  widen. Python recovery can only be seen if it is fired again within 0.4 s of a shot.~~
- ~~The Shotgun has no widening, maximum or recovery, as with the CS M3.~~
- ~~Given the MP5 and the Shotgun, then the moving, crouch and (Shotgun only) airborne factors are
  Tactical Force extensions taken from CS's crosshair factors. CS 1.6 has no such spread terms for the
  MP5 Navy or the M3. The values are in P10a's description.txt.~~
- ~~Given the Glock secondary (CS Glock-18 burst values), then a TF extension makes its walking/running
  spread at least its standing spread x1.5 (walking blended by speed). The order is crouched < standing
  < walking < running < airborne. CS 1.6 burst values alone would make standing wider than moving.
  (Human, 2026-11-28: "for glock, moving has less accuracy than standing and couching".)~~
- ~~Given the Glock, then secondary (rapid) fire is less accurate than primary fire.~~
- ~~Given the Shotgun, then the pellet pattern widens and tightens with the same movement, crouch and
  air rules. Primary and secondary fire keep their relative difference. Holding fire does not widen it.~~
- ~~Given the other weapons, then their behaviour and accuracy are unchanged.~~

**Edge cases & error handling**
- Frame rate: the same burst gives the same spread at 30, 60, 144 and uncapped FPS. Recovery
  timing does not depend on frame rate or server tick rate.
- Weapon switch, reload, death and respawn reset the spread to resting.
- Firing on an empty magazine (dry click) does not widen the spread.
- Ladders and water: follow CS 1.6 behaviour (off the ground counts as airborne). The design states
  what this means for each case.
- Landing: the airborne penalty ends when the player is back on the ground, as in CS.
- Single-player save/load: after loading, the spread is at resting.
- Several players firing at once on a listen server: each player's spread depends only on that
  player's own movement and fire.
- (Historical: the Python is removed by F11.1.) Python zoom (multiplayer): zooming does not change
  spread. Assumption: this matches today's behaviour and is not a request.

**Out of scope / assumptions**
- NPC and monster accuracy is unchanged.
- Damage, fire rate, ammo and weapon balance other than spread are unchanged.
- No HUD change in P10a. The stock crosshair stays until P10b.

---

### F10.2 — Three dynamic crosshair styles (P10b)

**User story.** As a player, I want to choose a Counter-Strike-style crosshair that shows my real
accuracy as it changes, so that I know when a shot is worth taking.

**Acceptance criteria**
- Given style 0, then the crosshair is a CS 1.6 crosshair: four lines (top, bottom, left, right)
  around an empty centre gap.
- Given style 1, then it is the style 0 crosshair plus a centre dot.
- Given style 2, then it is a circle plus a centre dot.
- Given styles 0 and 1 with a bullet weapon, when I run, jump or spray, then the gap widens. When I
  stop, it returns to its resting size with CS-like timing. It approximates spread; it is not an
  exact boundary (OQ7). The line gap comes from each weapon's accuracy profile (a base gap plus the real
  spread, with CS-like movement factors, decay and shot fade), not from CS's per-weapon gap table. A
  resting gap can therefore differ a little from CS's (Glock about 16 px instead of 18 px at 1080p)
  (OQ-B4).
- Given styles 0 and 1, then the gap and line length never exceed the largest CS 1.6 crosshair (gap
  capped at 15 units of a 480-line screen, about 34 px at 1080p). Any user gap setting is added after
  the cap. (Human: "Crosshair is too big, consider limit them like what Counter strike does".)
- Given style 2 with a bullet weapon, then the circle's radius on screen equals the current spread, up
  to the same maximum radius (about 34 px at 1080p, spread 0.047). Above it the circle is capped and not
  exact, for example the Shotgun, the Glock secondary above 0.047, and airborne states. The human
  accepted this.
- Given style 2 with the spread below the cap, then in a shot-group test at rest, running, crouched and
  after a 10-shot spray, at least 95% of impacts land inside the circle drawn at the moment of firing
  (OQ7).
- Given a weapon with a secondary mode, then the circle shows the mode of the button held.
- Given style 2 at a small spread (for example a resting pistol), then the circle never draws smaller
  than 5 units of a 480-line screen (7.5 px at 720p, 11.25 px at 1080p, 15 px at 1440p), so it stays
  clearly outside the dot. Below that size the circle is larger than the spread, so shots stay inside
  it. (The human chose "2. b" after the windowed "too small" report.)
- Given style 2, when the resolution or field of view changes, then the circle still marks the true
  spread.
- (Historical; rule kept for future weapons. F11.1 removes every "other weapon", so this cannot be
  tested until a non-bullet weapon is added.) Given an "other weapon", then the crosshair widens with movement and air and tightens when crouched,
  but firing does not widen it and accuracy does not change (OQ2).
- Given any weapon with an accuracy profile, including future weapons, then the crosshair works with
  no per-weapon crosshair code.
- Given any style, then the stock Half-Life crosshair is never drawn as well. There is no stock
  style (decision 5).
- Given a new player, then the default is style 0, CS green, dynamic on (OQ4), semi-transparent
  (alpha 130, was 200). (Human: "I want crosshair color to be transparent, the thick color is so cheap".)
- The human approved a mockup of the three styles at rest, running and spraying before
  implementation (OQ9).

**Edge cases & error handling**
- Resolutions 1280x720, 1920x1080, 2560x1440, and 4:3 and ultra-wide aspect ratios: the crosshair is
  centred, crisp, and the same relative size.
- Very high spread (airborne spray): the crosshair is bounded by the CS maximum, so it stays on screen
  and does not cover the whole view.
- Windowed mode: sizes match fullscreen at the same resolution. The "too small" report was checked
  and is not a bug. The resting pistol circle is now kept at the minimum size above.
- Lag in multiplayer: the crosshair follows the local predicted state with no visible stutter.
- No noticeable frame-time cost compared with the stock crosshair.

**Out of scope / assumptions**
- No hit markers, no "on target" colour change, no aim-assist feedback (decision 9).
- No new art assets are required.

---

### F10.3 — Crosshair console settings (P10b)

**User story.** As a player, I want to tune the crosshair's style and look from the console, and keep
my choice between sessions, so that it suits my eyes and my screen.

**Acceptance criteria**
- Given the console, then I can set: style (0, 1, 2), size, thickness, gap, colour, alpha
  (transparency), outline on/off, dot size, and dynamic on/off. The setting names are the architect's
  call (proposed: a `tf_crosshair_*` family).
- Given a changed setting, then the crosshair updates at once, with no map reload or restart.
- Given I quit and start the game again, then my settings are kept.
- Given dynamic off, then the crosshair stays at its resting size. Accuracy is still real, so only the
  display stops moving.
- Given a new player, then the default alpha (transparency) is 130 (was 200). Alpha applies to every
  part of the crosshair, outline included.
- Given multiplayer, then my settings affect only my screen. A server cannot change them.

**Edge cases & error handling**
- Out-of-range values (style 7, negative size, alpha above maximum) are clamped to the nearest valid
  value or fall back to the default. The game never crashes and the crosshair never disappears because
  of a bad value.
- An invalid colour value falls back to the default colour.
- Size 0 or thickness 0 is clamped to the smallest visible value. Hiding the crosshair is done with
  `crosshair 0`.
- The dot size setting is ignored for style 0, which has no dot.

**Out of scope / assumptions**
- No Options menu page (F10.5, deferred).

---

### F10.4 — Crosshair visibility rules (P10b)

**User story.** As a player, I want the crosshair only when it is useful, so that it never clutters
death screens, spectating, scoreboards or scopes.

**Acceptance criteria**
- Given `crosshair 0`, then the new crosshair is hidden. With `crosshair 1` it shows again (decision 6).
- Given I am dead, then it is hidden. After respawning it shows again (decision 8).
- Given I am a spectator in any spectator mode, then it is hidden (decision 8).
- Given intermission (end of match or level), then it is hidden (decision 8).
- (Historical; rule kept for future weapons. F11.1 removes the crossbow and the Python, so no zoom
  weapon remains to test this with.) Given I zoom (crossbow scope, Python zoom), then the stock zoom crosshair or overlay shows instead,
  and the new crosshair comes back when I unzoom (decision 3).
- Given the HUD is hidden (by the player's `hud_draw 0` or by the game), or I have no weapon
  (for example after dropping my only weapon, F11.4), then it is hidden. There is no suit condition:
  the HEV suit is removed (F11.2). (Was "no suit or no weapon (start of single-player)".)

**Edge cases & error handling**
- Dying while zoomed, or zooming during intermission, never shows both crosshairs.
- Switching weapons quickly never shows the stock crosshair for a frame.

---

### F10.5 — Crosshair page in the Options menu (deferred)

**User story.** As a player, I want to pick and preview my crosshair in the Options menu, so that I do
not need the console.

Status: **Won't (this sprint).** Deferred by OQ3. It will be planned as a later task on top of F10.3's
settings. No task folder yet.

---

### Open questions

None. OQ1-OQ9 in `goal.md` were resolved on 2026-11-28. Anything new the architect finds goes back to
the human through the product owner.

### Change log

- 2026-11-28: F10.1 aligned with P10a's architect questions OQ-A1, OQ-A2 and OQ-A4. The human accepted
  the defaults and the developer approved them. Changes: the MP5 first-shot rule, TF-extension
  movement/crouch/air factors for the MP5 and Shotgun, sustained-fire expectations for each weapon, and
  no sustained-fire widening for the Shotgun.
- 2026-11-28: F10.1 gained the future-weapons reuse criterion (the human's new requirement). F10.2
  gained the matching crosshair criterion: any profiled weapon works with no per-weapon code.
- 2026-11-28: Glock secondary. The human first accepted CS-faithful values (standing wider than
  moving), then changed their mind: "Ah wait, for glock, moving has less accuracy than standing and
  couching". The briefly added F10.1 exception and the F10.2 "narrows when moving" criterion were
  removed. A TF extension was added to F10.1: Glock secondary moving spread is at least standing x1.5.
- 2026-11-28: F10.2 records the OQ-B4 note: line gaps come from each weapon's profile and can differ a
  little from CS's gap table. F10.4 clarifies that a hidden HUD includes `hud_draw 0` and the game hiding
  the HUD. Both mirror P10b's description.txt (criteria 4a and 20).
- 2026-11-28: P10b Revision 3, after shipping (PrimeXT #7, tf-base-7; hl #10). F10.2 now caps the line gap
  and the circle at the CS 1.6 maximum (about 34 px at 1080p). The 95%-inside circle test applies only
  below that cap; above it the circle is capped and not exact (the human accepted this, "1. a"). F10.2 and
  F10.3 now have a default alpha of 130 (was 200). The windowed "too small" report was checked: not a bug.
  A follow-up for a larger circle minimum size (the human chose "2. b") is in progress; its wording will
  come from the developer.
- 2026-11-28: the "2. b" follow-up shipped (PrimeXT #8, tf-base-8; hl #11). F10.2 now has a circle
  minimum size: 5 units of a 480-line screen, 11.25 px at 1080p (was 6.5 px). This mirrors P10b criterion
  5c. The 95%-inside test is unaffected.
- 2026-11-28: P11 alignment (product owner). F10.1's per-weapon criteria for the Glock, Python, MP5 and
  Shotgun, and the "other weapons unchanged" criterion, moved to a "Retired criteria (historical)" list,
  because F11.1 removes those weapons. The generic criteria stay; an archetype self-test coverage
  criterion was added (P11a keeps the CS profiles as fixtures). The Python zoom edge case is marked
  historical. F10.4 now says "no weapon" instead of "no suit or no weapon", because F11.2 removes the suit.

---

## P11 — Counter-Strike-style weapons: remove HL weapons and the HEV suit, add the HK USP, drop and slots

Goal and decisions: the P11 section of `goal.md` (approved 2026-11-28, OQ-P1 to OQ-P11 resolved). Design:
the P11 section of `architecture.md` and each task's `architecture-design.md`. The full numbered criteria
are in each task's `description.txt`; the criteria below match them.

Terms used below:
- **Half-Life player weapons (14):** crowbar, 9mm handgun (Glock), .357 Python, MP5 (with grenade
  launcher), shotgun, crossbow, RPG, gauss, egon, hornet gun, hand grenade, satchel charge, tripmine and
  snark, as weapons a player carries.
- **World entities that stay:** wall-mounted tripmines, snarks placed as monsters, rocket turrets (and
  the rockets they fire), NPC grenades, hornets and Apache rockets.
- **Smoke run:** a single-player map, and a multiplayer listen server on de_crossfire with a second
  client, each watched for engine errors (`Host_Error`).

### Priority & sequencing

| ID    | Feature                                    | MoSCoW | Task                          | Depends on          |
|-------|--------------------------------------------|--------|-------------------------------|---------------------|
| F11.1 | No Half-Life weapons or ammo               | Must   | P11a remove HL weapons        | none                |
| F11.2 | No HEV suit; 100 HP, no armour             | Must   | P11b remove HEV suit          | F11.1               |
| F11.3 | HK USP secondary pistol and .45 ACP ammo   | Must   | P11c HK USP                   | F11.2, F10.1, F10.2 |
| F11.4 | Drop (G), pick-up and one weapon per slot  | Must   | P11d weapon drop and slots    | F11.3               |
| F11.5 | HK USP tracer from the barrel, shorter     | Must   | P11e HK USP tracer            | F11.3, F11.4        |
| F11.6 | Round in the chamber (reload to 12 + 1)    | Must   | P11f chambered round          | F11.3, F11.4        |
| F11.7 | View model always mirrored; no cl_righthand | Must  | P11g view model always mirrored | F11.5, F11.6      |
| F11.8 | Weapons declare whether they eject shells  | Must   | P11h shell-ejection property  | F11.7               |
| F11.9 | Colt Python revolver and .357 Magnum ammo  | Must   | P11i Colt Python              | F11.8, F11.4, F11.6 |
| F11.10 | `give <weapon-code>` replaces the slot's weapon | Should | P11j give command        | F11.9, F11.4        |
| F11.11 | Unused HL weapon assets moved out of the dev install | Should | P11k clean HL dev install | F11.9, F11.10 (merge order) |
| F11.12 | Minimal Half-Life base install (NPCs, items, grenades, box model) | Should | P11l minimal valve | F11.11, F11.10 (merge order), F11.4 |
| F11.13 | Colt Python per-shot spread penalty and recovery | Should | P11m Colt shot recovery | F11.9, F10.1, F10.2 |
| F11.14 | Test map `fy_dust_c11` on the dev install | Should | P11n fy_dust_c11 | none (uses the P11c/P11i import script) |
| F11.16 | Counter-Strike move speeds: base 250, weapon penalties, minimum floor | Must | P11p CS move speed | F11.3, F11.9, F11.4 |
| F11.15 | AWP sniper rifle: one-level scope, mandatory scope-overlay blur | Must | P11o AWP | F11.14, F11.16, F11.4, F11.6, F11.8, F11.10, F10.1, F10.2 |

Build order: P11a, P11b, P11c, P11d, then P11e (added 2026-11-28 from the human's tracer report; it
builds on the merged P11d), then P11f (added 2026-11-28, chambered round; built on P11e for merge order),
then P11g (added 2026-11-28, view model always mirrored; built on P11f for merge order),
then P11h, P11i, P11j and P11k (all added 2026-11-28: the shell flag, the Colt Python that needs it, the
`give` swap that needs two secondaries, and the dev-install clean-up that must see the Colt's import
sources; P11k is `hl`-only and follows P11j for merge order), then P11l (added 2026-11-28: the minimal
base install; it extends P11k's tool and quarantine and needs a new game-code release after P11j),
strictly in sequence, then P11m (added 2026-11-29: the Colt's per-shot spread penalty; it shares no files with
P11l and can run in parallel with it, but its fork release follows the latest tag), then, added 2026-11-29 and delivered strictly in this order (human,
2026-11-29): P11n (the test map, `hl` only), P11p (CS move speeds; the next fork release) and P11o (the AWP; the fork
release after P11p's, tested on P11n's map). P11n and P11p share no files; P11o needs both (it uses P11p's
speed-penalty rule and both P11n and P11o extend the import script). Feature IDs follow the order the designs were
written (F11.15 AWP, F11.16 speeds), not the delivery order. P11b depends on P11a only for merge order
(they change the same player and starting-equipment behaviour). P11d needs the USP to be tested. No P11
task can run in parallel with another. P9 and P10 have shipped, so nothing else blocks P11.

---

### F11.1 — No Half-Life weapons or ammo (P11a)

**User story.** As a player of Tactical Force, I only find Tactical Force (Counter-Strike-style) weapons
in the game, so that the mod plays like a tactical shooter and not like Half-Life.

**Acceptance criteria**
- Given single-player or multiplayer, then none of the 14 Half-Life player weapons can be obtained: not
  from map entities, `give`, impulse 101, map equipment entities (game_player_equip), multiplayer spawn
  defaults, or NPC drops.
- Given a map or a `give` command, then none of the Half-Life ammo pickups for those weapons can be
  obtained either (9mm clip, 9mm AR, 9mm box, AR grenades, .357, buckshot, crossbow, RPG, gauss/egon,
  and their aliases).
- Given a Half-Life map that places those weapons or ammo, when it loads, then it loads and plays with no
  `Host_Error`, and none of them lies on the floor. The game removes them on purpose from an explicit
  list of removed classnames, not by the engine failing to find them (OQ-P6).
- Given developer mode, when a map loads, then the console shows how many listed entities were removed
  on that map. The count matches the entities in the map and restarts on each new map.
- Given `give` or a map equipment entity names a removed item at runtime, then nothing is given, nothing
  errors, and the same list blocks it.
- Given an NPC that used to drop a Half-Life weapon on death (Barney, human grunt, alien grunt), when it
  dies, then it drops nothing and nothing errors.
- Given a map with wall-mounted tripmines, monster snarks or rocket turrets, then they still work (a
  tripmine beam explodes on touch, a turret fires rockets that explode). They are not on the removal list
  and are not counted by it. NPC grenades, hornets and Apache rockets are unchanged.
- Given P11a alone (before F11.3), when a player spawns, then they have no weapon, and the HUD weapon
  parts and the crosshair hide correctly with no error.
- Given the accuracy model (F10.1) and the dynamic crosshair (F10.2), then they still work for future
  weapons, and their self-tests still cover the pistol, rifle/SMG and fixed-cone archetypes.
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- A removed classname missing from the list shows up as an engine "no spawn function" line. The smoke
  run's log check catches it.
- A map whose logic waits for a weapon pickup to trigger something never fires that trigger. Accepted
  (OQ-P6).
- Level change: the removal count starts again for the new map, with no carry-over.

**Out of scope / assumptions**
- New weapons (F11.3), drop and slot rules (F11.4), the HEV suit (F11.2).
- NPC weapons and NPC damage.

---

### F11.2 — No HEV suit; 100 HP, no armour (P11b)

**User story.** As a player, I have my full HUD, flashlight and 100 HP from the moment I spawn, with no
Half-Life suit to find, so that the game behaves like Counter-Strike.

**Acceptance criteria**
- Given any spawn or respawn in single-player or multiplayer, then the player has 100 health (maximum
  100) and 0 armour.
- Given a map that places a suit, when it loads, then the suit is removed by the same explicit list as
  F11.1, and nothing in the game requires the suit.
- Given the first frame of single-player, then the HUD shows (health, ammo, weapon selection, crosshair,
  damage icons, flashlight indicator) with no suit, and the weapon selection keys work.
- Given no suit, then the flashlight turns on and off and its HUD indicator shows.
- Given any mode, then there is no armour: no armour HUD; armour batteries are removed at map load by the
  same list; wall-mounted suit chargers still appear in maps but give nothing when used.
- Given a player below 100 health, when they use a health kit or a wall-mounted health charger, then they
  are healed up to 100 and not beyond, with no suit needed.
- Given any mode, then no HEV voice plays: no logon, health, damage, ammo, death-flatline or pickup
  sentences.
- Given pickups that used to need the suit (long-jump module, antidote, security card, generic items with
  the "only if in suit" flag), then they work without it and with no HEV voice.
- Given a level designer's "start with suit" flag on a spawn point, or "remove suit" on a weapon-strip
  entity, then it is ignored with no error and the HUD stays.
- Given a smoke run (with a kill and a respawn in multiplayer), then there is no `Host_Error`.

**Edge cases & error handling**
- Fall damage, low health and drowning play no HEV sentence.
- A map whose logic waits for the suit pickup never fires that trigger. Accepted (same family as OQ-P6).
- A save game from before P11b may warn about unknown fields when loaded. Accepted: there is no public
  release.

**Out of scope / assumptions**
- CS-style Kevlar/helmet armour (a possible later task).
- Player movement speed, fall damage, drowning.

---

### F11.3 — HK USP secondary pistol and the .45 ACP ammo type (P11c)

**User story.** As a player, I carry an HK USP pistol in my secondary slot that looks, sounds, shoots and
recovers like the CS 1.6 USP, so that pistol fights feel like Counter-Strike.

**Acceptance criteria — weapon**
- Given the weapon list, then the "HK USP" is in the Secondary slot, and key 2 selects it.
- Given a dev install with the assets imported, then the USP uses its own view, third-person and world
  models from its own model folder, named after the weapon code (hk-usp). They come from the downloaded
  addon (which replaces the CS P228 and uses its animation sequences), renamed by the import step. The
  downloaded folder is never modified and none of the files is committed.
- Given the USP, then it behaves like the CS 1.6 USP unsilenced:
  - semi-automatic: one shot per trigger press, at most one shot every 0.15 s;
  - magazine 12, reserve up to 100 rounds of .45 ACP, reload 2.7 s; reload only when the magazine is not
    full and there is reserve ammo; automatic reload when the magazine is empty and the trigger is
    released;
  - a draw animation on deploy, and the first shot is possible 0.75 s after deploy;
  - no holster animation (switching away is immediate), no silencer, and the right mouse button does
    nothing;
  - with an empty magazine, one empty click per trigger press.
- Given the USP, then it plays idle, one of three shoot animations at random, a separate last-round shoot
  animation, reload and draw, as CS plays them. The model's inspect animation is never played (OQ-P4).
- Given a shot, then the CS 1.6 unsilenced USP fire sound plays, installed as the weapon's `hk-usp.wav`
  (OQ-P2). Reload and draw sounds come from the model. Dry fire makes an empty click.
- Given the USP is held, when the player presses the secondary attack (right mouse button), then
  nothing happens: no shot, no animation, no sound, no silencer, no zoom, and no change to the spread.
  (Human, 2026-11-28: the USP has no secondary attack.)
- Given the USP has rounds loaded, when the player presses and holds the fire button, then exactly one
  shot is fired, however long the button is held. When the player releases and presses again (at least
  0.15 s after the previous shot), then exactly one more shot is fired. (Human, 2026-11-28: strictly
  semi-automatic.)
- Given a hit, then damage is 34 at the muzzle, reduced by the CS range factor 0.79 per 500 units, with a
  maximum range of 4096 units and no wall penetration. Hits on players use the CS hitgroup multipliers:
  head x4, stomach x1.25, legs x0.75, chest and arms x1 (OQ-P3). NPC hitgroups are unchanged.
- Given a shot, then the view kicks up by 2 degrees and recovers as in CS.
- Given the USP, then its spread and accuracy are the CS 1.6 USP values through the F10.1 model (pistol
  archetype), and the F10.2 crosshair reacts to it with no USP-specific crosshair code.
- Given any spawn or respawn in single-player or multiplayer, then the player has the USP with 12 rounds
  loaded and 24 in reserve (OQ-P1). Impulse 101 gives it too.
- Given multiplayer with client prediction on, and also off, then the client and the server agree on
  every shot's spread.
- Given a developer with their own copies of the addon and of Counter-Strike, then one script installs
  every asset, checks it is copying exactly the expected files, and writes only into the dev install.
- Given a dev install without the imported assets, then the game still starts and runs with no engine
  error. (What the player sees then is in the design.)
- Given a smoke run, then there is no `Host_Error`.

**Acceptance criteria — .45 ACP ammo type**
- Given the USP, then it uses the ".45 ACP" ammo type (name 45acp) with at most 100 rounds carried. The
  12-round magazine belongs to the weapon.
- Given the USP is held, then the HUD ammo counter shows the .45 ACP icon (from the CS HUD sprites, dev
  install only).
- Given a .45 ACP pickup, when a player walks over it, then it gives 12 rounds and never more than 100 in
  total. If the player is already full, it stays on the ground. Its model is the clip model CS uses for
  this pickup (the Half-Life clip model), installed under the ammo's own folder.
- Given a USP is dropped or picked up (F11.4), then its .45 ACP ammo travels with it.
- Given a future weapon that uses .45 ACP, then it shares the same type, carry limit, icon and pickup with
  no new ammo code. Ammo IDs are fixed and never reuse the old Half-Life ammo IDs.

**Edge cases & error handling**
- Firing on an empty magazine never fires a shot and does not widen the spread (F10.1).
- Pressing reload with a full magazine or no reserve does nothing.
- Holding the trigger fires once; a new press is needed for the next shot.
- The third-person model was made for CS player models and may sit wrongly on the Half-Life player
  model. A fix would be a follow-up (design risk R1).

**Out of scope / assumptions**
- Drop, pick-up and the slot rule (F11.4).
- The silenced USP, per-weapon movement speed, buy menus, money.
- Redistributable assets: not needed, personal home use (OQ-P5).

**Change note (2026-11-28, F11.6 / P11f).** CS 1.6 parity now has one deliberate deviation, by the human's
request: CS 1.6 has no chambered round, so a CS USP always reloads to 12. In Tactical Force a reload with
at least one round loaded gives 13 (12 + 1), and a reload from empty gives 12 (F11.6). The reload rule above
("only when the magazine is not full") now follows F11.6: with 12 loaded the USP can still reload to 13;
with 13 it cannot. A fresh USP still starts with 12. Everything else in F11.3 stays CS 1.6.

---

### F11.4 — Drop (G), pick-up and one weapon per slot (P11d)

**User stories.**
- As a player, I press G to throw my current weapon on the ground, and I can walk over it to take it
  back, so that I can give a weapon to a teammate or swap weapons as in Counter-Strike.
- As a player, I carry at most one primary and one secondary weapon, so that loadouts stay tactical.

**Acceptance criteria**
- Given a player with nothing bound to `drop`, then G is bound to `drop` once (OQ-P9). A player who already
  bound `drop` to another key keeps that binding.
- Given an active weapon, when the player presses G or types `drop`, in single-player or multiplayer, then
  the weapon is thrown forward in the look direction and lands on the ground, shown with its world model.
- Given a dropped weapon, then it keeps its loaded rounds, and the player's reserve ammo of its type goes
  with it, as in CS (for the USP, .45 ACP).
- Given a player who picks up a dropped weapon, then they take as much of its reserve ammo as fits under
  the carry limit. The rest stays with the weapon on the ground.
- Given the player dropped their only weapon, then they have no active weapon. Otherwise they switch to
  the next best weapon. The view model, HUD ammo and crosshair update with no error.
- Given a dropped weapon lying on the ground, when a player with a free slot for it walks over it, then
  they pick it up with its rounds and its ammo. The player who dropped it can pick it up again.
- Given a player whose slot for that weapon is already taken (Primary, key 1, or Secondary, key 2), when
  they walk over it, then they take neither the weapon nor its ammo, and it stays on the ground (OQ-P8).
- Given a future primary weapon, then it follows the Primary slot rule by being placed in that slot, with
  no change to the rule. Future slots (for example knife or grenades) can be set as not droppable or as
  holding several items.
- Given the player is dead, spectating, at intermission or has no active weapon, when they press G, then
  nothing happens and nothing errors.
- Given a multiplayer death, then the player drops both their primary and their secondary weapon
  (whichever they carry), each as its own pick-up with its own world model and its loaded rounds. The
  reserve of each ammo type goes with the first dropped weapon that uses it, so ammo is never duplicated
  (OQ-P7). Reserve ammo that no dropped weapon uses is lost, as in CS (OQ-P11).
- Given a single-player death, then nothing drops (OQ-P10).
- Given multiplayer, then dropped weapons disappear after a server-set stay time (default 300 s, as in
  CS). Given single-player, then dropped weapons stay and are kept in save games.
- Given multiplayer with client prediction on, then dropping and picking up stay correct. On a listen
  server with a second client, each player sees the other's dropped weapon and either can pick it up.
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- Pressing G repeatedly with one weapon: the first press drops it, later presses do nothing.
- Two players reach the same dropped weapon at once: only one gets it, and it is never duplicated.
- Single-player save and load with a weapon on the ground: it is still there with its rounds and ammo.
- Stay time 0 (`tf_weapon_staytime 0`, the server setting named in the design): dropped weapons never
  expire in multiplayer. A negative value is clamped to 0, so it also means never expire. The server
  never crashes on either value. (Human, 2026-11-28.)

**Out of scope / assumptions**
- Primary weapons themselves; buying; a "use" key pick-up; dropping ammo or grenades on their own.

---

### F11.5 — HK USP tracer from the barrel, shorter (P11e)

Requested by the human on 2026-11-28: "the bullet trace does not come from the HK USP barrel (v model);
the tracer line is long, I want it shorter and the start position should be a bit further from the
pistol barrel". Design and defaults approved by the human on 2026-11-28 ("approve"), OQ-E1 to OQ-E4.

Terms:
- **Muzzle:** the barrel tip of the weapon model. In first person, the view model's barrel tip as drawn
  on screen. For other players, and in third person, the barrel tip of the pistol in their hand.
- **Start offset:** the distance in front of the muzzle, along the tracer's path, where the tracer first
  appears.
- **Tracer test:** de_crossfire, standing 512 units from a flat wall, firing the USP and taking a
  screenshot of each shot.

**User story.** As a player, I see each USP tracer leave from my pistol's barrel as a short streak
travelling to where the bullet hits, so that the shot looks like it came from my gun.

**Acceptance criteria**
- Given first person, when I fire the USP, then the tracer's path starts at the view model's muzzle as
  drawn on screen, plus the start offset along the path to the impact point. A screenshot shows the
  tracer line pointing back to the barrel tip. This holds with the view model on the right and on the
  left (`cl_righthand` 0 and 1) and at view-model field of view 50, 90 and 120.
- Given I fire while turning quickly, then the tracer still starts at the barrel and never from the left
  side of the screen.
- Given any shot, then the tracer ends at the bullet's impact point (where the decal appears) and never
  travels past it.
- Given the defaults, then the visible tracer is 64 units long (today about 480) and first appears 32
  units in front of the muzzle, at a speed of 6000 units per second (unchanged travel time). Length and
  start offset are fixed values, not random (OQ-E2).
- Given the console, when I change `tf_tracer_offset`, `tf_tracer_length` or `tf_tracer_speed`, then the
  next tracer uses the new value with no restart, and my values are kept between sessions. Out-of-range
  values are clamped to their limits and non-numeric values fall back to the default; the game never
  crashes and the tracer is never hidden for good (OQ-E2: the human tunes them live).
- Given client weapon prediction off (`cl_lw 0`), then my tracer looks the same as with it on.
- Given a listen server with a second client, when the other player fires, then their tracer starts at
  the muzzle of the pistol in their hand, plus the same start offset, with the same length. The same
  holds for my own tracer in third person.
- Given the shooter's weapon was not drawn recently (for example a player firing from behind me), then
  the tracer still appears. It starts from a fixed point near the shooter's right hand, in front of the
  eye, and never from the left of the screen.
- Given 12 shots, then each shot draws one tracer (OQ-E1: a tracer on every shot, as today).
- Given a tester, then a developer readout can show, for each tracer, where its start came from (view
  model, weapon model or fallback point) and its start, impact and length, so the criteria above can be
  checked against numbers.
- Given any shot, then the muzzle flash, shell ejection, decals, sounds and damage are unchanged.
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- Point-blank: when the impact point is too close for a tracer to travel (closer than the start offset
  plus 16 units, 48 units at the defaults), no tracer is drawn. The decal and the sound are unchanged.
  This is the only exception to "a tracer on every shot".
- A length longer than the speed allows is capped, so the streak never overshoots the impact point.
- A future weapon model whose muzzle is not where the convention expects falls back to the shooter's hand
  position; the tracer still appears.

**Out of scope / assumptions**
- Tracer colour and width (engine settings), and the engine's own tracer settings, which are not changed.
- The shell ejection origin (OQ-E3, a possible follow-up).
- Other weapons: none exist. The fix lives in shared code, so future weapons inherit it if their models
  follow the convention "attachment 0 = muzzle, attachment 1 = shell ejection" (OQ-E4, added to the asset
  convention in `CLAUDE.md`).

---

### F11.6 — Round in the chamber: reload to magazine + 1 (P11f)

> **Change note (2026-12-04, P15v, human-approved).** The default of the chamber flag is now **true**
> (it was false, OQ-F1). Every weapon keeps a round in the chamber except the M3, the XM1014 and the Colt
> Python. The AWP moves from the exceptions to the rule (OQ-W10 is replaced): 5 + 30 gives 11 + 24, 0 + 30
> gives 10 + 20. Self-test `TestChamberRule` pins the exceptions.

Requested by the human on 2026-11-28 (the message was cut off at the end): "in CBasePlayerWeapon, there
must be a protected readonly property to specify that the weapon could have one bullet in chamber or not.
If the value is true, when weapon has bullet in clip and it is reloaded, the number of bullet will add 1
more because of 1 bullet in chamber. For HK USP, it has". Design and defaults approved by the human on
2026-11-28 ("approve"), OQ-F1 to OQ-F4.

Terms:
- **Magazine size:** the weapon's normal clip size (HK USP: 12).
- **Chamber flag:** a fixed, per-weapon yes/no value that says whether the weapon can keep one round in
  the chamber. Each weapon sets it; it cannot change while playing. Weapons that do not set it have a
  chamber (changed 2026-12-04, P15v: the default was "no chamber" until then).
- **Tactical reload:** a reload with at least 1 round loaded. **Empty reload:** a reload with 0 loaded.

**User story.** As a player, when I reload my HK USP before it is empty, I keep the round already in the
chamber, so I hold 12 + 1 = 13 rounds, as with the real pistol. Reloading from empty gives 12.

**Acceptance criteria**
- Given the HK USP, then it has the chamber flag (OQ-F1). Given a weapon that does not set the flag, then
  it has a chamber (OQ-F1 default changed by the human on 2026-12-04, P15v: almost every weapon keeps a
  round in the chamber; the only exceptions, which set the flag false, are the M3, the XM1014 and the
  Colt Python; the C4 has no magazine reload; the AWP now has a chamber too: 10 + 1).
- Given a chamber weapon with at least 1 round loaded and enough reserve, when it is reloaded, then it
  holds the magazine size + 1 (USP: 13).
- Given a chamber weapon with 0 loaded, when it is reloaded (by the key or automatically when the
  magazine runs dry), then it holds the magazine size (USP: 12).
- Given a USP with 12 loaded and reserve ammo, when I press reload, then it reloads to 13. Given 13
  loaded, or no reserve, when I press reload, then nothing happens: no animation and no sound.
- Given a reload, then the reserve goes down by exactly the number of rounds added. USP examples
  (loaded + reserve before → after): 5 + 30 → 13 + 22; 12 + 30 → 13 + 29; 0 + 30 → 12 + 18;
  5 + 3 → 8 + 0; any count + 0 → no reload.
- Given a weapon without the chamber flag, then a reload fills to the magazine size and never beyond, as
  today.
- Given 13 loaded, then the HUD shows 13 and the right reserve, with no clipping or error. The reserve
  updates when the reload completes, as today.
- Given multiplayer with client prediction on, then the client and the server agree on the loaded and
  reserve counts after every reload, with no visible correction. Prediction off gives the same result.
- Given a USP with 13 loaded, when it is dropped (F11.4) and picked up, then it still has 13.
- Given a fresh USP (spawn loadout, `give`, impulse 101, map placement), then it has 12 loaded plus the
  loadout reserve (OQ-F2). The first reload tops it up to 13.
- Given a USP with 13 loaded, when I fire, then it fires 13 shots, one per trigger press; the 13th plays
  the last-round animation and the next press dry-clicks once. Firing and dry fire are otherwise
  unchanged.
- Given any successful reload, including 12 → 13, then the spread resets to resting (F10.1), as today.
- Given a tactical or an empty reload, then both use the same reload animation and the same 2.7 s
  (OQ-F3).
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- A reload interrupted by switching weapons, dropping or dying adds nothing and leaves the reserve
  unchanged.
- Single-player save and load with 13 loaded: the USP still has 13 after loading.
- Reserve shorter than the gap: the weapon takes what is left (5 + 3 → 8), never more.
- The 100-round reserve limit and the .45 ACP pickup are unchanged (F11.3).

**Out of scope / assumptions**
- Separate tactical and empty reload animations or timings (OQ-F3).
- Magazine-based ammo (keeping partly used magazines); a chamber-check or inspect key.
- No existing test changes (OQ-F4).

---

### F11.7 — View model always mirrored; remove `cl_righthand` (P11g)

Requested by the human on 2026-11-28: "I want to remove cl_righthand, I want cl_righthand always be 1.
That means this game will flip the v model from Counter-Strike." Design and defaults approved by the human
on 2026-11-28 ("do it"), OQ-G1 to OQ-G3. It amends F11.5: criterion 1's "`cl_righthand` 0 and 1" becomes one
mirrored case.

Terms:
- **Mirrored:** the view model is drawn as the former `cl_righthand 1` drew it. The Counter-Strike `v_`
  models are made for the other hand, so the mirror puts them on the right of the screen.

**User story.** As a player, I always see my weapon held on the right of the screen, drawn the way
Counter-Strike draws it, with no hand setting to get wrong.

**Acceptance criteria**
- Given first person, then the HK USP view model is always drawn mirrored, on the right of the screen,
  with no inside-out or missing faces, idle and while firing, in single-player and on a listen server.
- Given the console, then `cl_righthand` is not a game setting: it is not registered, not saved to
  `config.cfg` and in no menu. Typing `cl_righthand 0` or `set cl_righthand 0` leaves the view model
  mirrored.
- Given an existing `config.cfg` with a `cl_righthand` line, when the game starts, then there is at most
  one console warning and no error, and the line is gone after the next config save.
- Given I fire the USP, then the muzzle flash and the tracer start are at the drawn barrel, and the tracer
  points back to the barrel tip at view-model field of view 50, 90 and 120. Shells come out on the
  shooter's true right.
- Given the muzzle is not available (view model not drawn recently, or `r_drawviewmodel 0`), then the
  tracer starts from the fixed point near the shooter's true right hand, for every shooter, the local
  player included (OQ-G1).
- Given a listen server with a second client, then each client mirrors only its own view model; other
  players' `p_` models and tracers, and my weapon in third person, are unchanged from F11.5, except the
  eye-fallback point, which is now on the right for every shooter (previous criterion). Where the two
  differ, the previous criterion wins (approved by the human).
- Given the developer self-test, then it checks that the mirror is on and that `cl_righthand` is not
  registered, and all checks pass.
- Given `game/primext/TACTICAL_FORCE.md`, then it documents the fixed mirror, the removed cvar and the asset
  rule "`v_` models must use Counter-Strike handedness" (OQ-G2: there only, not in `CLAUDE.md`).
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- A future `v_` model made for the Half-Life hand would show on the left; accepted, by the asset rule.
- If the mirrored USP shows on the left, the developer stops and reports to the human (OQ-G1).
- The engine renderer fallback (`gl_renderer 0`) does not mirror, as today; debug only.

**Out of scope / assumptions**
- Shell ejection from attachment 1 (OQ-G3); the fixed right-side origin stays.
- Mirroring under `gl_renderer 0` (needs an engine change); a player hand option; x86.

---

### F11.8 — Weapons declare whether they eject shells (P11h)

Requested by the human on 2026-11-28: "CBasePlayerWeapon must carry a property that says whether a weapon
ejects shells." Defaults OQ-H1 and OQ-H2 accepted by the human on 2026-11-28.

**User story.** As a player, I see brass shells only from weapons that really eject them, so a revolver does
not throw shells.

**Acceptance criteria**
- Given any weapon, then it has a read-only "ejects shells" flag set by its own code and readable on the
  weapon base class (OQ-H1); a weapon that does not set it ejects shells.
- Given a weapon with "no shells" fires, then no shell appears for the shooter or any other player, in
  single-player and multiplayer, with `cl_lw` 0 and 1.
- Given the HK USP fires, then its shells look and behave exactly as after F11.7.
- Given either value, then shooting, sound, tracer, muzzle flash, accuracy and ammo are unchanged.
- Given the developer self-test, then it checks the default, the USP's value and that both values reach the
  shell code unchanged; all checks pass.
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- No in-game weapon has "no shells" until F11.9; the in-game check is done with the Colt Python (OQ-H2).
- Another player's shot follows the shooter's weapon value, not the watching client's.

**Out of scope / assumptions**
- Shell origin at model attachment 1; new shell models; a shells on/off setting.

### F11.9 — Colt Python revolver and the .357 Magnum ammo type (P11i)

Requested by the human on 2026-11-28 (code `colt-python`, classname `weapon_coltpython`, ammo code
`357mag`; no shells, no chambered round, the USP's slot; a cstrike Desert Eagle skin; `deagle-1.wav` →
`colt-python.wav`, `deagle-2.wav` → `fire2_colt-python.wav`; `bull_draw.wav` and `bull_reload.wav` keep
their names). Defaults OQ-I1 to OQ-I6 accepted by the human on 2026-11-28; OQ-I6 lets two existing
self-test "no other ID" guards widen by one row each.

**User story.** As a player, I can carry a Colt Python revolver as my secondary weapon instead of the HK USP.

**Acceptance criteria**
- Given single-player or multiplayer, then `weapon_coltpython` exists on key 2 (Secondary), and the
  one-weapon-per-slot rule (F11.4) keeps either the USP or the Colt, never both.
- Given I fire, then it is semi-automatic, holds 6, and every reload fills to 6, never 7 (no chamber,
  F11.6); a fresh Colt starts with 6.
- Given it fires, then no shell appears for anyone (F11.8), with `cl_lw` 0 and 1.
- Given the handling, then it follows the CS 1.6 Desert Eagle (damage 54 with falloff, spread, accuracy
  recovery, 0.225 s cycle, recoil), except 6 rounds, a 2.7 s reload and no wall penetration.
- Given ammo, then it uses `.357 Magnum` (`357mag`, carry 36); `ammo_357mag` gives 6 and has a world model and
  a HUD icon; the ammo travels with the weapon when dropped (F11.4).
- Given each shot, then one of `sound/weapons/colt-python/colt-python.wav` and
  `sound/weapons/colt-python/fire2_colt-python.wav` plays at random; `bull_draw.wav` and `bull_reload.wav`
  play from the model during draw and reload; dry fire has its own empty sound.
- Given the models `models/weapons/colt-python/{v,p,w}_colt-python.mdl`, then the muzzle flash and the tracer
  start at the barrel's end and the view model is mirrored (F11.7).
- Given a dev install, then the assets arrive only through `scripts\import-dev-assets.bat` (hash-checked);
  nothing third-party is committed; without them the game still starts.
- Given a spawn, then the loadout is still the HK USP (OQ-I4).
- Given the self-test and a smoke run, then all checks pass and there is no `Host_Error`.

**Edge cases & error handling**
- Reload with 6 loaded or no reserve does nothing.
- The two downloaded fire sounds are byte-identical; both must still be loaded and chosen.
- Each client chooses the sound variant on its own (cosmetic, as in CS).
- A multiplayer death drops one box with the Colt and its reserve (F11.4).

**Out of scope / assumptions**
- Wall penetration; secondary attack; a Colt loadout; impulse 101 changes; per-round cylinder reload.

### F11.10 — `give <weapon-code>` replaces the weapon in that slot (P11j)

Requested by the human on 2026-11-28: "if the weapon's slot is occupied, drop the weapon in it first, then
give the new one." Defaults OQ-J1 to OQ-J4 accepted by the human on 2026-11-28.

**User story.** As a tester, I can type `give colt-python` to swap my pistol for the Colt, the same way as
dropping it with G and picking up the Colt.

**Acceptance criteria**
- Given `give <code>` with any TF weapon code in any letter case, or that weapon's classname, then the same
  behaviour applies.
- Given the slot is occupied, then the occupant is dropped exactly as with G (loaded rounds and reserve
  inside, a box that can be picked up), then the new weapon is given and selected at once (OQ-J4).
- Given the slot is free, then the weapon is given and selected.
- Given I already hold that weapon, then it is dropped and a fresh one is given (OQ-J2).
- Given `sv_cheats 0`, then a clear refusal and no change; given `sv_cheats 1` on the server, then any
  player may use it, and the change applies at once with no map reload (OQ-J1).
- Given I am dead, a spectator, or at intermission, then a refusal and no change.
- Given any other `give` argument, then today's behaviour; removed HL items stay unobtainable.
- Given `give` with no argument, then the usage and the list of TF weapon codes.
- Given a give during a reload, then the reload is cancelled and the dropped weapon keeps its pre-reload
  rounds.
- Given multiplayer, then other players see the box and the new weapon; the player's HUD and prediction show
  no glitch.
- Given the self-test and a smoke run, then all checks pass and there is no `Host_Error`.

**Edge cases & error handling**
- An unknown code prints a message and gives nothing.
- A future slot that G cannot drop (knife, grenades): the occupant is removed, not thrown (OQ-J3).
- Autocompletion lists classnames, not codes (engine behaviour).
- Repeated gives leave boxes; they expire in multiplayer and stay in single-player (F11.4).

**Out of scope / assumptions**
- Impulse 101 and its map-load cheat check; host-only permission; code autocompletion.
- F11.4's "a TF weapon given while the slot is full is refused" no longer holds for `give`; it still holds
  for map pick-ups and boxes.

### F11.11 — Unused Half-Life weapon assets moved out of the dev install (P11k)

Requested by the human on 2026-11-28: "Remove the unneeded Half-Life models, sprites and sounds from the dev
install at D:\Games. Files are moved to quarantine, never deleted, and running the move needs the human's
confirmation." Defaults OQ-K1 to OQ-K4 accepted by the human on 2026-11-28 (scope: weapon, ammo and HEV
families only; `sound\fvox` kept; `D:\Games\valve` is the mod's base only).

**User story.** As the developer of Tactical Force, I want the Half-Life weapon, ammo and HEV files the mod no
longer uses removed from my install, so that only the mod's own weapons appear, and so that I can undo it.

**Acceptance criteria**
- Given the list mode, then every in-scope file that nothing references (code, engine, maps present, HUD,
  sentences, sounds named inside kept models, the dev-asset import) is shown with sizes and a total, the kept
  in-scope files are shown with reasons, and the install is unchanged.
- Given files still needed (import sources of F11.3 and F11.9, the dropped-weapon box model, `sound\fvox`),
  then they stay.
- Given the move, then it runs only after the human explicitly confirmed that exact list; an agent message is
  not confirmation; a list that changed since confirmation refuses to move.
- Given a move, then files go to a quarantine with a manifest, never deleted; a restore puts every file back
  exactly and refuses to overwrite a different file.
- Given the move, then nothing outside the list is touched, and no agent deletes anything.
- Given the cleaned install, then single-player and a listen server run with no `Host_Error` and no
  missing-file message for moved files; the USP, the Colt and the dev-asset import still work; `give`
  autocompletion lists only the TF weapons and the kept developer entity.
- Given the tool's automated tests, then they use throw-away folders only, never `D:\Games`, and all pass.
- Given the README, then it documents list, move, restore and the confirmation gate.

**Edge cases & error handling**
- A second list after the move shows nothing; a part-way failure keeps a manifest so restore still works.
- A later HL map that needs a moved file logs a missing file (not fatal); the fix is restore.
- Steam "verify files" restoring the files is harmless.

**Out of scope / assumptions**
- NPC, map, menu and other non-weapon assets (OQ-K4); deleting; wiring into build or run scripts; the mod's
  own folder.

### F11.12 — Minimal Half-Life base install (P11l)

Requested by the human on 2026-11-28: "Remove w_weaponbox, the grenade/snark/tripmine models, the HL item
models and the NPCs (scientist, zombie, ...). When needed, I will ask you to bring them back. For now, keep the
valve folder as minimal." Direction pre-approved and defaults OQ-L1 to OQ-L9 (design §11) accepted by the human
on 2026-11-28 (relayed by the coordinator). The move itself still needs the human's confirmation of the printed
list. OQ-L3 widens the scope beyond the named groups (groups `voice` and `world`); OQ-L4 removes `sound\fvox`,
reversing F11.11's OQ-K2.

**User story.** As the developer of Tactical Force, I want `D:\Games\valve` to hold only what the engine, the
menus, the mod and the maps I play need, and I want to bring any group back with one command when I ask for it.

**Acceptance criteria**
- Given a G drop or a multiplayer death drop, then the box shows the weapon's own world model and the weapon box
  model is used nowhere; a box without a weapon never appears and its ammo is discarded; a map-placed ammo-only
  box is removed.
- Given a map that places Half-Life NPCs, items, snarks, tripmines, grenades or announcers, then it loads without
  them and without errors, nothing precaches their files, monster makers create nothing, crates drop no HL items,
  and the TF weapons, brush entities, triggers and generic props are unaffected; the summary line counts each group.
- Given the list mode, then every unreferenced file in models, sound and sprites (outside common, player and UI
  sounds) is shown with its groups and size, a summary by group, and the kept files with reasons; the install is
  unchanged; it refuses to list if code treated as unused could still create an unfiltered entity.
- Given files needed by the engine, the menus (player-setup preview included), the HUD, the mod's text files, the
  played maps, the kept brush entities and the dev-asset import, then they stay.
- Given the move, then it runs only after the human explicitly confirmed that exact list (agent messages, the
  pre-approval and the accepted defaults are not confirmation); a changed list refuses to move; files go to the
  quarantine with a manifest recording their groups; nothing is deleted.
- Given a group restore, then that group's files come back byte for byte from every manifest, a different file is
  never overwritten, the start setting is printed, and with it the group spawns again; an unkeep command makes the
  next list propose the group again behind the same gate; a full manifest restore still works.
- Given the cleaned install, then single-player and a listen server with a second client on `de_crossfire` play
  (USP and Colt fire, `give`, G and death drops with the weapon's model, pick-up, menus, dev-asset import) with no
  missing-file message for a moved file and no `Host_Error` or `Sys_Error`.
- Given the game self-test and the tool's tests (throw-away folders only), then they pass and no existing test
  changes; the README documents groups, list, move, group restore, unkeep, the start setting and the gate.

**Edge cases & error handling**
- A second list after the move shows nothing; a part-way failure keeps a manifest so restore still works.
- Unknown group names in the setting are ignored and reported once; in the restore command they are an error.
- Enabling a group without restoring its files asks for missing files; the README and the restore message warn.
- A later HL map shows non-fatal missing-file warnings and loses its NPCs and items; the fix is a group restore.
- Steam "verify files" restoring files is harmless.

**Out of scope / assumptions**
- Maps, WADs, `gfx`, `resource`, common/player/UI sounds, the mod's own folder; deleting; wiring into build or
  run scripts; stock Half-Life play from `D:\Games\valve`. Single-player death is unchanged (OQ-L9).

### F11.13 — Colt Python per-shot spread penalty and recovery (P11m)

Requested by the human on 2026-11-29: "The Colt has high damage and high recoil, so I expect the crosshair to
expand when it fires." The human chose a real accuracy penalty over a visual-only kick, and asked the team to keep
working without stops, so OQ-M1 to OQ-M4 (design §13) are taken as accepted at their defaults (relayed by the
coordinator). This partly supersedes F11.9 criterion 4 ("no burst penalty and no recovery"); the recoil (-10), the
fire interval (0.75 s) and the rest cone (0.00873) stay HL weapon_357 values.

**User story.** As a player, I see the Colt's crosshair open after each shot and close as the gun settles, and my
quick follow-up shots are really less accurate than a rested shot.

**Acceptance criteria**
- Given full recovery (including after deploy or reload), when I fire, then the spread is exactly 0.00873 (HL 1°).
- Given shots at the fastest rate (0.75 s), then the second is 2× the rest spread, the third 3×, and no shot ever
  exceeds 3× (OQ-M1).
- Given no further shots, then the spread is back at 0.00873 within 1.0 s after one shot and within 1.5 s after
  rapid fire; a shot part-way through recovery lies between rest and the state it recovers from.
- Given a shot, then the crosshair (line and circle styles) opens and closes with recovery, always shows the spread
  the next bullet would have, never clips at 1080p, and the spread readout shows the same value.
- Given moving, ducking or jumping, then the Colt's spread is unchanged (OQ-M2); the P10b base-gap movement effect
  is unchanged.
- Given single-player or multiplayer with `cl_lw 1` or `0`, then client and server spreads agree within 0.0001 per
  shot, the `cl_lw 0` crosshair still opens and closes, and 30/60/144/1000 fps agree within 0.0001.
- Given the HK USP, then its spread, recovery and crosshair are exactly as before.
- Given the Colt, then recoil, damage, fire rate, magazine, reload and sounds are unchanged.
- Given the accuracy and crosshair self-tests, then they pass. Only three P11i Colt checks in
  `client/tf_accuracy_selftest.cpp` change, accepted by the human's choice of a real penalty: line 456 (Fixed
  kind becomes the burst/recovery kind), lines 466-473 (every burst shot 0.00873 becomes the 1×/2×/3×/3× sequence)
  and lines 474-475 (fast fire while moving still 0.00873 becomes the 3× cap). No HK USP check changes. SP and a
  listen server with a second client run with no `Host_Error`.

**Edge cases & error handling**
- The 0.75 s cycle bounds the quick-shot cost at 2×; a human-timed shot slightly later is a little narrower, so
  smoke checks compare each logged spread with the model from its own logged state.
- A reload (2.7 s) outlasts recovery; a weapon swap resets to rest (OQ-M4) and is no faster than waiting.
- After one shot the crosshair holds at the 3× cap for about 0.5 s before closing (OQ-M3; true spread).
- The circle style is at its minimum size at rest, so rest to 2× is a small step there (pre-existing P10b).

**Out of scope / assumptions**
- A visual-only kick; movement or jump penalties; changes to the USP or other weapons, to recoil, damage, fire
  rate or the rest cone, or to the model, networking, prediction or crosshair code beyond the Colt's values; P11l.

### F11.14 — Test map `fy_dust_c11` on the dev install (P11n)

Requested by the human on 2026-11-29: bring the CS map `fy_dust_c11` (downloaded to
`C:\Users\Techbank Software\Downloads\fy_dust_c11`) into the game as the AWP's test map; missing resources may come
from `C:\Games\Counter-Strike Half-Life Edition`, to the dev install only, never committed. OQ-N1 to OQ-N4 answered by
the human on 2026-11-29 (relayed by the coordinator): `cstrike.wad` is not imported, the CS pick-up entities are
ignored, the map stays on the dev install only, and the author's `.log` note is not copied.

**User story.** As the developer and tester, I can load `fy_dust_c11` in single-player and multiplayer, so the AWP
(F11.15) can be tested on a map with long sight lines.

**Acceptance criteria**
- Given the dev-asset import is run, then the map, the `cs_dust` texture file and the six images of the `blue` sky
  are copied into the dev install, each checked against its expected fingerprint; the total the import reports grows
  by these 8 files; running it twice gives the same result.
- Given the import, then the download folder and the CS install are unchanged (only read), and nothing from either is
  committed; a copy placed under the mod's content folder cannot be committed by accident.
- Given a source file that differs from its expected fingerprint, then that file is skipped with a mismatch message
  and the existing install copy is unchanged; given a missing source, then that file is skipped with a missing-source
  message and every other file is still copied.
- Given single-player, when I start the map, then every wall shows its sand texture (no missing-texture pattern), the
  blue sky is drawn, and the ladders work.
- Given a listen server with a second client, then both players spawn on the map's multiplayer spawns and can see and
  shoot each other.
- Given the CS-only entities on the map (weapon pick-ups and buy rules), then they are ignored with only the engine's
  normal "no spawn function" developer messages (OQ-N2).
- Given the import was not run, then the game still starts, the run script prints a note that the map is not
  imported, and asking for the map gives the engine's normal missing-map message, never a `Host_Error`.
- Given the map smoke check, then it passes; SP and MP logs show no `Host_Error`. No existing test changes.

**Edge cases & error handling**
- The map lists `cstrike.wad` but uses none of its textures; it is not imported (OQ-N1), so only a harmless
  missing-WAD developer message may appear.
- If the `cs_dust` texture file is removed after import, the map still loads with missing-texture messages only.
- The map's absolute texture-file paths are harmless (the engine finds texture files by name).
- The author's `.log` note contains personal contact data; it is never copied or quoted (OQ-N4).
- The download folder is only read: nothing in it is written, renamed, deleted or run.

**Out of scope / assumptions**
- Spawning TF weapons from the CS pick-up entities (a possible later feature, OQ-N2); committing the map or any of its
  files (OQ-N3); changes to the smoke-check tools; other CS maps.

### F11.15 — AWP sniper rifle: one-level scope, mandatory scope-overlay blur (P11o)

Requested by the human on 2026-11-29: `weapon_awp`, a primary weapon on HUD slot 1, with a CS-style scope; while the
player moves the scope is slightly blurred, standing still or crouched it is sharp. All of OQ-W1 to OQ-W18 were
answered by the human on 2026-11-29 (relayed by the coordinator; see `goal.md`): OQ-W5, W8, W15 and W17 changed the
defaults, OQ-W18 is option (a) (only the overlay ignores `hud_draw`), and the four existing self-test changes are
confirmed (OQ-W14). The hidden view model while zoomed is an explicit human requirement. During implementation
(2026-11-29) the human changed the reticle (the `scope_awp.spr` sprite), the crosshair (never drawn while zoomed), the
blur (only the scope overlay blurs) and its opacity (floor 0.25, surround always opaque), and approved a fifth
existing-test change (TestBoxFate). Delivered: fork PR #23 (`tf-base-23`) and hl PR #33.

**User story.** As a player, I can carry an AWP as my primary weapon and scope in with the right mouse button; I must
stand still or crouch to get a sharp scope picture, and carrying it, even more scoping it, slows me down.

**Acceptance criteria**
- Given single-player or multiplayer, then `weapon_awp` (code `awp`) exists in the Primary slot: key 1 selects it,
  `give awp` gives it, and the one-weapon-per-slot rule (F11.4) applies.
- Given the handling, then it follows the CS 1.6 AWP: 115 damage with range falloff, a 1.45 s bolt cycle between
  shots, CS recoil, semi-automatic (one shot per press), 10 rounds; every reload fills to 10, never 11 (no chambered
  round, F11.6) and takes 2.9 s; no wall penetration.
- Given ammo, then it uses `.338 Lapua Magnum` (`338mag`, carry 30); `ammo_338mag` gives 10 and has a world model and
  a HUD icon; the ammo travels with the weapon when dropped (F11.4).
- Given the right mouse button, then it toggles one zoom level (field of view 40) in and out with a zoom click sound;
  there is never a second level.
- Given a scoped shot, then the zoom drops at the shot and comes back after the 1.45 s bolt; a reload, a weapon switch,
  a drop or death ends the zoom; a dry fire while scoped keeps the zoom.
- Given the spread, then the scoped spread depends on stance and movement (CS tiers) and the unscoped spread is the
  scoped spread + 0.08.
- Given the crosshair, then there is no crosshair when not zoomed, and while zoomed the Half-Life/dynamic crosshair is
  never drawn (either style, any crosshair setting); the scope reticle replaces it.
- Given zoomed, then a CS-style scope is shown: a round view and a black surround drawn by the game, with the
  `scope_awp.spr` reticle from the high-resolution scopes pack in the centre (no code-drawn cross lines, not CS's
  `ch_sniper`); it is always shown, whatever `hud_draw` says; only the scope overlay ignores `hud_draw` (OQ-W18 a).
- Given zoomed, then the `v_` model is hidden; it is visible again whenever the zoom ends (unzoom, a scoped shot until
  the zoom resumes, reload, weapon switch) and is never missing while not zoomed (except while dead).
- Given zoomed and moving (in the air or on a ladder, or on the ground upright and faster than 10 u/s), then only the
  scope overlay (the circle and the reticle sprite) is softly blurred, fading in over 0.15 s; the world and the rest of
  the HUD stay sharp. Standing still, or crouched on the ground (still or crouch-walking), the overlay is sharp, fading
  back over 0.15 s.
- Given any player setting, including `hud_draw 0`, `crosshair 0` and `cl_lw 0`, then the overlay blur still appears
  while zoomed and moving; it cannot be turned off.
- Given the overlay is blurred, then it never goes below 0.25 opacity, and the black surround is always fully opaque
  (the world is never visible outside the round view).
- Given the AWP in hand, then its penalty reduces the top speed from the base 250 to 210, and to 150 while zoomed
  (F11.16's penalty rule and floor); switching, dropping, dying or respawning applies the other weapon's (or no
  weapon's, 250) speed.
- Given a shot, then one big rifle shell is ejected about 0.55 s after it; the fire sound is the AWP's own; the
  model's built-in bolt, magazine and draw sounds keep their names; dry fire has its own empty sound.
- Given a dev install, then the assets follow the weapon-asset layout and arrive only through the hash-checked import
  script; nothing third-party is committed; without them the game still starts.
- Given a spawn, then the loadout is unchanged (HK USP).
- Given the self-tests, then they pass; exactly five existing checks change: the four of OQ-W14 (the two
  tf_weapons_selftest "no other ammo ID" guards move from 18 to 19, the ammo-row count becomes 3, and the
  tf_accuracy_selftest "no other profile" guard also excepts the AWP) and the fifth, approved by the human on
  2026-11-29 (an AWP branch in tf_weapons_selftest's TestBoxFate world-model loop). SP and a listen server with a
  second client on `fy_dust_c11` run with no `Host_Error`.

**Edge cases & error handling**
- A crouch-jump is in the air, so it blurs; a crouch-walk on the ground stays sharp.
- In multiplayer the zoom appears one round trip after the click (as in CS 1.6); the slow-down is felt at once.
- 11 presses with 10 loaded: 10 shots, the 11th is a dry click that keeps the zoom.
- Reload with 10 loaded or no reserve does nothing; reloading while zoomed unzooms first.
- A drop or death while zoomed leaves no overlay and no lingering zoom; the dropped box holds the AWP and its reserve.
- The CS AWP pick-ups on `fy_dust_c11` do not spawn (F11.14); tests use `give`.
- A leg hit does not kill a 100 HP player; a chest, stomach or head hit does.

**Out of scope / assumptions**
- A second zoom level; wall penetration; a chambered round; a wider `hud_draw` change (OQ-W18 b); a spawn loadout
  with the AWP; scope picture files from the CS install (including `ch_sniper`); code-drawn cross lines; a blur of
  the world view; renaming the model's built-in sounds.

### F11.16 — Counter-Strike move speeds: base 250, weapon speed penalties, a minimum floor (P11p)

Requested by the human on 2026-11-29 (answer to OQ-W15): "I want to change the speed of Half life to Counter strike,
apply to other weapons as well." A separate task before P11o (OQ-S0). Answers on 2026-11-29 (relayed by the
coordinator): the base speed is 250, replacing HL's 320; HK USP 250, Colt Python 250 ("since it is a pistol"), dev
primary 250, no weapon 250 ("250 = base speed", not CS's 240); dead and observing players have no limit; top speed
only, so HL acceleration, stopping speed and walk speed stay; `sv_maxspeed` stays 320. This supersedes the P11
out-of-scope item "per-weapon movement speed" (2026-11-28).

**Speed model changed by the human on 2026-11-29 (relayed by the coordinator), replacing absolute per-weapon
speeds:** the base speed is 250. A weapon does not set a speed of its own; the held weapon *reduces* the top speed
from the base by its penalty. The HK USP, the Colt Python and the dev primary have no reduction (250); no weapon is
250; the AWP reduces it to 210 unscoped and 150 scoped (F11.15). A minimum-speed floor applies: however large the
reduction, the player always keeps at least a walking speed and is never stopped from moving. The exact floor value
and the form of the penalty are the architect's design decision.

**User story.** As a player, I move at Counter-Strike speeds: the base is 250, and a heavy weapon slows me down
from it, but never to a standstill.

**Acceptance criteria**
- Given single-player or multiplayer, when I run with the HK USP, the Colt Python or (dev builds) the dev primary,
  then my top speed is the base 250 (was 320): these weapons have no reduction.
- Given I hold no weapon (all dropped), then my top speed is 250.
- Given a weapon that declares no penalty, then it runs at the base 250; a weapon with a penalty lowers the top speed
  from the base (the AWP to 210, and 150 scoped, in F11.15). No weapon ever raises the speed above the base.
- Given any weapon and any penalty, however large, then the top speed is never below the minimum walking speed
  defined in the design: the player can always move.
- Given I switch, drop, pick up, die or respawn, then the new weapon's (or no weapon's) speed applies at once, also
  during the draw animation.
- Given I am dead or observing, then no speed limit is applied by this rule; spectator movement is unchanged.
- Given the walk key, crouching, ladders, acceleration and stopping, then they behave as in HL today apart from the
  lower top speed (OQ-S3).
- Given multiplayer with weapon prediction on and off (`cl_lw 1` and `0`), when I switch weapons while running, then
  the client and the server agree on the speed, with no visible snap or prediction error.
- Given a server whose `sv_maxspeed` is below 250, then that lower value still applies to everyone; the default
  `sv_maxspeed` stays 320 and no engine change, config change or new setting is made.
- Given the self-tests, then the new speed checks pass and no existing check changes; SP and a listen server with a
  second client run with no `Host_Error`.

**Edge cases & error handling**
- A weapon whose penalty is negative or invalid never runs faster than 250; a penalty that would go below the floor
  is held at the floor (the minimum walking speed defined in the design).
- Crouch-running is a fraction of the top speed, so it is slower than before (about 83 instead of about 107).
- HL single-player maps built for 320 may have long running jumps that become harder or impossible; CS maps (such as
  `fy_dust_c11`) are built for 250. Accepted as the request's consequence.
- The accuracy model's "full run" reference is already 250, so a full run now lands exactly on the moving tier; the
  crosshair and accuracy values are unchanged.

**Out of scope / assumptions**
- CS acceleration, stopping and walk-key values (OQ-S3); changing `sv_maxspeed` or any config; a player-settable speed;
  CS's VIP, freeze-period and observer speeds.

---

### Open questions (P11)

None. OQ-P1 to OQ-P11 in `goal.md` were resolved on 2026-11-28, and OQ-E1 to OQ-E4 (P11e) and OQ-F1 to
OQ-F4 (P11f) and OQ-G1 to OQ-G3 (P11g) the same day, as were OQ-H1 to OQ-H2 (P11h), OQ-I1 to OQ-I6 (P11i),
OQ-J1 to OQ-J4 (P11j), OQ-K1 to OQ-K4 (P11k) and OQ-L1 to OQ-L9 (P11l), all at their defaults. OQ-M1 to
OQ-M4 (P11m) were taken as accepted at their defaults on 2026-11-29 (the human asked the team to keep working
without stops). OQ-N1 to OQ-N4 (P11n), OQ-S0 to OQ-S4 (P11p) and OQ-W1 to OQ-W18 (P11o) were answered by the human
on 2026-11-29 (relayed by the coordinator; see `goal.md`). The P11k and
P11l moves themselves still need the human's separate confirmation of the printed list. Anything new goes back to the human
through the product owner.

### Change log (P11)

- 2026-11-28: F11.1-F11.4 added from the architect's drafts in the four P11 task folders, after the
  product owner's review. Suggested `description.txt` wording changes go through the developer gate.
- 2026-11-28: the human approved the product-owner review ("approve both"). F10.2's "other weapon"
  criterion and F10.4's zoom criterion are marked "historical; rule kept for future weapons". F11.3 gains
  two criteria from the human: no secondary attack, and strictly semi-automatic (holding fire gives one
  shot; release and press again for the next). F11.4 gains an edge case: stay time 0 means dropped
  weapons never expire, and negative values are clamped to 0.
- 2026-11-28: F11.5 (P11e, HK USP tracer) added from the human's tracer report and the architect's draft
  in `p11e-hkusp-tracer/`. The human approved the design and the defaults OQ-E1 to OQ-E4 ("approve").
  F11.5 adds two items the draft does not state: the point-blank no-tracer rule and the developer
  readout (both from the design's tests).
- 2026-11-28: F11.6 (P11f, round in the chamber) added from the human's request and the architect's draft
  in `p11f-chambered-round/`. The human approved the design and the defaults OQ-F1 to OQ-F4 ("approve").
  F11.3 gained a change note: CS 1.6 parity now deviates, because a tactical reload gives 12 + 1. F11.6
  adds two edge cases the draft does not state: an interrupted reload, and save/load with 13 loaded
  (both from the design).
- 2026-11-28: F11.7 (P11g, view model always mirrored) added from the human's request and the architect's
  draft in `p11g-viewmodel-always-mirrored/`. The human approved the design and the defaults OQ-G1 to OQ-G3
  ("do it"). F11.5 criterion 1's "`cl_righthand` 0 and 1" clause is replaced by F11.7: the cvar is removed
  and the view model is always mirrored, so that criterion now has one mirrored case. The F11.5 text and the
  delivered P11e files are left as delivered. F11.5's fallback rule ("near the shooter's right hand") now
  holds for the local player in every case (OQ-G1).
- 2026-11-28: F11.5 and F11.7 wording aligned with the delivered P11g (hl PR #21, tf-base-16), approved by
  the human ("do it"). The implementation found that the game code's "right" direction is the shooter's
  left. (1) F11.5 as delivered in P11e put the eye fallback on the left for other players, and its shells
  on the left. (2) P11g corrected both: shells and the eye fallback are now on the shooter's true right for
  every shooter. F11.7's shell and fallback criteria now say "true right", and its "unchanged from F11.5"
  criterion excepts the eye-fallback point; the fallback criterion wins. The F11.5 text and the P11e files
  are left as delivered.
- 2026-11-28: F11.8 (P11h, shell flag), F11.9 (P11i, Colt Python and `.357 Magnum`), F11.10 (P11j, `give`
  with slot replacement) and F11.11 (P11k, dev-install clean-up) added from the human's requests and §12 of
  each architect draft. The human accepted every open question at its default (relayed by the
  coordinator). Additions to the drafts: F11.9 adds the spawn-start count, dry-fire sound and drop/death
  edge cases; F11.10 adds giving the held weapon, a give during reload, an unknown code, and the F11.4 note;
  F11.11 adds the stale-list refusal, the README and the fixture-only tests.
- 2026-11-28: F11.12 (P11l, minimal Half-Life base install) added from the human's request and §12 of the
  architect's draft in `p11l-minimal-valve/`. The human pre-approved the direction and accepted OQ-L1 to OQ-L9 at
  their defaults (relayed by the coordinator); the list confirmation before the move stays a separate human
  step. F11.11's "`sound\fvox` kept" is superseded by OQ-L4; the F11.11 text and the P11k files are left as
  delivered. Additions to the draft: the stale-list refusal, the unsafe-scope refusal, the kept-files criterion,
  the unkeep command, the full-restore-after-group-restore check, the README, the "no existing test changes"
  rule, and the edge cases.
- 2026-11-29: F11.13 (P11m, Colt Python per-shot spread penalty and recovery) added from the human's request and
  §12 of the architect's draft in `p11m-colt-shot-recovery/`. The human chose a real accuracy penalty over a
  visual-only kick; OQ-M1 to OQ-M4 are taken as accepted at their defaults because the human asked the team to
  keep working without stops (relayed by the coordinator). F11.9 criterion 4's "no burst penalty and no recovery"
  is superseded; the F11.9 text and the P11i files are left as delivered. The three P11i self-test checks
  (`client/tf_accuracy_selftest.cpp` lines 456, 466-473, 474-475) change, accepted by the same choice. Additions
  to the draft: the rest cone after deploy and reload, the part-way recovery shot, both crosshair styles and the
  readout, the frame-rate check, the self-test criterion, and the edge cases.
- 2026-11-29: F11.14 (P11n, test map `fy_dust_c11`), F11.15 (P11o, AWP) and F11.16 (P11p, Counter-Strike move speeds)
  added from the human's requests and the architect's drafts (P11n §9, P11o §12, P11p §9). The human answered every
  open question on 2026-11-29 (relayed by the coordinator; `goal.md`). Delivery order P11n, P11p, P11o; the IDs keep
  the designs' numbering. The human then changed the speed model the same day (OQ-S4): a base of 250 that a held
  weapon can only reduce by its penalty (AWP 210 / 150 scoped; USP, Colt, dev primary and no weapon unreduced),
  with a minimum walking-speed floor whose value and penalty form the architect sets; F11.15 and F11.16 are worded in
  those terms. This replaces the drafts' absolute per-weapon speeds and P11p's no-weapon 240 (now 250). F11.16
  supersedes the P11 out-of-scope item "per-weapon movement speed". OQ-W18 is option (a): only the scope overlay
  ignores `hud_draw`, so F10.4 is unchanged. Additions to the drafts: the import fingerprint and missing-source
  cases, the run-script note, the ladder blur rule, the hidden view model in every zoom-ending case, the four
  confirmed self-test changes, the speed floor, the invalid-penalty case, the crouch-speed and HL-map jump edge cases.
- 2026-11-29: F11.15 updated after P11o merged (fork PR #23, `tf-base-23`; hl PR #33) for the human's changes made
  during implementation on 2026-11-29 (relayed by the coordinator): the reticle is `scope_awp.spr` from the
  high-resolution scopes pack (no code-drawn cross lines, not CS's `ch_sniper`); the Half-Life/dynamic crosshair is
  never drawn while zoomed; only the scope overlay blurs while moving (the world and the rest of the HUD stay sharp,
  still impossible to turn off; the `gl_posteffects` and veil wording is dropped); the blurred overlay never goes
  below 0.25 opacity and the black surround is always opaque; a fifth existing-test change (the AWP branch in
  `TestBoxFate`) is approved. `p11o-awp/description.txt` carries the matching change note.

## P12 — HUD colour and box, minimap rim labels, DefaultMagazines, M3 shotgun, armoury_entity

Goal and decisions: the P12 section of `goal.md` (approved by the human on 2026-11-29 with "accept all"; OQ-G1 to
OQ-R6, 38 of 38 resolved, each at its recommended answer). The full numbered criteria are in each task's
`description.txt`; the criteria below match them.

Terms used below:
- **Soft white:** the HUD colour about 235/235/235 (OQ-H1).
- **Backing box:** a grey, vertical-gradient (lighter at the top), about 60 % opaque box with rounded corners (about
  8 px at 1080p, scaled with the resolution) drawn behind one HUD read-out (OQ-H5).
- **Magazine size:** a weapon's clip size, not counting a round in the chamber (USP 12, Colt 6, AWP 10, M3 8).
- **DefaultMagazines:** how many spare magazines a newly obtained weapon brings: 5 by default, AWP 3.
- **New weapon:** a weapon that comes from a map weapon pick-up, the `give` command, impulse 101 where it still
  gives TF weapons, the spawn loadout or an `armoury_entity` (OQ-D3). A weapon a player dropped is not a new weapon.
- **Metre:** 39.37 game units (OQ-M4).

### Priority & sequencing

| ID    | Feature                                              | MoSCoW | Task                         | Depends on |
|-------|------------------------------------------------------|--------|------------------------------|------------|
| F12.1 | Soft-white HUD; health and ammo on backing boxes     | Must   | P12a HUD colour and box      | none (P11 HUD as delivered) |
| F12.2 | No N/E/S/W labels on the minimap rim                 | Must   | P12b minimap no rim labels   | none (P9 as delivered) |
| F12.3 | DefaultMagazines: new weapons bring spare magazines  | Must   | P12c DefaultMagazines        | none (F11.3, F11.9, F11.15 as delivered) |
| F12.4 | M3 pump shotgun with 12-gauge ammo                   | Must   | P12d M3 shotgun              | F12.3 |
| F12.5 | `armoury_entity` gives TF weapons on CS maps         | Must   | P12e armoury_entity          | F12.3, F12.4 |
| F12.6 | HUD corner panels: AC/HP bottom-left, AMMO bottom-right | Must | P12f HUD corner panels | F12.1 |
| F12.7 | AWP recoil and stance-based accuracy (anti-spam)     | Must   | P12g AWP recoil and accuracy | none in P12 (F11.15 and F10 as delivered) |
| F12.8 | Ammo panel: ammo icon replaces the "AMMO" label      | Must   | P12h ammo panel icon         | F12.6 |
| F12.9 | Firing modes (Semi / Full-Auto); no reload during the shoot animation, queued | Must | P12i firing modes | F12.7 (code), F12.4; after F12.8 in the queue |
| F12.10 | HUD icons for HP and AC; panels scale with the screen (25 % caps) | Must | P12j HUD icons and scale | F12.6, F12.8; after F12.9 in the queue |
| F12.13 | Firing mode kept on drop                          | Must   | P12p fire-mode drop and armoury default | F12.9, F12.5 (P12o-A/B, P12m and F11.4 as delivered) |
| F12.14 | Armoury pick-up firing mode (Full-Auto > Semi > own default) | Must | P12p fire-mode drop and armoury default | F12.9, F12.5 (P12o-A/B, P12m as delivered) |
| F12.15 | Scoped-weapon framework (every scope behaves like the AWP; only sniper rifles hide the crosshair) | Must | P12q scoped-weapon framework | F11.15, F12.7, F12.9; after F12.13/F12.14 in the queue |
| F12.16 | AUG A2 marksman rifle (`weapon_auga2`)            | Must   | P12r AUG A2                  | F12.15, F12.14, F12.5 (P12o-B 5.56 NATO, P12m as delivered) |
| F12.17 | AR-10 semi-automatic sniper rifle (`weapon_ar10`) | Must   | P12s AR-10                   | F12.16 (shared files), F12.15, F12.14, F12.7 |

Build order (OQ-G2): P12a and P12b in parallel (they share no behaviour; their fork releases still go out one after
the other, each from the latest tag), then P12c, P12d, P12e strictly in sequence. P12d needs P12c so the M3 is born
with its magazines; P12e needs P12c for the armoury ammo and P12d for item 11.

---

### F12.1 — Soft-white HUD; health and ammo on backing boxes (P12a)

**User story.** As a player, I read a neutral, near-white HUD whose health and ammo stay readable whatever the
lighting behind them, so that the HUD no longer looks like Half-Life's yellow and never washes out.

**Acceptance criteria**
- Given a fresh install, in single-player and multiplayer, then every HUD element that is yellow today (health,
  ammo, weapon-selection buckets, pick-up history, flashlight and any other element drawn in the HUD colour) is drawn
  in soft white.
- Given low health or no ammo, then those warning states stay red as today (OQ-H2).
- Given an existing install whose saved HUD colour is the old yellow default, when the new build runs for the first
  time, then the saved colour is reset once to soft white. A colour the player sets afterwards is kept across
  restarts and is not reset again (OQ-H6).
- Given the HUD is shown, then the health read-out and the ammo read-out each sit inside their own backing box; no
  other element gets a box (OQ-H4).
- Given a very bright scene (a white wall or sky) and a very dark one, then the health and ammo numbers are readable
  on their boxes in both.
- Given resolutions of 1280x720, 1920x1080 and 2560x1440, then each box fully contains its read-out, its corners
  are rounded and scaled with the resolution, and the box does not overlap the other HUD elements.
- Given no weapon held (no ammo read-out), then no empty ammo box is drawn. Given a dead player, spectator,
  intermission or `hud_draw 0`, then the boxes are hidden with the read-outs they back.
- Given a smoke run, then there is no `Host_Error`.

**Edge cases & error handling**
- A player who had already chosen a non-default colour before the new build: the one-time reset still applies
  (accepted; the player can set it again).
- HUD scale or a very small resolution: the box shrinks with its read-out and never inverts or disappears.
- Ammo read-out widths change (1, 2, 3 digits, the chambered-round "+1"): the box always contains the text.

**Out of scope / assumptions**
- The minimap, the crosshair and the AWP scope overlay keep their own colours. Engine text (console, FPS/net graph)
  is unchanged. No new player setting for the box.

### F12.2 — No N/E/S/W labels on the minimap rim (P12b)

**User story.** As a player, I see a minimap without compass letters, so that it is less cluttered.

**Acceptance criteria**
- Given the minimap in rotating mode and in north-up mode, then no N, E, S or W letter and none of their dark
  backing discs are drawn on the rim (OQ-C1).
- Given the minimap, then everything else is unchanged: rotation, arrow, view cone, teammates, enemies, objective
  badges, rim-pinned markers, height chevrons, frame and size.
- Given the minimap, then no heading or zone label is drawn under it (unchanged since P9's 2026-11-28 change).
- Given a smoke run on de_crossfire, then there is no `Host_Error`.

**Edge cases & error handling**
- Objective badges and markers pinned to the rim where the letters used to be stay readable and are not hidden.

**Out of scope / assumptions**
- Any other minimap change. This supersedes P9's "N/E/S/W on the rim" requirement.

### F12.3 — DefaultMagazines: new weapons bring spare magazines (P12c)

**User story.** As a player, when I get a weapon I also get a fixed number of spare magazines for it, so that I can
fight with it straight away.

**Acceptance criteria**
- Given a new weapon, then it arrives with a full magazine and the player's reserve of its ammo type grows by
  magazine size x DefaultMagazines, capped by the ammo type's carry limit (OQ-D1, OQ-D6).
- Given the values fixed in the game code (OQ-D2): HK USP 12 + 60, Colt Python 6 + 30, AWP 10 + 30 (DefaultMagazines
  3), M3 8 + 40 (from F12.4). No map key or server setting changes them.
- Given a spawn or respawn in single-player or multiplayer, then the USP has 12 loaded and 60 in reserve; the
  self-test that checked 24 now checks 60 (OQ-C2, confirmed by the human).
- Given the player already holds the same weapon and picks up a map-placed one (or an armoury one, F12.5), then the
  weapon is not duplicated and the reserve grows by the same amount, capped by the carry limit (OQ-D4).
- Given a weapon a player dropped (G, death, or `give` swapping it out), when anyone picks it up, then no
  DefaultMagazines reserve is added: F11.4 applies unchanged (its loaded rounds plus the reserve that travelled with
  it) (OQ-D5).
- Given two weapons with the same ammo type, then each adds its own reserve, capped by one carry limit (OQ-D7).
- Given the reserve is already at the carry limit, then a new weapon still arrives with its full magazine and the
  reserve stays at the limit.
- Given the self-test and a smoke run, then all checks pass and there is no `Host_Error`.

**Edge cases & error handling**
- `give` of the weapon already held (F11.10): the old one is dropped with its reserve and the new one adds a fresh
  reserve, capped. Accepted: `give` is a cheat.
- The chambered round (F11.6) is not counted in the magazine size: the USP reserve is 12 x 5 = 60, not 13 x 5.
- Single-player save and load keeps the reserve exactly.
- A weapon with an invalid DefaultMagazines (negative) gives no reserve and never errors.

**Out of scope / assumptions**
- Ammo pick-ups (`ammo_45acp` and so on) are unchanged. Carry limits are unchanged (USP 100, Colt 36, AWP 30).

### F12.4 — M3 pump shotgun with 12-gauge ammo (P12d)

**User story.** As a player, I carry a Counter-Strike M3 pump shotgun in my primary slot that is deadly up close
and weak far away, and whose reload I can interrupt to fire again, so that close-quarters fights reward it.

**Acceptance criteria**
- Given `give` with the M3's code or `weapon_m3`, or a map-placed `weapon_m3`, then the player gets the M3 in the
  primary slot (slot 1) with 8 loaded and 40 in reserve (F12.3), with its view, player and world models and its
  sounds.
- Given the M3 fires, then 6 pellets leave within the P10a M3 cone (0.0675) and one shot follows another no faster
  than every 0.875 s.
- Given a pellet hits at 15 m (590 units) or closer, then it deals 15 HP for a body hit; between 15 m and 50 m the
  damage falls linearly to 1 HP at 50 m (1969 units); beyond 50 m it deals 1 HP up to 3000 units, and nothing beyond
  3000 units (OQ-M5, OQ-M7). Head and limb hits apply the usual multipliers to that value (OQ-M6).
- Given a test at measured distances (for example 5 m, 15 m, 32.5 m, 50 m, 60 m), then the logged per-pellet damage
  matches the curve: 15, 15, 8, 1, 1 (within rounding).
- Given reload with a magazine below 8 and a reserve above 0, then start_reload plays, shells go in one at a time
  until 8 or the reserve runs out, then after_reload plays. Given a full magazine or no reserve, then reload does
  nothing (OQ-M14).
- Given Fire is pressed or held while a shell is being inserted, then that insertion finishes (the shell counts),
  after_reload plays, and no shot is fired.
- Given Fire is pressed or held during start_reload, then after_reload plays straight away with no shell added
  (OQ-M8, OQ-M10).
- Given after_reload is playing, then clicks are ignored and no shot fires when it ends; after it ends, a fresh Fire
  press is needed to shoot; holding Fire across it does not shoot (OQ-M9, OQ-M10).
- Given an empty magazine and a reserve, when Fire is pressed, then the dry-fire sound plays and no pellet leaves;
  the automatic reload behaviour matches the other TF weapons.
- Given each shot, then one shell is ejected at the pump, from a fixed offset (OQ-M3). There is no chambered round
  (OQ-M11).
- Given the M3 is held, then the top speed is 230 (a penalty of 20 from the base 250, F11.16) (OQ-M11).
- Given the M3, then the dynamic crosshair follows the P10a shotgun behaviour and does not widen under sustained fire
  (OQ-M15).
- Given ammo, then the M3 uses a new ammo type `12gauge` with a carry limit of 40; a map `ammo_12gauge` gives 8
  shells, has a world model and a HUD icon, and the ammo travels with the weapon when dropped (F11.4) (OQ-M12).
- Given a dev install, then the M3's files come from the download folder and missing ones (`m3_insertshell.wav`,
  HUD sprites) from the local Counter-Strike install, through the import script only; nothing is committed (OQ-M1).
  The sound paths built into the model are kept (OQ-M2).
- Given multiplayer with prediction on and off, then firing, the interrupted reload and the animations show no
  glitch on the shooter or on another client.
- Given the self-test and smoke runs in single-player and on fy_dust_c11 as a listen server with a second client,
  then all checks pass and there is no `Host_Error`.

**Edge cases & error handling**
- Drop, weapon switch, death or `give` during a reload: the reload stops, shells already inserted stay.
- Reserve runs out part-way through a reload: after_reload plays and the M3 is ready to fire.
- Pellets that hit the same target add up; the total is never above 90 HP for a body hit.
- A missing import source: the import script reports the missing file and does not install a broken M3.
- Primary slot already taken: the usual F11.4 rule for pick-ups and F11.10 rule for `give`.

**Out of scope / assumptions**
- Wall penetration; a second fire mode; an M3 spawn loadout; Half-Life's `ammo_buckshot` stays blocked.

### F12.5 — `armoury_entity` gives TF weapons on CS maps (P12e)

**User story.** As a player on a Counter-Strike map, I can walk over the map's weapon displays and take the
Tactical Force weapons they stand for, so that CS maps play with their intended weapon spots.

**Acceptance criteria**
- Given an armoury with item 10, 11, 25 or 29, then it shows and gives `weapon_awp`, `weapon_m3`, `weapon_hkusp` or
  `weapon_coltpython` respectively (item 29 is CS's Desert Eagle) (OQ-R1).
- Given a player walks over an armoury whose weapon's slot is free, then they get the weapon as a new weapon: a full
  magazine plus the DefaultMagazines reserve (F12.3, OQ-R6).
- Given the player already holds a different weapon in that slot, then nothing is taken and the armoury stays (OQ-R5).
- Given the player already holds the same weapon, then they take ammo only (F12.3's duplicate rule) and one item is
  used up (OQ-R5, OQ-D4).
- Given the `count` key (default 1), then each pick-up takes one item and the model disappears at zero (OQ-R3).
- Given multiplayer, then emptied armouries come back only when the map restarts; given single-player, they never
  come back (OQ-R4).
- Given any other item number (other CS weapons, grenades, armour, shield, or an unknown number), then the entity is
  removed when the map loads, and one log line names the removed items and how many (OQ-R2).
- Given fy_dust_c11 (64 armouries, items 1 to 7, 10 to 13 and 15), then exactly the 8 armouries with mapped items
  remain and work, and the rest are removed with the log line.
- Given multiplayer, then two players reaching one armoury at once never both take its last item, and every client
  sees the model disappear.
- Given the self-test and smoke runs (single-player and a listen server with a second client on fy_dust_c11), then
  all checks pass and there is no `Host_Error`.

**Edge cases & error handling**
- `count` 0 or negative: treated as 1 (the CS default); never an error.
- Single-player save and load keeps each armoury's remaining count and whether it is shown.
- An armoury whose mapped weapon model is missing on the install: the weapon is still given; no crash.
- Holding the USP and walking onto a Colt armoury: refused (they share the secondary slot); dropping the USP first
  allows it.

**Out of scope / assumptions**
- Other CS armoury items, a buy menu, teams, money and round restarts.

### F12.6 — HUD corner panels: AC/HP bottom-left, AMMO bottom-right (P12f)

Follow-up to F12.1, requested by the human on 2026-11-29 with a layout-only reference screenshot from another game.
Approved in advance ("just do"); the product-owner's assumptions A1 to A9 are in `p12f-hud-corner-panels/description.txt`.

**User story.** As a player, I read my armour, health and ammo from two compact panels tucked into the bottom
corners, so that the HUD takes less space and its numbers line up cleanly.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the HUD is shown, then a bottom-left gradient box holds two rows, "AC 0" over "HP <health>", and a
  bottom-right gradient box holds "AMMO <clip> / <reserve>", each at a small scaled margin (about 16 px at 1080p)
  from the screen corner.
- Given any game event, then AC reads 0 (a fixed placeholder, not wired to armour).
- Given 1280x720, 1920x1080 and 2560x1440, then digits are 50 % to 70 % of the P12a digit height, labels are
  smaller, and each row's label and number vertical centres are within 1 px of the row strip's centre (geometry
  self-test plus screenshots).
- P12a behaviour is kept: soft-white text, red low-health and no-ammo states, the gradient rounded box, resolution
  scaling, panels hidden while dead, spectating, at intermission or with `hud_draw 0`; no ammo panel without a weapon.
- Single-player and listen-server smoke runs show both panels and no `Host_Error`.

**Out of scope / assumptions**
- Real armour values, new art or fonts from the reference, any new player setting. The weapon name and silhouette
  above the AMMO row are a Should, drawn only if existing HUD sprites make them cheap.

### F12.7 — AWP recoil and stance-based accuracy (P12g)

Follow-up to F11.15, requested by the human on 2026-11-29: "I don't see any recoil on the AWP ... The recoil and
spread of a sniper rifle should be big, to stop the user from spamming bullets. Crouched and zoomed 95%–98%, standing
and zoomed 92%–98%, moving 70%–85%." Approved in advance ("just do"); the product-owner's assumptions A1 to A11 are in
`p12g-awp-recoil-accuracy/description.txt`. Delivered after P12f; the fork branch is cut from the latest tf-base tag
when the work starts.

**User story.** As a player, I feel every AWP shot as a big kick of the view, and I get a sniper's precision only
when I zoom, hold still (best crouched) and let the rifle settle, so that spamming the AWP does not pay.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given accuracy = 1 - spread / 0.25 (A1), then scoped on the ground the spread is: crouched still 0.0050 settled /
  0.0125 right after a shot (98 % / 95 %), standing still 0.0050 / 0.0200 (98 % / 92 %), moving at 150 u/s or faster
  0.0375 / 0.0750 (85 % / 70 %), blended linearly by speed between 10 and 150 u/s.
- Given a shot, then the rifle stays unsettled until the 1.45 s bolt ends and settles linearly over the next 1.0 s
  (fully settled 2.45 s after the shot), so the fastest follow-up shot gets its stance's worst value; switching away
  and back does not speed this up.
- Given no zoom, then the spread is the scoped value + 0.08 (P11o rule); in the air it stays 0.85 scoped / 0.93
  unscoped.
- Given any AWP shot, zoomed or not, then the view kicks 8 degrees up plus up to 1.5 degrees sideways (same on client
  and server), peaks within 0.05 s and returns smoothly to the pre-shot aim by the end of the 1.45 s bolt; the kick
  never moves the shot that caused it. A scoped shot still unzooms at the shot (P11o).
- Given multiplayer, then the client and the server agree on spread, settle and kick with `cl_lw` 1 and 0, and the
  kick is shown once.
- Given the self-tests, then `tf_accuracy_selftest` checks every stance, settle point and the kick curve; the HK USP,
  Colt and M3 values are unchanged; SP and listen-server smoke runs on `fy_dust_c11` show a visible kick.

**Edge cases & error handling**
- Crouch-walking falls between crouched and moving; a crouch-jump is in the air; the first shot after landing uses
  the ground stance.
- Frame rate (30 to 300 fps) does not change the kick size or recovery time; a reload, drop or death during the kick
  leaves no stuck view offset.

**Out of scope / assumptions**
- Other weapons' accuracy or kick; keeping the zoom through the kick; an anti-quick-scope rule; a permanent aim
  drift; a spread indicator in the scope.
- Risk flagged to the human: the existing `tf_accuracy_selftest` TestAWP expectations (scoped and unscoped stand,
  duck, run and walk values, and "unchanged after 5 consumed shots") change; pre-approved by the standing instruction.

### F12.8 — Ammo panel: the ammo icon replaces the "AMMO" label (P12h)

Follow-up to F12.6, requested by the human on 2026-11-29: "I don't want the text AMMO. Just display the icon of the
ammo, that's enough." Approved in advance ("just do"); the product-owner's assumptions A1 to A8 are in
`p12h-ammo-panel-icon/description.txt`. Delivered after P12g; the fork branch is cut from the latest tf-base tag when
the work starts (expected tf-base-30).

**User story.** As a player, I see which ammo my weapon uses from its ammo icon at the start of the ammo row, without
a redundant "AMMO" word, so that the ammo panel is cleaner and tells me more.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the HK USP, Colt Python, AWP or M3 is held, then the AMMO row starts with that weapon's ammo-type icon from
  its existing HUD data (.45 ACP, .357 Mag, .338 Mag, 12 gauge), followed by the unchanged "clip / reserve", and the
  text "AMMO" is not drawn.
- Given 1280x720, 1920x1080 and 2560x1440, then the icon's vertical centre is within 1 px of the AMMO row strip's
  centre, the icon is inside the strip and the box and left of the clip number without overlap, and the panel's right
  and bottom edges stay at the P12f margin (geometry self-test plus screenshots).
- Given the weapon has ammo, then the icon is soft white (additive, HUD colour); given the weapon is fully empty
  ("0 / 0"), then the icon is red with the numbers.
- Given a weapon without an ammo icon, then nothing is drawn in its place (no "AMMO" text, no error) and the panel
  still contains its contents.
- Given P12f's weapon name and silhouette, health panel, visibility rules and clip-less layout, then they are
  unchanged.
- Given the self-tests, then `tf_hud_selftest` passes with the updated ammo-panel checks and the other self-tests
  still pass; SP and listen-server smoke runs show the icon and no `Host_Error`; per-weapon screenshots are looked at
  by the developer and described in the evidence.

**Edge cases & error handling**
- An icon taller than the row at a small resolution or with `hud_scale 2` is fitted (row grows or icon scales) and
  never spills out of the box; a missing sprite file on an install without the asset import falls back to no icon.

**Out of scope / assumptions**
- New or redrawn ammo art, icons for the AC / HP rows, the secondary-ammo read-out, any setting to bring the label
  back.
- Risk flagged to the human: the P12f `tf_hud_selftest` checks that pin the "AMMO" label geometry (label centring and
  order, the AMMO text width, the exact M3 / clip-less / USP ammo box sizes) change; pre-approved by the standing
  instruction.

### F12.9 — Firing modes (Semi / Full-Auto); no reload during the shoot animation, queued (P12i)

Requested by the human on 2026-11-29 and revised the same day: every weapon has a current firing mode and a set of
supported modes, Semi or Full-Auto only, as bit flags, the current mode always inside the supported set; Semi means a
fresh click for every shot; for every weapon a reload can only start once the shoot animation has finished, and a
reload pressed earlier is queued and starts by itself when the animation ends, cancelled by any weapon change (even
away and back). The AWP is Semi; Bolt is not a mode. Approved in advance ("just do"); the product-owner's assumptions
A1 to A16 are in `p12i-firing-modes/description.txt`. Delivered after P12g and P12h; built on P12g's AWP code; the
fork branch is cut from the latest tf-base tag when the work starts (expected tf-base-31, giving tf-base-32).

**User stories.** As a player, I cannot cut a shoot animation short with a reload, and an early R press is not lost:
the reload starts by itself when the animation ends. As a player, every semi-automatic weapon fires once per click.
As a mod developer, every weapon states its supported firing modes and its current one, and an unsupported mode is
refused, so that a Full-Auto weapon and a later mode-switch key build on one rule.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the two modes are single-bit flags, then each weapon type has a non-empty supported mask and a default mode
  inside it, and each weapon instance has a current mode that is always exactly one flag inside the mask; setting an
  unsupported, empty or two-flag value is refused and leaves the mode unchanged; an invalid value arriving as state
  falls back to the default (self-test over all 4 flag combinations, including a two-mode test mask).
- Given the per-weapon table, then the HK USP, Colt Python, AWP and M3 all support Semi only, default Semi.
- Given Semi, then one shot per fresh click and a held Fire never repeats (the M3 changes); given Full-Auto (no weapon
  yet), holding Fire repeats at the cycle time (self-test of the trigger decision only).
- Given a shot, when R is pressed before its shoot animation ends (about HK USP 0.40 s, Colt 0.74 s / 0.65 s last
  round, AWP 1.91 s, M3 1.08 s, re-measured by the developer), then no reload starts until the animation ends and the
  reload then starts by itself; several presses queue one reload; a new shot moves the start to the end of its own
  animation; a weapon change (even away and back), drop or death cancels it; a dry click blocks nothing; the
  automatic reload of an empty weapon starts at the end of the last-round animation.
- Given the AWP zoomed with a reload queued, then the zoom does not come back at the end of the 1.45 s bolt; otherwise
  P11o/P12g behaviour (next shot at 1.45 s, unzoom on shot, settle, kick) is unchanged.
- Given the M3, then a queued reload enters P12d's flow unchanged once it starts (interrupt, after_reload, fresh click).
- Given single-player save/load, drop and pick-up, and a listen server with a second client (`cl_lw` 1 and 0), then
  modes are kept, nothing queued survives a load, and client and server agree with no predicted reload that the server
  does not start.
- Given the self-tests and SP and listen-server smoke runs on `fy_dust_c11`, then all pass with no `Host_Error`, P12g's
  and P12h's self-tests unchanged.

**Edge cases & error handling**
- R in the frame of the shot is queued; R at the end of the animation starts at once, the same on both sides.
- A full magazine or no reserve when the queued reload is due: nothing happens, the queue is cleared.
- M3 with Fire held through the end of the animation: the queued reload starts and P12d's held-Fire interrupt takes
  it straight to after_reload with no shell (P12d's existing rule).
- Death, drop, give-replace or respawn with a reload queued: nothing pending.

**Out of scope / assumptions**
- A mode-switch key, command or HUD indicator; burst or bolt-action modes; a Full-Auto weapon; blocking firing,
  switching, zooming, dropping or picking up during the shoot animation; blocking reload during the draw animation;
  any change to damage, accuracy, recoil, cycle times or the M3's reload flow once started.
- Fits P12d: rule 2 only decides when a reload may start; the M3's R during the pump changes from ignored to queued.
- Fits P12g: the next AWP shot is still possible at 1.45 s (only reload waits until 1.91 s); settle and kick are
  unchanged; F12.7's "reload during the kick" edge case can no longer be reached.
- Risks flagged to the human: the M3 no longer repeats while Fire is held (rule 4, P12d design note R4 and evidence
  E4; pre-approved); every weapon's reload after a shot is now queued (rules 2 and 3; pre-approved); the automatic
  reload of an empty weapon moves to the end of the last-round animation and the AWP zoom does not resume while a
  reload is queued (product-owner readings A10 and A12, flagged for attention).

### F12.10 — HUD icons for HP and AC; HUD panels scale with the screen, capped at 25 % (P12j)

Follow-up to F12.6 and F12.8, requested by the human on 2026-11-29: "Draw the HP and AC information with icons
instead of text. The icon must be aligned at the middle of each row. Also, the information on a wide screen is too
small. Draw the HP & AC information and the ammo information at a size of 25% width and 25% height of the user's
current screen size; that is the maximum size." Approved in advance ("just do"); the product-owner's assumptions A1 to
A11 are in `p12j-hud-icons-scale/description.txt`. Delivered after P12i; the fork branch is cut from the latest
tf-base tag when the work starts (expected tf-base-32, giving tf-base-33).

**User stories.** As a player, I read health and armour from a health-cross icon and an armour icon instead of "HP"
and "AC" text. As a player on a large or wide screen, the HUD panels grow with my screen but never take more than a
quarter of its width or height.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the HUD is shown, then the HP row starts with HL's existing health cross and the AC row with HL's existing
  armour (suit) icon, followed by the numbers; the texts "HP" and "AC" are not drawn; no new art.
- Given 1280x720, 1920x1080, 2560x1440, 3440x1440 and 3840x2160, then every icon and number is ink-centred within
  1 px of its row strip's centre.
- Given hud_scale 1, then every row (AC, HP, the ammo row for every weapon) is R = round(screen height / 22.5) tall
  (32 / 48 / 64 / 64 / 96 px at the five resolutions), the health panel 2R and the ammo panel R; digits about 2/3 R;
  margins about screen height / 67.5; both panels share one scale.
- Given any resolution, hud_scale or read-out width, then neither panel is wider than 25 % of the screen width or
  taller than 25 % of its height; when a cap binds both panels shrink together.
- Given the scaled digits, slash and icons, then none looks blurry or unevenly stroked at any listed resolution (the
  architect chooses integer scaling, filtered quads, the 640 HUD art or TrueType); checked on x4 crops that the
  developer opens and describes.
- Given P12f/P12h behaviour, then the colours and red rules, the gradient box look, the corner placement, the
  visibility rules, the clip-less layout and the no-icon fallback are kept, and the pick-up history and secondary-ammo
  read-out move with the panel size without overlap.
- Given the self-tests, then `tf_hud_selftest` passes with the updated checks and the other self-tests still pass;
  SP and listen-server smoke runs show the scaled panels and no `Host_Error`.

**Edge cases & error handling**
- Resolution change in game re-scales at once; 4:3 and 32:9 screens follow the height, the width cap applies on
  narrow screens; hud_scale 2 at a small resolution is capped; a missing HUD sprite drops only that icon.

**Out of scope / assumptions**
- New art, a real armour value or gauge, new settings, scaling the weapon-name strip (stays off), the minimap and the
  crosshair.
- Risks flagged to the human: the P12f/P12h `tf_hud_selftest` checks that pin exact geometry change (pre-approved);
  F12.6's "numbers smaller than P12a" is superseded (digits become about 32 px at 1080, larger than P12a's 24 px);
  P12h A3 (icon at native size, per-weapon row heights) is superseded by equal row heights.

### F12.13 and F12.14 — Firing mode kept on drop; armoury pick-up firing mode (P12p)

Requested by the human on 2026-11-29 (relayed by the main session): "When a weapon is dropped, its current fire mode
is kept; whoever picks it up gets the same fire mode it had when dropped." and "When picking a weapon up from an
armoury entity, default to full-auto if the weapon supports multiple modes, otherwise semi-auto (priority: full auto >
semi auto)." Written by the architect without a product-owner pass; scope approved by the human on 2026-11-29
("approve all"). Full text in `p12p-fire-mode-drop-and-armoury-default/description.txt`. Expected tag tf-base-40.

**User stories.** As a player, when I pick up a rifle someone dropped, it fires in the mode its owner left it in. As a
player on a CS map, a rifle I take from an armoury display is ready for automatic fire when it has it.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given a G drop, an MP death drop or a give-replace drop, when anyone picks the box up (SP and MP, cl_lw 1 and 0),
  then the weapon fires in the mode it had when dropped and the HUD indicator shows it at once (F12.13).
- Given an SP save and load with the weapon lying in a box, then the mode is kept (F12.13).
- Given a weapon taken new from an `armoury_entity`, then it starts in Full-Auto if supported, else Semi if supported,
  else its own default; an ammo-only take changes nothing (F12.14).
- Given give, the spawn loadout or a map-placed weapon entity, then the registry default mode is used (unchanged).
- Self-tests pass; clean x64 build; SP and listen-server smoke runs logged; no `Host_Error`.

### F12.15 — Scoped-weapon framework (P12q)

Requested by the human on 2026-11-29: "Every scoped weapon behaves like the AWP when zoomed (blur, etc.)" and "Marksman
rifles like the AUG show a crosshair when not zoomed. Among guns, only sniper rifles have no dynamic crosshair."; each
scoped weapon has its own reticle sprite. The architect split this enabling task out of the AUG A2 / AR-10 request;
scope approved by the human on 2026-11-29 ("approve all"). Full text in `p12q-scoped-weapon-framework/description.txt`.
Expected tag tf-base-41.

**User story.** As a player, every scope looks and feels the same (black surround, reticle, blur while moving, no gun
model, no crosshair) whatever the scoped weapon, and only sniper rifles hide the crosshair when not zoomed.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given any scoped weapon, then the zoomed behaviour (overlay, reticle, overlay-only movement blur, hidden view model,
  both crosshairs hidden, zoom click, zoom dropped on reload / holster / death, one zoom level) is shared and driven
  by per-weapon data; the reticle sprite is per weapon.
- Given every weapon's class (pistol, shotgun, rifle, marksman rifle, sniper rifle), then a self-test proves exactly
  the sniper rifles hide the crosshair when not zoomed.
- Given the AWP, then it behaves exactly as before (FOV, resume after a shot, blur, sounds, speed, accuracy, network).
- Self-tests pass; clean x64 build; SP and listen-server AWP smoke runs logged; no `Host_Error`.

### F12.16 — AUG A2 marksman rifle (P12r)

Requested by the human on 2026-11-29: add `weapon_auga2` (Steyr AUG A2) from third-party model, sound and scope packs
(dev install only), CS AUG zoom level with the AWP's scope look and behaviour, dynamic crosshair when not zoomed, Semi
and Full-Auto, the CS armoury index of `weapon_aug` gives it. Scope approved by the human on 2026-11-29 ("approve
all"), including the five existing self-test changes listed in its design. Full text in `p12r-aug-a2/description.txt`.
Expected tag tf-base-42.

**User story.** As a player I can take an AUG A2 (armoury on CS maps, or give), fire it in Semi or Full-Auto, and zoom
into a scope that looks and behaves like the AWP's, with the crosshair visible when not zoomed.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given give or armoury item 7, then the player gets the AUG A2 in the primary slot with 30 loaded plus the 5.56 NATO
  reserve; the armoury copy starts in Full-Auto (F12.14).
- Given T while idle, then the mode switches Semi <-> Full-Auto and the HUD shows 1 / 2 bullets.
- Given right click, then one zoom level at FOV 55 with the AWP's scope look and the AUG's own reticle; the zoom drops
  on reload, weapon switch and death. Not zoomed, the dynamic crosshair is shown and reacts.
- Given firing, then handling follows CS 1.6's AUG, with the deviations listed in the design.
- Third-party assets reach the dev install only through `scripts\import-dev-assets.bat`, never committed; self-tests,
  clean x64 build, SP and listen-server smoke runs pass with no `Host_Error`.

### F12.17 — AR-10 semi-automatic sniper rifle (P12s)

Requested by the human on 2026-11-29: add `weapon_ar10` from a third-party pack (dev install only) with its own scope
sprite; a sniper rifle, Semi only, no dynamic crosshair, AWP-style scope; the CS armoury index of `weapon_sg550` gives
it. The human added a round in the chamber (30 + 1). Scope approved by the human on 2026-11-29 ("approve all"),
including the five existing self-test changes listed in its design. Full text in `p12s-ar-10/description.txt`.
Expected tag tf-base-43.

**User story.** As a player I can take an AR-10 (armoury or give) and use it as a semi-automatic sniper rifle whose
scope looks and behaves like the AWP's.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given give or armoury item 21, then the player gets the AR-10 in the primary slot with 30 loaded and the reserve; it
  fires Semi only (T refused, HUD 1 bullet).
- Given a reload with rounds left, then it fills to 30 + 1; from empty, to 30.
- Given not zoomed, then no crosshair; zoomed, the AWP overlay with the AR-10's own reticle, movement blur, hidden view
  model and crosshairs, zoom click; the zoom drops on reload, switch and death.
- Given firing, then handling follows CS 1.6's SG550, with the deviations listed in the design.
- Third-party assets only through `scripts\import-dev-assets.bat`, never committed; self-tests, clean x64 build, SP
  and listen-server smoke runs pass with no `Host_Error`.

**Out of scope / assumptions (F12.13 to F12.17)**
- New ammo types (both rifles use 5.56 NATO), new settings, a second zoom level for any scoped weapon.
- Build order is strict: P12p, P12q, P12r, P12s, each a fork PR then an `hl` PR.

### F12.18 — Radar: opaque background, thicker grey-gradient border, no rim ticks (P14s)

Follow-up to F9 (minimap), F12.2 and F12.6, requested by the human on 2026-12-02: "I want to have a background color
for radar, that means it will not be transparent. I want the border of radar be thicker and the color of border should
be a gradient grey (same as HP & Ammo). Remove the tick symbol from radar." The human approved every proposed default
on 2026-12-02 ("accept suggestion"). Full text (decisions D1 to D7) in `p14s-radar-background-border/description.txt`.
Depends on P9, P12b and the P12a/P12f/P12k HUD gradient; independent of the P14 NPC tasks. A fork PR from the latest
tf-base tag, then the `hl` gitlink bump.

**User story.** As a player, I see a solid, clearly framed radar with the same grey styling as my HP and Ammo panels,
without the tick marks on its rim, so that it is readable over any background and matches the rest of the HUD.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the radar is shown, in rotating or north-up mode, with any tf_minimap_alpha (0.2 to 1), then nothing behind it
  shows through the disc or its border; empty, void and outside-the-map areas are solid RGB 10/15/23.
- Given 1080 screen lines, then the border is a single ring 10 px wide, scaled by screen height (8 px at 1600x900),
  never under 4 px, fully opaque, anti-aliased; it replaces both the old dark outline and the light-blue rim line.
- Given the border, then it runs from grey 96 at its top to grey 32 at its bottom, computed by the same shared gradient
  code as the HP/Ammo panels.
- Given either mode, then none of the 24 rim ticks is drawn; the arrow, view cone, teammates, enemies, objective
  badges, rim-pinned markers (inside the border), chevrons, zoom, rotation, placement and visibility rules are unchanged.
- Given tf_minimap_alpha, then it still exists (default 0.9) and fades only the map picture over the solid background.
- Given the test build, then tf_dev_radar_border and tf_dev_radar_bg tune the width and background live; neither exists
  in the real build; tf_minimap_selftest and tf_hud_selftest pass with the new checks and every existing check.
- Given run.bat sessions at 1600x900 (test and real build, SP and a listen server with a second client), then the
  screenshots listed in the description show the result and there is no Host_Error.

**Edge cases & error handling**
- Small screens (4 px minimum, radar stays on screen), tf_minimap_size 128 and 480, a resolution change mid-game,
  gl_renderer 0 (radar hidden as today).

**Out of scope / assumptions**
- The minimap bake and its colours, zoom/size/rotation settings, marker shapes and colours, the HP/Ammo panels, any new
  player setting.

### F12.19 — Radar: bomb-site letter centred in its circle (P14t)

Follow-up to F9 (minimap), F12.2 and F12.18, requested by the human on 2026-12-02: "About bomb site A and B. Remove
the arrow next to it. Also the text A and B must be displayed at the center of circle." The human then narrowed it:
"So keep the arrow, just center the letter." Full text (decisions D1 to D5) in
`p14t-radar-bombsite-markers/description.txt`. Depends on P9, P12b and P14s; independent of the P14 NPC tasks. A fork
PR from the latest tf-base tag, then the `hl` gitlink bump.

**User story.** As a player, I see each bomb site on the radar as a circle with its letter exactly in the middle, so
that the sites look tidy and are quick to read.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given bomb sites A and B on the radar (inside or rim-pinned, rotating or north-up), then each visible letter is
  centred in its circle within 0.5 px per axis at 1600x900, 1280x720 and 1920x1080, computed from the real HUD-font
  glyph with no hard-coded nudge.
- Given an info_tf_objective badge with any letter, then it is centred the same way.
- Given the HUD font cannot be read, then the letter is centred on its character cell and a TFMINIMAP log line says so.
- Given a marker more than 96 units above or below the player, then its height arrow is drawn exactly as before, bomb
  sites included; no other up/down cue is added.
- Given the radar, then letter size and colour and everything else on it are unchanged.
- Given the test build, then tf_minimap_selftest passes with a new centring check and every existing check; the real
  build has no new checks. Evidence: before/after screenshots and enlarged badge crops (test and real build, SP and a
  listen server with a second client), no Host_Error.

**Edge cases & error handling**
- Rim-pinned bomb sites, more than two objectives or letters other than A/B, hud_fontscale other than 1, a resolution
  change mid-game, gl_renderer 0 / tf_minimap 0 / intermission (radar hidden as today).

**Out of scope / assumptions**
- Removing or changing the height arrow; marker shapes, sizes and colours; the letter font, size and colour; the radar
  bake, zoom, size, rotation; the P14s border and background; any new player setting.

### F12.20 — Radar: lighter, thinner, semi-transparent grey-gradient border (P14u)

Follow-up to F9 (minimap), F12.18 and F12.19, requested by the human on 2026-12-02: "About the radar border color, I
want the gradient color to be lighter like CS:GO", then after mock-ups: "I want the color to be lighter (more
transparent) and the border should be a bit thinner by 25%"; the human picked the grey 200 -> 128, 45 % opacity
mock-up. Full text (decisions D1 to D7) in `p14u-radar-border-lighter-gradient/description.txt`. Depends on P14s and
P14t; independent of the P14 NPC tasks. A fork PR from the latest tf-base tag, then the `hl` gitlink bump.

**User story.** As a player, I see the radar framed by a light, slim, semi-transparent grey ring, so that the radar
reads as a clean, light-edged instrument without a heavy dark frame.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the radar in rotating or north-up mode, then its ring runs from grey 200 at the top to grey 128 at the bottom,
  a plain vertical linear gradient with no outline, at 1600x900, 1280x720 and 1920x1080.
- Given the ring, then it is drawn at 45 % opacity; the background disc stays fully opaque.
- Given 1080 screen lines, then the ring is 7.5 px wide, scaled by screen height (about 6 px at 1600x900), never under
  the architect's minimum, anti-aliased.
  *Changed 2026-12-02 by the human after trying it live:* "Make the border thickness lighter, I think the thickness should be about 3px" (shipped
  as 3.6 px at 1080 lines), then, after trying 4 px: "Looks good to me, merge code". Final rule: 4.8 px at 1080 lines, scaled by
  screen height and rounded half up, i.e. 3 / 4 / 5 / 6 px at 720 / 900 / 1080 / 1440 lines (4 px in the default
  1600x900 window), minimum 2 px; grey 200 -> 128 and 45 % opacity unchanged.
- Given the HP and Ammo panels, then they are unchanged (96 -> 32, 60 % opacity); everything else on the radar is
  unchanged.
- Given the test build, then one tuning cvar changes the ring's greys, opacity and width live and is absent in the real
  build; tf_minimap_selftest and tf_hud_selftest pass with the ring checks updated (approved by the human).
- Given run.bat sessions at 1600x900 (test and real build, SP and a listen server with a second client), then
  before/after screenshots judged by eye against the chosen mock-up show the result and there is no Host_Error.

**Edge cases & error handling**
- Bright backgrounds (the human decides on any further change), small screens (minimum width), tf_minimap_size 128 and
  480, a resolution change mid-game, bad tuning-cvar input (ignored or clamped), radar hidden cases as today.

**Out of scope / assumptions**
- The HP/Ammo panels, the background disc, the map bake, markers and letters, any new player setting, any CS:GO
  asset ("like CS:GO" is a look reference only).

### Open questions (P12)

None. OQ-G1 to OQ-R6 in `goal.md` were answered by the human on 2026-11-29 ("accept all"). Two product-owner
readings are flagged to the human in the hand-off: OQ-C1 (the heading label under the minimap was already removed in
P9, so "stays" means no change) and OQ-D5 (F11.4's dropped-weapon ammo rule is unchanged).

### Change log (P12)

- 2026-11-29: F12.1 to F12.5 added from the human's requirements and the architect's code survey (relayed by the
  coordinator); the human approved the P12 goal with "accept all". F12.2 supersedes P9's "N/E/S/W on the rim"
  (`p9-minimap/description.txt` has a change note). F12.3 supersedes OQ-P1's spawn reserve of 24 (now 60) and
  changes one existing self-test (24 to 60), confirmed by the human.
- 2026-11-29: task split P12a to P12e approved in advance by the human ("just do, I only care about the final result",
  relayed by the coordinator). Task folders: `p12a-hud-colour-box/`, `p12b-minimap-no-rim-labels/`,
  `p12c-default-magazines/`, `p12d-m3-shotgun/`, `p12e-armoury-entity/`.
- 2026-11-29: F12.6 added (HUD corner panels, task `p12f-hud-corner-panels/`), a follow-up to F12.1 requested by the
  human; approved in advance ("just do, I only care about the final result", relayed by the main session). It
  replaces P12a's health and ammo read-out layout and the matching P12a self-test geometry checks (pre-approved).
- 2026-11-29: F12.7 added (AWP recoil and stance-based accuracy, task `p12g-awp-recoil-accuracy/`), a follow-up to
  F11.15 requested by the human; approved in advance ("just do, I only care about the final result", relayed by the
  main session). It supersedes F11.15's "CS recoil" and the AWP's CS-tier spread values, and changes the
  `tf_accuracy_selftest` TestAWP expectations (flagged to the human as a risk, pre-approved).
- 2026-11-29: F12.8 added (ammo panel icon, task `p12h-ammo-panel-icon/`), a follow-up to F12.6 requested by the
  human ("I don't want the text AMMO. Just display the icon of the ammo, that's enough."); approved in advance ("just
  do, I only care about the final result", relayed by the main session). It supersedes F12.6's "AMMO" text label
  and P12f's "no ammo icon" reading (P12f A3), and changes the P12f `tf_hud_selftest` checks that pin the label
  geometry (flagged to the human as a risk, pre-approved).
- 2026-11-29: F12.9 added (firing modes, task `p12i-firing-modes/`), requested by the human; approved in advance ("just
  do, I only care about the final result", relayed by the main session), then revised the same day by the human
  (also approved in advance): Bolt dropped (the AWP stays Semi), the modes are Semi and Full-Auto, every weapon's
  reload waits for the end of its shoot animation and an early R is queued (cancelled by any weapon change). It
  changes F12.4's M3 from hold-to-repeat to one shot per click (P12d design note R4) and every weapon's reload timing
  after a shot (F11.3, F11.9, F11.15, F12.4); flagged to the human as risks. Ordered after F12.7 and F12.8; expected
  tag tf-base-32.
- 2026-11-29: F12.10 added (HUD icons for HP and AC and screen-relative panel size, task `p12j-hud-icons-scale/`), a
  follow-up to F12.6 and F12.8 requested by the human; approved in advance ("just do, I only care about the final
  result", relayed by the main session). It supersedes F12.6's "AC" / "HP" text labels and "numbers smaller than
  P12a", and P12h A3 (native-size ammo icon, per-weapon row heights); it changes the P12f/P12h `tf_hud_selftest`
  exact-geometry checks (flagged to the human as risks, pre-approved). Ordered after F12.9; expected tag tf-base-33.
- 2026-11-29: F12.13 to F12.17 added (tasks `p12p-fire-mode-drop-and-armoury-default/`,
  `p12q-scoped-weapon-framework/`, `p12r-aug-a2/`, `p12s-ar-10/`). The architect drafted the four `description.txt`
  files without a product-owner pass; the human approved their scope on 2026-11-29 ("approve all", relayed by the
  main session) and the DRAFT markers were lifted with the content unchanged. IDs F12.11 and F12.12 are reserved for
  P12o (suggested in `p12o-famas-burst-mode/architecture-design.md`) and are not yet written up here.
- 2026-12-02: F12.18 added (radar background, border and ticks, task `p14s-radar-background-border/`), a follow-up to
  F9, F12.2 and F12.6 requested by the human; the architect drafted `description.txt` and the human approved all its
  proposed defaults ("accept suggestion"); the product-owner folded them in as decisions D1 to D7 and confirmed it.
  It supersedes P9's rim ticks, dark outline and light-blue rim line, and the radar's see-through background.
- 2026-12-02: F12.19 added (bomb-site letter centred in its circle, task `p14t-radar-bombsite-markers/`), a follow-up
  to F9, F12.2 and F12.18 requested by the human. The architect drafted `description.txt` with the height arrow
  removed from bomb sites; the human then changed scope ("So keep the arrow, just center the letter."), and the
  product-owner rewrote it to letter centring only (decisions D1 to D5) and confirmed it. The height arrow stays for
  every marker type.
- 2026-12-02: F12.20 added (lighter, thinner, semi-transparent radar ring, task
  `p14u-radar-border-lighter-gradient/`), a follow-up to F9, F12.18 and F12.19 requested by the human. The architect
  drafted `description.txt`; the human chose the mock-up (grey 200 -> 128, 45 % opacity, 25 % thinner), and the
  product-owner folded the choices in as decisions D1 to D7 and confirmed it. For the ring only it supersedes F12.18's
  "same grey as the HP/Ammo panels", "fully opaque" and "10 px at 1080 lines"; the HP/Ammo panels are unchanged.
- 2026-12-02: F12.20 ring width changed by the human after trying it live (7.5 px, then 3.6 px, then 4 px:
  "Looks good to me, merge code"): final rule 4.8 px at 1080 lines, scaled by screen height, rounded half up (4 px at 1600x900),
  minimum 2 px; shipped in hl PRs #121 and #122 (tf-base-105). D4 and criterion 3 of
  `p14u-radar-border-lighter-gradient/description.txt` carry dated change notes.

## P14 — Weapon selection without a menu

### F14.16 — No weapon selection HUD; number keys switch at once; hud_fastswitch removed (P14p)

Requested by the human on 2026-12-01; open questions Q1 to Q7 approved on 2026-12-02 ("approve all", relayed by the
coordinator); Q8 answered "a" on 2026-12-02 (see `goal.md`, P14p addition). Task description approved by the human on
2026-12-02 ("approve"). Full text in `p14p-no-weapon-selection-hud/description.txt`.
(IDs F14.1 to F14.14 are the suggested IDs in the P14a to P14n task folders; F14.15 is left for P14o, which has no
feature write-up.)

**User story.** As a player, I want a number key to put that slot's weapon in my hands in one press, and the mouse
wheel and the weapon menu to stay out of my way, so that changing weapon is fast and never opens a menu by accident.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given any situation, then the Half-Life slot/bucket weapon menu is never drawn.
- Given next/previous weapon (mouse wheel, or an old config's bind), when pressed, then no weapon changes or is
  previewed, no error is printed, and the player's binds are not rewritten.
- Given a slot holding a weapon that is not in hand, when its number key is pressed, then that weapon is deployed in one
  press: no menu, no confirm click, no switch sound, and the fire button is not swallowed.
- Given a slot holding several weapons, when its key is pressed repeatedly, then the weapons cycle in slot order and
  wrap; wrapping back to the weapon in hand does nothing.
- Given an empty slot, the slot's only weapon already in hand, a dead or observing player, a hidden weapon HUD, or a
  current weapon that refuses to be put away, then nothing happens (no menu, sound or error); the server enforces the
  last case too.
- Given a weapon with an empty magazine and no reserve, then its key still selects it.
- Given an open HUD text menu, then the number keys still go to the menu.
- Given Q (lastinv), then it still swaps to the previous weapon; the pick-up history still draws.
- Given single-player and a listen server with a second client (prediction on), then all of the above hold, with no
  `Host_Error`.
- Given the Controls menu and the default key layout, then "Previous weapon" / "Next weapon" are not listed and the mouse
  wheel, `[` and `]` are not bound to them by default; a player's existing binds are not rewritten (Q8).
- Given the finished build, then `hud_fastswitch` is not registered or read, and a search for "fastswitch" in
  `game/primext` and `content/` finds nothing.

**Edge cases.** Old config.cfg with `hud_fastswitch` and wheel binds (one accepted console line, Q7); a slot key pressed
while a switch is in progress, during a reload or during the last-shot animation; slot numbers beyond the last slot;
prediction off (cl_lw 0).

**Out of scope.** Any new selection UI; a mouse-wheel action (zoom or other); engine changes.

**Priority.** Must. Depends on P11d (weapon slots) and P12t (slot positions); independent of the NPC tasks.

**Open questions.** None (Q8 answered 2026-12-02: the Controls entries and default binds for next/previous weapon are
removed, as P13r did for the flashlight).

### Change log (P14)

- 2026-12-02: F14.16 added (task `p14p-no-weapon-selection-hud/`) from the human's requirement of 2026-12-01 and the
  architect's draft acceptance criteria; Q1 to Q7 approved by the human ("approve all"). Q8 raised by the product owner,
  pending.
- 2026-12-02: Q8 answered by the human ("I choose a"): "Previous weapon" / "Next weapon" leave the Controls menu and the
  default key layout; acceptance criterion added to F14.16.

## P14 — Player-model NPCs and the zombie (P14q, P14r)

Requested by the human on 2026-12-02; goal, decisions and the 19 answered questions in `goal.md`, "P14q addition". The
goal was approved on 2026-12-02 ("About the rest, I approve. Focus on coding, when everything finalize, I will
verify."), and the human waived the intermediate approval gates (feature list, task descriptions) for these features.
Full text in `p14q-npc-shared-base/description.txt` and `p14r-npc-player-zombie/description.txt`.

**Priority & sequencing.** Both Must. Build order: F14.17 (P14q) first, then F14.18 (P14r). P14r depends on P14q;
P14q depends on the delivered NPC tasks (P14b, P14c, P14d, P14f, P14g, P14h, P14n, P14o). Neither touches P14p.

### F14.17 — Shared NPC base: the non-gun NPC behaviour moves to CNpcBase, and a new Idle mission (P14q)

**User story.** As the team building NPC types, I want the behaviour every human-like NPC shares (abilities, waypoint
movement and grounding, missions, hearing) to live in the common NPC base, so that a new NPC type that is not a
gunman (the zombie) gets it without copying it, and the Black Ops keeps behaving exactly as before. As a mapper, I
want an Idle mission so an NPC can wait at its spot, look around and charge whoever it sees.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the code, then the ability mask, waypoint path following with its grounding while moving, the mission
  behaviour (goal with no enemy, leash) and the hearing rules are available to every `CNpcBase` type, in one copy;
  weapon, accuracy, ammunition, reloads and shooting obstacles stay with the gun-carrying human NPC (`CNpcHuman`).
- Given a Black Ops NPC with each existing mission (Hunt, Patrol, Defend and their combinations), when the before and
  after builds run the same scenarios on de_dust2_cz, then it behaves the same: paths, speeds, combat, corpse on the
  floor, drops; every existing self-test passes unchanged.
- Given an NPC with the new Idle mission, then it stays at its spawn spot and turns to look in a new random direction
  every 3 to 6 s; when it sees a player (or hears gunfire close by) it goes after him and fights; when it loses him it
  searches the last seen spot for a short time, then walks back to its spot and idles again.
- Given the mission keyvalue, spawner setting and test command, then "idle" is accepted by name and by its bit, shown
  in `tf_npc_info`, and saved in single-player; existing mission values keep their meaning.
- Given the test build and the real build, then the usual split holds (test commands, drawing and self-tests only in
  the test build); clean x64 builds of both kinds; a real-build smoke run.

**Edge cases.** Idle combined with other bits (each combination has one defined, tested behaviour, documented with the
P14f combination table; the idle spot is the Defend anchor when both are set); an Idle NPC spawned off the waypoints; an Idle NPC that cannot path back to its spot (it
idles where it is); saved and reloaded games with old mission values.

**Out of scope.** Any change to Black Ops behaviour beyond gaining the Idle mission; the zombie (F14.18).

**Open questions.** None.

### F14.18 — CBaseNpcPlayer and the zombie NPC (CBaseNpcPlayerZombie, npc_zombie) (P14r)

**User story.** As a player, I want zombies that look and move like players, find me through the map's waypoints and
attack me with their bare hands, so that I face a fast melee threat that plays differently from the gun-carrying
Black Ops. As a mapper, I place a zombie and choose its team, mission (Idle, Hunt, Patrol), health, patrol radius and
model. As the team, I want a player-model NPC base that later player-model NPC types reuse.

**Acceptance criteria** (full list in the task's `description.txt`)
- Given the code, then `CBaseNpcPlayer` derives from `CNpcBase` (not `CNpcHuman`) and `CBaseNpcPlayerZombie` derives
  from `CBaseNpcPlayer`; the map classname of the zombie is `npc_zombie`.
- Given a `CBaseNpcPlayer`, then it is drawn like a player: animated like a player model (legs follow the movement, the
  upper body holds its pose and aims up and down, attacks play on the upper body without stopping the legs); a weapon
  in its hand is drawn with that weapon's p_ model, uses the player animation set for that weapon class and shows the
  third-person muzzle flash; it carries at most one weapon and draws no back weapon.
- Given a zombie, then it holds no weapon, draws nothing in its hands, uses the model's knife pose and knife attack
  sequence, and drops nothing on death.
- Given a zombie, then it moves along the P14b waypoints at player speeds (run 250, walk 120 units/s) with walk, run,
  crouch-walk, jump, drop and swim, never uses ladders, and its body rests on the floor when it dies (flat ground,
  stairs, ledge edge, ramp; standing and crouched).
- Given a zombie in reach of an enemy, then it attacks with the primary (15 HP, reach 48 units, every 0.4 s) or, when
  the target is within 32 units and the secondary is ready, with a 1-in-3 chance, the secondary (65 HP, every 1.1 s);
  the damage is flat wherever it lands.
- Given teams, then a zombie's default team is -1; zombies never attack zombies; a zombie attacks every living player
  and every non-zombie NPC not on its team (team >= 0); the Black Ops shoot zombies.
- Given each mission, then Idle, Hunt (the default) and Patrol (P14f Defend around its spawn, 512 units, leash +128)
  behave as in `goal.md` Q13.
- Given a breakable blocking its path, then the zombie hits it with the primary attack until it breaks, or gives up
  and re-plans after the P14g time limit.
- Given the server, then a zombie is not a client: no player slot, not on the scoreboard, not in the player count or
  server browser, no join/leave message, no frag for killing it; it is never culled by the anti-wallhack.
- Given a map, then `npc_zombie` takes team, mission, health (default 100), patrol radius and model keyvalues (default
  model `models/npc/zombie/zombie.mdl`) and is in the FGD; the model and sounds reach a dev install only through
  `import-dev-assets.bat` and are never committed.
- Given the test build, then the test spawner can spawn zombies (count setting, default 0) and the `tf_npc_*` test
  commands work on them; self-tests and evidence as in the task description; single-player and a listen server with
  a second client; real-build smoke run; no Host_Error.

**Edge cases.** A zombie with no reachable player (Hunt roams); a zombie spawned off the waypoints or in water; a
target on a ladder or out of reach above it; a player killed mid-attack; two zombies on the same target; a zombie
killed mid-jump or mid-fall; a model override pointing at a missing file (falls back to the default model, one log
line); a map without waypoints (no zombie spawns from the test spawner, as for the Black Ops).

**Out of scope.** Zombie Plague modes (infection, rounds, special classes, knock-back, night vision); players playing
as the zombie; bots; a back weapon on `CBaseNpcPlayer`; a second `CBaseNpcPlayer` type; per-type model naming and a
`terror.mdl` fallback; ladders; engine changes.

**Open questions.** None.

### Change log (P14q, P14r)

- 2026-12-02: F14.17 (task `p14q-npc-shared-base/`) and F14.18 (task `p14r-npc-player-zombie/`) added from the human's
  requirement of 2026-12-02 and the approved `goal.md` P14q section (Q18, Q19 answered individually, Q1 to Q17 at
  the proposed defaults; intermediate approval gates waived by the human).

## P14 — AK-47, MAC-10 and the AUG A2 hold check (P14v, P14w, P14x)

Source: the human's requirement of 2026-12-02 and the approved `goal.md` section "P14v / P14w addition" (Q1 to Q13 answered
2026-12-02, all as recommended except Q8: the AK-47 drops 2 % per shot). The feature-list and task-description gates are waived
(as for P14q); the human verifies the finished work.

Architect notes from the human (verbatim: "tell architect that the mp7 will be held like tmp in Counter strike, mac10 is similar,
for now, mp7 is held like MP5. Check aug a2 too."):
1. The MP7 will eventually be held like the TMP in Counter-Strike (one-handed SMG hold); for now the MP7 stays held like the MP5
   (no MP7 change in this round).
2. The MAC-10 is held similarly (TMP-like, one-handed SMG hold).
3. Check the AUG A2's hold too (today "ak47" with the Rifle set; CS uses "carbine"): the architect checks it and reports / proposes.

Priority and order: F14.19 Must (P14v), F14.20 Must (P14w, after P14v: same registry, ammo, import and self-test files), F14.21
Should (P14x, independent, may run in parallel).

### F14.19 — AK-47 assault rifle (weapon_ak47, CS armoury item 4) and the 7.62x39mm ammo type (P14v)

**User story.** As a player I pick up an AK-47 from a CS map's AK-47 display (or with give) and fire it full-auto, accepting that it
loses accuracy faster than other rifles under sustained fire.

**Acceptance criteria.**
- Given `give ak47` / `give weapon_ak47` or armoury_entity item 4, then the player gets the AK-47 (HUD "AK-47") in the Primary slot
  (HUD slot 1, position 10) with 30 + 1 rounds (a chambered round) and the P12c default reserve of 7.62x39mm.
- Given the AK-47, then it uses the CS AK-47 values (30 rounds, base damage 36, 0.0955 s between shots, CS spread, recoil and range
  modifier) and fires Full-Auto only (no mode switch).
- Given the new ammo type 7.62x39mm, then its max carry is 180, a box (`ammo_762x39`) gives 30, and no other weapon uses it.
- Given sustained fire, then the AK-47 drops 2 % accuracy per shot (named override), min accuracy 70 %, stable time 1.5 s (1.2 s
  crouched), recovery paused while moving.
- Given the last round, then the P14i last-shot rule applies to whatever sequences the model has.
- Given a dev install, then `models/weapons/ak47/{v,p}_ak47.mdl` (no w_), `sound/weapons/ak47/ak47.wav` (the CS install's
  `ak47-1.wav`), the baked reload sounds from the CS install at their baked paths, and HUD sprites arrive only through
  `scripts\import-dev-assets.bat` (hash-pinned, all-or-nothing) and are never committed.
- Given third person, then the player holds it with the CS "ak47" hold and the Rifle set.
- Given `content/tactical-force/data/weapons/weapon_ak47.json`, then it has a backWeapon slot 0 row (screenshots: right side and
  behind-right, standing) and a ground row (screenshots: standing view and close side view), approved by the human.
- Given the FGD, then item 4 reads "weapon_ak47 (CS AK-47) [TF]" and the header lists item 4 among the kept items (CRLF kept).
- Given both build kinds, then clean x64 builds, self-tests pass, SP and listen-server runs are logged, a real-build smoke run passes,
  no Host_Error.

**Edge cases.** Picking up an AK-47 while holding another Primary (the P11d slot rule); a 7.62x39mm box picked up without an AK-47;
max carry reached; reload with a chambered round (30 + 1) and from empty (30); drop and pick up keeps the loaded count; a missing CS
sound file (the import fails as a whole, not half-done).

**Out of scope.** NPCs carrying it; Semi mode; the w_ model; buy menu.

### F14.20 — MAC-10 sub-machine gun (weapon_mac10, CS armoury item 3) (P14w)

**User story.** As a player I pick up a MAC-10 from a CS map's MAC-10 display (or with give) and spray it one-handed at close range.

**Acceptance criteria.**
- Given `give mac10` / `give weapon_mac10` or armoury_entity item 3, then the player gets the MAC-10 (HUD "MAC-10") in the Primary slot
  (HUD slot 1, position 11) with 30 rounds (no chambered round: open bolt) and the P12c default reserve of .45 ACP.
- Given the MAC-10, then it uses the CS MAC-10 values (30 rounds, base damage 29, 0.07 s between shots, CS spread, recoil and range
  modifier), Full-Auto only, and shares .45 ACP (max carry 100, box 12) with the HK USP.
- Given sustained fire, then the defaults apply (drop 1 %, min 70 %, stable 1.5 s / 1.2 s crouched; no SustainedFor row).
- Given the last round, then the P14i last-shot rule applies to whatever sequences the model has.
- Given a dev install, then `models/weapons/mac10/{v,p}_mac10.mdl` from the normal-sling 1_CSCZ folder (no w_, not the
  suppressor-stock variant), `sound/weapons/mac10/mac10.wav` (the pack's `mac10-1.wav`), the pack's other sounds at the paths the model
  asks for, and HUD sprites arrive only through `scripts\import-dev-assets.bat` and are never committed.
- Given third person, then the player holds it with the CS one-handed TMP / MAC-10 hold (the architect reports if the player model
  lacks it); the MP7's hold does not change.
- Given `content/tactical-force/data/weapons/weapon_mac10.json`, then it has a backWeapon slot 0 row and a ground row, hand-tuned on
  screenshots and approved by the human.
- Given the FGD, then item 3 reads "weapon_mac10 (CS MAC-10) [TF]" and the header lists item 3 among the kept items (CRLF kept).
- Given both build kinds, then clean x64 builds, self-tests pass, SP and listen-server runs logged, real-build smoke run, no Host_Error.

**Edge cases.** Carrying a USP and a MAC-10 (both draw on one .45 ACP reserve; reloading one leaves the other's magazine alone);
reload from empty and from a partial magazine (no +1); the P11d slot rule; a missing pack sound (the import fails as a whole).

**Out of scope.** NPCs carrying it; the suppressor-stock variant; Semi mode; the w_ model; any MP7 change.

### F14.21 — AUG A2 third-person hold check (P14x)

**User story.** As the human I want to know whether the AUG A2 is held right in third person, compared with Counter-Strike, before
deciding whether to change it.

**Acceptance criteria.**
- Given the AUG A2 today ("ak47" hold, Rifle set) and the CS hold ("carbine"), then the architect shows both on screenshots (third
  person, standing and crouched, idle and firing) and proposes keep or change, with the reason.
- Given the proposal, then nothing in the game changes until the human approves; if the human approves a change, it is made in this
  task with a real-build smoke run and screenshots of the result.

**Edge cases.** The scoped stance (the AUG's scoped hold) checked as well; the back-weapon drawing unaffected.

**Out of scope.** Any other weapon's hold (the MP7 stays as the MP5).

### Change log (P14v, P14w, P14x)

- 2026-12-02: F14.19 (task `p14v-ak47/`), F14.20 (task `p14w-mac10/`) and F14.21 (task `p14x-aug-a2-hold-check/`) added from the
  human's requirement of 2026-12-02 and the approved `goal.md` section "P14v / P14w addition".

## P14 — XM1014 back-weapon re-tune (P14y)

Source: the P14v report (adding `xm1014` to the TestBackPenetration code list failed: crouch-walk torso -3.07, jump torso -1.60 and
head 7.10, limit -1.0) and the human's yes of 2026-12-02 to a separate task; `goal.md` section "P14y addition". The feature-list and
task-description gates are waived (as for P14q); the human verifies the finished work.

Priority and order: F14.22 Should (P14y). Depends on P14v (which left `xm1014` out of the test list); independent of P14w and P14x.

### F14.22 — XM1014 back-weapon re-tune (P14y)

**User story.** As a player I see the XM1014 on another player's back (or my own in third person) resting on the body, never sinking
into it, whether the player stands, crouch-walks or jumps.

**Acceptance criteria.**
- Given the re-tuned `backWeapon` slot 0 row in `content/tactical-force/data/weapons/weapon_xm1014.json`, then screenshots (right side
  and behind-right, standing) show it side by side with the old row and with the M3 as a reference, and the human approves it.
- Given `xm1014` in the TestBackPenetration Primary-weapon code list, then the test passes in every pose it checks (crouch-walk and
  jump included), within the existing limit (-1.0).
- Given both build kinds, then clean x64 builds, every self-test passes (TestBackWeapon, TestBackPenetration, TestWeaponDataFiles
  included), and a real-build smoke run passes with no Host_Error.

**Edge cases.** The fix for crouch-walk and jump must not make the standing look worse (judged on the screenshots); the row is tuned
with the dev tools, not by loosening the test.

**Out of scope.** Any other weapon's row or behaviour; the XM1014's ground row; the back-weapon drawing code; the test's limit.

### Change log (P14y)

- 2026-12-02: F14.22 (task `p14y-xm1014-back-retune/`) added from the P14v report and the approved `goal.md` section "P14y addition".


## P15 — Bomb defuse game mode (P15a to P15i, P15l, P15m)

Source: the human's request of 2026-12-03, sent straight to the architect (no product-owner pass; as for P13a, each task's
`description.txt` was written by the architect and restates only the human's words), and the human's answers of 2026-12-03 relayed by the
coordinator (all proposals approved except: Q-D1 p_c4 with its ground row; Q-F1 rounds in multiplayer only, a recorded exception to the
SP/MP parity rule, a single-player `de_` map runs the classic rules; Q-F2 the human's TFM values chosen by the main session, human may
override; Q-F4 no defuse kit; Q-F6 no voices, a mission-result image instead) plus a new requirement (the bomb on the radar per team).

Order: P15a (independent) ; P15b -> P15c -> P15d -> P15e -> { P15f -> { P15g, P15h } ; P15i }.

| Feature | Task folder | What | Depends on | Status |
|---|---|---|---|---|
| F15.1 | `p15a-npc-no-player-spawn-points/` | No NPC is placed on `info_player_start` / `info_player_deathmatch` (the automatic test spawner, in both builds, goes); Black Ops only through the test-build command `tf_dev_npc_spawn` (alias `tf_npc_spawn`); `TestSpawnRule` deleted. | — | merged |
| F15.2 | `p15b-game-mode-selection/` | Server cvar `tf_mode` (undefined by default), rules picked from the map prefix (`de_` = bomb defuse); a single-player `de_` map uses the classic rules with a log line; mode strategy; `TFMode` message; outside bomb defuse every bomb-site entity (`func_bomb_target`, `info_bomb_target`, map `weapon_c4`) is removed at map start and the radar draws no bomb site. | — | merged |
| F15.3 | `p15c-teams-scoreboard-player-models/` | Teams Special Force (CS CT, `sas.mdl`, `info_player_start`) and Rebel (CS T, `terror.mdl`, `info_player_deathmatch`); Tab team scoreboard; auto-assign + `jointeam`; friendly fire off; back weapon on `sas.mdl`. | P15b | merged |
| F15.4 | `p15d-c4-weapon/` | `weapon_c4` (HUD slot 5, id 32 after widening `m_iId` to 6 bits), assets, ground row (also used by the planted bomb), FGD note, carrier backpack, drop / pick-up, unnamed map C4 = pick-up. | P15c | merged |
| F15.5 | `p15e-bomb-plant-defuse/` | Bomb sites, planting (3 s), the planted bomb (timer 45 s, beeps, blink), defusing (10 s, no kit), the explosion (500 / 1750 u); the rule "who may know where the bomb is" for entity culling, sounds and blink. | P15d | merged |
| F15.6 | `p15f-bomb-defuse-rounds/` | Multiplayer rounds: freeze 0 s, round 2.5 min, 9 rounds, CS win conditions, team wins, restart, C4 to a random Rebel, no money. | P15e | merged |
| F15.7 | `p15g-bomb-planted-notification/` | `gfx/icons/bomb_notification.tga` at the top centre while a bomb is planted, per the `TFM_BombNotification` plugin. | P15e, P15f | merged |
| F15.8 | `p15h-mission-result-message/` | `gfx/icons/missions/mission_success` / `mission_failed` for the winning / losing team at round end, 5 s, per `TFM_MissionMessage.sma`; no voices. | P15f | merged |
| F15.9 | `p15i-bomb-radar-visibility/` | The bomb on the radar (P9 / P14u `tf_radar` + `hud_minimap`): Rebels always; Special Force only while one of them sees it; carried / dropped / planted. | P15e | merged |
| F15.12 | `p15l-round-hud-and-map-reset/` | Round-end text removed (mission image only, draw keeps "Round draw"); round time in an HP/AMMO-style frame as `mm:ss`; the bomb icon beside it and the frame showing the bomb time while planted; CS-style map reset at round restart (multiplayer bomb defuse). | P15f, P15g, P15h | merged |
| F15.13 | `p15m-bomb-circle-clock-icon/` | Bomb icon 25 % smaller, centred in a circle; clock icon in the round-time frame; frame and circle in the HP/AMMO gradient. | P15l | merged |

### Change log (P15)

- 2026-12-03: F15.1 to F15.7 (tasks `p15a-...` to `p15g-...`) added by the architect from the human's bomb defuse request.
- 2026-12-03: the human's answers applied to P15a-P15g; F15.8 (`p15h-mission-result-message/`, from the Q-F6 answer) and F15.9
  (`p15i-bomb-radar-visibility/`, new requirement) added.
- 2026-12-03: F15.2 (P15b) gains the human's requirement "no bomb sites outside bomb defuse" (entities removed at map start, radar badges
  hidden on the client).
- 2026-12-03: F15.1 to F15.9 implemented and merged (fork tags tf-base-113 to tf-base-121).
- 2026-12-03: F15.12 (P15l, merged as P15j, tf-base-122) and F15.13 (P15m, merged as P15k, tf-base-123) added from the human's review of the final screenshots; renumbered because P15j / P15k also name the weapon fixes (F15.10, F15.11).

## P15j / P15k — weapon behaviour fixes (AK-47, MAC-10, empty weapons)

Source: the human's four weapon-behaviour reports of 2026-12-03, sent straight to the architect (no product-owner pass; as for P13a and P15a,
each task's `description.txt` was written by the architect and restates only the human's words). Independent of the P15a-P15i bomb-defuse tasks.
Two tasks, not four: requests 1 and 2 change the same two weapon headers, registry rows and self-tests (P15j); requests 3 and 4 are the same
branch of the shared weapon base and the same owner hook (P15k). Order: P15j, then P15k (they share two files; no logical dependency).

| Feature | Task folder | What | Depends on | Status |
|---|---|---|---|---|
| F15.10 | `p15j-ak47-mac10-chamber-and-semi/` | MAC-10 chambered round (30 + 1 after a reload with a round left, 30 from empty); AK-47 and MAC-10 support Semi and Full-Auto (born in Full-Auto), switched with T as the FAMAS / AUG / MP7 / P90. | — | BLOCKED: existing self-test changes await the human (Q-J1) |
| F15.11 | `p15k-empty-weapon-manual-reload/` | A player's empty weapon is never switched away and never reloaded by itself (SP and MP, another weapon carried or not); R reloads as today; NPCs unchanged; a policy hook (`CBasePlayer::EmptyWeaponPolicy`) gives future bots the automatic switch and reload. | — (land after P15j) | BLOCKED: existing self-test changes await the human (Q-K1) |

### F15.10 — AK-47 and MAC-10: chambered round on the MAC-10, Semi and Full-Auto on both (P15j)

**User story.** As a player I reload a partly fired MAC-10 to 31 like my other guns, and I can put the AK-47 or the MAC-10 on Semi to tap
single shots.

**Acceptance criteria.**
- Given a MAC-10 with 1 to 30 rounds loaded and reserve ammo, when I reload, then it holds 31 (30 + the chambered round), limited by the reserve;
  from empty it holds 30; a new MAC-10 has 30 (as every chambered weapon).
- Given an AK-47 or a MAC-10, when I press T while idle, then it cycles Full-Auto -> Semi -> Full-Auto with the select-fire sound and the HUD
  bullets (1 = Semi, 2 = Full-Auto); a new weapon and an armoury weapon start in Full-Auto.
- Given Semi, when I hold Fire, then exactly one round fires per click; the cycle time stays the minimum between clicks.
- Given sustained fire in either mode, then every round is one drop (AK-47 2 %, MAC-10 1 %), floor 70 %, recovery 1.5 s (1.2 s crouched) only
  standing still and 0.3 s after the last shot; Semi and Full-Auto share one cone.
- Given a drop and pick-up, a save and load, or a second client in multiplayer, then the mode and the 31-round clip carry over and agree.
- Given both build kinds, then clean x64 builds, self-tests pass, SP and listen-server runs logged, real-build smoke, no Host_Error.

**Edge cases.** T while firing, reloading or in the deploy delay (refused); Semi on an empty clip (one dry click per press); MAC-10 reload at 30
(loads 1); a MAC-10 and a USP sharing the .45 ACP reserve.

**Out of scope.** A Burst mode; a Semi-only cone or cycle; NPC use of either weapon; any other weapon.

### F15.11 — Empty weapon: no automatic switch, no automatic reload for players (P15k)

**User story.** As a player, when my weapon runs dry it stays in my hand until I switch or reload it myself.

**Acceptance criteria.**
- Given a player holding an empty weapon with no reserve while carrying another weapon (e.g. USP empty, AK-47 carried), then the weapon stays in
  hand, in single-player and in multiplayer.
- Given a player holding an empty weapon with reserve ammo, then it is not reloaded until the player presses Reload; Reload then works as today
  (queued while the last-shot animation plays).
- Given a scoped weapon fired empty while zoomed with reserve ammo, then the zoom comes back after the bolt and Reload drops it.
- Given an NPC, then it keeps reloading by itself; given a future bot (a fake client or a `CBasePlayer` subclass), then `EmptyWeaponPolicy()` gives
  it the automatic switch and reload (shown in the test build with an owner override).
- Given a drop of the weapon in hand, then the next weapon is still selected (P14z unchanged).
- Given both build kinds, then clean x64 builds, self-tests pass, SP and listen-server runs logged on both clients, real-build smoke, no Host_Error.

**Edge cases.** The only weapon empty; the primary empty with a secondary carried and the reverse; the M3 shell reload; Fire held on empty
(dry clicks only).

**Out of scope.** A "press R" HUD hint; bots themselves; NPC reload rules; the drop / give / pick-up switching rules.

### Change log (P15j, P15k)

- 2026-12-03: F15.10 (task `p15j-ak47-mac10-chamber-and-semi/`) and F15.11 (task `p15k-empty-weapon-manual-reload/`) added by the architect from
  the human's four weapon-behaviour requests.

## P15p — Weapon animation set and right-handed models, HK USP first

Source: the human's requests of 2026-12-03 (product-owner pass; goal approved 2026-12-03): `p15p-weapon-animation-set/goal.md`. The human
re-authors the weapon models right-handed with one set of 11 view-model animations and two p_ model poses, and moves the weapons over one at a
time ("Just focus on hk usp first"). One task folder: both features change the same weapon base and the same USP files, and share one
"empty" rule and one model import. Build order inside the task: F15.14 first (it defines "empty" and imports the models), then F15.15; the
architect may phase them as P15o did.

| Feature | Task folder | What | Depends on | Status |
|---|---|---|---|---|
| F15.14 | `p15p-weapon-animation-set/` | No view model mirrored any more; the shared 11-animation set in the weapon base (by name, empty variants, draw_initial with a drawn-before flag, holster before a switch, timings from the model incl. reload); the HK USP moved onto it with its new models imported from the skins folder; every other weapon unchanged apart from the mirror. | P14i, P15k (merged) | READY for the architect |
| F15.15 | `p15p-weapon-animation-set/` | The p_ model shows `idle_empty` when the weapon is empty and `idle` otherwise, in a player's hand (third person) and on the ground; sequence 0 when the model has no idle_empty. | F15.14 | READY for the architect |

### F15.14 — Weapon animation set in first person; right-handed view models; HK USP first (P15p)

**User story.** As a player, I see my USP held in the right hand and animated for its real state: a first draw that chambers it, an
empty slide on the last shot and while empty, an empty reload, and a holster before I switch to another weapon.

**Acceptance criteria.**
- Given any weapon in hand, when it is drawn in first person, then its view model is shown as authored (not mirrored); the 15 weapons without a
  new model look left-handed (accepted by the human, Q11).
- Given a newly created USP (`give`, armoury, map-placed, a new loadout weapon), when it is first drawn, then `draw_initial` plays; every
  later draw plays `draw` (or `draw_empty` when empty), also after the USP is dropped and picked up by the same or another player; an empty
  USP at its first draw plays `draw_empty`.
- Given the USP with rounds, then it idles with `idle`, fires with `shoot` (one animation, no random pick), reloads with `reload`.
- Given the USP firing its last round, then `shoot_empty` plays and is followed by `idle_empty` (no held last frame); while empty, draw,
  reload and holster use `draw_empty`, `reload_empty`, `holster_empty`. "Empty" = magazine 0 and no chambered round; reserve ammo does not
  matter. The empty USP stays in hand until the player reloads (P15k).
- Given a reload, then its length (when rounds are restored and the weapon can fire again) is the length of the `reload` / `reload_empty`
  animation in the model; today's reload time when the animation is missing.
- Given the player selects another weapon while holding the USP, then `holster` (`holster_empty` when empty) plays to its end and only then
  does the next weapon draw; the wait before the drawn weapon can fire is its draw animation's length.
- Given a switch away from any weapon not yet migrated, then the switch is instant, as today.
- Given a holster in progress, then fire, reload and zoom are refused; a second switch request replaces the target (last request wins);
  selecting the USP again cancels the switch and plays `draw`; a reload in progress when the holster starts is cancelled (as today).
- Given a drop (G), death, a round reset or a `give` replacing the weapon in hand, then there is no holster; with nothing in hand, a picked-up
  or given weapon draws at once.
- Given the same actions in single-player and in multiplayer (listen server with a second client, and a bot switching weapons), then the
  animations, waits and outcomes are identical, including a switch while another weapon is carried; the predicting client and the server
  agree (no animation restart or snap on the owner's screen).
- Given a migrated weapon's model lacking one of the 11, then it falls back (idle_empty -> idle, draw_initial -> draw, draw_empty -> draw,
  shoot_empty -> shoot, reload_empty -> reload, holster_empty -> holster, no holster -> instant switch) and a test-build self-test names the
  weapon and the missing animations; with the USP's new model it reports none.
- Given `scripts\import-dev-assets.bat` run with the skins folder present (default `D:\big-projects\tactical-force\skins`), then
  `build_hk-usp/v_hk-usp.mdl` and `p_hk-usp.mdl` replace the USP's models in the install (nothing else from that folder; never `.bak`, `raw/`,
  `output/`); running it again picks up an updated model; adding a later weapon is one line; nothing is committed.
- Given the new USP model, then shell ejection, the first-person muzzle flash and the tracer start look right on screenshots (shell out to the
  right, flash and tracer at the barrel tip); no other weapon is re-tuned.
- Given an NPC with a weapon, then nothing changes (no holster wait).
- Given both build kinds, then clean x64 builds, self-tests pass (the mirror self-test replaced by its opposite), SP and MP evidence runs,
  real-build smoke run, no Host_Error. The project rules "view model always mirrored" and "v_ models use Counter-Strike handedness" are
  replaced by "v_ models are right-handed, drawn as is".

**Edge cases.** Switch requested during a draw; the switch key pressed several times during a holster; fire held through a holster; the USP
emptied during a burst of clicks then switched (holster_empty); a reload begun then switched; picking up an empty USP; the USP the only weapon
(no switch target); save and load in single-player while the USP is mid-holster or not yet drawn; a USP model without the skins folder
installed (old model: falls back, no crash).

**Out of scope.** Any other weapon's animation set (one follow-up task per weapon); shotgun reload rules, the C4, the dev primary, AK-47
prefixed names and aim-down-sights, the SG 552; re-tuning other weapons' shells or muzzle flash; a left-hand option; NPC weapon handling.

### F15.15 — The weapon's p_ model shows its empty pose in hand and on the ground (P15p)

**User story.** As a player, I can tell an empty USP from a loaded one when another player holds it or when it lies on the ground.

**Acceptance criteria.**
- Given a player holding the USP, when another player (or the holder in third person) looks at it, then the p_ model shows `idle_empty` while
  the USP is empty (the F15.14 definition) and `idle` otherwise; it changes on the last shot and on a completed reload.
- Given a USP lying on the ground (dropped, in a weaponbox, an armoury item), then it shows `idle_empty` when empty and `idle` otherwise, and
  keeps that pose when picked up and dropped again.
- Given a p_ model without `idle_empty` (every weapon not migrated), then it shows sequence 0, as today.
- Given a Primary-slot weapon on a player's back, then the same rule applies (the USP itself is a pistol and is never on the back).
- Given single-player and multiplayer (a second client and a bot holding or dropping a USP), then every client sees the same pose.
- Given an NPC holding a USP, then it keeps sequence 0 (NPCs unchanged).
- Given the USP's ground row, then the empty pose lies on the ground correctly too (screenshots: standing view and close side view).
- Given both build kinds, then self-tests cover the pose choice; SP and MP evidence screenshots of a loaded and an empty USP, held and on the
  ground; real-build smoke run.

**Edge cases.** A USP emptied then dropped at once; a dropped USP picked up and reloaded by another player; a USP with reserve ammo but an
empty magazine (empty pose); entities culled by the anti-wallhack rule coming back into view (correct pose on reappearing).

**Out of scope.** p_ models of other weapons (they gain the pose when they migrate); a firing or reloading animation on the p_ model.

### Change log (P15p)

- 2026-12-03: F15.14 and F15.15 (task `p15p-weapon-animation-set/`) added by the product owner from the human's requests; goal approved the
  same day.
- 2026-12-04: F15.14 revised by the human ("the state of draw must be preserved in the dropped weapon"): the drawn-before flag belongs to the
  weapon instance, is false only for a newly created weapon and survives drop and pick-up; `draw_initial` is no longer replayed on pick-up.
