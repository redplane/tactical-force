# P14n implementation plan: NPC grounding (run rate, stairs and slopes, contact shadow) and straight legs while firing

STATUS: IMPLEMENTED (human 2026-12-01: "just do, I will check the final result"). Fork PR #87 merged, tag tf-base-86 (rebased on tf-base-85). Result in section 9.
Design: `architecture-design.md` (approved 2026-12-01 with every section 0 default: Q1 fix A, B and C; Q2 some foot slide accepted; Q3 contact shadow for NPCs only; Q4 legs `idle1`, chosen from screenshots of `idle1` and `combatidle`; Q5 legs stay straight during the standing reload; Q6 snipers keep kneeling).

## 1. Branch / PR plan and workspace

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14n-npc-grounding-and-firing-pose` | the latest `tf-base-N` tag **at implementation time** (expected `tf-base-85`, tagged by P14m; if P14m is not tagged yet I wait, I do not branch from `tf-base-84`) | PR into fork `master`, merge, tag the next number (expected `tf-base-86`) |
| `redplane/tactical-force` (hl) | `features/p14n-npc-grounding-and-firing-pose` (worktree `D:\big-projects\hl-p14n`, already created from `origin/main` 8b26de0) | `origin/main` | gitlink -> the new tag, the plan with result, evidence, `architecture.md` P14n row (done); PR into `main` |

No unmerged dependency branch (P14c to P14f are merged), so no stacking. If P14m's hl PR merges first, I merge `origin/main` into my branch before the PR (the gitlink is the only shared file; P14m's gitlink is `tf-base-85`, mine moves it on). No `Backport-of` trailer. The engine is never edited. `gl_studio_draw.cpp` and `gl_studio_init.cpp` (P14j) are **not** edited; if the legs layer turns out to need a renderer change I stop and report.

Workspace rules (P14f section 8): all builds, imports, runs and logs go to this worktree's own `dist\x64`; I never touch, clean, check out in or write to `D:\big-projects\hl` or its `dist\x64`; I record the `xash3d.exe` PIDs I start and kill only those. Setup at implementation start: `git submodule update --init game/primext engine/xash3d-fwgs` in the worktree, check out the fork branch, `scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, `scripts\import-dev-assets.bat` (own dist; `fy_dust_c11` is user-modified, so a hash mismatch on its import means skipping it and using another map, see 6.2).

## 2. Findings I re-checked in the code (additions to the design)

1. **`fuser1` on NPCs** (the design asks to check): in the fork, `fuser1` is read or written by `server/player.cpp` (:801, :806, gait frame reset; :4206 reads it from another entity in a find loop, an env-style entity, not an NPC), `server/animating.cpp:178` (`CalcGaitFrame( ..., pev->fuser1, ... )`, the player gait function), `server/client.cpp` (:1392 copy to `entity_state_t`, :1869 weapon data, not the entity) and the saverestore table. `server/npc/` and `game_shared/npc/` never touch it. The only other meaning is the comment "also contains pev->scale when `sv_allow_studio_scaling` is 1": I will grep the studio-scaling path once more and report; the NPC does not scale. So `fuser1 = 0` on an NPC is free. I will also confirm that the `CalcGaitFrame` call is reached only for players (it is in the player gait routine) so it does not overwrite an NPC's `gaitsequence`.
2. **`delta.lst`** (`game_dir/delta.lst`, copied to the dist by `scripts\build-game.bat:53`): `gaitsequence` (`DT_INTEGER, 8, 1.0`) exists only in the `entity_state_player_t` block (line ~164). The `entity_state_t` block (line 72) has no `gaitsequence`, and its `fuser1` is `DT_SIGNED | DT_FLOAT, 31, 1024.0`, enough for 0. The engine already has the field in `entity_state_t`, so the change is the one `DEFINE_DELTA` line in the fork.
3. **`AddToFullPack`** (`server/client.cpp`): `state->gaitsequence = ent->v.gaitsequence` sits at ~:1451 inside the player-only part; `state->fuser1` is already copied for every entity (:1392). The NPC branch copies `gaitsequence` too.
4. **Client plumbing**: `client/entity.cpp:175` already copies `gaitsequence` between entity states, and the studio renderer (`gl_studio_draw.cpp` ~1290-1310 and the gait blend ~830-845) plays `gaitsequence` on the gait bones for any entity whose value is non-zero. No renderer file changes.
5. The speed ratio sits in two places in `server/npc/npc_human.cpp` (`SetActivity` :590, `MoveExecute` :597).

