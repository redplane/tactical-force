# P15ax.2: main menu (Options, Multiplayer, Quit) and the Multiplayer screen (Create server, Join server): architecture design

- **Task:** P15ax.2 (`plans/2026-12-07_2026-12-11/p15ax2-main-menu-multiplayer/`). Feature: F15ax.2. Goal: `../goal.md` (approved 2026-12-10; points
  1-6, OQ1-OQ3, OQ6, OQ9, OQ11, OQ14).
- **Depends on:** none. P15ax.1 edits `menus/Main.cpp` too (corner text): whichever merges second rebases. P15ax.4 and P15ax.6 replace the two entry
  commands defined here.
- **Status: READY.** No existing test changes.
- **Branches:** mainui fork `tf/p15ax2-main-menu` from the latest `tf-menu-base-N`, PR into `tf-menu`, tag `tf-menu-base-N+1`; PrimeXT
  `tf/p15ax2-main-menu` from the latest `tf-base-N`, bumps `external/mainui_cpp`, tag `tf-base-N+1`; hl `features/p15ax2-main-menu` bumps the gitlink.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Where the change is made | The main menu (`menus/Main.cpp`) and the Multiplayer screen (`menus/Multiplayer.cpp`) are mainui screens: they are edited **in the mainui fork** (small diffs). The Create server and Join server screens of P15ax.4 / P15ax.6 are **TF screens in PrimeXT `menu/`**; the fork only calls them by console command, as it already calls `menu_tfloadout`. | architect (the open point "where the change is made") |
| D2 | Removed items | Not added to the screen at all (`AddItem` skipped), so neither the keyboard nor the mouse can reach them: Console button, New Game, Training Room (hazard course), Load Game / Save\Load Game, Change game, Previews, the CZDS world map. Their code paths stay in the fork (unreachable), keeping the upstream diff small. | architect (edge case "no hidden or greyed leftovers") |
| D3 | Order | Outside a game, top to bottom: Options, Multiplayer, Loadouts (until P15ax.4), Quit; in a game: Resume Game, Disconnect, then the same. Bottom-anchored as today (Quit keeps its place, the list grows upward). | [human] OQ14 / description |
| D4 | Disconnect in single-player | Shown whenever a game is running, single-player (console-started) included (today it is hidden in single-player). | description |
| D5 | Entry commands | The Multiplayer buttons run console commands `menu_tfcreateserver` and `menu_tfjoinserver`. This task registers both in PrimeXT `menu/tf_menu_entry.cpp`, opening today's screens: `menu_tfcreateserver` sets `public 1` and calls `UI_CreateGame_Menu()`; `menu_tfjoinserver` calls `UI_InternetGames_Menu()`. P15ax.4 / P15ax.6 re-point them to the new TF screens without another fork change. | architect |
| D6 | "Multiplayer" labels | Main-menu button "Multiplayer" (hint "Create a server or join one"); screen title "Multiplayer". If the title banner image `gfx/shell/head_multi` does not read "Multiplayer" in the screenshot, the banner becomes a text banner "Multiplayer". Hints: Create server "Start a server, visible on the LAN and the Internet"; Join server "Find a Tactical Force server and join it"; Customize, Controls keep today's; Done "Go back to the main menu". No other label names the old screens ("Internet game", "LAN game", "Multiplayer game"). | [human] OQ6; texts architect |
| D7 | Test-build menu driver | Test-build only commands in PrimeXT `menu/tf_menu_entry.cpp` so evidence needs no mouse or focus: `tf_dev_menukey <up|down|enter|escape> [count]` (calls mainui's `UI_KeyEvent`) and `tf_dev_menudump` (logs `TFMENUITEMS menu=<class> focus=<name> items=<name>|<name>|...` from the active menu's visible items, via `ItemCount()` / `GetItem()` / `ItemAtCursor()`). | architect (agent runs never take focus) |

## 1. Goal

