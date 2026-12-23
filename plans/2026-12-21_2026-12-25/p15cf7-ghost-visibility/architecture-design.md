# P15cf.7: The ghost is invisible when still, faint when moving, and casts no shadow: architecture design

- **Task:** P15cf.7 (`plans/2026-12-21_2026-12-25/p15cf7-ghost-visibility/`), feature F15cf.7. Multiplayer only (Ghost).
- **Depends on:** P15cf.2 (`MatchOn`, `IsGhost`), P15cf.6 (the gear a ghost may carry). Uses the ghost full-run speed of P15cf.8 as a constant (D7.3;
  whichever of the two is built first adds `tf_speed::kGhostSpeedFactor`).
- **Branches:** fork `tf/p15cf7-ghost-visibility` from the latest `tf-base-N` (after P15cf.6); hl `features/p15cf7-ghost-visibility`.
- **Status: ready.** No existing self-test changes. No minimum-client change (the render state is per client; the kill-cam sample grows one byte as
  in P15cc.4).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

A still ghost is never sent to a Special Force (or no-team) client; a moving ghost is sent faded to 5-10 % by his speed (5 % crouched, 10 % for 1 s
after a knife attack); Rebel teammates see ghosts at 40 %; spectators and the kill cam follow the watcher's team; ghosts and their gear never cast a
shadow and never show on a Special Force minimap or name tag.

## Findings (code)

- `AddToFullPack` (`server/client.cpp:1390-1670`) decides per (client, entity): P15e bomb gate, PVS, the kill-cam drop, the P13q occlusion
  (`TF_Occlusion_Decide`: Culled / ShadowOnly / Full), then copies `rendermode`, `renderamt`, `renderfx`, `effects` into the state; ShadowOnly sets
  `renderfx = kRenderFxTfShadowOnly` (the client draws only the shadow).
- `EF_NOSHADOW` (`common/const.h:138`) makes the PrimeXT shadow pass skip an entity (`client/render/gl_shadows.cpp:381`).
- The back weapon (and the shield drawn on the back) is a client-side entity that already copies the owner's `rendermode` / `renderamt`
  (`client/tf_back_weapon_draw.cpp:515-516`) but not his `effects`. The C4 on the back is a body group of the player model (`server/player.cpp:2496`);
  the weapon in hand is the player's `weaponmodel`, drawn by the studio renderer with the player entity (`client/render/gl_studio_draw.cpp`).
- The radar sends teammates, "spotted" enemies (only as the bomb carrier a Special Force player sees, `server/tf_radar.cpp:375-386`) and heard
  shooters (P15cd.4); the name tags give a no-team viewer every player (`tf_name_tags::ViewerOf` -> `Everyone`).
- The kill cam records every player at 30 Hz (`tf_killcam::Sample`, `game_shared/tf_killcam.h:21-41`), keeps the intervals the killer could see
  (the P13q line test) and streams them; `InKillcam( host )` stops live players reaching a watcher.
- A dead body is a body-queue copy of the player entity (`pev` fields), so nothing set only in `AddToFullPack` reaches it.

## Decisions

