# P10a evidence (text logs only)

Logs are the `TFSPREAD ...` and marker lines of the engine log (`tf_spread_log 1` server, `tf_spread_debug 1`
client). `group-tables.txt` is `groups.awk` over the shot logs: per weapon, mode and logged tier it gives the
number of shots, the mean logged spread (the model value), the RMS and the maximum of hypot(dx, dy), and the
number of zero-spread shots (MP5 first shot). `driver-scripts/` generate the console cfgs (frame-counted
`wait`, `fps_max 60`, `god`, `sv_aim 0`). Screenshots (readout `[predicted]` and `[server]`) are in `.tools\p10a\`
(not committed). Map: de_crossfire. Dev build (`-DTF_DEV_TESTS`) for the self-test and runs; a release build
ran `E3` once (same values, no `Host_Error`).

| ID | Result | File |
|---|---|---|
| E1 | clean x64 release build (`scripts\build-game.bat x64`), no warnings in new files; dev build also clean | (build log not kept) |
| E2 | `tf_accuracy_selftest`: 78 passed, 0 failed (final build tf-base-6; 77 on tf-base-5) | `selftest.txt` |
| E3 | resting spreads: Glock 0.0100 / 0.0300, Python 0.0130, MP5 first shot 0, Shotgun 0.0675 / 0.1345 | `E3-sp-resting.log` |
| E4 | group order crouched < standing < walking < running < airborne for Glock primary, Python, MP5 (shots after the first), Shotgun primary and secondary. Glock secondary on tf-base-5 (CS-literal) had standing 0.0300 wider than walking 0.0245 and running 0.0185; tf-base-6 adds a TF extension (moving = standing x1.5): duck 0.0095 < stand 0.0300 < walk 0.0374 < move 0.0450 < air 0.1200 (`E4-sp-glocksec.log`) | `E4-sp-*.log`, `group-tables.txt` |
| E5 | Glock secondary (rerun on tf-base-6, unchanged) 0.0300 -> 0.1200 cap in 10 shots, 0.0807 at 0.8 s, 0.0477 at 1.2 s, 0.0300 at 3.5 s; MP5 cap 0.0300, 0.0209 at 0.67 s (partial), 0 at 1.08 s; Glock primary widens slightly (0.0105 at 0.5 s after 8 shots); Python flat 0.0130 | `E5-*.log` |
| E6 | Shotgun primary/secondary in every state: secondary = 1.992 x primary (0.0675/0.1345 stand, walk 0.0836/0.1666, air 0.1350/0.2690, duck 0.0338/0.0672; the secondary run had no full-speed `move` shots) | `E4-sp-sg.log`, `E4-sp-sgsec.log` |
| E7 | MP and SP give the same per-tier mean spreads (E3 and the MP5 E4 run) | `E7-*.log` |
| E8 | listen server plus second client: 50 of 50 predicted `cl_lw 1` lines equal the server line (spread, dx, dy); one extra duplicated client log line (identical values, a replayed command), no server effect. Group stats with `cl_lw 1` and `cl_lw 0` are the same per tier. Readout shows `[predicted]` and `[server]` (screenshots) | `E8-*.log` |
| E9 | MP5 and Glock secondary bursts at fps_max 30, 60, 144, 250: sequences equal within 0.0003 (not an uncapped run: `fps_max 0` cannot be driven by frame-counted cfgs) | `E9-fps*.log` |
| E10 | weapon switch, reload and SP save+load log `reset` lines and resting; dry clicks (MP5 held 2.5 s after the 30th round) log nothing | `E10-*.log` |
| E11 | host (p=1) and client (p=2) fire interleaved; each player's sequence depends only on their own shots (client prediction for p=2 matches the server while p=1 fires) | `E8-E11-*.log` |
| E12 | landing: MP5 jump bursts log `air` then `stand`/`duck` on the next ground burst. **Not run: ladder, swimming, wading** (no ladder or water located on de_crossfire); they follow from `FL_ONGROUND` being cleared | `E4-sp-mp5.log` |
| E13 | Python zoom (MP, `+attack2` between shots): spread stays 0.0130 | `E8-E11-*.log` |
| E14 | crowbar, hand grenade, snark, tripmine, satchel, egon, gauss, crossbow, RPG, hornet gun and the MP5 grenade launcher fired: no spread lines. View punch was not compared visually | `E14-other-weapons.log` |

No `Host_Error` in any run.
