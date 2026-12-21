# P15cb.3 navigation mesh tactical spots: implementation plan (developer, 2026-12-21)

Status: **PLAN ONLY, waiting for the human's approval. No code written.** Design: `architecture-design.md` (architect draft, 2026-12-20; its only open point, D5, is decision 1 below). Written against the code at fork `tf-base-302` (P15cb.2, .4 and .6 merged) and assuming **P15cb.7 (the 4 096-node limit) is merged first**.

## 1. What the code looks like today (checked)

- `tf_navmesh::Spot`, `SpotFlag`, `Area::firstSpot / spotCount`, `kMaxSpots` and the file records (17 bytes per spot) exist; the cache parser already checks spot indices. `tf_navmesh_gen::Phase::Spots` exists, but `Job::Unit()` runs `SetPhase( Done ); Finish();` for it, and `Finish()` **zeroes** every area's `firstSpot / spotCount` (it rebuilds the connection ranges and would drop spot ranges).
- `tf_navmesh_compile::Compile` already maps spots: a cover spot sets `kNodeCamp`, a sniper or ideal-sniper spot `kNodeSniper` on the **area's node** (and counts `campNodes` / `sniperNodes`).
- The bot side already reads the flags: `tf_bot_map::CampAround` (`pts[i].camp / sniper` from `kNodeCamp / kNodeSniper`), `tf_bot::CampCandidates` (camp / sniper nodes within 1 024 u of path distance, else the 256 to 1 024 u fallback), `tf_bot.cpp:493` (a camp goal). No bot change is needed.
- `IWorldQuery` has **hull** traces only (`Trace`, `PointContents`, boxes, seeds). The spot rules need **line** traces (8 directions, 128 u and 4 096 u at eye height): a hull trace of 32 u width would not see through a narrow gap and would stop at the player-sized obstacles the CSBot rule ignores. So the interface needs one new method (decision 2).
- `kGeneratorVersion` is 3 (P15cb.6); spots make it 4, so every cache is rebuilt once (R2).

## 2. Changes

### Fork, new
`game_shared/nav/tf_navmesh_spots.{h,cpp}` exactly as the design's contract: `SpotParams`, `Candidates( area, out, max )` (D1: 4 corners + 4 edge midpoints pulled 16 u inward, + the centre when the smaller side is >= 192 u), `Classify( blockedAt[8], viewLen[8], params )` (D2, D3), `SpotsForArea( mesh, area, world, params )` (appends to `mesh.spots`, sets the area's range).

### Fork, changed
| File | Change |
|---|---|
| `game_shared/nav/tf_navmesh_gen.h` | `IWorldQuery::LineLength( from, dir, maxLen )` (the distance to the first solid along a point trace, or `maxLen`); `Job` gets `UnitSpots` |
| `game_shared/nav/tf_navmesh_gen.cpp` | `Unit()`: `Phase::Spots` calls `UnitSpots` (one **candidate** per unit through a per-area cursor, so the clock is read between candidates); the progress weights become connect 0.12, ladders 0.02, zones 0.04, spots 0.10 (monotonic, as now); `Finish()` keeps the spot ranges (spots are appended in area order) and fills `stats.spots`; the candidate hull-fit test uses the existing `Trace` (crouch areas: the crouched hull) |
| `game_shared/nav/tf_navmesh_types.h` | `kGeneratorVersion 4` |
| `game_shared/nav/tf_navmesh_compile.{h,cpp}` | **decision 1, variant B**: spot nodes (below); the report gets `spotNodes`, `spotNodesSkipped` |
| `server/nav/tf_navmesh_world.cpp` | `EngineWorld::LineLength` (`UTIL_TraceLine`, `ignore_monsters`, the world and solid brush entities) |
| `server/nav/tf_navmesh_debug.cpp` | `tf_dev_navmesh_show 3` draws spots: cover green cross, sniper blue, ideal sniper cyan, exposed grey |
| `server/nav/tf_navmesh_test.cpp` | `tf_test_navmesh` checks 7 (a map with bomb sites has at least 2 camp nodes within 1 024 u of path of every site) and 8 (spots in the `TFNAV mesh ready` line equal `mesh.spots.size()`); `tf_dev_navmesh_info` shows the spot of a node |
| `server/nav/tf_nav_world.cpp` | `TFNAV mesh ... spots= spotNodes=` in the log |
| `client/tf_navmesh_selftest.cpp` | the tests of section 3 |
| `TACTICAL_FORCE.md` | the spot rules, the new log fields, the measured cost |

hl: this folder (`implementation-plan.md`, `evidence/`), the gitlink. No FGD, env var, database, `tf_version.h` or bot-code change.

**Branches:** fork `tf/p15cb3-navmesh-tactical-spots` from the latest tag after P15cb.7, hl `features/p15cb3-navmesh-tactical-spots`; PRs merged and tagged as before.

