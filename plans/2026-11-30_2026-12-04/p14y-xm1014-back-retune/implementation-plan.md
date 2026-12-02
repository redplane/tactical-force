# P14y implementation plan (developer, 2026-12-02)

Design: architecture-design.md (no open decisions; intermediate gates waived by the human).

## Changes
- hl repo, branch `features/p14y-xm1014-back-retune` (base `master`):
  - `content/tactical-force/data/weapons/weapon_xm1014.json`: `backWeapon` slot 0 row only (re-tuned with `tf_dev_backweapon_*`, saved to dist, copied here). `ground` row untouched.
  - `game/primext` gitlink -> `tf-base-110`.
  - `plans/2026-11-30_2026-12-04/{goal.md,features.md,p14y-xm1014-back-retune/}` (goal/features changes were already in the clone).
- Fork `redplane/PrimeXT`, branch `tf/p14y-xm1014-back-retune` from `tf-base-109`:
  - `client/tf_player_anim_selftest.cpp`: add `"xm1014"` to `kPrimaryCodes`, replace the P14v comment. Optionally the TACTICAL_FORCE.md XM1014 data-file line.
  - PR into `master`, merge, tag `tf-base-110`.

## Tuning method
Own worktree dist; a cfg sweeps candidate rows (`tf_dev_backweapon_id 25`, `_ofs`, `_ang`, `tf_dev_backweapon_fit xm1014 0.5 save`), runs `tf_player_anim_selftest` after each, and I read the `TFBACK pen xm1014` / `TFBACK idle xm1014` lines. The best candidate is judged on screenshots (right side, behind-right; old row / new row / M3), composed side by side.

## Test cases
- Existing `TestBackPenetration` now includes xm1014: five poses >= -1.0 (torso, head, right arm), idle gap 0..1.0, flat <= 10 deg. No limit changed.
- All 12 test-build self-tests (player_anim, npc, weapons, accuracy, trigger, scope, crosshair, hud, minimap, nav, occlusion, studio_blend), incl. TestBackWeapon and TestWeaponDataFiles; TestGroundDataFiles unchanged.
- Existing tests touched: `kPrimaryCodes` list only (tightening, approved in the P14y acceptance criteria).

## Other
- New weapon FGD / back-weapon file / ground row: not applicable (no new weapon). DB: none. Env vars: none.
- Real-build smoke run (single-player map, listen server with a second client), no Host_Error.

## Result
- Row: old `origin [-16.0, -42.3, -52.7] angles [35.0, 32.2, -60.4]` -> new `origin [-11.5, -45.2, -49.6] angles [35.3, 24.8, -66.8]` (started from the M3 orientation, `tf_dev_backweapon_fit xm1014 0.5`, judged against old row and M3; yaw lower and gun a little more upright than before, like the M3).
- `TFBACK pen xm1014` (torso): idle 0.48, run 0.50, crouch -0.25, crouch-walk 0.26, jump 0.44 (old: crouch-walk -3.07, jump -1.60); head/right arm all >= 4.95; `TFBACK idle xm1014`: nearest gap 0.48, flat 2.0 deg.
- Test build: 12 of 12 self-tests pass (156/377/882/333/504/127/211/163/101/145/54/19). Real build smoke (single-player and listen server +maxplayers 4, a second client connected): no Host_Error.
- Fork PR redplane/PrimeXT#111 merged, tag `tf-base-110`. Screenshots (not committed): composites old / new / M3, right side and behind-right.
- Files: `content/tactical-force/data/weapons/weapon_xm1014.json` (backWeapon row only).
