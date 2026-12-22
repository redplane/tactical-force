# P15ce.7: A diagonal walk is as slow and as silent as a straight walk: implementation plan

Developer, 2026-12-23. Design APPROVED (Q7.1 SP silent too, Q7.2 client input only), plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce7-diagonal-walk-silent` from `tf-base-323`; hl branch `features/p15ce7-diagonal-walk-silent`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/weapons/tf_speed.{h,cpp}`: `WalkCommandScale( inputMagnitude, walkTop )`, `FootstepHeard( onLadder, speed2d )`.
- `client/input.cpp`, `client/input_xash3d.cpp`: after the walk key's per-axis scaling, `forwardmove` and `sidemove` are multiplied by `WalkCommandScale( hypot( forwardmove, sidemove ), cl_forwardspeed * cl_movespeedkey )`.
- `game_shared/playermove.cpp`: `PM_PlayStepSound` uses `FootstepHeard` whatever `pmove->multiplayer` says (the `mp_footsteps` switch stays multiplayer-only); test build line `TFSTEP p= speed= played= fm= sm= cmd= ground= vz= base=` on the server.
- `client/tf_weapons_selftest.cpp`: new checks in the tf_speed test (walk scale and footstep rule).
- `TACTICAL_FORCE.md` speed section. hl: the "Real-life movement speed" convention bullet in `CLAUDE.md` and the three agent wiring blocks.
- No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

`tf_weapons_selftest`: straight walk 68.75 -> 1; diagonal 97.2 -> 0.7071 (result 68.75); 30 and 68 (partial input) -> 1; 0, negative, NaN, +inf -> 1; walk top 0, negative, NaN, +inf -> 1; the capped diagonal is below the run threshold; `FootstepHeard`: ladder always, 75 silent, 75.1 heard, 68.75 / 49.1 / 0 silent, 81.9 and 147.5 heard, NaN silent.

## Existing tests touched

None.

## Result (2026-12-23)

- Self-test: 12 new checks PASS; `tf_weapons_selftest` 1304 passed, 4 failed: the 4 failures are the known pre-existing P13l / P13p log-capture checks (the TFDATA warning moved to `Con_DPrintf` in P15bz.1), unrelated (`evidence/selftest-lines.txt`).
- Flat room (`tf_breaktest`), real input (`+speed` with `+forward` / `+back` / `+moveleft` / `+moveright`), server line `TFSTEP`:
  before the cap (input change taken out for one run): every diagonal walk 96.2 u/s, footsteps heard (`played=1`); after: 67.9 u/s for the four diagonals (straight 68.0), `played=0` in single-player (`evidence/summary-before-sp.txt`, `summary-after-sp.txt`) and in a listen server (`summary-after-mp.txt`); the run is unchanged and heard. Screenshot with `cl_showpos 1`: `velocity: 67.79` on a diagonal walk (`evidence/sp-diagonal-walk-showpos.jpg`).
- Observation, not changed: starting a diagonal walk from rest shows one acceleration overshoot sample (79.6 u/s once in the listen-server run, 127 before the cap) and on one spot of `de_dust2_cz` (the spawn area, a rightward diagonal) the server measured a steady 76.1 u/s for a 67.9 command with no vertical velocity or base velocity: a terrain / player-move effect that also shows in straight walks there (69.9) and in the run (195 u/s for a 147 command, before and after this change); the command itself is capped (`cmd=67.9`). It is outside this task and is reported to the human.
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
