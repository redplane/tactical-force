# P13q implementation plan: anti-wallhack, do not send what the client cannot see

Status: PLAN ONLY, waiting for the human's approval. Design: `architecture-design.md` (READY: Q1 to Q8 and Q10 approved, the lighting revision
approved with Q12, Q14 and Q16 at their defaults, Q9 and Q11 moot). Read again after the architect's revision note of 2026-11-30 (second revision:
no flashlight proxy; shadow-only send; muzzle flash of a hidden shooter).

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p13q-anti-wallhack-visibility` from **`tf-base-66`** (P13p; P13p is open and waits for the human's
  screenshot approval, so this branch cannot start before P13p is merged and tagged). Built in a separate worktree (`.tools\p13q\fork`).
  PR into `master`, merge, tag `tf-base-67`. If P13p changes before it merges (the human may ask for row tweaks), only data files change, so
  the base stays valid.
- `hl`: branch `features/p13q-anti-wallhack-visibility` from `main`: gitlink bump set with `git update-index --cacheinfo` (the shared
  `game/primext` checkout is not switched), this folder (plan, `evidence/`), a P13q line in the sprint `architecture.md`. Not stacked.
- Private installs under `.tools\p13q` (copies of `dist\x64`, as P13o and P13p); `dist\x64` is not touched. P13r (flashlight removal) follows
  and does not block this task.

## Changes (fork `game/primext`)
As design section 6, in this order:
1. NEW `game_shared/weapons/tf_occlusion.{h,cpp}` (pure: constants, `CullClass`, `Params` / `SanitizeParams`, `Applies`, `LeadTime`, `ClampLerp`,
   `IsNear`, `ViewerPoints`, `TargetPoints`, `PairState` and its rules, `CoherentPair`, `TakeBudget`). Plain structs where the P13o precedent
   (`tf_item_push`, own `Vec3`) says so: the pure files take engine `Vector` only if the existing pure modules already do; otherwise a local `Vec3`.
2. NEW `game_shared/weapons/tf_occlusion_light.{h,cpp}` (pure: `kRenderFxTfShadowOnly` 73, `Decision`, `IsLightEntity`, `ShadowSurfacePoint`,
   `HiddenMuzzle`, `MuzzleFlashType`).
3. NEW `server/tf_occlusion.{h,cpp}` (cvars, the pair table, the per-frame view state, traces, `TF_Occlusion_ShouldSend`, `TFVIS` log, dev
   command `tf_test_vis`); NEW `server/tf_occlusion_light.{h,cpp}` (shadow lights list, shadow points, `TF_Shadow_Points`, dev `tf_test_dynlight`);
   `server/CMakeLists.txt` (both beside `tf_radar.cpp` / `tf_item_push_server.cpp`).
4. `server/client.cpp`: `SetupVisibility` (record the view origin and view entity, main pass only), `AddToFullPack` (the call after the PVS block and
   the `FL_SKIPLOCALHOST` check, before `groupinfo`; for a ShadowOnly player write `renderfx 73` into `state`), `StartFrame` (beside `g_TFRadar.Think()`),
   `ServerActivate` / `ServerDeactivate` (`TF_Occlusion_Reset` / `_Shutdown`, `TF_ShadowLights_Rebuild`), `CmdStart` (store `lerp_msec`).
5. `server/game.cpp`: `TF_Occlusion_RegisterCvars()` beside `TFRadar_RegisterCvars()`; cvars `tf_anti_wallhack`, `_margin`, `_lead_max`, `_peek`,
   `_linger`, `_shadows`, `_debug` (all `FCVAR_SERVER`).
6. `server/cbase.h` (`virtual int TF_OcclusionClass()` default None) and the overrides: `server/player.h` (`CBasePlayer`: Player, plus
   `float m_flTfLerpSeconds`, not saved), `server/weapons.h` (`CBasePlayerItem`, `CBasePlayerAmmo`, `CWeaponBox`), `server/items.h` (`CItem`),
   `server/entities/item_sodacan.h`, `server/entities/armoury_entity.h`, `server/world.cpp` (`CCorpse`); P13o / P13p members of the same classes
   are separate lines.
7. Client lighting (design 4.8): `client/render/gl_scene.cpp` (`R_AddEntity`: keep a `renderfx 73` entity with a shadow-only mark) and the one
   non-shadow draw-list walk (I find it when implementing and list it in the PR; design 4.8.3), `client/events/game_event_utils.{h,cpp}`
   (`RemoteMuzzleFlash`) and the TF fire events that call it (`client/events/*_fire_event.cpp`), `client/entity.cpp` (a shadow flag on `DlightFlash`,
   `HUD_MuzzleFlash` / `DlightFlash` reachable from the helper).
8. NEW `client/tf_occlusion_selftest.cpp` (`TF_DEV_TESTS`, command `tf_occlusion_selftest`, plus `tf_dev_vis_dump`); `client/CMakeLists.txt`; its
   registration call beside `Minimap_RegisterSelfTest`.
9. `TACTICAL_FORCE.md`: "Anti-wallhack (P13q)" section (rule, classes, cvars, `TFVIS` lines, the accepted leaks Q2, Q3, Q10, Q13, Q16, the lighting
   rules, the dev commands, a new world item overrides `TF_OcclusionClass`).

## Changes (hl)
- gitlink to `tf-base-67`; this folder (`implementation-plan.md` with the results, `evidence/` logs); sprint `architecture.md` entry.
- No content, FGD, data-file, script or `delta.lst` change; no engine change. No weapon added (no FGD, back-weapon or ground-row change).

## Test cases
- `tf_occlusion_selftest` exactly as design 7.1: `TestApplies` (each off-reason and the on case), `TestSanitize`, `TestLeadTime` (+ `ClampLerp`,
  `RecheckHidden`), `TestIsNear` (47 / 49 u), `TestViewerPoints`, `TestTargetPoints`, `TestPairCache`, `TestCoherentOrder`, `TestBudget`; and the 4.8
  groups `TestLightTags` (73 differs from every `kRenderFx*` value read from `common/const.h`, fits 8 bits), `TestShadowSurfacePoint`,
  `TestHiddenMuzzle`, `TestMuzzleFlashType`. Every branch of every pure function (coverage at least 80 %).
- In-game checks 7.2 items 1 to 6 on a listen server with a second client (`tf_test_tp` to put client 2 behind a wall; `give` / `drop` for the box,
  since the design's `tf_test_drop` does not exist; `tf_test_give` and `drop` are used): `tf_dev_vis_dump` shows the hidden player and box absent from
  the client's packet, present in sight, present with `tf_anti_wallhack 0`; screenshot pairs for the lighting (item 6, judged by eye); `TFVIS`
  summaries with traces per second and budget hits; no `Host_Error`.
- Single-player: `tf_anti_wallhack_debug 1` logs no traces (inactive).

## Existing tests touched
None (`AddToFullPack` has no test). All existing self-tests are re-run and must stay green.

## Drift found against `tf-base-65` (design written against `tf-base-64`)
- Only line numbers: `AddToFullPack` `client.cpp:1204` (design 1169), `SetupVisibility` `:1154`, `StartFrame` `:827`, `ServerActivate` `:715`,
  `ServerDeactivate` `:694`, `CmdStart` `:1947`; `TFRadar_RegisterCvars()` is called at `game.cpp:737`.
- `CmdStart` does not read `lerp_msec` today: the plan adds the store (design 4.2 already says so).
- The design's dev helper `tf_test_drop` does not exist (`tf_test_tp` and `tf_test_give` do); the plan uses `drop`.
- `SetupVisibility` returns early for a proxy (`FL_PROXY`) before the view origin is computed; the new hook goes after that, so the proxy is never
  recorded and `pSet == NULL` keeps it unculled.
- P13p (open) changes `entity_state_t::iuser2` of floor items; P13q only reads classification from the entity class, not from `iuser2`.
- The unknown to resolve in the first hour: where `renderfx` 73 can be skipped for the non-shadow passes (design says the developer finds the one
  draw-list walk); if it needs more than one place, I stop and report before going on.

## Database / environment
None. Server cvars listed above only; no `.env` or README table entry.

## Questions
- None blocking beyond the start condition: P13p must be merged and tagged `tf-base-66` first. Say if P13q should instead branch from the P13p
  branch and be stacked on it.


## Implementation results (2026-11-30)
Fork PR redplane/PrimeXT#68 (branch `tf/p13q-anti-wallhack-visibility`, commit `cb5616e`), **stacked on the P13p branch**: P13p (PR #67) is not approved yet, so this PR targets the P13p branch. After P13p merges and is tagged `tf-base-66`, the PR is retargeted to master, merged and tagged `tf-base-67`; the hl gitlink is then bumped. Not merged yet for that reason.

Differences from the plan (all small):
- The pure modules use their own plain `Vec3` (the P13o precedent); the two pure modules of the design (`tf_occlusion`, `tf_occlusion_light`) are one file pair `tf_occlusion.{h,cpp}`; the server `tf_occlusion_light` is part of `server/tf_occlusion.cpp`. `CBasePlayer::m_flTfLerpSeconds` is a field of the per-client view state instead.
- Viewer points are built with the player-class recheck for the lead; the target points use the class's own recheck.
- The shadow-only skip is in `R_SetupViewCache` (`gl_rmain.cpp`): its two entity loops (the draw-list build and the per-frame update) are one function in one file; no other non-shadow pass walks the entity list (the minimap bake only takes brush entities, the shadow passes walk `tr.draw_entities` themselves and keep the entity). This is the "one place" of the design, so I did not stop.
- `TFFLASH remote ent= type= muzzle= shadowonly=` is a new client log line; the muzzle estimate has an axes form (`HiddenMuzzleFromAxes`) because `FireBullet` has the event camera, not the angles.
- `tf_test_drop` of the design does not exist; the dropped box came from `drop` on the second client.

Tests: `tf_occlusion_selftest` 54 passed, 0 failed (applies, sanitize, lead time, near, viewer and target points, pair cache, coherent order, budget, light tags, shadow surface point, muzzle estimate and flash type); weapons 734, accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, all 0 failed. Clean x64 dev and release builds, no `Host_Error` in any log.

Checks (logs in `evidence/`; private installs `.tools\p13q`, `dist\x64` untouched):
- Item 2, single-player `tf_anti_wallhack_debug 1`: `TFVIS host=1 ... traces=0` (inactive).
- Item 3, listen server with a second client (`mpA.txt`): client 2 in sight at the host's view: `TFVIS test ... result=sent`, `tf_dev_vis_dump` lists ent 2 and the dropped box (ent 54); behind a wall in the host's PVS (position 1100 0 -44): `result=culled` and the dump lists neither client 2 nor the box; `tf_anti_wallhack 0` (live): both listed again; back to 1: culled again. A hidden item is culled the same way (hundreds of map armouries per second in the `TFVIS` summaries: `culled=0/900`).
- Item 4: `TFVIS` summaries per client per second, for example `traces=1325 cachehits=1575 budgethits=0` with 2 players and about 1000 items (budget hits 0).
- Item 6 (lighting, `mpA2.txt`): `tf_test_dynlight 512` near client 2 adds the shadow traces (41 to 44 traces per hidden pair against 32), but no shadow point of the test spot fell in the host's sight (the map geometry), so the live `ShadowOnly` send and the screenshot pairs of the lighting were **not** exercised; the decision and the draw skip are code-only. A hidden shooter's muzzle flash is made on the client (`TFFLASH remote ent=2 type=10 ...` for each of 8 shots of client 2 fired while the host did not draw him).
- Not done: screenshot pairs for the lighting (item 6), a measured pop-in check while stepping out from a corner, and a release-build multiplayer run (the release build compiles and is the same code without the dev commands).

## Merge (2026-11-30)
P13p was approved and merged (`tf-base-66`). The human allowed merging P13q once its tests pass: fork PR #68 retargeted to master and merged, tag `tf-base-67` (`b8d678e`); the gitlink of this PR is bumped to it.
