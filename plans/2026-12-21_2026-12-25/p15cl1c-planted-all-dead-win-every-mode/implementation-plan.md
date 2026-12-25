# P15cl.1c implementation plan (no approval stop; the human decided)
Files: `game_shared/tf_round_rules.{h,cpp}`, `server/gamerules/tf_mode.cpp`, `client/tf_bomb_selftest.cpp` (one pre-existing line changed with the human's decision, the P15cl.1b cases without the flag), `server/tf_ghost_test.cpp`, `TACTICAL_FORCE.md`.
Outcome: `tf_bomb_selftest` 339 passed, 0 failed; live on de_dust2_cz Default `a|b sfdead` and Ghost `a sfdead` end at 0.0 s (Rebel, sf-eliminated); real-build smoke-map logcheck OK and a real-build Ghost listen server with bots without Host_Error / Sys_Error / crash. The Ghost `real sfdead` run found no bot plant within 150 s (bot chance; covered in P15cl.1b).
Fork PR redplane/PrimeXT#384 merged, tag tf-base-384 (e3281d3c).
