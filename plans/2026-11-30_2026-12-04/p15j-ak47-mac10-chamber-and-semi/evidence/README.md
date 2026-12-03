# P15j evidence (worktree dist, never the user's dist\x64; ports 27118 / 27119)

Test build (TF_EXPECT_KIND=test), de_dust2_cz, 1600x900 host and 800x450 second client, scripts = the `p15j_*.cfg` here:
- `sp-lines.log` (p15j_sp.cfg): MAC-10 reload 28 -> 31 (`target=31`), from empty -> 30, T cycle, Semi hold = one `TFSHOT mode=semi`, AK-47 T cycle.
- `sp-ak47-drop-pickup-saveload-semi.log` (p15j_sp2.cfg): AK-47 dropped in Semi while the HK USP is carried (the USP is selected), picked up in Semi (`TFTRIGGER pickup mode=semi source=box`), save + load, still `TFSHOT mode=semi`.
- `mp-*.log` (listen server `-port 27118 +maxplayers 4 +tf_mode classic`, second client): client 2 (MAC-10: 28 -> 31, Semi hold = one round, HUD 1 bullet) and client 1 (AK-47) the same lines; no Host_Error, no `TFTRIGGER state replaced`.
- `real-build-*.log`: real build, SP and listen server, no `tf_*_selftest` command, modes switch, MAC-10 31 after a tactical reload, no Host_Error.
- Screenshots (NOT committed, 0.8-1.7 MB each; left untracked in this folder in the developer worktree `D:big-projectshl-wt-p15j`): `sp-mac10-31of97-after-reload.png`, `sp-ak47-semi-indicator.png`, `mp-client2-mac10-semi-31of97.png` (HUD `31 / 97`, one bullet = Semi).
Self-tests (test build, one map session): tf_weapons 909, tf_accuracy 339, tf_trigger 552, tf_crosshair 211, tf_player_anim 177, tf_npc 372, tf_nav 145, tf_scope 127, tf_hud 163, tf_bomb 288, tf_mode 75, tf_occlusion 54, tf_studio_blend 19, tf_minimap 122: all 0 failed.
