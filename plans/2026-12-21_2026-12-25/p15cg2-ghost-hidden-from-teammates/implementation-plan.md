# P15cg.2: implementation plan

Task: `plans/2026-12-21_2026-12-25/p15cg2-ghost-hidden-from-teammates/`. Approval: the main session approved this plan in advance.
**Requirement change (human 2026-12-24, recorded in description.txt, goal.md, features.md, architecture-design.md):** "I don't want the teammate completely hidden to Rebel, the rebel will see the same
thing as Special force sees". So a Rebel (teammate, spectator, dead, kill-cam watcher) sees a ghost exactly as the Special Force do (not drawn when still, 5-10 % moving, 10 % for 1 s after a knife
attack); the 40 % view is replaced by that rule. The name / health / armour tag at the ghost's head stays (also while he is still), from the Rebel-only `TFTagPos` stream.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15cg2-ghost-hidden-from-teammates` from `tf-base-339`, PR into `master`, tag `tf-base-340`. hl: `features/p15cg2-ghost-hidden-from-teammates`, bumps `game/primext`.

## Changes (fork)
- `game_shared/tf_ghost_rules.{h,cpp}`: `kTeammateOpacity` removed, `RenderAmtFor( Teammate )` = the Enemy rule, new `SendFor` (a Rebel spectator watching a still ghost: `CameraOnly`).
- `server/tf_ghost_server.{h,cpp}` (`Decide` via `SendFor`, `SendDecision::CameraOnly`, log state `camera`), `server/tf_spectate.{h,cpp}` (`WatchedPlayer`), `server/client.cpp` (`AddToFullPack`: CameraOnly entity, renderfx 74, renderamt 0, no gear).
- `game_shared/weapons/tf_occlusion.h` (`kRenderFxTfCameraOnly` 74), `client/entity.cpp` (`HUD_AddEntity` drops it), `client/tf_back_weapon_draw.cpp` (skips it).
- Tag position stream: `game_shared/tf_name_tags.{h,cpp}` (`EncodePos`, `DecodePos`, `HiddenPosFor`, `PosTrack`, `Candidate::cameraOnly`), `server/tf_name_tags_server.cpp` (`BuildPos`, the 20 Hz `TFTagPos` send), `server/user_messages.{h,cpp}`, `client/hud_msg.cpp`, `client/tf_name_tags_client.{h,cpp}` (store, tag at the delayed track position when the entity is not in the packet).
- `server/tf_killcam_server.cpp`: the Rebel stream equals the Special Force stream. `TACTICAL_FORCE.md`.
- No weapon (no FGD / loadout / back / ground rows), no cvar, no env var, no database, no `delta.lst`, no `tf_version.h`.

## Tests
- Changed (Q10, approved; now the Special Force amounts): `client/tf_ghost_selftest.cpp` `TestRenderAmt` (teammate -1 / 26 / 26 / 13), `server/tf_ghost_test.cpp` `tf_test_ghost view` (the two teammate rows: still `NotSent`, running `Faded` 26, striking `Faded` 26).
- New: `TestSendFor`; `tf_nametags_selftest` `TestPosWire`, `TestHiddenPosFor`, `TestPosTrack`, `TestClassifyCameraOnly`, `TestPosStore`; `tf_test_ghost view` Rebel-host rows (same as Special Force; watching a still ghost = CameraOnly); `tf_test_nametags ghostpos <client#>`.

## Results (test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, own dist, de_dust2_cz, `+tf_mode ghost`, `scripts\run.bat` 1600x900)
- `run-a.log`: `tf_ghost_selftest` 86/0, `tf_nametags_selftest` 119/0, `tf_killcam_selftest` 307/0, `tf_occlusion_selftest` 54/0; `tf_test_ghost view` all ok; `tf_test_nametags ghostpos` PASS for the Rebel human (1 ghost listed), a Rebel bot and a Special Force bot (0).
- `run-b.log` + `shots/rebel-teammate-view-sheet.jpg`: Rebel host: still ghost not drawn with the tag (name, health, armour) at his head; control `tf_dev_ghost_reveal 1`; walking 5 %, running 10 %, crouch-moving 5 %, the tag follows; behind a wall no tag (`blocked`).
- `run-c.log` + `shots/special-force-view-sheet.jpg`: Special Force host, unchanged (nothing still, faint moving); no `TFTAGS pos` for him.
- `run-d.log` + `shots/rebel-spectator-sheet.jpg`: dead Rebel in-eye and chase view of a ghost: Special Force view of the body, the camera follows (`state=camera` when still), no tag over the camera (`watched`), `tf_test_ghost view` Rebel host CameraOnly.
- `run-e.log` + `shots/rebel-killcam-sheet.jpg`: kill cam watched by a Rebel: same stream as Special Force (`TFGHOST killcam view=teammate ... cut=`), no tag.
- `smoke-real-build.txt`: real build MP ghost + single-player: quiet engine.log, no Host_Error.
- Note: the first evidence runs followed the original "not sent to a Rebel" design and were redone after the 2026-12-24 change; only the new runs are kept.
