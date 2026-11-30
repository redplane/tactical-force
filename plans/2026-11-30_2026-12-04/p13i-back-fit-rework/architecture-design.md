# P13i — Back-weapon fit rework, walk/run hysteresis, client ALERT fix: architecture design

- **Task:** P13i (`plans/2026-11-30_2026-12-04/p13i-back-fit-rework/`). Given directly by the human (relayed by the coordinator,
  2026-11-30): P13h merged as is (`tf-base-59`) with the back-fit checks marked KNOWN-FAIL, and the fit is fixed here. No product-owner
  pass. `description.txt` is a DRAFT.
- **Depends on:** P13h (`tf-base-59`). Lands as `tf-base-60` (fork branch `tf/p13i-back-fit-rework` from `tf-base-59`; hl branch
  `features/p13i-back-fit-rework`).
- **Status:** **BLOCKED — awaiting human confirmation of the existing self-test changes in §8.1 only.** Everything else is ready with
  recorded defaults (§10). The §8.1 changes are the direct consequence of the request (the KNOWN-FAIL checks become real checks with the
  relaxed numbers), so one "confirm" unblocks the task.
- **Author:** architect agent, 2026-11-30. No production code. Evidence read: P13h `evidence/` (`E5-solver-reference-pose.txt`,
  `E7-poses-in-game.txt`, `backweapon_rows.txt`) on branch `features/p13h-back-fit-crouch-jitter`; code at fork `e56d845`.

## 1. Goal

Rest every primary on the back in every pose the players see: never inside the body or the right arm, flat, and within gap limits a
rigid gun on a curved back can reach. The rows come from a pose-robust, committed solver. Two small leftovers are fixed.

## 2. Findings (from the P13h evidence)

### 2.1 The penetration is always at the blade contact, and it grows with the arms

In `E7-poses-in-game.txt`, for every weapon, `gapMin` equals the **blade** value, while the stock contact stays positive (except the MP7
crouched, −0.43):

| Weapon | Blade gap: idle / run / crouch (u) |
|---|---|
| AWP | −0.95 / −1.84 / −2.73 |
| M3 | −0.76 / −1.42 / −2.09 |
| FAMAS | −1.02 / −2.96 / −4.90 |
| AUG | −0.24 / −1.13 / −2.03 |
| AR-10 | −0.58 / −1.62 / −2.66 |
| P90 | −0.34 / −0.34 / −2.07 |
| Dragunov | −0.05 / −0.05 / −1.59 |

- **Cause:** the P13h blade anchor B is one skin vertex bound to `Spine2`/`Spine3`. The skin that actually sticks out at the shoulder
  blade moves with more than that bone: the scapula area follows the clavicle and arm bones as the arms come forward (pistol aim, run,
  crouch aim).
- A gun pinned to a spine-bound point therefore sinks into the shoulder-blade skin whenever the arms move forward. The developer confirms
  the solver is pose-sensitive: rows solved in game differ from rows solved in the reference pose.
- **Check in P13i:** the log names the bone of the deepest body vertex at the blade (`deepBone=`).

### 2.2 The guns are not flat: depth 6 to 8 u for guns 1.7 to 3.4 u thick

- `E5`: depth AWP 8.26 (thin 3.4), FAMAS 8.26 (2.3), AUG 7.91 (2.7), AR-10 8.20 (2.7), M3 6.72 (1.9), P90 5.92 (2.8), MP7 3.58 (1.7).
- The rows carry `rollDeg` of 160 to 205 and −25. The solver bought clearance by **rolling the gun about its long axis**, so its width
  stands off the back.
- A gun standing on its edge reads as "floating" even when its nearest point touches.

### 2.3 The muzzle ends beside the shoulder, so the right arm clips

