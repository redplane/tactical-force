# P15ce.5: Switching weapons while zoomed drops the zoom before the holster: implementation plan

Developer, 2026-12-22. Design APPROVED, plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce5-scope-off-on-holster` from `tf-base-320`; hl branch `features/p15ce5-scope-off-on-holster`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/weapons/tf_scoped_weapon.{h,cpp}`: `CScopedWeaponContext::OnHolsterStart()` override: zoomed -> FOV 0 and `TFSCOPE zoom=0 (holster start)`; resume 0; then the base no-op. Shared code (server, client prediction, bots, SP and MP).
- `server/game.cpp` (test build): `tf_test_weaponanim <client#> scopedgive <weapon_class> | scopedzoom | scopedcheck <0|1> [label]`.
- `TACTICAL_FORCE.md`: scope section bullet.
- No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

`tf_test_weaponanim` scoped stages, per weapon (`weapon_awp`, `weapon_scout`, `weapon_dragunov`, `weapon_ar10`, `weapon_aug`): give it with a USP, zoom, check zoomed, select the USP, check FOV 0 in the same frame and 6 frames later, `TFSCOPE zoom=0 (holster start)` logged before `TFWANIM holster`; cancel case: reselect the AWP during the holster, it redeploys unzoomed.

## Existing tests touched

None.

## Evidence

Test build, scratch `TF_LOADOUT_DIR`: SP and MP (`+maxplayers 4 +tf_mode classic`) runs of the stages above; screenshots of the select frame and of the first frame of the holster; real-build smoke SP and MP.

## Result (2026-12-22)

- SP and MP: all five scoped weapons PASS (zoomed 40 / 55 -> FOV 0 in the same frame as the switch, `TFSCOPE zoom=0 (holster start)` then `TFWANIM holster`, then the USP draw); the cancel case PASS in both (`evidence/sp-engine.log`, `mp-engine.log`).
- Screenshots: `evidence/sp-1-zoomed-at-switch.jpg` (the switch frame, the client still shows the scope for that one frame) and `sp-2-holster-seen-no-scope.jpg` (the next frame: no scope, the AWP visible in its holster).
- Deviation: the `cl_lw 0` cvar is set in the SP run so the server runs the forced zoom press (the stage drives the server side); the shared code path is the same under prediction.
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
