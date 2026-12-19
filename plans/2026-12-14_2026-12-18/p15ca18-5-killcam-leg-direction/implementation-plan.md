# P15ca.18.5: Killcam: the legs walk where the player moves: implementation plan

Status: PLAN, waiting for the human's approval. No code written yet. Design: `architecture-design.md` (approved 2026-12-20, "Start").

## Branch / PR plan
- PrimeXT fork (`game/primext`): branch `tf/p15ca18-5-killcam-leg-direction` from tag `tf-base-294`; PR into the fork's `master`, merge, tag `tf-base-295`.
- hl: branch `features/p15ca18-5-killcam-leg-direction` (worktree `.claude/worktrees/p15ca18-5-killcam-leg-direction`, from origin/main b4b675b); PR into `main` with the `game/primext` gitlink bump to `tf-base-295`, this task folder (`description.txt`, `architecture-design.md`, this plan with the outcome, `evidence/legdir.py`, `evidence/killcam-legs.log`, new evidence notes). Not stacked (18.2 to 18.4 and P15ca.19 are merged). No backport trailer needed.
- Setup: `git submodule update --init --recursive game/primext engine/xash3d-fwgs`; `scripts\build-engine.bat x64`; `scripts\build-game.bat x64 test`; `scripts\import-dev-assets.bat x64` (exit 7 for missing sources is expected).
- `game_shared/tf_version.h`: unchanged (human did not ask; the open question stays "unchanged").

## Changes (all paths under `game/primext/`)
1. `game_shared/tf_killcam.h`
   - `Sample`: add `float bodyYaw; unsigned char blending[2]; unsigned char controller[4]; float animTime;` (view `pitch` / `yaw` unchanged; `animTime` not on the wire).
   - `constexpr float kBodyYawSnapDeg = 90.0f;`, `float LerpBodyYaw( float a, float b, float f );`, `struct BodyPose { float yaw; unsigned char blending[2]; unsigned char controller[4]; };`, `BodyPose PuppetBodyPose( const Sample &s, bool viewYawCompat );`.
2. `game_shared/tf_killcam.cpp`
   - Wire: `kSampleBytes` 36 -> 44; append `bodyYaw` (`QAng`, 2 bytes), `blending` (2), `controller` (4) after `gaitframe` in `EncodeTrackChunk` / `DecodeTrackChunk`; update the layout comment. Decoder sets `animTime = time`.
   - `LerpBodyYaw`: `WrapDeg( a + WrapDeg( b - a ) * f )`; returns `a` when `fabsf( WrapDeg( b - a )) > kBodyYawSnapDeg`.
   - `SampleAt`: `bodyYaw` via `LerpBodyYaw`; blending / controller linear and rounded (0..255) only when no snap happened, else from `a`; `animTime = a.time` between samples, the sample's own time at an exact sample time and at the last sample / fallback.
   - `PuppetBodyPose`: compat false -> `bodyYaw` and recorded bytes; true -> view `yaw`, blending and controller 127.
3. `server/tf_killcam_server.cpp`: `Record` stores `pev->angles.y`, `pev->blending`, `pev->controller`.
4. `client/tf_killcam_client.cpp` (`CreateEntities`)
   - `const BodyPose bp = PuppetBodyPose( s, ViewYawCompat() );`; `e->angles = e->curstate.angles = Vector( 0, bp.yaw, 0 )`; `curstate.blending[i] = latched.prevblending[i] = bp.blending[i]`, same for `controller` / `prevcontroller`; `latched.prevangles` = the new angles.
   - Part B: `curstate.animtime = now - ( t - s.animTime )`.
   - Test build only (`#ifdef TF_DEV_TESTS`): cvar `tf_dev_killcam_viewyaw` (0 off, 1 old pose for the whole replay, 2 old pose from 2.5 s in); `ViewYawCompat()` reads it, the real build returns false.
5. `client/tf_killcam_selftest.cpp`: new `TestBodyPose()` called from the existing runner (no existing case touched).
6. `TACTICAL_FORCE.md` killcam section: puppet uses the recorded body yaw, blending and controllers, not the view yaw; animation clock; test cvar.

No FGD, loadout, weapon data, README, env var, DB or version change. No new weapon.

