# P15ai: M3 shotgun, new right-handed model with the named shotgun animation set (goal)

Status: **APPROVED** by the human 2026-12-07 ("approved"), all assumptions accepted as written. All 6 open
questions resolved (Q1-Q6). Task description: `description.txt` in this folder.

(This goal sits in the task folder, not at the sprint root, because the sprint has no shared `goal.md` and other
tasks of the week are in flight.)

## The human's requirement (2026-12-07, verbatim)

> I just updated the m3 model in D:\big-projects\tactical-force\skins\build_m3
> Rename the model folder to m-3, so the file will be v_m-3.mdl and p_m-3.mdl
> The shotgun will have these animations (in the updated models):
> idle, idle_empty, draw, draw_initial, draw_empty, shoot, shoot_empty, start_reload, start_reload_empty, insert,
> end_reload, end_reload_empty, holster, holster_empty
>
> Same to other weapon for _empty animations, for the new shotgun animations, here's the catch:
> - When reload starts, if weapon has no ammo, start_reload_empty will be played, otherwise start_reload will be played
> - When player ends the reload, depends on the ammo of weapon when it starts reload, end_reload or end_reload_empty
>   will be played, so, when player starts reload and that time weapon has no ammo, end_reload_empty will be played
>   when player ends reload

Answers the human already gave the architect (2026-12-07), recorded here:

1. "m-3" scope: first answered "Yes" to "models only, class stays `weapon_m3`", then widened by Q2 (class
   `weapon_m-3`), then settled by Q3: **the class stays `weapon_m3`; asset files and folders use `m-3`** (the
   M61 precedent).
2. `p_m-3.mdl` is the current `p_m3.mdl`, renamed (no new p_ model).
3. Sounds: "New sound path for shoot sound, the rest will be the same." The pump and insert-shell sounds stay at
   the paths the model's own events play (`weapons/m3_pump.wav`, `weapons/m3_insertshell.wav`). The new fire
   sound path is `sound/weapons/m-3/m-3.wav` (Q1).
4. A reload started from empty that is interrupted by the trigger after one or more shells went in still plays
   `end_reload_empty` (the choice is made when the reload starts).
5. Reload timings follow the new model's sequence lengths (they replace today's 0.55 s start / 1.0 s end).

## Goal

The M3 pump shotgun's asset files and folders are renamed to `m-3` (its class stays `weapon_m3`, like the M61
grenade's `m-61` files under `weapon_m61`), and it moves to the human's new right-handed first-person model, and its animations tell the truth
about the gun's state: an empty gun idles, draws, fires its last shell and holsters with the `_empty` animations
(as every other weapon does since P15u), and the shell-by-shell reload opens and closes differently when it was
started from an empty gun (the action is pumped to chamber a shell at the end) than when it was a top-up. The
player sees and feels the same thing in single-player and multiplayer.

Why: the old M3 model came from a third-party pack with CS index-based animations; every other gun now uses
named, right-handed models and the human-made `_empty` variants. The M3 is the first weapon with a
shell-by-shell reload in that scheme, so it adds the three reload stages (start, insert, end) with their empty
variants.

## Scope and assumptions

In scope:

- The weapon's asset files and folders are renamed from `m3` to `m-3`, following the M61 precedent (files
  `m-61`, class `weapon_m61`): installed paths become `models/weapons/m-3/{v,p}_m-3.mdl`,
  `sound/weapons/m-3/m-3.wav`, `sound/weapons/m-3/dryfire_m-3.wav`, `sprites/weapons/m-3/<role>_m-3.spr`, and
  the dev-asset import uses `call :skin m-3` and installs to those paths. The weapon code (the value that builds
  those paths and that dev commands taking a weapon code accept) follows the M61 precedent for code vs class.
  The class stays `weapon_m3`, so maps, saves, `give weapon_m3`, the armoury item 11 and the level-editor entries
  are unchanged. Exception: the pump and insert-shell sounds stay at `sound/weapons/m3_pump.wav` and
  `sound/weapons/m3_insertshell.wav`, because the model's own events play those paths. After the task no
  installed asset path of the M3 uses the old `m3` folder or file names except those two sounds.
- The M3's first-person model is the human's new model (14 named sequences, found by name), installed as
  `models/weapons/m-3/v_m-3.mdl`; its third-person/world model is the current p_ model installed as
  `models/weapons/m-3/p_m-3.mdl`. Nothing points at the old `models/weapons/m3/` paths afterwards.
- Animation choice, the same rule as every other weapon for `idle`/`draw`/`draw_initial`/`shoot`/`holster` and
  their `_empty` variants ("empty" for the M3 means no shell in the tube; the M3 has no chamber).
- Reload: `start_reload` or `start_reload_empty` by the shell count when the reload starts; `insert` once per
  shell; `end_reload` or `end_reload_empty` by the shell count **when the reload started** (latched), whether the
  reload ends because the tube is full, the player runs out of spare shells, or the player pulls the trigger to
  interrupt it.
- Reload stage durations come from the model's sequence lengths (start ~0.5 s, start-from-empty ~1.28 s,
  insert ~0.46 s per shell, end 0.75 s, end-from-empty 1.0 s, as read by the architect).
- The sounds the model plays itself (pump, insert shell) keep working without recompiling the model; the main
  fire sound moves to `sound/weapons/m-3/m-3.wav`.
