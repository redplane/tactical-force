# P15az.8: the updated ballistic-shield p_ model, the vertical back row and the ground row

Requested by the human 2026-12-12 (no product-owner round): "bring the updated p_ballistic-shield model to the game, make sure the hitbox is correct, the shield vertically straight on the player's back, and leaning on the back."
Fork PR https://github.com/redplane/PrimeXT/pull/208 (merged, tag `tf-base-207`); this PR bumps the gitlink and changes `content/tactical-force/data/weapons/weapon_ballisticshield.json`.

## The model (skins `build_ballistic-shield\p_ballistic-shield.mdl`, 2026-12-12 21:19, imported by `call :skin ballistic-shield`, sha256 0aee2ed434d3e122)
- 12 bones, `shield` under `Bip01 L Hand` (pos -3.25, 1.82, -8.99, turned about 180 degrees). Two hitboxes: 0 on `Bip01 L Hand` (-3.2, 0, -9) / (0, 1.8, 0), 1 on `shield` (-15.5, -7.8, -53.2) / (15.5, 0, 9): the panel, 31 x 7.9 x 62 u.
- **Our side needed no code fix.** `tf_shield_server` takes the hitbox whose bone is the `shield` bone (by bone index), so the tiny hand box is ignored; the log line reads `TFSHIELD model=ballistic-shield box=ok bone=shield parent=Bip01 L Hand mins=(-15.5 -7.8 -53.2) maxs=(15.5 0.0 9.0)`. The box covers the whole panel (screenshots). The few vertices weighted to the hand (the grip) are inside the shield box or beside it; nothing to change in the model.
- The shield is now as tall as the player's body from knee to head and 31 u wide, so a held shield also stops shots at the chest from the front (the test stage `shot awp front body` now expects "stopped").

## The back row (vertical, leaning on the back)
- New test tool `tf_test_shield <n> backfit <x> <y> <z>` (shield held, holder facing yaw 0): takes the held bone axes, finds the long edge, turns the panel half a turn about the vertical (same face outward as in hand), sets the long edge exactly vertical and the centre at x y z from the holder, and prints the `backWeapon` row in the Bomb frame.
- Iterations: centre 13 behind (row v1) left a gap of about 7 u at the shoulder blades (the aim pose leans the torso forward); the final centre is **9 u behind the holder's origin, 2 u above it**: the panel is vertical, rests against the upper back and the belt line, the grip side outward, nothing inside the body visible from the side.
- `backWeapon` slot 0: **`"origin": [-1.7, 19.2, 5.9]`, `"angles": [36.5, -79.2, -2.8]`** (before: `[4.0, -23.8, 2.0]` / `[5.3, 112.1, 94.8]` for the old, smaller, tilted shield).
- Crouched: the panel is fixed on the torso bone, so it leans with the crouching torso (about 35 degrees, the bottom edge at the floor): accepted. Running: the panel stays on the back, no clipping seen.

## The ground row
The old row (made for the old mesh) stood the new, larger panel on its edge. `tf_dev_groundweapon_start ballistic-shield save` gives **`"origin": [0.3, -3.1, 27.1]`, `"angles": [88.9, -29.3, 60.0]`**: the shield lies flat on the floor, grip up, on open floor (low side and close views, not sunk, not floating).

## Results
- 29 self-test suites 0 failed (`log-selftests-summary.txt`); `tf_test_shield` MP 25 ok, SP 24 ok (NPC AWP bullets 114 -> 34), the real bot knife 49 -> 0 (`log-*.txt`): back and front reductions are still 80.
- Screenshots in `evidence/`: `back-after-vertical-leaning-on-back.jpg` (behind, side, behind-right, left, box drawn and plain, crouched, running), `back-side-view-panel-leans-on-back-full.jpg` (the side view, the panel resting on the back), `back-before-first-vertical-row-gap-1.jpg` (row v1 with the gap), `held-box-front-side-behind-new-model.jpg`, `hit-spark-awp-held-new-model.jpg`; the "before" of the old model and old row is `../p15az6-shield-protection/evidence/debug-draw-back-box-behind-sides-front-over-plain.jpg`. Ground: `ground-new-row-open-floor-and-close-views.jpg`, `ground-new-row-low-side-views.jpg`.
- Video-only test stages (`hp`, `center`) of the earlier demo are NOT committed.

## Open
- Crouched shield angle (the panel follows the torso lean).
- The grip vertices weighted to `Bip01 L Hand` are not in the shield box; if the human wants the grip inside the protected area as well, add `$hbox` for it or weight it to the shield bone (not needed for protection).
