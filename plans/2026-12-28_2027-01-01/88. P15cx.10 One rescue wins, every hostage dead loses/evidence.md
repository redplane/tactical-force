# P15cx.10 evidence (test build, own worktree and dist, TF_LOADOUT_DIR scratch, no mouse capture)

Self-tests: `tf_bot_selftest` 2738 passed, 0 failed (TestKeeperCount adds 3 checks); `tf_hostage_selftest` 623 passed, 0 failed.
Changed existing checks (H184): TestHostageTarget, TestDecideHostage (N table), RoundEndText (two strings).

Stages (tf_test_hostage, cs_italy, 4 hostages, multiplayer): rescuehalf ok (sf hostages-rescued at rescued=1 target=1), sametick (N-1 dead, last rescued) ok sf hostages-rescued,
killhalf-world / -rebel / -sf ok (rebel hostages-killed only at dead=4; frag deltas 0 / +4 / -4), rescue ok (sf hostages-rescued), timeout ok (rebel hostages-not-rescued), hud ok (RESCUED/DEAD counts sent).
End texts logged via `TFHOSTAGE end-text`. Configs in `evidence/`.

Natural rounds, cs_italy, 5:00, real 5 v 5, host team-less spectator (3 complete): Rebels won all three (hostages-not-rescued 300 s, sf-eliminated 77 s, sf-eliminated 110 s); no rescue happened,
so no round ended by the first rescue in natural play (observation). Keepers at work: `TFBOTH keeper slot=.. zone=0 dist=13.8-18 m` and `split ambushers=3-4 keepers=1` every round (1 zone cluster -> 1 keeper).
Only one zone cluster exists on cs_italy; the two-keeper case (cs_office) is covered by TestKeeperCount only.

Real x64 build OK; smoke-map cs_italy: engine log OK.

Deviations: the keeper uses the existing holder post (within 15 m of the zone, not 12 m with H155 sight limits); keeper log has no spot/sight fields; no stage `keepers` / `win-clock` / `hud-targets` under those names (the existing stages rescuehalf, timeout and hud cover them).
