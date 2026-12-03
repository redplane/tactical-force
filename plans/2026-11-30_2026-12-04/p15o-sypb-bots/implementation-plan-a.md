# P15o phase A: bot players. Implementation plan

- **Task:** P15o, phase A only (design `architecture-design.md` sections 3, 4, 6.1, 6.5 roam, 6.7, 6.8, 7, 8, 13). Phases B (perception and combat) and C (mission) are not planned here.
- **Status:** approved by the human 2026-12-03 (D1-D6 accepted); amended the same day for the multiplayer-only decision (Q-B1, design 13.1; see the Amendment at the end). Implemented; see Results at the end.
- **Author:** developer agent, 2026-12-03. Code read at fork `tf-base-126` (hl `main` `8ef0789`).
- **Branches:** fork `tf/p15o-a-bot-players` from `tf-base-126` -> PR into fork `master` -> tag `tf-base-127`; hl `features/p15o-a-bot-players` from `main` (bumps `game/primext` to `tf-base-127`, adds `names.txt` and the NOTICE text). Commits in the fork carry `Ported-from: CCNHsK-Dev/SyPB@4c364fb <file>`.
- **Work place:** a git worktree of hl (own `dist`), never the user's `dist\x64`; the user's running game is never touched. The SyPB clone (read-only, scratchpad `...\scratchpad\sypb\src`) is the porting reference.

## 1. Scope of phase A (what a human sees)

Bots exist as real players: `tf_bot_add`, `tf_bot_kick`, `tf_bot_kill`, `tf_bot_list`, `tf_bot_quota` (+ mode, keep-slot, difficulty, join-team), names, a team through the one `RequestTeam` path, respawn after death, re-adding the quota after a map change, navigation roaming on the waypoint graph with the `PathFollower` (`kAbilityPlayerLike`), the no-`.pwf` hold. **Bots do not shoot, do not look at other entities, have no task stack, no mission** (phase B / C). Their only knowledge is the map graph and their own state. This keeps the knowledge contract (design 5) trivially true in A: `tf_bot_perception` does not exist yet.

Roam (classic row, 6.5, reduced): pick a goal node (SyPB `FindGoal` base mode: a random node among goal / camp nodes, else any reachable node >= 512 u away; personality Rusher / Careful change only the camp-time and the choice weights), walk there, pause 1 to 4 s (Camp-flagged nodes: 5 to 12 s), pick the next. Under bomb defuse the bots just roam too (the mission is phase C), `Freeze` -> no move (the rules enforce it too; the bot also stands still).

## 2. Changes

### 2.1 Fork `game/primext` (branch `tf/p15o-a-bot-players`)

New, pure (compiled into both DLLs, engine-free, no globals; header carries the SyPB notice only where code is ported):

| File | Content |
|---|---|
| `game_shared/bot/tf_bot_types.h` | `Difficulty`, `Personality`, `TaskId` (declared now, used from B), `Phase`, `Team`, `TeamArg`, `QuotaMode`, `MissionFacts` (declared, unused until C). Only what A uses plus the enums the design fixes. |
| `game_shared/bot/tf_bot_profile.{h,cpp}` | `DifficultyRow` / `PersonalityRow` tables (design 6.6, exact values), `RowFor`, `ClampDifficulty`, `ParseDifficulty`, `ParseTeamArg`, `PersonalityFor( roll )`. |
| `game_shared/bot/tf_bot_names.{h,cpp}` | `ParseNames( text, out[32] )` (comments `#`, blanks, CRLF, > 31 chars cut, max 32), `PickName( names, n, inUse, k, roll, out )` unused first, then `Name (2)`; empty list -> `Bot 1..`. |
| `game_shared/bot/tf_bot_quota.{h,cpp}` | `QuotaInput` (with `multiplayerRules`: false -> add 0, remove 0, no free slot), `QuotaStep`, `Decide`, `FreeSlots` (design 12): normal / fill, keep-slot, maxPlayers <= 1 -> nothing, clamp to free slots, removal from the larger team (teams) or last added. |
| `game_shared/bot/tf_bot_steer.{h,cpp}` | `TurnToward`, `MoveFromDirection`, `ButtonsFor` (nav style -> `IN_DUCK` / `IN_JUMP` ...), `Msec`; SyPB `FacePosition`, `SetStrafeSpeed`, `RunPlayerMovement` ported (header notice). |
| `game_shared/bot/tf_bot_goals.{h,cpp}` (roam part only; see D3) | pure goal pick for roam: `PickRoamNode( candidates, n, current, personality, roll )` and `PauseTime( flags, personality, roll )`. It is the SyPB `FindGoal` base-mode part; design 11 puts "goals roam part in A" into `tf_bot_goals`, so this file is that part, named `tf_bot_goals` instead if the human prefers (see 6, D3). |

