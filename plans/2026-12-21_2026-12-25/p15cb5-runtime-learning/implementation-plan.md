# P15cb.5 runtime learning: plan and design (developer, 2026-12-22)

Status: **IMPLEMENTED 2026-12-22** (the human's request, relayed by the coordinator, replaced the approval gate: "Do learn during play for me", "I only care about the final result"). No architect step; this file is the design (like P15cb.6). The outcome is section 9.

## 1. What exists today (checked)
- Every bot path goes through `tf_nav_world::FindPath` (one wrapper over `tf_nav::FindPath`, which already takes an `ILinkCost` whose `ExtraCost` is added to a link's length: admissible with the straight-line heuristic). NPCs use the same wrapper. The graph is a `tf_nav::Graph` whatever its source (waypoints or mesh).
- `CBasePlayer::Killed` and `TakeDamage` (`player.cpp`) are shared by single-player and multiplayer, for humans and bots alike.
- Camp picks: `CTfBot::PickCamp` builds `tf_bot::Candidate`s and `PickDefendNode` picks uniformly among the eligible; P15cb.3 made camp / sniper spots real nodes.
- `maps/<map>.tfnav` is written through `fs::File` in the writable game folder; the BSP key (name, size, FNV-1a 64) is the cache's validity test.

## 2. Design
### 2.1 What is learned: heat in world cells
`game_shared/nav/tf_nav_danger.{h,cpp}` (pure, engine-free). A sparse hash of **cells** 128 x 128 u wide and 96 u high. Per cell and per **team** (0 unassigned / free for all / single-player, 1 Rebel, 2 Special Force):
- **risk**: where players of that team died (+1.0 per death, in the victim's cell) or were hurt (+0.3 per 100 damage taken, one event counts at most 100);
- **win**: where kills were made from (+0.5 per kill, in the killer's cell, for the killer's team; a team kill is nobody's win).
Heat caps at 6 per channel and cell. Cells are keyed to the **world**, not to a graph: the same store feeds a waypoint graph and a mesh graph, and a graph change (a waypoint file added, a mesh regenerated) needs no reset or remap. A different BSP (size or hash) discards the file.
Why cells and not nodes: nodes change with the source and with every generator version; a death is a place.

### 2.2 Decay
Heat halves every **3 600 s of play** (`Params::halfLife`; the test build `tf_dev_learn_halflife` overrides it). Play time is `gpGlobals->time` summed per frame (a clock the server owns; paused or stopped servers do not age it). Each cell is brought to "now" on read (`0.5^(dt/halfLife)`), so there is no sweep. Below 0.02 a cell is forgotten (`Prune`, also at 1.25 x 8 192 cells: the coolest go). The file stores the heat **as decayed at the moment of saving**, so a restart continues from there (no wall clock).

### 2.3 The file: `maps/<map>.tfdanger`
Next to the `.tfnav`, in the writable game folder, little-endian: magic `TFDANGER`, file version 1, map name (32), BSP size, BSP hash (FNV-1a 64), cell count, reserved, then `count` cells of 30 bytes (3 x int16 key, 3 x float risk, 3 x float win), FNV-1a 64 checksum last. `Store::Parse` is defensive like the mesh parser: size cap (1 MiB), exact size for the count (count over 8 192 refused before any allocation), checksum, finite and non-negative floats (heat clamped to the cap), map name / BSP size / BSP hash / file version compared with the live map. Anything unexpected -> the file is **discarded** (`TFLEARN discard ... why=`), the store starts empty and the next save replaces the file; the store is never half-filled (a parse swaps in only a complete valid result). Saved: every 60 s of play when something happened, and at level shutdown.

### 2.4 Recording
`tf_nav_learn::OnKilled` (from `CBasePlayer::Killed`) and `OnHurt` (from `CBasePlayer::TakeDamage`, health actually lost): victim and killer feet from `absmin.z`, teams from `m_tfTeam`. Players and bots, single-player and multiplayer alike (one code path, `player.cpp`). NPC deaths are not recorded (a zombie dying is not a place being dangerous to a player). Real game: always on, no switch. Test build: `tf_dev_learn` 0 off, 1 on (default), 2 record only (the experiment's control).

### 2.5 The path cost
`tf_nav_world::FindPath` wraps the caller's `ILinkCost` in a `DangerCost` that adds `length x min( risk, 4 )` for risk >= 0.02, `risk` = the mean of the heat at the link's two nodes (own cell + 30 % of the 8 neighbours in the same floor band), for the **agent's team** (`dangerTeam`; the bots pass `m_tfTeam`; callers that pass nothing, NPCs and the distance estimates, read the sum of every team's heat). The node heat arrays are rebuilt from a decayed snapshot of the store when it changed and 1 s has passed (or every 30 s): hot cells push into the nodes of their 3 x 3 cell neighbourhood through a node-per-cell index rebuilt when the graph generation changes. The cost is an array read per expanded link; the straight-line heuristic stays admissible (extra costs are never negative).
One death in a cell makes a 100 u link there cost up to 100 u more (a death heat of 1), six deaths 400 u more (the cap): a detour of a few rooms, not a wall. With no alternative route the same route is walked.

### 2.6 Camp and sniper spots
`Candidate::favour` (default 0, so every existing pick is unchanged: the weighted pick with all favours 0 is the same uniform pick, pinned by a test). `CampFavour( node, team )` = 0.5 x the risk of the team's hot cells (the 32 hottest within 800 u, own cell skipped; at most 24 line traces, to up to 3 floor nodes inside each cell) that the node **sees**, plus the win heat of the node's cell, capped at 3: a spot overlooking a place where the team keeps dying, or a place kills were made from, is picked up to 4 times as often as a plain one. Eligibility rules (team flags, used by a teammate, scoped for sniper nodes) are unchanged.

### 2.7 "More careful in dangerous places"
Implemented as the route choice and the camp favour only. No per-bot speed or stance change (a bot that slows down in a hot cell stays in the danger longer); not done, recorded in the report.

### 2.8 Single-player (decision recorded; **REVERSED by the human 2026-12-22, P15cb.9: NPCs ignore the learned danger, `dangerTeam` -2; recording in single-player stays**)
The same hooks record the player's deaths and damage in single-player (the single-player store is channel 0), and NPC searches read the sum of the heat, so a human-type NPC also routes round places where the player kept dying. It is the same two functions and no extra code: **decision: single-player NPCs use it** (parity; cheap). A zombie hunting the player pays the same small detour cost. If the human wants NPCs left out, `dangerTeam` is passed as a new value `-2` in `npc_base_*` (one line each); not done.

### 2.9 Test build
`tf_dev_learn` (0/1/2), `tf_dev_learn_halflife`, `tf_dev_learn_show 1` (the danger overlay: a post and a cross on every node with heat, taller and redder with more), `tf_dev_learn_info`, `_reset`, `_add x y z [team] [n]`, `_advance seconds`, `_save`, `_reload`; `tf_test_learn` (live: pair, node risk, route shift, team separation, decay, file round trip, damaged file, cost within the limits). `TFLEARN death` lines (both builds) carry the heat the place had before the death (the experiment's metric).

## 3. Files
Fork: new `game_shared/nav/tf_nav_danger.{h,cpp}`, `server/nav/tf_nav_learn.{h,cpp}`, `server/nav/tf_nav_learn_test.cpp`, `client/tf_nav_danger_selftest.cpp` (+ `CMakeLists`, `hud.cpp` registration); changed `server/nav/tf_nav_world.{h,cpp}` (`FindPath` wrapper, level hooks), `server/player.cpp` (two hooks), `server/bot/tf_bot.cpp` (team argument), `server/bot/tf_bot_mission_run.cpp` (favour), `game_shared/bot/tf_bot_goals.{h,cpp}` (weighted pick), `TACTICAL_FORCE.md`. hl: this folder, `architecture.md`, the gitlink. No FGD, env var, database, `tf_version.h` change.

## 4. Tests
`tf_nav_danger_selftest` (client, pure): cells and clamping; events (team separation, neighbours, win channel, cap, hurt, bad damage); decay (half-life, per-cell age, bad time steps, zero half-life); link cost (cap, NaN); Hottest / Snapshot; Prune (cap, under the cap); the file (size, round trip, same bytes again, decayed heat saved, cold cells not written, stale map / BSP size / BSP hash / version, bad magic, flipped byte, count mismatch, huge count, NaN / negative / huge heat, empty / null / oversized, **every truncation and every single-bit flip refused**, empty store round trip); camp favour (uniform when 0, 4:1:1 weighting, used nodes never picked, negative favour = 0, safe rolls). Live: `tf_test_learn` (above) on mesh and waypoint maps; `tf_test_navperf` unchanged limits.
Existing tests touched: none (`Candidate` gained a defaulted last member; the existing brace initialisers still compile and mean the same).

## 5. Cost
Per search: one virtual call and two array reads per expanded link. Per refresh (at most once per second while events arrive): a snapshot of the cells (a `pow` per cell) and 9 index lookups per hot cell. Camp pick: at most 24 line traces per candidate, 32 candidates, once per 15 to 30 s per camping bot. Memory: 4 x 4 096 floats of node heat, at most 8 192 cells of 36 bytes.

## 6. Evidence plan
Self-tests; `tf_test_learn` on a mesh map and a waypoint map; MP with 8 bots on `de_dust2_cz` over repeated rounds in three runs: A record only (no cost), B cost on from an empty store, C cost on with the store B saved (a restart); deaths per round and the share of deaths in places already hot; the route shift on the same pair of nodes; screenshots of `tf_dev_learn_show 1`; the file before / after a restart; real-build smoke runs.

## 7. Risks
Learned danger could make bots avoid the only route: with no alternative the route stays (a test); an unlucky hot spot at a spawn raises costs for every route out (bounded by the cap and decaying). A damaged file never crashes or half-fills the store.

## 8. Decisions made by the developer (flagged for the report)
Cell size, weights and caps (section 2); half-life one hour of play; no NPC deaths recorded; NPCs and estimates read all teams; single-player NPCs use the cost (2.8); no speed or stance change (2.7); the file name `maps/<map>.tfdanger`.

## 9. Outcome (2026-12-22)

- Fork PR and tag: see the final report (`tf-base-306`, branch `tf/p15cb5-runtime-learning` from `tf-base-305`). hl branch `features/p15cb5-runtime-learning`.
- **Differences from the plan (flagged):** (1) the camp favour looks at the hot cell's own floor nodes (up to 3) instead of the cell centre (the centre is often inside a wall; found by `tf_test_learn` camp-favour failing at first); up to 24 traces. (2) `tf_nav_learn::LogPlan` and the `TFLEARN plan` line (one per route a bot takes, 2 or more nodes: its cost and the heat it passes) and `tf_test_learn_routes` (the same random node pairs with the cost off and on) were added as the measuring tools. (3) A test-only cost override (`SetCostOverride`) and `tf_nav_world::ResetSearchBudget`. (4) `tf_test_learn` restores the learned file it found. No existing test changed (233 / 153 / 1 032 as before).
- **Self-tests:** `tf_nav_danger_selftest` **64 passed / 0 failed** (new); `tf_navmesh_selftest` 233 / 0, `tf_nav_selftest` 153 / 0, `tf_bot_selftest` 1 032 / 0 (unchanged). **Live** `tf_test_learn` **11 / 11** on a mesh graph (`fy_dust_c11`, 1 226 nodes) and on a waypoint graph (`de_dust2_cz`, 477 nodes): pair, node risk and team separation, route shift, decay (half-life and forgetting), file round trip, damaged file refused (flipped byte, truncation), cost within the limits, camp favour. `tf_test_navmesh` 8 / 8 (mesh), R1 line on the waypoint map.
- **Cost (`tf_test_learn`, a hot map of 134 to 140 cells, 320 searches over random pairs, both teams):** mesh graph mean 0.05 ms, worst 0.15 ms, worst batch of 8 **0.67 ms**; waypoint graph worst 0.083 ms, batch 0.275 ms. `tf_test_navperf` (no heat) unchanged: worst 0.12 ms, batch 0.40 ms. Limits 2 ms / 8 ms: **not reached**.
- **Measured effect, the route shift (deterministic, `tf_test_learn_routes`, 400 random node pairs, both teams, the learned store of the 3rd experiment run: 73 cells, hottest 2.2):**
  - mesh graph: **41 % of the routes change**, the heat a route passes falls **12 %** (3.87 -> 3.40), routes through a hot node (heat >= 1) 225 -> 212, routes **0.7 % longer** on average, the worst one 1.15 x.
  - the **same store on the waypoint graph** of the same map (learned on the mesh graph, read on the waypoint graph; no remap code): **50 % change, heat -21 %** (1.94 -> 1.54), routes 211 -> 177 through heat, **1.2 % longer**, worst 1.37 x.
  - single injected hot spot on a route of 18 nodes (mesh) / 17 nodes (waypoints): the cost 1 424 -> 1 669 and the route leaves the hot node (7 of 19 nodes shared with the old route); the other team's route is unchanged; after one half-life the heat is half, after 13 half-lives it is gone and the route is back to the old cost.
- **Measured effect, repeated rounds in MP with bots** (`de_dust2_cz`, pwf ignored = mesh graph, 8 bots, bomb rounds, 7 rounds per run, `evidence/experiment-*`): the file persisted across a real restart (`TFLEARN load ... result=valid cells=73`) and the numbers are small samples, so they are **indications, not proof**:
  | run | store at the start | cost | deaths / round | deaths in places already hot (heat >= 1) | peak heat on a route | hot nodes per route |
  |---|---|---|---|---|---|---|
  | A | empty | off (record only) | 4.43 | 4 of 31 (13 %) | 0.72 | 0.94 |
  | B | empty | on | 5.67 | 6 of 34 (18 %) | 0.38 | 0.54 |
  | C | B's saved store | on | 5.00 | 12 of 35 (34 %) | 1.74 | 2.83 |
  | D | B's saved store | off (record only) | 5.14 | 16 of 36 (44 %) | 2.17 | 3.72 |
  C against D (the same starting field, the only difference is the cost): routes pass **20 % lower peak heat and 24 % fewer hot nodes**, the share of deaths in already hot places is 34 % against 44 %, deaths per round are the same (5.0 against 5.1). B against A (learning from nothing) shows lower route heat (0.38 against 0.72) but **more deaths per round (5.67 against 4.43)**, which is within the round-to-round spread (3 to 8 deaths a round). **No claim that deaths fall**: the bots already know every enemy (P15o Q-B12), fights happen where the routes cross, and 7 rounds are too few. What is shown: the cost changes the routes as designed, the learning survives restarts, the cost is under 1 ms.
- **Screenshot (checked by eye):** `evidence/danger-overlay-nodes-around-injected-deaths.jpg`: `tf_dev_learn_show 1` after 4, 2 and 1 injected deaths in neighbouring cells: red posts on the hottest nodes fading to yellow around them. (An earlier attempt at coordinates guessed from the file showed nothing because no node stood in view; the second attempt used a camp node's position.)
- **Real build:** clean; `smoke-map` `fy_dust_c11` (mesh, cache rebuilt) and `de_dust2_cz` (waypoints): `engine log OK (0 warnings)`; a real-build MP run with 8 bots on `de_dust2_cz` (waypoint graph, 3 minutes, `quit`): exit 0, `maps/de_dust2_cz.tfdanger` written (282 bytes), no crash or `Host_Error`.
- **Decisions the human may want to revisit** (all recorded in the report): NPC deaths not learned; single-player NPCs use the cost (2.8); no speed or stance change in dangerous places (2.7); half-life one hour of play; the weights (death 1.0, 100 damage 0.3, kill 0.5), cap 6, cost = length x min( heat, 4 ).
