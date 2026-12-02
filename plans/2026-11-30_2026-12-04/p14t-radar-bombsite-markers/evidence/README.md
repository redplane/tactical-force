# P14t evidence: radar bomb-site letter centred in its circle

All runs: map `de_dust2_cz`, launched through `scripts\run.bat x64` of the worktree `D:\big-projects\hl-p14t` (its own `dist\x64`;
the user's `dist\x64` and game were never touched), 1600x900 by default, `TF_WINDOW_SIZE=1280x720` / `1920x1080` for E4c / E4d.
"Before" = the test build of fork tag `tf-base-102`, run through the `run.bat` copy in `.tools\before` with the same cfg and camera.
"After" = this task. The listen-server second client was started directly (`xash3d.exe` without `-log`) because `run.bat` always adds
`-log`, and two instances would write the same `engine.log`; the host went through `run.bat`.

Letter offsets were measured on the screenshots by a script (`.tools\measure.py`, not committed): the ring centre is fitted to the
yellow ring (sub-pixel), the letter ink box is every pixel inside the dark fill at least as bright as the font ink threshold. The
ink box sizes match the font (A 9x11, B 7x11 texels).

| File | What | Criterion |
| --- | --- | --- |
| `selftests-and-font-log.txt` | `tf_minimap_selftest` 59 passed before, 91 passed, 0 failed after (32 new checks); `tf_hud_selftest` 151 passed, 0 failed; the `TFMINIMAP badge font` line (`creditsfont_cp1251.fnt matched 1`); in the real build `Unknown command: tf_minimap_selftest` | AC 3, 6 |
| `E2a`, `E2b` | rotating / north-up, player on another level (> 96 units): before vs after. Letters centred; the white height arrow is still right of both badges in the same place | AC 1, 4 |
| `E3a` | rotating, player on the sites' level: before vs after (B keeps its arrow, A has none, both as before) | AC 1, 4, 5 |
| `E3b`, `E3c` | sites pinned to the rim, rotating / north-up | AC 1 |
| `E3d`, `E3e` | clear view, A and B not overlapped by the player arrow, rotating / north-up | AC 1 |
| `E4a`, `E4b` | 8x crops of A and B at 1600x900 with the measured offset (magenta cross = ring centre, cyan box = letter ink) | AC 1 (D4) |
| `E4c`, `E4d` | the same at 1280x720 and 1920x1080 | AC 1 (D4) |
| `measurements-letter-offsets.txt` | every measured badge (51 badge measurements, three resolutions: all 26 after = dx 0.00, dy 0.00; the 25 before up to dx -1.50, dy -1.50) | AC 1 |
| `E5a` to `E5c` | real build: letters centred, arrows on the other level (also the orange enemy keeps its arrow); real-build measurements are 0.00 / 0.00 on all 10 badges | AC 4, 5, 6 |
| `smoke-listen-server.txt` | real and test build: single player and a listen server (`+maxplayers 4`) with a second client (2 players active), 0 `Host_Error` / `Sys_Error` (also 0 in the single-player logs) | AC 7 |

Not exercised live: the "font cannot be read" fallback (the stock install always matches); it is covered by the `CentreGlyph` fallback
unit check and the `ParseQFont` / `MatchesEngine` failure checks. `info_tf_objective` badges (D5): `de_dust2_cz` has bomb sites only; the
code path is the same for every label, and the unit checks use arbitrary letters.
