# P15cc.4: The kill cam shows the killer's scope: architecture design

- **Task:** P15cc.4 (`plans/2026-12-21_2026-12-25/p15cc4-killcam-scope/`). Feature F15cc.4. Multiplayer only (no kill cam in single-player).
- **Depends on:** none. Fifth in the build order: after P15cc.2 and P15cc.5 (same kill cam modules; rebase on them). P15cc.1 rebases on this one
  (both extend the wire format).
- **Branches:** fork `tf/p15cc4-killcam-scope` from the latest `tf-base-N`; hl `features/p15cc4-killcam-scope`.
- **Status: READY.** One observation for the developer to confirm in step 1 (section 1, last point); not blocking.
- **Author:** architect agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307). No production code.

## Goal

The replay records the killer's zoom and weapon per sample, and while it plays the client's scope state, field of view and view-model hiding follow the
recorded zoom, with the kill cam banner drawn over the scope.

## 1. Root cause (verified in the code)

- The recording has no zoom: `tf_killcam_server` `Record` (`server/tf_killcam_server.cpp:188-221`) stores origin, angles, animation, models and
  flags, not `pev->fov` and not the active weapon; the wire sample (`game_shared/tf_killcam.cpp:180`, 44 bytes) has no field for them.
- The scope overlay is driven only by the local player: `CHudSniperScope::Think` (`client/hud_sniper_scope.cpp:308-309`) sets
  `active = scope( gHUD.m_iCurWeaponId ) && gHUD.m_zoomMode && !observing && !CL_IsDead()`: always false for a dead watcher.
- The HUD returns before the overlay during a replay: `CHud::Redraw` (`client/hud_redraw.cpp:134-137`) draws only the banner while
  `tf_killcam_client::HidesHud()`, and the overlay call is on the next line.
- The field of view is the watcher's own (`HUD_UpdateClientData`, `client/hud_update.cpp:28`: `cdata->fov = m_iFOV`); the kill cam view
  (`tf_killcam_client::CalcRefdef`) does not touch it, and the view model it draws ignores the scope (`TF_ScopeHidesViewModel` reads the live state).
- The human saw "only the FOV updated". Nothing in today's replay changes the FOV, and the server resets the victim's FOV at death
  (`server/player.cpp:776-780`, `SetFOV 0`). The developer reproduces it in step 1 (a scoped bot kills the host; also the host scoped himself when
  killed) and records what changes. Whatever its source, after this task the replay's FOV is set from the recording alone for its whole length, so a
  watcher's own leftover zoom cannot show either.

## 2. Change

### 2.1 Recording and wire (`game_shared/tf_killcam.*`, `server/tf_killcam_server.cpp`)

