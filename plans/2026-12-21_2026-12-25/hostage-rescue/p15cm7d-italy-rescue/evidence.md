# P15cm.7d evidence (2026-12-28)

Own worktree, fork and engine cloned inside it, own `dist\x64`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test`. Natural play as P15cm.7c: a listen server, 10 bots (5 v 5), no staging, the host a Rebel killed every 12 s (`evidence/st_rounds.cfg`), the product clock (5:00 for a hostage round), `evidence/run_rounds.sh`, several instances at a time. Tables: `evidence/tables7d.py` (`evidence/table-final.md`), causes: `evidence/causes7d.py` (`evidence/causes-final.txt`).

**One change of method against P15cm.7c: a round is counted only on the map of its row.** A listen match ends after 5 round wins and the vote then picks the next map; the 7c script counted every hostage round of a log (a later `cs_office` or `cs_havana` round counted as the `cs_italy` row). The 7d script reads the map of each round from the `TFGAMERULES` line, so the 7d tables are not comparable with the 7c tables, only with each other. A run that stalled at a round change (the known listen-server stall) was killed and its completed rounds used; one `before` run (`cs_italy-5-c`) stalled before its first round and counts nothing.

Builds (all test builds):

- **before** = `tf-base-410` (P15cm.7c as merged), copied to `.tools/before` before any change.
- **after** = this branch before its last two fixes (the crate step-off and the new-map reset of the relaxed flags): the build the first natural runs of the three maps were made with.
- **final** = the shipped build (`.tools/final`, a copy of the test build the real build was made next to).

## 1. What failed on cs_italy, and why (measured)

`tf_dev_hostage_review` (new, test build; `evidence/extracts/review-italy.txt`, `review-italy-probe.txt`, `review-italy-upper-nodes.txt`) prints the hostage graph of the installed `cs_italy.pwf`: 429 nodes, 1617 links; 4 hostages (two in the street at z 0, two in an upstairs room at z 128), one rescue zone (a 128 u `info_hostage_rescue` box at (-688, -2000, -200), floor 40 u under its middle). 119 of the walk-like links fail the straight hull probe (a hostage's walk slides along a wall, so most are walkable). Natural logs of `tf-base-410` and unopposed staged runs showed these causes, in the order they were found:

| # | Cause | Evidence | Fix |
|---|---|---|---|
| 1 | **The zone has no waypoint inside** (the 7c stage that picks a node inside a zone found none); the old search went to `NodeNearPoint` of the zone's middle (300 u, no check of reach or component): the 6 `before` logs hold 319 `TFBOTH lead` lines, all `by=path`, 281 of them with a cost of 8000 or more | `review-italy.txt`: `goals deep=0 inside=0 approach=12`; 12 nodes within 400 u of the middle, all with a clear straight walk to it | approach node: nearest by route in the leader's hostage component, within 10 m, clear straight walk; the last stretch off the graph to a spot in the box (`TFBOTH lead ... by=approach`, `lead-approach`) |
| 2 | **A hostage's drop is launched on a platform.** The terrace edge is a parapet 50 u wide, its top 16 u above the floor; the node of the drop (237 -> 14, 385 -> 26) lies 46 u beyond its first edge, so a hostage that hopped onto it counted as "close to the target", launched at once, flew a frame and landed on the parapet again; three launches, the link reported stuck (`TFNPC landed ... 144` three times, then `TFNAV stuck from=237 to=14`) | staged run 1 (`extracts/staged1.txt`), 7c `drop-debug-lines.txt`; `TFNAV stuck` for hostages: 19 in the 30 `before` rounds | `tf_npc_move`: it steps off only at a ledge (`LedgeAhead`); while the floor goes on it walks straight on, hops a step, slides at a wall |
| 3 | **A hostage on a crate over a drop's node launches again and again** (z 72 over node 14: `TFNPC landed idx=75 feet=818 1995 72` every half second for a whole round, 36 and 63 landings of one hostage in two staged runs of the build without the fix) | `extracts/staged8.txt`, `staged10.txt`; the staged column "most landings of one hostage" | a hostage standing on something right over the node steps off toward the first direction with a free hull and a ledge ahead; after it: at most 10 landings of one hostage in the four staged runs of the shipped build, 4 of 4 rescued in 2 of them |
| 4 | **A hostage within 16 u of a wall has no node reachable** (`from=-1`, a permanent no-route wait in an open alley): the reach probe used the human hull (32 u) for every agent | `TFHOSTAGE wait ... from=-1` (7c logs: 44 of about 450 events; here 2 of 25 in the `before` natural logs, 6 in the staged runs) | an agent narrower than 28 u is probed with its own hull |
| 5 | **Two leaders flipped between two approach nodes of the same zone** (path 0, every 4 s, 66 <-> 67) | staged run 4 (`extracts/staged4.txt`) | the chosen spot is sticky (slack of 150 cost units, never on the last stretch) |
| 6 | **Links the bots and hostages fail again and again**: 363 -> 21 (a 288 u run link across the terrace hall: both bots and hostages report it stuck), 23 -> 362 | `causes-final.txt`: `top hostage-stuck links` | a plain walk link that two bots found impassable, and a link the hostages reported stuck (learned, 45 s), are closed in the hostage components and goal marking |
| 7 | **The mapper's `kNodeNoHostage` flag sits on the door of the upstairs room (node 381)**: strictly, its only way out is a one-way spur (380 -> 382 -> 383 -> 384 -> 385) ending in the drop of cause 2 | `review-italy-upper-nodes.txt` | the flags stay respected, but `ReviewStranding` relaxes them for the map when a hostage has no rescue spot in the graph it walks. **It never fired on cs_italy** (the spur and the drop work now); it fired on `cs_747` (2 of 5 hostages) and on `cs_havana` (see section 3) |
| 8 | **Natural rounds end before an escort can**: `cs_italy` natural rounds last 102 to 124 s on average (the Special Force eliminate the Rebels, whose weapons H48 limits); an unopposed escort (staged runs) takes 196 to 202 s from the spawn to the fourth hostage | the table in section 3, the staged table in section 4 | not changed here (the round and win rules are not touched) |

Crowding at ledges and doorways: the P15cm.6b yield rules stayed; the new crowd rule keeps the hostages from entering a narrow link together (cause: `TFHOSTAGE blocked ... action=slide` lines at `237 -> 14` and the doorway `366 -> 365` in the 7c logs).

## 2. The change

See `implementation-plan.md` (files, rules, tests). In one line each: approach node and spot (`tf_hostage_rules::ApproachNodeOk`, `ApproachSpot`, `MarkZoneGoals( stage )`); the drop (`tf_npc_move::LedgeAhead`, `HullBlockedAhead`, the crate step-off); the narrow-body reach probe (`tf_nav_world`); the hostage link view (learned blocks, bot-closed plain links, `ReviewStranding`); the crowd rule (`NarrowLink`, `LinkTurns`, `CNpcHostage::WaitForTurn`); the HUD (`hud_panels::SpectateTextTop`).

## 3. Before and after, natural play (5 v 5 bots, 5:00 clock, completed rounds on the map of the row)

| Map | Build | Runs | Completed rounds | **Rescue wins** | SF win by elimination | Rebel win by elimination | Clock run-out | Hostages rescued by bots | Rounds with a rescue | No-route waits | Turn-back lines | Turn-back trips | Escorts (lead lines) | Escorts of cost >= 8000 | Turn waits (crowd rule) | Approach nodes reached | Avg round s |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cs_italy | before | 6 | 30 | **0** | 18 | 11 | 1 | 0 | 0 | 22 | 8 | 8 | 319 | 281 | 0 | 0 | 102 |
| cs_italy | after | 4 | 24 | **0** | 8 | 15 | 1 | 1 | 1 | 18 | 4 | 4 | 149 | 69 | 18 | 2 | 121 |
| cs_italy | final | 5 | 34 | **0** | 14 | 20 | 0 | 4 | 2 | 34 | 9 | 9 | 274 | 173 | 53 | 2 | 124 |
| cs_office | before | 3 | 22 | **0** | 8 | 7 | 7 | 12 | 7 | 19 | 10 | 10 | 23 | 0 | 0 | 0 | 182 |
| cs_office | after | 3 | 20 | **0** | 13 | 2 | 5 | 7 | 4 | 13 | 6 | 6 | 17 | 0 | 9 | 0 | 153 |
| cs_office | final | 2 | 15 | **0** | 7 | 4 | 4 | 15 | 8 | 32 | 5 | 5 | 27 | 0 | 8 | 0 | 194 |
| cs_747 | before | 4 | 16 | **0** | 2 | 3 | 11 | 7 | 4 | 20 | 3 | 3 | 88 | 0 | 0 | 0 | 252 |
| cs_747 | after | 5 | 21 | **0** | 4 | 2 | 15 | 13 | 9 | 41 | 17 | 17 | 210 | 2 | 15 | 0 | 252 |
| cs_747 | final | 4 | 21 | **0** | 5 | 3 | 13 | 15 | 11 | 76 | 8 | 8 | 64 | 16 | 8 | 0 | 220 |

Columns: rescue wins (the round ended `hostages-rescued`), wins by elimination (`SF win` = `rebels-eliminated`, `Rebel win` = `sf-eliminated`), clock run-outs (`hostages-not-rescued`), hostages rescued by bots, no-route waits (`TFHOSTAGE wait ... why=no-route`), turn-backs (`lead-back` lines and trips), escorts of cost 8000 or more (`lead` lines by path, route or approach), crowd-rule waits (`TFHOSTAGE turn wait`), approach nodes reached (`TFBOTH lead-approach`).

Causes counted in the same logs (`evidence/causes-final.txt`):

```
### cs_italy before (6 logs)
  hostage_stuck_reports=19, lead_path=321, noroute=25, noroute_from_minus1=2
  top hostage-stuck links: 363->21 x4, 235->236 x3, 23->362 x2, 236->237 x2, 385->26 x1, 12->13 x1, 24->17 x1, 3->4 x1
