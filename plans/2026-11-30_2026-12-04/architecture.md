# Architecture — sprint 2026-11-30 to 2026-12-04

Scope: P9 (minimap, already designed and shipped in `p9-minimap/architecture-design.md`) and **P10**
(dynamic crosshair with a real accuracy model). Goal and features: `goal.md` and `features.md`. Author:
architect agent, 2026-11-28.

## Stack decision

Unchanged and binding (decided 2026-11-28): C++ PrimeXT game code (fork `redplane/PrimeXT`, submodule
`game/primext`) on stock Xash3D FWGS, Windows x64, SP and MP. No re-evaluation was requested.

## Entity model / database diagram

Not applicable: no database and no persistent data. P10a's per-weapon accuracy state is deliberately
**not** saved in SP save games (it resets to resting on load).

## Module map (P10)

| Module | Where | Role | Used by |
|---|---|---|---|
| `tf_accuracy` (new) | `game_shared/weapons/tf_accuracy.{h,cpp}` | Pure accuracy model plus the CS 1.6 profile table, compiled into both DLLs | weapon contexts, the client sample API, P10b |
| Weapon contexts (changed) | `game_shared/weapon_context.*`, `game_shared/weapons/{glock,python,mp5,shotgun}.cpp` | `ConsumeShotSpread(mode)` replaces the fixed cones; state resets on deploy, reload and holster | server and client prediction |
| `IWeaponLayer` (changed) | `game_shared/weapon_layer.h` + the two impls | adds `GetPlayerFlags()` | weapon contexts |
| Networking (changed) | `server/client.cpp` `GetWeaponData`, `client/weapon_predicting_context.cpp`, `game_dir/delta.lst`, new `TFAccuracy` message | carries `accuracy`/`shots`/`age` (`fuser1`/`iuser1`/new `fuser4`); `TFAccuracy` only for `cl_lw 0` clients | prediction, readout, P10b |
| Client sample API (new) | `client/weapon_predicting_context.h` | `GetLocalAccuracySample`, `LocalNextSpread` | `CHudSpreadDebug`, `CHudCrosshair` |
| `CHudSpreadDebug` (new) | `client/hud_spread_debug.cpp` | tester readout (`tf_spread_debug`) | testers |
| `CHudCrosshair` (new, P10b) | `client/hud_crosshair.cpp`, `client/crosshair_math.h` | three styles, the single owner of the stock `SetCrosshair` | the HUD |

Dependency direction: `tf_accuracy` ← weapon contexts ← prediction/sample API ← HUD elements. There are
no cycles. The HUD never feeds back into the shot.

## Extensibility

- Accuracy profiles and crosshair gap profiles are tables keyed by weapon ID, not `if` chains.
- The three profile kinds (`Pistol`, `Shots`, `Fixed`) cover the CS families.
- Accuracy values are compiled in, not cvars, because the client and server must agree for prediction.
  A future data file must be loaded identically by both DLLs.

## Contracts (network, not HTTP)

There is no HTTP API in this project. The network contracts are:
- `weapon_data_t` fields (P10a §5);
- the `TFAccuracy` user message (P10a §5), server → one client, unreliable:
  `BYTE weaponId, SHORT accuracy×1000, BYTE shots`.

## Cross-cutting

- **Time:** no wall clock. Accuracy time is a relative `age` advanced per user command (server
  `gpGlobals->frametime` during `SV_RunCmd`, client `cmd->msec`), the same mechanism as the existing
  fire timers. The HUD uses client time only to age the latest predicted sample.
- **Configuration:**
  - Client cvars are `tf_crosshair_*` (`FCVAR_CLIENTDLL | FCVAR_ARCHIVE`) and `tf_spread_debug`.
  - The server cvar is `tf_spread_log`.
  - Every value is clamped on read. There are no secrets and no environment variables.
- **Errors:** bad cvar values are clamped or fall back to defaults. Unknown weapon IDs get no profile
  (unchanged behaviour) and the default gap profile.
- **Logging:** `tf_spread_log` writes one line per counted shot, on the server and on the client
  (predicted), so the two can be compared.
- **Testing:** `TF_DEV_TESTS` self-test commands (`tf_accuracy_selftest`, `tf_crosshair_selftest`) and
  logged smoke runs on de_crossfire SP and on a listen server with a second client.
- **References for CS 1.6 values:** ReGameDLL_CS @ `1f16a7f2` and cs16-client @ `4120cba6`. Details in
  P10a §3.

## Gaps recorded for the human (details and defaults in the task designs)

- P10a OQ-A1 to OQ-A5: places where literal CS 1.6 values cannot satisfy the P10a criteria as worded.
  They need a product-owner note against criteria 2/4/5/7/9.
