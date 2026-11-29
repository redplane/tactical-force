P12v evidence (fork tf-base-46). Dev build (TF_DEV_TESTS) for self-tests and screenshots, fy_dust_c11, 1280x720; release build for the smoke run.

E1 self-tests (E1-selftests.txt): weapons 421, accuracy 260, scope 117 (114 + 3 new), crosshair 184, minimap 48, hud 147, trigger 297; 0 failed.
E2 screenshots (crops of 90x40 px of a 1280x720 screenshot, enlarged 4x; the full screenshots are not committed, they are 1 MB each):
  awp_moving_reticle_arm_before_after.png: AWP zoomed and moving (overlay level 4 to 5), the end of the left reticle arm. LEFT = before the change (the arm is a blurred grey smear), RIGHT = after (crisp black). Red bar = separator.
  awp_moving_circle_edge_before_after.png: the same shot at the left circle edge / horizontal arm: before faded, after crisp; the black surround and the mask are unchanged.
  aug-a2_moving_after_reticle_left_circle_edge_right.png and ar-10_moving_after_reticle_left_circle_edge_right.png: AUG A2 and AR-10 zoomed and moving at overlay level 5, after the change: LEFT the reticle arm end, RIGHT the circle edge region; the reticle is sharp.
  The AUG A2 and AR-10 "before" shots were taken while the player was blocked by a wall (steady, no blur), so no before/after pair exists for them; they share the one draw path with the AWP.
E3 release build, `smoke-map.bat fy_dust_c11 60 --no-world-lights`: `logcheck: engine log OK (0 warnings)`.
NOT verified: the blur of the mask edge by eye at every level (the code is unchanged; the log still shows levels 0 to 5); a listen-server run (client-only HUD drawing).
