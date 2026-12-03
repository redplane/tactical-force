# P15s evidence

Test build runs (`TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, own dist `D:\big-projects\hl-p15s\dist\x64`, `scripts\run.bat x64 +maxplayers 8 +tf_mode tdm +map de_dust2_cz`, SyPB bots `tf_bot_quota`), plus one real-build smoke run (`TF_EXPECT_KIND=game`). `cfg/` holds the console scripts that drove the runs.

| File | Shows |
|---|---|
| `log-selftests.txt` | every self-test of the repo in the test build on a team-deathmatch map: `tf_mode_selftest` 115/0, `tf_hud_selftest` 169/0, `tf_bomb_selftest` 288/0, `tf_bot_selftest` 377/0, `tf_test_tdm` 10/0, `tf_test_round` 8/0, `tf_view_tilt_selftest` 22/0, `tf_weapon_anim_selftest` 80/0, `tf_trigger_selftest` 658/0, `tf_weapons_selftest` 922/0, `tf_accuracy_selftest` 339/0, `tf_player_anim_selftest` 177/0, `tf_crosshair_selftest` 211/0, `tf_scope_selftest` 132/0, `tf_occlusion_selftest` 54/0, `tf_nav_selftest` 145/0, `tf_corpse_selftest` 35/0, `tf_npc_selftest` 372/0: 4114 passed, 0 failed |
| `log-flow-matches-respawns.txt` | T1 to T5 and T7 (`cfg/p15s_flow.cfg`): match 1 `end winner=rebel why=kill-limit` (50-10, `TFMISSION ... success=1 failed=0`) then `start match=2` 5 s later with a map clean-up (`TFTDM restart`, `TFMAPRESET`); match 2 `winner=sf why=time-score` (3-5); match 3 `winner=sf why=time-first-kill` (4-4, first kill sf); match 4 `winner=draw why=time-draw` (0-0, "Round draw", no image); match 5 respawns with `after=7.0` for humans and bots (21 lines), `jointeam 2` (a team-change death scores nothing, respawn after 7 s at the Special Force spawn), bot `TFBOT loadout ... why=spawn` on every bot respawn, `TFTDM damage blocked` (`match-ended`, `victim-protected`), `tf_test_tdm` 10/0 |
| `log-flow-protection.txt` | `TFTDM protect start ... colour=0 70 255` (Special Force) / `220 20 20` (Rebel) and `protect end after=3.0 why=time` / `death` / `restart` |
| `log-singleplayer.txt` | T8: `+tf_mode tdm` in single-player runs classic (`TFGAMERULES ... mode=classic`, `TFMODE singleplayer: team-deathmatch is multiplayer only`), no `TFTDM` line, `jointeam: only in team modes` |
| `log-bomb-defuse-regression.txt` | T9: `+map de_dust2_cz` without `tf_mode`: `mode=bomb-defuse`, `TFROUND start/live/end`, `TFMISSION`, `TFMAPRESET`, the C4 given, `tf_dev_round_time` and `tf_dev_round_restart` steps, `tf_test_round` 8/0, unchanged |
| `log-real-build-smoke.txt` | real build (`build kind=game`), 3 minutes with 5 bots: `TFTDM` kills on both teams, respawns `after=7.0`, `tf_dev_tdm_score`, `tf_test_tdm`, `tf_dev_tdm_kill`, `tf_dev_kill`, `tf_dev_round_when` are "Unknown command", `kill` works, no `Host_Error` / `Sys_Error` |
| `hud.jpg` | the TDM HUD: Special Force score, the match clock, Rebel score and `FIRST TO 100` (third person, 960x540 reduction) |
| `glow-red.jpg`, `glow-red-gone-after-3s.jpg` | the Rebel glow right after the respawn (clock 09:33) and the same player 3 s later (09:30): the shell is gone |
| `glow-blue.jpg` | the Special Force glow after `jointeam 2` and the 7 s respawn |
| `match-result.jpg` | the match end: `MISSION SUCCESS` with the final score on the HUD (Rebel 100) |

The GIF clip made for the human is not committed.

Notes:
- Only one human client was available, so "a second human on Special Force sees `mission_failed`" is shown by the log (`TFMISSION round=2 winner=sf success=0 failed=1`: the host was on Rebel).
- `TFBOT friendly-damage` lines appear in team deathmatch (16 in the flow run, none in the short bomb-defuse run): in the case inspected a bot shot at a dead teammate's body (the victim's health was already negative) while hunting an enemy; no live teammate is hurt (`mp_friendlyfire 0`, `TFTEAM damage blocked`). The line is logged before the friendly-fire rule runs (P15o).
