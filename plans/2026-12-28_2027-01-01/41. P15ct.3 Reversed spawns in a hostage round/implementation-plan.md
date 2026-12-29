# P15ct.3 Reversed spawns in a hostage round - implementation plan

Task 41, feature F24. Design: `architecture-design.md` (confirmed, approved by the human 2026-12-29). Multiplayer only. No database, no new environment variable, no wire change.

## Branch / PR plan

- Worktree: new git worktree `D:\big-projects\hl-p15ct3` on `hl` branch `features/p15ct3-reversed-spawns` (from `main`); its own PrimeXT checkout inside the worktree on `tf/p15ct3-reversed-spawns` (from the latest `tf-base-N` tag, currently `tf-base-445` or later). Its own `dist` (`hl-p15ct3\dist\x64`), `.tools`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`. Never the main checkout's `game/primext` or `D:\big-projects\hl\dist\x64`. After creating or removing the worktree I check `core.worktree` of the main checkout's `game/primext` and restore it if changed.
- PR 1 in `redplane/PrimeXT` (base `master`), merge, tag `tf-base-N+1` (N+1 taken at merge time: tasks 39 and 40 also tag, so I rebase and re-tag on the then-latest tag). PR 2 in `hl` (base `main`): gitlink bump, committed spawn files, evidence, this plan. Merged by me after tests pass (merge commit), no deletion of branches.

## Changes

PrimeXT (`game/primext/`):

Create
- `game_shared/tf_hostage_spawn.h`, `.cpp`: pure module from design D3 (`NearZone`, `Allowed`, `Collect`, `ThinOut`, `LastSource`, `WantMore`, `SourceName`, `Point`, `Source`, constants) plus `SpawnClassFor( Mode, hostagesOnMap, rebelPointsBuilt, Team )`.
- `server/tf_hostage_spawn_server.h`, `.cpp`: `Clear`, `EnsureBuilt` (once per map, one rebuild when the nav graph appears later), `SpawnClass`, `Count`, `SourceOf`, `ZoneDistance`, `ApplySpawnView`; hidden `tf_hostage_spawn_point` entity; file reading via `pfnLoadFileForMe` + `tf_spawn_file::Parse`; nav points from `tf_nav_world::Graph()` (waypoints always win; this module reads no nav file itself); `TFHOSTAGE spawns ...` log; test-build commands `tf_dev_hostage_spawn_add/_list/_clear/_save/_draw` under `#ifdef TF_DEV_TESTS`.

Change
- `server/gamerules/tf_mode.h`: `ITfGameMode::SpawnClassFor` (default `tf_teams::SpawnClass`).
- `server/gamerules/tf_team_mode.h/.cpp`: `GetPlayerSpawnSpot` uses `SpawnClassFor` (team class and the other-team fallback); `virtual SpotStart`, used by `PickSpot`.
- `server/gamerules/tf_hostage_mode.cpp`: `Swapped()` (`RecordCount() > 0`), `SpawnClassFor`, `SpotStart` (random for Rebels), `GetPlayerSpawnSpot` (`EnsureBuilt`, developer-2 `TFHOSTAGE spawn` line), `Clear` in the constructor.
- `server/gamerules/gamerules.cpp`: apply a hostage file point's view (`ApplySpawnView`).
- `server/tf_hostage_server.h/.cpp`: D2 comment only on the fallback zone (stays `info_player_start`); new accessors `Zones( out, cap )`, `RecordOrigins( out, cap )`.
- `server/bot/tf_bot_chat_server.cpp`, `server/tf_intermission_server.cpp`: use `mode->SpawnClassFor`.
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: add the new sources to the explicit lists.
- `client/tf_mode_selftest.cpp`: new tests (below). `server/tf_hostage_test.cpp`: stage `spawns [rounds]`, `spawns-cam rebel|sf`.
- `TACTICAL_FORCE.md`: the spawn rule in "Hostage rescue on cs_ maps" and the hostage file in "Spawn point files (P15bk.1)". (CLAUDE.md / agent wiring text and the full rule text: task 44, not here.)

`hl`:
- Create `content/tactical-force/maps/<map>.hostage-spawns.cfg` for cs_siege, cs_italy, cs_italy_cz, cs_militia, cs_militia_cz, cs_office, cs_office_cz, cs_estate, cs_downed_cz (and any other installed cs_ map where sources 2-3 give fewer than 8 points or poor places, judged from screenshots); own coordinates only. First check the build's content copy installs them and the path is not git-ignored.
- `game/primext` gitlink bump; this plan; evidence (screenshots small, log excerpts) in the task folder.
- FGD: not touched (no weapon, no new level entity; `tf_hostage_spawn_point` is hidden and not in the FGD).

## Files shared with the parallel tasks 39 (bot fire) and 40 (armour), and with 42/43

