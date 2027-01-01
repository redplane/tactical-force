# P15cz.5 evidence (test build, worktree D:\big-projects\hl-p15cz1 own dist, TF_EXPECT_KIND=test, TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1, 1600x900, de_dust2, 5 bots)
- tf_gungame_selftest 64 passed, 0 failed (new TestGunGameTexts). `tf_test_gungame notes`: FFA 6/0 (`ffa-run.txt`), TDM 7/0 (`tdm-run.txt`); `default` 3/0 (no line or note in a Default match, `default-run.txt`).
- Screenshots: `ffa-new-weapon-line-and-knife-note.png` ("New weapon: Desert Eagle" centre line, chat note "Linh Nguyen is on the knife"), `ffa-knife-only-line.png` ("Knife only: one kill to win"), `tdm-knife-only-line-and-team-note.png` (same line and the note "Rebel is on the knife").
- Spectator view: the line is sent to the player's own client only (`ClientPrint` to `pl->pev`), so a spectator gets none; not screenshotted.
- Real build smoke: `real-smoke.txt`. Deviation: centre line via ClientPrint (HUD_PRINTCENTER), not UTIL_HudMessage channel 1.
