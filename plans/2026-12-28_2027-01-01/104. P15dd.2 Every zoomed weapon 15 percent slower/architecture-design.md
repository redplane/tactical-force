# Architecture design - 104. P15dd.2 Every zoomed weapon 15 percent slower

- **Task:** 104, P15dd.2, feature **F85**. Decision D4 read by Q2 (option A plus the walk-speed floor; human 2027-01-02: "Accept recommendation,
  make sure the slowed down speed could not be slower than walking speed").
- **Depends on:** none (parallel with 103). Task 105 relies on it for the ACOG AWP (103.2 u/s zoomed).
- **Code read (PrimeXT `origin/master` `b434efd5`):** `game_shared/weapon_context.h` (`GetSpeedPenalty() = PenaltyFromWeight( WeightKg() +
  AttachmentWeightKg()) + ExtraSpeedPenalty()`, `ExtraSpeedPenalty` virtual, default 0), the overrides: `awp.cpp:62`, `scout.cpp:64`,
  `ar10.h:91`, `dragunov.h:101` (zoomed -> `tf_speed::kScopeZoomExtraPenalty` 39.3), `tf_gun_weapon.cpp:233` (mount zoomed ->
  `tf_attach_zoom::ZoomedExtraPenalty` = 0); the AUG A3 and the meter have none. `game_shared/weapons/tf_speed.{h,cpp}` (`SpeedFromPenalty`:
  base minus penalty, floored at `kMinMaxSpeed` 68.75; `kRunThreshold` 75 and its `static_assert` against the zoomed AWP), `server/player.cpp:2634-2656`
  (maxspeed from `GetSpeedPenalty`, `TFSPEED` log), `client/weapon_predicting_context.cpp:153-158` (the same rule in prediction, from the
  predicted weapon context; the mounted item comes from `m_fAimedDamage`, so `IsMountZoomed` is known on the client), the per-weapon helpers
  `awp::` / `ar10::` / `dragunov::` / `scout::SpeedPenaltyFor( zoomed )` (used by self-tests only), `game_shared/weapons/tf_attach_zoom.{h,cpp}`.
- **Repos:** PrimeXT only (`tf/p15dd2-zoom-speed`), then the hl gitlink bump.

## Goal

While a weapon is zoomed its holder's top speed is 0.85 x his speed with that weapon not zoomed, never below the walk speed 68.75 u/s, for
every weapon that zooms (built-in scopes and the ACOG), replacing the snipers' fixed 39.3 u/s extra.

## Design

- **One pure rule in `tf_speed`** (shared by server, client prediction and tests):
  - `constexpr float kZoomSpeedFactor = 0.85f;`
  - `constexpr float ZoomedSpeed( float unzoomedTop )`: `unzoomedTop * kZoomSpeedFactor`, floored at `kMinMaxSpeed`; a NaN or a value at or
    below the floor gives `kMinMaxSpeed` (the unzoomed top from `SpeedFromPenalty` is never below it).
  - `float ZoomPenalty( float weightPenalty )`: `SpeedFromPenalty( weightPenalty ) - ZoomedSpeed( SpeedFromPenalty( weightPenalty ))` (>= 0).
    Expressing the rule as a penalty keeps `GetSpeedPenalty`, `EffectiveMaxSpeed` (the ghost and zombie factors still multiply after it, the
    frozen speed still wins), the `TFSPEED` log and every caller unchanged.
  - `kScopeZoomExtraPenalty` is removed.
  - `kRunThreshold` stays 75. Its comment and `static_assert` change to "walk 68.75 < 75 < the slowest run": the slowest run is now a zoomed
    weapon, at most the AWP weight. `static_assert( kRunThreshold < ZoomedSpeed( kBaseMaxSpeed - kAwpCalibrationPenalty ))` (103.1 u/s: the
    7.0 kg calibration weight is above every zoomable weapon, the ACOG AWP of 105 is 6.95 kg).
- **Who is "zoomed" is a property of the weapon, the amount is the rule.** In `CBaseWeaponContext`:
  - new `virtual bool SlowsAsZoomed() const { return false; }`;
  - `ExtraSpeedPenalty()` becomes **non-virtual**: `SlowsAsZoomed() ? tf_speed::ZoomPenalty( PenaltyFromWeight( WeightKg() + AttachmentWeightKg()))
    : 0`. Making it non-virtual turns every old `override` into a compile error, so no weapon keeps a private zoom extra by mistake.
  - `CBasePlayerGun::SlowsAsZoomed()` = `IsMountZoomed()` (the six ACOG guns, later the AWP).
  - `CScopedWeaponContext::SlowsAsZoomed()` = `IsZoomed()` (AWP today, Scout, AR-10, Dragunov, **AUG A3**: D4 includes the AUG).
  - The overrides in `awp.cpp`, `scout.{h,cpp}`, `ar10.h`, `dragunov.h`, `tf_gun_weapon.{h,cpp}` are deleted.
  - **The test-build meter** (`CMeterWeaponContext`, `WEAPON_TF_METER`, a measuring tool, not a weapon of the game) overrides `SlowsAsZoomed()`
    to `false`, so its documented "no speed penalty zoomed" (TACTICAL_FORCE.md, `server/game.cpp:2848`) stays true.
- `tf_attach_zoom` (`ZoomedExtraPenalty`, "the ACOG follows the AUG's zoomed extra") has no job left: the AUG and the ACOG now follow the same
  shared rule by construction. The module is deleted (and removed from the CMake source lists where it is listed).
- The per-weapon helpers `<w>::SpeedPenaltyFor( bool zoomed )` keep their signature and become `wp + ( zoomed ? tf_speed::ZoomPenalty( wp ) : 0 )`
  with `wp = PenaltyFromWeight( <W>_WEIGHT_KG )`.
- **Prediction (AC6):** the client runs the same `GetSpeedPenalty` on the predicted context; `IsZoomed` / `IsMountZoomed` read the predicted FOV
  and the networked item, exactly as the zoom toggle itself, so server and client agree.
- **Crouch, walk, ghost, zombie (AC5):** unchanged: `PM_Duck` and `CrouchMoveScale` take the maxspeed as input (crouched zoomed = the crouch rule on
  the zoomed speed, floor 49.1), the walk key caps the command at 68.75, the ghost / zombie factors multiply after the penalty. A ghost or zombie
  carries no zoomable weapon in their matches; nothing special is needed.
- **Sniper accuracy thresholds (AC8):** `AWP_MOVE_SPEED` 80, the still speed 10 and `SCOUT_` / `AR10_` / `DRAGUNOV_` move speeds are untouched.
- **Numbers (AC2, u/s, derived, not typed):** Scout 113.9, AR-10 111.0, Dragunov 110.4, AUG A3 112.6, M4A1 / MP5 + ACOG 113.1, SG 552 + ACOG 112.2,
  Galil + ACOG 109.9, MP7 + ACOG 117.3, TMP + ACOG 118.2, the AWP with its built-in scope (7.0 kg, until 105) 103.1.

## Database changes

None.

## API changes

None (no message changes; `pev->maxspeed` and `TFSPEED` as today).

## Environment variables

None.

## Tests to define

- `client/tf_weapons_selftest.cpp`, new `TestZoomedSpeedRule()`:
  - `ZoomedSpeed`: 147.5 -> 125.375; 100 -> 85; 80 -> 68.75 (floor); 68.75 -> 68.75; NaN -> 68.75; `ZoomPenalty( 0 )` = 22.125; `ZoomPenalty( huge )`
    = 0 (both at the floor) (AC3);
  - for every weapon that zooms: the live context (the P12q client-layer harness of `scope_selftest.cpp`, FOV set in the layer state) zoomed and
    not zoomed: `SpeedFromPenalty( GetSpeedPenalty())` zoomed = `ZoomedSpeed( unzoomed )` and matches the AC2 table to 0.2 u/s (Scout, AR-10,
    Dragunov, AUG A3, AWP built-in); the six ACOG guns with `m_attach` = ACOG and FOV 55 (AC1, AC2);
  - not zoomed, every registry weapon's speed equals `SpeedFromPenalty( PenaltyFromWeight( weight ))` (AC4);
  - the run threshold: walk < 75 < min over (every registry weapon unzoomed, every zoomable weapon zoomed, the ACOG weight included) (AC5);
  - the meter: zoomed `ExtraSpeedPenalty() == 0`.
- `client/tf_weapon_attach_selftest.cpp` `TestAcogWeight`: "an ACOG gun zoomed runs at 0.85 x its unzoomed speed (ACOG weight included), like the
  AUG A3" (replaces the equal-extra check).
- Server (test build): the existing `TFSPEED` log lines show the change at once on zoom and unzoom (AC7); the reload, holster and death drops are
  the existing zoom drops (no new code). No new `tf_test_*` stage is needed; 106 records a run.

### Existing tests that must change (BLOCKED - awaiting human confirmation)

| File | Line (origin/master) | Change | Why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp` | 748-750 (AWP zoomed 65.556 / 81.944) | zoomed speed 103.1 | fixed extra replaced |
| `client/tf_weapons_selftest.cpp` | 1073 (AR-10 zoomed 91.31) | 111.0 | AC2 |
| `client/tf_weapons_selftest.cpp` | 1318 (Dragunov zoomed) | 110.4 | AC2 |
| `client/tf_weapons_selftest.cpp` | 1788 (`kRunThreshold < SpeedFromPenalty( awp zoomed )`) | against the new slowest run | AC5 |
| `client/tf_weapons_selftest.cpp` | 1905 (`kScopeZoomExtraPenalty` is 39.33) | replaced by the `kZoomSpeedFactor` check | constant removed |
| `client/tf_weapons_selftest.cpp` | 1920-1921 (zoomed penalties AR-10 56.19, Dragunov 56.94, AWP 81.944) | new values | AC2 |
| `client/tf_weapons_selftest.cpp` | 2968 (Scout zoomed) | 113.9 | AC2 |
| `client/tf_weapon_attach_selftest.cpp` | 663 (`acog.ExtraSpeedPenalty() == aug.ExtraSpeedPenalty()`, `tf_attach_zoom`) | rewritten as above | module removed; weights differ, so the extras differ |
| `client/tf_meter_selftest.cpp` 246, `server/game.cpp` 2848 | unchanged in meaning (meter exempt) | compile only | `ExtraSpeedPenalty` stays callable |

## Files to create/change

- `game_shared/weapons/tf_speed.h`, `tf_speed.cpp` (rule, constants, comments, `static_assert`).
- `game_shared/weapon_context.h` (`SlowsAsZoomed`, non-virtual `ExtraSpeedPenalty`, comment of P14c).
- `game_shared/weapons/tf_scoped_weapon.h` (`SlowsAsZoomed` override), `tf_gun_weapon.{h,cpp}` (replace the `ExtraSpeedPenalty` override).
- `game_shared/weapons/awp.{h,cpp}`, `scout.{h,cpp}`, `ar10.h`, `dragunov.h` (delete overrides, helpers to the new rule).
- `game_shared/weapons/tf_dev_meter.h` (or where `CMeterWeaponContext` is declared): `SlowsAsZoomed() override { return false; }`.
- Delete `game_shared/weapons/tf_attach_zoom.{h,cpp}` and their CMake entries; remove the include in `tf_gun_weapon.cpp`.
- The self-tests above.

## Contract

```cpp
namespace tf_speed {
constexpr float kZoomSpeedFactor = 0.85f;				// D4 / Q2: every zoomed weapon
constexpr float ZoomedSpeed( float unzoomedTop );			// max( unzoomedTop * 0.85, kMinMaxSpeed ); NaN -> kMinMaxSpeed
float ZoomPenalty( float weightPenalty );				// SpeedFromPenalty( wp ) - ZoomedSpeed( SpeedFromPenalty( wp ))
}
class CBaseWeaponContext {
	virtual bool SlowsAsZoomed() const { return false; }
	float ExtraSpeedPenalty() const;					// non-virtual: SlowsAsZoomed() ? ZoomPenalty( weight penalty ) : 0
	float GetSpeedPenalty() const;					// PenaltyFromWeight( WeightKg() + AttachmentWeightKg()) + ExtraSpeedPenalty()
};
bool CScopedWeaponContext::SlowsAsZoomed() const override;		// IsZoomed()
bool CBasePlayerGun::SlowsAsZoomed() const override;			// IsMountZoomed()
```

## Done when

The self-tests pass, x64 real and test builds are clean, and a short test-build run logs `TFSPEED` with the new zoomed maxspeed for the Scout,
the AUG A3 and one ACOG gun in SP and MP (the 106 evidence).
