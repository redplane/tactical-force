# P15cu.7 Ammo packs by calibre - implementation plan

Task 54, feature F37. Design: `architecture-design.md` (D7.1-D7.11, human confirmations 2026-12-30). The human approved the design and the plan-less
hand-off ("I only care about the final result. Do it"), so this plan is written and implemented in one go.

## Branches and PRs
- PrimeXT: `tf/p15cu7-ammo-packs` from `tf-base-451`, PR into `master`, merge, tag the next free `tf-base-N`.
- `hl`: `features/p15cu7-ammo-packs` from `main` (worktree `D:\big-projects\hl-p15cu7`, own `dist`): `evidence.md`, the `game/primext` gitlink bump, this plan.

## Changes (PrimeXT, `game/primext/`)
- New `game_shared/weapons/tf_ammo_packs.{h,cpp}` (D7.1, D7.4, D7.5, D7.8): the 12-row table, `IndexOf`, `TypeOfGun`, `RoundsFor`, `PacksForRounds`,
  `PacksCost`, `Compatible`, `DisplayOrder`, `GunRowText`, `GivenAtSpawn`, `EncodeToken` / `DecodeToken`, `ConvertExtraMags`.
- `game_shared/weapons/tf_magazines.{h,cpp}`: `Row::ammo` (the 26 rows); `ExtraCost`, `ExtraCostFor`, `SpareText` removed.
- `game_shared/tf_loadout_choice.{h,cpp}`: `Loadout::packs[12]` replaces `extraMags`; wire v5; v4 converted on reading; `Malformed::Packs`; `PacksCost`;
  `LoadoutCost` adds the packs; `kMagSlots` and `MagSlotIndex` removed.
- `game_shared/tf_loadout_profile.{h,cpp}`: `Loadout::packs`, `ammoPacks` JSON, old `primaryMags` / `secondaryMags` converted (`LoadReport::convertedMags`,
  `rejectedPacks`), `StepPacks` replaces `StepExtraMags`, `CountResult::NotPackType`, place / clear no longer touch counts.
- `client/tf_loadout_client.cpp`, `menu/tf_loadout_menu.cpp`, `menu/tf_loadout_gate.cpp`: save at once when a profile was converted; the menu loses the P15cr.3
  magazine cards (`OnExtraMags`, `CbMags`, `tf_dev_loadoutmenu mags`); task 55 adds the pack cards.
- `server/tf_magazines_server.{h,cpp}`: `GiveSpare` and `OnGunRemoved` lose `extraMags`; `GivePacks`, `BoughtRounds`, `ClampToLimit`; `TFMAG packs` line and
  `bought=` on `TFMAG spawn`; `player.h` `m_tfMagBought[]`.
- `server/tf_loadout_server.{h,cpp}`: `Equip` gives the packs after `Give` (`GivenAtSpawn( melee-only map, false )`); `TopUpReserve` loses `extraMags`; the `TFMAG extra`
  line goes; `ApplyHostagePenalty` keeps a limited human's bought rounds (D7.10).
- `server/tf_vip_server.cpp`: `EquipKit` gives the VIP his packs (`GivenAtSpawn( false, true )`).
- `CMakeLists.txt` (menu list): `tf_ammo_packs.cpp` (the client and server globs pick it up).
- `TACTICAL_FORCE.md`: "Ammo packs by calibre (P15cu.7)"; P15cr.3 marked replaced.
- FGD: no change (no weapon added).

## Tests
- `client/tf_loadout_selftest.cpp`: new `TestAmmoPackTable`, `TestAmmoPackCoversGuns`, `TestAmmoPackHelpers`, `TestLoadoutPackWire`, `TestLoadoutPackCost`,
  `TestLoadoutPackProfile` (every branch of `tf_ammo_packs`, the wire, the cost, the profile conversion, hand-edited files).
- `server/tf_loadout_test.cpp`: `packs-spawn`, `packs-shared`, `packs-nogun`, `packs-cleared-melee`, `packs-cleared-ban`, `packs-death`, `packs-old-wire`,
  `packs-budget`, `packs-apply`, `packs-penalty`, `packs-vip`, `packs-bots`, `packs-hud-bought`, `packs-hud-wide`.

## Existing tests touched (approved by the design, "Existing tests that must change")
`TestMagazineCosts`, `TestMagSpareText` (deleted); `TestLoadoutMagWire`, `TestLoadoutMagCost`, `TestLoadoutMagProfile` (replaced by the Pack tests);
stages `mags-bought`, `mags-bought-shared`, `mags-bought-cleared`, `mags-budget`, `mags-apply`, `mags-bought-penalty`, `mags-hud-bought`, `mags-hud-both` (replaced by `packs-*`).
**Also forced by D7.4 (not in the design's table):** the pins `WireFieldCount( 5 ) == 0 && kWireVersion == 4` become `== 10` and `5`, and the two
"version 5 is malformed" checks use version 6 as the first unknown version (the design itself sets `kWireVersion` 5). Reported in the PR.

## Database impact / environment variables
None. Evidence runs set `TF_LOADOUT_DIR` to a scratch folder, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`.
