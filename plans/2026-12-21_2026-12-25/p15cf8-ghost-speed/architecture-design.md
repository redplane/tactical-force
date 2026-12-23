# P15cf.8: The ghost runs 10 % faster: architecture design

- **Task:** P15cf.8 (`plans/2026-12-21_2026-12-25/p15cf8-ghost-speed/`), feature F15cf.8. Multiplayer only (Ghost).
- **Depends on:** P15cf.2 (`IsGhost`). Independent of P15cf.6 / .7 (no shared file except the constant `kGhostSpeedFactor`, which whichever task
  lands first adds to `tf_speed.h`).
- **Branches:** fork `tf/p15cf8-ghost-speed` from the latest `tf-base-N`; hl `features/p15cf8-ghost-speed`.
- **Status: ready.** No existing self-test changes (every new argument has a default that keeps today's value).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

A living ghost's top speed is his normal top speed (after the weapon / shield penalty) x 1.1: 162.25 u/s with the knife, his crouch speed +10 % too,
the walk 68.75 u/s unchanged and silent, the same on the server and in his client's prediction; the Special Force unchanged.

## Findings (code)

- The server sets `pev->maxspeed` from `tf_speed::EffectiveMaxSpeed( alive, observing, hasWeapon, penalty, frozen )` every frame
  (`server/player.cpp:2583`); the client prediction computes the same function for its own player (`client/weapon_predicting_context.cpp:154`), so a
  factor known only to the server would rubber-band.
- PM_Duck scales a crouched command with `tf_speed::CrouchMoveScale( maxspeed )` = max( 0.333, `kMinCrouchSpeed` 49.1 / maxspeed ) and
  `CrouchCommandScale` (`game_shared/playermove.cpp:1815-1820`). With 162.25 the plain 0.333 already gives 54.0 (+10 %), but under the shield
  (maxspeed below 147.5) the 49.1 floor would keep a ghost at the Special Force's crouch speed: the floor must scale too.
- The walk is the client's command (`cl_forwardspeed x cl_movespeedkey` 68.75, capped by `WalkCommandScale`), not maxspeed: a ghost's walk stays
  68.75 and silent (`FootstepHeard`, run threshold 75).
- Physinfo keys travel to the client and into pmove (precedent: `tfeye`, `client/r_view.cpp:719`; `slj`); `pmove->physinfo` is read in shared PM code.
- The ladder top speed is `MAX_CLIMB_SPEED` (fixed, not maxspeed); swimming clips to maxspeed (so the +10 % applies in water on both sides).
- Bots move with `pev->maxspeed` as their run command (`server/bot/*`), so a ghost bot gets the same speed.

## Decisions

| # | Decision |
|---|---|
| D8.1 | `tf_speed::kGhostSpeedFactor` = 1.1 (decision 23). `EffectiveMaxSpeed` gains `speedFactor` (default 1): alive, not observing, not frozen -> `SpeedFromPenalty( penalty ) x speedFactor` (162.25 with the knife; the shield's speed x 1.1). Frozen (the plant / defuse 1 u/s and the round freeze) and dead / observing are unchanged (never multiplied). |
| D8.2 | **The flag both sides read:** the physinfo key `tfgh` ("1" for a living ghost, "0" otherwise), set by `tf_ghost_server` when the player spawns, dies, changes team and at the map start (only when the value changes). `tf_speed::GhostFactorFromKey( value )` -> 1.1 for "1", else 1. The server uses `tf_ghost_server::IsGhost( pl )`; the client prediction and PM_Duck read the key (`gEngfuncs.PhysInfo_ValueForKey` / `pmove->PM_Info_ValueForKey( pmove->physinfo, "tfgh" )`). |
| D8.3 | **Crouch:** `CrouchMoveScale( maxspeed, speedFactor = 1 )` and `CrouchCommandScale( maxspeed, input, speedFactor = 1 )` use the floor `kMinCrouchSpeed x speedFactor` (54.0 u/s for a ghost), so a crouched ghost is 10 % faster than a Special Force player under the same load (with the shield too). |
| D8.4 | **Walk** unchanged (68.75, silent). **Ladder** unchanged (`MAX_CLIMB_SPEED`, no +10 %). **Swimming** +10 % naturally (it clips to maxspeed on both sides). Stated in `TACTICAL_FORCE.md`. |
| D8.5 | **Log:** the existing `TFSPEED max=` line already prints the new maxspeed; the test-build `TFSPEEDLOG` line gains `ghost=<0|1>`. |

## Database changes / API changes / Environment variables

None. The physinfo key `tfgh` is engine-internal (no cvar).

## Contract

```cpp
// game_shared/weapons/tf_speed.h
constexpr float kGhostSpeedFactor = 1.1f;			// P15cf.8 (human 2026-12-23): a ghost runs 10 % faster (147.5 -> 162.25)
constexpr const char *kGhostPhysKey = "tfgh";
float GhostFactorFromKey( const char *value );			// "1" -> kGhostSpeedFactor; nullptr, "", "0", anything else -> 1
float EffectiveMaxSpeed( bool alive, bool observing, bool hasActiveWeapon, float weaponPenalty, bool frozen = false, float speedFactor = 1.0f );
float CrouchMoveScale( float maxspeed, float speedFactor = 1.0f );
float CrouchCommandScale( float maxspeed, float inputMagnitude, float speedFactor = 1.0f );
static_assert( kBaseMaxSpeed * kGhostSpeedFactor > kRunThreshold && kMinMaxSpeed < kRunThreshold, "a ghost run is heard, his walk is not" );

// server/tf_ghost_server.h
void SyncPhysKey( CBasePlayer *pl );				// sets tfgh to "1" / "0" when it changed (spawn, death, team change, map start)
```

## Files to change (fork)

- `game_shared/weapons/tf_speed.{h,cpp}`.
- `server/player.cpp` (the `EffectiveMaxSpeed` call passes `tf_ghost_server::IsGhost( this ) ? kGhostSpeedFactor : 1`; `SyncPhysKey` in Spawn /
  Killed), `server/tf_ghost_server.{h,cpp}` (`SyncPhysKey`, the team change hook).
- `client/weapon_predicting_context.cpp` (the factor from the key), `game_shared/playermove.cpp` (PM_Duck reads the key once per move).
- Tests: `client/tf_ghost_selftest.cpp` (`TestGhostSpeed`, below), `server/tf_ghost_test.cpp` (`speed` sub-command).
- `TACTICAL_FORCE.md`; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-tests (pure, in `tf_ghost_selftest` `TestGhostSpeed`):
- `EffectiveMaxSpeed( true, false, true, 0, false, kGhostSpeedFactor )` = 162.25; with the shield's penalty = the shield speed x 1.1; frozen -> 1
  (not 1.1); dead -> 0; observing -> 0; factor 1 equals today's value for every registry weapon (no Special Force change).
- `GhostFactorFromKey`: "1" -> 1.1; "0", "", nullptr, "yes" -> 1.
- `CrouchMoveScale( 162.25, 1.1 )` x 162.25 is about 54.0 (the larger of 0.333 x 162.25 = 54.03 and the floor 49.1 x 1.1 = 54.01); with the shield maxspeed x 1.1 the crouched top
  speed is 1.1 x the Special Force crouched top speed under the shield (both computed); `CrouchMoveScale( m, 1 )` equals today's for 10 values.
- `CrouchCommandScale` with factor 1.1 at full input gives the ghost crouch top speed; factor 1 rows equal today's.
- the walk: `WalkCommandScale` is unchanged and 68.75 < `kRunThreshold` (no footstep).

Server in-game test `tf_test_ghost speed` (test build, `tf_mode ghost`): a ghost with the knife has `maxspeed` 162.25 and the key "1"; a Special Force
player 147.5 and "0"; the ghost with the shield = the shield speed x 1.1; a ghost killed -> key "0"; a team change Rebel -> Special Force -> "0".

Existing tests that must change: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `tf_dev_speed_log 0.5`)

`TFSPEEDLOG` lines of the measured top speed of a running ghost (about 162 u/s) and a running Special Force player (about 147.5) on the same map; a
ghost walking at 68.75 with no footstep sound (no `TFSTEP` / footstep line); a ghost with the shield; the ghost's own screen without rubber-banding
(no prediction error lines, a short clip or screenshots); self-test and `tf_test_ghost speed` PASS; real-build and single-player smoke runs.

## Done when

The self-tests and `tf_test_ghost speed` pass, the measured speeds match, both builds and the smoke runs are clean, `TACTICAL_FORCE.md` documents the
ghost speed rule.
