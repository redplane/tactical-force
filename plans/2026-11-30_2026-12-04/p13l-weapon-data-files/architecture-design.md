# P13l — Per-weapon data files (back-weapon placement in `data/weapons/<class>.json`): architecture design

- **Task:** P13l (`plans/2026-11-30_2026-12-04/p13l-weapon-data-files/`). Given directly by the human (relayed by the coordinator,
  2026-11-30). No product-owner pass. `description.txt` is a DRAFT. P13j/P13k are skipped (the `p13j-weapon-shot-push` folder awaits the
  human's renumbering).
- **Depends on:** P13j2 (`tf-base-61`). Lands as `tf-base-62` (fork branch `tf/p13l-weapon-data-files` from `tf-base-61`; hl branch
  `features/p13l-weapon-data-files`).
- **Status:** **ready.** No existing self-test changes (§5.1). Defaults are in §7.
- **Author:** architect agent, 2026-11-30. No production code.

## 1. Goal

Move the back-weapon `Placement` rows out of `game_shared/weapons/tf_back_weapon.cpp` into one JSON file per weapon, named after the
weapon class and loaded at game start, with values identical to `tf-base-61` (no visual change).

## 2. Decisions

### 2.1 Location and delivery

- **At run time:** `data/weapons/<weapon class>.json` under the game dir: `data/weapons/weapon_awp.json`, `weapon_m3.json`,
  `weapon_famasg2.json`, `weapon_auga2.json`, `weapon_ar10.json`, `weapon_mp7.json`, `weapon_p90.json`, `weapon_dragunov.json`. Dev builds
  also get `weapon_tf_devprimary.json`, with the default row's values.
- **In the repository:** `content/tactical-force/data/weapons/*.json` in the **hl** repo. Committed: our own data, not third-party. LF or
  CRLF does not matter to the parser; files are UTF-8 without a BOM, two-space indent.
- **To dist:** `scripts\build-game.bat` already copies the whole `content\tactical-force` tree into `dist\x64\tactical-force`
  (`xcopy /e`, line 45). No script change.
- **The compiled-in default row** (weapon id 0) stays in code as the API fallback that `PlacementFor` returns for an unknown weapon. It
  is never used to draw: see §2.4.

### 2.2 Schema (version 1)

```json
{
  "version": 1,
  "class": "weapon_mp7",
  "backWeapon": {
    "slots": [
      { "slot": 0, "origin": [50.1, 11.6, -34.2], "angles": [-77.8, -76.4, 81.0] }
    ]
  }
}
```

- `version`: integer, required.
  - 1 is current.
  - A file with a higher version is read for the keys this build knows, with one warning (`TFDATA … version 2 newer than 1, reading
    known keys`).
  - A version below 1, or a missing one, makes the file invalid.
- `class`: string, required; must equal the file name without `.json` (case-insensitive), otherwise invalid.
- `backWeapon.slots`: array of 1 or 2 objects.
  - `slot`: integer 0 or 1, unique within the array. Slot 0 is required; slot 1 is reserved and accepted but not drawn (P13j J4).
  - `origin`: 3 finite numbers, each in (−200, 200).
  - `angles`: 3 finite numbers, each in [−360, 360]. These are the ranges `TestBackWeapon` already enforces.
- **Unknown keys are ignored everywhere,** at the top level, in `backWeapon` and in a slot object. Other per-weapon data (damage,
  accuracy, …) can be added later as new top-level sections without breaking old builds.
- **Only `backWeapon` moves in P13l.** No damage, accuracy, ammo or other constant leaves the code.
- **Values:** the eight files hold exactly the `tf-base-61` `kRows` numbers. They are written with the same decimals (one digit), so
  `float( parse( "50.1" ) )` equals the old `50.1f` bit for bit, and the look does not change.

### 2.3 Loading

- **Parser: RapidJSON** (header-only). PrimeXT already uses it: `vcpkg.json` lists `rapidjson` in the `utils` feature at the pinned
  baseline. P13l adds it to the **`client`** feature and links it to the client target (`find_package( RapidJSON CONFIG REQUIRED )`).
  The engine ships no JSON parser, and the engine submodule is not touched.
- **Who loads:** the **client** only. The back weapon is drawn client-side, and the server only sends the weapon id (`iuser4`) and never
  calls `PlacementFor`. Nothing on the server changes.
- **When:** once at client start (`HUD_Init`, after the filesystem interface is up), plus on demand (below).
  - For every registry weapon in the Primary slot (and the dev primary in dev builds), read `data/weapons/<classname>.json` with
    `fs::LoadFileToBuffer` (PrimeXT `game_shared/filesystem_utils.h`). It goes through the engine filesystem, so the game-dir search
    path applies (the mod's own folder first).
  - Parse it with the pure `tf_weapon_data::Parse`, then fill the runtime row table in `tf_back_weapon` (`SetLoadedPlacements`).
- **Reload without restart:** client command `tf_weapondata_reload`, in every build. It is harmless: it re-reads all files, replaces the
  table atomically, and prints `TFDATA reloaded N files, M problems`. Recommended for content editing.

### 2.4 Missing or invalid file

- **Warning, once per file per load:** `TFDATA data/weapons/<class>.json: <reason>; <class> is not drawn on the back`.
- **Reasons:** `missing`, `not JSON (offset N: <rapidjson message>)`, `no version`, `class mismatch "<x>"`, `no backWeapon`,
  `no slot 0`, `slot <n> bad origin`, and the like.
- **That weapon is not drawn on the back.** `HasOwnPlacement` returns false and the draw code skips it. Chosen over a safe default
  because a wrong default would look like a bug, while a missing gun is clearly a data problem the warning explains.
- **Never crashes:** every field is type- and range-checked, the buffer is length-bounded, and a parse error leaves the old table
  untouched on reload.

### 2.5 Dev tooling (`TF_DEV_TESTS` builds)

- `tf_dev_backweapon_fit <code> [gap] [save]` and `tf_dev_backweapon_print [save]`, with `save`, write the weapon's effective slot-0 row
  (including the live `ofs`/`ang` override) to `data/weapons/<class>.json` in the game dir through `fs::File` (mode `"w"`).
- **Writing:** if the file exists it is read first, only `backWeapon.slots[slot 0]` is replaced, and every other key is preserved.
  Written with RapidJSON's `PrettyWriter` (two-space indent, one decimal for the numbers).
- **Then:** the row table reloads, and the console prints the full path plus the reminder `copy to content/tactical-force/data/weapons/
  to commit`.
- So a model swap is: fit, save, done, with no rebuild.

## 3. Files

Fork (`tf/p13l-weapon-data-files` from `tf-base-61`):
- New `client/tf_weapon_data.{h,cpp}`: `Parse` (pure), `LoadAll`, `SaveBackRow`, `tf_weapondata_reload`.
- `game_shared/weapons/tf_back_weapon.{h,cpp}`: the eight `kRows` constants go. A runtime table holds the loaded rows; the default row
  (id 0) and the API (`PlacementFor`, `HasOwnPlacement`, `AssignBackSlots`) are unchanged.
- `client/tf_back_weapon_draw.cpp`: the `save` options; skip a weapon without its own row.
- `client/cdll_int.cpp` (`HUD_Init` calls `LoadAll`); `vcpkg.json` (`rapidjson` in `client`); `client/CMakeLists.txt`.
- Self-tests (§5); `TACTICAL_FORCE.md` (the back-weapon section: the files, the schema, the commands).

hl (`features/p13l-weapon-data-files`):
- New `content/tactical-force/data/weapons/` (eight files, plus `weapon_tf_devprimary.json`).
- The gitlink to `tf-base-62`.
- **`CLAUDE.md`** (developer, plus the three agent wiring blocks): the back-weapon convention becomes "every new Primary-slot weapon adds
  `content/tactical-force/data/weapons/<weapon class>.json` with a `backWeapon` slot 0 row (origin and angles in the `Bomb` frame,
  hand-tuned with `tf_dev_backweapon_fit/print … save`); `TestBackWeapon`, `TestBackPenetration` and `TestWeaponDataFiles` fail without
  it".

## 4. Contract

```cpp
// client/tf_weapon_data.h
namespace tf_weapon_data {
constexpr int kVersion = 1;
struct BackSlot { int slot; float origin[3]; float angles[3]; };
struct WeaponData { int version; char className[64]; int slotCount; BackSlot slots[2]; };
struct ParseResult { bool ok; bool newerVersion; char error[160]; };
ParseResult Parse( const char *json, size_t length, const char *expectedClass, WeaponData &out );   // pure
int  LoadAll( char *summary, int summarySize );          // returns the number of files with a problem; fills tf_back_weapon
bool SaveBackRow( const char *className, const tf_back_weapon::Placement &row, char *pathOut, int pathSize );   // dev builds
}
// game_shared/weapons/tf_back_weapon.h (added)
void SetLoadedPlacements( const Placement *rows, int count );   // replaces the loaded table (the default row stays compiled-in)
int  LoadedPlacementCount();
```

## 5. Tests

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestWeaponDataParse` | `Parse` on strings: a valid file; extra unknown keys at the top level, in `backWeapon` and in a slot (ignored, ok); a slot 1 row (accepted); version 2 (ok with `newerVersion`); version 0 or missing (error); class mismatch (error, case-insensitive match accepted); not JSON and a truncated buffer (error with the offset); `backWeapon` missing, `slots` not an array, empty, or without slot 0; duplicate slot; slot 2; origin with 2 or 4 numbers, a string, NaN or `1e9`; angles outside ±360 (each an error with its reason) |
| same | `TestWeaponDataFiles` | the installed files load with no problem, and each of the eight weapons' slot 0 row equals the **`tf-base-61` constants** (kept in the test as a fixture table) **bit for bit**; `weapon_tf_devprimary` equals the default row; a missing file leaves that weapon without its own row (simulated by loading from a non-existent class name) and prints the warning; `tf_weapondata_reload` returns 0 problems |
| same | `TestWeaponDataSave` (dev builds) | `SaveBackRow` to a temporary class name writes a file that `Parse` reads back to the same row; a file with an unknown key keeps that key after the save; the temporary file is removed |
| existing | `TestBackWeapon`, `TestBackPenetration`, `TestBackSlots` | unchanged. They call `PlacementFor` / `HasOwnPlacement`, which now read the loaded table. The self-tests run after `HUD_Init`, so the table is loaded |

**Evidence:** the console at start (`TFDATA loaded 8 files, 0 problems`); a renamed file showing the warning and no back weapon, with no
crash; `tf_weapondata_reload` after an edit moving the gun; screenshots matching the `tf-base-61` look (MP7, AWP); `fit … save` writing
a file. Clean x64 build; no `Host_Error`.

### 5.1 Existing tests that must change

None.

## 6. Risks

- **R-1** A modder's file with a comma or comment error makes that gun disappear. The warning names the file, offset and reason. Comments
  are not allowed (strict JSON); a later version may enable RapidJSON's comment flag.
- **R-2** If the engine filesystem lists the game dir after a base dir that also had `data/weapons`, the mod's copy still wins
  (game-dir first); nothing in `valve` uses that path.

## 7. Defaults chosen

| # | Default | Why |
|---|---|---|
| L1 | `content/tactical-force/data/weapons/<class>.json`, committed in hl, copied by the existing build step | Our own data; no script change |
| L2 | Schema v1 `{ version, class, backWeapon: { slots: [ { slot, origin, angles } ] } }`; unknown keys ignored; newer versions read with a warning | Room for later per-weapon data without breaking old builds |
| L3 | Only the back-weapon placement moves | The human's request; no damage or accuracy migration |
| L4 | RapidJSON, already in PrimeXT's vcpkg set, added to the client feature | No new third-party dependency; no engine change |
| L5 | Client loads at `HUD_Init`; server untouched | Only the client draws the back weapon |
| L6 | Missing or invalid: a warning, and the weapon is not drawn on the back | A visible, explained data problem instead of a wrong-looking default |
| L7 | `tf_weapondata_reload` in all builds; `save` on the dev fit and print commands | Edit or fit, then save and reload, with no rebuild |

## 8. Done when

- **Data:** the eight files are committed and load at start, and the look is identical to `tf-base-61`.
- **Robustness:** missing and invalid files warn without crashing; reload and save work.
- **Tests:** the new tests pass and the existing back tests pass unchanged; clean x64 build; no `Host_Error`.
- **Merge:** the fork is merged as `tf-base-62`; the hl PR carries the data, the gitlink, `TACTICAL_FORCE.md` and the `CLAUDE.md`
  convention (plus the agent blocks).
