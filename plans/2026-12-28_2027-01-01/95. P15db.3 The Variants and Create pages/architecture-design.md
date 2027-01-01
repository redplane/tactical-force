# Architecture design - 95. P15db.3 The Variants and Create pages

- **Task:** 95, P15db.3, feature **F76**. Decisions V1, V2, V12, V14 and the approved three-screen UI ("Weapon variants UI proposal",
  `weapon-variants-p15db/proposal.md` section 5.5: no attachment text on a variant card or a loadout row).
- **Depends on:** 94 (P15db.2: the variant store, `CreateVariant`, `RenameVariant`, `DeleteVariant`, `EquipVariant`, `VariantCheckText`,
  `SlotLabelWithVariant`), hence 93 (`tf_weapon_attach::SlotsFor`, `ItemsFor`, `VariantCharAllowed`).
- **Code read (PrimeXT `origin/master` `7e057c53`):** `menu/tf_loadout_menu.{h,cpp}` (`CTFLoadoutMenu`: `Mode::PreJoin` / `InGame`,
  the catalogue cards `m_card[]`, `OnCard`, `OnCardIndex`, `TryPlace` status texts, the rows `m_rowName[]`, the name edit box
  `m_editField` (`iMaxLength = kNameMax`, `bAllowColorstrings = false`), `Save`, `PushWire`, `Refresh`, `SetStatus`, `StateLine`, the P15bv.1
  scroll helpers, the P15da Change picker and confirm box, `tf_dev_loadoutmenu` at the end of the file with its `TFMENU` / `TFMENUSTATE`
  lines), `menu/tf_menu_style.h`, `game_shared/tf_loadout_ui.{h,cpp}` (`PreviewLine`, `PickerRowFor`, `ProfileFromWires`),
  `game_shared/tf_loadout_choice.cpp` (the catalogue; the ballistic shield is a Primary row).
- **Repos:** PrimeXT only (`tf/p15db3-variant-pages`), then the hl gitlink bump. No mainui edit (the pages are TF screens in `menu/`).

## Goal

Every Primary and Secondary gun card of the pre-join loadout screen opens the gun's Variants page (Default and the player's variants, Equip,
Rename, Delete, Create); Create opens the Create page (slot column, scope list, name field); the loadout rows and the in-game screen show the
variant names.

## Design overview

- **Two pages, one new framework.** `CTFVariantsMenu` (`menu/tf_variants_menu.{h,cpp}`) is a full page pushed over the loadout screen,
  with two panels: **List** (the Variants page) and **Create** (the Create page, "a page" to the player: the List widgets are hidden while it
  shows). Back / Esc on List returns to the loadout screen; Cancel / Esc on Create returns to List. Both use the loadout screen's layout grid
  (1024 wide, scaled), colour set (`tf_menu_style`) and fonts.
