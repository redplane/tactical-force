# P12k evidence

Dev build (`-DTF_DEV_TESTS`) of fork `master` at `tf-base-34` (branch `tf/p12k-hud-jitter-crosshair-fix`, PrimeXT PR #34), x64,
`developer 2`, `fy_dust_c11`, windowed, scripted from cfg files (git-ignored, `.tools/p12k/`). The 1920x1200 window is the
human's desktop size. Committed images are crops (nearest-neighbour upscale only); full screenshots stay in git-ignored
`.tools/p12k/full/`. The yellow "Xash3D FWGS ... build 4255" text is the engine's own watermark. **Every image named below was opened.**

## Results
| ID | Result | Files |
|---|---|---|
| Suites | `tf_hud_selftest` 124 passed / 0 failed (rewritten), `tf_trigger_selftest` 128/0, `tf_weapons_selftest` 320/0, `tf_accuracy_selftest` 159/0, `tf_scope_selftest` 60/0, `tf_crosshair_selftest` 81/0, `tf_minimap_selftest` 48/0 | `E-selftests.txt` |
| Boxes | measured from `TFHUD box` log lines: 1280x720 128x72 (ammo 128x36), 1920x1080 192x108 (192x54), 1920x1200 192x120 (192x60), 2560x1440 256x144 (256x72), 3440x1440 344x144 (344x72), 3840x2160 384x216 (384x108); digits 17x31 at 1200 for HP, AC and ammo | `log-tfhud-1200.txt` |
| Jitter guard | `TFHUD JITTER` count 0 at 720, 1080, 1200, 1440, 3440x1440, 4K (idle, turning, HP 1000, weapon changes, low health) | `log-tfhud-1200.txt` |
| Still frames | two consecutive idle frames at 1920x1200: health and ammo panel crops are pixel-identical (0 differing pixels) | |
| Release | `scripts\build-game.bat` GAME x64 OK; release DLLs at 1920x1200 with the crosshair at alpha 130; `smoke-map.bat fy_dust_c11 40 --no-world-lights`: `logcheck: engine log OK (0 warnings)` | `E14`, `E15` |
| Listen server | `+maxplayers 4`, client B connected (`players: 2 active`), both windows 960x540 with both panels; no Host_Error / Sys_Error in either log | `E12`, `E13` |
| SP | every scripted run (about 20) ended with exit 0 and no Host_Error | |

## What the crops show
- **Before the boldness request (E0, 1920x1200):** thin strokes (stroke 0.095 h), even and smooth, but light.
- **E1 (1920x1200, HP 1000 / AC 1000):** vest and cross the same size and weight as the digits, `1000` right aligned in both rows,
  nothing touches the box edge, equal stroke weight in every glyph, soft even edges, no hollow or doubled strokes.
- **E2 (1920x1200, ammo 999 / 1000):** the worst case fits: icon, `999`, a bold slash, `1000`, inside the 192x60 box with padding.
  The bullet icon is smooth (bicubic) and lighter than the digits (it is thin source art).
- **E3 (12 / 60):** icon at the left in its fixed slot, `12` right aligned against the slash, `60` after it; the row has the same
  digit size as the HP row of the health panel. **E4:** low health: cross and `10` red, vest and `0` white.
- **E5 / E6 (720):** the same layout at 128x72 / 128x36; at 5x the strokes are even and the edges one soft pixel wide, `1000` and `999 / 1000` fit.
- **E7 (1080), E8 (1440), E9 / E10 (3440x1440), E11 (4K):** the same design; at 3440x1440 the box is 344 wide and the
  content is centred with the extra width as slack on both sides; at 4K the digits are 2x larger with the same proportions.
- **Moving (turning) frames:** the panel glyphs stay at the same pixels; only the background moves behind the translucent box
  (guard count 0).
- **Crosshair:** the alpha-60 runs (the saved value in the old `dist` config; contact sheet of 11 frames kept only in `.tools`): the dynamic crosshair is there in every frame, faint,
  wider after a shot, wider while moving, absent for the AWP at the hip. E14 (release, alpha 130): clearly visible green lines and a centre dot.
- E12 / E13 (listen server): vest, cross, `0`, `100`, icon and `7 / 40` (`tf_hud_test "250 0 7 40"` on the host).

## Not done / limits
- The crosshair report could not be reproduced as a code regression (see the implementation plan, Findings). The only difference
  found is a saved `tf_crosshair_alpha 60`. If the human still sees no crosshair with alpha 130, a screenshot of their screen is needed.
- Moving-frame glyph identity is shown by the guard and the unchanged layout, not by a pixel diff (the background changes).
- 1920x1200 and the larger windows ran on the 1920x1200 desktop; the engine made the larger windows.
