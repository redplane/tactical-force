# P15cm.10 evidence

Test build of this worktree's own dist (own engine, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, 1600x900), `de_dust2_cz` and `cs_office`, started from `tf-base-413`. Logs are in the git-ignored `.tools/st`.

## Reproduced (tf-base-413, unchanged)
- `tf_hud_texture_selftest: 17 passed, 2 failed` (round 0 and round 1 of "after the HUD redraw path every HUD handle names its own texture").
- `tf_player_anim_selftest: 190 passed, 1 failed, 4 skipped` (`P13j2 player m4a1: standing idle, the nearest gap to the torso is 0 to 1.0 u`, gap 1.05).

## 1. tf_hud_texture_selftest: test hook, not game code
A temporary print in the audit (not committed) named the stale handles: `*tfhud_colon` on a slot now named `*tftest_map31`/`32` and `*tfhud_clockicon` on `*tftest_map32`/`33`.
Those are the lazy glyphs: the round clock's colon and icon (and the fire-mode bullet and the ammo icons) are baked by their draw function, whose first step is `Live()` (`tf_tex::Valid`: a slot another texture took is nulled, nothing is freed). The self-test's redraw hook (`TF_HudPanels_TestEnsure`) only called the eager rebuilds, so in a team round that has drawn the clock these handles were still set when the audit looked. The game never uses or frees such a handle (every draw runs `Live()` first, and `FreeGlyph` / `tf_tex::Release` only free a slot that still carries the glyph's name: P15ca.19). Fix: the test-build hook runs the same `Live()` step on every glyph. The audit and the three checks are untouched. Result: 19 passed, 0 failed.
Classification: stale test hook (the P15ca.19 test passed in 2026-12-20 evidence in a session that had not drawn the round clock); no game code bug.

## 2. tf_player_anim_selftest: a data row stale against the human's re-authored model
- Same 1.05 u gap with the installed asset on `tf-base-171` (the task that added the M4A1), `240`, `301` and `413`: no code change moved it.
- The installed `p_m4a1.mdl` is the human's own file (`TF_SKINS_DIR\build_m4a1`, copied by `call :skin m4a1`, not hash-pinned) rebuilt on 2026-12-19 13:06 (the attachment fix, with a holoscope variant); `weapon_m4a1.json` was last tuned on 2026-12-08. The pre-attachment-fix file of the same day gives the same 1.05, so the attachment fix itself did not move the geometry. The file as it was on 12-08 is not available, so "the human's model changed after the row was tuned" is an inference (the code is ruled out; the row passed when tuned); the human can confirm. The import script rows are correct (no change).
- `tf_dev_backweapon_fit m4a1 0.5 save` (the documented flattening) puts the idle gap at 0.46 but the crouch poses sink to -1.64 / -1.94 (limit -1.0), so the row is not taken whole. The fit result and the old row were interpolated (30 %): origin `13.2, -46.4, -51.0` -> `13.2, -46.6, -50.6`, angles `7.2, 21.7, -76.7` -> `7.2, 21.6, -77.2` (a move under 0.7 u). Result (player model / sas):

  | pose | before | after |
  |---|---|---|
  | idle | 1.05 | 0.76 (flat side 1.2 degrees) |
  | run | 0.87 | 0.76 |
  | crouch | 0.73 | -0.21 |
  | crouch-walk | 0.49 | -0.26 |
  | jump | 1.00 | 0.86 |

  `tf_player_anim_selftest: 191 passed, 0 failed, 4 skipped`. Not hand-judged on screenshots (a sub-unit shift); the human may check the M4A1 on the back.

## 3. All client / server self-tests (test build, `cs_office`, one session)
All 60 `tf_*_selftest` commands ran: 0 failed in each, including `tf_hud_texture_selftest` 19 / 0, `tf_player_anim_selftest` 191 / 0 (4 skipped, assets not installed), `tf_bot_selftest` 1945, `tf_weapons_selftest` 1305, `tf_trigger_selftest` 996, `tf_hostage_selftest` 319, `tf_navmesh_selftest` 233, `tf_hud_selftest` 239, `tf_bot_chat_selftest` 103, `tf_chat_selftest` 182 (the last two print their own format). No `FAIL` line, no `Host_Error`. Summary: `.tools/st/all-summary.txt`.

## 4. Real build
`scripts\build-game.bat x64` (kind game), `scripts\smoke-map.bat de_dust2_cz 60 --no-world-lights`: `logcheck: engine log OK (0 warnings)`.
