# P12n evidence
Rest gap = pellet spread at 10 m, fired gap = pellet spread at 60 m, ratio 6 in each movement state (px at 1920x1200, 1 unit = 2.5 px).
- E0: all self-test suites (dev build): 0 failed (trigger suite run after `give`, as in P12m).
- E1: M3 per-phase gap, `tf_spread_debug 4`. REST then FIRE per state: standing 10 -> 60, ducking 5 -> 30, running 15 -> 88 (ratio 1.46 at 230 u/s: 14.6 x 6), airborne 20 -> 120. `gm=range`, `invalid=0`.
- E2: USP and Colt, same phases: unchanged vs P12l E6 (USP stand 16..23, Colt 17..31), `gm=spread`.
- E3: JPEG crops (330x330 centred, quality 85). `E3-before-*` = tf-base-36 behaviour (M3 profile forced to Spread): a fixed 38 px gap. `E3-after-*` = this change. Standing: rest, shot frame, +0.3 s, +0.875 s, +1.0 s. States: ducking shot, running shot, airborne shot, circle style at rest, circle style shot.
- E4: listen server, client B at 960x540, `cl_lw 1` and `cl_lw 0`: standing 5 -> 27 px on both paths; running 5..41 / 39 (spread of the following USP weapon switch at the phase end is `gm=spread`).
- E5: no `Host_Error` and no `TFCROSS invalid frame` in any log. Release and dev x64 builds clean.
