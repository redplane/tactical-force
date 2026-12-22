# P15cc.5: Kill cam shots are heard from where they were fired: architecture design

- **Task:** P15cc.5 (`plans/2026-12-21_2026-12-25/p15cc5-killcam-shot-sound-position/`). Feature F15cc.5. Multiplayer only (no kill cam in single-player).
- **Depends on:** none. Fourth in the build order; after P15cc.2 (same kill cam module: rebase on it). P15cc.1 reuses the sound helper defined here.
- **Branches:** fork `tf/p15cc5-killcam-shot-sound` from the latest `tf-base-N`; hl `features/p15cc5-killcam-shot-sound-position`.
- **Status: READY.** No open question.
- **Author:** architect agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307) and the engine's sound code. No production code.

## Goal

Every replayed shot is played as a positioned world sound at the shooter's recorded eye, with the live event's volume, attenuation and pitch, so the
engine's normal distance and direction rules apply relative to the replay camera.

## 1. Root cause (verified in the code)

- `tf_killcam_client::ShotEffects` (`client/tf_killcam_client.cpp:290-326`) plays each recorded shot with
  `EV_PlaySound( slot, org, CHAN_WEAPON, path, 1.0f, ATTN_NORM, 0, PITCH_NORM )` (line 303): the **sound entity is the shooter's player slot**.
- In a personal kill cam the victim's slot **is the local player**. The engine treats any sound of the listener's own entity as "the view entity":
  `S_IsClient( entnum )` -> full volume in both ears, no distance (`engine/client/sound/s_main.c:563-571`, `snd.entnum = rvp->viewentity`,
  line 1600), and its origin is forced to the view origin (`CL_GetEntitySpatialization`, `engine/client/cl_frame.c:1350-1353`). The victim's own
  gunfire is therefore played at full volume "inside the killer's head": the human's report. The same happens in a final kill cam to any viewer whose
  own track is replayed.
- Other shooters' slots are not the listener, so they are already positioned (the client entity is not in the packet during a replay, so the engine
  keeps the given origin); the killer's shots are played at his eye, which is the camera (heard as in first person). Those two keep working.
- Minor: the replay uses pitch 100 while every live fire event uses 94 + random( 0 .. 15 ) (`client/events/*_fire_event.cpp`, e.g. `ak47_fire_event.cpp`).

## 2. Change

```cpp
// game_shared/tf_killcam.h (namespace tf_killcam)
// P15cc.5: the sound entity for a replayed sound. The listener's own slot would be played as the view entity (full volume, at the camera):
// it is played as a world sound at its recorded position instead (0). Every other player slot keeps its own entity (its channel, positioned).
int ReplaySoundEntity( int slot, int localPlayerIndex );
// the live fire event values (every *_fire_event.cpp): VOL_NORM, ATTN_NORM, pitch 94 + random 0..15
constexpr float kShotVolume = 1.0f, kShotAttenuation = 0.8f;		// ATTN_NORM
constexpr int kShotPitchBase = 94, kShotPitchRandom = 15;
```

- `ShotEffects` plays every non-melee shot with `EV_PlaySound( ReplaySoundEntity( slot, localIndex ), org, CHAN_WEAPON, path, kShotVolume,
  kShotAttenuation, 0, kShotPitchBase + random( 0, kShotPitchRandom ))`, `org` = the shooter's recorded eye at the replay time (unchanged), `path` =
  `TF_WEAPON_FIRE_SOUND( code )` (the same macro the live events use, instead of the hand-built path).
- With entity 0 the engine plays a static-position sound at `org` (`CL_GetEntitySpatialization`: entity 0 -> the given origin), spatialised against the
  listener, which during a replay is the replay camera (`refState.vieworg` from `tf_killcam_client::CalcRefdef`). Distance falloff (`ATTN_NORM`) and
  left / right panning are the engine's own, exactly as a live shot from that spot.
- A replayed shot sound is remembered like the replayed brush sounds (`g_played`) and stopped when the replay ends or is skipped, so none outlives the
  replay (entity 0, `CHAN_WEAPON`, the sample name).
- The killer's own shots are unchanged in effect (his slot is not the listener in a personal kill cam; in a final kill cam where the viewer is the
  killer, his own slot is the listener and the full-volume first-person sound is what he heard live).
- Silenced weapons: none exists today (every fire event uses the same volume and attenuation); if one is added, its event's values go in a per-weapon
  row next to `kShotVolume` and the replay reads them. Noted in `TACTICAL_FORCE.md`.
- No new sound is replayed (human Q5): footsteps, reloads and impacts stay out.

## 3. Database, API, environment variables

None. Client log (developer >= 1, both builds): `TFKILLCAM client replay sound slot=<s> ent=<0|s> path=<p> at=(x y z) cam=(x y z) dist=<u> gain=<0..1>`
where `gain` is the engine's distance factor `max( 0, 1 - dist * attn / 1000 )` (the value `S_SpatializeChannel` starts from), so the evidence can
compare it with the live value at that distance.

## 4. Tests to define

New:
- `client/tf_killcam_selftest.cpp`, `TestReplaySoundEntity`: the local slot -> 0; any other player slot (1 .. 32) -> itself; slot 0, negative and
  above 32 -> 0. (A final kill cam viewer who is the killer: his slot is the local one -> 0, played at his recorded eye = the camera, distance 0: the
  same full, centred sound he heard live.) Also pins `kShotVolume`, `kShotAttenuation`, `kShotPitchBase`, `kShotPitchRandom` to the values the fire
  events use (1.0, 0.8, 94, 15).
- `tf_test_killcam soundcheck` (server, test build): with the staged scene, the host fires 3 shots at the bot from 400 u, the bot kills him; the stage
  waits for the replay and reads the client log through the same mechanism as the existing stages (or the developer checks the log in the evidence):
  the victim's replay sound lines have `ent=0` and `dist` within 10 % of the recorded distance between the host and the bot.

Existing tests that must change: **none**.

Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch):
- The human's repro: the host fires at a bot and is killed by it; the replay sound lines for the host's shots (`ent=0`, the distance, the gain) and
  the killer's (`dist` about 0); the listener's judgement in the PR ("my own shots now sound from my position, quieter, to the side").
- A far shooter (a third bot firing from 1000 u inside the killer's view): lower gain than a near one.
- The final kill cam (`tf_test_killcam final`): the same lines for every viewer.
- Real-build smoke run.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_killcam.{h,cpp}` | `ReplaySoundEntity`, the shot sound constants |
| `client/tf_killcam_client.cpp` | `ShotEffects`: entity, values, the fire-sound macro, `g_played` entry, the log line |
| `client/tf_killcam_selftest.cpp` | `TestReplaySoundEntity` |
| `server/tf_killcam_server.cpp` | the `soundcheck` test stage |
| `TACTICAL_FORCE.md` | the kill cam section: replayed shots are world sounds at the shooter's eye (P15cc.5) |
| hl `plans/.../p15cc5-killcam-shot-sound-position/` | this design, `implementation-plan.md`, `evidence/` |

## 6. Contract

`int tf_killcam::ReplaySoundEntity( int slot, int localPlayerIndex )` and the constants of section 2. P15cc.1 uses `ReplaySoundEntity` semantics
(entity 0 = positioned world sound) for the grenade sounds.

## 7. Done when

The self-test passes; the log and the listener's judgement show the victim's shots positioned and attenuated like a live shot at that distance; the
killer's shots unchanged; no replayed sound continues after the replay; x64 real and test builds clean; real-build smoke run clean.
