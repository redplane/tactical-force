# P15cb.2: navigation mesh generator and world integration: architecture design

## Task

- **Folder:** `plans/2026-12-21_2026-12-25/p15cb2-navmesh-generator/`. Feature P15cb (proposed F15cb.2). Sprint design: `../architecture.md`.
- **Depends on:** **P15cb.1** (types, source choice, cache file, compiler). **Blocks:** P15cb.3, P15cb.4.
- **Branches:** fork `tf/p15cb2-navmesh-generator` from P15cb.1's tag; hl `features/p15cb2-navmesh-generator`.
- **Status:** **READY after P15cb.1.** `../architecture.md` Q2, Q3, Q4, Q8, Q9 decided by the human on 2026-12-20 ("Defaults ok": defaults kept). No existing test changes.

## Goal

When a map has no usable waypoint file, the server builds (or loads from its cache) a navigation mesh from the map itself, compiles it into the
navigation graph, and NPCs (SP) and bots (MP) can path on it; a map with a waypoint file is unchanged (R1).

## Database changes

None. The cache file `maps/<map>.tfnav` (format v1, P15cb.1) is written to the writable game folder (Q3, decided 2026-12-20).

## API changes

None (no network message). Console, test build only: the cvars and commands of `../architecture.md` section 9 (`tf_dev_navmesh`,
`tf_dev_navmesh_ignore_pwf`, `tf_dev_navmesh_show`, `tf_dev_navmesh_budget_ms`, `tf_dev_navmesh_rebuild`, `tf_dev_navmesh_info`, `tf_test_navmesh`)
plus `tf_dev_navmesh_spoil <bsp-hash|generator|checksum>` (evidence 5).

## Environment variables

None. (Evidence runs set the existing `TF_LOADOUT_DIR`, `TF_EXPECT_KIND`.)

## Decisions

