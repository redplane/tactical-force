# P15cf.8: The ghost runs 10 % faster: implementation plan

Approved in advance by the human (2026-12-23, delegated to the main session): follows `description.txt` and `architecture-design.md` without deviation.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cf8-ghost-speed` from `tf-base-334`, PR into `master`, tag `tf-base-335`.
- hl: `features/p15cf8-ghost-speed` from `main`, PR bumping `game/primext` to `tf-base-335`, with this folder and the evidence.

## Changes (fork `game/primext`)
- `game_shared/weapons/tf_speed.{h,cpp}`: `kGhostPhysKey` "tfgh", `GhostFactorFromKey`, `EffectiveMaxSpeed( ..., frozen, speedFactor = 1 )` (multiplies only a living, unfrozen player, after the weapon penalty), `CrouchMoveScale( maxspeed, speedFactor = 1 )` and `CrouchCommandScale( maxspeed, input, speedFactor = 1 )` (the crouch floor scales). `kGhostSpeedFactor` / `kGhostRunSpeed` are reused from P15cf.7 (not duplicated). Static assert: a ghost run is above `kRunThreshold`, the walk below.
- `server/player.cpp`: the `EffectiveMaxSpeed` call passes `kGhostSpeedFactor` for `tf_ghost_server::IsGhost( this )`; `SyncPhysKey` from PostThink and from `Killed`; test-build `TFSPEEDLOG` gains `player=` and `ghost=`.
- `server/tf_ghost_server.{h,cpp}`: `SyncPhysKey` (sets the physics key `tfgh` to "1" / "0" only when it changes; log `TFGHOST speedkey`).
- `client/weapon_predicting_context.cpp`: the prediction reads the key (`gEngfuncs.PhysInfo_ValueForKey`).
- `game_shared/playermove.cpp`: PM_Duck reads the key (`pmove->PM_Info_ValueForKey( pmove->physinfo, "tfgh" )`) and passes the factor to the two crouch scales.
- Tests: `client/tf_ghost_selftest.cpp` (`TestGhostSpeed`, 14 new checks), `server/tf_ghost_test.cpp` (`tf_test_ghost speed`).
- `TACTICAL_FORCE.md`: "Ghost speed" bullet.
- No FGD change (no weapon), no weapon data file, no environment variable, no database.

## Test cases
- `tf_ghost_selftest` / `TestGhostSpeed`: ghost knife 162.25; shield 117.5 -> 129.25; frozen 1, dead and observing 0; factor 1 equals today's for every penalty; NaN / 0 / negative factor counts as 1; `GhostFactorFromKey` ("1", "0", "", null, "yes", "11"); crouch 54.0 vs 49.1 under every load incl. the shield; factor 1 crouch scales equal today's; crouch + full input; frozen / maxspeed 0 keep the plain factor; walk stays 68.75 and silent, ghost run heard.
- `tf_test_ghost speed` (server, test build): every player's real `maxspeed` and key against the rule (living ghost 162.25 / shield x 1.1 and "1"; Special Force today's value and no "1"; a killed ghost "0").
- Existing tests touched: none.

## Evidence (test build, then real build)
`evidence/`: `run-a.log` (ghost human: self-tests, `tf_test_ghost speed`, measured run, crouch, walk, shield, shield crouch), `run-b.log` (Special Force human, same course), `run-c.log` (a killed ghost's key goes to 0), `shots/`, `cf8_*.cfg`, `smoke-real-build.txt`.

## Results (test build, de_dust2_cz, Ghost mode, listen server with bots)
Measured steady-state speed of the human (TFSPEEDLOG, grounded): ghost knife run 162.0 (maxspeed 162.25), Special Force knife run 147.0 (147.5); ghost crouch 54.0, Special Force crouch 49.1; ghost walk 68.0 and Special Force walk 68.0 (command 68.0, TFSTEP `played=0`: silent); ghost with the shield 129.0 (maxspeed 129.285 = 117.5 x 1.1), ghost shield crouch 54.0. A Rebel bot runs at 162.3. P15cf.7's opacity maps 162.25 to renderamt 26 (10 %), so a running ghost now reaches it. `tf_ghost_selftest` 59 passed / 0 failed (14 new); `tf_test_ghost speed` 8 / 0 (run-a), 6 / 0 and, after `kill`, 5 / 0 with the key back to "0" (run-c); on-screen `cl_showerror 1` showed no prediction error during the runs (`shots/`; only the "player teleported" lines of the scripted `tf_dev_setpos`). Real build: MP Ghost with bots and the `smoke-map.bat` load, quiet engine.log, no Host_Error (`smoke-real-build.txt`). Note: a dead player's `pev->maxspeed` is not refreshed by the existing code (his PostThink does not run); only the key is synced in `Killed`.
