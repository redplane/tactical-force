# P11a — Remove all Half-Life weapons: architecture design

- **Task:** P11a (`plans/2026-11-30_2026-12-04/p11a-remove-hl-weapons/`). The requirement is in
  `description.txt` (an architect DRAFT; the product-owner owns it).
- **Feature ID:** proposed F11.1 (to be added to `../features.md` by the product-owner).
- **Depends on:** none (fork at `tf-base-9`). **Blocks:** P11b, then P11c, then P11d.
- **Status:** **ready.** The change to the existing self-test `client/tf_accuracy_selftest.cpp` (§7.1) was
  approved by the human on 2026-11-28 (relayed by the coordinator).
- **Revision 2 (2026-11-28):** OQ-P6 is answered. HL weapon and ammo entities are removed **by an explicit
  filter at map load** (§3.1), not by relying on their classes being absent.
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-9`.

## 1. Goal

Remove the 14 Half-Life player weapons and their ammo pickups from both DLLs. Keep every world entity that
maps or NPCs still need, so HL maps load with no `Host_Error`.

## 2. Findings (fork at `tf-base-9`)

1. **Each weapon is in four places:**
   - the shared context `game_shared/weapons/<w>.{h,cpp}`;
   - the server entity `server/weapons/weapon_<w>.{h,cpp}`;
   - the client fire event `client/events/<w>_*_event.{h,cpp}`, registered in `events/game_event_manager.cpp`;
   - a `case` in `CWeaponPredictingContext::GetWeaponContext` (`client/weapon_predicting_context.cpp:343-394`).

   The shared and server folders are picked up by `file(GLOB ...)` (`client/CMakeLists.txt:89`,
   `server/CMakeLists.txt:97,99`), so deleting files needs no CMake edit for them. The developer checks
   `client/CMakeLists.txt` for the event sources.
2. **Other references:**
   - `server/client.cpp` includes the rpg, satchel, handgrenade, egon and gauss headers (`:39-43`) and has
     weapon-specific `GetWeaponData` branches (`:1675-1695`) and an RPG branch (`:1769`).
   - `server/player.cpp` includes egon and gauss (`:41-42`). `UpdateWeaponTimers` has egon and gauss
     branches (`:2632-2645`). Impulse 101 is at `:3866-3891`.
   - `server/weapons.cpp` `W_Precache` precaches every HL weapon and ammo entity (`:307-357`).
   - `CHalfLifeMultiplay::PlayerSpawn` gives crowbar, Glock and 68 9mm when no `game_player_equip` exists
     (`multiplay_gamerules.cpp:521-550`).
   - `client/weapon_predicting_context.cpp` includes all 14 headers (`:23-36`) and reads and writes
     egon/gauss-specific `weapon_data_t` fields (`:300-312`).
3. **World entities that depend on weapon code:**

   | Entity | Used by maps / NPCs? | Depends on | Decision |
   |---|---|---|---|
   | `monster_tripmine` | yes (HL maps place it) | `weapons/tripmine.h` constants | **keep**; move the constants it needs into `entities/monster_tripmine.h` |
   | `monster_snark` | yes (maps; also the squeak grenade) | `weapons/snark.h` constants | **keep**; same treatment |
   | `rpg_rocket` | yes (`func_tankrocket`, `entities/func_tankrocket.cpp:21,37`) | `CRpg` launcher handle for laser guidance (`rpg_rocket.cpp:30,135,147,225`) | **keep**, decoupled: remove the launcher handle and guidance; it flies straight, as from a tank |
   | `crossbow_bolt` | only the crossbow | `crossbow.h` | **remove** |
   | `monster_satchel` | only the satchel weapon | `DeactivateSatchels` (`combat.cpp:1666-1695`, called at `client.cpp:139` and `multiplay_gamerules.cpp:635`) | **remove**, with `DeactivateSatchels` and both calls |
   | `ammo_*` (10 classes + aliases) | yes (maps) | weapon headers | **remove** (no weapon uses the ammo) |
   | `cycler_weapon` / `weapon_question` | dev entity | `WEAPON_CYCLER` 5 | **keep** (not a HL player weapon) |
   | `ggrenade`, `hornet`, `apache_rocket` | NPCs | none on the player weapons | unchanged |

4. **NPC drops:** `DropItem("weapon_...")` / `"ammo_ARgrenades"` in `monsters/barney.cpp:601-603`,
   `monsters/hgrunt.cpp:119-133,695-703` and `monsters/agrunt.cpp:1096`. `CBaseEntity::Create` returns NULL
   for an unknown classname and prints "NULL Ent in Create!" (`cbase.cpp:1716-1724`). The calls are
   **removed** rather than left to fail noisily. The gun bodygroup change ("gun gone") stays, so a dead
   Barney still shows an empty holster.
5. **Unknown classnames in a map** would be skipped by the engine with `S_ERROR "No spawn function"`
   (`engine/server/sv_game.c:1119-1126`). Revision 2 does **not** rely on this (OQ-P6, §3.1).
6. **Spawn path (stock FWGS, `sv_game.c`):**
   - `SV_ParseEdict` allocates the entity's private data through the DLL's exported class function. The
     `SV_CreateEntity` fallback runs only when no class is exported (`:1107-1113`).
   - The engine then calls `pfnSpawn` = PrimeXT `DispatchSpawn` (`server/dll_int.cpp:194`).
   - If it returns **-1**, the engine counts the entity as "inhibited" and frees it, unless the game already
     set `FL_KILLME` (`:5098-5106`).
   - The game itself also calls `DispatchSpawn` for runtime creation: `CBaseEntity::Create` (`cbase.cpp:1731`),
     `GiveNamedItem` (`player.cpp:3647`) and `mapents.cpp:223`.

   So the one hook that sees every map-placed and runtime-created entity, by classname, is `DispatchSpawn`.
   That requires the removed classnames to stay **exported**, mapped to a single small tombstone class.

## 3. Design

### 3.1 Explicit map-load filter (OQ-P6, human answer 2026-11-28)

**Data: `game_shared/weapons/tf_map_filter.{h,cpp}` (new).** It holds pure data and functions, compiled into
both DLLs so the client self-test can check it.

```cpp
namespace tf_map_filter {
enum class RemovedKind { HLWeapon, HLAmmo, HEVItem };	// HEVItem rows are added by P11b
struct RemovedClass { const char *classname; RemovedKind kind; };
// One list drives both the exports and the filter (an X-macro, so they cannot drift apart):
#define TF_REMOVED_HL_CLASSNAMES( X ) \
	X( weapon_crowbar, HLWeapon )     X( weapon_9mmhandgun, HLWeapon ) X( weapon_glock, HLWeapon ) \
	X( weapon_357, HLWeapon )         X( weapon_python, HLWeapon )     X( weapon_9mmAR, HLWeapon ) \
	X( weapon_mp5, HLWeapon )         X( weapon_shotgun, HLWeapon )    X( weapon_crossbow, HLWeapon ) \
	X( weapon_rpg, HLWeapon )         X( weapon_gauss, HLWeapon )      X( weapon_egon, HLWeapon ) \
	X( weapon_hornetgun, HLWeapon )   X( weapon_handgrenade, HLWeapon ) X( weapon_satchel, HLWeapon ) \
	X( weapon_tripmine, HLWeapon )    X( weapon_snark, HLWeapon ) \
	X( ammo_9mmclip, HLAmmo )   X( ammo_glockclip, HLAmmo )  X( ammo_9mmAR, HLAmmo )    X( ammo_mp5clip, HLAmmo ) \
	X( ammo_9mmbox, HLAmmo )    X( ammo_ARgrenades, HLAmmo ) X( ammo_mp5grenades, HLAmmo ) X( ammo_357, HLAmmo ) \
	X( ammo_buckshot, HLAmmo )  X( ammo_crossbow, HLAmmo )   X( ammo_rpgclip, HLAmmo )  X( ammo_gaussclip, HLAmmo ) \
	X( ammo_egonclip, HLAmmo )
const RemovedClass *Find( const char *classname );	// case-insensitive (Q_stricmp, as the engine matches classnames); nullptr = keep
int  Count();						// rows in the list
void NoteRemoved( RemovedKind kind );			// per-map counters
void ResetCounters();
int  RemovedCount( RemovedKind kind );
}
```

- **Explicitly NOT on the list** (criterion 5):
  - `monster_tripmine`, `monster_snark`, `func_tankrocket`, `rpg_rocket`;
  - `weaponbox`, `cycler_weapon`, `weapon_question`;
  - every NPC entity;
  - any `weapon_*` or `ammo_*` that Tactical Force defines (`weapon_hkusp` and `ammo_45acp` from P11c).

  The self-test asserts this.
- **Exports: `server/entities/tf_removed_item.cpp` (new).** It defines `class CTFRemovedItem : public
  CBaseEntity` with `Spawn()` = `UTIL_Remove( this )` as a safety net. It also expands
  `TF_REMOVED_HL_CLASSNAMES` into one `LINK_ENTITY_TO_CLASS( <name>, CTFRemovedItem )` per row. The engine
  therefore finds every removed classname and calls `DispatchSpawn` for it.
- **Filter: `DispatchSpawn` (`server/dll_int.cpp:194`).** At the very start, before any precache or
  `Spawn()`:
  - if `tf_map_filter::Find( STRING( pev->classname ) )` matches, call `NoteRemoved( kind )`, then
    `UTIL_Remove( pEntity )` (sets `FL_KILLME`) and return **-1**;
  - at map load the engine then counts it as inhibited and lets the kill flag free it;
  - at runtime (`GiveNamedItem`, `game_player_equip`, `Create`) the caller gets an entity that is already
    being removed. `GiveNamedItem`'s `DispatchTouch` on it is harmless (no touch function).

  The game's own DispatchSpawn callers must ignore the -1 as they do today. The developer checks
  `mapents.cpp:223`, which already handles `< 0`.
- **Log (developer mode):** `ServerActivate` (`server/client.cpp`) runs after all map entities have spawned.
  It prints one line: `ALERT( at_console, "TF map filter: removed %d Half-Life entities (%d weapons, %d ammo,
  %d HEV items)\n", ... )`. `at_console` prints only with `developer` >= 1. It then calls `ResetCounters()`.
  The counters also reset at world spawn, so a changelevel starts at 0. A per-entity line
  `"TF map filter: removed <classname> at (x y z)"` is printed at `at_aiconsole` (developer 2).