## 3. Changes (fork, branch `tf/p14n-npc-grounding-and-firing-pose`)

New (each `.cpp` is added to its CMake list: `client/CMakeLists.txt` for the client files; `game_shared/npc/*.cpp` is already globbed, the pure headers are header-only):
- `game_shared/npc/tf_npc_anim_rate.h`: `namespace tf_npc { float LocomotionRate( float wantedSpeed, float groundSpeed, bool run, float runRateMin, float walkRateMax ); }` (inline, pure). `ratio = wantedSpeed / groundSpeed`; ground speed `<= 1` or a non-finite input -> `1.0`; run: `max( ratio, runRateMin )`; walk: `min( ratio, walkRateMax )`.
- `game_shared/npc/tf_npc_ground_draw.h`: `namespace tf_npc_ground` with `kMaxSnap 18`, `kSnapRate 160`, `kMinGap 0.5`, `kMaxZSpeed 200`, `bool IsNpcModel( const char * )` (prefix `models/npc/`, case-insensitive, nullptr -> false), `float TargetOffset( float gap, float zSpeed )` (`-gap` when `kMinGap < gap <= kMaxSnap` and `|zSpeed| < kMaxZSpeed`, else 0; NaN -> 0), `float StepOffset( float current, float target, float dt )` (moves at `kSnapRate`, never past the target, dt `<= 0` or NaN -> current). Plus `bool ShadowFloorOk( float normalZ )` (normal Z above cos 45 = 0.7071) for the shadow rule, and `bool WantsLegsLayer( ... )` is in `tf_npc_types` (below).
- `client/tf_npc_ground_draw.cpp`: `void TF_NpcGroundDraw_Apply( int type, cl_entity_t *ent, const char *modelname )`. Per entity-index state (offset, last origin Z, last time, last model, reset on model change or a gap in updates). Traces down from `origin + 2` to `origin - 20` through the client event API against the world only (`PM_WORLD_ONLY`-style, no entities, not through glass/water as the other client traces do), computes the vertical speed estimate from the last origin, applies `TargetOffset` then `StepOffset`, and subtracts the result from `ent->origin` (and `ent->curstate.origin` copy used for drawing only for this frame). Publishes the floor point, normal and applied offset to a small table for the shadow.
- `client/tf_npc_contact_shadow.cpp`: `void TF_NpcContactShadow_Draw( void )`. For each visible NPC entity on the ground (from the table above: gap `<= kMaxSnap`, floor normal passes `ShadowFloorOk`, not dead after its death animation, not in the air) draws one translucent dark quad (radius ~18 u, alpha ~0.45) lifted 0.5 u above the floor and aligned to the floor normal, with a soft edge from a small round alpha texture generated in code at first use (no new asset file). Size and alpha tuned by eye.

