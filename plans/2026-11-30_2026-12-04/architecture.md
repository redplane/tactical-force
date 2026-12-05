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

# P13j — simple back weapon (added 2026-11-30, given directly by the human; replaces P13i)

P13i missed its measured criteria and is not merged. The human accepted stopping the measured-criteria approach.
- **P13j (`p13j-back-weapon-simple`, tf-base-60):** the p_ model rigid on the `Bomb` bone (upper body since tf-base-59) with one
  hand-tuned `Placement` row per weapon: right side, muzzle up behind the right shoulder, stock toward the buttocks, flat.
- **The only hard check:** `TestBackPenetration`, `gapMin` ≥ −1.0 u against torso, head and right arm in idle, run, crouch,
  crouch-walk and jump. The look is judged on screenshots.
- **Removed:** the two-point sling, `SlingRow`, the solver and KNOWN-FAIL.
- **Kept as tuning aids:** the id-scoped dev offset cvars, plus new `print` and `start` commands.
- **Carried over from P13i:** the walk/run hysteresis and the client `ALERT` `"%s"` fix.
- `CLAUDE.md`'s convention goes back to the simple `Placement` row (developer, in the PR).

# P13l — per-weapon data files (added 2026-11-30, given directly by the human)

Human: "Move to data file instead of hard-coding. Consider creating a folder named data/weapons. Each weapon should be a json file, it must
be loaded when game start. The file must be the same name as weapon class". P13j/P13k are skipped (the `p13j-weapon-shot-push` folder
awaits renumbering).
- **Files:** `content/tactical-force/data/weapons/<weapon class>.json` (committed in hl; copied to dist by the existing build step).
- **Schema v1:** `{ version, class, backWeapon: { slots: [ { slot, origin[3], angles[3] } ] } }`. Unknown keys are ignored; newer
  versions are read with a warning.
