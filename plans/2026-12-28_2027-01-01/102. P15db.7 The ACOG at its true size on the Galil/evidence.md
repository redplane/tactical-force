# Evidence - 102. P15db.7 The ACOG at its true size on the Galil (F83)

PrimeXT PR redplane/PrimeXT#512 (on `tf-base-508`). Test build (`TF_EXPECT_KIND=test`), scratch `TF_LOADOUT_DIR` under `.tools\p15db7`, `TF_NO_MOUSE=1`, 1600x900, own worktree `D:\big-projects\hl-p15db7` and its own `dist\x64`
(never the human's `dist\x64`). Raw PNGs, logs and the video are in the git-ignored `D:\big-projects\hl-p15db7\.tools\p15db7\`; small JPEG copies are in `evidence/` next to this file.
Designer models: `D:\big-projects\tactical-force\skins\build_galil\v_galil.mdl` and `p_galil.mdl` (bone `scope_mount` on the rail top, attachment 6), installed by the plain `call :skin galil` row (sha256 prefixes `8715d4b2` v_, `79c83b49` p_, equal to the skins files).

## Self-test (AC5, AC4)

`tf_attach_selftest`: **114 passed, 0 failed** (the existing checks unchanged; the new ones: `P15db.7 rows` and two `P15db.7 seat` checks). The seat lines (`top` = the gun's top under the ACOG footprint in the bone frame, against the row's z; unit = bone axes are unit and orthogonal):

```
weapon_mp5navy v_ top=0.000  p_ top=-0.008     weapon_mp7  v_ top=-0.000  p_ top=0.000 (after the fix below)
weapon_tmp     v_ top=0.006  p_ top=-0.003     weapon_galil v_ top=0.001  p_ top=0.006
weapon_m4a1    v_ top=0.001  p_ top=0.006      weapon_sg552 v_ top=-0.001 p_ top=-0.010     (all rows 0.000, all unit=1)
```

The first run of the new test found the **p_ MP7's bone 0.43 u above its rail** (`top=-0.430`): that bone is inserted by `scripts\assets\p15db4_mount_bones.py` (not the designer's), so the script's `MP7_BONE` y went 2.0 -> 1.57 and the model was rebuilt from its pinned original (`p_mp5.mdl`, sha256 `abbc962d...` unchanged); after it every model is within 0.01 u. The Galil's data row `mounts.scope.view.origin` went [0, 0, -1.5] -> [0, 0, 0]; no nudge was needed on any gun (rows all zero).
Unit bone axes on all twelve models: no scale anywhere (AC4).

## Screenshots (AC1, AC3, AC7), compared beside the M4A1, SG 552 and MP7 (order in each sheet: Galil, M4A1, SG 552, MP7)

Judged by eye against the approved preview `build_galil\renders\p15db7_preview\p15db7_v_compare.png`: the Galil's ACOG sits on the rail with its clamp down and its whole body visible, like the other guns.
- First person idle: `evidence/fp-idle-galil-m4a1-sg552-mp7.jpg`, close crops `fp-idle-crop-galil-vs-m4a1.jpg`, `fp-idle-crop-sg552-vs-mp7.jpg` (brightened; this run had rain and night weather).
- First person mid-reload: `evidence/fp-reload-galil-m4a1-sg552-mp7.jpg` (the ACOG whole on the rail during the reload animation).
- Third person in hand, right side and behind-right (a second client looking at the host's ACOG holder, `tf_test_attach 1 look 2 ...`): `tp-hand-right-...jpg`, `tp-hand-behind-right-...jpg` (zoomed crops; the MP7 frames are blocked by the player's own arm in this camera, so the MP7 has its own sheet).
- p_ MP7 re-check: `tp-mp7-hand-four-yaws.jpg` (the third picture shows the ACOG seated on the MP7 rail).
- On the back (Galil, M4A1, SG 552, MP7 each with right side and behind-right views): `tp-back-...jpg`. On the floor (the gun lies on its side with its ACOG): `tp-floor-...jpg`. The Galil on the back and in hand also appears in the video.
- The other five guns look as before (their bones and rows are unchanged; the seat numbers above are the same as the design's table).
Limit: the floor shots are small (a box cannot be approached closer than about 55 u without the host picking the gun up); the numbers above carry the seat.

## Zoom (AC6)

`evidence/sp-galil-acog-idle-and-zoom.jpg` (single-player, `de_dust2_cz`: the Galil ACOG at idle, then the right button: the AUG-style overlay) and `evidence/mp-galil-acog-zoom.jpg` (listen server, same overlay, also in the video). Zoom out on reload is unchanged code.

## Smoke (AC8)

Real build (`scripts\build-game.bat x64`, 1314 steps, clean) then `scripts\smoke-map.bat de_dust2_cz 45`: `logcheck: engine log OK (0 warnings)`.

## Video for the phone

`D:\big-projects\hl-p15db7\.tools\p15db7\video\p15db7-galil-acog.mp4` (never committed; 30.7 s, 1280x720, 1.9 MB, no sound, made with `scripts\make-clip.py` from per-frame engine screenshots at `sys_timescale 0.15` because the desktop of this machine cannot be captured): first person with the ACOG Galil (draw, shots, reload, zoom in and out), then a second client's view of the Galil in hand (right side, behind-right) and on the back. Frames: `evidence/video-frames.jpg`.
The clip is two runs spliced at 0:12 (the first-person part was recorded without the second client because the server kicked it for "speed hacks" under the slowed clock; `sv_speedhack_kick 0` fixed the third-person run).

## Files of the change

`scripts\import-dev-assets.bat` (the two Galil `TF_REBUILT_DIR` rows removed), `scripts\assets\p15db4_mount_bones.py` (Galil part removed, MP7 bone 0.43 u lower), `content\tactical-force\data\weapons\weapon_galil.json` (view row zero), fork: `client\tf_weapon_attach_selftest.cpp`, `TACTICAL_FORCE.md`. No FGD change (no new weapon).
