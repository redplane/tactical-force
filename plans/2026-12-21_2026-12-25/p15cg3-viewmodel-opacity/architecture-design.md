# P15cg.3: The view model takes the player's opacity: architecture design

- **Task:** P15cg.3 (`plans/2026-12-21_2026-12-25/p15cg3-viewmodel-opacity/`), feature F15cg.3, decisions Q11 to Q14 (goal.md, section P15cg).
- **Depends on:** none (P15cf.7 and P15cf.11 are merged, fork `519c3c0d`, `tf-base-338`). Build order Q14: first of the three.
- **Branches:** fork `tf/p15cg3-viewmodel-opacity` from `tf-base-338`; hl `features/p15cg3-viewmodel-opacity` (or the sprint branch
  `features/p15cg-ghost-hidden-bot-reroute` if the coordinator ships the three together).
- **Status: ready.** No existing self-test changes. No `delta.lst` change. No minimum-client change (an old client ignores the new field and keeps
  an opaque view model).
- **Author:** architect agent, 2026-12-23. Code read at fork `519c3c0d`. No production code.

## Goal

The local view model (arms and weapon) is drawn at the local player's own opacity (opaque players unchanged); a ghost's view model takes exactly his
Special Force opacity (not drawn when still, 5-10 % moving, 10 % for 1 s after a knife attack), and an in-eye spectator or a kill-cam watcher sees the
watched ghost's view model at the opacity the ghost saw.

## Findings (code, confirmed)

- **The ghost's opacity exists only per viewer.** `AddToFullPack` (`server/client.cpp:1473-1690`) asks `tf_ghost_server::Decide( host, ent )`; for
  `host == ent` it returns `NotGhost`, so the ghost's own entity state keeps `pev->rendermode` (normal). The client never learns its own ghost opacity
  today. The still flag (`g_still`, 0.3 s hold) and the strike time live in `server/tf_ghost_server.cpp`; `LookOf()` builds the `GhostLook`;
  `tf_ghost_rules::EnemyOpacity` gives 0.05-0.10 or "not sent".
- **The engine resets the view model every frame.** `V_SetupViewModel` (`engine/client/cl_view.c:91-113`) sets `clgame.viewent.curstate.rendermode =
  kRenderNormal` before it calls the client's `V_CalcRefdef`; it never touches `renderamt` / `renderfx`. So the client can set the view model's render
  state in `V_CalcRefdef` (`client/r_view.cpp:1190-1236`) every frame, after the engine and after the kill-cam / spectator / first-person branches.
- **The renderer already blends a studio model in `kRenderTransTexture` by `renderamt`** (P15cf.7 fix, `client/render/gl_studio_draw.cpp:3980-3983`,
  alpha uniform at `:4233`); a non-opaque entity goes to `RI->frame.trans_list` (`:2463`, `:2536`), and `DrawViewModel` (`:3291-3360`) renders both its
  solid and its translucent list (`RenderSolidStudioList`, `R_RenderTransList`). The arms (`view->curstate.weaponmodel`, the hands model) are drawn
  with the same entity, so they take the same alpha.
- **View-model events run apart from the draw:** `RunViewModelEvents` (`:3120-3150`) calls `AddStudioModelToDrawList` in `DRAWSTUDIO_RUNEVENTS`
  mode (events, attachments); it also writes `renderamt = R_ComputeFxBlend( view )`, which returns `renderamt` unchanged for `renderfx` 0.
- **Clientdata:** `UpdateClientData` (`server/client.cpp:2114-2184`) fills `clientdata_t`; `vuser2` is in the clientdata delta
  (`game_dir/delta.lst:54-56`, 16 bits signed, scale 1.0, integers -32767..32767) and **no server code writes it** (only `vuser3.x`, `vuser3.z`,
  `vuser4` are used; the pose-parameter `vuser1/2` writes at `:1768` are the entity baseline, not clientdata). `iuser3` / `iuser4` are not in the
  clientdata delta and are copied into the local entity state by `HUD_TxferLocalOverrides` (`client/entity.cpp:131-134`), so they are not usable.
- **In-eye spectating:** `tf_spectate::FillClientData` (`server/tf_spectate.cpp:415-434`) already overwrites `viewmodel`, `weaponanim` and `fov`
  with the watched player's in first person; `V_CalcSpectatorRefdef` (`client/r_view.cpp:1131-1183`) places the view model at the watched eye.
