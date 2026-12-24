# Zombie countdown text: 25 % bigger and white (developer, P15ci.6, 2026-12-24)

Human decision (2026-12-24): the Zombie round countdown "Zombies appear in N" is **25 % bigger and white**. No approval gate. Fork branch `tf/zombie-countdown-text`
from `tf-base-359`, hl branch `features/zombie-countdown-text`.

## Where it is drawn
`tf_zombie_hud::DrawCentreText` (`client/tf_zombie_hud.cpp`, called from `hud_redraw.cpp`): `DrawConsoleString` (the engine console font, `con_fontsize`, fixed size) in yellow (1.0 0.85 0.2)
with a black 1 px shadow, centred at y = ScreenHeight / 4 on a dark panel. Same path as "Waiting for players" (`tf_zombie_rules::CentreText`) and the skill refusal cue.
`pfnDrawConsoleString` has no scale argument and `con_fontscale` is latched for every string, so a bigger text needs our own bitmap.

## Changes (fork)
- `client/tf_scaled_text.{h,cpp}` (new, pure): `kCountdownScale` 1.25, `kCountdownR/G/B` 255; `EngineAdvance / EngineWidth / EngineHeight` (the engine's own rounding), `BakedSize`, `Bake`
  (qfont_t glyphs from `hud_font::QFontView`, bilinear, white RGB, alpha = coverage).
- `client/tf_zombie_hud.cpp`: only the countdown (wire phase 1) draws the baked bitmap: loads `font<con_fontsize>_<con_charset>.fnt`, accepts it only when its metrics reproduce the
  engine's width and height of the same string, bakes at 1.25 x font scale x HUD scale (real pixels), draws it with TriAPI (black shadow, white text), centred, on a panel that grows with the text.
  If the font cannot be matched or the bitmap cannot be made it falls back to the old small text, but white. "Waiting for players" (phase 2) and the skill cue are unchanged (yellow, old size).
- `client/CMakeLists.txt`: the new file. `client/tf_zombie_selftest.cpp`: `TestCountdownText` (new tests only, no existing test touched).
- No FGD, import script, env var, database, weapon, `tf_version.h` change.

## Tests
`tf_zombie_selftest` 177 -> 202 passed, 0 failed (25 new): style constants, engine rounding, baked size 1.25 x (HUD scale multiplies), limits, empty / null input, white pure colour, coverage, space gap.
Evidence (test build, own dist, `TF_LOADOUT_DIR` scratch, no mouse): before and after screenshots at N=15 and N=10, 1600x900 and a second window size; real-build smoke run.

## Result
- Old: engine console font (`font1_cp1252.fnt`, row 16 px, "Zombies appear in 15" 135 px wide), yellow (1.0 0.85 0.2 = 255 217 51) times the font ink grey 192 / 255. New: the same font at 1.25 x (row 20 px, 170 px wide), pure white 255 255 255 (the ink prints at the full colour, the font's own dark outline stays dark), black 1 px shadow as before.
- `evidence/shots/`: `before-1600x900-n15.jpg`, `before-1600x900-n10.jpg`, `after-1600x900-n15.jpg`, `after-1600x900-n10.jpg`, plus `after-1280x720-*` and `after-800x600-*` (readable and centred).
- Real-build smoke: `evidence/smoke-real.txt` (de_dust2_cz 45 s, logcheck OK, kind game).
- Not changed: "Waiting for players" (same draw function, phase 2: small, yellow) and the skill refusal cue.
- Learned: the baked texture needs `TF_HAS_ALPHA` or the engine draws a solid white box.
