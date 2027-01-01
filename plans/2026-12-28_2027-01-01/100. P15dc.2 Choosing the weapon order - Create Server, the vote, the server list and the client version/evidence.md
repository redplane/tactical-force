# 100. P15dc.2 evidence

Test build (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), `run.bat` 1600x900 unless a name says 1024 (`TF_WINDOW_SIZE=1024x768`), `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` a scratch folder,
own worktree `D:\big-projects\hl-p15dc1` with its own dist. Listen server `de_dust2_cz` (or `as_oilrig` for the Create Server form), `+tf_bot_quota 2`. The vote is ended with `tf_test_mapvote start`;
the votes and screenshots come from the real client path (`tf_dev_mapvote_script` runs `tf_vote <n>` and `screenshot` at fixed times, `sys_timescale 0.2`). The second human of the list and
version runs is a second instance (`TF_INSTANCE=b`). Screenshots are 1200-wide JPEG copies of the PNGs in `evidence/`; logs are the matching lines of `engine.log`.

## Self-tests (`evidence/selftests.txt`, multiplayer, run on the build after `origin/master` (tf-base-502) was merged into the branch; `selftests-single-player.txt` ran before that merge)

| Test | Result |
|---|---|
| `tf_map_vote_selftest` | 290 passed, 0 failed (252 before; the listed pins changed, 7 new functions) |
| `tf_create_server_selftest` | 186 passed, 0 failed (`TestGunGameOrderRow` new) |
| `tf_handshake_selftest` | 60 passed, 0 failed (`TestGunGameOrderKey` new, the 1.0.0 refusal text) |
| `tf_server_list_selftest` | 49 passed, 0 failed (`TestGunGameOrderFilter`, the 1.0.0 too-old text) |
| `tf_version_selftest` | 34 passed, 0 failed (constants 1.1.0, 1.0.0 too old) |
| `tf_gungame_selftest` | 84 passed, 0 failed (unchanged) |
| `tf_bot_selftest` | 2778 passed, 0 failed (unchanged) |
| `tf_loadout_selftest` | 659 passed, 0 failed (549 before the merge of the P15db tasks, which add their own checks; nothing of this task) |
| `tf_test_handshake` | 22 ok, 0 FAIL (2d new: `sv_tf_gungame_order` follows `MatchOrder()`, put back, the list label; 3: 1.0.0 refused, text names 1.0.0 and 1.1.0) |
| `tf_test_mapvote` `dm-kind`, `dm-worst` (19 options, 225 bytes of 256), `gg-order` (new: 9 checks incl. `gg-order-early`), `dm-zombie-both`, `zombie-kind`, `timeline`, `ties` | all ok |
| Single-player (`map de_dust2_cz`) | `tf_map_vote_selftest` 290, `tf_handshake_selftest` 60; `tf_test_mapvote start` answers "needs a running multiplayer match"; `tf_test_handshake` single-player ok; no `TFVOTE` line |

## Create Server (`create-server-1600.txt`, `create-server-1024.txt`)

- `create-1600-tdm-subplay-default-no-order-row.jpg`: Team Deathmatch, Sub game play Default: no Weapon order row (`orderrow=-1`).
- `create-1600-tdm-gungame-order-row-random.jpg`: a real click `deathmatchtype:1` (Gun game) shows the row "Weapon order" directly under Sub game play, Random selected the first time (`order=random orderrow=3`).
- `create-1600-tdm-gungame-sequential.jpg`: a real click `gungameorder:0` selects Sequential (`order=sequential`).
- `create-1600-tdm-gungame-sequential-fill-bots-17-rows.jpg` and `create-1024-*`: **17 rows** (Fill with bots and its auto-kick box on) at 1600x900 and 1024x768, every row readable, no overlap, the Password field drawn.
  **Correction to the design (D2.2):** pitch 34 from y 168 put the Password row at y 712, but mainui does not draw a text field whose top is below `ScreenHeight - height - 40` (`CMenuField::Draw`): virtual y 696 at 1024x768.
  The first screenshot run at 1600x900 showed the Password field missing. The pitch, control height and first row now follow the number of rows under Game play: 0 rows 37 / 36 / y 168 (unchanged), 1 row 35 / 33 / y 164,
  2 rows 33 / 31 / y 160 (Password at y 688). This also fixes the 16-row layouts (Zombie type or Sub game play with bots on), whose Password field was not drawn at 1024x768 before (`create-1024-zombie-fill-bots-16-rows.jpg`).
- `create-1600-ffa-random-order-row.jpg`, `create-1024-ffa-random-order-fill-bots-17-rows.jpg`: Free For All with Sub game play Random shows the row too.
- `create-1600-default-both-rows-hidden.jpg`, `create-1024-default-no-bots.jpg`: Default (and Ghost, `zombierow`/`subplayrow` -1): both rows hidden; `gungameorder random` is refused `row-hidden`.
- The saved value is kept while hidden and restored (`create-server-1600.txt`: TDM Gun game shows `order=sequential` again after Default -> TDM; `ui_tf_cs_gungame_order`).
- Start: `TFCREATE start ... deathmatchtype=gungame gungameorder=sequential`, then `TFGUNGAME order=sequential requested=sequential why=host match=on`.

