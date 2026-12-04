# P15z: first-person camera at the player model's eyes (per-model, per-state eye heights calculated at precache): architecture design

- **Task:** P15z (`plans/2026-11-30_2026-12-04/p15z-eye-height-camera/`). Feature ID: none (the feature-list and description gates are waived, goal.md Q12).
- **Depends on:** none open. Builds on P12z / P15c (terror.mdl, sas.mdl, `TF_PlayerModelPath`, `m_iTfModelIndex`), P13h (`tf_gait::BuildGaitWeights`, the gait layer rule),
  P13q (anti-wallhack view origin), P14e (test build), P15o (SyPB bots), all merged.
- **Branches:** fork `redplane/PrimeXT` `tf/p15z-eye-height-camera` from **`tf-base-145`** (or the latest `tf-base-N` if newer). PR into the fork's `master`, tag
  `tf-base-N+1`, then hl `features/p15z-eye-height-camera` bumps the `game/primext` gitlink and adds the test map (section 6). No engine change.
- **Status: READY. The human approved this design on 2026-12-04 and accepted both defaults: Q-Y1 = (A), Q-Y2 = `treadwater` (fallback `swim`).** AC20 is settled: the server **can** read a precached model's bones at precache time on the stock
  engine (section 2.1), so there is no stop. Two small questions (Q-Y1, Q-Y2) have proposed defaults; the design follows the defaults unless the human says
  otherwise. No existing test has to change (section 5.4).
- **Author:** architect agent, 2026-12-04. No production code.

## 0. Questions for the human (ANSWERED 2026-12-04: both proposed defaults accepted; the design uses them)

| # | Question | Proposed default |
|---|---|---|
| **Q-Y1 (answered: (A), instant switch)** | **Ducking in the air.** A duck pressed in the air finishes at once (stock HL: the hull shrinks to 36 in one frame, no 0.4 s blend). Today the camera then drops 16 units in one frame (28 -> 12). With this task it would drop 10 (about 22 -> 12). Making it smooth would leave the camera above the top of the 36 hull for about 0.15 s (it could see through a vent ceiling when you duck-jump into a vent). (A) keep the instant switch for this one case (10 units instead of 16); (B) smooth it, clamped to the crouched hull top (a 4-unit step, then smooth, with the camera touching the hull top for about 0.1 s). | **(A).** Every other change between states is smooth (section 3, D6), including standing up from a crouch, which today also snaps. |
| **Q-Y2 (answered: `treadwater`, fallback `swim`)** | **Which water pose.** The player model plays `treadwater` when still in water and `swim` when moving; the swimming state has one fixed height. Which pose? | **`treadwater`** (`swim` when the model has no `treadwater`): it is the pose a player has while looking around or aiming in water. |

## 0b. Decision after the first implementation (human, 2026-12-04): jump height = stand height

Option A: jumping and falling use the model's STANDING eye height (no dip on take-off, no pop on landing; the evaluated `jump` gait pose dropped the camera by 7 units). A ducked player in the air still uses the crouched height (Q4 / Q-Y1 unchanged). The `jump` pose is no longer evaluated: `tf_eye_model::Evaluate` copies the stand state into the jump state (so `jump == stand` for every model, and jump is Missing exactly when stand is). This supersedes D2's "Jumping / falling" row and the `kJumpGaitNames` list; the `tfeye` key keeps four numbers (`<stand>,<duck>,<swim>,<jump>`, jump equal to stand), so the movement code is unchanged.

## 1. Goal

Every player (human client or SyPB bot, SP and MP) looks and shoots from the eyes of the model he wears: the server computes, once per player model when it
precaches it, a fixed view height per state (standing, crouched, swimming, jumping / falling) from the model's own bones, applies the hull rule, and hands the
four numbers to the shared movement code on the server and in the client's prediction through the player's physics info string, so both sides use
byte-identical numbers.

## 2. Findings (fork `tf-base-145`)

### 2.1 AC20: the server can read a precached model's bones at precache time

- `PRECACHE_MODEL` is the engine's `pfnPrecacheModel` (`engine/server/sv_game.c:1268`), which **loads the model synchronously**:
  `sv.models[i] = Mod_ForName( name, false, true )`. For a studio model, `Mod_LoadStudioModel` (`engine/common/mod_studio.c:1184`) copies the **whole** `.mdl`
  (bones, sequences, animations) into `mod->cache.data`.
- The game reads it through the Xash physics interface that PrimeXT already uses: `MODEL_HANDLE( index )` (`server/physcallback.h:28`,
  `g_physfuncs.pfnGetModel`) is FWGS's `SV_ModelHandle` (`engine/server/sv_phys.c:2056`, the 4th entry of `gPhysicsAPI`). `GetBaseBoneSetup`
  (`server/animation.cpp:136`) does exactly this today (`(model_t *)MODEL_HANDLE( modelindex )` -> `mod->cache.data` as `studiohdr_t *`). It needs no entity.
- The pose maths is shared already: `CStudioBoneSetup` (`game_shared/bs_defs.h`, `game_shared/bone_setup.cpp`) is compiled into **both** DLLs
  (`server/CMakeLists.txt:65`, `client/CMakeLists.txt:91`). Its members are public; `CalcAnimation( pos, q, seqdesc, blendIndex, cycle )` decodes one blend of
  one sequence; `SlerpBones` mixes two; the base class reads sequence group 0 (`GetAnimSourceData`) and needs no engine call.
- So: **no "calculate when the model is set" fallback is needed; no engine change.** A second source is kept for robustness: if `MODEL_HANDLE` gives no
  studio data, the server reads the same file with `LOAD_FILE` (`pfnLoadFileForMe`). If both fail, every state keeps the stock height with a log line (AC17).

### 2.2 The view height today

- Shared movement `game_shared/playermove.cpp`: `#define VEC_DUCK_VIEW 12` (`:54`), `VEC_VIEW 28` (`:61`), `PM_DEAD_VIEWHEIGHT -8` (`:55`).
  `PM_UnDuck` snaps `view_ofs[2] = VEC_VIEW` (`:1709`); `PM_Duck` sets `VEC_DUCK_VIEW` when the duck finishes (`:1775`) and blends
  `(VEC_DUCK_VIEW - 18) * f + VEC_VIEW * (1 - f)` during the 0.4 s duck (`:1807`); `PM_CheckParamters` sets -8 for a dead player (`:2639`);
  `PM_CheckWater` uses `origin + view_ofs` for water level 3 (`:1305`).
