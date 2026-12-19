# P15ca.18: implementation plan (pre-approved by the human)

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p15ca18-killcam-show-victim` from `tf-base-288`, tag `tf-base-289`:
  - `client/render/gl_local.h`: `RP_LOCALCLIENT` is false while `tf_killcam_client::Active()`.
  - `client/render/gl_studio_draw.cpp`: the local-ducking hull override skips while a killcam plays.
  - `game_shared/tf_killcam.h/.cpp`: `MarkerHeadHeight`, `Puppeted`, `MarkerLayoutFor`, `PlaceMarker` (pure).
  - `client/tf_killcam_client.cpp`: `Puppeted` in `CreateEntities`; `FillTriangle`, `DrawMarker` (called at the end of `DrawBanner`).
  - `client/tf_killcam_selftest.cpp`: `TestMarker`.
- `hl`: branch `features/p15ca18-killcam-show-victim`: gitlink bump to `tf-base-289`, this folder.
- No FGD, loadout, weapon, data-file, README or env var change. No DB.

## Tests
`tf_killcam_selftest` (test build): `TestMarker`: MarkerHeadHeight (stand, duck, dead), Puppeted (victim slot, killer, no samples, slot 0), band clears banner and skip line, on screen over the head, under the banner, near the skip line, left and right edge, off each of 4 edges and 2 corners (arrow toward him, tag and arrow inside the band), arrow outside the tag, behind the camera. Existing tests untouched.
Evidence: test build, TDM map, die to a bot (own body + "YOU"), victim off screen (edge arrow), final killcam; real-build smoke (`scripts\smoke-map.bat`).

## SP/MP
The killcam is multiplayer only (P15ca.14 K10); nothing to mirror in single-player.

## Result (evidence, 2026-12-19)
- `tf_killcam_selftest`: all checks pass (103 before, plus `TestMarker`). Test-build runs on fy_dust_c11 with `+tf_mode tdm`: own death to a bot (body drawn, "YOU" tag with triangle over him, kept to the end of the replay), edge arrow with the victim off screen, a match-winning final killcam with the victim's name tag. Real-build smoke (`scripts\smoke-map.bat fy_dust_c11`): logcheck OK.
- Also changed: the test-only `tf_test_killcam kill` / `kill burst` give the victim `DAMAGE_AIM` (the `near` stage had made him immune, so the staged kill never killed).
- Screenshots and the animated WebP are kept out of git.
