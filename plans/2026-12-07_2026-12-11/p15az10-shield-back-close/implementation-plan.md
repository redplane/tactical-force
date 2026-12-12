# P15az.10: the back shield, the human's pick B (18.5 degrees), moved close to the back

Human 2026-12-12: picked candidate B (18.5 degrees from vertical) and asked for the panel to sit close to the back when he stands. Data only: `backWeapon` slot 0 of `weapon_ballisticshield.json`; no code change (gitlink stays `tf-base-208`).

- Candidate B had the panel top about 8 u off the upper back. The same 18.5 degree lean was moved towards the body in steps (1.5 / 3 / 4.5 / 6 / 7.5 u, each re-solved with `tf_test_shield backfit`): 7.5 u clips into the upper back, 6.0 u touches the shoulders and the upper back with a thin wedge of gap towards the belt (the legs bend away), nothing inside the body in the standing side view.
- **Final row: `"origin": [-2.2, 21.4, 0.1]`, `"angles": [18.2, -78.3, -2.5]`** (before: `[-3.3, 21.0, 5.2]` / `[31.7, -78.9, -3.3]`; candidate B: `[-2.4, 16.7, -3.4]` / `[17.4, -78.0, -3.3]`). Centre 10.5 u behind the holder's origin.
- Checked: standing side with a close-up of the gap, behind-right, behind, crouched side (rests on the back), running side (no clipping), the back box (cyan) covers the panel from the side, behind-right and behind.
- Tests: 29 self-test suites 0 failed; `tf_test_shield` MP 25 ok, SP 25 ok (the SP script now teleports the holder to the open spot of the MP script and shoots the back box from 100 u, because the thicker, leaning panel changed where the old unscripted spawn position was blocked); real bot knife 5 ok; back and front reductions 80.
- Evidence: `evidence/` (final sheet, B-vs-final standing side, gap close-up, B-vs-final crouched, logs, scripts).