| # | Decision |
|---|---|
| D7.1 | **Still** (decision 19): horizontal speed below `kStillSpeed` 5 u/s, on the ground, measured **relative to the ground entity** (`pev->velocity - groundentity->pev->velocity`, horizontal), so a ghost riding a lift or a train is still. To avoid flicker, the ghost becomes still only after `kStillHold` 0.3 s continuously below 5 u/s and stops being still at once when he reaches 5 u/s or leaves the ground. A knife attack in the last `kStrikeShowSeconds` 1 s makes him not still. Tracked per player every server frame (`tf_ghost_server::Frame`, from `StartFrame`). |
| D7.2 | **Who sees what** (`tf_ghost_rules::ViewOf`): the viewer's team decides: a Rebel viewer (alive, dead or spectating) -> `Teammate`; a Special Force viewer or a viewer with no team (pure spectator) -> `Enemy`. The ghost's own client (`ent == host`) is untouched (his view model and his own entity as today). |
| D7.3 | **Opacity** (`tf_ghost_rules::EnemyOpacity`): still -> not sent; crouched and moving (`FL_DUCKING`) -> 5 %; otherwise linear in the horizontal speed from 5 % at `tf_speed::kMinMaxSpeed` 68.75 u/s or below to 10 % at `kGhostRunSpeed` = `tf_speed::kBaseMaxSpeed x tf_speed::kGhostSpeedFactor` 162.25 u/s, clamped 5-10 %; in the air: by speed, at least 5 %; in the strike window (1 s after a slash or a stab started): 10 %. Teammate view: 40 % always (still or moving). Sent as `rendermode kRenderTransTexture`, `renderamt` = round( 255 x opacity ): 13 to 26 for the enemy view, 102 for teammates. |
| D7.4 | **Where:** `AddToFullPack`, after the P13q decision and only for a living ghost (`tf_ghost_server::IsGhost`): `tf_ghost_server::Decide( host, ent )` returns NotSent / Faded( renderamt ). NotSent returns 0 (the entity is not in the client's packet at all, like Culled). A ShadowOnly decision for a ghost becomes NotSent (he has no shadow). Faded overrides `rendermode`, `renderamt` and sets `EF_NOSHADOW` in `state->effects`. A dead ghost is not a ghost (`IsGhost` needs alive): his body is drawn normally (edge case). |
| D7.5 | **No shadow, ever:** `EF_NOSHADOW` is set on the ghost's state for every viewer (teammates too) while he lives, and on the client-side gear drawn for him: `tf_back_weapon_draw` copies the owner's `effects & EF_NOSHADOW` with the render mode it already copies; the weapon in hand and the C4 body group are part of the player draw. The developer checks in the evidence that the studio renderer draws `weaponmodel` with the player's render mode and shadow flag (a screenshot under a dynamic light); if not, the same copy goes there. |
| D7.6 | **What stays visible** (decision 21): a thrown flashbang, its flash, the planted or dropped C4, blood and decals are separate entities or effects: untouched. Footsteps are not changed (P15ce.7: walking silent, running heard). |
| D7.7 | **Spectators** (decision 22): a spectator is a viewer of his team (D7.2). A Special Force spectator chasing a ghost (only when the host allows watching the other team) is not sent a still ghost either: his camera keeps the last position until the ghost moves (anti-wallhack wins over the chase camera). |
| D7.8 | **Kill cam:** the recorded `Sample` gains `ghostAmt` (0 = not a ghost; else the enemy-view renderamt at that instant, 255 = still). The stream for a watcher applies his team: an `Enemy` watcher gets no sample while `ghostAmt` is 255 (the interval is cut like an unseen one, so a still ghost is not in his replay) and the faded renderamt otherwise; a `Teammate` watcher gets 102. The wire sample carries one byte `renderAmt` (0 = normal). When a stream is shared by several watchers (the final kill cam), it is encoded once per team view. The client puppet draws with `kRenderTransTexture` and that amount, and `EF_NOSHADOW`. |
| D7.9 | **Radar:** a ghost is never in a Special Force client's spotted list and never shown as the spotted bomb carrier (`tf_radar.cpp`: skip `IsGhost` targets for an `Enemy` view); heard-shooter markers cannot show him (no gun). `TFRadar_IsSpottedBy( sfViewer, ghost )` returns false, so the Special Force bots learn nothing of a ghost from the radar either. Rebel teammates' radar unchanged. |
| D7.10 | **Name tags:** a ghost is never a tag subject for an `Enemy` viewer (`Everyone` viewers included); Rebel teammates keep their tags. One check beside `tf_name_tags::SubjectOf` in the server's tag list. |
| D7.11 | **Test build:** server cvar `tf_dev_ghost_reveal` (0 off, 1 send ghosts at 100 % to everyone, 2 at the enemy opacity but also when still) for evidence screenshots; absent from the real game. Server log, both builds, on change only: `TFGHOST view ghost=<n> client=<n> view=<enemy|teammate> state=<still|faded|strike> amt=<0-255>` (rate-limited per pair to 1 line / s) and `TFGHOST still player=<n> on|off speed=<u/s>`. |

## Database changes / API changes / Environment variables

None. Test build only: `tf_dev_ghost_reveal`, `tf_test_ghost view`.

## Contract

```cpp
// game_shared/tf_ghost_rules.h (P15cf.2 file)
constexpr float kStillSpeed = 5.0f, kStillHold = 0.3f, kStrikeShowSeconds = 1.0f;
constexpr float kEnemyMinOpacity = 0.05f, kEnemyMaxOpacity = 0.10f, kTeammateOpacity = 0.40f;
constexpr int kRenderAmtStill = 255;			// kill-cam marker: not drawn for an enemy watcher
enum class View : unsigned char { Enemy = 0, Teammate };
View ViewOf( int viewerTeam );				// tf_teams::Team as int: Rebel -> Teammate; Special Force, none -> Enemy
struct StillTrack { float belowSince = -1.0f; bool still = false; };
// D7.1: speed2d relative to the ground entity; returns the new still flag
bool UpdateStill( StillTrack &t, float relSpeed2d, bool onGround, float now, float lastStrike );
struct GhostLook { bool still, ducking, onGround; float speed2d; float sinceStrike; };
float EnemyOpacity( const GhostLook &g );		// D7.3; < 0 = not sent (still)
int RenderAmt( float opacity );				// round( 255 x opacity ), clamped 0..255
int RenderAmtFor( View v, const GhostLook &g );		// -1 = not sent; else the renderamt (Teammate 102)

// server/tf_ghost_server.h (P15cf.2 file)
void Frame( void );					// StartFrame: the still tracking of every living ghost
void OnStrike( CBasePlayer *pl );			// tf_player_melee: a slash or a stab started
enum class SendDecision : unsigned char { NotGhost = 0, NotSent, Faded };
SendDecision Decide( const edict_t *host, const edict_t *ent, int &renderAmt );	// D7.4
int KillcamAmt( const CBasePlayer *pl );		// D7.8: 0 not a ghost, 255 still, else the enemy renderamt
```

## Files to change (fork)

- `game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}`, `game_shared/weapons/tf_speed.h` (`kGhostSpeedFactor` if P15cf.8 is not in yet).
- `server/client.cpp` (`AddToFullPack`: the D7.4 call after the occlusion), `server/game.cpp` or the `StartFrame` hook (`tf_ghost_server::Frame`),
  `server/tf_player_melee.cpp` (`OnStrike`), `server/tf_radar.cpp` (D7.9), `server/tf_name_tags_server.cpp` (D7.10).
- Kill cam: `game_shared/tf_killcam.{h,cpp}` (`Sample::ghostAmt`, the encoder byte and the decoder), `server/tf_killcam_server.cpp` (record, the
  per-team stream and interval cut), `client/tf_killcam_client.cpp` (the puppet's render mode).
- Client: `client/tf_back_weapon_draw.cpp` (copy `EF_NOSHADOW`), the studio player draw only if the evidence shows the weapon model needs it.
- Tests: `client/tf_ghost_selftest.cpp`, `client/tf_killcam_selftest.cpp` (encode / decode of the new byte), `client/tf_name_tags_selftest.cpp`
  (nothing changes in `SubjectOf`; a new row for the ghost check if it is pure), `server/tf_ghost_test.cpp` (`view` sub-command).
- `TACTICAL_FORCE.md`; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-test `tf_ghost_selftest` (pure):
- `TestStill`: 4.9 u/s on the ground for 0.29 s -> not still, 0.3 s -> still; 5.0 u/s -> not still at once; in the air at 0 u/s -> not still; a strike
  0.5 s ago -> not still; riding a lift (relative speed 0, absolute 200) -> still.
- `TestEnemyOpacity`: still -> not sent; 0, 30, 68.75 u/s -> 5 %; 115.5 u/s (half way) -> 7.5 %; 162.25 and 300 u/s -> 10 %; crouched at 54 u/s -> 5 %;
  in the air at 0 u/s -> 5 %; strike window -> 10 %; NaN speed -> 5 %.
- `TestRenderAmt`: 5 % -> 13, 10 % -> 26, 40 % -> 102; `RenderAmtFor( Teammate, still )` -> 102; `( Enemy, still )` -> -1.
- `TestViewOf`: Rebel -> Teammate; Special Force, none, an unknown number -> Enemy.
- `tf_killcam_selftest`: a sample with `renderAmt` 26 survives encode / decode; 0 stays 0.

Server in-game test `tf_test_ghost view` (test build, `tf_mode ghost`, a bot ghost and a second client or a bot as the viewer; `TFGHOSTTEST`):
the still ghost is not in the Special Force client's packet (`Decide` NotSent and the `TFGHOST view` line), a walking ghost has amt 13, a running one 26,
a crouch-moving one 13, a slashing still one 26 for 1 s, a Rebel viewer gets 102 still and moving, every ghost state carries `EF_NOSHADOW`, the
Special Force radar list and tag list hold no ghost.

Existing tests that must change: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch; a second client or a bot as the ghost)

Screenshots from a Special Force view: a still ghost (nothing), a walking ghost (5 %), a running ghost (10 %), a ghost slashing; the same ghost from a
Rebel teammate (40 %); the server log showing the still ghost not sent to the Special Force client; a screenshot under a dynamic light showing no
shadow (ghost and carried gear); a kill cam of a ghost kill seen by the Special Force victim; self-test and `tf_test_ghost view` PASS lines;
real-build and single-player smoke runs.

## Done when

The self-tests and `tf_test_ghost view` pass, the evidence shows every view rule and no shadow, both builds and the smoke runs are clean,
`TACTICAL_FORCE.md` documents the ghost visibility.