- **Kill cam:** each recorded `Sample` carries `renderAmt` = `tf_ghost_server::KillcamAmt` (`server/tf_killcam_server.cpp:252`: 0 not a ghost, 255
  still, else 13-26), packed in the free bits of the flags byte (`PackRenderAmt`, 5 bits: 0, 1-29, 30 = 102, 31 = 255; sample stays 46 bytes,
  pinned by `client/tf_killcam_selftest.cpp:440, 773`). `EncodeTracks` **zeroes the killer's slot** (`:500`: the camera is never puppeted).
  `tf_killcam_client::CalcRefdef` (`client/tf_killcam_client.cpp:487-525`) builds the killer's view model from his samples (`KillerSample`).

## Decisions

| # | Decision |
|---|---|
| D3.1 | **One server rule for the player's own opacity** (Q12): `tf_viewmodel_opacity::SelfAmt( ghostAmt, renderMode, renderAmt )` (pure). A living ghost -> his view-model amount (D3.2); else a player whose `pev->rendermode` is not `kRenderNormal` -> `pev->renderamt` (clamped 0..255); else 255 (opaque). Only a ghost is translucent today; any future effect or map (`env_render` on a player) gets the rule for free. |
| D3.2 | **The ghost's view-model amount** (Q11) = the Special Force view: `tf_ghost_rules::ViewModelAmt( look )` = 0 when still (not drawn), else `RenderAmt( EnemyOpacity( look ))` (13 at walk speed or below, linear to 26 at 250 u/s, 13 crouch-moving, at least 13 in the air, 26 for 1 s after a strike). The same `LookOf()` (the 0.3 s still hold, the strike window), so the view model follows his speed exactly as the body does. Test build: `tf_dev_ghost_reveal` 1 or 3 -> 255, 2 -> never 0 (the same overrides as `Decide`). No floor (human 2026-12-23); the documented fallback (never below 20 %, amt 51) is not built. |
| D3.3 | **Transport: `clientdata_t.vuser2.x`**, a code: **0 = opaque** (the engine zeroes `cd` before `UpdateClientData`, so every path that does not set it, and an old server, means opaque), **1 + amt** for a translucent amount (1 = not drawn, 2..256 = amt 1..255). `UpdateClientData` writes the player's own code before `tf_spectate::FillClientData`; `FillClientData` overwrites it with the **watched player's** code in the in-eye view (Q13) and 0 in every other spectator view. No `delta.lst` change (the field is already sent, 16 bits). |
| D3.4 | **Client apply:** `HUD_TxferLocalOverrides` stores the code (`tf_viewmodel_opacity_client::NoteServer`). At the end of `V_CalcRefdef`, `tf_viewmodel_opacity_client::Apply( view )` sets the view model's `rendermode`, `renderamt` and `renderfx = kRenderFxNone` every frame from `tf_viewmodel_opacity::ForAmt`: 255 -> `kRenderNormal` / 255 (exactly today's look); 1..254 -> `kRenderTransTexture` / amt; 0 -> "not drawn". Source: the kill cam's killer sample while a kill cam plays (D3.6), else the stored code (own, or the in-eye target's). One log line on change (client, `Con_DPrintf`): `TFVIEWMODEL opacity amt=<0-255> source=<self|spectate|killcam>`. |
| D3.5 | **Not drawn = no draw, events kept.** `DrawViewModel` skips `AddStudioModelToDrawList` when the applied state is "not drawn" (amt 0) but still sets `messagenum`; `RunViewModelEvents` is unchanged, so animations, sounds, events and attachments keep running (edge case "animations still run"). The crosshair, HUD, scope overlay (`TF_ScopeHidesViewModel` keeps priority) and effects are not touched. A weapon switch takes the current code from its first frame (the state is applied every frame, not per model). |
| D3.6 | **Kill cam** (Q13): the killer's slot carries his own view-model amount instead of 0: `EncodeTracks` keeps the killer's recorded `renderAmt` (`KillcamAmt`: 0 not a ghost = opaque, 255 still = not drawn, 13-26 faded) for both the enemy and the teammate stream; the killer's samples are still never cut. The wire format is unchanged (the 5-bit code already carries 0, 13-26 and 255 exactly; still 46 bytes). The client's kill-cam view model: `renderAmt` 0 -> opaque, 255 -> not drawn, else that amount. Limitation (documented in `TACTICAL_FORCE.md`): a future non-ghost translucent killer is replayed with an opaque view model (only a ghost is translucent today). |
| D3.7 | **Single-player / multiplayer:** the rule is shared code in both (`UpdateClientData` runs in both); in single-player nobody is translucent, so the code is always 0 and the view model is exactly as today (smoke check). |

