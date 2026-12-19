# P15ca.18.3: implementation plan (pre-approved by the human)

## What reaches a killcam watcher today (found by reading the engine and the game)
- The engine filters sounds (`SV_StartSound`: `MSG_PAS_R`), temp entities sent `MSG_PVS` / `MSG_PAS` and events by the position of the CLIENT'S OWN ENTITY (`SV_CheckClientVisiblity`: `cl->edict->v.origin`, or the view entity). `SetupVisibility` plays no part in it. A dead victim's entity lies at position A, so every live sound, spark and event at A reaches him. This is the reported bug. The engine drops the message for a client whose entity is in the solid leaf (cluster -1).
- Temp entities sent `MSG_BROADCAST` / `MSG_ALL` (55 + 3 call sites) are not filtered at all.
- Pmove sounds (footsteps, wading) reach the engine through `pmove->PM_PlaySound`, not through the game's `EMIT_SOUND`.
- Fire events (`PLAYBACK_EVENT_FULL`) carry the gunfire sound, flash, shell and tracer; they reach the client and run its `pfnHookEvent` handlers.
- Live entities: only players, items and the bomb were already held back (`AddToFullPack`, P15ca.14). NPCs, grenades, projectiles and effect entities were sent.
- Client side effects of live messages: engine temp entities (drawn through `HUD_AddEntity`, sounds through `HUD_TempEntUpdate`'s callback), engine beams, particles and tracers (`DRAW_PARTICLES` -> `CL_DrawEFX`), engine dynamic lights (`GET_DYNAMIC_LIGHT`).

## Mechanism chosen (the engine stays stock)
Server (new `server/tf_killcam_gate.{h,cpp}`, wraps the game's own copy of the engine function table `g_engfuncs` in `GiveFnptrsToDll`, and `pfnPM_Move`):
1. **Park**: while at least one client is watching (`tf_killcam_server::Watching`: replay playing, not skipped), every `pfnEmitSound`, `pfnEmitAmbientSound`, `pmove->PM_PlaySound` call and every `MSG_PVS` / `MSG_PAS` (and `_R`) message end is made with the watcher's `edict->v.origin` moved to a point outside the map for the length of that one engine call (the engine filter then finds him in no cluster and sends him nothing). The origin is restored right after (never relinked, no other code runs in between). The source entity of a sound is never parked.
2. **Split**: a temp entity sent `MSG_BROADCAST` / `MSG_ALL` while somebody watches is recorded (the `WRITE_*` calls are wrapped) and sent as one `MSG_ONE` / `MSG_ONE_UNRELIABLE` per human client that does not watch. With nobody watching every message is passed through untouched.
3. **Entities**: `AddToFullPack` drops, for a client in a killcam, every live entity that is not his own, not a map brush entity: players / NPCs, owned entities, free-moving entities (toss, bounce, fly, step, walk) (pure rule `tf_killcam::LiveEntityReachesWatcher`).
4. **Voice**: `pfnVoice_SetClientListening` switches every talker off for a watcher for the length of the replay and back on afterwards.
Client (the game DLL hooks):
5. every gunfire / impact event handler (`events/game_event_manager.cpp`, 28 lambdas) returns at once while a replay plays (`tf_killcam_client::DropLiveEvent`): no flash, tracer, shell, event sound, impact;
6. `HUD_AddEntity`: a temp entity is not drawn during a replay unless it carries `kReplayMark` in `curstate.iuser4` (the two flash spawners mark the replay's own muzzle flashes); `HUD_TempEntUpdate` wraps `Callback_TempEntPlaySound` (no live shell bounce sound);
7. `R_DrawParticles` (engine beams, particles, tracers) and the engine dynamic lights (`R_SetupDynamicLights`) are skipped during a replay.
The replay's own shot sounds (`EV_PlaySound`), flashes and puppets are untouched. Brush entities (doors, lifts) are not held back: the replay does not record them (known gap, listed in the PR).

Why not `SetupVisibility`: the engine does not use it for sounds, temp entities or events (only for the entity packet), so moving the PVS / PAS there changes nothing for them. Why not `SET_VIEW` to a hidden entity: it changes the client's view entity (prediction, view code) for a side effect that the park does without.

## Changes (PrimeXT branch `tf/p15ca18-3-killcam-no-present` from `tf-base-291`, tag `tf-base-292`)
- `game_shared/tf_killcam.{h,cpp}`: `kReplayMark`, `kSvcTempEntity`, `LiveEntityFacts`, `LiveEntityReachesWatcher`, `TempEntityNeedsSplit`, `ClientDrawsTempEntity`, `ClientRunsLiveEvent`.
- `server/tf_killcam_gate.{h,cpp}` (new, in `server/CMakeLists.txt`), `server/tf_killcam_server.{h,cpp}` (`Watching`, `WatcherEdicts`, call of `tf_killcam_gate::Frame`; test build: `tf_test_killcam live [always]`, cvar `tf_dev_killcam_present`), `server/dll_int.cpp` (Install, `pfnPM_Move`), `server/client.cpp` (`AddToFullPack`).
- `client/tf_killcam_client.{h,cpp}`, `client/entity.cpp`, `client/events/game_event_manager.cpp`, `client/render/gl_rmain.cpp`, `client/render/gl_dlight.cpp`.
- `client/tf_killcam_selftest.cpp`: `TestNoPresent` (17 cases).
hl: branch `features/p15ca18-3-killcam-no-present`: gitlink bump and this folder. No FGD, loadout, data file, README, env var or DB change; no new weapon.

## Tests
- Self-test `tf_killcam_selftest` (test build): every branch of the four pure rules.
- Evidence run (test build, de_dust2_cz, tdm, 3 bots, `TF_LOADOUT_DIR` scratch, no-mouse run.bat): `tf_test_killcam near`, `kill burst` (the bot kills the human), then `tf_test_killcam live always`: the killer bot stands at the death spot A and, every 0.15 s, fires a real shot, plays a step sound, sends sparks `MSG_PVS` and (every 5th) an explosion `MSG_BROADCAST`; a live owned entity stands at A. Two runs of the same script: `tf_dev_killcam_present 0` (the fix) and `1` (the old behaviour). TF log lines count what was held back (`TFKCGATE`, `TFKILLCAM client held back`, `TFKCLIVE`); the engine's own sound list (`s_show 1`, on the screenshots) shows the sounds actually playing.
- WebP and contact sheets of both runs, looked at frame by frame.
- Real-build smoke run (`scripts\smoke-map.bat`), SP map and MP map.

## Single-player / multiplayer
The killcam exists only in multiplayer (`Eligible`: `SkipWhy::SinglePlayer`). The gate does nothing while nobody watches (every wrapper passes straight through), so SP and MP without a killcam are unchanged. Bots as attackers: the evidence run uses a bot as the live shooter.

## Evidence (test build, de_dust2_cz, tdm, 3 bots; scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`; PrimeXT PR #292, tag `tf-base-292`)
- Self-test `tf_killcam_selftest`: 129 passed, 0 failed (17 new `NoPresent` cases).
- Same script twice, the live shooter being the killer bot standing at the death spot A (a real shot every 0.15 s, a step sound, sparks `MSG_PVS`, an explosion `MSG_BROADCAST` every 5th shot, an owned live entity at A):
  - fix (`tf_dev_killcam_present 0`): client line `held back from the live game: events=15 temp-entity-draws=15 ... | replay itself: shot-sounds=14 muzzle-flashes=14` (14 recorded shots = 14 replay sounds and flashes; 15 live shots while watching = 15 live events dropped); server `TFKCGATE` lines: 16 step sounds, 18 pmove (footstep) sounds, 4 broadcast temp entities split with `sentTo=0` (the only human was the watcher) and ~20 to 30 live entities dropped per second. The engine's own sound list on the screenshots (`s_show 1`) shows only the replay's `weapons/<code>/<code>.wav` at the killer's recorded position.
  - old behaviour (`tf_dev_killcam_present 1`): `live let through: events=19 temp-entity-draws=250 temp-entity-sounds=2`; the screenshots show the live explosions, sparks, the live entity and five sound channels (step, explosion) at A.
  - First run found a gap (pmove footsteps of the live bot at A reached the watcher): closed by wrapping `pfnPM_Move`'s `PM_PlaySound`.
- WebP (git-ignored) of both runs reviewed frame by frame: `.tools/killcam_fix.webp` (clean replay: the replay's own flash only), `.tools/killcam_before.webp` (live explosions and flashes at A).
- Real build smoke: `scripts\smoke-map.bat de_dust2_cz 40` logcheck OK; a listen server `+maxplayers 4` with 2 bots, 30 s: no Host_Error / Sys_Error / crash (logcheck OK).

## Known gaps (honest list)
- Map brush entities (doors, lifts, pushables) are sent live: the replay does not record them.
- `CHAN_STATIC` sounds and any `MSG_BROADCAST` / `MSG_ALL` message that is not a temp entity are not held back (HUD text, user messages: out of scope).
- Sounds the engine itself starts without the game (none found in the game's paths) are not covered.
- A fire event whose invoker is not in the packet is dropped on the client, not on the server (the watcher still receives the bytes, plays nothing).
- Skipped killcam: a few frames between the skip key and the server's Stop message keep the gate on the client side only (the client's `Active()` follows its own clock).
