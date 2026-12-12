# P15az.12 evidence

Test build (`scripts\build-game.bat x64 test`, own dist in a separate clone, never the human's `dist\x64`), `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, `TF_EXPECT_KIND=test`, map `fy_dust_c11`. The real input is used: `+duck`, `+speed` (the walk key), `+forward`, `+moveright`. `tf_dev_speed_log 0.1` prints the horizontal speed every 0.1 s (`TFSPEEDLOG`); the tables are the maximum of the samples of each case (the plateau). "Before" is the same build with `PM_Duck` temporarily back to the P15az.11 factor (and the P15az.13 rule off); "after" is the shipped code. SP = `+map`, MP = a listen server (`+maxplayers 4`).

| case (u/s) | before SP | before MP | after SP | after MP |
|---|---|---|---|---|
| empty-handed crouch + walk key + forward | 4.1 | 4.5 | **49.1** | **49.1** |
| empty-handed crouch + walk key + strafe | 4.1 | 4.5 | **49.1** | **49.1** |
| empty-handed crouch + walk key + diagonal | 5.8 | 6.3 | **49.1** | **49.1** |
| shield crouch + walk key + forward | 5.1 | 5.4 | **49.1** | **49.1** |
| empty-handed crouch run (no walk key) | 49.0 | 48.8 | 49.1 | 49.1 |
| shield crouch run (no walk key) | 48.9 | 48.9 | 49.1 | 49.1 |
| shield standing run | 117.0 | 117.0 | 117.0 | 117.0 |
| shield standing walk key | 68.0 | 68.0 | 68.0 | 68.0 |
| empty-handed standing walk key | 68.0 | 68.0 | 68.0 | 68.0 |

(The empty-handed standing run is 147.0 SP / 134.0 MP before and 133.0 SP / 134.0 MP after: the `maxspeed` of the server (a weapon penalty in the log, the `maxspeed` column of the tables) differs between the runs, not the code: standing movement is not touched.)

Files: `speed-{sp,mp}-{before,after}.txt` (the per-case tables with the maxspeed and the crouch flag), `log-selftests-summary.txt` (all 29 suites, 0 failed; `tf_weapons_selftest` 1147 passed, 15 new checks), `real-build-smoke-{sp,mp}.txt` (the real build: the shield given, crouch + walk key + forward, no `Host_Error`, `TFSPEED max=117.532 weapon=43`), `cfg/` (`az12_speed.cfg`, `az12_selftests.cfg`, `az12_real.cfg`).

Note: this dist was assembled in a fresh clone; two weapon skins and some sources were not importable there, so the missing files (models, sounds, sprites) were copied (read only) from the existing install so that the `P13p precache` self-test, which needs every p_ model, could pass.
