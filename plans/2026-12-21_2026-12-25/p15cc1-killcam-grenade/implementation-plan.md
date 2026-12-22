# P15cc.1: The kill cam shows the grenade: implementation plan

- **Task:** `plans/2026-12-21_2026-12-25/p15cc1-killcam-grenade/` (description.txt, architecture-design.md; Q1.1 resolved: "Fix it", the banner names the grenade).
- **Phase:** plan (no code yet). Multiplayer only (no kill cam in single-player; nothing to mirror).
- **Branches:** fork `redplane/PrimeXT` `tf/p15cc1-killcam-grenade` from `tf-base-313` (done, local); hl `features/p15cc1-killcam-grenade` from `origin/main` `c1ceecf` (done). Worktree `D:\big-projects\hl-p15cc1`, own `dist`, ports 27060/27061, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`.
- **PRs:** (1) fork PR `tf/p15cc1-killcam-grenade` into `master`, merge, tag `tf-base-314`; (2) hl PR `features/p15cc1-killcam-grenade` into `main`: gitlink bump to `tf-base-314`, plan, evidence, and the sprint files (below). Ready for review, not draft.

## Code facts the design relies on (re-read at tf-base-313)

- Recording is `Frame()` at `kRecordHz` 30 Hz: `Record` for players, `RecordBrushes` (P15ca.18.4) for brush entities; builds start at `killTime + kAfter` (0.5 s) in `Advance`; `Encode` makes the chunk list; chunks stream 2 per viewer per frame.
- `BrushSample` + `BrushWindow` + `BrushAt` already give window state, origin / angle interpolation; I reuse them for grenades (flags `kBrushExists | kBrushVisible`).
- `CPlayerGrenade::Explode` runs the blast handler (which calls `RadiusDamage` with `g.pev` as inflictor, so `OnKilled` runs **inside** the blast handler) before the explosion sound. So the Explode hook must go **before** `kBlastFns[...]` (right after `absOrigin` is known), not after the sound, so the record already holds the Explode event when `OnKilled` looks it up. (Small correction to design 2.1: "before the sound" is satisfied; the exact place is before the blast handler.)
- `WeaponOf` (server/tf_killcam_server.cpp:635) ignores the inflictor; `g_last.weaponId` (final kill cam) is fed from it too, so one change fixes banner of personal and final.
- Client: puppet / brush posing goes through `g_puppetAdd` + `CL_CreateVisibleEntity`; replay temp entities are marked with `MarkReplayTempEntity` (`iuser4 = kReplayMark`); replay sounds go through `EV_PlaySound( ReplaySoundEntity, org, kShotChannel (0), ... )` and are remembered in `g_played`.
- Live grenade for a watcher is dropped by the server (`LiveEntityReachesWatcher`, owner + free movement) and live TE / sounds are gated; the replay's grenade is therefore the only one drawn.

## Changes (fork `game/primext/`)

| File | Change |
|---|---|
| `game_shared/tf_killcam.h` / `.cpp` | `MsgType::Grenade = 10`, `GrenadeEvents = 11`; `GrenadeEventKind { Bounce = 1, Explode = 2 }`; `struct GrenadeEvent { float time; GrenadeEventKind kind; float origin[3]; }`; `kMaxGrenadeRecords = 48`; `kGrenadeKilling = 1`; `EncodeGrenadeChunk` / `DecodeGrenadeChunk` (key u16, weaponId u8, modelIndex u16, sequence u16, flags u8, count u16, then per sample the same 20 bytes as a brush sample: ms u32 from window start, origin 1/8 u, angles 16-bit, flags; splits over chunks of `kChunkBytes`); `EncodeGrenadeEvents` / `DecodeGrenadeEvents` (key, count, per event ms, kind, origin 1/8 u); `GrenadeSampleSent( killing, visible, t )`. Reuses `BrushSample`, `BrushWindow`, `BrushAt`, `Interval`, `InIntervals`. Existing messages and round trips unchanged. |
| `server/tf_killcam_server.h` / `.cpp` | `OnGrenadeThrown( CBaseEntity *g, int weaponId )` and `OnGrenadeEvent( CBaseEntity *g, GrenadeEventKind )` (no-op unless `Mp()` and `Enabled()`); `GrenadeRec { key, index, serial, weaponId, modelIndex, sequence, alive, samples, events }`, `std::vector<GrenadeRec> g_gren`, at most 48 (oldest dropped), pruned `kBrushHistory` after the grenade is gone and by sample age; `RecordGrenades( now )` called from `Frame()` next to `RecordBrushes` (30 Hz, origin / angles, `kBrushVisible` cleared at `EF_NODRAW`, closed when the edict is freed or its serial changed); `Reset()` clears them. `OnKilled`: when `inf` is a `CPlayerGrenade` (dynamic_cast) its record key becomes `killingGrenade` of the build. `WeaponOf` returns the grenade's `m_iWeaponId` for a grenade inflictor (Q1.1). `Build` gains `killingGrenade`, `grenSent`, `grenHidden`, `grenStep`/`grenVis` build state; `Advance` gets a step after the players: killing grenade = every sample / event in the window (`BrushWindow` for a throw before the window); another grenade = 10 Hz visibility from the killer's recorded eye, `InViewCone` (`kViewConeDeg`), `TF_Occlusion_ClearLine` against a +-4 u box, `MergeIntervals( kLinger )`, only samples and events inside an interval; traces count against `kMaxTracesPerFrame` (the build resumes next frame, as for players). `Encode` appends the grenade chunks (header flag `kGrenadeKilling` in the chunk flags) and event chunks before `End`. `FinishBuild` log: `TFKILLCAM grenades sent=<keys> hidden=<keys> killingGrenade=<key|0> samples=<n> events=<n> bytes=<n>`. Final kill cam uses the same build path. Test-build stages added (see tests). |
| `server/tf_player_grenade.cpp` | three hooks: end of `Throw` (`OnGrenadeThrown( g, def.weaponId )`), `BounceSound` (`OnGrenadeEvent( this, Bounce )`, only when the sound plays), `Explode` (`OnGrenadeEvent( this, Explode )` after `absOrigin` is final, before the blast handler). |
| `client/tf_killcam_client.cpp` / `.h` | `GrenadeTrack g_gt[kMaxGrenadeRecords]` (key, weaponId, modelIndex, sequence, killing, samples, events, `eventNext`, own `cl_entity_t`), cleared with the replay; `Message` cases `Grenade` / `GrenadeEvents` (append by key); `PoseGrenades( t )` called from `CreateEntities` next to `PoseBrushEntities` (same `LiveShown()` rule): `BrushAt`, model by index, `curstate.sequence`, `iuser2 = tf_ground_weapon::MakeTag( weaponId )`, `messagenum`, `CL_CreateVisibleEntity( ET_NORMAL )` under `g_puppetAdd`; events at their time: bounce = `tf_grenade::DefFor( id )->bounceSound` vol 0.5 `ATTN_NORM` as a world sound (`ReplaySoundEntity`, `kShotChannel`, event origin, remembered in `g_played`, stopped at the end); explode frag = explode sound (row volume / attn) + fireball `sprites/zerogxplode.spr` (scale 8, 15 fps, `R_TempSprite`, `MarkReplayTempEntity`) + a dynamic light (radius 250, orange, 0.3 s); explode flash = its sound + white dynamic light (`blastRadius / 10` tens of units, 0.3 s, decay 8) + a short white marked sprite, never the flash HUD effect or tinnitus; no scorch decal, no shake. `Clear` empties the tracks. Logs (dev >= 1): `TFKILLCAM client grenade key=.. weapon=.. killing=.. samples=.. events=..`, `... grenade event key=.. kind=.. t=.. at=(..)`. |
| `client/tf_killcam_selftest.cpp` | new tests (below); existing ones untouched. |
| `TACTICAL_FORCE.md` | kill cam section: grenades (P15cc.1), K7 lifted, banner names the grenade. |

Two small points to flag (no decision needed, defaults taken): (a) `tf_grenade` (game_shared) is already compiled into the client, so the client reads sounds from `DefFor`; (b) the effect sprite path is a constant checked against the live `g_sModelIndexFireball` precache name during implementation (if the sprite is not precached on the client, the replay uses `gEngfuncs.pEventAPI->EV_FindModelIndex` / `CL_LoadModel` as the muzzle flash code does).

## hl repo (PR 2)

- Bump `game/primext` gitlink to `tf-base-314`.
- `plans/2026-12-21_2026-12-25/p15cc1-killcam-grenade/{description.txt, architecture-design.md, implementation-plan.md, evidence/}`.
- Sprint files so the sprint is fully committed: `plans/2026-12-21_2026-12-25/goal.md`, `features.md` (current versions from `D:\big-projects\hl`); `p15cc1` description.txt and architecture-design.md (the only p15cc files missing on origin/main; p15cc2 to p15cc6 are already there). **`architecture.md`: not copied.** The copy in `D:\big-projects\hl` is stale (that checkout is 16 commits behind; it differs from origin/main's newer file), so copying it would overwrite newer content. Origin/main's version stays.
- No FGD, loadout, back-weapon, ground, ballistics or `import-dev-assets` change (no weapon is added). No TF version change.

## Test cases

New self-tests, `client/tf_killcam_selftest.cpp` (`tf_killcam_selftest`, test build):
- `TestGrenadeWire`
  - chunk round trip: key, weapon id, model index, sequence, flags (with and without `kGrenadeKilling`), count; each sample's time within 1 ms, origin within 1/8 u, angles within 0.01 deg (wrap-around angles, negative origin), flags.
  - a 120-sample track splits over several chunks (`written` < count), decoding the chunks in order appends in order with the right total.
  - truncated chunk, wrong message type, count larger than the data: `Decode` returns false and appends nothing.
  - events round trip: both kinds, origin within 1/8 u, time within 1 ms; truncated / wrong type rejected; zero events.
- `TestGrenadeSelection`: `GrenadeSampleSent`: killing is true at every time (inside, between, outside every interval, empty interval list); not killing is true only inside an interval, borders included (as `InIntervals`), false with an empty list.
- `TestGrenadeWindow`: a grenade thrown 1 s before the window start gives its state at `from` as the first sample (`BrushWindow`) and `BrushAt` interpolates origin and the angle by the shortest arc between two samples; one that exploded (last sample without `kBrushVisible`) ends not visible; one thrown after `to` yields nothing.
- `TestGrenadeBannerWeapon`: pure helper `tf_killcam::BannerWeapon( inflictorGrenadeId, activeWeaponId )` (grenade id when non-zero, else the active weapon): M61, flashbang, 0 inflictor keeps the rifle, inflictor not a grenade (id 0).

Server stages in `tf_test_killcam` (test build, extend its usage line; `check` extended with a `grenade` counter block, existing `check` / `checkfinal` / `checknone` semantics unchanged):
- `grenade [frag|flash] [hidden] [final]`: stages the scene (host god-moded, enemy bot), the bot throws an M61 (or flashbang) via `TF_ThrowPlayerGrenade` / `CPlayerGrenade::Throw` with `tf_dev_grenade_fuse` 1.5 so it lands at the host, host killed by the blast. `check` asserts: `TFKILLCAM start` with `weapon=<grenade id>` (not the rifle), the build line has `killingGrenade=<k>` and `k` is in `grenades sent=`, the events sent contain exactly one Explode, bounces counted equals the bounce sounds the live game played.
- `grenade hidden`: bot throws over a wall (killer's line of sight blocked for part of the flight): the killing grenade is still sent with every sample in the window; a second grenade thrown by another bot behind a wall during the window is in `hidden=`; a visible second grenade is in `sent=`.
- `grenade final`: the round-winning kill is a grenade kill; `TFKILLCAM final start` carries the grenade and every viewer's stream is the same.
- Edge stages (logged and asserted by `check`): grenade thrown before the window start (long fuse, early throw) is sent from the window start at its recorded position; thrower disconnects / dies before the explosion: record kept, the replay (killer = another player in that case: the K5 rule unchanged, no kill cam if the thrower is gone) is checked as unchanged; a victim's own grenade: suicide, `skip-none why=suicide`, no grenade record sent.
- `tf_killcam 0`: no grenade record is made (`checknone` plus a grenade throw: `grenade sent` count 0).

Existing tests touched: **none** (new message types and new helper functions only; no existing round trip, `HidesLiveEntities`, `LiveEntityReachesWatcher` or stage changes).

## Verification and evidence (test build, `run.bat`, own dist, ports 27060/27061, `TF_LOADOUT_DIR` scratch)

1. `tf_killcam_selftest` all PASS, including the new tests; existing `tf_test_killcam` stages (`kill`, `final`, `hold`, `sound`, `scoped`, `check*`) still pass; other self-tests that cover grenades (`tf_grenade_selftest`, `tf_flashbang_selftest`) unchanged.
2. Personal kill cam: bot kills the host with a frag; screenshots of the grenade in flight, at a bounce and the explosion in the replay; client log of the grenade track / events; server log `grenades sent=...`; the sound events listed in the client log (positions, gain) as the listener's note (I cannot listen: reported as log lines, as P15cc.5 did).
3. Final kill cam (round won by a grenade kill): same for a watcher (two viewers, same grenades).
4. Grenade out of the killer's sight (thrown over a wall): drawn the whole way (screenshot at the wall's edge), a second grenade behind the wall is in `hidden=`.
5. Flashbang going off in the killer's view in the replay: light seen, host not blinded (screenshot, no flash HUD message in the client log); also the killing-flashbang banner names the flashbang.
6. Banner: screenshot showing the M61 / flashbang name for a grenade kill and the rifle name for a plain kill.
7. Real build (`scripts\build-game.bat x64`) clean; smoke run `scripts\smoke-map.bat` quiet `engine.log`, no `Host_Error`, listen server with a second client; test build clean.
8. Compile: x64 real and test builds; no lint step.

## Database / environment variables

None (no schema, no new env vars; the wire adds two message types inside the existing `TFKillcam` user message).

## Decisions needed

None. Defaults noted above: Explode hook placed before the blast handler (needed so `OnKilled` finds the event); `architecture.md` of the sprint is not copied because the `D:\big-projects\hl` copy is stale; I cannot hear the sounds, so the sound evidence is the client log lines (event position, gain), as in P15cc.5.

## Outcome (implemented)

- Fork PR redplane/PrimeXT#314 merged, tag `tf-base-314`; hl gitlink bumped to it.
- Self-test `tf_killcam_selftest`: 297 passed, 0 failed (new: `TestGrenadeWire`, `TestGrenadeSelection` (incl. `GrenadeGate`), `TestGrenadeWindow`, `TestGrenadeBannerWeapon`). Existing tests unchanged.
- Differences from the plan above: (1) `GrenadeGate` (a pure helper in `tf_killcam.cpp`) closes the gaps between a non-killing grenade's visible runs with "not there" markers so the client neither draws nor interpolates across a hidden stretch; (2) the test stage throws the grenade by a computed ballistic velocity (0.9 s to the host's feet) and takes the bot's rifle (knife only) so the blast, not a bullet, kills the host; `away` turns the killer's back (out of the 120 degree cone) instead of using a wall; the thrown-over-a-wall variant was not staged, the occlusion path is the same `TF_Occlusion_ClearLine` call the players use (the `extra` stage shows a grenade behind the killer going to `hidden=`); (3) the replayed light goes through a small `TF_ReplayBlastLight` in `client/entity.cpp` because the engine's own lights are muted during a replay (`MuteLive`).
- Evidence (`evidence/`): `personal-frag-sheet.jpg` (banner [M61], grenade in flight, blast), `away-extra-sheet.jpg` (killer turned away: killing grenade sent whole, visible extra flashbang sent, one behind the killer hidden), `flashbang-extra-sheet.jpg` (banner [Flashbang], white light in the world, watcher not blinded), `final-killcam-sheet.jpg` (ROUND-WINNING KILL, same grenade), `long-throw-before-window-sheet.jpg` (thrown before the window, sent from the window start), logs `*.log` (server `grenades sent=.. hidden=.. killingGrenade=..`, client grenade tracks, events, sound lines with distance and gain), `tf_killcam-0.log` (no record with `tf_killcam 0`), `smoke-real-sp-engine.log`, `smoke-real-mp-engine.log` (real build, no Host_Error), `scenario-template.cfg`.