The main menu shows only Options, Multiplayer and Quit (plus Resume Game and Disconnect in a game; plus Loadouts until P15ax.4), and Multiplayer opens a
screen titled "Multiplayer" with Create server, Join server, Customize, Controls, Done.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none. **Environment variables:** none.

## 3. Design

### 3.1 mainui fork

- `menus/Main.cpp`:
  - `_Init`: `AddItem` only `banner`, `resumeGame`, `disconnect`, `configuration` (Options), `multiPlayer`, `loadouts` (removed again by P15ax.4),
    `quit`, `minimizeBtn`, `quitButton`. `console`, `newGame`, `hazardCourse`, `saveRestore`, `worldMap`, `customGame`, `previews` are not added.
  - `VidInit`: the layout from the bottom: `quit` at the fixed Previews-row place (today's `previews_voffset`), then `loadouts`, `multiPlayer`,
    `configuration`, and when connected `disconnect`, `resumeGame`, each one `ygap` higher. `disconnect` visible whenever connected (D4).
  - `multiPlayer` hint: D6.
- `menus/Multiplayer.cpp` `_Init`: buttons in order Create server (runs `menu_tfcreateserver`), Join server (runs `menu_tfjoinserver`), Customize
  (`UI_PlayerSetup_Menu`, unchanged), Controls (`UI_Controls_Menu`, unchanged), Done (`Hide`). The Internet game and LAN game buttons go. Title: D6.
  Escape already hides the framework (= Done). The first-time name prompt in `Show()` stays.

### 3.2 PrimeXT

- New `menu/tf_menu_entry.cpp`: `ADD_COMMAND( menu_tfcreateserver, ... )`, `ADD_COMMAND( menu_tfjoinserver, ... )` (D5); under `#ifdef TF_DEV_TESTS`
  the commands of D7. Each command logs `TFMENU <command>`.
- `CMakeLists.txt` (menu target): add `menu/tf_menu_entry.cpp`.
- `TACTICAL_FORCE.md`: section "Main menu (P15ax.2)": the item lists, the entry commands, the dev commands.

### 3.3 What stays as today

The `~` console key (engine), Options and its sub-screens, Quit and its confirmation, Customize, Controls, the in-game loadout key B, the menu look.
Starting the engine for another game from outside the mod is not blocked (OQ11).

## 4. Tests to define

No pure logic is added, so there is no new self-test; the checks are evidence runs driven by the D7 commands (both builds unless noted):

1. Fresh start: `tf_dev_menudump` -> `items=Options|Multiplayer|Loadouts|Quit` (Loadouts until P15ax.4). Screenshot.
2. Keyboard: from the first item, `tf_dev_menukey down 10` cycles only through those items (each step's `TFMENUITEMS focus=` line); no removed name
   ever appears.
3. Single-player game (console `map <map>` with `maxplayers 1`), Esc: `items=Resume Game|Disconnect|Options|Multiplayer|Loadouts|Quit`; no Save Game.
   Resume Game returns to the game (the player keeps his position and weapons, log and screenshot).
4. Multiplayer listen server (`+maxplayers 4`) and a second client: the same in-game list on both; Disconnect returns to the outside list (test 1).
5. Multiplayer screen: `items=Create server|Join server|Customize|Controls|Done`; title screenshot reads "Multiplayer"; `escape` returns to the main
   menu; Create server opens today's create-game screen, Join server today's Internet list (screenshots), Customize and Controls today's screens.
6. `~` opens the console in the test build and the real build (screenshot).
7. Real-build smoke: tests 1, 3 and 5 by screenshot (the D7 commands are test-build only; the real build is checked by eye).

No existing test changes.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| mainui fork | `menus/Main.cpp`, `menus/Multiplayer.cpp` | 3.1 |
| PrimeXT | `menu/tf_menu_entry.cpp` (new), `CMakeLists.txt`, `TACTICAL_FORCE.md` | 3.2 |
| hl | gitlink; `implementation-plan.md`, `evidence/` | |

## 6. Done when

Clean x64 builds (test and real); the evidence of section 4; both fork PRs merged and tagged; the hl PR bumps the gitlink.
