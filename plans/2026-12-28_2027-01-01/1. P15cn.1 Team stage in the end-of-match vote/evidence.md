# P15cn.1: Team stage in the end-of-match vote: evidence

Test build (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `TF_NO_MOUSE=1` (no mouse grab, no focus steal), `TF_LOADOUT_DIR` = a scratch folder,
own worktree and own dist (`.claude/worktrees/p15cn1`), multiplayer listen server on `de_dust2_cz` (`+maxplayers 4`, 2 bots, bots paused with `tf_dev_bot_pause 1`).
The match is ended with `tf_test_mapvote start`; the votes come from the real client path (`tf_vote <n>` through `tf_dev_mapvote_script`, slow motion `sys_timescale 0.15`
so the screenshots land inside the stage) or, for a second human, from his own client. Screenshots are 1200x675 JPEG copies of the 1600x900 PNGs in `evidence/`;
the server log lines (`TFVOTE ...`, `TFMAPVOTETEST ...`) of every run are in `evidence/log-*.txt`.

## Self-tests
| Command | Result |
|---|---|
| `tf_map_vote_selftest` (single-player and multiplayer) | **169 passed, 0 failed** (137 before; 32 new cases; the three approved assertion changes pass) |
| `tf_team_vote_selftest` (new) | **14 passed, 0 failed** (multiplayer, merged master `tf-base-403`; single-player run before the hostage-mode fix: 13) |
| `tf_test_mapvote timeline` | `ok` for the four walks: no extra `result>play>map>show>finished` 129; weather `...map>weather>show...` 139; team `...map>team>show...` 139; team + weather `...map>team>weather>show...` 149 |
| `tf_test_mapvote ties` | 4 ok (unchanged) |
| Single-player (`map de_dust2_cz`) | no `TFVOTE` line; `tf_test_mapvote start` answers `needs a running multiplayer match` (the vote is multiplayer only), nothing else changed |

Logs: `log-selftests-sp.txt`, `log-selftests-mp.txt`.

## Staged runs (one human unless stated)
Vote order seen in every run: result, Game play, Map, **Team**, Weather, winning choices. Every stage closes 1 s after every connected human has voted.

| Run | What | Result | Evidence |
|---|---|---|---|
| A Default | Default wins, de_dust2_cz. Bots try to vote in the Team stage (`tf_dev_mapvote_bots_vote 1`). The human picks Special Force, then Rebel | `TFVOTE stage=team map=de_dust2_cz play=Default mode=bomb-defuse options=Rebel,Special Force,Random seconds=10`; `refuse player=2 why=bot`, `player=3 why=bot`, `bots: ok ... accepted=0`; `vote option=2 order=1`, then `option=1 order=2` (only the last counts); `close stage=team why=all-voted`; `team player=1 userid=1 pick=rebel order=2`; `result stage=team counts=1,0,0`; then `stage=weather` | `A1` (3 tiles, 0 votes, 10 s), `A2` (Rebel highlighted, `1 vote`), `A3` (winning choices with "Your team: Rebel"), `log-evA-default.txt` |
| B Team Deathmatch, `tf_weather off` | Team, then the winning choices at once | `TFVOTE stage=weather skipped why=off`; `stage=team ... play=Team Deathmatch mode=team-deathmatch`; `close stage=team why=all-voted`; `stage=show` follows the team stage | `B2` (Special Force `1 vote`), `B1` (winning choices, no Weather stage in between), `log-evB-tdm.txt` |
| C Ghost | The first tile reads "Ghosts (Rebel)"; small lines "Invisible, hunted" / "Hunts the ghosts" / "Placed on the smaller team" | `stage=team ... play=Ghost mode=bomb-defuse options=Ghosts (Rebel),Special Force,Random`; Weather rows for Ghost (`times=random,dusk,night`) follow | `C1`, `C2` (Ghosts (Rebel) picked), `C3` (winning choices, "Your team: Ghosts (Rebel)"), `log-evC-ghost.txt` |
| D Free For All wins | **No Team stage** | `TFVOTE stage=team skipped why=no-teams mode=free-for-all`; Map goes straight to `stage=weather` (Time of day with 5 tiles) | `D1` (the Weather screen right after the Map stage), `log-evD-ffa.txt` |
| E Zombie wins | **No Team stage** | `TFVOTE stage=team skipped why=no-teams mode=zombie`; straight to `stage=weather` (Zombie rows: Random, Dusk, Night) | `E1`, `log-evE-zombie.txt` |
| G two humans (host + a second client, slot 4) | The second client picks Special Force, the host Rebel (both screens show live counts `1 / 1 / 0`), the host then changes to Random | `vote player=4 option=2 order=1`, `player=1 option=1 order=2`, `player=1 option=3 order=3`; one close 1 s after the last pick; `team player=1 pick=random order=3`, `team player=4 pick=sf order=1`; `counts=0,1,1` | `G1` (client 2), `G2` (host, 1 Rebel + 1 Special Force), `G3` (host on Random), `log-evG-two.txt` |
| H a human leaves during the Team stage | The second human picks Rebel (`1 vote`), then is kicked (`kick #4`) before the host has voted | His pick is dropped (the tile goes back to `0 votes`); the early close counts only the connected host: `vote player=1 option=3 order=2` then `close stage=team why=all-voted`, **one** `TFVOTE team` line (player 1), `counts=0,0,1` | `H1`, `H2`, `log-evH-leave.txt` |
| J hostage rescue (`cs_italy_cz`, Default) | master gained the hostage mode (P15cm.1) while the task was open: a `cs_` map resolves to `hostage-rescue`; the stage must run (found by `tf_team_vote_selftest`, fixed in fork PR #404) | `TFVOTE stage=team map=cs_italy_cz play=Default mode=hostage-rescue ...`, `team player=1 pick=rebel order=2`, `result stage=team counts=1,0,0` (merged master, test build) | `log-evJ-hostage.txt` |
| I a human joins during the Team stage | The stage is held with `tf_test_mapvote freeze`; a second client connects, receives the screen (`TFVOTE state player=4 stage=team`), votes Special Force; the host votes Random | `vote player=4 option=2 order=1`, `player=1 option=3 order=2`, `close ... why=all-voted`, both in `TFVOTE team` | `I1` (the late joiner's screen), `log-evI-late.txt` |

Notes
- The "Your team: ..." line on the winning-choices screen shows a label set by the test command `tf_test_mapvote your_team <label>` in A, B and C (P15cn.2 decides the real team; until then a normal player sees no team line). In B the dev label is "Special Force" although the picked team was Rebel: that is the test override, not a bug.
- A late joiner's pick and a leaver's pick use the same per-slot arrays; the order numbers count up per accepted Team pick (`order=<k>`), so "voted last" is exact.
- The Team stage window is always in the timeline and is taken out (`SkipStage`) when the next map has no teams: the stages after it move up by 10 s, so FFA / Zombie / classic votes last exactly as before (D and E: 4 + 10 + 12 + 10 + 3 s).

## Real build
Real build of the final state (`tf-base-403`, `BUILD_KIND` game): `scripts\smoke-map.bat de_dust2_cz 40` (single-player) `logcheck: engine log OK (0 warnings)`; a 4-player listen server with 2 bots (`+maxplayers 4 +tf_bot_quota 2`, `TF_EXPECT_KIND=game`) on `de_dust2_cz` and on `cs_italy_cz`, run to `quit`: `logcheck ... --quiet` OK, no Host_Error / Sys_Error. (The real build has no `tf_test_mapvote`, so the vote itself is evidenced in the test build above; the vote code is the same in both builds.)

## Wording approval

Approved by the human on 2026-12-28 ("Approve wording") from the screenshots C1, K2 and N1: the Team-stage title "Vote: your team", the context line, the tile sub-lines ("Placed on the smaller team"; Ghost "Invisible, hunted" / "Hunts the ghosts"), the "Your team: <label>" line and the moved-player message "Teams were uneven: you were moved to <label>" (engine centre text, y 0.30, colour 255 180 60, 5 s, plus one chat note). They are final.