- **Only the back-weapon placement moves.** The values are identical to tf-base-61.
- **Loading:** the client loads the files at `HUD_Init` with RapidJSON (already in PrimeXT's vcpkg set; added to the client feature),
  through the engine filesystem (`fs::`). The server is untouched.
- **Missing or invalid file:** a warning, and that weapon is not drawn on the back.
- **Commands:** `tf_weapondata_reload` in all builds; the dev fit and print commands can `save` a weapon's file.
- New self-tests; no existing test changes. Lands as tf-base-62.

# P13m — the back weapon uses the server's precached model (added 2026-11-30, given directly by the human)

Human: "I want client to precache the exact model on the server." The product-owner step was skipped. P13k is skipped, and the
`p13j-weapon-shot-push` folder awaits renumbering. Lands as tf-base-63.
- **Finding:** the client built the back-weapon path itself (`models/weapons/<code>/p_<code>.mdl`) and looked it up with
  `CL_LoadModel`. In stock FWGS that call is a name search of the server's precache list (`cl.models[]`) and never loads a model, so
  the risk was a client-built name that could drift from the server's string. The in-hand p_ model already travels as a server
  model index (`weaponmodel`).
- **Interpretation:** the client draws exactly the model the server precached, chosen by the server's model index.
- **Network:** `playerclass` (5 bits) still carries the weapon id, which selects the placement row. The new
  `entity_state_t::weaponanim` (12 bits = FWGS `MAX_MODEL_BITS`) in `entity_state_player_t` carries the back model's index. 0 = none.
- **One source:** a `<W>_P_MODEL` constant in each weapon header, used by Precache, Deploy, the new
  `CBaseWeaponContext::PlayerWeaponModel()` and the registry's `playerModel` field. The server reads it from the weapon instance and
  resolves it once per map with a pure `tf_back_weapon::ModelIndexCache`. That avoids the per-call `pfnModelIndex` error spam and
  the linear scan.
- **Client:** `IEngineStudio.GetModelByIndex( index )` and the pure `DecideDraw` rule. A missing or unloaded model, or one that is
  not a studio model, is warned once per map and not drawn. The JSON data files stay placement-only, with no model path.
- New self-tests; no existing test changes.

# P13n — every networked model index carries the full FWGS range (added 2026-11-30, given directly by the human)

Human, about the risk at the end of P13m: "I need it to be fixed." The product-owner step was skipped. Stacked on P13m: fork branch
`tf/p13n-model-index-12-bit` from `tf-base-63`, lands as `tf-base-64`. Design: `p13n-model-index-12-bit/architecture-design.md`.
- **Finding:** three `delta.lst` model-index fields are 10 bits: `weaponmodel` (in-hand p_ model; `entity_state_t` and
  `entity_state_player_t`) and `clientdata_t::viewmodel` (first-person v_ model). FWGS allows 4096 models (`MAX_MODEL_BITS` 12). The engine
  **clamps** an oversize value (`Delta_ClampIntegerField`), so an index above 1023 is sent as 1023: the wrong model is drawn, a change
  between two high indices is never sent, and a non-studio model at 1023 makes the client renderer read a NULL studio header (likely crash).
  `modelindex` (18 bits), P13m's `weaponanim` (12) and all game-code storage and messages (`int`, `short`, `WRITE_SHORT`) are already wide enough.
- **Fix:** the three fields go to 12 bits. The server sends its tables to every client (`svc_deltatable`), so both ends always agree; no
  protocol change. Cost: +2 bits per weapon change per receiver, 0 in steady state (deltas are sent only on change).
- **Hardening:** the renderer treats a weapon model that is not a loaded studio model as none (`TF_IsStudioModel`).
- **Module:** pure `tf_net_models` in `game_shared/weapons` (a `delta.lst` field reader, the list of model-index fields, `kModelIndexBits`).
- **Tests:** a pure reader test, a test on the real `delta.lst` (every model-index field in every struct is unsigned, at least 12 bits, and
  listed), pad and guard helper tests. Smoke: the dev cvar `tf_dev_model_pad` plus `scripts\dev-model-pad.bat` push the weapon models
  above index 3072; the server and client `TFNET` lines must match. No existing test changes.

# P13o — a shot pushes a weapon lying on the ground (added 2026-11-30, given directly by the human)

Human (via the coordinator): bring the idea of the AMX Mod X plugin "Weapon Physics" 2.1 into Tactical Force, "do not push them too far". Design: `p13o-weapon-shot-push/architecture-design.md` (approved with every default). Fork branch `tf/p13o-weapon-shot-push` from `tf-base-64`, lands as `tf-base-65`.
- **Finding:** the engine never clips a trace against a `SOLID_TRIGGER` entity (`weaponbox`, `armoury_entity`), so a bullet passes through a weapon on the floor; and a grounded `MOVETYPE_TOSS` entity zeroes its horizontal velocity at once.
- **Fix:** `FireBullets` tests each pellet segment against a fixed shot box of every pushable item (`tf_item_push_server::ShotScan`); one capped push per item per pull (`min( damage * 2.5, 200 )` u/s); `SV_Physics_TFItemSlide` slides the item with player-style friction (at most 42.5 u after the last hit), damps at walls, falls off ledges. The bullet is not stopped by the item.
- **Module:** pure `tf_item_push` in `game_shared/weapons` (plain `Vec3`). Cvars `tf_item_push`, `tf_item_push_scale`, `tf_item_push_maxspeed`; dev commands `tf_dev_itempush`, `tf_dev_itemaim`.
- **Tests:** `TestItemPush` (36 checks); SP and listen-server smoke runs. No existing test changes; no FGD, back-weapon or sustained-accuracy change.

# P13p — the p_ model is the world model (added 2026-11-30, given directly by the human)

Human (via the coordinator): "use p_ model for w_ model. That means later, my game only contains: v_ and p_ models." Design: `p13p-p-model-as-world-model/architecture-design.md` (approved with every default, Q6 the eight `w_` self-test checks and Q7 the convention text). Fork branch `tf/p13p-p-model-as-world-model` from `tf-base-65`, lands as `tf-base-66` after the human approves the ground screenshots.
- **Change:** the weaponbox, the armoury_entity and a map placed weapon use the weapon header's `<W>_P_MODEL`; no `w_` model is set or precached. A p_ model is posed for the hand, so the client lays it on the floor with a per-weapon `ground` row in `data/weapons/<class>.json` (applied to the studio root matrix and the cull box); the server tags the item with the weapon id in `entity_state_t::iuser2`.
- **Module:** pure `tf_ground_weapon` (tag, rows, draw rule), client `tf_ground_fit` (the automatic row, the fallback) and `tf_ground_weapon_draw`.
- **Tests:** 9 new self-test groups (63 checks); the eight `w_` checks assert the p_ model. Convention: `CLAUDE.md` and the agent wiring blocks (no `w_` model, add a ground row).

# P13q — anti-wallhack: the server does not send what the client cannot see (added 2026-11-30, given directly by the human)

Human (via the coordinator): "Remember not to send the model that user cannot see, I want to prevent wall hack when client uses his own model." Design: `p13q-anti-wallhack-visibility/architecture-design.md` (approved, revised twice for lighting; the flashlight is removed by P13r). Fork branch `tf/p13q-anti-wallhack-visibility`, stacked on P13p, lands as `tf-base-67`.
- **Change:** `AddToFullPack` asks `TF_Occlusion_Decide` for every (client, player or world item): a clear world trace from a viewer point (eye, look-ahead, sideways peek) to a target point (centre, head, swept corners) keeps it sent; cached per pair, budgeted, fail-open; lights are never culled. A hidden player whose shadow falls in sight is sent shadow-only (`renderfx 73`); a shooter the client does not draw still makes his muzzle flash.
- **Tests:** `tf_occlusion_selftest` (54 checks), the listen-server evidence with `tf_dev_vis_dump` / `tf_test_vis`. No existing test changes.

# P13r — remove the player flashlight (added 2026-11-30, given directly by the human)

Human (via the coordinator): "remove flashlight feature, it is useless (keep the flashlight in engine) ... remove mp_flashlight too." Design: `p13r-remove-flashlight/architecture-design.md` (approved, Q1 to Q4 at their defaults). Fork branch `tf/p13r-remove-flashlight` from `tf-base-67`, lands as `tf-base-68` (it was done before P13t, which now takes `tf-base-69`).
- **Change:** impulse 100, the battery, the `Flashlight` / `FlashBat` messages, `mp_flashlight`, `FAllowFlashlight`, the HUD, the client projected flashlight, the sounds, the F bind and the Controls row are gone; `AddToFullPack` masks `EF_DIMLIGHT` in every player state and `Restore` clears it. Engine untouched; `gfx/flashlight.dds`, its NOTICE paragraph and the Create Server option are removed.
- **Tests:** no test changes; checks logged (old save loads, `mp_flashlight` unknown, impulse 100 silent, listen server with a second client).

# P13t — first-person muzzle flash (added 2026-11-30, given directly by the human)

Human (via the coordinator): "I don't see the muzzle flash. My own gun, first person." Design: `p13t-first-person-muzzle-flash/architecture-design.md` (approved: the Counter-Strike sprites imported through `import-dev-assets.bat`, every flash in one code path, a size per weapon class with pistols smallest). Fork branch `tf/p13t-first-person-muzzle-flash` from `tf-base-68` (P13r went first), lands as `tf-base-69`. P13s (third-person flash, backlog) builds on it.
- **Finding:** PrimeXT drew the flash as `models/m_flash1.mdl`, which no install has, so the sprite never showed. `HUD_MuzzleFlash` now draws `muzzleflash1..3.spr` (option picks the sprite, weapon class the size). The first-person flash sits at the drawn barrel tip (farthest skinned vertex), because attachment 0 is not on the tip in several third-party v_ models.
- **Tests:** `TestMuzzleFlash` (8 checks), per-weapon first-person screenshots for the human to approve the sizes.

# P14 — de_dust2_cz, waypoint navigation and the human NPC (added 2026-12-01, given directly by the human; approved 2026-12-01)

Human (via the coordinator): copy `de_dust2_cz` from Counter Strike RED with what it needs and get its SyPB waypoint; bring SyPB's
navigation and waypoint calculation into the game as a **common** feature for NPCs now and bots later; a `CNpcHuman` class with an
`ability` bit mask; the Opposing Force Black Ops model, bare-handed, holding a random SMG or sniper p_ model, foot-only (no jump or
swim animation), dropping its weapon on death; for testing, NPCs spawn on the player spawn class the rules do not use; guns only
(grenades later). No product-owner pass (P13i / P13o / P13p / P13q precedent): the four `description.txt` files are architect drafts.

| Task | Folder | Repo / tag | Depends on | Status |
|---|---|---|---|---|
| P14a map + waypoint import | `p14a-de-dust2-cz-map/` | hl only | P11n | READY (CS `decals.wad` imported; waypoint at `maps/de_dust2_cz.pwf`) |
| P14b common waypoint navigation | `p14b-waypoint-navigation/` | fork `tf-base-72`, hl | P14a (smoke only) | READY (ports SyPB code; reads `maps/<map>.pwf`) |
| P14c CNpcBase / CNpcHuman + Black Ops NPC, patrol, death drop | `p14c-npc-human-blackops/` | fork `tf-base-73`, hl | P14b | READY (NPCs not culled by the anti-wallhack) |
| P14d NPC gun combat | `p14d-npc-gun-combat/` | fork `tf-base-74`, hl | P14c | READY |
| P14e test build vs real game (lands before P14b) | `p14e-test-build-flag/` | fork `tf-base-72`, hl | none | READY (approved 2026-12-01); P14b-P14d amendments approved, tags shift: P14b `tf-base-73`, P14c `tf-base-74`, P14d `tf-base-75` |
| P14f NPC mission (Hunt, Patrol, Defend bit mask on `CNpcBase`) | `p14f-npc-mission/` | fork `tf-base-78`, hl | P14b-P14e (as built `tf-base-77`) | READY (approved 2026-12-01, Q1-Q10 at defaults) |
| P14g NPCs break obstacles (func_breakable on the way) | `p14g-npc-break-obstacles/` | fork `tf-base-79`, hl | P14b-P14f (as built `tf-base-78`) | READY (approved 2026-12-01, Q1-Q12 at defaults) |

## Findings that shape the design

- **SyPB code vs data:** `CCNHsK-Dev/SyPB` (GPL-3.0) holds the bot code and no waypoints; waypoints are in `CCNHsK-Dev/SyPB_Waypoint`
  (Apache-2.0). `Waypoints/de_dust2_cz.pwf` exists (477 waypoints, `PODWAY!` v7, official) and equals the copy in the human's Downloads.
  With jump links and crouch waypoints removed, 419 of 442 waypoints form one strongly connected component: a foot-only NPC covers the map.
- **The SyPB format is small and documented in P14b 2.1** (80-byte header, 204-byte records, 8 links per node). TF reads it in a shared pure
  module that ports SyPB's loader, A*, nearest-waypoint and follower logic (P14b Q1, decided 2026-12-01: porting GPL-3.0 code is
  acceptable); NOTICE credits SyPB.
