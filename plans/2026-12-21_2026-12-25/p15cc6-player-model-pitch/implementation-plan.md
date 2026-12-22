# P15cc.6 implementation plan: a player's body looks up and down the right way

Design: `architecture-design.md` (READY; Q6.1 answered "Fix it": the zombie gets the same fix). Code read at fork `tf-base-307` (`d77b0fa7`).

## Branches / PR plan
- Fork `redplane/PrimeXT`: `tf/p15cc6-player-model-pitch` from `tf-base-307`; PR into `master`; merge; tag `tf-base-308`.
- `hl`: `features/p15cc6-player-model-pitch` (base `main`), own worktree and own dist (never the human's `dist\x64`); PR bumps the `game/primext` gitlink, adds this plan and `evidence/`.
- No overlap with P15cc.3 (`client/tf_delayed_shells.cpp`, `client/events/base_game_event.cpp` are not touched).

## Changes (fork paths under `game/primext/`)
1. `game_shared/weapons/tf_player_anim.h` / `.cpp`: `constexpr float kAimPitchRangeDeg = 45.0f;` and `unsigned char AimPitchBlend( float viewPitch )` (viewPitch = `v_angle.x`, positive down; 0 = full up, 255 = full down, level 127/128, clamped at +-45, NaN -> level, +inf 255, -inf 0).
2. `server/animating.cpp` `StudioGaitFrameAdvance`: replace `SetBlending( 0, pev->angles[PITCH] * 3.0f )` with: player -> `pev->blending[0] = AimPitchBlend( pev->v_angle.x )`; non-player keeps `SetBlending`. The early-return branch is untouched. Dead bodies, ladder, crouch: same value.
3. `server/npc/npc_player.cpp:339` (zombie, `npc_dev_player`): `SetBlending( 0, -pitch )` -> `pev->blending[0] = AimPitchBlend( pitch )` (pitch already positive down, clamp 45 matches the range). Black Ops `CNpcHuman::UpdateAimPitch` untouched.
4. `client/tf_player_anim_selftest.cpp`: `TestAimPitchBlend` + model guard, called from the self-test list (the new function only appended; no existing test edited).
5. New `server/tf_player_pitch_test.cpp` (`#ifdef TF_DEV_TESTS`): `tf_test_pitch set <index> <pitch>` (forces `v_angle.x` + `fixangle` for 3 s, logs `TFPITCH idx= view= blend0=` every 0.5 s, asserts `blend0 == AimPitchBlend( pitch )`, prints PASS/FAIL), `tf_test_pitch stop`. Added to `server/CMakeLists.txt` and registered from the existing server test registration (`server/game.cpp`).
6. `TACTICAL_FORCE.md` line 831: rewrite "`blending[0]` is the pitch (`angles.x * 3`)" to `AimPitchBlend( v_angle.x )`, CS convention (255 = down, full pose at 45 deg), and note the zombie uses it too.
7. `hl`: this plan, `evidence/`, gitlink bump.

No FGD, loadout, back/ground data, version, env var, DB or wire changes; no new cvar (the `tf_test_pitch` command is test-build only).

## Test cases
`TestAimPitchBlend` (command `tf_player_anim_selftest`, test build):
- -89 and -45 -> 0; 89 and 45 -> 255 (clamp branches both sides); 0 -> 127 or 128; 22.5 -> 191 +-1; -22.5 -> 64 +-1.
- Monotonic non-decreasing over every whole degree -90..90.
- NaN -> level value; +inf -> 255; -inf -> 0.
- Model guard: blend axis 0 of `ref_aim_carbine` in `terror.mdl`, `sas.mdl`, `vip.mdl` (and `models/npc/zombie`) is type `XR`, range -90..90; skipped with a note when a model is not installed (as the other model tests do).
- Source guard: the player path is in `StudioGaitFrameAdvance` (IsPlayer branch) and the zombie in `npc_player.cpp`; covered by the live check below.

Live `tf_test_pitch` (server, test build): for a human client, a bot and a zombie NPC (`npc_zombie`) at pitch -89, -45, 0, 45, 89: `blend0` equals `AimPitchBlend`; crouched and on a ladder: same value; a dead body keeps its last value.

Existing tests touched: none (no test pins a player's `blending[0]`; kill cam tests pass recorded values through). Branch coverage: both `IsPlayer()` branches (player live check; non-player = NPC/Black Ops unchanged check), clamp low/high, NaN.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`, `tf_mode classic` where respawns are needed)
- MP listen server (+maxplayers 4) with a second client and a bot: the host views each from the side at down / level / up (3 x 2 screenshots, side-by-side checked against the pose before sending).
- Same in a kill cam puppet and in the spectator view (first and third person).
- SP: own body in `thirdperson` at the three pitches; zombie and Black Ops NPC aiming at a target above and below (Black Ops before/after unchanged; zombie before/after corrected).
- Crouched player and ladder looking down.
- If the 45 degree range visibly misaligns the gun/head, report with screenshots before changing the constant.
- Real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log`, no `Host_Error`), SP map and listen server with a second client. Builds: `scripts\build-game.bat x64` and `x64 test`, clean.

## Decisions needed from the human
None blocking. Note: the test-build `tf_test_pitch` live check needs a second client window; I will launch only my own instances with no mouse capture.
