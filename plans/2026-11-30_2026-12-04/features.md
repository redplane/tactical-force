# Features — sprint 2026-11-30 to 2026-12-04

P9 (circular HUD minimap) is in this sprint too; its scope lives in `p9-minimap/description.txt`.
This file adds P10. Goal and decisions: `goal.md` (approved 2026-11-28, OQ1-OQ9 resolved).

## P10 — Dynamic crosshair with a real accuracy model

Terms used below:
- **Bullet weapons:** Glock (primary and secondary fire), .357 Python, MP5 (bullets), Shotgun
  (primary and secondary fire).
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

**Acceptance criteria**
- Given a bullet weapon, when I fire a first shot standing still on the ground, then it lands within
  that weapon's CS-profile resting spread.
- Given a bullet weapon, when I fire while running, then the shot group is wider than at rest.
  Walking speed falls between resting and running. For the MP5, compare the shots after the first:
  the CS MP5 first shot has zero spread in every state.
- Given a bullet weapon, when I fire while airborne (jumping or falling), then the shot group is wider
  than when running. Same MP5 rule.
- Given a bullet weapon, when I fire while crouched and still, then the shot group is tighter than
  standing still. Same MP5 rule.
- Given a bullet weapon, when I hold fire at Half-Life's fire rate, then the spread widens per CS's
  real-time formula, up to the CS-profile maximum. The Glock secondary maxes out after about 9 shots
  and the MP5 from the 10th shot. The Glock primary widens slightly and does not max out within one
  magazine. The Python does not widen, because its CS recovery (0.4 s) is shorter than its 0.75 s
  cycle. The Shotgun does not widen.
- Given I stop firing, when the CS-profile recovery time has passed, then the next shot is back to
  resting spread. Recovery after a partial burst is partial. For the Python this can only be seen if
  it is fired again within 0.4 s of a shot.
- Given each bullet weapon, then its resting spread, widening per shot, maximum and recovery match its
  CS profile. The architect's design documents the values and where they came from. The Shotgun has
  no widening, maximum or recovery, as with the CS M3.
- Given the MP5 and the Shotgun, then the moving, crouch and (Shotgun only) airborne factors are
  Tactical Force extensions taken from CS's crosshair factors. CS 1.6 has no such spread terms for the
  MP5 Navy or the M3. The values are in P10a's description.txt.
- Given the Glock secondary (CS Glock-18 burst values), then a TF extension makes its walking/running
  spread at least its standing spread x1.5 (walking blended by speed). The order is crouched < standing
  < walking < running < airborne. CS 1.6 burst values alone would make standing wider than moving.
  (Human, 2026-11-28: "for glock, moving has less accuracy than standing and couching".)
- Given the Glock, then secondary (rapid) fire is less accurate than primary fire.
- Given the Shotgun, then the pellet pattern widens and tightens with the same movement, crouch and
  air rules. Primary and secondary fire keep their relative difference. Holding fire does not widen it.
- Given single-player and multiplayer, then the same weapon in the same state has the same spread (OQ5).
- Given multiplayer with client-side weapon prediction on, then the impact marks the player sees
  match where the server put the shots. A shot-group test gives the same result with prediction on and
  off.
- Given a tester, then they can read the current spread in-game, so shot-group results can be checked
  against the expected value.
- Given any weapon, then the camera view punch is unchanged from today. No CS view kick is added (OQ6).
- Given the other weapons, then their behaviour and accuracy are unchanged.
- Given a future bullet weapon (for example a Colt M1911 or M4A1), when it is added, then it needs only
  one accuracy profile of an existing archetype (pistol, rifle/SMG, or fixed cone), one registry row,
  and the standard spread call in its fire code. It needs no change to the model, networking,
  prediction, the spread readout or the crosshair. A documented M1911/M4A1 example is in the README
  "Accuracy" section. (Human, 2026-11-28: "make sure these type of weapons could be re-used in future
  when I want to add more weapons.")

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
- Python zoom (multiplayer): zooming does not change spread. Assumption: this matches today's
  behaviour and is not a request.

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
- Given an "other weapon", then the crosshair widens with movement and air and tightens when crouched,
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
- Given I zoom (crossbow scope, Python zoom), then the stock zoom crosshair or overlay shows instead,
  and the new crosshair comes back when I unzoom (decision 3).
- Given the HUD is hidden (by the player's `hud_draw 0` or by the game), or I have no suit or no weapon
  (start of single-player), then it is hidden.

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