- P10b OQ-B1 to OQ-B3: the MP5 circle at rest, the circle's upper clamp, and line scaling by screen
  height.




---

# P11 — Counter-Strike-style weapons: remove HL weapons and the HEV suit, add the HK USP, drop and slots

Added by the architect on 2026-11-28 from the human's request (relayed by the coordinator). **Revision 2,
2026-11-28**, applies the human's answers relayed by the coordinator:
- approved: the P11a and P11b self-test changes, the weapon-asset convention line, and the defaults for
  OQ-P1, P3, P4, P8 and P9;
- changed: OQ-P2 (fire sound `hk-usp.wav`), OQ-P6 (an explicit map-load filter), OQ-P7 (death drops primary
  and secondary);
- new: a data-driven `.45 ACP` ammo type;
- OQ-P5 is resolved: personal/home use, so assets stay dev-install only and no replacement task is planned.

No product-owner breakdown existed, so the architect drafted the four task folders, each with a
`description.txt` marked DRAFT for the product-owner. `goal.md` and `features.md` are product-owner files and
were **not** edited: P11 needs a goal section and feature IDs there (proposed F11.1-F11.4).

| Order | Task folder | Fork tag | Status |
|---|---|---|---|
| 1 | `p11a-remove-hl-weapons/` | `tf-base-10` | **ready**: the self-test change was approved by the human (via the coordinator, 2026-11-28) |
| 2 | `p11b-remove-hev-suit/` | `tf-base-11` | **ready**: the self-test change was approved by the human (via the coordinator, 2026-11-28) |
| 3 | `p11c-hk-usp/` (including the `.45 ACP` ammo type) | `tf-base-12` | **ready** (OQ-P2 answered, OQ-P1/P3/P4 defaults approved; OQ-P5 resolved) |
| 4 | `p11d-weapon-drop-and-slots/` | `tf-base-13` | **ready** (OQ-P7 answered, OQ-P8/P9 defaults approved) |
| 5 | `p11e-hkusp-tracer/` (added 2026-11-28 after P11a-P11d merged) | `tf-base-14` | **ready for human review**: tracer from the muzzle (view-model / `p_` attachment 0), shorter, tunable; OQ-E1..E4 |
| 6 | `p11f-chambered-round/` (added 2026-11-28 after P11e merged) | `tf-base-15` | **ready for human review**: read-only per-weapon chamber flag in the shared weapon context; USP reloads to 12 + 1 (TF deviation from CS 1.6); OQ-F1..F4 |
| 7 | `p11g-viewmodel-always-mirrored/` (added 2026-11-28 from the human's request) | `tf-base-16` | **ready for human review; no `description.txt` yet** (product-owner to create it from §12 of the design): `cl_righthand` removed, the view-model mirror hard-coded (`tf_viewmodel::kMirrored`), the tracer eye fallback on the right; OQ-G1..G3 |
| 8 | `p11h-shell-ejection-property/` (added 2026-11-28 from the human's request) | `tf-base-17` | **ready** (design and OQ-H1..H2 defaults accepted 2026-11-28; `description.txt` from §12 by the product-owner): a read-only `EjectsShells()` property (shared context + `CBasePlayerWeapon` forwarder), carried to every client in the fire event's `bparam2`; one gated shell path `CBaseGameEvent::EjectShell`; OQ-H1..H2 |
| 9 | `p11i-colt-python/` (added 2026-11-28) | `tf-base-18` | **ready** (design and OQ-I1..I6 defaults accepted 2026-11-28, including the two self-test guards that widen: ammo ID 17, weapon ID 26; `description.txt` from §12 by the product-owner). `weapon_coltpython` (code `colt-python`, ID 26), `.357 Magnum` ammo `357mag` (ID 17, `ammo_357mag`), CS Deagle handling with 6 rounds; no shells, no chamber; both fire sounds renamed (`colt-python.wav`, `fire2_colt-python.wav`, picked at random per shot), `bull_draw/bull_reload.wav` kept as is (human correction); OQ-I1..I6 |
| 10 | `p11j-give-command/` (added 2026-11-28) | `tf-base-19` | **ready** (design and OQ-J1..J4 defaults accepted 2026-11-28; `description.txt` from §12 by the product-owner): `give <code or TF classname>` drops the slot occupant (G behaviour) and gives the new weapon; other arguments keep the legacy `give`; `sv_cheats` read live; OQ-J1..J4 |
| 11 | `p11k-clean-hl-dev-install/` (added 2026-11-28) | none (`hl` only) | **ready** (design and OQ-K1..K4 defaults accepted 2026-11-28; `description.txt` from §12 by the product-owner), **with a hard human gate that still applies: `--apply` on `D:\Games` needs the human's confirmation token at run time; accepting the design is not approval to move files**: a reference scanner plus move-to-quarantine for 133 unused HL weapon, ammo and HEV files in `D:\Games\valve`; restorable; OQ-K1..K4 |
| 12 | `p11l-minimal-valve/` (added 2026-11-28) | `tf-base-20` | **ready** (direction pre-approved 2026-11-28; defaults OQ-L1..L9; `description.txt` from §12 by the product-owner), **with the P11k `--apply` gate**: a second, filter-only `tf_map_filter` list (68 NPC, item, grenade and announcer classes, also enforced in `UTIL_PrecacheOther` and `monstermaker`); cvar `tf_hl_allow` lets a restored group spawn again; the weapon box has no model of its own (no weapon, no box; ammo discarded); scanner v2 with groups, dead code, sentence resolution and `--restore-group`; about 2 460 more files (69 MiB) leave `D:\Games\valve` |

P11h-P11k (added 2026-11-28) run strictly in this order: P11i needs P11h's property; P11j needs two Secondary weapons;
P11k must see P11i's import sources. Their new modules:
- `tf_shells.h` (P11h);
- `colt_python.*`, `weapon_coltpython.*`, `ammo_357mag.*`, `coltpython_fire_event.*` (P11i);
- `tf_weapon_registry.*`, `tf_loadout::DecideGive` (P11j);
- `scripts/assets/hl_unused_assets.py` and `scripts\clean-hl-dev-install.bat` (P11k, in `hl`);
- `tf_map_filter` filter-only list, `TF_FilterBlocks`, `tf_loadout::DecideBoxFate` (P11l, fork), and the scanner v2
  groups with `--restore-group` (P11l, `hl`).

The dependency direction is unchanged.

Each task is its own fork PR (`tf/<slug>` from the previous tag), then an `hl` PR (`features/<slug>`) that
bumps the gitlink. They are sequential: they edit the same files (`player.cpp`, `weapons.cpp`, gamerules),
and P11d needs P11c's weapon to be tested.

## Module map (P11)

| Module | Where (fork) | Role | Task |
|---|---|---|---|
| `tf_map_filter` (new) | `game_shared/weapons/tf_map_filter.{h,cpp}` + `server/entities/tf_removed_item.cpp` | the explicit list of removed HL classnames; `DispatchSpawn` refuses them and counts them | P11a (weapons, ammo), P11b (`item_suit`, `item_battery`) |
| `tf_weapon_assets.h` (new) | `game_shared/weapons/` | the asset path convention as compile-time macros | P11c |
| `tf_ammo` (new) | `game_shared/weapons/tf_ammo.{h,cpp}` | ammo types as data with fixed IDs (`45acp` = 16) | P11c |
| `CHKUSPWeaponContext` (new) | `game_shared/weapons/hk_usp.{h,cpp}` | shared (predicted) USP logic | P11c |
| `CHKUSP`, `CAmmo45ACP` (new) | `server/weapons/weapon_hkusp.*`, `server/entities/ammo_45acp.*` | `weapon_hkusp`, `ammo_45acp` | P11c |
| `CHKUSPFireEvent` (new) | `client/events/hkusp_fire_event.{h,cpp}` | muzzle flash, shoot animation, shell, fire sound | P11c |
| `tf_ballistics` (new) | `game_shared/weapons/tf_ballistics.{h,cpp}` | CS bullet damage and range falloff; CS player hitgroup multipliers | P11c |
| `tf_accuracy` (changed) | `game_shared/weapons/tf_accuracy.cpp` | HL profiles removed (P11a); `kUSP` added (P11c) | P11a, P11c |
| `tf_loadout` (new) | `game_shared/weapons/tf_loadout.{h,cpp}` | default spawn loadout (P11c); slot rules, droppable flag, death-drop selection (P11d) | P11c, P11d |
| Weapon context base (changed) | `game_shared/weapon_context.{h,cpp}` | semi-auto trigger latch, per-weapon empty sound | P11c |
| Player and gamerules (changed) | `server/player.cpp`, `server/gamerules/*.cpp`, `server/weapons.cpp` | HEV removal, ammo registry from `tf_ammo`, spawn loadout, `drop` in SP and MP, slot rule, death drop of both weapons, weaponbox world model | P11b-P11d |
| HUD (changed) | `client/ammo.cpp`, `health.cpp`, `battery.cpp`, `hud_flashlight.cpp`, `hud_crosshair.cpp`, `crosshair_math.h` | no suit gating; armour HUD removed | P11b |
| Self-tests | `client/tf_accuracy_selftest.cpp` (changed), `client/tf_weapons_selftest.cpp` (new in P11a, extended by P11c and P11d) | `TF_DEV_TESTS` | P11a-P11d |
| Dev asset import (new, in `hl`) | `scripts/import-dev-assets.bat` | copies and renames the USP, ammo and HUD assets from local folders into `dist\`, hash-checked | P11c |

Dependency direction: `tf_map_filter`, `tf_weapon_assets`, `tf_ammo`, `tf_ballistics`, `tf_loadout` and
`tf_accuracy` (pure data and functions, in both DLLs) <- weapon contexts <- server entities, client events
and prediction <- HUD. There are no cycles.

## Asset convention (general, binding for every future weapon and ammo type)

Requested by the human on 2026-11-28: "each weapon's models go in models/weapons/<weapon-code>/". Also:
"Rename them to the weapon code ... apply the same naming to any related files such as T-models or
sprites", and the fire sound is `<code>.wav`.

- **Weapon code:** lower case, `a-z 0-9 -`, at most 20 characters (path limit below). Example: `hk-usp`. The
  entity classname is `weapon_` + the code without hyphens (`weapon_hkusp`). This is required, not style:
  `LINK_ENTITY_TO_CLASS` exports a C function named after the classname, which the engine looks up in the game DLL, so
  a hyphen is not a valid identifier there (P11i OQ-I1).
- **Weapon models:** `models/weapons/<code>/<prefix>_<code>.mdl` with prefix `v`, `p`, `w`, for example
  `models/weapons/hk-usp/v_hk-usp.mdl`.
  - Related files keep the same stem. A texture model is `<prefix>_<code>T.mdl`: FWGS derives it from the
    loaded path by stripping `.mdl` and adding `T.mdl` (`engine/common/mod_studio.c:947-956`). Sequence
    groups are `<prefix>_<code>01.mdl` (PrimeXT `gl_studio_draw.cpp:711-716`).
  - Third-party files with other names (the addon ships `v_p228.mdl`) are renamed by the dev-install copy
    step, never in the downloaded folder.
  - Keep the code in the file name as well as in the folder. PrimeXT keys studio materials by the model's base
    file name only (`client/render/gl_studio_init.cpp:517-526`), so two weapons that each had a `v.mdl` would
    share material entries.
- **Weapon sounds played by game code:**
  - The main fire sound is `sound/weapons/<code>/<code>.wav`, referenced as `weapons/<code>/<code>.wav`, for
    example `sound/weapons/hk-usp/hk-usp.wav`.
  - Every other sound is `sound/weapons/<code>/<role>_<code>.wav`, for example `dryfire_hk-usp.wav`.
  - The folder is `sound/`, not `sounds/`: the engine prefixes `DEFAULT_SOUNDPATH "sound/"`
    (`engine/common/com_strings.h:56`).
- **Sounds played by a model's own animation events (5004):** they stay wherever the model has them baked in
  (conflict C1). The import step copies them there.
- **Weapon HUD sprites:** `sprites/weapons/<code>/<role>_<code>.spr`, for example `select_hk-usp.spr`. They are
  referenced from `sprites/weapon_<code without hyphens>.txt` as `weapons/<code>/<role>_<code>` (conflict C2
  keeps the `.txt` flat).
- **Ammo types** use the same pattern under `ammo/`, keyed by the ammo code (the ammo name, for example `45acp`):
  - pickup model `models/ammo/<ammo>/w_<ammo>.mdl` (+ `w_<ammo>T.mdl` if it has external textures);
  - HUD ammo icon `sprites/ammo/<ammo>/hud_<ammo>.spr`;
  - pickup entity `ammo_<ammo>`.

  Weapons that share an ammo type share these files.
- In code, paths come from the macros in `game_shared/weapons/tf_weapon_assets.h` (P11c), never typed by hand.
  The macros are string literals with static storage.
- **Third-party or Valve-derived assets are never committed.** They reach a dev install only through
  `scripts\import-dev-assets.bat`, which checks hashes and writes only under `dist\`. `.gitignore` also blocks
  `content/tactical-force/{models,sound,sprites}/{weapons,ammo}/`.
- **`CLAUDE.md` line** (the human approved it on 2026-11-28, relayed by the coordinator). **Not applied by the
  architect:** an agent-relayed message cannot authorize changes to `CLAUDE.md` or the agent files. The human
  applies it, or tells the main session to. Text, to add under Conventions after "Never commit":

  > - **Weapon assets:** models in `models/weapons/<code>/{v,p,w}_<code>.mdl` (related files such as `T.mdl`
  >   keep the stem); main fire sound `sound/weapons/<code>/<code>.wav`, other sounds `<role>_<code>.wav`; HUD
  >   sprites `sprites/weapons/<code>/<role>_<code>.spr`; ammo types the same under `ammo/<ammo>/`.
  >   Third-party assets reach a dev install only via `scripts\import-dev-assets.bat` and are never committed.

  The "Project wiring — hl" blocks in `.claude/agents/*.md` do not restate the Conventions list, so they need no
  change.

### Does the engine or PrimeXT assume a flat `models/` folder? (checked 2026-11-28)

- **Engine (stock FWGS):**
  - No hard-coded `models/v_`, `p_` or `w_` prefix checks in `engine/` or `ref/`.
  - The path limit is `MAX_QPATH` = **64** on Windows x64 (`common/xash3d_types.h:79`, `XASH_LOW_MEMORY` off).
    `models/weapons/<code>/v_<code>.mdl` is 22 + 2 x len(code) characters, so the code must be at most 20
    characters (`hk-usp`: 34). The texture name `...T.mdl` adds 1 character.
- **PrimeXT:** no flat-path assumption (it uses model indices). Three path-derived behaviours, none blocking:
  1. material keys use the base file name (above);
  2. the TBN cache is written to `cache/<path under models/>.tbn` (`gl_studio_init.cpp:916-920`), which
     creates nested folders. If `SAVE_FILE` does not create them, only the cache is lost. P11c test E12
     checks this;
  3. sequence groups are looked up beside the model, which works when nested.
- **Conflict C1 (sounds baked into the model):** the addon's `v_` model plays its reload and draw sounds from
  `weapons/CustomOffensive/usp_compact/*.wav`. These are copied to that baked path. They **do not clash**
  with the fire sound `weapons/hk-usp/hk-usp.wav`: it is a different folder, and the fire sound is played by
  the event code, not by the model. A weapon code cannot equal `CustomOffensive` (codes are lower case).
- **Conflict C2 (HUD list file):** the client loads `sprites/<classname>.txt` from the sprites root
  (`client/ammo.cpp:66`), so that one file stays flat.

## Cross-cutting (P11)

- **Reference sources (the same pins as P10a):**
  - [RGD] ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`: `wpn_usp.cpp`, `weapons.h`, `player.cpp`,
    `ammo.cpp`.
  - [CSC] cs16-client `4120cba6ca205bed0e0b5e02a9ed51e08d73b080`: `ev_cs16.cpp`.
  - The local install `C:\Games\Counter-Strike Half-Life Edition` was used only to check the stock models,
    sounds and sprites. Its launcher DLLs suggest a third-party repack, so the numbers come from [RGD].
- **Map entity filter (P11a):** removed HL classnames are refused explicitly by the game at spawn, not left to
  the engine's "No spawn function" path. Developer mode logs the count. Entities still used by maps
  (`monster_tripmine`, `monster_snark`, `func_tankrocket` / `rpg_rocket`) are not on the list.
- **IDs:** HL weapon IDs 1-15 and HL ammo IDs 1-12 are never reused. TF weapon IDs start at 16 (`weapon_hkusp`
  = 16, CS's `WEAPON_USP`). TF ammo IDs start at 16 (`45acp` = 16). P11i adds `weapon_coltpython` = 26 (CS `WEAPON_DEAGLE`) and `357mag` = 17.
- **Configuration:**
  - new env vars `TF_USP_ADDON_DIR` and `CS_ROOT`, plus the existing `HL_ROOT`, read by the import script (P11c);
  - new server cvar `tf_weapon_staytime` (P11d);
  - no secrets.
- **Testing:** `TF_DEV_TESTS` self-tests (`tf_accuracy_selftest` changed, `tf_weapons_selftest` new) plus logged
  smoke runs (an SP map, and a listen server with a second client).
- **Licensing:** the downloaded addon has no licence file.
  - Its `readme.jpg` credits Bullet_head, Millenia, **Hidden Path Entertainment (animations, i.e. CS:GO)**,
    **Ritual Entertainment (arm model, i.e. CS:CZ)**, Yamantaka, ViperL33T, FunnkyHD and Tenryuu.
  - It says "Replace P228" and grants no permission to redistribute.
  - It is for dev installs only. The ammo pickup model and the HUD sprites are Valve content and also
    dev-only.
  - **OQ-P5 is resolved (human, 2026-11-28): personal/home use. Valve-derived and addon assets stay dev-install only; no task for redistributable assets.** Never committing Valve/CS content and the import-script approach are unchanged.
