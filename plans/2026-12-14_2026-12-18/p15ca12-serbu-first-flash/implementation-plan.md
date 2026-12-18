# P15ca.12 result (developer, 2026-12-18)

Fork PR redplane/PrimeXT#282, tag `tf-base-282`.

Cause (from `TFMUZZLEPASS` / `TFMUZZLESPAWN` logs): not the event timing (the sprite at the frame of the shot was at the barrel end: view-relative tip up -9.4) and not the sprite size. The P15ca.11 tip was re-picked every frame as the vertices within 0.6 u of the farthest depth along the view; in frame 2 of the Serbu `shoot` the barrel retracts and tilts, the pump/hand area becomes the farthest point and the tip jumped 12 u down (up -7.6 -> -19.8) to the hand. Excluding the hands bodypart did not change it.

Fix: the muzzle is followed as the same vertices, picked at the frame of the shot and kept until the flash ends (`m_tipVerts`). Tip then moves smoothly (-9.4, -7.6, -5.9, -7.6).

Evidence (`evidence/`): `serbu-flash-3-shots-f1-f6.jpg` (3 shots x 6 frames), `fp-flash-frames-beretta-glock-m3-ak47-xm1014.jpg`, logs. Judged: Serbu flash frames f1 and f2 of all three shots are on the muzzle (centred around the barrel end, slightly high); f3 to f6 show only smoke (and debug markers, which lag a frame by design), no flash sprite exists in those frames (life about 3 frames). M3 and XM1014 first frames were already on the muzzle; Beretta, Glock 18, M3, AK-47 frames look as in P15ca.11.
