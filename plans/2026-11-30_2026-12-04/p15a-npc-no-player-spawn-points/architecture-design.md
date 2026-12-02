# P15a — No human NPC at player spawn points; Black Ops only by a test-build command: architecture design

- **Task:** P15a (`plans/2026-11-30_2026-12-04/p15a-npc-no-player-spawn-points/`). Feature ID **F15.1**.
- **Depends on:** nothing new. Touches the P14c spawner, P14g break trial, P14r zombie / devplayer spawns, P14e test-build split.
  Fork branch `tf/p15a-npc-no-player-spawn-points` from the latest `tf-base-N` (tf-base-110 or later when work starts); hl branch
  `features/p15a-npc-no-player-spawn-points`. Independent of P15b to P15f (can run in parallel).
- **Status: READY** (Q-A1 and Q-A2 answered by the human on 2026-12-03, both as proposed; the deletion of `TestSpawnRule` is confirmed).
- **Author:** architect agent, 2026-12-03. No production code. Code read at fork tag `tf-base-110`.

## 0. Questions (answered by the human 2026-12-03)

| # | Question | Answer |
|---|---|---|
| **Q-A1** | **Existing test that must change.** `TestSpawnRule` (`client/tf_npc_selftest.cpp:164-186`, called at `:1115`) checks `tf_npc_spawn_rule::TestSpawnClass` (the "spawn NPCs on the player spawn class the rules do not use" rule) and `PickDistinct` (distinct spots for the auto pass). Both functions lose their only caller. | **[human] as proposed:** delete `TestSpawnClass`, `PickDistinct`, `tf_npc_spawn_rule.{h,cpp}` and `TestSpawnRule`. |
| **Q-A2** | **Command name.** The human asked for `tf_dev_*` naming. Today the command is `tf_npc_spawn` (already test-build only, like every other `tf_npc_*` command: `_killall`, `_info`, `_goto`, ...). | **[human] as proposed:** rename to **`tf_dev_npc_spawn`** (same arguments), keep `tf_npc_spawn` as an alias printing `tf_npc_spawn is now tf_dev_npc_spawn` once, until the end of the sprint, then remove. The other `tf_npc_*` test commands keep their names (they do not spawn). |

## 1. Goal

No NPC is ever placed on an `info_player_start` or `info_player_deathmatch` (in either build, SP or MP); a Black Ops (or any NPC type) is
created only by the test-build console command, in front of a player.

## 2. Findings (where the code does it now)

Both classes are used, depending on the rules ("the spawn class the rules do not use"):

- `game_shared/npc/tf_npc_spawn_rule.cpp:13-16` `TestSpawnClass( deathmatch )`: multiplayer -> `info_player_start`, single-player ->
  `info_player_deathmatch`.
- `server/npc/tf_npc_spawner.cpp`:
  - `PlayerSpawnSwapSource` (`:58-72`), the only `INpcSpawnSource`.
  - `CNpcSpawnerEntity` (`tf_npc_manager`, `:107-239`), created by `tf_npc_spawner::LevelInit()` (`:419-426`, called from
    `server/client.cpp:769` at every level activation). One second after the level starts, **`PopulateAll`** (`:178-230`) spawns
    `tf_npc_test_count` (**default 4, registered in both builds**, `:28`) Black Ops plus `tf_npc_test_zombies` zombies on distinct free spots
    of that class; **`Poll`** (`:145-176`) respawns a dead one on a random spot after `tf_npc_test_respawn` seconds (default 0 = off).
    So **the real game spawns 4 Black Ops on every map with waypoints today** (both builds).
  - `Spawn_f` (`tf_npc_spawn`, test build, `:446-519`): in front of the host; **with no host it falls back to a free spot of the same
    class** (`:498-513`).
  - `Trial_f` / `TrialFrame` (`tf_npc_break_trial`, test build, `:804-890`): each trial spawns a Hunt NPC on the **first
    `info_player_deathmatch`** (`:872`).
- No other code places an NPC on a player spawn (checked: `git grep info_player_` in `server/`, `client/`, `game_shared/`; `player.cpp`
  and `spectator.cpp` use them for players only).

## 3. Design

| # | Decision |
|---|---|
| D1 | **The automatic spawn pass goes, in both builds.** Remove `PopulateAll`, `Poll`, `PlayerSpawnSwapSource`, `INpcSpawnSource` (header), `FeetOf`'s spawn-spot use, `tf_npc_spawner::LevelInit` creating the entity, and the cvars that only fed it: `tf_npc_test_count`, `tf_npc_test_respawn`, `tf_npc_test_zombies`. |
| D2 | **Old saves:** keep `LINK_ENTITY_TO_CLASS( tf_npc_manager, ... )` with a stub class whose `Spawn` and restore do `UTIL_Remove( this )` (an SP save made before P15a restores the entity; it must load without an error and do nothing). Its datadesc keeps the `m_fDone` field name so the restore does not warn. |
| D3 | **Command (test build only).** `tf_dev_npc_spawn [count] [weapon-code] [side] [team=<n>] [min=] [max=] [reserve=] [dist=] [mission=] [type=blackops|zombie|devplayer]`: the arguments of today's `tf_npc_spawn`, unchanged. Alias per Q-A2. |
| D4 | **Anchor player.** The NPC appears in front of the **host** (client 1 on a listen server) exactly as today (trace, `FreeFeetNear`). With no host (dedicated server, rcon), the anchor is the **lowest-index connected living player**; with none, the command refuses: `TFNPC spawn refused: no player to spawn in front of`. The spawn-spot fallback is removed. |
| D5 | **Break trial** (`tf_npc_break_trial <n> [x y z]`, test build): the NPC appears at the given point, else at the point the host looks at (trace 4096 u, feet = the hit point stepped back 40 u, `FreeFeetNear`), never on a player spawn. The P14g "host standing elsewhere" procedure is unchanged (the operator looks at the far place first). Log `TFNPC breaktrial: no free spot near <xyz>` when nothing fits. |
| D6 | **Kept in both builds:** `tf_npc` (0 = refuse every spawn, including the command), the behaviour settings (`tf_npc_reaction`, `_defend_radius`, `_hunt_after`, `_sniper_sight`, `_break*`, `_corpse_time`), `tf_npc_test_mission` (default mission of command-spawned NPCs). NPCs placed by a map (`npc_blackops`-style entities, `npc_zombie` with the FGD entry) still spawn: the request is about player spawn points, not map-placed NPCs. |
| D7 | **Real build:** no NPC appears unless a map places one; there is no console command to create one (the command is test-build only). `TF_MonsterAllowed` is unchanged. |
| D8 | SP/MP parity: the same code path; the only SP/MP difference removed is `TestSpawnClass( IsDeathmatch )`. |