- Tasks 39 and 40 touch none of my source files (39: `server/bot/*`, `tf_bot_selftest`, `tf_version.h`; 40: armour, ballistics, registry, `tf_hitbox_debug`, shield server). Real overlaps:
  - `game/primext` gitlink / the PrimeXT `master` and its `tf-base-N` tags: all three tag; I rebase and take the next free tag at merge.
  - `server/CMakeLists.txt` (and `client/CMakeLists.txt`): only if the others also add files (one-line list additions; conflicts trivial).
  - `TACTICAL_FORCE.md`: different sections, possible textual neighbour conflicts.
  - `plans/2026-12-28_2027-01-01/features.md` (the human's uncommitted change): I do not edit it.
  - `game_shared/tf_version.h`: never changed by me.
- Later tasks 42 and 43 (not parallel) share `server/tf_hostage_server.h` and `server/bot/tf_bot_hostage_test.cpp` with me only for the accessors I add.

## Test cases

`client/tf_mode_selftest.cpp`
- `TestHostageSpawnSources` (new): `NearZone` at 24.9 m (in) / 25.1 m (out) flat, 2.9 m (in) / 3.1 m (out) above the top and below the bottom, exactly on the box edge; `Allowed` refuses inside a brush zone, a point zone (128 u box), a spawn-fallback cylinder, within 1.9 m of a hostage, accepts 2.1 m; `Collect` file points first, `WantMore` stops at 8, skips a point within 64 u of a kept one, respects `cap`, `requireNear` false/true; `ThinOut` 95 u apart -> one, 97 u -> both, order kept; `LastSource` for the four sources and None; `SourceName` for every value; CT source without `NearZone`; cs_assault case (every CT point inside a fallback zone -> `Collect` returns 0).
- `TestSpawnClassFor` (new): hostage mode with hostages -> SF `info_player_deathmatch`, Rebel `tf_hostage_spawn_point` (or `info_player_start` when none built); hostage mode without hostages -> `tf_teams::SpawnClass`; Default bomb defuse, Team Deathmatch, Free For All, Zombie, VIP, classic -> `tf_teams::SpawnClass` both teams; Unassigned -> `tf_teams::SpawnClass( Unassigned )`.
- Existing `TestSpawnPick`, `TestSpawnFile*`, `TestNavSourcePriority` (`tf_navmesh_selftest.cpp`) and all others: untouched, must pass.

`server/tf_hostage_test.cpp`, `tf_test_hostage spawns [rounds]` (test build): per restarted round, every living Rebel within 25 m flat of a zone (or on an `info_player_start` point when source is `ct-spawn`), never in a zone, never within 2 m of a hostage; every living SF at an `info_player_deathmatch` point; no two players within 32 u; Rebel starts differ between rounds; prints `TFHOSTAGETEST multiplayer spawns: ok|FAIL ...`.

Evidence runs (test build, `TF_EXPECT_KIND=test`, 5 v 5 bots + host, multiplayer Default): cs_office, cs_italy, cs_assault, cs_siege, cs_militia_cz with screenshots of both starts and the `TFHOSTAGE spawns` line each (at least one `rebel=zone-file`, at least one `nav-source=waypoints`); a Ghost round on a cs_ map; hostage mode on a map with no hostage (`swap=0`); a Team Deathmatch map (unchanged); a late joiner and a team switch in a hostage round; real-build smoke run (`scripts\smoke-map.bat`, no `Host_Error`). Clean x64 real and test builds.

## Existing tests touched

None modified or deleted. New tests are added to the existing `tf_mode_selftest.cpp` and `tf_hostage_test.cpp` files (additive).

## Database impact

None (no DBML). Environment variables: none. Open assumptions: the spawn-file `content/` copy path check, and that `tf_nav_world::Graph()` exposes floor points and node flags as the design assumes (if not, I stop and report).

## Addendum A (2026-12-29, approved with the human's requirement; architecture-design.md "ADDENDUM A")

Folded into the implementation, replacing the parts of the plan above that it supersedes:
- Source 3 is no longer "navigation points": the generator (`tf_hostage_spawn::SelectGenerated`, `Plan`, header/CRC functions in `game_shared/tf_hostage_spawn.{h,cpp}`; traces, reachability and the file write in `server/tf_hostage_spawn_server.cpp`) adds nodes + random ring samples up to 12 points when files and CSDM give fewer than 8, and writes `maps/<map>.hostage-spawns.cfg` (`kind=generated`, map and zone CRC, regenerated when stale; hand files never overwritten). `Source::ZoneNav` -> `ZoneGen` (`zone-gen`); `file-kind=` and the `TFHOSTAGE spawngen` line added.
- New tests: `TestHostageSpawnGenerate` (header round trip and stale cases, `GeneratedFileValid`, `Crc32`, `SampleRing`, `SelectGenerated`, `PlanBuild`); stage `tf_test_hostage spawngen` (missing -> generated file, reload reads it, stale map regenerates, hand file kept); test-build commands `tf_dev_hostage_spawn_regen [force]` and `_gen_dryrun`; `_save` writes the `kind=hand` header.
- Committed spawn files: only where the generated points look poor in screenshots (cs_siege checked); the generator makes them at first load otherwise.
