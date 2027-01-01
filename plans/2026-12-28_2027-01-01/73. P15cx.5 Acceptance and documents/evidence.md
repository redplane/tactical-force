# P15cx.5 acceptance (test build on the merged tree `tf-base-494`, own worktree and dist, TF_LOADOUT_DIR scratch, no mouse capture, 5:00 rounds, real 5 v 5, host a team-less spectator; human asked for speed: one short run, about 3 rounds each)

## Natural rounds (observations, H52)
| Run | rounds | result by condition |
|---|---|---|
| cs_italy Default | 3 | Rebels: sf-eliminated 2; Special Force: rebels-eliminated 1 |
| cs_italy_cz Default | 3 | Special Force: rebels-eliminated 1, hostages-rescued 1; Rebels: hostages-not-rescued 1 |
| cs_italy Ghost | 3 | Rebels: hostages-not-rescued 2; Special Force: rebels-eliminated 1 |
Together 9 rounds, Special Force 4 (44 % of the decided). `TFHOSTAGE approach` lines: cs_italy 32, cs_italy_cz 111, Ghost 85. Live + 30 s (`TFBOTFLANK at30-group`): no miss in any of the 9 rounds; every rescuer was collecting, forming or moving. Raw tallies in `evidence/`. The counts are observations; the balance target is task 89's (H197) and its residuals are accepted (H200).

## Tests
`tf_bot_selftest` 2778 passed, `tf_hostage_selftest` 626 passed, 0 failed on the merged tree. Real x64 build OK and `scripts\smoke-map.bat cs_italy 30`: engine log clean (logcheck --quiet, 0 warnings).

## Documents
CLAUDE.md hostage bullet and the three `.claude/agents` blocks (identical, in sync), `game/primext/TACTICAL_FORCE.md` new section "Hostage rescue after P15cx" with REPLACED marks on the escort plan and P15cv sections, proposal section 5b H135-H200 (H200 added), features.md P15cx marked done. Task 87 and H183 are marked cancelled.

## Existing tests changed (with the decision)
69 `TestRunReach`, `TestSafe`, `TestMayRun`, `saferun-*`, `zonerun-*` (H144-H147); 70 the escort stages pinned to `tf_dev_sf_old 1`, the route-search detour argument (H151); 71 `TestZoneHolderCount`, `TestDealZones`, `TestRebelHunterGoal`, the holder / hunter stages pinned to `tf_dev_rebel_old 1` (H141); 72 the ghost hostage stages of `tf_test_ghostrebel` (H157); 76 `TestDecideHostageTask` (H176); 88 `TestHostageTarget`, the `TestDecideHostage` table, two `RoundEndText` checks, stages `sametick` and `killhalf-*` (H184); 89 none. Evidence folders: the task folders 69-72, 76, 83, 86, 88, 89 and this one.