- `tipR` is 9.4 to 15.2 u right of the spine. The right clavicle and upper arm start at about 10 to 12 u.
- Arm clip: AWP 1.45, Dragunov 1.38 to 1.67, AR-10 1.15, AUG 1.13 to 1.20, FAMAS 0.86 to 1.09, M3 0.65 to 0.88.
- The arm step did not help. Its sign is taken in the blade bone's local frame (`B.local + bladeShift × R_local`), so for these
  weapons it moved the muzzle the wrong way (developer's finding). The FAMAS, AUG and AR-10 rows have `bladeShift` 0 or −0.5, and the
  P13h check "bladeShift < 0" was marked KNOWN-FAIL.

### 2.4 The gap limits a rigid gun can reach

- A straight gun resting on the two prominent points (shoulder blade, buttocks) bridges the **lumbar hollow**: a sag of about 2 to 3 u
  under the gun's middle (developer's measurement; my P13g triangle profile showed 1.3 u along the right lane in one pose).
- Each gun's own side relief (the barrel thinner than the receiver, a scope) is 0.7 to 1.7 u (`relief`, E5).
- With contacts at 0.5 u, the gap under the gun is about 0.5 + relief at the contacts and 0.5 + sag + relief at the deepest point of the
  hollow. That gives:
  - **median ≈ 0.5 + sag / 2 + relief / 2 ≈ 1.9 to 2.8 u**;
  - **P90 ≈ 0.5 + sag + relief ≈ 3.2 to 5.2 u**.
- P13h's "median ≤ 2, P90 ≤ 4" is therefore not reachable by a rigid straight gun on this body. This is a property of the geometry, not
  a solver defect.

### 2.5 FAMAS: no footprint in the stock band

The FAMAS row slid 7 u up (`slide 7.0`, bottom 12.6 u above the knee). Its stock end no longer lies over the buttocks, so the stock
contact is undefined (`stock 99`). The bullpup is short; the slide was used to escape the arm.

### 2.6 Leftovers

- **Walk/run flicker:** `PickGait` switches at a single threshold, `kRunGaitSpeed` 135 u/s (`tf_player_anim.h:18`). A player whose
  steady speed sits near it (+speed walking at about 137, slopes, friction) flips between `walk` and `run` frame by frame.
- **Garbled console line:** it is not the format string. The client `ALERT` (`client/utils.cpp:34-58`, upstream PrimeXT) formats the
  message, then passes the result to `gEngfuncs.Con_Printf( buffer )` **as a format again**. The warning and error branches do the same
  through `va(...)`.
  - Any `%` in the output is re-read as a format specifier: the `contact=…%%`, `overlap=…%%` of the P13g/P13h TFBACK lines in
    `gl_studio_draw.cpp:2829, 2847`, or a path containing `%`.
  - That prints garbage, or reads a missing argument (undefined behaviour).

## 3. Design

### 3.1 The gun rests on the live skin every frame: probe support with a per-frame tilt (the added degree of freedom)

This replaces the fixed blade point of P13h §3.2. The stock point S (pelvis skin vertex) and the torso frame stay.

- **Probes,** built once per (player model, weapon) and cached:
  - In the reference pose, the skin vertices of the torso bones plus `Bip01 L/R Clavicle` that lie under the gun's footprint, widened
    by 1 u.
  - Each is stored as (bone, local position). The cap is 256 vertices, keeping the back-most per 1-u cell. These are the surfaces the
    gun may rest on, including the scapula skin bound to the clavicles.
- **Per frame** (in the back-entity hook):
  1. Transform the probes with their own bones (at most 256 points; cheap).
  2. The long axis D pivots at S (the stock end on the buttocks) in the plane spanned by the solved in-back direction and N. The
     **tilt θ about the width axis W** is chosen per frame so the gun's inner line rests on the **upper convex hull** of the probes
     projected on that plane: the two-point support of the probe set, computed in O(n).
  3. Then the gun is moved along N so the closest probe is exactly `kGapTarget 0.5` u from the inner face.
  4. The in-back direction (the lean toward the shoulder) and the lateral position are not changed per frame. They come from the row
     (§3.3), so the gun never wanders sideways.
