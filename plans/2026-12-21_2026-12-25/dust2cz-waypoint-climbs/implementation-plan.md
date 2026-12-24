# de_dust2_cz waypoint file: three climbs bots still fail (developer, 2026-12-24)

Request (human, 2026-12-24): "Developer edit for me". Edit `de_dust2_cz.pwf` so bots pass the climbs 367 -> 368 -> 360, 430 -> 431 -> 429 and 173 -> 172 -> 461 reliably after the
crouch-jump fix (hl #412). No approval gate. Only de_dust2_cz is touched. hl branch `features/dust2cz-waypoint-climbs`, own worktree `D:\big-projects\hl-dust2cz`.

## What the geometry is (measured in the BSP: hull-1 clip nodes of the world and of the func_wall / func_breakable crates, `evidence/geometry.txt`)
1. **B-site crates, 367 -> 368 -> 360.** Ground (floor about 11) -> crate 1 (top 64) -> crate 2 on it (top 112, 48 x 48) -> crate 3 (top 128). Two crouch-jumps of 53 and 48 u.
   **Not edited**: with the bots free of other tasks it passes 12 of 12 strict trials from three run-ups, before and after; see "Edits".
2. **Ramp ledge, 430 -> 431 -> 429.** The ramp floor falls from -26 (x 880) to -56 (x 760) and ends in a 42 to 56 u ledge to the plateau (floor 0, x < 757). Node 431 stands 25 u from the
   ledge: a bot reaches a node within 24 u, so the jump started at once, with no run-up and the heading of the node before (from 325 it was north). Node 429 sat 24 u from where the bots
   land, so a landing 30 u away started a hop chain (a jump link's target within 40 u is jumped at, `TakeoffNow`; 13 takeoffs seen).
3. **36 x 36 crate, 172 -> 461** (func_wall 61, top 85, x -1792..-1756, y 2765..2801). A pillar (x -1925..-1895, y 2730..2760) stands on the straight line 175 -> 172 (the link is blocked:
   31 hops against it), and 172 lies at the lateral edge of the crate (y 2757): the bot arrives from 171 / 173 with its speed pointing north / south-east and flies past the crate
   (landing on the 64 u platform east of it, 21 u under the node: the follower counts that as reached, the strict link trial does not).

## Changes
- `scripts/assets/dust2cz_climbs.py` (new): reads the original SyPB file (SHA-256 checked), applies the edits, writes the patched file; byte-exact round trip of an unedited file.
  `python -I scripts\assets\dust2cz_climbs.py <original.pwf> <patched.pwf>`.
- `scripts/import-dev-assets.bat`: the pinned SHA-256 of `maps\de_dust2_cz.pwf` and its comment (the file is now edited).
- `plans/.../dust2cz-waypoint-climbs/`: this plan and `evidence/`.
- Fork (PrimeXT) `client/tf_nav_selftest.cpp` `TestRealFile`: the counts of the real file (it pins 477 nodes / 2 708 links ...): new counts only (PR #361 then #365, the second with the final
  numbers). Tags `tf-base-361` (intermediate numbers) and `tf-base-365` (final); `tf-base-360` is the zombie countdown text of another task. The gitlink here is `tf-base-365`.
- Never committed: the `.pwf` (third-party data, Apache-2.0 SyPB_Waypoint). Backup: `de_dust2_cz.pwf.orig-2026-12-24` next to the source file.

## Edits (before -> after; the full list is `evidence/node-diff.txt`, the code is `scripts/assets/dust2cz_climbs.py`)
1. **Crates (367 -> 368 -> 360): not edited.** Measured before the edit: 12 of 12 strict trials (3 run-ups x 4) with 2 to 3 takeoffs (limit 4). The failures the first runs showed
   (1 of 4) were the Terrorist bot's own bomb-plant task taking the bot over in team rounds (`task=plant` on the first trial of a run), not the waypoints. A variant that moved 360 to the
   middle of crate 2's top passed as often but needed 3 to 4 takeoffs, so it was dropped. If the human still sees bots fail there in play, the cause is not in these links.
2. **Ramp ledge.** New node 477 R (850, 2368, 1), 44 u up the ramp from 431 on the line to 429: 430 -> R (walk) and R -> 430 (walk), R -> 429 jump with flags 5 (jump + crouch-jump:
   the ledge is 42 to 46 u at the takeoff, more than a standing jump clears). The jump 431 -> 429 is removed so no route starts the jump at the foot; node 431 stays and keeps its
   walk links (a bot dropped into the pit finds it as its nearest node, walks out 431 -> 430 and runs up through R; it also keeps its place in the foot-only components).
   Node 429 (699, 2355, 32) -> (722, 2366, 32): the middle of the landing area, on the line to 427.
3. **36 x 36 crate.** New nodes 478 W (-1990, 2790, 68) and 479 J (-1850, 2790, 68): a west lane between the pillars, 173 / 175 / 176 -> W -> J -> 461 (jump), a 140 u run-up straight at the
   crate; 480 S (-1772, 2690, 68): 171 -> S -> 461 (jump), up the channel that points at the middle of the crate. Node 461 (-1773, 2773, 119) -> (-1774, 2785, 121): the crate's middle.
   The jump 172 -> 461 is removed (172 stays the hub for 171 / 173 / 175 / 176 / 407 and keeps the way down from 461).
Totals: 477 -> 481 nodes, 2708 -> 2721 links, 22 -> 23 jump links; foot-only usable 442 -> 446, largest component 419 -> 423, 19 components as before.
The pinned SHA-256 of the edited file: `3490458829af256a46159fde6944cf9d2476994efb8106e4a7bedcb9c6865eec`.

## Tests
- Link trials (`tf_test_botreroute link`, test build, own dist, `tf_mode classic`, one warm-up trial first), 4 trials per chain, before and after (`evidence/`).
- Reverse directions (the climbs are one-way jump links; the way back is a drop): 360 -> 368 -> 367 -> 366, 429 -> 431 -> 430, 461 -> 172 -> 175.
- 240 s match, 10 bots, zombie and tdm: `TFBOT stuck` / `no-progress` counts before and after.
- `tf_nav_selftest` (TestNavSourcePriority inside), `tf_navmesh_selftest`, `tf_bot_selftest` (1449, 0 failed).
- Loader check: `TFNAV source=waypoints`, node and link counts, no parse warning.
- Existing tests touched: `TestRealFile` counts only (the file it pins is the edited one).
- Database, environment variables, FGD, `tf_version.h`: none.

## Results (test build, own dist `D:ig-projects\hl-dust2cz\distd`, `TF_LOADOUT_DIR` scratch, no mouse; raw output in `evidence/`)
Strict link trials (`tf_test_botreroute link 2 <chain>`: PASS = feet on the target floor within 24 u across and 20 u up, at most 4 takeoffs, 15 s), `tf_mode classic`, the bot placed on the first
node of the chain (run-up = the chain), one warm-up trial first, 4 trials per chain. `evidence/summary-before.txt` (original file, tf-base-359) and `summary-after.txt` (final file, tf-base-365):

| climb | chain (start run-up) | before | after |
|---|---|---|---|
| crates 367 -> 368 -> 360 | 157 366 367 368 360 / 366 367 368 360 / 367 368 360 | 12/12 (2-3 takeoffs) | 12/12 (2-3), edge not edited |
| ramp ledge 430 -> 431 -> 429 | 430 431 429 / 324 431 429 / 325 431 429 / 431 429; after: 430 R 429, 325 430 R 429, 324 430 R 429, R 429, 431 430 R 429 | 19/20 (2-3 takeoffs, one harness glitch) | 20/20 (1 takeoff) |
| crate 172 -> 461 | 173 172 461 / 171 172 461 / 175 172 461 / 407 173 172 461 / 176 172 461; after: 173 W J 461, 175 W J 461, 176 W J 461, 171 S 461, 407 173 W J 461 | 4/20 (only 176 passes; 7 to 31 takeoffs elsewhere) | 20/20 (1 takeoff) |
| the ways back (drops) | 360 368 367 366 / 429 431 430 / 461 172 175 | 12/12 | 12/12 |

The first runs in team rounds (T bomb carrier) were noisy: the bot's own `task=plant` took it over on the first trial of a chain; all numbers above use `tf_mode classic`.
Planner-routed trials (`tf_test_botreroute jump <from> <to>`, 14 pairs x 3, lenient: within 48 u in 3D, at most 3 takeoffs): original file 39/42 (175 -> 461: 30 hops against the pillar), edited file 42/42.
240 s matches, 10 bots, `evidence/match-stuck-counts.txt`: no `TFBOT stuck` / `no-progress` line on an edited link in any run; links given up: tdm 1, 0 before and 0 after, zombie 5 before and 4 after
(none on the edited links); the matches hardly use these three climbs (0 to 3 uses per match), so they are a non-regression check, the link trials are the measure.
Self-tests on tf-base-365 with the final file: `tf_nav_selftest` 201 / 0 (TestRealFile and TestNavSourcePriority included), `tf_navmesh_selftest` 233 / 0, `tf_bot_selftest` 1507 / 0
(1449 on tf-base-361; the rest are other tasks' tests). `TFNAV source=waypoints ... nodes=481 links=2721 jump=23 ... ignored=1`, no parse warning. Real-build smoke run: `evidence/real-build-smoke.txt`.