- `Sample` gains `unsigned char fov` (the player's `pev->fov` rounded, 0 = not zoomed, as the server sends it in `SetFOV`), `unsigned char weaponId`
  (the active weapon's id, 0 = none) and `bool onGround` (`FL_ONGROUND`).
- `Record` fills them. The wire sample grows from 44 to 46 bytes (fov, weaponId at the end); `onGround` uses bit 2 of the existing flags byte. The track
  chunk header is unchanged; `kSampleBytes` 46. `SampleAt` takes the three discrete fields from the earlier sample (like `weaponAnim`).
- Recorded for every slot (the encoder is per sample), used only for the killer's track.

### 2.2 Client playback (`client/tf_killcam_client.*`, `client/hud_sniper_scope.cpp`, `client/hud_update.cpp`, `client/hud_redraw.cpp`)

```cpp
namespace tf_killcam_client
{
struct ReplayZoom { bool active; int fov; int weaponId; float speed2D; bool ducking, onGround; };
bool CurrentZoom( ReplayZoom &out );	// false when no replay plays; else the killer's sample at the replay time (speed2D from the neighbouring samples)
}
// game_shared/tf_killcam.h: pure
// P15cc.4: the scope picture of a replay: shown when the killer's weapon has a scope row and his recorded fov is a zoomed one (tf_scope::IsZoomedFov)
bool ReplayScoped( int weaponId, int fov );
int ReplayFov( int recordedFov, int watcherDefaultFov );	// recorded 0 (not zoomed) -> the watcher's default fov; else the recorded one
```

- `CHudSniperScope::Think`: when `CurrentZoom` returns true, the scope state comes from it: `scope = tf_scope::GetScope( weaponId )`,
  `active = ReplayScoped( weaponId, fov )`, and `steady = tf_scope::IsSteady( { onGround, ducking, speed2D } )` (the same blur rule as live, from the
  killer's recorded movement). The dead / observer test is skipped in that branch only. When no replay plays, the live rule is unchanged.
- `HUD_UpdateClientData`: while a replay plays, `cdata->fov = ReplayFov( fov, default_fov )` (the replay's own; the watcher's `m_iFOV` is not
  touched, so his own FOV comes back by itself when the replay ends or is skipped).
- The view model: `TF_ScopeHidesViewModel()` already hides the v_ model while the scope state is active and its row says so; with the replay feeding
  the state, the killer's v_ model drawn by `CalcRefdef` is hidden exactly when it was live. The replay muzzle flash on the view model is suppressed
  zoomed by the same existing check (`tf_muzzle_flash::SuppressedZoomed`).
- `CHud::Redraw`: during a replay, `m_SniperScope.DrawOverlay( flTime )` is drawn first, then `tf_killcam_client::DrawBanner()` (banner, the "YOU"
  marker, the "SPACE: skip" line and the progress bar on top of the scope, human Q4). Nothing else of the HUD is drawn (unchanged).
- End and skip: `CurrentZoom` returns false as soon as the replay is not active, so the next `Think` uses the live rule (dead or respawned: no scope)
  and the FOV is the watcher's again: no overlay and the normal FOV.
- The zoom sound of the killer is not replayed (no new sounds, Q5).
- Personal and final kill cam use the same code (the final one plays through the same client module).

## 3. Database, API, environment variables

None. Wire: the track sample grows by 2 bytes (both DLLs are built together; no version field needed). Client log (developer >= 1):
`TFKILLCAM client scope on|off t=<s> weapon=<id> fov=<f>` at each change during a replay.

## 4. Tests to define

New, `client/tf_killcam_selftest.cpp`:
- `TestReplayScope`: `ReplayScoped` for the AWP at 40 and 15 (true), the AWP at 0 and 90 (false), a weapon without a scope row at 40 (false), weapon 0
  (false); `ReplayFov( 0, 90 )` = 90, `( 40, 90 )` = 40, `( 0, 100 )` = 100.
- `TestWireZoom`: a track chunk round trip keeps `fov`, `weaponId` and `onGround` for every sample (including a chunk split over two messages); a sample
  with `onGround` false and `ducking` true decodes both bits; a truncated 46-byte sample is rejected; `SampleAt` between a zoomed and an unzoomed
  sample gives the earlier one's `fov`.
- `tf_test_killcam scoped` (server, test build): the staged bot gets the AWP (`tf_test_give`), zooms (its weapon context's secondary attack, as the
  existing bot AWP tests do), fires and kills the host; `check` asserts that the killer track sent has samples with `fov` 40 and `weaponId` = AWP.
  `scoped toggle`: the bot zooms in, out and in again within the window; asserts both values occur in order.

Existing tests that must change: **none** (the wire round-trip tests compare the fields they set; the size constant is internal and not pinned).

Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch):
- A bot with the AWP kills the host while scoped: screenshots of the replay with the scope overlay, the zoomed view, no view model, the banner and the
  progress bar on top.
- The zoom-in / out case: screenshots scoped and unscoped from the same replay, and the `scope on|off` log lines at the recorded times.
- After the replay (natural end and skip): a screenshot with no overlay and the normal FOV.
- The final kill cam with a scoped killer (`tf_test_killcam final` with the AWP bot).
- Real-build smoke run.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_killcam.{h,cpp}` | `Sample` fields, wire 46 bytes, `SampleAt`, `ReplayScoped`, `ReplayFov` |
| `server/tf_killcam_server.cpp` | `Record` fills fov, weapon id, on ground; the `scoped` test stage |
| `client/tf_killcam_client.{h,cpp}` | `CurrentZoom`, the scope log |
| `client/hud_sniper_scope.cpp` | `Think`: the replay branch |
| `client/hud_update.cpp` | the replay FOV |
| `client/hud_redraw.cpp` | overlay then banner during a replay |
| `client/tf_killcam_selftest.cpp` | `TestReplayScope`, `TestWireZoom` |
| `TACTICAL_FORCE.md` | the kill cam section: the scope and FOV replay (P15cc.4); the wire sample size |
| hl `plans/.../p15cc4-killcam-scope/` | this design, `implementation-plan.md`, `evidence/` |

## 6. Contract

Section 2 signatures; `tf_killcam::Sample` gains `unsigned char fov, weaponId; bool onGround;`.

## 7. Done when

The self-tests and the `scoped` stages pass; the screenshots show the scope exactly as the live scoped view with the banner on top, switching at the
recorded moments, and the normal view after the replay; the existing `tf_test_killcam` stages still pass; x64 real and test builds clean; real-build
smoke run clean.
