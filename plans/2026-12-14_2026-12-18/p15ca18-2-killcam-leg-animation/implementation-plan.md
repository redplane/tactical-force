# P15ca.18.2: implementation plan (pre-approved by the human)

## Root cause (confirmed by reading the code)
PrimeXT drives the legs from the server gait frame `pev->fuser1` (`server/animating.cpp` CalcGaitFrame, networked as `state->fuser1`, read in `StudioEstimateGaitFrame`). The killcam recorded the gait sequence but not that frame, and the puppet never set `curstate.fuser1`, so every puppet kept a stale gait frame: frozen legs.
Found on the way: the track format stored `frame` (0..255 studio frame) as signed 8.8, which clamps at 127.99: a death sequence or a late shoot/reload frame was cut at 128.

## Changes (PrimeXT branch `tf/p15ca18-2-killcam-leg-animation` from `tf-base-290`, tag `tf-base-291`)
- `game_shared/tf_killcam.{h,cpp}`: `Sample::gaitFrame`; wire sample 34 -> 36 bytes (`kSampleBytes`; chunk fit is computed from it); `frame` and `gaitFrame` use an unsigned 10.6 field (0..1023.98); `SampleAt(..., gaitFrames)` interpolates the gait frame between two samples with the same gait sequence, through the loop wrap when the cycle length is known (`LerpGaitFrame`).
- `server/tf_killcam_server.cpp`: `Record` stores `pev->fuser1`.
- `client/tf_killcam_client.cpp`: the puppet gets `curstate.fuser1`; the cycle length is the gait sequence's numframes from the model.
- `client/tf_killcam_selftest.cpp` (test build): round trip of the gait frame and of a frame above 128, `SampleAt` gait cases (linear, wrap before/after the wrap point, unknown length, small step back, differing sequences), `LerpGaitFrame`.
hl: branch `features/p15ca18-2-killcam-leg-animation`: gitlink bump and this folder. No FGD, loadout, data file, README, env var or DB change.

## Tests
x64 test build self-tests (`tf_killcam_selftest`), real build smoke run, test-build evidence run of a killcam with running bots (WebP + contact sheet before/after).

## Evidence (test build, de_dust2_cz, 3 bots, the human runs forward and is killed)
- Self-test `tf_killcam_selftest`: 112 passed, 0 failed (gait frame and a frame above 128 round-trip; `SampleAt` gait cases).
- A/B inside one replay with the test cvar `tf_dev_killcam_nogait 2` (the old behaviour from 2.5 s into the replay): the legs cycle in the first half, then hold one pose while the body slides. WebP `.tools/killcam_leg_animation.webp` (git-ignored), contact sheet reviewed by eye.
- Real-build smoke run (`scripts\smoke-map.bat de_dust2_cz`): logcheck OK.
- Upper body: the shoot / death sequences play from the recorded `frame` + `framerate` + `animtime`; the only defect found was the 8.8 clamp at 128 (fixed). The local victim is puppeted like any bot (same path).
