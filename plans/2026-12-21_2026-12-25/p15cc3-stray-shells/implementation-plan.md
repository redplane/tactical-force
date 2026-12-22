
## Outcome (implemented 2026-12-22; fork PR redplane/PrimeXT#308, tag `tf-base-308`)

Deviations from the plan: no `tf_dev_shell_log` cvar (the `TFSHELL make ... dist=` line is an `at_aiconsole` log in both builds, shown only at developer >= 1); `tf_shells.h` stayed header-only; a test-build client command `tf_dev_shell_queue <ent> [delay]` (in `client/scope_selftest.cpp`) queues a delayed AWP casing for evidence, because a bot match rarely fires the delayed weapons. The existing `TestDelayedShells` was not touched (`Queue`'s new argument has a default). "Alive" for a remote shooter = his `curstate.weaponmodel` is not 0 (a killed player's weapon model is cleared); shown by `why=dead`. P15cc.6 had not merged (tag was still tf-base-307), so no rebase; `RemoteViewPitch` is unaffected (P15cc.6 changes only the server's blending).

Self-tests (`evidence/selftest-baseline-compare.txt`): tf_scope_selftest 159 passed / 7 failed, tf_weapons_selftest 1252 / 6; baseline at tf-base-307 in the same dist 154 / 7 and 1240 / 6, the FAIL lines identical (none concerns shells). All 17 new P15cc.3 checks pass.

Evidence (test build, `TF_LOADOUT_DIR` scratch, own worktree and dist, cfgs and `extract-*.txt` in `evidence/`):
- `extract-bot-match.txt`: de_dust2_cz, 8 slots, 5 min, AWP / M3 / Scout / XM1014 / Serbu given to bots every 50 s: 114 casings made, the largest casing-to-shooter distance 24 u (all under 40); 51 casings refused (35 `not-drawn`, 16 `gone` = a shooter the client has never been sent), each of which the old code would have made at the shooter's real eye (a stray casing).
- `extract-delayed-scenarios.txt`: the delayed path on de_dust2_cz: far bots `not-drawn` / `gone`; a drawn bot next to the player `make dist=11`; killed within the delay `why=dead`; weapon switched within the delay `why=switched`; casings queued before and during a replay never appear after it (and none are made during it); natural delayed bot casings of unseen shooters appear as `skipped why=not-drawn`.
- `extract-sp.txt`: single-player (fy_dust_c11), player XM1014 and AWP: 7 casings, `local=1`, dist 24, delayed casings late by < 0.05 s.
- `smoke-real-build.txt`: real build, de_dust2_cz, 60 s, logcheck quiet OK.
- Files: fork `tf_shells.h`, `tf_delayed_shells.{h,cpp}`, `events/base_game_event.cpp`, the five delayed fire events, `tf_killcam_client.cpp`, the two selftest files, `TACTICAL_FORCE.md`.
