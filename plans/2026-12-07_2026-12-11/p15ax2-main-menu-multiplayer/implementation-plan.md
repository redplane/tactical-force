# P15ax.2: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15ax2-main-menu-multiplayer/` (`description.txt` + `architecture-design.md`, status READY). Phase: PLAN, waiting for approval.
Base: `main` (P15ax.1 merged), `game/primext` at `tf-base-190`, mainui fork at `tf-menu-base-3`. Worktree `D:\big-projects\hl-p15ax1` reused (or `hl-p15ax2`) with its own `dist\x64`
(never the human's), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` (and `game` for the smoke). Evidence driven by a cfg (`+exec`) and the D7 dev commands: no mouse, no focus.

## 1. Changes

mainui fork `redplane/mainui_cpp` (branch `tf/p15ax2-main-menu` from `tf-menu-base-3`, PR into `tf-menu`, tag `tf-menu-base-4`):
- `menus/Main.cpp`: `_Init` adds only banner, `resumeGame`, `disconnect`, `configuration` (Options), `multiPlayer`, `loadouts`, `quit`, `minimizeBtn`, `quitButton` (console, newGame, hazardCourse, saveRestore, worldMap, customGame, previews are not added). `VidInit`: layout from the bottom (quit at the old Previews row, then loadouts, multiPlayer, configuration, and when connected disconnect, resumeGame, one `ygap` each); `disconnect` visible whenever connected (single-player included); the `Think` code that shows/hides `console` is removed or guarded (the button is not on the screen, `~` is the engine's). Button "Multiplayer", hint "Create a server or join one". The P15ax.1 corner-text `Draw` stays.
- `menus/Multiplayer.cpp` `_Init`: Create server (`menu_tfcreateserver`), Join server (`menu_tfjoinserver`), Customize, Controls, Done; Internet game / LAN game removed; title "Multiplayer" (text banner if `gfx/shell/head_multi` does not read "Multiplayer" in the screenshot); hints per D6. Escape = Done (framework default).

PrimeXT `game/primext` (branch `tf/p15ax2-main-menu` from `tf-base-190`, bumps `external/mainui_cpp`, PR, tag `tf-base-191`):
- New `menu/tf_menu_entry.cpp`: `ADD_COMMAND( menu_tfcreateserver )` (sets `public 1`, `UI_CreateGame_Menu()`), `ADD_COMMAND( menu_tfjoinserver )` (`UI_InternetGames_Menu()`), each logging `TFMENU <command>`. Under `TF_DEV_TESTS` (the menu DLL already gets the macro): `tf_dev_menukey <up|down|enter|escape> [count]` (via `UI_KeyEvent`) and `tf_dev_menudump` (logs `TFMENUITEMS menu=<class> focus=<name> items=<a>|<b>|...` from the active menu's items). If the menu's item list or the active window is not reachable from outside the fork without a change, I add a tiny generic accessor to the fork (`ModHooks`-style, no TF names) and say so in the PR.
- `CMakeLists.txt` (menu target): add `menu/tf_menu_entry.cpp`. `TACTICAL_FORCE.md`: section "Main menu (P15ax.2)".

hl (branch `features/p15ax2-main-menu`): gitlink bump, this plan, `evidence/` (jpg screenshots + logs). No FGD, loadout, data, import change; no database or env var.

## 2. Test cases

No pure logic is added, so no new in-game self-test (as the design says); the tests are evidence runs, each a PASS/FAIL against a logged `TFMENUITEMS` line plus a screenshot:
1. Fresh start: `items=Options|Multiplayer|Loadouts|Quit`; no Console, New Game, Training Room, Load Game, Change game, Previews.
2. Keyboard `tf_dev_menukey down 10` and `up 10`: focus only cycles through those items.
3. Single-player game (`maxplayers 1`, console `map`), `menu_main`: `Resume Game|Disconnect|Options|Multiplayer|Loadouts|Quit`, no Save/Load; Resume returns to the game with position unchanged (logged origin before / after); Disconnect returns to test 1's list.
4. Listen server (`maxplayers 4`), same list in game; Disconnect returns to the outside list. A second client connecting is attempted only if it can run without taking focus/mouse; otherwise reported as not done.
5. Multiplayer screen: `items=Create server|Join server|Customize|Controls|Done`; title screenshot reads "Multiplayer"; `escape` returns to the main menu; Create server logs `TFMENU menu_tfcreateserver` and opens the create-game screen, Join server the Internet list, Customize / Controls today's screens (screenshots). No "Internet game" / "LAN game" string appears in any screen.
6. `~` console key: in both builds (key event through the engine / `toggleconsole` check, screenshot).
7. Real build: tests 1, 3, 5 by screenshot (dev commands are test-build only), plus a smoke run (SP map, listen server) with no `Host_Error`. Same item lists in test and real build.

Branch coverage: every changed `if` (connected / not connected, single-player or not) is hit by tests 1, 3, 4.

## 3. Existing tests touched

None.

## 4. Questions

None for the human. Note: P15ax.4 removes Loadouts from the main menu and re-points `menu_tfcreateserver`; P15ax.6 re-points `menu_tfjoinserver`.

## 5. Implemented (2026-12-10): result and deviations

- Fork PR (mainui_cpp, tag `tf-menu-base-4`) and PrimeXT PR (tag `tf-base-191`): see the hl PR. No generic accessor was needed in the fork: `uiStatic.menu.Current()`, `ItemCount()`, `GetItemByIndex()` are public.
- Main menu items: outside a game `Options|Multiplayer|Loadouts|Quit`; in a game (SP console-started and listen server) `Resume game|Disconnect|Options|Multiplayer|Loadouts|Quit`. The Console button's developer-mode show/hide in `Think` was removed. Multiplayer screen: `Create server|Join server|Customize|Controls|Done`, title banner image reads "Multiplayer".
- Evidence (test build, `tf_dev_menudump` logs + screenshots, real build smoke by screenshots, no Host_Error): `evidence/`. Keyboard: down/up cycles only through the four (six in game) items and wraps. Escape on the Multiplayer screen returns to the main menu. `menu_tfcreateserver` opens today's create-game screen and `menu_tfjoinserver` today's Internet list (logged `TFMENU ...`).
- Not done / limits: (a) `~` itself cannot be injected without taking focus; the console was opened with `toggleconsole` over the main menu (screenshot): the `~` binding is the unmodified engine's and the menu never gets it. (b) Resume Game returning to the game is shown by the menu closing (`menu=none` after Enter on Resume game), position unchanged was not measured. (c) No second client joined the listen server (same in-game list shown on the server's own client). (d) Disconnect confirmation dialog verified shown ("Really disconnect?"); the disconnect itself by console `disconnect`, after which the outside list returns.
- Keyboard cursor note: the cursor position of a screen persists while it stays on the window stack (pre-existing mainui behaviour).
