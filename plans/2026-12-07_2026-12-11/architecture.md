# Architecture — sprint 2026-12-07 to 2026-12-11

Author: architect agent, 2026-12-06. `goal.md` and `features.md` for this sprint are the product-owner's and do not exist yet.

## Stack decision

Unchanged and binding (decided 2026-11-28): C++ PrimeXT game code (fork `redplane/PrimeXT`, submodule `game/primext`) on stock Xash3D FWGS, Windows x64,
SP and MP. No re-evaluation was requested.

## Entity model / database diagram

Not applicable: no database and no persistent data.

## Module map (changes this sprint)

| Module | Where | Change |
|---|---|---|
| `tf_grenade` (pure) | `game_shared/weapons/tf_grenade.{h,cpp}` | P15af: per-type throw ranges, the landing-speed throw model, state `PinReturning` |
| `tf_weapon_anim` | `game_shared/weapons/tf_weapon_anim.{h,cpp}` | P15af: grenade role `HolsterPulledPin` (6-animation grenade set) |
| `CBaseWeaponContext` / `CGrenadeWeaponContext` | `game_shared/weapon_context.*`, `game_shared/weapons/tf_grenade_weapon.*` | P15af: the holster role hook, the pin-out switch |
| M61 | `game_shared/weapons/m61.{h,cpp}`, `server/tf_player_grenade.cpp` | P15af: 150 damage, 8 m blast, 18 m shake, 12 / 15 m throw |
| Flashbang (P15ag) | `game_shared/weapons/flashbang.{h,cpp}`, `tf_flashbang.{h,cpp}` (pure), `server/tf_flash_trace.*`, `server/tf_player_grenade.cpp`, `client/tf_flash_effect.*` | P15ag: a second grenade type; `tf_grenade::Def` gains `BlastKind` + per-type sounds + `effectTime`; blast dispatch by kind; wall-thickness path trace; `TFFlash` message; client afterimage / ring; server room-type muffle |

## Tasks

## P15af - M61: 6-animation grenade set, switch with the pin pulled, damage 150 / 8 m, throw 12 m / 15 m running (architect 2026-12-06; confirmed [human] 2026-12-06; implemented, fork tf-base-159)

| Task | Folder | Status |
|---|---|---|
| P15af: `holster_pulledpin` (grenade set 5 -> 6), a switch with the pin pulled plays it (pin back in) then draws the target, M61 150 damage / 8 m blast / 18 m shake, throw at most 12 m (15 m at a full forward run) measured on the floor | `p15af-m61-pulled-pin-holster-damage-throw/` | DONE (developer 2026-12-06): fork PR #160 merged, tag `tf-base-159`; the seven questions took the proposed defaults, the existing-test changes were approved. description.txt written by the architect, to be confirmed by the product-owner |

## P15ag - Flashbang grenade (architect 2026-12-07; awaiting the human)

| Task | Folder | Status |
|---|---|---|
| P15ag: `weapon_flashbang` (grenade slot 2): white flash + frozen-frame afterimage + tinnitus (ring + muffle), effect time property 5 s, 8 m radius, about 15 damage, linear range falloff, any non-glass wall blocks the screen effect ([human] 2026-12-07), damage and tinnitus/muffle reduced 10 % per 0.1 m of non-glass wall, glass ignored, facing away -5 % | `p15ag-flashbang-grenade/` | BLOCKED: awaiting the human's answers to Q-F1..Q-F5 and Q-F7..Q-F16 (Q-F6 answered 2026-12-07) (design section 0), confirmation of the existing-test changes (section 5.3) and the human's updated flashbang model (6 sequences + p_). description.txt written by the architect, to be confirmed by the product-owner |

## P15aq - Inventory loadouts (architect 2026-12-09; approved [human] 2026-12-09)

Goal approved 2026-12-09 (`p15aq-inventory-loadouts/goal.md`). Proposal page for the human: `p15aq-inventory-loadouts/proposal.html`.

