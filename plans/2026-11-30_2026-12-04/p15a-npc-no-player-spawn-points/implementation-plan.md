# P15a implementation plan: no human NPC at player spawn points; Black Ops only by a test-build command

- **Task:** `plans/2026-11-30_2026-12-04/p15a-npc-no-player-spawn-points/` (F15.1). Design: `architecture-design.md` (READY; Q-A1 and Q-A2 answered by the human 2026-12-03).
- **Phase:** plan only. Nothing is coded until the human approves this file.
- **Code read at:** fork tag `tf-base-112` (the submodule is at `tf-base-112`, newer than the design's `tf-base-110`; line numbers below are `tf-base-112`).
- **Database:** no change (no database, no diagram). **Environment variables:** none. **Cvars removed:** `tf_npc_test_count`, `tf_npc_test_respawn`, `tf_npc_test_zombies`.
- **FGD / back-weapon / ground data:** not touched (no weapon is added).

## 1. Changes

### Fork `redplane/PrimeXT` (branch `tf/p15a-npc-no-player-spawn-points` from the latest `tf-base-N`)

| File | Change |
|---|---|
| `server/npc/tf_npc_spawner.cpp` | see 1.1 |
| `server/npc/tf_npc_spawner.h` | delete `class INpcSpawnSource`; delete `LevelInit()` and `LevelShutdown()` (both become empty); rewrite the file-header comment (no automatic spawn) and the `RegisterCvars` comment (`tf_npc` + behaviour settings; test build adds the commands); keep `SpawnAt`, `SpawnOne` (see 1.1 note), `SpawnPlayerNpcAt`, `Enabled`, the setting accessors and `TrialFrame` |
| `server/client.cpp` | remove `tf_npc_spawner::LevelShutdown();` (line 725) and `tf_npc_spawner::LevelInit();` (line 769) |
| `game_shared/npc/tf_npc_spawn_rule.h`, `.cpp` | **delete** (Q-A1). The CMake files use `file(GLOB ...)` on `game_shared/npc/*.cpp` (server `:105`; the client list is checked when coding), so no list edit is needed; a clean CMake re-configure is required after the delete |
| `client/tf_npc_selftest.cpp` | **delete** `TestSpawnRule` (lines 164-186), its call in `NpcSelfTest_f` (`:1115`) and the `#include "npc/tf_npc_spawn_rule.h"` (`:18`) |
| `game_shared/tf_team.h` | comment only: `tf_npc_spawn team=<n>` -> `tf_dev_npc_spawn team=<n>` |
| `TACTICAL_FORCE.md` | NPC section (lines ~742-756): drop the "spawn class the rules do not use" paragraph (`:747`) and the spawner paragraph (`:753-755`); write: no automatic NPCs in either build, NPCs come from a map entity or the test-build command `tf_dev_npc_spawn` (alias `tf_npc_spawn` to the end of the sprint), the anchor-player rule, the break-trial spot, the cvar list without the three removed cvars. Rename the command in the other mentions (`:769`, `:795`, `:831`, `:1002`, `:1078`; the last one also loses `tf_npc_test_zombies <n>`). Add the P15a log lines |

### 1.1 `server/npc/tf_npc_spawner.cpp`

1. Remove the three cvar objects (`tf_npc_test_count`, `tf_npc_test_respawn`, `tf_npc_test_zombies`) and their `CVAR_REGISTER` lines; remove `#include "npc/tf_npc_spawn_rule.h"`.
2. Remove `PlayerSpawnSwapSource`, `kMaxSpots`, and the `PopulateAll` / `Poll` / `SpawnThink` logic.
3. **Old saves (D2):** keep `LINK_ENTITY_TO_CLASS( tf_npc_manager, CNpcSpawnerEntity )` with a stub class: `Spawn` sets `SetThink( SpawnThink )`, `SetNextThink( 0.01f )`; `SpawnThink` and `Poll` (both kept in the datadesc, so a restored think pointer resolves) do `UTIL_Remove( this )`; datadesc keeps `DEFINE_FIELD( m_fDone, FIELD_BOOLEAN )`. The member arrays (`m_hNpc`, `m_flDeadAt`, `m_fUsed`, `m_fZombie`) were never in the datadesc, so they go. No code creates the entity any more.
4. `FeetOf( spotOrigin )` is kept: `SpawnOne` still uses it (map-placed or other callers) and so does nothing else after the pass is gone. If a grep shows `SpawnOne` has no caller after the change, `SpawnOne` and `FeetOf` are deleted with it (decided while coding; the header contract in the design keeps `SpawnOne` "unchanged", so the default is to keep both).
5. Delete `LevelInit()` / `LevelShutdown()` from `namespace tf_npc_spawner`.
6. `Spawn_f` (test build) becomes `tf_dev_npc_spawn` (arguments unchanged, D3):
   - the anchor is `HostEdict()` (client 1); with no host, the lowest-index connected living player (new helper `AnchorEdict()`: loops `1..maxClients`, `FL_CLIENT`, `pev->deadflag == DEAD_NO`, connected); with none: `TFNPC spawn refused: no player to spawn in front of` and return (D4). The "no host: pick a spawn spot" else-branch is deleted. The "host" trace code is used for the anchor, whichever player it is;
   - the `bad mission` message names `tf_dev_npc_spawn`; the usage comment is updated;
   - new `SpawnAlias_f`: prints `tf_npc_spawn is now tf_dev_npc_spawn` once per map load (a static flag reset in `RegisterCvars`... see section 5, question 2) then calls `Spawn_f`. Registered as `tf_npc_spawn`. A `// remove at the end of the sprint (2026-12-04)` comment marks it.
7. Break trial (D5, test build): `Trial_f` takes `<n> [x y z]` (`stop` unchanged); with the point it stores `g_trialPoint` / `g_trialHavePoint`; without it, `TrialFrame` computes the spot every trial from the anchor player: trace 4096 u along the view (`ignore_monsters`), feet = hit point stepped back 40 u, then `FreeFeetNear`; nothing fits: log `TFNPC breaktrial: no free spot near <x y z>`, count a timeout and retry after 1 s, as the existing failed spawn does. The `info_player_deathmatch` search, its "no info_player_deathmatch" message and the `FeetOf( spot )` call are removed. Comment and usage updated (no more "run with `tf_npc_test_count 0`"). `FreeFeetNear` is already in the test-build section and stays there.
8. `Info_f` summary line: `TFNPC info: %d NPCs (tf_npc=%d)` (the removed cvars are no longer printed).
9. `RegisterCvars`: `pfnAddServerCommand( "tf_dev_npc_spawn", Spawn_f )` and the alias; drop the `tf_npc_test_zombies` register.
10. Everything the commands use (`FreeFeetNear`, `SpotFree`) stays; `SpotFree` and `FeetOf` stay in the anonymous namespace outside `TF_DEV_TESTS` only if still used by real-build code, else they move inside `#ifdef TF_DEV_TESTS` so the real build has no unused-function warning (checked on the real build, C4505).

### Repo `hl` (branch `features/p15a-npc-no-player-spawn-points`, base `main`)

| File | Change |
|---|---|
| `game/primext` | gitlink bump to the new tag |
| `README.md` (line 315) | rewrite the NPC paragraph: no automatic NPCs; the test-build command `tf_dev_npc_spawn` (alias `tf_npc_spawn`); remove `tf_npc_test_count` and `tf_npc_test_respawn` from the settings list |
| `plans/.../p15a-.../implementation-plan.md` | this file (committed with the PR; the unrelated untracked folders `p14v`, `p14w`, `p14x`, `goal.md`, and other P15 folders are left alone and not staged) |
| `plans/.../architecture.md` | not edited by the developer (it is the architect's; it still names `tf_npc_spawn_rule` and `INpcSpawnSource` in section "P14 modules"; I report it for the architect) |

Scripts, `content/` and the FGD hold no mention of the removed names (grepped); `scripts\smoke-map.bat` is checked while coding for any dependence on the 4 automatic NPCs.

### Branch, tag and merge sequence (P15a and P15b in parallel)

1. Fork: branch from the latest `tf-base-N` at start (today `tf-base-112`). Open the PR into the fork's `master`, merge, tag `tf-base-(N+1)`, bump the `hl` gitlink in the `hl` PR.
2. **If P15b merges first** (it takes `tf-base-113`): before merging, I fetch the fork, rebase `tf/p15a-...` on the new `master` (the files overlap little: P15b touches game rules, not the NPC spawner; a conflict in `TACTICAL_FORCE.md` is resolved by keeping both sections), rebuild both builds and re-run the logged runs that touch shared files (smoke), force-push is **not** used (a rebased branch is pushed to a new name `tf/p15a-...-r1`, or I merge `master` into the branch instead of rebasing; I use the merge, which needs no force). I then tag the **next free** number (`tf-base-114`), not the one I planned. In `hl`, the gitlink conflict is resolved by taking my new tag, since it contains P15b's commits; I merge `main` into my `hl` branch and re-point the gitlink at the final tag.
3. If P15a merges first, P15b does the same. Tags are never moved or reused; before tagging I run `git ls-remote --tags` to see the highest `tf-base-N`.

## 2. Test cases

The design adds no pure self-test: the removed code held the only pure logic of the pass (`TestSpawnClass`, `PickDistinct`), and what remains is engine-bound. There is no automated suite; the tests are the self-test run plus logged runs. Branch coverage of the changed code is by these runs (I list the branch each one covers).

### Self-tests (test build, `tf_npc_selftest`)
- `TestSpawnRule` deleted (existing test touched, **approved by the human, Q-A1**); the self-test count drops by its 5 checks.
- All other self-tests (`TestNpcTypes` ... `TestCorpse*`, `TestWeaponDataFiles`, `TestBackWeapon` and so on) pass unchanged (run `tf_npc_selftest` and report the passed/failed totals before and after: the only difference is the removed checks).

### Logged runs (test build, `scripts\run.bat`, `developer 1`, own worktree dist, `TF_EXPECT_KIND=test`)
| # | Run | Branch / case covered | Pass when |
|---|---|---|---|
| T1 | `de_dust2_cz` SP, wait 60 s | the automatic pass is gone (SP) | no `TFNPC spawn` / `spawn pass` line, `tf_npc_manager` not in the entity list |
| T2 | 2-client listen server (`+maxplayers 4`), wait 60 s | same, MP | same |
| T3 | `tf_dev_npc_spawn 2` (SP and listen) | host anchor, count 2 | 2 `TFNPC spawn` lines, both NPCs in front of the host (screenshot) |
| T4 | `tf_npc_spawn 1` | alias | alias line once, a second call prints no second alias line, one NPC |
| T5 | `tf_npc 0`, then `tf_dev_npc_spawn` | `SpawnAt` refusal | `TFNPC spawn refused: tf_npc is 0` |
| T6 | host killed, then `tf_dev_npc_spawn` from the server console (listen, second client alive) | no-host / dead-host anchor = lowest living player | spawns in front of the second client |
| T7 | no living player (both dead), `tf_dev_npc_spawn` | refusal | `TFNPC spawn refused: no player to spawn in front of`, no NPC |
| T8 | `tf_dev_npc_spawn type=zombie`, `type=devplayer`, `type=blackops mission=idle`, `count > 16`, `side`, `dist=` | the argument parser unchanged | same results as before the change |
| T9 | `tf_npc_break_trial 3`, looking at a far floor | trial spot from the view | 3 trials, no `info_player_deathmatch` text, summary line |
| T10 | `tf_npc_break_trial 2 x y z` with a free point; then a point inside a wall | explicit point; `no free spot near` branch | trials at the point; the wall case logs `TFNPC breaktrial: no free spot near ...` and ends without a hang (`tf_npc_break_trial stop` works) |
| T11 | NPC death rule (CLAUDE.md): kill one command-spawned Black Ops standing and one crouched (`tf_npc_camside`) | death-on-the-floor | side screenshots show both bodies on the floor; `TestCorpse*` pass |
| T12 | SP save after 1 command-spawned NPC, load | save/restore of NPCs | the NPC is restored, no second NPC |
| T13 | load an SP save made on `tf-base-112` (before P15a, holds `tf_npc_manager`) | D2 stub entity | loads, no NPC added, no restore warning or error, the manager is removed |
| T14 | `de_dust2_cz` loaded with an old `game.cfg` line `tf_npc_test_count 4` | removed cvar | harmless "unknown command" at most; no NPC |

### Real-build smoke (`scripts\build-game.bat x64`, run in the same worktree dist)
- `de_dust2_cz` SP and a listen server with a second client, 60 s each: no NPC, `tf_dev_npc_spawn` and `tf_npc_spawn` are unknown commands, `tf_npc` still exists, no `Host_Error`, no `TFNPC spawn` line. Also load the pre-P15a SP save (T13) in the real build.

### Builds
Clean x64 real and test builds with a fresh CMake configure (deleted source file), no new warnings; `scripts\build-engine.bat` is not needed (engine untouched).

## 3. Existing tests touched
`TestSpawnRule` (`client/tf_npc_selftest.cpp`): **deleted**, approved by the human (Q-A1, 2026-12-03). No other test is edited. `TestSpawnRule` is not edited to pass; it goes because its two functions lose their only caller.

## 4. SP/MP parity
One code path in both modes. The only SP/MP difference (`TestSpawnClass( IsDeathmatch )`) is removed. Every run T1-T12 is done in both SP and a listen server (the non-trivial case, a second player alive while the host is dead, is T6).

## 5. Points for the human
1. **Alias lifetime:** the design says to remove `tf_npc_spawn` "at the end of the sprint". I plan to leave the alias and put a removal comment; the removal is a one-line follow-up in the next sprint. OK, or remove it in this PR's last commit?
2. **"Prints once":** I read it as once per game run (a static flag), not once per map. Say if you want once per map.
3. **Break trial with no host look-target** (looking at the sky: the trace hits the sky box): I treat a hit on the sky or a start-solid as `no free spot` and keep retrying every 1 s until `stop`, as a failed spawn does today. Alternative: end the trial run at once with the log line. I propose the second only if you prefer it.
4. `architecture.md` (P14 module table) still lists `tf_npc_spawn_rule` and the `INpcSpawnSource` strategy: architect to update (I do not edit it).
5. Fork base: the design says `tf-base-110` or later; the latest is `tf-base-112`, and I branch from that (or from a newer tag if P15b has merged by then).

## 6. Worktree
Build and run in a separate `git worktree` of `hl` (own `dist`), never the user's `dist\x64`; the user's running game is never touched. The submodule worktree for the fork branch is created inside it. I stage only my files and leave the other untracked sprint folders alone.

## 7. Approved answers and results (2026-12-03)

Human answers to section 5: (1) keep the alias with a removal comment; (2) once per game run; (3) a break trial with no free spot stops at once with the log line (implemented: the trial does not start); (4) update the stale P14 table in `architecture.md` and mark the removals (done, this PR).

Result: fork PR redplane/PrimeXT#114 merged, tag `tf-base-113` (if P15b merged first, the next free tag is taken and the gitlink re-pointed). Test build `tf_npc_selftest`: 372 passed, 0 failed. Logged runs T1 to T14 passed (SP and a listen server on its own port 27115, because another developer's clients were using 27015 on this machine); deviations from the plan: crouched corpse is shown with a `type=devplayer` NPC (the Black Ops has no crouch ability); the T6 and T7 runs use `kill` + `w10` before the command because `kill` is asynchronous; the old-save test used the DLLs of the user's dist (pre-P15a, 4 NPCs spawned) to make `p15aold.sav`, which loads in the new build with no second wave. Real build: SP and listen server smoke, no NPC, spawn commands unknown (SP prints `Unknown command`; a listen-server console forwards it silently), no `Host_Error`.
