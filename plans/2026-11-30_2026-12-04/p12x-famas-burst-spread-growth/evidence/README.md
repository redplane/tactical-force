P12x evidence (fork tf-base-48).
E1 self-tests (E1-selftests.txt): weapons 421, accuracy 260, scope 117, crosshair 184, minimap 48, hud 147, trigger 303; 0 failed.
E2 (E2-live-burst.txt): live single player, FAMAS in Burst mode, tf_spread_log + tf_spread_debug: every burst is round 1 0.0040 (sust 100), round 2 0.0060 (98), round 3 0.0080 (96); client and server lines identical; four bursts.
Note: the next burst (0.55 s later) starts at sust 100 again: 6 points are recovered within ~0.6 s (0.3 s hold + 20 points/s), so the growth shows inside a burst and in sustained full-auto, not between spaced bursts.
E3 release build + smoke-map.bat fy_dust_c11 60 --no-world-lights: logcheck OK (0 warnings).
NOT verified: a listen-server run; the feel of the burst.