Changed:
- `game_shared/npc/tf_npc_types.h/.cpp`: new `NpcType` columns `float runRateMin; float walkRateMax; const char *fireLegs;` (after `headCount`, before `anims`; all four rows or initialisers updated: the Black Ops row gets `runRateMin` 0.7 (start value, tuned by eye), `walkRateMax` 3.0, `fireLegs` `"idle1"` (Q4, final value after the screenshot comparison). Pure helper `const char *FireLegsFor( const NpcType &, AnimAction )` (the rule of Q5/Q6: `AimStand` and `Reload` with the standing pose -> `fireLegs`; `AimCrouch`, `Idle`, `CombatIdle`, `Walk`, `Run`, death -> nullptr; a row with `fireLegs == nullptr` -> nullptr).
- `server/npc/npc_human.h/.cpp`: `SetActivity` and `MoveExecute` use `tf_npc::LocomotionRate`; new `void ApplyFireLegs( tf_npc::AnimAction action )` called from `PlayPose` (and the places that leave the pose: idle, walk, run, death): sets `pev->gaitsequence = LookupSequence( fireLegs )` and `pev->fuser1 = 0` for aim-stand and standing reload, and `gaitsequence = 0`, `fuser1 = 0` otherwise; the sequence index is resolved once per model (cached) and a missing sequence leaves 0. Never during the sniper crouch (Q6). Test-build debug line `TFNPC pose idx= seq= gait= rate=` at `tf_npc_debug 2`. (The real game keeps its existing `TFNPC` lines.)
- `server/client.cpp`: `AddToFullPack` copies `ent->v.gaitsequence` into `state->gaitsequence` for non-players too (guarded: it is 0 for everything that is not an NPC in the legs layer).
- `game_dir/delta.lst`: add `DEFINE_DELTA( gaitsequence, DT_INTEGER, 8, 1.0 ),` to the `entity_state_t` block (fork file, with a `// P14n` comment). Copy is made by `build-game.bat` (existing line).
- `client/entity.cpp`: one call `TF_NpcGroundDraw_Apply( type, ent, modelname )` in `HUD_AddEntity`.
- `client/render/tri.cpp`: one call `TF_NpcContactShadow_Draw()` in `HUD_DrawTransparentTriangles` (not a P14j file; I check the P14j branch state again before editing and rebase if it moved).
- `server/npc/tf_npc_spawner.cpp` and a client cvar file (test build only, inside `#ifdef TF_DEV_TESTS`): server `tf_npc_run_rate_min` (default = the row), `tf_npc_fire_legs` (sequence name, default = the row; `none` disables); client `tf_npc_ground_snap` (0/1, default 1) and `tf_npc_contact_shadow` (0/1, default 1), the client `TFNPCDRAW idx= gap= offset=` log line. In the real game these are not compiled; the row values and the on/1 behaviour are fixed.
- `client/tf_npc_selftest.cpp`: new tests registered (section 4). `TACTICAL_FORCE.md` (NPC section): the run floor, the draw-only grounding, the contact shadow, the legs layer and the new `delta.lst` field.

Not changed: the engine, `gl_studio_draw.cpp`, `gl_studio_init.cpp`, server position, hull, aim, muzzle and damage.

hl repo: gitlink bump, `architecture.md` P14n row (done), this plan with a results section, `evidence/` (screenshots at most 1200 px wide, logs, configs). No FGD change (no weapon), no back-weapon or ground data files (no weapon), no new environment variables, no database.

## 4. Test cases (test build, `client/tf_npc_selftest.cpp`, all new)

- `TestNpcLocomotionRate`: run with ratio below the floor -> the floor (213/519 -> 0.7); run with a ratio above it -> the ratio; run exactly at the floor; walk above the cap (2.85 stays, 3.5 -> 3.0); walk below the cap -> the ratio; ground speed 0, negative and 1 -> 1.0; NaN and infinity in any argument -> 1.0.
- `TestNpcGroundDraw`: `IsNpcModel` ("models/npc/blackops/blackops.mdl" true; upper case true; "models/player/x.mdl", "models/npcs/x" false; empty, nullptr false); `TargetOffset` at gap 0, 0.4, 0.5 (boundary, 0), 0.6, 16, 18 (boundary, -18), 18.1 (0), a fast z speed (199 applies, 200 and -250 -> 0), NaN -> 0; `StepOffset` reaches the target, never overshoots going down and going back to 0, dt 0 and negative -> current, target equal to current; `ShadowFloorOk` at 1.0, 0.72, 0.70, 0, -1.
- `TestNpcTypeAnimColumns`: the Black Ops row has `runRateMin` in (0, 1], `walkRateMax >= 1`, `fireLegs` non-null; `fireLegs` is a sequence of the installed model (SKIP when the model is not installed); `FireLegsFor` table: AimStand and Reload standing -> legs; AimCrouch, Idle, CombatIdle, Walk, Run -> nullptr; a row with `fireLegs == nullptr` -> nullptr; a pose the type has no sequence for -> nullptr.
- `TestNpcFireLegsState`: the pure pose -> legs rule used by `CNpcHuman::ApplyFireLegs`, per branch (aim, fire, reload standing -> on; crouch fire, walk, run, idle, death -> off; leaving the pose clears it).
- `TestNpcDeltaGait`: reads `delta.lst` (same `tf_net_models::FindField` reader as the P13p check at `tf_weapons_selftest.cpp:~2615`, SKIP when unreadable): `entity_state_t` has `gaitsequence`, unsigned, at least 8 bits; the player block keeps its field. This is a new function in `tf_npc_selftest.cpp`, the old delta checks are untouched.
- Server-side logic (`ApplyFireLegs`, `AddToFullPack`) is covered by the in-game logs of section 6 (`TFNPC pose` gait values for each state, a second client sees the same). Branches that cannot be unit-tested: the client trace and quad drawing (need a running renderer); they are covered by the screenshots and the `TFNPCDRAW` log.

## 5. Existing tests touched

None expected. I checked the candidates: the `delta.lst` self-tests (`tf_weapons_selftest.cpp` P13m, P13n, P13p) only read named blocks and fields (the P13n check "every model-index field is listed" is about model-index fields; `gaitsequence` is not one), so adding a field to `entity_state_t` does not change them; no existing test builds an `NpcType` from positional data (`TestNpcTypeRow` reads two fields by name). If the first self-test run shows any existing check failing, I stop, list it here as a question for the human with the exact line and the proposed edit, and make no change or merge until you confirm.

**Questions for the human:** none now. (Approval of this plan; the look of A, B, C, D is judged from the screenshots of section 6, as agreed.)

## 6. Verification plan

### 6.1 Builds and tests
- Clean `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` (real game), no new warnings in my files; the `delta.lst` copy checked in both dists.
- Self-tests via the test build's `tf_test_*` run (the existing command that runs `TF_Npc_RegisterSelfTest`); all groups pass, new ones included.

### 6.2 Screenshots for the human (before / after pairs; "before" = the same map, camera and moment with `tf_npc_ground_snap 0`, `tf_npc_contact_shadow 0`, `tf_npc_run_rate_min 0.41` and `tf_npc_fire_legs none`; "after" = the defaults). Evidence configs in `evidence\` (modelled on `p14n_a..g.cfg`, god and notarget, `tf_dev_setpos`, `tf_npc_debug 2`, fixed camera). Maps: `de_dust2_cz` and `fy_dust_c11`. If `fy_dust_c11` fails its import hash (it is user-modified), I do not overwrite it and use a second map from the minimal install that has stairs (to be named in the results) instead.
1. **Run stride**: a low side-on camera at foot level, 3 frames of one running NPC (stride start, mid, end) at 0.41x vs the tuned floor (0.7 start; I show 0.55, 0.7 and 0.85 and let the human pick).
2. **Stairs**: the NPC going down and up the stairs at -1172 1096 (`de_dust2_cz`), 3 frames each way, `tf_npc_ground_snap` 0 vs 1; and the matching staircase on the second map.
3. **Ramp**: an NPC standing still on a ramp (the 3.8 u case) and one walking over it, snap 0 vs 1.
4. **Contact shadow**: standing, walking and running, close view and eye-level view, shadow 0 vs 1, on a lightmapped floor and on a dark floor; plus a steep slope (shadow skipped) and a thin floor check.
5. **Standing fire and reload legs**: an SMG NPC aiming and firing, side view and from behind, with `fire_legs` `none`, `idle1` and `combatidle` (Q4 choice), then the same during the standing reload (Q5); a sniper NPC firing, to show it still kneels (Q6).
6. The gun position check: the drawn gun is about 3.5 u higher with the legs layer; one shot tracer origin vs the drawn muzzle noted.
Screenshots are kept at most 1200 px wide; the `TFNPC pose`, `TFNPCDRAW`, ground-gap and `TFNPC shot` log excerpts go into `evidence\`.

### 6.3 Listen server with a second client
`scripts\run.bat x64 +maxplayers 4 +map de_dust2_cz` (the host) and a second client in the same worktree dist (separate user name and port as in the P14m multiplayer evidence); the second client sees the same legs layer (the delta-encoded `gaitsequence`) and the same grounding and shadow; the server log shows no delta or `Host_Error` messages; one fire-and-reload sequence and one stair walk checked from each side.

### 6.4 Real-build smoke run
`scripts\build-game.bat x64` and a logged single-player run on `de_dust2_cz` (spawn NPCs through the real-game spawn path, not a test command): walk, run, stairs, fire, reload; no `Host_Error`, no test-only cvar present, the `TFNPC` lines present, and `tf_build::kTestBuild` false. A listen-server real-build start is part of this run.

## 7. Risks and notes
- The draw offset can leave the rear foot in the upper step while descending (no foot IK); `kSnapRate` and `kMaxSnap` are tuned by eye on the stair screenshots.
- The legs layer lifts the drawn gun about 3.5 u against the server muzzle (accepted in the design; noted in the evidence).
- The renderer's gait frame for an NPC with `fuser1 = 0` is a still first frame by design; I confirm in the stair/standing screenshots that the legs do not animate and that `StudioEstimateGaitFrame` does not read stale data when the layer turns off (the blend back to `gaitsequence 0` at ~469).
- `delta.lst` is also used by connecting clients of a listen server through the server's delta table, so the second client check in 6.3 covers a stale-table problem.
- P14m runs in parallel and edits `game_shared/weapons/` and the weapon lists, which I do not touch; the only likely textual overlap is none. If P14m changes `tf_npc_selftest.cpp` registration (it should not), I merge and re-run.

## 8. Done when
Self-tests pass; both builds clean; the section 6 runs logged in the worktree's dist with no `Host_Error`; the human has seen the screenshots and approved the tuned values (run floor, `idle1` vs `combatidle`, shadow size, snap limits); fork PR merged and tagged; the hl PR (gitlink, plan with result, evidence) opened ready for review.

## 9. Result (2026-12-01)

Fork `redplane/PrimeXT` PR #87 (merge commit 3314939e, tag `tf-base-86`, rebased on tf-base-85 = 1ca18c59). Evidence: `evidence/shots/*.jpg` (before / after pairs), `evidence/p14n-result-log-excerpts.txt`, `evidence/cfg/` (the run configs).

### Decisions made by eye (human delegated)
- **Run floor 0.7** (shots at 0.41, 0.55, 0.7, 0.85 in `evidence/shots/1_run_stride.jpg`): at 213 u/s the stride authored for 519 u/s gives 41 % foot speed; 0.7 turns the 0.75 s stride into 0.44 s (a normal run cadence), 0.85 slid more than the speed ratio allows (foot speed 107 % of the ground speed) and 0.55 still looked like slow motion. Stills cannot show the cadence; the pose per frame is the same.
- **Legs `idle1`** over `combatidle`: idle1 gives the straight knees (150-160 deg), combatidle leaves a visible bend (b3 comparison, 144-152 deg).
- **Legs layer root weight 1** (the design assumed the default gait mask). An earlier try with the root kept from the firing sequence (weight 0 and 0.5) leaned the body like a lunge and, worse, made the reload sink: the root bone carries the HEIGHT (`idle1` 30, `standing_mp5` 26.8, `reload_mp5` goes 28 -> 4 for the kneel), so with 0.5 the standing reload dropped 13 u. At 1 the NPC keeps its idle height with the reload and the firing pose. Cost: the root rotation of the firing pose (11 degrees of lean) is replaced by idle1's, so the drawn gun is about 11 degrees more upright and 3.5 u higher than the server muzzle (visual only; shots and tracers come from the server).
- Sniper keeps kneeling (no legs layer for `crouchToFire`).

### Two more human reports, found and fixed
1. **Reload pushes the NPC down:** the reload sequence kneels by lowering the root bone (see above). Fixed by the legs layer (root weight 1): `evidence/shots/6_reload_no_sink.jpg` (idle reference, reload start / mid / end with the layer, and the old kneeling reload).
2. **NPC looks at the ground while shooting:** the firing sequences blend the pitch (-45..45, `blendtype` XR on axis 0) and the head has a pitch controller (-30..30), and nothing ever set `pev->blending[0]` / `pev->controller[0]` for an NPC, so both stayed at 0 (the minimum). `CNpcHuman::UpdateAimPitch` (new) sets them each think toward the enemy's box centre while aiming, firing or reloading and centres them otherwise (`tf_npc_aim::PitchToward`, +down; the model's blend is inverted, checked on screenshots with `tf_npc_force_pitch +-30`). The yaw (`MakeIdealYaw` / `ChangeYaw`) was already applied. **The server shots always went toward the target** (`TF_FireAt` aims the bullet axis from the gun to the aim point, hits on the player are in the logs): the bug was visual only. Evidence: `8_aim_pitch.jpg`, `9_fire_at_player_level.jpg`, `10_fire_up_down.jpg` (stairs, `r_fullbright`: the NPC aims up at a player above and down at one below).

### Deviations from the design
- `client/render/tf_gait_mask.h` (`rootWeight` parameter, default 1 = players unchanged) and two call sites in `client/render/gl_studio_draw.cpp` were edited (the design said not to; P14j was already merged at tf-base-82). Players are unaffected (they pass 1).
- The snap (B) interacts with the renderer's own stair smoothing (`CalcStairSmoothValue`, 100 u/s, MOVETYPE_STEP): it keeps lagging a drop for up to a step; the offset keeps the drawn height at the floor under the centre. A gap over 18 u (an NPC hanging over a 34 u drop, seen once) is not corrected (the design limit).
- Fixture notes: `fy_dust_c11` was **skipped** (its import hash differs, it is user-modified): every run is on `de_dust2_cz`. The ramp pair uses two spots of that map with a 2.4 and a 4.1 u gap (-193 779 4). The extra self-test `TestNpcFireLegsState` of the plan became part of `TestNpcTypeAnimColumns` (`FireLegsFor`); `TestNpcGaitNoRoot` and `TestNpcAimPitch` were added.
- The design's check that `fireLegs` names a sequence of the installed model is a log check (`TFNPC pose ... gait=7`), not a self-test (the self-test module cannot open the model).

### Existing tests touched: none. Self-tests (test build, after the rebase): 12 groups, all pass (tf_npc_selftest 274 passed, 0 failed; the others unchanged: 312, 202, 147, 48, 143, 54, 126, 127, 19, 448, 789).

### Verification
- Clean x64 builds of the test and the real game (after the rebase).
- Real-build smoke (`scripts\run.bat`, `TF_EXPECT_KIND=game`, de_dust2_cz, NPCs spawn and patrol, test-only cvars not registered): 0 `Host_Error` / `Sys_Error`.
- Listen server (`+maxplayers 4`) with a second client: the client logged 174 `TFNPCDRAW ... gait=7` lines for the firing NPC (the delta carries `gaitsequence`), no `Host_Error`.
- Logs: `TFNPC pose seq=16 gait=7` (aim and fire), `seq=17 gait=7` (reload), `seq=21 gait=0` (sniper kneel), run `framerate=0.70`.
