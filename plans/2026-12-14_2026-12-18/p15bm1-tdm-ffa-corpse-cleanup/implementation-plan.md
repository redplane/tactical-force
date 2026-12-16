
## Result (implemented 2026-12-16)

Fork PR redplane/PrimeXT#249 (branch `tf/p15bm1-tdm-ffa-corpse-cleanup`, merged), tagged **tf-base-248**; hl branch `features/p15bm1-tdm-ffa-corpse-cleanup` bumps the gitlink and carries this plan and `evidence/`.

As planned, with these differences:
- `tf_corpse_rules.cpp` is added to `client/CMakeLists.txt` and `server/CMakeLists.txt` (explicit lists, not GLOBs); `tf_corpse_test.cpp` to the server list.
- Only the `PlayerDeathThink` copy (the one that makes bodies on the map in TDM / FFA) uses the timer. The other `CopyToBodyQue` callers (`respawn( p, TRUE )`, only classic; the two intermission observer copies) keep the one-argument wrapper: at the match end nothing respawns, and classic keeps bodies.
- The `TFCORPSE hide` age counts from the death (`m_flTfDiedAt` is read from a player source in `CopyToBodyQue`), so it reads 5.0.
- `tf_test_corpse` is smaller than planned: it works on synthetic copies of player 1 (timer set, reused slot clears it, the delayed `check` finds `EF_NODRAW`; it prints SKIP when a real death took the slot over), plus the stay value of the mode. The HideNow path is covered by `TestCorpseRules` only. `tf_test_tdm` / `tf_test_ffa` gained the 5 s stay check (the kill-and-wait step was replaced by the real-play log evidence below).
- Screenshots: the 2 s / 6 s pair was added afterwards, see "Screenshot evidence" at the end of this file.

Evidence (`evidence/`, test build, worktree dist, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch):
- TDM, de_dust2_cz, 6 bots, 3 min (`run_tdm_test_build.txt`): every real death logged `TFCORPSE hide ... age=5.0 why=time mode=tdm` before that player's `TFTDM respawn after=7.0`.
- FFA (`run_ffa_test_build.txt`): 16 hides at age 5.0 (the 17th is the test command's own copy).
- Classic: no `TFCORPSE hide`; team rounds (fy_dust_c11, default mode): only the test command's forced copy hides; SP: no `TFCORPSE` line, `tf_test_corpse` refuses (multiplayer only) (`run_classic_fy_sp.txt`).
- Self-tests: `tf_mode_selftest` 240 passed 0 failed, `tf_test_tdm` 12/0, `tf_test_ffa` 40/0, `tf_test_corpse` all pass.
- Builds: test and real x64 OK; real-build smoke run in TDM (`run_real_build_smoke.txt`): hides logged, no `Host_Error` or crash.

## Screenshot evidence (added 2026-12-16, after the merge)

The 2 s / 6 s pair of design 6.3 item 1 was taken afterwards (test build, own worktree dist, `de_dust2_cz`, one standing bot killed with `tf_dev_kill`, the host in noclip beside it, `r_drawviewmodel 0`; `evidence/run_screenshots.txt`). The round clock in each picture shows the seconds after the death; body gone before the respawn:
- TDM: `evidence/p15bm1_tdm_2s_after_death.jpg` (body lying, clock 09:34, death at 09:36) and `evidence/p15bm1_tdm_6s_after_death.jpg` (same spot empty, only the dropped weapons stay, clock 09:30); `TFCORPSE hide ... age=5.0 mode=tdm`, then `TFTDM respawn after=7.2`.
- FFA: `evidence/p15bm1_ffa_2s_after_death.jpg` (body, clock 09:33, death at 09:35) and `evidence/p15bm1_ffa_6s_after_death.jpg` (empty, clock 09:29); `TFCORPSE hide ... age=5.0 mode=ffa`, then `TFFFA respawn after=7.0`.
No body was left visible past 5 s; no code change.