- **HL monster movement can be reused:** making `CBaseMonster::BuildRoute` / `FRefreshRoute` virtual lets a monster take P14b paths for
  every HL move task while keeping `WALK_MOVE` locomotion (18 u steps, no ledge drop, matches foot-only).
- **The PrimeXT renderer already merges `weaponmodel` onto any studio entity** by bone name; every TF p_ model and the Black Ops model
  share `Bip01 R Hand`, so the NPC holds the player's p_ model with no client change.
- **Spawn classes:** deathmatch uses `info_player_deathmatch`, single-player `info_player_start` (`EntSelectSpawnPoint`, `gameinfo.txt`);
  the NPC test source takes the other one.

## Module map (P14, fork)

| Layer | Module | Role |
|---|---|---|
| pure (both DLLs) | `game_shared/nav/tf_nav_types`, `tf_nav_pwf`, `tf_nav_graph`, `tf_nav_search`, `tf_nav_follow` | abilities, SyPB parser, graph and ability rules, A*, path follower (agent-agnostic) |
| server | `server/nav/tf_nav_world`, `tf_nav_debug` | load per map, floor / water derivation, nearest reachable node, learned walkability, search budget, debug draw, cvars, commands |
| pure (both DLLs) | `game_shared/npc/tf_npc_types`, `tf_npc_loadout`, `tf_npc_weapon`, `tf_npc_aim`, `tf_npc_team` | NPC type rows (model, abilities, animation set), weapon pick from the registry, NPC weapon specs and combat styles (`tf_npc_spawn_rule`, the test spawn class, was removed by P15a) |
| server | `server/npc/npc_base` (`CNpcBase`: team, max health), `npc_human` (`CNpcHuman`), `npc_blackops` (`npc_blackops`), `tf_npc_spawner` | every NPC's team and health, the human NPC (ability, nav adapter, combat, death drop), the Black Ops type, the test-build spawn command (the spawn-point source strategy `INpcSpawnSource` was removed by P15a: no NPC spawns at player spawn points) |
| server | `server/tf_bullets` | the player's bullet loop extracted so NPCs fire through the same damage path |
| client | `tf_nav_selftest`, `tf_npc_selftest` | pure self-tests |

