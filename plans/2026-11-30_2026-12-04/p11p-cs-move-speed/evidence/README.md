# P11p evidence

Dev build (`-DTF_DEV_TESTS`), fy_dust_c11, x64, fork tag `tf-base-22` (`cl_showpos 1` readouts, cropped into montages; no `Host_Error` in any run).

| ID | Result | File |
|---|---|---|
| S1 | clean x64 release build and dev build; `tf_weapons_selftest` 205 passed / 0 failed (includes the new tf_speed cases), `tf_accuracy_selftest` 100/0, `tf_crosshair_selftest` 75/0 | `S1-selftests.txt` |
| S2 | SP: HK USP run velocity 250.00 (was 320), Colt Python 250.00, no weapon (dropped) 250.00. `TFSPEED max=250 penalty=0 weapon=16` at spawn; no further lines because the value never changed (the log prints on change only) | `S2-S3-sp-speeds.png` (rows: USP, walk, duck, Colt, no weapon), `S2-sp-tfspeed.txt` |
| S3 | SP: walk key (`+speed`) 120.00, crouch-run 83.25 | `S2-S3-sp-speeds.png` |
| S4 | listen server + second client: running while switching USP and Colt with `cl_lw 1` and `cl_lw 0`: host and client both 250.00 in every screenshot (the first host shot, velocity 0 and the client's first, 4, are the spawn wall). `cl_showerror 1` was on; prediction error was not measured numerically (no visible snap noticed in the screenshots, which were not a video) | `S4-S6-host-speeds.png`, `S4-S6-clientB-speeds.png`, `S4-host-tfspeed.txt` |
| S5 | **not run**: dying and spectating in MP (spectator speed is untouched by code: dead and observing give 0 = no clamp, and a self-test covers it) | |
| S6 | `sv_maxspeed 200` on the listen server: host and client both 200.00; back to 320 restores 250 | same montages |

The floor (120) cannot be reached by a current weapon; the self-test covers it.
