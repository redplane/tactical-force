# P12h evidence

Dev build (`-DTF_DEV_TESTS`) of fork branch `tf/p12h-ammo-panel-icon` from `tf-base-30` (tag `tf-base-31`), x64, `developer 2`, `fy_dust_c11`, windowed, `hud_scale 1`. Scripted from cfg files (git-ignored). Committed images are crops of the bottom-right corner (x3 nearest-neighbour unless noted, each under 150 KB); full screenshots are in git-ignored `.tools/p12h/full/`. The yellow "(win32-amd64 build 4255)" text is the engine's own watermark (engine not edited). Every image below was opened and looked at.

## Human requirements (2026-11-29, relayed by the main session)
1. The slash looks jittery: make it smooth. 2. The ammo panel is too big: make it small as before. 3. The icon must be centred in the bar; the .45 ACP icon sits at the bottom.

Decisions: A3 = row grows, icon 1:1, never scaled; `kDrawWeaponStrip = false`; the icon rects in `weapon_*.txt` are trimmed to the ink rows; anti-aliased slash.

## Results

| ID | Result | Files |
|---|---|---|
| E1 | clean x64 release build (`scripts\build-game.bat`, 3 warnings, none in changed files) and clean dev build. `tf_hud_selftest` 105 passed 0 failed (81 P12f + 24 new, some P12f ones renamed or with new values), `tf_weapons` 320/0, `tf_accuracy` 159/0, `tf_crosshair` 81/0, `tf_scope` 60/0, `tf_minimap` 48/0. 773 PASS lines, 0 FAIL. Four `TFHUD live ammo icon weapon_x 24xH` lines (USP 15, Colt 21, AWP 23, M3 22 rows) and four live rect lines equal to the expected ink rects. `git grep -n '"AMMO"' client/` prints only the two `TestFont` lines | `E1-selftests.txt` |
| E2 | SP 1920x1080, `give` each weapon in turn. Log `TFHUD ammo panel weapon_x ... icon=24xH` for all four; box right edge x+w = 1904 each time (USP 1786+118, others 1798+106) | `E2-1080-{usp,colt,awp,m3}.png`, `log-E2-1080-weapons.txt` |
| E3 | M3 at 720 and 1440: box `{1169, 681, 100, 28}` and `{2427, 1387, 112, 32}`, right and bottom edges on the margin | `E3-720-m3.png`, `E3-1440-m3.png`, `log-E3-*.txt` |
| E4 | ink measured on the full 1080 screenshots (pixel rows) | "Ink centring" below |
| E5 | Colt dry: `0 / 0` all red; after reload with no reserve `6 / 0` all white | `E5-*.png`, `log-E5-colt-empty.txt` |
| E6 | `tf_test_ammo 1 45acp 40` with the USP: icon unchanged, reserve 100; the pick-up history sits above the smaller panel | `E6-1080-pickup.jpg` (JPEG, 300x330 crop, x1) |
| E7 | no weapon after 4 `drop`: nothing drawn at the bottom right (health panel is not in this crop; unchanged from P12f) | `E7-1080-no-weapon.png`, `log-E6-E7-pickup-noweapon.txt` |
| E8 | dev-install `hud_45acp.spr` renamed away (restored afterwards): log `icon=none`, panel `{1816, 1040, 88, 24}` shows `12 / 60` only. The engine prints its own `Error: Could not load HUD sprite` line; no Host_Error, no crash | `E8-1080-usp-icon-missing.png`, `log-E8-icon-missing.txt` |
| E9 | listen server `+maxplayers 4`, client B connected (`players : 2 active`), `give m3` on both; both exit 0, no `Host_Error` or `Sys_Error` in either log. Release DLLs on both sides, 960x540 windows | `E9-mp-clientB-m3.png`, `log-E9-mp-*.txt` |
| E10 | release build SP at 1080, USP: panel with icon; `tf_hud_selftest` is `Unknown command`. `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights`: `logcheck: engine log OK (0 warnings)` | `E10-release-1080.png`, `log-E10-release.txt` |
| E11 | `hud_scale 2` at 1920x1080 (HUD space 960x540), M3: box `{855, 506, 97, 26}`, inside the screen, icon at 2x | `E11-1080-hudscale2-m3.png`, `log-E11-hudscale2.txt` |

Not run: a consecutive-frame comparison of the slash. Its position is integer layout and is pinned by `TestSlash` ("slash x does not depend on clip or reserve value"); the visible jitter was the aliasing.

