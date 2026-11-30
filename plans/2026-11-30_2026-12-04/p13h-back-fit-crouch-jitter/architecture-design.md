# P13h — Back weapon snug in every pose, crouch-to-stand jitter, listen-server reload re-check: architecture design

- **Task:** P13h (`plans/2026-11-30_2026-12-04/p13h-back-fit-crouch-jitter/`). Given directly by the human on 2026-11-30 (relayed by the
  coordinator): "Do it" (the P13g follow-up) and a new bug, verbatim: "when I couch then stand, the animation is jitterred, it just like
  user is lying down then stand." No product-owner pass. `description.txt` is a DRAFT.
- **Depends on:** P13g as merged (fork `tf-base-57` and `tf-base-58`, hl #70 and #71, hl main `9481af6`), P13e, P12z. Lands as
  `tf-base-59` (fork branch `tf/p13h-back-fit-crouch-jitter` from `tf-base-58`; hl branch `features/p13h-back-fit-crouch-jitter`).
- **Status:** **ready.** Every choice is a recorded default (§10). No existing self-test changes (§8.1). **Extended 2026-11-30 with a
  third bug from the human, the legs jitter on every shot (§2.6, §3.7, H8).**
- **Author:** architect agent, 2026-11-30. No production code. Sources read at `tf-base-58`; model data from the dev install, read only.

## 1. Goal

Make the back weapon follow the torso so it stays snug in every pose. Remove the sink-and-rise when a player stands up from a crouch.
Confirm the reload gesture's rate and duration on a listen server after the `delta.lst` fix.

## 2. Findings (root causes)

### 2.1 Crouch-to-stand "lying down then stand": PrimeXT stair smoothing treats the duck hull change as a stair

- **The mechanism:**
  - `client/render/gl_studio_draw.cpp:370-400` (upstream PrimeXT, SNMetamorph 2021-08-07, unchanged by TF) smooths the **drawn** origin z
    of every studio entity that is on the ground with `MOVETYPE_WALK` or `MOVETYPE_STEP`, so stairs look smooth.
  - `CalcStairSmoothValue` lets the drawn z lag the real z by up to `stepsize` (18) and catches up at `STAIR_INTERP_TIME` = 100 u/s.
  - Standing up (`PM_UnDuck`, `game_shared/playermove.cpp:1675-1716`) moves the origin up by the hull difference, exactly **18 units**,
    in one move. Ducking moves it down by 18 at the end of the duck (`:1779-1797`).
  - The smoothing cannot tell this from a stair. So for about 0.18 s after standing up, the **standing** skeleton (sequence and gait
    switch at once) is drawn up to 18 units **too low**: feet and knees in the floor, the body rising out of it. That is the human's
    "lying down then stand".
  - After a duck, the crouched skeleton is drawn too high for the same time.
- **Who sees it:** every player model, including the local player in third person (the stair block takes the local player in the
  run-events pass too).
- **Other players are hit twice:** the engine also interpolates their origin over the lerp window, so the 18-unit step is spread out
  while the sequence switches at once.
- **When it started:** the code predates P13g, so **the bug is expected to reproduce at `tf-base-56`**. The regression check (§8)
  confirms it. P12z made it visible: CS's `terror.mdl` crouch sequences put the feet exactly on the crouched hull.

### 2.2 Secondary (P13g): the reload pose keeps its crouched sequence after standing up

P13g §3.2 kept "a duck or stand change during the pose keeps the sequence chosen at the start". In `terror.mdl` the reload sequences
carry the whole skeleton's upper part and the crouched leg pose, so standing up mid-reload leaves a crouched upper body on a standing
hull for the rest of the reload. The `ref_`/`crouch_reload_<ext>` pairs have equal frame counts (onehanded 61, shotgun 76, ak47 91,
mp5 46, carbine 61), so a stance swap can keep the frame.

### 2.3 Ruled out (with the reason)

| Candidate | Verdict |
|---|---|
| A wrong or `dummy` sequence for a frame | No gait activity has two sequences (`terror.mdl`: idle1 1, crouch_idle 18, walk 3, run 4, crouchrun 17, jump 7, longjump 8). `SetAnimation` sets sequence 0 / gaitsequence 0 only for swim, hover and death, and every TF lookup returns −1 and keeps the current sequence. The §8 per-frame log asserts it anyway |
| A gait-frame jump from the 18-unit move | PrimeXT's gait frame is the server's `fuser1` (`StudioEstimateGaitFrame`), not estimated from the origin delta as in HL |
| The `framerate` delta change (#57 wrong struct, #58 fix) | FWGS sends the delta tables from the server to each client, so a client cannot keep a stale table. The delta only affects the rate, at all times, not only on a duck. The §8 log prints the received `framerate` |
| The back-weapon entity | It takes the player's drawn bones, so it sinks and rises with the body; it is not the cause. It is fixed by the same change |

### 2.4 Back fit: why P13g's rows only hold standing

The developer's P13g measurements (`p13g…/evidence/E5-poses.txt`, summarised by the coordinator):
- **Reference pose:** median 1.8–3.3 u, P90 3.0–6.2.
- **Standing and running:** median 2.8–3.4.
- **Jumping:** `gapMin` down to −2.2.
- **Crouched and crouch-walking:** median 5.3–6.8, P90 9.2–13.8.

Causes:
1. **A rigid gun on one bone cannot follow a bending torso.**
   - The gun is fixed in the Bomb frame (child of `Bip01 Spine2`). Its lower contact, the buttocks, is pelvis skin, and its upper
     contact, the shoulder blade, is Spine2/Spine3 skin.
   - When the spine bends (crouch, jump, aim pitch), the pelvis turns against Spine2. Measured on the decoded pose, the pelvis-to-neck
     line tilts **14.5°** against the Bomb bone when crouched. The stock end therefore lifts off the buttocks (crouch) or sinks into
     them (jump).
   - Per-pose rows would need blending across every gait and blend, so they are not needed (§3.2).
2. **The fit was solved in the player frame** (yaw only, back normal = −x) instead of the torso frame, contrary to the P13g design.
   With the torso leaning forward in the pistol aim pose, a flat gun laid against the player-frame vertical is tilted against the real
   back.
3. **No committed solver.** The rows come from an offline Python script that is not in the repository, and there is no in-client solve.
4. **Arm clips** (FAMAS 2, AUG 3, AR-10 5 vertices): the muzzle end passes the right clavicle; the lean step of P13g §3.3 was not
   applied.

### 2.5 Listen server not re-run after the delta fix

#58 moved the `framerate` step from `entity_state_t` to `entity_state_player_t`. The reload gesture was verified in single-player only
after #57; a second client has not checked the received rate.

### 2.6 The legs jitter on every shot (human, 2026-11-30: "when player shoots, the player's leg jittered")

**Root cause (from the code, `tf-base-58`): PrimeXT's sequence-transition blend applies an old upper-body sequence to the whole
skeleton, legs included.**
- **How a shot changes the upper body:** each shot makes the server switch the upper-body sequence (`SetAnimation( PLAYER_ATTACK1 )`,
  `server/player.cpp` `ACT_RANGE_ATTACK1`: `ref_aim_<ext>` → `ref_shoot_<ext>`, frame 0). When the shoot sequence ends (0.13 to
  0.4 s), `doAim` switches back to `ref_aim_<ext>`.
- **The blend:** on every upper-body sequence change, `CStudioModelRenderer::AddBlendSequence( …, gaitseq = false )`
  (`gl_studio_draw.cpp:285-308`) stores the old sequence. `BlendSequence` (`:784-829`) then accumulates it for `fadeout` (0.2 s)
  **after** the gait layer and with **default bone weights, every bone**.
  - The gait layer (`StudioSetupBones`, `:1280-1303`) had given the pelvis and legs to the gait sequence (walk, run, idle1).
  - The fading aim or shoot sequence then pulls the pelvis and legs back toward its own static reference legs for 0.2 s. So after every
    shot (and again when the aim returns) the walking or running legs snap toward a standing pose and back.
  - In full-auto this repeats at the cycle rate (0.066 to 0.1 s), so the legs never settle.
- **A second, smaller cause for other players: the shot sets `EF_NOINTERP`.** `ACT_RANGE_ATTACK1` sets `pev->effects |= EF_NOINTERP` for
  a non-looping shoot sequence (`player.cpp` about line 911; the engine clears it the next frame, `sv_main.c:559`).
  - For that update the client does not interpolate the player's origin, so a moving remote player snaps to the newest snapshot (up to
    lerp time × speed, about 25 u at 250 u/s × 0.1 s) on every shot, then interpolates again.
  - The P13g reload start (about line 929) does the same.
  - The flag is not needed for the animation: PrimeXT's upper-body frame is `curstate.frame` plus extrapolation (`StudioEstimateFrame`,
    `:506-546`), with no lerp from the previous frame, so restarting a shoot sequence without it cannot play backwards.