**Engine question (NQ-3): decided [human] 2026-12-09, Option B, no engine edit.** the stock engine loads a mod's own menu library from
`tactical-force/bin/menu_amd64.dll` before its own `menu.dll` (`engine/common/lib_common.c:213-220`). Option B: fork only `FWGS/mainui_cpp` to
`redplane/mainui_cpp` (one "Loadouts" button), build it in PrimeXT with our screens in `game/primext/menu/`. Option A (fork the engine and the menu) is
described in the P15aq.2 design for comparison.

Module map additions:

| Module | Where | Change |
|---|---|---|
| `tf_loadout_choice` (pure) | `game_shared/tf_loadout_choice.{h,cpp}` | the catalogue of choosable weapons (19), the wire format `_tfl` (parse, build), the filters, the B change rule |
| `tf_loadout_profile` | `game_shared/tf_loadout_profile.{h,cpp}` (client + menu) | the profile file `%APPDATA%\TacticalForce\loadouts.json` (or `%TF_LOADOUT_DIR%`): load, save, operations, marks, wire |
| `tf_loadout_server` | `server/tf_loadout_server.{h,cpp}` | userinfo intake, strip (keep the C4), give a full carry, select, notices, `TFLOADOUT` logs; P15aq.3: weapon-used latch (one hook in `CBasePlayer::ItemPostFrame`), status, `tf_loadout_apply` |
| `tf_loadout_client` | `client/tf_loadout_client.{h,cpp}` | registers `_tfl`, sets it from the file; dev commands; P15aq.3: B command, `TFLoadout` message -> `tf_loadout_state` |
| TF menu (Option B) | `game/primext/menu/`, submodule `external/mainui_cpp` (fork `redplane/mainui_cpp`) | the Loadouts screen (pre-join and in-game), profile dialogs; built into `tactical-force/bin/menu_amd64.dll` |

Protocol: userinfo key `_tfl` = `1,<primary>,<secondary>,<melee>,<explosive>,<flash>` (tokens = class name without `weapon_`, at most 63 chars, private
to the server); command `tf_loadout_apply <wire>` and `tf_loadout_status`; user message `TFLoadout` (verdict, event). No database; environment variable
`TF_LOADOUT_DIR` (optional).

| Task | Folder | Status |
|---|---|---|
| P15aq.1: the server equips the chosen loadout (strip, full carry), every mode, SP and MP; profile file + `_tfl` + dev commands | `p15aq1-loadout-server-equip/` | READY: approved [human] 2026-12-09 (NQ-1, NQ-2 defaults; NQ-5: every bomb-defuse round start re-equips every human, bots unchanged; wiring rules approved) |
| P15aq.2: profiles and the two-panel Loadouts screen in the menu | `p15aq2-loadout-profiles-menu/` | READY after P15aq.1: approved [human] 2026-12-09 (NQ-3 Option B, NQ-4, NQ-7 defaults; menu-fork wiring text approved) |
| P15aq.3: change with B (no weapon used since spawn: attack, attack2, reload, fire-mode, pin, throw, C4 plant ([human] 2026-12-09, replaces OQ-C), within 10 m, alive); in game the screen is read-only: choose one of the 3 loadouts only, no Remove, no catalogue ([human] 2026-12-09) | `p15aq3-loadout-ingame-change/` | READY after P15aq.1 and P15aq.2: approved [human] 2026-12-09 (NQ-6 default; read-only in-game screen) |

## P15as - Melee weapons, starting with the knife (architect 2026-12-09; design approval delegated by the human)

