# P15cb.1: navigation mesh core (data model, cache file, waypoints-win source choice, mesh -> graph compiler): architecture design

## Task

- **Folder:** `plans/2026-12-21_2026-12-25/p15cb1-navmesh-core/`. Feature P15cb (proposed F15cb.1). Sprint design: `../architecture.md`.
- **Depends on:** none open (builds on P14b `game_shared/nav`). **Blocks:** P15cb.2, P15cb.3, P15cb.4.
- **Branches:** fork `tf/p15cb1-navmesh-core` from the latest `tf-base-N` (`tf-base-294` today), tag `tf-base-N+1`; hl `features/p15cb1-navmesh-core`
  (gitlink, this folder, evidence).
- **Status:** **READY.** `../architecture.md` section 0 decided by the human on 2026-12-20 ("Defaults ok"; Q5 and Q7, which shape this task, keep their defaults). No existing test changes.

## Goal

Pure, engine-free code that decides where navigation comes from (waypoints always first), stores a navigation mesh in a safe cache file, and turns a
mesh into the waypoint graph every bot and NPC already uses.

## Database changes

None. Persistent data: the cache file format v1 (`../architecture.md` section 5), defined here, written by P15cb.2.

## API changes

None (no network message, no HTTP). Console: the client self-test command `tf_navmesh_selftest` (test build only).

## Environment variables

None.

## Decisions

| # | Decision |
|---|---|
| D1 | **R1 in one pure function.** `tf_nav_source::Choose` is the only place that picks the source; `tf_nav_world` (P15cb.2) calls it and logs both inputs and the result. Order: `pwf == Valid && !ignorePwf` -> `Waypoints` (cache state ignored, the cache is not even opened: the caller passes `CacheState::NotRead`); else `!meshAllowed` -> `None`; else `cache == Valid` -> `MeshCache`; else `MeshGenerate`. `pwf == Invalid` follows the mesh branch (Q5, decided by the human on 2026-12-20: fall back to the mesh). |
| D2 | **Two-step evaluation keeps the cache unread when waypoints win.** `Choose` is called first with `CacheState::NotRead`; only if it returns a mesh source (`MeshCache` or `MeshGenerate`) does the caller read and validate the cache and call it again. `NeedsCache( pwf, meshAllowed, ignorePwf )` says whether the cache must be read. So a map with a waypoint file never touches its `.tfnav`. |
| D3 | **Cache file v1** as in `../architecture.md` section 5; `Serialize` writes it into a byte vector, `Parse` reads it with byte-wise reads and checks every limit before allocating. `Validate( header, expected key )` returns `Valid`, `Stale` (map name, BSP size, BSP hash, generator version or params hash differ; the reason is returned) or `Corrupt` (magic, file version, sizes, indices, non-finite floats, checksum). |
| D4 | **Key:** FNV-1a 64 (offset basis `0xcbf29ce484222325`, prime `0x100000001b3`) over the BSP bytes; the params hash is FNV-1a 64 over each `Params` float's IEEE-754 bits in field order. Cheap, no library, stable across builds. |
| D5 | **Compiler** (`../architecture.md` section 7 step 6): one node per area, ladder end nodes, links per connection, flag mapping, the 8-link cap (one per 45-degree octant first, then shortest), portal nodes when the optional reach probe rejects a centre-to-centre walk, then coarsening above `kMaxNodes` (merge the smallest area into the neighbour of equal attributes it shares the longest edge with; repeat). Deterministic: same mesh, same graph. The compiled node records keep a back-reference `areaOfNode` (in the `CompileReport`, not in `tf_nav::Node`, which stays unchanged). |
| D6 | **`tf_nav::Graph`, `Node`, `Link`, `kMaxNodes` and the `.pwf` parser are not changed** (Q7, decided by the human on 2026-12-20: keep 1 024). |

## Contract

