# P15ca.18.5: Killcam: the legs walk where the player moves: architecture design

## Task
- Folder: `p15ca18-5-killcam-leg-direction` (P15ca.18.5). Human report 2026-12-19: "In the kill cam, I don't see the legs moving; it looks like the player is floating."
- Depends on: P15ca.18.4 (`p15ca18-4-killcam-leaks`, tf-base-293) <- P15ca.18.3 <- P15ca.18.2 (`p15ca18-2-killcam-leg-animation`, the recorded gait frame) <- P15ca.18.1 <- P15ca.18 <- P15ca.14.
- Status: **approved by the human 2026-12-20 ("Start")**; work in worktree `.claude/worktrees/p15ca18-5-killcam-leg-direction`. No existing test changes.

## Goal
Every killcam puppet is turned and twisted exactly as the live game showed that player: hips and legs along his movement, upper body twisted back to his aim, not the whole body turned to where he looked.

## Root cause (verified in code and in test-build runs)

### What P15ca.18.2 fixed still works; P15ca.18.3 / 18.4 did not regress it
- `git diff tf-base-291..tf-base-293` (18.3 + 18.4) does not touch `tf_killcam::Sample`, `Record`, `EncodeTrackChunk` / `DecodeTrackChunk`, `SampleAt`, `LerpGaitFrame` or the puppet pose in `tf_killcam_client::CreateEntities` (that function only gained the `PoseBrushEntities( t )` call; the client's `tf_killcam_ready` now goes through `pfnServerCmd`). The recorded `gaitSequence`, `gaitFrame` (`pev->fuser1`), `frame`, `framerate` all still reach the puppet.
- Measured (test build, `tf_anim_debug 2`, the drawn gait frame of the victim's puppet): running forward, `gait=run`, the drawn gait frame advances about 35 frames/s at about 142 u/s and the leg bones move 1 to 2.7 u per drawn frame (`evidence/killcam-legs.log`, run2). The legs do cycle.

### The defect: the puppet's body is turned to the VIEW yaw
- Server, live game: `CBaseAnimating::StudioGaitFrameAdvance` (`server/animating.cpp`, called from `CBasePlayer::PostThink`) turns the body to the movement: `pev->angles[YAW] = m_flGaitYaw` (the velocity direction; flipped 180 degrees with the gait run backwards when the view is more than 120 degrees from it), twists the upper body back to the view with `pev->blending[1] = tf_player_anim::TorsoYawBlend( flYaw )` and `pev->controller[0..3]` (the classic torso adjust), and aims up / down with `SetBlending( 0, pev->angles[PITCH] * 3 )`. `AddToFullPack` (`server/client.cpp`) sends `angles`, `blending[2]` and `controller[4]`, so a live client draws the legs along the movement and the torso towards the aim.
- Killcam recording: `tf_killcam_server::Record` (`server/tf_killcam_server.cpp`) stores `s.yaw = pev->v_angle.y` (the view yaw) and `s.pitch = pev->v_angle.x`; it stores neither `pev->angles.y` nor `blending` nor `controller`.
- Killcam replay: `tf_killcam_client::CreateEntities` (`client/tf_killcam_client.cpp`) sets `e->angles = ( s.pitch / -3, s.yaw, 0 )`, i.e. the whole body (hips included) faces the view yaw, and leaves `curstate.blending`, `curstate.controller`, `latched.prevblending`, `latched.prevcontroller` at whatever the hidden live entity last had. The renderer (`StudioInterpolatePoseParams`, `StudioInterpolateControllers`) blends `curstate` and `latched.prev*` with `dadt`, which is 0 for a puppet (`animtime = now`), so the aim and torso twist come entirely from the stale `latched.prevblending`.
- Effect: when the player moves straight ahead, view yaw = movement yaw and the replay looks right. When he strafes or moves diagonally while facing his enemy (every firefight; the victim faces his killer, and the killer's eyes are the camera), the puppet's legs run towards the camera while the body slides sideways: from the killer's view the stride is foreshortened to nothing, the player floats across the screen.
- Measured with `evidence/legdir.py` (angle between the movement and the left-foot swing, 0 = legs stride along the movement, 90 = across it), test build, de_dust2_cz, tdm, 3 bots:

| case | frames | median | share > 60 deg |
|---|---|---|---|
| live game, a remote bot (drawn from the server's `pev->angles`) | 53 / 67 | 8 / 10 deg | 6 / 9 % |
| killcam puppet, running straight at the killer (run2) | 39 | 6 deg | 18 % |
| killcam puppet, strafing left / right facing the killer (run6, killer's view) | 63 | **85 deg** | **87 %** |
| same, side camera `tf_dev_killcam_side -160` (run7) | 57 | **85 deg** | **96 %** |

- Screenshots (git-ignored, in the investigation worktree `.claude/worktrees/agent-a420686c0536817b9/.tools/`): `kc-sheet-strafe.png` (run6, killer's view: the victim faces the camera, slides sideways, legs striding at the camera), `kc-sheet-strafe-side.png` (run7, side view: a full running stride in profile while the body moves towards / away from the camera, a treadmill), `kc-sheet-run-forward.png` (run2, side view: running straight, legs correct). Raw frames: `.tools/kc-run2/`, `.tools/kc-run6/`, `.tools/kc-run7/`; logs `.tools/run2-engine.log`, `.tools/run6-engine.log`, `.tools/run7-engine.log`.
- Real build: the human's dist (built 2026-12-19 19:32 from tf-base-293) runs the same code (the puppet pose has no `TF_DEV_TESTS` branch but the A/B cvar of 18.2); a real-build run in the investigation worktree played killcams normally (`.tools/kc-run5-real/`), the pose code path is the same.

### Side finding (included as part B)
`SampleAt` returns `out.time = t`, so the puppet's `animtime = now - ( t - s.time ) = now`: the renderer never advances `frame` between samples, the upper body (aim, shoot, reload, death sequences) steps at 30 Hz (measured: the drawn upper-body frame holds 2 to 3 render frames at 60 fps, run6). Fix: keep the earlier sample's time for the animation clock.

## Design

### Part A: record and replay the body pose the live game sent
1. **`tf_killcam::Sample`** (`game_shared/tf_killcam.h`) gains, beside the unchanged view `pitch` / `yaw`:
   - `float bodyYaw;` the yaw the server sends for the body (`pev->angles.y`: the gait yaw), degrees;
   - `unsigned char blending[2];` (`pev->blending`: 0 = aim pitch, 1 = torso yaw);
   - `unsigned char controller[4];` (`pev->controller`).
   The view `pitch` / `yaw` keep feeding the killer's camera (`CalcRefdef`), the side camera, the marker and the shot effects.
2. **Record** (`server/tf_killcam_server.cpp`): `s.bodyYaw = p->pev->angles.y; blending / controller copied`. `Record` runs from `tf_killcam_server::Frame` in `StartFrame`, after the clients' user commands and after `tf_bot_manager::Frame` ran the bots' moves, so `pev->angles.y` is the gait yaw that `PostThink` left and `AddToFullPack` sends that frame (no recomputation on the client, no second copy of the gait rules).
3. **Wire** (`game_shared/tf_killcam.cpp`): the track sample grows from 36 to 44 bytes: `bodyYaw` as `QAng` (2), `blending` (2 x 1), `controller` (4 x 1), appended after `gaitframe`; `kSampleBytes` 44 and the layout comment updated; the chunk fit is already computed from `kSampleBytes` (22 samples per 1000-byte chunk instead of 27; a 5 s window of 6 players is about 1300 more bytes, streamed 2 chunks per frame as today).
4. **Sampling** (`game_shared/tf_killcam.cpp`), new pure function and rule:
   - `float LerpBodyYaw( float a, float b, float f );` returns `WrapDeg( a + WrapDeg( b - a ) * f )`, except when `fabsf( WrapDeg( b - a )) > kBodyYawSnapDeg` (90): then `a` (the server's 180 degree gait flip happens between two samples; interpolating it would spin the hips through sideways for one sample).
   - `SampleAt`: `out.bodyYaw = LerpBodyYaw( a.bodyYaw, b.bodyYaw, f )`; `blending` and `controller` are interpolated linearly and rounded (`a + ( b - a ) * f`, 0..255) only when the body yaw was interpolated (no flip), else taken from `a` (they flip together with the yaw).
5. **Pose** (pure, `game_shared/tf_killcam.{h,cpp}`): `struct BodyPose { float yaw; unsigned char blending[2]; unsigned char controller[4]; }; BodyPose PuppetBodyPose( const Sample &s, bool viewYawCompat );` `viewYawCompat` false: `yaw = s.bodyYaw`, the recorded blending and controllers; true (test-build A/B only): `yaw = s.yaw`, blending and controller centred (127) as the old code would roughly show. The client uses only this function, so the self-test pins what the puppet gets.
6. **Puppet** (`client/tf_killcam_client.cpp` `CreateEntities`): `const BodyPose bp = PuppetBodyPose( s, ViewYawCompat() );` `e->angles = e->curstate.angles = Vector( 0, bp.yaw, 0 )` (the renderer zeroes a player's pitch anyway; the aim pitch is `blending[0]`); `curstate.blending[i] = latched.prevblending[i] = bp.blending[i]`, `curstate.controller[i] = latched.prevcontroller[i] = bp.controller[i]` (prev = current, so `dadt` never mixes in the hidden live entity's values); `latched.prevangles` = the new angles (already done).
7. **Test build only**: cvar `tf_dev_killcam_viewyaw` (client, default 0): 1 = the old pose (view yaw, no recorded blending / controllers) for the whole replay, 2 = from 2.5 s into the replay on, to compare inside one replay (same pattern as 18.2's `tf_dev_killcam_nogait`). `ViewYawCompat()` reads it; the real build always returns false.

### Part B: smooth upper-body animation between samples
8. `SampleAt` keeps the earlier sample's time for the animation clock: new field `float animTime;` in `Sample` (not on the wire: set by `SampleAt` to `a.time`, by the decoder to the sample's own `time`). `CreateEntities`: `e->curstate.animtime = (float)( now - ( t - s.animTime ))`, so `StudioEstimateFrame` advances `frame` from `a.frame` by `framerate` between samples instead of stepping at 30 Hz. The gait frame is unaffected (the renderer lerps it between the previous and current `fuser1` with `dadt`, and the puppet sets `fuser1` every frame); blending and controllers are unaffected (prev = current, item 6).
    - The fallback `s = samples.back()` (the victim's body after his track ends) keeps its own `time` as `animTime` (the death sequence keeps playing to its end as now; the renderer clamps a non-looping sequence).

### Not changed
The server's live animation, `AddToFullPack`, the gate of 18.3 / 18.4, the brush records, the camera, the marker, the shot effects, the anti-wallhack filters, single-player (no killcam).

## Database changes
None.

## API changes
None (no HTTP API). Network: the `TFKillcam` user message's `Track` chunk sample grows from 36 to 44 bytes (server and client are the same build; see the open question on remote clients of an older build).

## Environment variables
None. (Evidence runs use the existing `TF_LOADOUT_DIR`, `TF_NO_MOUSE`, `TF_EXPECT_KIND`.)

## Tests to define
Self-test `tf_killcam_selftest` (test build), file `client/tf_killcam_selftest.cpp`, one new function `TestBodyPose()` called from the existing runner. **No existing test is modified or deleted** (existing `TestWire` / `TestSampleAt` cases keep their assertions and must still pass with the 44-byte sample: 60 samples still need two chunks); `MakeSample` is not changed, the new cases build their samples locally.
- Wire: a sample with `bodyYaw` -179.5, 0, 90.25, 179.5, `blending` {0, 255}, `controller` {0, 64, 128, 255} round-trips (`bodyYaw` within 0.01 deg, bytes exact); the view `yaw` / `pitch` still round-trip independently of `bodyYaw` (a sample whose view yaw and body yaw differ by 90 keeps both); a chunk of 44-byte samples truncated by one byte is rejected; a 48-byte buffer fits exactly one sample (`kTrackHead` 4 + 44) and a 47-byte buffer none (`EncodeTrackChunk` returns 0).
- `LerpBodyYaw`: linear (10 -> 50 at 0.25 = 20); across the wrap (170 -> -170 at 0.5 = +-180); a step of exactly 90 interpolates; a step of 90.5 snaps to `a` at f 0.1, 0.5 and 0.99; a flip of 180 snaps.
- `SampleAt`: body yaw interpolated between two samples; at a flip `bodyYaw`, `blending` and `controller` come from the earlier sample; without a flip blending 100 -> 200 at 0.5 = 150 and controller rounding (0 -> 255 at 0.5 = 127 or 128, pinned); the view yaw interpolation is unchanged when the body yaw flips; `animTime` = the earlier sample's time between samples, the sample's own time at an exact sample time and at the last sample (part B).
- `PuppetBodyPose`: `viewYawCompat` false -> body yaw and the recorded bytes (a strafing sample: view yaw 0, body yaw 90, blending[1] 30 -> pose yaw 90, blending[1] 30); true -> view yaw and 127s.
- Branch coverage of the new pure code: every branch above (snap / no snap, wrap / no wrap, compat on / off, decoder accept / reject) is hit; target 100 % of the new functions, at least 80 % overall as before.

Evidence runs (test build `scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `scripts\run.bat x64 +maxplayers 4 +map de_dust2_cz +exec <cfg>`, `tf_mode tdm`, 3 bots, `tf_anim_debug 2`): the scripts used for this investigation (`.tools/` cfgs `kclegs.cfg` run6 and `kclegs7.cfg` run7: `tf_test_killcam immune`, `near`, then `+moveright` / `+moveleft` and `tf_test_killcam kill burst`, screenshots every 11 frames):
- Strafing, killer's view and side camera, `tf_dev_killcam_viewyaw 2` (old pose from 2.5 s on) and 0: `legdir.py` on the killcam lines must give, for the fixed part, a median under 20 deg and under 15 % of frames above 60 deg (the live bots measure 8 to 10 deg / 6 to 9 %); the old part must still show about 85 deg (the A/B proves the measure sees the difference).
- Running straight (run2 script): unchanged (median under 20 deg).
- Backpedalling (`+back` facing the killer): no frame where the hips turn sideways (no `bodyYaw` step that is not a flip; the flip, if any, is a single-frame 180).
- A non-local puppet: the final killcam (`tf_test_killcam near`, wait 3 s, `tf_test_killcam finalhost`, `maxplayers 6`, 4 bots, default mode): every bot puppet within view, same `legdir.py` thresholds.
- Upper body (part B): the drawn upper-body frame (`upper=` in `TFANIMDBG`) changes on every render frame while a sequence plays (no frame held for 2 to 3 render frames at 60 fps).
- Contact sheets and WebP reviewed by eye before relaying (killer's view and side view, standing, running, strafing, crouched).
- Real build: `scripts\smoke-map.bat de_dust2_cz 40` logcheck OK, and a listen server `+maxplayers 4` with bots for 40 s: no Host_Error / Sys_Error.
- SP / MP: the killcam exists only in multiplayer (`Eligible`: `SkipWhy::SinglePlayer`); a single-player smoke run (`scripts\run.bat x64 +map <sp map>`) shows no change; the self-test runs in either.

## Files to create / change
PrimeXT (branch `tf/p15ca18-5-killcam-leg-direction` from `tf-base-294` (the latest base: P15ca.19 merged after the investigation; it touches no killcam file), merge, tag `tf-base-295`):
- `game_shared/tf_killcam.h`: `Sample::bodyYaw`, `blending[2]`, `controller[4]`, `animTime`; `kBodyYawSnapDeg`; `LerpBodyYaw`; `BodyPose`, `PuppetBodyPose`.
- `game_shared/tf_killcam.cpp`: wire 36 -> 44 bytes, `LerpBodyYaw`, `SampleAt` (body pose, `animTime`), `PuppetBodyPose`.
- `server/tf_killcam_server.cpp`: `Record` stores `pev->angles.y`, `blending`, `controller`.
- `client/tf_killcam_client.cpp`: `CreateEntities` pose from `PuppetBodyPose`, prev = current for blending / controller, `animtime` from `animTime`; test-build cvar `tf_dev_killcam_viewyaw`.
- `client/tf_killcam_selftest.cpp`: `TestBodyPose`.
- `TACTICAL_FORCE.md`, killcam section: the puppet takes the recorded body yaw, blends and controllers (the live entity state), not the view yaw; the test cvar.
hl (branch `features/p15ca18-5-killcam-leg-direction`): the `game/primext` gitlink bump, this folder (`description.txt`, this design, `implementation-plan.md` by the developer, `evidence/legdir.py`, `evidence/killcam-legs.log`). No FGD, loadout, weapon data file, README, env var or DB change; no new weapon.

## Contract
```cpp
namespace tf_killcam {
struct Sample {
	// ... unchanged fields (time, origin, pitch, yaw = the VIEW angles, viewHeight, sequence, gaitSequence, frame, framerate, gaitFrame, ...)
	float bodyYaw;                 // P15ca.18.5: pev->angles.y as sent (the gait yaw), degrees
	unsigned char blending[2];     // pev->blending: 0 aim pitch, 1 torso yaw
	unsigned char controller[4];   // pev->controller
	float animTime;                // not on the wire: the time the frame / animtime clock runs from (SampleAt: the earlier sample's time)
};
constexpr float kBodyYawSnapDeg = 90.0f;
float LerpBodyYaw( float a, float b, float f );
struct BodyPose { float yaw; unsigned char blending[2]; unsigned char controller[4]; };
BodyPose PuppetBodyPose( const Sample &s, bool viewYawCompat );
}
```
`SampleAt( track, t, out, gaitFrames )` keeps its signature. `EncodeTrackChunk` / `DecodeTrackChunk` keep their signatures (the sample bytes change).

## Open question (not blocking)
- The sample format changes (36 -> 44 bytes; 18.2 changed it 34 -> 36). A remote client of an older build would decode the stream wrongly. `game_shared/tf_version.h` (the minimum client version) is not touched by agents unless the human says so: should this change raise it? Not answered by the human: unchanged (default; every player runs the same build today).

## Done when
`tf_killcam_selftest` passes (all old cases plus `TestBodyPose`) in a clean x64 test build; the real build compiles clean; the strafing evidence meets the `legdir.py` thresholds in killer's view and side view, A/B shown in one replay, contact sheets reviewed; a running, a backpedalling and a final-killcam bot case look right; real-build smoke runs pass; `TACTICAL_FORCE.md` updated; conventions met (PrimeXT branch / tag, hl gitlink PR).
