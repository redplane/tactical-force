# P11l — Minimal `D:\Games\valve`: filter HL NPCs, items, grenades; weapon box without a model of its own; group restore: architecture design

- **Task:** P11l (`plans/2026-11-30_2026-12-04/p11l-minimal-valve/`). **There is no `description.txt` yet.** The architect
  does not write it; the product-owner creates it from the draft in §12.
- **Feature ID:** proposed **F11.12** ("Minimal Half-Life base install").
- **Depends on:** P11k (the scanner, scope file, quarantine and its 133-file manifest) → P11j (`tf-base-19`, the latest
  tag) → P11d (weapon box, `TF_DropWeaponInBox`) → P11a (the map filter). Two PRs, in this order:
  1. fork `redplane/PrimeXT`: branch `tf/p11l-minimal-valve` from `tf-base-19` → merge → tag **`tf-base-20`**;
  2. `hl`: branch `features/p11l-minimal-valve`: gitlink bump to `tf-base-20`, scanner, scope file, wrapper, tests, README.
- **Status:** **ready** (direction pre-approved by the human, 2026-11-28; the open questions are settled by the defaults
  in §11). **The P11k gate still applies:** nobody runs `--apply` on `D:\Games` until the human has confirmed the list
  printed by `--list` (the group summary and the token are enough; §5). Accepting this design does not approve the move.
- **Existing tests that must change: none.** The new filter rows go into a **second** list, so `Count() == 32` and the
  other P11a/P11b self-test cases stay true. The scanner keeps every P11k function signature and its behaviour, so the
  P11k unit tests still pass unchanged (§7.3).
- **Requirement (the human, relayed by the coordinator, 2026-11-28):** remove `w_weaponbox`, the grenade/snark/tripmine
  models, the HL item models and the NPCs. "When needed, I will ask you to bring them back. For now, keep the valve
  folder as minimal."
