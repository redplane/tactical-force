# P15cc.5 implementation plan: kill cam shots are heard from where they were fired

Design: `architecture-design.md` (READY, approved). Multiplayer only. Worktree `D:\big-projects\hl-p15cc5` (own dist, never `dist\x64`; listen server `-port 27040`, second client `-port 27041`).

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cc5-killcam-shot-sound` from `tf-base-311` (latest tag; P15cc.3, .6, .2 merged). PR into `master`, merge, tag `tf-base-312`.
- hl: `features/p15cc5-killcam-shot-sound-position` from `origin/main` (worktree created); PR bumps the `game/primext` gitlink.

## Changes (fork, `game/primext/`)
1. `game_shared/tf_killcam.h/.cpp`: `int ReplaySoundEntity( int slot, int localPlayerIndex )` (local slot, slot <1 or >32 -> 0; else slot) and constants `kShotVolume 1.0f`, `kShotAttenuation 0.8f`, `kShotPitchBase 94`, `kShotPitchRandom 15`.
2. `client/tf_killcam_client.cpp`, `ShotEffects` (line ~290): play with `EV_PlaySound( ReplaySoundEntity( slot, localIndex ), org, CHAN_WEAPON, path, kShotVolume, kShotAttenuation, 0, kShotPitchBase + gEngfuncs.pfnRandomLong( 0, kShotPitchRandom ))`. `org` stays the recorded eye. Remember each sound in `g_played` ({ent, CHAN_WEAPON, path}) so `StopBrushSounds` stops it at replay end or skip. Log line `TFKILLCAM client replay sound slot= ent= path= at= cam= dist= gain=` (Con_DPrintf), gain = max(0, 1 - dist * attn / 1000), cam = the replay camera (refdef vieworg). Local player index from `gEngfuncs.GetLocalPlayer()->index`.
3. `client/tf_killcam_selftest.cpp`: `TestReplaySoundEntity`.
4. `server/tf_killcam_server.cpp`: test-build stage `tf_test_killcam soundcheck` (host fires 3 shots at a bot from 400 u, bot kills him; checks the replay sound lines).
5. `TACTICAL_FORCE.md`, kill cam section: replayed shots are world sounds at the shooter's eye (P15cc.5), per-weapon row note for a future silenced weapon.
6. hl: this folder, `evidence/`.

No FGD, loadout, weapon, env-var, DB changes. No version change.

## Note for the architect (small deviation)
The design says to use `TF_WEAPON_FIRE_SOUND( code )`. That macro only string-concatenates string literals, and the replay has the code at runtime (`w->code`). I keep the runtime `snprintf( "weapons/%s/%s.wav" )`, which yields the identical path. (The Colt Python's live `fire2` variant is not replayed, as today.) Not a blocker.

## Test cases
New `TestReplaySoundEntity` (client self-test, test build):
- local slot (e.g. 3, local 3) -> 0; the final-kill-cam viewer who is the killer: same -> 0.
- other slot (1, 5, 32 with local 3) -> itself.
- slot 0, -1, 33, large -> 0 (out-of-range branch).
- constants equal the fire events: 1.0, 0.8, 94, 15.
`soundcheck` stage (server + client log): victim's replay sound lines have `ent=0` and `dist` within 10 % of host-bot distance (400 u); the killer's lines `dist` ~ 0; a far third bot (1000 u) has a lower `gain` than the near one; no sound remains after the replay (`g_played` empty; checked by log line at stop).
Also run `tf_test_killcam final` and check the same lines for every viewer.
Branches covered: `ReplaySoundEntity` all three; ShotEffects melee skip (no sound) vs gun.

## Existing tests touched
None.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch)
Human repro (host fires at a bot, is killed): log lines with ent/dist/gain; far shooter; final kill cam; the listener's judgement in the PR (honest: an agent cannot hear; I will report the engine values and flag that a human listen is needed). Real-build smoke run (`scripts\smoke-map.bat`, quiet engine.log, no Host_Error). Builds: x64 real and test.

## Decision needed
None. (Only the macro note above, FYI.)

## Amendment (coordinator condition, 2026-12-22): every replayed shot is entity 0
Verified in `engine/client/cl_frame.c` `CL_GetEntitySpatialization`: the local player's entity is forced to `refState.vieworg` (the bug), and a non-local slot entity that is in the live packet (`messagenum == parsecount`) takes `ent->origin`, which is not guaranteed to be the puppet's recorded position. So the fix does not rely on it: **every** replayed shot (victim, killer, others) is played as a world sound (entity 0) at the recorded eye. The killer's eye is the camera, so his shots stay distance 0 (as in first person). `ReplaySoundEntity( slot )` therefore returns 0 for every slot (no local index argument). Also found in `s_main.c` `SND_PickDynamicChannel`: on entity 0 a `CHAN_WEAPON` sound would override the previous shot of every other shooter, so shots use `CHAN_AUTO`. The `soundcheck` stage is named `sound` + `checksound`; it asserts (by log) the distance of the victim (400), the killer (0) and a third non-local, non-killer bot (600; fy_dust_c11 has no clear 1000 u line, the stage tries 1000, 850, 700, 600).

## Result
See `evidence/` and the PR.

### Outcome (2026-12-22)
- Fork PR redplane/PrimeXT#312 merged, tag `tf-base-312` (bd219aab).
- `tf_killcam_selftest`: 240 passed, 0 failed (233 before; new `TestReplaySound`, no existing test touched).
- `tf_test_killcam sound` / `checksound` on fy_dust_c11 (evidence/soundcheck-fy_dust_c11.log): the host (victim), the killer bot and a third non-local, non-killer bot fire scripted shots; every replay line has `ent=0`. Victim: `dist=400 gain=0.68` (true distance 400); killer: `dist=0 gain=1.00`; third bot: `dist=600 gain=0.52` (true 600; no clear 1000 u line on this map). Far gain is lower than near.
- Final kill cam (`finalhost`, evidence/final-killcam-fy_dust_c11.log): lines `ent=0`, dist 356 gain 0.71.
- Real build x64 and test build x64 clean; real-build smoke run (listen server, 2 bots, fy_dust_c11, port 27040): `logcheck --quiet` OK, no Host_Error.
- Limits: an agent cannot listen; the engine values (entity 0, position, attenuation) are verified, the by-ear judgement is left to the human. Replayed sounds are stopped by the same list the brush sounds use (`g_played`).
- FGD / loadout / weapon files: none.
