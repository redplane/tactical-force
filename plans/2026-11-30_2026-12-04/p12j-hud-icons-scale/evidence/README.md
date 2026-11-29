# P12j evidence

Dev build (`-DTF_DEV_TESTS`) of fork branch `tf/p12j-hud-icons-scale` from `tf-base-32` (tag `tf-base-33`), x64, `developer 2`, `fy_dust_c11`, windowed, scripted from cfg files (git-ignored, under `.tools/p12j/`). Committed images are crops (each under 150 KB, nearest-neighbour upscale only); full screenshots are in git-ignored `.tools/p12j/full/`. The yellow "Xash3D FWGS ... build 4255" watermark is the engine's own. **Every image named below was opened and looked at.** Windows of 1280x720, 1920x1080, 2560x1440, 3440x1440 and 3840x2160 all ran on this 1920x1200 desktop (the engine made the larger windows and the screenshots came out at the full size).

## Human requirements recorded (2026-11-29, relayed by the main session)
1. **Armour icon must be armour, not the human.** Valve `suit_full` is the HEV figure. The CS `hud.txt` `suit_full` / `suithelmet_full` rects are blank in `640hud7` (checked by rendering the sheet); the only CS vest is the buy-menu `kevlar.tga` picture, judged unsuitable. Human decision: **"Draw a simple vest."** The vest is original art, rasterised in code (`hud_bake::VestCoverage`), no asset, nothing imported or committed.
2. **Regression: panels turned solid grey.** Cause: the engine's `TriColor4ub` and `TriColor4f` ignore the vertex alpha (they call the GL colour with alpha 1), so the first TriAPI box with a white texture was opaque. Fix: a 256x1 alpha-ramp texture supplies the alpha (texel i = alpha i), `Color4ub` supplies the per-row grey. Verified from pixels (below).
3. **Guard: smooth, no jitter.** Permanent tests plus a dev draw guard (below).

Arithmetic corrections to the design's expected values (the rules win): the pick-up history base at 1440 is 1424 (1355 - 8 + 32 + 45), not 1440; the exact icon-rect checks use the M3 22x22 crop (33x33 at 1080).

## Results
| ID | Result | Files |
|---|---|---|
| E1 | clean x64 release build (`scripts\build-game.bat`, GAME x64 OK, no warning in the changed files) and dev build. In-engine: `tf_hud_selftest` **170 passed, 0 failed**; `tf_trigger_selftest` 128/0 (P12i, unchanged); `tf_weapons_selftest` 320/0; `tf_accuracy_selftest` 159/0; `tf_scope_selftest` 60/0; `tf_crosshair_selftest` 81/0; `tf_minimap_selftest` 48/0. Source check: the strings "HP" / "AC" are not in `hud_panels_draw.cpp` | `E1-selftests.txt` |
| E2 | 1920x1080: USP, Colt, AWP, M3: `TFHUD scale R=48`, health box `{16,968,130,96}`, ammo boxes right edge 1904, h 48 for all (USP w 202, Colt 158, AWP 179, M3 179) | `E2-1080-*-ammo-x2.png`, `log-tfhud-lines.txt` |
| E3 | the five resolutions, measured sizes in the table below | `E4-*`, `log-tfhud-lines.txt` |
| E4 | x4 / x3 / x2 crops, sharpness verdicts below | `E4-*.png` |
| E5 | ink centring measured from pixels at 1080 (below) | |
| E6 | low health (10 HP): cross and number red, AC row white | `E6-1080-lowhp-health-x3.png` |
| E7 | Colt `6 / 0` white, `0 / 0` all red (icon, digits, slash) | `E7-1080-colt-ammo-a/b-x2.png` |
| E8 | `hud_scale 2` at 1080: `R=96 hud=2.00`, health `{32,856,260,192}`, M3 `{1530,952,358,96}`, caps 480x270, both inside | `E8-1080-hudscale2-*.png` |
| E9 | `tf_test_ammo` pick-up history stacks above the ammo panel, no overlap | `E9-1080-pickup.png` |
| E10 | `width/height` + `vid_restart` 1080 -> 720 -> 1080 in game: log `R=32 ... 1280x720` then `R=48 ... 1920x1080`, no stale size | `E10-720-after-vidrestart-*-x2.png` |
| E11 | `hud_45acp.spr` renamed away on the dev install (restored): `icon=none`, USP box `{1740,1016,164,48}`, `12 / 60` only, no text label | `E11-1080-usp-icon-missing-ammo-x2.png` |
| E12 | listen server `+maxplayers 4`, client B connected (`players : 2 active`), B `give m3`: both panels with icons at 960x540 (R=24, health 65x48). No Host_Error/Sys_Error in either log | `E12-mp-clientB-*.png` |
| E13 | release DLLs SP 1080: both panels with icons; `tf_hud_selftest` not available (release); `smoke-map.bat fy_dust_c11 60 --no-world-lights`: `logcheck: engine log OK (0 warnings)` | `E13-release-1080-*.png`, `log-E13-smoke-release.txt` |
| Guard | `TFHUD JITTER` count in every run log: 0 | `log-tfhud-lines.txt` |

