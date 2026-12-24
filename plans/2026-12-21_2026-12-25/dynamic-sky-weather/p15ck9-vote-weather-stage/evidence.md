# P15ck.9: the Weather stage of the end-of-match vote: evidence

Test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `TF_NO_MOUSE=1` (no mouse capture, no focus steal), `TF_LOADOUT_DIR` = a scratch folder, own dist in this worktree. Multiplayer listen server (`+maxplayers 4`, 2 bots) plus a second human from a second instance (`TF_INSTANCE=c2`). Screenshots (JPEG quality 60) are in `evidence/`; log excerpts `evidence/<run>-log.txt` (TFVOTE / TFWEATHER lines of the host). Votes are driven by the test-build client script `tf_dev_mapvote_script` (client commands at times counted from the first `TFVote`), the match is ended by `tf_test_mapvote start` or `tf_test_mapvote on_connect`.

## Self-tests (test build, run in single-player and in multiplayer on de_dust2_cz)
| Command | Result |
|---|---|
| `tf_map_vote_selftest` | **137 passed, 0 failed** (new cases only: the weather timeline 4 + 10 + 12 + 10 + 3 s and `StageAt`, off = the old timeline, `CloseStage` of Weather / Map / Play, early close, `Order`, `KnownStage`, `MaxOptionsFor`, the options for Default / TDM / FFA / Ghost / Zombie and for every ban combination, the packed vote, both contexts, `TallyWeather` (votes, ties, none, Random tile, one row only, out of range, Ghost lists, no options, handoff text), the wire (11 options in 192 bytes, counts only, N = 12 and 9-in-the-map-stage refused, stage bytes 77 and 7 refused, Show with the weather context), the cvar text with 11 counts) |
| `tf_weather_selftest` (client) | 15 passed, 0 failed |
| `tf_test_weather` (server) | **121 passed, 0 failed** in single-player and in multiplayer (2 new: the Snow + Original correction is reported; a voted Snow on a snow-banning map is re-drawn with `fix=banned`, Night kept, 200 seeds) |
| `tf_create_server_selftest` | 135 passed, 0 failed (unchanged) |
| `tf_test_mapvote timeline` | `ok weather=0 order=result>play>map>show>finished showEnd=129.0`, `ok weather=1 order=result>play>map>weather>show>finished showEnd=139.0` |
| `tf_test_mapvote options <play> <map>` | `Ghost de_dust2_cz bans=0100 times=random,dusk,night kinds=random,clear,rain,fog,storm`; `Default ... times=random,original,dawn,dusk,night kinds=random,clear,rain,fog,storm` (no Snow: de_dust2_cz bans it) |
No existing test case changed. Logs: `evidence/selftests-sp-log.txt`, `evidence/selftests-mp-log.txt`.

