# P12a evidence

Dev build (`-DTF_DEV_TESTS`) for self-tests and most smoke runs, plus one run of the normal release build (`scripts\build-game.bat`). x64, `de_crossfire`, fork branch `tf/p12a-hud-colour-box` from `tf-base-24`.
Crops are the bottom-left and bottom-right corners of the screenshots (small, under 100 KB); full screenshots are in git-ignored `.tools/p12a/`.

| ID | Result | File |
|---|---|---|
| E1 | clean x64 release build OK; `tf_hud_selftest` 34/0, `tf_weapons_selftest` 219/0, `tf_accuracy_selftest` 107/0, `tf_crosshair_selftest` 81/0, `tf_scope_selftest` 60/0, `tf_minimap_selftest` 48/0 | `E1-selftests.txt`, `log-E1-run1.txt` |
| E2 | fresh install (no config.cfg), 1920x1080: `TFHUD colour reset once`, config.cfg afterwards has `hud_color_* "235"` and `tf_hud_color_rev "1"`; health and ammo soft white on boxes | `log-E2-fresh-1080.txt`, `E6-1080-usp-boxes.png` |
| E3 | existing install with `255/160/0`: reset once (also on the release build); restart: `colour kept`; green set by the player survived a restart and was not reset | `log-E1-run1.txt`, `log-E3-c2.txt`, `log-E-release-sp.txt` |
| E4 | NOT run: no console command sets health and the build has no damage cheat; the red path (`GetPainColor`, `RGB_REDISH`) is untouched code | |
| E5 | dark floor and a ceiling scene brightened with `r_fullbright 1`, `gamma 3`, `brightness 3`, plus the sky in the MP screenshot: numbers readable. A pure white wall was not reproduced | screenshots in `.tools/p12a/` (not committed) |
| E6 | boxes at 1280x720, 1920x1080, 2560x1440: `radius=5 / 8 / 11`, each box contains its read-out, no overlap, rounded corners | `log-E6-1280.txt`, `log-E6-2560.txt`, `E6-720-boxes.png`, `E6-1080-usp-boxes.png`, `E6-1440-boxes.png` |
| E7 | no weapon: no ammo box; dead (`kill`): no health and no ammo box; `hud_draw 0` screenshot taken (not committed). Spectator and intermission NOT run | `E7-1080-no-weapon-no-ammo-box.png`, `E7-1080-dead-no-boxes.png` |
| E8 | listen server (`+maxplayers 4`) with a second client whose config had the yellow default: B logged the one-time reset; scoreboard header, ping, "Player died" notice soft white; no `Host_Error`/`Sys_Error` on host or B. MOTD not seen (none configured) | `log-mp-host.txt`, `log-mp-clientB.txt` |
| E9 | `hud_scale 2` NOT run | |
