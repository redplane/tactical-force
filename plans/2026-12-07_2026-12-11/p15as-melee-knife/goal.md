# P15as: melee weapons, starting with the knife (goal)

Status: **APPROVED** by the human 2026-12-09 (relayed by the coordinator). All 16 of 16 open questions resolved.
The human: "I only care about the final result": the task division is approved once it is consistent with this goal.
Feature entry: `features.md` (P15as, F15as.1-F15as.5). Tasks: `p15as1-melee-base-knife-slash/`, `p15as2-knife-stab/`,
`p15as3-knife-loadout-spawn/`, `p15as4-bot-knife-slash/`, `p15as5-fy-aim-melee-only/`.

(This goal sits in its own folder, not at the sprint root, like `p15aq-inventory-loadouts/goal.md`: the sprint has no
shared `goal.md` and other tasks of the week are in flight. P15as is the next free ID after P15ar, the Dragunov.)

## The human's requirement (2026-12-09, lightly cleaned up)

> I want to have Melee weapon in this game. Refer to Counter-Strike to implement Knife.

- The knife model is in `D:\big-projects\tactical-force\skins\build_knife` (see "Assets that exist" below).
- **Slash (primary attack):** like Counter-Strike's knife slash. Damage **35**.
- **Stab (secondary attack), different from CS:**
  - The player holds secondary attack to start the stab: `stab_start` plays.
  - Once `stab_start` has finished, the player can release secondary attack: `stab_release` plays.
  - The damage depends on the distance to the target and on the progress of the `stab_release` animation. Full
    stab damage is **80**.
- **Cancel:** "If player holds the secondary attack but the stab animation has not finished, reverse the animation
  then cancel the stab. This means player does not want to stab anymore." (Wording to confirm: Q1.)
- **Dropping:** by default the knife cannot be dropped. The melee base carries a "droppable" property.
- **fy_ and aim_ maps:** on these maps the player is given ONLY the melee weapon from his loadout; no other loadout
  weapon is given.

## Goal

Tactical Force gets its first **melee weapon, the knife**, and a shared melee foundation so later melee weapons
(almost all of which behave the same) cost little. A player carries the knife in the Melee slot of his loadout,
draws it, slashes with the primary attack (fixed 35 damage, CS-like) and performs a deliberate, cancellable,
charge-and-release **stab** with the secondary attack (up to 80 damage, scaled by distance and by how far the thrust
had got when it connected). The knife cannot be dropped. On **fy_** and **aim_** maps a player spawns with only his
melee weapon, so those maps start as knife rounds and weapons are fought over from the floor and the armoury.
Single-player and multiplayer behave the same.