## Staged runs
| Run | What | Result | Evidence |
|---|---|---|---|
| A | Default on de_dust2_cz, two humans (host + c2) and a bot. Both vote Default, de_dust2_cz, then **Night + Rain**; a bot vote is tried | `stage=weather map=de_dust2_cz play=Default times=random,original,dawn,dusk,night kinds=random,clear,rain,fog,storm` (no Snow: the map bans it); `TFVOTE refuse player=2 why=bot`; `close stage=weather why=all-voted` (1 s after both humans picked both rows); `weather row=time time=night kind=rain why=votes counts=0,0,0,0,2`, `row=kind ... why=votes counts=0,0,2,0,0`; `finished ... weather="night rain"`; `tf_weather_vote="night rain"`; next map `TFWEATHER vote time=night kind=rain`, `TFWEATHER map=de_dust2_cz ... time=night ... precip=rain ... why=voted` | `A1` (initial: Random highlighted in both rows, no Snow tile), `A2` (own picks framed, 2 votes each), `A3` (result screen: map and "Night, Rain"), `A4` (the next map), `A-log.txt` |
| B | **Ghost** on de_dust2_cz, one human, host setting `tf_weather rain` `tf_weather_time dusk`, **nobody votes in the weather stage** | Weather stage `play=Ghost times=random,dusk,night kinds=random,clear,rain,fog,storm` (no Original, Dawn, Snow); after 10 s `close stage=weather why=time`; `row=time ... why=none-random`, `row=kind ... why=none-random`; `weather="random random"`; `TFVOTE mode tf_mode="ghost"`; next map `TFWEATHER vote time=random kind=random`, `family=dark time=night sky=tf_night1 ... why=random` (a random Dark plan, not the host's rain + dusk) | `B1` (filtered tiles, rows centred), `B2` (result "Random, Random"), `B3`, `B-log.txt` |
| C | Default, one human, host setting rain + dawn; the human picks the **Random tile in both rows** | `row=time ... why=random-tile`, `row=kind ... why=random-tile`; `weather="random random"`; next map `TFWEATHER map=de_dust2_cz family=open time=original ... precip=none ... why=random` (not the host's rain + dawn). The map after it, reached **without a vote** (`tf_map_vote 0`): `TFNEXTMAP ... next=de_airstrip_cz why=random`, `TFWEATHER map=de_airstrip_cz ... time=dawn ... precip=rain ... why=forced` (the host's settings again) | `C1`, `C-log.txt` |
| D | `tf_weather off`: the weather stage is **skipped** | `TFVOTE stage=weather skipped why=off`; stages play, map, **show** (no weather); `finished ... weather=""`; no `tf_weather_vote`; `TFWEATHER ... family=off ... why=off` | `D1` (the result screen straight after the map), `D-log.txt` |
| E | **Late joiner** during the weather stage (the stage frozen with `tf_test_mapvote freeze`, which now also holds the weather stage) | `TFVOTE state player=2 stage=weather`; he votes Dawn + Clear; the host votes the same; `close stage=weather why=all-voted`; `weather="dawn clear"`; next map `TFWEATHER vote time=dawn kind=clear`, `time=dawn ... precip=none ... why=voted` | `E1` (his own screen with his picks), `E2` (host screen with his votes, 10 s still left), `E-log.txt` |

The "all-voted" early close happened in the Play, Map and Weather stages with two humans; with one human the stages closed 1 s after his picks. Escape and `tf_vote_menu` are unchanged (the screen is the same widget).

## Real build
- `scripts\build-game.bat x64` (real game) built; `scripts\smoke-map.bat de_dust2_cz 40` (single-player): `logcheck: engine log OK (0 warnings)`.
- Real build multiplayer (`+maxplayers 4 +tf_bot_quota 2 +map de_dust2_cz`, `TF_EXPECT_KIND=game`, run to `quit`): no Host_Error / Sys_Error; `logcheck engine --quiet`: `engine log OK (0 warnings)`. (The real build has no `tf_test_mapvote`; the vote code is the same in both builds.)

## Notes for P15ck.10 (acceptance)
- The vote's Random row is random by the chance table of the game play, **not** the host's `tf_weather` / `tf_weather_time`: once a vote ran, both rows are the vote's. The host's settings apply again from the next map reached without a vote (run C). This is how the acceptance text was read ("no votes at all: fully random by those rules"; "the map after it ... uses the host's settings again"); the human can reverse it in one place (`tf_weather_server::BeginMap`, `hadVote`).
- Log lines to check: `TFVOTE stage=weather ...`, `TFVOTE weather row=<time|kind> time= kind= why=<votes|tie-random|none-random|random-tile> counts=`, `TFVOTE finished ... weather="<time> <kind>"`, `TFVOTE weather tf_weather_vote="..."`, `TFWEATHER vote time= kind=` and `TFWEATHER map=... why=voted` (or `random` when both rows were random) on the next map, `TFVOTE stage=weather skipped why=off`.
- Dev commands: `tf_test_mapvote check weather <time> <kind>` (`none none` = no stage ran), `tf_test_mapvote options <play> <map>`, `tf_test_mapvote timeline`, `tf_test_mapvote freeze|release` (now holds Play and Weather), client `tf_dev_mapvote_script`.
- The map data has no rain ban today (only snow on the desert maps), so "every precipitation banned" is covered by the self-test, not a run.
- The weather stage keeps the vote total at up to 4 + 10 + 12 + 10 + 3 = 39 s.

## After merging master (tf-base-371, P15ck.4) into the branch
Test build rebuilt (clean), `tf_map_vote_selftest` 137, `tf_weather_selftest` 34, `tf_create_server_selftest` 135, `tf_test_weather` 121, all passing; run C repeated: random tiles in both rows, `why=random-tile`, next map `why=random`, the map after it `why=forced`.