- **No penetration by construction:** every probe is at least 0.5 u below the gun's inner face in every pose. The skin between probes is
  covered by the 1-u probe density and the 0.25 u criterion margin.
- **Flat, no roll:** the gun's thin axis (3D principal axes of the posed p_ mesh, P13h H9) is always N. `rollDeg` is limited to a trim
  of ±10° (default 0) that only corrects the model's own asymmetry. The large rolls of the P13h rows are gone.
- **Smoothing:** θ and the standoff are low-pass filtered per slot (time constant 0.05 s) so an animation keyframe never makes the gun
  pop. They reset when the model or the player changes.

### 3.2 Arm clearance with a correct sign, and a muzzle target that avoids the shoulder

- The muzzle's lateral position is a **row value in the torso frame**: `tipR`, the muzzle end's R in units right of the spine line,
  default **+8** and at most **+9**. It is not a shift in a bone's local frame.
- The lean then follows: lean = asin( (tipR − stockR) / length ), clamped to [8°, 25°]. Long guns lean about 9 to 10°, short guns
  about 20°.
- **Arm step:** if the right-arm clip (probes: `R Clavicle` outer half, `R UpperArm`) is over 0.5 u in any pose of the set, `tipR`
  drops 0.5 u at a time, down to `kTipRMin` +3. A weapon that still clips there is reported.
- The P13h `bladeShift` is retired (§3.5).
- A self-test pins the sign: lowering `tipR` by 1 must lower the drawn muzzle's R by at least 0.9 u in every pose.

### 3.3 Rows solved across the pose set (pose-robust solver)

- **Row:** new `tf_back_weapon::SlingRow2 { int weaponId; float tipR; float slide; bool flipLong; float rollTrim; }`, one per primary.
  It is solved by the committed in-client solver `tf_dev_backweapon_solve [all|<code>]` (P13h §3.3, kept).
- **Poses:** the solver poses the body itself with the shared `CStudioBoneSetup`, so the player does not have to act the poses out.
  The set is idle, walk, run (5 frames), crouch idle, crouch-walk (3 frames), jump (3 frames), with view pitch −45 / 0 / +45 for each,
  and the USP in hand (`onehanded`).
- **Search:**
  - `tipR` from +8 down in 0.5 steps; `slide` from the G9 start in 1-u steps within ±10; `flipLong` both; `rollTrim` −10 to +10 in
    2.5 steps.
  - Each candidate is evaluated in every pose with the §3.1 per-frame rest.
  - It must meet every **hard** criterion (§3.4) in every pose, then minimise the worst-pose P90, then the worst-pose median.
  - The first feasible candidate in this order wins (`tipR` high first, so the lean stays visible).
- **Stock in the band:** the stock end must lie within 3 u of S along T in every pose (it fixes the FAMAS case); the `slide` search
  respects it.
- **Output:** `backweapon_rows.txt` (C++ rows plus per-pose numbers) and the console. The in-game rows are the solver's rows: no hand
  edits. If the developer must change a row by hand, they stop and report.

### 3.4 Criteria (replace P13h §3.4; numbers derived in §2.4)

| Kind | Criterion, in **every** pose of the set (P13h added pitch ±45; it is now measured in game too) |
|---|---|
| Hard, no penetration | `gapMin` ≥ −0.25 u over the whole gun footprint (torso and clavicle skin) |
| Hard, flat | `depth` ≤ thin extent + 1.0 u |
| Hard, arms | right-arm clip ≤ 0.5 u (`R Clavicle` outer half, `R UpperArm`, `R Forearm`) |
| Hard, head | `headClip` ≥ −0.5 u |
| Hard, stock | the stock end within 3 u of S along T; `stockR` −2 to +3 u |
| Hard, muzzle | `tipR` +3 to +9 u; lean 8° to 25° |
| Snug (contacts) | the two support contacts each 0.25 to 1.0 u |
| Snug (whole gun) | median ≤ **3.0** u, P90 ≤ **6.0** u, max ≤ 8.0 u |
| Legs | ≤ 0.5 u standing, running and airborne; ≤ 6.5 u crouched (known limit, reported) |

