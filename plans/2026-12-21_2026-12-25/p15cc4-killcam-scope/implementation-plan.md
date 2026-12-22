# P15cc.4 implementation plan: the kill cam shows the killer's scope

Design: `architecture-design.md` (READY, approved by the human). Multiplayer only (no kill cam in single-player). Worktree `D:\big-projects\hl-p15cc4` (own dist, never `dist\x64`; listen server `-port 27050`, second client `-port 27051`; `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`).

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cc4-killcam-scope` from `tf-base-312` (latest tag: P15cc.3, .6, .2, .5 merged; created). PR into `master`, merge, tag `tf-base-313`.
- hl: `features/p15cc4-killcam-scope` from `origin/main` (worktree created). PR bumps the `game/primext` gitlink to the merged fork commit.

## Step 1 (before any change): reproduce "only the FOV changed"
Test build, the killer bot with the AWP, scoped, kills the host (stage `scoped` below needs the code, so the first repro uses `tf_test_give` + a console zoom on the bot, or the stage built first without the client part). Record in `evidence/repro.md`: which of (scope overlay, FOV, v_ model) change in the unchanged replay, at what moment, and the source. Two cases: the bot scoped; the host himself scoped when killed. Candidate sources from reading the code (to be confirmed, not assumed): the watcher's `m_iFOV` / `m_zoomMode` leftover (server resets his FOV at death with `SetFOV 0`, `player.cpp:776`, but a client-side zoom state or `hud_redraw.cpp:43` `m_iFOV` reset may differ), or the replay camera's `pparams->fov`. Whatever it is, section "FOV" below makes the replay FOV come from the recording only. If the source turns out to be something the design does not cover, I stop and report.

## Changes (fork, `game/primext/`)
1. `game_shared/tf_killcam.h/.cpp`
   - `Sample` gains `unsigned char fov, weaponId; bool onGround;`.
   - Wire: sample 44 -> 46 bytes (`kSampleBytes 46`, fov and weaponId appended); `onGround` is bit 2 (value 4) of the existing flags byte; comment line updated. `EncodeTrackChunk` / `DecodeTrackChunk` write and read them; the length check uses the new size, so a truncated 46-byte sample is rejected. The chunk header is unchanged.
   - `SampleAt` already starts from `out = a` (earlier sample), so the three discrete fields come from the earlier sample with no change; a test pins it.
   - Pure functions: `bool ReplayScoped( int weaponId, int fov )` (`tf_scope::GetScope( weaponId ) != nullptr && tf_scope::IsZoomedFov( fov )`), `int ReplayFov( int recordedFov, int watcherDefaultFov )` (0 -> default, else recorded). `game_shared` already includes `weapons/tf_scope.h` reachable from the shared code; I check the include path when building.
2. `server/tf_killcam_server.cpp`
   - `Record`: `s.fov = (unsigned char)( p->pev->fov + 0.5f )` (clamped 0..255), `s.weaponId = p->m_pActiveItem ? iWeaponID() : 0`, `s.onGround = FL_ONGROUND`. Recorded for every slot, used for the killer's track only.
   - Test-build stages `tf_test_killcam scoped` (bot gets the AWP via the same give path as `tf_test_give`, zooms by setting its weapon context's player FOV to 40 like the existing bot AWP tests, then `Kill`s the host) and `scoped toggle` (zoom in, out, in at fixed offsets inside the window, then the kill). A server counter set records the fov and weapon values seen in the killer track at send time; `check` additionally reports them: `scoped` asserts samples with fov 40 and weaponId AWP; `toggle` asserts 40 then 0 then 40 in order. Usage string updated.
3. `client/tf_killcam_client.h/.cpp`
   - `struct ReplayZoom { bool active; int fov; int weaponId; float speed2D; bool ducking, onGround; }` and `bool CurrentZoom( ReplayZoom & )`: false when no replay plays (`!g_playing`); else the killer's `KillerSample` at `PlayTime()`, speed2D from the horizontal difference of the two neighbouring samples (0 at the ends or one sample). Works the same for the personal and the final kill cam (the final one plays through the same module; the killer track is `g_hdr.killer`).
   - Log (`Con_DPrintf`, developer >= 1): `TFKILLCAM client scope on|off t=<s> weapon=<id> fov=<f>` on each change of `ReplayScoped` during a replay; state reset at replay start / stop.
4. `client/hud_sniper_scope.cpp`, `Think`: when `CurrentZoom` is true: `g_s.scope = GetScope( weaponId )`, `g_s.active = ReplayScoped( weaponId, fov )`, steady = `tf_scope::IsSteady( { onGround, ducking, speed2D } )` (the dead / observer / intermission test is skipped in this branch only); else the live rule unchanged. Blur step, the existing `TFSCOPE` logs and `TF_ScopeHidesViewModel` then follow with no change (the killer's v_ model drawn by `CalcRefdef` is hidden exactly when it was live; the replay muzzle flash is suppressed zoomed by the existing check).
5. `client/hud_update.cpp`: while `CurrentZoom` is true, `cdata->fov = ReplayFov( recordedFov, Q_max( default_fov->value, 90 ) )` (the same default the live rule uses at `hud_redraw.cpp:43`); `m_iFOV` is not touched, so the watcher's own FOV is back the moment the replay ends or is skipped.
6. `client/hud_redraw.cpp`: in the `HidesHud()` branch, `m_SniperScope.DrawOverlay( flTime )` first, then `DrawBanner()` (banner, YOU marker, skip line and progress bar over the scope). Nothing else of the HUD is drawn, as today.
7. `client/tf_killcam_selftest.cpp`: `TestReplayScope`, `TestWireZoom` (registered in the run list).
8. `TACTICAL_FORCE.md`, kill cam section: scope and FOV replay (P15cc.4), wire sample 46 bytes.
9. hl: this folder, `evidence/` (repro, screenshots, logs).

No FGD, loadout, weapon, catalogue, env-var, DB or version changes. The zoom sound of the killer is not replayed (design Q5).

## Test cases
`TestReplayScope` (client self-test, test build):
- `ReplayScoped`: AWP at 40 true, at 15 true; AWP at 0 false, at 90 false; a weapon with no scope row (MP7, HK USP) at 40 false; weapon 0 and -1 false.
- `ReplayFov`: (0, 90) = 90; (40, 90) = 40; (0, 100) = 100; (15, 100) = 15.
`TestWireZoom`:
- a track chunk round trip keeps fov, weaponId, onGround for every sample, including a track split over two chunks (`written` loop) with values differing per sample.
- onGround false + ducking true, and onGround true + ducking false, decode both bits; alive bit unaffected.
- a chunk one byte short of its 46-byte samples is rejected (`DecodeTrackChunk` false).
- `SampleAt` between a zoomed (40) and an unzoomed (0) sample returns the earlier one's fov, weaponId and onGround, at the middle and just before the later sample.
Server stages (test build, listen server + 2nd client, MP): `scoped` and `scoped toggle` with `check` pass (values above); the existing `tf_test_killcam` stages (`kill`, `kill burst`, `final`, `skip`, ...) re-run and still pass. Branches covered: replay branch vs live branch of `Think`; `CurrentZoom` false (no replay) / true; end and skip.

## Existing tests touched
None (the wire size is internal and not pinned; existing round-trip tests compare the fields they set).

## Evidence (test build, `TF_EXPECT_KIND=test`, `run.bat`, scratch `TF_LOADOUT_DIR`)
- Repro of the human's report (step 1) before the change, and the same case after.
- AWP bot kills the host while scoped: screenshots of the replay with overlay, zoomed view, no v_ model, banner / YOU / skip line / progress bar on top.
- `scoped toggle`: screenshots scoped and unscoped from one replay and the `scope on|off` lines at the recorded times.
- After the replay, natural end and skip: no overlay, normal FOV.
- Final kill cam with the scoped killer (`tf_test_killcam final`).
- An unscoped killer (rifle): replay unchanged.
- Builds x64 real and test clean; real-build smoke run (`scripts\smoke-map.bat`, quiet engine.log, no Host_Error).
Screenshots are compared with a live scoped shot before I call a result done.

## Decision needed
None. Notes: (a) the repro in step 1 may need the server stage before the client part exists, so I build the stage first; (b) if the "only FOV" source is outside the design, I stop and report.


## Implementation notes (deviations, after approval)
- **Existing tests touched (2 assertions):** the design said none, but `TestBodyPose` pinned the old wire size: `bodypose wire size 44 per sample` is now `46`, and `bodypose 48 bytes fit one sample` is now `50 bytes` (the size constant is exactly what this task changes; no check was weakened).
- Added test-build cvar `tf_dev_killcam_noscope 1` (the replay ignores the killer's zoom) for the before/after evidence.
- `tf_test_killcam scoped [toggle] [final]`: the bot is stripped to knife + AWP (a bot refuses a second primary), both bot and human are god-mode until the staged kill (other bots killed them otherwise), `final` kills the bot's whole enemy team with the human last (round-ending kill for the final kill cam). The evidence cfgs set `mp_friendlyfire 1` because the enemy bot is picked at random and may be on the human's team.
- The scope step 1 repro is in `evidence/repro.md`: no FOV-only change could be reproduced; nothing outside the design found.