## Measured panel sizes (from the `TFHUD box` log lines) against the design
| Screen | R | Health box | M3 ammo box | Design |
|---|---|---|---|---|
| 1280x720 | 32 | 86x64 at (11,645) | 119x32 at (1150,677) | 86x64 / 119x32 |
| 1920x1080 | 48 | 130x96 at (16,968) | 179x48 at (1725,1016) | 130x96 / 179x48 |
| 2560x1440 | 64 | 174x128 at (21,1291) | 240x64 at (2299,1355) | 174x128 / 240x64 |
| 3440x1440 | 64 | 174x128 at (21,1291) | 240x64 at (3179,1355) | same as 1440 |
| 3840x2160 | 96 | 260x192 at (32,1936) | 358x96 at (3450,2032) | 260x192 / 358x96 |
Against the table in the description (~values) the widths are a little smaller (health ~90 / 134 / 179 / 269 est.) because the vest and cross columns are narrower than estimated; heights, R and margins are exact. No panel reaches a cap (480x270 at 1080: widest 230x48 worst case). Panel against the table at 1080: the health panel is 2x today's height (96 vs 48), the ammo panel 48 high for every weapon (24..31 before).

## Gradient from pixels (regression fix), 1920x1080, flat background
Box pixels in the HUD shot compared with the same frame with `hud_draw 0`; grey = (out - 0.4 bg) / 0.6 (alpha 60 %). Ammo box rows 8 / 23 / 39: **85 / 65 / 43** (RowGrey 85 / 64 / 42). Health box rows 8 / 32 / 62 / 87: **90 / 74 / 54 / 38** (RowGrey 89 / 75 / 55 / 40). Gradient 96 at the top to 32 at the bottom, 60 % alpha, for both panels. Self-test "box gradient" pins RowGrey for every box height 21..192.