**Why this still looks snug:**
- The gun touches the back at both prominent points, 0.25 to 1 u at the shoulder blade and the buttocks, in every pose. The eye reads
  contact there.
- The gap in between is the lumbar hollow under a straight object. A real slung rifle shows the same, and the hollow is covered by the
  gun's own width when seen from behind.
- At about 2.5 cm per unit, the median of 3 u is the thickness of a sling and clothing.
- What looked like floating in P13h was the rolled-on-edge gun (depth 6 to 8 u) and the dips into the body. Both are now hard failures.

### 3.5 Removing the KNOWN-FAIL mechanism and the P13h sling fields

- `CheckKnownFail` is deleted from `client/tf_player_anim_selftest.cpp:62-66` and `client/tf_weapons_selftest.cpp:62-...`. Every former
  KNOWN-FAIL check becomes a normal `Check` against §3.4 (§8.1 lists them). The `g_known` counter and the `KNOWN-FAIL P13i` print go.
- `SlingRow`'s `bladeShift` is retired: `SlingRow2` replaces `SlingRow` everywhere. The P13g `Placement` fallback rows stay.

### 3.6 Walk/run hysteresis

- New pure `tf_player_anim::PickGaitHysteresis( bool ducking, float speed2d, int airborneJump, Gait previous )`:
  - Run when `speed2d > kRunEnter` **150**, or when `previous == Run` and `speed2d > kRunLeave` **120**.
  - Otherwise the `PickGait` rules.
- The server's `SetAnimation` uses it with the gait it set on the previous call (`m_tfLastGait`, not saved; Idle after a spawn).
- `PickGait` and `kRunGaitSpeed` stay unchanged for the existing tests.
- **Values:** 150 is the AWP-zoomed top speed (the lowest "running" top speed); 120 is the walk-key speed (P11p). So the walk key always
  walks, sprinting always runs, and anything between keeps its state.

### 3.7 Client ALERT prints its text verbatim

- In `client/utils.cpp` `ALERT`, every `Con_Printf` call takes the formatted text as an argument: `Con_Printf( "%s", buffer )`,
  `Con_Printf( "^3Warning:^7 %s", buffer )`, `Con_Printf( "^1Error:^7 %s", buffer )`. No caller changes.
- The two TFBACK lines keep `%%`, which now prints a single `%`.
- This is an upstream PrimeXT bug. The commit carries `Original-fix:` and is offered upstream (TACTICAL_FORCE.md rule).

## 4. Database changes

None.

## 5. API changes

None. The network is unchanged.

## 6. Environment variables

None. Cvars unchanged (`tf_backweapon_debug 4` adds `deepBone=`, `theta=`, `contactA=`, `contactB=`; `tf_anim_debug` unchanged).

## 7. Files to create / change

Fork (`tf/p13i-back-fit-rework` from `tf-base-59`):
- `client/tf_back_fit.{h,cpp}`: `BuildProbes`, `RestOnProbes` (support line, standoff), `SolveSling2` (pose set), the posing of the set.
- `client/tf_back_weapon_draw.{h,cpp}`: the probe cache per (player model, weapon); the per-frame rest with smoothing; the solver command
  writes `SlingRow2`.
- `client/render/gl_studio_draw.cpp`: the back-entity root from `RestOnProbes`; the extended debug-4 line.
- `game_shared/weapons/tf_back_weapon.{h,cpp}`: `SlingRow2` table (eight rows from the solver), `SlingRow` removed.
- `game_shared/weapons/tf_player_anim.{h,cpp}`: `PickGaitHysteresis`, `kRunEnter`, `kRunLeave`; `server/player.{h,cpp}`: `m_tfLastGait`
  and the call.
- `client/utils.cpp`: `ALERT` fix.
- Self-tests (§8); `TACTICAL_FORCE.md` (the back-weapon section: probe rest, rows, criteria; the P12z section: gait hysteresis; the ALERT
  note).

