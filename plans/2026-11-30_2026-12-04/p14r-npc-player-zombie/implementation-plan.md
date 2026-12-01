# P14r implementation plan: CBaseNpcPlayer and the zombie (CBaseNpcPlayerZombie, `npc_zombie`)

STATUS: IMPLEMENTED (see "Result" at the end). The human waived the intermediate approval gates for this feature on 2026-12-02 ("focus on coding, when everything finalize, I will verify"): the plan was written and the work followed at once.
Task: `plans/2026-11-30_2026-12-04/p14r-npc-player-zombie/` (`description.txt`, `architecture-design.md`, design READY). Feature F14.18. Depends on P14q (fork tag `tf-base-91`).

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p14r-npc-player-zombie` from `tf-base-91`; PR into the fork's `master`, merge (merge commit), tag **`tf-base-92`**.
- `hl` repo: branch `features/p14r-npc-player-zombie` from the latest `origin/main` (merge `3d48e6b7`); bumps the `game/primext` gitlink to `tf-base-92`, adds this plan folder, `scripts/import-dev-assets.bat`, the FGD and the evidence. PR into `main`, merge after the tests pass (standing authorization).
- Builds and runs in the separate worktree `D:\big-projects\hl-p14r` with its own `dist`; never `D:\big-projects\hl\dist\x64`; no `xash3d.exe` of anyone else is touched.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/npc/tf_npc_player.{h,cpp}` (new) | player-model NPC type table (zombie; `devplayer` in the test build), `CrouchSpeed`, `SwimSpeed`, `UpperSequence`, `ExtensionFor` |
| `game_shared/npc/tf_npc_melee.{h,cpp}` (new) | `Spec`, `Choose`, `Ready`, `ReachDistance`, `AttackName` (15 / 48 / 0.4 and 65 / 32 / 1.1) |
| `game_shared/npc/tf_npc_team.{h,cpp}` | `Party { team, faction }`, `kFactionZombie`, `Relationship( Party, Party, ... )` (the 4-argument form is unchanged) |
| `game_shared/npc/tf_npc_mission.{h,cpp}` | `NameBit`, `NameTable`, `DefaultNames()`, `ZombieNames()` (patrol = Defend), `Parse` / `Format` with a table (the old forms call the default table) |
| `game_shared/nav/tf_nav_follow.h` | `PathFollower::PrevNode()` (the start of the link it is on, for the launch counter) |
| `server/npc/npc_player.{h,cpp}` (new) | `CBaseNpcPlayer`: centred hull, model keyvalue and the missing-file rule, player animation (gait, upper body, pitch), `SetActivity`, `Killed`, `PlayUpper`, `SetDucked`, `ExecuteStyle` (jump, drop, swim, crouch), hand weapon |
| `server/npc/npc_zombie.{h,cpp}` (new) | `CBaseNpcPlayerZombie` (`npc_zombie`): melee, `SCHED_TF_MELEE`, sounds, chase refresh, obstacle attack, mission names |
| `server/npc/npc_dev_player.cpp` (new, test build only) | `npc_dev_player`, `tf_dev_npcplayer`, `tf_dev_npc_crouch`, `tf_npc_server_selftest` |
| `server/npc/npc_base.{h,cpp}`, `npc_base_ai.cpp`, `npc_base_nav.cpp` | hooks `Faction`, `MissionNames`, `ExecuteStyle`, `BreakReach`, `ChaseRefresh`; `IRelationship` with `Party`; `m_flTfFeetDepth` (saved) and `SettleCorpse` at `floor + feetDepth`; bone scans `min( 27, bone count )`; route points at origin height (`-mins.z`, 0 for the Black Ops); the chase interrupt mask gains `COND_CAN_MELEE_ATTACK1` (the Black Ops never sets it); nav queries from `FeetPos()` |
| `server/nav/tf_nav_world.cpp` | `HullProbe` uses the duck hull for an agent whose box is 36 u high (crouch links) |
| `server/npc/tf_npc_spawner.{h,cpp}` | `ModelPresent`, `SpawnPlayerNpcAt`, `tf_npc_test_zombies` (test build), `tf_npc_spawn type=`, test commands that took an NPC origin as its feet now use `FeetPos()` (`tf_npc_goto`, `tf_npc_camside [dist] [eye]`, `tf_npc_place`, `tf_npc_setpos`) |
| `client/tf_npc_ground_draw.cpp` | the draw-only grounding measures from the feet (`origin.z + curstate.mins[2]`) |
| `client/tf_npc_selftest.cpp` | new groups `TestNpcPlayerTypes`, `TestNpcPlayerAnim`, `TestNpcMelee`, `TestNpcFaction`, `TestMissionNames`; no existing check edited |
| `TACTICAL_FORCE.md` | new section "Player-model NPCs and the zombie (P14r, tf-base-92)" |
| hl: `scripts/import-dev-assets.bat` | 22 zombie rows (`TF_ZOMBIE_DIR`), 208 files in total |
| hl: `content/tactical-force/tactical-force-cs.fgd` | `npc_zombie` point class and a header comment line (CRLF kept) |

