# Implementation plan - 104. P15dd.2 Every zoomed weapon 15 % slower

Phase: PLAN (awaiting the human's approval; no code written).
Design: `architecture-design.md` (same folder). Feature F85. Decisions D4 / Q2.

## Branch / PR plan

- Worktree `D:\big-projects\hl-p15dd2` (own dist, never `D:\big-projects\hl\dist\x64`; `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`).
- PrimeXT fork: branch `tf/p15dd2-zoom-speed` from the latest `tf-base-N` tag, PR into the fork's `master`, merge, tag `tf-base-N+1`.
- `hl`: branch `features/p15dd2-zoom-speed`, PR into `main` bumping the `game/primext` gitlink; also this plan folder. Task 103 runs in
  parallel: only the files below are touched (no crosshair code; `tf_weapons_selftest.cpp` edits are limited to the listed lines and one new
  test function, to keep merges with 103 trivial).
- After the work, verify the main checkout's `.git/modules/game/primext/config` `core.worktree` is still `../../../../game/primext`.

## Changes (paths under `game/primext/`)

1. `game_shared/weapons/tf_speed.h`, `tf_speed.cpp`
   - Add `kZoomSpeedFactor = 0.85f`, `constexpr ZoomedSpeed( float )` (x 0.85, floored at `kMinMaxSpeed`, NaN -> floor) and
     `ZoomPenalty( float weightPenalty )`.
   - Remove `kScopeZoomExtraPenalty`. Update the `kRunThreshold` comment and `static_assert` (walk 68.75 < 75 < the slowest run, the zoomed
     7.0 kg AWP, 103.1 u/s). `kRunThreshold` stays 75.
2. `game_shared/weapon_context.h`
   - `virtual bool SlowsAsZoomed() const { return false; }`; `ExtraSpeedPenalty()` non-virtual =
     `SlowsAsZoomed() ? tf_speed::ZoomPenalty( PenaltyFromWeight( WeightKg() + AttachmentWeightKg())) : 0`; `GetSpeedPenalty()` unchanged
     in form; update the P14c comment.
3. `game_shared/weapons/tf_scoped_weapon.h`: `CScopedWeaponContext::SlowsAsZoomed() const override` = `IsZoomed()` (AWP, Scout, AR-10, Dragunov, AUG A3).
4. `game_shared/weapons/tf_gun_weapon.h`, `tf_gun_weapon.cpp`: replace the `ExtraSpeedPenalty` override with `SlowsAsZoomed() override` = `IsMountZoomed()`; drop the `tf_attach_zoom` include.
5. `game_shared/weapons/awp.h/.cpp`, `scout.h/.cpp`, `ar10.h`, `dragunov.h`: delete the `ExtraSpeedPenalty` overrides; the helpers
   `<w>::SpeedPenaltyFor( bool zoomed )` keep their signature, body = `wp + ( zoomed ? tf_speed::ZoomPenalty( wp ) : 0 )`.
   Sniper accuracy thresholds (`*_MOVE_SPEED`, still 10) untouched (AC8).
6. Test-build meter (`CMeterWeaponContext`, located by grep in `game_shared/weapons/` / `server/game.cpp`): `SlowsAsZoomed() override { return false; }`.
7. Delete `game_shared/weapons/tf_attach_zoom.h`, `tf_attach_zoom.cpp` and their CMake / source-list entries (grep `tf_attach_zoom` across `CMakeLists.txt`, `*.cmake`).
8. `TACTICAL_FORCE.md`: replace the fixed zoom-extra text with the 0.85 rule and the table of AC2 speeds (the project-wiring text in CLAUDE.md / agent blocks
   is the human's to keep in sync; I will list the sentences to change in the PR rather than edit the speed paragraph wording unasked).
9. No change to `server/player.cpp` or `client/weapon_predicting_context.cpp`: both already call `GetSpeedPenalty` (AC6, AC7); verified by reading, and by the `TFSPEED` log run.

No FGD change (no weapon added). No DB, no env variables, no wire / `tf_version.h` change.

## Test cases

New `TestZoomedSpeedRule()` in `client/tf_weapons_selftest.cpp`:
- `ZoomedSpeed`: 147.5 -> 125.375; 100 -> 85; 80 -> 68.75 (floor branch); 68.75 -> 68.75; NaN -> 68.75.
- `ZoomPenalty( 0 )` = 22.125; `ZoomPenalty( huge )` = 0; a very heavy weapon weight: zoomed speed == 68.75, never below (AC3).
- Live contexts (client-layer harness of `scope_selftest.cpp`), zoomed and not: zoomed `SpeedFromPenalty( GetSpeedPenalty())` == `ZoomedSpeed( unzoomed )`
  and matches +-0.2: Scout 113.9, AR-10 111.0, Dragunov 110.4, AUG A3 112.6, AWP built-in 103.1 (AC1, AC2).
- Six ACOG guns with `m_attach` = ACOG, FOV 55: M4A1 / MP5 113.1, SG 552 112.2, Galil 109.9, MP7 117.3, TMP 118.2 (weight of the ACOG included first).
- Not zoomed, every registry weapon == `SpeedFromPenalty( PenaltyFromWeight( weight ))` (AC4); ACOG gun with scope not zoomed: no extra.
- Run threshold: walk 68.75 < 75 < min over all registry weapons unzoomed and every zoomable weapon zoomed, ACOG weight included (AC5).
- Meter: zoomed `ExtraSpeedPenalty() == 0`.
- Branches: zoomed / not zoomed, `SlowsAsZoomed` true / false (scoped, mounted, meter, plain gun), floor hit / not hit, NaN.

Compile-time: removing the `virtual` on `ExtraSpeedPenalty` makes any leftover override a build error (by design).

## Existing tests touched (approved by the human 2027-01-02, "Approve")

`client/tf_weapons_selftest.cpp`: AWP zoomed 748-750 (-> 103.1); AR-10 1073 (-> 111.0); Dragunov 1318 (-> 110.4); 1788 run-threshold check (new slowest
run); 1905 `kScopeZoomExtraPenalty` check (-> `kZoomSpeedFactor` check); 1920-1921 zoomed penalties (new values); Scout 2968 (-> 113.9).
`client/tf_weapon_attach_selftest.cpp` 663 `TestAcogWeight` (equal-extra check -> "an ACOG gun zoomed runs at 0.85 x its unzoomed speed, like the AUG A3").
`client/tf_meter_selftest.cpp` 246 and `server/game.cpp` 2848: unchanged in meaning, compile only. Line numbers are from origin/master and will be re-located by content.

## Verification

- `scripts\build-game.bat x64` (real) and `scripts\build-game.bat x64 test`, both clean; self-tests via the test build's existing self-test run.
- Short test-build run (SP map, then a listen server with a second client): `TFSPEED` log shows the new maxspeed at zoom and unzoom for the Scout, the AUG A3 and one ACOG gun; reload / holster / death return the normal speed (AC7). No rubber-banding check beyond the log is needed (same function both sides).
- Real-build smoke run via `scripts\smoke-map.bat`.

## Database impact

None. New environment variables: none.
