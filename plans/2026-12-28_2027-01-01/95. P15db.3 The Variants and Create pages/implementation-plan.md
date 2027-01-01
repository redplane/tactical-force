# Implementation plan - 95. P15db.3 The Variants and Create pages

- **Task:** 95, P15db.3, feature F76. Decisions V1, V2, V12, V14 and the approved three-screen UI (no attachment text on a variant card or a loadout row).
- **Approval:** given by the caller on the human's behalf (the whole P15db feature runs to the end, goal.md and the architect's design are the contract); no plan gate.
- **Repos and branches:** PrimeXT `tf/p15db3-variant-pages` from `tf-base-501` (PR into `master`, then the next free `tf-base-N` tag: task 96 runs in parallel, whoever merges second rebases and takes the next tag), then hl `features/p15db3-variant-pages` (this folder plus the gitlink bump). No mainui edit: the pages are TF screens in `menu/`.
- **Database diagram:** none. **Environment variables:** none. **FGD / back-weapon / ground data:** none (no new weapon).

## Changes (PrimeXT)

| File | Change |
|---|---|
| `game_shared/tf_loadout_choice.{h,cpp}` | `IsShieldChoice` (the one list of shield classes in the catalogue), `OpensVariantsPage( const Choice & )` (Primary / Secondary and not a shield) |
| `game_shared/tf_loadout_profile.{h,cpp}` | pure page texts and states: `CardMarkText` (AC2), `VariantsPageTitle`, `CreateState` / `CreateStateFor` / `CreateStateText` (AC6), `SlotRowText`, `VariantUsedIn`, `VariantNameCharOk` (the field filter) |
| `game_shared/tf_loadout_ui.cpp` | `PreviewLine` writes the variant name in brackets after the gun (AC10, the P15da Change confirm) |
| `menu/tf_variants_menu.{h,cpp}` (new) | `CTFVariantsMenu`: the List panel (Default card + the player's variants, Equip / Rename / Delete, Create at the top right greyed with its reason, the count "n / 10 variants", the inline rename row, the delete confirm box) and the Create panel (attachment-slot column, scope list, 24-character name field with the character filter, Create, Cancel); `ITFVariantsHost`; `CTFVariantNameField` (drops a refused character typed or pasted) |
| `menu/tf_loadout_menu.{h,cpp}` | implements `ITFVariantsHost`; every Primary / Secondary gun card gets a **Variants** button and a card click opens the page instead of placing the gun (the shield, knife, grenade, armour and pack cards keep click-to-place); the card mark line and the Primary / Secondary rows use the variant names; `OnVariantsOpen`, `VariantsChanged`; test-build hooks of `tf_dev_loadoutmenu`: `variants`, `variant-equip`, `variant-rename`, `variant-rename-open|ok|cancel`, `variant-delete`, `-yes`, `-no`, `variant-create-open|slot|item|ok|cancel`, `variant-name`, `variant-back`, `variant-state` (each logs `TFMENU ...` and `TFMENUSTATE variants ...`) |
| `CMakeLists.txt` | `menu/tf_variants_menu.cpp` in the menu library |
| `client/tf_loadout_selftest.cpp`, `client/tf_loadout_variant_pages_selftest.inc` (new) | the self-tests below |

## Design notes

- The page works on the loadout screen's own store (`ITFVariantsHost::VariantStore`): one owner saves the file (`VariantsChanged` = `Save`, `PushWire`, status, `Refresh`).
- Equip refuses over budget with `ValidityText` ("Loadout over 10 points (12)"), no profile with "Create a profile first", and keeps the as_ / Zombie ban refusal of the old card click.
- "Create" returns to the List with the new card focused ("New"), never equipped (V14). A refused name keeps the Create page open and shows its `VariantCheckText`.
- A deleted variant: every loadout using it falls back to Default (task 94), the status line counts them, the rows refresh at once.
- A Framework is a root window, so the page draws alone over the blueprint background; the loadout screen below is untouched.
- The rename box is a row under the page title (the look of the profile-name row of the loadout screen), not a box over the card.

## Test cases (`client/tf_loadout_variant_pages_selftest.inc`, test build, `tf_loadout_selftest`)

- `TestOpensVariantsPage`: every catalogue row (true exactly for Primary / Secondary guns, false for the shield, knife, grenades, armour); the TMP and Serbu open it; the shield keeps click-to-place; `IsShieldChoice` agrees with the registry's `WeaponClass::Shield` rows.
- `TestCardMarkText`: none -> ""; "Loadout 1 (Long range)"; "Loadout 1 (Long range), 3"; "Loadout 1, 3 (Rapid)"; two variants in two loadouts; a gun that takes nothing.
- `TestCreateState`: NoProfile wins over NoSlot and the cap, AK-47 NoSlot, M4A1 / TMP enabled, the 10th variant AtCap (per gun), the reason texts.
- `TestPageTitleSlotRowUsedIn`: "M4A1 variants"; "Scope: None" / "Scope: ACOG"; `VariantUsedIn` (letter case, Default as "" / "Default" / null, other gun, null class).
- `TestRowAndPreviewTexts`: `SlotLabelWithVariant` (Default, variant, empty slot), `PreviewLine` part 0 with the variant names, and the no-attachment-text rule (no mark, row, preview or title says Scope / ACOG except the variant's own name).
- `TestVariantCharFilter`: the field filter over all 256 byte values.
- The hooks (AC12) are exercised by the evidence runs; every action logs its `TFMENU` line.

## Existing tests touched

None changed. Two checks of the same self-test (`P15cr.2 magazines: every row's magazine equals the weapon's MAX_CLIP`, `P15cu.7 packs: every magazine row's ammo equals the weapon's pszAmmo1`) need the weapon info the client only has in a game: they fail in the main menu (independent of this change) and pass in a game; the evidence shows both runs.

## Evidence

Screenshots at 1600x900 and 640x480 driven by the hooks, the in-game read-only screen and a listen server with the Change preview; `TF_LOADOUT_DIR` scratch; test build; one real-build smoke run. See `evidence.md`.