## The vote (`log-vote2.txt`, `log-vote4.txt`, `log-vote3.txt`)

- 19 options: `TFVOTE stage=play options=Default,Team Deathmatch,Free For All,Ghost,Zombie,Classic,Survivor,Nemesis,Mix,Default,Gun game,Random,Default,Gun game,Random,Sequential,Random,Sequential,Random`.
- `vote-1600-play-tdm-gungame-order-row-hint.jpg`: Team Deathmatch and Gun game picked: the order row shows under the kind row with the hint "Weapon order: pick Sequential or Random (no pick counts for Random)."
  (the stage is not closed yet: the voter counts as voted only after an order pick, AC4). `vote-1600-play-tdm-gungame-sequential-picked.jpg`: Sequential picked, the stage closes 1 s later (`close stage=play why=all-voted`).
- `vote-1600-show-Team-Deathmatch-Gun-game-Sequential.jpg`: the Show stage reads "Team Deathmatch (Gun game, Sequential)"; `TFVOTE gungame-order play=tdm order=sequential counts=1,0 why=votes`,
  `TFVOTE gungame-order tf_gungame_order_vote="sequential"`, the voted map logs `TFGUNGAME type=gungame requested=gungame why=voted` and `TFGUNGAME order=sequential requested=sequential why=voted match=on`.
- Free For All + Random kind + Sequential (`vote-1600-play-ffa-random-*.jpg`, `vote-1024-play-ffa-random-*.jpg`, `log-vote4.txt`): an order pick before a kind pick is refused (`TFVOTE refuse player=1 why=no-order-row`);
  `TFVOTE gungame-order play=ffa order=sequential`; the Map stage header and the Show stage read "Free For All (Random, Sequential order)" (`vote-1600-map-stage-*.jpg`: the map tiles show
  "Random, Sequential order", the part in the brackets, because the whole label does not fit a tile; before that fix the tile line was cut off at "Free For All (Random, Seq..."); the random draw of that map load
  gave Gun game with the voted order (`TFGUNGAME type=gungame requested=random why=voted roll=0.64`, `order=sequential why=voted`).
- Default kind (`vote-1024-play-tdm-default-kind-no-order-row.jpg`, `log-vote3.txt`): no order row; an order pick is refused (`why=no-order-row`); `TFVOTE gungame-order play=tdm order=none why=kind-default`;
  the next map loads `TFGUNGAME type=default requested=default why=voted match=off` and `order=random ... why=host` (the voted order is not used; nothing left in `tf_gungame_order_vote`).
- The screens at 1600x900 and 1024x768 (`vote-1024-*.jpg`) stay readable with the order row open: kind row y 598-662, order row y 670-726, hint line y 732; nothing overlaps.
- Bots never vote (unchanged `TryVote` refusal; `tf_dev_mapvote_bots_vote`).

## Server list and version (`server-list-and-version.txt`, `list-*.jpg`, `client-1.0.0-refused-console.jpg`)

- A second instance lists the host as "Team Deathmatch (Gun game, Sequential)" and (another host) "Free for all (Gun game, Random)"; the Mode filter "Team Deathmatch" keeps the row.
  The Mode column was too narrow for the longer label at 1024x768 (`list-1024-before-column-fix-mode-cut-off.jpg`): the Join Server list now uses narrower fixed columns, Mode weight 0.68 and list font 14
  (`list-1024-tdm-gungame-sequential-label.jpg`, `list-1600-tdm-gungame-sequential-label.jpg`).
- Version: the row shows 1.1.0; a client with `tf_dev_client_version 1.0.0` is refused at connect: "Your Tactical Force 1.0.0 is too old for this server (it accepts 1.1.0 to below 2.0.0)." (`client-1.0.0-refused-console.jpg`,
  host log `TFHANDSHAKE refuse name="Linh Nguyen (1)" version="1.0.0" verdict=too-old`); cleared, the same client is accepted and joins (`TFHANDSHAKE accept ... version=1.1.0`).
- Announcement (`random-announce.txt`): `tf_test_gungame random` (6 passed, 0 failed; the new check compares the text) with `+tf_deathmatch_type random`: a draw of Gun game with `tf_gungame_order sequential` announces "Sub game play: Gun game (Sequential)", with `random` "Sub game play: Gun game (Random)", a draw of Default "Sub game play: Default". The centre line on a new gun stays "New weapon: <name>" (`tf_gungame_selftest` 84 passed).

## Real build

See `real-smoke.txt`.

## Open

- The pitch / first row numbers of D2.2 were corrected (above). The server list's list font is 14 instead of 16.
