# P15cf.9: Special Force bots hunt ghosts by "shooting to check": implementation plan

Approved in advance by the human (2026-12-23, delegated to the main session): follows `description.txt` and `architecture-design.md` without deviation of behaviour.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cf9-ghost-special-force-bots` from `tf-base-335`, PR into `master`, tag `tf-base-336`.
- hl: `features/p15cf9-ghost-special-force-bots` from `main`, PR bumping `game/primext` to `tf-base-336`, with this folder and the evidence.

## Changes (fork `game/primext`)
- New `game_shared/bot/tf_bot_ghost.{h,cpp}` (pure, both DLLs): `NoticesGhost` (D9.3), `GhostAimAccuracy` (D9.4, `kGhostAimFactor` 0.5), `CheckShots`, `PickCue`, `CheckState` with `OnCue`, `OnShotFired`, `OnHitGhost`, `Tick`, the constants of the contract.
- New `server/bot/tf_bot_ghost_server.h` + `tf_bot_ghost_run.cpp`: `tf_ghost_bot::Frame` (D9.5 footstep cues, one per ghost and bot every 0.5 s, only a ghost's running steps, Special Force bots that are not deaf or blind), `tf_ghost_bot::SfAwareOf` (D9.10), and the `CTfBot` members `GhostCheckStep` (Listen -> Check -> Attack, D9.7 / D9.8 / D9.9), `GhostAttackFire` (the P15cf.4 band, fire mode and zoom at the attack point through `DecideFire`), `NoteGhostCue`, `NoteGhostHitBy`, `NoteGhostNoticed`, `OnGhostDamaged`, the D9.11 log lines (both builds).
- `server/bot/tf_bot.h`: `GhostSense` (per-bot state), the members above; `server/bot/tf_bot.cpp`: `RunAlive` calls `GhostCheckStep` before the task dispatch.
- `server/bot/tf_bot_perception.cpp`: a Special Force bot in a Ghost match applies the notice rule to a ghost in the Seen loop (still never, hit 1.5 s, 3 m, 10 m in sight) and skips ghosts in the Server note and the pre-aim (D9.2).
- `server/bot/tf_bot_brain.cpp`: `AimShot` halves the accuracy against a ghost (D9.4); the aim log line gains `ghost=`; `ClearKnowledge` resets the ghost state.
- `server/bot/tf_bot_manager.{h,cpp}`: `OnDamageDealt` (D9.8), `NoteGhostHitBy` in `OnDamaged`, `tf_ghost_bot::Frame` in `Frame`; `server/player.cpp`: `TakeDamage` calls `OnDamageDealt`.
- `server/tf_ghost_server.{h,cpp}`: `IsStill`, `StepsHeard` (accessors of P15cf.7 / `tf_speed::FootstepHeard`).
- Tests: `client/tf_bot_selftest.cpp` (`TestNoticesGhost`, `TestGhostAim`, `TestCheckShots`, `TestPickCue`, `TestCheckState`), `server/bot/tf_bot_ghost_test.cpp` (`tf_test_ghostsf`, test build, registered and framed from `tf_bot_manager.cpp`).
- `TACTICAL_FORCE.md`: "Special Force bots in a Ghost match (P15cf.9)".
- No FGD change (no weapon), no weapon data file, no environment variable, no database, no existing test touched. Waypoints still win (`TestNavSourcePriority` is not touched and is run).

## Test cases
- `tf_bot_selftest`: notice rule (still never, hit 1.0 s, hit 1.6 s still, 2.9 / 3.1 m, 9.9 / 10.1 m seen, NaN); aim 64 -> 32, 68 -> 34, 0, 150 -> 75, clamp, NaN; shots (shotgun 1, rifle / SMG / sniper 2 or 3, roll 0.5); cue pick (freshest, nearest on a tie, 1.5 s age, none); state machine (cue -> Check, fight / blind / no shots / re-arm block, shots counted down, hit -> Attack until +3, second hit +2 -> +5, Tick -> Listen, hit in Listen, shot and cue in Attack).
- `tf_test_ghostsf` (in game): a still ghost at 2 m never known; a walking ghost at 8 m in view noticed (sight), at 12 m not; a walking ghost at 2.5 m behind noticed (touch); a running ghost at 10.08 m (heard, not noticed) makes a step cue and 2 or 3 single checking shots (semi on the AK-47's semi mode, a tap on an auto-only gun, one shot of a shotgun); hits through the real `TakeDamage` start the attack, a second hit restarts it, it ends 3 s after the last hit; a ghost hitting the bot is noticed; an SF teammate running makes no cue; a flashed bot checks only after the flash.

## Existing tests touched
None.

## Evidence
`evidence/` (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, de_dust2_cz with its `.pwf`): logs, cfg scripts, screenshots, and a real-build smoke run.

## Results (test build de_dust2_cz, `+tf_mode ghost`, listen server, 2 Rebel bots (normal) + 2 Special Force bots (expert), human host as an unseen observer)
- `tf_bot_selftest` 1223 passed / 0 failed (the new notice, aim, shots, mode, cue and state cases included), `tf_ghost_selftest` 59/0, `tf_navmesh_selftest` 233/0 (`TestNavSourcePriority` passes), `tf_nav_selftest` 153/0 (`run-nav.log`).
- `run-a.log` (`cf9_a.cfg`, all 26 `tf_test_ghostsf` checks ok): a still ghost at 2 m in front and behind never in the bot's memory, not noticed, no check; a walking ghost at 8 m in view noticed (`why=sight dist=8.0`), at 12 m not noticed and not known, no cue (a walk is silent), no check; a walking ghost at 2.5 m behind noticed (`why=touch`); an SF teammate running 6 m behind: no cue, no check, 0 shots; a ghost hitting the bot while still, 6 m behind: noticed (`why=hit`), and after the 1.5 s the hit position is a cue (`ghost-cue kind=hit`), then `ghost-check shots=2 mode=semi` and 2 `ghost-shot` lines. `TFBOT aim ... ghost=1` lines show the halved accuracy (about 24-26 % for a range of 45-53 %, normal bot; expert 64-68 % -> 32-34 %).
- `run-b.log` (`cf9_b.cfg`): a running ghost at 10.09 m (heard, beyond the 10 m sight; expert hearing 1.0 = 400 u) makes step cues and `ghost-check shots=2|3 mode=semi` with the AK-47 and the Galil (3 checks, 7 shots, every shot a `ghost-shot` line, the semi mode only), `shots=1 mode=shotgun` with the M3 (one shot per check); a running ghost 6 m behind is heard, the bot turns and notices him by sight (`why=sight`) before the first shot, the normal fight takes over; a real hit starts the attack (`ghost-hit until=+3.0`, a second one `restart=1`); the deterministic window: `hit`, `evict`, `hit` 2 s later, the attack ends `why=window` 3.00 s after the last hit; a flashed bot (`sight=2`) makes no check until the flash ends, then checks and hits.
- `run-c.log` (`cf9_c.cfg`): real checking shots hit the moving ghost, `ghost-hit` then `ghost-attack-end why=window`, 3.01 s after the last hit; `shots/` holds the contact sheet of 24 screenshots and a close-up of the three frames around the hit (the revealed ghost, the muzzle flash light; the blood sprite is small at this distance and is not clearly visible: the hit itself is proved by the `ghost-hit` line coming from `CBasePlayer::TakeDamage` and by the ghost's health).
- `run-nonghost.log` (`cf9_nonghost.cfg`, `tf_mode classic`, 4 expert bots): `TFGHOST match=off`, 0 `ghost-` lines, 152 `TFBOT fire` lines: the other game plays are unchanged.
- Real build: `smoke-real-build.txt` (MP Ghost with 4 bots, quiet engine.log, 0 Host_Error / Sys_Error; `smoke-map.bat de_dust2_cz 40`: engine log OK).
- Notes: (1) a `tf_test_ghostsf` run with a wait alias that is not defined passes trivially: the cfgs define every alias they use; (2) the fire-mode "tap" (an auto-only weapon) has no live weapon today (every rifle and SMG has Semi): it is pinned by `TestCheckMode` and the code path (`CheckModeFor`).