## Database changes / API changes / Environment variables

None. No new cvar (the test build reuses `tf_dev_ghost_reveal`, `tf_dev_ghost_drive`, `tf_test_ghost`).

## Contract

```cpp
// game_shared/tf_viewmodel_opacity.h (new, pure; compiled into the client and the server)
namespace tf_viewmodel_opacity
{
constexpr int kOpaque = 255;
int SelfAmt( int ghostAmt, int renderMode, float renderAmt );	// ghostAmt: -1 not a living ghost, else 0..255 (D3.2); renderMode/renderAmt: pev; returns 0..255 (255 opaque)
int EncodeCode( int amt );					// 255 (or above) -> 0; amt 0..254 -> 1 + amt; below 0 -> 1
int DecodeCode( int code );					// 0 -> 255; 1..256 -> code - 1 (clamped 0..255); anything else (negative, NaN cast) -> 255
struct ViewDraw { bool draw; int renderMode; int renderAmt; };
ViewDraw ForAmt( int amt );					// 255 -> { true, kRenderNormal, 255 }; 0 -> { false, kRenderTransTexture, 0 }; else { true, kRenderTransTexture, amt }
int FromKillcamSample( int sampleRenderAmt );			// 0 -> 255 (opaque); 255 -> 0 (not drawn); else the amount
}

// game_shared/tf_ghost_rules.h (P15cf.2 file): add
int ViewModelAmt( const GhostLook &g );				// D3.2: 0 when EnemyOpacity < 0 (still), else RenderAmt( EnemyOpacity( g ))

// server/tf_ghost_server.h: add
int ViewModelAmt( const CBasePlayer *pl );			// -1 not a living ghost (outside a match too); else ViewModelAmt( LookOf ) with the test-build reveal overrides (D3.2)

// server/tf_spectate.h: FillClientData also writes cd->vuser2.x (D3.3)

// client/tf_viewmodel_opacity_client.h (new)
namespace tf_viewmodel_opacity_client
{
void NoteServer( int code );					// HUD_TxferLocalOverrides: client->vuser2.x
void Apply( struct cl_entity_s *view );			// end of V_CalcRefdef: the render state of this frame (D3.4)
bool DrawnThisFrame( void );					// DrawViewModel: false = skip the draw list (D3.5)
int CurrentAmt( void );						// 0..255, for the self-test and the log
}

// client/tf_killcam_client.h: add
bool KillerViewAmt( float t, int &amt );			// the killer's view-model amount at replay time t (FromKillcamSample of his sample)
```

## Files to create / change (fork `redplane/PrimeXT`)

- New: `game_shared/tf_viewmodel_opacity.{h,cpp}`, `client/tf_viewmodel_opacity_client.{h,cpp}`, `client/tf_viewmodel_opacity_selftest.cpp`
  (registered with the other client self-tests, `client/hud_spread_debug.cpp`); add the new sources to the client and server CMake lists.
