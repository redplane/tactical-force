P12u evidence (fork tf-base-45). Dev build (TF_DEV_TESTS) for self-tests and runs, fy_dust_c11; release build for the smoke run.

E1 self-tests (E1-selftests.txt): weapons 421, accuracy 260 (224 + 36 new), scope 114, crosshair 184, minimap 48, hud 147, trigger 297 (288 + 9 new); 0 failed.
One existing test helper changed (crosshair_selftest Sample(), see the plan): without it two rest-spread checks failed (crosshair 182 passed, 2 failed).
E2 (E2-sp-ar10-usp-awp.txt): single player, tf_spread_log + tf_spread_debug, `TFSPREAD client` and `server` lines identical (sust= column):
  AR-10 eight clicks 0.25 s apart standing: 100, 95, 90, 85, 80, 75, 70, 70 (the floor); 2 s rest -> 100; five clicks then 0.75 s rest -> 84; crouched five clicks then 0.6 s rest -> 83.79;
  USP: 100, 99, 98, 97, 96 (default 1 per shot); AWP two shots 1.45 s apart: 100, 100 (recovers within the bolt cycle; spreads 0.0850 then 0.0988, as P12g).
E3 (E3-sp-moving-pause.txt): five AR-10 clicks (75), then walking back at 210 to 285 u/s: the click while moving still reads 75 (paused, not reset), then 70; 0.6 s after stopping 76.6.
E4 (E4-listen-server.txt): listen server + second client. cl_lw 1: client and server `TFSPREAD` agree (sust 100 / 95 / ... / 75 / 70.20 on both). cl_lw 0: the host log shows the server values; the cl_lw 0 client prints no prediction lines. In that run the second client fell off a ledge during the walk (both sides log tier=air, equally).
E5 release build, `smoke-map.bat fy_dust_c11 60 --no-world-lights`: `logcheck: engine log OK (0 warnings)`.
NOT verified: the cl_lw 0 HUD crosshair by eye (the TFAccuracy message with the extra short parses and the runs are clean); an M3 volley in a live game (covered by the pure test; the FAMAS burst by a context test); the feel of the spread values (`kSustainedMaxSpread` 0.10 is a tuning constant).
