# P12l implementation plan (bug fix; gates pre-approved, plan and implementation in one pass)

Branches: fork `tf/p12l-crosshair-vanish-on-fire` from tf-base-34 (PrimeXT PR #35, merged, tag `tf-base-35`); hl
`features/p12l-crosshair-vanish-on-fire` (gitlink bump, plan, evidence). Base: fork `master`, hl `main`.

## Reproduction and root cause
Suspects checked and cleared (per-frame trace `tf_spread_debug 4`, dev build of tf-base-34 plus the trace):
- P12g recoil / Settle spread / fuser networking: only the AWP has a kick; the trace shows finite spread and px for USP, Colt, M3 in every state
  (standing, running, jumping, ducking); max gap is the CS cap (15 units = 38 px at 1200p), nothing NaN, negative, inf or off screen.
- P12i shoot-animation gating: not read by the crosshair (visibility depends on weapon, HUD hide bits, dead, zoom, scope only).
- P12j/P12k panel drawing: the crosshair sets its own render mode, texture and colour every frame; draws fine after ammo changes.
- AWP: hidden at the hip and under the scope overlay by design (P11o, `hideHipCrosshair`); a shot also unscopes for the bolt time. Unchanged.
- SP and listen server (client B, cl_lw 1): vis=dynamic on every frame, `have=1 profile=1`, no `Host_Error`.
**Proven cause:** on every shot `DrawBody` dipped the alpha by 40 (130 -> 90, floor 78 = 60 %) while the muzzle flash lights the whole scene for one
frame. Screenshots on consecutive frames after a shot: frame 1 (flash) the green line is (150,205,103) on (225,200,150), almost no contrast; the
following frames are dimmer than rest and the dot ring is lost (E1, E3). Held / repeated fire keeps it at the floor. Second contributor: a saved
`tf_crosshair_alpha 60` (the P12k finding) is dimmed to 36 by the same dip; client B of the listen test still had alpha 60 in its config.

## Changes (fork)
- `client/crosshair_math.h/.cpp`: pure `StepFrame( FrameState&, FrameIn, FrameOut& )` (all inputs finite and clamped, gap and radius capped at
  kMaxGap + user gap, damaged state repaired, **no alpha dip**, outline forced for `kFireHold` = 0.15 s after a shot), `FrameIsValid`, `FiniteOr`.
- `client/hud_crosshair.cpp`: DrawBody uses StepFrame; invalid frame = not drawn, state reset, logged; `tf_spread_debug 4` per-frame trace.
- `client/crosshair_selftest.cpp`: 31 new checks. `TACTICAL_FORCE.md`: P12l section.
- hl: gitlink -> tf-base-35, this folder.

## Test cases (`tf_crosshair_selftest` 112 = 81 old + 31 new; other suites unchanged and pass)
- Firing, per weapon (hkusp, coltpython, awp, m3) x 3 styles x 3 resolutions x 6 modes (standing clicks, standing held, running clicks, running
  held, airborne held, ducking clicks) x 400 frames: every frame valid (finite, on screen, alpha > 0), alpha never dips, outline on every shot frame.
- Moving + firing (USP lines): running widens the gap, running + firing never narrower, outline on the shot, recovery to the rest gap after stopping;
  Colt circle expands on the shot and recovers.
- Hostile inputs: spread NaN / inf / -inf / negative / 1e30 / 0; dt NaN / inf / negative / huge / 0; a NaN / inf state is repaired.
- `FrameIsValid` rejects alpha 0, off-screen gap, NaN radius, alpha level out of range, unset frame. Outline off at rest, on after a shot, off after
  the hold, not forced when dynamic is off.
- Existing tests touched: none. Database / env vars: none.

## Evidence (`evidence/`, crops only; per-frame geometry in E6)
Dev build, `fy_dust_c11`, 1920x1200 windowed, scripted cfgs (git-ignored `.tools/p12l/`): standing clicks, standing held, running (+forward +moveleft)
clicks and held, stop and recover, jump + fire, for USP, Colt, AWP (hip and zoomed), M3; SP and listen server with a second client (960x540).
E1 / E3 before (tf-base-34), E2 / E4 after: crops of the crosshair on the running-and-firing frames. E5: client B on the listen server.
E6: per phase frames, gap min..max, circle max, alpha min, outline frames, shots, invalid frames (0 everywhere).
Notes: M3 is at the 38 px gap cap even standing (its 0.0675 cone exceeds the CS cap; unchanged P10b design), so it does not visibly contract;
AWP shows no dynamic crosshair at the hip or scoped (design, P11o).
