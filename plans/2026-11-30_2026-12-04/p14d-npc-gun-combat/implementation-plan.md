# P14d implementation plan: the human NPC fights with its gun

STATUS: IMPLEMENTED (plan approved by the human 2026-12-01, both questions at their defaults). Result in section 7.

Developer plan, 2026-12-01. Contract: `description.txt` + `architecture-design.md` (APPROVED 2026-12-01, including the "Amendment for P14e" section; every question decided). Predecessors merged: P14a (#86), P14e (#87), P14b (#88, `tf-base-73`), P14c (fork PR #75, `tf-base-74`, hl #89). Preflight: hl `main` is pulled and `game/primext` is at `tf-base-74`.

## 1. Branch / PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14d-npc-gun-combat` | tag `tf-base-74` | PR into fork `master`, merge, tag **`tf-base-75`** |
| `redplane/tactical-force` (hl) | `features/p14d-npc-gun-combat` | `main` | gitlink -> `tf-base-75`, plan (with result section), evidence; PR ready for review, merged by me after the tests pass (merge commit) |

Nothing unmerged to stack on. The hl PR adds the (today untracked) `p14d-npc-gun-combat/` folder. No Backport trailer needed.

## 2. Changes

### 2.1 Fork (`game/primext`)

New, pure (`game_shared/npc/`, already globbed by both CMake files, no CMake change):
- `tf_npc_team.{h,cpp}`: `kNoTeam`, `Relation`, `Relationship( selfTeam, otherTeam, otherIsNpc, otherAliveTarget )`, `SameTeam`.
- `tf_npc_aim.{h,cpp}`: `kMaxDeviationDeg`, `ClampPercent`, `CurrentAccuracy`, `ConeHalfAngleDeg`, `Deviate`, `AdvanceAimTime` (signatures as design section 5).
- `tf_npc_weapon.{h,cpp}`: `Pose`, `CombatStyle`, `Spec`, `SpecFor`, `StyleFor`, `Count`, `At`, `kUnlimitedReserve`, `Reload`, `OutOfAmmo`. One row per NPC-usable weapon (MP7, P90, AWP, AR-10, Dragunov) built from the weapon header macros (`<W>_MAX_CLIP`, `_CYCLE_TIME`, `_RELOAD_TIME`, `_DISTANCE`, `_TRACER`, `<W>_CODE`; fire sound `TF_WEAPON_FIRE_SOUND( <W>_CODE )`). The bullet type is the `BULLET_PLAYER_*` enum the weapon's `.cpp` passes to `FireBullets` (it is a literal in each `.cpp`, not a header macro: the row names the same enum, and `TestNpcWeaponSpecs` pins each row to the registry/bullet table so a mismatch in id or an unknown bullet row fails). The `Spec` table lives next to the combat style rows (SMG / sniper).

New, server (`server/`):
- `server/tf_bullets.{h,cpp}`: `IBulletDamageFilter`, `TF_FireBullets( shooter, bullets, origin, orientation, distance, spread, bulletType, seed, damage, filter )`: the body of `CServerWeaponLayerImpl::FireBullets` moved verbatim (seeded gaussian pellets, `tf_ballistics::DamageAtDistance`, `TraceAttack`, texture sound, decal, bubble trail, `ShotScan` P13o), with `player` replaced by `shooter` and one added `filter->ApplyDamage` check before `TraceAttack` (a skipped hit still stops the bullet, decals and sound unchanged). The weapon-layer `FireBullets` becomes a one-line call; the `TFSHOT hit` log line stays identical. The random generator for the pellet seeds is passed in / made local, so the player path keeps its exact numbers.

Changed, server:
- `server/npc/npc_base.{h,cpp}`: `IRelationship` override through `tf_npc_team::Relationship` (`TeamOf( entity )`: an NPC returns its `Team()`, a player -1, Q15); `tf_npc_team` wrapper `TF_NpcTeamOf( CBaseEntity * )` in `npc_base.cpp` is the single place a later co-op task changes.
- `server/npc/npc_human.{h,cpp}` (the bulk): new schedules `SCHED_TF_CHASE`, `SCHED_TF_ENGAGE`, `SCHED_TF_RELOAD`, `SCHED_TF_SEARCH`, `SCHED_TF_INVESTIGATE` and tasks `TASK_TF_AIM`, `TASK_TF_FIRE_BURST`, `TASK_TF_RELOAD`, `TASK_TF_LOOK_AROUND`, `TASK_GET_PATH_TO_ENEMY_LKP` (route through the P14c `BuildRoute`); `GetSchedule` / `GetScheduleOfType` states (idle -> alert -> combat -> search); `CheckRangeAttack1` (design 4.4), `CheckRangeAttack2` returns FALSE (grenade extension point, commented); `CheckAmmo`; `GetGunPosition` = attachment 0; senses (`m_flFieldOfView` 0.5, sight range 2 048 / 4 096 by pose, `bits_COND_HEAR_SOUND` for combat sounds, damage from an unseen attacker sets the investigate direction); `TF_FireOnce` (design 4.5, steps 1-7, including the `TFNPC shot` log in the test build); the reload (4.6); `TF_Movement()`; per-think `AdvanceSustained` then `AdvanceAge` with the real movement; new saved fields `m_tfAccuracy`, `m_iTfReserve`, `m_flTfMinAccuracy`, `m_flTfMaxAccuracy`, `m_flTfReloadDone`, `m_iTfClip` already saved (P14c); unsaved timers re-derive after a load; `KeyValue` adds `min_accuracy`, `max_accuracy`, `reserve_ammo`; `SetAccuracyRange` / `SetReserveAmmo` accessors; `TF_DropNpcWeapon` keeps the magazine only (reserve not dropped, Q17) through the existing `TF_PackWeaponInBox`; an NPC that is out of ammunition returns FALSE from `CheckRangeAttack1` and goes through search to patrol.
- `server/npc/npc_blackops.cpp`: type row defaults `minAccuracy 60`, `maxAccuracy 97`, `reserveAmmo -1` read in `Spawn`.
- `game_shared/npc/tf_npc_types.{h,cpp}`: `NpcType` gains `minAccuracy`, `maxAccuracy`, `reserveAmmo` (and the reserved null `grenadeStrategy` slot, Q12).
- `game_shared/npc/tf_npc_loadout.cpp`: `NpcCanUse` also requires `tf_npc_weapon::SpecFor( e.weaponId )` (a weapon without a row is never picked; `ForCode` follows).
- `server/server_weapon_layer_impl.cpp`: `FireBullets` calls `TF_FireBullets` (no behaviour change).
- `server/game.cpp`: cvars `tf_npc_reaction` (1.0, clamped 0.25..4, **both builds**, the difficulty setting) and `tf_npc_attack` (1, **test only**, `#ifdef TF_DEV_TESTS`; in the real build NPCs always attack). `tf_npc_debug 1` gains `TFNPC shot / reload / enemy` lines (test only, per P14e).
- `server/npc/tf_npc_spawner.cpp` (test only): `tf_npc_spawn [count] [weapon-code] [side]` gains optional `team=<n>`, `min=<p>`, `max=<p>`, `reserve=<n>` arguments (needed for runs 5, 5b, 5c); nothing in the real build.

Changed, client (test only):
- `client/tf_npc_selftest.cpp`: the section-3.1 groups.

Docs: `TACTICAL_FORCE.md`, new section "NPC combat (P14d)" (teams and the Q15 hook, accuracy min/max and aim-in, reserve ammo, schedules, reaction cvar, the build split, the grenade extension point).

FGD: no weapon is added: **not changed**. Back-weapon / ground data files: not applicable. Sustained-fire rule: no new weapon; every NPC shot uses the weapon's own `SustainedFor` row (Q14), no override.

### 2.2 hl repo
- `game/primext` gitlink -> `tf-base-75`; this plan with a result section; `evidence/` (logs, run `.cfg` files, JPEG screenshots at most 1200 px wide). No script, README or env-variable change (the new cvars are listed in `TACTICAL_FORCE.md`; README does not list cvars individually beyond what P14c added: I will add `tf_npc_reaction` next to the `tf_npc*` note there if one exists).

### 2.3 Other impact
Database / diagram: none. HTTP API: none. Network: none new (`TE_TRACER`, `EF_MUZZLEFLASH` exist). Environment variables: none. Existing tests: none touched (section 4).

## 3. Test cases

No automated suite exists; the tests are the pure self-test (test build) plus logged runs. All new test code is `#ifdef TF_DEV_TESTS`. One function per group in `client/tf_npc_selftest.cpp`, each branch of the pure modules hit:

- `TestNpcWeaponSpecs`: rows for MP7, P90, AWP, AR-10, Dragunov; clip, cycle, reload, distance, tracer equal the header constants; bullet type has a `tf_ballistics` row; fire sound path non-empty and `weapons/<code>/<code>.wav`; no row for USP, Colt, M3, FAMAS, AUG; `SpecFor( 0 )` and an unknown id -> nullptr; `Count`/`At` cover every row; every `PickWeapon` result (roll sweep) has a spec; `ForCode( "m3" )` still nullptr.
- `TestCombatStyles`: `StyleFor( Smg )` / `( Sniper )`: `reactionMin <= reactionMax`, `burstPauseMin <= burstPauseMax`, `burstMin <= burstMax`, sniper `burstMax == 1`, `zoomed` and `crouchToFire` true for sniper only, SMG ranges 1 200 / 2 048 and sniper 4 096 / 4 096, aim-in 2 s / 3 s.
- `TestNpcTeam`: every row of the 4.0 table (ally, different team, -1 vs NPC, NPC vs -1, any vs player, dead / spectator ignored); `SameTeam( -1, -1 )` false, `( 2, 2 )` true, `( 1, 2 )` false.
- `TestNpcAim`: as 7.1 (`CurrentAccuracy` at 0 / half / full / beyond, swapped min > max, NaN, `aimInTime <= 0`; `ConeHalfAngleDeg` 0 / 50 / 100 and out-of-range input; `Deviate` at 100 % returns the axis, keeps the angle <= the cone for roll corners (0, 0), (1, 1), (0, 1), (1, 0), result unit length, a degenerate (vertical) axis; `AdvanceAimTime` grows while visible-in-cone and still, pauses when hidden < 1 s, pauses out of cone, pauses while moving, resets at >= 1 s unseen, never negative or above aim-in).
- `TestNpcReserve`: `Reload` with -1 (full, reserve stays -1), 100, 5, 0, a negative reserve other than -1, clip already full, clip larger than the size; `OutOfAmmo` all four combinations.
- `TestNpcSustained`: 10 MP7-row shots drop 1 % each and floor at 70 %; AR-10 drops 5 % per shot; sniper rows (AWP, Dragunov) keep the explicit drop / floor / stable time; recovery to 100 % after the stable time while still (1.2 s crouched), none while moving; 100 % NPC accuracy does not cancel the sustained term (the spread after 10 shots is larger than the first).
- `TestNpcTypeRow`: the `blackops` row has `minAccuracy 60`, `maxAccuracy 97`, `reserveAmmo -1`, null grenade slot; `min <= max`.

Server classes (engine-bound) are covered by the logged runs, the project's established form; there is no coverage tool, so no percentage is claimed.

### 3.2 In-game runs (test build `TF_EXPECT_KIND=test` unless stated; logs and screenshots in `evidence/`)

1. Self-tests: `tf_npc_selftest` and every earlier group (`tf_nav`, `tf_weapons`, `tf_accuracy`, `tf_scope`, `tf_trigger`, `tf_crosshair`, `tf_player_anim`, occlusion, hud, minimap) zero failed.
2. Single-player `+map de_dust2_cz`, design 7.2 items 1 to 7: `tf_npc_spawn 1 mp7` in view (reaction delay, bursts with pauses, `TFNPC shot` with `spread` growing and `sustained` falling, recovery in a pause, damage equals `TFSHOT` falloff, reload at 30); `tf_npc_spawn 1 awp` (crouch, settle, shots 1.45 s apart); cover -> chase by waypoints, search, patrol (`tf_nav_show 1` screenshot); a shot near an idle NPC out of view -> investigate; teams (two team-1 NPCs in a line of fire: no damage and no targeting; `team=2` and `team=-1` NPCs fight them); accuracy 5b (0/0, 100/100, default 60/97 `acc` rising over 2 s); reserve 5c (`reserve=45`: 30 + 15 rounds, then no attack, box with the magazine only); `tf_npc_attack 0`; kill mid-magazine and check the dropped weapon's rounds.
3. Save and load with NPCs in combat (accuracy state, reserve and clip saved): no duplicates, no crash.
4. **Listen server with a working second client** (item 8 of 7.2; the P14c run failed with `players : 1 active`). Method: the P14b-proven one: a second instance of the **same** install (not a stale `.tools\p11o\client2` copy, which stalls at "Verifying resources"), the host starts `+maxplayers 4 +map de_dust2_cz`, the second instance runs `connect 127.0.0.1` from its config, started after the host has finished loading, and the check is `status` showing `players : 2 active` before any evidence is taken. If it fails again I will log the client-side reason (the second instance's console), try the P14b launch pair once more with the first instance fully loaded, and report the cause rather than claim a pass. Checks: both players are targeted, NPCs always sent (a dropped weapon still culled), no `Host_Error`.
5. **Real build** (`scripts\build-game.bat x64`) smoke run: `TFBUILD kind=game`, an NPC engages the player and fires (no `TFNPC` debug lines, `tf_npc_attack` answers `Unknown command`, `tf_npc_reaction` exists), listen server with the second client, no `Host_Error`.
6. Both builds compile clean x64 (`build-game.bat x64 test`, `build-game.bat x64`); the real link has no test-only symbols.
7. `+map fy_dust_c11`: still `TFNPC spawn skipped: no waypoints`, no error.
8. Player weapon regression: fire an MP7 and an AWP as the player; `TFSHOT hit` lines and spread unchanged by the extraction.

Feel items (reaction, burst pacing, gun in hand while firing) are judged by eye on stills and reported honestly, not claimed from logs.

## 4. Existing tests touched

None. The `FireBullets` extraction keeps the player path and its `TFSHOT` lines; the only change to an existing function (`NpcCanUse`) adds a condition that is true for every weapon the P14c `TestLoadout` expects (it will be re-run to confirm).

## 5. Questions (each with a default)

1. **Weapon bullet type source.** The bullet type is a literal in each weapon `.cpp`, not a header macro, so the NPC spec row repeats it. Default: the row names the same enum and `TestNpcWeaponSpecs` checks it exists in the bullet table; I do not touch the five weapon files to add `<W>_BULLET_TYPE` macros. Say so if you prefer the macros (small change in five headers and `.cpp`s).
2. **Second client.** Default as in 3.2 item 4; if the second instance still cannot join, I report it as a failed check with the cause instead of passing the run.

## 6. Deviations
See section 7.

## 7. Implementation result (2026-12-01)

Fork PRs (merge commits into `master`): #76 tag **tf-base-75** (the plan), #77 tag **tf-base-76** (shooting animation, `tf_npc_patrol_run`, `TFNPC anim` / `seqmap` logs), #78 tag **tf-base-77** (`tf_npc_goto`, richer `tf_npc_info`). The hl gitlink is **tf-base-77**.

**Verification** (evidence in `evidence/`)
- Builds: `build-test.log` (`build-game.bat x64 test`) and `build-game.log` (`build-game.bat x64`) clean x64.
- Self-tests (`run-test-selftests.log`, final tag): `tf_npc_selftest` 96 passed 0 failed (7 groups for P14d + `TestNpcGoto`); `tf_nav` 125, `tf_weapons` 760, `tf_accuracy` 300, `tf_scope` 127, `tf_trigger` 380, `tf_crosshair` 197, `tf_player_anim` 126: all 0 failed. No existing test changed.
- Combat runs on de_dust2_cz (test build): `run-test-sp-smg-awp.log` (MP7 bursts, reload at 30, AWP single shots), `run-test-chase.log` (chase from 1370 u along the waypoints, engage at 654 to 865, then search and patrol), `run-test-team.log` (same team: no targeting; team 1 vs 2 and -1 vs -1 fight), `run-test-acc.log` (min/max 0: spray in 45 degrees; 100/100: first shot on target, spread still grows, sustained falls to 70 %), `run-test-res.log` (reserve 45: 30 + 15 rounds, then search and patrol), `run-test-snd.log` (a player's AWP shot is heard: investigate, then combat), `run-test-save.log` (save and load mid-combat: state and reserve kept, no duplicates), `p14d_*.cfg` are the scripts.
- Listen server (`run-test-mp.log` + `run-test-mp-client2.log`): **second client joined, `players : 2 active`**, NPCs target both players (`enemyidx=1` and `2`), no `Host_Error`. Real build: `run-game-sp.log` (NPCs spawn, `tf_npc_attack` / `tf_npc_spawn` / `tf_npc_selftest` / `tf_npc_goto` answer `Unknown command`, `tf_npc_reaction` exists, no `Host_Error`; an NPC hit the player in an earlier real run, `TFSHOT hit player`, because NPCs and the player only meet by chance without the test commands), `run-game-mp.log` (+ client 2, 2 active), `run-game-nowaypoints.log` (`TFNPC spawn skipped: no waypoints`).
- **Second-client outcome:** it works. The P14c failure was the launch line, not the game: `-rodir D:\Games` lost its backslash when the second instance was started through bash / cmd (`-rodir D:Games`), so the instance had no `valve` folder (`couldn't load gfx.wad`). With `-rodir D:/Games` (forward slash) and its own `-log client2.log` the client connects (`Verifying and downloading resources`, `client connected`).
- Screenshots: `p90-firing.jpg`, `awp-firing.jpg` (tracer visible), `walk-frames.jpg`, `run-frames.jpg`, `tf_npc_goto.jpg`.

**Animation investigation** (the human: "the npc animation is not working", "sliding, run animation not activated"). `TFNPC seqmap` (debug 3): the activities resolve to the same sequences as the by-name table (`Walk_Fixed` 0, `Run_New` 1, `idle1` 7, `standing_mp5` 16, `reload_mp5` 17). `TFNPC anim` lines (`anim-walk-patrol.log`, `anim-run-patrol.log`, `anim-chase-run.log`): idle seq 7 framerate 1.00 and the frame advances; patrol walk act 3, seq 0, framerate 2.85, measured speed 120 u/s; run act 4, seq 1, framerate 0.41, ground speed 519, measured speed 213 u/s; over every moving sample the activity was walk or run, never idle. The screenshot series (`walk-frames.jpg`, `run-frames.jpg`) shows the legs changing between frames. **One real defect found and fixed:** the aiming pose was frozen on frame 0 for the whole burst (no shooting animation); the looping shooting sequence now plays while it fires (`anim-fire.log`). I could not reproduce a sliding NPC with an idle sequence. Remaining suspects (not changed): the run plays at 0.41 of a 519 u/s sequence and the walk at 2.85x, which can look odd; the human only sees the run during a chase or search (patrol is walk, P14c Q8).

**Patrol and contact (the human: "I stand for a long time but don't see anything")**. The engine.log the human quoted (REAL build, `tf_npc_test_count 16`, nodes 374 x4 / 213 x3 / 3 x2 / 372 x2, `TFNAV stuck` 2->3 and 373->374) is **my own evidence run of the real build** (`run-game-sp.log`, started with `+set tf_npc_test_count 16`; it shares `dist\x64\engine.log`). No cfg of mine sets 16 permanently (`config.cfg` has no `tf_npc*` line); the default stays 4. In that run 16 NPCs spawned on `info_player_deathmatch` spots, 2 stuck links were reported and re-planned, and no NPC reached the player in about 3 minutes (0 `TFSHOT hit player`). NPCs do leave their spawn: in the test runs `tf_npc_info` positions move (for example idx 41 from -1024,-800 to -1813,-684 and idx 44 from -736,-896 to 42,-751 within a minute). I did not measure the mean time to first contact (a measurement run would have needed the test build in `dist\x64` while the human plays); with random waypoint goals at least 512 u away the contact is by chance. Options for the human to decide (not implemented): (a) patrol goals biased toward the nearest player's component, (b) after N seconds without contact one NPC hunts the nearest player (search at its last position), (c) `tf_npc_test_count` higher.

**Added after the plan, by request**: `tf_npc_goto [index|nearest]`, `tf_npc_info` with state / schedule / weapon / clip / reserve / position, `tf_npc_patrol_run`, `TFNPC anim` (debug 3); `scriptsun.bat` window 1600x900 by default (`TF_WINDOW_SIZE=WxH`, README row, `CLAUDE.md` and the three agent blocks).

**Engagement distances seen (test runs):** an SMG NPC that sees the player at 1370 u chases and engages at 654 to 865 u; an AWP NPC noticed at 1191 u and engaged at 607 u (its gun line was blocked by a ramp edge until then); NPCs spawned 106 to 525 u away engage at once. The approved ranges are unchanged (SMG 1200, sniper 4096 within the view cone and line of sight).

**Deviations from the plan**: the cvars `tf_npc_reaction` / `tf_npc_attack` live in `tf_npc_spawner.cpp` next to the other `tf_npc*` cvars, not in `game.cpp`; `NpcTeamFilter` in `npc_human.cpp`; the chase interrupt and the line check start at an aiming-pose height instead of the animated attachment (the gun hangs low while running); out of ammunition goes through `SCHED_TF_SEARCH` (Q11) with `IRelationship` returning R_NO; `CNpcBase` gained `TeamWasSet()` so a chosen team -1 is not replaced by the type default; the heard-sound filter also accepts a player sound of volume >= 400 (a player's gunfire); `TF_FireBullets` also covers the legacy damage branches.