## What the screenshots show
- **E2 USP:** panel 118x24, one row. A slim bullet with a small ".45" tag at the left (the .45 ACP icon), then `12 / 60`. The icon sits in the middle of the bar (not at the bottom), the slash is a smooth thin diagonal, no "AMMO" text, no weapon name or picture. White.
- **E2 Colt:** 106x29. One tall upright bullet at the left (.357), then `6 / 30`. Centred, white, no "AMMO".
- **E2 AWP:** 106x31. A long slanted rifle round with ".338" at its foot, then `10 / 30`. Centred, white.
- **E2 M3:** 106x30. A slanted shotgun shell (12 gauge), then `8 / 40`. Centred, white.
- **E3 720 and 1440 (M3):** the same shell icon and `8 / 40` at the smaller and larger scale; the box is about a third of the old panel, the icon is centred, no "AMMO" text.
- **E5 white (`6 / 0`):** Colt bullet, digits and slash all soft white. **E5 red (`0 / 0`):** the bullet, the digits and the slash are all red.
- **E6:** `12 / 100` with the .45 icon unchanged; four history entries (40 .45, 60 .45, 30 .338, 40 12-gauge) stacked above the small panel, not overlapping it.
- **E7:** only terrain at the bottom right: no panel, no icon.
- **E8:** the USP panel has only `12 / 60`, no icon, no "AMMO", box shrunk to 88 px wide.
- **E9 (client B):** the 12-gauge shell and `8 / 40` in the small panel (the netgraph text above is client B's own cfg).
- **E10 (release):** the USP panel as in E2.
- **E11 (`hud_scale 2`):** the shell icon and `8 / 40` at 2x, inside the box.

## Ink centring (E4, human requirement 3)
Ink rows measured in the `.spr` files with a small offline script (non-black pixels of the 24x24 cell; script git-ignored under `.tools/p12h/`): USP rows 8..22 (15 rows, centre 3.5 px below the cell centre: this was the "icon at the bottom"), Colt 1..21, AWP 1..23, M3 1..22. The `ammo` rects were trimmed to these rows. Measured on the full 1080 screenshots (strip rows from the logged box; ink threshold brightness > box + 45):

| Weapon | Strip rows (centre) | Icon ink rows (centre) | Digit ink rows (centre) | Ink vs strip |
|---|---|---|---|---|
| USP | 1040..1063 (1051.5) | 1044..1058 (1051.0) | 1044..1059 (1051.5) | 0.5 px |
| Colt | 1035..1063 (1049.0) | 1039..1059 (1049.0) | 1041..1056 (1048.5) | 0 px |
| AWP | 1033..1063 (1048.0) | 1037..1058 (1047.5) | 1040..1055 (1047.5) | 0.5 px |
| M3 | 1034..1063 (1048.5) | 1038..1059 (1048.5) | 1041..1056 (1048.5) | 0 px |

Before the trim the USP ink centre was 3.5 px below the strip centre.

## Panel sizes before and after (width x height; M3 8/40 of max 40 unless noted)

| Screen | P12f as merged (name + silhouette + "AMMO") | P12h first cut (strip + icon cell) | Now, M3 | Now, USP 12/60 of 100 |
|---|---|---|---|---|
| 1280x720 | 178x86 | 178x94 | 100x28 | 112x22 |
| 1920x1080 | 182x92 | 182x100 | 106x30 | 118x24 |
| 2560x1440 | 186x98 | 186x106 | 112x32 | 124x26 |

Heights follow the icon. At 1080: USP 24, Colt 29, AWP 31, M3 30 (720: 22/27/29/28; 1440: 26/31/33/32; Colt and AWP at 720 and 1440 come from the layout formula, not a live run). The HP row is 24 at 1080, so only the USP row equals it: the icon is not scaled (decision above), so the taller icons keep the row above 24. P12a's digits were 20x24 (five cells for a clip/reserve pair), so this panel is well below P12a's ammo box (not measured live).

## Slash (human requirement 1)
`slash-before-1080-m3-x8.png` (x8): the old slash is a bright 2 px staircase with four steps, heavier than the thin digits. `slash-after-1080-m3-x8.png` (x8): a straight, thin, anti-aliased diagonal with the stroke weight of the digits. The old slash's x did not move between values (reserve cells use the max, clip cells are at least 2); `TestSlash` pins this.
