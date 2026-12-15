# P15bg.1: Loadouts on the Multiplayer screen; Customize with a Crosshair section: implementation plan

Follows `architecture-design.md`. Fork PRs redplane/PrimeXT#237 (merged, tag `tf-base-236`) and #238 (the renumbering P15be.1 -> P15bg.1 in comments and docs, merged, tag `tf-base-237`). The branch names keep the first number (p15be1). Worktree `D:\big-projects\hl-p15be1` (branch `features/p15be1-customize-crosshair`), fork branch
`tf/p15be1-customize-crosshair` from `tf-base-235`; PR into the fork `master`, tag `tf-base-236`, then the `hl` PR bumping the gitlink.
The mainui fork is not changed (the two screens are replaced from PrimeXT `menu/`, design D1).

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `CMakeLists.txt` | the `menu` target drops mainui's `menus/Multiplayer.cpp` and `menus/PlayerSetup.cpp` and adds `menu/tf_multiplayer_menu.cpp`, `menu/tf_customize_menu.cpp`, `game_shared/tf_crosshair_options.cpp` |
| `menu/tf_multiplayer_menu.cpp` (new) | Multiplayer: Create server, Join server, **Loadouts** (`menu_tfloadout`), Customize, Controls, Done |
| `menu/tf_customize_menu.cpp` (new) | Customize: name, spray + colour, High quality models, Crosshair (Type, Color, Size, preview), Done; read-back with "Custom"; `TFCUSTOMIZE` log; test build `tf_dev_customize` |
| `game_shared/tf_crosshair_options.{h,cpp}` (new) | the pure rows (types, colours, sizes), read-back, defaults |
| `client/crosshair_math.{h,cpp}` | `kDefaultSize`, `CircleSizeFactor`; the circle floor scales with the size (1 at the default) |
| `client/crosshair_selftest.cpp` | `TestCustomizeOptions` (10 checks) |
| `client/CMakeLists.txt` | `tf_crosshair_options.cpp` |
| `menu/tf_create_server_menu.cpp` | the Loadouts button removed (OK, Cancel) |
| `menu/tf_loadout_menu.cpp` | read-only texts name "Multiplayer > Loadouts" |
| `TACTICAL_FORCE.md` | "Multiplayer and Customize screens (P15bg.1)", Create server note |

hl: gitlink, this folder, `features.md` (P15bg section).

## Results (implemented 2026-12-15)

Test build x64 and real build x64 build clean (no new warning). Evidence in `evidence/` (test build, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`,
1600x900, no mouse capture, no focus):

- **Self-test:** `tf_crosshair_selftest` 221 passed, 0 failed (the 10 new `customize:` checks included; `log-menu-run-test-build.txt`).
- **Multiplayer:** `TFMENUITEMS menu=CMenuMultiplayer items=Create server|Join server|Loadouts|Customize|Controls|Done`; Loadouts opens the loadout
  screen (`multiplayer-screen-with-loadouts.jpg`, `loadouts-opened-from-multiplayer.jpg`).
- **Create server:** `items=Create server|OK|Cancel|...` (no Loadouts; `create-server-without-loadouts.jpg`).
- **Customize:** `items=Done|Player name|Choose logo color|Spraypaint image|Use high quality models|Crosshair|Type|Color|Size|Preview`
  (`customize-screen-defaults.jpg`, `customize-circle-red-large.jpg`). A colour set by hand in the console (`12 34 56`) shows "Custom" and is kept
  when the screen is opened again (`customize-hand-set-colour-shown-custom.jpg`); before the fix found in the first run, opening the screen
  overwrote it (the spin control's change event fired during the read-back; now guarded).
- **In game, SP and MP:** de_dust2_cz single-player and a listen server (`+maxplayers 2`, `tf_mode classic`), HK USP in hand: Cross, Cross with dot,
  Circle, and colour / size changes, all drawn as chosen, the same in both (`ingame-sp-crosshair-types-contact-sheet.jpg`,
  `ingame-mp-crosshair-types-contact-sheet.jpg`, `log-ingame-sp-mp-test-build.txt`).
- **Restart:** a run sets Circle / Cyan / Extra large through the screen and quits; `config.cfg` holds `tf_crosshair_style "2"`,
  `tf_crosshair_color "50 250 250"`, `tf_crosshair_size "12"`, `_thickness "2"`, `_dot "4"`; the next run's screen shows them
  (`log-restart-keeps-crosshair.txt`, `real-build-customize-after-restart-cyan-xl-circle.jpg`).
- **Real build smoke** (`kind=game`): main menu, Multiplayer and Customize screens, SP de_dust2_cz with a red Large circle from the cvars; no
  `Host_Error` in any run (`log-real-build-smoke.txt`, `real-build-multiplayer-screen.jpg`).

## Notes

- Persistence run: `run.bat`'s `TF_NO_MOUSE=1` adds `-nowriteconfig`, so the restart check launched `scripts\start-unfocused.ps1` directly
  (same unfocused start, `+m_ignore 1`, no `-nowriteconfig`) on the worktree install only.
- mainui's `menus/Multiplayer.cpp` (with its P15ax.2 edits) and `menus/PlayerSetup.cpp` stay in the fork, unbuilt.
