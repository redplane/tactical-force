# Goal: P15p — Weapon animation set and right-handed view models, starting with the HK USP

Status: **APPROVED by the human on 2026-12-03.** Open questions: **18 of 18 resolved** (2026-12-03), plus the p_ model
addition (defaults applied, see below). Feature list: `../features.md` F15.14, F15.15. Task: this folder (`description.txt`).

Requested by the human on 2026-12-03 (verbatim):

> "Now, I'm updating model to right-handed, so no need to flip the model, display the model as it is.
> For weapons, from now on they will have these animations:
> idle, idle_empty, draw, draw_initial, draw_empty, shoot, shoot_empty, reload, reload_empty, holster, holster_empty
> When weapon has no bullet, use the empty animation. When other weapon is switched, play the holster animation before switching to the new weapon.
> About draw initial, in the weapon (create the property in base class for gun which is for storing the state whether weapon has been drawn before or not). If this is the first time weapon is given to player, play draw initial animation. For the last shot of weapon, play shoot empty animation"

Addition from the human, 2026-12-03 (verbatim):

> "In addition, new models are located at: D:\big-projects\tactical-force\skins, make sure they are copied to models folder"

Scope answer from the human, 2026-12-03 (verbatim):

> "Just focus on hk usp first, we will add weapon one by one"

Approval and addition from the human, 2026-12-03 (verbatim):

> "Approve. In addition, p_ model has idle and idle_empty. Depends on weapon ammo, p_ weapon on player's hand and on the ground, the correct animation must be used"

## Goal

The human is re-authoring the weapon models right-handed with one common set of 11 animations, and will move the weapons over one
at a time. This task builds the shared rules once, in the weapon base class, moves the **HK USP** onto them, and stops mirroring
every view model:

- no view model is mirrored any more; every v_ model is drawn as it is (right-handed);
- the USP's new model (from the skins folder) is copied into the install;
- the empty state is visible: idle, draw, reload and holster have an `_empty` variant used when the weapon has no round;
- the last shot plays `shoot_empty`;
- switching away from the USP plays `holster` (or `holster_empty`) first, then the next weapon draws;
- the first draw after a player gets the USP plays `draw_initial`; the "drawn before" flag lives in the shared gun base class;
- the USP's p_ model (the weapon seen in a player's hand in third person and lying on the ground) shows `idle_empty` when the weapon
  is empty and `idle` otherwise.

Each later weapon then becomes a small follow-up task: its new model, its copy line, its tuning.

## Scope & assumptions

In scope: the shared machinery in the weapon base class (animations found by name, the empty variants, the drawn-before flag, the
holster before a switch); removing the view-model mirror for every weapon; the HK USP moved onto the machinery with its new v_ and
p_ models; the import of the USP models from the skins folder. Same behaviour in single-player and multiplayer (SP/MP parity
rule), on the predicting client and the server alike, test build and real game.

Every other weapon (AK-47, AR-10, AUG A2, AWP, C4, Colt Python, Dragunov, FAMAS G2, Glock 17, M3, MAC-10, MP7, P90, XM1014, the dev
primary) keeps its model, animations, timings and instant switch-away **exactly as today**, except that it is no longer mirrored:
**accepted trade-off (Q11):** these weapons look left-handed in first person until their right-handed models replace them.

New models (found in the skins folder on 2026-12-03; the folder is read-only for us, the human owns it): `build_<code>/v_<code>.mdl`
and `p_<code>.mdl` exist for AK-47, Colt Python, Glock 17, HK USP and SG 552; only `build_hk-usp` is used in this task. The HK USP
model has all 11 animations with the exact names. The other files there (`.bak`, `raw/`, `output/`) are working files.

Assumptions: the USP models reach a dev install the way every third-party asset does, through `scripts/import-dev-assets.bat` into
the install's USP model folder; never committed to git. Agents import into their own worktree install, never the human's. NPC
weapons are unchanged. Engine untouched.

Out of scope: moving any weapon other than the HK USP onto the animation set (follow-up tasks, one per weapon); re-tuning shells,
muzzle flash or tracer start of any weapon other than the USP; new weapons (SG 552); new sounds; changing fire rates or damage; a
left-hand option.

## Constraints

