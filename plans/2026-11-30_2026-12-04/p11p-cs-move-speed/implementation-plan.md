# P11p implementation plan: Counter-Strike movement speed (base 250 minus weapon penalty, floor 120)

Status: PLAN ONLY, awaiting human approval. Design: `architecture-design.md` revision 2 (human approved 2026-11-29).
Author: developer agent, 2026-11-29.

## Branch / PR plan
1. Fork `redplane/PrimeXT`: branch `tf/p11p-cs-move-speed` from tag `tf-base-21`; PR into fork `master`; merge; tag `tf-base-22`.
2. `hl`: branch `features/p11p-cs-move-speed` from `main` (P11n is merged, PR #31); bump gitlink `game/primext` to `tf-base-22`; PR into `main`.
   Not stacked. P11o later starts from `tf-base-22`.
Engine submodule is never touched.

## Changes (fork, paths under game/primext/)
- NEW `game_shared/weapons/tf_speed.h`, `tf_speed.cpp` (pure, both DLLs; picked up by the existing
  `file(GLOB WEAPONS_SHARED_SOURCES ...)` in `server/CMakeLists.txt:99` and `client/CMakeLists.txt:89`, so no CMake edit is expected;
  CMake is re-run to confirm the glob sees them).
  - `kBaseMaxSpeed = 250`, `kMinMaxSpeed = 120`, static_assert as in the design.
  - `SpeedFromPenalty(p)`: NaN or negative -> 0; result = clamp(250 - p, 120, 250); +inf -> 120.
  - `EffectiveMaxSpeed(alive, observing, hasActiveWeapon, penalty)`: !alive or observing -> 0; no weapon -> 250; else SpeedFromPenalty.
- `game_shared/weapon_context.h`: add `virtual float GetSpeedPenalty() const { return 0.0f; }` to `CBaseWeaponContext`.
- `game_shared/weapons/hk_usp.h`, `colt_python.h`, `tf_dev_primary.h`: comment only (penalty 0, cites [RGD] USP/DEAGLE_MAX_SPEED = 250).
- `server/player.cpp` `CBasePlayer::PostThink`: right after `ItemPostFrame();` compute
  `EffectiveMaxSpeed(IsAlive(), IsObserver(), m_pActiveItem != NULL, penalty)`, where penalty comes from the active item's
  `CBasePlayerWeapon::m_pWeaponContext->GetSpeedPenalty()` (null-safe; a non-context item counts as 0). If different from `pev->maxspeed`,
  call `g_engfuncs.pfnSetClientMaxspeed(edict(), v)`; with `developer 2` log `TFSPEED max=<v> penalty=<p> weapon=<id>` on change only.
  Dead/observing -> value 0 means "no clamp"; call with 0 only on a change.
- `client/weapon_predicting_context.cpp` `CWeaponPredictingContext::PostThink`: after the `currWeapon` block (also when no weapon or dead)
  set `m_playerState.maxSpeed = EffectiveMaxSpeed(playerAlive, observing?, currWeapon != nullptr, currWeapon ? currWeapon->GetSpeedPenalty() : 0)`
  before `WritePlayerState`. Observing is not in the predicted state (spectators do not run weapon prediction); I will check what
  `deadflag`/`iuser1` is available in `local_state_t` and, if observing cannot be known, treat it as the server does via the
  networked maxspeed 0 (documented in code). Flagged as the one detail to confirm while implementing.
- `client/tf_weapons_selftest.cpp`: new `TestSpeed()` registered in `WeaponsSelfTest_f` (existing cases untouched).
- `TACTICAL_FORCE.md`: section on base speed 250, penalty rule, floor 120, table, deviation from HL 320.

## Changes (hl)
- gitlink bump to `tf-base-22`; `README.md` one line on movement speed; `evidence/` smoke logs under the task folder.

## Test cases (`TestSpeed`, `TF_DEV_TESTS`, `tf_weapons_selftest`; per design 8.2)
- Constants: base == 250, floor == 120, floor < base.
- `SpeedFromPenalty`: 0->250; 40->210; 100->150; 129->121; 130->120; 131->120; 1000->120; +inf->120; -50->250; -inf->250; NaN->250.
- `EffectiveMaxSpeed` (every branch: dead, observing, no weapon, weapon): alive no weapon->250; penalty 0->250; 40->210; 100->150; 500->120;
  -10->250; dead (penalty 0 and 100)->0; observing->0; dead+observing->0; sweep -1000..1000 step 7 stays in [120,250] for a living player.
- Defaults: base `CBaseWeaponContext::GetSpeedPenalty()` is 0 (USP and Colt contexts if constructible in the self-test, else a minimal subclass).
- Branch coverage: the two functions have no untested branch. The PostThink wiring (change-only call, null weapon) is covered by smoke runs
  S2 to S6 (no unit harness exists for the player entity); stated as an untestable-in-isolation area.

## Existing tests touched
None. (`tf_accuracy_selftest`, `tf_crosshair_selftest` must still pass unchanged; if one fails, stop and report.)

## Verification / smoke (logs in `evidence/`)
Clean x64 build with TF_DEV_TESTS (`scripts\build-game.bat`); the three self-tests; S2 to S6 from design 8.3 on `fy_dust_c11`
(smoke check uses `--no-world-lights`) and a listen server with a second client (`+maxplayers 4`, `cl_lw 1` and 0, `sv_maxspeed 200`).
No Host_Error. No lint step exists.

## Database impact
None. No DB diagram.

## New environment variables / cvars
None.

## Open points for the human
- None blocking. Only the client-side "observing" detail above, resolved during implementation without changing the design's behaviour.