- Existing per-weapon data (back-weapon row, ground row) still fits the p_ model at its new path; the dev-asset
  import installs the new files; the self-tests that check a weapon's model and animation set cover the M3's
  14-sequence shotgun set.
- Single-player and multiplayer behave the same, including reload-from-empty, top-up reload and an interrupted
  reload, and a reload while another weapon is carried.

Assumptions (state them back if wrong):

- The class stays `weapon_m3` (Q3). The per-weapon data file is named after the class, so it stays
  `content/tactical-force/data/weapons/weapon_m3.json` (like `weapon_m61.json`), with the same back and ground
  rows, still tuned for the same p_ model at its new path.
- The level-editor (FGD) labels keep `weapon_m3`; only the header comment changes, and only if it lists the M3's
  files (Q5).
- The ammo is not renamed: the M3 keeps the 12-gauge ammo type, its ammo name, its HUD icon and its carry limit,
  shared with the XM1014 (confirmed, Q6).
- The display name shown to the player ("M3" / "Benelli M3") is not part of the rename.
- The M3 keeps no chamber (CLAUDE.md exception): a full reload fills the tube to its capacity, never + 1.
- `start_reload_empty` does not itself add a shell; it only opens the action. The pump that chambers a shell is
  part of `end_reload_empty`.
- Gameplay numbers other than reload timing are unchanged: damage, pellets, spread, rate of fire, capacity,
  sustained-fire accuracy, movement speed penalty.
- The XM1014 (which shares the shell-by-shell reload today) is unchanged: same model, same animations, same
  timings.
- The new v_ model is taken from the human's build folder `D:\big-projects\tactical-force\skins\build_m3`
  (`v_m3.mdl`), renamed on install; it is never committed. The p_ model comes from where it comes from today.
- Spent shells keep ejecting from the gun's ejection port in first person as today, even though the new model's
  second attachment is a camera bone and not a shell-ejection point (the architect finds the right point).
- The new model carries a `target_view` camera bone, so the first-person view tilts during draw, reload and
  holster automatically (P15r); the three reload stages all count as reload.

Out of scope:

- A new p_ model, new sounds or new HUD sprites (only the install paths of the existing fire sound, dry-fire sound and sprites move to `m-3`).
- Changing the XM1014 or any other weapon.
- Renaming the 12-gauge ammo type (Q6).
- Renaming the weapon class `weapon_m3` or its data file `weapon_m3.json`, an alias class, editing maps (Q3, Q4).
- Bot (SyPB) behaviour beyond "bots use the M3 like before".

## Constraints that affect the stack

None. Windows x64, SP and MP, the decided PrimeXT stack; the work is game code, the dev-asset import and data.
The model is a third-party-derived asset and reaches a dev install only through the import script.

## Open questions

Round 1 (2 of 2 resolved):

- [x] **Q1. The new path of the M3 fire sound.** Options were (a) `sound/weapons/m-3/m-3.wav`, (b) the same
  path from a new source file, (c) another path.
  Answer (human, 2026-12-07): **(a)**, `sound/weapons/m-3/m-3.wav`.
- [x] **Q2. Confirm the "m-3" reading** (models only, class `weapon_m3` kept).
  Answer (human, 2026-12-07): **"weapon_m-3, ..."**: the reading is rejected. The whole weapon is renamed to
  `m-3`, starting with the class `weapon_m-3`; the rest of the weapon's names follow (models, fire sound,
  sprites, dry-fire sound, data file, weapon code, dev-command code, `call :skin m-3`, FGD label). The pump and
  insert-shell sounds keep their old paths (answer 3).
  **The class and data-file part of this answer is overridden by Q3** (the class stays `weapon_m3`); the
  file and folder part stands.

Round 2 (4 of 4 resolved), raised by the Q2 answer:

- [x] **Q3. A hyphen in the entity class name** ((a) class `weapon_m-3`, or (b) the M61 precedent: files `m-3`,
  class `weapon_m3`).
  Answer (human, 2026-12-07): **(b)**. "I was wrong about class, use weapon_m3. For the file name and folder
  name, use m-3". The class stays `weapon_m3`; asset files and folders use `m-3`; code constants and the
  dev-command code follow the M61 precedent for code vs class; the data file stays `weapon_m3.json`.
- [x] **Q4. Old maps and saves that name `weapon_m3`; keep `weapon_m3` as an alias?**
  Answer: **moot**, resolved by Q3. The class does not change, so old maps, saves and typed commands keep
  working and no alias is needed.
- [x] **Q5. The armoury item and the level-editor labels.**
  Answer: **resolved by Q3**. Armoury item 11 still gives `weapon_m3`; the FGD labels stay `weapon_m3`; only the
  header comment changes, and only if it mentions the M3's files.
- [x] **Q6. The ammo is not renamed.** Proposed: the 12-gauge buckshot ammo type (its name, HUD icon
  `sprites/ammo/...`, carry limit, the ammo pickup) stays as is, because it is ammo, not the weapon, and the
  XM1014 shares it. Agree?
  Answer (human, 2026-12-07): **"Yes, keep it"**. The `12gauge` ammo keeps its name, HUD icon, carry limit and
  pickup unchanged.

Approval: **approved** by the human, 2026-12-07 ("approved"); every assumption above accepted as written.
