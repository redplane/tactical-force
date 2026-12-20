# P15cb.1 navigation mesh core: implementation plan (developer, 2026-12-20)

Status: **PLAN ONLY, waiting for the human's approval. No code written.** Design: `architecture-design.md` (READY) and `../architecture.md` (all 9 questions decided 2026-12-20, "Defaults ok").

## 1. Branches and PRs

- Fork `redplane/PrimeXT`: the latest tag is **`tf-base-296`** (P15ca.20), not 294. Branch `tf/p15cb1-navmesh-core` from `tf-base-296`; PR into `master`, merge (merge commit), tag **`tf-base-297`** (re-check the latest tag just before branching the work and again before the PR; rebase if a newer one exists).
- `hl`: branch `features/p15cb1-navmesh-core` from `main`; one PR (gitlink `game/primext` -> `tf-base-297`, this folder with `evidence/`). Not stacked (no unmerged dependency). Task text: `description.txt` is an architect draft owned by the product owner; I do not edit it.
- Own worktree, own `dist`; never `D:\big-projects\hl\dist\x64`; never kill the human's game. Evidence runs set `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`.

## 2. Changes

### Fork (`game/primext`), new files (all engine-free, "original Tactical Force code" header, no ReGameDLL / Source SDK code)

| File | Content |
|---|---|
| `game_shared/nav/tf_navmesh_types.h` | the contract of the design: constants (`kFileVersion 1`, `kGeneratorVersion 1`, the four count limits, `kMaxFileBytes`), `AreaAttr`, `ConnKind`, `SpotFlag`, `Area`, `Connection`, `Ladder`, `Spot`, `Params`, `GenStats`, `Mesh` (+ `Clear`), `AreaCentre`, `AreaFloorZ` (inline) |
| `game_shared/nav/tf_nav_source.{h,cpp}` | `PwfState`, `CacheState`, `Source`, `Inputs`, `NeedsCache`, `Choose` (R1), `Name`, `PwfName`, `CacheName` (out-of-range -> `"?"`) |
| `game_shared/nav/tf_navmesh_file.{h,cpp}` | `Key`, `Fnv1a64`, `ParamsHash`, `Check`, `Why`, `Serialize`, `Parse`, `WhyName` (byte-wise little-endian read/write, no struct casts) |
| `game_shared/nav/tf_navmesh_compile.{h,cpp}` | `CompileParams`, `CompileReport`, `Compile` (D5) |
| `client/tf_navmesh_selftest.cpp` | the 6 test functions below, body under `#ifdef TF_DEV_TESTS`; `TF_NavMesh_RegisterSelfTest()` registers `tf_navmesh_selftest` |

### Fork, changed

- `client/CMakeLists.txt`: add `"tf_navmesh_selftest.cpp"` after `"tf_nav_selftest.cpp"` (line 62; the client source list is explicit). `game_shared/nav/*.cpp` is already globbed into both DLLs (`client/CMakeLists.txt:203`, `server/CMakeLists.txt:166`): no CMake change for the pure files.
- `client/hud.cpp`: `extern void TF_NavMesh_RegisterSelfTest( void );` next to the P14b one (line 21) and the call after `TF_Nav_RegisterSelfTest();` (line 109), under the same guard as the existing call.
- `TACTICAL_FORCE.md`: new section "Navigation mesh (P15cb)": R1 to R6, file format v1 table, the compile mapping, the self-test command.
- Not changed (D6): `tf_nav_types.h`, `tf_nav_graph.*`, `tf_nav_pwf.*`, `kMaxNodes`. Nothing outside the self-test calls the new code.

### hl