- **The loadout screen owns the data.** The variants page never keeps its own store: it works on the loadout screen's `m_store` through a
  small host interface (the screen's selected profile and loadout, `Save()`, `PushWire()`, `Refresh()`, `SetStatus()`), so the file is saved
  by one owner and the loadout screen shows every change at once when the page closes (or immediately: it refreshes on `Show`).
- **Which cards open the page (V1, V2, AC1):** `tf_loadout_choice::OpensVariantsPage( const Choice & )` (pure): the Primary or Secondary slot
  and not a shield (`IsShieldChoice`: the one list of shield class names, today `weapon_ballisticshield`, checked against the registry's
  `WeaponClass::Shield` rows by a self-test). Those cards get a **Variants** button (bottom right of the card) and a click on the card body
  opens the same page; a card click **no longer places** these guns. The shield, knife, grenade, armour and pack cards keep today's
  click-to-place. Before a game only (in a game the screen has no cards, AC10).
- **Texts come from pure functions** (so the self-test pins them and the pages only draw): the card's mark line, the row label, the page
  title, the Create button's state and reason, the Create page's slot row.

## Database changes

None (the file is task 94's).

## API changes

None (no server message changes; the page saves the file and the loadout screen's `PushWire` sets `_tfl` as today).

## Environment variables

None.

## Contract

### Pure additions (`game_shared/tf_loadout_choice.{h,cpp}` and `game_shared/tf_loadout_profile.{h,cpp}`; compiled into the menu)

```cpp
// tf_loadout_choice
bool IsShieldChoice( const char *classname );		// the one list of shield classes in the catalogue
bool OpensVariantsPage( const Choice &c );		// Primary / Secondary and not a shield (AC1)

// tf_loadout_profile
// the catalogue card's mark line (AC2): "Loadout 1 (Long range), 3"; "" when in no loadout of the profile; a Default use shows the number alone
std::string CardMarkText( const Profile &p, const char *classname );
std::string VariantsPageTitle( const char *displayName );	// "M4A1 variants"
enum class CreateState : unsigned char { Enabled = 0, NoProfile, NoSlot, AtCap };
CreateState CreateStateFor( const Store &s, const char *classname );	// order: NoProfile, NoSlot, AtCap
const char *CreateStateText( CreateState c );	// "", "Create a profile first", "This weapon takes no attachments yet", "10 variants at most"
std::string SlotRowText( tf_weapon_attach::SlotKind slot, tf_weapon_attach::ItemId chosen );	// "Scope: ACOG" / "Scope: None" (the Create page's own slot column, not a variant card)
int VariantUsedIn( const Profile &p, const char *classname, const char *variantName );	// bits of the loadouts of the selected profile that use it (the highlight, AC3)
```

`SlotLabelWithVariant` (task 94) gives the row text "M4A1 (Long range)"; the loadout screen keeps appending " - 2 spare magazines ..." as today
(AC9). `tf_loadout_lock::PreviewLine` (the P15da Change confirm preview) and `PickerRowFor` use `SlotLabelWithVariant` for the Primary and
Secondary (AC10: "Primary M4A1 (Long range) | Secondary TMP (TMP ACOG)").

### `menu/tf_variants_menu.{h,cpp}` (new)

```cpp
class ITFVariantsHost	// implemented by CTFLoadoutMenu
{
public:
	virtual tf_loadout_profile::Store &VariantStore( void ) = 0;
	virtual int SelectedLoadoutIndex( void ) const = 0;		// 0-2 of the selected profile; -1 = no profile
	virtual void VariantsChanged( const char *status, bool warn ) = 0;	// Save(), PushWire(), Refresh(), SetStatus( status )
};

class CTFVariantsMenu : public CMenuFramework
{
public:
	enum class Panel { List, Create };
	bool Open( ITFVariantsHost *host, const char *classname );	// false (status "...") for a class that does not open the page
	// the handlers the widgets and tf_dev_loadoutmenu call; true = done, false = refused (the status line says why)
	bool OnEquip( int card );			// 0 = Default, 1.. = the player's variants in creation order (AC4)
	bool OnRenameOpen( int card );			// Default refused
	bool OnRenameOk( const char *name );		// AC5: a refused name keeps the old one and shows VariantCheckText
	void OnRenameCancel( void );
	bool OnDeleteAsk( int card );			// opens the confirm box; Default refused
	bool OnDeleteYes( void );			// the loadouts using it show Default; status "Variant deleted; <n> loadout(s) now use Default"
	void OnDeleteNo( void );
	bool OnCreateOpen( void );			// refused with CreateStateText unless Enabled (AC6)
	bool OnCreateSlot( tf_weapon_attach::SlotKind slot );	// shows that slot's item list (None + ItemsFor)
	bool OnCreateItem( tf_weapon_attach::ItemId item );	// None allowed (clears the slot)
	bool OnCreateOk( const char *name );		// CreateVariant; Ok -> List, the new card focused, status "Variant created", NOT equipped (V14, AC8)
	void OnCreateCancel( void );
	void Back( void );
	Panel GetPanel( void ) const;
	std::string StateLine( void ) const;		// TFMENUSTATE detail for evidence
};
```

- **List panel (AC3):** title `VariantsPageTitle`; a grid of cards (the catalogue card size): **Default** first (the gun's display name, its
  points), then the player's variants in creation order (the variant name, its points: the gun's cost, attachments cost 0); **no attachment
  text on any card**; each card **Equip**; a player variant also **Rename** and **Delete**; the card the selected loadout uses is drawn with
  the catalogue's "in use" highlight (`VariantUsedIn` bit of the selected loadout; Default when the slot holds this gun with no variant).
  At most 11 cards (Default + 10), which fit the grid without scrolling at the smallest supported window (the layout is checked there, AC11);
  **Create** at the top right, greyed with its reason as a hint line (AC6). Back at the bottom left as on the loadout screen.
- **Equip (AC4):** `EquipVariant( store, selectedLoadout, class, name )`: over budget -> today's status "Loadout over 10 points (12)"; no
  profile -> "Create a profile first"; placed -> `VariantsChanged( "Equipped <label> in Loadout <n>" )`. Replacing another gun in the slot
  clears that gun's variant (task 94).
- **Rename (AC5):** an inline name box over the card (the loadout screen's edit box look), prefilled with the current name, `iMaxLength 24`,
  `bAllowColorstrings false`, and a character filter: a key whose character fails `tf_loadout_choice::VariantCharAllowed` is not entered
  (edge case). A refusal shows `VariantCheckText` in the box's message line and keeps the old name.
- **Delete (AC5):** the loadout screen's confirm-box look ("Delete <name>? Loadouts using it will use Default"); Yes ->
  `DeleteVariant`, status as above; the selected loadout's row shows Default at once (edge case: deleting the variant the selected loadout uses).
- **Create panel (AC7):** left column: one row per `SlotsFor( class )` (today **Scope**, showing `SlotRowText`); clicking it shows the item
  list to its right (**None**, **ACOG**, from `ItemsFor`); a **Name** field (24 characters, the same filter); **Create** enabled only when
  the name is not empty and at least one slot has an item; **Cancel**. A refused name shows its `VariantCheckText` on the page and keeps the
  panel open (AC7).
- **The loadout screen (`menu/tf_loadout_menu.{h,cpp}`):** implements `ITFVariantsHost`; `OnCardIndex` of a card with
  `OpensVariantsPage` opens the page instead of `TryPlace`; the card draws a **Variants** button (its own `CMenuAction` over the card's bottom
  right, the same click); the mark line uses `CardMarkText`; the Primary / Secondary rows use `SlotLabelWithVariant`; Remove clears the slot
  and its variant (task 94's `ClearSlot`). In a game nothing changes but the row and preview texts (AC10).

### Test-build hooks (AC12; `tf_dev_loadoutmenu <action> [args]`, the existing command, new actions)

`variants <classname>` (open the page), `variant-equip <n>` (card index, 0 = Default), `variant-rename <n> "<name>"`, `variant-delete <n>`
then `variant-delete-yes`, `variant-create-open`, `variant-create-slot scope`, `variant-create-item <none|acog>`, `variant-create-ok "<name>"`,
`variant-create-cancel`, `variant-back`. Each logs `TFMENU <action> ok|refused <status>` and a `TFMENUSTATE` line that includes the page,
the panel, the cards (`Default*,Long range,...`, `*` = the selected loadout's), the Create state and the focused card.

## Tests to define

### Existing tests that must change

None expected. If an existing self-test pins `PreviewLine`'s text for a loadout, its fixture has no variant, so the text is unchanged.

### Self-tests (test build; `client/tf_loadout_selftest.cpp`, pure)

- `TestOpensVariantsPage`: every catalogue row: true exactly for the Primary and Secondary guns (the TMP and the Serbu included), false for the
  ballistic shield, the knife, grenades, armour; `IsShieldChoice` agrees with the registry's `WeaponClass::Shield` rows.
- `TestCardMarkText`: no use -> ""; Loadout 1 with "Long range" and 3 Default -> "Loadout 1 (Long range), 3"; Loadout 1 Default and 3
  with a variant -> "Loadout 1, 3 (Long range)" (each number followed by its own variant); two variants in two loadouts.
- `TestCreateState`: every state in its order (no profile wins over no slot, no slot over the cap), the AK-47 NoSlot, the 10th variant AtCap.
- `TestRowAndPreviewTexts`: `SlotLabelWithVariant` for Default, a variant, an empty slot; `PreviewLine` part 0 with variant names; no row, card,
  mark or preview text contains "Scope" or "ACOG" unless it is the variant's own name (the "no attachment text" rule; the Create page's own
  slot column is the only place that names an attachment).
- `TestVariantCharFilter`: the field filter refuses `"`, `\`, control bytes and bytes above 0x7E and accepts every other printable character.

### Evidence (screenshots at 1600x900 and at the smallest supported window; driven by the hooks; `TF_LOADOUT_DIR` scratch; test build)

The loadout screen with Variants buttons on the gun cards; the M4A1 page with Default and two variants (Equip / Rename / Delete, Create);
the Create page with Scope, the list open and a name typed; a refused name (duplicate, reserved); Create greyed on the AK-47 (no slot) and at
the cap; Create -> back with the new card focused, not equipped; Equip over budget refused; Delete of the in-use variant -> the row shows
Default; the rows "M4A1 (Long range) - ..." and no attachment text; the in-game read-only screen and the P15da Change preview with the
variant names (single-player and a listen server).

## Files to create / change

- New: `menu/tf_variants_menu.{h,cpp}`.
- Changed: `menu/tf_loadout_menu.{h,cpp}`, `game_shared/tf_loadout_choice.{h,cpp}`, `game_shared/tf_loadout_profile.{h,cpp}`,
  `game_shared/tf_loadout_ui.cpp` (`PreviewLine`, `PickerRowFor`), `client/tf_loadout_selftest.cpp`, the menu CMake list.
- hl: the gitlink bump; `plans/.../95. .../evidence.md`.

## Done when

The x64 real and test builds are clean (the menu DLL included); `tf_loadout_selftest` passes; every hook action logs its `TFMENU` line;
the screenshots above are in the evidence; one real-build smoke run.
