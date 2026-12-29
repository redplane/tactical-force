# P15ct.9 Hit boxes follow the drawn player pose - architecture design

- **Task:** 47. P15ct.9 Hit boxes follow the drawn player pose (feature F30 / P15ct.9, approved by the human 2026-12-30: "make the server's player hit boxes match the drawn model"; the human's complaint: "enemies are nearly impossible to kill"; the human asked for defaults, no questions).
- **Depends on:** 40 (P15ct.2, merged: PrimeXT PR #448, tag `tf-base-447`: `server/tf_hitbox_debug.cpp`, `tf_shield_server::DrawnPose`, the measurements). Runs in parallel with 39 (P15ct.1) and 41 (P15ct.3); shared files listed in "Dependencies and shared files".
- **Code read:** PrimeXT `tf-base-447` (own worktree `D:\big-projects\primext-p15ct9`, detached at `f99cc536`; the main checkout's `game/primext` untouched): `server/animation.cpp` (`Server_GetBlendingInterface`), `server/tf_shield_server.cpp` (`PosePlayer`, `DrawnPose`, `BodySamples`, `InterceptBullet`), `server/tf_hitbox_debug.cpp`, `server/animating.cpp` (`StudioGaitFrameAdvance`), `server/player.cpp` (`PreThink` gamestate, `PostThink` animation), `server/client.cpp` (`AddToFullPack`, `CmdStart`/`CmdEnd`, `AllowLagCompensation` = 1), `server/tf_bullets.cpp` (`TF_FireBullets`), `server/tf_player_melee.cpp`, `server/tf_killcam_server.cpp`, `server/bot/tf_bot_aim_test.cpp`, `client/render/gl_studio_draw.cpp` (`StudioSetupBones`, `StudioEstimateFrame`, `StudioEstimateGaitFrame`, `StudioEstimateInterpolant`, `StudioInterpolatePoseParams`, `StudioInterpolateControllers`, `AddBlendSequence`, `BlendSequence`, the stair smoothing), the engine read-only (`engine/common/mod_studio.c` `Mod_HullForStudio`, `SV_StudioSetupBones`, `Mod_InitStudioAPI`, the hull cache; `engine/server/sv_world.c` `SV_HullForStudioModel`, `SV_StudioPlayerBlend`, `SV_ClipToEntity`; `engine/server/sv_pmove.c` `SV_SetupMoveInterpolant`; `engine/client/cl_frame.c` `CL_ComputePlayerOrigin`), the installed player models (`terror`, `sas`, `vip`, `zombie`: 21 hit boxes each).

## Goal

A bullet (or knife line) hits a player exactly where the shooter's own client drew that player when he fired: same sequence, gait layer, blends, pose parameters, controllers, frame and time, for humans and bots, single-player and multiplayer, with the game's lag compensation, without editing the engine.

## Root cause (what task 40 measured and why)

The engine builds a player's hit boxes with its own bone code (`SV_StudioSetupBones` in `mod_studio.c`, because PrimeXT's `Server_GetBlendingInterface` installs no blending function), and for a player `SV_HullForStudioModel` first replaces the player's animation inputs with Half-Life defaults. Five differences from what the client draws, each visible in task 40's gaps:

1. **No gait layer.** The engine poses `pev->sequence` only; the client adds `gaitsequence` at `fuser1` on the leg bones (`tf_gait::BuildGaitWeights`). Legs off by up to 36 u running, pelvis 2-5 u.
2. **Wrong upper-body blend.** The TF/CS player sequences are 9-way blends (pitch x torso yaw, P12z). The engine slerps only blend 0 and 1 (`numblends > 1`, the 4-way case only for exactly 4), takes the pitch blend from `pev->angles[PITCH]` with the Half-Life mapping (`SV_StudioPlayerBlend`), while TF sends a mirrored pitch mapping (P15cc.6 `AimPitchBlend`) and the torso-yaw column in `blending[1]`; the engine forces `blending[1] = 0`. Head 1-9 u, arms 7-26 u, worst when the target looks up or down or strafes.
3. **No torso twist.** The engine forces the four controllers to `0x7F`; TF sets them from the view-minus-gait yaw (`StudioGaitFrameAdvance`).
4. **Wrong time.** Lag compensation (`SV_SetupMoveInterpolant`, engine, active because `AllowLagCompensation` returns 1) rewinds only `origin` (and the abs box) to where the shooter's client drew it (`now - latency - lerp`); frame, sequence, angles, gait frame, blends stay at "now". The client draws the root (origin, angles) at `cl.time - cl_interp`, the animation from the latest received state extrapolated to `cl.time` (`StudioEstimateFrame`), the gait frame and blends interpolated between the last two received states, and a 0.2 s cross-fade after every sequence change (`AddBlendSequence`). A running target's legs and arms are 100+ ms out of phase.
5. **The engine's hull cache** (`r_studiocache`, on by default) keys a posed hull by frame, sequence, angles, origin, controllers and blending only; any extra input (gait, time) would return a stale hull.

Two findings found on the way (not part of the human's complaint, handled below):

6. `CBasePlayer::PreThink` sets `pev->gamestate = 1` for every player (P15az.6) so the engine drops the CS shield box. The engine drops it **by count** (`numhitboxes - 1`; its `i == 21` skip never fires on our 21-box models), i.e. it drops the **last** box: the group-8 `Bip01 L Hand` box on terror / sas / vip (right), but on `zombie.mdl` the last box is the `Bomb` body box (group 0) - a zombie's back box is never hit.
7. `zombie.mdl` has every hit group 0 and no head box: a zombie takes no headshot multiplier. Gameplay balance, **not changed here**; reported to the human as a note.

## Design

### D1. Install a server blending function (no engine edit)

`Server_GetBlendingInterface` (`server/animation.cpp`) is called once by the engine's `Mod_InitStudioAPI` with `*ppinterface` pointing at the engine's own `gBlendAPI` and the engine's `studio_transform` / `studio_bones` arrays. New behaviour: `tf_hitbox_pose::Install( ppinterface, transform, bones )` saves the engine's `SV_StudioSetupBones` pointer, keeps the two array pointers, and sets `*ppinterface` to TF's own `sv_blending_interface_t` (version 1). The engine then calls TF's function for every server bone request (hit box hull, `pfnGetBonePosition`, `pfnGetAttachment`):

- `pEdict` null, not a player (`FL_CLIENT | FL_FAKECLIENT` clear), dead, a spectator, a model whose needed sequences are not in seqgroup 0, or the test-build cvar `tf_dev_hitbox_pose engine`: **pass through** to the saved engine function (NPCs, hostages, weapons, corpses: unchanged), with a per-frame memo keyed by the engine's own arguments + `gpGlobals->time` (it replaces the engine cache for them, see D6).
- A living player: TF computes the drawn pose (D2) for the active pose context (D3), writes every bone into the engine's `studio_bones` (row-major `[3][4]`, column 3 = origin; PrimeXT `matrix3x4` is `mat[4][3]`: `bones[i][r][c] = m.mat[c][r]`) and the root into `studio_transform`. The engine's synthesized controllers, blending and pitch-adjusted angles are ignored; `origin` is taken from the argument (the engine's lag-compensated origin), so the hull is where the engine's broad phase linked it.
- The engine still builds the hull planes and hit groups from `mstudiobbox_t` and still drops the last box when `gamestate == 1` (D7).

### D2. One pose rule: `game_shared/tf_drawn_pose` (pure, client and server)

`tf_drawn_pose::Build` composes local bone transforms exactly like `CStudioModelRenderer::StudioSetupBones` does for a player (IK, jiggle, external bones and autoplay sequences are absent on the player models; the function asserts it and logs `TFHITBOX pose-unsupported` once per model otherwise): `InitPose`; the upper sequence at its cycle with the pose parameters (from the two blending bytes for a model without pose parameters, else `vuser1..4`); controllers by the renderer's default path (`r_studio_compatible` 1: `CalcBoneAdj( adj, controllers, 0 )` before the accumulation); the gait sequence on the gait weights (`tf_gait::BuildGaitWeights`, root weight 1 for players); the cross-fades (`BlendSequence`: spline weight, `tf_gait::BlendWeights` masks); the root matrix from origin and angles with pitch 0 ("don't rotate clients, only aim"). It replaces `tf_shield_server::PosePlayer` (whose gait-only version is the special case "no cross-fade, dadt 1"). The client renderer is **not** refactored; a test-build cross-check (D9) proves the shared function equals the renderer's bones.

`tf_drawn_pose::ComputeReach( hdr )`: once per model, the farthest any hit-box corner reaches from the origin (horizontal radius, z min / max) over every sequence at 8 frames and the 9 blend corners, gait sequences included, + 2 u margin (used by D5).

### D3. Pose contexts: whose view, at which time

`tf_hitbox_pose` keeps one active context at a time:

- **Now** (default; no command running, or a command whose shooter is not rewound): the target's current server state, dadt 1, no cross-fade. Used by bots' shots and aim (`BodySamples`), NPC shots, single-player, sv_unlag 0, generic traces. Identical to today's `PosePlayer` plus the corrected blend handling.
- **Rewind** (`CmdStart` of a human whose command the engine lag-compensates): `tf_hitbox_lag::Times` mirrors `SV_ShouldUnlagForPlayer` and the `finalpush` formula from the same inputs the engine uses (maxclients > 1, `AllowLagCompensation`, `sv_unlag`, the client's `cl_lc` userinfo, not a fake client; latency from `pfnGetPlayerStats` ping clamped to 1.5 s and `sv_maxunlag`; `lerp_msec` of the usercmd clamped to [1 / update rate, 0.1 s]; `sv_unlagpush`). It yields `clientTime C = now - latency` (the shooter's `cl.time` when he aimed) and `rootTime = C - lerp + push` (the engine's rewind). The context ends at `CmdEnd` (before the engine restores the origins).

For a Rewind context the pose of target T is rebuilt from **what that shooter's client received** (D4) by `tf_drawn_view::Reconstruct`, a pure mirror of the client code: the upper frame by `StudioEstimateFrame` at C (latest received state, extrapolated by `framerate x fps`, loop wrap / clamp), the gait frame by `StudioEstimateGaitFrame` (`LoopingLerp` from the previous distinct received gait frame by `dadt = (C - animtime) / 0.1` clamped to [0, 2], dadt 1 when the animtime did not advance by 0.01 s), pose parameters / blending and controllers by `StudioInterpolatePoseParams` / `StudioInterpolateControllers` (RLOOP wrap), cross-fades by `AddBlendSequence` (an upper or gait sequence change between received states, not on `EF_NOINTERP` or `STUDIO_SNAP`, blend time = the server time of the first state with the new sequence, fade = min(old fade-out, new fade-in) / 100 s, 0.2 s when 0, ring of 8), the root angles by `CL_ComputePlayerOrigin` (quaternion slerp between the received states bracketing `rootTime`). The origin is the engine's (D1). Test build: `TFHITBOX lag shooter=<n> target=<n> origin-gap=<u>` compares the engine's rewound origin with the reconstructed one (throttled), so a formula drift shows in the logs.

Not mirrored, by decision: the client's **stair smoothing** (a remote player stepping up or down a stair is drawn up to 18 u off his origin for about 0.1 s, from per-frame client timing the server cannot know) and client-side delta quantization; the evidence excludes and counts stair samples. A client that changes the archived `r_studio_compatible` sees a torso-twist difference the server does not follow (default 1 assumed).

### D4. History: what each client received

- **Per target** (32 players): a ring of 128 `tf_drawn_view::Received` records (about 1.3 s at 100 Hz; enough for `sv_maxunlag` 0.5 s + 0.1 s lerp + margin): server time, animtime, frame, framerate, sequence, gaitsequence, gait frame (`fuser1`), blending[2], controller[4], pose parameters[12], origin, angles, `EF_NOINTERP`, usehull. Written by `AddToFullPack` the first time the target is packed in a server frame (every viewer of that frame gets the same state), from the `entity_state_t` just filled.
- **Per viewer** (32 clients): a ring of 128 (snapshot server time, 32-bit mask of the player targets packed for him), written in the same `AddToFullPack` calls.
- Memory: about 32 x 128 x 120 B + 32 x 128 x 8 B = 0.5 MB, static, cleared at map start and on a slot's connect.
- A target not packed for the shooter in the window (culled by anti-wallhack or PVS) is posed in the Now context (the shooter could not see him).

### D5. Shot scope: limbs outside the player's box

The engine rejects a target before the hit-box test when the trace's bounding box misses the target's abs box (`SV_ClipToEntity` `BoundsIntersect`; hull box +-16 u, +1). Arms, hands, a held weapon's hands and crouched heads can be drawn outside it, so a shot across them would miss although it touches a drawn box. `tf_hitbox_pose::ShotScope` (RAII) wraps the pellet loop of `TF_FireBullets` and the line trace of `tf_player_melee.cpp`:

- From the pellet segments (computed from the seed before the loop, as today), the candidates are the living players other than the shooter whose reach cylinder (D2 `ComputeReach`) meets a segment.
- For a candidate whose reach exceeds his hull box, a flag is set and the edict relinked (`SET_ORIGIN` to its own origin: no trigger touch); `CBasePlayer::SetObjectCollisionBox` (new override) returns the union of the normal box and origin +- reach while the flag is set. The destructor clears the flags and relinks (before `CmdEnd`, so the engine's origin restore relinks a normal box).
- While a scope is active, the hook writes a **far pose** (every bone 1 000 000 u below the target: no segment can reach it) for a hull request of a player who is not a candidate, instead of building a pose: such a target cannot be touched by any of the scope's segments, and the far pose saves the build.
- Every other use of the abs box (triggers, item pick-ups, `FindEntityInSphere`, physics) never sees the expansion.

### D6. The engine hull cache and the memo (CPU)

- `tf_hitbox_pose::MapStart` (from `ServerActivate`) sets `r_studiocache 0` (an archived engine cvar; the engine's cache would return a stale hull, root cause 5) and logs `TFHITBOX setup hook=on studiocache=<value read back> clienttrace=<sv_clienttrace>` (both builds). `sv_clienttrace` must stay 1 (the engine's default; at 0 the engine traces players by their box only); the log line says when it is not.
- The hook keeps its own memo: per player a 4-entry LRU of built poses keyed by (context id, a hash of the target's state record(s) used); a hit copies about 2 KB of bones. Context ids: Now = server frame counter; Rewind = a counter incremented per `CmdStart`. So a shotgun's 9 pellets build each target once, a second trace in the same command or frame costs a copy.
- Pass-through entities (NPCs) get the same memo keyed by the engine's arguments + the server frame, so turning the engine cache off does not slow NPC traces.
- **Cost model with 32 players.** A build is one 9-way upper accumulation, one gait accumulation, at most two cross-fades and 33-38 bone matrices: expected 15-40 us in a Release x64 build. Builds happen only for targets that pass the engine's broad phase for some trace: at most one per target per Now frame when his state changed, and one per target per Rewind command that traces near him (the scope's far pose removes the others). Budget (acceptance): the hook's total time at most 0.5 ms per server frame on average and 2 ms at the 99th percentile in a 32-player firefight (31 bots + the host), server frame rate within 5 % of the `tf_dev_hitbox_pose engine` run. Measured by the test-build counters `TFHITBOX cost` (every 5 s: builds now / rewind, memo hits, far poses, average and max us per build, hook ms per frame average and p99).

### D7. Hit groups, the CS shield box and the ballistic shield

- Hit groups come unchanged from each model's `mstudiobbox_t` (head 1, chest 2, stomach 3, arms 4 / 5, legs 6 / 7); only where the boxes are changes, so a headshot lands on the drawn head. `CBasePlayer::TraceAttack`, `tf_ballistics::EffectiveHitgroup`, the armour table (task 40) are untouched.
- **CS shield box (group 8):** `pev->gamestate` is set by a pure rule `tf_hitbox_rules::SkipLastBox( hdr )`: 1 when the model's last hit box is group 8 (terror, sas, vip: the engine drops it, as today), else 0 (zombie: its `Bomb` box is traced again). Overrides P15az.6's "gamestate 1 for every player" (see Overridden decisions). A model with a group-8 box that is not last logs `TFHITBOX model=<key> shield-box-not-last` once (the engine cannot drop it).
- **Ballistic shield:** `tf_shield_server::Compute` (the carried shield's box, held or on the back) poses the holder with `tf_hitbox_pose::PoseFor` (the active context) instead of `PosePlayer`, so the shield box and the body boxes are rewound and posed together; its per-player cache key adds the context id. `InterceptBullet` still runs after the engine trace and before damage, unchanged. `BodySamples` (bot aim at a shield holder, task 39 calls it) keeps its signature and uses `PoseNow`.

### D8. Kill cam, single-player, multiplayer

- **Kill cam:** records and replays poses (`tf_killcam_server::Record`: sequence, gait, frame, blending, controllers, body yaw) and draws puppets with the client renderer; it does no hit test. Nothing changes in it; because the hit is now on the drawn body, the replay shows the killing shot where the body is drawn (evidence item).
- **Single-player:** maxclients 1, the engine never rewinds; every trace uses the Now context; the hook poses the player for NPC shots exactly as in multiplayer. NPC hit boxes (hostages, human NPCs) keep the engine's pose in both modes (the same class of gait gap exists for an NPC firing with a legs sequence, P14n; not requested, listed as a follow-up).
- **Multiplayer:** humans' shots are rewound (D3), bots' shots and every NPC shot use Now. The same `Build` runs in every case; only the inputs' time differs. The listen-server host is rewound by the engine too (latency about 0, lerp >= 1 / update rate), so the host gets the reconstruction as well.

### D9. Test-build tools and the proof

- `tf_dev_hitbox_pose drawn|engine` (server, test build, default `drawn`): `engine` passes players through to the stock engine function (and restores `r_studiocache` to its saved value) = the "before" state, for A/B numbers.
- `tf_dev_hitboxes` (task 40) keeps its colours with new meaning: **red** = the hit pose the engine now traces (`pfnGetBonePosition` goes through the hook), **green** = `PoseNow`, **yellow** (new, optional third set) = the stock engine pose (`tf_hitbox_pose::EnginePose`, the saved engine function). The probe (`tf_dev_hitboxes_probe`) stays.
- `tf_dev_hitbox_shotlog 1` (server and client cvars, test build): the **end-to-end** measurement. Client: after `StudioSetupBones` of a remote player (`client/render/gl_studio_draw.cpp`, `#ifdef TF_DEV_TESTS`) `tf_hitbox_drawn::Note` keeps the world centres of his hit boxes and the render time; in `HUD_PostRunCmd` (first run of a command, `runfuncs`) when `(random_seed & 7) == 0` or `IN_ATTACK` is down it prints `TFHITBOX drawn seed=<s> t=<cl time> player=<n> stair=<u> box=<i> group=<g> x y z` for every player drawn within the last 50 ms. Server: in `CmdStart` under the same seed condition it prints `TFHITBOX served seed=<s> shooter=<n> player=<n> ctx=now|rewind c=<C> root=<rootTime> bot=<0|1> speed=<u/s> duck=<0|1> box=<i> group=<g> x y z` from the context pose. Pairing by seed and player; the analyser is `scripts\hitbox_gap.py` (in `hl`).
- `tf_dev_hitbox_drawncheck 1` (client, test build): for every drawn remote player, `tf_drawn_pose::Build` from the renderer's own inputs of that frame; prints `TFHITBOX drawncheck ent=<n> max=<u>` (max bone origin difference) every second; proves D2 = the renderer.
- `tf_test_hitbox <stage>` (server, test build; lines `TFHITBOXTEST stage=<s> ... ok|FAIL`): `setup` (hook installed, `r_studiocache` 0, `sv_clienttrace` 1, every installed player model's `SkipLastBox`), `memo` (same context twice = 1 build, new context or changed state = rebuild), `scope <player#>` (a box placed outside the hull box by a forced crouched aim pose is hit with the scope and missed by the same trace without it), `context <shooter#> <target#>` (a synthetic Rewind context poses the target at the reconstructed time: the logged frame and root match the history), `far` (a non-candidate gets the far pose and is never hit).

## Database changes

None.

## API changes

None (no HTTP API). Game interface changes:

- New (both builds): the server blending interface (D1); log lines `TFHITBOX setup`, `TFHITBOX model=<key> boxes=<n> last-group=<g> skip-last=<0|1>` (once per model per map), `TFHITBOX pose-unsupported` (once per model, only when it applies).
- New (test build only): cvars `tf_dev_hitbox_pose`, `tf_dev_hitbox_shotlog` (server and client), `tf_dev_hitbox_drawncheck` (client), `tf_dev_hitbox_cost`; command `tf_test_hitbox`; log lines `TFHITBOX lag`, `TFHITBOX cost`, `TFHITBOX drawn`, `TFHITBOX served`, `TFHITBOX drawncheck`, `TFHITBOXTEST`.
- Changed: `tf_dev_hitboxes` colour meaning (D9).
- No network message, delta field or `tf_version.h` change.

## Environment variables

None new. Evidence runs set the existing `TF_LOADOUT_DIR` (scratch folder) and `TF_EXPECT_KIND=test`.

## Contract (signatures; the developer implements)

```cpp
// game_shared/tf_drawn_pose.h (pure: CStudioBoneSetup + tf_gait; client and server)
namespace tf_drawn_pose {
constexpr int kMaxBlends = 8;
struct SeqBlend { int sequence; float cycle; float weight; bool gaitSeq; };	// weight already splined
struct Inputs {
	int sequence; float cycle;			// upper body
	int gaitSequence; float gaitCycle;		// gaitSequence 0 = no gait layer
	float poseParams[MAXSTUDIOPOSEPARAM];		// [0], [1] from the blending bytes / 255 for a model without pose parameters
	unsigned char controllers[4];
	SeqBlend blends[kMaxBlends]; int blendCount;
	float origin[3], angles[3];			// root; angles[PITCH] is forced to 0 by Build
};
bool Supported( const studiohdr_t *hdr, int sequence, int gaitSequence );	// seqgroup 0, no IK chains / jiggle / autoplay
bool Build( const studiohdr_t *hdr, CStudioBoneSetup &bs, const Inputs &in, matrix3x4 *world, int maxBones );
struct Reach { float horizontal; float zMin, zMax; };
Reach ComputeReach( const studiohdr_t *hdr, CStudioBoneSetup &bs );
}

// game_shared/tf_drawn_view.h (pure, no model data): what a client drew at its time from the states it received
namespace tf_drawn_view {
struct Received {
	double time; float animtime, frame, framerate; int sequence, gaitSequence; float gaitFrame;
	unsigned char blending[2], controller[4]; float poseParams[12]; float origin[3], angles[3];
	bool noInterp; bool ducked;
};
struct SeqInfo { int numFrames; float fps; bool looping; bool snap; float fadeIn, fadeOut; };	// per sequence, from the header
struct ModelInfo { const SeqInfo *seqs; int numSeq; bool hasPoseParams; const unsigned char *controllerRLoop /*per controller 0..3*/; };
float EstimateFrame( const Received &cur, const SeqInfo &s, double clientTime );			// StudioEstimateFrame
float Interpolant( const Received &cur, const Received *prev, double clientTime );		// StudioEstimateInterpolant
float EstimateGaitFrame( const Received &cur, float prevDistinctGaitFrame, const SeqInfo &g, float dadt );	// StudioEstimateGaitFrame
// r: received states, oldest first (only those this client got); fills `out` (tf_drawn_pose::Inputs) except the root origin
bool Reconstruct( const Received *r, int n, double clientTime, double rootTime, const ModelInfo &m, tf_drawn_pose::Inputs &out );
bool FromCurrent( const Received &now, const ModelInfo &m, tf_drawn_pose::Inputs &out );	// the Now context
}

// game_shared/tf_hitbox_lag.h (pure)
namespace tf_hitbox_lag {
struct In { int maxClients; bool gameAllows; float svUnlag; bool clientLc; bool fakeClient; bool spawned;
	float latency; float lerpMsec; float updateInterval; float maxUnlag; float unlagPush; double now; };
struct Out { bool rewind; double clientTime; double rootTime; };
Out Times( const In &in );
}

// game_shared/tf_hitbox_rules.h (pure)
namespace tf_hitbox_rules {
int SkipLastBox( const int *groups, int count );		// 1 when the last box is group 8 (kHitShield)
bool SegmentMeetsCylinder( const float a[3], const float b[3], const float origin[3], float radius, float zMin, float zMax );
enum class BoxClass : unsigned char { Core, Limb, Shield };	// head/chest/stomach -> Core, 4-7 -> Limb, 8 -> Shield (evidence)
BoxClass ClassOf( int group );
}

// server/tf_hitbox_pose.h
namespace tf_hitbox_pose {
void Install( struct sv_blending_interface_s **pinterface, float ( *transform )[3][4], float ( *bones )[MAXSTUDIOBONES][3][4] );
void MapStart( void );
void ClientConnected( int slot );
void NoteSent( int viewerSlot, int targetSlot, const entity_state_t &state );	// AddToFullPack, player targets
void BeginCommand( CBasePlayer *shooter, const usercmd_t *cmd );			// CmdStart
void EndCommand( CBasePlayer *shooter );						// CmdEnd
int  PoseFor( CBasePlayer *pl, matrix3x4 *world, int max );	// the active context (what the hit test uses now)
int  PoseNow( CBasePlayer *pl, matrix3x4 *world, int max );	// always Now
bool Expanded( const CBasePlayer *pl, Vector &absMin, Vector &absMax );	// for SetObjectCollisionBox
class ShotScope {
public:
	ShotScope( CBaseEntity *shooter, const Vector *starts, const Vector *ends, int count );
	~ShotScope();
};
#ifdef TF_DEV_TESTS
int EnginePose( CBasePlayer *pl, float ( *out )[4][3], int max );	// the stock engine function, for the overlay and A/B
#endif
}

// server/player.h
virtual void SetObjectCollisionBox( void ) override;	// CBasePlayer: the normal box, unioned with Expanded() while a ShotScope holds it

// server/tf_shield_server.h: PosePlayer removed; DrawnPose (test build) and BodySamples keep their signatures
```

## Tests to define

There is no unit-test project; pure rules are checked by the client self-tests (test build, `tf_selftest`-style runner like `client/tf_armour_selftest.cpp`), live rules by `tf_test_*` stages.

- **Create `client/tf_hitbox_selftest.cpp`** (registered in `client/CMakeLists.txt` and the self-test runner):
  - `TestHitboxLagTimes`: single-player -> no rewind; `sv_unlag` 0, game disallows, `cl_lc` 0, fake client, not spawned -> no rewind; latency clamped to 1.5 s and to `sv_maxunlag` (and `sv_maxunlag` < 0 treated as 0); lerp clamped to [update interval, 0.1]; `unlagPush` added to rootTime only; `clientTime = now - latency`, `rootTime = clientTime - lerp + push`, rootTime never above now.
  - `TestDrawnViewFrame`: looping wrap, negative wrap, non-looping clamp at numFrames and 0, `clientTime < animtime` -> no advance, one-frame sequence -> 0, framerate 0.
  - `TestDrawnViewGait`: prev = last distinct gait frame; `LoopingLerp` across the loop seam; dadt clamp [0, 2]; animtime not advanced by 0.01 s -> dadt 1; non-looping clamp at numFrames - 1.001.
  - `TestDrawnViewBlends`: blending bytes -> pose params 0/1 lerped by dadt; a model with pose parameters reads `poseParams`; controllers lerp, RLOOP wrap past 128, rounding and bound 0..255.
  - `TestDrawnViewCrossFade`: an upper change adds a blend with the old cycle, fade min(out, in) / 100, 0.2 s when 0, spline weight 3s^2 - 2s^3, expired after the fade; a gait change marks `gaitSeq`; `EF_NOINTERP` and `STUDIO_SNAP` add none; at most 8 (ring).
  - `TestDrawnViewRoot`: angles slerped at rootTime between the bracketing states (yaw across 359 / 1), pitch zeroed; rootTime before the oldest -> the oldest; `noInterp` in between -> snap.
  - `TestDrawnViewNow`: `FromCurrent` = dadt 1, no blends, frame as sent.
  - `TestHitboxSkipLastBox`: last group 8 -> 1; last group 0 (zombie layout) -> 0; group 8 not last -> 0; zero boxes -> 0.
  - `TestSegmentMeetsCylinder`: hit, miss beside, miss above / below, segment inside, zero-length segment.
  - `TestHitboxBoxClass`: groups 1-3 Core, 4-7 Limb, 8 Shield, 0 Core (generic body).
  - `TestDrawnPoseLive` (needs the installed `terror.mdl`, SKIP line when missing, like `TestGaitMask`): `Build` with no blends and dadt 1 equals the task 40 `PosePlayer` formula within 0.01 u for 50 sampled states (regression); a gait layer moves the foot and not the head; a pitch blend change moves the head and not the feet; `ComputeReach` covers every hit-box corner of 500 random sampled poses; `Supported` true for terror / sas / vip / zombie.
- **Create `server/tf_hitbox_test.cpp`** (`tf_test_hitbox`, test build): stages `setup`, `memo`, `scope`, `context`, `far` as in D9; each prints `TFHITBOXTEST stage=<s> ... ok|FAIL`.
- **Change `server/tf_hitbox_debug.cpp`** (a dev tool, not a test): colours per D9, `tf_dev_hitbox_shotlog` server side, `tf_dev_hitbox_cost`.
- **Create `client/tf_hitbox_drawn.{h,cpp}`** (test build): `Note`, the shot log, `drawncheck`.
- **Create `scripts/hitbox_gap.py`** (`hl`, Python 3 standard library only, run with `-I`): reads one or more `engine.log`, pairs `drawn` / `served` lines by seed and player, classifies the stance from `speed` and `duck` (standing < 10 u/s, running >= 75 u/s, crouched + < 10 u/s, crouch-walk + >= 10 u/s), drops samples with `stair` > 0.5 u (counted), prints per (bot / human target, stance, Core / Limb, latency bucket) n, median, p90, max and PASS / FAIL at p90 <= 2 u Core and <= 4 u Limb (group 8 excluded); exit code 1 on any FAIL with n >= 30.

### Existing tests that must change

**None by design.** The following existing live checks measure hit shares on the engine's old pose and are re-run; they are expected to pass, and if one fails the developer stops and reports (no expectation is edited without the human's confirmation):

- `tf_test_botaim ray` / `ghost` (P15bb.3, P15cl.2): the bot aim model's `ModelAccuracy` calibration table (`game_shared/bot/tf_bot_aim.cpp`) was measured on the old hit boxes, and `TACTICAL_FORCE.md` already says "a player model change needs a re-run of `tf_test_botaim`". **Default decision:** the human-approved hit shares per difficulty (the test's expected values) stay; if the `ray` stage leaves its +-5 points, `ModelAccuracy` (a calibration constant, not a test) is re-measured with `tf_test_botaim` exactly as P15bb.3 did and the new table is listed in the evidence. This is the only bot change in the task.
- `tf_test_shield` stages, `tf_test_bot_shield`, `tf_test_melee`, `tf_test_armour`, `tf_test_pitch`: re-run, expected unchanged.

## Files to create / change (PrimeXT, branch `tf/p15ct9-hitbox-pose` from the latest `tf-base-N`, today `tf-base-447`)

- Create: `game_shared/tf_drawn_pose.{h,cpp}`, `game_shared/tf_drawn_view.{h,cpp}`, `game_shared/tf_hitbox_lag.{h,cpp}`, `game_shared/tf_hitbox_rules.{h,cpp}`, `server/tf_hitbox_pose.{h,cpp}`, `server/tf_hitbox_test.cpp`, `client/tf_hitbox_drawn.{h,cpp}`, `client/tf_hitbox_selftest.cpp`.
- Change: `server/animation.cpp` (`Server_GetBlendingInterface` -> `tf_hitbox_pose::Install`), `server/client.cpp` (`CmdStart` / `CmdEnd` -> `BeginCommand` / `EndCommand`; `AddToFullPack` -> `NoteSent` for player targets; `ServerActivate` -> `MapStart`; `ClientConnect` -> `ClientConnected`), `server/player.{h,cpp}` (`PreThink`: `pev->gamestate = tf_hitbox_rules::SkipLastBox(...)` from the model, cached per model index; `SetObjectCollisionBox` override), `server/tf_bullets.cpp` (`ShotScope` around the pellet loop; the pellet ends are computed first), `server/tf_player_melee.cpp` (`ShotScope` around the line trace at line 89), `server/tf_shield_server.{h,cpp}` (`PosePlayer` removed, `PoseFor` / `PoseNow`, cache key + context id), `server/tf_hitbox_debug.cpp`, `client/render/gl_studio_draw.cpp` (test-build `tf_hitbox_drawn::Note` after the player's bones; no other renderer change), `client/cdll_int.cpp` (`HUD_PostRunCmd` -> test-build shot log), `server/CMakeLists.txt`, `client/CMakeLists.txt` (the new `game_shared` files in both; the menu CMake only if it lists `game_shared` files by name), `TACTICAL_FORCE.md` (new section "Hit boxes follow the drawn pose (P15ct.9)"; the "Hit box overlay (P15ct.2 R7)" paragraph and the "CS shield hitbox switched off" paragraph updated; the `PosePlayer` mentions in the shield and bot sections point to `tf_drawn_pose`).
- Conditional: `game_shared/bot/tf_bot_aim.cpp` (`ModelAccuracy` table) only if `tf_test_botaim ray` leaves +-5 points (see above).
- `hl`: `scripts/hitbox_gap.py`; this folder's `evidence.md` and small images; the `game/primext` gitlink; `CLAUDE.md` and the three agent wiring blocks get one bullet: "**Hit boxes = the drawn pose (P15ct.9):** a player's hit boxes are posed by the server blending function `tf_hitbox_pose` with the client's own rule (`game_shared/tf_drawn_pose`: sequence, gait layer, 9-way blend, controllers, cross-fades) at the time the shooter's client drew him (lag compensation of the whole pose, `tf_drawn_view`); bots, NPC shots and single-player use the current pose; `r_studiocache` is off; a new player model keeps the CS shield box (group 8) last or has none; NPC hit boxes keep the engine pose."

## Overridden or changed decisions

1. **P15ct.2 R7** ("a fix is a separate task for the human to decide"): decided by the human 2026-12-30, this task.
2. **P15az.6** (`pev->gamestate = 1` for every player): now 1 only when the model's last hit box is group 8; a zombie's `Bomb` box is traced again. Terror / sas / vip unchanged.
3. **P15az.6 / P15ba.8 `PosePlayer`** (the shield's and the bots' private pose): replaced by the shared `tf_drawn_pose`; the shield box is posed in the shot's context (rewound with the body), the bots' samples in Now.
4. **Lag compensation:** the game relied on the engine's origin-only rewind; it now rewinds the whole pose in the game DLL (the engine's origin rewind is kept and used).
5. **Engine hull cache:** `r_studiocache` is forced to 0 at every map start (an archived engine cvar; the game's own memo replaces it). Not an engine edit.
6. **Bot aim calibration (P15bb.3):** may be re-measured (conditional, above); the per-difficulty hit shares stay.

## Draft acceptance criteria (for the product owner's `description.txt`)

1. A shot hits a player where the shooter's screen showed him when he fired: comparing the drawn hit-box centres on the shooter's client with the boxes the server traced for the same command (`tf_dev_hitbox_shotlog`, `scripts\hitbox_gap.py`), the 90th-percentile gap is at most **2 u** for head, chest, stomach and pelvis boxes and at most **4 u** for arm and leg boxes, for each of: target standing, running, crouched and crouch-walking; target a human and a bot; shooter latency about 0 ms and about 100 ms (`fakelag 100` on the shooting client). At least 30 paired samples per cell; the median, p90 and max are in the evidence, beside the same table with `tf_dev_hitbox_pose engine` (the old engine pose, the root-cause numbers).
2. The shared pose equals what the client renderer draws: `tf_dev_hitbox_drawncheck` max bone difference below 0.05 u for terror, sas, vip and zombie in every stance.
3. Headshots and limb hits register by the drawn model: aiming at the drawn head (crosshair on the head in the shooter's own view) of a running, crouched and crouch-walking bot and of a running human registers hit group 1 in at least 9 of 10 single shots per case with a zero-spread test weapon (`tf_test_give`), and the drawn arms / legs register 4-7; the CS shield box (group 8) is never reported; the `tf_dev_hitboxes_probe` summaries show no `miss` for any box with line of sight.
4. The ballistic shield still stops bullets where it is drawn, held and on the back, while its holder runs and crouches, with the holder's body rewound together with it (`tf_test_shield` stages pass; a shot at the exposed drawn leg of a shield holder hits the leg).
5. Single-player and multiplayer behave the same: in single-player an NPC's shots hit the player's drawn boxes (Now pose, `TFHITBOX` lines, overlay screenshot in chase view); in multiplayer bots' shots use the Now pose and humans' shots the rewound pose; NPC hit boxes are unchanged.
6. The kill cam shows the killing shot on the drawn body (personal kill cam after a headshot on a running target; screenshot).
7. CPU with 32 players (31 bots + the host, de_dust2, 3 minutes of fighting): the hook costs at most 0.5 ms per server frame on average and 2 ms at the 99th percentile (`TFHITBOX cost`), and the server frame rate is within 5 % of the `tf_dev_hitbox_pose engine` run.
8. A zombie's back (`Bomb`) box is hit again; terror / sas / vip still drop their CS shield box (`TFHITBOX model=` lines, `tf_test_hitbox setup`).
9. No engine file changed; `tf_test_hitbox` stages, the new self-tests, `TestGaitMask`, `TestNavSourcePriority` and every re-run existing stage pass; clean x64 real and test builds; a real-build smoke run (single-player map, listen server with a second client, no `Host_Error`).

## Evidence plan (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture, own worktree and dist)

- **End-to-end gaps (AC1):** de_dust2, listen server + a second client (the shooter; `developer 1`, `sv_cheats 1` for `fakelag`), 4 bots; the host as the human target moved by a bound script (stand, `+forward`, `+duck`, `+duck` + `+forward`); bots in natural play and placed with the existing `tf_test_botaim place [crouch]`; shot log on both sides; `hitbox_gap.py` tables for `drawn` and `engine`. Stair samples reported separately.
- **Drawncheck (AC2):** the same run with `tf_dev_hitbox_drawncheck 1`, the four models (a zombie round for zombie.mdl).
- **Headshots (AC3):** 10 shots per case at the drawn head, the `TFSHOT hit ... hitgroup=` lines; screenshots of the overlay (red = traced, yellow = old engine pose) front and side for a running and a crouch-walking bot (small images).
- **Shield (AC4), SP (AC5), kill cam (AC6):** the existing shield stages; `c1a0` or a `tf_` SP map with a blackops NPC shooting the player; one kill cam screenshot.
- **CPU (AC7):** `+maxplayers 32`, 31 bots, the cost lines and the server fps (`TFHITBOX cost`, host_speeds or the engine's server frame log) in both modes.
- **Re-runs:** `tf_test_botaim ray` (easy and expert, standing and crouched), `ghost`, the shield, melee, armour and pitch stages; the before / after shares in the evidence.

## Dependencies and shared files

- Depends on 40 (merged). Does not depend on 39 or 41; neither depends on 47.
- **Shared with 39 (P15ct.1, in progress):** `server/bot/tf_bot_perception.cpp` calls `tf_shield_server::BodySamples` (signature kept, no edit by 47); `server/CMakeLists.txt` and `client/CMakeLists.txt` (both add files: trivial merge); 39's live bot-fire numbers measure hit shares on the old boxes if 39 merges first (expected; 47's evidence re-runs `tf_test_botaim`). `game_shared/bot/tf_bot_aim.cpp` is not in 39's list (47's conditional calibration does not conflict).
- **Shared with 41 (P15ct.3, in progress):** `server/CMakeLists.txt`, `client/CMakeLists.txt`, `TACTICAL_FORCE.md` (different sections), `client/tf_mode_selftest.cpp` is not touched by 47 (47 has its own self-test file).
- **Shared with 45 / 46 (hostage follow and zone run, designed):** CMake lists and `TACTICAL_FORCE.md` only.
- `server/client.cpp` (`CmdStart`, `CmdEnd`, `AddToFullPack`, `ServerActivate`) and `server/player.cpp` (`PreThink`) are not in 39's or 41's lists; rebase on whichever merges first.
- Task 44 (P15ct.6, acceptance) does not list 47; the product owner may add 47 to its run. 47 writes its own `CLAUDE.md` / wiring bullet.

## Done when

The self-tests and `tf_test_hitbox` stages pass; the AC1 table passes for every cell with n >= 30 and the "engine" table shows the old gaps; drawncheck, headshot, shield, SP, kill cam and CPU evidence recorded in `evidence.md`; the re-run stages pass (or the bot aim calibration is re-measured as above); clean x64 real and test builds; a real-build smoke run; no file under `engine/` changed; PrimeXT PR merged and tagged `tf-base-N+1`, `hl` PR bumps the gitlink with the evidence, `scripts/hitbox_gap.py`, and the `CLAUDE.md` / wiring bullet.
