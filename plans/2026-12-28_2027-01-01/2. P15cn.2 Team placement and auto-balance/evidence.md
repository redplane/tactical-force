# P15cn.2: Team placement and auto-balance: evidence

Test build (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` = a scratch folder, own worktree and own dist
(`.claude/worktrees/p15cn1`), multiplayer listen server (`+maxplayers 8`) with a second human client (instance `c2`, slot 4 with 2 bots, slot 2 with none) and bots from `tf_bot_quota 2`
(`tf_dev_bot_pause 1`, `tf_weather off`: no Weather stage). The match is ended with `tf_test_mapvote start` (or `on_connect`); the host votes through the real client path
(`tf_dev_mapvote_script`, slow motion only for the screenshots); the second human is either another client or driven by `tf_test_mapvote vote_as`. After the level change the server
checks itself with `tf_test_teamvote at <seconds> ...` (steps counted from the start of the next level): `status`, `counts`, `check <slot> <team> <why>`, `balance`.
Screenshots are 1200x675 JPEG copies of the 1600x900 PNGs in `evidence/`; the log lines of every run are in `evidence/log-*.txt`.

## Self-tests
| Command | Result |
|---|---|
| `tf_team_vote_selftest` | **47 passed, 0 failed** (14 before; 33 new cases: decide, moves, forced bots, non-voters, balanced, reservation), multiplayer and single-player (`log-selftests-mp.txt`, `log-K6-plan-safety.txt`) |
| `tf_map_vote_selftest` | **169 passed, 0 failed** (unchanged), multiplayer and single-player |
| `tf_test_teamvote check ...` / `balance` | `ok` in every run below (the two `FAIL` lines of the first K2 run were a wrong slot in the script, rerun clean) |

## Runs
| Run | What | Result in the log | Screenshot |
|---|---|---|---|
| K1 Default, **nobody moved** | `de_dust2_cz`, 2 bots, both humans vote Rebel | `TFTEAMVOTE decide humans=2 bots=2 force=any rebels=2 sf=2 botsRebel=0 botsSf=2 moved=0`; both `why=voted`; new map: `plan active`, `apply ... team=rebel why=voted`, `TFTEAM assign ... why=vote` for both; the bots join Special Force; `balance: ok rebel=2 sf=2` | `K1_default_show_your_team_rebel_voted_second_human` (the real "Your team: Rebel" line of the second human), `K1_default_new_map_*` |
| K1b next map only | on the voted map a Free For All vote wins | `TFVOTE stage=team skipped why=no-teams mode=free-for-all`, no `decide`, no plan: `status: active=0`, both humans `check ... none`; the map after the voted one never sees the placement | |
| K2 Team Deathmatch, **a move** | no bots, both vote Rebel, the host picks last | `decide humans=2 bots=0 rebels=1 sf=1 moved=1`; host `team=sf why=moved`, second human `team=rebel why=voted`; new map `TFTEAM assign player=1 team=sf why=vote-moved`; `balance ok` | `K2_tdm_show_your_team_special_force_host_moved` (the host's scoreboard still shows him on Rebel: the screen announces the placement), `K2_tdm_new_map_host_special_force` |
| K2b next map only | the host runs `changelevel` on the voted map | no plan active (nothing was committed), `TFTEAM assign player=1 team=rebel why=auto`, `player=2 team=sf why=auto` (the menu choice rules again), checks `none` | |
| K3 Ghost, **forced bots** | `tf_bot_join_team rebel`, 2 bots, both vote Rebel | `decide humans=2 bots=2 force=rebel rebels=2 sf=2 botsRebel=2 botsSf=0 moved=2`; both `why=moved`; the label reads "Special Force" (the hunters); new map `why=vote-moved`; `counts` while the second human loads: `rebel=2 sf=1 reserved=1` (his place is held) | `K3_ghost_forced_rebel_bots_show_your_team_special_force`, `K3_ghost_new_map_hunter_teammate` |
| K4 **hostage rescue** (`cs_italy_cz`), a non-voter | the second human votes Special Force, the host does not vote | `TFVOTE stage=team ... mode=hostage-rescue`; `close stage=team why=time`; `decide humans=2 bots=2 rebels=2 sf=2 botsRebel=2`; host `pick=none team=sf why=random`, second human `why=voted`; new map `why=vote-random` / `vote`; `balance ok` | `K4_hostage_team_stage_host_does_not_vote`, `K4_hostage_show_your_team_special_force_random`, `K4_hostage_new_map_cs_italy_cz` |
| K5a a **voter does not come back** | the second human (voted Rebel) is killed at the level change | bots join with his place reserved: `counts: rebel=1 sf=2 reserved=1` at 2.5 s, still at 6, 20, 40 and 59 s; at 60 s `TFTEAMVOTE reserve end missing=1`, `reserved=0`; the host stays on Rebel (nobody already placed is moved) | `K5a_voter_missing_new_map_after_reserve_end` |
| K5b a **late joiner** | the killed human is restarted 25 s later (the engine keeps the dead client's slot until it times out, so he arrives in a new slot, with no entry) | `TFTEAM assign player=5 team=rebel why=auto` (no `apply`), not balanced for him (goal Q12), `reserve end missing=1` | |
| K8 a **late joiner who never voted** | host votes Rebel with 2 bots; a second human connects 12 s into the voted map | `TFTEAM assign player=4 team=sf why=auto`; `balance: ok rebel=2 sf=2` | `K8_late_joiner_new_map` |
| K6 plan safety | `plan_fake` then `changelevel` / single-player | `plan dropped why=other-map plan=cs_office map=de_dust2_cz`; a plan for the right map applies (`apply ... why=moved`, `check ok`); a plan for `de_dust2_cz` then `changelevel cs_office`: `plan dropped why=other-map plan=de_dust2_cz map=cs_office`; then `maxplayers 1` + `map`: `plan dropped why=singleplayer`, single-player map loads, `status: pending=0 active=0`, both self-tests pass | |
| D / E Free For All, Zombie wins | the vote from P15cn.1 | `TFVOTE stage=team skipped why=no-teams mode=free-for-all` / `mode=zombie`; **no** `TFTEAMVOTE decide` (0 lines) | |

Not run live (only two humans can be started on this machine): the pure cases with 4 or 6 humans (4 Rebel + 4 bots, 6 Rebel + 2 bots, 5 Rebel, ties by order and slot) are the `tf_team_vote_selftest` cases.

## Notes found while testing
- **A human's engine user id does not survive the level change** (the host's id went 1 -> 4: the engine reconnects every client). The design keyed the plan by slot and user id, so no returning human matched at first. The plan now keys by slot and the engine auth id (`ID_LOOPBACK` for the listen host, a per-installation hash for a client); a name is not used (the engine renames a client whose name is taken, and every client is called "Player" by default).
- `Decide` places bots before non-voters, as designed, so the logged `botsRebel` / `botsSf` of the decision can differ from what the quota later does once the non-voters are known; the human teams are fixed by the plan and the quota (with the reservation) always reaches a balanced result (K1, K3, K4, K8).
- The second human's screenshots land in the same folder as the host's (shared `scrshots`); the Show screen shows the local player's row highlighted in the scoreboard, which tells whose screen it is.

## Real build
`scripts\build-game.bat x64` (kind `game`): `scripts\smoke-map.bat de_dust2_cz 40` (single-player) `logcheck: engine log OK (0 warnings)`; 4-player listen servers with 2 bots (`+maxplayers 4 +tf_bot_quota 2`) on `de_dust2_cz` and on `cs_italy_cz`, run to `quit`: `logcheck --quiet` OK (0 warnings) for both, no `Host_Error` / `Sys_Error`. (The real game's log is quiet, so the team lines are evidenced in the test build above; the placement code is the same in both builds.)

## After merging master (tag `tf-base-406`)
The branch was merged with the fork's master (P15co chat) before the merge; the test build was rebuilt, `tf_team_vote_selftest` (47) and `tf_map_vote_selftest` (169) pass again, and run K2 (Team Deathmatch, host moved, then a map load with no vote) was repeated with the same result (`log-K2-tdm.txt` and `log-selftests-mp.txt` are the post-merge logs).