New, server (`server/bot/`, GLOB added to `server/CMakeLists.txt`):

| File | Content |
|---|---|
| `tf_bot_manager.{h,cpp}` | `RegisterCvars`, `LevelStart`, `LevelEnd`, `Frame`, `OnDisconnect`, `Add`, `Kick`, `IsBot`; the four commands; quota loop (1 Hz, plus 2 s after level start); name list loaded at `LevelStart` through `LOAD_FILE_FOR_ME` (`data/bots/names.txt`); `TFBOT` log lines. |
| `tf_bot.{h,cpp}` | `CTfBot` controller: `EHANDLE` to the player, difficulty, personality, slot, `PathFollower`, `EdgeBlacklist`, roam state, respawn timer. Not a `CBasePlayer` subclass (no save-layout or class-factory change). |
| `tf_bot_nav.{h,cpp}` | path planning (`tf_nav_world::FindPath`, `NearestReachableNode`, `kAbilityPlayerLike`), `Update` of the follower with `HullProbe`, `ReportStuck`, re-plan, jump-then-strafe unstick (SyPB `CheckTerrain`), teammate-ahead avoidance (`CheckCloseAvoidance`, geometry only: reads player positions of teammates in A, which is allowed: radar data, design 5.1 `Team`), no-waypoint hold (6.8, one `TFBOT nav=none` line per map). No site table (phase C). |
| `tf_bot_actuator.{h,cpp}` | builds the user command (view angles, forward / side / up, buttons, impulse, msec) and calls `g_engfuncs.pfnRunPlayerMove`; the respawn press (`IN_ATTACK` after 1 to 3 s when `FPlayerCanRespawn`). No weapon select / drop in A. |

Changed:

| File | Change |
|---|---|
| `server/gamerules/tf_mode.h` | `ITfGameMode::RequestTeam( pl, arg, why )` default `false`; `namespace tf_mode { ITfGameMode *Active(); }`. (`GetMissionFacts` is phase C.) |
| `server/gamerules/tf_mode.cpp` | the body of `jointeam` moves into `CBombDefuseMode::RequestTeam`; `ClientCommand` parses with `tf_teams::FromJoinArg` and calls it (same messages, same behaviour, one path for human and bot); `Active()`. |
| `server/client.cpp` | `StartFrame`: `tf_bot_manager::Frame()` after `g_pGameRules->Think()`, before the radar; `ClientDisconnect`: `OnDisconnect( pEdict )` first; `ServerActivate`: `LevelStart()` after `tf_nav_world::LevelInit()`; `ServerDeactivate`: `LevelEnd()`. |
| `server/game.cpp` | `GameDLLInit`: `tf_bot_manager::RegisterCvars()`. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | GLOBs for `game_shared/bot/*.cpp` (both) and `server/bot/*.cpp`; `tf_bot_selftest.cpp` in the client list (like `tf_nav_selftest.cpp`). |
| `client/tf_bot_selftest.cpp` (new) + `client/hud.cpp` | `tf_bot_selftest` (`#ifdef TF_DEV_TESTS`), registered next to `TF_Nav_RegisterSelfTest`. |
| `game_shared/nav/tf_nav_pwf.cpp`, `tf_nav_search.cpp`, `tf_nav_follow.cpp`, `tf_nav_graph.cpp` (+ headers) | header comment only: the SyPB / YaPB MIT copyright lines (Q-B10). No code change. |
| `TACTICAL_FORCE.md` | new section "Bots (P15o)": phase A commands, settings, logs, SP-rules limits; phases B / C marked "later". |

