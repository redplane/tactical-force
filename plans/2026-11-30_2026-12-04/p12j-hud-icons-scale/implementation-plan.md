# P12j implementation plan (HUD icons for HP and AC, panels that scale with the screen)

**Gate:** treated as approved in advance (human, 2026-11-29, "just do, I only care about the final result", relayed by the main session). No separate approval stop.
Approved changes to existing tests: the 16 exact-geometry checks of design section 7.1, including the two slash-size checks of R13. Any other existing check that has to change (including P12i's `tf_trigger_selftest`) stops the work. None did.

## Human requirements added during delivery (all relayed by the main session, 2026-11-29)
1. **Armour icon must be armour, not the human.** Valve's `suit_full` is the HEV figure. The Counter-Strike `hud.txt` has `suit_full` / `suithelmet_full` rects in `640hud7`, but they are blank in the sheet; the only CS vest is the `gfx/vgui/kevlar.tga` buy-menu picture. Human decision: **"Draw a simple vest."** The vest is original art, rasterised in code (`hud_bake::VestCoverage` / `BakeVest`), ink height = digit height, ink-centred, additive and tinted like the cross. No import row, no sprite file, no Valve or CS asset in the AC row. This replaces design A1's `suit_full` and drops R3 (the dotted bar).
2. **Regression: the box turned solid grey.** The first TriAPI box lost the 60 % alpha (the engine's `TriColor4ub` and `TriColor4f` force vertex alpha 1). Fixed with an alpha-ramp texture; gradient verified from screenshot pixels (evidence README).
3. **Guard: smooth, no jitter.** New permanent tests (`TestGuardSmooth`, `TestGuardPosition`, the live-art guard in `TestLiveBake`) and the dev draw guard `JitterGuard`; rule recorded in `TACTICAL_FORCE.md`.

## Changes (fork `redplane/PrimeXT`, branch `tf/p12j-hud-icons-scale` from `tf-base-32`, tag `tf-base-33`)
- New: `client/hud_glyph_bake.{h,cpp}` (decode, ink/crop measure, area resample, slash and vest raster).
- Changed: `client/hud_panels.{h,cpp}` (R, caps, layouts, ScaleGlyph, SlashCoverageWH), `client/hud_panels_draw.cpp` (baked glyph textures, TriAPI drawing, alpha-ramp box, JitterGuard), `client/ammo.{h,cpp}` (`WEAPON::szAmmoSprite`), `client/CMakeLists.txt`, `client/hud_panels_selftest.cpp`, `TACTICAL_FORCE.md`.
- `hl`: branch `features/p12j-hud-icons-scale`, gitlink bump to `tf-base-33`, this folder (plan, evidence), README note. No new environment variables, no database change, no new imported assets (`import-dev-assets.bat` unchanged, 67 files).

## Tests
`tf_hud_selftest` (dev build): the 16 replaced checks, the new scale, health-icon, cap, neighbour, bake, vest, gradient, guard and live checks. Every other suite unchanged. Smoke runs E1 to E13 as in the design, plus the guard frame sequence.

## Existing tests touched
Only the approved 16 (design 7.1). Arithmetic corrections to the design's expected values (the rules win): the history base at 1440 is 1424 (1355 - 8 + 32 + 45), not 1440; the exact-icon-rect checks use the M3 22x22 crop.