- `game_shared/tf_ghost_rules.{h,cpp}` (`ViewModelAmt`), `server/tf_ghost_server.{h,cpp}` (`ViewModelAmt( pl )`).
- `server/client.cpp` (`UpdateClientData`: `cd->vuser2.x = EncodeCode( SelfAmt( ... ))` before `tf_spectate::FillClientData`).
- `server/tf_spectate.cpp` (`FillClientData`: the watched player's code in first person, 0 otherwise).
- `server/tf_killcam_server.cpp` (`EncodeTracks`: keep the killer's `renderAmt`, D3.6).
- `client/entity.cpp` (`HUD_TxferLocalOverrides` -> `NoteServer`), `client/r_view.cpp` (end of `V_CalcRefdef` -> `Apply`),
  `client/tf_killcam_client.{h,cpp}` (`KillerViewAmt`), `client/render/gl_studio_draw.cpp` (`DrawViewModel`: skip the draw list when not drawn).
- Tests: `client/tf_viewmodel_opacity_selftest.cpp` (new), `client/tf_ghost_selftest.cpp` (new rows only), `client/tf_killcam_selftest.cpp` (new
  rows only), `server/tf_ghost_test.cpp` (new `viewmodel` stage).
- `TACTICAL_FORCE.md` (Ghost game play: the view model follows the player's opacity; replaces "The ghost's own first-person view is unchanged").
- hl: gitlink bump, `plans/.../p15cg3-viewmodel-opacity/implementation-plan.md`, evidence.

## Tests to define

Client self-test `tf_viewmodel_opacity_selftest` (pure, every branch):
- `TestSelfAmt`: not a ghost and `kRenderNormal` -> 255; not a ghost, `kRenderTransTexture` 120 -> 120; renderAmt 300 -> 255, -5 -> 0; a ghost
  0 (still) -> 0; a ghost 26 -> 26 whatever the render mode; `kRenderTransAdd` 80 -> 80.
- `TestCode`: `EncodeCode` 255 -> 0, 0 -> 1, 13 -> 14, 254 -> 255, 400 -> 0, -3 -> 1; `DecodeCode` 0 -> 255, 1 -> 0, 14 -> 13, 256 -> 255,
  -7 -> 255, 9999 -> 255; round trip for every amt 0..255.
- `TestForAmt`: 255 -> drawn normal 255; 0 -> not drawn; 13 -> drawn `kRenderTransTexture` 13; 254 -> translucent 254.
- `TestKillcamSample`: `FromKillcamSample` 0 -> 255, 255 -> 0, 13 -> 13, 26 -> 26.
- `TestClientStore`: `NoteServer( 0 )` -> `CurrentAmt` 255, `NoteServer( 14 )` -> 13, `NoteServer( 1 )` -> 0 and `DrawnThisFrame` false after
  `Apply` on a scratch `cl_entity_t` whose `rendermode` the test set to `kRenderNormal` (as the engine does), and the entity gets
  `kRenderTransTexture` / 13 for code 14, `kRenderNormal` / 255 for code 0.

Client self-test `tf_ghost_selftest` (new rows, nothing existing changes):
- `TestViewModelAmt`: still -> 0; 0, 30, 68.75 u/s -> 13; 159.375 u/s -> 19; 250 and 300 u/s -> 26; crouched at 54 u/s -> 13; in the air at
  0 u/s -> 13; strike window while still -> 26; NaN speed -> 13.

Client self-test `tf_killcam_selftest` (new rows): a track whose killer samples carry `renderAmt` 0, 13, 26, 255 survives `EncodeTrackChunk` /
`DecodeTrackChunk` unchanged (46 bytes each), and `FromKillcamSample` on the decoded values gives 255, 13, 26, 0.

Server in-game test `tf_test_ghost viewmodel` (test build, `tf_mode ghost`, a de_ map, the host on Rebel, a bot ghost as the in-eye target;
`TFGHOSTTEST` lines): the host's `UpdateClientData` code is 0 outside a match and as a Special Force player; as a living ghost still -> 1, driven
at 68.75 u/s -> 14, at 250 u/s -> 27, after `OnStrike` while still -> 27 for 1 s then 1; after his death -> 0; as an in-eye spectator of a
driven bot ghost -> the bot's code; in chase view -> 0; the killer slot of a kill-cam stream recorded from a ghost killer keeps 13-26 / 255 in
both team streams.

Existing tests that must change: **none** (the killer slot was never asserted; `Decide( he, he )` stays `NotGhost`).

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

Screenshots from the ghost's own view: still (no view model, crosshair shown), walking (5 %), running (10 %), right after a knife slash (10 %), with
the shield and with a flashbang in hand; a Special Force player's view model opaque; an in-eye spectator of a ghost (faded); a kill cam of a ghost
kill showing the faded knife; a single-player smoke screenshot (opaque). Logs: the `TFVIEWMODEL opacity` lines, the self-test and `tf_test_ghost
viewmodel` PASS lines. Real-build smoke run (quiet `engine.log`, no `Host_Error`).

## Risks

- A translucent view model shows its own back faces and the arms through the weapon (no depth pre-pass in the translucent list). At 5-10 % this is
  barely visible; judged on the screenshots, no fix planned.
- `R_ComputeFxBlend` would modulate the amount if a `renderfx` were left on the view entity; `Apply` sets `renderfx = kRenderFxNone` every frame.

## Done when

The new self-tests and `tf_test_ghost viewmodel` pass with every existing test unchanged, both builds compile, the evidence shows each opacity case,
the single-player and real-build smoke runs are clean, and `TACTICAL_FORCE.md` documents the rule.
