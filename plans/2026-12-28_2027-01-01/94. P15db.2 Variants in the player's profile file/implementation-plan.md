# Implementation plan - 94. P15db.2 Variants in the player's profile file

Task 94, feature F75. Design: `architecture-design.md` (same folder). Approved by the human through the caller (goal.md V3, V4, V7, V8, V12, V19); no
plan-approval stop.

## Changes

Repo PrimeXT (fork), branch `tf/p15db2-variants-file` from `tf-base-500` (origin/master `35d66b57`), PR into `master`, tag `tf-base-501`.
Repo hl: branch `features/p15db2-variants-file` from `main`: the gitlink bump, this plan, `evidence.md`, the task's `description.txt` and `architecture-design.md`.

| File | Change |
|---|---|
| `game_shared/tf_loadout_profile.h` / `.cpp` | `Variant`, `Store::variants`, `Loadout::variant[2]` + `attach[2]`, `kMaxVariantsPerWeapon`, `LoadReport::droppedVariants` / `variantFallbacks`, `VariantCheck` (+ text), `VariantsOf`, `FindVariant`, `CreateVariant`, `RenameVariant`, `DeleteVariant`, `EquipVariant`, `ResolveVariants`, `NamesForLoadout`, `NamesForWire`, `NameSendsForSelected`, `NameSendsForProfile`, `SlotLabelWithVariant`; `ParseJson` reads `variants` + `primaryVariant` / `secondaryVariant` with the AC5 repair list; `ToJson` writes them only when set; `PlaceWeapon` / `TryPlace` / `ClearSlot` reset the slot's variant; `RenameRetiredAll` moves a retired class's variants; `RelocateMisplacedAll` moves the variant name with the gun; `WireForLoadout` / `LoadoutCost` read the resolved attachments (wire v6 only when one is set) |
| `game_shared/tf_loadout_ui.cpp` | `ProfileFromWires` keeps the attachments of a v6 wire (same tag, no variant name) |
| `client/tf_loadout_client.cpp` | sends `tf_loadout_names` before the selected wire (`SendSelected`: join, map change, `TF_Loadout_Reload`, accepted profile change), before `tf_loadout_profile` (one per named loadout, selected last) and before `tf_loadout_apply` (names found in the file by the applied wire and tab, read without side effects); saves the file at once after a repair (`TFLOADOUT profile variants dropped= fallback= saved=`); test build: `tf_dev_variant <create\|rename\|delete> <class> "<name>" [scope token \| new name]`, `tf_dev_loadout_set` takes an optional variant name |
| `client/tf_loadout_variant_selftest.inc` (new), `client/tf_loadout_selftest.cpp` | the self-tests below, included and run from `tf_loadout_selftest` |

No `tf_version.h`, no wire, no server, no menu-DLL change (the menu screens are task 95). No FGD change (no weapon added). No database.

## Test cases (`tf_loadout_selftest`, test build, pure)

- `TestVariantCreate`: NotSupported (AK-47; an item the gun does not take), NoAttachment, Empty, TooLong (25 vs 24), BadChar, Spaces (leading and
  trailing), Reserved (any case), Duplicate (any case), same name on another gun Ok, TooMany (11th), NoProfile, status texts.
- `TestVariantRename`: Ok, its own name in another case, Duplicate, Reserved, the whole name rule, IsDefault, NotFound (unknown and another gun's),
  two profiles both follow.
- `TestVariantDelete`: two slots of two profiles fall back (`fellBack` 2), the wire is byte-identical to a plain loadout (v3), the list is gone,
  IsDefault, NotFound.
- `TestEquipVariant`: into an empty slot, the TMP into the Secondary, the ACOG adds 0 points, over another gun clears the old variant, `PlaceWeapon`
  resets, `ClearSlot` clears, unknown / foreign variant refused, bad loadout, over the 10-point budget refused with the cost.
- `TestVariantFileRead`: each AC5 case (non-object `variants`, non-array class, entry without name / attachments, unknown slot token, unknown item
  token, item the gun does not take, no attachment, bad names, duplicate, 12 on one gun -> 10 kept), counted; slot naming a missing variant, another
  gun's, or on an empty slot -> Default, counted; retired class moves its variants (and they are checked against the replacement); relocated gun
  takes its variant name.
- `TestVariantFileRoundTrip`: variants on two guns and two profiles round trip to an equal store and the same text; a store with no variants writes
  no variant key; a pre-P15db file reads with no variants, no fallbacks, a v3 wire.
- `TestVariantWire`: v6 `a0` / `aa` wires, the server's parser reads them back, Default-only v3 byte for byte, `NamesForLoadout`, `NamesForWire`
  (preferred tab wins; none -> false), the P15da set tag (same when only a name changes, different when an attachment changes),
  `ProfileFromWires` keeps the attachment and the tag, `SlotLabelWithVariant`.
- `TestVariantSendNames`: Default-only profile sends nothing; named loadouts send one each, the selected last, a repeated wire once; the carrier text.

## Existing tests touched

None changed. The new `Loadout` / `Store` members are added after the old ones and a Default-only file is written as before (the existing profile
tests still check it).

## Database impact

None. The player's file `loadouts.json` gains additive keys (`variants`, `primaryVariant`, `secondaryVariant`); format number stays 1.

## New environment variables

None.

## Evidence (short, test build, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test`)

1. `tf_loadout_selftest` all PASS (real build: compiles, no test code).
2. Listen server: scratch file with an ACOG M4A1 + a TMP variant built through `tf_dev_variant`, join: client `TFLOADOUT client names` then the v6 wire,
   server `TFLOADOUT equip ... attach=... names=...`; a Default-only run shows the v3 wire as before.
3. Single-player: the same file; a plain `changelevel` keeps the equipped variant (the client reloads the file and sends names + v6 wire).
4. Hand-broken file (12 variants on a gun, a slot naming a missing one): repaired and saved at once.
5. One real-build smoke run.