- **Side finding, the same weight builder:** the gait weight loop decides "gait bone" by bone **order** (copy on from a child of
  `Bip01 Pelvis` until the next `Bip01 Spine`). In `terror.mdl` the `Bomb` bone (index 32, child of `Spine2`) comes after the toes, so it
  is wrongly animated by the **gait** sequence.
  - Its local transform changes with walk, run and crouch: one more reason the P13g Bomb-rigid back weapon drifted in the crouch poses.
    The fix below decides by **ancestry**, which also corrects the P13g fallback path.
- **Ruled out:**

| Candidate | Verdict |
|---|---|
| The shoot path resets the gait | `SetAnimation` sets `pev->gaitsequence` from `PickGait` on every call, the same before and after a shot. It only sets gaitsequence 0 on swim, hover and death. `ResetSequenceInfo` touches the upper-body sequence only (frame, rate, loop flags); the gait frame is `fuser1`, advanced by `StudioGaitFrameAdvance` from velocity |
| Leg motion inside the shoot sequence | The gait layer overwrites the pelvis and legs with weight 1 after the upper sequence, so the shoot sequence's own legs never show, except through the unmasked fading blend above, which is the cause |
| Client prediction (`cl_lw 1`) | Player-model sequences are server-driven (weapon prediction drives only the view model), so there is no second, disagreeing shoot sequence. It is verified by the log in both `cl_lw` modes |
| The P13g `framerate` changes | `framerate` scales only the upper-body sequence (`StudioEstimateFrame`); the gait frame comes from `fuser1` (velocity × frametime) |
| View punch or recoil | The TF weapons write only `punchangle` (no weapon writes `v_angle` or `angles`), and `punchangle` does not move the origin |

