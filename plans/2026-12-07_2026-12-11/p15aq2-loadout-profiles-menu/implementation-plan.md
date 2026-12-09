# P15aq.2 implementation plan: profiles and the two-panel loadout screen in the game's menu

- **Task:** `plans/2026-12-07_2026-12-11/p15aq2-loadout-profiles-menu/` (description.txt, architecture-design.md; goal `../p15aq-inventory-loadouts/goal.md`).
- **Phase:** PLAN ONLY. No code, no branch, no fork, no PR until the human approves this plan.
- **Decisions treated as approved (human, 2026-12-09):** NQ-3 Option B (no engine edit; menu fork `redplane/mainui_cpp`, submodule `external/mainui_cpp`, built with the game into `tactical-force/bin/menu_amd64.dll`, our screen in PrimeXT `menu/`), NQ-4 (click a card, it goes into its own slot), NQ-7 ("Loadouts" under Multiplayer and in the in-game Esc menu), in game the screen is read-only (no Remove, weapon list hidden, no profile changes, only tabs 1-3), profiles up to 10 / names 1-24 / unique / create-rename-delete / 3 loadouts / melee locked, and the wiring text of design section 6.
- **Base state checked 2026-12-09:** `origin/main` is at `d0e02fd`, `game/primext` gitlink `d3ddcd4` = fork tag `tf-base-173` (P15aq.1, PrimeXT PR 174). The local `main` is behind origin and the P15aq planning folders are untracked and differ from the merged copies, so I did **not** pull over them (git refuses); I read P15aq.1 from `origin/main` and `tf-base-173`. Before implementing I will merge `origin/main` into a fresh worktree branch (the planning folders stay untouched in the main checkout).
- **Reuse, not copy:** `game_shared/tf_loadout_choice.{h,cpp}` (catalogue, wire) and `game_shared/tf_loadout_profile.{h,cpp}` (Store, ParseJson/ToJson, LoadFile/SaveFile, NameCheck, Create/Rename/Delete/Select, PlaceWeapon, ClearSlot, LoadoutMarks, WireForSelected) are compiled into the menu target from the same files. Both are pure (rapidjson, stdio, `<direct.h>`; no engine or cl_dll header), so they compile into the menu DLL unchanged.

## 1. Facts found while planning (they shape the plan)

