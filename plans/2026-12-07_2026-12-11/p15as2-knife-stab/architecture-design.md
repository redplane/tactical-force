# P15as.2: the knife stab (hold to wind up, release to thrust up to 80, release early to cancel), SP and MP: architecture design

- **Task:** P15as.2 (`plans/2026-12-07_2026-12-11/p15as2-knife-stab/`). Feature: F15as.2 (P15as melee weapons).
  Goal: `../p15as-melee-knife/goal.md` (approved 2026-12-09; Q1-Q5, Q7 answered).
- **Depends on:** P15as.1 (`CPlayerBaseMelee`, `tf_melee`, `tf_player_melee`, the melee animation set). Independent of P15as.3; may run in parallel
  with it (different files except `TACTICAL_FORCE.md`; whichever merges second rebases).
- **Branches:** fork `tf/p15as2-knife-stab` from the latest `tf-base-N` (the tag P15as.1 created, or later); hl `features/p15as2-knife-stab`.
  No engine change, no mainui change.
- **Status: READY** (after P15as.1). No existing test changes except the one `Step` case P15as.1 wrote for "attack2 alone -> None" (it is this
  task's own placeholder, replaced here) and one additive line in `tf_view_tilt_selftest` (section 6.2).
- **Author:** architect agent, 2026-12-09. No production code.

## 0. Decisions and open points

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | A refused switch during `stab_start`, its reverse or `stab_release` | **Queued, carried out when that animation ends** (the same rule as the slash, P15as.1 D2). During the wind-up with the button held, the wind-up ends in the hold, where the queued switch is due: the knife holsters and the stab is cancelled with no damage, exactly the hold rule. | architect (left to the architect) |
| D2 | How the reverse is shown | The client sets the view model's frame itself during `Reverse` (frame = time left x the sequence fps, frame rate 0), from the predicted knife state; the engine is not touched and the model keeps its 6 sequences (no `stab_cancel` sequence). | architect |
| D3 | "Progress" and close targets | The blade's reach grows during the thrust from `stabMinReach` to `stabReach`; a target is hit when the growing reach first touches it, so a close target is touched early (less progress) and a target at full reach gets 100 %. Section 3.3. | architect (implements Q4's model) |
| D4 | Thrust frames | Measured from `v_knife_anims\stab_release.smd` (blade bone `Bone25`, 2026-12-09): frames 0-2 are the hold pose, the thrust runs **frames 2 -> 4** (full extension at **4**), the blade stays out until **13**, then returns. Hit window = frames 2-13 (0.057-0.371 s at 35 fps). The developer confirms on the compiled model by eye; the frames are header constants. | architect |
| D5 | Held secondary attack while drawing | The wind-up starts once the draw has ended (consistent with the held slash: `ItemPostFrame` does not run during the draw). | architect (left to the architect by the description) |
| **O4 (open, low)** | **`stabMinReach`, the blade's reach at the start of the thrust** | **16 u (0.4 m)**: a target closer than that is touched on the first thrust frame and takes the minimum progress (50 % = 40). A target at 32 u takes 60, at 48 u 80. One constant `KNIFE_STAB_MIN_REACH`. | human (default taken, tunable) |
| O3 (from P15as.1) | Camera tilt during the stab | `stab_start` and `stab_release` tilt the view (goal: "the knife will tilt the view during draw, stab and holster"): `IsTiltSequenceLabel` gains the `stab` prefix; the reverse tilts too (it is `stab_start`). | default taken |

## 1. Goal

Holding secondary attack winds the stab up (`stab_start`), the knife then waits in the hold pose for as long as the button is held, releasing thrusts
(`stab_release`) for up to 80 damage scaled by how far the thrust had got when the blade reached the target, and releasing before the wind-up has finished
plays the wind-up backwards and cancels it; every melee weapon inherits it from `CPlayerBaseMelee`; SP and MP alike.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none. **Environment variables:** none new (evidence runs set `TF_LOADOUT_DIR`).

## 3. Design

### 3.1 The stab state machine (`tf_melee::Step`, completed)