Not touched in A: `server/player.cpp` (`TakeDamage` hook is B), `tf_bot_perception`, `tf_bot_brain`, `tf_bot_knowledge`, `tf_bot_tasks`, `tf_bot_combat`, `tf_bot_mission`, any weapon / FGD / round code, the engine submodule.

### 2.2 hl repository (branch `features/p15o-a-bot-players`)

- `content/tactical-force/data/bots/names.txt` (32 neutral call signs, `#` header, CRLF-safe parser, no real people, no Valve / CS names).
- `content/tactical-force/licenses/NOTICE.txt`: the SyPB paragraph extended to the bot logic, plus the MIT permission text once.
- `game/primext` gitlink -> `tf-base-127`.
- `plans/.../architecture.md`: P15o phase A row (after approval).
- `plans/.../p15o-sypb-bots/implementation-plan-a.md` (this file).
- Not changed: FGD (no weapon / entity), `dist\`, engine submodule.

### 2.3 Settings, commands, logs (both builds, as design 8)

Cvars: `tf_bot_quota`, `tf_bot_quota_mode`, `tf_bot_keep_slot`, `tf_bot_difficulty`, `tf_bot_join_team`. **Not in A** (they do nothing yet): `tf_bot_pickup_weapons`, `tf_bot_fov`, `tf_bot_trace_budget` (added in B). Commands: `tf_bot_add`, `tf_bot_kick`, `tf_bot_kill`, `tf_bot_list` (task column shows the roam state). Logs: `TFBOT add`, `TFBOT add refused why=no-slot|maxplayers-1|engine|connect`, `TFBOT kick`, `TFBOT quota want= have= humans= mode=`, `TFBOT nav=none map=`. Test build only: `tf_bot_debug` (1 roam goal lines, 2 path drawing), `tf_dev_bot_pause`, `tf_dev_bot_info`, `tf_dev_bot_order <bot> goto <node>` (needed for the death-on-the-floor evidence), client `tf_bot_selftest`. No new user message, no delta, no save change.

### 2.4 Creation sequence (design 7)

`Add`: refuse for `maxplayers 1`, no free slot after keep-slot, `pfnCreateFakeClient` null; else `ClientConnect` (refused -> `kick #id`), `ClientPutInServer`, controller, `Mode()->RequestTeam( pl, teamArg, "bot" )` (classic: no-op), spawn runs normally. Removal `kick #<userid>`; the controller is freed in `OnDisconnect`. `LevelStart` clears controllers; 2 s later `Decide` re-adds `tf_bot_quota` bots (the engine dropped the fake clients on the map change). `tf_bot_add` raises `tf_bot_quota` by one in `normal` mode so it survives a map change (design 7).

## 3. Test cases

### 3.1 Self-test `tf_bot_selftest` (new file, test build; existing self-tests must still pass)

| Test | Cases |
|---|---|
| `TestBotProfile` | the four difficulty rows equal design 6.6 exactly; `ClampDifficulty`: -1, 0, 3, 4, 1.5, NaN, +-inf -> Normal for NaN, clamped otherwise; `ParseDifficulty`: easy / normal / hard / expert (case-insensitive), "0".."3", "4", "", null, junk -> false and `out` unchanged; `ParseTeamArg`: t, ct, rebel, sf, auto, any (case-insensitive), junk, null; personality rows and `PersonalityFor` at the roll edges 0, 0.5, 1. |
| `TestBotNames` | `ParseNames`: comments, blank lines, CRLF and LF, a 40-char line cut to 31, 40 lines kept to 32, trailing line without newline, empty text; `PickName`: skips names in use, all used -> `Name (2)` then `(3)`, empty list -> `Bot 1`, `Bot 2`; roll edges. |
| `TestBotQuota` | the `multiplayerRules == false` branch across every quota / mode / slot combination (nothing added or removed) and the same input adding under multiplayer rules; `normal` and `fill`; humans join and leave (add / remove step follows); keep-slot 0 and 1; `maxPlayers` 1 and 0 -> nothing; quota above free slots -> clamped; quota 0 removes all; negative quota; removal from the larger team (teams true), tie -> removeTeam 0; classic removes the last added (`removeTeam` 0); `FreeSlots` arithmetic; `fill` when humans >= quota -> remove all bots; a map start with 0 bots -> adds the quota only. |
| `TestBotSteer` | `TurnToward`: shortest way across +-180, never overshoots, rate 0, dt 0, equal angles; per difficulty rate limit over 1 s; `MoveFromDirection`: 8 directions x two view yaws -> forward / side signs; speed 0; `ButtonsFor`: Walk / Crouch / Jump / Ladder / Swim / Drop plus attack / use / duck flags; `Msec`: 0 -> 1, 0.5 -> 100, 0.016 -> 16, NaN -> 1. |
| `TestBotGoalsRoam` | `PickRoamNode`: excludes the current node and nodes < 512 u away, prefers goal / camp nodes, none valid -> any, empty -> -1, personality weights with seeded rolls; `PauseTime` ranges per flag and personality. |