No new weapon (no weapon data file, no back-weapon file, no ground row): the zombie has none; `npc_dev_player` uses the existing weapons. No database. New environment variable: `TF_ZOMBIE_DIR` (script only, optional, documented in the script header).

## Tests

- Test build, `tf_npc_selftest`: `TestNpcPlayerTypes` (rows, abilities 0x5F, speeds, faction, lookups, `At` clamp, `CrouchSpeed`, `SwimSpeed`, the Black Ops table still one row), `TestNpcPlayerAnim` (every action x stance, null / empty / small buffer, `ExtensionFor` of every registry row against the literal list), `TestNpcMelee` (every `Choose` branch, `SpecOf`, `Ready`, `ReachDistance`, timers, the one-in-three share), `TestNpcFaction` (every cell of the table, the 4-argument overload), `TestMissionNames` (zombie parse and format, the default table unchanged).
- Test build, `tf_npc_server_selftest`: the class tree (`CreateEntityByName`), `npc_blackops` still a `CNpcHuman`, `npc_dev_player`; plus the compile-time `static_assert`s.
- **Existing tests touched: none.** `TestNpcTypes` (one row) holds because the zombie has its own table.
- In-game evidence (test build, own worktree and dist; `evidence/`): see `evidence/README.md`.

## Deviations from the design (flagged)

1. **Walking.** The design walks the monster route and only flies jump / drop / swim by velocity. On de_dust2_cz the stock monster walk stops at the wall corners the waypoint links run along (the Black Ops too: 92 `Failed to move` lines for three of them),
   so a zombie reached the host almost never. `CBaseNpcPlayer` now takes the waypoint walk itself (`WalkToward`: the desired direction, then 25 / 50 / 80 degrees to either side, like a bot sliding along a wall), hops onto a node 18 to 46 u above its feet,
   and learns a link the engine still refuses (`TFNPC blocked`, the P14b stuck report plus a 30 s own blacklist). The route window starts at the follower's current node. The Black Ops keeps the stock walk.
2. **Route points at origin height** (`floor + -mins.z`; 0 for the Black Ops): the stock `CheckLocalMove` rejects a route point more than 64 u below the origin, which a centred origin on a 40 u step down would be.
3. **Map keyvalues `team`, `health`, `max_health`, `model`** are entvars keys applied by the engine before `KeyValue`; `CBaseNpcPlayer::Spawn` reads them. (The P14d `CNpcBase::KeyValue("team")` / `("max_health")` were never called for a map entity; untouched.) A `team` of 0 cannot be set by a map.
4. **Renderer:** `StudioClientEvents` fires the frame-0 event once per (re)start of a sequence for a non-player entity with a centred hull (`gl_studio_draw.cpp`, `gl_studio.h`): without it the 5001 muzzle flash of the player model never fired for an NPC.
   The first-person and player paths are untouched.
5. **Corpse:** `SettleCorpse` repeats the rest move (at most 4 passes) for a centred-origin body; the single P14o move left a zombie 14 to 24 u into a ramp or a stair. Black Ops: the single move, as before.
6. **Test commands** that took an NPC origin as its feet take `FeetPos()` now (`tf_npc_goto`, `tf_npc_place`, `tf_npc_setpos`), `tf_npc_camside [dist] [eye height]`; the dead-body camera uses the floor point under the body.
7. `HullProbe` picks the duck hull from the agent's box height (36 u) instead of a new parameter; `PathFollower` gained `PrevNode()` / `CurrentNode()`.
8. `tf_npc_server_selftest`, `npc_dev_player` and the commands `tf_dev_npcplayer`, `tf_dev_npc_crouch` live in `npc_dev_player.cpp` (test build only).

## Result (2026-12-02)

- Fork: branch `tf/p14r-npc-player-zombie` (PR to `redplane/PrimeXT`, tag `tf-base-92`); hl: `features/p14r-npc-player-zombie`. Both x64 builds clean (`scriptsuild-game.bat x64 test` and `x64`).
- Existing tests touched: none. `tf_npc_selftest` 310 -> 371 (five new groups, 61 checks), `tf_npc_server_selftest` 8, the other 11 groups unchanged and passing.
- Evidence and tables: `evidence/README.md` (index, observations), `selftests.txt`, `melee-stats.txt`, `death-on-floor-table.txt`, `bo-regression-table.txt`, `log-excerpts.txt`, `shots/`, run configs in `cfg/`.
- FGD: `npc_zombie` point class and a header comment line (CRLF kept). Import script: 22 rows, `TF_ZOMBIE_DIR`, 208 files. No database, no weapon, no back-weapon / ground data file.
- Open: a corpse first seen after its death can be drawn standing (first zombie of a session), swim not shown (no water map), two legs of the navigation run did not reach the host in 30 s, sounds not listened to; see `evidence/README.md`.