### Spot nodes (decision 1, variant B)
The design (D5) puts the camp / sniper flag on the **area's node**, an area centre up to 384 u from the real spot: a bot ordered to camp walks to the middle of the room and the spot itself is never used. With the room the new limit gives, the compiler instead adds one **spot node** per cover or sniper spot (at most 2 per area, none for `kSpotExposed`) at the spot's floor point, linked both ways to its area node (a walk link; the reach probe decides between a direct link and the existing portal logic). The spot node carries `kNodeCamp` / `kNodeSniper`; the area node does **not** (the camp rules then pick the real place). Spot nodes are leaves, so strongly connected parts are unchanged; they are added after the take-off nodes and portals and only while the budget allows (counted in `spotNodesSkipped`, logged by P15cb.7's limit line). Variant A (the design as written: flags on the area node, no new nodes) stays available behind the same report field if the human prefers it.

Expected node counts with variant B (measured graph at the 4 096 limit + up to 2 spots per area, upper bound): `de_crossfire` 504 + about 580, `as_oilrig` 985 + about 990, `de_dust2_cz` 1 077 + about 1 240, `fy_dust_c11` 1 117 + about 1 050: all under 2 400 of 4 096.

## 3. Tests

| Function | Cases (the design's list, with the new interface) |
|---|---|
| `TestNavMeshSpotsCandidates` | a 384 x 384 area -> 4 corners + 4 midpoints + the centre, each 16 u inside; a 96 x 96 area -> 8, no centre |
| `TestNavMeshSpotsClassify` | a corner (3 adjacent blocked) -> cover; 4 blocked but none adjacent -> not cover; a corner with a 1 500 u view -> cover + sniper; two 1 100 u views -> ideal sniper; one 2 100 u view -> ideal; open floor -> exposed only with a view >= 1 024 u |
| `TestNavMeshSpotsWorld` | box-world room with a pillar (the double implements `LineLength` by a ray vs the solid boxes): the pillar's and the room's corners are cover; none within 64 u of another; at most 2 per area; ranges consistent (the P15cb.1 parser accepts the mesh); a candidate where the standing hull does not fit is dropped; crouch areas use the crouched hull |
| `TestNavMeshSpotsCompile` | variant B: the areas with cover spots give a camp spot node linked both ways, sniper spots a sniper node, the area node unflagged, `spotNodes` counts, a spot node is a leaf (the strongly connected part count is unchanged), the skip counter when the limit is too small, variant A numbers when switched |
| `TestNavMeshGenBudget` (extended) | the Spots phase also gives the identical mesh with one step and with 1 ms steps, progress stays monotonic |
| `TestNavMeshFileRoundTrip` | the spot records of a generated mesh round-trip (already covered with a hand-made mesh) |

Server: `tf_test_navmesh` checks 7 and 8 as above, plus the existing six.

### Existing tests that change
- **`BoxWorld`** (the engine double of `tf_navmesh_selftest.cpp`, a test helper, not a test case) gets the new pure-virtual `LineLength`: its code changes, no expectation does.
- **`TestNavMeshGenBudget`** is extended with spot cases (listed above); its present cases and expected numbers are untouched.
- No other expectation changes: the generator tests that compare whole meshes compare two runs of the same code; the compile-from-generator tests (`GenToGraph`, `CrouchJumpToGraph`, `Crossing`) assert paths, parts and connection kinds, which leaf spot nodes do not alter. I will run the full self-test list before and after and report any difference.

## 4. Cost

Candidates are at most 9 per area, each about 16 line traces (8 x 128 u, 8 x 4 096 u): 150 traces per area, 600 areas = 90 000 line traces, about the cost of the sampling phase (150 000 hull traces take 0.06 s): **target under 30 % of the generation time** (design D4), measured and reported; the first build of a map stays inside the 2 s level start on `fy_dust_c11`, de_dust2_cz-class maps continue in the background as today. Cache: at most 2 spots per area x 17 bytes = 20 KB on a 600-area map (the files are 60 to 125 KB today). Graph memory: about 0.3 MB for the spot nodes.

## 5. Evidence (test build, own dist, `TF_LOADOUT_DIR` scratch)

1. `de_dust2_cz` with the pwf ignored: `TFNAV mesh ready ... spots= spotNodes=` and the time split of the phases (spots under 30 % of the generation); screenshots of `tf_dev_navmesh_show 3` at both bomb sites and on `fy_dust_c11` (checked by eye).
2. MP, 6 to 8 bots in bomb defuse on `de_dust2_cz` (pwf ignored): a `TFBOT` camp / defend log line naming a spot node flagged by the mesh; a bot standing at the spot position (position log), against the fallback behaviour before.
3. `tf_test_navmesh` 8 of 8; the self-tests before and after; R1 (`de_dust2_cz` with its pwf: no spots, `source=waypoints`).
4. Real build: `smoke-map` on `fy_dust_c11` and `de_dust2_cz`, a real MP run with bots; caches rebuilt once (`stale:generator-version` in the test-build log).

## 6. Decisions for the human

1. **Spot nodes (B, proposed) or flags on the area node (A, the design as written).** B needs the P15cb.7 limit and makes bots use the real hiding place; A needs no new nodes but sends a bot to the area centre.
2. **A new `IWorldQuery::LineLength`** (a point trace) in the generator interface, with the double in the self-test file updated; the alternative (hull traces only) is not accurate for 4 096 u views.
3. Approve the **two existing-test touches** above (the `BoxWorld` helper and the extended `TestNavMeshGenBudget`).
4. **Order: P15cb.7 first, then P15cb.3.**
