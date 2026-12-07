# Features, sprint 2026-12-07 to 2026-12-11

Other tasks of this sprint (P15af) keep their scope in their own folders. Add new features below; do not
rewrite existing entries.

## P15ai: M3 shotgun, new model, named 14-animation shotgun set, m-3 asset names

- **Priority:** Must. Single task, no open dependency (builds on merged P15u, P15r, P12d, P14l, P13p, P15ac).
- **Goal:** `p15ai-m3-shotgun-named-anims/goal.md` (approved by the human 2026-12-07).
- **User story:** As a player, I want the M3 to use the new right-handed model whose animations match the gun's state
  (empty or not, and how the reload started), so that the shotgun looks and handles like a real pump shotgun, the same
  in single-player and multiplayer.
- **Acceptance criteria (summary; the full list is in `p15ai-m3-shotgun-named-anims/description.txt`):**
  - Given a dev install, then the M3 uses `models/weapons/m-3/{v,p}_m-3.mdl`, `sound/weapons/m-3/m-3.wav`,
    `dryfire_m-3.wav` and `sprites/weapons/m-3/`; the pump and insert-shell sounds keep their old paths; the class stays
    `weapon_m3` and its data file `weapon_m3.json`.
  - Given a non-empty / empty M3, then idle, draw, shoot and holster use the normal / `_empty` sequences, found by name.
  - Given a reload, then `start_reload` or `start_reload_empty` plays by the shell count at reload start, `insert` per
    shell, and `end_reload` or `end_reload_empty` by that same latched count, however the reload ends (full, out of
    spare shells, interrupted by the trigger).
  - Reload stage lengths follow the model; no chamber round; XM1014, ammo and gameplay numbers unchanged.
  - The same in single-player and multiplayer: reload from empty, top-up, interrupted, and with another weapon carried.
- **Out of scope:** renaming the class, data file, ammo or level-editor labels; new sounds, sprites or p_ model; the
  XM1014.
