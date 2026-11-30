# P13j - implementation plan (developer, 2026-11-30)

Fork `tf/p13j-back-weapon-simple` from `tf-base-59`, tag `tf-base-60`; hl `features/p13j-back-weapon-simple`. The session restarted once during the work; the uncommitted state was reviewed and finished.

## Changes (fork `game/primext`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_back_weapon.{h,cpp}` | `SlingRow` out; `Placement` gets a `slot`; `PlacementFor( id, slot )`, `HasOwnPlacement( id, slot )`; `kBackSlots` = 2, `AssignBackSlots`, `BackSlotId`, `MakeTag( id, slot )` / `TagSlot`; eight hand-tuned rows |
| `client/tf_back_weapon_draw.{h,cpp}` | sling/solver/rows file out; `kBackSlots` entities per player; `tf_dev_backweapon_print`, `tf_dev_backweapon_start <code> [outward]` |
| `client/tf_back_fit.{h,cpp}` | cut to skinning, `ComputeWeaponAxes` (tuning aid), the region surfaces and `PenetrationGapMin` (the P13g `Measure`/`MeasureSurface` stay for `TestBackFitMath`) |
| `client/render/gl_studio_draw.cpp`, `gl_studio.h` | hook back to `Bomb` x `Placement`; `TFBACK pen` replaces the fit/shape lines; the back entity skips the frustum cull of its sequence box (the P90 vanished); the sling function out |
| `client/r_view.cpp` | dev cvars `tf_dev_cam_yaw` / `tf_dev_cam_pitch` (`TF_DEV_TESTS`): orbit the third person camera for the screenshots |
| `game_shared/weapons/tf_player_anim.{h,cpp}`, `server/player.{h,cpp}`, `client/utils.cpp` | ported from the P13i commit 624ed57: `PickGaitHysteresis` (120/150) with `m_tfLastGait`; client `ALERT` prints via `Con_Printf( "%s", ... )` (`Original-fix:` trailer) |
| `server/player.cpp` | `TF_BackWeaponId` uses `AssignBackSlots` (slot 0 only) |
| both self-test files | removed: `CheckKnownFail`, `TestSlingLive`, `TestSlingRows`; new: `TestBackPenetration`, `TestBackSlots`, `TestPickGaitHysteresis`, `TestAlertVerbatim` |
| `TACTICAL_FORCE.md` | back-weapon section rewritten; the two-slot note (where the second network field would go); gait hysteresis and ALERT |

hl: gitlink to `tf-base-60`; `CLAUDE.md` and the architect/developer wiring blocks (convention: Placement row, p_ model, dev aids, screenshots); `architecture.md` notes (committed with this PR); `evidence/`.

No database, environment variable, FGD (no new weapon) or network change. Two back slots: only slot 0 exists; a second slot would be another 5-bit delta field next to `playerclass` (see TACTICAL_FORCE.md).

## Tests

Existing tests removed (confirmed by the human's simplification): `TestSlingLive`, `TestSlingRows`, `CheckKnownFail`. `TestBackWeapon` / `TestBackAnchor` unchanged. New `TestBackPenetration` (gapMin >= -1.0 vs torso, head, right arm; idle, run, crouch, crouch-walk, jump; all eight; plus a torso footprint within 10 u so it cannot pass vacuously), `TestBackSlots`, `TestPickGaitHysteresis`, `TestAlertVerbatim`.

## Rows

Starting rows from `tf_dev_backweapon_start`, moved outward until the worst penetration gap was >= -0.3 in all five poses, then judged on screenshots (behind-right and right side, standing and crouched): see `evidence/E3-rows.txt`. Screenshots are not committed (paths in the PR).

## Follow-up P13j2 (tf-base-61): the guns stood off the back

Human: "the space between player back and weapon real model is big, the back weapon does not lean toward players back". The P13j rows had been moved outward until no pose penetrated (nearest gaps 0.3 to 1.7 u, but the flat side was not against the back: mean gaps up to 6 u).
Fix: `tf_dev_backweapon_fit <code> [gap]` (dev) turns each gun's thin axis parallel to the back's normal under it and moves it in to a nearest gap of 0.5 u (P90: 0.85, so its crouch sink stays within -1.0), in the standing idle reference pose. Self-tests: standing idle nearest gap 0 to 1.0 u and flat side within 10 degrees (the 10 u ceiling is gone); the mean gap over the torso-overlapping part is printed as information; the other poses keep `gapMin >= -1.0`. Result: nearest gaps 0.16 to 0.68, flat side 0.2 to 3.1 degrees, mean gaps 2.7 to 5.6 u (a straight gun on a curved back). `evidence/F1`, `F2`. Screenshots (not committed): right-side and behind-right standing per weapon, before/after for the MP7 and AWP.