```cpp
// game_shared/nav/tf_navmesh_types.h
namespace tf_navmesh {
constexpr int kFileVersion = 1;
constexpr int kGeneratorVersion = 1;                 // bump when the generator's output changes (P15cb.2, P15cb.3)
constexpr int kMaxAreas = 65535, kMaxConnections = 1048576, kMaxLadders = 1024, kMaxSpots = 65535;
constexpr uint32_t kMaxFileBytes = 32u * 1024u * 1024u;
enum AreaAttr : uint16_t { kAreaCrouch = 1u << 0, kAreaWater = 1u << 1, kAreaBombSite = 1u << 2, kAreaVipZone = 1u << 3,
                           kAreaRescue = 1u << 4, kAreaSpawnT = 1u << 5, kAreaSpawnCT = 1u << 6 };
enum class ConnKind : uint8_t { Walk = 0, JumpUp = 1, Drop = 2, Ladder = 3 };
enum SpotFlag : uint8_t { kSpotCover = 1u << 0, kSpotSniper = 1u << 1, kSpotIdealSniper = 1u << 2, kSpotExposed = 1u << 3 };
struct Area { tf_nav::Vec3 lo, hi; float z[4]; uint16_t attrs; uint32_t firstConn, connCount, firstSpot, spotCount; };	// z: nw, ne, se, sw
struct Connection { uint32_t from, to; ConnKind kind; float dz; };
struct Ladder { tf_nav::Vec3 bottom, top; uint32_t bottomArea, topArea; };
struct Spot { tf_nav::Vec3 pos; uint8_t flags; uint32_t area; };
struct Params { float sampleStep, stepHeight, jumpUp, maxDrop, minNormalZ, standHeight, crouchHeight, halfWidth; int maxAreaSamples; };
struct GenStats { int samples, areas, connections, jumpUp, drops, ladders, crouch, water, spots, seeds, truncated; float seconds; };
struct Mesh { std::vector<Area> areas; std::vector<Connection> conns; std::vector<Ladder> ladders; std::vector<Spot> spots; GenStats stats; void Clear(); };
tf_nav::Vec3 AreaCentre( const Area &a );            // centre x, y; z = mean of the 4 corners
float AreaFloorZ( const Area &a, float x, float y );  // bilinear over the corners, clamped to the rectangle
}

// game_shared/nav/tf_nav_source.h
namespace tf_nav_source {
enum class PwfState : uint8_t { Valid, Missing, Invalid };
enum class CacheState : uint8_t { NotRead, Valid, Missing, Stale, Corrupt };
enum class Source : uint8_t { Waypoints, MeshCache, MeshGenerate, None };
struct Inputs { PwfState pwf; CacheState cache; bool meshAllowed; bool ignorePwf; };
bool NeedsCache( PwfState pwf, bool meshAllowed, bool ignorePwf );   // D2: false whenever waypoints win or the mesh is off
Source Choose( const Inputs &in );                                    // D1 (R1)
const char *Name( Source s );        // "waypoints", "mesh-cache", "mesh-generate", "none"
const char *PwfName( PwfState s );   // "valid", "missing", "invalid"
const char *CacheName( CacheState s ); // "not-read", "valid", "missing", "stale", "corrupt"
}

// game_shared/nav/tf_navmesh_file.h
namespace tf_navmesh_file {
struct Key { char mapName[32]; int32_t bspSize; uint64_t bspHash; uint64_t paramsHash; };
uint64_t Fnv1a64( const uint8_t *data, size_t size, uint64_t seed = 0xcbf29ce484222325ull );
uint64_t ParamsHash( const tf_navmesh::Params &p );
enum class Check : uint8_t { Valid, Stale, Corrupt };
enum class Why : uint8_t { None, Magic, FileVersion, GeneratorVersion, MapName, BspSize, BspHash, Params, Counts, Truncated, Index, NonFinite, Checksum, TooBig };
void Serialize( const tf_navmesh::Mesh &m, const Key &k, std::vector<uint8_t> &out );
// fills `out` only when the result is Valid; `why` gets the first failed check
Check Parse( const uint8_t *data, size_t size, const Key &expected, tf_navmesh::Mesh &out, Why *why );
const char *WhyName( Why w );      // "magic", "file-version", ..., "too-big"
}

// game_shared/nav/tf_navmesh_compile.h
namespace tf_navmesh_compile {
struct CompileParams { int maxNodes = tf_nav::kMaxNodes; float minRadius = 16.0f, maxRadius = 96.0f; };
struct CompileReport { int nodes, links, portals, droppedLinks, coarsened, ladderNodes, goalNodes, rescueNodes, campNodes, sniperNodes;
                       std::vector<int> areaOfNode; };   // -1 for portal and ladder nodes
// probe may be null (pure tests): no portal insertion. Returns false (graph cleared) for an empty mesh.
bool Compile( const tf_navmesh::Mesh &m, const CompileParams &p, const tf_nav::IReachProbe *probe, tf_nav::Graph &out, CompileReport &rep );
}
```

Flag mapping (pinned by `TestNavMeshCompile`): `kAreaCrouch` -> `kNodeCrouch` (origin = floor + `kCrouchOffset`), else origin = floor +
`kStandOffset`; `kAreaBombSite` or `kAreaVipZone` -> `kNodeGoal`; `kAreaRescue` -> `kNodeRescue`; `kAreaSpawnT` -> `kNodeTerrorist`, `kAreaSpawnCT`
-> `kNodeCounter` only on **spawn** areas (they do not restrict paths, P15o finding 7); a spot with `kSpotCover` -> `kNodeCamp` on the area's node;
`kSpotSniper` / `kSpotIdealSniper` -> `kNodeSniper`; `ConnKind::JumpUp` -> `kLinkJump`; `ConnKind::Drop` -> `kLinkDerivedDrop`; `ConnKind::Ladder`
-> both ladder nodes `kNodeLadder`, linked both ways, each linked both ways to its area node. Link distance = 3D distance between node floors.

