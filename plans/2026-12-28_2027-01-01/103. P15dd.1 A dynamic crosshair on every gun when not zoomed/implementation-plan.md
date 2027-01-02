# Implementation plan - 103. P15dd.1 A dynamic crosshair on every gun when not zoomed

Phase: PLAN (no code yet). Follows `architecture-design.md` (existing-test changes confirmed by the human 2027-01-02, "Approve").

## Branch / PR plan

- Worktree `D:\big-projects\hl-p15dd1` (own dist, never `D:\big-projects\hl\dist\x64`); `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`.
- PrimeXT fork: branch `tf/p15dd1-crosshair` from the latest `tf-base-N` tag (design read `tf-base-508`), PR into the fork's `master`, merge, tag `tf-base-N+1`.
- `hl`: branch `features/p15dd1-crosshair`, PR into `main` bumping the `game/primext` gitlink; carries this plan. Task 104 runs in parallel: only the files below are touched (no edit of speed code; `tf_scope.{h,cpp}` rows are edited only to drop the third value, a one-line per row change, to keep a merge with 104 trivial).
- After the work: check `.git/modules/game/primext/config` `core.worktree` is still `../../../../game/primext` in the main checkout.

## Changes (PrimeXT, paths under `game/primext/`)

1. `game_shared/weapons/tf_scope.h`: remove `ScopeDef::hideHipCrosshair`; fix the header comment (the crosshair no longer reads the row).
2. `game_shared/weapons/tf_scope.cpp`: drop the third value from the six `kScopes` rows and from the row comment line.
3. `client/crosshair_math.h` / `.cpp`: remove `VisState::hipHidden` and its test in `ComputeVisibility` (order otherwise unchanged).
4. `client/hud_crosshair.cpp` `UpdateStock`: drop `vs.hipHidden = ScopeFor(...)`; keep `TF_ScopeOverlayActive()` and `gHUD.m_zoomMode` (D10).
5. `game_shared/weapons/tf_weapon_registry.h`: remove `HidesHipCrosshair`; fix the `HidesCrosshair` comment (Equipment, Shield stay the only class rule, Q3).
6. Self-tests (existing, changes as confirmed):
   - `client/crosshair_selftest.cpp`: delete lines ~179-181 (`hipHidden` cases); remove `hipHidden` at ~359 AUG, 394 AR-10 (now expects `Dynamic` unzoomed), 408 MP7, 519 Dragunov (now `Dynamic`).
   - `client/scope_selftest.cpp`: drop the `hideHipCrosshair` term at ~52, 345, 397, 441, 484.
   - `client/tf_weapons_selftest.cpp`: drop the terms at ~1059/1062, 1136/1139, 1223, 1305, 1396/1399, 2283, 2955, 3049, 4304; AR-10, Dragunov, Scout "class rule" checks become "shows the crosshair"; rewrite ~3340-3358 as "no gun class hides the crosshair when not zoomed; only Equipment and Shield hide it".
   - `client/tf_grenade_selftest.cpp` ~590: drop `!HidesHipCrosshair( Grenade )`, keep the `HidesCrosshair` term.
   - `client/tf_meter_selftest.cpp` ~233: "the meter's row equals the AR-10's zoom values" (no crosshair difference).
   - Line numbers are from `origin/master` and will be re-found by grep; a grep for `hideHipCrosshair|HidesHipCrosshair|hipHidden` must return nothing at the end.

No weapon, FGD, loadout, data-file or network change. Documents (`TACTICAL_FORCE.md`) are task 106.

## Test cases (all test build, self-tests)

New `TestEveryGunHipCrosshair()` in `client/crosshair_selftest.cpp`, added to the run list:
- every `tf_weapon_registry` row, `VisState` built as `UpdateStock` builds it (alive, cvar on, HUD on, `hasWeapon = !HidesCrosshair(class)`, not zoomed, no overlay): `Dynamic` for every class except Equipment and Shield, `Hidden` for those two (AC1, AC4, AC5).
- AWP (18), AR-10 (20), Dragunov (24), Scout, AUG A3: unzoomed `Dynamic`; zoomed + overlay `Hidden`; zoomed + stock zoom sprite, no overlay `StockZoom` (AC3).
- same states with `observing` true: `Hidden` for every class (AC6; no spectator crosshair is added).
- switching: zoomed sniper -> other gun -> sniper unzoomed gives `Dynamic` at both unzoomed steps (pure function driven twice).
- branch coverage of `ComputeVisibility` stays: overlay, cvar/hud/dead/intermission/observing/hudHidden/no weapon, zoomed with/without sprite, default Dynamic.
- the flashed-player edge case is unchanged code (no new branch); the existing flash test stays.

Existing tests touched: exactly the confirmed list above, none deleted beyond the `hipHidden` cases of `ComputeVisibility`.

## Verification

- `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64`: clean; test-build run executes the self-tests (`crosshair_selftest`, `scope_selftest`, `tf_weapons_selftest`, grenade and meter) with all passing.
- Smoke run SP (single-player map) and MP listen server with a second client, `scripts\smoke-map.bat` for the real build, no `Host_Error`; a short evidence run `tf_test_give` AWP/Scout/AR-10/Dragunov: screenshots (crosshair unzoomed, reticle zoomed) for task 106.

## Database / env / diagram

None (no schema change, no DB diagram, no new environment variables, no network message change).

## Result (implemented)

- PrimeXT PR #511 (merged), tag `tf-base-511` (`4a64a615`), after task 104 (#510, tag 509) and #512 (tag 510).
- One extra mechanical change not in the list above: the two `static const ScopeDef` dev rows in `scope_selftest.cpp` (`TestAccuracyModeRowDriven`) lost their third value (struct initializer).
- Test build self-tests: `tf_crosshair_selftest` 222/0, grenade 173/0, meter 61/0, melee 162/0; `tf_scope_selftest`, `tf_weapons_selftest`, `tf_shield_selftest` keep failures that are identical on the unchanged baseline (AWP/Scout reload ammo, Serbu, registry slot, shield idle: environment). After merging task 104, `tf_scope_selftest` shows 3 more failures (AR-10, Dragunov and Scout zoomed speed values) that come from 104's 0.85 zoomed speed, not from 103.
- Real build smoke (`smoke-map.bat de_dust2`) and a listen-server run: no errors. Evidence screenshots (unzoomed crosshair on AWP, Scout, AR-10, Dragunov): `D:\big-projects\hl-p15dd1\.tools\evidence\p15dd1-unzoomed-0..3.png`.