- Server: `util.h:550` `VEC_VIEW (0,0,28)`, `:554` `VEC_DUCK_VIEW (0,0,12)`. `CBasePlayer::Spawn` sets `pev->view_ofs = VEC_VIEW` (`player.cpp:2881`), after
  `SET_MODEL( TF_PlayerModelPath( this ))` (`:2862`). NPC players use the same macros (`npc/npc_player.cpp:142, 180, 488, 501`), as do `monsters/zombie.cpp:238`
  and `monsters/bloater.cpp:173`.
- The player model is precached in `ClientPrecache` (`client.cpp:1037-1057`): `models/player.mdl` always, `tf_player_anim::kPlayerModelPath` (terror) and
  `models/player/sas/sas.mdl` when the files exist.
- A player model is set only in `CBasePlayer::Spawn` (`SET_MODEL`) and is read back in `CBasePlayer::Restore` (`player.cpp:3239`). A team change (P15c) takes
  effect at the next spawn. `ClientPutInServer` calls `Spawn` before the client receives its first frame (`client.cpp:221`).

### 2.3 How numbers reach the client's prediction

- The player's **physics info string** (`pfnSetPhysicsKeyValue`, already used for `slj`, `hl`, `incar`) is copied into `clientdata_t.physinfo`
  (`server/client.cpp:2024`) and travels in **every client data frame** (delta field `physinfo DT_STRING`, `delta.lst:38`). The client engine copies it per
  frame (`engine/client/parse/cl_parse.c:1141`) into `pmove->physinfo` for prediction (`cl_pmove.c:844`); the server copies the same string into its
  `pmove->physinfo` (`sv_pmove.c:568`). The shared code reads keys with `pmove->PM_Info_ValueForKey` (`playermove.cpp:2306`, `slj`).
- So a key arrives **atomically with the frame it belongs to** (same snapshot as `view_ofs`), only to the player it belongs to, and both movement codes
  parse **the same text**: identical numbers by construction. It is set in `Spawn`, before the first frame: the client has it before its first predicted
  move (AC19). The engine clears physinfo on a map change (`sv_frame.c:982`) and keeps a value set before connect (`sv_client.c:489`).
- `clientdata_t.view_ofs[2]` is sent with 10 bits at x4 (`delta.lst:32`): 0.25 resolution.

### 2.4 Everything that reads the eye (follows `view_ofs`, no change)

- Shots and traces: `CBasePlayer::GetGunPosition` -> `EyePosition` (`player.cpp:270`); `CServerWeaponLayerImpl::GetGunPosition` (`server_weapon_layer_impl.cpp:43`);
  the client's predicted `CClientWeaponLayerImpl::GetGunPosition` = predicted origin + predicted `viewOffset` (`client_weapon_layer_impl.cpp:43`,
  `weapon_predicting_context.cpp:165`).
- PVS and P13q: `SetupVisibility` uses `origin + view_ofs` (`client.cpp:1272`) and passes it to `TF_Occlusion_SetView`. (Stock HL lowers that origin by 18 more
  when ducked, `:1273-1276`; crouched keeps the stock height in this task, so nothing changes there. Not touched.) Occlusion targets use `EyePosition`
  (`tf_occlusion.cpp:114, 340`).
- AI sight: `h_ai.cpp:56`, `BodyTarget` (`player.h:248`), `schedule.cpp` cover searches all use the target's `view_ofs` / `EyePosition`.
- Item push (`tf_item_push_server.cpp:221`), NPC spawner checks (`tf_npc_spawner.cpp:378, 690`).
- **Bots (AC11):** every own-eye use in `server/bot/*` is `pl->EyePosition()` (`tf_bot_brain.cpp:76, 311`, `tf_bot_ammo.cpp:285`, `tf_bot_perception.cpp:180,
  208, 243`, `tf_bot_mission_run.cpp:322, 464, 473`). Bots are clients: the engine runs their moves through the same shared movement with their own physinfo.
  **No hard-coded own-eye height exists.** `tf_bot_ammo.cpp:284` (`pos.z + 28`) is the *target's* chest point, not the bot's eye: unchanged.
  `tf_bot_manager.cpp:513-517` (`tf_dev_bot_cam`, test build) places the host camera with `eyeUp - 28`: it assumes the host's old view height; fixed to use the
  host's `view_ofs.z` (test-build tool, section 4.6).
- **Spectating (AC12):** observers get `view_ofs = 0` and `MOVETYPE_NONE` (`StartObserver`, `player.cpp:1312`); observer modes (`iuser1`) leave `PM_PlayerMove`
  before the duck code (`playermove.cpp:2710`). The client has **no first-person spectating** (the `OBS_IN_EYE` code is commented out in `client/entity.cpp:86`),
  so "first-person spectating shows the new height" has nothing to change today; a future in-eye spectator reads the target's `view_ofs` and gets it for free.
- **Pose used by the renderer (for "the eye of the model as drawn"):** `CStudioModelRenderer::StudioSetupBones` (`client/render/gl_studio_draw.cpp:1256`)
  poses `sequence` for the whole body, then overlays `gaitsequence` on the gait bones (`tf_gait::BuildGaitWeights`: the root, `Bip01 Pelvis` and the legs;
  `Bip01 Spine` and everything above it, the head included, keep the upper sequence). `CBasePlayer::SetAnimation` (`player.cpp:823`) picks: on the ground
  upper `ref_aim_<ext>` / `crouch_aim_<ext>` with gait `idle1` / `crouch_idle` (standing still); jumping upper `ref_aim_<ext>` with gait `jump`; in water
  (`waterlevel > 1`) the whole body `treadwater` (still, `ACT_HOVER`) or `swim` (`ACT_SWIM`) with `gaitsequence = 0`.

## 3. Design

