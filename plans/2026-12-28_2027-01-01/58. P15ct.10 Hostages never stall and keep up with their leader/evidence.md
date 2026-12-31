# P15ct.10 Hostages never stall and keep up with their leader - evidence

Test build, own worktree `D:\big-projects\hl-p15ct10` with its own `dist\x64` (a second copy `.tools\base` holds tf-base-466 + the test-only `lead put` stage, for the "before"), `TF_LOADOUT_DIR` scratch, 640x360, `TF_NO_MOUSE=1`, at most 3 game instances. Raw extracts (text) in `evidence/`: `stall-stage.txt`, `stages.txt`, `strict-cells.txt`, `natural-all-runs.txt`. Natural rounds: 5 v 5 bots + host, `tf_rounds_target 13`, 25 min per run, `tf_npc_debug 2`.

## 1. The stall (AC1, AC2): found, reproduced, fixed

Root cause (see `implementation-plan.md`): the H102 ladder was one-shot (slide, graph-ahead, hop, then nothing); the hop needs the rescuer within 60 u of its floor height; a hostage on a shelf beside the 78 u ledge, trail pointer on a landing past the 3 m reach, stayed in Graph mode with a route walk that starts off the graph (`TFNPC stuck link -1 -> 114`) for ever.

Deterministic repro: `tf_test_hostage lead put -381 -1076 -152 <waypoint>` (cs_italy, the scripted leader passes the waypoint, the hostage is put on the shelf).

| | put at waypoint 26 | put at waypoint 33 |
|---|---|---|
| tf-base-466 | 3 of 3 stand to the end of the run (100 s) | 2 of 3 stand to the end, 1 rescued at 27.6 s |
| P15ct.10 | rescued at 26.7-30.7 s, longest still-behind-its-place 3.9-5.5 s (the leader has not walked there yet at 26, no trail point exists to rejoin: the next round finds the landing) | rescued at 26.7 s, longest still 0.3 s (3 of 3 on an earlier build, 1 of 1 on the final code) |