### cs_italy after (4 logs)
  approach_fail=1, approach_reached=2, hostage_stuck_reports=6, lead_approach=153, lead_path=4, lead_straight-no-route=2, noroute=21, rescued=1, turn_go=17, turn_wait=19
  top hostage-stuck links: 236->3 x4, 23->362 x1, 12->13 x1
### cs_italy final (5 logs)
  approach_reached=3, hostage_stuck_reports=34, lead_approach=264, lead_path=30, lead_straight-no-route=1, noroute=42, rescued=5, turn_go=55, turn_wait=61
  top hostage-stuck links: 237->14 x6, 23->362 x5, 363->21 x4, 237->3 x3, 236->3 x3, 24->17 x3, 385->26 x2, 366->365 x2
### cs_office before (3 logs)
  hostage_stuck_reports=13, lead_route=23, noroute=19, noroute_from_minus1=1, rescued=12
  top hostage-stuck links: 68->67 x4, 65->66 x3, 94->97 x2, 141->140 x1, 350->351 x1, 127->252 x1, 68->57 x1
### cs_office after (3 logs)
  hostage_stuck_reports=8, lead_route=18, noroute=14, rescued=7, turn_go=9, turn_wait=9
  top hostage-stuck links: 141->140 x2, 246->250 x1, 182->64 x1, 94->97 x1, 65->66 x1, 181->182 x1, 140->139 x1
