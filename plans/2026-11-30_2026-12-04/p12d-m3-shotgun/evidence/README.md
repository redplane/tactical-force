# P12d evidence

Dev build (`TF_DEV_TESTS`) of fork branch `tf/p12d-m3-shotgun` from `tf-base-26`, x64, `developer 2`, `fy_dust_c11`. SP runs used `host_framerate 0.0166667` (exact frames). Screenshots are 480 px JPEGs.

| ID | Result | File |
|---|---|---|
| E1 | `tf_weapons_selftest` 300/0, `tf_accuracy` 114/0, `tf_scope` 60/0, `tf_crosshair` 81/0, `tf_minimap` 48/0, `tf_hud` 34/0; the five approved R1 guard edits PASS. Damage per body pellet at 5 / 15 / 32.5 / 50 / 60 m (x39.37): 15 / 15 / 8 / 1 / 1 (`TFM3DAMAGE`) | `E1-selftests.txt` |
| E2 | import twice: 67/67 exit 0; tampered `w_m3.mdl` (copy): `M3 skipped`, 0 M3 files, exit 6 (54/67); empty folder: skipped, exit 7; download listing and hashes unchanged | `E2-import.txt` |
| E3, E4, E7 to E11 | give, key 1, HUD 8 \| 40; 6 `TFSHOT hit` per shot (damage 15 at 80 u); shots 0.867 to 0.883 s apart, holding repeats; full reload 2 to 8 / 40 to 34; reload at 8 does nothing; interrupt at insert 2 (clip 5 to 7, no shot), held through after_reload (no shot), fresh press fires; Fire during start goes to the pump with no shell; empty: one dry click, auto reload on release; R during the pump cycle ignored | `E7-E11-sp-reload-log.txt`, `E10-E15-sp-log.txt`, `e3-give-m3.jpg` |
| E12 to E13 | shell queued per shot, eject +0.45 s, none on dry click or reload; `TFSPEED` 250 to 230 to 250 to 230 | `E7-E11-sp-reload-log.txt`, `E10-E15-sp-log.txt` |
| E15 | `ammo_12gauge` +8 each up to 40, box stays when full; drop gives `TFDROP weapon_m3 clip=3 reserve=40`, box taken again | `E10-E15-sp-log.txt` |
| E16, E20 | switch to USP, drop, `give awp` mid-reload: `insert->idle`, inserted shells kept (clip 6/7); `give m3` over the AWP swaps | `E16-E20-sp-log.txt` |
| E17 | listen server + client B, `cl_lw 1` then `cl_lw 0`: interrupt at insert 2 (clip 7, `interrupt=1`), held through after_reload, fresh press; client prediction lines agree with server at cl_lw 1; `kill` mid-reload stops it (`insert->idle`, clip kept); host sees `TFSOUND`/`TFSHELL` of B; no Host_Error | `E17-mp-host-log.txt`, `E17-mp-clientB-log.txt` |
| E18 | models renamed away: engine logs the missing files, `give m3` and a shot still run, no Host_Error; `run.bat` warns | `E18-missing-model-log.txt` |
| E19 | thirdperson: M3 held in the shotgun pose but the `p_m3` shape is only a small dark blob; the AWP `p_` model is clearly visible | `e19-thirdperson-*.jpg` |
| release | clean x64 release build OK; release SP run: no Host_Error, interrupts and reload as dev | `S1-release-sp-log.txt` |

NOT verified: damage against a player target in game (no way to place one; the per-pellet damage path is the shared `DamageAtDistance` + `TraceAttack`); sounds heard, animations seen, crosshair drawn (log and self-test only; the dynamic crosshair is covered by the Fixed profile self-test); client B's screen; MP interrupt timing is frame-rate dependent (exact windows were done in SP); `cl_lw 0` has no client prediction lines by design. E19 `p_m3` visual quality is doubtful.
