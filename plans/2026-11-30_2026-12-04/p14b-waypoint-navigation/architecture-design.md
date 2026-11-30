# P14b — common waypoint navigation (SyPB waypoints, abilities, A*, path follower): architecture design

- **Task:** P14b (`plans/2026-11-30_2026-12-04/p14b-waypoint-navigation/`). Given directly by the human (relayed by the coordinator,
  2026-12-01). No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F14.2).
- **Depends on:** P14a (map and `maps/de_dust2_cz.pwf` for the smoke runs only). Fork branch `tf/p14b-waypoint-navigation` from
  the latest `tf-base-N` (today `tf-base-71`), tag `tf-base-N+1` (likely `tf-base-72`); hl branch `features/p14b-waypoint-navigation`
  (gitlink, evidence). P14c and P14d build on it.
- **Status:** **APPROVED 2026-12-01, READY for the developer** (after P14a, which provides the smoke-run data). Every question is
  decided: Q1 (port SyPB code), Q6, Q9 by the human; Q2 **changed** by the human (`maps/<map>.pwf`); Q3, Q4, Q5, Q7, Q8 approved at
  their defaults. No existing test changes.
- **Amended 2026-12-01 for the test-build rule (P14e)**: see the Amendment section; the fork tags shift by one; the amendment
  was **approved by the human on 2026-12-01** (with P14e).
- **Author:** architect agent, 2026-12-01. No production code. Sources (read only): SyPB `4c364fb` (`Project SyPB/version.h`,
  `SyPB_BOT/include/core.h`, `SyPB_BOT/source/waypoint.cpp`, `navigate.cpp`, `SwNPC/source/waypoint.cpp`), the fork at `tf-base-71`
  (`server/basemonster.h`, `server/monsters.cpp`, `server/cbase.h`, `server/tf_occlusion.*`, `game_shared/weapons/*`).

## 0. Questions (all decided by the human on 2026-12-01; a row without a DECIDED / APPROVED / CHANGED note was approved at its default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | Port SyPB's C++ or write our own navigation that reads SyPB's waypoint format? SyPB is GPL-3.0 (the TF files are GPLv3+ too, so a port is allowed with attribution), but its code is a Metamod fake-client bot: navigation, combat, chat and CS rules are mixed in one `Bot` class with global arrays. | **DECIDED (human, 2026-12-01): porting SyPB code is acceptable** (personal, non-commercial project). **Port where it helps, into the shared engine-free module** that NPC and bot both use; the ported code is rewritten to drop SyPB's globals (`g_waypoint`, `g_numWaypoints`, `g_pGlobals`), Metamod / engine calls and CS rules. **Ported** (SyPB `4c364fb`): the file layout and load checks (`core.h` `WaypointHeader` / `Path`, `waypoint.cpp` `Waypoint::Load`) -> `tf_nav_pwf` (byte-wise reads instead of struct reads); the A* search and its binary-heap `PriorityQueue` (`navigate.cpp:648`, `Bot::FindPath :886`) with the distance cost (`GF_Cost` family without the team-danger term) -> `tf_nav_search`; nearest-waypoint search (`Waypoint::FindNearest`, `waypoint.cpp:174`) -> `Graph::NearestCandidates`; the reach / advance logic and wayzone offset (`Bot::DoWaypointNav :425`, `SetWaypointOrigin :1215`, `HeadTowardWaypoint :1647`) and the stuck detection (`CheckTerrain :2302`) -> `tf_nav::PathFollower`; the deadly-drop test (`IsDeadlyDrop :2077`) and node reachability (`Waypoint::IsNodeReachable`, `waypoint.cpp:1491`) -> the server adapter (`tf_nav_world::HullProbe`, needs traces). **Not ported:** the experience / danger tables (`Experience.cpp`), combat, chat, CS round logic, the SwNPC Floyd-Warshall matrices (4 MB per matrix; A* is enough for 1 024 nodes), the waypoint editor (Q3). Every ported file keeps a GPL-3.0 header line "Portions ported from SyPB (CCNHsK-Dev), GPL-3.0, <file>"; the fork commits carry a `Ported-from: CCNHsK-Dev/SyPB@4c364fb <file>` trailer; `content/tactical-force/licenses/NOTICE.txt` credits SyPB and its YaPB / POD-bot lineage (GPL-3.0 text is already shipped). |
| Q2 | Where is the waypoint file read from? | **CHANGED (human, 2026-12-01): `maps/<map>.pwf`, in the same folder as the map** (e.g. `maps/de_dust2_cz.pwf`), through the engine file system (game folder, then the `valve` base), so a map and its waypoint travel together. SyPB's own `addons/sypb/wptdefault/` path is not searched; `data/nav/` is not used. |
| Q3 | Waypoint editing and automatic waypoint generation (SyPB has both). | **Not in P14b**: load, query and display only. A later task can add an editor (add / link / flag / save in the same format). |
| Q4 | "Waypoint calculation": what is in scope? | Path search (A*) between waypoints for an ability set, the nearest reachable waypoint to a point, reach tests, coverage per ability set. Not the generation of waypoints (Q3). |
| Q5 | Lift waypoints (`WAYPOINT_LIFT`). | **Never used** by any ability set until lift support exists (de_dust2_cz has none). |
| Q6 | Crouch cost. SwNPC multiplies the cost of a link that touches a crouch waypoint by 50. | **APPROVED (human, 2026-12-01): x 3** for agents that may crouch (a bot prefers a standing route but still takes a short crouch passage). Agents without crouch-move (the Black Ops NPC) never use those waypoints at all, so this value does not affect P14c / P14d. |
| Q7 | Wayzone: SyPB aims at a random point within a waypoint's radius so bots do not walk single file. | **Yes**, for waypoints with radius >= 32: the follower offsets its target by a random point within `0.5 x radius`, kept only if the server's reach probe accepts it. |
| Q8 | The team, camp, sniper and goal flags. | Kept in the graph and in the display; **unused** by P14b (a later bot or NPC goal picker reads them). |
| Q9 | Learned walkability: when an agent cannot walk a link (a ledge, a gap the waypoint author jumped), the link is marked blocked **for that ability set, map-wide**, for how long? | **APPROVED (human, 2026-12-01):** one failure makes that agent avoid the link for **10 s**; after **2 failures** the link is blocked **for that ability set, map-wide, until map change**. `tf_nav_info` lists blocked links. |

