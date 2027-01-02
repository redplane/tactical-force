# Architecture design - 103. P15dd.1 A dynamic crosshair on every gun when not zoomed

- **Task:** 103, P15dd.1, feature **F84**. Decisions D1, D10, Q3 ("No": shield and C4 keep none), readings R4, R5 of
  `awp-acog-crosshair-p15dd/goal.md` (approved 2027-01-02).
- **Depends on:** none (parallel with 104). Task 105 builds on it (the Default AWP shows the crosshair through this rule).
- **Code read (PrimeXT `origin/master` `b434efd5`, tag `tf-base-508`):** `game_shared/weapons/tf_scope.{h,cpp}` (`ScopeDef::hideHipCrosshair`:
  true for AWP, AR-10, Dragunov, Scout; false for the AUG A3 and the test-build meter), `client/hud_crosshair.cpp` `UpdateStock` (lines 145-146:
  `vs.hipHidden = ScopeFor( cur, ViewItem())->hideHipCrosshair`), `client/crosshair_math.{h,cpp}` (`VisState::hipHidden`, `ComputeVisibility`:
  scope overlay -> Hidden; cvar / hud / dead / intermission / **observing** / HUD hidden / no weapon -> Hidden; zoomed -> stock zoom sprite or
  Hidden; `hipHidden` -> Hidden; else Dynamic), `game_shared/weapons/tf_weapon_registry.h` (`HidesHipCrosshair( c ) = c == SniperRifle`, used
  only by self-tests; `HidesCrosshair( c ) = Equipment || Shield`, used by the HUD), `client/weapon_predicting_context.cpp` `LocalNextSpread`
  (the crosshair's spread: `tf_scope::AccuracyMode( id, false, zoomed )`, so an unzoomed sniper already reads its unscoped Secondary tiers).
- **Repos:** PrimeXT only (`tf/p15dd1-crosshair` from `tf-base-508` or the latest tag), then the hl gitlink bump.

## Goal

The dynamic crosshair is drawn for every gun while not zoomed (the sniper rifles too), the reticle replaces it while zoomed, and the shield and the
C4 keep none: one crosshair rule with no per-weapon exception.

## Design

- **Remove the exception at its three places** (the goal asks for one rule; keeping a flag that is false everywhere invites a regression):
  1. `tf_scope::ScopeDef::hideHipCrosshair` is removed (the rows of `kScopes` lose their third value; the struct stays an aggregate, so an
     initializer that was not updated has one value too many and fails to compile, never silently shifts).
  2. `crosshair_math::VisState::hipHidden` and its test in `ComputeVisibility` are removed.
  3. `tf_weapon_registry::HidesHipCrosshair` is removed. `HidesCrosshair` (Equipment, Shield) stays the only class rule (R5, Q3).
- `client/hud_crosshair.cpp` `UpdateStock` no longer asks the scope row for the crosshair; the `ScopeFor` call there goes (the overlay check
  `TF_ScopeOverlayActive()` and `gHUD.m_zoomMode` stay, so D10 holds: zoomed -> the stock zoom sprite or nothing, overlay -> nothing).
- **Size (R4, AC2):** unchanged code. The crosshair gap comes from `LocalNextSpread`, which already uses the Secondary (unscoped) tiers for an
  unzoomed sniper whose row has `zoomSelectsTier` (AWP, Scout, AR-10, Dragunov), and the P12g Settle path for the AWP and Scout. Large unscoped
  spreads are capped by the existing `crosshair_math::kMaxGap`.
- **Spectators and kill cam (AC6):** `ComputeVisibility` hides the crosshair whenever the local player is observing (dead, spectator, proxy,
  observer mode), and the kill cam draws none. So a first-person spectator sees no crosshair for any weapon today, and that stays: the rule is the
  same for every gun. No spectator crosshair is added (it is not asked and would be a new feature). A self-test pins it.
- **Single-player / multiplayer:** the HUD code is the same in both; nothing is game-rules dependent.
- **Logs:** `TFCROSS vis=` (developer 2 with `tf_crosshair_debug`) unchanged; it shows `dynamic` for a sniper unzoomed.

## Database changes

None.

## API changes

None (no network message changes).

## Environment variables

None.

## Tests to define

- `client/crosshair_selftest.cpp`, new `TestEveryGunHipCrosshair()` (called from the file's run list):
  - for every `tf_weapon_registry` row: `VisState` built as `UpdateStock` builds it (alive, cvar on, HUD on, `hasWeapon = !HidesCrosshair(
    class )`, not zoomed, no overlay) -> `Dynamic` for every class except Equipment and Shield, `Hidden` for those two (AC1, AC4, AC5);
  - the four snipers by id (AWP 18, AR-10 20, Dragunov 24, Scout) and the AUG A3: unzoomed `Dynamic`; zoomed with the overlay `Hidden`; zoomed
    with a stock zoom sprite and no overlay `StockZoom` (AC3);
  - the same `VisState` with `observing` true -> `Hidden` for every class (AC6: the rule is the same for every weapon);
  - switching: a sequence zoomed sniper -> other gun -> sniper unzoomed gives `Dynamic` at both unzoomed steps (no state in `ComputeVisibility`;
    the test drives the pure function twice).
- `client/tf_weapons_selftest.cpp`, the registry rule test (today about line 3340-3358) becomes "no gun class hides the crosshair when not
  zoomed; only Equipment and Shield hide it (`HidesCrosshair`)".

### Existing tests that must change (BLOCKED - awaiting human confirmation)

| File | Test / line (origin/master) | Change | Why |
|---|---|---|---|
| `client/crosshair_selftest.cpp` | 179-181 (`hipHidden` cases of `ComputeVisibility`) | deleted (the field is gone) | the hip exception is removed |
| `client/crosshair_selftest.cpp` | 359-360 AUG, 394-395 AR-10, 408-409 MP7, 519-520 Dragunov | no `hipHidden`; AR-10 and Dragunov now expect `Dynamic` unzoomed | AC1 |
| `client/scope_selftest.cpp` | 52 AWP, 345 AUG, 397 AR-10, 441 Dragunov, 484 Scout (row checks) | drop the `hideHipCrosshair` term | field removed |
| `client/tf_weapons_selftest.cpp` | 1059/1062 AUG, 1136/1139 AR-10, 1223 MP7, 1305 P90, 1396/1399 Dragunov, 2283 AK-47, 2955 Scout, 3049 MAC-10, 3340-3358 registry rule, 4304 Equipment | drop the `hideHipCrosshair` / `HidesHipCrosshair` terms; AR-10, Dragunov, Scout "class rule" checks become "shows the crosshair"; 3340-3358 rewritten as above | AC1, AC7 |
| `client/tf_grenade_selftest.cpp` | 590 | drop `!HidesHipCrosshair( Grenade )` (keep the `HidesCrosshair` term) | function removed |
| `client/tf_meter_selftest.cpp` | 233 ("the one difference: the meter keeps its crosshair, the AR-10 hides it") | becomes "the meter's row equals the AR-10's zoom values" (no crosshair difference any more) | the difference is gone |

## Files to create/change

- `game_shared/weapons/tf_scope.h` (struct, header comment "the crosshair ... read the row": the crosshair no longer does), `tf_scope.cpp`
  (the six rows and the row comment line).
- `client/crosshair_math.h`, `client/crosshair_math.cpp` (`VisState`, `ComputeVisibility`).
- `client/hud_crosshair.cpp` (`UpdateStock`).
- `game_shared/weapons/tf_weapon_registry.h` (remove `HidesHipCrosshair`, fix the comment on `HidesCrosshair`).
- The self-tests listed above.
- Documents are task 106 (`TACTICAL_FORCE.md` lines about "no crosshair while not zoomed").

## Contract

```cpp
// tf_scope.h
struct ScopeDef {
	int weaponId; int zoomFov;
	bool hideViewModelZoomed; bool resumeAfterShot; float blurTapPx;
	bool zoomSelectsTier; const char *reticleSprite; const char *zoomSound;
};
// crosshair_math.h
struct VisState { bool crosshairCvar, hudDraw, dead, intermission, observing, hudHidden, hasWeapon, zoomed, hasZoomSprite, scopeActive; };
Visibility ComputeVisibility( const VisState &s );	// overlay -> Hidden; any off/observing/no weapon -> Hidden; zoomed -> StockZoom or Hidden; else Dynamic
// tf_weapon_registry.h
constexpr bool HidesCrosshair( WeaponClass c );	// Equipment || Shield (unchanged)
```

## Done when

The self-tests pass in the test build (`crosshair_selftest`, `scope_selftest`, `tf_weapons_selftest`, grenade and meter self-tests), the x64 real
and test builds are clean, and a short SP and MP run shows the crosshair on the AWP (still scoped in this task), Scout, AR-10 and Dragunov
unzoomed and the reticle zoomed (screenshots are collected in 106).
