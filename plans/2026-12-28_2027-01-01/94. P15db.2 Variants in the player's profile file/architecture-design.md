# Architecture design - 94. P15db.2 Variants in the player's profile file

- **Task:** 94, P15db.2, feature **F75**. Decisions V3, V4 (client half), V7, V8, V12, V19 (the client sends the names) of
  `weapon-variants-p15db/goal.md`; draft `weapon-variants-p15db/proposal.md` section 5.4.
- **Depends on:** 93 (P15db.1: `tf_weapon_attach`, wire v6, `CheckVariantName`, `tf_variant_names`, the server command). Task 95 depends
  on this one.
- **Code read (PrimeXT `origin/master` `7e057c53`):** `game_shared/tf_loadout_profile.{h,cpp}` (`Store`, `Profile`, `Loadout`, `ParseJson`,
  `ToJson`, `LoadFile`, `SaveFile`, `CheckName`, `PlaceWeapon`, `TryPlace`, `ClearSlot`, `LoadoutMarks`, `WireForLoadout`, `WireForSelected`,
  `RenameRetiredAll`, `RelocateMisplacedAll`, the P15cu.7 conversion and its save-at-once in `client/tf_loadout_client.cpp` `ReadFile`),
  `game_shared/tf_loadout_lock.{h,cpp}` (`SetOf( Profile )`, `FindViewProfile`), `client/tf_loadout_client.cpp` (`SendWire`, `SendSelected`,
  `SendProfile`, `Apply_f`, `TF_Loadout_OnInitHUD`, `TF_Loadout_Reload`), `menu/tf_loadout_menu.cpp` (`PushWire`, `RecomputeView`, the rebuilt
  read-only profile), `client/tf_loadout_selftest.cpp` (the profile tests).
- **Repos:** PrimeXT only (`tf/p15db2-variants-file`), then the hl gitlink bump.

## Goal

The player's loadout file holds one list of variants per weapon, shared by every profile; every loadout slot names the variant it uses; the
file is read, repaired and saved with the P15cu.7 rules; and the client sends each loadout with its attachments (wire v6) and its variant
names (`tf_loadout_names`) at every send point.

## Design overview

- **One store, resolved loadouts.** `Store::variants` is the only place variants live (V3, AC7). Each stored `Loadout` keeps the **names**
  of its Primary and Secondary variants (`variant[2]`, `""` = Default) and a **resolved copy** of their attachments (`attach[2]`).
  `ResolveVariants( Store & )` re-derives every `attach` from `variants` and is called at the end of `ParseJson` and of every operation that
  changes a variant or a slot, so `WireForLoadout( const Profile &, int )`, `tf_loadout_lock::SetOf( const Profile & )`, `ProfileValidity` and
  `LoadoutCost` keep their signatures and read `attach` directly (no caller of P15aq / P15da changes its call).
