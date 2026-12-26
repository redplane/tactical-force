# Sprint 2026-12-21 to 2026-12-25: architecture

## P15cb: a navigation mesh for maps with no waypoints (CSBot-style), bots keep their mission

- **Request (human, relayed by the coordinator 2026-12-20, verbatim intent):** "If a map does not have waypoints (like the current fy_ maps), when the
  server starts, check the map information to create a navigation mesh (like ZBot / CCSBot in CS 1.6 / CZ), so the bot can learn and decide the route
  to go. Support mission maps (de_, as_, ...) and other maps (fy_, aim_, ...). For a mission map, the bot still focuses on its mission. Otherwise, run
  around to kill enemies."
- **Added requirement (human, relayed by the coordinator 2026-12-20):** "always prioritize waypoints. When a map has a SyPB waypoint file, bots use the
  waypoints and the nav mesh is not used for routing. The mesh is only a fallback for maps with no waypoints. [...] when a waypoint file appears for a
  map that already has a cached mesh: the waypoints win." This is rule **R1** below, with a self-test and an evidence case.
- **Feature:** P15cb (proposed F15cb.1 to F15cb.4; the product owner assigns the real IDs). No product-owner pass yet: the human sent the request
  straight to the architect. The four `description.txt` files are **architect drafts** for the product owner to own or replace.
- **Status: APPROVED.** The human answered "Defaults ok" to Q1 to Q9 on 2026-12-20 (relayed by the coordinator); every default in section 0 is
  decided. Nothing is BLOCKED by an existing-test change. P15cb.1 is ready for the developer.
