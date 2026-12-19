# P15ca.18.1: killcam body on the floor: architecture design (short)

Client only (PrimeXT `client/render/gl_studio_draw.cpp`, `client/tf_killcam_client.*`), no wire or server behaviour change (test-build logging only).

## Cause
A killcam puppet is the real player entity of the slot with its origin set from the recording. The renderer then runs the stair smoothing of `CStudioModelRenderer::StudioSetUpTransform` on it, driven by the entity's LIVE `curstate` (walking, on the ground) and by the model instance's stale `lerp.stairoldz` (the local player's body is never drawn in the first person view, so his instance holds the z of an older draw). `CalcStairSmoothValue` then clamps the drawn z to the stale value within one step (18 u) of the recorded z: measured in a final killcam, recorded z -25.8, drawn z -43.4 (17.6 u below the recorded origin: the body is sunk to the knees), rising back slowly (-43 -> -27) during the replay. A dead local victim (live state TOSS) is not smoothed.

## Fix
While `tf_killcam_client::Active()` the stair smoothing is off (`disable_smooth = true` in `StudioSetUpTransform`): every puppet is drawn exactly at its recorded origin. Test build only: `tf_dev_killcam_smooth 1` brings the old behaviour back (before / after), `tf_dev_killcam_side` and `tf_dev_killcam_target` give a side camera, `TFKCGROUND` client lines and `TFKCREC` server lines print the recorded z, the drawn z, the lowest bone and the floor under the hull.

## Tests
Measured: per drawn puppet frame (`TFKCGROUND stair`) the z in and out of the smoothing; before the fix some frames differ, after the fix none (0 of 110). `tf_killcam_selftest` 103 of 103. Real-build smoke. SP/MP: the killcam is multiplayer only.
