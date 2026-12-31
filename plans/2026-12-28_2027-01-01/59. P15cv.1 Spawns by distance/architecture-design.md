# P15cv.1 Spawns by distance - architecture design

- **Task:** 59, P15cv.1, feature F40. Decisions H121, H122 (`hostage-rescue-p15cv/goal.md`, approved 2026-12-31). Replaces H81-H86 and H113 (P15ct.3: always swapped, Rebels within 25 m of a zone).
- **Code read:** PrimeXT `tf-base-469`: `game_shared/tf_hostage_spawn.{h,cpp}`, `server/tf_hostage_spawn_server.{h,cpp}`, `server/gamerules/tf_hostage_mode.cpp`, `server/nav/tf_nav_world.h`, `game_shared/nav/tf_nav_graph.h`, `server/tf_hostage_server.h`, `client/tf_mode_selftest.cpp`, `server/tf_hostage_test.cpp`.
- **Scope:** multiplayer hostage rounds; single-player unchanged. No wire change, no engine change, no new setting.
- **Branches:** PrimeXT `tf/p15cv1-spawns-by-distance`, `hl` `features/p15cv1-spawns-by-distance`. Own worktree and dist.

## Goal

Special Force start at their own spawns unless those are too far (by walking route) from the hostages; the Rebels start in a band around the rescue zones, away from the zone and out of sight of Special Force.

## Design

### D1 - the swap decision (H121)

- `tf_hostage_spawn_server::Build` (once per map at the first hostage-round spawn, as today): from the nodes nearest to every hostage record a multi-source Dijkstra (`tf_hostage_spawn::RouteDistances`, pure, in `game_shared`, player abilities, `Link::distance`) gives every node its route length to the nearest hostage. Each `info_player_start` (Special Force's own spawn) is mapped to its nearest reachable node; the average of `route + offset` over the spawns that have a route is the **route**.
- `tf_hostage_spawn::SwapSf( haveRoute, avgM, keepM = 60 )`: swapped when no spawn has a route (no graph, no node) or the average is over 60 m. Waypoints win as always: the graph is `tf_nav_world::Graph()`, which `tf_nav_source::Choose` filled; this module reads no file.
- If the mesh is still being built, Special Force are swapped provisionally and the existing rebuild-when-ready path builds again (log `provisional=1`, then `why=nav-ready`).
- One routing pass costs a few milliseconds (a graph has at most 4096 nodes) and uses none of the per-frame `FindPath` budget.

### D2 - the spawn class

`SpawnClassFor( mode, hostagesOnMap, rebelPointsBuilt, sfSwapped, team )`: Special Force `info_player_start` (kept) or `info_player_deathmatch` (swapped); the Rebels the built points, else the class Special Force do not use. Every other mode and `Unassigned`: `tf_teams::SpawnClass`. `CHostageMode::SpawnClassFor` passes `tf_hostage_spawn_server::SfSwapped()`.

### D3 - the Rebel band (H122)

- Per candidate point `Metrics { zoneRouteM, sfRouteM, sfFlatM, hostageM, sfSight }`: the zone route comes from a Dijkstra from the nodes inside a rescue zone (and the node nearest to each zone point), the Special Force route from a Dijkstra from the Special Force spawns in use, the straight distances and a world trace (`ignore_monsters`, eye to eye) for the sight. With no graph the zone route is the straight line to the zone box and the Special Force route the straight line.
- `BandOk( Band, Metrics )`; `BandFor( step )`: step 0 = 15-40 m of zone route, 30 m from Special Force (route and straight line), out of sight, 20 m from every hostage; step 1 = Special Force distance 20 m; step 2 = zone band 10-60 m. The steps are nested, `StepOf( Metrics )` is the lowest step a point fits (`Allowed`: never in a zone with its 16 u margin, never within 2 m of a hostage, still applies).
- Sources, as P15ct.3, but each point judged by the band instead of "within 25 m": our file (a valid generated file is used at the step it was written for; a hand file's points that fit), the CSDM points, then generated points (navigation nodes whose zone route is in the widest band and random floor samples in a ring out to 60 m, accepted by the band of the step being tried through the `SelectGenerated` accept callback), then, only when fewer than 8 exist, the map's spawns of the class Special Force do not use (`ct-spawn` when swapped, `map-spawn` when kept).
- The build tries steps 0, 1, 2 in turn and stops at the first with at least `kMinPoints` (8); when none reaches 8 `ChooseStep` takes the last step that has any points. Log `TFHOSTAGE spawns swap=<0|1> route=<m> keep=60 ... band=<default|sf-gap-20|wide-band> ...`.
- Generated file: header v2 adds `step=` and `swap=`; a v1 file or one written for the other swap decision is stale (`stale-version`, `stale-swap`) and regenerated; a hand file is never rewritten.

### D4 - tests

Pure rules in `client/tf_mode_selftest.cpp` (`TestHostageSpawnBand`, changed `TestSpawnClassFor`, the header and validity tests of `TestHostageSpawnGenerate`); in game the stage `tf_test_hostage spawns` (test build) checks every Rebel against the band of the step used and every Special Force player against the class of the decision; the test-build command `tf_dev_hostage_spawn_keep <m>` changes the 60 m limit to show the kept and the swapped case on one map.

## Database / API / environment

None.
