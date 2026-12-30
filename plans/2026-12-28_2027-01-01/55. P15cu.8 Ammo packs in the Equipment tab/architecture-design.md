# P15cu.8 Ammo packs in the Equipment tab - architecture design

- **Task:** 55, P15cu.8, feature F38 (`features.md` section P15cu). Goal Q19 ("(No gun compatible)"), Q19a (all 12 types, the loadout's first), Q24 (the card and gun-row texts).
- **Depends on:** 54 (`tf_ammo_packs`, `Loadout::packs`, `StepPacks`, `GunRowText`, `DisplayOrder`, `Compatible`; 54 already removed the P15cr.3 magazine cards).
- **Needed by:** 56.
- **Code read:** PrimeXT `tf-base-451`: `menu/tf_loadout_menu.cpp` (the Equipment filter's armour cards and the P15cr.3 magazine cards: `m_magPlus` / `m_magMinus` placed over the card's lower right corner, `m_magCardK`, `Refresh` building the filtered card list with magazine cards as negative entries, `OnExtraMags`, the status line texts, the slot rows' `SpareText`, the dev dump line, `tf_dev_loadoutmenu mags`), `menu/tf_loadout_menu.h`, `menu/tf_menu_style.h`, `game_shared/tf_loadout_choice.h` (the scroll helpers `ScrollMaxRow`, `ThumbFor`, ...).
- **Scope:** single-player and multiplayer (the same Loadouts screen).
- **Branches:** PrimeXT `tf/p15cu8-ammo-pack-cards`; `hl` `features/p15cu8-ammo-pack-cards`.

## Goal

The Equipment tab shows one card per ammo type after the armour cards, with "-" / "+", the pack count, the loadout's types first and a "(No gun compatible)" warning on a type neither the Primary nor the Secondary uses.

## Design decisions

| # | Decision |
|---|---|
| D8.1 | **Cards:** after the two armour cards of the Equipment filter, 12 pack cards in `tf_ammo_packs::DisplayOrder( primary, secondary )` (the Primary's type, the Secondary's, then the rest in table order). A card reads, on its lines: title `<display name> - <n> rounds - 1 point` (e.g. "5.56 NATO - 30 rounds - 1 point"), the mark `Packs: N`, and, when `!Compatible( type, primary, secondary )`, a small dim line `(No gun compatible)` in the row font (with or without packs, Q19 / Q19a). The cards reuse the card widget and the scroll window of the screen (whole rows, `ScrollMaxRow`), so the 14 Equipment cards scroll at the smallest supported window and never overlap. The "All" filter does not show pack cards (they are not catalogue rows), exactly like the old magazine cards. |
| D8.2 | **Buttons:** one "-" and one "+" per visible pack card (12 pairs, created once, placed over the card's lower right corner as the magazine buttons were, shown only for a visible card); "+" calls `StepPacks( +1 )`: over the budget it is refused with the status line `Not enough points: one more <type> pack costs 1, <n> left`; "-" at 0 does nothing (status `No <type> packs to give back`, dim button); "+" at 10 packs is dim. Counts are saved in the profile at once (as every other change) and shown again after a restart. |
| D8.3 | **The warning moves at once (AC2):** the order and the warning are recomputed in `Refresh` from the stored Primary / Secondary, which runs after every placement; changing the Primary from an M4A1 to an AK-47 moves "(No gun compatible)" from the 7.62x39 card to the 5.56 card and keeps the 5.56 packs (54: a placement never touches packs). |
| D8.4 | **Gun rows (AC4):** the Primary / Secondary slot rows read `tf_ammo_packs::GunRowText( name, SpareAtSpawn( kind ), RoundsFor( type, packs[type] ))`: "M4A1 - 2 spare magazines + 60 rounds", or "M4A1 - 2 spare magazines" without packs of its type. |
| D8.5 | **In a game (AC5):** the B-key screen is read-only like the rest (today's rule: the in-game screen applies a whole tab; the pack buttons are hidden in game, the cards show the counts). Pre-join they can be changed. |
| D8.6 | **Help text:** a pack card's hover / select status line: `A pack is kept whatever your guns: its rounds are carried from the spawn and fill any gun of this type you pick up`. |

## Database changes

None.

## API changes

None.

## Environment variables

None.

## Contract

- `menu/tf_loadout_menu.h`: `CMenuAction m_packPlus[tf_ammo_packs::kTypes], m_packMinus[tf_ammo_packs::kTypes]; int m_packCardK[tf_ammo_packs::kTypes]; int m_packOrder[tf_ammo_packs::kTypes];` `bool OnPackStep( int type, int delta );` (replaces `m_magPlus` / `m_magMinus` / `m_magCardK` / `OnExtraMags`).
- `Refresh`: pack cards are negative entries `-( 1 + orderIndex )` in `m_filtered` after the armour rows when `m_filter == Filter::Equipment`.
- The dev dump line: `packs=<type>:<n>,... order=<types> warn=<types> packButtons=<12 bits>`.
- `tf_dev_loadoutmenu packs <type token> <+n|-n|=n>` (replaces `mags`): presses "+" / "-" through `OnPackStep`; `tf_dev_loadoutmenu dump` prints the line above.
- No new pure function beyond task 54's (`DisplayOrder`, `Compatible`, `GunRowText`, `RoundsFor`), which the self-test already covers.

## Tests to define

- `client/tf_loadout_selftest.cpp`, new **`TestPackCardRules`** (AC6, the menu's pure inputs): for an M4A1 + HK USP profile `DisplayOrder` gives 5.56, .45 first and the warning set is the other 10; after `PlaceWeapon( ak47 )` 7.62x39, .45 first and 5.56 warned, the 5.56 packs unchanged; a knife-only loadout warns all 12; MP5 + Glock 18: one 9 mm card first, no warning on it; a converted old profile (task 54's file) shows its packs in the order.
- Menu driver (test build) run in the evidence: `tf_dev_loadoutmenu filter equipment`, `packs 556nato +3`, `packs 556nato +2` (refused over budget with the status line), `packs 9mm -1` at 0 (nothing), `place weapon_ak47` then `dump` (the warning moved, the packs kept), restart the game and `dump` (the counts read back).
- Screenshots: the Equipment tab at 1600x900 and at the smallest supported window (`TF_WINDOW_SIZE=1024x768`), scrolled top and bottom; the gun rows with and without packs; the in-game (B) screen with the buttons hidden.

### Existing tests that must change

The P15cr.3 magazine-card checks of the menu evidence (the `tf_dev_loadoutmenu mags` action and the `mags=` / `magButtons=` fields of the dump) are replaced by `packs` (task 54 removed the cards; this task adds the replacement). No self-test pinned the card layout.

## Files to create / change (PrimeXT)

- Change: `menu/tf_loadout_menu.{h,cpp}`, `client/tf_loadout_selftest.cpp`, `TACTICAL_FORCE.md` (the Loadouts screen: "Ammo packs in the Equipment tab (P15cu.8)").
- `hl`: `evidence.md`, small screenshots, the gitlink.

## Done when

The self-test passes, the driver run and screenshots show AC1-AC6 in SP (main menu) and before joining a listen server, clean x64 real and test builds, a real-build smoke run, PR merged, tag and gitlink bumped.

## Status

**Ready** once 54 is merged.
