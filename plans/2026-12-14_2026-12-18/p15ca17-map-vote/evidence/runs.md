# P15ca.17 evidence summary (test build, own dist, TF_NO_MOUSE=1, scratch TF_LOADOUT_DIR)

Maps installed in the dev dist: as_oilrig, de_dust2_cz, fy_dust_c11, de_crossfire (a levelshot test file was placed for fy_dust_c11).

| Run | Result (log lines) |
|---|---|
| `tf_map_vote_selftest` | 69 passed, 0 failed; `tf_create_server_selftest` 71 passed (unchanged) |
| A: TDM on as_oilrig, host votes FFA then de_crossfire | `TFVOTE begin humans=1 ... current=Team Deathmatch`; stage play; `vote player=1 option=3`; `close stage=play why=all-voted`; `result stage=play winner=Free For All counts=0,0,1 why=votes`; stage map (3 maps, current map left out); result de_crossfire; show; `TFVOTE mode tf_mode="ffa"`; `TFNEXTMAP ... next=de_crossfire why=vote`; new map `TFMODE client mode=3` (FFA) |
| B: Default (bomb defuse) on de_dust2_cz, votes Default then fy_dust_c11 | stage 2 offers as_oilrig, de_crossfire, fy_dust_c11 with labels "VIP assassination", "bomb defuse", "team rounds, melee only" and the levelshot; Escape hides the screen (`TFVOTEMENU close why=escape`), the show stage reopens it; no `tf_mode` change (same game play); new map `TFMODE client mode=4` (rounds) |
| C: second client (TF_INSTANCE=c2) | host votes FFA, client TDM: counts 0,1,1 on both screens, `why=tie-current` (TDM, the current play); map stage host 1, client 2: `why=tie-random`; early close `all-voted` |
| C3/C4: late joiner | play stage frozen (`tf_test_mapvote freeze`), a client joins during it: `TFVOTE state player=4 stage=play`, the client opens the screen, `vote player=4 stage=play option=1`; the host releases and votes: `result stage=play winner=Default counts=1,0,0` |
| D: dedicated server, bots only | `TFVOTE skip why=no-human`, `TFNEXTMAP ... why=same-map` (today's path) |
| E: `tf_map_vote 0` | `TFVOTE skip why=off`, `TFNEXTMAP` random pick (today's path) |
| Screens | `1-` .. `7-*.jpg` (1600x900 and 1280x1024) |
| Real build | smoke run single-player (`smoke-map.bat as_oilrig`): logcheck OK, no `TFVOTE` line; real MP run (TDM, 2 bots) to quit: no Host_Error / Sys_Error |

After the rebase on P15ca.14: see the section "Final killcam" below.

## Final killcam (after the rebase on tf-base-287, P15ca.14)

`GoToIntermission` calls `Begin( now, tf_killcam_server::FinalHoldUntil())` and the interim hold of P15ca.14 in `Think` is replaced by the vote's own hold (the mp_chattime path counts from `FinalHoldUntil()`; `OnMatchWinningKill` is kept). TDM with both team scores at 99, a bot kills the host (the 100th team kill): `TFKILLCAM final start ... why=match`, the killcam plays (`8-final-killcam-before-vote`), `TFTDM match handover t=25.9`, `TFVOTE begin ... resultEnd=31.9` (the result stage starts when the killcam hold ends, 27.9), `TFKILLCAM final end hold=1.0`, then `TFVOTE stage=play` and the screen opens (`9-vote-opens-after-final-killcam`); log lines in `final-killcam-run.txt`. Self-tests after the rebase: tf_map_vote 69, tf_killcam 82, tf_intermission 18, tf_create_server 80, tf_mode 246, all passing. Real build: single-player smoke logcheck OK (no TFVOTE line), multiplayer run to quit without errors.