`plans/.../p15cb1-navmesh-core/{implementation-plan.md, evidence/}`, the gitlink bump. FGD, weapon data, import script, `CLAUDE.md` / agent blocks: **not touched** (no weapon, no rule text change; the proposed R1 line in the wiring blocks is applied only on the human's word). Database: none. Environment variables: none. `tf_version.h`: untouched.

## 3. Design points I will settle in code (flagged, within the design)

1. **`Choose` with `CacheState::NotRead` when the mesh branch is reached** returns `MeshGenerate` (it is only the "a mesh is needed" answer of the first step; the caller re-reads the cache and calls again, D2). Tested explicitly. `NeedsCache` = `!( pwf == Valid && !ignorePwf ) && meshAllowed`.
2. **Parse check order** (first failure wins, `why` is that check): size > `kMaxFileBytes` (`TooBig`, Corrupt); size < header + checksum (`Truncated`); `Magic`; `FileVersion` (Corrupt, as the design lists it); count limits (`Counts`); size != expected from counts (`Truncated`); `Checksum`; then the Stale checks `GeneratorVersion`, `MapName` (case-insensitive), `BspSize`, `BspHash`, `Params`; then `Index` (connection from/to, ladder areas, spot area, area connection and spot ranges inside the vectors), `NonFinite` (every float). The checksum comes before the Stale checks so a damaged header can never be reported as merely stale, and a flipped byte anywhere is Corrupt. The Params check compares the file's params hash with `Key::paramsHash` (the `Params` themselves are not stored; the hash is the key, as in the design's section 5).
3. `Area` has no `id` field (the contract struct has none; the index is the id).
4. **Compiler details**: node origin z = `AreaFloorZ` at the centre + 36 (+ 18 crouch); `Node::floor` = the area floor at the centre; radius = clamp( smaller half side, `minRadius`, `maxRadius` ). Links: every connection from area A to B becomes a link between their nodes (a walk pair gives two links); `Link::distance` = 3D distance between the floors; `jumpVelocity` zero. Over 8 links: one per occupied 45-degree octant (the shortest of each), then fill with the shortest remaining; `droppedLinks` counts what was cut. Portals (only when `probe != null`): a Walk connection whose centre-to-centre `probe->Direct` is false gets one portal node at the middle of the shared edge (floor from the two areas), linked both ways to both end nodes in place of the direct link; portals count against `maxNodes`. Coarsening (while nodes > `maxNodes`): merge the smallest area (by node-count order, then area index, so it is deterministic) into the equal-attribute neighbour it shares the longest edge with; connections are re-pointed and de-duplicated; the merged area's node is at the union's centre. If a mesh cannot reach the limit (no equal-attribute neighbour anywhere), `Compile` stops at the smallest reachable count and reports it; `AddNode` never exceeds `kMaxNodes`.
5. `areaOfNode[i]` = the surviving area index (the original index of the merge target); original areas that were merged map through `CompileReport` to their node (a second vector `nodeOfArea`, size = original area count, is added to the report so "every original area mapped to a node" is testable; the design struct gets this one extra field, flagged).

## 4. Test cases (`client/tf_navmesh_selftest.cpp`, `tf_navmesh_selftest`: "N passed, M failed")

Exactly the six functions of the design, each case a `Check( ok, name )` line:

- **`TestNavSourcePriority`** (R1): all 60 combinations (3 x 5 x 2 x 2) against an expected-`Source` function written independently as a literal table; the named rows (valid pwf + valid / stale / corrupt / missing cache -> `Waypoints`, including "a waypoint file that appears for a map with a cached mesh wins"; valid pwf + `ignorePwf` + valid cache -> `MeshCache`; missing pwf + valid -> `MeshCache`; missing + stale / corrupt / missing -> `MeshGenerate`; invalid pwf + missing -> `MeshGenerate`; mesh off + missing pwf -> `None`; mesh off + valid pwf -> `Waypoints`); `NeedsCache` for all 12 pwf x mesh x ignore rows; `NotRead` in the mesh branch -> `MeshGenerate`; `Name`, `PwfName`, `CacheName` for every value and an out-of-range cast.
- **`TestNavMeshFileRoundTrip`**: a mesh with every attribute bit, all four `ConnKind`s, a ladder and spots -> `Serialize`, `Parse` with the same key = `Valid`, `Why::None`, equal field by field; an empty mesh round-trips; `out.size()` = header 84 + records + 8; `Parse` result bitwise-equal after a second `Serialize`.
- **`TestNavMeshFileRejects`**: one case per `Why`, mapped to its `Check` (Stale: generator + 1, other map name, BSP size, BSP hash, params; same name in other case = `Valid`; Corrupt: magic, file version 2, counts above each of the four limits, truncation inside the header and inside each of the four record blocks, connection `to`, ladder area, spot area, area connection range and area spot range out of range, NaN, +infinity, a flipped byte, size above `kMaxFileBytes`, empty input, null pointer with size 0); `out` untouched on every failure (pre-filled sentinel mesh compared after).
- **`TestNavMeshKey`**: FNV-1a 64 of "", "a", "foobar" against the three known values; a seeded chain equals the one-shot hash; `ParamsHash` equal for equal params and different when each of the 9 fields changes alone (9 cases).
- **`TestNavMeshCompile`**: one area -> one node at the centre floor + 36 and the radius clamp at both ends; crouch -> `kNodeCrouch` and + 18; walk, jump-up (`kLinkJump`), drop (`kLinkDerivedDrop`, one way) and ladder (2 extra `kNodeLadder` nodes, linked both ways and to their areas); bomb site and VIP zone -> `kNodeGoal`; rescue -> `kNodeRescue`; spawn T / CT -> `kNodeTerrorist` / `kNodeCounter` only on spawn areas; cover spot -> `kNodeCamp`, sniper and ideal-sniper -> `kNodeSniper`; link distance = 3D floor distance; a node with 12 neighbours keeps 8 (every occupied octant kept) and reports 4 dropped; a fake probe rejecting one centre walk -> exactly one portal node at the edge middle, linked both ways, no direct link; `probe == nullptr` -> no portal; the same mesh twice -> identical graphs (node and link fields compared) and identical reports.
- **`TestNavMeshCompileBudget`**: 40 x 40 grid of small walk-linked areas, `maxNodes 1024` -> <= 1 024 nodes, `coarsened > 0`, `Graph::Analyse( kAbilityPlayerLike )` = one component, every original area mapped to a node; a grid with two attribute classes (crouch stripe) never merges across attributes; a mesh already under the limit -> `coarsened == 0`; an empty mesh -> `false` and the graph empty.

Coverage: every branch of `Choose` / `NeedsCache`, every `Why`, every flag mapping, the cap, portal, coarsen and empty-mesh branches. Not coverable by a test: the null-pointer guard in `Name` helpers beyond the out-of-range cast (covered by it).

## 5. Existing tests touched

None. `tf_nav_selftest` must still pass unchanged (run and logged as evidence).

## 6. Verification and evidence (`evidence/`)

1. `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both clean (no new warnings in the new files).
2. Test build: `tf_navmesh_selftest` (all passed) and `tf_nav_selftest` (unchanged, all passed) -> `evidence/selftest.log` (run through the usual launcher and the client console, agent dist).
3. Real build: `scripts\smoke-map.bat` on `fy_dust_c11` (quiet `engine.log` clean, no `Host_Error`); in the real game `tf_navmesh_selftest` answers `Unknown command`.
4. No gameplay change expected: nothing calls the new code outside the self-test; stated in the PR.

## 7. Questions / blockers

None open. Two small, flagged departures for the human to accept with the plan: the `nodeOfArea` extra field in `CompileReport` (section 3.5) and the `NotRead` -> `MeshGenerate` convention (3.1). Everything else follows the design exactly.

## 8. Implemented (2026-12-20)

- Fork PR redplane/PrimeXT#299 merged, tag **`tf-base-299`** (merge commit `5b34efec`). Branched from `tf-base-298` (a newer tag than the plan's 296 appeared meanwhile; rechecked before the PR: no newer one).
- Done as planned, including both approved departures (`CompileReport::nodeOfArea`, `NotRead` -> `MeshGenerate`). A `Ladder`-kind connection adds no link (ladders come from the ladder records), as documented in `tf_navmesh_compile.h` and `TACTICAL_FORCE.md`.
- Test build (`scripts\build-game.bat x64 test`) and real build (`scripts\build-game.bat x64`) both clean. `tf_navmesh_selftest`: **99 passed, 0 failed**; `tf_nav_selftest`: 145 passed, 0 failed (unchanged) -> `evidence/selftest.log`.
- Real build: the command string is absent from `client_amd64.dll`; smoke run `scripts\smoke-map.bat as_oilrig 45` (quiet `engine.log` OK, no Host_Error) -> `evidence/smoke-real.log`. **Deviation:** `fy_dust_c11` is not imported in the agent dist (the human's hand-edited map is never copied), so the smoke map is `as_oilrig`.
- Runs used `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, the worktree's own dist (mapped with `subst W:` because the vcpkg PhysX build fails on the long worktree path).