- **Why not the alternatives:**
  - leaving the classes absent gives an engine `S_ERROR` per entity and no game-side control;
  - `DispatchCreateEntity` (`server/physic.cpp:365`) runs only for unexported classes and must return a
    created entity or -1 (an error print);
  - `DispatchSpawn` with a tombstone class is the documented "reject spawn" path.

### 3.2 Removal

- **Delete** (fork): for `w` in crowbar, glock, python, mp5, shotgun, crossbow, rpg, gauss, egon, hornetgun,
  handgrenade, satchel, tripmine, snark:
  - `game_shared/weapons/<w>.{h,cpp}`;
  - `server/weapons/weapon_<w>.{h,cpp}`;
  - the matching `client/events/*_event.{h,cpp}` and their `Register*Events` functions and calls.

  Also delete `server/entities/ammo_*.{h,cpp}` (10 pairs), `crossbow_ammo.*`, `crossbow_bolt.*` and
  `monster_satchel.*`.
- **Edit:**
  - `weapon_predicting_context.cpp`: drop the includes, the cases and the egon/gauss data branches. The
    `default: return nullptr;` stays.
  - `server/client.cpp`: drop the includes and branches. `DeactivateSatchels` goes.
  - `server/player.cpp`: drop the includes and the egon/gauss timer branches. Impulse 101 becomes the TF
    list: P11a leaves only `item_suit` / `item_battery` (P11b removes those); P11c adds the USP.
  - `W_Precache`: remove the weapon and ammo lines. `weaponbox` precache stays (P11d widens it to SP).
  - `CHalfLifeMultiplay::PlayerSpawn`: remove the HL default give. P11c inserts the TF loadout.
  - The NPC `DropItem` calls go (§2.4).
