# P15ca.10 implementation plan and result (developer, 2026-12-18)

Approved by the human; implemented without a plan gate. Fork branch `tf/p15ca10-muzzle-fixes` from `tf-base-279`, PR, tag `tf-base-280`; hl branch `features/p15ca10-muzzle-fixes`.

## Findings
1. **Serbu.** The compiled model's attachment 0 (`silencer_mount` bone, offset 0 0 0) is at the muzzle at rest (model space 20.7 -4.0 -3.2; the mesh ends at x 21.7), so it was not "at the origin". The defect: that bone is not animated with the barrel mesh (weighted to the `barrel` bone), so during the shoot recoil the attachment left the drawn barrel (the `tf_muzzle_debug 2` red marker above the gun, frames in `evidence/`). Fix in `build_serbu-shotty\v_serbu-shotty.qc`: `$attachment 0 "barrel" -0.33 5.21 -13.17` (the muzzle face in the barrel bone frame, same idle position); recompiled with `pxstudiomdl` (`v_compile_muzzle.log`; the former files kept as `v_serbu-shotty_before_muzzle.{mdl,qc}`). Attachment 1 (shell), the 14 sequences, `$keyvalues` fov 74 znear 1, bones, mesh and textures are unchanged (same size, 1 046 656 bytes). New SHA-256 `5a8abe23...` (old `90d8f53c...`). The p_ model's attachment 0 (`flash` bone at the muzzle top tube, 11.46 0 2.45 in the gun frame, mesh x max 11.45) was checked and kept.
2. **Beretta.** Option 11 and class Pistol scale 0.20 are the Glock's and the USP's; measured in the same camera its flash was about 12 % larger in screen area than the USP's (its muzzle tip sits about 1.5 u nearer the eye). `tf_muzzle_flash::kWeaponScales` gets `{ WEAPON_BERETTAM9 (46), 0.19 }`: measured mean bright area over 8 shots each, Beretta 48.8k px, Glock 18 48.7k, USP 53.0k, Five-seveN 69.9k, Desert Eagle 82.0k.

## Changes
- Fork: `game_shared/weapons/tf_muzzle_flash.cpp` (row), `client/tf_weapons_selftest.cpp` (`TestMuzzleFlash`: the override-table check expects the Beretta and Serbu rows and the Beretta scale), `TACTICAL_FORCE.md`.
- hl: gitlink `tf-base-280`; this folder. `scripts\import-dev-assets.bat` has no pin for the skins models (`call :skin` copies the human's file as is, no hash): nothing to update. `TestInstalledViewModelProfiles` pins only fov / znear (unchanged) and measures the near plane over every frame (nearest 3.91 u, unchanged).
- Third-party model files in the skins folder are not committed.

## Tests
Self-tests as before (see `evidence/selftests-summary.txt`); no existing test changed apart from the override-table check above. Evidence in `evidence/`.
