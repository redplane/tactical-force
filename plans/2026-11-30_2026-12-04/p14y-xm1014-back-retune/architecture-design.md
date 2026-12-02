# P14y — XM1014 back-weapon re-tune: architecture design

## Task

- Folder: `p14y-xm1014-back-retune/`; feature F14.22 (goal.md "P14y addition").
- Depends on: P14v (left `xm1014` out of the test list, Q-V3), P14l (XM1014 and its data file), P13l / P13j / P13e (back weapon, data files, penetration test).
- Fork base: `tf-base-109` (`8242343a`).

## Goal

Re-tune the XM1014 `backWeapon` slot 0 row so the shotgun rests on the back without sinking into it in any tested pose, then add `xm1014` to the TestBackPenetration list so it stays right.

## Current state

- Row (`content/tactical-force/data/weapons/weapon_xm1014.json`, Bomb frame):
  `{ "slot": 0, "origin": [-16.0, -42.3, -52.7], "angles": [35.0, 32.2, -60.4] }`. The `ground` row stays as it is (out of scope).
- M3 reference row (passes every pose): `origin [-18.7, -42.8, -50.8]`, `angles [36.4, 13.6, -65.7]`.
  P14v log for the M3: idle torso 0.31 (flat 3.1 deg), crouch-walk torso 4.04, jump torso 0.51.
- The test: `TestBackPenetration` in `game/primext/client/tf_player_anim_selftest.cpp`, run by the `tf_player_anim_selftest` command.
  `kPrimaryCodes` (line 571) = `mp7, awp, m3, famas-g2, aug-a2, ar-10, p90, dragunov, ak47, mac10`, with the P14v comment that xm1014 fails.
  Per code and pose (idle, run, crouch, crouch-walk, jump) it needs `gapMin >= -1.0` against the torso, the head and the right arm. In idle it also
  checks (P13j2) **nearest torso gap 0 to 1.0 u** and **flat side within 10 degrees of the back**.
- Failing poses (P14v report): crouch-walk torso -3.07; jump torso -1.60. The reported jump head value 7.10 is positive, so it is above the
  limit and passes; the jump line failed on the torso only. The re-tune targets the torso in those two poses.

## Fix direction (for the developer; final values are judged by eye)

- The tools only exist in the test build (`scripts\build-game.bat x64 test`):
  - `tf_dev_backweapon_id 25` (WEAPON_XM1014), then `tf_dev_backweapon_ofs "x y z"` / `tf_dev_backweapon_ang "p y r"` to try a row live;
  - `tf_dev_backweapon_fit xm1014 [gap] [save]`: takes the current (overridden) row and, in the **standing idle pose only**, turns the flat side
    onto the back and moves the gun along the back normal until the nearest point is `gap` (default 0.5 u) from the skin;
  - `tf_dev_backweapon_print save` writes the effective row; `tf_dev_backweapon_start xm1014` gives a fresh starting row if needed.
  - `save` writes the dist copy of `data/weapons/weapon_xm1014.json`; the developer copies it to `content/tactical-force/data/weapons/` to commit.
- Why the fit tool alone is not enough: it only fits standing idle, and the idle gate caps the gap at 1.0 u. With an idle gap near 0.5, crouch-walk
  sits about 3.6 u deeper than it should. So the fix is **not** pushing the gun outward; it is changing where and at what angle it lies.
- Likely direction: the largest difference from the M3 is the yaw (32.2 vs 13.6 deg). The long axis crosses down to the lower back, where crouch-walk
  and jump bend the spine into it. Bring the yaw (and roll) towards the M3 (about 14 to 20 deg yaw, roll about -65), maybe move the centre up the
  back a little, then run `tf_dev_backweapon_fit xm1014 0.5` (or up to 0.8) to set it flush in idle, then run `tf_player_anim_selftest` and read the
  `TFBACK pen xm1014 ...` and `TFBACK idle xm1014` lines. Repeat until all five poses pass, then `save`.

## Screenshots (acceptance 1)

Test build, local player in third person, a map with neutral lighting, standing, 1600x900 window from `scripts\run.bat`:

| View | Old XM1014 row | New XM1014 row | M3 (reference) |
|---|---|---|---|
| Right side, standing | x | x | x |
| Behind-right, standing | x | x | x |

Six shots, put side by side for the human (one composite per view). Optional, information only: the new row in crouch-walk and mid-jump.
The human approves the new row before the PRs merge. Shots stay out of git if large (CLAUDE.md).

## Database / API / environment variables

None.

## Tests

- Existing test that changes: `TestBackPenetration` in `game/primext/client/tf_player_anim_selftest.cpp`: add `"xm1014"` to `kPrimaryCodes` and
  replace the P14v comment. This tightens the test (no limit changes, no check removed); the human already approved it in the P14y
  acceptance criteria, so it is not blocked. The final summary message ("all eight primaries") is left as it is.
- Must pass: `TestBackPenetration` (xm1014: all five poses >= -1.0, idle gap 0 to 1.0 u, flat <= 10 deg), `TestBackWeapon`, `TestWeaponDataFiles`,
  `TestGroundDataFiles` (ground row untouched), and every other self-test.
- Runs: clean x64 test and real builds; test-build evidence run (`TF_EXPECT_KIND=test`) with the self-test log; real-build smoke run
  (single-player map, listen server with a second client), no `Host_Error`.

## Files to change

- `content/tactical-force/data/weapons/weapon_xm1014.json`: the `backWeapon` slot 0 row only (hl repo). Listed in the plan and the PR.
- `game/primext/client/tf_player_anim_selftest.cpp`: `kPrimaryCodes` + comment (fork).
- `game/primext` gitlink (hl repo) to `tf-base-110`.

## PR flow

1. Fork: branch `tf/p14y-xm1014-back-retune` from `tf-base-109`; commit the `kPrimaryCodes` change; PR into `redplane/PrimeXT` `master`; merge once
   the self-tests pass with the new row; tag `tf-base-110`.
2. hl: on `features/p14y-xm1014-back-retune`, the new JSON row, the gitlink bump to `tf-base-110`, the plan and evidence; PR into `master`, merge
   after the human approves the screenshots. The fork change alone fails the test until the JSON row lands, so both are tested together in the
   worktree before either merges.

## Risks

- Moving the gun to pass crouch-walk can make standing look worse (gun turned too upright, sticking out above the shoulder). Guard: the screenshot
  comparison, and the idle gap and flat-side checks.
- The head and right-arm gaps can shrink when the yaw changes (the M3 crouch head gap is 8.4); watch all three regions in every pose.
- The test uses one sample frame per pose (crouch-walk cycle 0.33, jump 0.3); other frames could still clip a little. Accepted, as for every other
  primary; the optional crouch-walk and jump shots show it.
- `save` writes the dist copy; forgetting to copy it to `content/` leaves the commit unchanged. Diff the content file before committing.
- Work only in the agent worktree and its own dist (never the user's `dist\x64` or running game).

## Done when

The new row is approved on screenshots; `xm1014` is in `kPrimaryCodes` and every self-test passes in both build kinds' runs; real-build smoke run
has no `Host_Error`; fork PR merged and tagged `tf-base-110`; hl PR (JSON row, gitlink, plan) merged.

## Open decisions

No open decisions.
