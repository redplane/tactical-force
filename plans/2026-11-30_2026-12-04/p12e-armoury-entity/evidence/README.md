# P12e evidence

Dev build (`TF_DEV_TESTS`) of fork branch `tf/p12e-armoury-entity` from `tf-base-27`, x64, `developer 2`, `fy_dust_c11`. Single-player runs are scripted from cfg files (git-ignored under `dist\`). The items 25 and 29, counts other than 1 and unmapped numbers use the dev command `tf_dev_armoury <item> [count] [distance]` (distance 0 = at the player's feet; the armouries stack, so refusals of earlier ones keep logging once a second).

| ID | Result | File |
|---|---|---|
| E1 | clean x64 dev build and clean x64 release build; `tf_weapons_selftest` 320/0 (300 before + 20 new `TestArmoury` checks), `tf_accuracy` 114/0, `tf_scope` 60/0, `tf_crosshair` 81/0, `tf_minimap` 48/0, `tf_hud` 34/0; no existing assertion changed | `E1-selftests.txt` |
| E2 | map load prints one line `TF armoury: kept 8 of 64 armoury_entity; removed 56: item 0 x4, 1 x2, 2 x2, 3 x4, 4 x12, 5 x4, 6 x13, 7 x4, 12 x1, 13 x4, 15 x6`; 8 `TFARMOURY kept` lines (4 AWP, 4 M3) with their origins | `E1-E7-sp-log.txt` |
| E3 | M3 armoury, slot free: `TFMAG new weapon_m3 clip=8 reserve=0->40`, `TFARMOURY take item=11 ... result=take-weapon left=0` | `E1-E7-sp-log.txt` |
| E4 | holding the M3, an AWP armoury: `refused ... reason=refuse-slot-full`, once a second, the armoury stays | `E1-E7-sp-log.txt` |
| E5 | holding the M3 at 40: an M3 armoury with count 3 is `refuse-at-cap`; after each shot and reload (39) it gives `TFMAG duplicate ... 39->40`, `take-ammo left=2`, `left=1`, `left=0` | `E1-E7-sp-log.txt` |
| E6 | USP armoury while holding the USP: `TFMAG duplicate weapon_hkusp 60->100` `take-ammo`; Colt armoury while holding the USP: `refuse-slot-full`; after dropping the USP: `TFMAG new weapon_coltpython clip=6 reserve=0->30`, `take-weapon` | `E1-E7-sp-log.txt` |
| E7 | `tf_dev_armoury 4` and `99`: removed; `10 0` and `10 -2`: kept (count 1) | `E1-E7-sp-log.txt` |
| E8 | AWP armoury taken (left 0) and a USP armoury with count 2 taken once (left 1), `save e8`; after `load e8` the USP armoury is still there with `count=1` and takes its last item to `left=0`; no `item=10` line, so the emptied AWP armoury stayed hidden | `E8-save-log.txt`, `E8-load-log.txt` |
| E9 | listen server `+maxplayers 4`, client B moved onto the host (`tf_test_tp 2 1 0 0 0`), M3 armoury spawned at their feet: exactly one `TFARMOURY take` line | `E9-E10-mp-host-log.txt`, `E9-E10-mp-clientB-log.txt` |
| E10 | after the take the armoury stays empty for 2+ minutes (no `take`, no `kept` line); `changelevel fy_dust_c11` prints the summary again (8 kept) | `E9-E10-mp-host-log.txt` |
| E11 | `models\weapons\awp` renamed away: the engine logs the missing files, the AWP is still given, no Host_Error | `E11-missing-model-log.txt` |
| E12 | no `Host_Error` or `Sys_Error` in any host or client log | all |
| M3 damage | host fires the M3 at client B 64 units away: 6 `TFSHOT hit player` lines, 15 each, B's health 100 -> 10 (`tf_test_health 2`) | `E-m3-damage-mp-host-log.txt` |
| release | clean x64 release build, release run on `fy_dust_c11`: the summary line is there, `tf_dev_armoury` is an unknown command (dev only) | `S1-release-sp-log.txt` |

NOT verified: that the armoury models are visible or vanish on screen (log evidence only, no screenshot of a hidden model); that the second client sees the model disappear (the `EF_NODRAW` flag goes through the entity state; client B's screen was not inspected); walking over the 8 real `fy_dust_c11` armouries (no teleport to coordinates exists; the same entity code ran on the dev-spawned ones); which of the two overlapping players won the E9 race (the log names both "Player").
