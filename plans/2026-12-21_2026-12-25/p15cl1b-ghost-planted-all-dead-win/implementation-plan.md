# P15cl.1b implementation plan (no separate approval stop: the human gave the behaviour directly)
Fork branch `tf/ghost-planted-all-dead-win` from master (contains tf-base-380 and 381 and P15cl.1 = tf-base-382); tag next free `tf-base-N`; hl branch `features/p15cl1b-ghost-planted-all-dead-win`.
Files: `game_shared/tf_round_rules.{h,cpp}` (parameter + row), `server/gamerules/tf_mode.cpp` (pass `MatchOn()`), `client/tf_bomb_selftest.cpp` (new cases in `TestPlantedGhostsDead`), `server/tf_ghost_test.cpp` (sfdead stage: immediate end in Ghost), `TACTICAL_FORCE.md` (one entry).
Tests: self-test cases (Ghost: all dead + planted -> Rebel/SfEliminated; a ghost alive; no bomb -> draw; SF alive -> None; defused and exploded first; no SF on map; Default flag off -> None); live `bombround a|b|real sfdead` in Ghost (ends within 2 s, winner rebel) and in Default (waits, then the blast).
Evidence: test build on de_dust2_cz, combined-build run (master with 380, 381, 382), real-build smoke. No DB, env, FGD, weapon or data-file change.

## Outcome (2026-12-25)
Fork PR redplane/PrimeXT#383 merged, tag `tf-base-383` (master with 380, 381, 382 built and run: combined build OK). `tf_bomb_selftest` 341 passed, 0 failed. Live on de_dust2_cz: Ghost `a|b|real sfdead` ends at 0.0 s, Rebel win, sf-eliminated, mission_success (screenshot kept in .tools/runs/r14); Default `a sfdead` still waits and ends with the blast. Real build: smoke-map logcheck OK, real-build Ghost listen server with bots no Host_Error / Sys_Error / crash. The human's rule is not shared with Default (reported, not changed).