1. The fork `redplane/mainui_cpp` **does not exist** (`gh repo view` fails). Creating it is a new repo: **I will not create it; the human decides** (section 7, question 1).
2. The engine pins mainui at `93e89c7`; upstream `FWGS/mainui_cpp` master is already ahead (`a247761`). A fork's `master` therefore is NOT the pinned commit. Pushing the fork's `master` back to `93e89c7` would be a force-push (not allowed). Plan: tag `tf-menu-base-1` on `93e89c7` and use a branch `tf-menu` (created at `93e89c7`) as the fork's integration branch for PRs; `master` stays an upstream mirror. **Needs the human's OK** (question 2), because the wiring says "PR into the fork's master".
3. mainui builds against its own vendored `sdk_includes/` (engine SDK copy), not against PrimeXT's headers: the menu target needs no PrimeXT engine/common header; it only needs `game_shared/` and rapidjson. Its CMake is `add_library( menu SHARED ... )` with `set_target_postfix( menu )`, install to `${GAMEDIR}/${CLIENT_INSTALL_DIR}` (PrimeXT already defines `GAMEDIR=tactical-force`, `CLIENT_INSTALL_DIR=bin`, and `set_target_postfix` via `cmake/LibraryNaming.cmake`). mainui sets `CMAKE_CXX_STANDARD 11`: the menu target gets `CXX_STANDARD 17` (the shared code uses 17; PrimeXT sets 17 globally, but a subdirectory's own `set()` overrides it, so I set the target property after `add_subdirectory`).
4. A screen registers itself with `ADD_MENU( menu_tfloadout, CTFLoadoutMenu, UI_TFLoadout_Menu )`; this also registers the **console command `menu_tfloadout`**. The one-button mainui edit therefore runs `menu_tfloadout` through `EngFuncs::ClientCmd`, with **no link-time reference** to our code: the fork still builds and links alone (a stock-only build just prints an unknown command).
5. Main menu layout (`menus/Main.cpp`): buttons are `CMenuPicButton`s stacked bottom-up with `SetCoord( hoffset, yoffset ); yoffset -= ygap;`, shown for both the in-game Esc menu and the pre-join menu (`VidInit( connected )`). The new button is added right after `multiPlayer` (so it sits above Multiplayer in the stack: "under Multiplayer" in reading order is the wanted placement per NQ-7; I will show the stack in a screenshot and adjust to the human's reading if it looks wrong). A text-only button (no `PC_*` picture) draws its name with the menu font, so no image asset is added.
6. The engine looks for the menu library in the mod's folder first (`lib_common.c`, `COM_GetCommonLibraryPath( LIBRARY_GAMEUI )`), so `tactical-force/bin/menu_amd64.dll` is used when present, else the stock `menu.dll`. `scripts\run.bat` needs no change.
7. `ClientInGame()` is the in-game test; in the Esc menu while connected the screen opens in `Mode::InGame`. The profile file code is the same for both modes.

## 2. Branch / PR plan (three repositories, in this order)

All work happens in a **git worktree** of `hl` (`D:\big-projects\hl-p15aq2`, own `dist\x64`, own `.tools`), never the user's `dist\x64`, never killing the user's game, never a broad `taskkill` (only processes whose path is inside the worktree).

1. **Menu fork `redplane/mainui_cpp`** (after the human creates it, or tells me to): tag `tf-menu-base-1` on `93e89c7`; branch `tf/p15aq2-loadout-entry` from it; commit = the Main.cpp button (about 12 lines); PR (ready for review) into the integration branch (question 2); merge; tag `tf-menu-base-2` on the merge result. Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`. No `Backport-of` (new work).
2. **Fork `redplane/PrimeXT`:** branch `tf/p15aq2-loadout-menu` from `tf-base-173` (re-check the latest tag at start); adds the submodule at the `tf-menu-base-2` commit, the CMake wiring, `menu/`, the shared-code additions and the self-tests; PR into `master`, merge, tag `tf-base-174`.
3. **`hl`:** branch `features/p15aq2-loadout-menu` from `main` (latest); PR (base `main`, ready for review, not merged by me unless the human says so; once its tests pass I may merge per the standing rule, deletions never): gitlink bump `game/primext` -> `tf-base-174`, `scripts\build-game.bat` (submodule check), `README.md`, the wiring text (CLAUDE.md + `.claude/agents/{architect,developer,product-owner}.md`), `evidence/`, this plan.

## 3. Changes (exact paths)

### 3.1 `redplane/mainui_cpp` (the whole diff, kept to one file)

- `menus/Main.cpp`: a member `CMenuPicButton loadouts;` in `CMenuMain`; in `_Init`: `loadouts.SetNameAndStatus( "Loadouts", "Set up your profiles and weapon loadouts" )`, `iFlags |= QMF_NOTIFY`, `onReleased.SetCommand( false, "menu_tfloadout\n" )`, `AddItem( loadouts )` after `multiPlayer`; in `VidInit`: `loadouts.SetCoord( hoffset, yoffset ); yoffset -= ygap;` after `multiPlayer`. Not grayed in single-player-only gamemode (the mod's `gameinfo` is multiplayer capable; the check is `gamemode == GAME_SINGLEPLAYER_ONLY`, which TF does not use).
- No other mainui file changes; no engine file changes.

### 3.2 Fork `game/primext`

New:
- `external/mainui_cpp` (submodule, `.gitmodules` entry; URL `https://github.com/redplane/mainui_cpp`, no credentials).
- `menu/tf_loadout_menu.{h,cpp}`: `CTFLoadoutMenu : CMenuFramework` with the handlers of design section 4 (`OnCard`, `OnRemove`, `OnTab`, `OnFilter`, `OnProfileSelect`, `OnProfileNew`, `OnProfileRename`, `OnProfileDelete`), `Save()` (SaveFile, then `CvarSetString( "_tfl", WireForSelected )`, status line), `Refresh()`, `Mode { PreJoin, InGame }`. `Show()` reloads the file and picks the mode from `EngFuncs::ClientInGame()`. Registered with `ADD_MENU( menu_tfloadout, ... )`.
- `menu/tf_loadout_widgets.{h,cpp}`: `CTFSlotRow` (label, weapon name cut to the box, Remove button, locked state), `CTFWeaponCard` (name, up to 3 "Loadout N" badges, click -> `OnCard`), `CTFTabStrip` (1 2 3), `CTFFilterBar` (All, Primary, Secondary, Melee, Grenade). Cards use fills only (graphite / olive / amber), no image file, no CrossFire art; silhouettes are out of scope (the description puts weapon pictures out of scope), so a card is name + kind label + badges.
- `menu/tf_profile_dialogs.{h,cpp}`: `CTFProfileNameDialog` (`CMenuField`, max 24, OK / Cancel, shows the `NameCheck` message: "A profile with this name already exists", "Use 1 to 24 characters", "You can have at most 10 profiles", bad character); delete uses `CMenuYesNoMessageBox`.
- `menu/tf_menu_style.h`: colours, rects in the 1024 x 768 virtual space (left panel x 24-404, right panel x 420-1000, 3 x 7 card grid: 19 cards fit, no scrolling), strings.
- `menu/tf_loadout_menu_test.cpp` (compiled only with `TF_DEV_TESTS`): the console command `tf_dev_loadoutmenu <action> [args]` (design 3.5) registered with `ADD_COMMAND`; each action calls the exact handler the widget calls; logs `TFMENU <action> ok|refused <why>`; also `tf_dev_loadoutmenu state` which prints the visible state (profile, tab, rows, card marks, filter result count, mode, status line) so the evidence is checked against the screen.
- `client/tf_loadout_selftest.cpp` gains `TestLoadoutFilter`, `TestLoadoutFitText`, `TestLoadoutUnreadableKeep`, `TestLoadoutTwoWriters` (section 4.1).

Changed:
- `CMakeLists.txt`: `option( BUILD_MENU "Build the Tactical Force menu library" ON )`; `if( BUILD_MENU )` set `XASH_SDK`/`GAMEDIR` as mainui expects, `add_subdirectory( external/mainui_cpp )`, then `target_sources( menu PRIVATE menu/*.cpp game_shared/tf_loadout_choice.cpp game_shared/tf_loadout_profile.cpp )`, `target_include_directories( menu PRIVATE game_shared menu )`, `target_link_libraries( menu PRIVATE rapidjson )` (rapidjson comes from vcpkg as for the client; the manifest feature is added to `vcpkg.json` for the menu if rapidjson is only pulled by the `client` feature today), `set_target_properties( menu PROPERTIES CXX_STANDARD 17 )`, and `target_compile_definitions( menu PRIVATE TF_DEV_TESTS=1 )` when `TF_TEST_BUILD` (the global `add_compile_definitions` already applies it). `BUILD_MENU` is evaluated independent of `BUILD_CLIENT`.
- `game_shared/tf_loadout_choice.{h,cpp}`: `enum class Filter`, `MatchesFilter`, `FilterLabel`, `FitText` (design section 4); pure.
- `client/CMakeLists.txt`: nothing new (the selftest file is already listed).
- `TACTICAL_FORCE.md`: new "Loadouts: the menu (P15aq.2)" subsection (build, ownership, fork flow, screen behaviour, read-only mode, unreadable-file rule, `tf_dev_loadoutmenu`, the shared-code rule: the menu uses the same two files as client and server).

Not changed: engine, `tf_loadout_choice` catalogue rows, the server equip, the wire format, the FGD (no weapon is added), the weapon registry.

### 3.3 `hl`

- `game/primext` gitlink bump.
- `scripts\build-game.bat`: the `nosubmodule` check also requires `%SRC%\external\mainui_cpp\CMakeLists.txt`; nothing else (the `install` target already copies `menu_amd64.dll` to `dist\x64\tactical-force\bin`). I will verify that `dist` keeps the stock `menu.dll` from `build-engine.bat` as the fallback.
- `README.md`: one paragraph "the mod ships its own menu library" with the build and fallback note; no env var table row is needed (`TF_LOADOUT_DIR` was documented in P15aq.1; I will add the row to the README table only if P15aq.1 created one).
- **Wiring text** (approved by the human 2026-12-09; identical in `CLAUDE.md` Conventions and the "Project wiring - hl" block of `.claude/agents/architect.md`, `developer.md`, `product-owner.md`): stack line gets "the main menu is the mod's own `menu_amd64.dll`, built from the fork `redplane/mainui_cpp` (submodule `game/primext/external/mainui_cpp`) plus our screens in `game/primext/menu/`; the engine loads it from `tactical-force/bin` before its own menu. Never edit the engine."; game-code-changes line gets the menu fork flow (`tf/<slug>` from the latest `tf-menu-base-N`, PR, tag `tf-menu-base-N+1`, then a PrimeXT PR bumps `external/mainui_cpp`; the fork stays on the engine's pinned mainui commit and is bumped with the engine; TF screens live in PrimeXT `menu/`); source layout adds `game/primext/menu/` and `external/mainui_cpp`. If question 2 is answered "integration branch `tf-menu`", the text says "PR into the fork's `tf-menu` branch" instead of `master` for the menu fork only. The Option A text is not used.
- `plans/.../p15aq2-loadout-profiles-menu/evidence/`: logs, the `.cfg` scripts, small screenshots only (no large images committed), this plan with an "Implementation notes" section.

## 4. Test cases

There is no automated suite; tests are the self-tests, the scripted menu run, and logged smoke runs (as in P15aq.1).

### 4.1 Client self-test `tf_loadout_selftest` (test build; pure code, so it tests what the menu runs)

| Test | Cases |
|---|---|
| `TestLoadoutFilter` | All = 19; Primary 14; Secondary 3; Melee 0 (empty result, not an error); Grenade 2 (M61, flashbang); `FilterLabel` for each; out-of-range filter -> All / "" (no crash). |
| `TestLoadoutFitText` | short text unchanged; 24 chars into 12 -> 9 + "..."; maxChars < 4; `size` too small -> cut and terminated; empty and nullptr; the longest display name fits 16. |
| `TestLoadoutUnreadableKeep` | `SaveFile` with `keepUnreadableCopy` writes `loadouts.unreadable-<yyyyMMdd-HHmmss>.json` first and returns its name; without the flag no copy; a folder that cannot be created (path under a file) -> `CannotCreateDir`; a file that is a directory -> `CannotWrite`; the copy holds the old bytes; the new file parses Ok. Temp folder under `TF_LOADOUT_DIR`. |
| `TestLoadoutTwoWriters` | two `Store`s saved one after the other: the file holds the second; a reload sees it (last save wins); no leftover temp file. |
| `TestLoadoutMenuModelFlow` | the exact call sequence the screen makes, on a `Store`: no profile -> `PlaceWeapon` NoProfile; Create "Linh"; place AK-47 / Glock 17 / M61 / flashbang; select tab 2, AWP; tab 3, AK-47 again -> `LoadoutMarks( ak47 )` = loadouts 1 and 3; remove primary; duplicate "linh" Duplicate; 10 profiles, the 11th TooMany; delete the selected -> the next; `WireForSelected` after each step equals what `_tfl` must hold. |

(`TestLoadoutProfileOps` and `TestLoadoutProfileJson` from P15aq.1 already cover create / rename / delete / select / place / remove / marks / unknown class / newer format / 11 profiles.)

### 4.2 Scripted menu run (test build, `tf_dev_loadoutmenu`, run in the menu before a game, then again in game)

Logged as `TFMENU <action> ok|refused <why>`; the final `state` line is compared with the screenshot.

Pre-join: open with no file (no-profile state, "Create a profile first" on a card click); `profile-new Linh`; place AK-47, Glock 17, M61, flashbang (each into its own slot; a pistol never in primary, tested by `place weapon_glock17` giving the secondary row); `tab 2`, `place awp`; `tab 3`, `place ak47` (two marks on the AK-47 card); `remove primary`; `filter melee` (empty note); `profile-new linh` refused (duplicate); `profile-new ""` refused; a 25-char name refused; 10 profiles then the 11th refused; `profile-rename`, `profile-delete` (confirm), delete of the selected one selects another; a **corrupt file** at start (message "could not be read", file untouched until the first save, which first writes the `.unreadable-<stamp>.json` copy and shows "Your old file was kept as ..."); a newer-format file the same; a **missing file** (no message); an unknown class name in a saved file (empty row with "Unknown: <name>", not sent); a read-only folder (`Could not save: <folder>`, the screen keeps working in memory).

In game (**single-player** and **multiplayer listen server**, `+maxplayers 4`): the screen opens read-only; `remove`, `place`, `profile-new`, `profile-rename`, `profile-delete`, `profile-select` each logged `refused in-game`; `tab 1-3` accepted and saved (and `_tfl` updated); no Remove button, no weapon list, no profile buttons in the screenshot.

### 4.3 Verification runs (worktree dist, `TF_LOADOUT_DIR` scratch folder, `TF_NO_MOUSE=1`, no focus steal, `run.bat`, 1600x900 and `TF_WINDOW_SIZE=640x480`)

- `scripts\build-engine.bat x64`; `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`, both clean; `menu_amd64.dll` present in the worktree `dist\x64\tactical-force\bin` in both kinds; the log shows the engine loaded the mod's menu library (not `menu.dll`).
- **Test-build screenshots (small, checked against the `state` line and a reference before they are relayed):** the main menu with "Loadouts"; the screen with no profile; a filled loadout; the marks (AK-47 in loadouts 1 and 3); an empty loadout; the locked melee row; the Melee filter note; the unreadable-file message; the 640x480 layout with a 24-char profile name and the longest weapon name; a many-profiles state (10); in game read-only in SP and in MP.
- **Restart check:** quit the game (also by closing the window), start again, same profiles, loadouts and selections.
- **Real-build smoke run (`TF_EXPECT_KIND=game`):** a profile made in the test build is read by the real build; the real screen opens (its screenshot); single-player spawn and a listen server with a second client: `TFLOADOUT recv` and `equip` lines show that profile's selected loadout; no `Host_Error`; no `tf_dev_*` command exists (checked by the console reporting it unknown).
- Two copies of the game on the same Windows user: both save in turn, the last wins, neither crashes (logged).
- A `dist` without `menu_amd64.dll` falls back to the stock menu and the game still starts (checked once by running with the DLL removed in the worktree dist).

## 5. Existing tests touched

None. No existing test or self-test is changed; new tests only are added to `tf_loadout_selftest`.

## 6. Database / environment / API

- Database diagram: not applicable. API: none.
- Environment variables: no new one; `TF_LOADOUT_DIR` (P15aq.1) is also read by the menu through the same `tf_loadout_profile::Directory`. Evidence runs set it to a scratch folder.
- New build option `BUILD_MENU` (CMake, default ON).

## 7. Needs the human's decision

1. **Create the fork `redplane/mainui_cpp`** (fork of `FWGS/mainui_cpp`, GitHub). It does not exist. I will not create it; tell me to create it (with `gh repo fork`, my login needs to have rights in the `redplane` organisation) or create it yourself. I cannot start the implementation without it.
2. **The fork's integration branch.** The engine pins mainui `93e89c7`, upstream master is newer (`a247761`). To avoid a force-push, I propose: tag `tf-menu-base-1` on `93e89c7`, a branch `tf-menu` from it is the default branch and the PR target of the menu fork (the fork's `master` stays an upstream mirror). The wiring text then says "PR into the fork's `tf-menu` branch" for the menu fork. Alternative: put the fork's `master` on `93e89c7` (needs a force-push you would approve once).
3. **Button position.** "Loadouts under Multiplayer": in the menu's bottom-up stack I place it directly after Multiplayer in the code, which draws it above it on screen; I will show the screenshot and flip the order if you read "under" as lower on screen.
4. **Cards without pictures.** The design mentions a silhouette per card; the description puts weapon pictures out of scope, so I draw name + kind label + badges only (fills, no art). Say if you want the plain silhouette fills as well.
5. **Local repo state:** the main checkout has uncommitted changes to `plans/.../architecture.md` and `features.md` and untracked P15aq folders that differ from the merged copies, so `git pull` aborts there. I did not touch them. I will work from a clean worktree; you may want to commit or discard those planning files.

## 8. Risks

- Menu API drift: the fork must stay on the engine's pinned commit; the PR checklist compares the commit in `engine/xash3d-fwgs` with the fork's base (`git -C engine/xash3d-fwgs submodule status 3rdparty/mainui`).
- GDI font on small windows: the 640x480 evidence checks that the cut text fits.
- The mainui build in PrimeXT's CMake needs its CMake variables (`XASH_SDK`, `BUILD_AS_PART_OF_ENGINE` off) set before `add_subdirectory`; if the vendored `sdk_includes` and `/MT` static CRT (PrimeXT `ENABLE_STATIC_CRT_LINKING`) clash with mainui, I stop and report before changing the design.
- Rapidjson in the menu target: if the vcpkg manifest only provides it to the `client` feature, I add it to the menu's feature (a manifest-only change, no new dependency).

## 9. Implementation notes (carried out 2026-12-09, approved "approve all")

Approved answers: the fork was created by the developer (`redplane/mainui_cpp`, a user-account fork, `gh repo fork` without `--org`), default branch `tf-menu` (from the pinned `93e89c7`, tag `tf-menu-base-1`), button position "Loadouts right below Multiplayer" (the first coding put it above; the screenshot showed it, flipped to below), cards without pictures.

Delivered: menu fork PR redplane/mainui_cpp#1 (tag `tf-menu-base-2`, merge `3965eff`); PrimeXT PR redplane/PrimeXT#175 (tag `tf-base-174`, `2ea46da9`); this hl PR.

Deviations from the plan, none changing behaviour:
- The profile name dialog is an inline strip of the screen (label, `CMenuField`, OK, Cancel, refusal text) instead of a separate `CTFProfileNameDialog` class / file; the widgets are `CMenuAction` items inside `CTFLoadoutMenu` (no `tf_loadout_widgets` / `tf_profile_dialogs` files). Files: `menu/tf_loadout_menu.{h,cpp}`, `menu/tf_menu_style.h`; the test command is in `tf_loadout_menu.cpp` under `TF_DEV_TESTS`.
- Handlers return `bool` (true done, false refused with the status line saying why) instead of `void`; the test command logs them.
- The unreadable copy is `loadouts.unreadable-<yyyyMMdd-HHmmss>.json` (the design name; P15aq.1 had used `loadouts.json.bad`): a small change in `tf_loadout_profile.cpp` `SaveFile`.
- The layout is centred on a wider window (`_VidInit` shifts the items by `(uiStatic.width - 1024) / 2`).
- The Remove, Create and tab texts are cut with `FitText`; the filter and remove actions are mouse-only paths; the test build adds `tf_dev_loadoutmenu ack` (press OK of the "could not be read" box) and `state`.
- `CMakeLists.txt` defines `set_target_postfix` (mainui calls it) and adds the `menu` vcpkg feature (rapidjson only).
- The self-test scratch files live in `selftest-keep` / `selftest-two` under the loadout folder.

Results (evidence folder, all with a scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, worktree dist, no other process touched):
- Build: `build-game.bat x64 test` and `build-game.bat x64` clean; `menu_amd64.dll` installed in both kinds.
- `tf_loadout_selftest: 85 passed, 0 failed` (`log-menu-test.txt`; 5 new tests, 0 existing tests changed).
- Scripted menu run (`log-menu-test.txt`, `p15aq2_menu1.cfg`): no-profile state, create, place AK-47 / Glock 17 / M61 / flashbang, tab 2 (AWP), tab 3 (AK-47: marks "Loadout 1, 3"), remove primary, locked melee refused, Melee filter (empty note), duplicate / 25-char / 11th profile refused, rename, delete, select; restart shows the same data (`log-restart.txt`).
- Files (`log-files-corrupt-640.txt`, `log-files-unknown.txt`): a corrupt file gives the message box and the status line, the file untouched until the first save, which keeps `loadouts.unreadable-20261209-132853.json`; a save of a 24-character name at 640x480; an unknown class from a newer save shows "Unknown: weapon_fro..." and is not sent.
- In game, single-player and multiplayer listen server (`log-ingame-sp.txt`, `log-ingame-mp.txt`): the profile made in the screen is received (`TFLOADOUT recv src=spawn`) and equipped (`given=weapon_ak47,weapon_glock17,weapon_m61,weapon_flashbang`), the screen opens read-only, every edit is `refused Read-only in a game`, tab 2 is accepted and the server receives it (`src=userinfo primary=weapon_awp secondary=weapon_hkusp`).
- Real-build smoke (`real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`): the profile from the screen is sent and equipped in SP (`sp=1`) and on a listen server with a second human client that has its own profile (player 1: Glock 17 / M61 / flashbang, player 2: AWP, `players : 2 active`), no `Host_Error`, no `Sys_Error`; the real-build screen in game is read-only (`16-`, `17-` screenshots).
- Screenshots (`*.jpg`, 800 px wide, checked against the `TFMENUSTATE` lines): 01 main menu with Loadouts, 02 no profile, 03 filled loadout, 04 loadout 2, 05 marks, 06 melee filter and locked row, 07 ten profiles, 08 name field, 09-11 at 640x480, 12 unknown class, 13-15 read-only in game (test build, SP and MP), 16-17 real build.

Known limits: the evidence is driven by `tf_dev_loadoutmenu` (no mouse is used by design), so the mouse paths (card, tab, Remove, filter, profile buttons) are exercised through the same handlers but their hit boxes are checked only by the screenshots; the human should click through once.
