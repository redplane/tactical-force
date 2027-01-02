# Implementation plan - 108. P15de.2 The bolt actions drop and resume the zoom with either optic

Status: done under the goal's approval (no gates, the human's follow-up relayed by the coordinator).

- PrimeXT `tf/p15de2-bolt-resume` from `tf-base-515` -> PR, merge, tag `tf-base-516`. hl `features/p15de2-bolt-resume`: this folder, goal note,
  features.md, gitlink.
- Step 1 (reproduce, before any change): test build, SP `de_dust2_cz`, the AWP and the Scout with each optic, zoom, one shot, `tf_test_attach 1 zoom`
  every 8 frames for 128 frames (`evidence/fov-per-8-frames-before-fix.txt`).
- Step 2: the rule change in `tf_scope::ResumesAfterShot`; tests as listed in the design.
- Step 3: self-tests (scope, attach, player_anim, weapons, trigger), the same 5-case run after the fix with screenshots, a captioned MP4
  (per-frame screenshots, `scripts\make-clip.py`), then `scripts\build-game.bat` (real) into `dist\x64`.
