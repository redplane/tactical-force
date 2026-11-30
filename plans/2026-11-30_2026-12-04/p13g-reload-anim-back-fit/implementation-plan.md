# P13g - implementation plan (developer, 2026-11-30)

Authorised by the human (relayed by the coordinator); no plan-approval stop ("the human wants the result"). `description.txt`: the DRAFT line was replaced by a change note.
Fork branch `tf/p13g-reload-anim-back-fit` from `tf-base-56`, PR into `master`, tag `tf-base-57`; hl branch `features/p13g-reload-anim-back-fit`.

## Changes

| Path | Change |
|---|---|
| `game_shared/weapons/tf_player_anim.{h,cpp}` | `HasReloadPose`, `SequenceSeconds`, `ReloadFramerate`, `RetimeFramerate`, rate clamps |
| `game_shared/weapons/tf_shotgun_reload.h` | `PlannedDuration` |
| `game_shared/weapon_context.{h,cpp}`, `weapons/m3.cpp` | `StartReloadPose` / `RetimeReloadPose` / `EndReloadPose`; `DefaultReload` and the M3 use them; `Holster` cancels; the M3 retimes when the pump starts |
| `server/player.{h,cpp}` | `m_flTfReloadPoseEnd`, `TF_StartReloadPose` / `TF_RetimeReloadPose` / `TF_EndReloadPose`; the hold rule no longer needs the activity or the sequence to be unfinished (a jump keeps the pose) |
| `game_dir/delta.lst` | player `framerate` multiplier 64 -> 256 |
| `client/tf_back_fit.{h,cpp}` (new) | CPU skinning of body and weapon, the body surface rasterised from the triangles, `MeasureSurface` (gapMin / median / P90 / contact), `Measure`, `MeasureShape` (axis, extents, arm clip) |
| `client/tf_back_weapon_draw.cpp`, `client/render/gl_studio_draw.cpp` | the sequence-dependence fixes (below); `tf_backweapon_debug 4` prints `TFBACK fit` / `shape` / `tri` per slot after a 2 frame settle |
| `game_shared/weapons/tf_back_weapon.cpp` | the eight solved rows, the default row, the dev-primary row, the method comment |
| `client/*selftest*.cpp`, `TACTICAL_FORCE.md` | new cases; docs |

## Decisions and findings

- **Reload pose:** every class has one; the rate is `sequence seconds / reload time`, so the pose ends with the reload (log: `TFPANIM reload start ... rate=`, `reload end why=done t=`).
- **Sequence-dependent back-weapon results (the discrepancy):** `tf_dev_backweapon_ofs/ang` were global and sticky (now scoped by `tf_dev_backweapon_id`, 0 = none); a swap leaked the renderer instance and reused cache state (now one back entity, so one instance, per player slot AND weapon id); the debug timer and buffers were shared (now per slot, measured only after 2 stable frames). Result: the same weapon measures the same in three different orders (gaps within 0.1 u).
- **Placement target** (human, 2026-11-30, the last correction): right half of the back, long axis from the right shoulder blade toward the butt, muzzle up, stock toward the spine, flat against the back. Solved offline on the posed `terror.mdl` triangles (stock end at the butt point, slide for the head and knee limits, lean 8 to 25 degrees, tilt and roll searched for the smallest P90 gap, back-slide to a 0.5 u nearest gap), verified in game with the same measurement.
- **Simplifications against the design (reported):** the measurement frame is the player frame (yaw only, back normal = -x) instead of the torso frame `T`/`N`; no `Solve` in the client (the solver is a Python script run on the dev install, kept out of the repo); no `tf_dev_backweapon_solve` command; no per-pose rows. Depth is measured along -x, so a gun that follows the sloped back reads deeper than its thickness (the design measures along the local normal).

## Tests

`tf_player_anim_selftest` `TestReloadPoseClasses`, `TestReloadRate`, `TestReloadPoseSimulation`, `TestReloadRateLive`; `tf_weapons_selftest` `TestShotgunPlan`, `TestBackFitMath` (`Measure` on synthetic plates). No existing test changed.
Smoke: SP reload runs for every weapon (tactical, empty), the M3 (full, interrupted by Fire, crouched), a switch and a jump during a reload; the order check; the pose check; release build and `smoke-map`.

## Database / environment

No database, no environment variable. Cvar: `tf_backweapon_debug 4`; dev cvar `tf_dev_backweapon_id`.
