# P12c implementation plan

Approval: the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session); the plan gate is treated as approved in advance. The human also explicitly approved the one existing-test change (spawn-reserve check 24 to 60, OQ-C2).

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p12c-default-magazines` from `tf-base-25`, PR into `master`, tag `tf-base-26`:
  - new `game_shared/weapons/tf_magazines.{h,cpp}` (design 4.1); `game_shared/weapons/awp.h` (`AWP_DEFAULT_MAGAZINES 3`); `game_shared/weapon_context.{h,cpp}` (`DefaultMagazines()`).
  - `game_shared/weapons/tf_loadout.{h,cpp}`: USP reserve 24 to 60, comments.
  - `server/weapons.cpp` `ExtractAmmo` (new-weapon grant, `TFMAG` log); `server/gamerules/gamerules.cpp` `CanHavePlayerItem` (`DecidePickup`); `server/player.cpp` `TF_GiveDefaultLoadout` (top-up only).
  - `client/tf_weapons_selftest.cpp`: the approved 24 to 60 change and new `TestDefaultMagazines`.
  - `TACTICAL_FORCE.md`: new P12c section; P11c loadout line.
- `hl` branch `features/p12c-default-magazines`: bump `game/primext` to `tf-base-26`; `README.md` loadout line (24 to 60); this plan and `evidence/`.

## Tests
- `tf_weapons_selftest` `TestDefaultMagazines`: every case of design 7.2 (DefaultMagazinesFor, ReserveFor incl. invalid and overflow, CappedAdd, ForNewWeapon, ForDuplicate, DecidePickup, PickupKindName, loadout cross-check, chamber edge case).
- Server glue is covered by smoke runs E2 to E9 (logged `TFMAG`/`TFDROP` lines); see `evidence/README.md` for what ran.

## Existing tests touched
Only `client/tf_weapons_selftest.cpp` `TestLoadoutAndPaths` reserve 24 to 60 (human-approved). Database impact: none. New environment variables: none.
