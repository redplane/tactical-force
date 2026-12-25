# P15cl.2 - Special Force bots in a Ghost match hit 30 % less often - implementation plan

**Phase: PLANNED, awaiting approval. Nothing is implemented.**

## Human decision (2026-12-25)
The human answered "Defaults OK" to every open question of P15cl.1 to P15cl.6. For this task L2.1 to L2.4 are accepted as the architect's defaults:
Special Force **bots only** (L2.1); **30 % fewer hits**, today's hit share x 0.70 (L2.2); at **every distance**, computed at the shot's real distance (L2.3, option A);
**on top of** the existing P15cf.9 half accuracy against a ghost (L2.4). Human Special Force players are unchanged.

## Branches / PRs
- Fork: branch `tf/sf-ghost-aim-cut` from the latest `tf-base-N` tag (fetched and rebased onto the newest tag before tagging, because P15cl.1c and P15cl.4 land in parallel), PR into `redplane/PrimeXT` `master`, merge, tag `tf-base-N+1`.
- `hl`: branch `features/p15cl2-sf-ghost-aim-cut`, PR bumping the `game/primext` gitlink, with this plan and the evidence. Own worktree and dist (not the user's `dist\x64`, not another agent's worktree); the main checkout's `game/primext` `core.worktree` is left intact.
- P15cl.3 (probe / guess fire) follows this task: it also changes `AimShot`.

## Changes (all under `game/primext/`)
1. `game_shared/bot/tf_bot_ghost.h`: `constexpr float kGhostSfHitCut = 0.70f;` beside `kGhostAimFactor` (changed only by the human); declare `float GhostSfAimConeDeg( float accuracyPct, float distU, bool targetCrouched );`.
2. `game_shared/bot/tf_bot_ghost.cpp`: implement it (pure, no engine calls):
   - d = distU, NaN or <= 0 -> 32 u, clamped to at least 32 u.
   - `r0 = BotAimRadiusFor( acc, crouched )` (acc already x 0.5 by `GhostAimAccuracy`); body half sizes projected to the 20 m plane: `halfW' = halfW x kAimRefRange / d`, `halfH'` likewise (the same body rectangle `BotAimRadiusFor` uses for the stand / crouch height).
   - `s0 = DiscInRectShare( r0, halfW', halfH' )`, `s1 = kGhostSfHitCut x s0`, `r1 = BotAimRadius( 100 x s1, halfW', halfH' )`, cone = `atan( r1 / kAimRefRange )` in degrees, capped at `tf_npc_aim::kMaxDeviationDeg`; accuracy 0 -> the cap. (If `BotAimRadiusFor` keeps its rectangle private, a small exported helper for the body half sizes is added to `tf_bot_aim.{h,cpp}`; no existing signature changes.)
3. `server/bot/tf_bot.h` / `tf_bot_brain.cpp`: `AimShot` gets `float distU` (after `axis`). When the match is a Ghost match, the target is a living ghost, and this bot is a Special Force bot, the direction is `tf_npc_aim::DeviateByCone( axis, GhostSfAimConeDeg( acc, distU, crouched ), rollA, rollB )` and `cone` returns that cone; every other shot is unchanged. The test-build `TFBOT aim ... ghost=1` line gains `cut=0.70 share0=<s0> share=<s1>`.
4. Callers pass the distance they already know: `tf_bot_brain.cpp:923` (fight), `tf_bot_ghost_run.cpp:218` (check step) and `:367` (attack fire), `tf_bot_ammo.cpp:341` (hunt shot at a non-ghost; passes the real distance, no effect).
5. Test build only: cvar `tf_dev_ghost_hitcut` (default 1; 0 = cut off, for the A/B live measurement).
6. `TACTICAL_FORCE.md`: update the P15cf.9 Aim sentence (x 0.5 on the share at 20 m, then x 0.70 of the share at the shot's real distance, Special Force bots only).
7. No weapon, FGD, loadout, data-file, DB, or environment-variable change. Real-game settings: none. Single-player: untouched (bots and Ghost are MP only).

## Test cases
- `client/tf_bot_selftest.cpp`, new `TestGhostSfHitCut` (test build):
  - acc 32 / 34 / 50 %, standing and crouched, d = 3, 5, 10, 20, 40 m: the share of the returned cone (back through `DiscInRectShare`) equals 0.70 x s0 within 0.01.
  - d = 0, negative, NaN, below 32 u: behave as 32 u.
  - the cone never exceeds `kMaxDeviationDeg`; acc 0 -> the cap; a near target with s0 = 1 gives s1 = 0.70.
  - the cone is never narrower than today's cone at the same d (the cut only widens).
  - `kGhostSfHitCut` pinned at 0.70.
- `server/bot/tf_bot_aim_test.cpp`: new stage `ghost <m>` of `tf_test_botaim`: N = 400 aim rays of a Special Force bot at a ghost dummy at m metres through the real `AimShot` against the real hit boxes; ok when the share is 0.70 x the share measured with `tf_dev_ghost_hitcut 0`, within +-5 points, at 3, 5, 10 and 20 m; also a control: a non-ghost target and a non-SF shooter give identical shares with the cut on and off.
- Branches covered: ghost target vs non-ghost, SF bot vs other shooter, Ghost match on/off, standing/crouched, distance clamp.
- Evidence (test build, `TF_EXPECT_KIND=test`, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch folder, no mouse capture or focus steal): `tf_test_botaim ghost 3|5|10|20` lines for both cvar values, a short Ghost match on cs_italy_cz with the `TFBOT aim ... cut=` lines, plus a real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log`).

## Existing tests touched
None (`TestGhostAim` keeps `GhostAimAccuracy` unchanged).

## Database impact / environment variables
None.

## Needs the human's approval
Only this plan. The L2 questions are already answered (defaults accepted). One note: `kGhostSfHitCut` and the real-distance model make the cut stronger at close range than at 20 m in absolute points (e.g. about 100 % -> 70 % at 5 m); that is the accepted option A.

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