| # | Decision |
|---|---|
| D1 | **Pure generator, engine behind an interface.** `tf_navmesh_gen` (game_shared, both DLLs) works only through `IWorldQuery` (hull trace, point contents, hazard boxes, ladder boxes, zones, seeds) and `IClock`. The server implements both; the self-test implements a box world. So every generation rule is unit-tested without the engine. |
| D2 | **Resumable job.** `Job::Begin( params, world )` then `Job::Step( budgetSeconds )` returns `Running` / `Done` / `Failed`; phases `Seed -> Sample -> Merge -> Connect -> Ladders -> Zones -> Done` (P15cb.3 inserts `Spots` before `Done`). Each phase checks the clock after every unit of work (one sample, one area, one connection) so no frame overruns by more than one unit. Running the same job to the end with one large budget or many small ones gives the **same mesh** (tested). |
| D3 | **Source selection in `tf_nav_world::LevelInit`** (R1): read the `.pwf` as today -> `PwfState`; `NeedsCache`? read and `Parse` the cache with the key (map name, BSP size, FNV-1a 64 of `maps/<map>.bsp` read through `fs::LoadFileToBuffer`, `ParamsHash`) -> `CacheState`; `Choose`; log one `TFNAV source=` line (`../architecture.md` section 10). `Waypoints` = the exact current code path (same `TFNAV load` line). `MeshCache` = compile now, `Loaded()` true. `MeshGenerate` = start the job, run it inside `LevelInit` for up to 2.0 s (Q4, decided 2026-12-20), then from `tf_nav_world::StartFrame` with `tf_dev_navmesh_budget_ms` (real build: the constant 4 ms). When done: `Compile` with `HullProbe` as the reach probe, `Derive()` (existing: floor, water, drop) and `ScanBreakables()` as for a `.pwf`, write the cache, `Loaded()` true, `Generation()` + 1, one `TFNAV mesh ready` line. |
| D4 | **State API.** `tf_nav_world::Source()` (the chosen `tf_nav_source::Source`), `Building()` (true while the job runs), `Generation()` (an int raised every time a graph becomes available: at load for waypoints / cache, at the end of a build, after `tf_nav_reload` / `tf_dev_navmesh_rebuild`). `Loaded()` keeps its meaning ("a graph is ready"), so every existing caller (NPCs, bots) keeps working and sees no graph while building. |
| D5 | **Seeds** (`../architecture.md` section 7 step 2): spawns (`info_player_start`, `info_player_deathmatch`, `info_vip_start`), CSDM spawn-file points when the map has them (P15bk.1, through the existing spawn-file reader), `armoury_entity`; each dropped to the floor with the standing hull (else crouched); a seed in solid or with no floor within 256 u is skipped and counted. No seed -> `Failed`, `TFNAV mesh failed map=<m> reason=no-seed` (agents hold as today). |
| D6 | **Sampling rules** exactly as `../architecture.md` section 7 step 3, with hull 1 (standing, 32 x 32 x 72) and hull 3 (crouched, 32 x 32 x 36) traces that ignore monsters and players (`ignore_monsters`), so bodies and bots do not punch holes in the mesh; brush entities that block players (`func_wall`, `func_breakable` intact, closed doors) are solid in a hull trace and therefore excluded, and the existing breakable scan (P14g) handles them for the graph as today. Doors: the sample uses the door's state at generation (map start: closed); a link through a closed door is absent; P14g-style door handling is out of scope (risk, below). |
| D7 | **Hazards:** a floor point whose `POINT_CONTENTS` is lava or slime, or inside a `trigger_hurt` box whose `dmg > 0`, is not walkable. Water (`CONTENTS_WATER` at floor + 8) is walkable and gives `kAreaWater` (the compiled node is `kDerivedInWater` after `Derive`, needs `kAbilitySwim`). |
| D8 | **Params from the live values** (`ParamsFromMovevars( stepsize, gravity )`): step = `sv_stepsize`; apex = 45 x 800 / gravity; jumpUp = apex - 4; maxDrop = 580^2 / ( 2 x gravity ) - 10; minNormalZ 0.7; sampleStep 24; halfWidth 16; standHeight 72; crouchHeight 36; maxAreaSamples 16. At `sv_gravity 800`: 18 / 41 / 200. Crouch-jump links not generated (Q9, decided 2026-12-20). |
| D9 | **Merge, connect, ladders, zones** as `../architecture.md` section 7 steps 4 and 5. Zones read `func_bomb_target` (brush bounds), `info_bomb_target` (point +- 256 u, same as `tf_bot::SiteBox`), `func_vip_safetyzone` (bounds), `func_hostage_rescue` (bounds) / `info_hostage_rescue` (point +- 128 u), team spawns (`info_player_deathmatch` Rebel, `info_player_start` Special Force: the CS convention the TF team spawns already follow; the developer
confirms it in the spawn code before use): an area overlapping a zone gets the attribute. |
| D10 | **Map change during a build:** `LevelShutdown` destroys the job (no file written). `tf_nav_reload` (test) re-runs the selection. `tf_dev_navmesh_rebuild` (test) ignores the cache, runs the job synchronously with a progress line per phase and rewrites the cache. |
| D11 | **SP and MP** (Q2 decided 2026-12-20, R6): all of the above runs in both rules classes; NPCs use the graph through the existing `NearestReachableNode` / `FindPath` with their own ability masks (a foot-only NPC skips jump and drop links as for a `.pwf`). |
| D12 | **Debug** (test build, `server/nav/tf_navmesh_debug.cpp`, the P14b drawing pattern: `TE_BEAMPOINTS` to the host, at most 64 beams per 0.5 s, within `tf_nav_show_radius`): `tf_dev_navmesh_show 1` area outlines (green walk, yellow crouch, blue water, red bomb site, orange VIP zone, white rescue); 2 adds connections (jump-up red arrow, drop purple, ladder cyan); 3 adds spots (P15cb.3). The compiled graph is still shown by the existing `tf_nav_show`. |

## Contract