## Amendment 2026-12-01: test build vs real game (P14e)

The human added a rule (P14e): test commands exist only in the test build. **Decided by the human (2026-12-01):** a real build ships
**no `tf_nav_*` command or cvar**; the core navigation API and the `TFNAV load` log line are in **all** builds; evidence runs use the
test build; P14b stacks on **P14a + P14e** (fork branch from P14e's tag, likely `tf-base-72`; P14b tags `tf-base-73`). The P14e
mechanism itself (option name, script wiring, defaults) is awaiting the human's approval in `p14e-test-build-flag/`.

| Item | Build |
|---|---|
| `game_shared/nav/*` (parser, graph, rules, A*, follower), `tf_nav_world::LevelInit / LevelShutdown / StartFrame / Loaded / Graph / NearestReachableNode / FindPath / ReportStuck / HullProbe`, the learned walkability, the search budget, the `TFNAV load ...` line | **both** |
| `tf_nav` (on/off), `tf_nav_show`, `tf_nav_show_radius`, `tf_nav_debug` cvars | **test only** (a real build always navigates; `tf_nav_debug` read through `tf_build::DebugLevel`, so the `TFNAV` path / follower lines of levels 1-2 are test-build only) |
| `tf_nav_info`, `tf_nav_reload`, `tf_nav_nearest`, `tf_nav_path`, `tf_nav_stuck` (the developer's stuck-report command) | **test only** (dev tools: `tf_nav_info` is a coverage report, `tf_nav_reload` a waypoint-editing aid) |
| `server/nav/tf_nav_debug.{h,cpp}` (drawing) | **test only** (file body under `#ifdef TF_DEV_TESTS`; the real build calls nothing in it) |
| `client/tf_nav_selftest.cpp`, `tf_nav_selftest` | **test only** |

Evidence (section 7.2) runs on `scriptsuild-game.bat x64 test` with `TF_EXPECT_KIND=test`; before merge, one real-build run on
de_dust2_cz shows the `TFNAV load` line and `tf_nav_info` answering `Unknown command`.

## 1. Goal

A pure, engine-free navigation core (graph, abilities, A* search, path follower) plus a thin server adapter, fed by SyPB waypoint
files, that any agent (the NPC of P14c, a bot later) can use to get a path it is able to walk.

## 2. Findings

### 2.1 SyPB waypoint file format (`.pwf`, version 7)

Little-endian, packed (no padding), as written by `Waypoint::Save` (`waypoint.cpp:1336`) and read by `Waypoint::Load` (`:1250`):

| Offset | Field | Type | Notes |
|---|---|---|---|
| 0 | `header` | `char[8]` | `"PODWAY!\0"` (`FH_WAYPOINT`, `core.h:356`) |
| 8 | `fileVersion` | `int32` | `7` (`FV_WAYPOINT`) |
| 12 | `pointNumber` | `int32` | 1 .. 1024 (`Const_MaxWaypoints`) |
| 16 | `mapName` | `char[32]` | compared case-insensitively with the map; SyPB refuses a mismatch |
| 48 | `author` | `char[32]` | `"official waypoint file"` for the official set |
| 80 | `Path[pointNumber]` | 204 bytes each | below |

`Path` (`core.h:555`), offsets inside the 204-byte record:

| Offset | Field | Type | Use in TF |
|---|---|---|---|
| 0 | `pathNumber` | `int32` | = record index (warn if not) |
| 4 | `flags` | `int32` | node flags (below) |
| 8 | `origin` | `float[3]` | **the player's `pev->origin` (hull centre) when the waypoint was placed** (`Waypoint::Add`): 36 u above the floor standing, 18 u crouched |
| 20 | `radius` | `float` | reach zone / wayzone (0, 16, 32, 48, 96 ... on de_dust2_cz) |
| 24 | `campStartX, campStartY, campEndX, campEndY` | `float[4]` | camp view angles; kept, unused |
| 40 | `index[8]` | `int16[8]` | linked waypoint, -1 = none |
| 56 | `connectionFlags[8]` | `uint16[8]` | link flags (below) |
| 72 | `connectionVelocity[8]` | `float[3][8]` | jump velocity of a jump link |
| 168 | `distances[8]` | `int32[8]` | link length (units) |
| 200 | `vis.stand, vis.crouch` | `uint16, uint16` | visibility bits; ignored |

Node flags (`version.h:49`): `LIFT 1<<1, CROUCH 1<<2, CROSSING 1<<3, GOAL 1<<4, LADDER 1<<5, RESCUE 1<<6, CAMP 1<<7,
NOHOSTAGE 1<<8, DJUMP 1<<9, ZMHMCAMP 1<<10, SNIPER 1<<28, TERRORIST 1<<29, COUNTER 1<<30`. Link flags: `JUMP 1<<0, DOUBLE 1<<1`.
Links are directed (a two-way link is stored on both ends).

### 2.2 How SyPB navigates (the parts listed in Q1 are ported)

- Path search: A* with a binary heap over at most 1024 nodes (`Bot::FindPath`, `navigate.cpp:886`), cost by distance plus team
  danger; SwNPC precomputes Floyd-Warshall matrices (`SwNPC/source/waypoint.cpp`, 1024 x 1024 ints, 4 MB per matrix) with crouch
  links x 50.
- Following: the bot heads to the current waypoint origin (plus a random wayzone offset), advances when within the radius, jumps
  on jump links with the stored velocity, checks for deadly drops and stuck states and re-plans.

### 2.3 What the fork's monster code allows (for P14c's adapter)

- `CBaseMonster` keeps a route window `m_Route[ROUTE_SIZE]` (`ROUTE_SIZE 8`, `cbase.h:1007`) with `bits_MF_TO_LOCATION` /
  `bits_MF_IS_GOAL` (`schedule.h:238`). `BuildRoute` (`monsters.cpp:1502`) and `FRefreshRoute` (`:633`) are **not virtual** and use
  the HL node graph (`WorldGraph`), which is empty on CS maps (no `info_node`). `Move` / `MoveExecute` / `CheckLocalMove` are virtual.
- Monster locomotion (`WALK_MOVE`, `MOVETYPE_STEP`) climbs steps up to 18 u and **refuses to walk off a ledge** higher than a step.
  A foot-only NPC therefore cannot follow a SyPB link that the author made by jumping or dropping; the follower and the learned
  walkability (Q9) handle that.

### 2.4 de_dust2_cz numbers (P14a)

477 waypoints, 2 709 links, 23 jump links, 35 crouch waypoints, no ladder, no lift, no water. Foot-only (walk + run) usable set: 442
nodes, largest strongly connected component 419 nodes.

## 3. Database / API / environment

- Database: none. HTTP API: none. **Network: none** (no user message, no `delta.lst` change). Debug drawing uses the existing
  `TE_BEAMPOINTS` temp entity to the host only.
- **Server cvars** (registered in `GameDLLInit` next to `TF_Occlusion_RegisterCvars`; not archived; read each frame, so changes are
  live):

| Name | Purpose | Default | Values |
|---|---|---|---|
| `tf_nav` | navigation on/off (off = agents get "not loaded") | `1` | 0, 1 |
| `tf_nav_show` | draw waypoints and links near the listen-server host | `0` | 0 off, 1 nodes + links, 2 + flags as colours and the blocked links |
| `tf_nav_show_radius` | display radius around the host (u) | `800` | 100 .. 4096 (clamped) |
| `tf_nav_debug` | log level (`TFNAV` lines) | `0` | 0, 1 path results, 2 follower steps |

  Console commands (server): `tf_nav_info`, `tf_nav_nearest`, `tf_nav_path <from> <to> [abilityMask]`, `tf_nav_reload`.
  Client command: `tf_nav_selftest` (pure tests, `N passed, M failed`).

## 4. Design

### 4.1 Module map

| Layer | Files | Engine calls | Owner of |
|---|---|---|---|
| Pure core | `game_shared/nav/tf_nav_types.h` | none | `Vec3`, abilities, node / link flags, move styles, constants |
| | `game_shared/nav/tf_nav_pwf.{h,cpp}` | none | parse a `.pwf` byte buffer into a `Graph` (byte-wise little-endian reads, no struct casts) |
| | `game_shared/nav/tf_nav_graph.{h,cpp}` | none | nodes, links, ability rules, nearest candidates, coverage (Tarjan SCC) |
| | `game_shared/nav/tf_nav_search.{h,cpp}` | none | A* with an ability mask and an edge filter, bounded expansions |
| | `game_shared/nav/tf_nav_follow.{h,cpp}` | none | `PathFollower`: current target, reach, wayzone, stuck detection, move style |
| Server adapter | `server/nav/tf_nav_world.{h,cpp}` | yes | the map's graph, load / derived data, nearest reachable node, learned walkability, per-frame search budget, cvars, commands |
| | `server/nav/tf_nav_debug.{h,cpp}` | yes | `tf_nav_show` drawing, path drawing |
| Self-test | `client/tf_nav_selftest.cpp` | console only | the pure checks (section 7) |

Both DLLs compile `game_shared/nav/*.cpp` (a `file(GLOB NAV_SHARED_SOURCES ...)` line in `server/CMakeLists.txt` and
`client/CMakeLists.txt`, like `game_shared/weapons`); the server also globs `server/nav/*.cpp`.

### 4.2 Abilities (shared by every agent)

`tf_nav::Ability` bits: `kAbilityWalk 1<<0`, `kAbilityRun 1<<1`, `kAbilityCrouchMove 1<<2`, `kAbilityJump 1<<3`, `kAbilitySwim 1<<4`,
`kAbilityLadder 1<<5`, `kAbilityDrop 1<<6` (walk off a ledge higher than a step). Masks: `kAbilityFootOnly = Walk | Run` (the Black
Ops NPC, P14c), `kAbilityPlayerLike` = all seven (a future bot). Rules (pure, `Graph::NodeAllowed` / `Graph::LinkAllowed`):

| Element | Needs |
|---|---|
| any node | `Walk` or `Run` (an agent that cannot move gets no path) |
| node with `CROUCH` | `CrouchMove` |
| node with `LADDER` | `Ladder` |
| node with `LIFT` | never (Q5) |
| node with derived `InWater` (server, 4.6) | `Swim` |
| link with `JUMP` or `DOUBLE` | `Jump` |
| link whose target floor is lower than its source floor by more than 18 u (derived `DropLink`) | `Drop` |
| self-link, link to an index >= count, duplicate link | ignored at load (counted in the load report) |

The search consults the rules and an optional `IEdgeFilter` (learned walkability and the agent's own short blacklist, 4.6).

### 4.3 Search

A* from a start node to a goal node: cost = link distance (the file's `distances`, or the 3D distance when it is <= 0) x 3 when
either end is a crouch node (Q6); heuristic = 3D distance to the goal (admissible). Binary heap; at most `kMaxNodes` expansions; no
allocation per call (state arrays sized to the graph, owned by a `SearchScratch` the caller keeps). Results: `Found`, `NoPath`,
`BadStart`, `BadGoal`, `Disabled`. A full search on 1 024 nodes is well under 0.1 ms; the server still caps searches at
`kSearchesPerFrame = 8` and returns `Busy` above it (the agent retries at its next think).

### 4.4 Path follower (`tf_nav::PathFollower`, pure)

Input each update: the agent's feet position, velocity, on-ground flag, time; the graph; a reach probe interface (the server answers
"can this hull go straight from A to B"). Output `Steer`:

- `target` — where to head now: the current node's floor point (+ wayzone offset, Q7);
- `style` — `Walk`, `Run`, `Crouch`, `Jump` (with the link's velocity), `Ladder`, `Swim`, `Drop` for the current link (an agent never
  receives a style it lacks, by construction of the path);
- `status` — `Idle`, `Moving`, `Arrived`, `Stuck`, `Failed`;
- `blockedFrom` / `blockedTo` when `Stuck`.

Rules: a node is reached when the 2D distance to its floor point is <= max(radius x 0.5, 24) and the height difference <= 40; the
follower then advances and, if the node after next is directly reachable (probe), skips the next one (corner cutting, at most one per
update). Stuck = less than 8 u travelled in 1.0 s while `Moving`; the follower reports `Stuck` once with the link, the agent's adapter
reports it to the world (Q9) and asks for a new path from where it stands. Three consecutive failed re-plans give `Failed`.
`RemainingWindow( int *nodes, int max )` returns the next nodes for adapters that keep their own short route (the monster's 8 slots).

### 4.5 Coordinates

Waypoint origins are player hull centres (2.1). At load the server traces down from each origin (up to 96 u) with a point trace and
stores the **floor point**; a waypoint whose trace hits nothing keeps `origin - 36` (standing) or `origin - 18` (crouch) and is
counted as `noFloor` in the load report. Agents with origin at their feet (monsters) use floor points; a bot (player hull centre)
adds its own offset in its adapter.

### 4.6 Server adapter (`tf_nav_world`)

- **Load** at `ServerActivate` (after entities spawned) and on `tf_nav_reload`: read `maps/<map>.pwf` (next to the map, Q2) with
  `fs::LoadFileToBuffer` (`game_shared/filesystem_utils`), `tf_nav_pwf::Parse`, then derive per node: floor point, `InWater`
  (`POINT_CONTENTS` of the floor point + 8 and of the origin is `CONTENTS_WATER`/`SLIME`/`LAVA`), and per link `DropLink`. One log
  line: `TFNAV load map=de_dust2_cz nodes=477 links=2709 jump=23 crouch=35 ladder=0 lift=0 water=0 noFloor=N ignored=M author="..."`
  or `TFNAV load map=X result=<LoadError>` / `result=missing`.
- **Nearest reachable node** for an agent: the pure graph returns up to 8 allowed candidates within 512 u sorted by distance; the
  adapter accepts the first one with a clear `TRACE_HULL( human_hull )` from the agent to the node's floor point (+1 u), ignoring the
  agent and monsters.
- **Learned walkability** (Q9): `ReportStuck( mask, from, to )`; per ability mask a small table `from*8+slot -> failures`; at 2
  failures the link is blocked for that mask until map change. The agent also keeps its own 10 s blacklist of 4 links
  (`tf_nav::EdgeBlacklist`, pure). Both are passed to the search through `IEdgeFilter`.
- **Budget:** `FindPath` counts searches per server frame (reset in `StartFrame`).
- **Debug** (`tf_nav_debug`): `tf_nav_show 1` sends the host up to 64 `TE_BEAMPOINTS` per 0.5 s (nodes as short vertical beams, links
  as lines; jump red, crouch yellow, camp blue, normal green, blocked white; one-way links drawn half length). `tf_nav_path` draws the
  last computed path for 10 s. Listen-server host only (the dedicated server prints instead).
- **Map change:** `LevelShutdown` frees the graph and tables; agents hold node indices only (no pointers), and re-plan after
  `Restore` (paths are not saved).

### 4.7 Bot readiness (documented, not built)

A future bot task adds `server/bot/` with a fake client (`g_engfuncs.pfnCreateFakeClient`, stock FWGS) whose think runs the same
`PathFollower` with `kAbilityPlayerLike` and turns `Steer` into a user command (`pfnRunPlayerMove`: forward / side move from the
target direction, `IN_DUCK` for `Crouch`, `IN_JUMP` for `Jump`, ladder by looking up / down). Nothing in P14b depends on the monster
code, so the bot reuses the core untouched.

### 4.8 Extensibility

Agents differ only by their ability mask and their adapter; the rules are one table (`Graph::NodeAllowed` / `LinkAllowed`). A second
waypoint format (e.g. YaPB `.graph`) would be a second parser that fills the same `Graph`.

## 5. Contract (signatures only)

```cpp
// game_shared/nav/tf_nav_types.h
namespace tf_nav {
struct Vec3 { float x, y, z; };
using AbilityMask = uint32_t;
enum Ability : uint32_t { kAbilityWalk = 1u << 0, kAbilityRun = 1u << 1, kAbilityCrouchMove = 1u << 2, kAbilityJump = 1u << 3,
                          kAbilitySwim = 1u << 4, kAbilityLadder = 1u << 5, kAbilityDrop = 1u << 6 };
constexpr AbilityMask kAbilityFootOnly = kAbilityWalk | kAbilityRun;
constexpr AbilityMask kAbilityPlayerLike = 0x7Fu;
const char *AbilityName( Ability a );                 // "walk", "run", "crouch", "jump", "swim", "ladder", "drop"; "" otherwise
int FormatAbilities( AbilityMask m, char *out, int size );   // "walk|run"
enum NodeFlag : uint32_t { kNodeLift = 1u << 1, kNodeCrouch = 1u << 2, kNodeCrossing = 1u << 3, kNodeGoal = 1u << 4,
                           kNodeLadder = 1u << 5, kNodeRescue = 1u << 6, kNodeCamp = 1u << 7, kNodeNoHostage = 1u << 8,
                           kNodeDoubleJump = 1u << 9, kNodeZmHmCamp = 1u << 10, kNodeSniper = 1u << 28,
                           kNodeTerrorist = 1u << 29, kNodeCounter = 1u << 30 };
enum LinkFlag : uint16_t { kLinkJump = 1u << 0, kLinkDouble = 1u << 1 };
enum DerivedFlag : uint8_t { kDerivedInWater = 1u << 0, kDerivedNoFloor = 1u << 1 };
enum LinkDerived : uint8_t { kLinkDerivedDrop = 1u << 0 };
enum class MoveStyle : uint8_t { Walk, Run, Crouch, Jump, Ladder, Swim, Drop };
constexpr int kMaxNodes = 1024, kMaxLinks = 8;
constexpr float kStepHeight = 18.0f, kStandOffset = 36.0f, kCrouchOffset = 18.0f;
}

// game_shared/nav/tf_nav_graph.h
namespace tf_nav {
struct Link { int16_t to; uint16_t flags; uint8_t derived; float distance; Vec3 jumpVelocity; };
struct Node { Vec3 origin; Vec3 floor; uint32_t flags; float radius; uint8_t derived; uint8_t linkCount; Link links[kMaxLinks]; };
struct LoadReport { int nodes, links, jump, crouch, ladder, lift, water, noFloor, ignoredLinks, badPathNumber; };
class Graph {
public:
	void Clear( void );
	int Count( void ) const;
	bool Valid( int node ) const;
	const Node &At( int node ) const;
	Node &Mutable( int node );                                  // adapter only: floor, derived flags
	bool NodeAllowed( int node, AbilityMask m ) const;
	bool LinkAllowed( int from, int slot, AbilityMask m ) const;
	int NearestCandidates( const Vec3 &p, AbilityMask m, float maxDist, int *out, int maxOut ) const;  // sorted by distance
	struct Coverage { int allowedNodes; int components; int largest; };
	Coverage Analyse( AbilityMask m ) const;                    // strongly connected components of the allowed subgraph
	LoadReport Report( void ) const;
};
MoveStyle StyleFor( const Graph &g, int from, int slot, AbilityMask m );   // Run if allowed else Walk; Crouch/Jump/Ladder/Swim/Drop by flags
// a random allowed node in the same strongly connected component as `from` (so a path exists both ways), at least minDist away;
// roll in [0,1) picks among the candidates in index order; -1 if none. Used by NPC patrol (P14c) and later bot roaming.
int PickRandomNode( const Graph &g, int from, AbilityMask m, float minDist, float roll );
}

// game_shared/nav/tf_nav_pwf.h
namespace tf_nav_pwf {
constexpr int kVersion = 7, kHeaderSize = 80, kRecordSize = 204;
enum class LoadError { None, TooShort, BadMagic, BadVersion, BadCount, SizeMismatch, MapNameMismatch };
const char *LoadErrorName( LoadError e );
struct Header { int version; int count; char mapName[33]; char author[33]; };
LoadError Parse( const uint8_t *data, size_t size, const char *expectedMap, tf_nav::Graph &out, Header *header = nullptr );
}

// game_shared/nav/tf_nav_search.h
namespace tf_nav {
class IEdgeFilter { public: virtual ~IEdgeFilter() {} virtual bool Allowed( int from, int slot ) const = 0; };
enum class SearchResult { Found, NoPath, BadStart, BadGoal, Disabled, Busy };
const char *SearchResultName( SearchResult r );
struct Path { int nodes[kMaxNodes]; int count; float cost; };
struct SearchScratch;                                            // opaque, sized to kMaxNodes; one per caller (no heap churn)
SearchScratch *CreateScratch( void ); void DestroyScratch( SearchScratch *s );
constexpr float kCrouchCostScale = 3.0f;
SearchResult FindPath( const Graph &g, int start, int goal, AbilityMask m, const IEdgeFilter *filter, SearchScratch &scratch, Path &out );
class EdgeBlacklist { public: void Add( int from, int to, float until ); bool Blocked( int from, int to, float now ) const; void Clear( void ); /* 4 entries */ };
}

// game_shared/nav/tf_nav_follow.h
namespace tf_nav {
class IReachProbe { public: virtual ~IReachProbe() {} virtual bool Direct( const Vec3 &from, const Vec3 &to ) const = 0; };
struct AgentState { Vec3 feet; Vec3 velocity; bool onGround; float now; };
struct FollowParams { float minReach = 24.0f, reachZ = 40.0f, stuckWindow = 1.0f, stuckDistance = 8.0f; int maxReplans = 3; float wayzoneMinRadius = 32.0f; };
struct Steer { enum class Status { Idle, Moving, Arrived, Stuck, Failed } status; Vec3 target; MoveStyle style; Vec3 jumpVelocity; int node; int blockedFrom, blockedTo; };
class PathFollower {
public:
	void Start( const Graph &g, const Path &p, AbilityMask m, const Vec3 &finalGoal, float now, unsigned randomSeed );
	void Clear( void );
	bool Active( void ) const;
	Steer Update( const Graph &g, const AgentState &a, const IReachProbe *probe, const FollowParams &prm = FollowParams() );
	int RemainingWindow( int *nodes, int maxNodes ) const;
	int GoalNode( void ) const;
	void NoteReplan( bool succeeded );                           // counts toward Failed
};
}

// server/nav/tf_nav_world.h
namespace tf_nav_world {
void RegisterCvars( void );                                     // GameDLLInit
void LevelInit( void );                                         // ServerActivate: load + derive, one TFNAV line
void LevelShutdown( void );
void StartFrame( void );                                        // budget reset, debug draw
bool Loaded( void );
const tf_nav::Graph &Graph( void );
int NearestReachableNode( const Vector &feet, tf_nav::AbilityMask m, edict_t *agent );   // -1 if none
tf_nav::SearchResult FindPath( int from, int to, tf_nav::AbilityMask m, const tf_nav::EdgeBlacklist *own, float now, tf_nav::Path &out );
void ReportStuck( tf_nav::AbilityMask m, int from, int to );
const tf_nav::IReachProbe &HullProbe( edict_t *agent );         // TRACE_HULL human hull, step-aware (CheckLocalMove-like, no entity move)
Vector ToVector( const tf_nav::Vec3 &v ); tf_nav::Vec3 FromVector( const Vector &v );
}
```

## 6. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/nav/tf_nav_types.h`, `tf_nav_graph.{h,cpp}`, `tf_nav_pwf.{h,cpp}`, `tf_nav_search.{h,cpp}`, `tf_nav_follow.{h,cpp}` | new, pure |
| `server/nav/tf_nav_world.{h,cpp}`, `server/nav/tf_nav_debug.{h,cpp}` | new |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | glob `game_shared/nav/*.cpp`; server globs `nav/*.cpp`; client adds `tf_nav_selftest.cpp` |
| `server/game.cpp` | `tf_nav_world::RegisterCvars()` |
| `server/client.cpp` | `ServerActivate` -> `LevelInit`, `StartFrame` -> `StartFrame`, level end -> `LevelShutdown` (existing hooks) |
| `client/tf_nav_selftest.cpp` | new |
| `TACTICAL_FORCE.md` | section "Waypoint navigation (P14b)": format, abilities, cvars, commands, log lines |
| hl: `content/tactical-force/licenses/NOTICE.txt` | SyPB credit (ported code: file format, A*, nearest, follower logic; GPL-3.0) |
| hl: `plans/.../p14b-waypoint-navigation/evidence/` | logs, screenshots |

## 7. Tests

### 7.1 Pure self-test `client/tf_nav_selftest.cpp`, command `tf_nav_selftest` (prints `N passed, M failed`)

Synthetic buffers built in the test (no file needed):

- `TestPwfParse`: a valid 3-node file (all fields round-trip: flags, origin, radius, links, link flags, jump velocity, distance);
  each `LoadError` (size < 80, wrong magic, version 6 and 8, count 0 and 1025, size not 80 + n x 204, map name mismatch, map name
  match ignoring case); self-link, out-of-range and duplicate links ignored and counted; `pathNumber` mismatch counted.
- `TestAbilityRules`: every row of the 4.2 table, both outcomes; `FormatAbilities` / `AbilityName`.
- `TestSearch`: straight line; shortest of two routes; crouch route chosen with `CrouchMove` when it is shorter after the x 3 scale,
  avoided without `CrouchMove`; jump link used only with `Jump`; one-way link honoured; `NoPath` across an only-jump gap for
  `kAbilityFootOnly`; `BadStart` / `BadGoal` (invalid, disallowed); start == goal gives a 1-node path; `IEdgeFilter` blocks a link;
  1 024-node grid finds the corner-to-corner path with `count` and `cost` as computed.
- `TestCoverage`: SCC counts on a hand-made graph (two components, a one-way bridge); `PickRandomNode` stays in the start's
  component, honours `minDist`, returns -1 when no candidate, and maps roll 0 and roll just below 1 to the first and last candidate.
- `TestNearest`: sorting, `maxDist`, disallowed nodes skipped.
- `TestFollower`: reach rule (2D and height); advance; corner skip when the fake probe allows, not when it refuses; wayzone offset
  within `0.5 x radius` and only for radius >= 32, rejected offset falls back to the floor point; stuck after 1 s below 8 u, reported
  once with the link; `Failed` after 3 failed re-plans; `Arrived` at the last node; `RemainingWindow`; style per link
  (`Run`, `Crouch`, `Jump` with velocity).
- `TestBlacklist`: expiry, capacity 4 (oldest replaced).
- `TestRealFile` (runs only if `maps/de_dust2_cz.pwf` is present, else prints `skipped`): 477 nodes, 2 709 links, 23 jump,
  35 crouch; foot-only coverage largest component 419.

### 7.2 In-game checks (logged evidence)

1. Single-player `+map de_dust2_cz`: the `TFNAV load` line; `tf_nav_info` prints the coverage for `walk|run` and for all abilities;
   `tf_nav_show 2` screenshots (CT spawn, mid, B tunnels with crouch nodes in yellow); `tf_nav_path 0 <a B-site node> 3` logs a path
   and draws it; the same with mask 127 shows it can use jump links.
2. `+map fy_dust_c11` (no `.pwf`): `TFNAV load ... result=missing`, `tf_nav_info` says "not loaded", no error.
3. A corrupted copy (renamed map name in the header): `result=MapNameMismatch`.
4. Listen server + second client on de_dust2_cz: no `Host_Error`; `tf_nav_show` on the host only.

### 7.3 Existing tests that must change

None.

## 8. Risks

- Waypoints were placed for a player; a monster's step logic differs slightly (no air control, no ledge drop). Learned walkability
  (Q9) absorbs this; P14c logs every `Stuck` for tuning.
- A `.pwf` from another bot (YaPB, POD-bot) can share the magic `PODWAY!` with another version or record size; version and exact
  size checks refuse it (no partial load).

## 9. Done when

`tf_nav_selftest` all pass; clean x64 build; logged runs of 7.2 with screenshots; `TACTICAL_FORCE.md` and NOTICE updated; fork PR
merged and tagged; hl PR (gitlink, evidence) merged.
