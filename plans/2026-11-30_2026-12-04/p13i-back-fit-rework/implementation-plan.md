# P13i - implementation plan (developer, 2026-11-30)

Fork `tf/p13i-back-fit-rework` from `tf-base-59`. hl branch `features/p13i-back-fit-rework`. **STOPPED, NOT MERGED**: the I5 criteria cannot be met (see `evidence/`).

Implemented: the probe rest (`BuildProbes`, `RestOnProbes`, `SlingRoot2`, `MeasurePlaced`, `SolveSling2`, `MeetsHard`, `MeetsSnug` in `client/tf_back_fit.{h,cpp}`), `SlingRow2` (`tf_back_weapon.{h,cpp}`), the pose set (`StudioBuildPoseSet`, 48 poses with pitch -45/0/+45), per-frame rest with 0.05 s smoothing in `StudioBackWeaponSling`, the solver command writing `SlingRow2`, `PickGaitHysteresis` (run > 150, walk < 120) used by `SetAnimation`, the client `ALERT` fix (`Con_Printf( "%s", ... )`), `CheckKnownFail` and `bladeShift` removed, tests `TestSling2Rows`, `TestProbeRest`, `TestPickGaitHysteresis`, `TestAlertVerbatim`, `TestSlingLive` (rewritten to the I5 criteria and to pin the rows to the solver).

Self-test result: all suites 0 failed except `tf_player_anim_selftest` `TestSlingLive` (21 failures: the I5 criteria per weapon and the solver rows are infeasible).
