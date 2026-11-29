P12t evidence (fork tf-base-44). Dev build (TF_DEV_TESTS) for self-tests and runs, fy_dust_c11.

E1 self-tests (E1-selftests.txt): weapons 421, accuracy 224, scope 114, crosshair 184, minimap 48, hud 147 (138 + 9 new), trigger 288; 0 failed.
E1b: the same hud suite BEFORE the fix: 3 of the 9 new checks FAIL (tf_hud_selftest 144 passed, 3 failed).
E2: end-to-end, pistol active + AR-10 carried, hud_fastswitch 1: BEFORE the fix `slot1` does nothing; AFTER the fix `slot1` deploys the AR-10 (TFSPEED weapon=20) and `slot2` returns to the pistol.
E3: release build, `smoke-map.bat fy_dust_c11 60 --no-world-lights`: logcheck OK (0 warnings).
NOT verified: a listen-server run (the change is client-only HUD code and does not touch networking); the weapon list drawing with the sixth entry was not looked at by eye.