States declared in P15as.1: `Idle, Windup, Hold, Reverse, Thrust`. Inputs per command: `attack`, `attack2`, `attack2Latched`, `cycleReady`,
`switchDeferred`, `phaseLeft` (time left in the stage). Rows in priority order:

| State | Condition | Action -> next state | Notes |
|---|---|---|---|
| Idle | `switchDeferred` | None | no new attack while a switch waits (P15as.1 D2) |
| Idle | `attack2 && !attack2Latched && cycleReady` | **StartWindup** -> Windup | attack2 first (as `ItemPostFrame` checks it first); a slash and a stab share the cycle |
| Idle | `!attack2` | latch cleared | the release re-arms the stab |
| Idle | `attack && cycleReady` | Slash (P15as.1) | |
| Windup | `attack2 && phaseLeft > 0` | None | primary attack ignored (no slash mid-stab) |
| Windup | `attack2 && phaseLeft <= 0` | **EnterHold** -> Hold | the model's last frames are the hold pose; nothing is sent (the non-looping sequence stays on its last frame) |
| Windup | `!attack2 && phaseLeft <= 0` | **StartThrust** -> Thrust | Q1 (c): a release on the last frame is a full wind-up |
| Windup | `!attack2 && phaseLeft > 0` | **StartReverse** -> Reverse, latch set | the reverse lasts as long as the wind-up had played: `reverseLen = windupLen - phaseLeft` |
| Hold | `attack2` | None | waits indefinitely (Q2 (A)); no slowdown; primary ignored |
| Hold | `!attack2` | **StartThrust** -> Thrust | |
| Reverse | `phaseLeft <= 0` | **BackToIdle** -> Idle | attack and attack2 ignored until then; the latch stays until attack2 is released (a press during the reverse never starts a stab) |
| Thrust | `phaseLeft <= 0` | **BackToIdle** -> Idle, cycle ready | |

"`phaseLeft <= 0`" uses the codebase's "due" convention (`tf_reload_gate::Due`, a countdown floored at -0.001). Pure helpers added to `tf_melee`:

```cpp
float ReverseLength( float windupLen, float phaseLeftAtRelease );	// clamp( windupLen - phaseLeft, 0, windupLen )
float ReverseFrame( float phaseLeft, float fps, int numFrames );	// clamp( phaseLeft * fps, 0, numFrames - 1 ): the frame of stab_start to show
float FrameTime( int frame, float fps );				// frame / fps; fps <= 0 -> 0
bool InThrustWindow( const Def &d, float elapsed, float fps );		// FrameTime( thrustStart ) <= elapsed <= FrameTime( thrustEnd )
float StabReachAt( const Def &d, float elapsed, float fps );		// stabMinReach before the thrust, linear to stabReach at full extension, stabReach after
float StabProgressAt( const Def &d, float elapsed, float fps );	// stabMinProgress (0.5) at the thrust start, linear to 1 at full extension, 1 after
float BladeTimeFor( const Def &d, float dist, float fps );		// the elapsed time at which StabReachAt reaches dist (<= stabMinReach: the thrust start)
int StabDamage( const Def &d, float dist, float progress );		// dist > stabReach (or NaN) -> 0; else max( 1, round( stabMaxDamage * clamp( progress, 0, 1 )))
```

### 3.2 `CPlayerBaseMelee` (stab part)

- `ItemPostFrameBegin` runs `Step` and performs the action:
  - **StartWindup:** send `stab_start`, `m_flPhaseLeft = MeleeAnimLength( StabStart )` (0.4 s), log `TFMELEE stab windup`.
  - **EnterHold:** `m_flPhaseLeft = 0`, log `TFMELEE stab hold`.
  - **StartReverse:** `m_flReverseLen = ReverseLength(...)`, `m_flPhaseLeft = m_flReverseLen`, nothing sent (the client draws the reverse, 3.4),
    log `TFMELEE stab cancel reverse=<s> frame=<f>`.
  - **StartThrust:** send `stab_release`, `m_flPhaseLeft = MeleeAnimLength( StabRelease )` (1.143 s); server: `pl->SetAnimation( PLAYER_ATTACK1 )`,
    the hit probe is armed (`m_fStabResolved = false`, `m_flStabPrevElapsed = 0`), log `TFMELEE stab thrust`.
  - **BackToIdle:** send `idle`, `m_flNextPrimaryAttack = m_flNextSecondaryAttack = timebase` (ready), log `TFMELEE stab end why=thrust|cancel`.