## Test cases (self-test `tf_killcam_selftest`, new `TestBodyPose`; all in test build)
- Wire: `bodyYaw` -179.5, 0, 90.25, 179.5 round-trip (within 0.01 deg); `blending` {0,255} and `controller` {0,64,128,255} exact; view `yaw` / `pitch` round-trip independently of `bodyYaw` (view and body differ by 90); a chunk truncated by one byte is rejected; a 48-byte buffer fits exactly one sample, a 47-byte buffer none (`EncodeTrackChunk` returns 0).
- `LerpBodyYaw`: 10 -> 50 at 0.25 = 20; wrap 170 -> -170 at 0.5 = +-180; step of exactly 90 interpolates; 90.5 snaps to `a` at f 0.1, 0.5, 0.99; 180 flip snaps.
- `SampleAt`: body yaw interpolated; at a flip `bodyYaw`, blending and controller come from the earlier sample; no flip: blending 100 -> 200 at 0.5 = 150, controller 0 -> 255 at 0.5 rounding pinned; view yaw interpolation unchanged when the body yaw flips; `animTime` = earlier sample's time between samples, own time at an exact sample time and at the last sample.
- `PuppetBodyPose`: compat false -> body yaw and recorded bytes (view yaw 0, body yaw 90, blending[1] 30 -> yaw 90, blending[1] 30); compat true -> view yaw and 127s.
- Branch coverage: snap / no snap, wrap / no wrap, compat on / off, decoder accept / reject all hit; target 100 % of the new functions, at least 80 % overall.
- Run: `tf_killcam_selftest` from the test build (existing `TestWire` / `TestSampleAt` must still pass with 44-byte samples).

## Existing tests touched
None. (Existing `TestWire` / `TestSampleAt` keep their assertions; `MakeSample` unchanged, new cases build samples locally.)

## Evidence runs (agent worktree dist, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`)
Copy `kclegs.cfg` / `kclegs7.cfg` from the investigation worktree's `dist\x64\tactical-force\`; `de_dust2_cz`, `tf_mode tdm`, 3 bots, `tf_anim_debug 2`.
1. Strafing, killer's view and side camera, `tf_dev_killcam_viewyaw 2` (A/B in one replay) and 0: `legdir.py` fixed part median < 20 deg and < 15 % frames > 60 deg; old part still about 85 deg.
2. Running straight (run2 script): median < 20 deg.
3. Backpedalling: no hip step that is not a single-frame 180 flip.
4. Final killcam (`finalhost`, `maxplayers 6`, 4 bots, default mode): every bot puppet in view meets the same thresholds.
5. Upper body (part B): `upper=` frame in `TFANIMDBG` changes on every render frame while a sequence plays.
6. Contact sheets / WebP reviewed by eye (killer's and side view; standing, running, strafing, crouched) before relaying.
7. Real build (`scripts\build-game.bat x64`): `scripts\smoke-map.bat de_dust2_cz 40` logcheck OK; listen server `+maxplayers 4` with bots 40 s, no Host_Error / Sys_Error; single-player smoke run unchanged (killcam is MP only, `SkipWhy::SinglePlayer`; self-test runs in either).

## Database impact
None. New environment variables: none.

## Risks / notes
- Sample 36 -> 44 bytes: a 5 s window of 6 players needs about 1300 more bytes (22 samples per chunk instead of 27), streamed 2 chunks per frame as today.
- Remote clients of an older build would mis-decode (same as 18.2); unchanged version per default.

## Outcome (2026-12-20)
Implemented as planned; PrimeXT PR and tag tf-base-295 in the PrimeXT PR; self-test `tf_killcam_selftest` 221 passed, 0 failed (new `TestBodyPose` included, no existing test touched). Evidence numbers: `evidence/legdir-results.txt` (fixed part vs old pose inside one replay; killer's view medians 8 / 5 / 4 deg versus 81-85 deg old; side view 6 deg / 14 % versus 87 deg / 97 %; run6a showed 23 % > 60 deg once because of the one strafe reversal, runs 6b and 6c 0 % and 4 %). Final killcam bot puppets 3-7 deg medians. Real build: smoke-map de_dust2_cz 40 logcheck OK, listen server with bots 40 s clean. Single-player map smoke not run separately (no SP map installed in the dev install; the killcam is MP only and the SP code path is untouched). The straight-run case (run2) could not be measured (the staged host ran into a wall).
