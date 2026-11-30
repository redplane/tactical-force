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

---

# P11n / P11p / P11o — test map `fy_dust_c11`, CS movement speeds and the AWP (added 2026-11-29)

Added by the architect on 2026-11-29 from the human's requests (relayed by the coordinator). No `description.txt` exists
yet for any of the three tasks; the product-owner creates them from §9 (P11n), §9 (P11p) and §12 (P11o) of the designs,
and adds P11p as a task (the split of the human's OQ-W15 answer, confirmed by the human on 2026-11-29). All three
designs are final (2026-11-29). `goal.md` and `features.md` are product-owner files and were not edited (proposed F11.14, F11.16 and
F11.15). P11m (F11.13) is not listed in
the P11 table above; its design is in `p11m-colt-shot-recovery/`.

| Order | Task folder | Fork tag | Status |
|---|---|---|---|
| 13 | `p11n-fy-dust-c11/` | none (`hl` only) | **ready** (approved 2026-11-29; OQ-N1..N4 defaults accepted); no test changes |
| 14 | `p11p-cs-move-speed/` | `tf-base-22` (from `tf-base-21`) | **final, ready** (2026-11-29): base speed 250 minus a per-weapon penalty, walking floor 120 (human speed model, 2026-11-29, revision 2); USP, Colt and no weapon 250; separate task confirmed (OQ-S0); top speed only (OQ-S3); no existing test changes |
| 15 | `p11o-awp/` | `tf-base-23` (from `tf-base-22`) | **merged, as built (revision 6, 2026-11-29)**: fork PR #23 (`3df571b`, `tf-base-23`), hl PR #33 (`6e2f61e`). Every OQ resolved; five existing self-test changes approved (the four of OQ-W14 plus the AWP branch of `TestBoxFate`). Human scope changes during implementation (2026-11-29): reticle sprite `scope_awp.spr` (`TF_SCOPE_ADDON_DIR`, import row 54), no code-drawn lines, both crosshairs hidden while scoped, blur of the scope overlay only (world and HUD sharp), opacity floor 0.25 |

Order: P11n (the test map, `hl` only) and P11p (fork) are independent; P11o needs both. It is tested on the map,
overrides P11p's per-weapon speed, and extends `scripts\import-dev-assets.bat` after P11n (28 → 36 → 54 rows as built: P11o added the reticle row 54).

## Module map (P11o, fork)

| Module | Where | Role |
|---|---|---|
| `tf_scope` (new, pure, both DLLs) | `game_shared/weapons/tf_scope.{h,cpp}` | per-weapon scope data (`ScopeDef` rows keyed by weapon ID: zoom FOV, hip-crosshair rule, view-model hiding, resume-after-shot, blur strength) and the pure rules (`ToggleFov` one level, `AccuracyMode` scoped/unscoped, `IsSteady`) |
| `CAWPWeaponContext` (new) | `game_shared/weapons/awp.{h,cpp}` | shared, predicted AWP logic; `m_fResumeZoom` in `weapon_data_t.iuser3` |
| Weapon context base (changed) | `game_shared/weapon_context.{h,cpp}` | `virtual ItemPostFrameBegin()` hook (default no-op) |
| `CAWP`, `CAmmo338Mag` (new) | `server/weapons/weapon_awp.*`, `server/entities/ammo_338mag.*` | `weapon_awp`, `ammo_338mag` |
| AWP events (new) | `client/events/awp_fire_event.*`, `awp_zoom_event.*` | fire (animation, tracer, sound, delayed shell) and the zoom click |
| `tf_delayed_shells` (new) | `client/tf_delayed_shells.{h,cpp}` | a small per-frame queue for shells ejected after a delay (bolt action) |
| `CHudSniperScope` + `scope_math` (new) | `client/hud_sniper_scope.*`, `client/scope_math.*` | CS-layout overlay: code-drawn circle and surround plus the `scope_awp.spr` reticle (no code-drawn lines); the movement blur applies to the overlay only, as 6 pre-blurred copies with an opacity floor of 0.25 (`kMinOpacity`, `BlendBlurredAlpha`); drawn from `CHud::Redraw` before the `hud_draw` check; no shader, works on any renderer; `TF_ScopeOverlayActive`, `TF_ScopeHidesViewModel` |
| PrimeXT client renderer (changed, fork) | `client/render/gl_studio_draw.cpp` | the view model is skipped while scoped. **As built (human change 2026-11-29) there is no scope blur in the renderer**: the full-screen `RenderScopeBlur` (`gl_postprocess.cpp`) and an intermediate overlay pass (`gl_scope_overlay.cpp`, `glsl/common/scope_overlay_*`, hooks in `gl_backend`/`gl_rmisc`/`gl_local`) were built and removed. **Engine untouched** |
| `tf_speed` + `GetSpeedPenalty` (new, **P11p**) | `game_shared/weapons/tf_speed.{h,cpp}`, `game_shared/weapon_context.h`, `server/player.cpp`, `client/weapon_predicting_context.cpp` | CS movement (human speed model, 2026-11-29): top speed = clamp( base 250 − `GetSpeedPenalty()`, walking floor 120, 250 ); weapons declare a penalty, never an absolute speed (USP/Colt/no weapon 0 → 250); dead/observer no clamp; derived every frame after the weapon think on the server (`pfnSetClientMaxspeed`) and in prediction (`m_playerState.maxSpeed`); the existing `clientmaxspeed` clamp in `playermove.cpp` applies it. `sv_maxspeed` stays 320 (as in CS). **P11o** declares the AWP penalty 40 / 100 zoomed (→ 210 / 150) |
| Scope overlay and `hud_draw` (P11o) | `client/hud_redraw.cpp` | the overlay is drawn before the `hud_draw` gate (human, 2026-11-29); the view model is hidden while zoomed (human requirement, 2026-11-29). Only the overlay ignores `hud_draw` (OQ-W18 resolved: (a), no P11q); the rest of the HUD, F10.4 and its self-tests are unchanged |
| Crosshair (changed) | `client/crosshair_math.*`, `client/hud_crosshair.cpp` | trailing `VisState::hipHidden` (no crosshair unscoped for sniper rows) and `VisState::scopeActive` (stock and dynamic crosshairs hidden while scoped) |

Dependency direction is unchanged: `tf_scope`, `tf_accuracy`, `tf_ammo`, `tf_ballistics` (pure) ← weapon contexts ←
server entities, client events, prediction ← HUD ← renderer hooks (the renderer only reads the HUD's exported state).

## Cross-cutting (P11n / P11o)

- **IDs:** `weapon_awp` = 18 (CS `WEAPON_AWP`), `338mag` = ammo ID 18, `BULLET_PLAYER_338MAG` appended.
- **Movement (P11p, human 2026-11-29):** base 250 minus the held weapon's penalty, never below the walking floor 120 (400 × `cl_movespeedkey` 0.3), replaces HL's 320 through `pev->maxspeed`; no engine, cvar or cfg change; [RGD] `player.cpp` `ResetMaxSpeed` and `weapons.h` `*_MAX_SPEED` are the references.
- **Configuration:** new import-script env vars `TF_MAP_FY_DUST_DIR` (P11n), `TF_AWP_ADDON_DIR` and `TF_SCOPE_ADDON_DIR` (P11o; the reticle pack, added 2026-11-29); the CS install's
  `valve\models` is read through a `%CSV%` variable that the P11k scanner ignores. Game side: only the `TF_DEV_TESTS`
  cvar `tf_dev_scope_blur` (clamped to [0.25, 6], never 0). Release builds have no setting that affects the scope blur. No secrets.
- **References:** [RGD] adds `wpn_shared/wpn_awp.cpp` and `weapontype.h`; [CSC] adds `cl_dll/hud/sniperscope.cpp`,
  `cl_dll/events/event_awp.cpp` and `cl_dll/ammo.cpp` (no crosshair for snipers, lines 1611-1615), at the same pins.
- **Assets:** the map, `cs_dust.wad` and the `blue` sky (CS) and the AWP download plus CS sounds, sprites, the shell and the
  `w_9mmARclip` pair (from the CS install's `valve`), and the third-party reticle `scope_awp.spr` (P11o, 2026-11-29) are
  dev-install only, hash-pinned in `import-dev-assets.bat`.
- **Recorded deviations from CS (P11o):** no wall penetration; stance/movement tiers blended (P10a) instead of stepped;
  2.9 s reload; CS move speeds on a CS base (P11p); one zoom level; dry fire keeps the zoom; the movement blur of the scope overlay (TF's own rule; the world stays sharp).

## Module map (P12, fork) — designed 2026-11-29

Design approval for P12a-P12e came in advance from the human on 2026-11-29 ("just do, I only care about the final result"),
relayed by the main session. Details are in each task's `architecture-design.md`.

| Module | Where | Responsibility |
|---|---|---|
| `hud_style` (new, pure, client) + `HUD_DrawBackingBox` | `client/hud_style.{h,cpp}`, `client/hud_style_draw.cpp` | **P12a**: soft-white default (235/235/235), the one-time reset driven by the archived cvar `tf_hud_color_rev`, the health/ammo backing-box geometry (pad, radius 8 px at 1080 lines, gradient 96 → 32 grey, alpha 153) drawn with `pfnFillRGBABlend` (normal blending; `FillRGBA` is additive) |
| Minimap (changed) | `client/hud_minimap.cpp` | **P12b**: the N/E/S/W letters and their discs are no longer drawn |
| `tf_magazines` (new, pure, both DLLs) | `game_shared/weapons/tf_magazines.{h,cpp}` | **P12c**: DefaultMagazines per weapon (default 5, AWP 3, one table row per exception), the capped grants for a new weapon and a new duplicate, and `DecidePickup` (P11d's slot rule extended: a new duplicate gives ammo only, a dropped duplicate stays refused). "New weapon" = `m_iDefaultAmmo > 0` |
| `CM3WeaponContext` + `tf_shotgun_reload` (new) | `game_shared/weapons/m3.{h,cpp}`, `tf_shotgun_reload.h` | **P12d**: the M3 (ID 21) and a reusable pure shell-by-shell reload state machine (phase in `m_fInSpecialReload`, interrupt in `weapon_data_t.iuser3`) |
| `tf_ballistics` (changed) | `game_shared/weapons/tf_ballistics.{h,cpp}` | **P12d**: `Falloff::Linear` (trailing `BulletDef` fields) for the 12-gauge pellet: 15 to 590 u, linear to 1 at 1969 u, 1 to 3000 u |
| `tf_pellets` (new, pure) + both weapon layers | `game_shared/weapons/tf_pellets.h`, `server/server_weapon_layer_impl.cpp`, `client/client_weapon_layer_impl.cpp` | **P12d**: independent seeds per pellet; pellet 1 keeps today's seeds, so one-bullet weapons are unchanged |
| `tf_armoury` (new, pure) + `CArmoury` | `game_shared/weapons/tf_armoury.{h,cpp}`, `server/entities/armoury_entity.{h,cpp}` | **P12e**: item 10/11/25/29 → AWP/M3/USP/Colt, `count`, touch decision, removal tally and its one summary line; `CBasePlayer::TF_GiveNewItem` gives a weapon and reports whether anything was taken |

| `hud_panels` (new, pure, client) + `hud_panels_draw.cpp` | `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp`; `tf_weapon_registry` gains `hudName` | **P12f** (designed 2026-11-29, pre-approved): AC/HP panel bottom-left, AMMO panel bottom-right (margin 16 px at 1080 lines). HL's 320-set digits (12x16, 66.7 % of P12a's) with a 5x7 code font for labels and the weapon name. Weapon strip (short name + `weapon` selection sprite) above the AMMO row. No "\|" divider next to HP (human), " / " between clip and reserve. The pick-up history and the secondary-ammo rows move above the panel. Replaces P12a's `HealthContent`/`AmmoContent`. Dev-only `tf_test_hurt` |
| `tf_trigger_mode`, `tf_shoot_anim`, `tf_reload_gate` (new, pure, both DLLs) + `CBaseWeaponContext` | `game_shared/weapons/tf_trigger_mode.h`, `tf_shoot_anim.h`, `tf_reload_gate.h`, `game_shared/weapon_context.{h,cpp}`; `tf_weapon_registry` gains `triggerModes` | **P12i** (designed 2026-11-29, pre-approved): trigger modes Semi 1 / Full-Auto 2 (named `TriggerMode`, not to be confused with `tf_accuracy::FireMode`), a supported mask + default per weapon type (constructor + registry), a private current mode per instance; Semi latches after every attack (the M3 stops repeating). A reload starts only when the shoot animation (`( n − 1 ) / fps` of the real view-model sequence) has ended; an earlier R is queued and cancelled by `Holster`/`DefaultDeploy`. Networked in the free `weapon_data_t` fields `m_flNextReload` (timer), `m_fInZoom` (queue), `m_iWeaponState` (mode); `delta.lst` unchanged. Dev-only `tf_dev_trigger` |
| `hud_glyph_bake` (new, pure, client) + `hud_panels` (changed) | `client/hud_glyph_bake.{h,cpp}`, `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp`, `client/ammo.{h,cpp}` | **P12j** (designed 2026-11-29, pre-approved): the health cross and suit icons replace the "HP"/"AC" labels; both corner panels scale with one shared row height R = round(screen height x hud scale / 22.5), shrunk together until the worst-case panels fit 25 % of the screen width and height. Digits, slash and icons are decoded from the `.spr` files and area-resampled on the CPU to their exact pixel size, uploaded as nearest-filtered textures and drawn 1:1 in real screen pixels with TriAPI (integer ratios reduce to exact pixel replication). Ink-centred per glyph from measured ink boxes; Valve `hud.txt` untouched |

Dependency direction is unchanged: pure tables and rules (`tf_ammo`, `tf_ballistics`, `tf_accuracy`, `tf_magazines`,
`tf_shotgun_reload`, `tf_armoury`) ← weapon contexts ← server entities, client events and prediction ← HUD.

## Cross-cutting (P12)

- **IDs:** `weapon_m3` = 21 (CS `WEAPON_M3`), `12gauge` = ammo ID 19, `BULLET_PLAYER_12GAUGE` appended.
- **Fork tags, in order:** P12a and P12b both branch from `tf-base-23`; the first merged is `tf-base-24`, the second merges
  `master`, re-tests and is `tf-base-25` (recommended: P12b first). Then P12c `tf-base-26`, P12d `tf-base-27`, P12e
  `tf-base-28`, each branched from the previous tag. Each `hl` PR bumps the gitlink in the same order.
- **Configuration:** one archived client cvar `tf_hud_color_rev` (P12a); one import-script env var `TF_M3_ADDON_DIR` (P12d);
  one `TF_DEV_TESTS`-only server command `tf_dev_armoury` (P12e). No secrets.
- **Assets:** the M3 download plus CS's `m3_insertshell.wav`, `dryfire_rifle.wav`, HUD sheets, `shotgunshell.mdl` and the
  `w_shotbox` pair (CS install's `valve`), dev-install only, hash-pinned; the import goes from 54 to 67 files and installs
  the M3 all-or-nothing.
- **Existing tests:** P12c changes the approved spawn-reserve check (24 → 60). P12d would fail five existing "no other ID"
  guard assertions by design; they are listed in P12d's R1 and are **not** changed until the human confirms (P12d is
  BLOCKED on that confirmation only). P12a, P12b and P12e change no existing test.
- **References:** [RGD] adds `wpn_shared/wpn_m3.cpp`, `weapons.h:79-110` (`ArmouryItemPack`), `weapons.cpp:1576-1631`
  (shotgun reload), `:2477-2860` (`CArmoury`); [CSC] adds `cl_dll/events/event_m3.cpp`, at the same pins.
- **Recorded deviations from CS (P12d/P12e):** 6 pellets with a linear damage curve; the TF reload interrupt; carry 40;
  no M3 tracer; armouries refill only on a map restart; unmapped armoury items are removed.

---

# P12p-P12s — firing mode on drop and armoury, scoped-weapon framework, AUG A2, AR-10 (added 2026-11-29)

Added by the architect on 2026-11-29 from the human's request (relayed by the main session; no product-owner pass). Each
folder has a `description.txt` marked **DRAFT** for the product-owner or the human, and an `architecture-design.md`.
`goal.md` and `features.md` are product-owner files and were not edited (suggested rows F12.13-F12.17).

| Order | Task folder | Fork tag | Status |
|---|---|---|---|
| 1 | `p12p-fire-mode-drop-and-armoury-default/` | `tf-base-40` (from `tf-base-39`) | **ready, developer started 2026-11-29** (OQ-P1, OQ-P2 approved): requirement 3 already holds by construction (same weapon entity in the box); the task adds the evidence, pick-up/drop logs and a rule-R fix path; requirement 4 = pure `tf_trigger::ArmouryMode` (Full-Auto > Semi > own default) applied only in the armoury path; no existing test changes |
| 2 | `p12q-scoped-weapon-framework/` | `tf-base-41` | **ready**: `CScopedWeaponContext` extracted from the AWP; `tf_scope` rows gain `zoomSelectsTier`, `reticleSprite`, `zoomSound`; per-weapon reticle cache; shared `events/scopezoom.sc` replaces `awpzoom.sc`; virtual `WriteNetExtra`/`ReadNetExtra` replaces the id chains (today a second scope row would `std::terminate` in `As<CAWPWeaponContext>()`); `WeaponClass` in the registry with the checked rule "only sniper rifles hide the crosshair unscoped"; AWP unchanged; no existing test changes |
| 3 | `p12r-aug-a2/` | `tf-base-42` | **ready** (human 2026-11-29: the 5 existing self-test changes of §8.1 and OQ-R1..R7 at the defaults approved): `weapon_auga2` id 19, MarksmanRifle, Semi + Full-Auto (default FA), FOV 55, CS AUG handling (Rifle kind, CS kick), 5.56 NATO, armoury item 7 (4 of them on `fy_dust_c11`); import 82 → 96 |
| 4 | `p12s-ar-10/` | `tf-base-43` | **ready** (human 2026-11-29: the 5 existing self-test changes of §8.1 approved; OQ-S3 = 30 + 1, the other OQ-S at the defaults): `weapon_ar10` id 20, SniperRifle, Semi only, 30 + 1 chambered round (human, 2026-11-29, OQ-S3), FOV 40 one level, CS SG550 handling (Settle kind reproduces the CS time-based accuracy exactly), 5.56 NATO, armoury item 21; import 96 → 108 |

Order is strict: P12q needs P12p's tag only as a base (no code dependency), P12r needs P12q's framework and P12p's armoury
rule, P12s shares P12r's files. Each is a fork PR (`tf/<slug>`) then an `hl` PR (`features/<slug>`) bumping the gitlink.

## Module map (P12p-P12s, fork)

| Module | Where | Role | Task |
|---|---|---|---|
| `tf_trigger::ArmouryMode` | `game_shared/weapons/tf_trigger_mode.h` | the mode of a weapon taken new from an armoury | P12p |
| `CBasePlayer::TF_GiveNewItem( classname, armouryMode )` | `server/player.cpp` | sets the armoury mode between spawn and touch | P12p |
| `tf_scope` (changed) | `game_shared/weapons/tf_scope.{h,cpp}` | rows + reticle, zoom sound, tier rule; `DecideZoomResume` moved from `awp` | P12q |
| `CScopedWeaponContext` (new) | `game_shared/weapons/tf_scoped_weapon.{h,cpp}` | zoom toggle, drop on holster/reload, drop-and-resume, resume flag in `iuser3` | P12q |
| `WeaponNetExtra` + virtual hooks | `game_shared/weapon_context.h` | weapon-owned `iuser3`/`fuser2`/`fuser3`, no id chains | P12q |
| `WeaponClass` | `game_shared/weapons/tf_weapon_registry.{h,cpp}` | pistol, shotgun, rifle, marksman rifle, sniper rifle; `HidesHipCrosshair` | P12q |
| `CScopeZoomEvent`, reticle cache | `client/events/scope_zoom_event.*`, `client/hud_sniper_scope.cpp`, `scope_math` | one zoom click for every scope; one reticle set per weapon | P12q |
| `CAugA2WeaponContext`, `CAugA2`, AUG event | `game_shared/weapons/aug_a2.*`, `server/weapons/weapon_auga2.*`, `client/events/auga2_fire_event.*` | the AUG A2 | P12r |
| `CAR10WeaponContext`, `CAR10`, AR-10 event, `tf_recoil::CsSniperPunch` | `game_shared/weapons/ar10.*`, `server/weapons/weapon_ar10.*`, `client/events/ar10_fire_event.*`, `tf_recoil` | the AR-10 | P12s |

Dependency direction unchanged: pure tables/rules ← weapon contexts (now via `CScopedWeaponContext` for scoped weapons) ←
server entities, client events, prediction ← HUD ← renderer hook.

## Cross-cutting (P12p-P12s)

- **IDs:** `weapon_auga2` = 19, `weapon_ar10` = 20 (lowest free in [16, 32); CS 8 and 13 are in the HL range). Bullets
  `BULLET_PLAYER_556NATO_AUG` = 15 (32 dmg), `BULLET_PLAYER_556NATO_AR10` = 16 (70 dmg). No new ammo type (5.56 NATO,
  P12o-B; OQ-S1). Armoury items 7 (AUG, retail CS) and 21 (SG550, ReGameDLL).
- **Scoped weapons (P12q rule):** shared = overlay look, the row's reticle, overlay-only movement blur, view model hidden,
  both crosshairs hidden, zoom click, one zoom level, zoom dropped on reload/holster/death. Per weapon = FOV, drop-and-resume
  after a shot (AWP yes; AUG, AR-10 no, as CS), zoomed speed penalty (AWP, AR-10 yes; AUG no, as CS), whether the zoom
  selects the accuracy tier (snipers yes; AUG no). OQ-Q1: this split was approved by the human on 2026-11-29 (OQ-Q2 black reticles and OQ-Q3 the AUG's own marksman-rifle class also approved).
- **Crosshair rule:** only `WeaponClass::SniperRifle` hides the dynamic crosshair when not zoomed (AWP, AR-10); the AUG
  (MarksmanRifle) shows it. Checked by a self-test over every registry row.
- **Configuration:** new import-script env vars `TF_AUG_ADDON_DIR`, `TF_AUG_SOUND_DIR` (P12r), `TF_AR10_ADDON_DIR` (P12s);
  `TF_SCOPE_ADDON_DIR` and `CS_ROOT` reused. No new cvars. No secrets.
- **Assets:** AUG models (no licence file), CS RED AUG sounds, AR-10 pack (credits file, no licence), two reticles from the
  high-resolution scopes pack, CS HUD sheets `640hud14/15`, CS `zoom.wav`/`dryfire_rifle.wav`: dev install only,
  hash-pinned, all-or-nothing blocks; import 82 → 96 → 108 files. Every source WAV was checked: no truncated `data` chunk
  (no repair needed). The AR-10 draw sound `sbr_forearm.wav` baked into its model is missing from the pack (OQ-S7).
- **Existing tests:** P12p and P12q change none. P12r and P12s each need five existing self-test changes (mode-table row
  count, profile-id exceptions, world-model guard, armoury counts and unmapped-item lists); listed in their §8.1 and
  approved by the human on 2026-11-29.
- **References:** [RGD] adds `wpn_shared/wpn_aug.cpp`, `wpn_shared/wpn_sg550.cpp`, `weapons.h:754-771, 1982-1994`,
  `weapons.cpp:2485, 2501, 2664, 2678`; [CSC] adds `cl_dll/events/event_aug.cpp`, `event_sg550.cpp`; same pins.

# P13b-P13e — HK MP7, FN P90, Dragunov, back weapon (added 2026-11-30)

Request from the human on 2026-11-30, sent straight to the architect (no product-owner pass): the task folders and
`description.txt` files are **DRAFTS** that need product-owner review and human approval. Item 1 was corrected the same day:
the "mp5navy" is an **HK MP7**, and it still takes the armoury slot. Order and tags:

| Task | Content | Depends on | Tag |
|---|---|---|---|
| P13b `p13b-mp7` | `weapon_mp7` (id 22), CS MP5 Navy damage 26 / 0.84, armoury item 0, new `SubmachineGun` class, ammo `46x30` (id 21) | P13a, P12z | tf-base-52 |
| P13c `p13c-p90` | `weapon_p90` (id 23), CS P90 damage 21 / 0.885, armoury item 2 (OQ-P1), ammo `57mm` (id 22) | P13b | tf-base-53 |
| P13d `p13d-dragunov` | `weapon_dragunov` (id 24 = CS G3SG1), CS G3SG1 damage 80 / 0.98, armoury item 9, sustained 65 / 5 / 1.5, ammo `762nato` (id 23), scope row | P13c, P12q, P12s, P12u | tf-base-54 |
| P13e `p13e-back-weapon` | the w_ model of the carried, non-active primary on the player's back | P12z, P11d, (P13d for placement rows) | tf-base-55 |

## Module map (P13, fork)

| Module | Files | Role |
|---|---|---|
| `CMP7WeaponContext`, `CMP7`, MP7 event | `game_shared/weapons/mp7.*`, `server/weapons/weapon_mp7.*`, `client/events/mp7_fire_event.*` | the MP7 (Shots profile, CsKickBack, suppressed) |
| `CP90WeaponContext`, `CP90`, P90 event | `game_shared/weapons/p90.*`, `server/weapons/weapon_p90.*`, `client/events/p90_fire_event.*` | the P90 |
| `CDragunovWeaponContext`, `CDragunov`, event | `game_shared/weapons/dragunov.*`, `server/weapons/weapon_dragunov.*`, `client/events/dragunov_fire_event.*` | the Dragunov (`CScopedWeaponContext`, Settle profile, CsSniperPunch) |
| `WeaponClass::SubmachineGun` | `tf_weapon_registry`, `tf_player_anim` (set with hip = deploy extension, reload pose) | SMG class: crosshair shown, CS `mp5` / `carbine` poses |
| `tf_back_weapon` | `game_shared/weapons/tf_back_weapon.*` | pure rule (`Decide`) and placement table |
| back-weapon client | `client/tf_back_weapon_draw.*`, hook in `client/render/gl_studio_draw.cpp` follow branch | one persistent follow entity per player slot, root = the parent's `Bomb` bone × placement |

Data rows added per weapon (unchanged pattern): `tf_ammo`, `tf_ballistics`, `tf_accuracy` (profile, plus `SustainedFor` for the
Dragunov), `tf_carry`, `tf_weapon_registry`, `tf_armoury` (appended rows), `tf_scope` (Dragunov), `tf_back_weapon` (P13e, one
row per primary).

## Cross-cutting (P13)

- **IDs:** weapons 22, 23, 24 (24 = CS G3SG1; CS 19 and 30 are taken by the AUG and the dev primary). Ammo 21 `46x30`,
  22 `57mm`, 23 `762nato`. Bullets 17, 18, 19 appended to `Bullet`. Armoury items 0, 2, 9 (retail CS items: fy_dust_c11 has
  4 × item 0 and 2 × item 2, no item 9).
- **Damage sources:** [RGD] ReGameDLL_CS `1f16a7f2` re-fetched and read 2026-11-30: MP5 Navy `weapons.h:596-597` 26 / 0.84,
  P90 `weapons.h:1564-1565` 21 / 0.885, G3SG1 `weapons.h:1015-1016` 80 / 0.98. The armoury numbering is
  `weapons.h:81-110` and the item rows are `weapons.cpp:2657-2686`.
- **Sustained-fire rule:** MP7 and P90 use the defaults (1 / 70 / 1.5). The Dragunov sets all three explicitly: 65 / 5 / 1.5
  (stable time = the AR-10's `AR10_ACCURACY_STABLE_TIME` 1.5 s), with a `SustainedFor` row.
- **FGD:** items 0, 2 and 9 are relabelled `[TF]` and the header comment is updated; the file stays CRLF.
- **Network:** P13e adds `iuser4` (5 bits) to `entity_state_player_t` in `game_dir/delta.lst`: the back weapon id. No other new
  network field. The weapons reuse the `WriteNetExtra` pattern.
- **Configuration:** import-script env vars `TF_MP7_ADDON_DIR`, `TF_P90_ADDON_DIR`, `TF_DRAGUNOV_ADDON_DIR`; client cvars
  `tf_backweapon` (archived) and `tf_backweapon_debug`; dev-only `tf_dev_backweapon_ofs/ang/print`. No secrets.
- **Assets** (third-party, dev install only, hash-pinned, all-or-nothing blocks, renamed to the code convention): MP7 pack (a
  TMP-based CZ compile with internal names `*_tmp.mdl`; no fire sound; v_ attachments parked 200 units away, which is why it is
  suppressed with no tracer, OQ-M6); P90 pack (all baked sounds present; 4.7 s fire sound); Dragunov Model-1 (w_ is a p_-type
  model; no reload sounds; the baked `g3sg1_boltpull.wav` is missing from CS too). CS install: HUD sheets 640hud1/2/4/5/7/12/13,
  `tmp-1.wav`, `g3sg1_clip*.wav`, `g3sg1_slide.wav`, `zoom.wav`, `dryfire_rifle.wav`, `pshell`/`rshell`. Scopes pack:
  `scope_g3sg1.spr`.
- **Existing tests:** P13b, P13c and P13d each change the registry, ammo and armoury count guards and the unmapped-item lists
  (listed in each design's §8.1, BLOCKED until the human confirms). P13e changes none.
- **Gaps for the human:** class names and codes (OQ-M1, OQ-D1), MP7 damage (OQ-M2), P90 armoury and damage (OQ-P1/P2), the
  meaning of "accuracy the same as ar-10" (OQ-D2), suppressed MP7 (OQ-M6), the Dragunov zoom levels and reticle (OQ-D3/D4), and
  back weapon scope (OQ-B1). Each was resolved at its recommended default on 2026-11-30 (see "Resolutions" below).
- **CLAUDE.md convention (approved 2026-11-30, added by the developer in P13e):** "A new Primary-slot weapon adds a `tf_back_weapon` placement row."

## Resolutions (P13, human 2026-11-30, "approves", relayed by the coordinator)

Every P13 open question is resolved at the recommended default, as recorded in §14 of P13b-P13d and §13 of P13e. The approved
answers are: `weapon_mp7` / item 0 / 26 / 0.84 / `46x30` / suppressed; P90 with armoury item 2 / 21 / 0.885 / the pack's fire
sound; `weapon_dragunov` / item 9 / sustained 65-5-1.5 with the G3SG1 spread / FOV 40 / the 556 px reticle / 3.5 s / 10 + 1 (see the change below);
back weapon on the primary slot only with `tf_backweapon` on by default. The existing self-test changes of each §8.1 are
approved. The task split and the four `description.txt` files are approved, with no product-owner pass wanted. The CLAUDE.md
convention "a new Primary-slot weapon adds a `tf_back_weapon` placement row" is approved and lands in the P13e PR (developer).
All four tasks are **ready**: P13b, then P13c, then P13d, then P13e.

Change (human, 2026-11-30, relayed by the coordinator; supersedes the approved OQ-D8): "For dragoonov, it has 10 bullets in clip
with bullet in chamber support. All weapons I mention in this task support bullet in chamber". The Dragunov magazine is **10**,
chambered **10 + 1**. Derived in P13d: default give 10, ammo box 10, DefaultCarry 30 (3 magazines); MaxCarry 90 (CS) unchanged,
kept by the human ("keep 90", F-1 resolved, P13d §14). All three new weapons keep the chambered round: MP7 30 + 1, P90 50 + 1 (unchanged). No other
value depended on the 20-round magazine.

# P13g — reload poses and back-weapon fit (added 2026-11-30, given directly by the human)

| Task | Content | Depends on | Tag |
|---|---|---|---|
| P13g `p13g-reload-anim-back-fit` | third-person reload pose for every weapon (pistols and M3 had none), timed to the reload; back weapons solved flat on the back from the meshes | P13f, P13e, P12z, P12d | tf-base-57 |

Root causes (measured; details in the task design):
- **Reload pose missing:** `DefaultReload` asks for `PLAYER_RELOAD` only when `tf_player_anim::ForClass` has a set, and the Pistol and
  Shotgun classes have none. The M3's shell-by-shell reload never asks at all.
- **Reload timing:** the pose plays at rate 1 and ends at the sequence end or the reload end, whichever comes first. A jump cuts it, and
  the player `framerate` is networked with a 1/64 step.
- **Back fit:** the P13f angle triples do not match PrimeXT's `matrix3x4( origin, angles )` convention, so every w_ model stands
  edge-on: 9.8 to 43.7 units deep toward the back, against a 2.4 to 4.0-unit thickness (the MP7 sticks out about 10 units). The rows
  were checked only by a bounding-box centre against a constant plane (x = -11, the lower-back value). The w_ boxes themselves equal
  the meshes.

Module map additions: `client/tf_back_fit.{h,cpp}` (pure: skinning, back-plane fit, gap measure, placement solve, `AxesOf`);
`tf_player_anim` reload-rate maths and `HasReloadPose`; `tf_shotgun_reload::PlannedDuration`; the player reload-pose clock
(`m_flTfReloadPoseEnd`).

Cross-cutting: `game_dir/delta.lst` player `framerate` multiplier 64 → 256; `tf_backweapon_debug 4` and the dev command
`tf_dev_backweapon_solve`. No existing self-test changes. Status: **ready** (defaults G1-G7 recorded in the design).

Change to P13g (human, 2026-11-30, relayed by the coordinator): "as I inspect, the primary weapon (dragonoov, ...) was displayed diagonal, I
want it to be attached straight vertically on the right of player model's back". The back weapon now hangs **vertically** on the
**right half** of the back:
- **Orientation:** flat on the back, long axis within 3° of the upper-back axis (Spine1 → Neck), **muzzle up**.
- **Lateral:** centre max( 4.5, 0.5 + half-width ) u right of the spine, stepped toward the spine until the right arm clears, never below
  2 u right.
- **Vertical:** centre at mid-torso, bottom ≥ knee + 2 u, top ≤ head top + 4 u.
- **Long axis:** taken from the mesh's in-plane principal axis, because several w_ models lie diagonally in their own plane.

The gap, depth and contact criteria are kept (contact is counted between the hip and shoulder lines). New criteria: verticality and right
half. Right-arm clip ≤ 0.5 u in every pose. A known limit: crouched thigh overlap ≤ 6.5 u for guns hanging past the hip. Details: P13g
design §3.3, §10 G6 and G8-G11, §13. The reload part of P13g is unchanged.

Second change to P13g (human, 2026-11-30, relayed by the coordinator): "the weapon is like floating at the back, the weapon's barrel must
be leaned toward to player's head, it is not just point straight to the sky".
- **Orientation:** the vertical axis is replaced by a **sling line** from the right hip (8 u right of the spine, hip line) to behind the
  head (1.5 u right, 5 u above the neck): about 16° of lean, muzzle up behind the head or neck, flat on the back's tangent plane.
- **Resting:** the gun is tilted and rolled so it rests on the back's most prominent points.
- **Head:** it slides down the line until the head is clear in every shown pose.
- **Floating explained:**
  - The WIP vertical rows that the human saw touch at one point and stand 7 to 12 u off (median); the back itself is smooth to 1.3 u.
  - The developer found the same rows order-dependent in game (one weapon solved alone is right, seven of eight in a sequence are wrong).
  - Likely causes, with fixes in the design: the dev override cvars apply to every weapon; a model swap leaks the renderer instance; the
    bone cache key has no model; the debug measurement shares statics.
- **Criteria:** they now cover the whole gun (median ≤ 2 u, 90th percentile ≤ 4 u), use the skinned triangles, run in the poses the human
  sees, and require one session with all eight weapons in three orders giving identical numbers.
- Details: P13g design §3.3, §8, §10 (G6, G8, G9, G12), §13.

Third change to P13g (human correction, 2026-11-30, relayed by the coordinator): "I was wrong about weapon direction, the stock of the weapon
must lean toward to player's model butt, not barrel leans toward to head."
- The back weapon now lies on the line from the **right shoulder blade** (muzzle up, behind the right shoulder) to the **buttocks near the
  midline** (stock): about 16° from the torso axis, stock toward the spine.
- Both anchors are the back's most prominent skin points (triangle surface), so the gun rests on them.
- Long guns start just below the butt and overhang above the right shoulder by at most 4 u over the head top.
- New checks: the right clavicle and upper arm at the muzzle end, the stock on the buttocks, and the crouched thighs (known limit R-4).
- The floating diagnosis, the whole-gun criteria and the sequence-dependence fixes are unchanged. P13g design §3.3, §10 G6 / G8 / G9, §13.

# P13h — back weapon snug in every pose, crouch-to-stand jitter, listen-server reload re-check (added 2026-11-30, given directly by the human)

| Task | Content | Depends on | Tag |
|---|---|---|---|
| P13h `p13h-back-fit-crouch-jitter` | two-point sling on skin vertices (pelvis and upper back) recomputed per frame; stair-smoothing hull fix and duck snap; reload stance swap; committed in-client solver; listen-server reload re-check | P13g (tf-base-58), P13e, P12z | tf-base-59 |

Root causes (details in the task design):
- **Jitter ("lying down then stand"):** PrimeXT's upstream stair smoothing (`gl_studio_draw.cpp:370-400`) treats the 18-unit duck/unduck
  origin step (= `stepsize`) as a stair. The standing skeleton is drawn up to 18 u low and rises at 100 u/s. Other players also get the
  engine's origin interpolation of the step. This predates P13g; the check builds `tf-base-56` to confirm.
  - Secondary: P13g keeps the crouched reload sequence after standing up.
- **Back fit:** the gun is rigid on the Bomb bone (Spine2) while its stock contact is pelvis skin; the pelvis–spine bend (14.5° when
  crouched) lifts or sinks the stock. The P13g fit was solved in the player frame instead of the torso frame, the solver was not
  committed, and the arm step was not applied.

Cross-cutting:
- New client cvar `tf_anim_debug` (the per-frame stance and foot log) and the dev command `tf_dev_backweapon_solve`.
- A one-frame `EF_NOINTERP` on a hull change.
- `tf_back_weapon::SlingRow` alongside the kept `Placement` fallback.
- No existing self-test changes. Status: **ready** (defaults H1-H7).

P13h extension (human, 2026-11-30, relayed by the coordinator): "I also notice that when player shoots, the player's leg jittered".
- **Root cause:** PrimeXT's sequence-transition blend (`gl_studio_draw.cpp` `BlendSequence`) applies the fading previous upper-body
  sequence (aim / shoot) to all bones after the gait layer. For 0.2 s after every shot (and when the aim returns) the walking legs are
  pulled toward the aim or shoot sequence's static legs.
- **Remote players:** the shot's `EF_NOINTERP` also snaps a moving player's origin.
- **Side finding:** the order-based gait mask animates the `Bomb` bone (the back-weapon anchor) with the gait.
- **Fix H8:**
  - an ancestry-based gait mask shared by both places;
  - fading upper-body blends masked to non-gait bones on players;
  - no `EF_NOINTERP` on shots or reload starts.
- **Evidence:** the `tf_anim_debug 2` leg-bone log, and the `tf-base-56` comparison (expected to reproduce: upstream code, made visible
  by `terror.mdl` in P12z).
- The task stays **ready**.

P13h change (human, 2026-11-30, relayed by the coordinator): "I accept to switch to p_ model".
- The back weapon is now drawn with the weapon's **p_** model, the size seen in the hand. Five w_ models are 24 to 39 % larger.
- The gun's axes come from a 3D principal-axes fit of the posed p_ mesh (replaces P13g G10). The w_ stays the floor and armoury model.
- Developer changes in the P13h PR: `tf_back_weapon_draw.cpp` model path, `PrincipalAxes`, the self-test at
  `tf_player_anim_selftest.cpp:661`; `CLAUDE.md` convention text "the p_ model" (plus the agent wiring blocks); TACTICAL_FORCE.md P13e and
  P13g text; a change note on the P13e description.
- P13h H9; still **ready**.

# P13i — back-weapon fit rework (added 2026-11-30, given directly by the human)

| Task | Content | Depends on | Tag |
|---|---|---|---|
| P13i `p13i-back-fit-rework` | per-frame rest on live skin probes (torso + clavicles), flat gun, muzzle target in the torso frame, pose-set solver, relaxed gap limits; walk/run hysteresis; client ALERT verbatim | P13h (tf-base-59) | tf-base-60 |

Root causes (P13h evidence):
- **Penetration at the blade:** the shoulder-blade skin moves with the arm bones, not the spine-bound anchor.
- **Floating:** the guns were rolled onto their edge (depth 6 to 8 u).
- **Arm clips:** the muzzle ended beside the shoulder, and the arm step had the wrong sign.
- **Gap limits:** a rigid gun bridging the lumbar hollow cannot reach median 2 / P90 4. The new limits are median 3 / P90 6, with no
  penetration, flat, arms, head and stock as hard checks.
- **Leftovers:** a single 135 u/s gait threshold (now hysteresis 120 / 150); the client `ALERT` re-formatting its output (`%`
  garbled).

Status: **BLOCKED only on the human's confirmation of the existing self-test changes** (KNOWN-FAIL checks become real checks; `SlingRow`
→ `SlingRow2`).
