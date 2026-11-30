# P13h - implementation plan (developer, 2026-11-30)

Authorised by the human ("Do it", relayed by the coordinator); no plan-approval stop. `description.txt`: the DRAFT paragraph was replaced by a change note.
Fork branch `tf/p13h-back-fit-crouch-jitter` from `tf-base-58`, PR into `master`, tag `tf-base-59`; hl branch `features/p13h-back-fit-crouch-jitter`.

## Changes (fork `game/primext`)

| Path | Change |
|---|---|
| `client/render/tf_stair_hull.h` (new) | `tf_stair::ShouldReset` (H1) |
| `client/render/tf_gait_mask.h` (new) | `tf_gait::BuildGaitWeights` (gait bones by ancestry), `UpperWeights`, `BlendWeights` (H8) |
| `client/render/gl_studio.h` | `mstudiolerp_t::stairhull`, `stairhold`; `m_flTfStairIn`; public `StudioPoseReference`, `StudioPoseSequence0`, `StudioPoseLayers`, `StudioBackWeaponSling` |
| `client/render/gl_studio_draw.cpp` | stair smoothing resets on a hull change and holds off 0.3 s; the gait layer is not blended on a snap frame; `StudioSetupBones` / `BlendSequence` use `tf_gait`; upper-body fades never touch the legs; the posing functions (they set `RI->currentmodel` and `m_pStudioHeader`, which `CBaseBoneSetup::GetAnimSourceData` reads); `StudioBackWeaponSling` (the per-frame root, the solver request, `tf_backweapon_debug 4` `TFBACK sling`); `tf_anim_debug` 1 and 2 (`TFANIMDBG`) |
| `client/tf_back_fit.{h,cpp}` | `Frame`, `SkinFrame`, `FindSlingAnchors`, `TorsoFrame`, `ComputeWeaponAxes`, `SlingRoot`, `Relief`, `PoseCtx`, `MeasureSling`, `SolveSling` |
| `client/tf_back_weapon_draw.{h,cpp}` | `tf_anim_debug` cvar; dev command `tf_dev_backweapon_solve [all\|<code>]`, `backweapon_rows.txt`, the session override of a solved row |
| `game_shared/weapons/tf_back_weapon.{h,cpp}` | `SlingRow`, `SlingFor/SlingCount/SlingAt`, the eight rows (written by the in-client solver) |
| `game_shared/weapons/tf_player_anim.{h,cpp}` | `OtherStanceReload` |
| `server/player.{h,cpp}`, `server/client.cpp` | hull-change snap (`m_fTfSnapPending`, set in `StartFrame` by `TF_NetSnapFrame` because `SV_PrepWorldFrame` clears `EF_NOINTERP` before the snapshot of the frame in which `PostThink` ran); reload stance swap; no `EF_NOINTERP` on a shot or a reload start |
| `client/tf_player_anim_selftest.cpp`, `client/tf_weapons_selftest.cpp` | `TestStairHull`, `TestReloadStanceSwap`, `TestGaitMask`, `TestUpperBlendMask`, `TestSlingLive`, `TestSlingRows` |
| `TACTICAL_FORCE.md` | the sling, the criteria and results, stair smoothing, the gait mask, `tf_anim_debug` |

No `delta.lst`, no engine, no FGD change (no new weapon). No database, no environment variable. New cvar `tf_anim_debug`; new dev command `tf_dev_backweapon_solve`.

## Findings that changed the design text

- **EF_NOINTERP never reached the clients from `PostThink`** (the P13g reload-start flag and every shot flag too): `SV_PrepWorldFrame` clears it before the frame is sent, and usercmds (so `PostThink`) run before it. The hull-change snap is therefore set in `StartFrame`.
- **A remote player's origin is interpolated by the engine over the lerp window** so the 18-unit step arrives over several frames even with the snap; the stair smoothing is held off 0.3 s after a hull change.
- **`CBaseBoneSetup::GetAnimSourceData` reads `RI->currentmodel` and the renderer's `m_pStudioHeader`**, and a player is drawn with `IEngineStudio.SetupPlayerModel( index )`, a different `model_t` from `parent->model` (whose animation data read as garbage). Posing outside the draw path must set both.
- **Measured against the architect's criteria, the two-point sling does NOT meet section 3.4** (details in `evidence/`). It is a large improvement when crouched (P13g: median 5 to 7, P90 9 to 14), but the reference-pose gaps (median 1.3 to 3.1, P90 2.9 to 5.7, blade-contact gap down to -0.95), the crouched `gapMin` (down to -2.7), and the right-arm clip (up to 1.9) stay outside the limits. Reported; the human then approved merging with the criteria unmet (2026-11-30), the back fit moves to P13i.

## Tests

Existing tests: none changed. New: see the table above (self-test commands `tf_player_anim_selftest`, `tf_weapons_selftest`). Regression runs: `tf_anim_debug 2` logs, tf-base-56 (worktree build with the log only) vs P13h, single-player third person and a listen server with a second client, `cl_lw 0` and `cl_lw 1`.

## Known failures (human decision: merge now, fix the back fit in P13i)

The 17 `TestSlingLive` checks and the `TestSlingRows` FAMAS/AUG/AR-10 `bladeShift < 0` check are reported as `KNOWN-FAIL P13i <name>` through `CheckKnownFail` (in both self-test files), keep the measured values in the output (`TFBACK fit`), and are counted as `known-fail`, not `failed`. P13i removes `CheckKnownFail`. Open for P13i: the unmet section 3.4 criteria, the `PickGait` 135 u/s walk/run flip, the garbled P13g `TFBACK tri` ALERT line (`%%` followed by letters).