### cs_office final (2 logs)
  hostage_stuck_reports=6, lead_route=28, noroute=32, rescued=15, turn_go=8, turn_wait=8
  top hostage-stuck links: 68->67 x1, 65->66 x1, 250->251 x1, 250->249 x1, 245->141 x1, 141->140 x1
### cs_747 before (4 logs)
  hostage_stuck_reports=25, lead_route=84, lead_straight-no-route=6, noroute=20, rescued=7
  top hostage-stuck links: 87->86 x7, 288->299 x4, 354->94 x4, 354->300 x4, 308->307 x3, 65->67 x2, 92->328 x1
### cs_747 after (5 logs)
  hostage_stuck_reports=76, lead_route=219, lead_straight-no-route=9, noroute=55, noroute_from_minus1=6, rescued=16, stranded_relaxed=5, turn_go=16, turn_wait=20
  top hostage-stuck links: 328->43 x11, 308->307 x9, 87->86 x6, 328->92 x5, 73->301 x4, 278->279 x3, 64->65 x3, 307->45 x3
### cs_747 final (4 logs)
  hostage_stuck_reports=31, lead_route=65, lead_straight-no-route=1, noroute=101, noroute_from_minus1=25, rescued=17, stranded_relaxed=4, turn_go=8, turn_wait=9
  top hostage-stuck links: 308->307 x8, 45->46 x6, 289->354 x3, 92->328 x2, 87->86 x2, 274->89 x1, 89->281 x1, 89->91 x1