## Ink centring (E5, 1080 full shot, health panel; pixel rows brighter than the expected box + 45)
| Row | Strip rows (centre) | Ink rows | Ink centre | Offset |
|---|---|---|---|---|
| AC vest | 968..1015 (992) | 976..1007 | 992 | 0 |
| AC digit | 968..1015 (992) | 980..1001 | 991 | 1 (digits' soft lower edge below threshold) |
| HP cross | 1016..1063 (1040) | 1026..1053 | 1040 | 0 |
| HP digit | 1016..1063 (1040) | 1028..1049 | 1039 | 1 |
Ammo panel ink could not be measured from pixels: the bright desert background defeats the threshold. It is pinned by the self-test (live baked ink centre within 1 px of the layout prediction for all four weapons: USP/Colt/AWP/M3 `inkC` lines in `E1-selftests.txt`) and looked at in `E2-*`: icons and digits sit in the middle of the bar.

## What the images show (all opened)
- **E4 health, all five resolutions:** top row a light vest silhouette (neck notch, two shoulders, a dark zip line) then `0`; bottom row the health cross (a soft plus-shaped glow, red at low health) then `100`. The vest and cross share one column, both numbers start at the same x, no "HP" / "AC" text. Both icons and the digits are vertically centred in their rows (E5). The box is a rounded grey gradient, lighter at the top.
- **E4 ammo, all five:** the 12-gauge shell icon, `8 / 40`, a smooth thin diagonal slash, no "AMMO" text.
- **E2:** USP (slim bullet with `.45` tag, `12 / 60`), Colt (upright bullet, `6 / 30`), AWP (slanted round with `.338`, `10 / 30`): all one row of the same height, icons centred.
- **E6:** cross and `10` red, vest and `0` white. **E7:** `6 / 0` white; `0 / 0` bullet, digits and slash red.
- **E8 (`hud_scale 2`):** both panels twice the size, inside the screen, vest and cross present, M3 icon and `8 / 40`.
- **E9:** four history entries (40 .45, 60 .45, 30 .338, 40 12-gauge) above the panel, not overlapping it.
- **E10:** at 720 the panels are the small R=32 size with all icons; after the restart back at 1080 R=48.
- **E11:** only `12 / 60` in the box, no icon, no text label. **E12:** client B shows vest, cross, `0`, `100`, shell and `8 / 40`. **E13:** release shows the same as the dev build.
- **Vest reads as a vest** at 720, 1080, 1440 and 4K: sleeveless garment shape with armholes and a neck opening, clearly not a human figure.

## Sharpness verdicts (x4 / x3 / x2 crops, A6)
- **1080 (digits exactly 2x, ammo icons 1.5x, vest/cross resampled):** digits are exact pixel replication, as crisp as 1:1 digits, even strokes. Verdict: **sharp**. The shell icon at 1.5x has an outline that alternates 1 and 2 px (the unavoidable pattern of a 1.5 ratio of a dotted 1 px source outline); the stroke weight is even on average, no smear. Verdict: **sharp, acceptable**.
- **720 (digits 1.3125x):** strokes of "1", "0", "100" are the same width, one soft transition pixel per edge, no doubled column. **Sharp.** The 720 ammo icons are exact 1x. **Sharp.**
- **1440 and 3440x1440 (digits 2.6875x):** strokes even, one partial pixel per edge, ammo icon exact 2x, slash smooth. **Sharp.**
- **4K (digits 4x, ammo icons 3x):** exact replication, crisp. **Sharp.** The shell outline looks dotted because the art is a dotted outline.
- The cross is soft at every resolution: HL's `cross` art is a glow (R2), not resampling blur. The vest is rasterised at the exact size with anti-aliasing: clean edges everywhere.
- **No fallback was needed** (no half-integer digit scales, no 640 digits); no resolution failed A6.

## Guard: smooth, no jitter
Tests: `TestGuardSmooth` (vest and slash exist and have at most 3-4 px anti-aliased edge runs at R = 21, 32, 34, 48, 53, 64, 96; hard-edged strokes have at most one partial pixel per edge, equal stroke weight, exact area-weighted columns, exact replication at integer ratios), `TestGuardPosition` (layouts byte-identical across repeated calls, independent of the value shown, ammo icon / slash / field positions fixed for clip 1..99 and reserve 0..100, a third clip digit is a slot change, whole-pixel rects inside the screen), the live-art guard in `TestLiveBake` (real digits 0-9, cross and ammo icons at every guard R), and the dev draw guard `JitterGuard` (`TFHUD JITTER` log and `HUD_PanelJitterCount`, checked by a live self-test). `log-tfhud-lines.txt`: zero `TFHUD JITTER` in all runs, including the fire / reload / damage run.

Consecutive-frame run (`f.log`, 1080, USP, three screenshots on consecutive frames each: idle, firing, reloading, taking damage; 12 shots, `frame-diff.txt`): the ink bounding boxes of the static elements are identical in every frame of a group: vest, cross (when lit), slash and ammo icon. Differing mask pixels between frames are 0 in the idle and reload groups and at most 6 (slash, damage group) elsewhere; those are the bright desert background behind the translucent box crossing the brightness threshold, not movement (the bounding boxes do not move and the dev guard logged no jitter).

## Not done / limits
- Ammo ink centring not measured from pixels (see above); covered by the live self-test and the images.
- Frame-diff uses a brightness threshold on a bright map; it cannot separate glyph from background perfectly (the guard log and the unchanged bounding boxes are the proof).
- The suit/vest for AC is not wired to armour (still the placeholder 0, as P12f).