```cpp
// game_shared/nav/tf_navmesh_gen.h
namespace tf_navmesh_gen {
enum class Hull : uint8_t { Stand, Crouch };
struct HullTrace { float fraction; tf_nav::Vec3 end; tf_nav::Vec3 normal; bool startSolid, allSolid; };
enum class Contents : uint8_t { Empty, Solid, Water, Slime, Lava };
struct Box { tf_nav::Vec3 mins, maxs; };
enum class ZoneKind : uint8_t { BombSite, VipZone, Rescue, SpawnT, SpawnCT };
struct Zone { Box box; ZoneKind kind; };
class IWorldQuery {
public:
	virtual ~IWorldQuery() {}
	virtual HullTrace Trace( const tf_nav::Vec3 &start, const tf_nav::Vec3 &end, Hull h ) const = 0;   // hull origin = hull centre
	virtual Contents PointContents( const tf_nav::Vec3 &p ) const = 0;
	virtual int Hazards( Box *out, int max ) const = 0;     // damaging trigger_hurt boxes
	virtual int Ladders( Box *out, int max ) const = 0;     // func_ladder boxes
	virtual int Zones( Zone *out, int max ) const = 0;
	virtual int Seeds( tf_nav::Vec3 *out, int max ) const = 0;   // spawn / armoury origins (not yet dropped to the floor)
};
class IClock { public: virtual ~IClock() {} virtual double Seconds( void ) const = 0; };
tf_navmesh::Params ParamsFromMovevars( float stepsize, float gravity );     // D8
enum class Phase : uint8_t { Seed, Sample, Merge, Connect, Ladders, Zones, Spots, Done, Failed };
enum class Status : uint8_t { Running, Done, Failed };
enum class FailWhy : uint8_t { None, NoSeed, Empty };
constexpr int kMaxSamples = 262144;
class Job {
public:
	void Begin( const tf_navmesh::Params &p, const IWorldQuery &w, const IClock &c );
	Status Step( double budgetSeconds );       // D2
	Phase CurrentPhase( void ) const;
	float Progress( void ) const;              // 0..1, for the test-build progress line
	FailWhy Why( void ) const;
	const tf_navmesh::Mesh &Result( void ) const;   // valid after Done
	void Abort( void );
};
const char *PhaseName( Phase p );   // "seed", "sample", ...
}

// server/nav/tf_navmesh_world.h (server adapter)
namespace tf_navmesh_world {
void RegisterCvars( void );                                   // test build only: the tf_dev_navmesh* cvars and commands
tf_nav_source::CacheState ReadCache( const char *map, tf_navmesh::Mesh &out, tf_navmesh_file::Why *why );
bool WriteCache( const char *map, const tf_navmesh::Mesh &m );
bool BspKey( const char *map, const tf_navmesh::Params &p, tf_navmesh_file::Key &out );   // false: the BSP cannot be read (no mesh)
void BeginBuild( const char *map, const char *reason );       // starts the job (D3)
bool StepBuild( double budgetSeconds );                        // true when the build finished this call
void Abort( void );
const tf_navmesh::Mesh &CurrentMesh( void );                    // for the debug draw and P15cb.3
}

// server/nav/tf_nav_world.h (additions; existing functions unchanged)
namespace tf_nav_world {
tf_nav_source::Source Source( void );
bool Building( void );
int Generation( void );
bool LoadFromMesh( const tf_navmesh::Mesh &m );   // compile + Derive + ScanBreakables + Generation()++ ; false for an empty mesh
}
```

## Tests to define

`client/tf_navmesh_selftest.cpp` (test build), on a **box world** test double (`BoxWorld`: axis-aligned solid boxes, contents boxes, hazard / ladder /
zone lists, an exact swept-AABB hull trace; lives in the self-test file):

| Function | Cases |
|---|---|
| `TestNavMeshParams` | gravity 800 -> step 18, jumpUp 41, maxDrop 200; gravity 400 -> jumpUp 86, maxDrop 410; stepsize 16 -> step 16. |
| `TestNavMeshGenFlat` | a 384 x 384 floor in a closed room, one seed -> one area (16 x 16 samples), no connection; a 768 x 384 room -> 2 areas linked both ways by Walk. |
| `TestNavMeshGenStep` | an 18 u step: Walk both ways; a 19 u step with jumpUp 41: JumpUp up, Drop down; a 41 u ledge: JumpUp + Drop; a 42 u ledge: Drop only; a 201 u drop: no link (and the lower floor is reached only if seeded). |
| `TestNavMeshGenCrouch` | a tunnel 40 u high: its areas carry `kAreaCrouch` and link to the standing areas; a 30 u gap: not walkable. |
| `TestNavMeshGenSlope` | a ramp with normal z 0.75: walkable; 0.65: not. |
| `TestNavMeshGenHazard` | a lava contents pit and a hurt box: no sample inside; a water box: `kAreaWater`. |
| `TestNavMeshGenLadder` | a ladder box between a floor and a 200 u platform: one `Ladder` with both areas and a `ConnKind::Ladder` pair. |
| `TestNavMeshGenZones` | a bomb-site box, a VIP zone, a rescue box and two team spawns: exactly the overlapping areas get each attribute. |
| `TestNavMeshGenSeeds` | no seed -> `Failed / NoSeed`; a seed in solid is skipped; a seed 100 u above the floor is dropped onto it; two rooms joined by a door gap 32 u wide (hull fits exactly) are one mesh, 31 u -> two meshes only if both are seeded. |
| `TestNavMeshGenBudget` | the same world built with one 10 s step and with steps of a fake clock that advances 1 ms per unit: identical meshes; `Progress` never decreases; `Abort` mid-phase leaves an empty result; a world larger than `kMaxSamples` -> `truncated > 0` and `Done`. |
| `TestNavMeshGenToGraph` | the box world of `TestNavMeshGenStep` + compile: A* (`tf_nav::FindPath`) with `kAbilityPlayerLike` finds the path up the 41 u ledge; with `kAbilityFootOnly` it finds no path up and does not take the drop (the NPC rule). |