Agents meet navigation only through `tf_nav::AbilityMask`, `tf_nav_world::FindPath` and `tf_nav::PathFollower`. A future bot
(fake client, P14b 4.7) is a second adapter turning `Steer` into a user command; nothing in the core knows about monsters.

## Extensibility

- Ability rules are one table (`Graph::NodeAllowed` / `LinkAllowed`); an agent is a mask plus an adapter.
- NPC types are rows (`tf_npc_types`), weapons join through the registry `WeaponClass` plus a `tf_npc_weapon` row, spawn points through
  `INpcSpawnSource` (removed by P15a; a dedicated `info_tf_npc_spawn` may come later), grenades through the reserved `CheckRangeAttack2` / strategy slot.
- A second waypoint format would be a second parser filling the same `Graph`.

## Cross-cutting (P14)

- **Test build vs real game (P14e, added 2026-12-01):** CMake option `TF_TEST_BUILD` (default OFF) defines the existing macro
  `TF_DEV_TESTS`; `scriptsuild-game.bat x64 test` builds the test game. Every P14 self-test, `tf_nav_*` command / cvar, `tf_dev_npc_spawn` (P15a; was `tf_npc_spawn`)
  / `_killall` / `_info` / `_debug`, `tf_npc_attack` and the debug drawing are test-build only; the navigation API, the NPCs and the
  `TFNAV load` / `TFNPC` level-0 lines are in both builds. Evidence runs use the test build.

- **Assets:** the map, its WADs, sky and props, the SyPB waypoint and the Black Ops model reach a dev install only through
  `scripts\import-dev-assets.bat` (pinned SHA-256, all-or-nothing groups); nothing is committed (P14a Q1 offers committing the waypoint).
  New dev-install folder: `models/npc/<code>/`; a SyPB waypoint sits next to its map (`maps/<map>.pwf`).
