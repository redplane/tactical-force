# P15cm.7c evidence (2026-12-27)

Own worktree, fork cloned inside it, own `dist\x64`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test`. Natural play as P15cm.7b: a listen server, 10 bots (5 v 5), no staging, the host a Rebel killed every 12 s (`evidence/st_rounds.cfg`), the product clock (5:00 for a hostage round), `evidence/run_rounds.sh`, several instances at a time. Tables: `evidence/tables7c.py` (`evidence/table-before.md`, `table-after.md`, `table-after2.md`), causes: `evidence/causes.py` (`evidence/extracts/causes.txt`). A listen match ends after 5 round wins and the vote then picks the next map, so a run counts the rounds of its own mode; rounds that started with fewer than 10 players (the warm-up) are not counted.

Builds (all test builds of this branch):

- **before** = H49 only (the early fetch reverted, the escort unchanged; the same code as `tf-base-402` with `tf_dev_bot_early_fetch 0`, plus new log fields). Used as the reference because the human decision was to restore the P15cm.7 behaviour.
- **after (v2)** = H49 + the first escort build (turn-back limits, rescue spot by route, walk to the ledge and hop on a drop link, 45 s hostage block expiry, off-graph ends). An intermediate row, kept for honesty.
- **after** = the shipped build: v2 + the step-off for a plain walk link that goes down 20 u or more (`cs_747` 46 -> 47).

Maps: `cs_office` and `cs_italy` (the two of the P15cm.7b tables) and **`cs_747`** as the one more cs_ map that has waypoints. `cs_assault` was tried first and stalled at a round change in both runs (the known listen-server stall; 3 rounds), so it was replaced by `cs_747`. Runs that stalled were killed and their completed rounds used.

## 1. What stopped the rescues: the measurements

Counted per round from the engine logs (`evidence/extracts/causes.txt`; `TFBOTH lead` lines carry the path cost of the escort, `TFHOSTAGE wait ... why=no-route` the hostage's wait, `TFBOTH lead-back` the turn-backs). A "path" number in the logs is the search **cost** (length x 3 on crouch links, plus the link costs), not metres; "8000 u or more" in the task is that cost.

| Cause | tf-base-402 as shipped (7b logs, `cs_office` + `cs_italy`, 33 rounds) | before (H49 only): `cs_office` 26 / `cs_italy` 16 / `cs_747` 22 rounds |
|---|---|---|
| Escorts (a leader chose a zone) with a path cost >= 8000 | 70 of 92 lead lines (76 %); the first escort of the round >= 8000 in 24 of 30 rounds | `cs_office` 14 of 18 (78 %), `cs_italy` 24 of 36, `cs_747` 0 of 45 (median 3495) |
| Rounds with an escort that had a **no-route** wait | 23 of 30 (98 events, 40 distinct hostages) | `cs_office` 5 of 13 (85 events), `cs_italy` 12 of 13 (70 events), `cs_747` 11 of 21 (124 events) |
| Rounds with a **turn-back** (`lead-back`) | 9 of 30 rounds, 148 lines (a line every 3 s) | `cs_office` 5 rounds / 329 lines, `cs_italy` 6 / 89, `cs_747` 7 / 319 |
| Rounds with a rescue | 3 (5 hostages) | `cs_office` 1 (2 hostages), `cs_italy` 0, `cs_747` 6 (7 hostages) |
| Straight-no-route (no hostage route to any zone from the leader) | 25 lead lines | `cs_italy` 12, `cs_747` 17 |

**What is behind the no-route waits** (the wait line now also prints the hostage component of both ends and both positions; `cs_italy` and `cs_747` samples in `extracts/hostage-blocks*.txt`, `extracts/drop-debug-lines.txt`):

1. **A hostage link that the hostages themselves had closed for the whole map** (the largest group: 310 of the about 450 7b `cs_italy` events, and every `search=1` wait whose two ends are in the same hostage component): `TFNAV stuck from=385 to=26 abilities=walk|run|crouch|jump|drop failures=2 blocked`. A drop link of a waypoint file ends up to a room away from the ledge; `tf_npc_move::Launch` launched the hostage at the waypoint, it landed on the same floor (`TFNPC drop idx=40 from=886 1980 128 ... TFNPC landed idx=40 feet=864 1985 144`, `drop-debug-lines.txt`), three launches later the link was reported stuck, and **two reports close it for every hostage until the map changes**. The hostage room's only exit was then gone for good. The same happens on a plain *walk* link that goes down 138 u (`cs_747` 46 -> 47: the stock step refuses to walk off the edge, 38 stuck reports and 17 expiries in the natural runs) and for a step of 18 to 46 u the hostage cannot climb.
2. **An end of the walk off the graph** (`search=-1`: no waypoint reachable near the hostage or near the leader on a stair): the hostage had no route at all and waited (`cs_office` 100 of 200, `cs_italy` 44 of about 450 events in the 7b logs).
3. Crowding at a ledge or doorway (`TFHOSTAGE blocked ... action=slide`): up to four hostages queue at the same exit; handled by the P15cm.6b yield rules, not changed here.

**Turn-backs**: a leader whose follower lagged more than 14 m walked back at once, whatever the reason (a straggler that cowers, a hostage that has no route, one that is simply slow), and again when it still lagged: 319 to 329 turn-back lines in a 22 to 26 round sample (a line per 3 s: about 16 minutes of turn-back in `cs_office`).

**Escort cost**: the leader searched to the node next to each zone's *middle*; in `cs_italy` the zone is a 128 u box (`info_hostage_rescue`), no waypoint lies inside it and the old search is still what runs there (`by=path`, median cost 12.6k: the way out of `cs_italy`'s hostage rooms is long by its waypoints). In `cs_office` and `cs_747` the new rescue spot (nearest node by route, 4 m deep) applies (`by=route`).

## 2. The change

| Cause | Fix (details: `implementation-plan.md`) |
|---|---|
| closed hostage links, drop and step-down links | a hostage walks straight toward the target of a drop link, hops a step of 18 to 46 u in its way, steps off at the ledge (also for a walk link that goes down 20 u or more); the learned block of the hostage ability set ends after 45 s; the zombie and Black Ops use the old launch |
| walk end off the graph | the hostage walks to the nearest waypoint within 300 u |
| turn-backs | `tf_bot::LeaderLagAction`: wait in place up to 6 s, then turn back only with a hostage route to the straggler, within 30 m, at most 2 trips per escort (a trip lasts at most 20 s), else go on |
| rescue spot | nearest node by route length 4 m (at most 0.6 of the half width) inside a zone and in the leader's hostage component (`FindPathToAny`, `Graph::Components` with a link view) |

## 3. Before and after (natural play, 5:00 clock, completed rounds)

| Map | Build | Runs | Completed rounds | **Rescue wins** | SF win by elimination | Rebel win by elimination | Clock run-out | Hostages rescued by bots | Rounds with a rescue | No-route waits | Turn-back lines | Escorts with cost >= 8000 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cs_office | before (H49 only) | 3 | 26 | **0** | 10 | 6 | 10 | 2 | 1 | 85 | 329 | 14 of 18 |
| cs_office | after (v2) | 3 | 27 | **0** | 19 | 4 | 4 | 8 | 5 | 38 | 5 | 19 of 42 |
| cs_office | **after** | 3 | 21 | **0** | 10 | 2 | 9 | 7 | 5 | 33 | 11 | 7 of 33 |
| cs_italy | before | 2 | 16 | **0** | 9 | 5 | 2 | 0 | 0 | 70 | 89 | 24 of 36 |
| cs_italy | after (v2) | 3 | 26 | **0** | 14 | 10 | 2 | 0 | 0 | 119 | 22 | 63 of 68 |
| cs_italy | **after** | 3 | 22 | **0** | 11 | 9 | 2 | 1 | 1 | 89 | 13 | 50 of 54 |
| cs_747 | before | 5 | 22 | **0** | 4 | 0 | 18 | 7 | 6 | 124 | 319 | 0 of 62 |
| cs_747 | after (v2) | 5 | 26 | **0** | 8 | 4 | 14 | 14 | 9 | 181 | 25 | 15 of 166 |
| cs_747 | **after** | 5 | 18 | **0** | 3 | 1 | 14 | 15 | 9 | 74 | 12 | 23 of 113 |

Totals over the three maps: **before 64 rounds, 9 hostages rescued by bots (7 rounds with a rescue), 279 no-route waits, 737 turn-back lines; after 61 rounds, 23 hostages rescued (15 rounds with a rescue), 196 no-route waits, 36 turn-back lines.** Per round: hostages rescued 0.14 -> 0.38, no-route waits 4.4 -> 3.2, turn-back lines 11.5 -> 0.6.

**Result, honestly: still 0 rescue wins in every row** (a rescue win needs every living hostage out; the best round seen had 2 hostages out and the clock ran out: round 2 in `extracts/rescue-shot-run.txt`). What improved is how far the escorts get: more than 2.5 times the hostages rescued per round, turn-backs nearly gone, fewer waits. What did not: `cs_italy` (1 hostage in 22 rounds) is still stranded by its hostage rooms, and the run-to-run variation is large (the three runs of a row differ by a factor of two), so the elimination and clock columns are not claimed as an effect of the change.

- `cs_italy` remains the hard map: no-route waits did not fall (70 in 16 rounds -> 89 in 22), the zone is a 128 u box with no waypoint inside (the old search to its middle still runs), and the wait log shows the hostage rooms of the map ending in links the hostages fail (`from=385`: the drop 385 -> 26 and the corridor links 363 -> 21 and 23 -> 362 are reported stuck 3 to 8 times per 20 rounds, each closing a link for 45 s; hostages in front of a ledge block one another). This needs map-by-map waypoint review or a better hostage crowd rule: not guessed here.
- Rounds ended by elimination or the clock are not an effect of this task: the Rebel guards and the SF bots fight as before.

## 4. Screenshots

Looked at: `evidence/shots/bot-rescue-hud-rescued-1-cs_747.jpg` (cs_747, test build, the screenshot taken by `tf_dev_shot_on_rescue 1` the moment a bot led a hostage into the zone; the host, dead, spectates a Rebel bot, so the picture is the cabin of the aircraft, not the escort, but the HUD reads **RESCUED 1**, **ALIVE 4**, clock 01:02, with the log line `TFBOTH rescued slot=8 ent=71 alive=4 rescued=1 dead=0` of the same moment in `extracts/rescue-shot-run.txt`). Other screenshots of the same runs (the periodic camera run, `st_shots7c.cfg`) were looked at and are not cited: they show a Rebel guard and a hostage standing in a corridor, with RESCUED 0. **No picture of the escort itself with the hostages walking behind the leader was captured.**

## 5. Self-tests (test build, `extracts/selftests.txt`)

`tf_bot_selftest` **1945** passed (1943 - 8 checks removed with `TestEarlyFetch` + 10 `TestLeaderLagAction`), `tf_killmark_selftest` 84, `tf_hostage_selftest` **261** (255 + 6 `TestZoneDepth`), `tf_nav_selftest` **350** (338 + 12 `TestFindPathToAny`, the link-view components), `tf_navmesh_selftest` 233 (with `TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_bomb_selftest` 341, `tf_create_server_selftest` 144: all 0 failed. Run on the shipped test build. The execution code (the drop walk, the hop, the learned-block expiry, the zone choice) has no pure-rule test: it is judged by the natural-play rows above and the debug lines (`extracts/drop-debug-lines.txt`: hostages hopped a step and landed at z = 0).

## 6. Real build

`scripts\build-game.bat x64` (kind game) and `scripts\smoke-map.bat cs_office 90`: `logcheck: engine log OK (0 warnings)` (`extracts/smoke-real.txt`).

## Failed / skipped / deviations

- **0 rescue wins** in all three maps and all builds (see section 3).
- `cs_assault` was not usable (stalled at a round change twice); `cs_747` replaced it. Several other runs stalled at a round change (the known stall) and were killed; their completed rounds are used.
- **`TestEarlyFetch` was deleted** with the code it tested (H49); no other existing test changed.
- The "before" is the H49-only build (not tf-base-402 as shipped): the human's reference was the `tf_dev_bot_early_fetch 0` path. The 7b logs of tf-base-402 as shipped are in section 1 for the cause counts only.
- The bomb tables were not re-run: no bomb code changed (H47 stays).
- The screenshot hook `tf_dev_shot_on_rescue` was added to the test build for the evidence run (`tf_bot_flank_test.cpp`, test build only, off by default); the natural-play rows were run on the build without it (the code differs only by that `#ifdef TF_DEV_TESTS` hook).
- Single-player: bots are multiplayer only; the hostage movement changes (the NPC walk, the learned-block expiry) apply to the hostage NPC in both modes and were not run in single-player.

## 7. After the merge

The fork PR #411 was merged into the fork's `master` (merge commit `7277a8c3`, which also holds the chat tasks that were merged meanwhile; the merge was clean); tag **`tf-base-410`** (the number 403 named in the task was taken: 403 to 409 belong to other tasks). The merged tree was compiled (test build) and every self-test re-run: all 0 failed (`extracts/selftests-merged.txt`; `tf_create_server_selftest` 156 there, from the merged chat work).