Every 3 s without progress is now a new round; later rounds only try the rejoin. Honest limit: with put-26 the first attempt that can work is at about 5 s, not 3 s (nothing to rejoin before the leader's trail reaches the place).

## 2. Natural 5 v 5 rounds (AC3): no measurable change; why

Lag = the `excess` of the `TFHOSTAGE trail` lines (1 per second per follower; the same measure before and after). Fair set = learned bot data reset to the same state before each run (`maps/*.tfdanger` changes the routes), one 25 min run per cell:

| Map | Build | Rounds | Hostages rescued | Follows | Lag p95, median per follow (m) | follows with p95 <= 1.5 m | max <= 4 m | Still-behind seconds | Stalls >= 6 s | Longest |
|---|---|---|---|---|---|---|---|---|---|---|
| cs_office | before | 9 | 17 | 46 | 1.85 | 20/46 | 33/46 | 120 | 2 | 27 s |
| cs_office | after | 11 | 29 | 45 | 1.60 | 22/45 | 33/45 | 211 | 10 | 23 s |
| cs_italy | before | 8 | 3 | 28 | 1.20 | 19/28 | 20/28 | 10 | 0 | 3 s |
| cs_italy | after | 8 | 0 | 33 | 1.90 | 14/33 | 17/33 | 154 | 3 | 52 s |
| cs_assault | before | 7 | 0 | 23 | 30.7 | 1/23 | 3/23 | 445 | 22 | 19 s |
| cs_assault | after | 5 | 5 | 20 | 3.45 | 4/20 | 8/20 | 95 | 5 | 17 s |
| cs_siege | before | 7 | 2 | 24 | 1.20 | 15/24 | 19/24 | 416 | 20 | 30 s |
| cs_siege | after | 4 | 0 | 2 | - | - | - | 7 | 0 | 1 s (bots led hostages only twice) |

The other runs (`natural-all-runs.txt`: 8 builds, 31 runs) show the spread of the SAME code: cs_assault lag p95 median 1.9, 2.85, 3.45, 22.7, 30.7 m, cs_italy 1.15 to 6.05 m. The run-to-run spread is larger than any effect of this change, so **the natural rounds neither show an improvement nor a regression, and I do not claim one**. What the runs and the stuck probes (`TFHOSTAGE stuckprobe`) did show:
- the long stalls (20 to 52 s) are hostages pinned by living bodies (`player` / `hostage_entity` at 0 u in 3-4 directions: bots standing in a pocket or doorway at the start of a round, siege and italy corners); a hostage cannot push a player; baseline has them as well (siege 30 s, assault 19 s, office 27 s);
- cs_assault: hostages stranded at the start (no route, `wait why=no-route`, the leader called them from a platform 49 to 62 u above, a crouch-jump they must refuse by H42) are most of the big lags and exist in the baseline (lag 30.7 m);
- ledges: 78 to 137 u drops and stairs (cs_office (-278 -514 -144), cs_italy shelf) are the stalls the rejoin helps.

Also found and fixed: **the lag statistic of task 44 was wrong** (nearest trail point of the whole 512-point ring: a trail that crosses itself gave lags up to 260 m and the 16.00 m ceiling), so task 44's "2.5 to 16 m" was inflated; the true median p95 of the baseline is 1.2 to 1.9 m on office, italy, siege, assault 2.85 to 30.7 m depending on the run. And false stalls (`slide` at excess 0.0 m) are gone.

Tried and dropped (worse, listed in `TACTICAL_FORCE.md`): a bot leader that paces by the followers' excess (walk, stand 3 s, give up), a step round a body, a nearest-first rejoin phase, a rejoin that goes back along the trail, later rounds that repeat the graph / hop.

## 3. Stage cells (same conditions, one run each; `strict-cells.txt`)

`strict-follow` lag p95 / max in m (limits 1.5 / 4): before -> after. cs_office run 3: 1.25/2.37 -> 1.00/5.12; mixed 2.25/3.52 -> 2.50/4.57; crouch 1.75/3.58 -> 1.49/1.49 (ok); walk 4: 14.25/18.04 -> 2.50/5.00. cs_italy run 1.50/2.05 -> 4.00/5.03; mixed 4.50/7.02 -> 1.25/1.92 (ok); crouch 5.75/6.36 -> 1.25/1.49 (ok); walk 1.00/2.17 -> 0.75/2.17. cs_siege run 1.00/3.46 -> 1.00/2.15 (ok); mixed 16/69 -> 16/127 (a hostage pinned 51.7 s by bodies in the corridor); walk 4.00/7.46 -> 5.50/10.20; `strict-fight` 3.25/4.02 (ok) -> hostage pinned by bodies, no samples. Mixed bag: 5 cells better, 4 worse, 2 equal; the walk and mixed cells that were far off (14 m, 4.5 m, 5.75 m) are now inside or near the limits, the siege ones are body jams.

## 4. Existing stages, final code (`stages.txt`, `fs_*`)

cs_italy: doorway, leader-duck, link-crouch, link-drop, link-jump, link-refused, blocked, blocked-hostage, lost-neutral, `lead` (35.6 s) ok; `lost-brave` FAIL (known: hostage gone). cs_office: five ok, `link-jump` FAIL (known). cs_siege: `leader-duck`, `link-refused` (known), `link-crouch` FAIL (not on the list; the same failure on tf-base-466: `bcells_c`). Earlier builds of the ladder: call-*, stop, lock, rebel-use, takeover, gunfight-* (italy/siege coward, siege neutral: known), strict-takeover, strict-handover, strict-jump ok. `lead` cs_office: tf-base-466 33 s; final code 35-38 s with the same data (with later learned data the route differs and the stage took 95 s: a data effect, shown by running the final code on the baseline data).

## 5. Tests and builds

`tf_hostage_selftest` 657 / 0 (was 645; `TestFollowRejoin`), `tf_bot_selftest` 2371 / 0 (unchanged), `tf_nav_selftest` 350 / 0, `tf_navmesh_selftest` 233 / 0 (`TestNavSourcePriority`), `tf_mode_selftest` 338 / 0. Test build clean. Real-build smoke: see the PR.
