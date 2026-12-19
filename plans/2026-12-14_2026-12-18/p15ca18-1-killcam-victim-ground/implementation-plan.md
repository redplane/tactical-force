# P15ca.18.1: implementation plan (pre-approved by the human)

PrimeXT branch `tf/p15ca18-1-killcam-victim-ground` from `tf-base-289`, tag `tf-base-290`:
- `client/render/gl_studio_draw.cpp`: `disable_smooth = true` while a killcam plays; test-build `TFKCGROUND` lines.
- `client/tf_killcam_client.{h,cpp}`: test-build `DebugSmooth`, `DebugSampleZ`, cvars `tf_dev_killcam_smooth`, `_side`, `_target`.
- `server/tf_killcam_server.cpp`: test-build `TFKCREC` line for a dead player (recorded z, hull floor, flags).
hl: branch `features/p15ca18-1-killcam-victim-ground`: gitlink bump and this folder. No FGD, loadout, data file, README, env var or DB change.

## Findings (measured, see the PR)
- Server samples are right: a dead or crouched victim records origin = hull centre; stationary standing and dying bodies are drawn with the lowest bone on the floor (-79.4 .. -80.6 vs floor -80).
- A victim that dies crouched pops up (death velocity) for a moment before settling: drawn faithfully, not sunk.
- The stair smoothing pulled puppets with a walking live state to a stale z: fixed.