Every branch of the pure modules is hit by a case; the server code (manager, nav, actuator) has no unit test (engine-bound) and is covered by the logged runs below, as `tf_nav_world` and the NPC server code are today.

### 3.2 Logged runs (test build `TF_EXPECT_KIND=test`, `scripts\run.bat x64 ...`, 1600x900, worktree dist) and real-build smoke

| Run | Evidence |
|---|---|
| **A1 MP classic** | `+maxplayers 4 +tf_mode classic +map de_dust2_cz` (with `.pwf`) and a map without a `.pwf` (`de_crossfire`; `fy_dust_c11` is not in the evidence install): `tf_bot_add` x2 in each; `TFBOT add` lines, `status` lists both bots, bots roam or hold (`TFBOT nav=none`), a killed bot respawns after 1 to 3 s, no shooting (phase A). |
| **A2 Single-player refuses bots** (Q-B1) | `+maxplayers 1 +map de_dust2_cz` and `+coop 1 +maxplayers 4 +map de_dust2_cz` (`TFGAMERULES rules=singleplay`): `tf_bot_add` -> `TFBOT add refused why=singleplayer` + the console message `tf_bot_add: bots are multiplayer only (single-player uses NPCs)`; `tf_bot_quota 2` -> `TFBOT quota ignored why=singleplayer quota=2`; `tf_bot_list` shows 0 bots; no slot taken; an NPC still spawns (`tf_dev_npc_spawn`). |
| **A3 Refusals, teams and control (MP bomb defuse, `maxplayers 6`)** | `tf_bot_add t / ct hard / auto / sf expert Zed`: bots on the asked teams; full server `why=no-slot`; `jointeam` regression messages unchanged; `tf_bot_kill ct`, `tf_bot_list`, kick; `changelevel`: the bots come back (`TFBOT quota want=4 have=0`); keep-slot when a second human joins (quota clamped, one bot kicked). |
| **A4 navigation** | `de_dust2_cz`, `tf_bot_debug 2`: path screenshot; a bot crosses a ladder link, a crouch link and a jump link (`tf_dev_bot_order <bot> goto <node>`), no `TFNAV stuck` loop; a 5 min run with 4 bots: no `Host_Error`, no spam. |
| **A5 death on the floor (project rule)** | bots killed standing and crouched on flat ground, stairs, a ledge edge, mid-jump and falling over a drop; side screenshots show each body resting on the floor. A bot is a `CBasePlayer`, so no NPC code changes, but the evidence is delivered as the rule requires. |
| **Real-build smoke** | `scripts\build-game.bat x64`, listen server `de_dust2_cz`, `tf_bot_quota 4`, two minutes, a second human client joins; no `Host_Error`, no `TFBOT` error line; the test commands are unknown there; `tf_bot_*` commands work. |
| **Builds** | `scripts\build-game.bat x64` and `scripts\build-game.bat x64 test` clean (no new warning); `tf_nav_selftest`, `tf_npc_selftest`, `tf_mode_selftest`, `tf_bomb_selftest` and the other self-tests still pass. |

## 4. Existing tests touched

