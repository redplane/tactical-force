# P15cb.3: navigation mesh tactical spots (hiding and sniper spots -> camp / sniper nodes): architecture design

## Task

- **Folder:** `plans/2026-12-21_2026-12-25/p15cb3-navmesh-tactical-spots/`. Feature P15cb (proposed F15cb.3). Sprint design: `../architecture.md`.
- **Depends on:** **P15cb.2**. Independent of P15cb.4 (either may merge first; they touch different files except `TACTICAL_FORCE.md`).
- **Branches:** fork `tf/p15cb3-navmesh-tactical-spots` from the latest tag after P15cb.2; hl `features/p15cb3-navmesh-tactical-spots`.
- **Status:** **READY after P15cb.2.** No existing test changes.

## Goal

The generated mesh marks hiding spots (cover) and sniper spots, as CSBot's mesh does, so bots on a map with no waypoints camp, defend and snipe
from sensible places instead of the generic fallback.

## Database changes

None. The cache format is unchanged (spots are already in v1); `tf_navmesh::kGeneratorVersion` goes from 1 to 2, so every cache written by
P15cb.2 is `Stale` once and regenerates with spots (R2).

## API changes

None. Test build: `tf_dev_navmesh_show 3` draws the spots (cover green cross, sniper blue, ideal sniper cyan, exposed grey).

## Environment variables

None.

## Decisions

| # | Decision |
|---|---|
| D1 | **Candidates:** for each area, the 4 corners and the 4 edge midpoints, pulled 16 u inward (the hull half width), plus the area centre when its smaller side is >= 192 u. A candidate must have the standing hull fit (crouch areas: crouched hull). |
| D2 | **Cover** (`kSpotCover`): from the candidate's eye (floor + 64, crouch area + 28), 8 horizontal traces (every 45 degrees) of 128 u; the spot is cover when >= 4 are blocked within 128 u and at least 2 blocked directions are adjacent (a corner or a wall with a side). Keep at most 2 cover spots per area (the most blocked first), and none within 64 u of another. |
| D3 | **Sniper** (`kSpotSniper`): a cover spot with at least one open direction whose trace (8 directions, 4 096 u) runs >= 1 024 u; `kSpotIdealSniper` when >= 2 such directions or one >= 2 048 u. `kSpotExposed`: a candidate with <= 1 blocked direction and a long view (kept only for display). |
| D4 | **Budget:** the `Spots` phase runs in the same resumable job (P15cb.2 D2), one candidate per unit; about 16 traces per candidate. Target: under 30 % of the generation time of P15cb.2 on `de_dust2_cz` (measured, reported). |
| D5 | **Compile** (P15cb.1 mapping, already defined): a cover spot -> `kNodeCamp` on its area's node; sniper -> `kNodeSniper`. Because one node stands for one area, the node of an area with a camp spot becomes a camp node; the bot walks to the node (the area's centre), not to the exact spot. Moving the node to the spot is **out of scope** (it would change the area's centre for routing); `CompileReport` already counts camp and sniper nodes. |
| D6 | **No new bot code:** `tf_bot_map::CampAround` and `tf_bot::CampCandidates` already prefer camp / sniper nodes and fall back to "nodes 256 to 1 024 u with a clear line". |

## Contract

```cpp
// game_shared/nav/tf_navmesh_spots.h
namespace tf_navmesh_spots {
struct SpotParams { float coverReach = 128.0f, sniperMin = 1024.0f, idealMin = 2048.0f, viewMax = 4096.0f, minSpacing = 64.0f;
                    float eyeStand = 64.0f, eyeCrouch = 28.0f; int maxCoverPerArea = 2; };
int Candidates( const tf_navmesh::Area &a, tf_nav::Vec3 *out, int max );        // D1 (before the hull-fit test)
uint8_t Classify( const float blockedAt[8], const float viewLen[8], const SpotParams &p );   // D2, D3: flags from the 8 trace results
// the per-area step the Job calls in its Spots phase: traces through the world, appends to mesh.spots and sets the area's spot range
int SpotsForArea( tf_navmesh::Mesh &m, int area, const tf_navmesh_gen::IWorldQuery &w, const SpotParams &p );
}
```

`tf_navmesh_gen::Phase::Spots` (already in the enum, P15cb.2) runs between `Zones` and `Done`.

## Tests to define (`client/tf_navmesh_selftest.cpp`)

| Function | Cases |
|---|---|
| `TestNavMeshSpotsCandidates` | a 384 x 384 area -> 4 corners + 4 midpoints + centre, each 16 u inside; a 96 x 96 area -> 8, no centre. |
| `TestNavMeshSpotsClassify` | a corner (3 adjacent blocked) -> cover; 4 blocked but none adjacent (two opposite pairs) -> not cover; a corner with one 1 500 u view -> cover + sniper; two 1 100 u views -> ideal sniper; one 2 100 u view -> ideal; an open floor -> exposed only when a view >= 1 024 u. |
| `TestNavMeshSpotsWorld` | a box world room with a pillar: the pillar's corners and the room's corners are cover; no two spots closer than 64 u; at most 2 per area; the spot ranges of every area are consistent (the P15cb.1 parser accepts the mesh). |
| `TestNavMeshSpotsCompile` | the mesh of `TestNavMeshSpotsWorld` compiled: the areas with cover spots give `kNodeCamp` nodes, the sniper ones `kNodeSniper`; `CompileReport` counts match. |
| `TestNavMeshGenBudget` (extended) | the Spots phase also gives identical results with one step and with 1 ms steps. |

`tf_test_navmesh` (server) gains: (7) a map with bomb sites has at least 2 camp nodes within 1 024 u path of every site; (8) spots counted in the
`TFNAV mesh ready` line equal `mesh.spots.size()`.

Existing tests that must change: **none** (the P15cb.1 compile tests already cover the spot mapping with hand-built meshes).

## Files to create / change

Fork: create `game_shared/nav/tf_navmesh_spots.{h,cpp}`; change `game_shared/nav/tf_navmesh_gen.cpp` (Spots phase), `game_shared/nav/tf_navmesh_types.h`
(`kGeneratorVersion 2`), `server/nav/tf_navmesh_debug.cpp` (show 3), `server/nav/tf_navmesh_test.cpp` (checks 7, 8), `client/tf_navmesh_selftest.cpp`,
`TACTICAL_FORCE.md`. hl: this folder.

## Evidence (test build, own dist, `TF_LOADOUT_DIR` set)

`de_dust2_cz` with `tf_dev_navmesh_ignore_pwf 1`: `TFNAV mesh ready ... spots=<n>` and the time split; screenshots of `tf_dev_navmesh_show 3` at both
bomb sites; MP with 6 bots in bomb defuse: a `TFBOT` camp / defend log line naming a node flagged camp by the mesh (`tf_dev_navmesh_info node <n>`
shows its spot). `fy_dust_c11` the same screenshots. Real-build smoke run clean.

## Done when

Both builds compile clean; all self-tests and `tf_test_navmesh` pass; the evidence is recorded with the measured time; PRs merged, tagged, gitlink
bumped.