```

**Result, honestly: still 0 rescue wins in every natural row.** A rescue win needs every living hostage out before the Rebels are eliminated or the clock ends, and on `cs_italy` the natural round lasts 102 to 124 s on average (the Special Force win by elimination, or the Rebels do), while an unopposed escort needs about 200 s (section 4). What the change did in natural play:

- **`cs_italy`** (the map of the task): hostages rescued by bots **0 in 30 rounds (before) -> 1 in 24 (first after build) -> 4 in 34 (shipped build, 2 rounds with a rescue)**; approach nodes reached 2 (first after build) and 2 (shipped build) in the counted rounds; the leaders no longer search to the middle of the zone with no check (`by=path` lines in the logs 321 -> 30 in the shipped build, the rest `by=approach`); no-route waits 22 in 30 rounds before, 18 in 24, 34 in 34 (about 0.7 to 1 per round in every build, not claimed as an effect); hostage stuck reports (whole logs) 19 before, 6 after, 34 shipped (the shipped build lets more hostages reach the drops, 237 -> 14 six times, 23 -> 362 five times, 363 -> 21 four times: the bots fail 363 -> 21 as well).
- **`cs_office`** (not worse): hostages rescued per round 12 in 22 (0.55) before, 7 in 20 (0.35) in the first after build, **15 in 15 (1.0)** in the shipped build; the run-to-run variation is large, so only the sign of the last row is worth saying.
- **`cs_747`** (not worse): hostages rescued 7 in 16 rounds (0.44) before, 13 in 21 (0.62) first after build, **15 in 21 (0.71)** shipped build; the stranding review fired in every `cs_747` run of the after builds (2 of its 5 hostages are stranded by the mapper's flags) and relaxed them for the map; hostage stuck reports (whole logs) 25 before, 76 first after build, 31 shipped build; the no-route waits of the shipped build (76 in the counted rounds, 101 in the whole logs) include 23 lines of one hostage standing at (107, -189, 16) for 230 s with no node reachable even with its own hull.
- The elimination / clock columns follow the fights, not the change (large run-to-run differences); the average round length per map is in the last column.

## 4. Staged runs: what the escort can do unopposed (`evidence/st_staged.cfg`, not natural play)

Five Special Force bots, the host the only Rebel (god, notarget, noclip, parked above the map), so no elimination ends the round: the clock (5:00) or a rescue does. One run per row; the builds are the intermediate builds of this task in the order they were made, the last four rows are the shipped build.

| # | Build | Hostages rescued in round 1 | Round 1 ended | Approach nodes reached | Crowd-rule waits | Hostage stuck reports | Most landings of one hostage | Extract |
|---|---|---|---|---|---|---|---|---|
| 1 | build 4: approach nodes, relaxed flags, a static drop simulation; before the ledge fix | 1 of 4 | the clock at 300.0 s | 2 | 5 | 5 | 7 | `extracts/staged1.txt` |
| 2 | build 5: the drop steps off only at a ledge (walks on, hops, slides) | 1 of 4 | the clock at 300.0 s | 5 | 6 | 1 | 3 | `extracts/staged2.txt` |
| 3 | build 5 | 4 of 4 | a rescue win at 201.5 s | 4 | 2 | 3 | 9 | `extracts/staged3.txt` |
| 4 | build 6: + the narrow-body reach probe, bot-closed plain links (the leaders still flipped between two approach nodes) | 1 of 4 | the clock at 300.0 s | 5 | 3 | 0 | 2 | `extracts/staged4.txt` |
| 5 | build 6 | 1 of 4 | the clock at 300.0 s | 3 | 16 | 5 | 7 | `extracts/staged5.txt` |
| 6 | build 7: + the sticky spot | 4 of 4 | a rescue win at 201.7 s | 2 | 8 | 2 | 5 | `extracts/staged6.txt` |
| 7 | build 7 (the run with the camera on the hostages: `tf_dev_hostage_cam`, `tf_dev_shot_on_rescue`) | 4 of 4 | a rescue win at 202.0 s | 2 | 7 | 0 | 4 | `extracts/staged7-shots.txt` |
| 8 | build 8: build 7 + the new-map reset; no crate step-off yet | 0 of 4 | the clock at 300.0 s | 1 | 1 | 0 | 36 | `extracts/staged8.txt` |
| 9 | build 8 | 1 of 4 | the clock at 300.0 s | 3 | 6 | 2 | 8 | `extracts/staged9.txt` |
| 10 | build 8 | 1 of 4 | the clock at 300.0 s | 2 | 3 | 1 | 63 | `extracts/staged10.txt` |
| 11 | **shipped build** (+ the crate step-off) | 3 of 4 | the clock at 300.0 s | 2 | 9 | 1 | 8 | `extracts/staged11.txt` |
| 12 | **shipped build** | 4 of 4 | a rescue win at 198.3 s | 3 | 2 | 1 | 7 | `extracts/staged12.txt` |
| 13 | **shipped build** | 4 of 4 | a rescue win at 196.0 s | 2 | 4 | 0 | 6 | `extracts/staged13.txt` |
| 14 | **shipped build** | 2 of 4 | the clock at 300.0 s | 1 | 6 | 0 | 10 | `extracts/staged14.txt` |

## 5. Screenshots (all looked at)

- `evidence/shots/spectator-hud-fixed-cs_office.jpg`: `cs_office`, the host dead and spectating a Rebel bot: "Spectating Whiskey HP 20 first person" and "FIRE next ALT-FIRE previous SPACE view" sit above the ALIVE 4 / RESCUED 0 / DEAD 0 counts; nothing overlaps (the 7c picture `p15cm7c-escort-fix/evidence/shots/bot-rescue-hud-rescued-1-cs_747.jpg` shows the text over the counts).
- `evidence/shots/cs_italy-staged-escort-2-rescued-0229.jpg`: staged run, a Special Force bot with a shield leads two hostages (orange) down an alley, two more bots cover him; HUD ALIVE 2 / RESCUED 2, clock 02:29.
- `evidence/shots/cs_italy-staged-escort-near-zone-0141.jpg`: the second escort near the rescue zone: two hostages and two bots in the street, HUD ALIVE 2 / RESCUED 2, clock 01:41.
- `evidence/shots/cs_italy-staged-round-end-all-4-rescued.jpg`: the end of the round: "All hostages have been rescued", HUD ALIVE 0 / RESCUED 4 (the host is the Rebel, so his banner reads MISSION FAILED) (`extracts/staged7-shots.txt`).
- No natural-play picture of a bot rescue on `cs_italy` was captured: the natural rescues of the final build happened in runs without a camera (`TFBOTH rescued` lines in the logs). The screenshots are of the staged runs.

## 6. Self-tests (test build, `extracts/selftests-final.txt`, the shipped test build)

`tf_bot_selftest` 1945, `tf_killmark_selftest` 84, `tf_hostage_selftest` **319** (261 + 58 new: `TestApproachNode`, `TestNarrowLink`, `TestLinkTurns`, `TestSpectateTextTop`; `extracts/selftests-7d-lines.txt`), `tf_nav_selftest` 350, `tf_navmesh_selftest` 233 (with `TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 341, `tf_create_server_selftest` 156: all 0 failed. The execution code (approach walk, drop walk, crate step-off, reach probe, stranding review, hostage wait) has no pure-rule test: it is judged by the staged and natural runs and the debug lines.

