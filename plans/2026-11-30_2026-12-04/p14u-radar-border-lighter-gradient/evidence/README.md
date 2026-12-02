# P14u evidence: radar ring 200 -> 128 grey, 45 % opaque, 3 px (human changed the width, see the change note)

All runs: map `de_dust2_cz`, `scripts\run.bat x64` of the worktree `D:\big-projects\hl-p14t` (its own `dist\x64`; the user's `dist\x64` and
game never touched), 1600x900 by default, `TF_WINDOW_SIZE` for 1280x720 / 1920x1080. "Before" = the test build of fork tag `tf-base-103`
(P14t) run from the same worktree before the change, same cfg and camera. "After" = this task (test build; the real build in E6).
The listen-server second client was started directly (`xash3d.exe`) because `run.bat` always adds `-log`.

| File | What | Criterion |
| --- | --- | --- |
| `selftests-and-style-log.txt` | `tf_minimap_selftest` 91 -> 100 passed, `tf_hud_selftest` 151 -> 155 passed, 0 failed; the `TFMINIMAP style ... border=3 ... grey=200..128 alpha=45` line; `tf_dev_radar_grey` bad-input cases ("abc", "200", "300 -5 999", "10 20", empty): ignored or clamped, no crash | AC 7, 8 |
| `E2a` to `E2d`, `E2e`, `E2f` | before vs after, rotating / north-up, dark and bright (sand) backgrounds, plus two more backdrops | AC 1, 2, 4, 6, 9 |
| `E2g` | radar and the HP/Ammo panel in the same frame, before vs after: panels identical | AC 5, 9 |
| `E3-edge-crops-6x`, `E3b-edge-skirt-vs-no-skirt` | 6x crops of the ring edges; the first build showed stair-steps on the opaque disc's edge once the P14s overlap was gone, so the 1 px background-colour anti-aliasing skirt (design 4.4 fallback) was added: it is in the final build | AC 3, 4 |
| `E4-live-tuning-sheet`, `E4b-live-tuning-sheet` | `tf_dev_radar_grey` / `tf_dev_radar_border`: default 3 px 45 %, 60 %, 2 px, 4 px, 6 px (the mock-up's width), 6 px solid | AC 7 |
| `E5-after-1280x720`, `E5-after-1920x1080` | after at 2 px and 4 px | AC 1, 3 |
| `E6-real-build`, `E6b-real-build`, `smoke-real-build-and-listen-server.txt` | real build: ring identical, `tf_dev_radar_*` and `tf_minimap_selftest` unknown; single-player and a listen server with a second client (2 players active), test and real builds, 0 `Host_Error` / `Sys_Error` | AC 7, 9 |
| `E7a`, `E7b` | the chosen mock-up's last column ("200->128, 45%, -25%") next to the after crops (the dark-room scene is the same map spot): same grey ramp and see-through look; E7b shows our 6 px (the mock-up's width) and the 3 px default | AC 1, 2 |
| `ring-pixel-numbers.txt` | ring pixels: 100 % gives grey 198 at the ring top (ramp 200), 45 % gives 98 = 0.45 * 200 + 0.55 * background | AC 1, 2 |

## What was found and fixed while testing

The first build drew the ring with the 45 % in the texture alpha as designed, and it was invisible. Cause: the TriAPI never touches
`GL_ALPHA_TEST`; the 2D setup enables it and the last masked studio texture (the view model) leaves `glAlphaFunc( GL_GREATER, 0.5 )`, so
any texture alpha under 50 % is thrown away (measured: ring invisible at 20/40/45 %, correct from 50 %). Fix (client only, no engine
change): `Tri_AlphaTest()` draws a one-pixel HUD sprite far off screen through `SPR_DrawAdditive` (the engine's `GL_SetRenderMode( kRenderTransAdd )`
turns the alpha test off) before the ring and through `SPR_Draw` after it (turns it on again), so the rest of the radar keeps the state it had.
After the fix the ring alpha is continuous (20, 40, 45, 50, 60, 75, 100 % measured). This is a finding beyond the design (design section 2.1
assumed the texture alpha always reaches the blend).

## Judgement against the mock-up (by eye, side by side)

Grey ramp and see-through opacity match the chosen column; the ring is now about 3 px (the human's later decision) instead of the mock-up's
6 px, so it reads as a thin, light, silvery rim. On bright sand the 3 px 45 % ring is weak (the edge case in the description); no outline added.
Layout: the inner edge is fixed, so the centre sits 2 px nearer the corner than in the mock-up at 6 px (at 3 px: 1.5 px nearer than P14s' 8 px layout).
