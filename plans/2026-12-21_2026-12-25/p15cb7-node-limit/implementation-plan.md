# P15cb.7 raise the route-node limit: plan and design (developer, 2026-12-21)

Status: **PLAN ONLY, waiting for the human's approval. No code written.** There is no architect design for this task: this plan is the design (as for P15cb.6). Code read at fork `tf-base-302`.

## 1. The problem, measured

`tf_nav::kMaxNodes = 1024` (`tf_nav_types.h`) is the SyPB `.pwf` limit and also the limit of every graph: `Graph::AddNode` refuses the 1 025th node. The mesh compiler adds area nodes, ladder nodes, take-off nodes (P15cb.4) and portal nodes; it coarsens areas to leave room, but a take-off node or a portal that no longer fits is **skipped without a trace** (`anchorsSkipped` is the only counter; a skipped portal is not counted at all).

I measured the compiled graph with the limit raised to 4 096 (a throw-away build, reverted; `sv_gravity 800`, waypoint files ignored, no coarsening because nothing was over the limit), on the four maps of the agent dist:

| Map | Areas | Nodes at 4 096 | Portals | Take-off nodes | At the limit 1 024 (shipped) |
|---|---|---|---|---|---|
| `de_crossfire` (HL base folder) | 291 | **504** | 51 | 158 | fits |
| `as_oilrig` (pwf ignored) | 496 | **985** | 132 | 345 | fits, 39 nodes to spare |
| `de_dust2_cz` (pwf ignored) | 620 | **1 077** | 76 | 381 | **53 over**: 53 portals silently lost (23 kept) |
| `fy_dust_c11` | 526 | **1 117** | 103 | 480 | **93 over**: 93 of 103 portals silently lost (10 kept) |

So today the biggest two maps already lose about 5 to 10 % of their nodes, and these are small maps (the aim_ / fy_ / de_dust2 class). Real CS maps (de_inferno, cs_office, de_nuke ...) are 1.5 to 3 times bigger. P15cb.3 would add up to two spot nodes per area (up to +1 200 nodes on these maps).

## 2. Design

