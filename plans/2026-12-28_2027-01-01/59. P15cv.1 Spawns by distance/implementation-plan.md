# P15cv.1 Spawns by distance - implementation plan

Task 59, feature F40. Design: `architecture-design.md` (final, approved 2026-12-31; the existing self-test changes it lists are approved). Base: PrimeXT `tf-base-469` (tasks 60, 61 merged).
Branches: PrimeXT `tf/p15cv1-spawns-by-distance` (PR into `master`, the next free `tf-base-N` at merge time after a fetch and rebase: task 62 builds in parallel), `hl` `features/p15cv1-spawns-by-distance` (gitlink bump, plan, evidence). Own worktree and dist (copied from the main checkout, never used in place).

## Changes (PrimeXT, `game/primext`)

- `game_shared/tf_hostage_spawn.{h,cpp}`: `Source::MapSpawn`; `NearZoneWithin`; `SpawnClassFor( ..., sfSwapped, team )`; `kKeepRouteM`, `SwapSf`, `Band`, `BandFor`, `BandName`, `Metrics`, `BandOk`, `StepOf`, `ChooseStep`, `RouteDistances` (Dijkstra over `tf_nav::Graph`); file header v2 (`kFileVersion`, `step`, `swap`, `stale-swap`); `SampleRing` outer radius parameter; `kGenSamples` 384.
- `server/tf_hostage_spawn_server.{h,cpp}`: the swap decision, the route tables, `MeasureAt`, the band-step build loop, `SfSwapped`, `SfRouteM`, `BandStep`, `SfSpawnCount`, `Measure`; the last resort uses the class Special Force do not use; log line `TFHOSTAGE spawns swap= route= keep= band=`; test-build `tf_dev_hostage_spawn_keep`.
- `server/gamerules/tf_hostage_mode.cpp`: `SpawnClassFor` passes `SfSwapped()`.
- `server/tf_hostage_test.cpp`: stage `spawns` checks the band and the decision.
- `TACTICAL_FORCE.md`: the spawn paragraph. (`CLAUDE.md` and the agent wiring text: task 64.)

## Tests

`client/tf_mode_selftest.cpp`: new `TestHostageSpawnBand` (steps, every limit at its edge, swap, StepOf, ChooseStep, RouteDistances on a graph, NearZoneWithin); changed `TestSpawnClassFor` (swapped and kept), `TestHostageSpawnGenerate` header and validity (v2, step, swap, stale-swap). In game: stage `spawns`, about 3 natural rounds on 1-2 cs_ maps.

## Existing tests touched

`TestSpawnClassFor` (signature), `TestHostageSpawnGenerate` (header version 2, `stale-version` for v1): forced by H121 and H122, approved with the design.

## Not in this task

Rebel bot behaviour (63), minimap (62), documents (64). No database, no environment variable.