- **Hit probe (server only, `#ifndef CLIENT_DLL`, every command while `Thrust` and not resolved):** `elapsed = stabReleaseLen - m_flPhaseLeft`;
  outside `InThrustWindow` -> nothing (a window passed with no hit resolves the stab as a miss, no hit sound). Inside: `tf_player_melee::Stab( pl,
  *Def(), elapsed, m_flStabPrevElapsed, fps )` (3.3) and `m_flStabPrevElapsed = elapsed`. One target per stab: the first hit resolves it.
- **Holster (switch from the hold, a strip, death):** `Holster()` (P15as.1) resets to Idle with no damage and sets the latch (secondary must be
  released before the next stab), log `TFMELEE stab cancel why=holster` when a stab stage was running. `OnMeleeHolsterStart` does the same when the
  deferred switch starts the holster from the hold.
- `BusyAnimLeft` (P15as.1 `tf_melee::BusyLeft`): Windup / Reverse / Thrust -> `m_flPhaseLeft`; Hold -> 0. So a switch is **allowed in idle and in the
  hold**, queued during `stab_start`, the reverse and `stab_release` (D1). G does nothing in any stage (not droppable).
- Network (P15as.1 4.5): the state, the latch and the deferred bit in `iuser3`, `m_flPhaseLeft` in `fuser2`. `m_flReverseLen` is not needed on the
  client (the frame is `phaseLeft x fps`); `m_fStabResolved` / `m_flStabPrevElapsed` are server-only (not networked, not saved: a stab never survives a
  save / load, `Holster` / `Deploy` reset it).

### 3.3 The stab hit and damage (`tf_player_melee::Stab`, server)

```cpp
// a probe of one command of the thrust; returns true when the stab is resolved (hit something, or the window is over)
bool Stab( CBasePlayer *pl, const tf_melee::Def &d, float elapsed, float prevElapsed, float fps );
```

1. `reach = StabReachAt( d, elapsed, fps )`; `TraceMelee( pl, reach, hit )` (P15as.1: the line, then the hull fallback and `FindHullIntersection`).
2. No hit: return false (try the next command).
3. A hit at distance `dist` (gun position to the hit point): the blade reached `dist` at `tBlade = BladeTimeFor( d, dist, fps )`. If the target was
   already there when the blade passed (`tBlade >= prevElapsed`), the progress is `StabProgressAt( tBlade )` (frame-rate independent: a still target
   at distance `dist` always gets the same damage); if it moved into the blade later, the progress is `StabProgressAt( elapsed )` (100 % once fully
   extended). So `progress = StabProgressAt( max( tBlade, prevElapsed ))`.
4. `damage = StabDamage( d, dist, progress )` (distance factor 1 within 48 u, 0 beyond; whole points, at least 1); `ApplyMeleeDamage` (P15as.1:
   `TakeDamage( DMG_SLASH | DMG_NEVERGIB )`, armour and friendly fire as bullets, no hit-group or backstab multiplier) with the flesh / stab sound and
   blood; a wall: the wall sound and a decal, no damage; resolved.
5. Log (both builds): `TFMELEE stab p=<idx> w=<code> result=<flesh|wall|miss> target=<idx|0> dist=<u> reach=<u> elapsed=<s> progress=<0..1>
   dmg=<n> hp=<before>-><after>`.

Worked values (16 u min reach, 48 u reach, 50 % min progress): `dist` 10 -> 40; 16 -> 40; 32 -> 60; 48 -> 80; 49 -> 0 (out of reach). A target that
steps into the extended blade at frame 8 at 30 u -> 80.

### 3.4 Drawing the reverse (client)