None expected. `tf_mode_selftest` checks the pure `tf_teams::FromJoinArg`, which the `jointeam` path keeps using; its behaviour does not change. If any existing test must change, I stop and ask.

## 5. Database, environment variables, API, secrets

None (no database or diagram change; no env vars, no `README` table change; no API).

## 6. Points for the human

- **D1 Roam without shooting.** Phase A bots walk and respawn but never fire back; a host in the test will be hit by nothing. Accepted by the design split; stating it so the first play-test is not a surprise.
- **D2 Bomb defuse in A.** Bots join teams and roam under bomb defuse (they do not plant, defuse, or defend) and can be added to a team (`tf_bot_join_team`). Rounds still end by elimination. Phase A therefore is playable only as "moving targets" until C. OK?
- **D3 One extra pure file** `tf_bot_roam` (the roam goal / pause pick) that the design table does not list; `tf_bot_goals` is the design name, created in phase C. Default: I create `tf_bot_goals.{h,cpp}` already in A with just the roam functions (`PickRoamNode`, `PauseTime`) and C extends it, so no file is renamed later. Tell me if you want `tf_bot_roam` instead.
- **D4 Three settings moved out of A** (`tf_bot_pickup_weapons`, `tf_bot_fov`, `tf_bot_trace_budget`) to B: a setting that does nothing is not shipped.
- **D5 Speed of respawn / `tf_dev_bot_order goto`** is test-build only; the real game has no way to order a bot (phase A), by design.
- **D6 Licence headers on the four P14b nav files** are comment-only changes that touch four unrelated files; done in A as the design says.
- No blocker found in the design; nothing in the design contradicts the code at `tf-base-126` (`pfnCreateFakeClient` / `pfnRunPlayerMove` are in `eiface.h`, `FL_FAKECLIENT` is already honoured by `EmptyWeaponPolicy`, the radar and the mission image).

## Amendment 2026-12-03 (human: bots are multiplayer only; design 13.1)

Applied to the plan: logs `why=singleplayer` and `TFBOT quota ignored why=singleplayer quota=<n>`; `Add` checks `IsMultiplayer()` first (log + console message, nothing created); the quota loop is skipped under the single-player rules class with the ignored line once per map when the quota is above 0 (the cvar keeps its value); `QuotaInput.multiplayerRules`; `TestBotQuota` branch; runs A1 (MP classic), A2 (single-player refuses), A3 (MP refusals and control). Unchanged: the `maxplayers-1` check, `RequestTeam`, actuator, navigation, names, licence headers, real-build smoke. D3 outcome: `tf_bot_goals` holds the roam picks (no `tf_bot_roam`).

## Results

- Fork PR / tag / hl PR links: in the hl PR description.
- Self-tests (test build): `tf_bot_selftest` 108 passed 0 failed; every existing self-test unchanged and green (trigger 673, scope 132, weapons 909, accuracy 339, crosshair 211, hud 163, minimap 122, nav 145, npc 372, occlusion 54, player_anim 177, studio_blend 19, mode 75, bomb 288).
- Builds: `scriptsuild-game.bat x64` and `x64 test` clean (only the existing `BIT` macro warning).
- Evidence (committed excerpts): `evidence/p15o-a-log-excerpts.txt`. Screenshots (not committed, large): `shots/p15o-a/` in the worktree `D:ig-projects\hl-wt-p15k\shots\p15o-a\`.
- Beyond the plan (found while running): `CBasePlayer::Spawn` cleared `FL_FAKECLIENT`; fixed (`pev->flags &= ( FL_PROXY | FL_FAKECLIENT )`). The bot presses fire only when `deadflag == DEAD_RESPAWNABLE` (DeathThink waits for every button to be up first). Test-only extras: `tf_dev_bot_place`, `tf_dev_bot_duck`, `tf_dev_bot_spots`.
- Known limits: the scoreboard screenshot did not render from a cfg run (`+showscores` in an exec file), so `status` output lists the bots instead; a `kick` queued by the game runs after the commands already in the engine buffer (visible only in cfg-driven runs); the two ledge death cases (5, 6) end with the body resting on a crate and on a stair rail (a surface, not the floor below).