- **Reproduces at `tf-base-56`?** Yes, expected: the blend code is upstream PrimeXT, and CS's `terror.mdl` (P12z, `tf-base-51`) made
  the leg difference visible. The regression check builds `tf-base-56` to confirm.

## 3. Design

### 3.1 Crouch-to-stand fix

1. **Client, stair smoothing knows the hull** (`client/render/gl_studio_draw.cpp`, the stair block, plus a pure helper):
   - `ModelInstance_t` gets `int stairhull` (−1 = unknown).
   - Each draw reads the entity's hull. For the local player it is the **predicted** one (`gEngfuncs.pEventAPI->EV_LocalPlayerDucking()`),
     because the drawn origin is predicted. For everyone else it is `curstate.usehull`.
   - If it differs from `stairhull`, smoothing is disabled for this draw (`stairoldz = origin z`) and `stairhull` is updated.
   - The decision is the pure function `tf_stair::ShouldReset( int prevHull, int hull, bool noInterp, bool onGround, int movetype )`
     (new header `client/render/tf_stair_hull.h`). It returns true on a hull change, EF_NOINTERP, airborne, a non-walk movetype, or an
     unknown previous hull.
   - Real stairs are smoothed exactly as before.
2. **Server, other players snap on a hull change** (`server/player.cpp`, `CBasePlayer::PostThink` after the move):
   - When `FL_DUCKING` differs from the previous frame's value, set `pev->effects |= EF_NOINTERP` for that one frame. Clear it the next
     frame unless something else set it; the P13g reload start already sets it on that frame.
   - Clients then do not interpolate the 18-unit step, and PrimeXT also snaps the sequence lerp and skips stair smoothing on that frame
     (both check EF_NOINTERP).
   - Logged at `developer 2`: `TFDUCK snap ducking=<0|1> z=<z>`.
3. **Reload pose stance swap** (supersedes P13g G3):
   - While the P13g reload hold is active, a change of `FL_DUCKING` switches the sequence to the other stance's reload sequence
     (`ref_reload_<ext>` ↔ `crouch_reload_<ext>`), keeping `pev->frame` and `pev->framerate`, so the pose still ends with the reload.
   - The pure mapping is `tf_player_anim::OtherStanceReload( const char *name, char *out, int outSize )`. A missing pair keeps the
     current sequence and logs `TFPANIM missing seq=`.
   - The swap does not call `ResetSequenceInfo`'s rate reset: the rate is re-applied after it.

### 3.2 Back weapon that follows the torso: two-point sling on skin vertices (no per-pose rows)

**Choice:** anchor the gun to **two skin points on two bones**, not to one spine bone and not with per-pose rows.
- `terror.mdl` is studio v10 with single-bone skinning (one bone per vertex). A skin vertex therefore moves exactly with its bone, and
  the gun stays on the real skin in every pose by construction.
- One spine bone (Spine1 or Spine2) still could not follow the pelvis–spine bend that lifts the stock.
- Per-pose rows would need blending across every gait, aim blend and transition.