- `CBaseWeaponContext` gains `virtual bool ViewFrameOverride( float &seqFrame ) { return false; }`. `CPlayerBaseMelee` returns true in `Reverse`
  with `seqFrame = tf_melee::ReverseFrame( m_flPhaseLeft, fps, numFrames )` (fps and frame count of `stab_start` read from the view-model header,
  `tf_shoot_anim::SequenceFps`; no header -> false, the wind-up pose simply stays until idle).
- New `client/tf_view_frame.{h,cpp}`: `void TF_ApplyViewFrameOverride( cl_entity_t *view )`, called from `V_CalcRefdef` (`client/r_view.cpp`) after the
  engine's `V_SetupViewModel` (which resets `curstate.frame` to 0 every frame). It asks the predicted current weapon (a small accessor next to
  `g_pWeaponPredicting` in `client/cdll_int.cpp`: `CBaseWeaponContext *TF_PredictedActiveWeapon()`), and when it overrides: `curstate.frame =
  seqFrame * 256 / numFrames`, `curstate.framerate = 0` (the renderer's `StudioEstimateFrame` then shows exactly that frame). When the override ends it
  sets `framerate = 1` once (the `idle` sent at the end also does). The camera bone (P15r) follows the drawn pose, so the view tilts back as the knife
  returns.
- `client/tf_view_tilt.h`: `IsTiltSequenceLabel` gains the `stab` prefix (`stab_start`, `stab_release`).

### 3.5 Bots

Bots never stab: P15as.4 never presses IN_ATTACK2 with a melee weapon. Nothing in this task depends on the owner.

## 4. Files to create / change

Fork: `game_shared/weapons/tf_melee.{h,cpp}` (stab rows, helpers), `game_shared/weapons/tf_melee_weapon.{h,cpp}` (stab actions, probe, reverse
override), `game_shared/weapons/knife.h` (stab constants below), `game_shared/weapon_context.h` (`ViewFrameOverride`), `server/tf_player_melee.{h,cpp}`
(`Stab`), `client/tf_view_frame.{h,cpp}` (new; `client/CMakeLists.txt`), `client/r_view.cpp`, `client/cdll_int.cpp` (accessor), `client/tf_view_tilt.h`,
`client/tf_melee_selftest.cpp`, `client/tf_view_tilt_selftest.cpp`, `server/tf_melee_test.cpp`, `TACTICAL_FORCE.md`.
hl: plan, evidence; no content change (the sounds and the model came with P15as.1).

`knife.h` additions:

```cpp
#define KNIFE_STAB_MAX_DAMAGE		80.0f	// [human] goal
#define KNIFE_STAB_REACH		48.0f	// u = 1.2 m [human] Q5
#define KNIFE_STAB_MIN_REACH		16.0f	// u, O4: the blade's reach at the start of the thrust
#define KNIFE_STAB_MIN_PROGRESS		0.5f	// [human] Q4: 50 % at the start of the thrust
#define KNIFE_THRUST_START_FRAME	2	// stab_release.smd: frames 0-2 are the hold pose
#define KNIFE_FULL_EXTENSION_FRAME	4	// full extension (100 %)
#define KNIFE_THRUST_END_FRAME		13	// the blade starts to come back after this frame: the end of the hit window
#define KNIFE_STAB_RELEASE_FPS		35.0f	// fallback when the model cannot be read
```

## 5. Contract

Sections 3.1 (`tf_melee` helpers and `Step` rows), 3.2 (`CPlayerBaseMelee` members `m_flReverseLen`, `m_fStabResolved`, `m_flStabPrevElapsed`;
`OnMeleeHolsterStart`), 3.3 (`tf_player_melee::Stab`), 3.4 (`CBaseWeaponContext::ViewFrameOverride`, `TF_ApplyViewFrameOverride`,
`TF_PredictedActiveWeapon`).

## 6. Tests to define

### 6.1 New (test build only)

**`client/tf_melee_selftest.cpp`:**
- `TestMeleeStepStab`: every row of 3.1 (each state x attack / attack2 / latch / cycle / deferred / phaseLeft above and at 0), including: attack during
  Windup / Hold / Reverse / Thrust -> None; attack2 pressed during Reverse -> None and the latch stays; after the reverse, attack2 still held -> no new
  wind-up until released and pressed again; a release at `phaseLeft == 0` and at `-0.001` -> StartThrust; at `+0.001` -> StartReverse.
- `TestStabFormula`: `StabReachAt` / `StabProgressAt` before, at and after the thrust frames; `BladeTimeFor` for 0, 16, 32, 48, 60 u; `StabDamage`
  for 10 / 16 / 32 / 48 u (40 / 40 / 60 / 80), 48.01 u and NaN (0), progress 0.0001 with a tiny Def (minimum 1), rounding (60.5 -> 61);
  `InThrustWindow` edges; `ReverseLength` (0.2 of 0.4 -> 0.2, negative phase -> full, phase > len -> 0); `ReverseFrame` clamps to `[0, n-1]`;
  `FrameTime` with fps 0 -> 0.
- `TestKnifeStabContext` (client layer, fallback lengths): attack2 held -> `stab_start` sent, busy > 0; held past 0.4 s -> Hold, busy 0; released ->
  `stab_release`; thrust ends -> idle and the cycle is ready; release at 0.2 s -> Reverse for 0.2 s, `ViewFrameOverride` gives frame 7 at the start and
  decreasing to 0, then idle; attack during each stage ignored (no slash sequence sent); `Holster` from the hold -> Idle, latch set; net round trip
  in every stage.

**`client/tf_view_tilt_selftest.cpp`:** `IsTiltSequenceLabel( "stab_start" )`, `( "stab_release" )`, `( "Stab_Start" )` true; `( "slash" )` false (O3).

**`server/tf_melee_test.cpp`, new stages of `tf_test_melee`:**
- `stab <hold_s> [target_dist_u]`: forces IN_ATTACK2 for `hold_s`, then releases; reports the stages logged, damage, progress, target health.
  Runs: hold 0.6 with targets at 48 (80), 32 (60), 12 (40), 52 (0, a miss); hold 0.2 (cancel: reverse 0.2 s, no damage, no hit sound); hold exactly the
  wind-up length (a thrust).
- `stabswitch`: hold 0.6, `SelectItem( gun )` during the hold -> the switch happens, no damage; hold 0.2 and request the gun during the wind-up ->
  `defer`, the reverse or the hold, then the switch; request during the thrust -> `defer`, the switch after `stab_release`.
- `stabslash`: during every stage force IN_ATTACK: no slash is logged.
- `stabedge`: strip the player in each stage (no damage after the strip, the next knife in Idle); kill him mid-thrust (no damage); move the target into
  the extended blade (100 %); G in each stage (nothing dropped).

### 6.2 Existing tests that change

| Test | Change | Why |
|---|---|---|
| `TestMeleeStepSlash` (P15as.1, this feature's own test) | the "attack2 alone -> None" case becomes "attack2 alone -> StartWindup" | P15as.1 left a placeholder for this task |
| `tf_view_tilt_selftest` | additive: the `stab` names tilt; the existing negatives (idle, shoot) unchanged | the goal's tilt list |

Not BLOCKED: both are this feature's own expectations.

### 6.3 Evidence (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

SP (`fy_dust_c11`, an NPC target) and MP (listen server, a bot target as a player): every stage of 6.1 with `TFMELEE` / `TFMELEETEST` lines; a
first-person screenshot series of a cancel at a mid wind-up frame (the reverse) and of a full stab; the third-person thrust gesture. Real-build smoke
run: a full stab and a cancel, the `TFMELEE stab` lines, no `Host_Error`.

## 7. Done when

Fork PR merged and tagged, hl gitlink bumped; both builds compile; the self-tests pass; the SP and MP evidence covers a stab on a player (MP) and on an
NPC (SP and MP), a close target (less than 80), a target at full extension (80), one just out of reach (0), a cancel mid wind-up, a release on the last
wind-up frame, a holster from the hold and a refused (queued) switch during the thrust; the real-build smoke run is clean; `TACTICAL_FORCE.md` updated.
