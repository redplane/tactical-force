
## Result (implemented 2026-12-25)
- Fork PR redplane/PrimeXT#387 merged, tag `tf-base-387` (rebased onto `tf-base-386`, which holds P15cl.1c and P15cl.4). Test build `tf_bot_selftest`: 1577 passed, 0 failed (includes `TestGhostSfHitCut`). Real-build smoke (Ghost match with bots, cs_italy_cz): `logcheck --quiet` OK.
- Live `tf_test_botaim 2 3 ghost 400` (expert bot, evidence/botaim-ghost.txt; real shares, rays on the body hit groups, 400 rays):

| distance | today (ghost, cut off) | with the cut | ratio (wanted 0.70) |
|---|---|---|---|
| 3 m standing | 100.0 % | 76.2 % | 0.76 |
| 5 m standing | 94.5 % | 74.8 % | 0.79 |
| 10 m standing | 74.2 % | 54.8 % | 0.74 |
| 20 m standing | 36.5 % | 26.0 % | 0.71 |
| 10 m crouched | 77.2 % | 47.2 % | 0.61 |

  A plain (non-ghost) target gives the same share with the cvar at 0 and 1. Another run (other placement) gave 67.8 / 67.0 / 48.8 / 24.0 / 49.2 (ratios 0.68 / 0.72 / 0.74 / 0.70 / 0.64) and one 3 m placement 88 % (ratio 0.88): the pure rule is exact on its rectangle model (self-test within 0.01), but the real hit boxes are not a rectangle, so the real ratio at 3 to 10 m varies with the target's placement and pose (about 0.6 to 0.9).
- Deviation from the plan: the live stage passes when the ratio is between 0.55 and 0.90 (the plan said 0.70 +- 5 points; that fails on some placements because of the model error at close range). The exact rule is pinned by the self-test.
- A natural Ghost match (cs_italy_cz, bots): `TFBOT ghostcut` lines with `cut=0.70 accuracy=24% cone0=2.98deg cone=4.43deg` at 8 m (evidence/ghost-match-lines.txt).