- Rules replaced: "View model always mirrored" (P11g) and the asset rule "v_ models must use Counter-Strike handedness" become
  **"v_ models are right-handed and drawn as is"** (TACTICAL_FORCE.md, CLAUDE.md and the agents' wiring blocks follow). P14i "after
  the last shot hold the last frame, no idle" gives way to `idle_empty` for a model that has it.
- Rules kept: P15k (an empty weapon stays in hand until the player reloads), P12i (animation lengths read from the model), SP/MP
  parity, test build vs real game, sustained-fire accuracy, anti-wallhack, bots MP-only.

## Open questions (all resolved 2026-12-03)

- [x] **Q1. Missing sequences.** The shared rule falls back when a model lacks one: idle_empty -> idle, draw_initial -> draw,
  draw_empty -> draw, shoot_empty -> shoot, reload_empty -> reload, holster_empty -> holster, holster missing -> switch at once; a
  test-build self-test reports every migrated weapon whose model lacks one of the 11.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q2. Sequences found by name.** A migrated weapon finds its 11 animations by name in its v_ model (case-insensitive), not by an
  index list; weapons not migrated keep their index lists.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q3. One shoot animation.** A migrated weapon plays only `shoot` (no random shoot1 / shoot2 / shoot3).
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q4. Shotgun reloads (M3, XM1014).** *Deferred* (scope answer 2026-12-03: USP first): decided when the shotguns migrate.
- [x] **Q5. "Empty".** The magazine is at 0 (reserve ammo does not matter); for a weapon with a chambered round, also no round
  chambered. `reload_empty` plays when the reload starts from empty.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q6. Idle after the last shot.** After `shoot_empty` the USP plays `idle_empty` (replaces P14i's held last frame); a model
  without idle_empty keeps holding the last frame.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q7. Timing from the model.** The holster wait and the draw wait (before the weapon can fire) come from the animation lengths,
  as shot lengths do (P12i).
  **Answer (human, 2026-12-03): "From the animation":** the reload time also comes from the length of `reload` / `reload_empty`
  (the USP's reload time may change); today's reload time is the fallback when the animation is missing.
- [x] **Q8. "First time given" (draw_initial).** The flag is per weapon and is cleared whenever a player gets it (spawn or round
  loadout, `give`, armoury, picking up a dropped weapon, even the same player picking it up again); the first draw after that plays
  `draw_initial` and sets the flag. If that weapon is empty at that draw, `draw_empty` plays instead.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
  **Revised by the human, 2026-12-04 (verbatim):** "As I inspect, the state of draw must be preserved in the dropped weapon, that means if the weapon already played draw initial and it is dropped, when it is picked up again, do not play draw initial".
  So the flag belongs to the weapon instance: it is false only for a newly created weapon (`give`, armoury, map-placed, a new
  loadout weapon) and survives drop and pick-up, by the same player or anyone else. The text above is superseded where it differs.
- [x] **Q9. Holster cases.** (a) switching away from a weapon without a holster animation (every weapon not migrated) is instant as
  today; switching away from the USP plays `holster` / `holster_empty` first; (b) drop (G), death, round reset, a `give` that
  replaces the weapon in hand: no holster; (c) nothing in hand: the new weapon draws at once; (d) another switch request during the
  holster: the last request wins; selecting the USP again cancels the switch and it plays `draw`; (e) no firing, reloading or zoom
  during the holster; a reload in progress is cancelled (as today); (f) bots follow the same rule; identical in SP and MP, tested
  both with another weapon carried.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q10. C4 and the dev primary.** *Deferred* (scope answer 2026-12-03): unchanged in this task (except the mirror, Q11).
- [x] **Q11. Mirror.** Per-weapon "right-handed model" property, or remove the mirror for every weapon now?
  **Answer (human, 2026-12-03): "Remove for all now".** No weapon is mirrored. The 15 weapons without a new model look left-handed
  until their models are replaced (trade-off accepted by the human). The P11g rule and the "v_ models use Counter-Strike
  handedness" asset rule are replaced by "v_ models are right-handed, drawn as is". Shells, muzzle flash and tracer start are
  re-tuned for the USP only.
- [x] **Q12. USP shells, muzzle flash, tracer start.** Re-check on screenshots with the new right-handed model (shell to the right,
  muzzle at the barrel tip, tracer from the muzzle) and re-tune by eye.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q13. NPCs.** NPC weapon handling unchanged (no holster delay for NPCs).
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q14. Copying the new models.** The import script gets one setting for the skins folder (default
  `D:\big-projects\tactical-force\skins`) and copies only `build_hk-usp/v_hk-usp.mdl` and `p_hk-usp.mdl` into the USP's model folder
  (replacing the old download's USP models), built so that adding a later weapon is one line; never `.bak`, `raw/`, `output/`;
  running it again picks up an updated model.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.
- [x] **Q15. AK-47 prefixed animation names.** *Deferred* (scope answer 2026-12-03): decided when the AK-47 migrates.
- [x] **Q16. SG 552.** *Deferred* (scope answer 2026-12-03): not a weapon today; a later task.
- [x] **Q17. AK-47 aim-down-sights animations.** *Deferred* (scope answer 2026-12-03): a later feature.
- [x] **Q18. USP p_ model in the world.** The USP is a pistol, so no back-weapon row. Check its ground pose on screenshots (standing
  view and close side view) and re-tune its ground row by eye; check the third-person muzzle flash too.
  **Answer (human, 2026-12-03, "rest default"):** recommended default accepted.

## Addition: p_ model empty pose (human, 2026-12-03, with the approval)

The p_ model has two sequences, `idle` and `idle_empty` (`build_hk-usp/p_hk-usp.qc` has exactly these two). The p_ model shows
`idle_empty` when the weapon is empty (the Q5 definition) and `idle` otherwise, both in a player's hand (third person, as seen by
other players, bots included) and on the ground (a dropped weapon, a weaponbox, an armoury item). Product-owner defaults applied
(not separately confirmed by the human):

- a p_ model without `idle_empty` (every weapon not migrated) shows sequence 0, as today;
- a weapon on the player's back is out of scope for the USP (a pistol), but the shared rule covers it the same way, so a later
  Primary-slot weapon gets it without new rules;
- every client sees the same pose the weapon's real ammo state calls for, in single-player and multiplayer, and it changes when
  the weapon is emptied, reloaded, dropped or picked up;
- the USP ground row (tuned in the `idle` pose) is re-checked on screenshots in the `idle_empty` pose too;
- NPCs holding a USP are unchanged (Q13): they keep sequence 0.

## Approval

- [x] The human approves this goal. **Approved 2026-12-03 ("Approve.").**