hl: the gitlink to `tf-base-60`; `evidence/`.

## 8. Tests to define

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestProbeRest` | `RestOnProbes` on synthetic probe sets: flat (θ 0, every probe ≥ 0.5 u); a hump near the top (θ tilts outward, the hump probe at 0.5 u, no probe below); a hollow (contacts at both ends, the middle gap equals the hollow depth + 0.5); one probe (standoff only); no probes (fallback flag); NaN or inf inputs (rejected) |
| same | `TestSling2Rows` | every non-pistol registry weapon has a `SlingRow2`; `tipR` +3 to +9; `rollTrim` within ±10; `slide` within ±10; values finite. The arm sign: on synthetic bones, `tipR − 1` lowers the muzzle R by ≥ 0.9 u |
| same | `TestPickGaitHysteresis` | below 120 walk; above 150 run; between, keeps the previous (Walk stays Walk at 137, Run stays Run at 137); ducking and airborne rules as `PickGait`; a run that falls to 119 walks; a steady 137 never flips over 1 000 calls. Existing `TestPickGait` unchanged |
| `client/hud_style_selftest.cpp` (or the nearest client test file) | `TestAlertVerbatim` | `ALERT` with a message whose formatted text contains `%d`, `%s` and `%%` prints it verbatim, through a capture of `Con_Printf` in `TF_DEV_TESTS` builds |
| `client/tf_player_anim_selftest.cpp` | `TestSlingLive` (rewritten, §8.1) | for every primary's p_ model, the solver's row meets **every §3.4 criterion in every pose of the set**, using the per-frame rest. It prints the per-pose table (the E7 layout plus `deepBone`, `theta`, `contactA`/`contactB`, `depth`, `tipR`) |

**In-game evidence** (`tf_backweapon_debug 4`, USP in hand, the MP7 first):
- **Poses:** idle, walk, run, crouch, crouch-walk, jump, pitch −45 / +45, on `fy_dust_c11`.
- **Views:** single-player third person and a listen-server client B.
- **Per weapon:** settled prints in each pose; screenshots from behind and from the right side, standing and crouched.
- **Pass:** every printed pose meets §3.4.
- **Gait:** the `TFPANIM` gait log shows no walk/run flips at a steady speed between 120 and 150 (walk key, +speed).
- **ALERT:** a TFBACK line with `%` prints as text.

### 8.1 Existing tests that must change (BLOCKED until the human confirms)

| # | Test | Change | Why |
|---|---|---|---|
| 1 | `client/tf_player_anim_selftest.cpp:62-66` `CheckKnownFail` and its uses at `:689, :716, :720` (`TestSlingLive`) | delete `CheckKnownFail`; the three checks become `Check` against the §3.4 numbers (median ≤ 3, P90 ≤ 6, no penetration, flat, arms, head, stock, muzzle) | the human asked to remove the KNOWN-FAIL mechanism; the P13h numbers are replaced by §3.4 |
| 2 | `client/tf_weapons_selftest.cpp:62-...` `CheckKnownFail` and its use at `:1366` (`bladeShift < 0` for FAMAS, AUG, AR-10) | delete both; replaced by `TestSling2Rows` (the `tipR` range and the arm-sign test) | `bladeShift` is retired (§3.5) |
| 3 | the P13h `TestSlingRows` (`SlingRow` fields) | replaced by `TestSling2Rows` | `SlingRow` → `SlingRow2` |

## 9. Risks

- **R-1** The scapula probes on the clavicles move with the arms. In an extreme aim (pitch +45, arms raised) the gun tilts out further.
  It is still flat and not penetrating; if the median exceeds 3 u only in that pose, it is reported, not hidden.
- **R-2** The per-frame tilt may track an animation keyframe; the 0.05 s low-pass smoothing takes it out. The developer checks
  `theta=` for steps over 2° between frames.
- **R-3** 256 probes per weapon per player per frame: at most 32 × 256 point transforms. If a profile shows a cost, the probes are
  updated only for drawn back entities, which is already the case.
- **R-4** The crouched-thigh overlap (≤ 6.5 u, P13g R-4) is unchanged and reported.

## 10. Defaults chosen (the human asked for no questions)

| # | Default | Why |
|---|---|---|
| I1 | Per-frame rest on live skin probes (torso + clavicles), pivot at the stock, tilt about the width axis, fixed lateral and lean from the row | The blade dips come from skin that moves with the arms; resting on the live skin removes penetration in every pose without per-pose rows |
| I2 | Flat: the thin axis is always the back normal; roll only as a ±10° trim | The rolled guns (depth 6 to 8 u) were the visible "floating" |
| I3 | Muzzle target `tipR` +8 (≤ +9), stepped toward the spine for arm clearance, in the torso frame | Keeps the muzzle off the shoulder and fixes the arm-step sign |
| I4 | Rows solved across the full pose set by the committed in-client solver; hard criteria first, then the worst-pose P90 | Pose-robust; no hand edits |
| I5 | Criteria §3.4: no penetration, flat, arms, head and stock are hard; median ≤ 3, P90 ≤ 6, max ≤ 8 u | What a rigid gun over the lumbar hollow can reach (§2.4), still snug at the contacts |
| I6 | Walk/run hysteresis 120 / 150 u/s | No flicker; matches the walk-key and lowest running speeds |
| I7 | Client `ALERT` prints verbatim (`"%s"`) | Fixes every garbled line, not just the two TFBACK lines |

## 11. Contract (signatures only)

```cpp
// game_shared/weapons/tf_back_weapon.h
struct SlingRow2 { int weaponId; float tipR; float slide; bool flipLong; float rollTrim; };
const SlingRow2 *Sling2For( int weaponId );   int Sling2Count();   const SlingRow2 &Sling2At( int i );
constexpr float kTipRDefault = 8.0f, kTipRMax = 9.0f, kTipRMin = 3.0f, kRollTrimMax = 10.0f;
// client/tf_back_fit.h
struct Probe { int bone; Vec3 local; };
int  BuildProbes( const studiohdr_t *body, const matrix3x4 refBones[], const WeaponAxes &w, const SlingAnchors &a,
                  const tf_back_weapon::SlingRow2 &row, Probe *out, int maxOut );                          // max 256