Log lines (both builds where the code exists): `TFNPC spawn ...` (unchanged per NPC). Removed: `TFNPC spawn pass ...`, `TFNPC spawn skipped: tf_npc is 0`
/ `no waypoints` of the pass (the command keeps its own `refused` lines).

## 4. Database / API / environment

- Database changes: none. API changes: none (no HTTP; console command contract in D3).
- Environment variables: none. Cvars removed: `tf_npc_test_count`, `tf_npc_test_respawn`, `tf_npc_test_zombies` (an old `config.cfg` / `game.cfg`
  line setting them prints the engine's "unknown command" once; harmless).

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `server/npc/tf_npc_spawner.cpp` | D1-D5: remove the pass, the respawn poll, the source class, the three cvars; stub `tf_npc_manager`; command rename + alias; anchor player; break-trial spot. |
| `server/npc/tf_npc_spawner.h` | remove `INpcSpawnSource` and `LevelInit` (or keep `LevelInit` empty if other code calls it: it is called only from `server/client.cpp:769`, remove that call too); update the `RegisterCvars` comment. |
| `server/client.cpp` | drop the `tf_npc_spawner::LevelInit()` call (`:769`). |
| `game_shared/npc/tf_npc_spawn_rule.{h,cpp}` | delete (Q-A1), remove from `server/CMakeLists.txt` and `client/CMakeLists.txt` source lists. |
| `client/tf_npc_selftest.cpp` | delete `TestSpawnRule` and its call (Q-A1). |
| `TACTICAL_FORCE.md` | NPC section: the spawner paragraph (lines ~742-753) rewritten: no automatic NPCs, `tf_dev_npc_spawn` (test build), break trial spot; the cvar list. |
| hl: `plans/.../p15a-.../implementation-plan.md` | developer. |

## 6. Tests to define

All in the test build (`TF_DEV_TESTS`), run through the existing `tf_npc_selftest` client command and a logged run.

| File | Test | Covers |
|---|---|---|
| — | no new pure self-test | the removed code held the only pure logic of the pass (`TestSpawnClass`, `PickDistinct`); what remains is engine-bound (traces, entity creation), so the proof is the logged runs below. |
| logged run (test build) | `de_dust2_cz` SP and a 2-client listen server, `developer 1`: **no** `TFNPC spawn` line during 60 s after map start (both); `tf_dev_npc_spawn 2` -> two `TFNPC spawn` lines, both NPCs in front of the host (screenshot); `tf_npc_spawn 1` -> the alias line + one NPC; `tf_npc 0` then `tf_dev_npc_spawn` -> `refused`; dedicated-style check: run `tf_dev_npc_spawn` from the server console of a listen server with the host dead -> spawns in front of the lowest living player or refuses. |
| logged run (test build) | `tf_npc_break_trial 3` looking at a far floor -> 3 trials, no `info_player_deathmatch` line, summary line. |
| logged run (test build) | NPC death rule (CLAUDE.md): kill one command-spawned Black Ops standing and one crouched; side screenshots show both bodies on the floor; `TestCorpse*` self-tests still pass. |
| real-build smoke | `de_dust2_cz` SP and listen server: no NPC appears, `tf_dev_npc_spawn` / `tf_npc_spawn` are unknown commands, no `Host_Error`. |
| SP save | save in SP after spawning 1 NPC, load: the NPC is restored, no second NPC; load an SP save made before P15a (from `dist` of tf-base-110): loads, no NPC added, no restore warning. |

**Existing tests that must change:** `TestSpawnRule` is deleted (Q-A1, **confirmed by the human 2026-12-03**).

## 7. Contract

```cpp
// server/npc/tf_npc_spawner.h (after P15a)
namespace tf_npc_spawner
{
void RegisterCvars( void );	// both builds: tf_npc + behaviour settings; test build adds the commands
bool Enabled( void );
// unchanged: SpawnAt(...), SpawnOne(...), SpawnPlayerNpcAt(...), the setting accessors
}
// removed: class INpcSpawnSource, LevelInit(), LevelShutdown() (if empty), tf_npc_spawn_rule::*
```

## 8. Done when

Clean x64 builds (real and test); `tf_npc_selftest` passes; the logged runs of section 6 show no NPC without the command and the command
working; the real-build smoke run has no NPC and no `Host_Error`; TACTICAL_FORCE.md updated; fork PR merged and tagged, hl gitlink bumped.
