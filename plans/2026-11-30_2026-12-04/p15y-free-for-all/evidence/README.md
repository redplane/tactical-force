# P15y evidence

Test build runs (`TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, own dist `D:\big-projects\hl-p15y\dist\x64`, `scripts\run.bat x64 +maxplayers 8 +tf_mode ffa +map de_dust2_cz`, `+exec` of the scripts in `cfg/`), a second human client for Y4 / Y5 (a second `xash3d.exe` with `-port 27016 +connect 127.0.0.1` from a copy of the engine files with junctions to the same game folder), and a real-build smoke run (`TF_EXPECT_KIND=game`). Screenshots are 960 px reductions (`shots/`); the full-size ones stay in `.tools\shots` (not committed).

| Run | File | Shows |
|---|---|---|
| Self-tests | `log-selftests.txt` | final build: `tf_test_ffa` 35/0, `tf_mode_selftest` 165/0, `tf_hud_selftest` 188/0, `tf_bomb_selftest` 288/0, `tf_bot_selftest` 391/0, `tf_test_tdm` 11/0, `tf_test_round` 8/0, and the other 11 client suites with their old counts, 0 failed everywhere |
| Y1 bots fight | `log-y1-bots-fight.txt` | 35 kills, 28 bot-on-bot, 19 distinct killer/victim pairs, no `holdfire`, no `TFTEAM`, no `friendly-damage`, 452 `TFBOT fire` lines |
| Y2 former teammates | `log-y2-y3-former-teammates.txt` | `+tf_mode tdm`: Alpha, Bravo and the host `TFTEAM join team=rebel`; `tf_mode ffa` + `changelevel`; Alpha and Bravo re-added (`team=none`), placed 316 u apart facing each other: both fire (`TFBOT fire slot=4 target=5`, `slot=5 target=4`), `Alpha killed Bravo` about 6.5 s after the placement |
| Y3 human kills a former teammate | same file, `shots/` (HUD `YOU 1`, Tab scoreboard "Free for all") | real hk-usp fire by the host: `TFFFA kill killer=1 victim=<Alpha> frags=1` |
| Y4 frag limit, 2 humans | `log-y4-y5-two-clients.txt`, `shots/y4-host-mission-success.jpg`, `shots/y4-client2-mission-failed.jpg` | `end match=1 winner=1 why=frag-limit`, `TFMISSION round=1 winner=player success=1 failed=1`; host `TFMISSION client result=1`, second client `result=2`; `start match=2` 5 s later with `TFMAPRESET`, frags 0 |
| Y5 time-out | same file, `shots/y5-round-draw.jpg` | `winner=4 why=time-first-reach` (two players at 5, the first to reach wins), then `winner=draw why=time-draw`, "Round draw", no image |
| Y6 respawn, protection, glow | `log-y6-respawn-protection.txt`, `shots/y6-glow-protected-bot.jpg`, `shots/y6-respawning-countdown.jpg` | `TFFFA respawn ... after=7.0`, `Respawning in N`, `protect end after=3.0 why=time`; white glow side view; the host shooting a protected bot: `damage blocked ... why=victim-protected`, bot health stays 100 |
| Y7 spawns | `log-y7-spawns.txt` | 42 spawns, 21 of each class, none with `nearest` < 128, no telefrag |
| Y8 crowded server | `log-y8-crowded.txt` | maxplayers 20, 18 bots, ~13 min game time: every bot fires (351 to 747 `TFBOT fire` lines each), 505 kills, 0 `TFBOT memory full` lines (the cap of 8 keeps the memory below 16), no error |
| Y9 single-player | `log-y9-singleplayer.txt` | `mode=classic`, `TFMODE singleplayer: free-for-all is multiplayer only`, no `TFFFA` line |
| Y10 regressions | `log-y10-regressions.txt` | every `TFTDM` line has the P15s format; bomb defuse rounds, `TFMISSION`, `tf_test_round` 8/0; classic MP: `mode=classic`, no `TFTDM` / `TFFFA` line |
| Y11 config | `log-y11-config.txt` | `TFCONFIG exec tf_modes.cfg`, defaults 10 / 30; `+mp_ffa_fraglimit 50` wins; console clamps (`500 -> 100`, `5 -> 10`, `99 -> 30`, `abc -> 30 (not a number, the default)`, `12.9 -> 12`, `12.5 min` kept); file renamed away: `TFCONFIG missing`, same 10 / 30 and TDM 10 / 100, TDM clamps `500 -> 150`, `5 -> 10` |
| Y12 HUD | `shots/*score-top*.jpg`, `shots/ffa-clock-red-1600x900.jpg`, `shots/bomb-defuse-clock-bottom-1600x900.jpg` | FFA and TDM at 1600x900, 1920x1080 and 1024x768 (`developer 0`): `[SF n] [100] [REB n]` and `[YOU n] [30] [TOP n]` at the top centre, the round clock at the bottom centre where it always was (red in the last 10 s), radar and kill notices clear; bomb defuse clock at the bottom |
| Real-build smoke | `log-real-build-smoke.txt` | FFA, 5 bots, second client, ~5 min: 26 kills, 26 respawns, protection lines, `tf_test_ffa`, `tf_dev_ffa_*`, `tf_dev_kill`, `tf_dev_round_when` unknown commands, no `Host_Error`; single-player real build runs classic |

Notes
- Y8: the run's `quit` steps were registered before the map had a match mode, so the run was stopped by hand after ~13 min; the figures are over the whole run.
- Y1 and the Y7 figures come from the Y1 run, which used the build before the HUD changes (no bot or mode code differs).
- Human decision 2026-12-04: the score display is always shown (also with the Tab scoreboard open and while dead) and the Tab scoreboard of TDM and FFA is drawn below it: `shots/ffa-tab-scoreboard-1600x900.jpg`, `shots/tdm-tab-scoreboard-1600x900.jpg`; `tf_hud_selftest` `TestScoreboardBelowScore`. The earlier Y3 / Y4 shots were taken before this change.
- The `TFSHELL` / `Could not load model models/ammo/558nato/shell_558nato.mdl` console text visible in some screenshots is an old missing dev asset, unrelated to P15y.
