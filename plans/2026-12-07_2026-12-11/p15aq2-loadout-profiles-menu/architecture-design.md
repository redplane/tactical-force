# P15aq.2: profiles and the two-panel loadout screen in the game's menu: architecture design

- **Task:** P15aq.2 (`plans/2026-12-07_2026-12-11/p15aq2-loadout-profiles-menu/`). Feature: F15aq.2. Goal: `../p15aq-inventory-loadouts/goal.md`.
- **Depends on:** P15aq.1 (the catalogue `tf_loadout_choice`, the profile file `tf_loadout_profile`, the `_tfl` userinfo and the server equip).
- **Status: READY** (after P15aq.1). Approved by the human 2026-12-09: **Option B** (the mod's own menu library, no engine edit), NQ-4 and NQ-7 take
  the defaults, and the wiring text of section 6 is approved. Option A (3.1) is kept for the record only; it is not built.
- **Branches (Option B):** new fork `redplane/mainui_cpp` (of `FWGS/mainui_cpp`), branch `tf/p15aq2-loadout-entry` from the commit the engine pins
  (`93e89c7`), PR into its `master`, tag `tf-menu-base-1`; fork `redplane/PrimeXT` `tf/p15aq2-loadout-menu` from the latest `tf-base-N` adds the submodule
  and the screen, PR, tag `tf-base-N+1`; hl `features/p15aq2-loadout-menu` bumps the gitlink and carries the doc / wiring changes.
- **Author:** architect agent, 2026-12-09. No production code.

## 0. Decisions (all decided by the human 2026-12-09)

**Approved by the human 2026-12-09 ("Approve" to the proposal): every default below is decided.**

| # | Question | Default used | Alternatives |
|---|---|---|---|
| **NQ-3** (decided: Option B, [human] 2026-12-09) | **Engine edit (A) or the mod's own menu library (B)?** The human allowed an engine edit. It is not needed: the stock engine first looks for a menu library **in the mod's folder** (`tactical-force/bin/menu_amd64.dll`, `engine/common/lib_common.c:213-220`, `COM_GetCommonLibraryPath( LIBRARY_GAMEUI )`) and only then uses its own `menu.dll`. mainui's README documents this as the way a mod ships its own menu. | **Option B (recommended):** no engine change at all. Fork only the menu library (`redplane/mainui_cpp`, a 10-20 line diff: one "Loadouts" button in `menus/Main.cpp`), build it with the game (PrimeXT CMake) into `tactical-force/bin/menu_amd64.dll`. The loadout screen itself is our code in PrimeXT (`menu/`), sharing `game_shared/tf_loadout_*` with client and server. CLAUDE.md "never edit the engine" stays true. | **Option A:** fork `xash3d-fwgs` **and** `mainui_cpp` (the menu is a nested submodule of the engine), point the engine at the menu fork, put the screen in the menu fork, build with `build-engine.bat`. Two forks, the TF screen ships in the engine's shared `menu.dll` (every game run by that engine sees it), the catalogue is copied into a second repository (drift), and every engine update needs a rebase. |
| **NQ-4** (decided: default approved [human] 2026-12-09) | How a weapon goes in, how an in-game change is confirmed. | **Click a card**: it goes into its own slot of the selected tab (replacing). Every change is saved at once. In game (P15aq.3) a **"Use now"** button applies; closing without it keeps the current weapons and the edit is used at the next spawn. | Drag and drop as well; apply on every click in game. |
| **NQ-7** (decided: default approved [human] 2026-12-09) | Where the entry is and what it is called. | **"Loadouts"** in the main menu, under "Multiplayer" (also in the in-game Esc menu, where it opens the in-game variant of P15aq.3). | Inside "Multiplayer" or "Configuration"; another name ("Inventory"). |

## 1. Goal

A "Loadouts" screen in the game's menu where the player manages profiles and fills the 3 loadouts of the selected profile from a catalogue, saved at once
to the profile file, and the selected loadout is what the server receives.

## 2. Findings

- The engine loads `<gamedir>/<dllpath>/menu` first (`gameinfo.txt` `dllpath "bin"`; on x64 the name gets `_amd64` like `client_amd64.dll`), then falls back
  to its own `menu.dll` (`cl_gameui.c:1362-1373`). `-menulib` can override it; `run.bat` does not pass it.
- mainui (`engine/xash3d-fwgs/3rdparty/mainui`, `FWGS/mainui_cpp` at `93e89c7`, GPL-3.0+) builds one `menu` target from globbed sources and installs it to
  `${GAMEDIR}/${CLIENT_INSTALL_DIR}` (the same variables PrimeXT uses: `tactical-force` / `bin`). It calls `set_target_postfix( menu )`, which the parent
  project must define (PrimeXT has `XASH_BUILD_POSTFIX` in `cmake/LibraryNaming.cmake`).
- A screen registers itself with `ADD_MENU( menu_<name>, <class>, <show fn> )` (a static object, no central list), so extra source files added to the
  `menu` target by the parent project add screens **without editing mainui**. Only the main-menu button needs a mainui edit (`menus/Main.cpp`).
- Menu engine API: `EngFuncs::CvarSetString` / `GetCvarString` / `GetCvarFloat`, `ClientCmd`, `ClientInGame`, `KEY_SetDest`; widgets: `CMenuFramework`,
  `CMenuPicButton`, `CMenuAction`, `CMenuField` (text entry), `CMenuSpinControl`, `CMenuYesNoMessageBox`, `CMenuItemsHolder`. Coordinates are a virtual
  1024 x 768 space scaled to the window.
- mainui is GPL-3.0; the TF game code files are GPL-3.0 as well (`content/tactical-force/licenses/GPL-3.0.txt` ships already): no licence conflict.
- Keeping the menu fork at the engine's pinned mainui commit keeps the menu API version equal; both are bumped together.

## 3. Design

### 3.1 Build and ownership (Option B)

```
hl
 |- engine/xash3d-fwgs          (stock FWGS, unchanged; its own menu.dll stays in dist\x64 as the fallback)
 |- game/primext (redplane/PrimeXT)
      |- external/mainui_cpp     NEW submodule -> redplane/mainui_cpp (fork), tag tf-menu-base-N
      |- menu/                   NEW: the TF screens (our code), added to the "menu" target
      |- game_shared/tf_loadout_choice.*, tf_loadout_profile.*   (P15aq.1, compiled into client, server, menu)
      |- CMakeLists.txt          option BUILD_MENU (ON), set_target_postfix(), add_subdirectory(external/mainui_cpp), target_sources(menu ...)
 => dist\x64\tactical-force\bin\menu_amd64.dll   (the engine loads it for Tactical Force)
```

The menu fork diff (kept minimal): `menus/Main.cpp`: a "Loadouts" text button under "Multiplayer" that runs `menu_tfloadout` (shown both before joining
and in the in-game Esc menu). Nothing else in mainui changes. The fork flow is the PrimeXT one: `tf/<slug>` from the latest `tf-menu-base-N`, PR into
the fork's `master`, tag `tf-menu-base-N+1`, then a PrimeXT PR bumps `external/mainui_cpp`. An upstream mainui fix is merged into the fork with a
`Backport-of:` trailer. When the engine submodule is bumped, the menu fork is rebased to the engine's new pinned mainui commit in the same change.

**Option A (if chosen instead):** fork `FWGS/xash3d-fwgs` to `redplane/xash3d-fwgs` (repoint `engine/xash3d-fwgs` in hl's `.gitmodules`) and `FWGS/mainui_cpp`
to `redplane/mainui_cpp` (repoint `3rdparty/mainui` in the engine fork's `.gitmodules`); the screen files go into the mainui fork; `tf_loadout_choice` and
`tf_loadout_profile` are copied into it (with a self-test in the game comparing the copies); `build-engine.bat` builds the menu into `dist\x64\menu.dll`;
flow `tf/<slug>` -> PR -> tag `tf-engine-base-N` for the engine fork as well. No engine core file changes in either option.

### 3.2 The screen (`menu/tf_loadout_menu.cpp`, `CTFLoadoutMenu : CMenuFramework`, command `menu_tfloadout`)

Layout in the virtual 1024 x 768 space (dark panels of our own: graphite background, olive panel, amber accent; no image files, no CrossFire art):

- **Top bar:** title "LOADOUTS"; profile picker (`CMenuSpinControl`: `< Linh >`), buttons **New**, **Rename**, **Delete**; Back (Esc).
- **Left panel (x 24-404):** tabs **1 2 3** (the selected tab is the loadout that will be used; choosing a tab selects it and saves); rows **Primary**,
  **Secondary**, **Melee** (shown, locked: "No melee weapon yet"), then two small grenade slots **Explosive grenade** and **Flashbang**. A filled row
  shows the weapon name and a **Remove** button; an empty row says "Empty"; a stored class this version does not know shows "Unknown: <name>".
- **Right panel (x 420-1000):** filter buttons **All, Primary, Secondary, Melee, Grenade**; a grid of 3 columns x up to 7 rows of cards (19 weapons fit, no
  scrolling). A card: a simple silhouette drawn with fills by slot kind, the name, and a badge "Loadout N" for each loadout of the selected profile that
  holds it. Melee shows "No melee weapon is available yet" (an empty result, not an error).
- **Footer:** a status line (the last action, or the file message). In P15aq.3 the in-game variant adds the change status and **Use now**.
- **Editing only before joining (human 2026-12-09):** whenever `EngFuncs::ClientInGame()` is true (B, or the Esc menu's "Loadouts"), the screen opens
  in `Mode::InGame`: contents are read-only (no Remove, catalogue hidden, no profile operations); only the tabs work. This task builds the mode switch
  (rows without Remove, the hidden catalogue, the handler guards); P15aq.3 adds the status line and Use now.

Behaviour (all mouse-only; every action is a call into `tf_loadout_profile`, then save, then refresh):

- **Card click:** `PlaceWeapon( store, tab, classname )` -> its own slot, replacing; never another slot kind.
- **Remove:** `ClearSlot`. **Tab:** `SelectLoadout`. **Profile picker:** `SelectProfile` (pre-join only).
- **New / Rename:** a small dialog with a `CMenuField` (max 24 chars) and OK / Cancel; the `NameCheck` result is shown in the dialog ("A profile with this
  name already exists", "Use 1 to 24 characters", "You can have at most 10 profiles").
- **Delete:** `CMenuYesNoMessageBox` "Delete profile <name>?"; deleting the selected profile selects the next one (or none).
- **No profile:** the left panel shows "Create a profile to start" with a **Create profile** button; the catalogue is visible but a click says
  "Create a profile first". A player who never creates one plays with nothing (P15aq.1).
- **After every save:** `CvarSetString( "_tfl", WireForSelected( store ))`, so the next connect (or a running connection) sends it.
- **On Show():** reload the file (another copy of the game may have saved: the last save wins). On `UI_Init` (menu start) also load the file and set
  `_tfl` (the client does the same in P15aq.1; both use the same code, the result is equal).

### 3.3 Missing or unreadable file

- Missing: start with no profile, no message (a first start).
- Unreadable or a newer format: start with no profile and show a message box: "Your saved loadouts could not be read (<reason>). The file was not changed."
  The screen remembers this; the **first save** afterwards first copies the old file to `loadouts.unreadable-<yyyyMMdd-HHmmss>.json` in the same folder
  (`SaveFile( ..., keepUnreadableCopy = true, &keptAs )`) and the status line says "Your old file was kept as <name>". It never overwrites silently.
- A save that fails (`CannotCreateDir` / `CannotWrite`): the status line says "Could not save: <folder>"; the screen keeps working in memory.

### 3.4 Text fitting

Names are cut with "..." to the width of their box (`UI::Font` width measurement). The 24-char profile name and the longest weapon name ("Colt Python",
"FAMAS G2") fit at 1600 x 900 and at 640 x 480 (the smallest window the engine opens); the evidence includes both.

### 3.5 Test-build hooks for evidence without a mouse

`TF_NO_MOUSE=1` runs cannot click. The menu registers, in the test build only (`TF_DEV_TESTS` also defined for the menu target), `tf_dev_loadoutmenu
<action> [args]` with actions `open`, `profile-new <name>`, `profile-rename <name>`, `profile-delete`, `profile-select <n>`, `tab <1-3>`, `filter <all|primary|
secondary|melee|grenade>`, `place <classname>`, `remove <slot>`, `close`: each calls exactly the handler the widget calls, so screenshots show the real
screen reacting.

## 4. Contract (signatures only)

```cpp
// menu/tf_loadout_menu.h
class CTFLoadoutMenu : public CMenuFramework
{
public:
	enum class Mode { PreJoin, InGame };			// InGame: P15aq.3, read-only (human 2026-12-09): no Remove, catalogue hidden, no profile ops; tabs + status + Use now only
	CTFLoadoutMenu();
	void Show() override;					// reload the file, pick the mode from EngFuncs::ClientInGame()
	bool KeyDown( int key ) override;			// Esc = back; P15aq.3: the key bound to tf_loadout_menu closes
	// handlers (also called by tf_dev_loadoutmenu)
	void OnCard( const char *classname );
	void OnRemove( tf_loadout_choice::Slot slot );
	void OnTab( int loadout );				// 0-2
	void OnFilter( tf_loadout_choice::Filter f );
	void OnProfileSelect( int index );
	void OnProfileNew( const char *name );
	void OnProfileRename( const char *name );
	void OnProfileDelete( void );				// after the confirm box
private:
	void Save( void );					// SaveFile + CvarSetString( "_tfl", ... ) + status line
	void Refresh( void );					// rows, cards, marks, buttons from m_store
	tf_loadout_profile::Store m_store;
	bool m_fileWasUnreadable = false;
	Mode m_mode = Mode::PreJoin;
};

// game_shared/tf_loadout_choice.h, added by this task (pure)
enum class Filter : unsigned char { All = 0, Primary, Secondary, Melee, Grenade };
bool MatchesFilter( const Choice &c, Filter f );		// Grenade = Explosive or Flash
const char *FilterLabel( Filter f );				// "All", "Primary", "Secondary", "Melee", "Grenade"
int FitText( const char *text, int maxChars, char *out, int size );	// cut with "..." (the menu measures pixels; this is the char fallback)

// menu/tf_loadout_widgets.h
class CTFSlotRow;      // label, weapon name, Remove button, locked state
class CTFWeaponCard;   // silhouette, name, up to 3 "Loadout N" badges, click -> OnCard
class CTFTabStrip;     // 1 2 3
class CTFFilterBar;    // All Primary Secondary Melee Grenade
// menu/tf_profile_dialogs.h
class CTFProfileNameDialog;   // CMenuField + OK / Cancel; shows the NameCheck message
// registration (menu/tf_loadout_menu.cpp)
ADD_MENU( menu_tfloadout, CTFLoadoutMenu, UI_TFLoadout_Menu );
```

## 5. Tests to define

### 5.1 Client suite (`client/tf_loadout_selftest.cpp`, the same command as P15aq.1; the model code is shared, so the client tests what the menu runs)

| Test | Covers |
|---|---|
| `TestLoadoutFilter` | All = 19; Primary 14; Secondary 3; Melee 0; Grenade 2 (M61, flashbang); labels. |
| `TestLoadoutFitText` | short text unchanged; 24 chars into 12 -> 9 + "..."; size too small; empty. |
| `TestLoadoutUnreadableKeep` | `SaveFile` with `keepUnreadableCopy` writes the copy first and returns its name; without it no copy; a folder that cannot be created -> `CannotCreateDir` (a path under a file). Uses a temp folder under `TF_LOADOUT_DIR`. |
| `TestLoadoutTwoWriters` | two `Store`s saved one after the other: the file holds the second; a reload sees it. |

(`TestLoadoutProfileOps`, `TestLoadoutProfileJson` from P15aq.1 already cover create / rename / delete / select / place / remove / marks.)

### 5.2 Menu checks (test build, `tf_dev_loadoutmenu`, logged as `TFMENU <action> ok|refused <why>`)

A scripted run: open with no file (no-profile state), `profile-new Linh`, place AK-47, Glock 17, M61, flashbang, `tab 2`, place AWP, `tab 3`, place AK-47
again (two "Loadout" marks on the AK-47), `remove primary`, `filter melee` (empty note), `profile-new linh` (refused duplicate), 10 profiles + an 11th
(refused), `profile-delete` on the selected one; then a corrupt file (unreadable message, the copy kept at the first save).

### 5.3 Existing tests that must change

None.

### 5.4 Evidence (test build, worktree dist, `run.bat` 1600 x 900 and `TF_WINDOW_SIZE=640x480`, `TF_LOADOUT_DIR` scratch)

Screenshots: the main menu with "Loadouts"; the screen with no profile; a filled loadout; the marks (AK-47 in loadouts 1 and 3); an empty loadout; the
locked melee row; the Melee filter; the unreadable-file message; the 640 x 480 layout with a 24-char profile name. A restart shows the same profiles and
selections. **Real-build smoke run:** a profile made in the screen (by the human or by `tf_dev_...` in the test build, then the real build started) is sent
and equipped in SP and on an MP listen server (`TFLOADOUT recv` / `equip`).

## 6. Files to create / change (Option B)

- **New repository** `redplane/mainui_cpp` (fork of `FWGS/mainui_cpp`): `menus/Main.cpp` ("Loadouts" button). Tag `tf-menu-base-1`.
- Fork `game/primext`: `.gitmodules` + `external/mainui_cpp`; `CMakeLists.txt` (`option(BUILD_MENU "Build the Tactical Force menu library" ON)`,
  `set_target_postfix`, `add_subdirectory`, `target_sources( menu PRIVATE menu/*.cpp game_shared/tf_loadout_choice.cpp game_shared/tf_loadout_profile.cpp )`,
  rapidjson include, `TF_DEV_TESTS` when `TF_TEST_BUILD`); new `menu/tf_loadout_menu.{h,cpp}`, `menu/tf_loadout_widgets.{h,cpp}`,
  `menu/tf_profile_dialogs.{h,cpp}`, `menu/tf_menu_style.h`; `game_shared/tf_loadout_choice.{h,cpp}` (filter, fit); `client/tf_loadout_selftest.cpp`;
  `TACTICAL_FORCE.md` ("Loadouts: the menu").
- hl: `scripts\build-game.bat` (the `nosubmodule` check also looks for `external\mainui_cpp\CMakeLists.txt`; nothing else: the `install` target already
  copies to `dist\x64\tactical-force\bin`); `README.md` (the mod ships its own menu library).
- **Wiring update when this lands** (`CLAUDE.md` Conventions and the identical "Project wiring - hl" block in `.claude/agents/architect.md`,
  `developer.md`, `product-owner.md`; text **approved by the human 2026-12-09**, applied by the developer in this task's hl PR; the Option A variant below does not apply):
  - Stack line: "... on the stock, unmodified Xash3D FWGS engine; **the main menu is the mod's own `menu_amd64.dll`, built from the fork
    `redplane/mainui_cpp` (submodule `game/primext/external/mainui_cpp`) plus our screens in `game/primext/menu/`; the engine loads it from
    `tactical-force/bin` before its own menu.** Never edit the engine."
  - Game-code changes: "**Menu changes** to mainui itself go into `redplane/mainui_cpp`: branch `tf/<slug>` from the latest `tf-menu-base-N`, PR, tag
    `tf-menu-base-N+1`, then a PrimeXT PR bumps `external/mainui_cpp`; the fork stays on the engine's pinned mainui commit and is bumped with the engine.
    TF screens live in PrimeXT `menu/` (no mainui edit needed)."
  - Source layout adds `game/primext/menu/` and `external/mainui_cpp`.
  - With **Option A** instead: replace "Never edit the engine" with "The engine is the fork `redplane/xash3d-fwgs` (P15aq): changes only in its menu
    (`3rdparty/mainui` -> `redplane/mainui_cpp`); same `tf/<slug>` / PR / tag `tf-engine-base-N` flow; never change the engine core without asking."

## 7. Database, API, environment variables

Database none; API none; environment `TF_LOADOUT_DIR` (P15aq.1) is also read by the menu (same function).

## 8. Risks

- Menu API version: the fork must stay on the engine's pinned mainui commit (`TestMenuMatchesEngine` is not possible in code; the PR checklist compares
  the two commits).
- The mainui font renderer on Windows is GDI; very small windows may cut text: the 640 x 480 evidence checks it.
- A player with an old `dist` that lacks `menu_amd64.dll` sees the stock menu (no Loadouts button) and still plays: the client sets `_tfl` from the file.

## 9. Done when

The menu fork PR is merged and tagged; the PrimeXT PR (submodule, CMake, screens, tests) is merged and tagged; hl bumps the gitlink; self-tests and the
scripted menu run pass; the evidence screenshots and the real-build smoke run are in `evidence/`; the wiring update is approved and applied.
