# Implementation plan - 111. P15df.3 The Dragunov (SVD) without a built-in scope, with the three optics

Record written after the human's blanket approval (2027-01-02: "bring ar-10 and svd-10 and x16 scope into the game for me ... I care about the final result") and the designer's final SVD assets (`requirement.md`, "SVD final assets"): every recommended default of `architecture-design.md` (Q1 to Q5) and the self-test changes it lists are approved; there is no separate plan gate.

## Changes

- PrimeXT `tf/p15df3-dragunov-bare` (from `tf-base-518`, tag `tf-base-519`): `game_shared/weapons/tf_scope.{h,cpp}` (the Dragunov row removed; `kScopes` is the test-build meter row only, `(nullptr, 0)` in the real build; `kZoomTierMounts` + `WEAPON_DRAGUNOV`), `dragunov.h` (no `DRAGUNOV_ZOOM_FOV`, 4.1 kg, the new model's fallback lengths), `tf_weapon_attach.cpp` (33 support rows), `server/weapons/weapon_dragunov.cpp` (six new sounds precached, the `g3sg1_*` ones gone), the self-tests, `TACTICAL_FORCE.md`.
- hl `features/p15df3-dragunov-bare`: `content/tactical-force/data/weapons/weapon_dragunov.json` (`mounts.scope.acog|8x|16x`, `ground` and `backWeapon` rows refitted for the new p_), `scripts/import-dev-assets.bat` (the six SVD sounds, `TF_SVD_SOUND_DIR`; the download's `p_g3sg1.mdl` row removed so the designer's p_ is the only one), `CLAUDE.md` and the three agent wiring blocks (extended: no gun keeps a built-in scope), the plans, the gitlink.
- No database, no FGD change (not a new weapon), no `tf_version.h` change.

## Test cases

`scope_selftest` (`TestDragunovScope`: no own row, zoom-tier / not bolt-action, bare right button nothing, ACOG 55, 8x 40, 16x 40 / 20 / off, a shot keeps the zoom, speeds; no real weapon id has a scope row), `tf_weapon_attach_selftest` (33 rows, eleven guns, pool 33, models, mount rows, speeds), `tf_weapons_selftest` (constants, weights, the refitted back row, registry), `tf_trigger_selftest` (the Dragunov sim with the 8x, new fallback lengths, model length), `tf_weapon_anim_selftest` (installed model lengths), `tf_killcam_selftest`, `crosshair`, `tf_viewmodel_style_selftest` (`dragunov` 74 / 1 pinned).

## Existing tests touched (approved)

The design's list plus the pinned Dragunov back row (`TestWeaponDataFiles`, the row is refitted) and the counts 30 -> 33 of task 110's tests.

## Environment variable

`TF_SVD_SOUND_DIR` (optional, documented in the import script header; default the pack's folder under Downloads).