- **`tf_accuracy.cpp`:** remove `kGlock`, `kPython`, `kMP5`, `kShotgun` and their registry rows. `kRegistry`
  is empty until P11c. The header's documentation comment (M1911/M4A1 examples) stays. The archetype code
  is untouched, so P10b keeps working for future weapons (criterion 7).
- **Weapon IDs 1-4 and 6-15 become free.** They are **not reused** by later tasks, so old demos and saves
  fail cleanly instead of mapping to a different weapon. P11c uses 16 (CS's `WEAPON_USP` ID).
- **Save games** from before P11a that contain HL weapons cannot be restored. This is accepted: there is no
  public release.
- **P10b zoom path** (`hud_crosshair.cpp`, `m_zoomMode`) stays dormant for future scoped weapons.

- **HL ammo IDs 1-12** were assigned dynamically in `W_Precache` order (`AddAmmoNameToAmmoRegistry`,
  `weapons.cpp:236-256`). They are not reused either: P11c gives ammo types fixed IDs from 16.

## 4. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network: none. `weapon_data_t` is unchanged; there are just fewer weapons.
- **Environment variables:** none. No new cvar: the filter log follows `developer`.

## 5. Contract

- New: `tf_map_filter` (§3.1), `CTFRemovedItem` (`server/entities/tf_removed_item.cpp`).
- Changed: `DispatchSpawn` refuses listed classnames (-1, `FL_KILLME`). `ServerActivate` prints the count.
- Removed symbols:
  - the 14 `C*WeaponContext` classes and their server entities;
  - `WEAPON_CROWBAR` ... `WEAPON_SNARK` (IDs 1-4 and 6-15);
  - `CRpgRocket::GetLauncher`, and `CreateRpgRocket`'s `CRpg *` parameter. It becomes
    `CreateRpgRocket( Vector origin, Vector angles, CBaseEntity *owner )`;
  - `DeactivateSatchels`.

## 6. Files to create / change (fork `redplane/PrimeXT`, branch `tf/p11a-remove-hl-weapons` from `tf-base-9`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_map_filter.{h,cpp}` | **new** (§3.1) |
| `server/entities/tf_removed_item.cpp` | **new**: tombstone class and the exports from the X-macro |
| `server/dll_int.cpp` | the filter at the top of `DispatchSpawn` |
| `server/client.cpp` | the `ServerActivate` log; removal of weapon branches and `DeactivateSatchels` |
| `game_shared/weapons/{crowbar,glock,python,mp5,shotgun,crossbow,rpg,gauss,egon,hornetgun,handgrenade,satchel,tripmine,snark}.{h,cpp}` | delete |
| `server/weapons/weapon_<same>.{h,cpp}` | delete (keep `cycler_weapon.*`) |
| `client/events/*_event.{h,cpp}` for those weapons, `client/events/game_event_manager.{h,cpp}`, `client/CMakeLists.txt` | delete handlers, unregister |
| `server/entities/ammo_*.{h,cpp}`, `crossbow_ammo.*`, `crossbow_bolt.*`, `monster_satchel.*` | delete (their classnames are exported by the tombstone instead) |
| `server/entities/monster_tripmine.{h,cpp}`, `monster_snark.{h,cpp}` | inline the constants they used from the deleted headers |
| `server/entities/rpg_rocket.{h,cpp}` | remove the launcher dependency and guidance |
| `server/combat.cpp`, `server/gamerules/multiplay_gamerules.cpp` | remove `DeactivateSatchels` and its call |
| `server/player.cpp`, `server/weapons.cpp` | includes, timers, impulse 101, `W_Precache` |
| `server/monsters/barney.cpp`, `hgrunt.cpp`, `agrunt.cpp` | remove HL weapon/ammo drops |
| `client/weapon_predicting_context.cpp` | includes, cases, weapon-specific data |
| `game_shared/weapons/tf_accuracy.cpp` | remove the four HL profiles and registry rows |
| `client/tf_accuracy_selftest.cpp` | **changed test** (§7.1, approved) |
| `client/tf_weapons_selftest.cpp` (+ `client/CMakeLists.txt`, `TF_DEV_TESTS`) | **new** (§7.2); P11c and P11d add cases |
| `TACTICAL_FORCE.md` | HL weapons gone; the map filter list |

In `hl` (branch `features/p11a-remove-hl-weapons`): the gitlink bump to `tf-base-10`, the README "Accuracy"
section reworded (the profile list is empty until P11c; the archetype instructions stay), and `evidence/`.

## 7. Tests to define

### 7.1 Existing test that changes (approved by the human, 2026-11-28, relayed by the coordinator)

`client/tf_accuracy_selftest.cpp` (P10a, `TF_DEV_TESTS`) calls `GetProfile( WEAPON_GLOCK | PYTHON | MP5 |
SHOTGUN )` and includes 14 weapon headers. The headers and profiles no longer exist. The change:
- Move the four CS profiles into the self-test as **local fixtures**: `kFixtureGlock18` (Pistol, semi and
  burst tiers), `kFixtureDeagle` (Pistol), `kFixtureMP5Navy` (Shots), `kFixtureM3` (Fixed). Keep the same
  numbers and [RGD] citations.
- Run every existing pure-function case (`TierBase`, `NextAccuracy`, `ConsumeShot`, the sequences, frame-rate
  independence, `AdvanceAge`, `Quantize`, `ResetState`) against the fixtures. **Archetype coverage is
  unchanged.**
- Replace the `GetProfile` cases with: every ID 0..31 → nullptr (the registry is empty after P11a; P11c adds
  the USP case); -1 and `MAX_WEAPONS` → nullptr.
- Remove the 14 weapon includes.

### 7.2 New: `client/tf_weapons_selftest.cpp`, command `tf_weapons_selftest` (`TF_DEV_TESTS`; `PASS`/`FAIL <case>` lines, then a summary)

| Function | Cases (every branch) |
|---|---|
| `tf_map_filter::Find` | every listed classname (17 weapons, 13 ammo) → non-null with the right kind; mixed case `WEAPON_9mmHandgun` → found; **kept** names `monster_tripmine`, `monster_snark`, `func_tankrocket`, `rpg_rocket`, `weaponbox`, `cycler_weapon`, `weapon_question`, `monster_human_grunt`, `item_healthkit` → nullptr; `""` and `nullptr` → nullptr |
| `Count` | 30 (P11b makes it 32) |
| counters | `ResetCounters` → all 0; `NoteRemoved( HLWeapon )` twice and `HLAmmo` once → 2 / 1 / 0; reset again → 0 |
| list integrity | no duplicate names; every name starts with `weapon_` or `ammo_` (P11b adds `item_`) |

### 7.3 Smoke evidence (logs in `evidence/`, screenshots in `.tools\p11a\`, not committed)

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | `scripts\build-game.bat` and a `TF_DEV_TESTS` configure | clean x64 build, no new warnings |
| E2 | `tf_accuracy_selftest`, `tf_weapons_selftest` | all PASS (7, 3) |
| E3 | SP `+map c1a0` ... `c1a2` and `c2a1` (maps with HL weapons, ammo, Barneys and grunts), `developer 1` | no `Host_Error`; **no** engine `No spawn function` line for any listed classname; one `TF map filter: removed N ...` line per map, where N equals the number of listed classnames in that map's entity lump (counted by `scripts\maps\bspcheck.py` or a `.tools` script); no weapon or ammo on the floor (1, 2, 3) |
| E3b | the same with `developer 2` | one per-entity `removed <classname>` line for each, matching the count |
| E4 | kill a Barney and a human grunt (`impulse 76` spawns a grunt) | nothing dropped, no "NULL Ent" line (4) |
| E5 | a map with `monster_tripmine` (c2a2 area) and one with `func_tankrocket`, found with `scripts\maps\bspcheck.py` over `valve\maps` | the tripmine beam explodes on touch; the tank fires rockets that explode; neither is counted by the filter (5) |
| E6 | `give weapon_9mmhandgun`, `impulse 101`, `give ammo_357` with `sv_cheats 1`, `developer 2` | nothing given, no error; each `give` logs one filter removal (runtime path) (1, 2) |
| E7 | listen server `+maxplayers 4 +map de_crossfire` and a second client | both spawn with no weapon; HUD and crosshair hidden for the weapon parts; no `Host_Error` (6, 8) |
| E8 | `changelevel` from c1a0 to c1a0a | the count restarts for the new map (no carry-over) |

## 8. Risks

- **R1:** a header deleted here is still used by a file not found in §2. Mitigation: E1 (the build fails
  loudly). The developer greps for every removed symbol.
- **R2:** maps that rely on picking up a weapon to trigger a `target` (rare in HL) lose that trigger. This is
  accepted: the human chose removal (OQ-P6).
- **R3:** a removed classname that is missing from the list falls back to the engine's `No spawn function`
  error. E3 catches it by grepping the log, and the fix is one list row.

## 9. Done when

- The fork PR is merged and tagged `tf-base-10`, and the `hl` PR bumps the gitlink.
- §7.1 is implemented, `tf_weapons_selftest` passes, and E1-E8 pass with logs in `evidence/`.
- No `Host_Error` in SP or on the listen server with a second client.
- No Valve/CS content is committed. The engine is untouched.
- The conventions followed are: PrimeXT style (tabs, `C...WeaponContext`, GLOB-collected sources), the
  `TF_DEV_TESTS` self-test pattern, and the fork branch, tag and gitlink rules.
