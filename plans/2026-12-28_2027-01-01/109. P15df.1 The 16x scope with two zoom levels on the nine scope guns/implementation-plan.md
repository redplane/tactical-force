# Implementation plan - 109. P15df.1 The 16x scope with two zoom levels on the nine scope guns

Record written after the human's blanket approval (2027-01-02: "bring ar-10 and svd-10 and x16 scope into the game for me ... I care about the final result"): every recommended default of `architecture-design.md` (Q-A to Q-D) and the self-test changes it lists are approved; the plan gate is not separate.

## Changes

- PrimeXT `tf/p15df1-16x-scope` (from `tf-base-516`, tag `tf-base-517`): `game_shared/weapons/tf_weapon_attach.{h,cpp}` (ItemId 3, wire `c`, 27 rows), `tf_scope.{h,cpp}` (`zoomFov2`, `LevelCount`, `LevelFov`, `LevelOf`, `NextFov`, the 16x row), `tf_scoped_weapon.{h,cpp}` (cycle, level-aware resume), `tf_speed.h` (comment), `game_shared/tf_weapon_data_parse.cpp` (error text), `server/tf_attach_test.cpp` (zoom stage wants the level's FOV), `TACTICAL_FORCE.md`.
- Self-tests: `client/scope_selftest.cpp`, `tf_weapon_attach_selftest.cpp`, `tf_killcam_selftest.cpp` (counts 18 -> 27, thirds -> quarters, new 16x checks).
- hl `features/p15df1-16x-scope`: the nine `content/tactical-force/data/weapons/weapon_*.json` (`mounts.scope.16x`), `scripts/import-dev-assets.bat` (two `:skinas` rows), plans, gitlink.
- No database, no environment variable, no FGD change (not a new weapon), no `tf_version.h` change.

## Test cases

`scope_selftest` (16x row, `IsValidRow`, `LevelCount/Fov/Of`, `NextFov`, live cycle on AWP / Scout / AUG A3), `tf_weapon_attach_selftest` (item row, 27 support rows, `ItemsFor` = 3, pool 27, quarter draws, wire, model bones, mount rows, `Test16xCycle`, AWP + 16x speed), `tf_killcam_selftest` (`ReplayScoped`/`ReplayFov` at 20). Server test: `tf_test_attach <n> zoom 1|2|off`.

## Existing tests touched (approved)

The counts and thirds checks of `tf_weapon_attach_selftest`, and the want-FOV line of `server/tf_attach_test.cpp`.
