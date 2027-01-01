# P15dc.1 evidence (2027-01-02)

Source: `hl` branch `features/p15dc1-gungame-order` with `game/primext` at `tf-base-499` (fork PR #500, branch built and tested before the merge; the only change merged in between was P15da.3's HUD hide, six unrelated lines). Test build in the worktree `D:\big-projects\hl-p15dc1` with its own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, 1600x900, de_dust2, 3 to 7 bots. One short run per case; the files here are the `TF` / `PASS` / `FAIL` lines of each run's `engine.log` (the equip and carry lines are left out for size). No screenshots: the human asked for speed; the log lines show each case (`keep`, `spawn-apply`, `seq pass`, `step`).

| Case | Run | Result | File |
|---|---|---|---|
| Random TDM, every gungame stage | `+tf_mode tdm +tf_deathmatch_type gungame +tf_bot_quota 5` | `tf_gungame_selftest` 84/0; `spawn` 13, `kept` 12, `roll` 3, `nocount` 3, `multikill` 2, `posthumous` 5, `posthumous-knife` 2, `notes` 7, `carry` 12, `join` 2, `knife-tdm` 5, `noloadout`, `extras`, `drop`, `death`, `pickup`, `ammo`, `give`, `bot-same-rules` all 0 failed | `rand-tdm.txt` |
| Random FFA | `+tf_mode ffa` | `spawn`, `bot-same-rules`, `kept`, `roll`, `multikill`, `posthumous`, `posthumous-knife`, `restart`, `nocount`, `notes`, `carry`, `knife-ffa` all 0 failed; 24 `TFGUNGAME keep` lines after deaths with no counting kill, `roll` only after kills | `dc1ffarand.txt` |
| Sequential TDM | `+tf_gungame_order sequential` | `order`, `kept`, `roll`, `multikill`, `posthumous`, `posthumous-knife`, `seq-steps`, `seq-pass`, `seq-late`, `seq-team`, `restart`, `nocount`, `notes`, `carry`, `join`, `bot-same-rules`, `knife-tdm`: 0 failed. `seq pass=1 n=26 ... prev-last=none`, later `seq pass=2 n=26 first=weapon_coltpython prev-last=weapon_deagle`; player 1 and bots at the same `step=` get the same `weapon=` (`step player=1 ... step=26 pass=2 weapon=weapon_coltpython`, the same for player 2); `spawn-apply player=1 pending=1` for a kill made while dead; `restart order=sequential first=weapon_mp7` at every match start | `dc1tdmseq.txt` |
| Sequential FFA | `+tf_mode ffa +tf_gungame_order sequential` | the same stages in FFA, 0 failed | `dc1ffaseq.txt` |
| Order from the vote | `+tf_gungame_order_vote sequential +tf_gungame_order random` | `order=sequential requested=sequential why=voted match=on`, the cvar empty after the load (`order-vote` 2/0) | `dc1vote.txt` |
| Unknown order | `+tf_gungame_order zzz` | `TFGUNGAME order-bad value="zzz"`, `order=random ... why=bad-host`, played Random (`order-bad` 1/0) | `dc1bad.txt` |
| Default TDM | `+tf_deathmatch_type default` | `default` 3/0, `noextras` 6/0; no `TFGUNGAME` equip, keep, step or roll line; `order=random ... match=off`; `TFLOADOUT equip` as before | `dc1def.txt` |
| Other self-tests | one run | `tf_map_vote_selftest` 252/0, `tf_bot_selftest` 2778/0, `tf_loadout_selftest` 549/0, `tf_create_server_selftest` 176/0, `tf_handshake_selftest` 49/0, `tf_server_list_selftest` 46/0, `tf_nemesis_selftest` 91/0, `tf_test_handshake` 18/0, `tf_test_mapvote dm-kind|dm-worst` ok | `dc1self.txt` |
| Every pool gun (bots, Sequential FFA) | `tf_test_gungame botguns` | 6 bots, 30 s per gun: 26/26 (`dc1bg6.txt`). Two earlier runs with a shorter time or fewer bots were timing misses, not failures of the rules: 12 s per gun 23/26 (ar10, ump45, xm1014), 5 bots 30 s 25/26 (the Scout: a bot fired 0 to 4 shots and hit nothing in 3 tries) | `dc1bg6.txt`, `dc1bg12.txt`, `dc1bg30.txt` |
| Real-build smoke | `scripts\smoke-map.bat de_dust2 40` (kind=game): `logcheck: engine log OK (0 warnings)`; a quiet Gun game listen server (`+tf_mode ffa +tf_deathmatch_type gungame +tf_gungame_order sequential +tf_bot_quota 5`, about 100 s): `logcheck --quiet` OK | `real-smoke.txt`, `real-gungame-quiet-engine.log` |

Notes on the batch: the stage `bot-same-rules` runs first in the later batches because `notes`, `join` and `knife-tdm` leave the teams at limit - 1 (the knife stage strips living members and the test resets the score by hand, so they stay knife only until they die), an artefact of the batch noted in task 82 too. A first Sequential TDM run failed two checks in `seq-steps` / `seq-pass`: the test let a dead bot "kill" (its kill was correctly queued and applied at its respawn, `spawn-apply`); the tests were fixed to revive the killer first (no rule was changed).

## Existing checks

`multikill` is made order-aware (Sequential checks the three steps and the gun landed on instead of the chained draws); no check was weakened or removed. No `tf_version.h` change.

## Left open

Task 100 (Create Server row, vote, server list, client version), task 101 (acceptance and documents). A screenshot of a kept respawn was not taken (speed).
