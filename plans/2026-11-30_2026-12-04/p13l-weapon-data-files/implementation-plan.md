# P13l - implementation plan (developer, 2026-11-30)

Fork `tf/p13l-weapon-data-files` from `tf-base-61`, tag `tf-base-62`; hl `features/p13l-weapon-data-files`.

## Changes

| Path | Change |
|---|---|
| `client/tf_weapon_data.{h,cpp}` (new) | `Parse` (pure, RapidJSON), `LoadOne`, `LoadAll`, `SaveBackRow`, `Init` (registers `tf_weapondata_reload`, loads at `HUD_Init`) |
| `game_shared/weapons/tf_back_weapon.{h,cpp}` | the eight `kRows` constants go; a runtime table (`SetLoadedPlacements`, `LoadedPlacementCount`); the default row and the API unchanged |
| `client/tf_back_weapon_draw.cpp` | a weapon without its own row is not drawn; `save` on `tf_dev_backweapon_fit` / `_print` |
| `client/cdll_int.cpp`, `client/CMakeLists.txt`, `vcpkg.json` | `tf_weapon_data::Init()` in `HUD_Init`; RapidJSON added to the `client` feature and linked |
| `client/tf_weapons_selftest.cpp` | `TestWeaponDataParse`, `TestWeaponDataFiles` (the tf-base-61 rows bit for bit, a missing and a deleted file warn without a crash), `TestWeaponDataSave` (dev) |
| `TACTICAL_FORCE.md` | the files, the schema, the commands |

hl: `content/tactical-force/data/weapons/*.json` (eight weapons + `weapon_tf_devprimary`, the tf-base-61 values), the gitlink, `CLAUDE.md` and the architect/developer wiring blocks (the convention: a new Primary weapon adds its data file). No script change (`build-game.bat` already copies `content\tactical-force`).

No existing test changed. Findings: RapidJSON's `SetMaxDecimalPlaces` truncates the shortest digits of a double, so a float widened to double (66.6f = 66.5999984) was written as 66.5; the saver rounds to one decimal in double first.
