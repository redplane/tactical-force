# P14f implementation plan: NPC mission (Hunt, Patrol, Defend)

STATUS: IMPLEMENTED (plan approved by the human 2026-12-01, both questions at their defaults; later requests: the floating-NPC investigation and the stray Explorer dialog, see section 7). Result in section 7.

Developer plan, 2026-12-01. Contract: `description.txt` + `architecture-design.md` (APPROVED 2026-12-01, Q1 to Q10 at their defaults). Predecessors merged: P14a to P14e; P14d as built is fork tag `tf-base-77` (hl PR #90). Read for this plan: P14d section 7 (as-built: `tf_npc_goto`, `tf_npc_patrol_run`, `TeamWasSet`, heard-sound filter of volume >= 400, search through `SCHED_TF_SEARCH`, cvars live in `tf_npc_spawner.cpp`) and P14c sections 6 to 8 (type row, `tf_npc_manager`, `TF_MonsterAllowed`, `BuildRoute` over `tf_nav_world`).

## 1. Branch / PR plan and workspace

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14f-npc-mission` | tag `tf-base-77` | PR into fork `master`, merge, tag **`tf-base-78`** |
| `redplane/tactical-force` (hl) | `features/p14f-npc-mission` | `main` | gitlink -> `tf-base-78`, this plan with a result section, `evidence/`; PR ready for review; I merge it after the tests pass (merge commit) |

Nothing unmerged to stack on. The hl PR also adds the (today untracked) `p14f-npc-mission/` folder and the modified `architecture.md` only if the human wants it in this PR (default: leave `architecture.md` out; it is not mine). No Backport trailer.

**Workspace (binding, design section 8):** `git worktree add D:\big-projects\hl-p14f -b features/p14f-npc-mission`, then `git submodule update --init game/primext engine/xash3d-fwgs` inside it, and the fork branch is created inside `D:\big-projects\hl-p14f\game\primext`. I build the engine, both game kinds, tools-free, and run `scripts\import-dev-assets.bat` in **that worktree** (its own `dist\x64`; the scripts resolve `ROOT` from their folder). I never build into, run from, or write logs to `D:\big-projects\hl\dist\x64`. Before each launch I record the `xash3d.exe` PIDs (`tasklist /fi "imagename eq xash3d.exe"`) and stop only the PIDs my run created (`taskkill /pid`), never by image name. Second instance: `-rodir D:/Games` (forward slash) and its own `-log`. Evidence logs are copied from the worktree's `dist\x64` into `plans/.../p14f-npc-mission/evidence/` of the worktree.

## 2. Changes

### 2.1 Fork (`game/primext`)

New, pure (`game_shared/npc/`, already globbed by both CMake files, no CMake change; no engine calls):
- `tf_npc_mission.h` / `.cpp`: `MissionMask`, `Mission` bits (`kHunt` 1, `kPatrol` 2, `kDefend` 4; `kEscort` 8 and `kHoldArea` 16 named in a comment as reserved), `kKnown`, `IdleGoal` (`Guard`, `Wander`, `Patrol`, `PatrolInArea`, `Hunt`) and `IdleGoalName`, `Parse`, `Format`, `Inputs`, `ChooseIdleGoal` (the table 4.2 as a data table `MissionRule`, not an if-chain, per 4.6), `InsideArea`, `LeashRadius`, `ClampGoal`, `PickWanderNode`, `BlurNode`, `HuntCandidate`, `ChooseHuntTarget`. Signatures exactly as design section 5. Added beyond the sketch (pure, small): `kDefendHeight` 128, `kLeashMargin` 128, `kBlurRadius` 384, `kHuntReplan` 5 s, `kHuntHold` 15 s, `kHuntCandidates` 4, `ClampRadius( r )` (128 .. 4096) so the server and the self-test share the clamp.
  - `Parse`: decimal number or `|`/`,`/space separated names (`hunt`, `patrol`, `defend`, case-insensitive); an unknown name is skipped and reported through an optional `bool *sawUnknown` out argument (the server logs it); returns false if nothing valid was parsed; a number keeps its unknown bits (forward compatible), names produce known bits only.
  - `ChooseIdleGoal` ignores bits outside `kKnown`.
  - `ClampGoal` / `PickWanderNode` / `BlurNode` use `Graph::NearestCandidates`, `NodeAllowed` and `Components` (the same component as the origin node, like `PickRandomNode`); a `nullptr`-free, allocation-light implementation (a `std::vector<int>` per call is acceptable: called a few times per NPC per 5 s).

Changed, pure:
- `tf_npc_types.{h,cpp}`: `NpcType` gains `defaultMission` (the `blackops` row: `kPatrol`, Q7).

Changed, server (`server/npc/`):
- `npc_base.{h,cpp}`: the property `Mission()` / `SetMission()` / `MissionWasSet()`, `DefendRadius()` / `SetDefendRadius()` (clamped), `HuntAfter()` / `SetHuntAfter()` (0 .. 600), `Anchor()` / `SetAnchor()`, `NoteContact()` / `SinceContact()`, protected `m_iTfMission`, `m_bTfMissionSet`, `m_flTfDefendRadius`, `m_flTfHuntAfter`, `m_flTfLastContact`, `m_vecTfAnchor` (`FIELD_POSITION_VECTOR`), all in `DEFINE_DATADESC` (saved in single-player). `KeyValue` adds `mission` (through `Parse`; unknown names logged `TFNPC mission unknown name`), `defend_radius`, `hunt_after`. Defaults come from the type row and the cvars when not set (`MissionWasSet` pattern of `TeamWasSet`).
- `npc_human.{h,cpp}` (the bulk):
  - Schedules `SCHED_TF_HUNT`, `SCHED_TF_WANDER`, `SCHED_TF_GUARD`, `SCHED_TF_RETURN` (appended after `SCHED_TF_INVESTIGATE`, before `LAST_TF_NPC_SCHEDULE`; the `names[]` debug array and `DEFINE_CUSTOM_SCHEDULES` grow in the same order) and tasks `TASK_TF_PICK_HUNT_GOAL`, `TASK_TF_PICK_WANDER_GOAL`, `TASK_TF_PICK_RETURN_GOAL`, `TASK_TF_HUNT_MOVE` (runs the path like `TASK_WAIT_FOR_MOVEMENT` but completes after the 5 s re-plan timer, so `GetSchedule` re-runs and the target is re-evaluated). `SCHED_TF_PATROL` is unchanged for plain Patrol; for Defend|Patrol the pick task uses `PickWanderNode` with `minDist = radius / 2` (`PatrolInArea`). Walk speed for wander, patrol, return; hunt sets `m_movementActivity = ACT_RUN` (Q8; `tf_npc_patrol_run` still forces run on walk schedules in the test build).
  - `GetSchedule` idle / alert branch: after the existing flinch, combat, investigate and reload checks, builds `tf_npc_mission::Inputs` (mask, `SinceContact()`, `HuntAfter()`, hunt-target flags from the last hunt pick) and maps the `IdleGoal` to a schedule. A beyond-leash NPC (Defend) gets `SCHED_TF_RETURN` before anything else in idle / alert, and inside combat the chase / search schedules are not started toward a goal outside the area (see next item).
  - Leash: `TASK_GET_PATH_TO_ENEMY_LKP` (chase, search) and `TASK_TF_PICK_INVESTIGATE_GOAL` pass the desired position through `ClampGoal` when `kDefend` is set; if `ClampGoal` returns -1 the NPC falls back to Guard. A Defend NPC beyond `LeashRadius` while in combat with no line to fire runs `SCHED_TF_RETURN` (it still fires at what it sees from inside, since engage does not move).
  - Hunt pick (budgeted, Q3/Q4): candidates are the up to 4 nearest living enemies (`IRelationship` = `R_HT`, players first by iterating `gpGlobals->maxClients` and `UTIL_FindEntitiesInSphere`-free loops over players and the NPC list of `tf_npc_spawner`; the exact enumeration helper is written in the plan-tracked `TF_HuntCandidates()` in `npc_human.cpp`), `NearestReachableNode` of each, `tf_nav_world::FindPath` for the cost (results cached per candidate for 5 s; a deferred search under the 8-per-frame budget keeps the previous target or falls back for that think), `ChooseHuntTarget` (15 s hold in `m_flTfHuntUntil` / `m_hTfHuntTarget`, both saved), target node blurred by `BlurNode` (384 u), path built through the existing `BuildRoute`. No candidate: Patrol (Wander with Defend) for 5 s, logged `TFNPC hunt none`.
  - `NoteContact()` calls: a seen enemy (where `m_flTfLastSeen` is set), `TakeDamage` taken, damage dealt (the existing shot-hit path / `TF_FireOnce`).
  - `Spawn`: anchor = the floor point below the spawn origin (`tf_nav_world::NearestReachableNode` floor when loaded, else the origin) unless the map or the spawner set one; defaults for mission, radius and hunt-after from the type row and cvars; `m_flTfLastContact = gpGlobals->time` at spawn.
  - Sniper sight (Q9): the 4 096 sight range of the sniper style reads `tf_npc_sniper_sight` (500 .. 8192) through `tf_npc_spawner::SniperSight()`; `CombatStyle` keeps its constant as the default value for the pure self-test.
- `tf_npc_spawner.{h,cpp}`: four cvars in both builds (`tf_npc_test_mission` 3, `tf_npc_defend_radius` 512, `tf_npc_hunt_after` 20, `tf_npc_sniper_sight` 4096) with getters `TestMission()`, `DefendRadius()`, `HuntAfter()`, `SniperSight()` (clamped); the spawner sets the mission of each NPC from `tf_npc_test_mission` unless a keyvalue set it. Test build (`#ifdef TF_DEV_TESTS`): command `tf_npc_mission <index|all|nearest> <mask|names>`, cvar `tf_npc_show_mission`, `tf_npc_spawn` gains optional `mission=<mask|names>` and `anchor=` is not added; `tf_npc_info` gains `mission=… goal=… target=<idx> anchor=(x y z) r=… sinceContact=…`; drawing of each defend area (ring of beams around the anchor, a second ring at the leash) and each hunter's line to its target node (host only, `TE_BEAMPOINTS`-style helper already used by `tf_nav_debug`); `TFNPC mission` / `TFNPC hunt` lines at `tf_npc_debug 1`.

Changed, client (test only):
- `client/tf_npc_selftest.cpp`: the section-3 groups (one function per group, registered in the existing runner; no existing group edited).

Docs: `TACTICAL_FORCE.md`, new section "NPC missions (P14f)": the bits and reserved ones, table 4.2, Hunt rules, defend area and leash, keyvalues and cvars, the build split, how a bot adapter fills `Inputs`. Also the README `tf_npc*` note if one exists (checked at implementation).

FGD: no weapon is added, **not changed** (as the design says). Back-weapon / ground data files and sustained-fire rule: not applicable (no weapon).

### 2.2 hl repo
`game/primext` gitlink -> `tf-base-78`; this plan with a result section; `evidence/` (logs, run `.cfg` files, JPEG screenshots at most 1200 px wide). No script change.

### 2.3 Other impact
Database / diagram: none. HTTP API: none. Network: none. Environment variables: none (cvars only, listed in `TACTICAL_FORCE.md`). Existing tests: none touched (section 4).

## 3. Test cases

No automated suite exists beyond the in-game self-test. New groups in `client/tf_npc_selftest.cpp` (`#ifdef TF_DEV_TESTS`), each branch of `tf_npc_mission` hit:

- `TestMissionParse`: `"3"`, `"0"`, `"7"`, `"1|2"`, `"hunt|patrol"`, `"HUNT | defend"`, `"hunt,patrol"`, leading / trailing spaces; unknown name among valid ones (valid kept, `sawUnknown` true); only unknown names -> false and out untouched; empty string and `nullptr` -> false; a number with unknown bits (`"0x"` is not accepted; `"4096"` -> kept bits, outside `kKnown`); a negative or non-numeric token. `Format`: 0 -> `none`, each single bit, `hunt|patrol`, all three in a fixed order, unknown bits dropped from the text, small buffer truncates safely and returns the length written (size 0 and 1 included).
- `TestIdleGoal`: every row of table 4.2 (mask 0, Patrol, Hunt, Patrol|Hunt, Defend, Defend|Patrol, Defend|Hunt, all three), Patrol|Hunt on both sides of `hunt_after` (just below, equal, above; `hunt_after` 0 hunts at once), `huntTargetAvailable` true / false (Hunt with no target falls back to Patrol, Defend|Hunt to Wander), `huntTargetInArea` true / false for Defend|Hunt, unknown bits ignored, `IdleGoalName` of every value and an out-of-range value.
- `TestArea` (small synthetic `tf_nav::Graph`, as `TestNpcGoto` builds one): `InsideArea` at radius, radius + epsilon, height 128 and 129, below the anchor; `LeashRadius` with Defend (radius + 128) and without (very large); `ClampGoal` inside unchanged, outside -> nearest area node, an area with no node -> -1, a goal not allowed for the mask, an invalid desired node; `PickWanderNode` result in 64 .. 256 u and inside the area for a roll sweep, no node in range -> -1 (and the relaxed fallback documented in the header, tested), `from` invalid; `BlurNode` within 384 u, same component (two components in the graph), a lone node returns itself, roll 0 and 0.9999; `ClampRadius` 0, 128, 512, 4096, 99999, NaN.
- `TestHuntTarget`: lowest cost wins, unreachable skipped, ties -> lower entity index, `requireInArea` true skips out-of-area, all unreachable -> -1, empty list and `n == 0` -> -1, a single candidate, `nullptr` list.
- `TestMissionTypeRow`: `blackops` row `defaultMission == kPatrol`; `NpcType` default mission has no unknown bits.

Server classes (engine-bound) are covered by the logged runs, the established form; no coverage tool exists, so no percentage is claimed.

### 3.2 In-game runs (test build `TF_EXPECT_KIND=test` unless stated; logs and screenshots in `evidence/`; all in the worktree's dist)

1. Self-tests: `tf_npc_selftest` (every group, including the new ones) and `tf_nav`, `tf_weapons`, `tf_accuracy`, `tf_scope`, `tf_trigger`, `tf_crosshair`, `tf_player_anim`: zero failed.
2. Mission behaviours on `+map de_dust2_cz` with `tf_npc_mission` and `tf_npc_show_mission 1` (design 7.2 item 1): guard (stays, turns to a shot), wander (stays inside its ring), patrol, hunt (runs across the map to a standing player), Patrol|Hunt (patrols, hunts after 20 s: `TFNPC hunt` at about 20 s), Defend|Hunt (ignores a player outside the area, fights one inside), the leash (lure a defender: stops at the ring edge, returns, `TFNPC sched ... return`), an NPC pushed beyond the leash walks back. Screenshots of the rings and the hunt line.
3. **Contact measurement** (design 7.2 item 2): 4 NPCs, default mission (Hunt|Patrol), player standing still at 3 spots (CT spawn, mid, B site), 5 runs each, time to first `TFSHOT hit player` (the player is made invulnerable to the wait, `god`, so a death does not end a run; the hit is logged by `TFSHOT`). Target: every run under 60 s. Comparison with `tf_npc_test_mission 2` (patrol only), see Question 2 for the run count. Results table in the result section.
4. Save and load mid-hunt: mission, anchor, radius and hunt target kept, hunting resumes, no duplicates.
5. Listen server (`+maxplayers 4`) with a second client (`-rodir D:/Games`, `status` shows `players : 2 active` before evidence): hunters pick between both players by path cost (`TFNPC hunt` target idx 1 and 2 both appear), no `Host_Error`.
6. **Real build** smoke run (`scripts\build-game.bat x64`): NPCs hunt with the default mission and reach the player, `tf_npc_mission`, `tf_npc_show_mission` answer `Unknown command`, `tf_npc_test_mission` / `tf_npc_sniper_sight` exist, no `Host_Error`; the real link has no test-only symbols.
7. `+map fy_dust_c11`: still `TFNPC spawn skipped: no waypoints`, no error (no navigation: missions are inert, Guard).
8. `tf_npc_sniper_sight 2500` takes effect on a new AWP NPC (log distance limit).
9. A map-placed-style spawn without keyvalues (`tf_npc_manager`) keeps the type default Patrol only for NPCs the spawner does not configure; a `mission` keyvalue on the manager is not added (the spawner uses the cvar), noted in the result.

Feel items (hunt pacing, the look of the rings) are judged on stills and reported honestly, not claimed from logs.

## 4. Existing tests touched

None. `SCHED_TF_PATROL` and the P14d schedules keep their task lists; `TestNpcTypes` / `TestNpcTypeRow` do not assert the full struct layout (checked at implementation; if one does, I stop and ask before touching it).

## 5. Questions (each with a default)

1. **`tf_npc_sniper_sight` scope.** The design makes the sniper sight a real setting (Q9). Default: the cvar changes only the sniper style's sight range (AWP, Dragunov NPCs); the SMG ranges stay constants. Say so if you want it for both.
2. **Contact measurement size.** Design item 7.2.2 asks 3 spots x 5 runs x up to 60 s for Hunt|Patrol (up to 15 min) plus a patrol-only comparison. Default: Hunt|Patrol 5 runs per spot as designed; the patrol-only comparison 2 runs per spot, each capped at 120 s, so the comparison costs at most 12 min and is reported as indicative. Say so if you want 5 runs for the comparison too.

## 6. Deviations from the plan

1. **A fifth idle schedule**, `SCHED_TF_GUARD_TURN` (turn to a sound or an enemy a guard will not chase), next to hunt / wander / guard / return.
2. **Hunt cost reuse**: the "results reused if younger than 5 s" of the design is moot: costs are computed only when an enemy is picked (every 15 s); the held target needs one search per re-plan.
3. **A patrol or wander walk is interrupted** when a Hunt mission turns to hunting (`PrescheduleThink`, checked every 0.5 s): without it a Patrol|Hunt NPC kept walking to the end of its patrol goal after `hunt_after` (found in the first Patrol|Hunt run).
4. **`SCHED_FAIL` replaced** (not in the plan; found by the run with the player standing at the default start): the Half-Life failure schedule ends in `TASK_WAIT_PVS`, so a failed task far from every player froze the NPC for good (all four hunters sat in `Fail` for 170 s, 0 contacts). Own failure schedule: stop, idle, wait 1 s. With it the first contact at the default start came at t = 55.6 s (the hunt began at 20.2 s). This is very likely the human's "no NPC reached a standing player in 3 minutes".
5. `tf_npc_info` field `idlegoal=` (not `goal=`, which already means the nav goal node). Extra test-only aids: `tf_npc_mission ... anchor=host`, `tf_npc_anim <seq> loop [rate]`, `TFNPC hitplayer t=`, and `t=` on `TFNPC enemy` / `TFNPC shot`.
6. `tf_npc_mission` always re-anchors the NPC where it stands and restarts the contact timer (documented in `TACTICAL_FORCE.md`).

## 7. Implementation result (2026-12-01)

Fork PR #79 (merge commit; code commits: mission, ground diagnostics, failure schedule, docs), tag **tf-base-78**; the hl gitlink is tf-base-78. Built and run only in the worktree `D:\big-projects\hl-p14f` (own `dist\x64`); the human's `D:\big-projects\hl\dist\x64` was not touched and no `xash3d.exe` I did not start was stopped (every run stops only the PID it created).

**Verification** (evidence in `evidence/`)
- Builds: `build-test.log` (`build-game.bat x64 test`) and `build-game.log` (`build-game.bat x64`) clean.
- Self-tests (`run-test-selftests.log`, final code): `tf_npc_selftest` **174 passed, 0 failed** (96 before, 78 new in `TestMissionParse`, `TestIdleGoal`, `TestArea`, `TestHuntTarget`, `TestMissionTypeRow`); `tf_nav` 125, `tf_weapons` 760, `tf_accuracy` 300, `tf_scope` 127, `tf_trigger` 380, `tf_crosshair` 197, `tf_player_anim` 126: all 0 failed. No existing test changed.
- Missions on de_dust2_cz (`run-test-missions2.log`, `run-test-phunt-save.log`): wander (Defend, r 300) and the earlier guard run stay inside their post / area; patrol walks the map; Hunt runs to a standing player; Patrol|Hunt (after 10 s) switches at since=10.1 (`patrol or wander ends: hunt starts`); Defend|Hunt ignores a player outside the area and hunts one inside; return (anchor moved with `anchor=host`): `TFNPC return dist=678`, back inside the leash in 8.7 s; an unseen shot out of the area is clamped (`TFNPC leash ... clamped to node`). Save and load mid-hunt: mission, anchor and radius kept and hunting resumes (`run-test-phunt-save.log`; entity indices change on load as usual). The guard run itself was in a first cfg that is not kept (its god-mode line ran too early); the guard schedule shows `sched=TfGuard`, position unchanged over 12 s there.
- **Contact measurement** (`contact-*.txt`, one game per run; time = game seconds since the level started, the NPCs spawn at about 1 s and the player is moved to the spot at about 5 s; first `TFNPC hitplayer`; god mode; 4 NPCs on random `info_player_deathmatch` spots). Spots are on-waypoint positions: A (-870 -800, the start corridor), B (79 -687, mid), C (142 239, far side). The CT spawn and B site of the design were not used: I do not know their coordinates on this map.

  | Mission | Spot A | Spot B | Spot C |
  |---|---|---|---|
  | Hunt \| Patrol (default 3), 5 runs each | 28.5, 26.2, 28.2, 35.9, 24.7 | 13.4, 13.9, 13.8, 13.6, 13.6 | 38.2, 19.1, 17.9, 15.8, 15.5 |
  | Patrol only (2), 2 runs each (indicative) | 14.1, 14.6 | 13.4, 25.8 | none in 122 s, 17.5 |
  | Hunt only (1), 3 runs | | | 14.2, 14.3, 14.8 |

  All 15 default-mission runs reach the player in under 40 s (target: 60 s). Patrol-only also meets a player near the spawn spots most of the time (the spots are close to where NPCs start) but missed one of six runs completely. With the player standing at the default start (`run-test-stand.log`, after the `SCHED_FAIL` fix) the first hit is at 55.6 s; before the fix there was none in 210 s.
- Listen server + second client (`run-test-mp.log`, `p14f_c2.cfg`): `players : 2 active`, hunters pick target 1 (24 picks) and 2 (180 picks) by path cost, no `Host_Error`.
- Real build (`run-game-sp.log`, `run-game-mp.log`, `run-game-nowaypoints.log`): `TFBUILD kind=game`; `tf_npc_mission`, `tf_npc_info`, `tf_npc_selftest`, `tf_npc_show_mission`, `tf_npc_attack`, `tf_dev_setpos` answer `Unknown command`; `tf_npc_test_mission` 3, `tf_npc_defend_radius` 512, `tf_npc_hunt_after` 20, `tf_npc_sniper_sight` 4096 exist; NPCs with the default mission reach the standing player at the default start (192 `TFSHOT hit player` lines within 150 s); listen server with a second client: 2 active, no `Host_Error` (no NPC hit in that 60 s window). The `fy_dust_c11` no-waypoints check was not repeated: that map is not in the worktree dist (the import skips the hand-edited file); `c1a0` printed no `TFNPC` line either way.
- Not done: `tf_npc_sniper_sight 2500` (the cvar is read in `Spawn`; not run); the clamp of a chase toward a *seen* enemy that cannot be fired at (only the investigate path was exercised).

**NPC floating report (the human: "Npc is floating on the ground")**
- Server: the NPC hull is `VEC_HUMAN_HULL_MIN` (z = 0, origin at the feet), `MOVETYPE_STEP`, `FL_ONGROUND` set, `UTIL_DropToFloor` in `MonsterInit`. `TFNPC ground` (every 0.5 s, `ground-gap-summary.txt`): over 1120 samples of 8 NPCs the origin minus the trace-down floor is 0.0 standing and 0.16 on average while running; the only gaps are 16 u at stair edges (3 of 191 moving samples). The lowest of the four foot bones above the floor is 0.17 u on average standing and 1.43 u moving (max 16.8 at a stride peak). The entity and the feet are on the floor; nothing is set in 3D: movement goes through the monster `MoveExecute` path to P14b floor points (`floor`, not the hull-centre `origin`).
- Screenshots at foot level, side on (`feet-idle-side.jpg`, `feet-walk-side.jpg`): the soles are on the floor line in idle and walk poses. `hunters-running.jpg`: a run stride shows both feet off the floor for a moment.
- **Result: no vertical offset found, so no code fix for it.** Two things can read as hovering, both confirmed: (a) the run animation plays at 0.41 of its natural speed (213 u/s against 519), which stretches the airborne phase of each stride; the walk plays at 2.85x; (b) NPCs cast no shadow on this map (entity shadows come from dynamic lights; the BSP is lit by lightmaps only), so nothing marks the contact with the ground. A contact shadow (client renderer) or run speeds closer to the animation is a decision for the human; I changed neither. A screenshot of the exact place where it floats would settle it.
- Explorer error box ("Windows cannot find '\\'"): it came from my own three attempts to start the second game instance with `cmd.exe //c "start \"\" xash3d.exe ..."` from Git Bash (the escaped empty title was mangled into `\\`). That command is gone: the second instance is started with PowerShell `Start-Process ... -PassThru` (`.tools/launch_c2.ps1`, not committed), which also returns the PID to stop. `scripts\run.bat` uses a proper `start ""` and was never involved. No such window was left open (checked by window title).

**How to try each mission** (test build, `+map de_dust2_cz`, console)
- `tf_npc_spawn 1 mp7 dist=300 mission=hunt` (or `mission=0`, `patrol`, `defend`, `3`, `hunt|defend`); `tf_npc_mission nearest <mask|names> [radius=300] [after=10] [anchor=host]`, or `all`, or an entity index from `tf_npc_info`.
- Guard: `tf_npc_mission nearest 0`. Wander: `defend radius=300`. Patrol: `patrol`. Hunt: `hunt`. Patrol then hunt: `patrol|hunt after=10`. Defend and hunt only inside the area: `defend|hunt radius=300`. Leash: `tf_npc_mission nearest defend radius=200 anchor=host` while the NPC is far away (it walks back).
- `tf_npc_show_mission 1` (rings and hunt lines), `tf_npc_debug 1` (`TFNPC mission / hunt / return / ground`), `tf_npc_info` (`mission= idlegoal= target= anchor= r= since=`); `+set tf_npc_test_mission 2` makes the spawner NPCs patrol only.
