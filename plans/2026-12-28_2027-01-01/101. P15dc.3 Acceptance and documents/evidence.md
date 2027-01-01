# 101. P15dc.3 evidence (2027-01-02)

Source: `hl` branch `features/p15dc3-gungame-order-acceptance`, `game/primext` at `tf-base-505` (fork PR #505: docs plus one stale check, see "Changed checks"; it also contains PR #506 of another task, the ACOG draw, which is unrelated).
Test build (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), own worktree `D:\big-projects\hl-p15dc1` with its own dist, `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, 1600x900, de_dust2 (Create Server form: as_oilrig; vote and list runs: de_dust2_cz).
One short run per row, bots 2 to 5; the text files are the matching lines of each run's `engine.log`, screenshots are 1200-wide JPEG copies. The stage runs before the last rebuild (tf-base-503 + the nemesis check) and the
screenshot / list / vote runs after it (tf-base-505) show the same code for Gun game (505 only adds the ACOG draw).

## Self-tests (`selftests.txt`, one multiplayer run on tf-base-503 + the fixed nemesis check; the merged source differs only by PR #506)

| Test | Result |
|---|---|
| `tf_gungame_selftest` | 84 passed, 0 failed |
| `tf_map_vote_selftest` | 290 passed, 0 failed |
| `tf_create_server_selftest` | 186 passed, 0 failed |
| `tf_handshake_selftest` | 60 passed, 0 failed |
| `tf_server_list_selftest` | 49 passed, 0 failed |
| `tf_version_selftest` | 34 passed, 0 failed |
| `tf_bot_selftest` | 2778 passed, 0 failed |
| `tf_loadout_selftest` | 659 passed, 0 failed |
| `tf_nemesis_selftest` | 91 passed, 0 failed (first run 90 / 1: the stale check, fixed) |
| `tf_test_handshake` | all ok, 0 FAIL (1.1.0 accepted, 1.0.0 refused as too old) |
| `tf_test_mapvote` dm-kind, dm-worst, gg-order (incl. the tie at random), dm-zombie-both, zombie-kind, timeline, ties | all summaries failed=0 |

## Evidence rows

| # | AC | Run | Result | Files |
|---|---|---|---|---|
| 1 | AC1 | TDM Gun game, Random, 5 bots + host | `spawn` 9/0, `kept` 12/0, `roll` 3/0, `nocount` 3/0, `multikill` 2/0, `carry` 12/0, `join` 2/0, `bot-same-rules` 9/0; in a second run `posthumous` 5/0, `posthumous-knife` 2/0, `notes` 7/0, `knife-tdm` 5/0. The host is killed by `kill` (no counting kill): `TFGUNGAME keep player=1 weapon=weapon_m3` then `equip ... why=spawn-kept weapon=weapon_m3 reserve=56`, screenshots before death and after the respawn both show the M3, 8 / 56. A kill: `TFGUNGAME roll`; a kill made while dead: `spawn-apply player=1 pending=1` then `roll` | `ac-tdm-rand.txt`, `tdm-random-m3-before-death.jpg`, `tdm-random-m3-kept-after-respawn.jpg` |
| 2 | AC1 | FFA Gun game, Random, 5 bots | `spawn` 13/0, `kept` 12/0, `roll` 3/0, `posthumous` 5/0, `restart` 3/0, `knife-ffa` 5/0; screenshots before / after a `kill` | `ac-ffa-rand.txt`, `ffa-random-gun-*.jpg` |
| 3 | AC2 | TDM Gun game, Sequential, 5 bots | `order` 10/0, `seq-steps` 5/0, `seq-pass` 3/0, `seq-late` 3/0, `seq-team` 4/0, `restart` 3/0, `order-vote` 2/0, `knife-tdm` 5/0. `seq pass=1 n=26 ... prev-last=none`; player 1, 2 and 3 at the same `step=1` get `weapon_p90`; `tf_dev_gungame_roll 1 2` moves 2 steps; `seq pass=2 n=26 first=weapon_elite prev-last=weapon_xm1014` (first differs), players 1 and 2 at `step=26` / `28` with the same guns in pass 2; `restart order=sequential first=weapon_aug` (the same first gun as pass 1) | `ac-tdm-seq.txt` |
| 3b | AC2 | `+tf_gungame_order zzz` | `TFGUNGAME order-bad value="zzz"`, plays Random, `order-bad` 1/0. (In the Sequential batch this stage fails by design: it checks a bad host value, so it was run alone.) | `ac-bad.txt` |
| 4 | AC3 | Create Server 1600x900 | Default TDM: no Weapon order row (`orderrow=-1`); a real click on Gun game shows the row, Random the first time; a click on Sequential selects it (`order=sequential`); FFA with Random shows the row; Default hides both rows (`gungameorder refused row-hidden`); started: `TFCREATE start ... deathmatchtype=gungame gungameorder=sequential`, then `TFGUNGAME order=sequential requested=sequential why=host match=on`. The 1024x768 layout was checked in task 100 (17 rows) and not repeated | `create-server.txt`, `create-1600-*.jpg` |
| 5 | AC4 | End-of-match vote (scripted voter, `tf_test_mapvote start`) | the Play stage has 19 options; TDM and Gun game picked: the order row shows with its hint (screenshot) and the stage waits for an order pick; `TFVOTE gungame-order play=tdm order=sequential counts=1,0 why=votes`, `tf_gungame_order_vote="sequential"`, the Show stage reads "Team Deathmatch (Gun game, Sequential)", the voted map `TFGUNGAME order=sequential ... why=voted`. The tie at random and the no-voter case: `tf_test_mapvote gg-order` (selftests). The host order on the map after: every run without a vote logs `why=host` (the host-setting rows above); the second vote of the script did not run (the map change drops the rest of the script cfg), so "the map after" is shown by those rows and by task 100's evidence, not by a chained vote | `vote.txt`, `vote-1600-*.jpg` |
| 6 | AC5 | Join Server on a second instance | "Team Deathmatch (Gun game, Sequential)" (TDM host) and "Free for all (Gun game, Random)" (FFA host); the filter "Team Deathmatch" keeps the row | `list-version-sp.txt`, `list-1600-*.jpg` |
| 7 | AC6 | second instance with `tf_dev_client_version 1.0.0` | refused: "Your Tactical Force 1.0.0 is too old for this server (it accepts 1.1.0 to below 2.0.0)." and host `TFHANDSHAKE refuse ... version="1.0.0" verdict=too-old`; cleared, the same client is accepted (`accept ... version=1.1.0`) | `list-version-sp.txt`, `client-1.0.0-refused-console.jpg` |
| 8 | AC7 | Default TDM, Default FFA (`+tf_deathmatch_type default`); single-player; knife stage | `default` 3/0 and `noextras` 6/0 in both, no `TFGUNGAME equip`, `match=off`; single-player `de_dust2`: `TFLOADOUT equip ... mode=classic sp=1`, `TFGUNGAME ... match=off`, `tf_gungame_selftest` 84/0; the P15cz knife stage `knife-tdm` 5/0 (Random and Sequential runs), `knife-ffa` 5/0 | `ac-def-tdm.txt`, `ac-def-ffa.txt`, `list-version-sp.txt` |
| 9 | AC8 | real build (`scripts\build-game.bat x64`, kind=game) | `scripts\smoke-map.bat de_dust2 40`: `logcheck: engine log OK (0 warnings)`; a quiet Gun game listen server (`+tf_mode ffa +tf_deathmatch_type gungame +tf_gungame_order sequential +tf_bot_quota 5`, about 170 s): `logcheck --quiet` OK | `real-smoke.txt` |

## Changed checks

- **Found by this acceptance and fixed (fork PR #505):** `tf_nemesis_selftest` "the vote offers one kind tile per type (4)" still pinned the 15-option Play stage; task 100 made it 19 (+ 4 order tiles), so it failed (90 / 1) on the merged source. The expected value now includes `kMaxOrderRows * kGunGameOrders`; nothing else changed.
- Checks changed earlier by 99 and 100 (for the record): `tf_test_gungame notes` "a spawn shows the roll line" and the order-aware `multikill` (99); the `tf_map_vote_selftest` Play stage counts, the `dm-kind` context string and the version checks of `tf_version_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest`, `tf_test_handshake` (100).

## Left open / notes

- The Create Server form at 1024x768 was not re-shot (done in task 100).
- Bot tuning is out of scope (O16). The "map after the vote uses the host setting" row is shown by the plain-host runs, not by a chained second vote (see row 5).
- A first Random TDM run killed the host before `spawn` (the host waits the respawn delay, the stage answered "needs a living player 1"); the run was repeated with a wait after the `kill`.
