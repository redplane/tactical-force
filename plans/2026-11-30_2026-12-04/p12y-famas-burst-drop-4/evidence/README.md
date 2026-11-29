P12y evidence (fork tf-base-49).
E1 (E1-selftests.txt): weapons 421, accuracy 262, scope 117, crosshair 184, minimap 48, hud 147, trigger 304; 0 failed.
E2 (E2-live-burst.txt): live single player, FAMAS in Burst mode, tf_spread_log: round 1 0.0040 (sust 100), round 2 0.0080 (96), round 3 0.0120 (92). Four bursts about 0.6 s apart: the next burst starts at 94.12, 88.12, 82.12 (the loss carries over: 12 points lost, about 6 regained in 0.6 s) and the 4th ends at 74.12; after a 2 s rest a burst starts at 100 again. Client and server lines identical.
E3 release build + smoke-map.bat fy_dust_c11 60 --no-world-lights: logcheck OK (0 warnings).
NOT verified: a listen-server run; the feel.
