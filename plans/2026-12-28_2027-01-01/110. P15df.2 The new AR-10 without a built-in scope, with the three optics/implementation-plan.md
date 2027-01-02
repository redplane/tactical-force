# Implementation plan - 110. P15df.2 The new AR-10 without a built-in scope, with the three optics

Record written after the human's blanket approval (2027-01-02: "bring ar-10 and svd-10 and x16 scope into the game for me ... I care about the final result"): every recommended default of `architecture-design.md` (Q1 sniper rules kept, Q2 3.9 kg, Q3 the zoom picks the tier, Q4 0.85 x at either level, Q5 old profiles load bare) and the self-test changes it lists are approved; there is no separate plan gate.

## Changes

- PrimeXT `tf/p15df2-ar10-bare` (from `tf-base-517`, tag `tf-base-518`): `game_shared/weapons/tf_scope.{h,cpp}` (AR-10 row removed, `kZoomTierMounts`, `IsZoomTierMount`, the meter row on `METER_ZOOM_FOV`), `ar10.h` (no `AR10_ZOOM_FOV`, 3.9 kg, the new model's fallback lengths), `tf_weapon_attach.cpp` (30 support rows), `tf_dev_meter.h`, `server/weapons/weapon_ar10.cpp` (six new sounds precached, the old `sbr_*` gone), `server/game.cpp` (meter stage), the self-tests (`scope`, `tf_weapon_attach`, `tf_weapons`, `tf_trigger`, `crosshair`, `tf_player_anim`, `tf_meter`, `tf_viewmodel_style`), `TACTICAL_FORCE.md`.
- hl `features/p15df2-ar10-bare`: `content/tactical-force/data/weapons/weapon_ar10.json` (`mounts.scope.acog|8x|16x`), `scripts/import-dev-assets.bat` (the six AR-10 (T) sounds, `TF_AR10T_SOUND_DIR`), `CLAUDE.md` and the three agent wiring blocks (the P15df convention text), the plans, the gitlink.
- No database, no FGD change (not a new weapon), no `tf_version.h` change.

## Test cases

`scope_selftest` (`TestAR10Scope`: no own row, zoom-tier / not bolt-action, bare right button nothing, ACOG 55, 8x 40, 16x 40 / 20 / off, a shot keeps the zoom at both levels, speeds with the 16x), `tf_weapon_attach_selftest` (30 rows, ten guns, pool 30, models, mount rows, 16x zoomed speed), `tf_weapons_selftest` (constants, weights, registry), `tf_trigger_selftest` (the AR-10 sim with the 8x, new fallback lengths, model length), `crosshair`, `tf_player_anim` (AR-10 + ACOG), `tf_meter_selftest` (METER_ZOOM_FOV, the 16x's reticle and click), `tf_viewmodel_style_selftest` (`ar-10` 74 / 1 pinned, near-plane check).

## Existing tests touched (approved)

The list of the design's "Existing tests that must change" table, nothing else.

## Environment variable

`TF_AR10T_SOUND_DIR` (optional, documented in the import script header; default the pack's folder under Downloads).