- **Names are unique per weapon, any letter case** (V7); a slot refers to a variant by **(the slot's class, name)**. Rename rewrites the
  references of that class in every loadout of every profile; delete turns them into Default (V12, AC3).
- **The file format number stays 1** (additive keys, the P15cu.7 precedent); an older build ignores the new keys and drops them only if it
  saves (edge case, accepted by the description).
- **Sending (AC6):** every send point builds the wire from the resolved loadout (v6 only when an attachment is set, task 93) and, when the
  loadout has a variant name, sends `tf_loadout_names` first (task 93's carrier). A loadout of Default guns only is sent exactly as today
  (AC6: no new command, the same bytes).

## Database changes

None (no database). The player's file `%TF_LOADOUT_DIR%\loadouts.json` (else `%APPDATA%\TacticalForce\loadouts.json`) gains additive keys:

```json
{
  "format": 1,
  "selectedProfile": "Main",
  "variants": {
    "weapon_m4a1": [ { "name": "Long range", "attachments": { "scope": "acog" } } ],
    "weapon_tmp":  [ { "name": "TMP ACOG",   "attachments": { "scope": "acog" } } ]
  },
  "profiles": [ { "name": "Main", "selectedLoadout": 1, "loadouts": [
      { "primary": "weapon_m4a1", "primaryVariant": "Long range", "secondary": "weapon_tmp", "secondaryVariant": "TMP ACOG", "...": "today's keys" } ] } ]
}
```

- `variants`: object keyed by weapon class; each value an array in **creation order** (the order the Variants page shows); each entry
  `name` (string) and `attachments` (object keyed by `tf_weapon_attach::SlotToken`, value an item token). An absent key = no variants.
- `primaryVariant` / `secondaryVariant`: written only when not Default (so a Default-only file is written exactly as today).

## API changes (client-server protocol; no HTTP API)

None new (task 93 defined wire v6 and `tf_loadout_names`). This task makes the client use them:

| Send point (`client/tf_loadout_client.cpp`) | What is sent |
|---|---|
| `SendSelected` (join InitHUD, map change, `TF_Loadout_Reload`, an accepted profile change) | `tf_loadout_names` for the selected loadout when it has a name, then `_tfl` = its wire |
| `SendProfile` (P15da registration and Change) | one `tf_loadout_names` per loadout of the profile that has a name, **the selected loadout last**, then `tf_loadout_profile` (unchanged) |
| `Apply_f` (Use now) | the file is re-read (`ReadFile`), the names of the `_tfl` wire are found with `NamesForWire( store, wire, tab )` (the menu sends the tab number; the loadout at that tab of the selected profile first, then any loadout of it with the same wire), `tf_loadout_names` when found, then `tf_loadout_apply` (unchanged) |

## Environment variables

None (`TF_LOADOUT_DIR` exists; evidence runs set it to a scratch folder).

## Contract

### `game_shared/tf_loadout_profile.{h,cpp}` (changed; pure)

```cpp
constexpr int kMaxVariantsPerWeapon = 10;	// V8
struct Variant { std::string name; tf_weapon_attach::Mounted attach; };
struct Loadout { /* today's fields */ std::string variant[tf_loadout_choice::kAttachSlots]; tf_weapon_attach::Mounted attach[tf_loadout_choice::kAttachSlots]; };	// variant "" = Default; attach = resolved (ResolveVariants)
struct Store { std::vector<Profile> profiles; int selectedProfile = -1; std::vector<std::pair<std::string, std::vector<Variant>>> variants; };	// file order kept (a vector of pairs, not a map)

struct LoadReport { /* today's fields */ int droppedVariants = 0; int variantFallbacks = 0; };	// the caller saves at once when either is > 0 (the P15cu.7 rule)

enum class VariantCheck { Ok, Empty, TooLong, BadChar, Spaces, Reserved, Duplicate, TooMany, NoAttachment, NotSupported, NoProfile, NotFound, IsDefault };
const char *VariantCheckText( VariantCheck c );	// the status line of the pages (task 95): "Name is empty", "Name is longer than 24 characters", "Name has a character that is not allowed",
						// "Name cannot start or end with a space", "\"Default\" is reserved", "A variant with this name exists", "10 variants at most",
						// "Choose an attachment", "This weapon takes no attachments yet", "Create a profile first", "Variant not found", "The Default cannot be changed"
const std::vector<Variant> *VariantsOf( const Store &s, const char *classname );	// nullptr = none
const Variant *FindVariant( const Store &s, const char *classname, const char *name );	// any letter case; "" / "Default" -> nullptr (Default)
VariantCheck CreateVariant( Store &s, const char *classname, const char *name, const tf_weapon_attach::Mounted &m );	// appended; every check of AC2 in this order:
	// NotSupported (the class takes nothing), NoAttachment (m empty), an item the class does not take -> NotSupported, the name rule (CheckVariantName), Duplicate, TooMany
VariantCheck RenameVariant( Store &s, const char *classname, const char *oldName, const char *newName );	// the same name rule; its own name in another case is allowed; every reference follows
VariantCheck DeleteVariant( Store &s, const char *classname, const char *name, int *fellBack );	// every reference becomes Default; fellBack = how many slots
// P15bv.5 placing rule + the variant (AC4): TryPlace, then the slot's variant; "" = Default. Refused over budget exactly like TryPlace (attachments cost 0).
PlaceResult EquipVariant( Store &s, int loadout, const char *classname, const char *variantName, tf_loadout_choice::Slot *placed, int *costAfter );
int ResolveVariants( Store &s );	// every loadout's attach from its variant names; a name that no longer exists -> Default; returns the fallbacks (counted)
// the client's names (task 93 carrier)
tf_variant_names::Names NamesForLoadout( const Profile &p, int loadout );	// the display case stored in the variant list
bool NamesForWire( const Store &s, const char *wire, int preferTab, tf_variant_names::Names &out );	// the selected profile's loadout at preferTab (0-2) when its wire equals, else the first that equals; false when none (or no name)
// the loadout screen's texts (task 95 draws them)
std::string SlotLabelWithVariant( const Loadout &l, tf_loadout_choice::Slot slot );	// "M4A1 (Long range)"; the display name alone for Default; "" for an empty slot
```

Behaviour changes of existing functions:

- `PlaceWeapon` / `TryPlace` (a card click or `EquipVariant`): placing a gun into a slot sets that slot's variant to `""` (Default) before
  `EquipVariant` sets it, so a replaced gun never keeps a foreign variant (AC4, edge case of 95). `ClearSlot` clears the variant too.
- `ParseJson`: reads `variants` (below) and `primaryVariant` / `secondaryVariant`, then calls `ResolveVariants`.
- `ToJson`: writes `variants` (only when not empty) and the two slot keys (only when not Default). A store with no variants writes today's text.
- `RenameRetiredAll` (P15bw.1): a `variants` key of a retired class is moved to its replacement (merged after the replacement's own list, then
  the checks below apply); `RelocateMisplacedAll` (P15bn.1): a slot moved to another slot takes its variant name with it.
- `LoadoutCost` / `SlotCostOf`: add `tf_weapon_attach::Cost` of the resolved attachments (0 today).
- `WireForLoadout` / `WireForSelected`: the wire v6 when `attach` is not empty (task 93 `BuildWire`).

### Reading the file (AC5, pure, inside `ParseJson`)

In this order, each case counted in `LoadReport`:

1. a `variants` value that is not an object, a class value that is not an array, an entry that is not an object with a string `name` and an
   object `attachments`: the entry is dropped (`droppedVariants`);
2. an attachment slot token or item token that is unknown, or an item the class no longer takes (`Supports`): the entry is dropped (a variant is
   never kept with a silently removed attachment: it would change what the player plays with);
3. an entry with no attachment left, a bad name (`CheckVariantName`), a duplicate (any letter case, the first in file order is kept);
4. entries past the 10th of a class (file order) (edge case: 12 on one gun -> the first 10 kept, 2 dropped);
5. a slot naming a variant that does not exist (or whose slot is now empty, or holds another class) reads as Default (`variantFallbacks`).

`client/tf_loadout_client.cpp` `ReadFile` saves the file at once when `droppedVariants + variantFallbacks > 0` and logs
`TFLOADOUT profile variants dropped=<n> fallback=<n> saved=<0|1>` (the `convertedMags` pattern). A file with no `variants` key reads exactly
as today (AC5).

### `game_shared/tf_loadout_lock` and the menu's rebuilt profile

`tf_loadout_lock::SetOf( const Profile & )` (`game_shared/tf_loadout_ui.cpp`) needs no change (it uses `WireForLoadout`).
`tf_loadout_lock::ProfileFromWires( const ProfileSet & )` (the P15da read-only profile rebuilt from the three registered wires when no saved
profile matches, `kLockedProfileName`) must keep the attachments of a v6 wire: it copies `Parsed.loadout.attach` into `Loadout::attach` with
no variant name, so its wires equal the registered ones (its tag still matches) and its rows show the gun name alone (the goal's "no
attachment text" rule). `FindViewProfile` matches by wire tags: of two saved profiles that differ only by variant names, the first is shown
(names are not part of the set, task 93).

### `client/tf_loadout_client.cpp` (changed)

`void SendNames( const char *wire, const tf_variant_names::Names &n )` (no-op when both names are empty; logs
`TFLOADOUT client names wire=<w> p="<p>" s="<s>"` at developer 1) called at the three send points of the table above. The test-build
`tf_dev_loadout_set` gains an optional variant: `tf_dev_loadout_set <1-3> <primary|secondary> <classname|-> [variant name]`, and a new
`tf_dev_variant <create|rename|delete> <classname> "<name>" [scope token | new name]` drives the store pure functions and saves (evidence only).

## Tests to define

### Existing tests that must change

None. (The new `Loadout` / `Store` members are added after today's; a Default-only file is written byte for byte as today, which the
existing profile round-trip tests keep checking.)

### Client self-tests (`client/tf_loadout_selftest.cpp`, pure; new functions added to its run list)

- `TestVariantCreate`: every `VariantCheck` of `CreateVariant` in its order: a class that takes nothing (AK-47) -> NotSupported; an empty
  mount -> NoAttachment; an item the class does not take -> NotSupported; "" -> Empty; 25 characters -> TooLong; `"` -> BadChar; " Long" ->
  Spaces; "default" / "DEFAULT" -> Reserved; "long range" after "Long range" -> Duplicate; the 11th -> TooMany; the same name on two guns ->
  Ok (edge case).
- `TestVariantRename`: Ok; to its own name in another case -> Ok; to another variant's name (any case) -> Duplicate; to "Default" ->
  Reserved; every rule of the name; a Default rename -> IsDefault; an unknown one -> NotFound; two profiles using it both follow (edge case).
- `TestVariantDelete`: the loadouts of two profiles that used it read Default, `fellBack` = 2, their wires drop the attachment (v6 -> v3 / v5
  byte-identical to a plain loadout); Default -> IsDefault.
- `TestEquipVariant`: equip a variant into an empty slot, over a slot holding another gun (the old variant cleared), over budget refused
  (with the cost), the ACOG adds 0 points; `PlaceWeapon` after an equip resets the variant; `ClearSlot` clears it.
- `TestVariantFileRead`: each broken case of the reading list (non-object `variants`, a non-array class, an entry without a name, an unknown
  slot token, an unknown item token, an item the class does not take, no attachment, a bad name, a duplicate, 12 on one gun -> 10 kept), each
  counted; a slot naming a missing variant -> Default and counted; a retired class's variants move to the replacement.
- `TestVariantFileRoundTrip`: `ToJson` then `ParseJson` of a store with variants on two guns and two profiles gives an equal store; a store
  without variants writes exactly today's text (pinned string); a file written before P15db (today's fixture) reads with no variants, no
  fallbacks and the same wires.
- `TestVariantWire`: `WireForLoadout` of a loadout with an ACOG M4A1 variant is the v6 wire with `a0`; with both `aa`; with Default only, today's
  wire byte for byte; `NamesForLoadout` and `NamesForWire` (the preferred tab wins when two tabs share a wire; none -> false); the P15da
  `SetOf` of a profile changes when a variant's attachment changes and stays the same when only a name changes.
- `TestVariantSendNames` (pure, through a captured send sink): a Default-only profile sends no `tf_loadout_names`; a profile with names sends
  one per named loadout, the selected last, before `tf_loadout_profile`.

### Evidence (short; test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

One run per case: a scratch file with an ACOG M4A1 variant and a TMP variant (through `tf_dev_variant`), join a listen server: the client log
shows `TFLOADOUT client names` then the v6 wire, the server's `TFLOADOUT equip ... attach=... names=...`; Use now of another tab; a P15da
Change to a profile using the variants; a hand-broken file (12 variants, a missing one) repaired and saved. Single-player: the same file, the
SP equip line.

## Files to create / change

- Changed: `game_shared/tf_loadout_profile.{h,cpp}`, `game_shared/tf_loadout_ui.cpp` (`ProfileFromWires`), `client/tf_loadout_client.cpp`,
  `client/tf_loadout_selftest.cpp` (and `client/tf_loadout_lock_selftest.inc`: `ProfileFromWires` of a v6 set keeps the attachments and the
  tag). `TACTICAL_FORCE.md` is left to task 98.
- hl: the gitlink bump; `plans/.../94. .../evidence.md`.

## Done when

The x64 real and test builds are clean; `tf_loadout_selftest` (new and existing checks) passes; the short evidence runs show the names and
the v6 wire reaching the server in SP and MP; a Default-only profile sends exactly what it sent before (a logged wire compared with
`tf-base-497`); one real-build smoke run.
