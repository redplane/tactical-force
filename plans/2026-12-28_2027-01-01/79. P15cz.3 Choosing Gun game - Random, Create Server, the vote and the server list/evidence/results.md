# P15cz.3 evidence (test build, worktree D:\big-projects\hl-p15cz1 with its own dist, TF_EXPECT_KIND=test, TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1, 1600x900 unless noted, de_dust2_cz, bots/one host)

- Self-tests (`selftests.txt`): tf_gungame_selftest 56, tf_map_vote_selftest 252, tf_create_server_selftest 176, tf_handshake_selftest 49, tf_server_list_selftest 46, tf_nemesis_selftest 91: 0 failed;
  `tf_test_gungame random` 5 passed; `tf_test_handshake` (new 2c: `sv_tf_deathmatch_type` follows `MatchType()`, put back, label) ok; `tf_test_mapvote dm-kind`, `dm-zombie-both`, `dm-worst` (15 options, 177 bytes of 192), `zombie-kind` ok.
- Create Server (`create-server.txt`, `create-tdm-subgameplay-default.jpg`, `create-tdm-subgameplay-gungame.jpg`, `create-zombie-type-row-same-slot.jpg`): the row "Sub game play" shows for Team Deathmatch and Free For All
  (`subplayrow=2`), is hidden for Default and Ghost (`subplayrow=-1`), the Zombie type row takes the same slot for Zombie; Gun game chosen by a real click (`click deathmatchtype:1`), remembered when the game play changes and
  comes back (`subplay=gungame` after Zombie and back to Team Deathmatch), `TFCREATE start ... deathmatchtype=gungame`, then `TFGUNGAME type=gungame requested=gungame why=host`.
- Random (`random-draws.txt`, `random-announce-centre-text-and-chat-note.jpg`): every map load draws again (this session: roll 0.17 Default, 0.24, 0.63 Gun game, 0.72 Gun game, 0.51 ...; `TFGUNGAME type=<resolved> requested=random why=host roll=<r>`),
  `TFGUNGAME announce` once per map load, the screenshot shows the centre text and the chat note "Sub game play: Default".
- The vote (`vote-run-1600x900.log`, `vote-play-before.jpg`, `vote-play-zombie-survivor-kind-row.jpg`, `vote-play-tdm-kind-row-no-pick.jpg`, `vote-play-tdm-gungame-picked.jpg`, `vote-show-tdm-gungame.jpg`, `vote-play-tdm-gungame-1024x768.jpg`):
  15 options; Zombie then Survivor shows the Zombie row; Team Deathmatch clears the kind and shows its own row with the hint; a Zombie kind pick (7) and a Free For All kind pick (14) while on Team Deathmatch are refused
  (`TFVOTE refuse why=no-zombie` / `why=no-kind-row`); Gun game picked; the stage closes 1 s later (`all-voted`), `TFVOTE deathmatch-type play=tdm type=gungame counts=0,1,0`, the Show stage reads
  "Team Deathmatch (Gun game)", `TFVOTE deathmatch tf_deathmatch_type_vote="gungame"`, the next map load logs `TFGUNGAME type=gungame requested=gungame why=voted` and the cvar is empty afterwards, the host setting `random` is
  still in force (the map after a voted map draws again: `why=host roll=`).
- Server list (`server-list.txt`, `list-tdm-gungame-label-fits.jpg`): a second instance lists the host as "Team Deathmatch (Gun game)"; the Team Deathmatch filter keeps it, the Free for all filter hides it.
- Single-player: no Create Server row, no vote, no Gun game (unchanged; no code path of this task runs in single-player).
- Real build: see `real-smoke.txt`.
