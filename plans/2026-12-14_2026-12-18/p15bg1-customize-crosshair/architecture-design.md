# P15bg.1: Loadouts on the Multiplayer screen; Customize with a Crosshair section: design

- **Task:** `p15bg1-customize-crosshair/`, feature **F15bg.1**. **Depends on:** P15ax.2, P15ax.4, P10b / P12l (done).
- **Branches:** fork `tf/p15be1-customize-crosshair` from `tf-base-235`; hl `features/p15be1-customize-crosshair`. Worktree `D:\big-projects\hl-p15be1`.
- **Status:** implemented by the architect on the human's direct request (no separate approval gate). No existing test changed (one self-test group added).
- Database, API, environment variables: none.

## Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Where the screens live | Both screens are replaced from PrimeXT `menu/`: `menu/tf_multiplayer_menu.cpp` (same `menu_multiplayer` / `UI_MultiPlayer_Menu`) and `menu/tf_customize_menu.cpp` (same `menu_playersetup` / `UI_PlayerSetup_Menu`). The PrimeXT `CMakeLists.txt` takes mainui's `menus/Multiplayer.cpp` and `menus/PlayerSetup.cpp` out of the `menu` target (`list(FILTER ... EXCLUDE REGEX "/menus/(Multiplayer|PlayerSetup)[.]cpp$")`). | The wiring prefers TF screens in `menu/` so the mainui fork needs no edit (no tf-menu PR, no tag). Same symbols, so every caller (main menu, in-game menu) is unchanged. |
| D2 | "Move Loadouts" | Multiplayer gets a **Loadouts** button (Create server, Join server, Loadouts, Customize, Controls, Done) running `menu_tfloadout`; the Create server form loses its Loadouts button (OK, Cancel). `menu_tfloadout_create` and `tf_dev_createserver loadouts` stay (the as_ ban context, P15ba.4, is still reachable from the console). The loadout screen's read-only texts now say "Multiplayer > Loadouts". | "Move" = one place. From Multiplayer there is no map yet, so nothing is marked banned before a game (the in-game B screen still marks the server's bans). |
| D3 | What Customize keeps | Player name, spray image and its colour button, High quality models (`cl_himodels`), Done. Removed: model viewer and model choice (the server forces the team model, P15c, so the choice had no effect), top / bottom colour sliders, Enable voice, voice transmit / receive volumes, the Opus notice, Show 3D preview, Game options, Adv. Options. | The request; the model choice goes with the viewer. Removed controls write nothing: their cvars keep their values (engine defaults on a fresh install). |
| D4 | Crosshair cvars | Reuse the client's archived cvars (`client/hud_crosshair.cpp`, P10b): Type -> `tf_crosshair_style` (0 Cross, 1 Cross with dot, 2 Circle; the circle keeps its centre dot as today), Color -> `tf_crosshair_color` ("r g b"), Size -> `tf_crosshair_size` + `_thickness` + `_dot`. No new cvar. | They are `FCVAR_ARCHIVE` (config.cfg keeps them), client-side (the same in SP and MP), and the HUD already sanitises them. |
| D5 | The rows | Pure table `game_shared/tf_crosshair_options.{h,cpp}` (client + menu). Colours: Green 50 250 50 (default), Red, Yellow, Cyan, Blue, Magenta, White. Sizes (size / thickness / dot, 480-line units): Small 3 / 1 / 1.5, Medium 5 / 1 / 2 (= the defaults), Large 8 / 1.5 / 3, Extra large 12 / 2 / 4. Read-back: the row matching the cvars, else "Custom" (a hand-set console value is shown, never overwritten by opening the screen). | One table for the menu and the self-test; the defaults are the first rows shown on a fresh install. |
| D6 | Size of the circle | `crosshair_math::CircleSizeFactor( size ) = size / 5` (clamped 0.2 .. 8) scales the circle's smallest radius (`MinRadiusPx( dot, th, s * factor )`). Medium = 1: the circle is unchanged at the default; a spread larger than the floor still sets the radius. | Without it, Size would change only the dot and ring width of the circle; the radius must keep following the real spread. |
| D7 | Apply | A row writes its cvars at once (the HUD reads them every frame); a preview box on the screen draws the crosshair at rest from the cvars. Log `TFCUSTOMIZE crosshair type|color|size=...` (both builds). | Immediate feedback; Done only validates the name (as before). |
| D8 | Test driver | Test build: `tf_dev_customize <open|state|type|color|size> [row]` calls the handler the spin control calls. | Evidence without mouse or focus (as `tf_dev_createserver`). |

## Tests

- `client/crosshair_selftest.cpp` `TestCustomizeOptions` (in `tf_crosshair_selftest`): the three types map to styles 0 / 1 / 2 and read back; hand-set style, colour, size read back as Custom; every colour row parses like the HUD and reads back, labels distinct; every size row survives `Sanitize` unchanged, reads back and grows; the default rows equal the client cvar defaults; `CircleSizeFactor` 1 at the default and clamped; at rest the circle and the cross lines grow with every size row and Medium keeps the old floor; every type x size frame is valid at 640x480 and 1600x900 with a shot.
- Evidence (test build, `TF_LOADOUT_DIR` scratch, no mouse, no focus): Multiplayer items, Customize items and screenshots, a hand-set colour shown as Custom and kept, Create server without Loadouts, Loadouts from Multiplayer; in game SP and MP (listen server, `tf_mode classic`) every type plus colour and size changes; restart keeps the values; real-build smoke.

## Files

Fork: `CMakeLists.txt`, `client/CMakeLists.txt`, `client/crosshair_math.{h,cpp}`, `client/crosshair_selftest.cpp`, `game_shared/tf_crosshair_options.{h,cpp}` (new), `menu/tf_multiplayer_menu.cpp` (new), `menu/tf_customize_menu.cpp` (new), `menu/tf_create_server_menu.cpp`, `menu/tf_loadout_menu.cpp`, `TACTICAL_FORCE.md`. hl: gitlink, this folder, `features.md`.