| # | Decision |
|---|---|
| D1 | **New limit `kMaxNodes = 4096`** for every `tf_nav::Graph`. Reasons: 3.7 x the biggest measured graph (1 117), room for P15cb.3's spot nodes (1 117 + about 1 200 = 2 300 on the same map) and a map 1.5 times bigger than that; `Link::to` is an `int16_t`, which holds 32 767 (a `static_assert` pins it). 2 048 would hold today's four maps with 1.8 x headroom but not P15cb.3's spot nodes (decision 1 below). |
| D2 | **Graphs only, not the `.pwf` format.** New constant `kMaxPwfNodes = 1024` (SyPB's `MAX_WAYPOINTS`) used by `tf_nav_pwf::Parse` for its `count` check (`BadCount` above 1 024, as today) and for nothing else. `Parse`, the record size and every existing file are untouched: a `.pwf` graph is at most 1 024 nodes and loads bit for bit as before. |
| D3 | **Fixed arrays follow `kMaxNodes`** (`Path::nodes`, `PathFollower::m_nodes`, `SearchScratch` g / parent / closed / heap, the `static` candidate arrays of the bot code, `tf_bot_map`). Nothing else changes in the search or the follower. |
| D4 | **No silent skip.** `CompileReport` gets `nodesSkipped` (an area or ladder node that did not fit: its areas stay unmapped), `portalsSkipped`, and keeps `anchorsSkipped`. `TFNAV mesh ready|loaded` prints all three; when any is above 0 a separate line `TFNAV mesh limit map=<m> limit=<n> wanted=<areas+ladders+take-offs+portals> nodesSkipped= anchorsSkipped= portalsSkipped=` is logged in both builds. `tf_test_navmesh` check `node-limit` also requires all three to be 0. |
| D5 | **Coarsening reserve** counts the take-off nodes and an estimate of the portals (`reserve = min( takeoffs + portals estimate, maxNodes / 2 )`), so a map over the limit coarsens areas first instead of dropping connections; at 4 096 no measured map coarsens. |
| D6 | **The cache is unchanged:** the mesh is stored before compiling, so a different node limit changes no cache byte and needs no generator or file version bump. |
| D7 | **SP and MP the same:** the limit is in the shared navigation layer (NPCs and bots use the same graph). |

## 3. Cost

| What | At 1 024 | At 4 096 | Note |
|---|---|---|---|
| `Graph` nodes (`Node` is 228 bytes, only the nodes that exist are stored) | 0.23 MB (1 024) | 0.25 MB for 1 117 nodes, 0.52 MB for 2 300 nodes, 0.93 MB at the limit | a vector sized to the real count |
| `SearchScratch` (one per world, `tf_nav_world`) | 65 KB heap + 9 KB | **262 KB heap + 37 KB** | heap is `kMaxNodes * 8 + 1` items of 8 bytes |
| `Path` (`new Path()` per search call site, a few `static`) | 4 KB | 16 KB | |
| `PathFollower` (one per NPC and per bot, 6 to 8 bots plus the NPCs) | 4 KB | 16 KB each, about 0.25 MB for 16 agents | |
| bot `static` candidate arrays (`tf_bot.cpp`, `tf_bot_map.cpp`) | ~0.1 MB | ~0.4 MB | |
| A* per search | at most 1 024 x 8 relaxations (about 8 000) | at most 4 096 x 8 (about 33 000), **about 0.3 to 0.5 ms** worst case, typically a path of 30 to 100 nodes visits a fraction | the per-frame cap `kSearchesPerFrame = 8` bounds the worst frame to about 4 ms at the limit and about 1 ms on today's 1 117-node maps |
| `tf_bot_nav` parts cache (Tarjan, once per graph change, shared by all bots) | 0.1 ms | 0.3 ms | not per frame |
| `Gather` (a roam goal pick) | O(nodes) | O(nodes) | 4 x on the biggest case, still microseconds |
| cache file `.tfnav` | 61 KB to 125 KB | **unchanged** (D6) | the mesh, not the graph, is stored |
| generation and compile | 0.04 to 0.08 s | the same (the compile adds at most a few ms for the probe on more portals) | |

The estimates above are analytic bounds; the evidence below **measures** them (a timing command) and stops the task if a search on a measured map exceeds 2 ms or the 8-search frame exceeds 8 ms.

## 4. Files

Fork, changed: `game_shared/nav/tf_nav_types.h` (`kMaxNodes 4096`, `kMaxPwfNodes 1024`, the `static_assert`), `tf_nav_pwf.cpp` (the count check), `tf_navmesh_compile.{h,cpp}` (D4, D5), `server/nav/tf_nav_world.cpp` (log lines), `server/nav/tf_navmesh_test.cpp` (`node-limit` check, `tf_test_navperf`), `client/tf_nav_selftest.cpp`, `client/tf_navmesh_selftest.cpp`, `TACTICAL_FORCE.md`. hl: this folder, the gitlink. No FGD, env var, database or `tf_version.h` change.

Branch: fork `tf/p15cb7-node-limit` from the latest tag (`tf-base-302`), tag the next; hl `features/p15cb7-node-limit`.

## 5. Existing tests that must change (for the human's approval)

| Test | Where | Why | Change |
|---|---|---|---|
| "P14b Graph: a 1 024-node graph is full" | `tf_nav_selftest.cpp:286` | asserts `grid.Count() == kMaxNodes` for the 32 x 32 grid and a refused 1 025th node | the 32 x 32 grid keeps its checks (count **1 024**, path 63 nodes, cost 620 unchanged); the "full" check moves to a new test that fills a graph to `kMaxNodes` (4 096) and expects the next `AddNode` to return -1 |
| "NavMeshCompileBudget: 1 600 areas fit 1 024 nodes" and the next three checks (coarsened, one part, every area mapped) | `tf_navmesh_selftest.cpp:573` ff. | they rely on the default `maxNodes` being 1 024 to force coarsening of 1 600 areas | the grid compile gets `cp.maxNodes = 1024` explicitly (text and numbers unchanged); one new case compiles the same 1 600 areas at the default and expects `coarsened == 0` |
| the attribute-merge case ("areas of different attributes are never merged") | same function | same reason | `cp.maxNodes = 1024` |

Checked and **unchanged**: "P14b Parse: count 1025 is BadCount" (the parser keeps 1 024), the real `.pwf` load tests, every other compile test (they use maxNodes values below 1 024 or a handful of nodes), the bot self-tests (the 1 024 there is a distance in u). No other test names `kMaxNodes` (grep).

New tests: `TestNavLimits` (the two constants, `Link::to` holds `kMaxNodes - 1`, a 4 096-node graph is full, a 64 x 64 grid path of 127 nodes / cost 1 260 is found and the scratch is reusable); `TestNavMeshCompileLimit` (a 40 x 40 grid and a 60 x 60 grid at the default limit: no coarsening, one strongly connected part; skipped counters: a limit too small for the portals gives `portalsSkipped` equal to the lost portals, one too small for the area nodes `nodesSkipped` and unmapped areas, the take-off skip is counted as before; the report numbers add up: nodes + skipped = wanted); `TestPwfLimit` (a 1 024-node file parses, a 1 025-node file is `BadCount`).

## 6. Evidence (test build, own dist, `TF_LOADOUT_DIR` scratch)

1. The four maps with the pwf ignored: `TFNAV mesh ready` with `nodes=` (504 / 985 / 1 077 / 1 117 expected), `portalsSkipped=0`, no `TFNAV mesh limit` line, `tf_test_navmesh` 6 / 0; the same maps with `tf_dev_navmesh_...` limit forced to 1 024 (a test cvar `tf_dev_navmesh_maxnodes`) showing the new `TFNAV mesh limit` line and the counts (the logging requirement).
2. Parts before and after on `fy_dust_c11` and `de_dust2_cz` (the 10 portals that survived at 1 024 against all 103): `tf_dev_navmesh_components`.
3. Timing: `tf_test_navperf` (200 searches between far node pairs on each map, mean and worst in ms, and the parts-cache build time); MP listen server with 8 bots for 90 s on `fy_dust_c11` and `de_dust2_cz`: the server frame times from the engine's own counters, no `Host_Error`; SP NPC path as in P15cb.2.
4. R1 unchanged: `de_dust2_cz` and `as_oilrig` with their `.pwf`: `source=waypoints`, `nodes=477` / `487`; a 1 024-node synthetic file loads (self-test).
5. Real build: `smoke-map` on `fy_dust_c11` and `de_dust2_cz` and a real MP run with 6 bots; quiet logs clean; sizes of the `.tfnav` files unchanged.

## 7. Decisions for the human

1. **The limit: 4 096** (proposed) or 2 048. 2 048 is enough for today's maps (1.8 x) but not for P15cb.3's spot nodes; memory is not the argument (0.3 MB per 1 000 extra limit).
2. **Graphs only, `.pwf` parser stays at 1 024** (proposed; the SyPB format cap and "keep reading existing files unchanged"), or also raise the parser (it would then accept larger files that no SyPB tool writes).
3. **Approve the three existing-test edits** of section 5.
4. **Order: P15cb.7 first, then P15cb.3** (P15cb.3 adds nodes and needs the room).

## 8. Implemented (2026-12-21)

- **Human decisions (2026-12-21, "I only care about the final result. Do it"):** (1) limit 4 096; (2) the `.pwf` parser stays at 1 024 (`kMaxPwfNodes`); (3) the three existing-test edits approved; for P15cb.3: (4) Variant B, one spot node per spot, at most 2 per area; (5) `IWorldQuery::LineLength` approved; (6) the two P15cb.3 test touches approved; (7) order P15cb.7 first, then P15cb.3. Recorded in `../architecture.md` (task table).
- Fork PR redplane/PrimeXT (see the PR), tag `tf-base-303`, branched from `tf-base-302`. Done as designed D1 to D7.
- **Beyond the plan (flagged):** area and ladder nodes are not held back by the compile parameter `maxNodes` (only by the graph limit): `maxNodes` drives the coarsening, the take-off nodes and the portals. A stricter reading broke the approved-unchanged case "nothing to merge stops at the smallest reachable count". The skip counters therefore count nodes refused by the graph limit (`nodesSkipped`), plus `anchorsSkipped` and `portalsSkipped` against `maxNodes`. New test-build cvar `tf_dev_navmesh_maxnodes` (a smaller limit, to see the log line); `tf_test_navperf`; `tf_test_navmesh` `node-limit` now also requires all skipped counters to be 0.
- **Existing tests changed (the approved three):** `tf_nav_selftest` "a 1 024-node graph is full" (now "the 32 x 32 grid has 1 024 nodes", fullness moved to `TestNavLimits`); in `TestNavMeshCompileBudget` the 40 x 40 grid cases and the attribute-merge case now pass `maxNodes = 1024`. Everything else unchanged; the `.pwf` "count 1025 is BadCount" test passes unchanged.
- **New tests:** `TestNavLimits` (constants, a 4 096-node graph is full, link to node 4 095, a 64 x 64 grid path of 127 nodes / cost 1 260, scratch reuse, one part), `TestPwfLimit` (1 024 loads, 1 025 is BadCount), `TestNavMeshCompileLimit` (3 600 areas at the default limit: no coarsening, one part; area nodes over the graph limit counted; portal skipped and counted; take-off skipped counted in `wanted`; the portal reserve coarsens a tight map).
- **Results:** `tf_navmesh_selftest` 187 passed / 0 failed (was 180), `tf_nav_selftest` 153 / 0 (was 145), `tf_bot_selftest` 1 032 / 0. `tf_test_navmesh` 6 / 0 on `fy_dust_c11`, `de_dust2_cz`, `as_oilrig`; `de_crossfire` 4 / 2 (see findings). Real build: `smoke-map` on `fy_dust_c11` (the 124 664-byte cache, the same size as before the change) and `de_dust2_cz` (waypoints win, no `.tfnav`) clean.
- **Measured node counts** (no coarsening, nothing skipped, `evidence/`): `de_crossfire` 504, `as_oilrig` 985, `de_dust2_cz` 1 077 (portals 76, take-off 381), `fy_dust_c11` 1 117 (portals 103, take-off 480). With `tf_dev_navmesh_maxnodes 1024` the new line shows `fy_dust_c11 wanted=1062 portalsSkipped=38` (22 areas coarsened).
- **Measured cost** (`tf_test_navperf`, player-like abilities, 400 to 1 000 random node pairs; limits 2 ms per search and 8 ms per batch of 8, **not exceeded**): `fy_dust_c11` mean 0.031 ms, worst 0.094 ms, worst batch of 8 0.451 ms, parts cache 0.090 ms; `de_dust2_cz` 0.027 / 0.098 / 0.382 / 0.090; `as_oilrig` 0.029 / 0.090 / 0.450 / 0.077; `de_crossfire` 0.012 / 0.056 / 0.184 / 0.053; with **8 bots roaming** (tdm, `de_dust2_cz`, twice in 90 s) worst 0.100 ms and batch 0.401 ms; the waypoint graph of `de_dust2_cz` (477 nodes, R1) 0.108 ms and 0.297 ms. Generation 0.03 to 0.07 s as before. 
- **Findings (not blockers):** (1) on `de_crossfire`, a real Half-Life map, `tf_test_navmesh` reports **25 of 40 spawns with an area**: 15 `info_player_deathmatch` points in the stair region around (-288..-192, 720..912, -1 700..-1 780) have no area although they are generator seeds; not investigated here (the human's evidence maps are the CZ maps and `fy_dust_c11`); worth a follow-up. (2) the SP NPC path and the MP bots use the same graph as before (no behaviour change below 1 024 nodes).