Goal approved 2026-12-09 (`p15as-melee-knife/goal.md`, Q1-Q16). Class layout (the human's fixed names placed in the existing two-layer weapon design):
`CBaseWeaponContext` <- `CPlayerBaseMelee` (shared melee behaviour: slash, stab state machine, the **droppable** property, switch lock, net state)
<- `CPlayerMeleeKnife` (constants, models). The server entity `CKnife : CBasePlayerWeapon` (`weapon_knife`) only spawns and precaches; the server swing
(traces, damage, sounds) is `tf_player_melee`. The slot rule of `tf_loadout` follows the weapon's own droppable property (`DropOverride`).

Module map additions:

| Module | Where | Change |
|---|---|---|
| `tf_melee` (pure) | `game_shared/weapons/tf_melee.{h,cpp}` | one row per melee weapon, slash / stab rules, `Step`, `BusyLeft`, stab damage, bot bonus, `kAutoSelectWeight`, `kSlashSwitchLock` |
| `CPlayerBaseMelee`, `CPlayerMeleeKnife` | `game_shared/weapons/tf_melee_weapon.{h,cpp}`, `knife.{h,cpp}` | the melee contexts (server and predicting client) |
| `tf_weapon_anim`, `CBaseWeaponContext` | `game_shared/weapons/tf_weapon_anim.*`, `game_shared/weapon_context.*` | the 6-sequence melee set (`idle slash draw stab_start stab_release holster`), deploy / holster branches, `DropOverride`, `ViewFrameOverride` (the reversed wind-up) |
| `tf_weapon_registry` | `game_shared/weapons/tf_weapon_registry.*` | `WeaponClass::Melee` (9), column `meleeAnims`, `weapon_knife` (id 38), test-build `weapon_devmelee` (id 59, droppable) |
| `tf_loadout` | `game_shared/weapons/tf_loadout.*` | `DropOverride`, `CanDropItem`, override-aware `ChooseDeathDrops` / `DecideGive`; the bot default gains the knife |
| `tf_player_melee` | `server/tf_player_melee.{h,cpp}`, `server/weapons/weapon_knife.*` | line + hull trace (CS), `TakeDamage( DMG_SLASH )` with no hit-group multiplier, sounds, decals, `TFMELEE` log |
| loadout (P15aq) | `tf_loadout_choice`, `tf_loadout_profile`, `tf_loadout_server`, `menu/tf_loadout_menu.cpp` | the knife row, melee unlocked, every loadout always has a melee weapon, spawn select by weight |
| `tf_map_loadout` (pure) | `game_shared/weapons/tf_map_loadout.{h,cpp}` | `fy_` / `aim_` prefix -> melee-only spawn |
| bots | `game_shared/bot/tf_bot_combat.*`, `server/bot/tf_bot_brain.cpp`, `tf_bot_loadout_run.cpp` | the melee fight branch (slash only), usable-weapon rule, no rolled primary on melee-only maps |
| client view | `client/tf_view_frame.{h,cpp}`, `client/r_view.cpp`, `client/tf_view_tilt.h` | the reversed `stab_start` frame; `stab` tilts |

Open with the human (non-blocking, each one constant): **O1** the switch lock after a slash (assumed: the whole 1.2 s animation,
`tf_melee::kSlashSwitchLock`); **O2** the knife's auto-select rank (assumed primary > secondary > knife > grenades, `tf_melee::kAutoSelectWeight = 4`;
the knife also ranks above the C4). Low: O3 (the slash is not tilted), O4 (the stab's minimum blade reach 16 u). Decided by the architect: a switch
refused during a slash or stab animation is **queued and carried out when it ends** (the grenade's D16 deferred switch), and no new attack starts while
it waits.

| Task | Folder | Status |
|---|---|---|
| P15as.1: the melee base, the knife, draw / holster / slash 35, not droppable, exemptions, the 6-sequence set | `p15as1-melee-base-knife-slash/` | READY |
| P15as.2: the stab (hold, release up to 80, cancel by the reversed wind-up) | `p15as2-knife-stab/` | READY after P15as.1 (parallel with P15as.3) |
| P15as.3: the knife in every loadout and at spawn, melee unlocked | `p15as3-knife-loadout-spawn/` | READY after P15as.1 (parallel with P15as.2) |
| P15as.4: bots slash with the knife (49 vs a human, 35 otherwise), MP | `p15as4-bot-knife-slash/` | READY after P15as.1 and P15as.3 |
| P15as.5: fy_ / aim_ maps give only the melee weapon, SP and MP | `p15as5-fy-aim-melee-only/` | READY after P15as.3 (after P15as.4 for the bot evidence) |