- **Author:** architect agent, 2026-12-20. No production code. Code read at fork `fff8d098` (`tf-base-294`, P15ca.19), hl `main` `b4b675b`.
- **Sprint folder:** today is Sunday 2026-12-20; this is new work for the coming week, so it lives in `plans/2026-12-21_2026-12-25/` (the weekend
  P15ca.19 fix stayed in last week's folder because it belonged to P15ca).

---

## 0. Questions for the human (all decided 2026-12-20: "Defaults ok")

| # | Question | Decision (the default, kept by the human) |
|---|---|---|
| **Q1** | **What does "learn" mean?** In CS 1.6 / CZ, when a map has no `.nav` file the bots say they are "learning the map": that is the mesh **generation** itself. CSBot does not improve its mesh from play. A second reading is runtime learning (danger and encounter statistics from where players die, as SyPB's experience tables do). | **UPDATE 2026-12-22: the human asked for runtime learning ("Do learn during play for me."), P15cb.5 is scheduled and done (see the sprint table).** **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** "Learn" = the generation at map start (P15cb.2). Runtime learning (danger per area from deaths, kept per map) is a **separate later task P15cb.5, proposed and not scheduled**: it is not cheap (a per-area store, a cost term in A*, a save format, tests) and the bots already know every enemy position (P15o Q-B12), so its gain is small. Say "schedule P15cb.5" to add it. |
| **Q2** | **Does single-player use the mesh too?** The navigation layer (`tf_nav_world`) is shared: SP NPCs (Black Ops, zombies) and MP bots both read it. Today an NPC on a map with no `.pwf` does not path at all. | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** **Yes, both** (SP/MP parity rule): the mesh is built in `tf_nav_world`, so SP NPCs on fy_ maps get routes too; the evidence covers an SP NPC (P15cb.2). Bots stay multiplayer only (the recorded exception). Say "MP only" to gate generation on `IsMultiplayer()`. |
| **Q3** | **Where is the mesh cache saved?** | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** `maps/<map>.tfnav` in the **writable** game folder (`dist\x64\tactical-force\maps\` with `run.bat`'s `-rodir`), next to the map like the `.pwf` (P14b Q2), with our own extension so it is never mistaken for a waypoint file or a CZ `.nav`. Never committed, never imported, never shipped. Alternative: `%APPDATA%\TacticalForce\nav\` (per-user, like loadouts). |
| **Q4** | **What do bots do while the mesh is being built?** | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** Generation runs **inside map load for up to 2 s** (enough for small fy_ / aim_ maps: they are ready before anyone spawns) and then **continues in the background at 4 ms per server frame**. Until the mesh is ready, bots and NPCs behave as today with no waypoints (P15o 6.8 hold: they turn, fight what they see, walk straight to a seen enemy); the moment it is ready they start routing, with no restart. One `TFNAV mesh ready` line. Alternative: block the whole load until done (simpler, but a large map's first load could take 10 to 30 s with the loading screen up). |
| **Q5** | **A waypoint file that exists but is broken** (bad header, wrong map name, too many nodes). | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** **Fall back to the mesh** with one `TFNAV load ... result=<error> fallback=mesh` line: a broken waypoint file is not usable waypoints, and bots with a mesh beat bots that hold. Say "broken = none" to keep today's behaviour (no navigation) for that case. |
| **Q6** | **cs_ hostage maps.** The hostage mode does not exist in TF: cs_ maps play team rounds (Elimination, P15az.7). | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** cs_ maps are "kill-enemies" maps (they play Elimination). The generator still marks hostage-rescue zones in the mesh (`kNodeRescue`) so a future hostage mode finds them; no hostage behaviour now. |
| **Q7** | **Node limit.** The navigation graph holds at most 1 024 nodes (`tf_nav::kMaxNodes`, the SyPB limit). A CSBot mesh of de_dust2 has about 1 500 to 2 500 areas. | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** **Keep 1 024**: the compiler merges areas until the graph fits (SyPB's own waypoint files for the same maps use 234 to 1 023 nodes, so 1 024 is enough to route). Raising the limit to 4 096 would change the existing self-test check "P14b Graph: a 1 024-node graph is full" (`client/tf_nav_selftest.cpp:286`), which needs your confirmation; it is not proposed. |
| **Q8** | **A switch for server owners?** | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept.** **No real-game cvar**: the mesh is automatic. The test build has `tf_dev_navmesh 0` (never generate: today's behaviour, the evidence baseline) and `tf_dev_navmesh_ignore_pwf 1` (act as if the map had no waypoint file). |
| **Q9** | **Crouch-jump ledges** (a ledge 42 to 58 u high needs jump + duck in the air; CSBot uses them). The bot actuator presses jump but not duck in the air today. | **DECIDED (human, 2026-12-20, "Defaults ok"): default kept. REVERSED the same day (human, after the P15cb.2 evidence): crouch-jump links are generated in this sprint, task P15cb.6 (`p15cb6-crouch-jump-links/`).** v1 links ledges **up to a standing jump (41 u at `sv_gravity 800`)** only. Crouch-jump links are a follow-up if the evidence shows routes missing because of them. **Why reversed:** P15cb.2 measured `fy_dust_c11` (tiers 48 u apart) at 26 strongly connected parts (largest 405 of 637 nodes), the upper tier reachable only by dropping from it; a quick proxy run (gravity lowered so the jump-up limit was 63 u) gave 4 parts. |

---

## 1. Findings (verified in the code, not assumed)

1. **The bots are not SyPB itself.** They are TF's own fake-client bots (`server/bot/`, P15o), with a brain *ported from* SyPB. They read SyPB's
   **waypoint file format** (`maps/<map>.pwf`, PODWAY! v7, at most 1 024 nodes, 8 links per node) through TF's navigation core
   (`game_shared/nav/`, P14b), which SP NPCs share.
2. **Where waypoints are loaded:** `tf_nav_world::LevelInit` (`server/nav/tf_nav_world.cpp:223`), called from `ServerActivate`
   (`server/client.cpp:866`). It reads `maps/<map>.pwf` through the engine file system; when the file is missing it logs
   `TFNAV load map=<m> result=missing`, when it is broken `result=<error>`; then `Loaded()` is false.
3. **What happens with no waypoints today:** `tf_bot_nav::Available()` is false; `tf_bot_nav::LevelInit` logs `TFBOT nav=none map=<m> (bots hold
   position)`; `CTfBot::RunAlive` runs `RunHold` (turn around, fight what is seen, straight walks only; `server/bot/tf_bot.cpp:194`). Sites, VIP
   zones, cover, grenades, the ammo cover walk, roaming and retreat all check `Available()` and do nothing. SP NPCs get no path.
4. **Waking up is already supported:** `RunAlive` moves a bot from `Roam::Hold` to `Roam::NeedGoal` as soon as `Available()` turns true
   (`tf_bot.cpp:199`). What is missing is invalidating the per-map caches built at level start: `tf_bot_nav` components, `tf_bot_map` sites and
   VIP zone nodes, `tf_bot_cover`.
5. **Every bot module speaks node indices of `tf_nav::Graph`:** roam candidates (`tf_bot_nav::Gather`), sites (`tf_bot_map`, goal / camp / sniper
   flags), VIP zones, cover, grenades, shields. A mesh that is compiled into the same `Graph` needs **no change** in any of them.
6. **Mission goals already survive a graph without goal flags:** a bomb site with no goal node derives its nodes from the bomb target box
   (`tf_bot::SiteSource::Derived`, P15o 6.4); a VIP zone with no goal node uses the nearest node (`tf_bot_map::VipZoneNodes`).
7. **Mode by map prefix exists:** `tf_game_mode::Resolve` (de_ = BombDefuse, as_ = VipAssassination, fy_ / aim_ / cs_ = Elimination, else
   Classic; `tf_mode` overrides). Bot behaviour per mode exists: mission roles in BombDefuse and VipAssassination; in Elimination the news-hunt
   walks to the enemy the bot knows about (P15o Q-B12, P15bc.2 finding 2); in TDM / FFA / Classic the spread roam (`tf_bot::RoamsFreely`).
   So "mission map: mission; other maps: run around and kill" is already the brain's behaviour; what is missing is the **graph** on maps with no
   `.pwf`.
8. **Movement numbers for the generator** (the world scale 1 u = 1 inch does not change them; they are the engine physics the player really has):
   standing hull 32 x 32 x 72 (engine hull 1), crouched 32 x 32 x 36 (hull 3), step `sv_stepsize` 18, jump speed `sqrt( 2 x 800 x 45 )`
   (`game_shared/playermove.cpp:2389`, apex 45 u at `sv_gravity 800`), walkable slope normal z >= 0.7, fall damage above
   `PLAYER_MAX_SAFE_FALL_SPEED` 580 u/s (`server/player.h:32`) = a 210 u fall at `sv_gravity 800`.
9. **Files:** `fs::File( path, "wb" )` (`game_shared/filesystem_utils`) writes through the engine's "GAME" path; with `run.bat`'s
   `-rodir "%HL_ROOT%" -game tactical-force` that is `dist\x64\tactical-force\` (`build-game.bat` copies with `xcopy`, it never deletes it).
10. **Licences:** ReGameDLL_CS's repository is labelled MIT (GitHub API, 2026-12-20), but its `game_shared/bot` / nav files reconstruct Valve's
    CS 1.6 CSBot (Turtle Rock / Valve copyright); a relabel cannot grant Valve's rights. The Source SDK 2013 `nav_generate.cpp` is under the
    Source 1 SDK licence (Source engine products only, not GPL compatible). **Neither may be copied.** Recast / Detour is zlib (compatible).
    SyPB is GPL-3.0 with MIT file notices (P15o Q-B10, already credited).

## 2. Approach

### 2.1 Options

| Option | What | Verdict |
|---|---|---|
| **A. A CSBot-style area mesh as a second navigation system** (areas, portals, its own A*, its own path follower) | the bots route on rectangles like CSBot | **Rejected.** Every bot module (roam, sites, VIP, cover, grenades, shields, retreat, the follower, stuck learning) works on `tf_nav::Graph` node indices; a second system means rewriting or duplicating all of them and testing everything twice. |
| **B. Generate a CSBot-style mesh, compile it into the existing waypoint graph** | sample the walkable floor with the engine's player hull, merge into areas, link them (walk, step, jump-up, drop, crouch, ladder, water), mark mission zones and tactical spots, then compile the mesh into a `tf_nav::Graph` (one node per area, links per connection, flags from attributes) | **Chosen.** The mesh is real (areas, connections, spots, saved in a cache), and every existing bot and NPC behaviour runs on it unchanged. |
| **C. Recast / Detour (zlib) voxel navmesh from the BSP triangles** | read faces from the BSP, voxelise, build polygons | **Rejected as the main path.** The drawn faces miss **clip brushes** (invisible player walls, common on CS maps) and brush entities, so the mesh would cross walls the player cannot; fixing that means tracing every link anyway. It also adds a third-party library for a problem the engine's own hull traces answer exactly. |
| **D. SyPB auto-waypointing** | SyPB records waypoints while a human walks | **Rejected.** It needs a human to walk the map first; the request is automatic generation at server start. |
| **E. Generate a `.pwf` file** | write the generated graph as a SyPB waypoint file | **Rejected.** A generated `.pwf` next to the map would be indistinguishable from a real waypoint file and would break R1 (waypoints win). The cache has its own format and extension. |

### 2.2 How it plugs in

```
ServerActivate -> tf_nav_world::LevelInit
   tf_nav_source::Choose( pwf state, cache state, mesh allowed, ignore-pwf )        (pure, R1)
     Waypoints     -> load maps/<map>.pwf exactly as today (the mesh is never read, never built)
     MeshCache     -> read maps/<map>.tfnav, compile into the Graph       (fast; Loaded() true at once)
     MeshGenerate  -> tf_navmesh_world job: run 2 s now, then 4 ms per StartFrame; when done: compile, save, Loaded() true
     None          -> today's behaviour (only with tf_dev_navmesh 0)
StartFrame -> tf_navmesh_world::Step (while building)
tf_bot_manager::StartFrame -> sees tf_nav_world::Generation() change -> re-inits tf_bot_nav, tf_bot_map, tf_bot_cover
   -> bots in Hold pick a goal (existing code); NPCs path at their next think (existing code)
```

Nothing above the `Graph` changes: bots, NPCs, sites, VIP zones and goals read the same API.

## 3. Rules

| # | Rule |
|---|---|
| **R1** | **Waypoints always win.** At every navigation load (map start; `tf_nav_reload` in the test build) the source is chosen in this order: a valid `maps/<map>.pwf` -> waypoints, and the mesh is **neither read, generated nor used**, even when a valid cache exists; else a valid cache -> the mesh; else generate. A cache for a map that now has a waypoint file is **left on disk untouched** (not deleted, not refreshed) and logged as ignored: if the waypoint file is removed later, the cache is used again (if the BSP did not change). A waypoint file that appears while a map is running takes effect at the next map load. The choice is one pure function (`tf_nav_source::Choose`) pinned by `TestNavSourcePriority`. |
| R2 | **The cache never outlives its map.** A cache is used only when its map name, BSP size, BSP hash, generator version and movement parameters all match; anything else (an edited map such as the user-modified `fy_dust_c11`, a new generator, another `sv_gravity`) regenerates and overwrites it. |
| R3 | **Same physics as a player.** Every walkability decision uses the engine's player hulls and the live movement values (finding 8); no CS number, no `tf_speed` horizontal speed (speeds do not change what is reachable). |
| R4 | **The graph fits the core.** The compiled graph obeys the waypoint limits (1 024 nodes, 8 links per node); the compiler merges areas to fit (Q7, decided 2026-12-20). |
| R5 | **Debug only in the test build.** Mesh drawing, `tf_dev_navmesh*` cvars and commands, the server test command and the self-test are `#ifdef TF_DEV_TESTS`. The `TFNAV ...` load / mesh lines are in both builds (as the existing `TFNAV load` line). |
| R6 | **SP and MP the same** (Q2, decided 2026-12-20): generation lives in the shared navigation layer; bots remain MP only (recorded exception). |

## 4. Entity model (the mesh; no database)

Database: none. Persistent data: the cache file (section 5). Engine-free types in `game_shared/nav/tf_navmesh_types.h`:

| Type | Fields | Notes |
|---|---|---|
| `Area` | `uint32 id`; `Vec3 lo` (min x, min y), `Vec3 hi` (max x, max y); `float z[4]` (corner floor heights, nw ne se sw); `uint16 attrs`; `uint32 firstConn, connCount`; `uint32 firstSpot, spotCount` | axis-aligned rectangle of floor; `attrs`: `kAreaCrouch`, `kAreaWater`, `kAreaBombSite`, `kAreaVipZone`, `kAreaRescue`, `kAreaSpawnT`, `kAreaSpawnCT` |
| `Connection` | `uint32 from, to`; `uint8 kind` (`Walk`, `JumpUp`, `Drop`, `Ladder`); `float dz` | directed (two-way walk = two rows) |
| `Ladder` | `Vec3 bottom, top`; `uint32 bottomArea, topArea` | from `func_ladder` boxes |
| `Spot` | `Vec3 pos`; `uint8 flags` (`kSpotCover`, `kSpotSniper`, `kSpotIdealSniper`, `kSpotExposed`); `uint32 area` | hiding / sniper spots (P15cb.3) |
| `Mesh` | vectors of the above; `GenStats stats` | owned by `tf_navmesh_world` while the map runs |
| `Params` | `float sampleStep` (24), `stepHeight`, `jumpUp`, `maxDrop`, `minNormalZ` (0.7), `standHeight` (72), `crouchHeight` (36), `halfWidth` (16), `maxAreaSamples` (16) | derived from the live movement values (`ParamsFromMovevars`); hashed into the cache key |
| `GenStats` | `samples, areas, connections, jumpUp, drops, ladders, crouch, water, spots, seeds, truncated, seconds` | the `TFNAV mesh ready` line |

Relationships: `Area 1 - * Connection` (from), `Area 1 - * Spot`, `Ladder * - 2 Area`. Indices are positions in the vectors (no pointers), so a mesh
is plain data, cheap to save and compare.

```mermaid
erDiagram
    MESH ||--o{ AREA : holds
    MESH ||--o{ LADDER : holds
    AREA ||--o{ CONNECTION : "from"
    AREA ||--o{ SPOT : has
    LADDER }o--|| AREA : "bottomArea"
    LADDER }o--|| AREA : "topArea"
    CONNECTION }o--|| AREA : "to"
    MESH {
        char mapName "32 bytes"
        uint64 bspHash "FNV-1a 64 of the BSP bytes"
        int32 bspSize
        uint64 paramsHash
        int32 generatorVersion
    }
    AREA {
        uint32 id PK
        float lo_x
        float lo_y
        float hi_x
        float hi_y
        float z_nw
        float z_ne
        float z_se
        float z_sw
        uint16 attrs
    }
    CONNECTION {
        uint32 from FK
        uint32 to FK
        uint8 kind "Walk JumpUp Drop Ladder"
        float dz
    }
    LADDER {
        float bottom_xyz
        float top_xyz
        uint32 bottomArea FK
        uint32 topArea FK
    }
    SPOT {
        float pos_xyz
        uint8 flags "Cover Sniper IdealSniper Exposed"
        uint32 area FK
    }
```

Indexing: none on disk. In memory the generator keeps a hash map from the sample grid key `( ix, iy, level )` to the sample; areas are found by a
grid bucket of 256 u for nearest-area queries (only the generator and the debug draw need them; agents use the compiled graph).

Time: no wall-clock time is stored except `GenStats::seconds` (a duration, for the log). The budget uses the engine's high-resolution timer
through one injected `tf_navmesh::IClock` so the pure job tests drive time themselves.

## 5. Cache file `maps/<map>.tfnav` (format v1)

Little-endian, written and read byte by byte (no struct casts), like `tf_nav_pwf`.

| Offset | Field | Type |
|---|---|---|
| 0 | magic `"TFNAVMSH"` | `char[8]` |
| 8 | file version (1) | `int32` |
| 12 | generator version (`tf_navmesh::kGeneratorVersion`, bumped when the generator's output changes) | `int32` |
| 16 | map name (case-insensitive compare) | `char[32]` |
| 48 | BSP size | `int32` |
| 52 | BSP hash (FNV-1a 64 of the whole `.bsp`) | `uint64` |
| 60 | params hash (FNV-1a 64 of `Params` field by field) | `uint64` |
| 68 | counts: areas, connections, ladders, spots | `int32[4]` |
| 84 | areas, connections, ladders, spots (fixed-size records) | |
| end - 8 | checksum (FNV-1a 64 of every byte before it) | `uint64` |

Limits checked before any allocation: areas <= 65 535, connections <= 1 048 576, ladders <= 1 024, spots <= 65 535, file <= 32 MB; every index in
range; every float finite. A cache that fails any check is `Corrupt` or `Stale` (R2) and is regenerated; it never crashes and never half-loads.
Written in place through `fs::File( path, "wb" )` (the engine file system interface `IFileSystem` v009 has `RemoveFile` but no rename, so there
is no temp-and-rename): the trailing checksum makes a torn or half-written file `Corrupt`, which simply regenerates. A failed write logs
`cache=write-failed` and the mesh is still used for this map.

## 6. Module map (fork `redplane/PrimeXT`)

| Layer | File | Role | Task |
|---|---|---|---|
| pure | `game_shared/nav/tf_navmesh_types.h` | `Area`, `Connection`, `Ladder`, `Spot`, `Mesh`, `Params`, `GenStats`, flags | .1 |
| pure | `game_shared/nav/tf_nav_source.{h,cpp}` | `Choose` (R1), state enums, names for logs | .1 |
| pure | `game_shared/nav/tf_navmesh_file.{h,cpp}` | `Serialize`, `Parse`, `Key` (FNV-1a 64), `Validate` (R2) | .1 |
| pure | `game_shared/nav/tf_navmesh_compile.{h,cpp}` | `Compile( Mesh, CompileParams, IReachProbe *, Graph & )` (R4) | .1 |
| pure | `game_shared/nav/tf_navmesh_gen.{h,cpp}` | the generator against `IWorldQuery` (hull trace, point contents, entity zones): seeds, flood sampling, merge, connect, ladders, zones; resumable `Job::Step( budget )` | .2 |
| pure | `game_shared/nav/tf_navmesh_spots.{h,cpp}` | hiding and sniper spots | .3 |
| server | `server/nav/tf_navmesh_world.{h,cpp}` | the engine `IWorldQuery` (hull 1 / 3 traces, `POINT_CONTENTS`, `trigger_hurt`, `func_ladder`, mission zones, spawn seeds), the job's time budget, BSP hashing, cache read / write, the `TFNAV mesh` lines | .2 |
| server | `server/nav/tf_nav_world.{h,cpp}` (changed) | source selection (R1), `Source()`, `Building()`, `Generation()`, graph from the mesh | .2 |
| server | `server/nav/tf_navmesh_debug.{h,cpp}` | test build: area / connection / spot drawing | .2, .3 |
| server | `server/nav/tf_navmesh_test.cpp` | test build: `tf_test_navmesh` live checks | .2, .3 |
| server | `server/bot/tf_bot_nav.cpp`, `server/bot/tf_bot_manager.cpp` (changed) | the "building" log, the wake-up on `Generation()` change | .4 |
| client | `client/tf_navmesh_selftest.cpp` | test build: `tf_navmesh_selftest` (pure checks) | .1 to .3 |
| docs | `TACTICAL_FORCE.md` | "Navigation mesh (P15cb)" section: R1 to R6, file, cvars | every task |

`game_shared/nav/*.cpp` is already globbed into both DLLs (P14b 4.1); new files there need no CMake change. `server/nav/*.cpp` is globbed by the
server.

## 7. Generation (P15cb.2, summary; full contract in the task design)

1. **Params** from the live values: step = `sv_stepsize`; jumpUp = apex - 4 (apex = 45 x 800 / `sv_gravity`: 41 u at 800); maxDrop = the fall that
   reaches 580 u/s minus 10 u (200 u at 800); hull sizes from finding 8.
2. **Seeds:** every `info_player_start`, `info_player_deathmatch`, `info_vip_start`, CSDM spawn-file point (P15bk.1) and `armoury_entity`, dropped
   to the floor with the standing hull (crouched hull if the standing one does not fit).
3. **Flood sampling** on a 24 u grid (smaller than the 32 u hull so a hull trace between two samples meets every wall): from each open sample, for
   each of the 4 directions: trace the hull down at the neighbour from `z + jumpUp + 2` to `z - maxDrop`; reject a floor with normal z < 0.7, inside
   lava / slime or a damaging `trigger_hurt`; then classify by height difference: <= step: walk if the hull moves across at `z + step` (standing, else
   crouched: crouch sample); step .. jumpUp: jump-up if the hull clears straight up then across; below -step down to -maxDrop: drop (one way). New
   samples are queued; a sample is identified by `( ix, iy, level )` where `level` separates floors more than `step` apart. Cap: 262 144 samples
   (`truncated` reported).
4. **Merge** samples into rectangles (largest first, at most 16 x 16 samples = 384 u, same attributes, every inner pair walk-linked both ways,
   corner heights within `step / 2` of the plane).
5. **Connect** areas from the sample links that cross their borders (kind priority Walk > JumpUp > Drop); **ladders** from `func_ladder` boxes
   (bottom and top areas found next to the box); **zones**: `func_bomb_target` / `info_bomb_target` (point +- 256 u, the same box as
   `tf_bot::SiteBox`), `func_vip_safetyzone`, `func_hostage_rescue` / `info_hostage_rescue`, team spawn areas.
6. **Compile** (P15cb.1): one node per area at its centre floor (origin = floor + 36, or + 18 for a crouch area, so the existing `Derive` finds the
   same floor), radius = clamp( smaller half side, 16, 96 ); `kNodeCrouch`, `kNodeGoal` (bomb site, VIP zone), `kNodeRescue`, ladder nodes
   `kNodeLadder` at the ladder's bottom and top; links: Walk plain, JumpUp `kLinkJump`, Drop with `kLinkDerivedDrop`; more than 8 links on a node:
   keep one per direction octant, then the shortest; a link whose straight walk fails the reach probe gets a portal node at the middle of the shared
   edge; above 1 024 nodes the compiler merges neighbouring areas of equal attributes (smallest first) until it fits (`coarsened` count).

**Cost targets** (measured and reported in P15cb.2; a miss is a stop-and-report): `fy_dust_c11` and other fy_ / aim_ maps finish inside the 2 s
load budget; `de_dust2_cz` (about 12 000 samples, about 150 000 hull traces) finishes in under 15 s of play time at 4 ms per frame; a cache load is
under 100 ms; a server frame never spends more than 4 ms in the job outside map load.

## 8. Behaviour (P15cb.4)

| Map / mode | What bots do on the mesh | New code |
|---|---|---|
| de_ (BombDefuse) | plant / defuse / guard as today: sites from the mesh's `kNodeGoal` nodes inside the bomb targets (`SiteSource::Pwf` path), else derived from the box | none in the brain; caches re-built on `Generation()` |
| as_ (VipAssassination) | VIP escort / kill as today: VIP zone nodes = goal nodes inside `func_vip_safetyzone` | same |
| fy_, aim_, cs_ (Elimination) | hunt the enemies (the news-hunt on Server knowledge), fight what they see | same |
| TDM, FFA, Classic, unknown prefix | spread roaming (P15bc.2), fight what they see | same |
| any, while the mesh builds | hold as today (P15o 6.8); start routing the moment it is ready | log line |

Camp and sniper picks use the mesh spots (P15cb.3: `kNodeCamp`, `kNodeSniper`); without P15cb.3 they fall back to "nodes 256 to 1 024 u from the
centre with a clear line" (existing `CampCandidates` fallback), so P15cb.4 does not wait for P15cb.3.

## 9. Configuration

| Name | Build | Default | Purpose |
|---|---|---|---|
| none | real | - | the mesh is automatic (Q8, decided 2026-12-20) |
| `tf_dev_navmesh` | test | 1 | 0 = never generate or read a mesh (today's behaviour, the evidence baseline) |
| `tf_dev_navmesh_ignore_pwf` | test | 0 | 1 = the source choice treats the waypoint file as missing (evidence of the mesh on a waypointed map without touching files) |
| `tf_dev_navmesh_show` | test | 0 | 1 areas, 2 + connections, 3 + spots, near the listen-server host (radius `tf_nav_show_radius`) |
| `tf_dev_navmesh_budget_ms` | test | 4 | per-frame budget (1 .. 50) |
| `tf_dev_navmesh_rebuild` (command) | test | - | throw the mesh and the cache away and generate now (synchronously, with progress lines) |
| `tf_dev_navmesh_info` (command) | test | - | source, cache state, stats, the compile report |
| `tf_dev_navmesh_spoil <bsp-hash\|generator\|checksum>` (command) | test | - | rewrites the current cache with one field wrong (stale / corrupt evidence without editing a map) |
| `tf_test_navmesh` (command) | test | - | live invariant checks (P15cb.2 / .3), `TFTEST navmesh ... passed N failed M` |
| `tf_navmesh_selftest` (client command) | test | - | pure self-tests |

No environment variable, no network message, no `tf_version.h` change, no secrets.

## 10. Cross-cutting

- **Errors:** every failure (no seed, an empty mesh, a broken cache, a write failure, a truncated sampling) is a log line and a fallback, never a
  `Host_Error`. An empty mesh leaves `Loaded()` false (today's hold).
- **Time:** the job reads time only through `IClock` (server: `std::chrono::steady_clock`, because the engine's `pfnTime` is a float and loses
  millisecond precision on a long-running server; tests: a fake), so budgets are testable.
- **Memory:** samples about 32 bytes x 262 144 = 8 MB at worst, freed when the job ends; the mesh of a large map about 1 MB.
- **Logging:** `TFNAV source=<waypoints|mesh-cache|mesh-generate|none> map=<m> pwf=<valid|missing|invalid:<err>|ignored> cache=<valid|missing|stale:<why>|corrupt:<why>|not-read>`,
  `TFNAV mesh start map=<m> reason=<no-cache|stale|corrupt|forced>`, `TFNAV mesh ready map=<m> areas= nodes= links= jump= drop= ladder= crouch= water= spots= samples= truncated= coarsened= seconds= cache=<written|write-failed>`.
- **Licence:** own implementation, written from the published description of the CS bot's navigation mesh (M. Booth, "The Official Counter-Strike
  Bot", GDC 2004: sampling, merging into areas, hiding / sniper spots). No ReGameDLL_CS, CS SDK or Source SDK code is copied or transcribed; the file
  headers say "original Tactical Force code"; `NOTICE.txt` needs no new entry.

## 11. Self-tests and evidence (summary; per task in the designs)

| Test | Where | Covers |
|---|---|---|
| `TestNavSourcePriority` | `client/tf_navmesh_selftest.cpp` | R1: every combination of pwf (valid / missing / invalid) x cache (valid / missing / stale / corrupt) x mesh allowed x ignore-pwf |
| `TestNavMeshFileRoundTrip`, `TestNavMeshFileRejects`, `TestNavMeshKey` | same | section 5, R2 |
| `TestNavMeshCompile*` | same | section 7 step 6, R4 |
| `TestNavMeshParams`, `TestNavMeshGen*` | same | section 7 steps 1 to 5 on a synthetic box world |
| `TestNavMeshSpots*` | same | P15cb.3 |
| `tf_test_navmesh` | server, test build | live: every spawn on the mesh, the largest connected part holds >= 90 % of spawns, every mission zone has a goal node, cache round trip = memory |

Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, the agent's own dist): MP `fy_dust_c11` with 4 bots
(no `.pwf`), MP `de_dust2_cz` with `tf_dev_navmesh_ignore_pwf 1` and again with the `.pwf` renamed away, **the R1 case** (the `.pwf` back, the cache
still present: `TFNAV source=waypoints ... cache=not-read`, `nodes=477`), MP `as_oilrig` with the `.pwf` ignored (VIP reaches the zone), SP
`fy_dust_c11` with a `tf_dev_npc_spawn` NPC that paths to the player, screenshots of `tf_dev_navmesh_show 2`; one real-build smoke run per PR.

## 12. Risks

| Risk | Mitigation |
|---|---|
| Generation too slow on big maps | time-sliced job; measured targets (section 7); the cache makes it once per map version |
| Bad links (a gap the hull "fits" but a bot cannot walk) | links come from hull traces of the real player hull; the existing learned walkability (P14b Q9) blocks a link after 2 failures; the stuck abandon of P15bc.2 |
| 1 024-node limit coarsens big maps too much | compiler report (`coarsened`); Q7 (decided 2026-12-20: keep 1 024) records that raising it would need the human's confirmation |
| A mesh that covers only part of the map (seeds missed an area) | seeds from every spawn and armoury; `tf_test_navmesh` checks spawn coverage; flood follows drops and jumps |
| Cache written into the user's dist by an agent run | agents run on their own dist (memory "agents separate dist"); the cache file is only ever written next to the map in the writable game folder |
| A map edited by the user (`fy_dust_c11`) | R2: the BSP hash changes, the cache is regenerated |
| Frame hitches while building on a listen server | 4 ms budget; nothing runs once the mesh is ready |

## 13. Tasks (dependency order)

| Task | Folder | Depends on | Status |
|---|---|---|---|
| **P15cb.1** navigation mesh core: data model, cache file, waypoints-win source choice, mesh -> graph compiler (pure) | `p15cb1-navmesh-core/` | none (builds on P14b) | READY (section 0 decided 2026-12-20) |
| **P15cb.2** mesh generator and world integration (sampling, areas, links, zones, cache, background build, SP NPCs, debug draw) | `p15cb2-navmesh-generator/` | P15cb.1 | READY after P15cb.1 |
| **P15cb.3** tactical spots (hiding and sniper spots -> camp / sniper nodes) | `p15cb3-navmesh-tactical-spots/` | P15cb.2 | **IMPLEMENTED** (human 2026-12-21: Variant B, one leaf spot node per cover or sniper spot, at most 2 per area; `IWorldQuery::LineLength` approved; the two test touches approved) |
| **P15cb.4** bots play on the mesh (wake-up, mission vs kill-enemies evidence in MP, R1 evidence) | `p15cb4-bots-on-navmesh/` | P15cb.2 | READY after P15cb.2 |
| **P15cb.6** crouch-jump links (generator, compiler, bot and NPC actuators, the ledge take-off probe) | `p15cb6-crouch-jump-links/` | P15cb.2 (best after P15cb.4: both touch `tf_bot.cpp`) | **PLAN WRITTEN, waiting for the human** (Q9 reversed, see section 0) |
| **P15cb.7** raise the route-node limit (4 096 for graphs, 1 024 for `.pwf`), count and log skipped nodes | `p15cb7-node-limit/` | P15cb.2 .4 .6 | **IMPLEMENTED** (human 2026-12-21: limit 4 096, `.pwf` parser stays 1 024, tests approved, spots Variant B, `IWorldQuery::LineLength` approved) |
| **P15cb.8** de_crossfire spawn check (a test artifact: spawns hover above the floor) | `p15cb8-crossfire-spawn-check/` | P15cb.7 | **IMPLEMENTED** (test-build check only; the mesh was right) |
| **P15cb.9** NPCs ignore the learned danger | `p15cb9-npc-no-danger-cost/` | P15cb.5 | **IMPLEMENTED** (human 2026-12-22: NPCs are left out of the danger cost, P15cb.5 section 2.8 reversed; single-player still records the player's deaths and damage) |
| **P15cb.5** runtime learning (danger per place from deaths and damage) | `p15cb5-runtime-learning/` | P15cb.4 | **SCHEDULED and IMPLEMENTED 2026-12-22** (human 2026-12-22, relayed by the coordinator: "Do learn during play for me."; this answers the "Say schedule P15cb.5" of Q1). Design in its implementation-plan.md: world-cell heat per team from deaths and damage, `maps/<map>.tfdanger`, danger cost in A*, camp favour, decay one hour of play |

Fork: each task branches `tf/p15cbN-<slug>` from the latest `tf-base-N` (`tf-base-294` today) and tags `tf-base-N+1`; hl branches
`features/p15cbN-<slug>` bump the gitlink and carry the plan and evidence. No engine, mainui or menu change.

After approval, the human may want R1 in the wiring blocks of `CLAUDE.md` and the three agents ("a map's SyPB waypoint file always wins over the
generated navigation mesh; the mesh is only the fallback"); the architect proposes that line and applies it only on the human's word.

## P15cc: kill cam fixes and the player model's look up / look down (architect, 2026-12-22)

Goal and stories: `goal.md` and `features.md` (section P15cc), approved by the human 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307). Stack
unchanged; no database, no environment variable, no engine change. Designs: `p15cc*/architecture-design.md`.

### Root causes found

| Task | Cause (file:line at tf-base-307) |
|---|---|
| P15cc.6 pitch | `server/animating.cpp:168` maps the aim pitch with Half-Life's sign (`SetBlending( 0, angles.x * 3 )`); the shipped CS player models (`XR -90..90`) are authored for CS's inverted mapping (255 = down) |
| P15cc.2 killer vanishes | `tf_killcam_server::InKillcam` (`server/tf_killcam_server.cpp:765`) is true from the kill (viewer set in `OnKilled`), so `AddToFullPack` (`server/client.cpp:1450`) and `DropsEntity` drop every live player and entity during the 1.5 s death hold |
| P15cc.3 stray shells | not the kill cam: `client/tf_delayed_shells.cpp:76-91` places delayed casings (AWP, Scout, M3, Serbu, XM1014) at the shooter's stale client entity when he is not in the packet (P13q / PVS; the event still arrives), with an inverted pitch; `client/events/base_game_event.cpp:45` ejects casings of undrawn shooters |
| P15cc.5 own gun loud | `client/tf_killcam_client.cpp:303` plays each replayed shot on the shooter's slot; the victim's slot is the listener, which the engine plays at full volume at the camera (`s_main.c:564`, `cl_frame.c:1350`) |
| P15cc.4 no scope | the recording has no fov / weapon (`server/tf_killcam_server.cpp:188`); the scope state reads only the live (dead) player (`client/hud_sniper_scope.cpp:309`); the HUD returns before the overlay in a replay (`client/hud_redraw.cpp:134`) |
| P15cc.1 no grenade | grenades are never recorded (P15ca.14 K7) and live ones are dropped for a watcher (P15ca.18.3) |

### Module map changes (fork)

- `game_shared/weapons/tf_player_anim`: `AimPitchBlend` (P15cc.6).
- `game_shared/weapons/tf_shells`: `CasingAllowed`, `RemoteViewPitch` (P15cc.3); `client/tf_delayed_shells` keeps the weapon key.
- `game_shared/tf_killcam`: `HidesLiveEntities` (P15cc.2), `ReplaySoundEntity` and the shot sound values (P15cc.5), `Sample` fov / weapon / on-ground,
  `ReplayScoped`, `ReplayFov` (P15cc.4), grenade wire and selection (P15cc.1).
- `server/tf_killcam_server`: `InKillcam` by playback (P15cc.2), records fov (P15cc.4) and grenades (P15cc.1); `server/tf_player_grenade` hooks.
- `client/tf_killcam_client`: positioned replay sounds (P15cc.5), `CurrentZoom` (P15cc.4), grenade tracks (P15cc.1); `client/hud_sniper_scope`,
  `hud_update`, `hud_redraw` read the replay zoom.

### Order and overlap

Human order: P15cc.6, .2, .3, .5, .4, .1. P15cc.6 and P15cc.3 touch no kill cam file (P15cc.3 adds one `Clear()` call in the kill cam client) and can
run in parallel with the others. P15cc.2, .5, .4, .1 all change `tf_killcam.*` and the kill cam server / client: merged one after the other, each
rebased on the previous; .4 and .1 both extend the wire (sample size 46 in .4; new message types 10 and 11 in .1).

### Questions (resolved; designs approved by the human 2026-12-22)

- Q6.1 (P15cc.6): fix the zombie (player-model NPC, same CS rig, same mirror) too? **Answer (human, 2026-12-22): "Fix it"** (in P15cc.6).
- Q1.1 (P15cc.1): the banner of a grenade kill names the grenade? **Answer (human, 2026-12-22): "Fix it"** (in P15cc.1).

## P15cd: map vote, grenades against armour, knockback, the FFA minimap (architect, 2026-12-22)

Four requirements from the human (2026-12-22, relayed by the coordinator; no product-owner pass, so each task's `description.txt` is written by the
architect from the human's words and marked so; `goal.md` and `features.md` are left to the coordinator). Code read at fork `8bfaca53`
(tf-base-314). Task folders `p15cd1-...` to `p15cd4-...`.

### Root causes found

| Task | Cause (file:line at tf-base-314) |
|---|---|
| P15cd.1 map vote | `tf_create_server::MapFits` (`game_shared/tf_create_server.cpp:263`) lets TDM / FFA fit every map; `tf_map_vote::PickMaps` (`game_shared/tf_map_vote.cpp:117`) leaves the current map out unless nothing else fits |
| P15cd.2 grenade vs armour | `CBasePlayer::TakeDamage` (`server/player.cpp:380`) applies the CS armour (health takes 50 %) to every damage type; both grenade kinds deal `DMG_BLAST` (`server/ggrenade.cpp:194`, `server/tf_player_grenade.cpp:306`) |
| P15cd.3 knockback | `CBaseMonster::TakeDamage` (`server/combat.cpp:952`) pushes a player `DamageForce` = 5 u/s per damage point up to 1000 u/s (`combat.cpp:1085`); `CBasePlayer::Killed` (`server/player.cpp:759`) tosses the body up to 300 u/s upward |
| P15cd.4 FFA minimap | `tf_radar_rules::PolicyFor` (`game_shared/tf_radar_rules.cpp:14`) turns heard enemies off without teams (P15by.1 D3), and every relation needs a team (FFA players are Unassigned) |

### Module map changes (fork)

- `game_shared/tf_create_server`: `MapFits` TDM / FFA = de_, cs_, as_ (P15cd.1). `game_shared/tf_map_vote`: `PickMaps` current map first (P15cd.1).
- New `game_shared/tf_damage_kind` (pure: Other, Bullet, Melee, Explosion, Concussion from the damage bits) and `server/tf_damage_bits.h`;
  `DMG_CONCUSSION` (= `DMG_SONIC`) in `game_shared/dmg_types.h` (P15cd.2, reused by P15cd.3; whichever is built first adds it).
- `game_shared/tf_armour`: `HealthShare` per damage kind (explosion 0.98, concussion 1.0 and no wear) (P15cd.2). `tf_grenade::DamageKindFor` (Frag ->
  Explosion, Flash -> Concussion) (P15cd.2).
- New `game_shared/tf_knockback` (pure: the push per damage kind in real units) used by `CBaseMonster::TakeDamage`; the death toss switch (P15cd.3).
- `game_shared/tf_radar_rules`: `Policy::everyoneEnemy`, `RelationIn`, the everyone-enemy flag of `Hears` / `NoteShot`; `server/tf_radar.cpp` uses
  them (P15cd.4).

### Order and overlap

No order is imposed. P15cd.1 and P15cd.4 share no file with anything. P15cd.2 and P15cd.3 share only the new `tf_damage_kind` module and the new
`client/tf_damage_kind_selftest.cpp` (the first built adds them, the second rebases and extends). Suggested order: P15cd.3 (READY), then P15cd.2,
P15cd.1, P15cd.4 once the human confirms their test changes.

### Questions for the human

- **Test changes (block P15cd.1, P15cd.2, P15cd.4):** each task changes existing self-tests that pin the behaviour the human asked to change (P15cd.1:
  `TestMapFits`, `TestPlayOptions`, `TestPickMaps`; P15cd.2: the `blast` stage of `tf_test_armour_hit`; P15cd.4: `TestRadarPolicy`,
  `TestBotShotNews`). One confirmation covers all three.
- **Q2.1 (P15cd.2):** the planted C4 and map explosions also deal explosion damage, so armour absorbs only 2 % of them too. Proposed: yes.
- **Q3.1 (P15cd.3):** push caps: bullets and melee 0.25 m/s (9.8 u/s), explosions 1.5 m/s (59 u/s), both reached at 100 damage; the flashbang 0.
  Proposed: these.
- **Q3.2 (P15cd.3):** remove the stock random 0 to 300 u/s upward toss of a killed player's body. Proposed: remove.
- **Q4.1 (P15cd.4):** the classic mode (no teams, console only) gets the FFA reveal too. Proposed: yes.
- **Q4.2 (P15cd.4):** in FFA a bot that hears a shooter within 25 m learns his firing position, as in the team game plays. Proposed: yes.

### Questions resolved (decided by the human 2026-12-22, "Approve all")

Test changes (P15cd.1 TestMapFits / TestPlayOptions / TestPickMaps; P15cd.2 blast stage of tf_test_armour_hit; P15cd.4 TestRadarPolicy / TestBotShotNews) approved. Q2.1 yes (C4 and map explosions are explosion damage, armour absorbs 2 %). Q3.1 as proposed (bullets and melee 0.25 m/s, explosions 1.5 m/s, flashbang 0). Q3.2 remove the random upward toss of a killed body. Q4.1 yes (classic mode gets the FFA reveal). Q4.2 yes (an FFA bot hearing a shooter within 25 m learns where he fired).

## P15ce: issues reported by the human (architect, 2026-12-22)

Nine items reported by the human on 2026-12-22 (relayed by the coordinator; no product-owner pass and no `description.txt`: each design quotes the
human's words as its requirement). Code read at fork `e7d6e1b6` (tf-base-318), mainui fork `aa7595f`. Task folders `p15ce1-...` to `p15ce9-...`.

### Root causes found

| Task | Cause (file:line at tf-base-318) |
|---|---|
| P15ce.1 round restart on join | `CTeamRoundModeBase::HandleJoiners` (`server/gamerules/tf_team_round_mode.cpp:174-203`) puts every joiner after 20 s to wait; nothing restarts a round the host plays alone |
| P15ce.2 Best of N text | `HUD_RoundClock` calls `HUD_DrawBestOf` (`client/hud_round_clock.cpp:177-178`), drawn above the clock (`client/hud_panels_draw.cpp:502-516`) |
| P15ce.3 final kill cam victim | `HUD_AddEntity` drops the player watched in first person (`client/entity.cpp:58`) also when he is the replay's victim puppet (`client/tf_killcam_client.cpp:730`) |
| P15ce.4 stab sound | `CPlayerBaseMelee::StartThrust` plays no sound (`game_shared/weapons/tf_melee_weapon.cpp:246-265`); `tf_player_melee::StabMiss` only logs (`server/tf_player_melee.cpp:270`) |
| P15ce.5 zoom on switch | the zoom is dropped only in `CScopedWeaponContext::Holster` at the end of the holster (`game_shared/weapons/tf_scoped_weapon.cpp:72-79`), not when `StartHolster` begins it (`game_shared/weapon_context.cpp:948-1015`) |
| P15ce.6 armour vs knife | `tf_armour::HealthShare` gives melee the CS ratio 0.5 (`game_shared/tf_armour.cpp:26-36`) |
| P15ce.7 diagonal walk steps | the walk key scales each axis (`client/input.cpp:593-598`): a diagonal walk is 97.2 u/s, above the 75 u/s footstep threshold (`game_shared/playermove.cpp:197`) |
| P15ce.8 option click | `CMenuSwitch::bMouseToggle` defaults to true (`external/mainui_cpp/controls/Switch.cpp:26`, cycle at `:67-73`); the Create server rows never turn it off (`menu/tf_create_server_menu.cpp:206-230`) |
| P15ce.9 32 players | `tf_create_server::kPlayers` stops at 16 (`game_shared/tf_create_server.h:32`); the menu knows nothing of a map's spawn points |

### Module map changes (fork)

- `game_shared/tf_round_rules`: `RestartForJoiner`, `kVoidRestartDelay`; `CTeamRoundModeBase::VoidRound` (P15ce.1).
- Client HUD: `HUD_DrawBestOf` removed (P15ce.2).
- `game_shared/tf_spectate_rules`: `HideWatchedBody`, used by `client/entity.cpp` (P15ce.3).
- `server/tf_player_melee`: `StabSwing`, called from `CPlayerBaseMelee::StartThrust` (P15ce.4).
- `CScopedWeaponContext::OnHolsterStart` (P15ce.5).
- `game_shared/tf_armour`: `kMeleeHealthShare` 0.90 (P15ce.6).
- `game_shared/weapons/tf_speed`: `WalkCommandScale`, used by `client/input.cpp` and `client/input_xash3d.cpp` (P15ce.7).
- `menu/tf_create_server_menu.cpp`: segmented rows select the clicked value (P15ce.8); Players becomes a drop-down capped by the map; new pure
  `game_shared/tf_map_capacity` (spawn points from the BSP entity lump); `tf_create_server::kPlayers` 2..32 and `PlayersFor` (P15ce.9).

### Order and overlap

Only P15ce.8 and P15ce.9 share a file (the Create server screen): P15ce.8 first. Build order (human, 2026-12-22): P15ce.2, .3, .5, .8, .4, .7, .1,
.6, .9.

### Questions resolved (decided by the human 2026-12-22, relayed by the coordinator; every P15ce design is APPROVED)

- Test changes approved: `client/tf_armour_selftest.cpp:108` melee health share 0.5 -> 0.90 (P15ce.6); `client/tf_create_server_selftest.cpp:80`
  accepts up to 32 players, 18 allowed (P15ce.9).
- Q1.1 / Q1.2 as designed: a late human restarts the round while at most one human takes part (bots or not); the round is void (not counted),
  "Game commencing", the new round after 3 s.
- Q4.1 as designed: the swing sound at every stab when the thrust starts; a hit adds its impact.
- Q6.1 / Q6.2: armour absorbs 10 % of melee damage (health share 0.90), Kevlar and Kevlar + Helmet alike, all melee including the zombie's knife;
  bullets unchanged.
- Q7.1 **changed from the proposal**: walking is silent in single-player too (SP / MP parity; `tf_speed::FootstepHeard` replaces the
  multiplayer-only test in `playermove.cpp:197`). Q7.2 as designed: the cap is in the client input only.
- Q9.1 / Q9.2 / Q9.3 as designed: capacity from spawn points (Default and TDM 2 x the smaller team's spots, FFA every spot, a CSDM spawn file
  for TDM / FFA, clamped 2..32); a drop-down of even counts 2..32 plus the odd map maximum; only the menu caps it.

## P15cf: bot tuning, the dropped-bomb fetch and the Ghost game play (architect, 2026-12-23)

Goal, features and the 26 answered questions: `goal.md` / `features.md` section P15cf (approved by the human 2026-12-23: "Approve. I only care about
the final result"). Code read at fork `0ba6877b` (tf-base-327). Ten task folders `p15cf1-...` to `p15cf10-...`, each with its
`architecture-design.md`. No database, no HTTP API, no new environment variable; the only new settings are a `tf_mode` word (`ghost`) and test-build
cvars.

### Findings that shape the design

| Topic | Fact (file at tf-base-327) |
|---|---|
| Game play vs mode | The server mode is picked once per map from `tf_mode`, else the map prefix (`tf_game_mode::Resolve`, `server/gamerules/gamerules.cpp:463`). Default sends `tf_mode ""` and the prefix decides bomb defuse / VIP / elimination. Ghost is therefore an **overlay** on those three modes, not a fourth mode class. |
| Weapon gate | Every carry decision (spawn loadout `tf_vip_server::ApplyBan`, `CGameRules::CanHavePlayerItem` for weapon / weaponbox / armoury touches, the bot pools and pick-up targets) already asks `ITfGameMode::WeaponBanned`. The Ghost equipment rule plugs into that one hook. |
| Sending players | `AddToFullPack` (`server/client.cpp:1390`) runs the P13q occlusion and copies `rendermode` / `renderamt` / `effects` into the per-client state: the place for the per-viewer ghost rule. `EF_NOSHADOW` (`common/const.h:138`) is honoured by the PrimeXT shadow pass (`client/render/gl_shadows.cpp:381`). The back weapon already copies the owner's render mode (`client/tf_back_weapon_draw.cpp:515`). |
| Speed | The server (`server/player.cpp:2583`) and the client prediction (`client/weapon_predicting_context.cpp:154`) each compute `tf_speed::EffectiveMaxSpeed`; PM_Duck applies `CrouchMoveScale` (`game_shared/playermove.cpp:1815`). A per-player physinfo key (precedent `tfeye`) tells both sides that the player is a ghost. |
| Bot knowledge | Every bot gets every enemy's position (`KnowSource::Server`, Q-B12, `server/bot/tf_bot_perception.cpp:419`) and every bomb position (line 500). Ghost and the dropped-bomb guard narrow both for the Special Force. |
| Dropped-bomb bug | The fetcher is chosen in `tf_bot_team::Update` by `PathDist`, which turns a busy path search into "unreachable" (`server/bot/tf_bot_team.cpp:132-144`, `450-468`): with no fetcher every Rebel escorts to the plan site, exactly the human's report. The most likely cause; the P15cf.1 developer confirms it with the repro and the new `TFBOMBDROP fetch` line before the fix. |
| Fire decision | `tf_bot::DecideFire` (`game_shared/bot/tf_bot_combat.cpp:53`) has fixed zoom / tap distances (800 / 1000 u); the bots never switch fire mode; the mode switch is `IN_ALT1` (`server/player.cpp:4215`). |

### Module map (fork `redplane/PrimeXT`)

| Module | New / changed | Task |
|---|---|---|
| `server/tf_bomb_drop.{h,cpp}` | new: the drop event, the Rebel HUD text, the Special Force sighting latch | P15cf.1 |
| `game_shared/bot/tf_bot_dropped_bomb.{h,cpp}` | new pure: guard count, fetch give-up, guard spot score | P15cf.1 |
| `game_shared/tf_ghost_rules.{h,cpp}` | new pure (both DLLs): the ghost setting and map rule (.2), equipment (.6), visibility (.7) | P15cf.2, .6, .7 |
| `server/tf_ghost_server.{h,cpp}` | new: the match flag, who is a ghost, equipment hooks, still tracking, the AddToFullPack decision, the physinfo key | P15cf.2, .6, .7, .8 |
| `game_shared/tf_create_server`, `tf_map_vote`, `tf_game_mode`, `tf_handshake` | `GamePlay::Ghost`, `Mode::Ghost` ("ghost"), `Resolution::ghost`, optional handshake key `sv_tf_ghost` | P15cf.2 |
| `game_shared/bot/tf_bot_profile.cpp`, `weapons/tf_melee.h` | the accuracy rows x 0.75, the knife bonus 1.2 | P15cf.3 |
| `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}` | new pure: range bands, fire mode, zoom, approach (.4); crouch rule (.5) | P15cf.4, .5 |
| `server/bot/tf_bot_tactics_run.cpp` | new CTfBot members: band state, mode switch, approach, crouch | P15cf.4, .5 |
| `game_shared/bot/tf_bot_grenade.{h,cpp}` | `ThrowMultiplier`, `ThrowChance`, `ThrowCooldownFor`, `EntryRollGapFor` | P15cf.5 |
| `game_shared/weapons/tf_speed.{h,cpp}` | `kGhostSpeedFactor`, factor arguments with defaults | P15cf.8 |
| `game_shared/bot/tf_bot_ghost.{h,cpp}` | new pure: notice rule, check shots, attack window (.9); safe-to-run, attack-safe, flee, resume (.10) | P15cf.9, .10 |
| `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot_ghost_server.h` | new CTfBot members for both sides of Ghost; footstep cues, awareness counts | P15cf.9, .10 |

### Cross-cutting rules

- **Multiplayer only.** Every ghost check starts with `tf_ghost_server::MatchOn()`, which is false in single-player (`Resolve` never sets `ghost`
  without `multiplayer`). Single-player is unchanged by every task (a smoke check in each evidence set).
- **Anti-wallhack.** The ghost rule runs after the P13q decision and only ever removes or fades what P13q would send; a still ghost is never sent
  to a Special Force or no-team client (live game, name tags, radar, kill cam).
- **Version.** No minimum-client change is needed: Ghost travels as a `tf_mode` word, an optional handshake key that older menus ignore, a physinfo
  key and per-client entity state; the kill-cam sample grows one byte as P15cc.4 did without a version change. `tf_version.h` is untouched.
- **Test build only:** every `tf_test_*` / `tf_dev_*` command and cvar named in the designs (`tf_dev_ghost_reveal`, `tf_dev_bot_tactics_log` ...)
  is inside `#ifdef TF_DEV_TESTS`; the `TF...` log lines are in both builds.
- **Waypoints always win (P15cb):** every bot task keeps `TestNavSourcePriority` passing and runs its navigation evidence on a map with a `.pwf`.

### Order and overlap

Human order: P15cf.1, P15cf.2, P15cf.3, P15cf.4, P15cf.5, P15cf.6, P15cf.7, P15cf.8, P15cf.9, P15cf.10. Shared files: the bot brain
(`server/bot/tf_bot_brain.cpp`) is touched by .4, .5, .9, .10 (build in order); `server/client.cpp` AddToFullPack by .7 only; `tf_speed` by .8 only;
`tf_loadout_server.cpp` by .6 only. P15cf.3 touches only tables and tests.

### Existing self-tests that change (all follow from answered decisions)

| Task | Test | Change | Decision |
|---|---|---|---|
| P15cf.2 | `client/tf_create_server_selftest.cpp:170` | `GamePlay::Count == 3` -> 4, name list adds "Ghost" | 13 |
| P15cf.2 | `client/tf_map_vote_selftest.cpp:79, 85` | the play options of the full list / one as_ map: 3 -> 4 (Ghost last) | 13 |
| P15cf.3 | `client/tf_bot_selftest.cpp:79-82, 2354-2377` | the difficulty rows and the accuracy table x 0.75 | 1 (test change approved in goal.md) |
| P15cf.3 | `client/tf_melee_selftest.cpp:263, 267-269`, `server/tf_melee_test.cpp:842, 862` | 49 -> 42, multiplier 1.4 -> 1.2, rounding rows | 2 (approved in goal.md) |

No other existing test changes: the new behaviour enters through new fields with defaults (`FireInput::zoomFrom`, `Order::toBomb`, the speed
factor arguments) or new functions (`ThrowChance`), so the old pure tests keep their meaning.

### P15cf.11 (follow-up, 2026-12-23): the ghost runs at 250 u/s, a fleeing Rebel bot always runs

Design: `p15cf11-ghost-run-250/architecture-design.md` (code read at fork `7be52790`, `tf-base-337`). Decisions 27-31 (goal.md "Follow-up
P15cf.11"). Status: ready.

| Module | Change |
|---|---|
| `game_shared/weapons/tf_speed.{h,cpp}` | `kGhostRunSpeed` 250 (named source), `kGhostSpeedFactor` = 250 / 147.5 (run, after the penalty), new `kGhostCrouchFactor` 1.1 and `kGhostCrouchSpeed`; `SpeedFactors { run, crouch }`, `FactorsFromKey`; the crouch functions take the pair (the crouch is decoupled from the run: about 54.0 u/s under every load) |
| `game_shared/playermove.cpp` | `PM_Duck` passes `FactorsFromKey( tfgh )` (prediction parity: the same key, the same constants) |
| `game_shared/tf_ghost_rules`, `server/tf_ghost_server.cpp` | `MaxSpeedCvarRaise`: during a Ghost match `sv_maxspeed` (default 320, not binding) is raised to 250 only if a server set it lower; the engine is not edited |
| `game_shared/bot/tf_bot_ghost`, `server/bot/tf_bot_ghost_run.cpp`, `tf_bot_brain.cpp` | `GhostStepRuns` (Flee > Attack > Rush > Safe > Walk): a flee always runs; died-while-fleeing log line |

Existing self-tests that change (approved by decision 31): `client/tf_ghost_selftest.cpp` `TestEnemyOpacity`, `TestRenderAmt`, `TestGhostSpeed`
(162.25 -> 250, 129.25 -> 199.15, the crouch rows move to `SpeedFactors`), `server/tf_ghost_test.cpp` `view` stage (162.25 / 115.5 -> 250 /
159.375) and the `speed` comment. The plain crouch rows of `client/tf_weapons_selftest.cpp` are unchanged (bit-identical default). Note: a
shield ghost at full run is 8.6 % opaque by the linear rule of decision 29 (the description's "about 8.3 %" is an arithmetic slip).

## P15cg: a stuck bot finds another route; the ghost hidden from his teammates; the view model takes the player's opacity (architect, 2026-12-23)

Goal: `goal.md` section P15cg (14 of 14 questions answered by the human 2026-12-23). Designs: `p15cg3-viewmodel-opacity/`,
`p15cg2-ghost-hidden-from-teammates/`, `p15cg1-bot-stuck-reroute/` (`architecture-design.md` each). Code read at fork `519c3c0d` (`tf-base-338`).
All three: no database, no API, no environment variable, no `delta.lst` change, no minimum-client change, the engine untouched.

### Findings that shape the design

- The ghost's opacity exists only per viewer (`AddToFullPack` + `tf_ghost_server::Decide`); his own client never learns it. `clientdata_t.vuser2`
  is already in the clientdata delta and unused, so it carries the view-model opacity code (0 = opaque, the engine's zeroed default) to the player
  and, through `tf_spectate::FillClientData`, to his in-eye spectators. The engine resets only the view model's `rendermode` each frame, so the
  client sets the render state at the end of `V_CalcRefdef`.
- A watched player must stay in the spectator's packet (the camera reads his entity), and an `EF_NODRAW` player is not interpolated by the engine;
  a player filtered in `HUD_AddEntity` is. Hence the `kRenderFxTfCameraOnly` (74) send for the one Rebel spectator watching a hidden ghost.
- Name tags need the subject in the packet; a hidden ghost's tag therefore comes from a new Rebel-only, 20 Hz, unreliable `TFTagPos` stream.
- The bots' short stuck rule never reached its second stage (the follower deactivates on `Stuck`, the next `Idle` reads as arrival, `PlanTo`
  resets the step counter), and the de_dust2_cz T-spawn jump (link 221 -> 396) fails because the takeoff rule measures the rise from a mid-air
  waypoint (14 u) instead of the 32 u lip, and uses the base run speed instead of the bot's.

### Module map (fork `redplane/PrimeXT`)

| Task | New | Changed |
|---|---|---|
| P15cg.3 | `game_shared/tf_viewmodel_opacity`, `client/tf_viewmodel_opacity_client`, its self-test | `tf_ghost_rules` / `tf_ghost_server` (`ViewModelAmt`), `server/client.cpp` (`UpdateClientData`), `tf_spectate` (`FillClientData`), `tf_killcam_server` (killer slot), `client/entity.cpp`, `client/r_view.cpp`, `tf_killcam_client`, `gl_studio_draw.cpp` (`DrawViewModel`) |
| P15cg.2 | message `TFTagPos` | `tf_ghost_rules` (`SendFor`, teammate -> not sent), `tf_ghost_server` (`CameraOnly`), `server/client.cpp` (`AddToFullPack`), `tf_spectate` (`WatchedPlayer`), `tf_occlusion.h` (renderfx 74), `client/entity.cpp`, `tf_back_weapon_draw`, `tf_name_tags` (pos wire, track, `cameraOnly`), `tf_name_tags_server` / `_client`, `user_messages`, `hud_msg.cpp`, `tf_killcam_server` (teammate stream) |
| P15cg.1 | `game_shared/bot/tf_bot_reroute`, `game_shared/nav/tf_nav_noprogress`, `server/bot/tf_bot_reroute_run.cpp`, `tf_bot_reroute_test.cpp` | `tf_nav_follow` (`Resume`, `RemainingLength`, `CurrentLink`), `tf_nav_search` (`EdgeBlacklist` capacity, `Remove`), `tf_nav_takeoff` (`TakeoffAtLedge`), `tf_nav_world` (`FindPath( ignoreLearned )`, `ReportNoProgress`, `TakeoffReady( findLedgeTop, runSpeed )`), `tf_bot` / `tf_bot_mission_run` / `tf_bot_map` / `tf_bot_ghost_run` |

### Order and overlap

P15cg.3, then P15cg.2, then P15cg.1 (Q14). P15cg.3 and P15cg.2 both touch `server/tf_killcam_server.cpp` (`EncodeTracks`: the killer slot vs the
teammate stream, different lines), `server/tf_ghost_server.*`, `tf_ghost_rules.*` and `server/tf_spectate.*`: build P15cg.2 on P15cg.3's tag.
P15cg.1 shares no file with them.

### Existing self-tests that change (approved by the human, Q10)

| Task | Test | Change |
|---|---|---|
| P15cg.2 | `client/tf_ghost_selftest.cpp:181` | `RenderAmtFor( Teammate, ... )` 102 -> -1 (not sent) |
| P15cg.2 | `server/tf_ghost_test.cpp:308, 338` | a Rebel teammate gets the still / running ghost `Faded` 102 -> `NotSent` |

No other existing test changes (P15cg.1 keeps the 4-entry `EdgeBlacklist` default and the P15bc.2 pure roam types; P15cg.3 adds rows only).

### P15cg.4 (addition, 2026-12-24): in a Ghost match only the ghosts may use a shield

Goal: `goal.md` "P15cg.4 addition" (Q15 to Q20 resolved). Design: `p15cg4-ghost-shield-rebels-only/architecture-design.md`. Code read at fork
`52cb29a5` (`tf-base-340`). No database, API, environment variable, `delta.lst`, menu or `tf_version.h` change. **Status: ready**; no existing test
assertion changes.

- **Finding:** every carry already goes through one gate, `tf_ghost_server::WeaponBanned` (asked first by `CTeamRoundModeBase::WeaponBanned` and
  `CVipMode::WeaponBanned`, so by the spawn ban, every pick-up path, the bot pools, the bot pick-up targets and `ShieldPickupOk`); today it returns
  false for every non-Rebel. The spawn filter (`ApplyLoadout`), the VIP kit (`EquipKit`, given in a grant scope) and the bot carrier draw (`ShieldsOn`)
  are the only places that do not ask it.
- **Design:** pure `tf_ghost_rules::SpecialForceMayCarry` (no shield), `FilterSpecialForceLoadout` (clears a shield Primary, keeps armour and every other
  slot) and `VipKitRowKept`; `WeaponBanned` bans the shield for a non-Rebel in a match; `ApplyLoadout` filters him before the as_ ban (no chat line)
  and logs `TFGHOST equip ... team=sf`; `RefusesBanned` logs `TFGHOST pickup refused` whenever the Ghost rule refuses; `EquipKit` drops the shield row
  in a Ghost match; `tf_bot::ShieldBotsAllowed( ..., ghostMatch = false )` and `ShieldsOn` (why `ghost`) stop the bot carriers.
- **Overlap:** with P15cg.1 only `server/bot/tf_bot_manager.cpp` (P15cg.4 edits `ShieldsOn` alone; P15cg.1 does not list the file) and
  `TACTICAL_FORCE.md`; the P15cg.4 self-tests go into `client/tf_ghost_selftest.cpp`, not P15cg.1's `tf_bot_selftest.cpp`. No shared file with P15cg.2 /
  P15cg.3 beyond `tf_ghost_rules` / `tf_ghost_server`, both already merged at `tf-base-340`.

## P15ci: the Zombie game play, Classic zombie first (architect, 2026-12-24)

**Status: ANSWERED by the human 2026-12-24 (relayed by the coordinator): Z14 and Z17 changed, every other question approved as recommended
(Z20 = v_NANO_KNIFE, Z24 = the T key, Z35 confirmed). P15ci.1 and P15ci.3 to P15ci.6 are ready; P15ci.2 is ready but waits for the human's
re-sequenced hand model.** The human handed this request straight to the architect (no product-owner pass), so this section holds the request, the
answered questions and the task split; each `p15ci*` folder has a `description.txt` **drafted by the architect** (the product owner may reword it)
and an `architecture-design.md` updated to the final answers. Code read at fork
`2e89c58b` (`tf-base-347`), hl `93f4973`. No production code.

### Request (human, 2026-12-24, verbatim)

> I want to add Classic zombie game play, there will be 2 teams, Human and zombie. Human can be rebel model or Special Force model (base on the team
> player joins at the beginning of game).
> When the round starts, there will be count down from 20 seconds to allow human to find high or choke points, once the count down reaches 10, the
> count down sound will be played.
>
> For bot behavior, in zombie gameplay, base on characteristic of bot : Aggressive, Neutral, Defensive. Aggressive will hunt the zombie (80%), Neutral
> will hunt the zombie (50%) and Defensive will hunt (20%). If neutral bot becomes infected more frequent, they will change to defensive
> characteristic. Bot will prefer standing/crouching with each other to utilize the fire power. They will keep the distance between zombie, they will
> try to use Burst shot or semi-auto shot to keep distance. When they go together, they will change to full-auto to try to kill zombie.
> For zombie, at the beginning, they will try to do surprise attack because they are outnumbered than human. Once they are crowded enough (40% of total
> number), they will try to attack in swarm to utilize their number. If they got hurt too much, they will flee to safe point to recover the HP. They
> only try to attack to death if they don't have any chance to flee.
>
> Refer GamePlay_ZombieMod1 in C:\Users\Techbank Software\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\addons\amxmodx\scripting\examples\TFM.
>
> For now, I just need to have classic zombie, in future, we can have more zombie classes.
> Human and zombie cannot use shield, zombie can only be equiped with knife (zombie hand model). Classic zombie will have the movement speed to 250
> (while running) and can be increased to 275 while using skill.
>
> Bot will try to utilize the skill for each zombie class as much as possible
> Thiis zombie game play is like a deathmatch mode, that means when zombie can infect all human, zombie will win, otherwise, human will win.

### What the reference does (read only, never copied: third-party AMX Mod X, outside the repo)

`GamePlay_ZombieMod1.sma` with `TFM_ZombieModMain.sma`, `MiniModule_Zombie.sma` and the class plugins (`TFM_ZbClass_Nano.sma` is the 250 u/s class):

| Topic | Reference behaviour |
|---|---|
| Teams | Everybody spawns a human (CS Counter-Terrorist slot); a chosen zombie is moved to the Terrorist slot; the player model is reset to his own after the team move. Friendly fire and freeze time forced to 0. |
| Countdown | 20 s ("zombie appears in N" centre text) from the round start, then the selection; a countdown sound `TFM_Zombie/CountDown/<N>.wav` plays for the numbers that have a file (1 to 10 exist). |
| First zombies | Picked at random among the living players: 1 (up to 8 alive), 2 (9 to 15), 3 (16 to 29), 4 (30 or more); fewer than 2 alive: retry every second. A first zombie's health is the class health + 1000 per player (minus the zombies already picked), at most 9000. |
| Infection | Only a zombie's knife (claw) infects. A hit removes the class's "armour damage" (52 for Nano) from the human's armour and does nothing else while armour is left; a hit with no armour left infects; a head hit on a human without a helmet infects at once; infecting the last human ends the round (zombies win). The infected turns in place: weapons replaced by the claw, armour 0, class health, speed, model; an "infected" sound to him and an "appear" sound to everybody; a death notice infector -> victim. |
| Damage | Zombie vs zombie and human vs human: none. Grenade damage: none at all (`DMG_GRENADE` superseded). Gunfire pushes a zombie back (knock-back with distance fall-off, x0.75 crouched, a class factor). |
| Round | 3 minutes from the round start; the clock running out is a human (CT) win; all zombies dead is a human win (CS elimination); 9 round wins end the match. A dead zombie does not respawn in ZM1 (ZM3 respawns them and adds +300 HP every 3 s of healing). |
| Classes | Nano: 2500 HP, speed 250, gravity 0.9, claw 70, armour damage 52; skill (key-triggered): +30 u/s per level for 10 s, costs 500 HP (bots pay nothing), FOV 110, a speed-up sound. |
| Zombie limits | Cannot touch armouries, weapon boxes or any non-knife weapon; zombie-only armour. |

### Findings in our code (tf-base-347)

| Topic | Fact |
|---|---|
| Mode vs overlay | Ghost is an overlay on the Default missions (`Resolution::ghost`). Zombie has its own sides, round decision and spawn rule, so it is a **mode class**: `CZombieMode : CTeamRoundModeBase` (`server/gamerules/tf_team_round_mode.h`), picked by `tf_mode zombie` only (no prefix), `tf_game_mode::Mode::Zombie` = 6 (the next TFMode wire value). |
| Teams | `CBasePlayer::m_tfTeam` is read in 189 places over 46 files (relationship, damage, radar, name tags, scoreboard, spectating, bots). Mapping the two sides onto the two team numbers (Human = 2, the Special Force slot; Zombie = 1, the Rebel slot) makes every one of them right with no change; the joined team is kept apart as the **look team** (model and spawn points). The reference does exactly this with the CS teams. |
| Hooks | `ITfGameMode` already has `PlayerModelKey`, `GetPlayerSpawnSpot`, `FPlayerCanTakeDamage`, `PlayerRelationship`, `CanHavePlayerItem`, `WeaponBanned`, `AllowsWorldPickup`, `FPlayerCanRespawn`, `FragDelta`, `GetMissionFacts`. |
| Health on the wire | `delta.lst` (`game_dir/delta.lst:29`) sends `clientdata.health` in **10 signed bits** (max 511) and the HUD `Health` message is **one byte** (`server/player.cpp:772`, `client/health.cpp:101`). A 2500 to 9000 HP zombie does not fit either. `delta.lst` is a mod file (the engine is untouched) sent by the server to every client. |
| Speed | `tf_speed::SpeedFactors`, `FactorsFromKey`, physics key `tfgh` (server `tf_ghost_server::SyncPhysKey`, client `weapon_predicting_context.cpp:156`, `PM_Duck` `playermove.cpp:1816`). A zombie needs its own key so prediction matches. |
| Knife | The knife (`weapon_knife`, id 38, P15as) is a `CPlayerBaseMelee` context, client-predicted; `ViewModel()` / `PlayerWeaponModel()` are virtual. A zombie's hand is the knife with the class's hand model, chosen from the same physics key on both sides. |
| Fire mode | `tf_bot::WantedMode` (P15cf.4) gives burst / semi / short bursts / auto by range band; the switch is `IN_ALT1`. A Zombie-match rule replaces the band choice by "grouped or not". |
| Personality | `tf_bot::Personality { Normal, Rusher, Careful }` drawn 60 / 20 / 20 % (`tf_bot_profile.h:28`), `CTfBot::m_personality` is a plain member. Aggressive = Rusher, Neutral = Normal, Defensive = Careful. |
| Camp spots | The SyPB waypoint format already has `kNodeZmHmCamp` (zombie-mode human camp, `game_shared/nav/tf_nav_types.h:50`), parsed and unused; the generated mesh has cover / sniper / ideal-sniper spots (P15cb.3). |
| Flee / stalk | The Ghost Rebel bots (P15cf.10, P15cf.11) already flee to a spot out of sight more than 15 m away, stalk from behind, and walk when unsafe (`tf_bot_ghost`). The zombie bots reuse these rules. |
| Handshake | A new `sv_tf_gameplay` name would make older menus drop the server ("no answer", `tf_handshake.cpp:121`). As for Ghost, an optional key `sv_tf_zombie` and `DisplayName` "Zombie". |
| Assets | Zombie player model `models/npc/zombie/zombie.mdl` (Zombie Plague, P14r) is installed for the NPC; a player model must also sit at `models/player/zombie/zombie.mdl` (the engine's player-model rule, like terror / sas). Hand models: ZP `v_knife_zombie.mdl`, TFM `v_NANO_KNIFE.mdl` (both use CS knife sequence names, not the P15as melee set). The human's CS RED folder holds `sound/TFM_Zombie/CountDown/1..10.wav`, `INFECTED_MALE_1/2`, `ZB_APPEAR_1..5`, `SoldierWin`, `ZombieWin`, `speed_up_skill`, `HealthRegain/*`, `default_zombie/Hand_*`. |
| Single-player | `npc_zombie` NPCs exist; bots are multiplayer only. |

### Approach

1. **Zombie is a fifth game play and a sixth mode** (`tf_mode zombie`), multiplayer only, round based on `CTeamRoundModeBase`.
2. **Sides on the team numbers, the look apart.** Human = team 2, Zombie = team 1, display names "Human" / "Zombie"; `CBasePlayer::m_tfLookTeam`
   (Rebel or Special Force, chosen in the team menu) gives the human model and the spawn points. Every team-aware system keeps working.
3. **Pure rules in `game_shared`** (map rule, selection count, first-zombie health, infection decision, round decision, regeneration, skill clock,
   speed factors, bot rules) with self-tests; the server applies them in `tf_zombie_server` and `CZombieMode`.
4. **Zombie classes are a table** (`tf_zombie_class::Table`, Classic first): health, speeds, hand model, player model key, sounds,
   regeneration, skill. A future class is one row plus its skill handler (`SkillKind`).
5. **The zombie's hand is the knife** with the class's hand model (no new weapon id, no loadout row, no FGD item); no p_ model while a zombie.
6. **Health over 511** gets 14 bits in `delta.lst` (max 8191, plus a clamp at 8191) and the zombie HUD number comes from a new short message.
7. **Bots** get a Zombie-match brain layer on top of the existing one: human side (hunt or hold, camp spots, grouping, distance, fire mode),
   zombie side (surprise, swarm, flee and heal, fight to death, skill).

### Module map (fork `redplane/PrimeXT`)

| Module | New / changed | Task |
|---|---|---|
| `game_shared/tf_zombie_rules.{h,cpp}` | new pure: map rule, sides, names, selection count, first-zombie health, infection, round decision, regeneration, countdown sound | .1, .2, .3 |
| `game_shared/tf_zombie_class.{h,cpp}` | new pure: the class table (Classic), skill timing | .2, .4 |
| `game_shared/tf_game_mode`, `tf_create_server`, `tf_map_vote`, `tf_handshake`, `tf_server_list` | `Mode::Zombie` (6, "zombie"), `GamePlay::Zombie`, `MapFits`, vote, `sv_tf_zombie` | .1 |
| `server/gamerules/tf_zombie_mode.{h,cpp}` | new `CZombieMode : CTeamRoundModeBase` | .1, .3 |
| `server/tf_zombie_server.{h,cpp}` | new: match flag, side and look, `Zombify`, `Humanize`, physics key, health clamp, regeneration, skill, sounds, logs `TFZOMBIE` | .1 to .4 |
| `server/player.{h,cpp}` | `m_tfLookTeam`; health message for > 255 | .1, .2 |
| `game_shared/weapons/tf_speed.{h,cpp}`, `playermove.cpp`, `client/weapon_predicting_context.cpp` | zombie factors (250 / 275), key `tfzm` | .2, .4 |
| `game_shared/weapons/knife.{h,cpp}` | hand model per class while a zombie | .2 |
| `game_dir/delta.lst` | `health` 10 -> 14 bits | .2 |
| `client/tf_zombie_hud.{h,cpp}`, `client/hud_msg.cpp`, `server/user_messages.cpp` | message `TFZombie` (phase, countdown, health, skill); countdown text, zombie health, skill bar | .2, .3, .4 |
| `menu/tf_create_server_menu.cpp`, `menu/tf_vote_menu.cpp`, `menu/tf_join_server_menu.cpp` | the fifth game play | .1 |
| `game_shared/bot/tf_bot_zombie.{h,cpp}` | new pure: hunt roll, personality drift, grouping, distance, fire mode, camp spot score (.5); phase, target, swarm, flee, last stand, skill use (.6) | .5, .6 |
| `server/bot/tf_bot_zombie_run.cpp`, `server/bot/tf_bot_zombie_server.h` | new CTfBot members for both sides | .5, .6 |
| `scripts/import-dev-assets.bat` | rows for the zombie player model copy, the hand model (`call :skin`), the TFM sounds | .2, .3, .4 |

### Cross-cutting rules

- **Multiplayer only** (Z1): `tf_zombie_server::MatchOn()` is false in single-player (`Resolve` downgrades `zombie` like every team mode). SP smoke
  check in every task's evidence.
- **Speed exception (human-named):** the Classic zombie runs at 250 u/s and 275 u/s with the skill: a second named exception to "never a CS number",
  like the ghost (P15cf.11). Derived from `tf_speed` (`kZombieClassicRunSpeed` 250, `kZombieClassicSkillSpeed` 275, factors over `kBaseMaxSpeed`);
  CLAUDE.md's speed rule gains a "Zombie exception (P15ci)" sentence.
- **Anti-wallhack (P13q)** unchanged: zombies and humans are sent by the P13q rule; bots may know positions (bots exemption).
- **Version:** no `tf_version.h` change; Zombie travels as a `tf_mode` word, an optional handshake key, a physics key, a TFMode value 6 (an older
  client draws the round HUD as team rounds) and a new user message; `delta.lst` is sent by the server.
- **Test build only:** `tf_test_zombie*`, `tf_dev_zombie_*` (for example `tf_dev_zombie_countdown`, `tf_dev_zombie_pick <player>`) are inside
  `#ifdef TF_DEV_TESTS`; the `TFZOMBIE ...` and `TFBOTZ ...` log lines are in both builds.
- **Waypoints always win (P15cb):** P15ci.5 and .6 keep `TestNavSourcePriority` passing and run their bot evidence on a map with a `.pwf`.
- **Weapon rules:** no new weapon (the hand is the knife), so no loadout row, FGD item, ballistics row or back row; the hand model obeys the melee
  animation set and `TestMeleeModelsComplete` covers every class's hand model.

### Tasks (dependency order)

| # | Folder | Depends on | Status |
|---|---|---|---|
| P15ci.1 | `p15ci1-zombie-game-play` | none | ready |
| P15ci.2 | `p15ci2-classic-zombie` | .1 | ready; cannot be finished until the human delivers `v_NANO_KNIFE.mdl` re-sequenced to the melee set (skins folder, `zombie-classic`) |
| P15ci.3 | `p15ci3-zombie-countdown-infection` | .1, .2 | ready |
| P15ci.4 | `p15ci4-zombie-skill` | .2 | ready |
| P15ci.5 | `p15ci5-zombie-human-bots` | .3 | ready |
| P15ci.6 | `p15ci6-zombie-bots` | .3, .4 | ready |

A match is playable by humans after .3; .4 adds the skill; .5 and .6 make the bots play it. .5 and .6 share `server/bot/tf_bot_brain.cpp`: build in order.

### Existing self-tests that change (Z35: confirmed by the human 2026-12-24)

| Task | Test | Change |
|---|---|---|
| P15ci.1 | `client/tf_create_server_selftest.cpp:170` | `(int)GamePlay::Count == 4` -> 5, the name list adds "Zombie" |
| P15ci.1 | `client/tf_map_vote_selftest.cpp:79, 85` | the play options of the full list / one as_ map: 4 -> 5 (Zombie last) |
| P15ci.1 | `client/tf_map_vote_selftest.cpp:161` | `kMaxPlayOptions == 4` -> 5 and `PlayOptions( { "de_x" } ).back() == Ghost` -> `Zombie` |

No other existing assertion changes: the delta.lst width, the speed factors and the bot rules enter through new constants, new keys and new
functions with defaults.

### Decisions of the human (2026-12-24)

- **Z14 (changed):** armour never prevents infection. Every zombie hit (slash or stab, any hit group, armoured or not) infects the human at once; no
  armour removal step, no helmet rule. The class table has no armour-damage field.
- **Z17 (changed):** every grenade hurts zombies, the frag grenade and the flashbang alike; the flashbang still blinds. A human's grenade never hurts a
  human.
- **Flashbang damage to a zombie (architect's decision under Z17, 2026-12-24; the human may correct it):** the existing flashbang damage, unchanged,
  no zombie multiplier: up to 15 HP (`FLASHBANG_MAX_DAMAGE`) at the blast, linear to 0 at 15 m, reduced by walls, damage kind Concussion. Armour
  (P15cd.2): concussion is never absorbed and wears nothing; a zombie has armour 0 anyway, so the rule changes nothing. Knock-back (P15cd.3):
  concussion pushes 0, so a flashbang never moves a zombie. 15 HP is 0.6 % of a Classic zombie's 2500 HP: the flashbang stays a blinding tool, the
  frag (up to 150 HP, 8 m) is the damage grenade. A zombie-only multiplier is the one change if the human wants more.
- **Bots and grenades:** human bots throw frags and flashbangs at zombies under the existing bot grenade rules (no throw with a human within the
  radius of the aim point); zombie bots step out of a live frag's radius unless in a last stand or about to hit (P15ci.5 D5.7a, P15ci.6 D6.6a).
- **Every other question:** approved as recommended; Z20 = TFM `v_NANO_KNIFE.mdl` (the human re-sequences it), Z24 = the T key, Z35 confirmed.

### Questions for the human (Z1 to Z35; answered 2026-12-24, see above)

Borrowed from the reference: Z5, Z6, Z10-Z18, Z22-Z24 (marked **[ref]**).

Scope and rules
- [x] **Z1 Single-player.** Zombie is multiplayer only (like Ghost); single-player keeps its zombie NPCs and is unchanged. *Recommended: yes.*
- [x] **Z2 Maps.** Which maps does Zombie play? *Recommended: de_, cs_ and as_ (the Team Deathmatch / FFA / Ghost rule) plus zm_ maps when
  installed; the map's mission is switched off (no C4, no VIP, bomb sites and escape zones do nothing). fy_ and aim_ no.*
- [x] **Z3 Vote.** Zombie is a fifth game play in the end-of-match vote with the same map rule (the current map first when it fits). *Recommended: yes.*
- [x] **Z4 Name.** "Zombie" in Create Server, the vote and the server list; the class shown as "Classic". *Recommended: yes.*
- [x] **Z5 Round and match [ref].** Round time 3:00 including the 20 s countdown (Create Server's round time field, default 3:00 for Zombie); no
  freeze time; the match ends by the Create Server Rounds setting (the reference: 9 wins). *Recommended: yes.*
- [x] **Z6 "Like deathmatch" [ref ZM1].** A killed zombie does not respawn in the round (Classic = ZM1); a human killed by the world (a fall) waits for
  the next round. Respawning zombies would be a later game play (ZM3). *Recommended: no respawn.*
- [x] **Z7 Winning [ref].** Zombies win when every human is infected or dead (infecting the last human ends the round); humans win when the clock
  runs out with a human alive, or when every zombie is dead after the selection (also when the last zombie leaves). *Recommended: yes.*
- [x] **Z8 Joining.** The team menu picks only the human look (Rebel or Special Force; auto-assign: the smaller look); everybody starts the round
  as a human; a player who joins during the countdown spawns as a human, later he waits for the next round. *Recommended: yes.*
- [x] **Z9 Spawn points.** A human spawns on his look team's spawn points (Rebel: info_player_deathmatch, Special Force: info_player_start); the
  reference used random CSDM spawns. *Recommended: the look team's spawns.*
  **CHANGED by the human 2026-12-24 (task P15ci.7, `p15ci7-zombie-random-spawns`): "same to team deathmatch, zombie mode will spawn player randomly. It will use the
  same spawn spot file."** Zombie spawns every player (human or zombie) at a random point of `maps/<map>.spawns.cfg` (any team column); a map with no
  usable file keeps the look-team spawns above. The look (model) is unchanged. The file copy stays the CSDM folder copy of `import-dev-assets.bat`
  (`TF_CSDM_SPAWNS_DIR`); no download (the human withdrew it the same day).

Countdown and first zombies
- [x] **Z10 Countdown [ref].** Centre text "Zombies appear in N" for 20..1; the sound `TFM_Zombie/CountDown/N.wav` for 10..1 from your CS RED folder
  (imported by `import-dev-assets.bat`, never committed). *Recommended: yes.*
- [x] **Z11 Too few players [ref].** At 0 with fewer than 2 living players, wait ("Waiting for players") and pick as soon as there are 2.
  *Recommended: yes.*
- [x] **Z12 How many first zombies [ref].** 1 (up to 8 living players), 2 (9-15), 3 (16-29), 4 (30-32), random among the living, humans and bots
  alike; the previous round's first zombies are skipped when possible. *Recommended: yes.*
- [x] **Z13 Zombie health [ref].** Classic 2500 HP (the reference's 250 u/s class); a first zombie: 2500 + 1000 per other player, at most 8000 (the
  reference's 9000 does not fit the 14-bit health of the design; 8191 is the wire limit). No armour. *Recommended: yes.*

Infection and damage
- [x] **Z14 Infection rule [ref]. ANSWER (changed): every zombie hit infects at once, armour and helmet ignored.** Asked: A zombie's hit on an armoured human removes 52 armour points and nothing else; a hit on a human with no armour
  left, or a head hit on a human without a helmet, infects at once; slash and stab alike. (Alternative: every hit infects.) *Recommended: the
  reference rule.*
- [x] **Z15 The infected's weapons.** Removed (not dropped), armour 0. (Alternative: dropped for the humans.) *Recommended: removed.*
- [x] **Z16 Infection effects [ref].** In place (same spot and view, no respawn); class health; the "infected" sound to him and an "appear" sound to
  everybody; the kill feed shows infector -> victim with the hand icon; +1 frag to the infector, no death for the victim. *Recommended: yes.*
- [x] **Z17 Grenades. ANSWER (changed): every grenade hurts zombies, frag and flashbang alike (flashbang: up to 15 HP concussion, above).** Asked: The reference blocks all grenade damage. *Recommended: frag grenades hurt zombies (P15cd.2 explosion rules), the flashbang
  blinds zombies (bots too); humans never hurt humans.*
- [x] **Z18 Knock-back.** The reference pushes zombies back hard with gunfire. *Recommended: keep the real-unit P15cd.3 knock-back (0.25 m/s at most)
  for now; a later class can name its own.*
- [x] **Z19 Score and kill cam.** The top score counts Human / Zombie round wins; +1 frag for a human who kills a zombie; a killed zombie gets the
  personal kill cam; an infection has no kill cam; the final kill cam plays when the round ends by the last zombie's death. *Recommended: yes.*

The Classic zombie
- [x] **Z20 Models.** Player model: the Zombie Plague `zombie.mdl` already imported for the NPC (also installed as `models/player/zombie/zombie.mdl`).
  Hand model: which one, ZP `v_knife_zombie.mdl` or TFM `v_NANO_KNIFE.mdl`? Either must be re-sequenced by you to the 6-sequence melee set
  (`idle`, `slash`, `draw`, `stab_start`, `stab_release`, `holster`) and placed in the skins folder as `zombie-classic`. *Recommended: v_NANO_KNIFE.*
- [x] **Z21 Hand = knife.** The zombie's hand is the knife (`weapon_knife`) with the class's hand model, no model in the third-person hand; its sounds
  are the TFM `default_zombie/Hand_*` sounds; zombies pick nothing up. *Recommended: yes.*
- [x] **Z22 Walk, crouch, jump [ref].** Run 250, walk 68.75 (silent); crouch like the ghost (54 u/s, silent) so a zombie can sneak; normal gravity
  (the reference's 0.9 not used). *Recommended: yes.*
- [x] **Z23 Healing [ref ZM3].** Needed for "flee to recover": after 3 s unhurt and standing still, +300 HP every 3 s up to his start health, with the
  TFM "regain" sound. *Recommended: yes.*

The skill
- [x] **Z24 Classic skill [ref].** Sprint to 275 u/s for 10 s, costs 500 HP (refused at 500 HP or less; bots pay too), cooldown 20 s after it ends,
  the TFM `speed_up_skill.wav` sound, a remaining-time bar; no FOV change. Key: the fire-mode key (T), which a zombie has no other use for; or a new
  bindable "zombie skill" key in Options? *Recommended: the T key, the values above.*

Shields and loadouts
- [x] **Z25 Equipment.** No shield for anybody (human loadouts lose a shield Primary, bots carry none); humans keep the rest of their loadout
  (grenades, armour) and may pick up guns; zombies only the hand. *Recommended: yes.*

Bots, human side
- [x] **Z26 Personalities.** Aggressive = Rusher, Neutral = Normal, Defensive = Careful (drawn 20 / 60 / 20 % as today). *Recommended: yes.*
- [x] **Z27 Hunting.** A hunter leaves his group to seek the zombies (towards the last seen or heard one); a holder stays with his group at its spot.
  Rolled once per round at the end of the countdown: 80 / 50 / 20 %; a holder whose group is all gone rolls once more. *Recommended: yes.*
- [x] **Z28 Neutral -> Defensive.** A Neutral bot infected in 2 rounds of the same match becomes Defensive until the map changes (Zombie matches
  only). *Recommended: yes.*
- [x] **Z29 Countdown spots.** During the 20 s human bots form groups of up to 4 and go to a camp spot: the waypoint flag "zombie-mode human camp"
  when the map's waypoints have it, else a high cover / sniper spot of the navigation mesh with few ways in. *Recommended: yes.*
- [x] **Z30 Grouped, distance, fire mode.** "Grouped" = 2 or more living humans within 6 m; a bot backs away from a zombie closer than 8 m (never off
  a ledge); alone: burst (if the weapon has it), else semi-auto, an auto-only weapon in short bursts of 2-3; grouped: full auto (if the weapon has
  it). Shotguns, pistols and snipers keep today's rules. *Recommended: yes.*

Bots, zombie side
- [x] **Z31 Surprise and swarm.** Surprise while zombies are under 40 % of the living players: pick the most isolated human, approach out of sight
  (walk or crouch, silent, within 20 m), rush at 5 m or when seen. Swarm at 40 % or more: gather out of sight near the target group (until 3 zombies
  are there or 10 s pass) and rush together. *Recommended: yes.*
- [x] **Z32 Flee and last stand.** Flee below 30 % of his start health to a spot out of every human's sight more than 15 m away (the Ghost rule), stand
  still and heal to 80 %; fight to the death when no such spot can be reached without passing within 5 m of a human, or a human is within 3 m and
  the way out is blocked. *Recommended: yes.*
- [x] **Z33 Skill use.** A zombie bot sprints whenever the skill is ready and his health after the cost stays above the flee level: for the last 15 m
  of a rush, a swarm rush and a flee. *Recommended: yes.*

Assets and tests
- [x] **Z34 Assets.** Import from your CS RED folder (dev install only, never committed): the countdown 1-10, the infected (male / female), the
  appear 1-5, SoldierWin / ZombieWin, speed_up_skill, RegainHealth and default_zombie hand sounds, plus the TFM zombie / soldier win images in the
  mission-result style. *Recommended: yes.*
- [x] **Z35 Existing tests.** Confirm the three existing self-test changes listed above (four game plays become five). *Recommended: confirm.*

### Approval

- [x] The human answered Z1 to Z35 on 2026-12-24 (relayed by the coordinator); the designs and their status are updated.

## P15cl: Ghost follow-up, more aggressive ghosts, a weaker and more active Special Force, the planted bomb (architect, 2026-12-25)

**Status: DONE (2026-12-26).** The human answered "Defaults OK" to every open question (2026-12-25) and added two round rules (P15cl.1b, P15cl.1c:
a planted bomb with every Special Force dead is an immediate Rebel win, in every bomb round). Merged: P15cl.1 tf-base-382, P15cl.1b tf-base-383,
P15cl.1c tf-base-384, P15cl.4 tf-base-386, P15cl.2 tf-base-387, P15cl.5 tf-base-388, P15cl.3 tf-base-389, P15cl.6 tf-base-390; each folder's
`implementation-plan.md` has its outcome. Original status follows. The human handed this request straight to the architect (no product-owner pass); each `p15cl*` folder has a
`description.txt` **drafted by the architect** (the product owner may reword it, and add F15cl.1 - F15cl.6 to `features.md` / `goal.md`) and an
`architecture-design.md` whose questions table must be answered first. Code read at fork `tf-base-379`, hl `6118d85`. No production code.

### Request (human, 2026-12-25, lightly cleaned up by the coordinator)

> I see the ghost is not very aggressive. I want them to be more aggressive, that means:
> 1. When a flashbang is thrown and a ghost guesses that the enemy is blinded, they will attack.
> 2. When ghosts go in a group, if a flashbang is thrown, they will be aggressive and try to attack.
> 3. A ghost who has low health will try to attack or flee: if he goes alone or with fewer teammates (than the enemy), he and his teammates will flee and
>    try to attack later.
> 4. When the bomb is planted but all ghosts die, the mission is marked as failed. It must work like the bomb-defused rule: even if all ghosts die, once
>    the bomb is planted the ghosts lose only when the bomb is defused (or presumably win when it explodes).
> 5. Special Force in Ghost game play is very powerful, their accuracy is very high. Reduce their accuracy by 30 %. I don't see them shoot to check for
>    ghosts; they just hold the gun and wait for a ghost to appear. I want them to shoot to check whether a ghost is around. If they shoot and learn
>    ghosts are around, they start attacking, but they must guess the position; they only focus fire when a ghost is running and they can see it.

### Findings from the code (why the human sees what he sees)

- Item 4: `tf_round_rules::Decide` already lets a planted bomb decide when every Rebel is dead, and its self-test pins it; no server path found that
  ends the round early. P15cl.1 reproduces it live first; the likely explanation is an unopposed Special Force bot defusing quickly.
- Item 5: the P15cf.9 "x0.5 against a ghost" is measured at 20 m; the aim error is a fixed angle, so at 2 - 10 m (where ghosts charge) a bot still hits
  almost every shot. Checking shots fire only at a cue (running footsteps or a hit), and a ghost walks silently near the Special Force (P15cf.10) and
  kills with one knife hit (P15cg.7), so a cue almost never comes: the bots wait.
- Items 1 - 3: the ghost bot reacts to a flash only through its own target's **real** blind state within 10 m (`GhostAttackSafe`), has no notion of a
  group, and flees alone by its own health and awareness (`ShouldFlee`).

### Module map (all in the fork, `game_shared/bot/tf_bot_ghost.{h,cpp}` pure rules, `server/bot/tf_bot_ghost_run.cpp` server)

| Part | Pure rules (new) | Server |
|------|------------------|--------|
| Round (P15cl.1) | none (Decide unchanged) | `tf_test_ghost bombround`, a `TFROUND rebels-dead bomb=planted` line, the fix if a cause is found |
| Aim cut (P15cl.2) | `GhostSfAimConeDeg`, `kGhostSfHitCut` 0.70 | `CTfBot::AimShot` takes the distance |
| Probe / guess / focus (P15cl.3) | `FocusFor`, `ProbeGap`, `ScoreProbePoint`, `PickProbePoint`, `ProbeShots`, `ProbeAllowed`, `GuessPoint`, `GuessBurst`, `CheckPhase::Probe` | `GhostCheckStep`, `GhostAttackFire`, perception, team cue, `tf_ghost_server::IsRunning` |
| Flash guess (P15cl.4) | `GuessBlindLeft`, `FlashChargeWorth`, `GhostApproachIn::guessBlind` | `tf_ghost_bot::OnFlashBurst` from `TF_FlashBlast`, `GhostRebelStep` |
| Groups (P15cl.5) | `GhostGroups`, `PickGroupTarget`, `GroupChargeSafe` | `tf_ghost_bot::GroupOf / GroupKnows / GroupFlashBusy` |
| Low health (P15cl.6) | `ChooseLowHealth`, `AwareFleeStays` | `OrderGroupFlee`, `OrderGroupAttack`, the revenge goal |

Cross-cutting: everything is keyed on `tf_ghost_server::MatchOn()` / `IsGhost()` (false in single-player; bots are multiplayer only), every new
behaviour logs one `TFBOT ghost-*` / `TFGHOST` line (both builds), every pure rule has a `tf_bot_selftest` test, every behaviour a live check in
`tf_test_ghostsf` / `tf_test_ghostrebel` / `tf_test_ghost` (test build). No database, no API, no new environment variable, no wire change.

### Tasks (dependency order)

| # | Folder | Item | Depends on | Status |
|---|--------|------|------------|--------|
| P15cl.1 | `p15cl1-ghost-planted-bomb-round-end` | 4 | P15f, P15az.1, P15cf.2 | awaiting L1.1 - L1.3 |
| P15cl.2 | `p15cl2-sf-ghost-aim-cut` | 5a | P15bb.3, P15cf.3, P15cf.9 | awaiting L2.1 - L2.4 |
| P15cl.3 | `p15cl3-sf-ghost-probe-fire` | 5b | P15cf.9, P15cl.2 | awaiting L3.1 - L3.7 |
| P15cl.4 | `p15cl4-ghost-flash-guess-charge` | 1 | P15cf.10, P15cj.1 | awaiting L4.1 - L4.5 |
| P15cl.5 | `p15cl5-ghost-group-flash-attack` | 2 | P15cl.4 | awaiting L5.1 - L5.5 |
| P15cl.6 | `p15cl6-ghost-low-health-group-flee` | 3 | P15cl.5 | awaiting L6.1 - L6.6 |

P15cl.1, P15cl.2 and P15cl.4 are independent of each other and may go in parallel (separate `tf/<slug>` branches); P15cl.3 follows P15cl.2 (both change
`AimShot`), P15cl.5 follows P15cl.4, P15cl.6 follows P15cl.5.

## P15cm: hostage rescue on cs_ maps (architect, 2026-12-26)

**Status: ACCEPTED by the human 2026-12-26** (every recommended default of H1 to H40 and the 8-task split; the sub-questions with no default were
settled by the architect on the conservative side, recorded in `hostage-rescue/proposal.md` section 8). Features: `hostage-rescue/features.md`;
task folders `hostage-rescue/p15cm1-*` to `p15cm8-*`, each with `description.txt` (drafted by the architect) and `architecture-design.md`.
Added 2026-12-26: P15cm.3b (`hostage-rescue/p15cm3b-hostage-nav-sources/`, H41 to H44: the hostage navigates on waypoints and on the mesh with
crouch, drop and small jump links; built after .4, before .6). Order: .1 -> .2 -> .3 -> .4 -> .3b -> (.5, .6) -> .7 -> .8; .4 and .5 both touch `tf_hostage_server.cpp`, .6 and .7 share the bot brain and manager: build in
that order. The developer starts with P15cm.1. In short: a new team-round mode `Mode::HostageRescue` (7) on `cs_` maps (`CHostageMode : CTeamRoundModeBase`, multiplayer only), one
NPC class `CNpcHostage : CNpcBase` (inherits the dead body on the floor), pure rules in `game_shared/tf_hostage_rules`, per-map memory, Special
Force rescue bots and a shared flank / distract team planner (`tf_bot_flank`, distinct routes through `ILinkCost`) also used by bomb defuse.