## 7. Real build and single-player

`scripts\build-game.bat x64` (kind game); `scripts\smoke-map.bat cs_office 90` and `cs_italy 90`: `logcheck: engine log OK (0 warnings)` (`extracts/smoke-real.txt`); a real-build listen server with 8 bots on `cs_italy` for 110 s: logcheck OK (`extracts/real-listen-italy-engine-log.txt`). **Single-player:** a single-player map load of `cs_italy` runs the classic rules (`TFGAMERULES rules=singleplay mode=classic`): the hostage entities are removed there (the filter of P15cm.1: bots and hostage rounds are multiplayer only), so the crowd rule and the hostage walk code do not run in single-player in this build; the smoke runs above cover the map load and the new code compiled into the DLLs. The crowd rule itself is per link and entity (no SP / MP branch), so it behaves the same wherever a hostage follows.

## Failed / skipped / deviations

- **0 rescue wins in every natural row** (a rescue win needs every living hostage out before the Rebels are eliminated or the clock ends). What changed in natural play on `cs_italy` is how far the escorts get: see the table; the unopposed staged runs show the map can now be finished (4 of 4 hostages in about 200 s in 2 of the 4 of the staged runs of the shipped build and in the staged runs of the builds before it).
- The `before` / `after` rows come from the same machine in the same hour with several instances at a time: the run-to-run variation is large (in 7c a factor of two between the three runs of a row); the elimination and clock columns are not claimed as an effect of the change.
- The natural `after` rows of the first build were made before the crate step-off and the new-map reset were added; the `final` rows are the shipped build. Section 4 says what each build did unopposed.
- `cs_747`: the stranding review fired in every run of the later builds (2 of its 5 hostages are stranded by the mapper's flags) and relaxed the flags for the map; hostage stuck reports on `cs_747` rose (see `causes-final.txt`) while the hostages rescued per round rose too. Reported, not tuned.
- Stalled runs (the known listen-server stall at a round change) were killed and their completed rounds used.
- `TestEarlyFetch` and every other existing test: none changed. `DecideHostage`, the win rules, the trait chances, the coward flee rule, the follow rolls, H37, H48 and the leader-lag rule were not touched; waypoints always win (no navigation source is chosen here); the `.pwf` was not edited.
- Intermediate builds had a static simulation that closed drop links a hostage could not walk (`SimulateDropWalk`, 26 links of `cs_italy`); it was removed again: it closed links no log had shown failing and did not catch the one that did (the parapet with a railing), the execution fix is what made the drop work.

## 8. After the merge

The fork PR #415 was merged into the fork's `master` (merge commit `bd62ac6a`, which also holds the P15cn.3 and P15co.4 work merged meanwhile: tags 411 and 412 were taken, so the tag is **`tf-base-413`**). The merged tree was compiled (test build) and every self-test re-run: all 0 failed (`extracts/selftests-merged.txt`).