- **Author:** architect agent, 2026-11-28. Nothing in `D:\Games` was changed: a before/after listing hash of
  `D:\Games\valve` is identical. The numbers in §4 come from a read-only prototype, saved (git-ignored) in
  `.tools\p11l\prototype\` (`proto.py`, `scope-v2.txt`, `remove.txt`, `keep.txt`).

## 1. Goal

`D:\Games\valve` keeps only what the stock engine, the menus, the Tactical Force code and the maps we play
(`de_crossfire`, `tf_lighttest`) load. The game code no longer spawns or precaches anything that was removed, so
nothing asks for a missing file. Any group (NPCs, items, grenades, voice, world) can be brought back with one command
and one cvar.

## 2. Findings (read-only, 2026-11-28)

1. **The weapon box asks for `models/w_weaponbox.mdl` three times** (`server/weapons.cpp`):
   - `CWeaponBox::Precache` (line 928) precaches it;
   - `CWeaponBox::Spawn` (line 974) sets it;
   - `SetModelOfContents` (line 1170) falls back to it.

   `W_Precache` precaches the box (`UTIL_PrecacheOther("weaponbox")`, line 334). The boxes are created by:
   - `TF_DropWeaponInBox` (`player.cpp:4710`), used by G and by the multiplayer death drop. Each box always holds
     exactly one weapon and then calls `SetModelOfContents`;
   - the legacy `PackDeadPlayerItems` path (`player.cpp:527`). It is reached only by game rules that return
     `GR_PLR_DROP_GUN_ACTIVE/ALL` or `GR_PLR_DROP_AMMO_*` without `GR_PLR_DROP_GUN_TF`. No rule does this today:
     multiplayer returns `GR_PLR_DROP_GUN_TF`, single-player returns NO/NO. It can create an **ammo-only** box;
   - a box can also become ammo-only in `Touch`, when the weapon is taken but some ammo does not fit;
   - a map can place a `weaponbox` with ammo key/values (it has no owner).
2. **Monsters and items are real classes**, not P11a tombstones. Exporting them again from `CTFRemovedItem` would
   clash with their `LINK_ENTITY_TO_CLASS`. But `DispatchSpawn` checks the filter **before** `Spawn()`/`Precache()`
   whatever the class, so a second, filter-only list works without touching the monster sources.
3. **`UTIL_PrecacheOther` (`util.cpp:2388`) bypasses `DispatchSpawn`.** It creates the entity and calls `Precache()`.
   Its callers that would still precache removed files:
   - `W_Precache`: `item_antidote`, `item_security`, `item_longjump`;
   - `ClientPrecache`: `monster_human_grunt` when `giPrecacheGrunt` is set;
   - `CMonsterMaker::Precache` (the map's `monstertype`);
   - `func_breakable` / `env_physbox` spawn objects (`item_battery`, `item_healthkit`, ...);
   - `env_beverage`: `item_sodacan`.

   So the filter must also act here.
4. **Run-time creators** go through `CBaseEntity::Create` → `DispatchSpawn`, so the filter already covers them:
   - impulse 76 (`monster_human_grunt`);
   - `world_items`;
   - `env_beverage`;
   - `func_breakable`;
   - `func_mortar_field` (creates `monster_mortar`, which stays).

   `CMonsterMaker::MakeMonster` calls `DispatchSpawn` but ignores the `-1` and counts a live child that never
   reports its death.
5. **`CGrenade` (`ggrenade.cpp`, classname `grenade`) stays.** `rpg_rocket` (used by `func_tankrocket`) derives from it
   and uses `CGrenade::Explode`. Only `ShootTimed` sets `models/w_grenade.mdl`, and only NPC code calls it
   (`server/monsters/*`). `monster_snark` and `monster_tripmine` are `CGrenade` subclasses in
   `server/entities/monster_{snark,tripmine}.cpp`.
6. **Sentences.** P11k treated **every** word in `sentences.txt` as referenced. In fact a word is loaded only when a
   sentence that uses it plays. A sentence plays when:
   - code names it, or names its group (the name without its trailing digits);
   - a map value (`!NAME`) names it;
   - a model event option names it.

   In the live code, outside NPC code:
   - `func_door` and `func_button` use the lock-sentence groups (`NA`, `ND`, `EA`, ...);
   - `CSpeaker` (`speaker`, `sound.cpp:1893`) uses the HL campaign announcement presets `C1A0_`..`C3A2_` (only HL
     campaign maps place `speaker`).

   The engine also applies a word's folder to the **following** words of the same sentence (`hgrunt/clik grenade!` →
   `hgrunt/grenade`). P11k's `sentence_refs` puts them in `vox/`.
7. **Other reference sources the P11k scanner did not need** (its scope was weapons only):
   - **engine sprites:** `muzzleflash1-3`, `richo1`, `shellchrome`, `dot`, `laserbeam`, `animglow01`. They are in the
     P11k design §2.5 but not in its `ENGINE_PATTERNS`;
   - **the menu** (`3rdparty/mainui`): `models/player/%s/%s.mdl` (the player-setup preview), `gfx/shell/*` and
     `media/*`;
   - **the mod's text files:** `scripts/materials.def` (impact and step sounds, precached by
     `COM_PrecacheMaterialsSounds`), `particles/*.txt` and `sprites/*.txt`;
   - **`.h` files with literals** (`gargantua_stomp.h`, `monsters/gargantua.h`);
   - **`%d` client patterns:** `sprites/%d_logo.spr`, `%d_dmg.spr`.
8. **`T.mdl` companions.** The P11k companion rule keeps `<x>t.mdl` only when `<x>.mdl` is a **kept candidate**. With
   `models/*.mdl` in scope, `playert.mdl` (the companion of the protected, engine-loaded `player.mdl`) would be lost.
   The rule must be: the companion stays whenever its base model stays.
9. **The install now (after P11k):** `models` 243 files (16 MB), `sound` 2 486 (63 MB), `sprites` 166 (7 MB). Maps:
   `de_crossfire.bsp` (valve) and `tf_lighttest.bsp` (TF).

## 3. Design

### 3.1 Fork: the filter gets a second, filter-only list (`game_shared/weapons/tf_map_filter.{h,cpp}`)

- `RemovedKind` gains four kinds:
  - `HLNpc = 3`, `HLItem = 4`, `HLGrenade = 5`, `HLVoice = 6` (seven kinds in all);
  - `kKinds = 7`;
  - the counters cover all seven.
- `TF_REMOVED_HL_CLASSNAMES( X )` is **unchanged**. It still drives the tombstone exports and `Count()` / `At()`.
- **New `TF_FILTERED_HL_CLASSNAMES( X )`**: 68 rows, **never exported**, because the classes keep their own
  `LINK_ENTITY_TO_CLASS`:

| Kind (group) | Rows |
|---|---|
| `HLNpc` (`npcs`, 56) | `monster_alien_controller`, `monster_alien_grunt`, `monster_alien_slave`, `monster_apache`, `monster_babycrab`, `monster_barnacle`, `monster_barney`, `monster_barney_dead`, `monster_bigmomma`, `monster_bloater`, `monster_bullchicken`, `monster_bullsquid`, `monster_cockroach`, `monster_flyer`, `monster_flyer_flock`, `monster_gargantua`, `monster_gman`, `monster_grunt_repel`, `monster_headcrab`, `monster_hgrunt_dead`, `monster_houndeye`, `monster_human_assassin`, `monster_human_grunt`, `monster_ichthyosaur`, `monster_leech`, `monster_miniturret`, `monster_nihilanth`, `monster_osprey`, `monster_rat`, `monster_scientist`, `monster_scientist_dead`, `monster_sentry`, `monster_sitting_scientist`, `monster_tentacle`, `monster_turret`, `monster_vortigaunt`, `monster_zombie`, `my_monster`; Xen flora `xen_hair`, `xen_hull`, `xen_plantlight`, `xen_spore_large`, `xen_spore_medium`, `xen_spore_small`, `xen_tree`, `xen_ttrigger`; NPC projectiles/helpers `hornet`, `controller_energy_ball`, `controller_head_ball`, `nihilanth_energy_ball`, `bmortar`, `squidspit`, `garg_stomp`, `hvr_rocket`, `streak_spiral`, `info_bigmomma` |
| `HLItem` (`items`, 8) | `item_healthkit`, `item_antidote`, `item_security`, `item_longjump`, `item_airtank`, `item_sodacan`, `env_beverage`, `world_items` |
| `HLGrenade` (`grenades`, 3) | `monster_snark`, `monster_tripmine`, `grenade` (map-placed only; `ShootTimed`/`ShootContact` do not go through `DispatchSpawn`) |
| `HLVoice` (`voice`, 1) | `speaker` (HL campaign announcements; its presets are what keeps the campaign `vox` words) |

**Kept on purpose (not filtered)**, because a TF feature, a brush entity or a generic map tool may need them:

- the TF classes: `weapon_hkusp`, `weapon_coltpython`, `ammo_45acp`, `ammo_357mag`, `weapon_question`, `cycler_weapon`,
  `weaponbox`;
- every `func_*` (including `func_healthcharger`, `func_recharge`, `func_breakable`, `func_tank*`,
  `func_mortar_field`), `trigger_*`, `env_*` except `env_beverage`, `info_*` except `info_bigmomma`, `path_*`,
  `multi_*`, `game_*`, `ambient_*`;
- `monster_generic`, `monster_furniture`, `monster_player`, `monster_sprite` (generic props whose model comes from the
  map);
- `monster_mortar` (an effect that `func_mortar_field` creates);
- `cycler*`, `item_generic`;
- `scripted_sequence`, `aiscripted_sequence`, `scripted_sentence`, `monstermaker`;
- `rpg_rocket`, `spark_shower`, `beam`, `gibshooter`.

API additions (pure, client and server; the existing ones are unchanged):

```cpp
namespace tf_map_filter {
enum class RemovedKind { HLWeapon = 0, HLAmmo = 1, HEVItem = 2, HLNpc = 3, HLItem = 4, HLGrenade = 5, HLVoice = 6 };
const RemovedClass *Find( const char *classname );        // now searches both lists (unchanged signature)
int Count( void );  const RemovedClass *At( int index );  // UNCHANGED: tombstone rows only (32)
int FilteredCount( void );                                // 68
const RemovedClass *FilteredAt( int index );              // nullptr when out of range
bool IsRestorable( RemovedKind kind );                    // true for HLNpc, HLItem, HLGrenade, HLVoice only
const char *GroupName( RemovedKind kind );                // "weapons","ammo","hev","npcs","items","grenades","voice"; "" if out of range
unsigned ParseAllowList( const char *list, int *unknown = nullptr ); // "npcs items" / "npcs,grenades" / "all"; case-insensitive;
                                                          // separators space , ; ; non-restorable or unknown names are ignored and counted
const RemovedClass *Blocks( const char *classname, unsigned allowMask ); // the row if it must be refused, else nullptr;
                                                          // tombstone kinds are always refused
}
```

### 3.2 Fork: server wiring

- **New cvar `tf_hl_allow`** (`game.cpp`/`game.h`): string, default `""`, `FCVAR_SERVER`, not archived. It lists the
  restorable groups that may spawn again. It is read live, so it must be set **before** the map loads
  (`+tf_hl_allow npcs +map c1a0`), because the precaches run at worldspawn.
- **New `server/entities/tf_removed_item.h`**: declares
  `const tf_map_filter::RemovedClass *TF_FilterBlocks( const char *classname );`. It is implemented in
  `tf_removed_item.cpp` as `Blocks( classname, ParseAllowList( tf_hl_allow.string ))`. This is the server's single
  entry point.
- **`DispatchSpawn` (`dll_int.cpp:201`)**: uses `TF_FilterBlocks` instead of `Find`. Everything else is the same
  (`NoteRemoved`, the developer 2 line, `UTIL_Remove`, `-1`).
- **`UTIL_PrecacheOther` (`util.cpp:2388`)**: if `TF_FilterBlocks( szClassname )`, it logs at `at_aiconsole`
  `TF map filter: not precaching <class>` and returns **before** `CreateEntityByName`. This one change covers every
  caller in finding 3, so `W_Precache` and `ClientPrecache` keep their calls (restoring by cvar then precaches again).
- **`CMonsterMaker::MakeMonster` (`entities/monstermaker.cpp:146`)**: if `TF_FilterBlocks( monstertype )`, it returns
  before creating anything. This avoids a phantom live child and a pointless target fire. It logs once per maker at
  `at_aiconsole`.
- **Map summary line (`client.cpp:658`)**: the same prefix, with the new counts appended:
  `TF map filter: removed N Half-Life entities (W weapons, A ammo, H HEV items, P NPCs, I items, G grenades, V voice)`.
- **`ggrenade.cpp`: no change.** `ShootTimed` keeps its `models/w_grenade.mdl` literal. It is reachable only from NPC
  code, so the scope file marks it as a dead literal of the `npcs` group (§3.4). Restoring `npcs` brings the file back.

### 3.3 Fork: the weapon box has no model of its own

**Default OQ-L1: a box that would hold no weapon is not shown. Its ammo is discarded.** This is consistent with
P11d/OQ-P11: ammo that no dropped weapon carries is lost, as in CS. A weapon box is never seen without a weapon model.

| Where | New behaviour |
|---|---|
| `CWeaponBox::Precache` | precaches nothing (the method stays; `UTIL_PrecacheOther("weaponbox")` stays harmless) |
| `CWeaponBox::Spawn` | a box **without an owner** (placed by a map: ammo only) logs `TFDROP map weaponbox removed (ammo only)` and removes itself; otherwise the movetype, solid and size as today, and **no `SET_MODEL`** (the caller sets the model after packing, in the same frame) |
| `CWeaponBox::SetModelOfContents` | returns `BOOL`. It shows the first packed weapon's world model (`TRUE`). If no packed weapon has a world model, it logs `TFDROP box without a weapon removed (ammo discarded)` (`at_aiconsole`), calls `Kill()` (which also removes any weapons without a model) and returns `FALSE`. The `w_weaponbox` fallback is gone |
| `CWeaponBox::Touch` | after a partial take, if `!HasAnyWeapon()` the ammo left over is discarded and the box removed; otherwise `SetModelOfContents()` |
| `CBasePlayer::TF_DropWeaponInBox` | `if( !pWeaponBox->SetModelOfContents()) return NULL;` (the two callers already ignore or tolerate `NULL`) |
| legacy `PackDeadPlayerItems` path | if no weapon is to be packed, `RemoveAllItems( TRUE )` and return without creating a box (ammo discarded); otherwise pack as today, then `SetModelOfContents()` |

The decision is a pure function, so the self-test can check it:

```cpp
namespace tf_loadout {
enum class BoxFate { Show = 0, RemoveMapBox = 1, DiscardAmmo = 2, RemoveEmpty = 3 };
BoxFate DecideBoxFate( int weaponsWithModel, int ammoTypes, bool placedByMap ); // placedByMap wins; then weapons; then ammo
const char *BoxFateName( BoxFate fate );                                        // "show", "remove-map-box", ...; "" if out of range
}
```

### 3.4 `hl`: scanner v2 (`scripts/assets/hl_unused_assets.py`)

All P11k functions keep their signatures and behaviour (the P11k tests stay valid). The additions:

| Function / change | Does |
|---|---|
| `load_scope` | Also reads `protect <glob>`, `group <name>`, and the group-scoped `dead-code <glob>`, `live-code <glob>` and `dead-literal <text>`. Lines before the first `group` belong to group `default` (a P11k v1 file still loads). A group directive outside a group, a repeated `group`, or an unknown directive raises `ValueError`. `Scope` gains `protects` and `groups: dict[name, Group(patterns, dead, live, literals)]`; `patterns` and `keeps` stay as they are (flattened) |
| `pattern_group( scope, rel ) -> str \| None` | the first group whose candidate glob matches, `None` if the path is protected |
| `code_refs( fork_dir, dead=(), live=(), dead_literals=() )` | the P11k behaviour plus: it also scans `common/`; files whose fork-relative path matches a `dead` glob (`.cpp` and `.h`) and no `live` glob are skipped; literals in `dead_literals` are skipped. The defaults reproduce P11k exactly |
| `code_strings( fork_dir, dead, live, dead_literals ) -> list[str]` | every string literal of the live files, used to match sentences |
| `engine_refs()` | P11k patterns + the 8 engine sprites + `models/player/%s/%s.mdl` (protected anyway) |
| `tf_text_refs( tf_dir )` | tokens ending in `.wav` / `.mdl` / `.spr` in the mod's `*.txt`, `*.def`, `*.mat`, `*.lst`, `*.scr` (it skips `bin/`); waves get the `sound/` prefix |
| `sentence_table( sentences_txt ) -> dict[NAME, list[path]]` | the engine's folder rule (a `folder/` word sets the folder for the words after it), `(...)` modifiers and the `, . !` endings removed. **`sentence_refs` is left as it is** (P11k test) but no longer used by `gather_refs` |
| `referenced_sentences( table, strings ) -> set[NAME]` | a string (a leading `!` is removed, upper-cased, at least 2 characters) that equals a sentence name, or a group name (the name without its trailing digits), selects it. The strings are the live code literals, the BSP values and the event options of kept models |
| companion rule in `classify` | `<x>t.mdl` stays when `<x>.mdl` stays (any existing model that is not being removed) |
| `attribute_groups( result, scope, ... ) -> dict[rel, list[group]]` | the groups of each removed file: its pattern group, plus every group `g` whose dead code, if it were live, would keep the file (one extra classification per group that has dead code or dead literals). For example `sound/weapons/hks1.wav` → `weapons, npcs`, and `w_grenade.mdl` → `grenades, npcs` |
| `check_dead_code( fork, scope, filter_header ) -> list[str]` | **safety check:** every `LINK_ENTITY_TO_CLASS` name in a dead file must be a row of `tf_map_filter.h` (either list). Each violation is one message. `--list` / `--apply` exit **6** if there is any: dead code that can still spawn would be reading files we removed |
| kept groups | `build_list( ..., kept_groups=() )`. A kept group's candidates are not listed (they show as `keep ... (group kept: npcs)`). Its dead code and dead literals count as live |
| `render_list` | adds the group column (`remove  <size>  valve/<path>  [npcs]`), a **summary by group** (files, bytes) and a `kept groups: ...` line before the totals. The token is still the SHA-256 of the text, so a change in the kept groups changes the token |
| `apply_moves( ..., groups=None )` | writes an optional 4th manifest column (`npcs,weapons`). `read_manifest` still returns 3-tuples; the new `read_manifest_groups( manifest ) -> dict[rel, list[str]]` reads the column. For a 4th column that is missing (the P11k manifest), it gives the pattern group of the current scope (`weapons`) |
| `restore_group( group, quarantine_dir ) -> int` | for every `manifest-*.txt` in the quarantine, it restores the entries whose groups include `group`. It uses the same checks as `restore_files` (SHA-256, refuses to overwrite a different file, checks everything first). It then rewrites that manifest without them (temporary file + `os.replace`), so a later full `--restore` still works. It adds `group` to `<quarantine>\kept-groups.txt`. An unknown group raises `ValueError` |
| `unkeep_group( group, quarantine_dir )` | removes `group` from `kept-groups.txt` (no file moves). The next `--list` proposes those files again, behind the same gate |

CLI additions:

- `--kept-groups <file>` (for `--list` / `--apply`);
- `--restore-group <group> --quarantine <dir>`;
- `--unkeep-group <group> --quarantine <dir>`;
- `--filter-header <tf_map_filter.h>` (for the check).

New exit codes: **6** scope inconsistent (dead code not filtered); **1** unknown group. After a successful
`--restore-group` of `npcs`, `items`, `grenades` or `voice`, it prints:
`now start the game with +tf_hl_allow <group> (or add it to the existing value)`.

### 3.5 `hl`: scope file v2 (`scripts/assets/hl-asset-scope.txt`)

- It is rewritten in the v2 format. The P11k lines become group `weapons`.
- The `keep models/w_weaponbox.mdl` line is removed: after `tf-base-20` nothing references it.
- `keep sprites/weapon_question.txt` stays.
- It is committed (names only). The prototype's `.tools\p11l\prototype\scope-v2.txt` is the reference.
- In outline:

```
protect models/player.mdl
protect models/player/*           # menu player-setup preview (mainui)
protect sprites/hud.txt
keep sprites/weapon_question.txt  # kept dev entity (P11a)

group weapons                     # P11a/P11b/P11d families (P11k's list) + models/w_weaponbox.mdl
  ... P11k candidate lines ..., models/w_weaponbox.mdl
group grenades
  dead-code server/entities/monster_snark.*
  dead-code server/entities/monster_tripmine.*
  models/w_grenade*.mdl, models/w_squeak*.mdl, models/v_tripmine.mdl, sound/squeek/*.wav
group items
  dead-code server/entities/{item_healthkit,item_antidote,item_security,item_longjump,item_airtank,item_sodacan,env_beverage}.*
  models/w_*.mdl, models/can.mdl, sound/items/*.wav
group npcs
  dead-code server/monsters/*
  live-code server/monsters/{genericmonster,playermonster,spritemonster,mortar}.*
  dead-code server/entities/{controller_energy_ball,controller_head_ball,nihilanth_energy_ball,bigmomma_mortar,
            bullsquid_split,gargantua_stomp,apache_rocket,streak_spiral,info_bigmomma}.*
  dead-literal models/w_grenade.mdl     # CGrenade::ShootTimed, called only from server/monsters
  dead-literal models/holo.mdl          # genericmonster special case for the HL training hologram
  sound/{agrunt,apache,aslave,barnacle,barney,boid,bullchicken,controller,garg,gman,gonarch,hassault,headcrab,
         hgrunt,hornet,houndeye,ichy,leech,nihilanth,roach,scientist,tentacle,turret,x,zombie}/*.wav
group voice
  dead-literal C1A0_ ... C3A2_          # CSpeaker presets (12 literals; speaker is filtered)
  sound/{vox,fvox,holo,tride}/*.wav
group world
  models/*.mdl, sprites/*.spr, sound/{ambience,buttons,debris,doors,fans,plats,misc}/*.wav
```

- The `{a,b}` braces are shorthand here: the developer writes one line each, because the scanner supports only `*`.
- These folders and files are **never candidates**:
  - `gfx/`, `resource/`, `sound/common/`, `sound/player/`, `sound/UI/`, `sound/sentences.txt`, `sound/materials.txt`;
  - the WADs, `maps/`, `events/` and every `.cfg` / `.txt` at the root;
  - `models/player*` and `sprites/hud.txt`.

### 3.6 `hl`: wrapper (`scripts\clean-hl-dev-install.bat`)

| Mode | Does |
|---|---|
| `--list` (default) | as P11k, plus `--kept-groups "%TF_HL_QUARANTINE_DIR%\kept-groups.txt" --filter-header "%ROOT%\game\primext\game_shared\weapons\tf_map_filter.h"` |
| `--apply` | as P11k (needs `TF_CLEAN_CONFIRM` = the fresh token), the same extra arguments |
| `--restore <manifest>` | unchanged (everything in that manifest) |
| `--restore-group <group>` | **new**: brings one group back from every manifest, marks it kept, prints the `+tf_hl_allow` hint |
| `--unkeep-group <group>` | **new**: clears the kept mark (the next `--list` proposes it again, behind the gate) |

The groups are `weapons`, `grenades`, `items`, `npcs`, `voice` and `world`. Restoring is not a removal, so it needs no
token. It never deletes anything.

**"Bring the NPCs back"** is two steps:

```
scripts\clean-hl-dev-install.bat --restore-group npcs
scripts\run.bat x64 +tf_hl_allow npcs +map <map>
```

## 4. The estimated list (prototype, read-only, 2026-11-28; current install after P11k; the fork's code as it will be at `tf-base-20`)

**2 460 files, 72 816 960 bytes (69.4 MiB)** would move. 317 in-scope files stay. The table counts each file under its
first group:

| Group | Files | Bytes | What |
|---|---:|---:|---|
| `npcs` | 1 329 (+1 shared with `grenades`) | 39 499 121 (37.7 MiB) | 81 NPC models (`scientist*`, `zombie*`, `barney*`, `hgrunt*`, `gman`, `garg`, ... + `T` files), 19 NPC sprites, every NPC sound folder (`scientist` 384, `hgrunt` 329, `barney` 178, ...), 11 `sound/weapons` NPC sounds (`hks1-3`, `sbarrel1`, `glauncher`, `electro4`, ...), 3 `debris`, 2 `ambience` |
| `voice` | 711 | 16 702 394 (15.9 MiB) | `vox` 509 (the lock-sentence words stay), `fvox` 142 (all), `holo` 50, `tride` 10 |
| `world` | 378 | 16 032 117 (15.3 MiB) | 94 unused models (prop/gib/teleport models no live code or map uses, `playert` stays), 107 sprites (`xbeam*`, `zbeam*`, `glow0*`, `flare*`, `i*` scoreboard icons, `voiceicon`, ...), `ambience` 134, `debris` 18, `fans` 10, `plats` 6, `buttons` 5, `doors` 4 |
| `items` | 27 | 300 730 (0.3 MiB) | `w_medkit`, `w_antidote`, `w_security`, `w_longjump`, `w_oxygen`, `w_rad`, `w_flare`, `w_silencer`, `w_adrenaline`, `w_isotopebox` (+`T`), `can.mdl`, `airtank1`, `medshot5`, `smallmedkit1/2`, `g_bounce3`, `aliendoor3` |
| `grenades` | 13 (+1) | 207 872 (+44 294) | `w_grenade{,t}`, `w_squeak{,t}`, `v_tripmine`, `sound/squeek/*` (6), `mine_activate`, `mine_deploy`; shared with `npcs`: `mine_charge` |
| `weapons` | 1 | 30 432 | `w_weaponbox.mdl` |

After the move, `models` + `sound` + `sprites` are about 17 MB (now 86 MB). Together with P11k's 133 files, the
quarantine holds about 2 593 files.

**What stays, with the reason** (from `keep.txt`):

- the HUD sheets (`hud.txt`);
- the engine sprites and sounds;
- the gibs and debris that live code uses (`func_breakable` tables, `CGib`);
- `materials.def` sounds;
- the `func_healthcharger` / `func_recharge` / `func_door` / `func_button` sounds;
- the lock-sentence `vox` words (107 words);
- `de_crossfire`'s ambient sounds and models;
- the import sources (`w_9mmclip{,t}`, `w_357ammobox{,t}`, `640hud7.spr`);
- `playert.mdl`;
- `sound/zombie/claw_miss2.wav` (the base `CBaseMonster`, which `CBasePlayer` uses).

**Differences the developer must expect:**

- the real `--list` runs at `tf-base-20`. The prototype simulated the weapon-box change with a dead literal; the
  `w_grenade` dead literal moves to `npcs` as in §3.5, so `w_grenade{,t}` show as `grenades,npcs`;
- `streak_spiral.*` was not yet dead in the prototype, so a ±few files difference is acceptable.

Any other difference is reported in the PR.

## 5. The human gate (as P11k, mandatory)

1. Both PRs are merged; `scripts\build-game.bat` is deployed. The scanner's unit tests run only on temporary fixtures.
2. `scripts\clean-hl-dev-install.bat --list > evidence\E3-list.txt` (read-only; before/after listing hash of
   `D:\Games\valve` attached).
3. The human reads the summary by group (and the file list if they want) and explicitly confirms, for example "apply
   the P11l list". An agent message is not confirmation; the coordinator's pre-approval of the direction is not
   confirmation of the list.
4. Then `TF_CLEAN_CONFIRM=<token>` and `--apply`. Files are moved, never deleted.
5. Then the smoke runs (§7.4). If anything is wrong: `--restore <manifest>` or `--restore-group <group>`.
6. Emptying the quarantine is the human's own manual step.

## 6. Database / API / environment / cvars

- **Database changes:** none. **API changes:** none (no HTTP surface).
- **Cvar (new):** `tf_hl_allow`:
  - string, default `""`, `FCVAR_SERVER`, not archived;
  - read by the server DLL on every `DispatchSpawn` / `UTIL_PrecacheOther` / `MakeMonster`;
  - parsed by `ParseAllowList`. Unknown names are ignored, and the first spawn after a change logs
    `TF map filter: tf_hl_allow: N unknown group name(s)` at `at_console`;
  - example: `npcs items`.
- **Environment variables:** none new. P11k's `HL_ROOT`, `PYTHON`, `TF_HL_QUARANTINE_DIR` and `TF_CLEAN_CONFIRM` are
  reused unchanged. The new state file `%TF_HL_QUARANTINE_DIR%\kept-groups.txt` is derived from them (git-ignored
  under `.tools`). None is a secret.

## 7. Tests to define

### 7.1 Existing tests that must change: **none**

- `TestCountAndAt` (`Count() == 32`), `TestFind`, `TestCounters` (the three P11a kinds) and `TestIntegrity` iterate the
  tombstone list only, which is unchanged.
- The P11k unit tests call functions whose defaults keep the P11k behaviour.

If the developer finds otherwise, the task becomes **BLOCKED — awaiting human confirmation**.

### 7.2 C++ self-test (`client/tf_weapons_selftest.cpp`, `tf_weapons_selftest`; new functions only)

| Function | Cases |
|---|---|
| `TestFilteredRows` | `FilteredCount() == 68`; per kind 56 / 8 / 3 / 1; `FilteredAt(-1)` / `FilteredAt(68)` → nullptr; no name appears in both lists and none twice; `Find` returns every filtered row with its kind; mixed case `MONSTER_Scientist`; **not** found: `monster_generic`, `monster_furniture`, `monster_player`, `monster_sprite`, `monster_mortar`, `cycler`, `cycler_sprite`, `item_generic`, `weaponbox`, `func_healthcharger`, `func_recharge`, `func_breakable`, `func_tankrocket`, `trigger_once`, `env_sprite`, `ambient_generic`, `scripted_sequence`, `monstermaker`, `rpg_rocket`, `spark_shower`, `weapon_hkusp`, `weapon_coltpython`, `ammo_45acp`, `ammo_357mag`, `weapon_question` |
| `TestAllowList` | `""` and nullptr → 0; `"npcs"` → the npcs bit only; `"NPCS, items;grenades voice"` → 4 bits; `"all"` → the 4 restorable bits; `"zombies"` → 0 with `unknown == 1`; `"weapons ammo hev"` → 0, `unknown == 3` (not restorable); `IsRestorable` true/false per kind; `GroupName` for the 7 kinds and `""` for 99 |
| `TestBlocks` | a tombstone row (`weapon_crowbar`, `item_suit`) is blocked with mask 0 and with `"all"`; `monster_scientist` blocked with 0, allowed with `"npcs"`, still blocked with `"items"`; `speaker` allowed with `"voice"`; a TF class and nullptr/`""` → nullptr |
| `TestCountersNewKinds` | `NoteRemoved` for each new kind is counted; `RemovedTotal` sums 7 kinds; 99 / -1 ignored; reset → 0 |
| `TestBoxFate` | `(1,0,false)` → Show; `(1,2,false)` → Show; `(0,2,false)` → DiscardAmmo; `(0,0,false)` → RemoveEmpty; `(0,2,true)` and `(1,0,true)` → RemoveMapBox; `BoxFateName` for each and `""` for 99 |
| registry integrity (in `TestBoxFate`) | every `tf_weapon_registry` row's weapon has a non-empty world model path, so `SetModelOfContents` always has a model for a TF weapon |

The pass count rises by the new cases. A clean x64 build of `client` and `server` must succeed.

### 7.3 Python (`scripts/assets/tests/test_hl_unused_assets.py`; new classes only, the same `Fake` fixture, temporary folders only)

| Class | Cases |
|---|---|
| `ScopeV2` | `protect`, `group`, `dead-code`, `live-code` and `dead-literal` parsed; a v1 file still loads into group `default`; a directive before any `group` → `ValueError`; a repeated group → `ValueError`; an unknown directive → `ValueError` |
| `PatternGroup` | the first group wins; a protected path → `None` |
| `CodeRefsDead` | a literal in a dead `.cpp` and a dead `.h` is ignored; a `live-code` exception counts; a dead literal in a live file is ignored; `common/` is scanned; the defaults equal the P11k result |
| `SentenceTable` | the folder carries to later words; `(p110)` and `, ! .` stripped; a later `vox/` resets the folder |
| `ReferencedSentences` | exact name; group via trailing digits; `!NAME`; a BSP value; a kept model's event option; a dead-code literal does not count; a 1-character literal (`"C"`) never matches |
| `TfTextRefs` | a `materials.def` wave gets `sound/`; a particle `.spr`; `bin/` skipped |
| `EngineSprites` | the 8 engine sprites are kept |
| `CompanionOfProtected` | `playert.mdl` stays when `player.mdl` is protected; `w_yt.mdl` goes with `w_y.mdl` (as in P11k) |
| `GroupAttribution` | a file needed only by group A's dead code → `[pattern, A]`; by A and B → both; unreferenced → pattern group only |
| `KeptGroups` | a kept group's candidates are listed as `group kept`; its dead code keeps a file of another group; a change of kept groups changes the token |
| `DeadCodeConsistency` | a dead file whose `LINK_ENTITY_TO_CLASS` name is in the fake `tf_map_filter.h` → OK; one that is not → one message and `main(--list)` returns 6; a kept group's dead code is not checked |
| `ManifestGroups` | `apply_moves(..., groups)` writes the 4th column; `read_manifest` still returns 3-tuples; `read_manifest_groups` reads it; a 3-column manifest falls back to the pattern group |
| `RestoreGroup` | only that group's files come back, byte-identical; the manifest is rewritten without them; a full `restore_files` of the rest still works; `kept-groups.txt` gets the group; refuses to overwrite a different file (`FileExistsError`, nothing moved); a checksum mismatch → `ValueError`; an unknown group → `ValueError` and CLI exit 1 |
| `UnkeepGroup` | it removes the group from the file; unknown → `ValueError`; a missing file is fine |
| `CliV2` | `--restore-group` prints the `+tf_hl_allow` hint for `npcs`/`items`/`grenades`/`voice` and not for `world`/`weapons`; `--list` output has the group summary |

Run: `"%PYTHON%" -I -m unittest discover scripts\assets\tests`. All the P11k tests and the new ones pass.

### 7.4 Evidence (`evidence/`)

| ID | Run | Pass condition |
|---|---|---|
| E1 | `scripts\build-game.bat` (x64) at `tf-base-20` | clean build; `tf_weapons_selftest` all PASS (log) |
| E2 | Python unit tests | all pass |
| E3 | `clean-hl-dev-install.bat --list` | the summary matches §4 within the expected differences; exit 0 (check 6 clean); before/after listing hash identical |
| — | **human gate (§5)** | the confirmation is recorded in the PR |
| E4 | `--apply` with the token, then `--list` | about 2 460 moved; the manifest has the group column; the second list → 0 |
| E5 | `scripts\import-dev-assets.bat x64` | still 28 of 28 |
| E6 | **SP** `run.bat x64 +developer 2 +map de_crossfire` | start; fire the HK USP and the Colt Python; `give colt-python`; drop with **G** (the box shows `w_` of that weapon); pick it up; `kill` (SP: no box, as before) |
| E7 | **listen server** `+maxplayers 4 +map de_crossfire` + a second client | both fire USP and Colt; `give`; G drop seen by the other client with the weapon's `w_` model; a client dies → the death drops show `w_hkusp` / `w_coltpython`; pick-up works; the box expires after `tf_weapon_staytime` |
| E8 | **filter**, in E6 and E7: `sv_cheats 1`, then `ent_create monster_scientist`, `ent_create monster_zombie`, `ent_create item_healthkit`, `ent_create monster_snark`, `ent_create monster_tripmine`, `ent_create speaker`, `ent_create weaponbox`, `impulse 76` | one `TF map filter: removed <class>` line each (developer 2); the map weapon box logs `TFDROP map weaponbox removed`; nothing appears |
| E9 | **filter test map** (generated by a `.tools\p11l` script, as P11a's E3: a copy of `de_crossfire` with one entity of each of the 68 filtered classes, plus `monster_generic`, `func_breakable` with spawnobject 2, `monstermaker` of `monster_headcrab`, `world_items` 42; copied into `dist\x64\tactical-force\maps\` for the run only, then removed by the agent that created it) | the summary line counts 56 / 8 / 3 / 1; no `not precaching` line is followed by a missing file; breaking the crate spawns nothing; no `Host_Error` |
| E10 | **log check** over E6-E9: `scripts\maps\logcheck.py engine <log> --map de_crossfire`, plus a grep of every manifest path (both manifests) and of `can't load`, `couldn't load`, `could not load`, `S_LoadSound`, `Mod_ForName`, `missing`, `Host_Error`, `Sys_Error` | no hit for any moved file; no `Host_Error` / `Sys_Error`. The menus (main, options, player setup with the model preview, create server) were opened and closed |
| E11 | **group restore**: `--restore-group npcs`, then `run.bat x64 +tf_hl_allow npcs +developer 2 +map de_crossfire`, `sv_cheats 1`, `ent_create monster_scientist` | the scientist spawns with no missing-file line; `--list` shows `npcs` as kept; then `--unkeep-group npcs`, `--list` (new token), and after the human's confirmation `--apply` puts the install back in its final state |

## 8. Files to create / change

**Fork (`tf/p11l-minimal-valve` → `tf-base-20`):**

- `game_shared/weapons/tf_map_filter.h`, `.cpp`: new kinds, `TF_FILTERED_HL_CLASSNAMES`, the new API;
- `game_shared/weapons/tf_loadout.h`, `.cpp`: `BoxFate`, `DecideBoxFate`, `BoxFateName`;
- `server/entities/tf_removed_item.h` (new), `server/entities/tf_removed_item.cpp`: `TF_FilterBlocks`;
- `server/game.cpp`, `server/game.h`: `tf_hl_allow`;
- `server/dll_int.cpp` (`DispatchSpawn`), `server/util.cpp` (`UTIL_PrecacheOther`),
  `server/entities/monstermaker.cpp`, `server/client.cpp` (the summary line);
- `server/weapons.cpp`, `server/weapons.h` (`CWeaponBox`), `server/player.cpp` (`TF_DropWeaponInBox`, the legacy
  `PackDeadPlayerItems` path);
- `client/tf_weapons_selftest.cpp`: the new test functions only.

**`hl` (`features/p11l-minimal-valve`):**

- the `game/primext` gitlink → `tf-base-20`;
- `scripts/assets/hl_unused_assets.py`, `scripts/assets/hl-asset-scope.txt`, `scripts/clean-hl-dev-install.bat`;
- `scripts/assets/tests/test_hl_unused_assets.py` (new classes appended);
- `README.md`: the "Dev install clean-up" section gains groups, `--restore-group`, `--unkeep-group` and `tf_hl_allow`;
- `plans/.../p11l-minimal-valve/{implementation-plan.md, evidence/}`.

## 9. Contract summary

- C++: the signatures in §3.1, §3.2 and §3.3. In addition:
  - `BOOL CWeaponBox::SetModelOfContents( void );`
  - `const tf_map_filter::RemovedClass *TF_FilterBlocks( const char *classname );`
  - `extern cvar_t tf_hl_allow;`
- Python:

```python
def load_scope(rules_path) -> Scope                     # + .protects, .groups (Group: patterns, dead, live, literals)
def pattern_group(scope, rel) -> str | None
def code_refs(fork_dir, dead=(), live=(), dead_literals=()) -> Refs
def code_strings(fork_dir, dead=(), live=(), dead_literals=()) -> list[str]
def tf_text_refs(tf_dir) -> Refs
def sentence_table(sentences_txt) -> dict[str, list[str]]
def referenced_sentences(table, strings) -> set[str]
def check_dead_code(fork_dir, scope, filter_header, kept_groups=()) -> list[str]
def build_list(hl_root, tf_dir, fork, import_script, rules, kept_groups=()) -> Result   # Result + .groups: dict[str, list[str]]
def apply_moves(remove, hl_root, quarantine, manifest, groups=None) -> int
def read_manifest_groups(manifest, scope=None) -> dict[str, list[str]]
def restore_group(group, quarantine_dir, scope) -> int
def unkeep_group(group, quarantine_dir) -> None
EXIT_SCOPE = 6
```

## 10. Risks

- **R1: a run-time path the scanner cannot see.** It would come from code that builds a path from data. Mitigations:
  - E10 greps the logs for every moved path;
  - the menus are opened;
  - `restore-group` is one command.
- **R2: a future HL map (the campaign).** It would show missing-file warnings (not fatal on FWGS: `Mod_ForName(...,
  crash=false)`) and its NPCs and items would be filtered. The fix is `--restore-group npcs items voice world` +
  `tf_hl_allow`.
- **R3: dead code reachable from live code.** `check_dead_code` makes `--list` refuse when a dead file defines an
  unfiltered class. Helpers called by name (`ShootTimed`) are covered by the dead-literal lines and their comments;
  the developer greps the dead files' exported free functions (`StreakSplash`, `CSpiral::Create`) for live callers
  and records it in the plan.
- **R4: `tf_hl_allow npcs` without restoring the files.** The NPCs would ask for missing models. Mitigations: the cvar
  help text and the README say to restore first, and the restore prints the cvar.
- **R5:** `world` is the broadest group. A `de_crossfire` ambience or model in use is kept by the BSP scan, and the
  smoke run checks it.

## 11. Defaults chosen (pre-approved direction; listed for the human)

| ID | Question | Default |
|---|---|---|
| OQ-L1 | A weapon box with no weapon | Not shown; its ammo is discarded. This covers a map-placed ammo box, a legacy ammo-only death box and the remainder after a partial take (P11d/OQ-P11 consistency) |
| OQ-L2 | How the NPCs, items and grenades are kept out | A second, filter-only list in `tf_map_filter` (the classes stay compiled), plus the filter in `UTIL_PrecacheOther` and `MakeMonster`. No monster source is deleted, so bringing them back is a cvar and not a code change |
| OQ-L3 | How far "minimal" goes | Everything no live code, engine, menu, mod text file, HUD list, kept-model event or played map uses, inside models/, sound/ (except common, player, UI) and sprites/. That is wider than the three named groups (`voice` and `world` added) |
| OQ-L4 | `sound/fvox` (P11k OQ-K2 kept it) | Removed now (group `voice`). The HEV suit is gone (P11b), and the "minimal" instruction supersedes OQ-K2 |
| OQ-L5 | `speaker` (HL campaign announcer) | Filtered (`voice` group), so its 12 presets do not keep about 200 campaign `vox` words |
| OQ-L6 | Brush and generic entities | Kept: `func_*` (including the health and HEV chargers), `trigger_*`, `env_*` except `env_beverage`, `monster_generic`/`furniture`/`player`/`sprite`, `monster_mortar`, `cycler*`, `item_generic`, the scripted entities, `monstermaker` |
| OQ-L7 | Bringing a group back | `--restore-group <g>` (files) + `+tf_hl_allow <g>` (spawning). `--unkeep-group` undoes the mark. Restoring needs no token |
| OQ-L8 | P11k's 133-file manifest | Restorable by group `weapons` (no group column → the pattern group) |
| OQ-L9 | Single-player death | Unchanged: no box (`GR_PLR_DROP_GUN_NO`) |

## 12. Proposed `description.txt` (draft for the product-owner)

```
P11l — Minimal Half-Life base install (requested by the human on 2026-11-28)

Depends on: P11k (the clean-up tool and its quarantine) and P11j (tf-base-19). Fork change (tf-base-20) and hl change.

Requirement (human, relayed by the coordinator):
  "Remove w_weaponbox, the grenade/snark/tripmine models, the HL item models and the NPCs (scientist, zombie, ...).
  When needed, I will ask you to bring them back. For now, keep the valve folder as minimal."

User story:
  - As the developer of Tactical Force, I want D:\Games\valve to hold only what the engine, the menus, the mod and the
    maps I play need, so that nothing Half-Life-specific is left over, and I want to bring any group back with one
    command when I ask for it.

Acceptance criteria:
  1. Dropped weapons (G and the multiplayer death drop) show the weapon's own world model. No box without a weapon
     appears; its ammo is discarded.
  2. Maps that place Half-Life NPCs, items, snarks, tripmines, grenades or announcers load without them and without
     errors; nothing precaches their files. The mod's weapons, ammo, brush entities, triggers and generic props are
     unaffected.
  3. A list mode shows, without changing anything, every unreferenced file in models, sound and sprites (outside the
     player, UI and common sounds), grouped (weapons, grenades, items, npcs, voice, world) with sizes and a summary,
     and the files that stay with their reason.
  4. Files are moved only after the human has confirmed that list (same confirmation token as P11k). They go to the
     quarantine with a manifest; never deleted.
  5. One command brings a group back (for example the NPCs), and one setting lets that group spawn again.
  6. After the move, single-player and a listen server with a second client on de_crossfire start and play: HK USP and
     Colt Python fire, give works, G drop and the death drop work, the menus open, with no missing-file message and no
     Host_Error or Sys_Error.
  7. Automated tests (game self-test and the tool's tests on throw-away folders) pass.

Out of scope: maps, WADs, menus (gfx, resource), common/player/UI sounds, deleting anything, stock Half-Life play from
D:\Games\valve.
```

## 13. Done when

- The fork PR is merged and tagged `tf-base-20`. The `hl` PR is merged (gitlink, tool, scope, tests, README).
- E1-E3 pass, **the human has confirmed the list**, and E4-E11 pass with logs.
- No existing test changed. The engine is untouched. No Valve content is committed (the lists are names only).
  Nothing was deleted by an agent, apart from the agent's own generated test map in `dist\`.