| # | Decision |
|---|---|
| **D1** | **Two new shared modules.** `game_shared/tf_eye_height.{h,cpp}` (namespace `tf_eye`): pure rules with no studio or engine dependency (states, stock heights, hull rule, quantising, the physinfo text, the state pick, the approach step, the duck blend). It is what `playermove.cpp` includes. `game_shared/tf_eye_model.{h,cpp}` (namespace `tf_eye_model`): evaluates a `studiohdr_t` into per-state eye heights with `CStudioBoneSetup`. Both DLLs compile both (the server computes; the client self-test re-computes for the parity test). |
| **D2** | **The pose per state (mirrors the renderer, section 2.4).** Eye = `Bip01 Head` bone matrix x **one shared eye offset** in that bone's frame (Q3). Blend: the middle blend of the upper sequence (9 blends -> index 4; 1 -> 0; 2 -> `SlerpBones` 0.5 of 0 and 1; any other count -> state not computable). No bone controllers, yaw 0, pitch 0 (z does not depend on yaw). Bones are concatenated parent-first (`matrix3x4( pos, q )`, `ConcatTransforms`), in model space = relative to the entity origin = the centre of the hull of that state. <br>- **Standing:** upper = the reference aim sequence `ref_aim_<ext>` (D3) frame 0; gait = `idle1` (fallback `idle`, `look_idle`) frame 0 on the gait bones. <br>- **Crouched:** upper `crouch_aim_<ext>` frame 0; gait `crouch_idle` frame 0. <br>- **Jumping / falling:** upper = the standing upper; gait `jump` at its **middle frame** (`(numframes - 1) / 2`, integer, Q4 confirmed: the CS models' `jump` is the gait `SetAnimation` plays for `ACT_HOP`). <br>- **Swimming:** whole body `treadwater` (fallback `swim`, Q-Y2) at its middle frame, no gait (the model plays it with `gaitsequence = 0`). <br>Gait bones come from `tf_gait::BuildGaitWeights( bones, n, w, 1.0f )`, the same function the renderer uses (the header moves to `game_shared/`, section 6). A sequence in a sequence group other than 0 is not computable (`seqgroup`). |
| **D3** | **One reference aim extension.** "Fixed heights per state" means the weapon in hand does not change them. The reference upper sequence is the first that exists of `ak47`, `carbine`, `mp5`, `onehanded`, else the first sequence whose label starts with `ref_aim_` / `crouch_aim_` (the measured spread over all weapons is about 1.3 units). The log names the one used. |
| **D4** | **Eye offset** `tf_eye_model::kEyeOffset = ( 9.0, 3.0, 0.0 )` in the `Bip01 Head` frame: about 1.2 above and 1.1 behind the measured nose tip (terror ~(7.8, 4.1, 0), sas ~(7.1, 3.6, 0)), one value for every model (Q3). The human judges it on the screenshots; the test build has `tf_dev_eye_ofs "x y z"` (server cvar, read at precache, applies from the next map load) to try values before the constant is changed. Expected standing result: about 21.5-22.5 above the hull centre (about 58 above the feet). |
| **D5** | **Hull rule and numbers.** Each raw eye z is rounded to the nearest **0.25** (`Quantize`: `floor( z * 4 + 0.5 ) / 4`). Then: above the state's hull top (standing / swimming / jumping 36, crouched 18) -> the stock height (28, or 12 crouched), verdict `hull`; at or below the hull bottom (-36 / -18) -> stock, verdict `below` (a defensive addition: a broken pose can never put the camera in the floor); not computable -> stock, verdict `missing` with a reason. Equal to the top is kept. Expected today: stand / swim / jump eyes (computed), crouched stock 12 (eye about 26-31 > 18, AC3). |
| **D6** | **Movement (shared, server and prediction).** In `PM_PlayerMove`, right after `PM_Duck()`, a new `PM_TF_EyeHeight()` moves `view_ofs[2]` toward the target of the current state by **exactly `msec / 16` units per command** (62.5 units/s; a step of 1/16 is exact in float, so both sides land on identical values; the last step clamps to the target). State (`tf_eye::PickState`): dead, `MOVETYPE_NONE` (observers) or during the 0.4 s duck blend (`bInDuck`) -> do not touch; `FL_DUCKING` -> crouched (on the ground, in the air, on a ladder, in water: Q4, Q6); on a ladder (`MOVETYPE_FLY`) or noclip -> standing; `PM_InWater()` (water level >= 2, not fog) -> swimming; not on the ground -> jumping / falling; else standing. The state reads only the position categorised at the start of the command (water level 2 comes from the hull midpoint, not from the eye), so the eye never feeds back into its own state: **no flicker loop at the surface (Q5)**; a water level that toggles 1 <-> 2 while bobbing only moves the camera by at most 1/16 unit per msec between two close heights. After the step, `view_ofs[2]` is clamped to the current hull's top (`player_maxs[usehull][2]`), a guard that the hull rule makes a no-op. The "eyes under water" test (`PM_CheckWater`) keeps using `view_ofs`, so it follows the new eye. The dead view (-8) and observers are untouched (AC12). |
| **D7** | **Duck and unduck (AC7).** The duck blend keeps today's spline and timing, with the model's numbers: `view = ( H[duck] - 18 ) * f + H[start] * ( 1 - f )`, `start = tf_eye::NonDuckState(...)` (the state the player would be in without the duck: standing, or swimming when wading), and it ends at `H[duck]` when the hull switches (as today). **Standing up:** `PM_UnDuck` no longer snaps `view_ofs`: it keeps the crouched value and D6 raises it smoothly to the new target (on the ground the hull origin still moves up 18 at once, exactly as today; the client's existing step smoothing in `r_view.cpp` covers that part). In the air the hull grows around the same origin, so the camera is continuous and rises smoothly. **Ducking in the air** (Q-Y1 A): stays an instant switch to `H[duck]`. |
| **D8** | **Network (AC9, AC19).** The server publishes the player's four heights in physinfo key **`tfeye`** = `"<stand>,<duck>,<swim>,<jump>"` written with `%g` (every value is a multiple of 0.25, so the text is short and exact, e.g. `21.75,12,21.5,22`; at most about 30 characters; the whole physinfo stays far under 256). `PM_TF_EyeHeight` parses it with `tf_eye::Parse` (cached per `pmove->player_index` by comparing the raw text, so a steady key costs one short string compare per command); a missing or invalid key -> `tf_eye::Stock()`. `delta.lst` `clientdata_t`: `view_ofs[2]` becomes `DT_SIGNED | DT_FLOAT, 16, 64.0` (1/64 resolution, +-511): every value D6 produces from 0.25-multiples is a multiple of 1/16 and travels exactly, so the snapshot the client re-predicts from is the server's value. It costs 6 more bits only in frames where `view_ofs` changes. |
| **D9** | **Server store (`server/tf_eye_server.{h,cpp}`).** `ClientPrecache` calls `tf_eye_server::ResetForMap()` and precaches the three player models through `tf_eye_server::PrecachePlayerModel( path )`: `PRECACHE_MODEL`, then (first time for this path on this map) `tf_eye_model::Evaluate` on `MODEL_HANDLE( index )` data (fallback `LOAD_FILE`), store `{ path, index, ModelResult, key text }`, log. A second call for the same path on the same map does not recompute (`TFEYE cached`). The store is rebuilt per map load because model indices change per map; within a map each model is computed exactly once (AC1). Setting a model only looks up: `tf_eye_server::ApplyToPlayer( pl, why, setViewOfs )` finds the entry by `pev->modelindex`, sets the `tfeye` key and, in `Spawn`, `pev->view_ofs.z = H[duck]` if `FL_DUCKING` else `H[stand]`. No entry (a model that was never precached through this path) -> the stock key `28,12,28,28` and a log line, no calculation (AC18). Called from `CBasePlayer::Spawn` (replacing `pev->view_ofs = VEC_VIEW`, after `SET_MODEL`) and `CBasePlayer::Restore` (key only; the saved `view_ofs` stays). A team change (MP) takes effect at the next `Spawn` (AC8). |
| **D10** | **What does not change.** `util.h` `VEC_VIEW` / `VEC_DUCK_VIEW` stay 28 / 12, so `CBaseNpcPlayer` (Black Ops, zombie) and the HL monsters keep their sight and shot heights (AC13; NPC death/grounding untouched, so no NPC death evidence is required). Collision hulls, maps, the engine, the v_ models (AC14: they are drawn at the camera and move down with it), `PM_DEAD_VIEWHEIGHT`, the PVS ducked offset. Bots need no change (2.4). |
| **D11** | **Logs, both builds (`developer 2` for `at_aiconsole`).** Precache (`at_console`): `TFEYE model=<path> idx=<n> ofs=(<x> <y> <z>) aim=<ext> stand=<h>(<verdict> <raw>) duck=<h>(<verdict> <raw>) swim=... jump=... key=<key>`; per state not using the eye (`at_console`, AC1 / AC17): `TFEYE fallback model=<path> state=<stand|duck|swim|jump> reason=<hull|below|no-head|no-seq:<names>|blends:<n>|seqgroup|bad-header|no-data> stock=<28|12>`; `TFEYE cached model=<path> idx=<n>` (`at_aiconsole`); `TFEYE set p=<n> model=<path> idx=<n> why=spawn|restore key=<key>` (`at_aiconsole`); `TFEYE stock p=<n> idx=<n> why=<why> reason=not-precached key=28,12,28,28` (`at_console`, AC18). Client, shared movement (`pmove->Con_DPrintf`, client side only, on change): `TFEYE client key=<key or -> src=physinfo|stock`. |
| **D12** | **Test build only (`#ifdef TF_DEV_TESTS`).** Server cvars `tf_dev_eye_ofs` (D4), `tf_dev_eye_marker 0/1` (every 0.1 s, `TE_LINE` crosses 24 units wide through each live player's eye: green at `EyePosition()`, red at the stock height of the current hull, so one screenshot compares new and old), `tf_dev_eye_log 0/1/2` (1: `TFEYE view side=server p=<n> state=<s> z=<z>` on change, from `PostThink`; 2: also `TFEYE gun side=server ofs=<z>` in `CServerWeaponLayerImpl::GetGunPosition`). Client cvar `tf_dev_eye_log` (same levels: `TFEYE view side=client z=<z>` on change in `HUD_PostRunCmd` when functions run; `TFEYE gun side=client ofs=<z>`). Server command `tf_test_eye` (5.2), client command `tf_eye_selftest` (5.1). |
| **D13** | **SP / MP parity.** Precache, store, spawn / restore and movement are rules-class independent (`CHalfLifeRules` / `CHalfLifeMultiplay` are never consulted). `tf_test_eye` reports the active rules class and runs in SP and MP; the evidence covers SP (terror) and MP (terror and sas, a team change, a bot, a second client). |
| **D14** | **Test map** (hl repo, own generated content): none of the installed maps has water deep enough to swim or a ladder. `scripts/maps/gen_eyetest_map.py` writes `content/tactical-force-src/maps/tf_eyetest.map` (pattern: `gen_lighttest_map.py` / `gen_breaktest_map.py`): one lit room with a `func_water` pool (`skin -3`, a shallow end 40 deep for wading and a deep end 128 deep for treading water, translucent `rendermode 2 renderamt 120`), a `func_ladder` to a 128-high ledge (fall off it for the falling height), a 36-high vent (duck-jump), stairs, `info_player_start` x4 and `info_player_deathmatch` x4 (SP and both teams in MP). Textures from `tf_dev.json` (a flat blue `tf_dev_water` recipe added for the pool). Built with `scripts\build-maps.bat tf_eyetest`. |

## 4. Contract (signatures only)

### 4.1 `game_shared/tf_eye_height.h` (new, pure)

```cpp
namespace tf_eye
{
enum State : int { kStand = 0, kDuck = 1, kSwim = 2, kJump = 3, kStateCount = 4 };
struct Heights { float h[kStateCount]; };            // view_ofs z per state, relative to the origin of that state's hull

constexpr float kStockStand = 28.0f, kStockDuck = 12.0f;   // stock HL (util.h VEC_VIEW / VEC_DUCK_VIEW, unchanged for NPCs)
constexpr float kStandHullTop = 36.0f, kStandHullBottom = -36.0f, kDuckHullTop = 18.0f, kDuckHullBottom = -18.0f;
constexpr float kDuckOriginShift = 18.0f;           // VEC_DUCK_HULL_MIN - VEC_HULL_MIN (the duck blend's fMore)
constexpr float kQuantum = 0.25f;                   // the stored heights are multiples of this
constexpr float kApproachPerMsec = 1.0f / 16.0f;    // 62.5 units per second, exact in float
constexpr const char *kPhysKey = "tfeye";
constexpr int kKeyMaxLen = 64;

Heights Stock( void );                              // { 28, 12, 28, 28 }
const char *StateName( int s );                     // "stand" "duck" "swim" "jump"
float StockFor( int s );  float HullTop( int s );  float HullBottom( int s );
float Quantize( float z );                          // floor( z * 4 + 0.5 ) / 4; non-finite -> unchanged (NaN)

enum class Verdict : unsigned char { Eye, Hull, Below, Missing };
// computed false or non-finite -> stock, Missing; > HullTop -> stock, Hull; <= HullBottom -> stock, Below; else Quantize( z ), Eye
float ApplyHullRule( int s, float rawZ, bool computed, Verdict *verdict );

int Format( const Heights &h, char *out, int outSize );   // "%g,%g,%g,%g"; returns length, 0 on a too-small buffer
bool Parse( const char *text, Heights *out );       // exactly 4 finite numbers, each in ( HullBottom, HullTop ] of its state; else false, *out untouched

struct MoveInput
{
	bool dead, noMove /* MOVETYPE_NONE */, inDuckBlend /* bInDuck */, ducking /* FL_DUCKING */;
	bool onLadderOrNoclip /* MOVETYPE_FLY or MOVETYPE_NOCLIP */, inWater /* PM_InWater() */, onGround /* onground != -1 */;
};
bool PickState( const MoveInput &in, int *state );  // false = leave view_ofs alone (dead, noMove, inDuckBlend); order: ducking, ladder/noclip, water, air, ground
int NonDuckState( const MoveInput &in );            // PickState as if not ducking and not blending (the duck blend's start)
float Approach( float current, float target, int msec );   // msec <= 0 -> current; moves by msec * kApproachPerMsec, never past target
float DuckBlend( const Heights &h, int startState, float fraction );   // ( h[kDuck] - kDuckOriginShift ) * f + h[startState] * ( 1 - f )
}
```

### 4.2 `game_shared/tf_eye_model.h` (new, studio evaluation)

```cpp
namespace tf_eye_model
{
extern const Vector kEyeOffset;                     // ( 9.0, 3.0, 0.0 ) in the Bip01 Head frame (D4)
constexpr const char *kHeadBone = "Bip01 Head";
extern const char *const kAimExtensions[];          // "ak47", "carbine", "mp5", "onehanded" (D3); kAimExtensionCount
extern const char *const kStandGaitNames[];         // "idle1", "idle", "look_idle"
extern const char *const kDuckGaitNames[];          // "crouch_idle"
extern const char *const kJumpGaitNames[];          // "jump"
extern const char *const kSwimNames[];              // "treadwater", "swim" (Q-Y2)

struct StateResult
{
	bool computed;            // the pose was evaluated
	float rawZ;               // eye z before quantising (NaN when not computed)
	float height;             // after ApplyHullRule
	tf_eye::Verdict verdict;
	char reason[48];          // "", "no-head", "no-seq:jump", "blends:3", "seqgroup", "bad-header"
	char upper[32], gait[32]; // the sequence labels used ("" when none)
};
struct ModelResult
{
	bool headerOk;
	char aimExt[16];
	StateResult state[tf_eye::kStateCount];
	tf_eye::Heights heights;
	char key[tf_eye::kKeyMaxLen];   // tf_eye::Format( heights )
};
// Validates the header (IDST, version 10, length <= size, bone / sequence counts and offsets inside the buffer); never reads outside it.
// A failed header -> headerOk false, every state Missing ("bad-header"), heights = Stock().
bool Evaluate( const studiohdr_t *hdr, size_t size, const Vector &eyeOffset, ModelResult &out );
int FindBone( const studiohdr_t *hdr, const char *name );      // -1 when missing
int FindSequence( const studiohdr_t *hdr, const char *label ); // -1 when missing
}
```

`Evaluate` uses a function-static `CStudioBoneSetup` (its matrix arrays are too large for the stack), `SetStudioPointers( hdr, zeroPoseParams )`,
`CalcAnimation` per blend, `SlerpBones` for 2 blends, `tf_gait::BuildGaitWeights` for the gait overlay, then `matrix3x4( pos[i], q[i] )` chained by parent.

### 4.3 `server/tf_eye_server.h` (new)

```cpp
namespace tf_eye_server
{
void ResetForMap( void );                                   // ClientPrecache start
int PrecachePlayerModel( const char *path );                // PRECACHE_MODEL + Evaluate once per path per map + logs; returns the model index
const tf_eye_model::ModelResult *Lookup( int modelIndex );  // nullptr = not precached through PrecachePlayerModel
void ApplyToPlayer( CBasePlayer *pl, const char *why, bool setViewOfs );       // by pl->pev->modelindex
void ApplyForModelIndex( CBasePlayer *pl, int modelIndex, const char *why, bool setViewOfs );  // the body of ApplyToPlayer (the test uses a bad index)
#ifdef TF_DEV_TESTS
int ComputeCount( const char *path );                       // Evaluate calls for this path on this map
int EntryCount( void );
void DevFrame( CBasePlayer *pl );                           // tf_dev_eye_marker / tf_dev_eye_log, from CBasePlayer::PostThink
#endif
}
```

Model data: `model_t *mod = (model_t *)MODEL_HANDLE( index )`; `mod && mod->type == mod_studio && mod->cache.data` -> `studiohdr_t *` with size
`hdr->length`; else `LOAD_FILE( path, &len )` ... `FREE_FILE`; else every state Missing (`no-data`). The eye offset is `kEyeOffset`, or in the test build the
parsed `tf_dev_eye_ofs` when it holds three numbers.

### 4.4 `game_shared/playermove.cpp` (changed)

- `#include "tf_eye_height.h"`. The local `VEC_VIEW` / `VEC_DUCK_VIEW` defines are replaced by `tf_eye` (`PM_DEAD_VIEWHEIGHT` stays).
- `static const tf_eye::Heights &PM_TF_Heights( void )`: per `player_index` (array of 64, bounds-checked; out of range -> parse every time) cache of the raw
  `PM_Info_ValueForKey( pmove->physinfo, tf_eye::kPhysKey )` text and its `Parse` result (`Stock()` on failure); on the client side (`!pmove->server`) logs
  `TFEYE client` when the text changes.
- `static tf_eye::MoveInput PM_TF_MoveInput( void )` from `pmove->dead`, `movetype`, `bInDuck`, `flags & FL_DUCKING`, `PM_InWater()`, `onground`.
- `static void PM_TF_EyeHeight( void )`: `PickState` -> `Approach( view_ofs[2], H[state], cmd.msec )` -> clamp to `player_maxs[usehull][2]`. Called in
  `PM_PlayerMove` right after `PM_Duck();`.
- `PM_Duck`: the blend uses `tf_eye::DuckBlend( H, NonDuckState( in ), duckFraction )`; the finish sets `H[kDuck]` (on the ground and, Q-Y1 A, in the air).
- `PM_UnDuck`: the line `pmove->view_ofs[2] = VEC_VIEW;` is removed (D7).

### 4.5 Server call sites (changed)

- `server/client.cpp` `ClientPrecache`: `tf_eye_server::ResetForMap()` first; the three player-model `PRECACHE_MODEL` calls become
  `tf_eye_server::PrecachePlayerModel(...)` (the `pfnGetFileSize` checks and `TFPLAYERMODEL` lines stay).
- `server/player.cpp` `Spawn`: `pev->view_ofs = VEC_VIEW;` -> `tf_eye_server::ApplyToPlayer( this, "spawn", true );` (it stays after `SET_MODEL` and
  `UTIL_SetSize`). `Restore`: `tf_eye_server::ApplyToPlayer( this, "restore", false );` next to the other `pfnSetPhysicsKeyValue` calls. `PostThink`:
  `#ifdef TF_DEV_TESTS tf_eye_server::DevFrame( this );`.
- `game_dir/delta.lst`: `DEFINE_DELTA( view_ofs[2], DT_SIGNED | DT_FLOAT, 16, 64.0 ),  // P15z: 1/64 so the eye approach travels exactly`.

### 4.6 Test-build tools (changed)

- `server/game.cpp`: `tf_dev_eye_ofs` (string, default ""), `tf_dev_eye_marker`, `tf_dev_eye_log`, `tf_test_eye` (5.2).
- `server/bot/tf_bot_manager.cpp` `Cmd_DevCam_f`: `eyeUp - 28.0f` -> `eyeUp - host->v.view_ofs.z` (both lines; the host camera keeps meaning "eyeUp above the bot's origin").
- `server/server_weapon_layer_impl.cpp`, `client/client_weapon_layer_impl.cpp` `GetGunPosition`: the level-2 `TFEYE gun` log.
- `client/weapon_predicting_context.cpp` `HUD_PostRunCmd` path: the level-1 `TFEYE view side=client` log (on change, when functions run).

## 5. Tests to define

All self-tests and tools are compiled only in the test build (`TF_DEV_TESTS`). Every branch of `tf_eye` and every failure path of `tf_eye_model::Evaluate` is covered.

### 5.1 Client self-test `client/tf_eye_height_selftest.cpp`, command `tf_eye_selftest` (registered in `hud_spread_debug.cpp` like `TF_ViewTilt_RegisterSelfTest`)

- `TestEyeConstants`: `Stock()` == {28, 12, 28, 28}; hull tops / bottoms 36 / -36 / 18 / -18; `kApproachPerMsec * 16 == 1`; `kDuckOriginShift == 18`; `StateName` of 0..3 and of 9 (`"?"`).
- `TestEyeQuantize`: 21.9 -> 22; 21.87 -> 21.75; 21.875 -> 22; -7.9 -> -8; 22.25 -> 22.25; NaN stays NaN.
- `TestEyeHullRule`: (stand, 21.83, computed) -> 21.75 Eye; (stand, 36) -> 36 Eye; (stand, 36.2) -> 28 Hull; (duck, 26.5) -> 12 Hull; (duck, 18) -> 18 Eye;
  (stand, -36) -> 28 Below; (jump, NaN) -> 28 Missing; (swim, 20, computed false) -> 28 Missing; (duck, -18.5) -> 12 Below.
- `TestEyeFormatParse`: `Format({21.75, 12, 21.5, 23})` == `"21.75,12,21.5,23"`; `Parse` of it gives the same four floats exactly; `Format( Stock())` ==
  `"28,12,28,28"`; a 4-byte buffer -> 0. `Parse` fails (and leaves `*out` untouched) for nullptr, `""`, `"abc"`, `"1,2,3"`, `"1,2,3,4,5"`, `"21,12,21,nan"`,
  `"40,12,28,28"` (above 36), `"21,19,28,28"` (crouched above 18), `"21,-18,28,28"` (at the bottom). The formatted text has no `\` or `"`.
- `TestEyePickState` (a table, every branch): dead -> false; noMove -> false; inDuckBlend -> false; ducking on ground / in air / on ladder / in water -> duck;
  ladder -> stand; ladder in water -> stand; noclip in the air -> stand; in water on the ground (wading) -> swim; in water in the air -> swim; in the air -> jump;
  on the ground -> stand. `NonDuckState`: ducking on ground -> stand, ducking in water -> swim, ducking in the air -> jump.
- `TestEyeApproach`: (12, 21.75, 16) -> 13; (12, 21.75, 1000) -> 21.75; (21.75, 12, 8) -> 21.25; equal -> unchanged; msec 0 and -5 -> unchanged; from 12 in
  1-msec steps reaches exactly 21.75 after 156 steps and every intermediate value times 16 is an integer (the exactness D8 relies on).
- `TestEyeDuckBlend`: f 0 -> `h[start]`; f 1 -> `h[duck] - 18`; with `Stock()` and stand, f 0.5 -> 11 (the stock formula); with water start -> uses `h[swim]`.
- `TestEyeSurfaceNoFlicker` (Q5): from the swim height, 200 commands of 10 msec with `inWater` toggling every command and `onGround` false: every command moves
  `view_ofs` by at most 10/16, and it stays between `min( swim, jump )` and `max( swim, jump )`.
- `TestEyeModelInstalled` (terror and sas, each SKIP when not installed; the file read with `gEngfuncs.COM_LoadFile` as `tf_player_anim_selftest` does):
  `Evaluate` true; `FindBone( "Bip01 Head" ) >= 0`; stand computed, verdict Eye, height in [15, 30]; duck verdict Hull, height 12 (AC3, the expectation with
  today's models); jump and swim computed with finite raw z; the labels used are `ref_aim_ak47` + `idle1`, `crouch_aim_ak47` + `crouch_idle`, `jump`,
  `treadwater`; a second `Evaluate` gives bit-identical `ModelResult` heights and key. The heights and raw values are printed (the developer's first look).
- `TestEyeModelFallbacks` (AC17, on a copy of terror.mdl's buffer, SKIP when not installed): `Bip01 Head` renamed -> every state Missing `no-head`, key
  `28,12,28,28`; `jump` renamed -> only jump Missing (`no-seq:jump`); `treadwater` and `swim` renamed -> only swim Missing; every `ref_aim_*` sequence's
  `numblends` set to 3 -> stand and jump Missing (`blends:3`), duck and swim unchanged; `seqgroup` of `jump` set to 1 -> jump Missing (`seqgroup`); the id
  changed to `XXXX` and a buffer cut to 100 bytes -> `Evaluate` false, every state `bad-header`, no read outside the buffer.
- `TestEyeParity` (AC9 / AC15): when in game and the local player's model is terror or sas, `Evaluate` of that file on the client with `kEyeOffset` gives
  a key equal to `gEngfuncs.PhysInfo_ValueForKey( "tfeye" )`, and the client's current `view_ofs` (`gEngfuncs.GetLocalPlayer` state / predicted clientdata)
  is one of the four heights when the player is steady. SKIP when not in game or when the server's `tf_dev_eye_ofs` is set (the test prints which).
- `TestEyeDelta`: in the `delta.lst` the engine loads (`fs::LoadFileToBuffer`, `tf_net_models::FindField`), `clientdata_t.view_ofs[2]` is signed float,
  16 bits, multiplier 64; SKIP when unreadable (as `TestRateOfFireDelta`).

### 5.2 Server self-test `tf_test_eye <client#> [team | report]` (`server/game.cpp`, test build only)

Every line is `TFEYETEST <single-player|multiplayer>: ok|FAIL <what>`, ending in `PASS` / `FAIL`.

- **(no stage):**
  - the store has terror and sas (when installed) and `models/player.mdl`; `ComputeCount` of each is 1 (AC1);
  - `PrecachePlayerModel( terror )` again returns the same index, `ComputeCount` stays 1 (`TFEYE cached`);
  - the client's physinfo `tfeye` equals the store's key for `pev->modelindex` (lookup on set);
  - standing still on the ground and not ducked: `pev->view_ofs.z` equals the stand height (else a `skip` line);
  - AC18: `ApplyForModelIndex( pl, -1, "test", false )` -> the key becomes `28,12,28,28`, a `TFEYE stock` line, `ComputeCount` unchanged; then
    `ApplyToPlayer( pl, "test", false )` restores the model's key;
  - AC13: `VEC_VIEW.z == 28`, `VEC_DUCK_VIEW.z == 12`, `tf_eye::kStockStand == VEC_VIEW.z`, `kStockDuck == VEC_DUCK_VIEW.z`, and every live NPC player
    (`CBaseNpcPlayer`) has `view_ofs.z` 28 or 12 (a `skip` line when there is none);
  - the rules class is reported.
- **`team`** (MP team modes; `skip` in SP or a non-team mode): moves the client to the other team with the `jointeam` body (P15o) and respawns it; checks the
  model changed (terror <-> sas), the key equals the new model's store entry, and every `ComputeCount` is unchanged (AC8).
- **`report`:** prints every store entry (path, index, the four heights, verdicts, key) and each client's key and `view_ofs.z`.

### 5.3 Map generator test (hl): `scripts/maps/tests/test_gen_eyetest_map.py`

As `test_gen_lighttest_map.py`: generation succeeds and `--check` matches the committed `.map`; the map has one `func_water` with `skin -3`, one
`func_ladder`, at least 4 `info_player_start` and 4 `info_player_deathmatch`, the deep part at least 128 deep, the vent 36 high; every texture name passes
`check_texture_name`.

### 5.4 Existing tests that must change

**None.** The occlusion self-tests (`tf_occlusion_selftest.cpp:105, 205`) pass their own head heights (28) to pure functions and do not read a player's eye;
no server `tf_test_*` checks `view_ofs`; the gait header move only changes an include path (`client/tf_npc_selftest.cpp`), not a test. If the developer finds a
test that assumed the live eye at 28, they stop and ask; this design is not BLOCKED on it.

### 5.5 Evidence runs (test build, `TF_EXPECT_KIND=test`, agent worktree dist, `scripts\run.bat` 1600x900, no mouse capture; never the user's `dist\x64`)

1. **SP** `scripts\run.bat x64 +developer 2 +map tf_eyetest`:
   - the `TFEYE model=` lines for player.mdl, terror and sas, and `TFEYE fallback ... state=duck reason=hull` (AC1, AC3); `tf_test_eye 1` -> PASS;
     `tf_eye_selftest` -> 0 failed;
   - `tf_dev_eye_marker 1`, `thirdperson`, `tf_dev_cam_yaw 90` (side) and `45`: screenshots standing, crouched, mid-jump (`sv_cheats 1; host_timescale 0.2`),
     falling off the ledge, wading, treading water in the deep end, on the ladder; the green cross at the eyes, the red one at the old height (AC2-AC6, AC16);
   - first-person screenshots standing and crouched before / after (the v_ model moves with the camera, AC14);
   - `tf_dev_eye_log 2` on server and client: stand -> crouch -> stand, ground -> jump -> land, walk into the pool and out, climb the ladder: the `TFEYE view`
     z values of both sides end equal in every state, change in steps of at most msec/16 (no jump, AC7), and the `TFEYE gun` offsets of a shot are equal
     on both sides (AC9); under water the drowning / underwater view starts only when the water is above the new eye (AC5);
   - die: the view drops to -8 as today (AC12).
2. **MP** listen server `+maxplayers 4 +tf_mode tdm +map tf_eyetest` and a second client:
   - host Rebel (terror), client 2 Special Force (sas): screenshots of each from the other (standing, crouched, jumping, in water) with markers (AC2, AC16);
   - `tf_test_eye 1` and `tf_test_eye 2` -> PASS on `multiplayer`; `tf_test_eye 2 team` -> PASS (AC8);
   - client 2's `TFEYE client key=... src=physinfo` appears before its first `TFEYE view` line (AC19);
   - add a bot: `TFEYE set p=<bot> ...` and the marker at the bot's eyes; the bot shoots normally (AC11);
   - client 2's `tf_eye_selftest` (`TestEyeParity` not skipped) -> 0 failed.
3. **Fallback (optional, worktree dist only):** rename terror.mdl in the worktree dist; the server falls back to `models/player.mdl` and logs its `TFEYE`
   lines (stock where not computable); restore the file.
4. **NPC** (SP, `fy_dust_c11` with a Black Ops spawned): `tf_test_eye 1` reports the NPC player's `view_ofs.z` 28 / 12 (AC13).
5. **Real build smoke** (`scripts\build-game.bat x64`) SP and MP: the `TFEYE model=` / `TFEYE set` lines appear; `tf_test_eye`, `tf_eye_selftest` and the
   `tf_dev_eye_*` cvars do not exist; no `Host_Error`.
6. Every client self-test suite keeps its counts with 0 failed, plus `tf_eye_selftest`.

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/tf_eye_height.h`, `.cpp` | **new**, 4.1 |
| `game_shared/tf_eye_model.h`, `.cpp` | **new**, 4.2 |
| `game_shared/tf_gait_mask.h` | **moved** from `client/render/tf_gait_mask.h` (`git mv`, unchanged content) so the server can use it; `client/tf_npc_selftest.cpp` includes `"tf_gait_mask.h"` instead of `"render/tf_gait_mask.h"` (the other two includers already resolve through the `game_shared` include path) |
| `game_shared/playermove.cpp` | 4.4 |
| `server/tf_eye_server.h`, `.cpp` | **new**, 4.3 |
| `server/client.cpp` | `ClientPrecache` (4.5) |
| `server/player.cpp` | `Spawn`, `Restore`, `PostThink` (4.5) |
| `server/game.cpp` | test-build cvars and `tf_test_eye` (4.6, 5.2) |
| `server/bot/tf_bot_manager.cpp` | `tf_dev_bot_cam` uses the host's view height (4.6) |
| `server/server_weapon_layer_impl.cpp`, `client/client_weapon_layer_impl.cpp`, `client/weapon_predicting_context.cpp` | test-build logs (D12) |
| `client/tf_eye_height_selftest.cpp` | **new**, 5.1; registered in `client/hud_spread_debug.cpp` |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `game_shared/tf_eye_height.cpp`, `game_shared/tf_eye_model.cpp` to both shared lists; `tf_eye_server.cpp` to the server list; `tf_eye_height_selftest.cpp` to the client list |
| `game_dir/delta.lst` | `clientdata_t.view_ofs[2]` 16 bits x64 |
| `TACTICAL_FORCE.md` | new section "Eye height (P15z)": the four states, the pose per state, the eye offset, the hull rule, the physinfo key `tfeye`, the approach speed, duck / unduck, the logs, the test-build cvars and commands, "a new player model needs no numbers: precache it through `tf_eye_server::PrecachePlayerModel`" |

hl:

| File | Change |
|---|---|
| `scripts/maps/gen_eyetest_map.py` | **new**, D14 |
| `scripts/maps/tests/test_gen_eyetest_map.py` | **new**, 5.3 |
| `content/tactical-force-src/maps/tf_eyetest.map` | **new**, generated |
| `content/tactical-force-src/texgen/tf_dev.json` | a flat blue `tf_dev_water` recipe |
| `plans/2026-11-30_2026-12-04/p15z-eye-height-camera/{implementation-plan.md, evidence/}` | developer |
| `game/primext` | gitlink bump |

No FGD, back-weapon, ground-row or `import-dev-assets.bat` change (no new weapon or model). No `CLAUDE.md` / agent wiring change is proposed.

## 7. Database, API, environment variables

- **Database changes:** none (no database).
- **API changes:** none. Network: the physinfo key `tfeye` (D8) and the `view_ofs[2]` delta width; client and server must be the same build (a delta
  change, as in P13n / P15x).
- **Environment variables:** none. `tf_dev_eye_ofs`, `tf_dev_eye_marker` and `tf_dev_eye_log` are test-build console variables.

## 8. Risks and notes

- **Prediction equality** rests on three things this design pins: both sides parse the same physinfo text (D8), every step is an exact 1/16 multiple of an
  exact 0.25 multiple (D6), and the snapshot carries `view_ofs` at 1/64 (D8). The duck blend's spline values are not exact (as today); they end on an
  exact value when the hull switches.
- **The eye offset is a judgement**, tuned on screenshots (D4). The design gives a starting value from the measured nose tip; the human may ask to move it.
- **Ducked PVS origin** keeps stock HL's extra -18 (`client.cpp:1273`); unchanged because crouched keeps the stock height. A later task can revisit it.
- **Fog volumes** count as water for the model's swim animation but not for `PM_InWater`; a player in a fog volume keeps the standing / jumping height. No
  shipped map has fog volumes.

## 9. Done when

- The test and real x64 builds are clean.
- `tf_eye_selftest` reports 0 failed, and every other self-test suite keeps its count with 0 failed (no existing test changed).
- `tf_test_eye` passes in SP and MP (and `team` in MP); the map generator test passes.
- The evidence in 5.5 is saved under `evidence/` and the human accepts the screenshots (terror and sas; standing, crouched, jumping, in water; SP and MP).
- `TACTICAL_FORCE.md` is updated.
- The fork PR is merged and tagged, and the hl PR bumps the gitlink and adds the test map.
- The conventions are met: SP / MP parity, test-only code under `TF_DEV_TESTS`, `TF...` logs in both builds, the engine untouched.