- **Anti-wallhack (P13q):** NPCs are **not** culled (human, 2026-12-01: only if free; it is not: about 12.8 k extra traces/s for 4 NPCs
  x 4 players and a shared trace budget with the players' culling). A weapon an NPC drops is culled as an item, as before.
- **Sustained-fire accuracy:** NPC-held weapons use the weapon's own `SustainedFor` row through the same pure functions as players; no
  NPC exception.
- **No engine change, no `delta.lst` change, no new user message.** Logs: `TFNAV`, `TFNPC`. Self-tests: `tf_nav_selftest`,
  `tf_npc_selftest`.
- **FGD:** no weapon is added, so the FGD rule does not apply; `npc_blackops` enters the FGD with the later spawn-point entity task.

## Gaps recorded for the human

All questions were decided by the human on 2026-12-01 (each design's section 0). Changed from the proposals: P14b Q2 (waypoint next
to the map, `maps/<map>.pwf`), P14c Q12 (no anti-wallhack culling of NPCs). Additions: CS `decals.wad`, SMG chance, max health,
team on `CNpcBase`, min / max accuracy, reserve ammo. All four tasks are READY; order P14a -> P14b -> P14c -> P14d.

# P14h-P14m — six requests given directly by the human (added 2026-12-01; designed and approved 2026-12-01)

Six requests reached the architect directly (relayed by the coordinator). The human answered every question on 2026-12-01 and approved
architect drafts (no product-owner pass, P14a-P14g precedent) and all six designs. Each task folder holds an architect-draft
`description.txt` and an approved `architecture-design.md`. Nothing is blocked.

| Task | Folder | Repo / tag (in landing order) | Depends on | Status |
|---|---|---|---|---|
| P14h NPC corpse vanishes 15 s after the death animation ends | `p14h-npc-corpse-removal/` | fork `tf-base-80`, hl gitlink | P14c (as built `tf-base-79`) | READY (approved 2026-12-01) |
| P14i last-shot animation rule for every weapon | `p14i-last-shot-animation/` | fork `tf-base-81`, hl gitlink | none | READY |
| P14j PrimeXT renderer: additive and masked embedded textures | `p14j-studio-additive-textures/` | fork `tf-base-82`, hl gitlink | none | READY |
| P14k remove the remaining weapon `w_` files and references | `p14k-remove-weapon-w-models/` | fork `tf-base-83`, hl (import script, README) | P13p | READY (test change and deletion confirmed) |
| P14l XM1014 (`weapon_xm1014`) | `p14l-xm1014/` | fork `tf-base-84`, hl | P14i, P14k | DONE (fork tf-base-84; back and ground rows await the human screenshot approval) |
| P14m Glock 17 (`weapon_glock17`) and the 9 mm ammo | `p14m-glock17/` | fork `tf-base-85`, hl | P14i, P14k, P14l | IMPLEMENTED (fork PR #86 open, not merged: one more existing test awaits the human; ground row awaits the screenshot approval) |
| P14n NPC grounding (run rate, stairs and slopes, contact shadow) and straight legs while firing | `p14n-npc-grounding-and-firing-pose/` | fork `tf-base-86` (cut from `tf-base-85`), hl gitlink | P14c, P14d, P14e, P14f | DONE (fork tf-base-86; plan, results and screenshots in the task folder) |
| P14o NPC corpse lies on the floor (every human NPC) | `p14o-npc-corpse-on-ground/` | fork `tf-base-87`, hl gitlink, convention line | P14h, P14n | DONE |

## Answers recorded (human, 2026-12-01)

- Changed from the architect's defaults:
  - P14h: the corpse count starts when the death animation ends.
  - P14l Q6: the XM1014 fires faster, so each pellet does less than the M3: floor(0.8 x the M3's 15) = **12** per pellet, on the M3's
    falloff curve (12 to 15 m, linear to 1 at 50 m, 1 to 3000 u, nothing beyond).
  - P14m: 17 rounds; base damage **28** (CS Glock 18 25 + 10 % = 27.5, set to the whole number 28); base damage stays an integer for
    every weapon. Semi only, Secondary slot.
- Confirmed: removing the 9 `w_` self-test checks (P14k); the human deletes the 10 `w_` files from his own `dist\x64` with a printed
  command (agents never touch it); every existing-test change of P14l and P14m (registry count, the armoury counts, the unmapped-items
  loop, the ammo checks at `tf_weapons_selftest.cpp:519-520`, and the entity-filter counts if `ammo_9mm` enters that table).
- At the defaults: the corpse vanishes at once, setting `tf_npc_corpse_time` (15, 0 = keep), the dropped weapon stays, a 5 s failsafe
  when the death animation never ends; USP and Colt last-shot treated as working, weapons without a last-shot sequence play the normal
  shoot animation, the last-shot pose is held while empty, no new convention line; the renderer fix applies to every model and covers
  masked textures too; ammo `w_` models stay; codes `xm1014` / `glock17`; default sustained-fire accuracy for both; XM1014 CS handling
  in the Primary slot, 32 reserve, no chambered round, `xm1014-1.wav`, `de_deploy.wav` from CS; Glock 17 + 1 chambered, 51 reserve,
  default animation set and embedded texture, the pack's `glock18-1.wav`; 9 mm max carry 120, box 30; NPCs carry neither weapon.

## Findings (summary; details in each design)

- **P14h:** `TASK_DIE` ends with `SetThink( NULL )` and fades only `SF_MONSTER_FADECORPSE` or owned monsters, so `CNpcBase` arms its own
  removal think when `TASK_DIE` sets `DEAD_DEAD` (saved `FIELD_TIME`, setting `tf_npc_corpse_time`).
- **P14i:** only the USP (`shoot_empty` 4) and Colt (`shoot_empty` 3) v_ models have a last-shot sequence, and both already play it; the
  Glock 17 has `Fire_Empty` (6); the XM1014 and the eight other weapons have none. The rule moves into `CBaseWeaponContext` with a registry
  field `lastShotAnim`, and a test-build self-test compares it with the installed v_ models.
- **P14j:** PrimeXT's studio renderer treats an additive (or masked) texture as translucent only with `STUDIO_NF_HAS_ALPHA`, which only an
  external HQ texture gets; embedded Half-Life textures are drawn opaque. Upstream PrimeXT master has the same logic (no fix to backport).
  Fixed in fork client code, engine untouched. Only the Black Ops model uses the flags today.
- **P14k:** 10 import rows, 7 hash checks, 9 self-test operands, README and `TACTICAL_FORCE.md` lines; the ammo `w_` models stay.
- **P14l / P14m:** weapon ids 25 and 27; after them only 28 and 29 are free in the 5-bit `m_iId`, and the Primary HUD slot is full (10 of
  10) after the XM1014. A later weapon needs a fork `delta.lst` widening of `m_iId` and a HUD change (no engine change). CS armoury items
  12 and 24; 9 mm is ammo id 24.


---

## P15 — Bomb defuse (architect, 2026-12-03; answers of 2026-12-03 applied; approved and merged, tf-base-113 to tf-base-123)

Stack unchanged (PrimeXT fork on stock FWGS, x64). No database (no ER diagram), no HTTP API, no environment variables beyond optional
import-script source folders (`TF_PLAYER_MODEL_SAS_DIR`, `TF_C4_ADDON_DIR`, `TF_TFM_TGA_DIR`).

**Single-player (human decision 2026-12-03):** bomb defuse runs in multiplayer only, a recorded exception to the SP/MP parity rule. A
single-player `de_` map uses the classic rules and logs `TFMODE singleplayer: bomb-defuse is multiplayer only, using classic` (P15b 3.1).

**References.** No local Counter-Strike source exists (searched `D:\`, every `.tools` folder, `C:\Users\Techbank Software`; only a single
`wpn_m3.cpp` copy from P10a). Public reference: **ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`** (the commit already pinned by
P10a), files fetched 2026-12-03: `wpn_shared/wpn_c4.cpp`, `ggrenade.cpp`, `multiplay_gamerules.cpp`, `triggers.cpp`, `mapinfo.cpp`,
`player.cpp`, `basemonster.cpp`, `combat.cpp`, `gamerules.h`, `weapons.h`, `weapontype.h`, `game.cpp`. The human's own Counter Strike RED
AMX plugins (TFM): `TFM_BombNotification.sma`, `GamePlay_DeathMatch.sma` (map-prefix table, round values), `TFM_GamePlayManager.sma`,
`TFM_ScoreBoard.sma`, `TFM_MissionMessage.sma`, `SDK_Hook.sma`.

**Module map (fork).**

| Module | Files | Role |
|---|---|---|
| Mode resolution (pure) | `game_shared/tf_game_mode.*` | setting + map prefix -> mode (P15b) |
| Mode strategy | `server/gamerules/tf_mode.*` | `ITfGameMode`: `CClassicMode` (today's behaviour), `CBombDefuseMode` (MP only); owned by `CGameRules`, called by both rules classes |
| Teams (pure) | `game_shared/tf_teams.*` | Rebel / Special Force tables, auto-assign (P15c) |
| C4 weapon | `game_shared/weapons/c4.*`, `server/weapons/weapon_c4.*` | the item (P15d) |
| Bomb rules (pure) | `game_shared/tf_bomb_rules.*` | plant / defuse decisions, beeps, blast (P15e) |
| Bomb entities | `server/entities/tf_bomb_target.*`, `tf_planted_c4.*`, `server/tf_bomb.*` | sites, planted bomb, plant step (P15e) |
| Round rules (pure) | `game_shared/tf_round_rules.*` | phases, CS win order (P15f) |
| Bomb visibility | `server/tf_bomb_vis.*` | who may know where the bomb is (P15e 3.9): entity send, sounds, blink, radar |
| Radar | `server/tf_radar.*`, `game_shared/tf_radar_order.*`, `client/minimap_markers.*`, `client/hud_minimap.cpp` | bomb marker per team (P15i) |
| Client HUD | `client/hud_progress_bar.cpp`, `hud_round_clock.cpp`, `hud_bomb_notify.cpp`, `tf_bomb_notify.*`, `hud_mission_result.cpp` | bar, clock, notification, mission result (P15e-h) |

**Extensibility.** A new mode (hostage `cs_`, VIP `as_`, escape `es_`) is one `ITfGameMode` implementation plus one row in the prefix table;
no `if (mode == ...)` chains in the rules classes.

**Messages (new).** `TFMode` (byte), `TFBarTime` (short), `TFBomb` (byte state, short elapsed x10, byte timer; no position), `TFBombSnd`
(sound id + position, only to allowed clients), `TFRound` (phase, seconds, round, winner), `TFMission` (byte result). `TFRadar` gains the
bomb bits (no size change). Reused HL messages: `GameMode`, `TeamInfo`, `TeamScore`, `ScoreInfo`. **Network format:** `game_dir/delta.lst` `m_iId` 5 -> 6
bits (P15d Q-D2).

**Anti-wallhack (P13q) and the bomb (new requirement 2026-12-03).** Rebels may always receive the bomb's position; Special Force clients
only while a living Special Force player sees it (the radar's `IsSpottedBy`) or one is defusing it. This holds for every path: radar entries
(P15i), the planted bomb and dropped C4 entities (`AddToFullPack`, even with `tf_anti_wallhack 0`), beeps / plant / disarm sounds (now
`TFBombSnd` to allowed clients only: the earlier "beeps reach everyone" note is withdrawn) and the blink. The carrier is a player (P13q as
usual). The one stated exception is the explosion, when the bomb stops existing.

**Bomb sites outside bomb defuse (human requirement 2026-12-03, P15b 3.5).** Every non-bomb-defuse mode (classic, the `cs_` / `as_` / `es_`
fallbacks, a single-player `de_` map) removes `func_bomb_target`, `info_bomb_target` and map-placed `weapon_c4` in the `DispatchSpawn` map filter
(the mode is resolved while `worldspawn` spawns, before any other entity); `func_buyzone`, the hostage / VIP / escape entities,
`info_map_parameters` and `info_tf_objective` are kept. The radar's site badges come from the client's BSP lump (`CMinimapMarkers::
ParseWorldEntities`), so the client filters them by `TFMode`; the server sends no bomb-site data outside bomb defuse.

**Answers (2026-12-03).** All P15a-P15f questions answered (see each design's section 0). Still flagged: P15f Q-F1b (multiplayer with one team
empty: rounds run, the architect's default) and Q-F2 (TFM values chosen by the main session); the human may override either.

**Assets found.** sas: `...\Counter Strike RED\...\cstrike\models\player\sas\sas.mdl` (textures inside; `sasT.mdl` not needed); terror
beside it (already imported by P12z, same hash). C4: `this_cannot_be_god_until_you_relea\original drop\{v,p,w}_c4.mdl` and
`sounder\c4_click.wav` (only the click; plant / beep / disarm / explode sounds and the HUD sprites come from the CS install). TGA:
`...\cstrike\TFM_TGA\NOTIFY_BOMB.tga` (256 x 128, 32-bit); `...\TFM_TGA\MISSION_MESSAGE\MISSION_SUCCESS.tga` /
`MISSION_FAILED.tga` (512 x 256, 32-bit; there is no ROUND_DRAW image). Plugin: `...\cstrike\addons\amxmodx\scripting\examples\TFM_BombNotification.sma`.

Follow-ups P15l (`p15l-round-hud-and-map-reset/`) and P15m (`p15m-bomb-circle-clock-icon/`) carry their own `architecture-design.md`.

---

## P15j / P15k — weapon behaviour fixes (architect, 2026-12-03; awaiting design approval)

Stack unchanged (PrimeXT fork on stock FWGS, x64). No database, no HTTP API, no environment variable, no cvar, no network-format or save-format
change, no engine change. Both tasks are fork changes (`tf/p15j-ak47-mac10-chamber-and-semi`, `tf/p15k-empty-weapon-manual-reload`, each from the
latest `tf-base-N`) plus an hl gitlink bump. Independent of P15a-P15i; P15j lands first because both touch `client/tf_trigger_selftest.cpp` and
`TACTICAL_FORCE.md`.

| Task | Folder | Status |
|---|---|---|
| P15j MAC-10 chamber; AK-47 and MAC-10 Semi + Full-Auto | `p15j-ak47-mac10-chamber-and-semi/` | BLOCKED: Q-J1 (existing self-tests that assert "no chamber" / "Full-Auto only"); Q-J2 to Q-J4 defaulted |
| P15k empty weapon: no automatic switch, no automatic reload (players) | `p15k-empty-weapon-manual-reload/` | BLOCKED: Q-K1 (two reload-gate simulation blocks move to the bot policy); Q-K2 to Q-K4 defaulted |

**Findings.**
- **Chamber and modes are data:** `<W>_CHAMBER` and `<W>_TRIGGER_MODES` in the weapon header feed `CBaseWeaponContext` and the registry; the
  reload arithmetic (`tf_reload::RoundsToLoad`), the Semi latch, `switch_fire_mode`, the HUD indicator, network and save are shared. The MAC-10 had
  `MAC10_CHAMBER false` (P14w Q7, open bolt) and both guns `tf_trigger::kFullAutoOnly`; P15j flips them to the MP7 / P90 values. Their CS cones
  are equal in both tiers, so Semi and Full-Auto share one cone (Q-J3); the shot call moves to `ModeForTrigger` (the AUG / FAMAS form).
- **Sustained-fire rule:** unchanged values; a Semi round is one shot and one drop (AK-47 2 %, MAC-10 1 %), recovery only standing still and 0.3 s
  after the last shot, so fast Semi clicks lose accuracy like Full-Auto.
- **The empty-weapon switch and the automatic reload are one branch** of `CBaseWeaponContext::ItemPostFrame`. The switch asks
  `g_pGameRules->GetNextBestWeapon`, which since P14z is one `CGameRules` member: before P14z single-player never switched (stub), which is why
  the switch now shows up in single-player too. P15k decides in shared weapon code, before the rules class is asked, so SP and MP cannot differ.
- **NPCs never run a weapon context** (`CNpcHuman` has its own magazine and reload; `CBaseNpcPlayer` is not a `CBasePlayer`), so a player-only rule
  there cannot reach them.

**Module map (fork, P15k).**

| Module | Files | Role |
|---|---|---|
| Empty-weapon policy (pure) | `game_shared/weapons/tf_empty_weapon.h` | `Owner`, `Policy` table (player: no switch, no reload; bot: both), `Decide` |
| Owner hook | `IWeaponLayer::GetOwnerEmptyWeaponPolicy`, `CBasePlayer::EmptyWeaponPolicy` (virtual) | server: the player's policy (`FL_FAKECLIENT` = bot; a bot class may override); client prediction: always the player policy |
| Weapon base | `game_shared/weapon_context.cpp`, `weapons/tf_scoped_weapon.cpp` | the no-button branch and the scoped "reload pending" follow the policy |

**Extensibility.** A new owner kind is one `Owner` value and one `Policy` row, or an override of `CBasePlayer::EmptyWeaponPolicy()`; no
`if (isBot)` in the weapon code.

## P15o - SyPB bots (architect 2026-12-03; phase A implemented)

| Task | Folder | Status |
|---|---|---|
| P15o bots: A bot players, B perception and combat, C the mission (multiplayer only; single-player refuses bots and uses NPCs) | `p15o-sypb-bots/` | phase A implemented (fork `tf-base-127`); B implemented (`tf-base-128`, `129`, aim fix `130`); C implemented (`implementation-plan-c.md`, fork `tf-base-131`); D bot classes, round primary, ammo discipline, last-seen fire, unlimited reserve (`implementation-plan-d.md`, fork `tf-base-132`) |

## P15y - Free-for-all game mode (architect 2026-12-04; revised with the human answers; READY)

| Task | Folder | Status |
|---|---|---|
| P15y free-for-all (`tf_mode ffa`, multiplayer only): TDM match structure without teams, per-player frags, bots fight everyone; bot memory eviction fix for crowded servers | `p15y-free-for-all/` | READY (description.txt written; plan approved 2026-12-04); all questions answered 2026-12-04, the `tf_mode_selftest` change (`ffa` -> FreeForAll) confirmed |

**Module map change (fork).** `CMatchModeBase` (`server/gamerules/tf_match_mode`, the mode-neutral round tools split out of `CTeamModeBase`) <- `CTeamModeBase` <- bomb defuse, team deathmatch; `CMatchModeBase` <- `CFreeForAllMode` (`tf_ffa_mode`). The respawn / protection / glow bookkeeping moves out of `CTeamDeathmatchMode` into `tf_respawn_protect::Tracker`, shared by TDM and FFA. Pure rules: `game_shared/tf_ffa_rules`. New mode hook `ITfGameMode::FragDelta`. Bots: friend/foe stays the single `PlayerRelationship` gate; memory eviction ranked by source, Server knowledge capped to the 8 nearest.

**Revision 2026-12-04 (human answers).** The FFA and TDM limits are configuration: server cvars with their values shipped in `content/tactical-force/tf_modes.cfg`, executed once by the server DLL at load (`GameDLLInit`), so the command line, console, menu and `server.cfg` / `listenserver.cfg` override it; clamped at match start (FFA 10..30 min, 10..100 frags). The TDM and FFA match HUD moves to the top centre (`hud_panels::ClockAnchor::Top`, limit label below the clock, death notices pushed below the HUD when they would meet); bomb defuse keeps its bottom clock.

## P15ac - Player grenades (architect 2026-12-05; READY: the human's answers of 2026-12-05 applied)

| Task | Folder | Status |
|---|---|---|
| P15ac player grenades: `CPlayerGrenade : CGrenade` (the thrown projectile), grenade slots 1-3 under key 4, max carry <= 2 per type, 50 m throw at real gravity, bounce and spin, per-type fuse / radius / damage, whole-stack drop, live release at death; the M61 (`weapon_m61`, code `m-61`) first | `p15ac-player-grenades/` | READY (all questions answered 2026-12-05: Fire-only throw, queued switch then holster, M61 only, no bot grenades yet; existing-test changes confirmed). description.txt transcribed by the architect, to be confirmed by the product-owner |

**Module map change (fork).** New pure module `game_shared/weapons/tf_grenade` (type table, throw / bounce / falloff maths, carry / give / pick-up rules, the throw state machine); shared context `CGrenadeWeaponContext` (`tf_grenade_weapon`) with one thin subclass per type (`CM61WeaponContext`); server projectile `CPlayerGrenade` (`server/tf_player_grenade`) derived from `CGrenade`, which gains two virtuals (`BlastRadius`, `BlastDamageBits`). Registry: `WeaponClass::Grenade` and the `grenadeAnims` column (the named 5-animation grenade set `idle pullpin throw draw holster`, resolved by `tf_weapon_anim::ResolveGrenade`). The grenade count is an ammo type per grenade type (ammo ids 26-31 are the remaining budget). No network delta change.

## P15ad - Dev-mode aim distance tool (architect 2026-12-05; READY with defaults)

| Task | Folder | Status |
|---|---|---|
| P15ad test-build tool: `tf_dev_aimdist` (0 off, 1 eye distance, 2 barrel distance), `tf_dev_aimdist_toggle`, `tf_dev_aimdist_print`; a line from the barrel (or the hand for grenades / C4) to the crosshair hit point and `<units> Unit - <metres> meter` under the crosshair; client only, no network change | `p15ad-dev-aim-distance/` | READY (defaults A1-A6 in the design; description.txt written by the architect, to be confirmed by the product-owner); branch from the latest tf-base tag when work starts (157 is pending from P15ac) |

## P15ae - Dev weapon weapon_meter (architect 2026-12-06; READY with defaults; replaces P15ad tf_dev_aimdist)

| Task | Folder | Status |
|---|---|---|
| P15ae test-build `weapon_meter` (`give meter`, AR-10 models, Primary slot, new `WeaponClass::Tool`, id 60): live line from the barrel tip to the aim point with `<xxx> Unit - <yyyy> meter` under the crosshair; Fire 1 = dot A, Fire 2 = dot B and the A-B line, Fire 3 = clear; no bullet, ammo, sound or recoil; Fire2 = the AR-10 zoom (human override 2026-12-06); client-side dots, no network change; removes `tf_dev_aimdist` and its commands | `p15ae-dev-weapon-meter/` | READY (defaults M1-M8 in the design; description.txt written by the architect, to be confirmed by the product-owner); branch from the latest tf-base tag (157) |