struct Rest { float theta; float standoff; Vec3 contactA, contactB; bool valid; };
Rest RestOnProbes( const Probe *p, int n, const matrix3x4 bones[], const Vec3 &stock, const Vec3 &dirInBack, const Vec3 &normal,
                   float gapTarget );
bool SlingRoot2( const SlingAnchors &a, const matrix3x4 bones[], const WeaponAxes &w, const tf_back_weapon::SlingRow2 &row,
                 const Rest &rest, matrix3x4 &root );
tf_back_weapon::SlingRow2 SolveSling2( int weaponId, const studiohdr_t *body, const studiohdr_t *weapon, const PoseSet &poses,
                                       const SolveParams &params, SolveReport &report );
// game_shared/weapons/tf_player_anim.h
constexpr float kRunEnter = 150.0f, kRunLeave = 120.0f;
Gait PickGaitHysteresis( bool ducking, float speed2d, int airborneJump, Gait previous );
// client/utils.cpp
void ALERT( ALERT_TYPE level, char *szFmt, ... );   // unchanged signature; prints via Con_Printf( "%s", ... )
```

## 12. Done when

- **Confirmation:** the §8.1 changes are confirmed by the human.
- **Back fit:** all eight primaries meet §3.4 in every pose of the set, in the self-test and in game (single-player and listen-server
  view), with the MP7 first; screenshots attached; no KNOWN-FAIL left.
- **Leftovers:** no walk/run flicker; TFBACK lines print correctly.
- **Builds and tests:** the clean x64 build passes; no `Host_Error`.
- **Merge:** the fork is merged as `tf-base-60`; the hl PR bumps the gitlink with the evidence; `TACTICAL_FORCE.md` is updated.