- **Body anchors, found once per player model** (cached by model pointer), in the reference pose (standing, `idle1`, `ref_aim_onehanded`,
  pitch 0):
  - **S (stock):** the back-most skin vertex of `Bip01 Pelvis` with |R| ≤ 2 u of the spine line, in T ∈ [hip − 7, hip]. Stored as
    (bone, position in the bone's frame).
  - **B (blade):** the back-most skin vertex bound to `Bip01 Spine2` or `Spine3` with R ∈ [+4, +9] u, in T ∈ [shoulder − 8, shoulder].
    Stored the same way.
  - **n:** the back normal in B's bone frame, from the P13g torso-frame plane fit (§3.3 of P13g).
  - These are the P13g §3.3 definitions (G6), now bound to bones instead of a single solved row.
- **Per frame**, in the renderer hook that already computes the back entity's root:
  - `S_w = bones[S.bone] × S.local`, `B_w = bones[B.bone] × (B.local + bladeShift × R_local)`.
  - **D** = normalize( B_w − S_w ): the long axis, muzzle toward B.
  - **N** = n made orthogonal to D (rotated to world by B's bone).
  - **W** = N × D.
  - **The back entity draws the weapon's `p_` model** (`models/weapons/<code>/p_<code>.mdl`), not the `w_`. Human, 2026-11-30: "I
    accept to switch to p_ model". The p_ is the size players see in the hand. Five w_ models are 24 to 39 % larger (M3, FAMAS, AUG,
    AR-10, MP7); the AWP, P90 and Dragunov are equal.
    - The p_ is drawn as a free model with our own root and its own sequence 0 (a 1- or 2-frame rest pose that does not move, no events).
      It is never bone-merged, and the back entity's `weaponmodel` is 0, so the renderer does not treat it as a held weapon.
    - Its rest-pose mesh sits 50 to 70 u from the model origin (at the hand). That does not matter: every computation uses the posed
      mesh only.
    - The `w_` stays the floor, armoury and weapon-box model.
  - The gun's own axes come from a **3D principal-axes fit of the posed p_ mesh** (replaces P13g G10's "native Z is the thin axis, in-plane
    fit"; a p_ rest pose is oriented to the hand, not flat on the ground):
    - the 3×3 vertex covariance gives the long axis (largest eigenvalue), the width (middle) and the thin axis (smallest; all eight p_ meshes
      are 1.7 to 3.4 u thick);
    - the muzzle end is the narrower end (unchanged).
    - They are computed once per p_ model and cached.
  - The root is the rotation that maps (long, width, thin) to (D, W, N), plus a translation. The stock end sits at S_w + D × `slide`,
    and the gun's inner face lies `kGapTarget 0.5` u outside the line S_w→B_w along N.
  - The lean (P13g G6, about 16°), the stock-toward-the-butt direction and the muzzle behind the right shoulder all follow from S and B
    in every pose.
- **Per-weapon data** (new table `tf_back_weapon::SlingRow { int weaponId; float bladeShift; float slide; bool flipLong; float rollDeg; }`,
  one row per primary):
  - `bladeShift` (u, ≤ 0 moves B toward the spine) is the arm-clearance step. FAMAS, AUG and AR-10 start at the value that clears the
    right arm; the others 0.
  - `slide` (u along D) applies the head-top and knee rules of P13g G9.
  - `flipLong` corrects the muzzle-end pick; `rollDeg` corrects a wrong roll (default 0).
- **Fallback:** the P13g `Placement` rows and the Bomb path stay for a body model where S or B is not found (for example the fallback
  `models/player.mdl`), with one `TFBACK sling anchors missing model=<name>` line. So the existing `Placement` tests and rows are
  untouched.
- **Head and arms:** checked in every shown pose (§3.3). If a weapon fails, its `bladeShift` (arm) or `slide` (head) is stepped by
  0.5 u and re-solved, and a weapon that cannot pass is reported.

### 3.3 Solver and measurement: committed, torso frame (mandatory)

- **In-client solver** (`TF_DEV_TESTS` builds): `tf_dev_backweapon_solve [all|<code>]`. It runs the pure C++ solver
  `tf_back_fit::SolveSling` on the live bones of the local player in the reference pose and writes the `SlingRow` lines, ready to paste,
  to `<mod>/backweapon_rows.txt`; it also prints them. The same pure function is what the self-test calls. There is **no offline script**.
  If the developer needs one for analysis, it is committed under `scripts/tools/` with a README and is never the source of the rows.
- **Measurement in the torso frame** (P13g §3.3, unchanged): T from `Spine1` → `Neck`, N the fitted back normal, R = T × N; the body
  surface from skinned triangles; whole-gun gaps; `tf_backweapon_debug 4`.
- **Deviation rule:** if the developer cannot measure in the torso frame, cannot use the two-point anchoring, or cannot commit the
  solver, they **stop and report** to the coordinator with the reason before continuing. A silent substitute (player frame, offline
  rows) is not allowed.

### 3.4 Criteria (replace P13g §3.3's table)

| Pose set | Criterion |
|---|---|
| Reference pose | the stock and blade contacts each have `gapMin` within 0.25 to 0.75 u; `gapMed` ≤ 2.0 u; `gapP90` ≤ 4.0 u + `max( 0, relief − 2.0 )`, where `relief` = the P90 of the gun's own inner-face height variation along its length (measured on the gun alone, logged per weapon; a scope or a thin barrel is not counted as floating); `depth` ≤ the thin extent + 0.5 u; lean within 2° of the S→B line, 8° to 25°; `tipR` +4 to +13 u; `stockR` −2 to +3 u |
| Every shown pose: idle, walk, run (5 frames), crouch idle, crouch-walk (3 frames), jump (3 frames), pitch −45 / +45, all with the USP in hand | `gapMin` ≥ −0.5 u; `gapMed` ≤ 2.5 u; `gapP90` ≤ 5.0 u + `max( 0, relief − 2.0 )`; contacts within 0 to 1.25 u; `headClip` ≥ −0.5 u; right-arm clip ≤ 0.5 u (no vertices for FAMAS, AUG and AR-10 too); stock never inside the buttocks; legs ≤ 0.5 u standing, running and airborne, ≤ 6.5 u crouched (known limit R-4 of P13g, reported) |
| Order check (P13g) | one session, all eight weapons, three orders: identical numbers within 0.2 u and 0.5° |

### 3.5 Listen-server reload re-check (after #58)

- **Setup:** listen server `+maxplayers 4`; client B is a second process connected to A.
- **On B,** with `tf_anim_debug 1` (§3.6), A reloads the USP (tactical and empty), the M3 (full, partial, interrupted), the MP7 and the
  AWP, standing and crouched (with the §3.1 stance swap).
- **B's log must show:**
  - A's `curstate.framerate` equal to the server's `TFPANIM reload start rate=` within 1/256;
  - the reload sequence held for the reload time ±0.05 s (from B's frame times);
  - the stance swap keeping the frame.
- Repeat with `cl_lw 0` and `cl_lw 1` on B.

### 3.6 Per-frame animation log (the regression check's instrument)

- **Cvar:** `tf_anim_debug` (client, not archived; 0 off; 1 = one line per drawn frame per player model, rate-limited to 200 lines a
  second). `TF_DEV_TESTS` is not required, so the human can also run it.
- **Line:**
  `TFANIMDBG t=<time> ent=<n> local=<0|1> z_state=<z> z_drawn=<z> stair=<z_drawn-z_state> hull=<0|1> phull=<predicted, local> noint=<0|1>
  seq=<name>:<frame> gait=<name>:<frame> rate=<framerate> foot=<lowest foot bone z − (origin z + hull mins z)>`.
- `foot` is the distance from the feet to the floor in the drawn pose: the direct measure of "sinking" or "lying down".
- Level 2 adds the gait frame, the upper-body sequence and frame, the active fading blends, the leg bones and their per-frame change
  (§3.7 point 4).

### 3.7 Shot leg-jitter fix (H8)

1. **Gait mask by ancestry** (new pure helper `client/render/tf_gait_mask.h`): `BuildGaitWeights( bones, numbones, weights )`.
   - A bone is a gait bone if it is the root or `Bip01 Pelvis`, or if its parent chain reaches `Bip01 Pelvis` without passing
     `Bip01 Spine`.
   - Every other bone is an upper-body bone, including `Bomb` and any bone parented to the spine.
   - It replaces both copies of the order-based loop (`StudioSetupBones` and `BlendSequence`).
2. **Fading blends are masked to their own layer:** in `BlendSequence`, a blend recorded with `gaitseq = false` on an entity that has a
   gait (`curstate.gaitsequence != 0`, players) uses the **inverse** weights (1 − gait weight). An old upper-body sequence then fades only
   on the spine, arms and head, and never touches the legs.
   - Gait blends keep the gait weights.
   - Entities without a gait (monsters, props) are unchanged.
3. **No `EF_NOINTERP` on shots or reload starts:** remove the flag from the `ACT_RANGE_ATTACK1` branch and the P13g `ACT_RELOAD` branch
   of `SetAnimation`. The shoot sequence still restarts at frame 0, and the upper-body transition now blends smoothly (masked, point 2).
   - The P13h hull-change `EF_NOINTERP` (§3.1) stays: it is the one case where an origin snap is wanted.
4. **Per-frame log extended** (`tf_anim_debug`, §3.6):
   - **Level 2** adds, per drawn player, `gaitframe=` (the drawn gait frame), `upper=<seq>:<frame>`, `blends=<n active> [<seq>:<weight>
     gait|upper]`, and the drawn positions relative to the origin of `Bip01 Pelvis`, both `Calf` and both `Foot` bones (`legs=(x y z)…`).
   - It also logs the per-frame change of each leg bone, `dlegs=` (units since the previous drawn frame): the jitter metric.

## 4. Database changes

None.

## 5. API changes

None (no HTTP API). Network: no new fields. The server sets `EF_NOINTERP` for one frame on a hull change (§3.1).

## 6. Environment variables

None. New cvar `tf_anim_debug` (client, not archived, default 0, clamped to 0..1). New dev command `tf_dev_backweapon_solve`
(`TF_DEV_TESTS`).

## 7. Files to create / change

Fork (`tf/p13h-back-fit-crouch-jitter` from `tf-base-58`):
- `client/render/tf_stair_hull.h` (new, pure); `client/render/gl_studio_draw.cpp` (stair block: hull tracking; back-entity root: the
  two-point sling; the `tf_anim_debug` line); `client/render/gl_studio.h` (`ModelInstance_t::stairhull`).
- `client/tf_back_fit.{h,cpp}` (`FindSlingAnchors`, `SolveSling`, `relief`, contacts); `client/tf_back_weapon_draw.{h,cpp}`
  (anchor cache per player model, the solve command, the rows file); `game_shared/weapons/tf_back_weapon.{h,cpp}` (`SlingRow` table,
  one row per primary; `Placement` rows kept as the fallback).
- `server/player.{h,cpp}`: hull-change EF_NOINTERP; reload stance swap; `game_shared/weapons/tf_player_anim.{h,cpp}`
  (`OtherStanceReload`).
- `client/render/tf_gait_mask.h` (new, pure); `client/render/gl_studio_draw.cpp` (`StudioSetupBones` and `BlendSequence` use it; fading
  upper blends masked; the level-2 log); `server/player.cpp` (no EF_NOINTERP on shot or reload start).
- CMake lists; `TACTICAL_FORCE.md` (the P13e/P13g back-weapon section: the two-point sling and the criteria; the P12z section: stair
  smoothing and duck snapping, the reload stance swap; the cvar).

- `client/tf_back_weapon_draw.cpp`: `ModelFor` builds the `p_` path (it builds `w_%s.mdl` at line 61 today).
- `client/tf_back_fit.{h,cpp}`: `PrincipalAxes` becomes the 3D fit (H9).
- `TACTICAL_FORCE.md`: the P13e and P13g back-weapon text says the back weapon is drawn with the weapon's **p_** model (sized as in the
  hand); the w_ is the floor and armoury model.

hl: the gitlink to `tf-base-59`; `evidence/` (logs, screenshots, `backweapon_rows.txt`).
- **`CLAUDE.md`, a developer change in this PR** (the architect does not edit it): the "New Primary-slot weapon -> add a back-weapon
  placement row" convention reads "is drawn on the player's back with its **p_ model** while it is not in hand". The row text there
  becomes the P13h `SlingRow` (blade shift, slide, flip, roll) "solved with `tf_dev_backweapon_solve`". The three agent wiring blocks
  under `.claude/agents/` are kept in sync.
- The P13e `description.txt` ("using w_ model") is **not** edited by the architect: the developer's gate records a change note.

## 8. Tests to define

| File | Function | Covers |
|---|---|---|
| `client/tf_player_anim_selftest.cpp` | `TestStairHull` | `tf_stair::ShouldReset` for each branch: a hull change in both directions resets; EF_NOINTERP resets; airborne and non-walk movetypes reset; an unknown previous hull resets; no change on the ground smooths (false) |
| same | `TestReloadStanceSwap` | `OtherStanceReload` for every `ref_`/`crouch_reload_<ext>` pair used by TF (onehanded, shotgun, ak47, mp5, carbine); a name that is not a reload sequence and an unknown extension return false; buffer too small returns false. Live (SKIP without `terror.mdl`): every pair exists and has equal frame counts |
| same | (developer's in-progress P13h check, `client/tf_player_anim_selftest.cpp:661`, "the w_ model has valid principal axes") | moves to the **p_** path: "the p_ model has valid principal axes" for every primary (3D fit: three positive extents, thin ≤ 4 u, long ≥ 15 u). The armoury checks of the `w_` paths (`tf_weapons_selftest.cpp`, `worldModel` = the w_) stay as they are |
| same | `TestSlingLive` (SKIP if a model is missing) | `FindSlingAnchors` on `terror.mdl` returns S on `Bip01 Pelvis` and B on `Spine2`/`Spine3`, inside their windows. For every primary's **p_** model, `SolveSling` in the reference pose and then each shown pose (posed with the shared `CStudioBoneSetup`) meets §3.4, prints `TFBACK fit` per pose, and the order check gives identical rows |
| `client/tf_player_anim_selftest.cpp` | `TestGaitMask` | `BuildGaitWeights` on synthetic skeletons: root and pelvis are gait; thighs, calves, feet and toes are gait; spine, neck, head, arms are upper; a bone parented to `Spine2` listed after the toes (the `Bomb` case) is upper; a pelvis child listed before the spine is gait; a skeleton without `Bip01 Pelvis` gives no gait bones. Live (SKIP without `terror.mdl`): `Bomb` is upper, the 8 leg bones are gait, and the mask is identical in `StudioSetupBones` and `BlendSequence` (one function) |
| same | `TestUpperBlendMask` | the weights used by an upper-body fading blend on a gait entity are exactly 1 − the gait weights; on an entity without a gait they are all 1 (unchanged); a gait blend uses the gait weights |
| `client/tf_weapons_selftest.cpp` | `TestSlingRows` | every non-pistol registry weapon has a `SlingRow`; values finite; `bladeShift` ≤ 0 and ≥ −6; `slide` within ±30; the FAMAS, AUG and AR-10 rows are below 0 (the arm step). The two-point placement maths on synthetic bones: rotating the "pelvis" bone 15° against the "spine" bone keeps both contacts at the target gap (the property the Bomb-rigid rows lacked) |

**Regression check for the jitter** (logged under `evidence/`, `tf_anim_debug 1`):
- **Builds:** `tf-base-56` (a worktree build, to answer "did P13g cause it") and the P13h build.
- **Cases:** in single-player, third person:
  1. Stand → crouch (hold 1 s) → stand, five times, holding the USP.
  2. The same with a USP reload started crouched and a stand-up mid-reload.
  3. The same running.
  4. Listen server, observed from client B.
  5. `cl_lw 0` and `cl_lw 1`.
- **Pass on P13h:**
  - `foot` within ±3 u on every drawn frame while on the ground. Before the fix it reaches about −18 u right after standing up.
  - `stair` = 0 on the hull-change frame.
  - No `dummy` or death sequence on any frame.
  - The upper-body stance (`crouch_`/`ref_`) matches `hull` within one server frame.
  - The reload stance swap keeps the frame (± one frame).
- **tf-base-56** is expected to show the `foot` dip (P13g did not cause it). The result is recorded either way.

**Regression check for the shot leg jitter** (logged under `evidence/`, `tf_anim_debug 2`):
- **Builds:** `tf-base-56` (expected to show it) and the P13h build.
- **Shots:** USP single shots and M3 single shots; MP7, FAMAS and P90 full-auto bursts of 1 s; FAMAS Burst.
- **Movement:** standing still, walking, running and crouch-walking.
- **Views:** single-player third person; listen-server client B observing A; `cl_lw 0` and `cl_lw 1` on B.
- **Pass on P13h:**
  - While a shot sequence starts and ends, the legs' per-frame change `dlegs` stays within the same run's no-shot baseline (+0.5 u)
    on every frame. Before the fix it spikes to the reference-leg offset for about 0.2 s after each switch.
  - No `blends=` entry with `upper` weight ever touches a leg bone.
  - `gait=` and `gaitframe=` are continuous across shots (no reset).
  - For B's view of a moving A, the drawn origin has no per-shot snap: the step between drawn frames stays within speed × frame time
    + 1 u.
- The `tf-base-56` result is recorded either way.

Listen-server reload re-check: §3.5. Back fit: §3.4 in game with `tf_backweapon_debug 4`, MP7 first, screenshots from behind and from the
right side, standing and crouched.

### 8.1 Existing tests that must change

**None.** The `Placement` rows and their tests stay (fallback path); the new `SlingRow` table has its own test. P13g's checks are
unchanged.

## 9. Risks

- **R-1** `EV_LocalPlayerDucking` reports the predicted duck state; if it lags the predicted origin by a frame in some FWGS path, the
  client also resets on a `|Δz|` equal to the hull difference (17.5–18.5 u) between two draws with `onground`. Specified as a second
  condition in `ShouldReset` only if the log shows the lag.
- **R-2** With two anchors on different bones, the gun's length is fixed while the S–B distance changes with the pose (a few units).
  The gun pivots on S and points at B, so the blade contact holds along the line. The muzzle overhang varies slightly; it is checked by
  the head and arm criteria.
- **R-3** The relief allowance (§3.4) could hide floating. It is computed on the gun alone, logged per weapon and capped by the
  P90 ≤ 4 / 5 u base.
- **R-4** (P13g) The crouched thighs still overlap guns that hang past the hip, up to 6.5 u, reported.
- **R-5** Dropping `EF_NOINTERP` on a shot means a remote player's upper body blends from aim into shoot over the fade time instead of
  snapping. If the human finds the shot gesture too soft, the fade for aim → shoot only can be shortened (the sequence's `fadeintime`,
  default 0.2 s) without touching the legs.

## 10. Defaults chosen (the human asked for no questions)

| # | Default | Why |
|---|---|---|
| H1 | Fix the stair smoothing on a hull change (client), and snap other players' origin on the hull-change frame with a one-frame EF_NOINTERP (server) | Root cause §2.1, for the local player and for others |
| H2 | On a duck change during the reload pose, swap to the other stance's reload sequence, keeping frame and rate (replaces P13g G3) | §2.2 |
| H3 | Two-point sling on skin vertices (S on the pelvis, B on the upper back), recomputed per frame; per-weapon `SlingRow` (blade shift, slide, flip, roll); no per-pose rows | Holds in every pose by construction (§3.2) |
| H4 | In-client committed solver (`tf_dev_backweapon_solve`), torso-frame measurement; stop and report on any deviation | The P13g design, enforced |
| H5 | Criteria §3.4: reference median ≤ 2, P90 ≤ 4 (+ the gun's own relief over 2 u); every shown pose median ≤ 2.5, P90 ≤ 5; contacts 0.25 to 0.75 u standing | The P13g limits, extended to every pose; the relief term separates the gun's shape from floating |
| H6 | Arm clips fixed by the per-weapon blade shift (FAMAS, AUG, AR-10) | Moves the muzzle end off the clavicle without changing the stock |
| H7 | `tf_anim_debug` is a normal client cvar (not dev-only) | The human can produce the same log |
| H9 | **The back weapon is the p_ model**, axes from a 3D principal-axes fit of the posed mesh (replaces P13g G10); the w_ stays for the floor and armoury | Human: "I accept to switch to p_ model". The p_ matches the in-hand size (the w_ is up to 39 % larger), and the hand-oriented p_ rest pose needs the 3D fit |
| H8 | Shot leg jitter: gait mask by ancestry (shared helper, also fixes `Bomb`); fading upper-body blends masked to non-gait bones on players; no `EF_NOINTERP` on shots or reload starts (the hull-change one stays) | Root cause §2.6. This is the human's "H6" request: numbered H8 because H6 already was the arm-clip default of this task |

## 11. Contract (signatures only)

```cpp
// client/render/tf_gait_mask.h
namespace tf_gait { void BuildGaitWeights( const mstudiobone_t *bones, int numbones, float *weights );   // 1 = gait (legs), 0 = upper
                   void UpperWeights( const float *gait, int numbones, float *out ); }              // 1 - gait
// client/render/tf_stair_hull.h
namespace tf_stair { bool ShouldReset( int prevHull, int hull, bool noInterp, bool onGround, int movetype ); }
// client/render/gl_studio.h  (ModelInstance_t)
int stairhull;   // -1 unknown
// game_shared/weapons/tf_player_anim.h
bool OtherStanceReload( const char *name, char *out, int outSize );   // ref_reload_x <-> crouch_reload_x
// server/player.h
bool m_fTfWasDucking;   // the previous frame's FL_DUCKING (not saved)
// game_shared/weapons/tf_back_weapon.h
struct SlingRow { int weaponId; float bladeShift; float slide; bool flipLong; float rollDeg; };
const SlingRow *SlingFor( int weaponId );   int SlingCount();   const SlingRow &SlingAt( int i );
// client/tf_back_fit.h
struct SkinAnchor { int bone; Vec3 local; bool valid; };
struct SlingAnchors { SkinAnchor stock, blade; Vec3 normalInBlade; };
SlingAnchors FindSlingAnchors( const studiohdr_t *body, const matrix3x4 refBones[] );
bool SlingRoot( const SlingAnchors &a, const matrix3x4 bones[], const WeaponAxes &w, const tf_back_weapon::SlingRow &row,
                float gapTarget, matrix3x4 &root );                       // the per-frame placement
tf_back_weapon::SlingRow SolveSling( int weaponId, const studiohdr_t *body, const matrix3x4 refBones[], const studiohdr_t *weapon,
                                     const SlingAnchors &a, const SolveParams &params );
float Relief( const Vec3 *weaponVertsOwnFrame, int n );                   // P90 of the inner-face height variation
WeaponAxes PrincipalAxes( const Vec3 *posedWeapon, int n );               // 3D covariance fit (H9): long, width, thin, muzzle end
```

## 12. Done when

- **Shot leg jitter:** fixed and shown by the level-2 logs (`dlegs` within the baseline across shots, local and remote, both
  `cl_lw`), with the tf-base-56 comparison recorded.
- **Jitter:** fixed and shown by the per-frame logs (`foot` within ±3 u, `stair` 0 on the hull-change frame), with the tf-base-56
  comparison recorded.
- **Back weapon:** meets §3.4 in every shown pose for all eight primaries (MP7 first) with no arm clip; the solver is committed and the
  rows come from it.
- **Reload:** the listen-server reload re-check passes.
- **Builds and tests:** self-tests pass with none changed; the clean x64 build passes; no `Host_Error`.
- **Merge:** the fork is merged as `tf-base-59`; the hl PR bumps the gitlink with the evidence; `TACTICAL_FORCE.md` is updated.

## 13. Change record

- **2026-11-30, human (relayed by the coordinator), verbatim:** "I also notice that when player shoots, the player's leg jittered, tell
  developer to check that too".
  - Root cause found in the code (§2.6): PrimeXT's fading sequence blend applies the old upper-body sequence to every bone after the gait
    layer, and the shot sets `EF_NOINTERP`. The `Bomb` bone is also mis-assigned to the gait.
  - Added the fix §3.7 (H8), the level-2 log, two self-tests and the shot regression check.
  - Numbered H8 because H6 was already taken.
- **2026-11-30, human (relayed by the coordinator), verbatim:** "I accept to switch to p_ model" (answer to the architect's assessment:
  five w_ models are 24 to 39 % larger than the p_; the p_ draws safely as a free model).
  - The back weapon uses the p_ model (§3.2, H9); the principal axes become a 3D fit; the self-test at
    `tf_player_anim_selftest.cpp:661` moves to the p_ path; the armoury w_ checks stay.
  - CLAUDE.md, TACTICAL_FORCE.md and the P13e note are listed as developer changes (§7).