## Tests to define (`client/tf_navmesh_selftest.cpp`, command `tf_navmesh_selftest`, test build only; prints `tf_navmesh_selftest: N passed, M failed`)

| Function | Cases |
|---|---|
| `TestNavSourcePriority` | **R1.** A table over every combination of `PwfState` (3) x `CacheState` (5) x `meshAllowed` (2) x `ignorePwf` (2) = 60 rows against the expected `Source`; explicit named rows: valid pwf + valid cache -> `Waypoints` (**"a waypoint file that appears for a map with a cached mesh wins"**); valid pwf + stale / corrupt / missing cache -> `Waypoints`; valid pwf + `ignorePwf` + valid cache -> `MeshCache`; missing pwf + valid cache -> `MeshCache`; missing pwf + stale -> `MeshGenerate`; invalid pwf + missing cache -> `MeshGenerate` (Q5, decided 2026-12-20); mesh not allowed + missing pwf -> `None`; `NeedsCache` false for every valid pwf without `ignorePwf` and for every `meshAllowed == false`; the name functions for every value and out-of-range. |
| `TestNavMeshFileRoundTrip` | a mesh with every attribute, connection kind, a ladder, spots: `Serialize` then `Parse` with the same key gives `Valid` and an equal mesh (field by field); an empty mesh round-trips; the output size equals the header + records + checksum. |
| `TestNavMeshFileRejects` | one case per `Why`: wrong magic, file version 2, generator version + 1, other map name (and the same name in other case is `Valid`), BSP size, BSP hash, params hash (`Stale` for those five, with the right `Why`); counts above each limit, truncation inside the header and inside each record block, an index out of range (connection `to`, ladder area, spot area, area spot range), a NaN and an infinity, one flipped byte (checksum), a file above `kMaxFileBytes` (`Corrupt`); `out` is untouched on every failure. |
| `TestNavMeshKey` | FNV-1a 64 of "" = `0xcbf29ce484222325`, of "a" = `0xaf63dc4c8601ec8c`, of "foobar" = `0x85944171f73967e8`; `ParamsHash` changes when any single field changes and is equal for equal params. |
| `TestNavMeshCompile` | one area -> one node at the centre floor (+36), radius clamp at both ends; a crouch area -> `kNodeCrouch` and +18; walk, jump-up, drop and ladder connections -> the flags above (ladder gives 2 extra nodes); bomb site / VIP zone -> `kNodeGoal`, rescue -> `kNodeRescue`, spawn T / CT flags; cover / sniper spots -> camp / sniper; a node with 12 neighbours keeps 8 (one per occupied octant first) and reports 4 dropped; a fake probe that rejects one centre walk -> one portal node at the shared edge's middle, linked both ways; the same mesh compiled twice gives identical graphs. |
| `TestNavMeshCompileBudget` | a 40 x 40 grid of small areas (1 600) with `maxNodes 1024` -> at most 1 024 nodes, `coarsened > 0`, still one strongly connected component (`Graph::Analyse`), every original area mapped to a node; areas of different attributes are never merged; an empty mesh -> `false`, graph empty. |

Existing tests that must change: **none** (`kMaxNodes` and the `.pwf` limits are unchanged; D6).

## Files to create / change

Fork (`game/primext`):
- create `game_shared/nav/tf_navmesh_types.h`, `game_shared/nav/tf_nav_source.{h,cpp}`, `game_shared/nav/tf_navmesh_file.{h,cpp}`,
  `game_shared/nav/tf_navmesh_compile.{h,cpp}` (compiled into both DLLs by the existing `game_shared/nav` glob);
- create `client/tf_navmesh_selftest.cpp` (body under `#ifdef TF_DEV_TESTS`), register `tf_navmesh_selftest` where `tf_nav_selftest` is registered
  (`client/tf_nav_selftest.cpp:700` pattern; the registering call site in the client init);
- change `TACTICAL_FORCE.md`: new section "Navigation mesh (P15cb)" with R1 to R6, the file format, the compile mapping.

hl: this folder (`description.txt`, `architecture-design.md`, `implementation-plan.md`, `evidence/`), the gitlink bump.

## Evidence

Test build: `tf_navmesh_selftest` output (all passed) and `tf_nav_selftest` unchanged (all passed) in `evidence/selftest.log`. Real build: a smoke run
on `fy_dust_c11` (`scripts\smoke-map.bat`, quiet `engine.log` clean); `tf_navmesh_selftest` answers `Unknown command`. No behaviour changes yet
(nothing calls the new code outside the self-test).

## Done when

Both builds compile clean (x64); `tf_navmesh_selftest` and `tf_nav_selftest` pass; the real-build smoke run is clean; the fork PR is merged and tagged;
the hl PR bumps the gitlink with the evidence.
