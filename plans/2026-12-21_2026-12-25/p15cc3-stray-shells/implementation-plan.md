# P15cc.3: No shell casings from nowhere: implementation plan

Status: PLAN, waiting for approval. Design: `architecture-design.md` (READY, D3.1 approved by the human as written).
Single-player and multiplayer: one client code path (player indices only; NPC shots never use these events); evidence covers both.

## Root cause (confirmed by reading code at fork `d77b0fa7` = tf-base-307)

Not the kill cam. Two client paths make a casing for a shooter the client does not draw:
1. `tf_delayed_shells::Process` (AWP, Scout, M3, Serbu, XM1014) places a due casing at the shooter's *current client entity* origin. A shooter absent from the
   packet (P13q anti-wallhack, PVS, distance) keeps the origin of the last packet that had him, so the casing appears at a stale place seconds old: the
   "random spots". The guard only checks the *local* player's death. Also `angles[0] * 3` has the wrong sign for a remote player (networked pitch is `-v_angle/3`).
2. `CBaseGameEvent::EjectShell` (every other gun) ejects at the event origin (the shooter's real eye) even when the shooter is not drawn (not in packet or shadow-only).

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cc3-stray-shells` from `tf-base-307`; then hl `features/p15cc3-stray-shells`, bump gitlink, tag `tf-base-308`)

| File | Change |
|---|---|
| `game_shared/weapons/tf_shells.h` (header-only today, no .cpp; add the inline functions here) | `struct ShooterView { local, inPacket, shadowOnly, alive, sameWeapon }`, `bool CasingAllowed( const ShooterView& )` (local: alive && sameWeapon; remote: inPacket && !shadowOnly && alive && sameWeapon), `float RemoteViewPitch( float entityPitch )` = `-3 * entityPitch` |
| `client/events/base_game_event.cpp` | `EjectShell`: after the P11h flag, a remote shooter (player index, not local, not `WatchesInEye`) needs `CasingAllowed` built from his entity (`curstate.messagenum == r_currentMessageNum`, `renderfx == kRenderFxTfShadowOnly`, sameWeapon true). Local shots unchanged. Log `TFSHELL skip ... why=not-drawn|shadow`. |
| `client/tf_delayed_shells.{h,cpp}` | `Pending` gets `weaponKey`; `Queue( entindex, now, delay, model, soundType, weaponKey )`; `Process` builds the `ShooterView` at due time and skips with `TFSHELL due ent=<i> skipped why=<gone|not-drawn|shadow|dead|switched>`; remote pose uses `RemoteViewPitch( ent->angles[0] )`; test-build `tf_dev_shell_log` line `TFSHELL make ent local at shooter dist` |
| `client/events/{awp,scout,m3,serbu,xm1014}_fire_event.cpp` | pass the weapon key (remote: `curstate.weaponmodel` of the shooter's entity; local: current weapon id) |
| `client/tf_killcam_client.cpp` | `tf_delayed_shells::Clear()` inside `Clear()` (it runs on Begin, Stop and Reset, so it covers replay start, natural end and skip) |
| `client/tf_weapons_selftest.cpp` (existing P11h shell block, line ~1742; new cases only) | tests below |
| `TACTICAL_FORCE.md` | shells section: no casing from an undrawn shooter (P15cc.3), the delayed path's checks |
| hl `plans/.../p15cc3-stray-shells/` | this plan, `evidence/` |

Points to settle while coding (no decision needed from the human):
- "alive" for a remote shooter: there is no dead flag in `extra_player_info_t`. I will use what the client has (entity state of a dying player / weaponmodel cleared). If a dead shooter keeps his weaponmodel, `sameWeapon` will not catch him, and I will add the cheapest reliable entity-state test; found and shown in the evidence (`why=dead`).
- Design says `tf_shells.cpp`; the file does not exist, so everything is inline in the header. No CMake change.
- No-shell weapons (grenade, melee, shield, Colt Python): there may be no per-class "EjectsShells" accessor; the test checks the registry rows / contexts through the existing P11h mechanism, else a small table assertion.

## Test cases (test build, `tf_weapons_selftest.cpp`; no existing test changes)

`TestCasingAllowed`: local alive+same -> true; local dead -> false; local switched -> false; remote all true -> true; remote not in packet -> false;
remote shadow-only -> false; remote dead -> false; remote switched -> false; every other flag combination of remote (exhaustive 2^5 loop vs the rule).
`RemoteViewPitch`: -15 -> 45; 0 -> 0; 29.67 -> about -89; a remote player looking down gives a positive view pitch.
`TestDelayedQueue`: Queue stores `weaponKey` and it returns from `TakeDue`; not-yet-due entry is kept; `Clear()` then `TakeDue` returns 0 and `Count()==0`; capacity 16 drops the oldest (unchanged rule, key of survivors intact); negative delay due at once.
No-shell weapons: grenade, melee, shield, Colt Python report no shell ejection.
Live (test build, evidence, not unit): `tf_dev_shell_log 1`: every `TFSHELL make` has `dist` < 40 u to a drawn shooter.

## Evidence plan (own worktree, own dist, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`; the human's dist and game untouched)
1. de_dust2_cz bot match (`+maxplayers 8`, AWP/shotguns by `tf_test_give`), ~5 min with kills and replays: all `make` lines within 40 u; `skipped why=not-drawn` lines where the old code made a stray one (also a before/after run with the old build for the same scenario if feasible).
2. Listen server, second client firing an AWP from behind cover: no casing on the host; in sight: casing at his gun.
3. Shooter dies / switches within 0.5 s of an AWP shot: `why=dead|switched`.
4. Replay ended naturally and one skipped: no casing afterwards (`Count()==0`).
5. Single-player: player and NPCs firing; casings only at the player's gun.
6. Real-build smoke run (`scripts\smoke-map.bat`), x64 real and test builds clean.

## Other impacts
Database: none. Environment variables: none (new test-build cvar `tf_dev_shell_log`). FGD: no weapon added, unchanged. Existing tests touched: none.

## Overlap with P15cc.6 (player model pitch)
Both rely on the same fact: a remote player's networked `ent->angles[0]` is `-v_angle.x / 3` (`sv_pmove.c:663`). P15cc.6 changes the server's `blending[0]`
computation (new `AimPitchBlend( v_angle.x )`, files `server/animating.cpp`, player anim code, `server/npc/npc_player.cpp`); it does not change what is
networked in `angles`, so my `RemoteViewPitch( -3 x angles[0] )` stays correct after it. No shared files (mine are client-only; the only game_shared file, `tf_shells.h`, is not touched by .6). Build order has .6 first, so I will branch from the tag it produces if it is already merged; any rebase conflict would only be in `TACTICAL_FORCE.md` (different section). If .6 were ever to change the networked angles (e.g. send the view pitch directly), `RemoteViewPitch` and its test must follow: I will re-check at implementation time.

## Needs the human
Nothing blocking. FYI: D3.1 means an undrawn shooter's casing is never made, even where he really is (sound and flash unchanged).

## Outcome (implemented 2026-12-22; fork PR redplane/PrimeXT#308, tag `tf-base-308`)

Deviations from the plan: no `tf_dev_shell_log` cvar (the `TFSHELL make ... dist=` line is an `at_aiconsole` log in both builds, shown only at developer >= 1); `tf_shells.h` stayed header-only; a test-build client command `tf_dev_shell_queue <ent> [delay]` (in `client/scope_selftest.cpp`) queues a delayed AWP casing for evidence, because a bot match rarely fires the delayed weapons. The existing `TestDelayedShells` was not touched (`Queue`'s new argument has a default). "Alive" for a remote shooter = his `curstate.weaponmodel` is not 0 (a killed player's weapon model is cleared); shown by `why=dead`. P15cc.6 had not merged (tag was still tf-base-307), so no rebase; `RemoteViewPitch` is unaffected (P15cc.6 changes only the server's blending).

Self-tests (`evidence/selftest-baseline-compare.txt`): tf_scope_selftest 159 passed / 7 failed, tf_weapons_selftest 1252 / 6; baseline at tf-base-307 in the same dist 154 / 7 and 1240 / 6, the FAIL lines identical (none concerns shells). All 17 new P15cc.3 checks pass.

Evidence (test build, `TF_LOADOUT_DIR` scratch, own worktree and dist, cfgs and `extract-*.txt` in `evidence/`):
- `extract-bot-match.txt`: de_dust2_cz, 8 slots, 5 min, AWP / M3 / Scout / XM1014 / Serbu given to bots every 50 s: 114 casings made, the largest casing-to-shooter distance 24 u (all under 40); 51 casings refused (35 `not-drawn`, 16 `gone` = a shooter the client has never been sent), each of which the old code would have made at the shooter's real eye (a stray casing).
- `extract-delayed-scenarios.txt`: the delayed path on de_dust2_cz: far bots `not-drawn` / `gone`; a drawn bot next to the player `make dist=11`; killed within the delay `why=dead`; weapon switched within the delay `why=switched`; casings queued before and during a replay never appear after it (and none are made during it); natural delayed bot casings of unseen shooters appear as `skipped why=not-drawn`.
- `extract-sp.txt`: single-player (fy_dust_c11), player XM1014 and AWP: 7 casings, `local=1`, dist 24, delayed casings late by < 0.05 s.
- `smoke-real-build.txt`: real build, de_dust2_cz, 60 s, logcheck quiet OK.
- Files: fork `tf_shells.h`, `tf_delayed_shells.{h,cpp}`, `events/base_game_event.cpp`, the five delayed fire events, `tf_killcam_client.cpp`, the two selftest files, `TACTICAL_FORCE.md`.
