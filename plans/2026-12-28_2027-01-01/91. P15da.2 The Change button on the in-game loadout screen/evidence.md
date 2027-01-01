# Evidence - 91. P15da.2 The Change button on the in-game loadout screen

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` = `.tools\loadout-p15da2` (5 scratch profiles: Alpha, Bravo, Charlie, Broken = loadout 2 over 10 points,
Bravo twin = the same 3 loadouts as Bravo), run.bat 1600x900, `TF_NO_MOUSE=1`, map de_dust2, scripted with `tf_dev_loadoutmenu` (no mouse). Screenshots live in the
git-ignored `.tools\p15da2-shots\` (never committed); the engine logs are in `.tools\engine-mp2.log` and `.tools\engine-sp2.log`.

## Self-test
`tf_loadout_selftest: 549 passed, 0 failed` (38 `P15da.2` checks: state round trip and every bad field, every button reason and order and text, first match by tag,
rebuilt set equals the wires, picker rows, preview lines, confirm title, `TestBOpensScreen`).

## Multiplayer run (listen server, classic, 1 bot)
- Join: `TFLOADOUT client profile send why=join sel=1 tag=15171` -> server `register left=2 flags=2` -> button "Change (2 left)" (`mp-topbar-2-left-dead.png`: the bot had killed
  the player, so B-style opening while dead also shows: AC1, AC4).
- List (`mp-picker.png`): Alpha "In use", Broken greyed "Invalid: Loadout 2: Loadout over 10 points (16)", the rest selectable; picks of Alpha and Broken refused
  (`change-pick refused`), nothing sent. Confirm box (`mp-confirm-preview.png`): "Change to Bravo? 2 changes left on this map", 3 loadouts x 2 lines, the selected one amber.
  No / Cancel: the client state stays `phase=known left=2` (no `client profile send` line).
- Yes twice: one `client profile request` / `send why=change index=1`, server `change left=1 sel=2`, screen "Profile: Bravo", "Change (1 left)", tabs = Bravo's
  (`mp-accepted-1-left.png`); the file's selected profile follows (AC10; SP run below shows the next map starting with it).
- Twin: `Bravo twin` is not "In use" (only the shown profile is), Yes -> server `same left=1`, note "Same profile", count unchanged.
- Charlie: server `change left=0`; "Change (0 left)" greyed, hint "No profile changes left on this map"; `change-open` refused (`mp-0-left.png`).
- Locked view: Charlie edited in the file after the change -> "Previous profile (locked on this map)" with the registered P90 / Five Seven loadouts and working tabs
  (`mp-previous-profile-locked.png`; the name was clipped by the old label width, widened afterwards: 394 instead of 330 layout units).
- Old server: `tf_dev_loadout_profile_noanswer 1` + re-register -> `client profile timeout phase=waiting` after 3 s -> "Not supported by this server" (`mp-not-supported.png`).
- New map with Gun game: `TFLOADOUT client profile send why=map`, server `register left=2 flags=3`; button greyed "Change (2 left)", hint "Loadouts are not used in Gun game",
  `change-open refused` (`mp-gungame-greyed.png`). Dead in Gun game, B (`tf_loadout_menu`) -> `client B decision=open verdict=not-playing` and the screen opens (`mp-B-dead-gungame.png`).

## Single-player run
Same flow: register `left=2`, change to Bravo (`left=1`), change to Charlie (`left=0`), third refused; `map de_dust2` again -> `send why=map sel=1 tag=46004` (Charlie, the
accepted profile selected in the file), server `register left=2` (AC11, AC12); dead + B opens (`sp-newmap-2-left-B-dead.png`, `sp-0-left.png`).

## Real build
`scripts\build-game.bat x64`, `scripts\smoke-map.bat de_dust2 45`: `logcheck: engine log OK (0 warnings)`.

## Notes
- The menu asks the client through the cvar `tf_loadout_profile_req` (the command `tf_loadout_profile_change` does the same for a typed request): a command queued by the menu
  lands behind the rest of a running script in the console buffer, a cvar is seen by the next frame.
- The task 90 server DLL is unchanged; its stages were not rerun.