Server, test build: `server/nav/tf_navmesh_test.cpp`, command `tf_test_navmesh` on the live map: (1) the source line agrees with the files present
(R1); (2) every player spawn has a mesh area within 32 u under it; (3) the largest strongly connected part (`kAbilityPlayerLike`) holds >= 90 % of the
spawns; (4) every bomb target / VIP zone of the map has at least one `kNodeGoal` node; (5) the cache read back equals the mesh in memory; (6) the
compile report has `nodes <= 1024`. Prints `TFTEST navmesh <check> pass|fail ...` and `TFTEST navmesh passed N failed M`.

Existing tests that must change: **none**.

## Files to create / change

Fork:
- create `game_shared/nav/tf_navmesh_gen.{h,cpp}`; `server/nav/tf_navmesh_world.{h,cpp}`; `server/nav/tf_navmesh_debug.{h,cpp}` (body
  `#ifdef TF_DEV_TESTS`); `server/nav/tf_navmesh_test.cpp` (body `#ifdef TF_DEV_TESTS`);
- change `server/nav/tf_nav_world.{h,cpp}` (D3, D4: `LevelInit`, `LevelShutdown`, `StartFrame`, `RegisterCvars`, new functions);
  `client/tf_navmesh_selftest.cpp` (the tests above); `server/client.cpp` only if `RegisterCvars` needs a new call (the existing
  `tf_nav_world::RegisterCvars` should call `tf_navmesh_world::RegisterCvars`, so no change there is expected);
- change `TACTICAL_FORCE.md` (generation, cvars, the cost targets measured).

hl: this folder; `.gitignore` gets `*.tfnav` (defensive: a cache must never be committed even if someone runs a map from `content\`).

## Evidence (test build unless said; `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, the agent's own dist)

1. **SP `fy_dust_c11`** (no `.pwf`): `TFNAV source=mesh-generate ... pwf=missing cache=missing`, `TFNAV mesh ready ... seconds=<n>` (n < 2: built
   during load); `tf_test_navmesh` all pass; `tf_dev_npc_spawn` an NPC far from the player: it paths to the player (log + screenshot); screenshots of
   `tf_dev_navmesh_show 2` from 2 spots.
2. **Second load of `fy_dust_c11`:** `source=mesh-cache cache=valid`, load time logged.
3. **MP `de_dust2_cz` with `tf_dev_navmesh_ignore_pwf 1` + `tf_nav_reload`:** generation in the background (`seconds=`), server frame time during the
   build (the `TFNAV mesh` progress lines carry the worst step time), `tf_test_navmesh` all pass, screenshots of both bomb sites with
   `tf_dev_navmesh_show 2`.
4. **R1 case:** the same map with `tf_dev_navmesh_ignore_pwf 0` + `tf_nav_reload`, the cache still on disk: `TFNAV source=waypoints pwf=valid
   cache=not-read`, `TFNAV load ... nodes=477` (the waypoint graph), the `.tfnav` file's timestamp unchanged.
5. **Stale and corrupt cache** (maps are never edited for evidence): the test-build command `tf_dev_navmesh_spoil <bsp-hash|generator|checksum>`
   rewrites the current map's cache with that one field wrong; `tf_nav_reload` then logs `cache=stale:bsp-hash` (or `stale:generator-version`,
   `corrupt:checksum`), `TFNAV mesh start ... reason=stale|corrupt`, and a fresh cache is written.
6. **Real build:** smoke run on `fy_dust_c11` and `de_dust2_cz`: quiet `engine.log` clean; `TFNAV` lines present in the test build only (the real
   game is quiet by P15bz.1).

## Risks

| Risk | Handling |
|---|---|
| Doors closed at map start cut the mesh | rare on fy_ / aim_ maps; doors open for players; if evidence shows a cut map, a follow-up adds door links (trace with the door ignored + P14g-style blocker) |
| Cost above the targets | stop and report with the measured numbers; options: larger sample step, budget, or a blocking load (the alternative to Q4's decided default; it needs the human's word) |
| A torn cache write (crash while saving) | checksum -> `Corrupt` -> regenerate |

## Done when

Both builds compile clean; `tf_navmesh_selftest`, `tf_nav_selftest`, `tf_test_navmesh` pass; evidence 1 to 6 recorded; the cost targets met or
reported; fork PR merged and tagged; hl PR bumps the gitlink.
