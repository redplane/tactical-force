# P12k implementation plan (urgent fix; the gates were pre-approved, so plan and implementation are one pass)

Branches: fork `tf/p12k-hud-jitter-crosshair-fix` from tf-base-33 (PrimeXT PR #34, merged, tag `tf-base-34`); hl
`features/p12k-hud-jitter-crosshair-fix` (gitlink bump, plan, evidence). Base: fork `master`, hl `main`.

## Findings

### Jitter / not smooth
Measured at 1920x1200 (R = round(1200 / 22.5) = 53): P12j area-resampled the HL 12x16 digit art (1-px strokes) to 26x35, a
ratio of 2.17 x 2.19. A 1-px source stroke becomes 2.17 px: strokes alternate between two and three visible pixels from digit
to digit, and the `0`s look hollow (a beat between the source grid and the screen grid). The quads themselves were exact:
integer positions, nearest-filtered textures of exactly the quad size, UV 0..1, one texel per pixel, and the dev jitter guard
counted 0 moves, so the panels do not wobble in position; what the human sees is uneven stroke rendering, never measured at a
non-integer ratio. Fix: draw every glyph in code at its exact pixel size (no resampling of 1-px art): uniform stroke,
analytic edge anti-aliasing.
Texel-alignment rule (now checked): glyph texture size == layout rect size == quad size; the engine texture size == the baked
size (no power-of-two padding); all rect coordinates are integers; UV exactly 0..1 with TF_NEAREST | TF_CLAMP.

### Crosshair
No code regression found. The crosshair is pixel-identical at tf-base-32 and tf-base-33 (same cfg, 1920x1200) and shows in
every scenario run on tf-base-33: single player, listen server, a second `map`, a resolution change (video restart), kill and
respawn, damage, USP / Colt / M3 (dynamic spread: wider after a shot and while moving), AWP (hidden at the hip, black scope
cross when scoped). P12j leaves the TriAPI render mode at kRenderNormal and the crosshair sets its own mode and texture every
frame. The suspicious value: `tf_crosshair_alpha "60"` in `dist\x64\tactical-force\config.cfg` (default 130), left by a P10b
diagnostic script (`p10b_diag.cfg`) and saved by the engine on exit. At 60 (24 %) the crosshair is very faint on a bright map,
and after a shot the CS dip lowers it to 36. It is the only difference found; there is no breaking commit (tf-base-32 and -33
render identically, so a bisect had nothing to find). The saved value in `dist` was reset to 130 (git-ignored). It is not
proven to be the human's cause (their own config is unknown): reported honestly.
Added: a console notice at `VidInit` when the saved alpha is below 90, and a guard that each panel draw leaves the TriAPI
render mode at kRenderNormal (`HUD_PanelExitModes`, checked by `tf_hud_selftest`).

## Changes (fork)
- `client/hud_panels.h/.cpp`: new layout: `BoxW/BoxH` (10 %), `CommonDigit` (one digit height for both panels, shrunk to fit
  HP/AC 1000 and the worst-case ammo row), `LayoutHealth` (two equal rows, content centred), `LayoutAmmo` (box = one HP row,
  fixed slots: clip 3 cells right aligned, slash, reserve 4 cells left aligned, icon centred in a fixed slot, row centred),
  `DisplayValue` clamps 0..1000, `DisplayClip` 0..999, `Digits` up to 4, slash thickness 0.18 h, `ReservedAmmoTop` = top of the
  ammo box. Removed: R = H/22.5, 25 % caps, `PanelScale`, weapon name / silhouette layout, sprite digit metrics.
- `client/hud_glyph_bake.h/.cpp`: `BakeDigit` (stroke `kDigitStroke` 0.17 h), `BakeCross`, `ResampleSmooth` (Catmull-Rom when
  growing, area when shrinking); kept `BakeSlash`, `BakeVest`, sprite decode and measure for the ammo icons.
- `client/hud_panels_draw.cpp`: draws the new layouts, separate baked digit sets for health and ammo, `tf_hud_test` dev override,
  `SetMode` wrapper and `HUD_PanelExitModes`, jitter guard keyed on the screen size only.
- `client/hud_crosshair.cpp`: alpha notice. `client/hud_panels_selftest.cpp`: rewritten. `TACTICAL_FORCE.md`: P12k section.
- hl: gitlink -> tf-base-34, this folder.

## Test cases (`tf_hud_selftest`, 124 checks, all pass; the other suites are unchanged and pass)
- Scale rules: Margin, RowPad, LabelScale, DisplayValue (-5/0/999/1000/1001/99999), DisplayClip, Digits (to 4), DigitX, AmmoIsEmpty.
- Boxes: the six listed resolutions exactly (health and ammo, the ammo box one row high), the rule at ten resolutions (1366x768,
  1024x768, 800x600, 1600x900 too), corner margins, inside the screen, apart, rows partition, independent of hudScale.
- Health layout: inside the box, centred vertically (within 1 px), shared column, same field x, digit height 45..75 % of the
  row, content centred horizontally, ultra-wide keeps at least the digit size and gains slack.
- Ammo layout: inside, no overlap, vertical centring (digits, slash, icon ink), icon centred in its slot, row centred, worst
  case fits, no-clip and no-icon cases, the 1080 box `{1712, 1010, 192, 54}`.
- Ammo equals HP row: same digit size, icon not larger than the HP cross, box height = HP strip, same offsets, same width, same
  bottom and radius, slash as tall as the digits.
- Fixed slots: layouts identical for clip 0..999 and reserve 0..1000; another weapon icon moves no field.
- Value ranges: 0, 1, 9, 10, 99, 100, 101, 500, 999, 1000 for HP / AC (right aligned, last digit fixed), reserve (left aligned,
  first digit fixed), clip (3 cells): all inside the field and the box and clear of the icon at ten resolutions; same digit
  size for HP 1000 and ammo 999 / 1000.
- Bake: digits 0-9 at every layout size: ink, determinism, ink fills the cell height, centred (0.5 px), `0` and `8` mirror
  symmetric; stroke uniformity at h 20..140 (the `1` stem the same in every row, the `7` bar in every column, the `0` sides
  equal); cross 8-fold symmetric, vest symmetric, `ResampleSmooth` (identity, flat, deterministic, area when shrinking, bad sizes).
- Sweep: heights 480..2400 step 7 at 4:3, 16:10, 16:9, 21:9, 32:9: exact boxes, everything inside, numbers fit, centred,
  byte-identical repeats; 1920x1200 (R = 53 in P12j) box 192x120 and a uniform stem.
- Neighbours: `ReservedAmmoTop` = top of the ammo box, secondary rows and history above it, minimap and crosshair areas clear of both boxes.
- Live: baked texture sizes equal the layout rects and the engine sizes equal the baked sizes (texel alignment), the draw jitter
  guard count is 0, both panel draws restore kRenderNormal.
- Kept: TestFont, the slash coverage checks (one threshold changed), TestWeaponNames.

## Existing checks changed (all directly caused by R1 to R3; no other test touched)
- P12j sizing / caps checks (`TestPanelScale` R rules, `TestScaleP12j`, `TestCapsAndShare`, `TestNeighboursScaled`,
  `TestHealthPanel`, `TestAmmoPanel`, `TestAmmoIcon*`, `TestHealthIcons`, `TestBake`, `TestGuardSmooth`, `TestGuardPosition`,
  `TestLiveBake`, `TestDigitRatio`, `TestNoDivider`): replaced by the 10 % box, shared digit, fixed slot, bake and sweep checks above.
- `DisplayValue 1000 -> 999` and `Digits 5000 -> 3`: now 1000 and 4 (R3). Slash thickness check 1.5..2.1 px at scale 2: now
  2.6..3.2 (slash 0.18 h, matching the bold digit stroke). Pick-up history and secondary ammo checks are relative to the ammo box.

## Database / environment
No database. No environment variables. Dev-only cvar `tf_hud_test` (TF_DEV_TESTS builds): `tf_hud_test "hp ac clip reserve"`.

## Verification
Dev build: all seven in-engine suites pass (`evidence/E-selftests.txt`). Crops opened at 1920x1200, 1280x720, 1920x1080, 2560x1440,
3440x1440 and 3840x2160 (`evidence/README.md`). Release build (`scripts\build-game.bat`) and smoke runs: see the evidence README.
