# P15m - implementation plan (bomb icon in a circle, clock icon in the frame, same background as HP / AMMO)

Status: implemented, tested and merged in the same run (pre-approved by the coordinator for the human; the plan follows the approved proposal of 2026-12-03). Design: `architecture-design.md`; requirements: `description.txt`.

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15k-bomb-circle-clock-icon` from `tf-base-122`, PR into `master`, tag `tf-base-123`. hl branch `features/p15k-bomb-circle-clock-icon` (base `main`): this folder + gitlink bump.

| File | Change |
|---|---|
| `client/hud_panels.{h,cpp}` | `ClockLayout` gains `icon`, `circle`, `pad`, `iconGap`; constants `kClockRefH`, `kClockIconOfH`, `kClockPadAtRef`, `kClockIconGapAtRef`, `kCircleOfH`, `kCircleGapOfH`; `LayoutClock` widens the frame; `HUD_DrawBombCircle` declared |
| `client/hud_panels_draw.cpp` | clock icon baked (`s_clockIcon`) and drawn in the digits' colour; `HUD_DrawBombCircle` = `HUD_DrawPanelBox` with radius D / 2 (a 4th last-rect slot for the log) |
| `client/hud_glyph_bake.{h,cpp}` | `ClockIconCoverage`, `BakeClockIcon` (drawn in code, no asset) |
| `client/tf_bomb_notify.{h,cpp}` | `PlaceInCircle` replaces `PlaceBeside`; ink constants from the alpha > 0 box (centre 127, 64); `kIconInkOfFrame` 0.60; `kIconGapOfFrame` removed |
| `client/hud_bomb_notify.cpp` | draws the circle while planted (and for the finishing pulse), then the glyph in it |
| `client/tf_bomb_selftest.cpp` | `TestClockLayoutAndIcon` rewritten (below) |
| `TACTICAL_FORCE.md` | the "bomb icon" bullet rewritten, a "clock icon" bullet added |
| Assets | none: no new TGA (the clock icon is drawn in code); no FGD change (no weapon); no back-weapon / ground data files (no weapon) |

Circle drawing choice: **the HP / AMMO box code** (rows of quads, shared grey gradient and alpha ramp), not a baked texture and not a polygon fan: same look by construction, no copied values, and the circle is solid so it needs no alpha copies.

## Test cases (`tf_bomb_selftest`, test build; 1600x900, 1920x1080, 1024x768 unless noted)
- Frame: same height / bottom / radius as the AMMO box; centred; circle and frame between the HP and AMMO boxes; five cells inside, contiguous, digits as the ammo digits.
- Clock icon: size = 0.5 H; vertically centred on the frame (+-1 px); `pad` px from the left edge; `iconGap` px before the first digit; right padding = pad; frame width = pad + icon + gap + digits + pad; 1600x900 exactly 10 px / 7 px.
- Bomb circle: diameter = H; vertically centred (same top as the frame); gap 0.12 H; round (symmetric rows, widest in the middle).
- Bomb glyph: ink centre = circle centre in x and y (+-0.5 px); ink height = 0.6 H (+-1 px); ink aspect kept; constants `kIconInkOfFrame` 0.6, `kClockIconOfH` 0.5, `kCircleOfH` 1.0, `kCircleGapOfH` 0.12; zero-size circle keeps a non-empty rectangle.
- Clock icon glyph (`ClockIconCoverage`, `BakeClockIcon`): centre covered, corners empty, minute hand up, hour hand right, nothing down / left, ring reaches the top, outside / zero size = 0, alpha 255, ink centred.
- TGA ink box: reads `gfx/icons/bomb_notification.tga` and checks that `kInk*` are its alpha > 0 bounding box (skipped with a log line when the asset is not installed).
- Untouched P15g / P15l tests (`Pulse`, `PulseAfterHide`, `BandColour`, `Place`, clock text, bomb time) keep passing.

## Existing tests touched
`TestClockLayoutAndIcon` (P15l): its `PlaceBeside` assertions (glyph 80 % of H, left of the frame with a gap) describe behaviour this task replaces; they are rewritten for the new layout. No other test is touched.

## Database / environment
No database, no new environment variables, no new cvars or messages.

## Why the frame looked darker than HP / AMMO (human item 4)
- Code: HP, AMMO, the clock frame and (now) the circle all go through the same `HUD_DrawPanelBox`: the same `RowGrey` gradient (96 top, 32 bottom), the same alpha ramp texture at `kBoxAlpha` (153 = 0.6) and the same `Row` corner spans; same render mode. There is no different path, alpha or colour to fix.
- Measurement (test build, `.tools/p15k/alpha2.py`): HUD-on / HUD-off screenshot pairs of the same still view (`r_drawviewmodel 0`); alpha per pixel = (background - shown) / (background - grey of the row), median over the box interior. Pair A (round clock): HP 0.573, AMMO 0.571, clock 0.567. Pair B (bomb planted): clock 0.597, circle 0.602, HP 0.600, AMMO 0.598 (target 0.600). All within 0.03 of each other and of `kBoxAlpha`.
- Cause: the background. P15l's evidence screenshots had the weapon model (near black) behind the frame, which sits at the screen centre; the same 60 % grey over black reads darker and denser than over sand. The proposal's mock-up values (grey 85..42, alpha 0.55 to 0.79) were fitted to those dark pixels; the code keeps the HP / AMMO values.
- `final/freeze_blue_grey.png` shows the frame over the gun again (darker), and `before_plant_clock.png` the same frame over sand next to HP / AMMO.

## Evidence (run 2026-12-03, `.tools/p15k/`, not committed)
- Self-tests (test build): `tf_bomb_selftest` 288 passed, 0 failed (P15l: 265; the ink-box check against the installed TGA ran, not skipped); `tf_hud_selftest` 163 passed, 0 failed.
- Screenshots (1600x900, MP `de_dust2_cz`, Rebel host + Special Force client, ports 28215 / 28216), `.tools/p15k/final/`: `before_plant_clock.png` and `before_plant_hud_off.png` (round time), `planted_green_00_12.png`, `planted_yellowgreen_00_09.png`, `planted_yellow_00_06.png`, `planted_orange_00_03.png`, `planted_red_00_02.png` (colour stages, full frame with HP / AMMO), `hudon_planted_pair.png` / `hudoff_planted_pair.png`, `freeze_blue_grey.png`, `after_explosion_no_circle.png`, `crop3x_*.png` (the proposal's 3x crop) and `side_by_side.png` (proposal on the left, implemented on the right).
- Real-build smoke (`final/real_build_clock.png`): host + client, three timed rounds and two restarts (`TFMAPRESET ... breakables=10/10`), no `Host_Error` or `Sys_Error` on either side; the clock with its icon draws (`TFHUD clock icon 23x23`, `TFHUD box clock x=745 y=842 w=109 h=45`). The circle needs a plant, which only the test build can script; it is covered by the test-build run.
- Merged: fork PR #124, tag `tf-base-123`.