Why: the Melee slot has existed since P15aq (carry rule, loadout menu row, catalogue filter) but holds nothing ("No
melee weapon is available yet."). Players have no close-quarters fallback when out of ammo, and fy_/aim_ maps (the
human's `fy_dust_c11` among them) are designed to start with a knife.

## Fixed constraints from the human (the architect must follow them, not redesign them)

- A melee base class **`CPlayerBaseMelee`**: almost every melee weapon behaves the same way and inherits from it.
- **`CPlayerMeleeKnife`** inherits from `CPlayerBaseMelee`.
- `CPlayerBaseMelee` has a **droppable** property. The knife defaults to **not droppable**.
- Third-party assets are never committed; the knife model and sounds reach a dev install only through
  `scripts\import-dev-assets.bat` (`call :skin <code>` and rows as the other weapons).
- The project-wide rules in `CLAUDE.md` apply: SP/MP parity (both covered in acceptance criteria, self-tests and
  evidence, including the non-trivial case), test build vs real game (self-tests and `tf_test_*` only in the test
  build, evidence on the test build plus a real-build smoke run per PR), `TF_LOADOUT_DIR` for every evidence run,
  real-life movement speed derived from `tf_speed` (never CS 250), new weapon -> loadout catalogue row, FGD update
  where it applies, ground row, models found by sequence **name**, never index.

## Assets that exist (inspected 2026-12-09, `D:\big-projects\tactical-force\skins\build_knife`)

Files: `v_knife.qc`, `v_knife.mdl` (compiled, 606 740 bytes), `v_knife_3.smd`, `v_knife_anims\*.smd`, textures
`v_knife_3.bmp` and `handfinal256.bmp`; `p_knife.qc`, `p_knife.mdl` (276 420 bytes), `p_knife_reference.smd`,
`p_knife_anims\idle.smd`, `make_p_knife.py`; `v_knife_tris.json`; compile logs (both clean). The source is a
right-handed mirror of the CS knife (`blender\knife_edit.blend`). The designer's melee rule
(`tactical-force\blender\.claude\agents\designer.md` section 3, 2026-12-09) fixes this exact v_ list for every melee
weapon: no `_empty` variants, no `draw_initial`, no reload.

**v_knife.mdl: 6 sequences** (frame counts from the SMDs; studiomdl reports 333 frames in total):

| # | Name | Frames | fps | Length | Notes |
|---|------|--------|-----|--------|-------|
| 0 | `idle` | 151 | 12 | 12.5 s | no camera tilt |
| 1 | `slash` | 66 | 55 | 1.2 s | the CS slash1; **only one slash** (CS slash2 / midslash1 / midslash2 were identical and dropped) |
| 2 | `draw` | 46 | 45 | 1.0 s | |
| 3 | `stab_start` | 15 | 35 | 0.43 s | wind-up: CS stab frames 0-6 eased over frames 0-9, frames 10-14 identical (the hold pose, so the game can freeze on the last frame) |
| 4 | `stab_release` | 41 | 35 | 1.17 s | CS stab frames 6-46: frame 0 equals the last frame of `stab_start`, then thrust and return to idle |
| 5 | `holster` | 14 | 30 | 0.47 s | rigid drop of the idle pose |

- The v_ model has the `target_view` camera bone (attachments 0-2 on it) with a subtle tilt (max 4 degrees) in every
  sequence except `idle`; so the knife will tilt the view during draw, stab and holster automatically (P15r).
- It has **no muzzle / shell attachments** (attachments 0-2 are the `target_view` ones), which matters because the
  gun convention reads attachment 0 as the muzzle.

**p_knife.mdl: 1 sequence**, `idle` (1 frame). Built on the CS player `Bip01` skeleton, knife bone under
`Bip01 R Hand`, hammer grip. No `idle_empty` (the gun p_ rule asks for idle + idle_empty; a knife has no empty state).

**Not in the build folder:** HUD sprites (weapon icon, selection icon) and sounds. The CS knife sounds
(`knife_slash1/2`, `knife_hit1-4`, `knife_stab`, `knife_hitwall1`) are already imported for the zombie under
`sound/npc/zombie/`; CS also has `knife_deploy1.wav`, which is not imported today.

## What the code already answers (facts from the architect's scan, not questions)

- No melee weapon class exists: no `WeaponClass::Melee`, no player swing code.
- A Melee carry slot exists (`tf_loadout::Slot::Melee`, `game_shared/weapons/tf_loadout.cpp:36`): one weapon, not
  droppable, not dropped on death. `server/player.cpp` already handles G and pick-up for a non-droppable slot.
- The loadout catalogue has `Slot::Melee`, `Reject::MeleeLocked` and `Filter::Melee`; the parser rejects every melee
  token and the menu shows a locked Melee row ("No melee weapon is available yet."). **Unlocking melee changes both
  existing tests** (see Q12).
- The zombie NPC has a pure melee logic module (`game_shared/npc/tf_npc_melee.*`: damage, reach, interval,
  ReachDistance) that the player knife may reuse (architect's call).
- HUD slot 3 (key 3, `iSlot` 2) is free today (1 primary, 2 secondary, 4 grenades, 5 the C4); CS puts its knife
  there.
- `weapon_crowbar` is blocked by the map filter. The FGD has a CS `game_player_equip` `weapon_knife` key with no TF
  entity behind it.
- `TestChamberRule` pins M3, XM1014, Colt Python and the C4 as the only no-chamber weapons; a knife has no magazine,
  so that test must learn about melee (like the grenades did).

## Scope and assumptions

In scope:
- The melee foundation (`CPlayerBaseMelee`, droppable property) and the knife (`CPlayerMeleeKnife`) for human players,
  SP and MP.
- Slash, stab (hold, release, cancel), hits on players, NPCs and breakables, hit and wall sounds, wall decals.
- The knife in the loadout catalogue and menu (Melee row unlocked), given at spawn with the loadout.
- The fy_/aim_ "melee only" spawn rule.
- Asset import (`call :skin`), the knife's own named-sequence set and its self-test, the FGD where it applies.

Out of scope (assumed; correct me):
- Other melee weapons (only the base is made ready for them).
- NPCs wielding the knife (the zombie keeps its own melee).
- Bots stabbing, or any bot knife tactics beyond using the slash (Q14: bots slash only, in scope).
- A quick-knife key, knife throwing, a knife kill icon/feed entry beyond what kills already show.
- The x86 build.

## Constraints that affect the stack

None beyond the decided stack: game-code only (PrimeXT fork), the menu row in our `menu/` screens, assets through
the import script. Nothing here needs an engine change.

## Open questions

Each question has a **proposed answer** (my recommendation); "yes" to a proposal is enough.

- [x] **Q1. The cancel rule.** Your words: "If player holds the secondary attack but the stab animation has not
  finished, reverse the animation then cancel the stab." Proposed reading: the player **releases** secondary attack
  **before `stab_start` has finished** -> `stab_start` plays **backwards from the frame it had reached** back to
  idle (taking as long as it had played), and the stab is cancelled: no damage, no `stab_release`. Is that right?
  Sub-questions, with proposals:
  - (a) During the reverse, are slash and a new stab blocked until it reaches idle? *Proposed: yes, blocked.*
  - (b) Releasing exactly on the last frame (wind-up complete) counts as a release, not a cancel. *Proposed: yes.*
  - **Answer (human, 2026-12-09):** the proposal is accepted as written. Releasing secondary attack before
    `stab_start` has finished plays `stab_start` backwards from the frame it reached, then cancels: no thrust, no
    damage. No slash and no new stab during the reverse. A release exactly on the last frame of `stab_start` counts
    as a full wind-up and thrusts.
- [x] **Q2. Holding after `stab_start` has finished.** The model freezes on the hold pose. Does the stab
  (A) wait as long as the button is held, (B) release by itself after a time limit (how long?), or (C) cancel by
  itself after a time limit? *Proposed: (A) wait indefinitely; the player can still move.* Does holding the wind-up
  slow the player? *Proposed: no.*
  - **Answer (human, 2026-12-09):** (A). The stab waits indefinitely, until the player releases secondary attack.
    While holding (the post-`stab_start` hold), the player **can holster** (switch weapon): that cancels the stab,
    with no damage. A holster (weapon switch) is **refused while a slash, `stab_start`, its reverse or
    `stab_release` is playing**. Whether a refused switch is queued and carried out once the animation ends is a
    detail for the architect (or a question back to the human). Slowdown while holding: not overridden, so the
    proposal stands (no slowdown).
- [x] **Q3. Is there another way to abort a held stab?** *Proposed:* switching weapon (holster) cancels it with no
  damage; pressing primary attack during the wind-up or hold does nothing (no slash mid-stab).
  - **Answer (human, 2026-12-09):** accepted, amended by Q2: switching weapon is allowed **only in idle and during
    the post-`stab_start` hold** (where it cancels the stab with no damage). Primary attack during the wind-up or
    hold does nothing.
- [x] **Q4. Stab damage curve.** Full damage is 80. Proposed model, please confirm or give your own:
  - The hit is looked for during the **thrust part** of `stab_release` (not the return to idle). The first frame on
    which the blade reaches the target sets the "progress" factor: **100 % at the frame of full extension**, lower
    when the target is so close it is touched early in the thrust (*proposed: linear from 50 % at the start of the
    thrust to 100 % at full extension*).
  - Distance factor: *proposed* 100 % up to the stab reach, **0 (a miss) beyond it**; or should damage also fall off
    smoothly inside the reach (e.g. 100 % at 0.5 m down to 60 % at the reach)?
  - Damage = 80 x progress x distance factor, rounded to whole points, minimum 1 on a hit.
  - Which target is hit: the first one along the aim line (one target per stab). *Proposed: yes.*
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q5. Reach.** CS uses 48 units for the slash and 32 for the stab; at our scale (1 u = 1 inch) that is 1.22 m
  and 0.81 m. *Proposed:* slash reach **1.2 m (48 u)**, stab reach **1.2 m (48 u)** (the stab is a lunge, so not
  shorter than the slash). Or keep the CS 48 / 32?
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q6. Slash details "like CS".** CS 1.6: about **0.4 s** between slashes on a hit, **0.35 s** on a miss,
  alternating left/right slash animations, a hull check so a near-miss still connects, a different sound for flesh
  and wall. Our model has **one** `slash` (1.2 s long). *Proposed:* 35 damage on every slash (no CS first-swing
  bonus), the CS cycle times (0.4 s hit / 0.35 s miss; a new slash restarts the `slash` animation), the hull check,
  flesh/wall sounds, a wall decal. OK, or should a slash wait for its 1.2 s animation?
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q7. Backstab and hit locations.** CS triples the stab from behind (195). *Proposed:* **no backstab
  multiplier**, and **no headshot / body-part multiplier** for either attack: a slash is 35, a stab at most 80,
  wherever it lands. Armour (if the player has any) reduces it the way it reduces bullets. Confirm or name the
  multipliers you want.
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q8. Movement speed with the knife.** *Proposed:* the knife adds **no weight penalty**: a player with the
  knife in hand runs at the full `tf_speed::kBaseMaxSpeed` (147.5 u/s, 3.75 m/s) and walks at 68.75 u/s.
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q9. Accuracy, rate of fire and chamber rules.** *Proposed:* the knife is **exempt** from the
  sustained-accuracy rule (no accuracy), the rate-of-fire range (its timing is Q6) and the chamber rule (no magazine);
  the self-tests that enforce them learn the melee class, like the grenades.
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q10. Animation set for melee weapons.** Proposed rule, like the 11-gun / 6-grenade / 14-shotgun sets: every
  melee v_ model holds exactly the **6** sequences `idle`, `slash`, `draw`, `stab_start`, `stab_release`, `holster`,
  found by name (the designer's list), with a self-test that fails if the installed model misses one. The p_ model
  has only `idle` (no `idle_empty`). The first draw uses `draw` (no `draw_initial`). OK?
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q11. Dropping and death.** The knife is not droppable: pressing G with the knife in hand **does nothing**
  (proposed; or should G drop the next droppable weapon?). It is never dropped on death. For a future melee weapon
  marked droppable: *proposed* it drops with G like a gun and falls on death like a secondary; but the Melee carry
  slot today says "not droppable, not dropped on death", so the slot rule would then follow the weapon's property.
  OK?
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q12. Loadout: unlocking melee.** This changes two existing tests (the parser's `MeleeLocked` reject and the
  menu's locked Melee row). Proposed:
  - (a) The knife gets a catalogue row in the Melee slot; the Melee filter shows it; the Melee row in the loadout
    menu becomes selectable. **Confirm that the existing "melee locked" tests may change.**
  - (b) Every loadout (new and existing profiles, all 3 loadouts) has the **knife by default** in the Melee slot.
  - (c) Can a player remove the knife and have **no melee**? *Proposed: no, the Melee slot always holds a melee
    weapon (today only the knife).* If yes, what does he get on fy_/aim_ maps: nothing at all?
  - **Answer (human, 2026-12-09):** accepted as written: the melee-locked tests may change; every loadout gets the
    knife by default; a loadout must always have a melee weapon (no "no melee" choice).
  - **Added by the human (2026-12-09):** "Knife is a basic weapon, so in game, if player does not have inventory or
    even with inventory without knife, knife will be given to player by default." A player with no loadout or no
    profile spawns with the knife only (this replaces P15aq's "nothing when he has none"); a loadout that lacks a
    melee weapon gets the knife added. It holds at spawn, new game, the bomb-defuse round re-equip and a B change, in
    SP and MP. Implemented in P15as.3 (PrimeXT PR #183, tf-base-182; hl PR #210).
- [x] **Q13. The fy_ / aim_ rule.** Proposed:
  - (a) A map is classified by its **file name prefix**, `fy_` or `aim_`, case-insensitive (`fy_dust_c11` qualifies).
    Any other prefix (or none) gets the full loadout.
  - (b) On such a map the spawn gives the **melee weapon only** (no primary, secondary or grenades, no spare ammo).
    Weapons lying on the ground, the armoury entities and map-placed items stay available to pick up.
  - (c) It applies everywhere the loadout is given: every spawn, a new game, a bomb-defuse round start re-equip, and
    a **B** loadout change (which gives only the new melee weapon).
  - (d) Same in SP and MP (parity rule), and for every game mode.
  - (e) Is it on always, or should a server setting be able to turn it off? *Proposed: always on, no setting.*
  - **Answer (human, 2026-12-09):** accepted as written: classified by the map name prefix (`fy_` / `aim_`,
    case-insensitive); always on, no server setting.
- [x] **Q14. Bots.** Bots spawn with the default loadout (HK USP). *Proposed:* bots also carry the knife (in the
  Melee slot) and, on fy_/aim_ maps, spawn with the knife only, like humans; whether a bot actually **fights** with
  the knife is out of scope for this task (it may just never attack, or switch to a gun it picks up). Is that
  acceptable, or must bots knife-fight in this task?
  - **Answer (human, 2026-12-09), changes the proposal:** for now bots **use the knife's slash only**; bots never
    stab. Knife damage dealt **by a bot to a real (human) player is 40 % higher**: a slash does 35 -> **49**.
    Bot-to-bot and bot-to-NPC knife damage stays unchanged (35). Teaching bots knife fighting beyond that (stabbing,
    knife tactics) stays out of scope. Not overridden, so it stands: bots carry the knife in the Melee slot and, on
    fy_/aim_ maps, spawn with the knife only, like humans.
- [x] **Q15. HUD, third person and world.** Proposed:
  - (a) HUD slot **3** (key 3), like CS; the weapon list and selection icons come from the CS knife sprites via the
    import script (they are not in the build folder).
  - (b) In third person the knife is drawn **in the hand** (the p_ model) when held, and **not drawn anywhere**
    (no hip or back) when not in hand.
  - (c) The knife has no armoury item (CS had none). It still gets a `ground` row (every weapon has one, and the
    ground tests require it), even though a non-droppable knife is rarely on the floor.
  - (d) The FGD: the knife becomes the TF entity behind the existing `game_player_equip` `weapon_knife` key (header
    comment updated). The map filter keeps blocking `weapon_crowbar`.
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.
- [x] **Q16. Sounds.** *Proposed:* the CS knife sounds (deploy, 2 slash, 4 flesh hits, stab, wall hit), imported
  for the knife under `sound/weapons/knife/` by the import script (the zombie keeps its own copies). OK?
  - **Answer (human, 2026-12-09):** the proposal is accepted as written.

## Decided after the answers

- **O1, decided by the human 2026-12-09 (default accepted):** the weapon-switch lock after a slash lasts the whole
  1.2 s slash animation (`tf_melee::kSlashSwitchLock`), and a switch pressed during it is **queued** (carried out
  when the lock ends), not ignored. (The stab stages keep the rule of Q2: refused during `stab_start`, its reverse
  and `stab_release`; the human named no other handling for them.)
- **O2, decided by the human 2026-12-09 (default accepted):** the auto-select and spawn order (the weapon put in hand
  at spawn and the next weapon after a drop or the last grenade) is **primary > secondary > knife > C4 > grenades**
  (`kAutoSelectWeight` = 4 for the knife). In bomb defuse with an empty loadout, the knife is in hand and the C4 is
  carried.

## Still open after the answers

None.
