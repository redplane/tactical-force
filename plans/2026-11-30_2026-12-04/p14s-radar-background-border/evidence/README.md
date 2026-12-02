# P14s evidence (radar opaque background, grey-gradient border, no rim ticks)

Map `de_dust2_cz`, 1600x900 unless stated, crops are the top-left 280x280 px (1x). BEFORE = `tf-base-101` test build, AFTER = P14s.
Full screenshots are kept git-ignored in `.tools/p14s/raw/` of the worktree. All comparisons were checked side by side before being listed.

| File | Shows | Acceptance criterion |
| --- | --- | --- |
| `E1-selftests.txt` | `tf_minimap_selftest` 59/0, `tf_hud_selftest` 151/0, the new P14s checks, 0 FAIL | 7 |
| `E2a/E2b` | rotating / north-up over sand, before vs after: opaque disc, one thick grey ring, no ticks | 1, 2, 4, 5 |
| `E3a/E3b` | the same over a dark background (dim spawn room) | 1, 8 |
| `E4a/E4b` | the same over a bright background (sky) | 1, 8 |
| `E5a/E5b` | radar showing void / outside the map over sky; `E5b` with `tf_minimap_alpha 0.2` (still opaque) | 1, 8 |
| `E6-gradient-ring-vs-hp-panel.png` | the radar and the HP/Ammo panel in one frame: ring grey 94 (top) to 32 (bottom, exact 96/32 at the ring's extreme rows), panel 63 to 30 at 60 % alpha over the dark room; pixel values listed | 3, 8 |
| `E7-1280x720-after.png`, `E7-1920x1080-after.png`, `E7-style-log-lines.txt` | border 7 px / 8 px / 10 px, from the `TFMINIMAP style` lines | 2 |
| `E8-dev-cvars-...png` | `tf_dev_radar_border 16` and `tf_dev_radar_bg "70 20 20"` change the ring and background live (test build) | 6 |
| `E9a-real-build-1600x900.png`, `E9b-real-build-void-edge.png`, `E9-real-build-dev-commands-unknown.txt` | real build: rotating, north-up, alpha 0.2, sky, the map edge; `tf_dev_radar_*` and both self-tests are unknown commands | 6, 8 |
| `E10-listen-server-two-clients.png`, `E10-smoke-logs.txt` | listen server `+maxplayers 4` with a second client (800x450 window) in both builds, single-player runs: 0 Host_Error / Sys_Error | 8 |

Notes: the panel is drawn at 60 % alpha (`kBoxAlpha`), so its on-screen grey is `0.6 * gradient + 0.4 * background`; the radar ring is opaque
and shows the gradient values directly (D3). The ring starts 1 px inside the map disc and grows outward by the border width; the 16 px margin is kept.
