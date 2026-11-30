# P13g — Third-person reload poses (pistols, shotgun, timing) and the back-weapon fit: architecture design

- **Task:** P13g (`plans/2026-11-30_2026-12-04/p13g-reload-anim-back-fit/`). Given directly by the human on 2026-11-30 (relayed
  by the coordinator), with no product-owner pass. `description.txt` is a DRAFT written by the architect.
- **Feature ID:** none. Suggested F13.7.
- **Depends on:** P13f (`tf-base-56`), P13e, P13b-P13d, P12z, P12d, P12i. Lands as `tf-base-57`
  (branch `tf/p13g-reload-anim-back-fit` from `tf-base-56`; hl branch `features/p13g-reload-anim-back-fit`).
- **Status:** **ready.** The human asked for results, not questions, so every choice is a recorded default (§10). No existing
  self-test changes (§8.1). **Revised twice on 2026-11-30 (human changes, §13): the back weapon sits on the right half of the back on a
  line that runs from the right shoulder blade (muzzle up) down to the buttocks near the midline (stock), about 16° from the torso axis,
  and it hugs the back along its whole length.** The
  reload part (§3.1, §3.2) is unchanged.
- **Author:** architect agent, 2026-11-30. No production code. Measurements: studio readers in the session scratch folder,
  run on the dev-install copies under `dist\x64\tactical-force\models` (read only). They decode the sequence-0 / frame-0 poses
  exactly as the studio format defines them and use PrimeXT's `matrix3x4( origin, angles )` convention
  (`game_shared/matrix.h:273-353`).

## 1. Goal

Every weapon plays its third-person reload pose, timed to end exactly when the reload ends, and every primary on the back lies flat
against the back. All of it is verified by measurement, not by eye or by bounding boxes.

## 2. Findings (root causes)

### 2.1 Pistols (and the M3) play no third-person reload: two gaps

1. `CBaseWeaponContext::DefaultReload` (`game_shared/weapon_context.cpp:368-375`) calls `SetAnimation( PLAYER_RELOAD )` only when
   `tf_player_anim::ForClass( class )` returns a set with `reloadAnim`. `ForClass` has rows only for Rifle, MarksmanRifle, SniperRifle
   and SubmachineGun (`tf_player_anim.cpp:21-28`). **Pistol and Shotgun have no row, so `ForClass` returns nullptr and the pose is
   never requested.** The sequences exist in `terror.mdl`: `ref_reload_onehanded` / `crouch_reload_onehanded` (61 frames, 30 fps,
   2.000 s) and `ref_reload_shotgun` / `crouch_reload_shotgun` (76 frames, 30 fps, 2.500 s).
2. **The M3 never reaches `DefaultReload`.** Its shell-by-shell machine (`m3.cpp:98-171`, `tf_shotgun_reload`) starts from `Reload()`
   through `ApplyReload( Begin( … ))` and never calls `SetAnimation( PLAYER_RELOAD )`. The code comment at `m3.cpp:158` says
   "no third-person reload animation exists", which became untrue with P12z.

**Weapons with the gap:** HK USP, Colt Python (Pistol class, gap 1) and M3 (Shotgun, gaps 1 and 2). Every other weapon requests the
pose but has the timing gap of §2.2.

### 2.2 The reload pose never matches the reload time

`SetAnimation`'s `ACT_RELOAD` branch (`server/player.cpp:918-930`) plays the sequence at `framerate 1` (`ResetSequenceInfo`). The pose
is then held only while `!m_fSequenceFinished && m_fInReload` (`:961-964`), so it ends at whichever comes first: the end of the
sequence or the end of the reload. No weapon's reload time equals its sequence length:

| Weapon | Pose set | Sequence | Reload time | Today |
|---|---|---|---|---|
| HK USP | onehanded | 2.000 s | 2.70 s | **no pose** |
| Colt Python | onehanded | 2.000 s | 2.70 s | **no pose** |
| M3 | shotgun | 2.500 s | 0.55 + n × 0.45 + 1.0 (2.00 to 5.15 s) | **no pose** |
| AWP | ak47 | 3.000 s | 2.90 s | cut 0.10 s before the end |
| FAMAS G2 | ak47 | 3.000 s | 3.30 s | aim 0.30 s before the reload ends |
| AUG A2 | ak47 | 3.000 s | 3.30 s | 0.30 s early |
| AR-10 | ak47 | 3.000 s | 3.35 s | 0.35 s early |
| Dragunov | ak47 | 3.000 s | 3.50 s | 0.50 s early |
| MP7 | mp5 | 1.500 s | 2.63 s | 1.13 s early |
| P90 | carbine | 2.000 s | 3.40 s | 1.40 s early |

Two further defects:
- **A jump cuts the pose.** `ACT_HOP` keeps the upper-body sequence but sets `m_Activity = ACT_HOP`. On landing, `holdReload` requires
  `m_Activity == ACT_RELOAD`, so the aim pose replaces the reload.
- **The client cannot reproduce a scaled rate precisely.** The player delta sends `framerate` with multiplier 64
  (`game_dir/delta.lst:183`), a 1/64 step. For example 0.7407 is sent as 0.734 (+0.9 %, +25 ms on 2.7 s).

### 2.3 The back weapon stands out from the back: wrong rotation convention in the P13f rows

The P13f rows (`tf_back_weapon.cpp:38-55`) intend "each w_ model's flat Z axis points straight back, long axis diagonal up the back".
Measured through the renderer's own composition (`root = Bomb bone × matrix3x4( origin, angles )`, `gl_studio_draw.cpp:2418-2419`), **the
angle triples do not do that.** For example, the MP7 row maps the weapon's thin Z axis to (-0.64, 0.70, -0.32) in the player frame
(+x forward, +y left, +z up): 45° sideways, not straight back (-1, 0, 0). The AWP row maps it to (0.25, -0.41, -0.88), mostly
downwards. The weapons stand edge-on: their depth along the back normal is the width or the length of the gun, not its thickness.

| Weapon | Thin (Z) extent of the w_ mesh | Depth toward the back with the P13f row | Depth with correctly solved angles |
|---|---|---|---|
| AWP | 3.30 | **41.8** (crosses the body) | 3.30 |
| M3 | 2.49 | 33.6 | 2.49 |
| FAMAS G2 | 3.21 | 21.2 | 3.21 |
| AUG A2 | 3.19 | 13.0 | 3.19 |
| AR-10 | 4.02 | **40.4** (crosses the body) | 4.02 |
| **MP7** | 2.45 | **9.8**: the gun sticks out about 10 units from the back, which is what the human sees | 2.45 |
| P90 | 2.81 | 19.8 | 2.81 |
| Dragunov | 3.55 | **43.7** (crosses the body) | 3.55 |

The rows were validated only by placing each bounding-box centre 0.5 unit behind one constant plane (x = -11), not by the mesh.
So the error was invisible to the check: a box centre can sit on the plane while the box stands edge-on. Two smaller contributing
causes:
- **The plane x = -11 is the lower-back value.** Measured on the posed `terror.mdl` (standing, `ref_aim_onehanded` centre blend, legs
  `idle1`), the back is at about x = -11 only at hip height (z -1 to 7). Around the Bomb bone (z ≈ 11.6) it is several units further
  forward, and it moves with the spine and the aim blend. One constant plane in the player frame cannot describe it.
- **Coordinator's hypothesis (not a cause):** the MP7's sequence-0 box equals its mesh box exactly (min (-8.9, -9.7, -0.2), max
  (11.2, 2.5, 2.3), 2 871 vertices). The same holds for all eight w_ models, including the two p_-type ones (AWP, Dragunov). The MP7's
  TMP origin and 90° root bone are already in that pose. The box is right; the orientation is wrong.

The Bomb bone frame I decode (X = the player's right, Y = forward and down, Z = up and forward, origin about 5 units inside the back)
agrees with the developer's runtime `tf_backweapon_debug 2` log quoted in the P13f comment. So the measurement matches the game, and the
fault is in turning the intended orientation into PrimeXT's angle order: PITCH about Y, YAW about Z, ROLL about X, columns forward / left /
up.

## 3. Design

### 3.1 Reload pose for every weapon (fixes §2.1)

- New pure function `tf_player_anim::HasReloadPose( WeaponClass c )`: `ForClass( c ) ? ForClass( c )->reloadAnim : true`. Every class
  plays its reload pose. Pistol and Shotgun keep no `AnimSet` (they still use the deploy extension `onehanded` / `shotgun`), so the
  existing `ForClass( Pistol / Shotgun ) == nullptr` self-test stays as it is.
- The request moves out of `DefaultReload` into one helper, `CBaseWeaponContext::StartReloadPose( float duration )` (server only,
  `#ifndef CLIENT_DLL`). `DefaultReload` calls it with `fDelay` (its reload time). The M3 calls it from `Reload()` with its planned
  duration (§3.2).
- The stale M3 comment at `m3.cpp:158` is corrected.

### 3.2 Reload pose timed to the reload (fixes §2.2)

**Pure maths** (`game_shared/weapons/tf_player_anim.{h,cpp}`):
- `float SequenceSeconds( int numframes, float fps )` returns `( numframes - 1 ) / fps`, the same definition as
  `tf_shoot_anim::FrameLength`. It returns 0 for `numframes < 2` or `fps <= 0`.
- `float ReloadFramerate( float sequenceSeconds, float duration )` returns `sequenceSeconds / duration`, clamped to
  [`kMinReloadRate` 0.1, `kMaxReloadRate` 10]. It returns 1 for a non-positive or non-finite input.
- `float RetimeFramerate( float frame256, float sequenceSeconds, float remaining )` scales the rest of the sequence
  (`( 1 - frame256 / 256 ) × sequenceSeconds`) to `remaining`, with the same clamps. `remaining <= 0` gives `kMaxReloadRate`.

**Shotgun plan** (`game_shared/weapons/tf_shotgun_reload.h`):
- `float PlannedDuration( int clip, int maxClip, int reserve, const Timing &t )` returns `t.start + n × t.insert + t.after`, where
  `n = min( maxClip - clip, reserve )` and n ≥ 1 (`CanStart` guarantees it).
- `t.after` is the after_reload phase (`M3_AFTER_RELOAD_TIME` 1.0 s). The pose covers the whole visible reload, including the pump.

**Player side** (`server/player.{h,cpp}`):
- New member `float m_flTfReloadPoseEnd`, not saved: a load returns to the aim pose. It is 0 when no pose is held.
- `void TF_StartReloadPose( float duration )`:
  1. Sets `m_flTfReloadPoseEnd = gpGlobals->time + duration`.
  2. Calls `SetAnimation( PLAYER_RELOAD )`.
  3. If the sequence was found, sets `pev->framerate = ReloadFramerate( SequenceSeconds( seq ), duration )` **after**
     `ResetSequenceInfo` (which resets the rate to 1).
  4. Logs at `developer 2`: `TFPANIM reload start seq=<name> rate=<r> duration=<d> weapon=<id>`.
- `void TF_RetimeReloadPose( float remaining )`: if a pose is held, sets `m_flTfReloadPoseEnd = time + remaining` and
  `pev->framerate = RetimeFramerate( pev->frame, seqSeconds, remaining )`, and logs `TFPANIM reload retime`.
- `void TF_EndReloadPose( const char *why )`: clears `m_flTfReloadPoseEnd`. The next `SetAnimation` plays the aim pose. It logs
  `TFPANIM reload end why=<done|cancel|death> t=<elapsed>`.
- In `SetAnimation`, the hold rule becomes `holdReload = ( m_flTfReloadPoseEnd > gpGlobals->time )`; the activity and
  `m_fInReload` are no longer required. When the hold expires: `TF_EndReloadPose( "done" )`, then the aim pose.
- After an `ACT_HOP` / `ACT_LEAP` landing, if the hold is still active, keep the current sequence and set `m_Activity = ACT_RELOAD`.
  Keep `pev->framerate` (fixes the jump cut).
- A duck or stand change during the pose keeps the sequence chosen at the start (CS behaviour).

**Callers:**
- `DefaultReload` calls `StartReloadPose( fDelay )`. This covers tactical and empty reloads alike: every TF weapon has one reload
  time for both (FAMAS, AUG and AR-10 use one sequence for both; USP, Colt and AWP use one time).
- The M3:
  - `Reload()` calls `StartReloadPose( PlannedDuration( … ))`.
  - When `ApplyReload` enters the `After` phase **for any reason** (all shells in, reserve exhausted, Fire pressed), it calls
    `TF_RetimeReloadPose( M3_AFTER_RELOAD_TIME )`, so the pose ends with the pump. In the normal case this changes nothing, because
    the plan already ended there.
  - When `after_reload` finishes, the pose ends at the same moment.
- **Cancel:** `Holster`, `DefaultDeploy`, the M3's reload stop (`m3.cpp:66-82`), death (`Killed`), `TF_DropItem` and the `give`
  swap call `TF_EndReloadPose( "cancel" )` / `( "death" )`.

**Network precision:** in `game_dir/delta.lst`, `entity_state_player_t`, change `framerate` from `31, 64.0` to **`31, 256.0`**. The
step is then 1/256 (error at most 0.2 % at the slowest rate, at most 7 ms on 3.5 s), and the range stays far beyond ±10.
`entity_state_t` (line 108) is unchanged.

Resulting rates (standing and crouched sequences have the same frame counts):

| Weapon | Rate | | Weapon | Rate |
|---|---|---|---|---|
| HK USP, Colt Python | 0.7407 | | AR-10 | 0.8955 |
| AWP | 1.0345 | | Dragunov | 0.8571 |
| FAMAS G2, AUG A2 | 0.9091 | | MP7 | 0.5703 |
| P90 | 0.5882 | | M3 | 2.5 / (1.55 + 0.45 n): n = 1 gives 1.2500, n = 8 gives 0.4854 |

### 3.3 Back-weapon fit, measured on the meshes (fixes §2.3)

**Measure first, then fit, all from runtime data.** New pure module `client/tf_back_fit.{h,cpp}` (no engine calls; it takes studio
headers and bone matrices):
- `Pose`: the CPU-skinned vertices of a studio model. Bodypart submodel 0 of each part; each vertex is transformed by its bone's
  matrix. For the body, only the torso bones are used: Pelvis, Spine..Spine3, Neck, both Clavicles, Bomb.
- `BackPlane FitBack( bodyTorso, anchor )`: takes the torso vertices behind the spine line within a window around the anchor
  (±8 units laterally, -10 to +14 units vertically in the anchor's up direction). Their back-most layer is the vertices within 1.5
  units of the minimum along the anchor's backward axis. A least-squares plane is fitted to them, and the result is the outward
  normal **N** and a point.
- **The body surface is measured on the skinned triangles, not on vertices.** `terror.mdl` is low-poly, so a 1.5-unit vertex grid
  sometimes picks up a front-surface vertex and reports gaps up to 10 units too large (found while checking this revision).
  - `SurfaceMap Rasterize( body, bones, boneSet, back )`: every triangle whose three vertices belong to `boneSet` is rasterised into a
    0.5-unit (T, R) grid. Each cell keeps the largest N, the back-most skin. The torso set is used for the gap and the head set
    (`Bip01 Head`, `Bip01 Neck`) for the head check.
- `Fit Measure( weaponVerts, surface, back )`, all in units along N, over the weapon's footprint cells between the hip line and the
  shoulder line + 2 (the inner face is the lowest weapon N per cell):
  - `gapMin` (negative means penetration); `gapMed`; `gapP90`; `gapMax`.
  - `depth`: the weapon's extent along N.
  - `contact`: the fraction of the weapon's footprint cells in that band that lie over the torso.
  - `leanDeg`: the angle of the long axis from T, toward the spine.
  - `tipR` / `stockR`: the lateral positions of the muzzle tip and the stock end.
  - `headClip`: the most negative gap against the head surface; 0 when clear.
  - The knee and head-top margins.
- **Back frame** `BackFrame BackAxes( bones )`, computed per pose:
  - **T** (torso vertical, up the back): the direction `Bip01 Spine1` → `Bip01 Neck`, made orthogonal to N. It is the upper-back axis.
    Pelvis → Neck is not used, because a crouch bends the spine below Spine2 and tilts that line by 14.5° against the Bomb bone
    (measured). Upper-back drift against Bomb is 0° standing, running and jumping.
  - **R**: the player's right, `T × N` (equal to the Bomb X axis to within the fit).
  - **Spine line**: the plane through the Bomb origin spanned by T and N. "Right half" means R > 0 from it.
- **Weapon axes from the mesh, not the box** `WeaponAxes PrincipalAxes( w_ verts )`:
  - Thin axis = native Z (all eight w_ models are flat in Z: 2.4 to 4.0 units).
  - Long axis = the principal axis of the vertices in the native XY plane (2×2 covariance, closed form).
    **Measured:** several w_ models lie diagonally in their own plane, so the box axes are not the gun's axes. In-plane angles: AWP −80.8°,
    M3 −53.4°, FAMAS +32.6°, AUG −14.5°, AR-10 −59.7°, MP7 −2.3°, P90 −59.4°, Dragunov −72.6°. The M3's box is 30 × 34 units, but the gun is
    42.5 × 7.9 along its own axes.
  - **Muzzle end:** the end of the long axis whose last 15 % of vertices has the smaller cross-section along the width axis (the barrel is
    narrower than the stock). A per-row `flipLong` (default false) overrides it after the screenshot review.
- `Placement Solve( anchor, verts, back, params )` (all inputs from the current pose):
  - **Sling line Λ** (human correction 2026-11-30: the **stock** leans toward the butt, not the barrel toward the head), through two
    points measured on the posed body. Both are the back's **most prominent** skin points, so the gun rests on them by construction:
    - **B**, the right shoulder blade: the back-most skin point (largest N, triangle surface) in the window T ∈ [shoulder line − 8,
      shoulder line], R ∈ [+4, +9] u right of the spine line.
    - **S**, the buttocks: the back-most pelvis skin point in the window T ∈ [hip line − 7, hip line], |R| ≤ `kButtLateral 2` u (near the
      midline).
    - The lean = the angle of Λ from T = atan( (B.R − S.R) / (B.T − S.T) ). Expected about 16° (B ≈ 7 u right at the shoulder line 13.8,
      S ≈ 1 u right at about −7; atan( 6 / 21 ) = 15.9°). It is clamped to [`kLeanMin 8`, `kLeanMax 25`]°.
  - **Orientation:** the long axis lies along Λ, in the back's tangent plane, **muzzle up behind the right shoulder** (toward B), **stock
    down at the butt** (toward S). It runs from top-right to bottom-centre: not vertical, and not the old hip-to-opposite-shoulder
    diagonal. The thin axis is along the local back normal, so the gun is flat on the back.
  - **Resting, not floating:**
    - `Solve` tilts the gun about its width axis and rolls it about its long axis, in 0.5° steps within ±12°, and keeps the pose that
      gives the smallest `gapP90` after the depth step (below).
    - This makes the inner face rest on the most prominent points under its footprint (shoulder blade, lower back) instead of one
      point. Even where the back curves, the gun lies along its convex hull.
  - **Position along Λ:**
    1. Start with the stock end on S, at the butt.
    2. Slide **down** Λ until the top end is ≤ `head top + kHeadOver 4` (long guns: the muzzle stays a hand's width above the right
       shoulder at most).
    3. Then slide up Λ if needed so that the bottom end is ≥ `knee line + kKneeClear 2`. The head-top rule wins if both cannot hold.
    4. Then slide down in 1-u steps until `headClip ≥ −0.5` in every shown pose (the muzzle is beside the head, so this rarely acts);
       at most 12 u.
    - Short guns (MP7, P90: 20 to 23 u) span the lower back to the shoulder blade, with the stock at the butt and the muzzle behind the
      right shoulder blade. Long guns (42 to 47 u) start just below the butt and end above the right shoulder.
  - **Right arm:** the muzzle end passes the right shoulder, so if the right-arm clip (clavicle, upper arm) is over 0.5 u in any shown pose,
    B moves 0.5 u toward the spine at a time (less lean), down to the `kLeanMin` limit. The stock stays at S.
  - **Buttocks and legs:** the stock rests on the buttocks (pelvis skin, part of the torso surface, so the hug applies to it). The thighs
    are checked separately (crouched especially, see the criteria).
  - The lines are measured on the posed body along T: the shoulder line is the higher clavicle origin, the hip line the pelvis origin, the
    knee line the higher calf origin, the neck line the `Bip01 Neck` origin, and the head top the highest `Bip01 Head` skin vertex.
  - **Depth:** move along N until `gapMin == kGapTarget 0.5` over the whole footprint (head included).
  - **Output:** expressed in the Bomb frame, so the weapon still moves with the upper back. The angles come from the inverse of PrimeXT's
    `matrix3x4( origin, angles )`: pitch = −asin(f.z), yaw = atan2(f.y, f.x), roll = atan2(left.z, up.z).
  - A pure `AxesOf( const Placement & )` reproduces the `matrix3x4` construction. A self-test checks that `Solve` and `AxesOf` agree,
    which guards against the P13f bug class.
- **Limb clearance** `Clearance Limbs( weaponVerts, body, bones, back )`:
  - The weapon's oriented box in (T, R, N) is tested against the skin vertices of the right arm (`R Clavicle`, `R UpperArm`,
    `R Forearm`, `R Hand` and the fingers) and both legs (`Thigh`, `Calf`).
  - It returns the number of limb vertices inside the box and the deepest one (units), per limb group.

**Tools in the client** (`client/tf_back_weapon_draw.cpp`, using the bone matrices of the current frame in the renderer hook):
- `tf_backweapon_debug 4`, once a second per drawn back weapon: `TFBACK fit id=<id> pose=<seq> gapMin=<u> gapMax=<u> depth=<u>
  contact=<%> vert=<deg> lat=<u> left=<u> right=<u> top-head=<u> bottom-knee=<u> arm=<n>/<u> leg=<n>/<u>`.
- `tf_dev_backweapon_solve` (`TF_DEV_TESTS` only): for the weapon on the local player's back, in the current pose, runs `Solve` with the
  §10 defaults and prints the new row as C++ (`{ WEAPON_X, { ox, oy, oz }, { p, y, r } },`). It also applies the row as the P13e dev
  override so it can be checked at once.

**New rows:**
- The developer solves all eight in the **reference pose**: standing still, legs `idle1`, holding the HK USP (upper body
  `ref_aim_onehanded`), view pitch 0, `thirdperson`.
- The checks then run in **the poses the human actually sees**, all with a pistol in hand: idle, walk, run (5 cycle frames), crouch idle,
  crouch-walk (3 frames), jump (3 frames), and view pitch −45 / 0 / +45.
- The rows are pasted into `tf_back_weapon.cpp`, replacing the P13f values and the uncommitted vertical rows. The default row is the
  MP7's, and the comment block explains the method (line from the right shoulder blade to the butt, muzzle up, stock toward the spine,
  resting on the back's most prominent points).
- A back weapon is only shown while another weapon is in hand. The poses that matter are therefore the pistol ones (`onehanded`,
  `ref_`/`crouch_`) and the empty-handed one. The rifle poses (`ak47`) never carry a back weapon.

**Why the human still sees a floating gun** (my triangle measurements plus the developer's in-game ones):
- **What the human saw:** the developer's WIP vertical rows, copied into `dist\x64\tactical-force\bin` (the DLL of 11:11 is newer
  than the rows of 10:56), not merged code.
- **The rows are wrong, not the back:**
  - Statically, the WIP rows touch the body at one point (1 to 3 u) and stand **7 to 12 u off at the median, 12 to 17 u at the far
    end**, in idle, run and crouch alike.
  - The right half of the back is smooth along its slope: its back-most skin varies by only 1.3 u from the hip to the shoulder, so a
    flat gun laid on it would hug it.
  - In game, the developer measured the same build: in an eight-weapon run only the MP7 landed. The other seven read depth 5 to 13 u
    with a negative `gapMin` (AWP −1.4, Dragunov −1.8), while the **AWP solved alone measured right** (gapMin 0.5, depth 3.3, 0 to 1.4°
    from vertical).
  - So the solve method works in isolation, but the rows of a multi-weapon session were spoiled by **state that carries over from one
    weapon to the next** (see "Sequence-dependent results" below). The acceptance check (`gapMin` only) could not see it, because one
    point at 0.5 u passes while the rest of the gun floats.
- **The pose is not the cause:** the gaps change by only 0 to 2 u between idle and running (developer, evidence `E3-p13f-rows-measured.txt`).
- **The fixes:**
  - the sequence-dependence fixes below;
  - whole-gun criteria (`gapMed`, `gapP90`);
  - the tangent-plane orientation and the tilt and roll rest step (the gun lies on the back's most prominent points);
  - checks in the poses the human sees.

**Sequence-dependent results: causes to check and fix first** (read from branch `tf/p13g-reload-anim-back-fit`, commit `4b94928`):
1. **The dev override is global and sticky.** `tf_dev_backweapon_ofs` / `tf_dev_backweapon_ang` "override every back weapon while set"
   (`client/tf_back_weapon_draw.cpp` `TF_BackWeapon_GetPlacement`). A row solved and tried through these cvars for one weapon is then
   applied to every following weapon, which is edge-on for any weapon whose principal axis differs.
   - **Fix:** a third cvar `tf_dev_backweapon_id` (the weapon id the override applies to; the solve command sets it); the override is
     ignored for every other id and cleared on map change.
   - This alone explains "MP7 first, then only the MP7 lands".
2. **A model swap leaks the renderer instance.** On a weapon change the persistent slot sets `modelhandle = INVALID_HANDLE` without
   `DestroyInstance` (`tf_back_weapon_draw.cpp:150-155`), so every swap leaves an orphan `ModelInstance_t` whose `m_pEntity` still
   points at the same `g_backEnts[i]`. Any pass that walks the instances (lighting, shadows, decals) can use the old model's bones.
   - **Fix:** a renderer call `R_StudioReleaseEntityInstance( cl_entity_t * )` (calls `DestroyInstance`) used on every model change and
     at `VidInit`.
3. **The bone cache key has no model.** `CheckBoneCache` (`gl_studio_draw.cpp:1086-1150`) compares frame, sequence, root transform,
   blending, controllers and pose parameters, but not the model. With causes 1 and 2 fixed it is harmless, but the back entity must not
   rely on it.
   - **Fix:** the back-entity branch clears `bonecache.frame` (sets −999, as the decal code does) when the slot's model changes.
4. **The debug-4 measurement shares statics:** one `s_dbg4` timer and fixed buffers `s_body` / `s_weap` for every back entity, and an
   explicit `StudioSetupBones()` before the normal one.
   - **Fix:** the timer per slot; the measurement taken only after the new model has been drawn for 2 frames (no first frame after a
     swap); the buffers kept but filled per call.
5. **Per-model assumptions:** the AWP and Dragunov w_ are p_-type models (13 bones; the AWP's root bone is 45.6 u from the origin).
   Every computation must use the posed mesh (bones × vertices), never the model origin, bone 0 or an attachment.
   - **Check:** `PrincipalAxes` and `Measure` take skinned vertices only (a self-test with a synthetic offset root).

**Order check (required evidence):** one session, all eight weapons, in two orders:
- AWP, M3, FAMAS, AUG, AR-10, MP7, P90, Dragunov;
- then the reverse, then a shuffle that starts with the MP7.

For each weapon, `give` it, switch to the USP, wait 2 s, and log `TFBACK fit` with the final rows (from the row table, not the override
cvars). Every weapon's numbers must match across the three orders within 0.2 u (gaps, depth) and 0.5° (lean), and must match a
single-weapon session.

**What my static checks still tell the developer** (`terror.mdl` triangles, decoded poses; the runtime solve is authoritative):
- **Reference lines** (T): knee −15.9, hip −4.2, shoulder 13.8, neck 13.7, head top 28.5. The right half of the back is smooth to 1.3 u
  along its slope.
- **Resting on the hull works:** in an earlier test of the rest step, the median whole-gun gap fell to 1.7 to 3.1 u (from 7 to 12 u with
  the WIP rows), with the 90th percentile at 2.7 to 6.0 u from the guns' own side profiles.
- **Head:** with the earlier head-ward lean, the crouched head reached the long guns' muzzles (up to 3.2 u). With the muzzle now out behind
  the right shoulder (about +12 u right at the top of a 45-u gun), the head is expected clear, but `headClip` stays in the criteria.
- **New risks for the developer to watch:**
  - the muzzle end near the right clavicle and upper arm (the arm rule above);
  - the stock on the buttocks when crouched (the crouched thighs come back; known limit R-4).
  - I did not re-run the static solve for this geometry.

**Measurable "close" check** (the developer runs it in game for all eight primaries, the **MP7 first**, logs under `evidence/`):

| Pose set | Criterion |
|---|---|
| Reference pose | **Hug:** −0.5 ≤ `gapMin` ≤ 1.0 u, **`gapMed` ≤ 2.0 u, `gapP90` ≤ 4.0 u**. `depth` ≤ the weapon's thin extent + 0.5 u (AWP 3.8, M3 3.0, FAMAS 3.7, AUG 3.7, AR-10 4.5, MP7 3.0, P90 3.3, Dragunov 4.1). `contact` ≥ 60 %. **Lean:** `leanDeg` within 2° of the solved Λ angle and between 8° and 25°, **stock toward the spine** (the stock end is nearer the spine line than the muzzle end). **Muzzle behind the right shoulder:** `tipR` between +4 and +13 u (right of the head, never past the outer edge of the right shoulder). **Stock at the butt:** `stockR` between −2 and +3 u, and the stock end within 3 u of S along T. **Right half:** the centre is right of the spine. Top ≤ head top + 4 u; bottom ≥ knee line |
| Every shown pose (idle, walk, run × 5 frames, crouch idle, crouch-walk × 3, jump × 3, pitch −45 / +45) | −1.5 ≤ `gapMin` ≤ 2.0 u; `gapMed` ≤ 3.0 u; `gapP90` ≤ 6.0 u; **`headClip` ≥ −0.5 u**; right-arm clip ≤ 0.5 u (clavicle and upper arm, the muzzle end); buttocks: the stock's `gapMin` ≥ −0.5 u (it rests on, never inside, the pelvis skin); leg clip ≤ 0.5 u standing, running and airborne, and ≤ 6.5 u crouched (known limit R-4, reported) |

Plus third-person screenshots per weapon from behind, from the right side and from above-behind in the reference pose, and a crouched side
view of the MP7, the AR-10 and the Dragunov.

## 4. Database changes

None.

## 5. API changes

None (no HTTP API). Network: `game_dir/delta.lst` `entity_state_player_t.framerate` multiplier 64 becomes 256 (§3.2). There are no
new fields. `iuser4` stays the back weapon id.

## 6. Environment variables

None. Cvars: `tf_backweapon_debug` gains level 4 (client, not archived). New dev-only command `tf_dev_backweapon_solve`
(`TF_DEV_TESTS`).

## 7. Files to create / change

Fork (`tf/p13g-reload-anim-back-fit` from `tf-base-56`):
- `game_shared/weapons/tf_player_anim.{h,cpp}`: `HasReloadPose`, `SequenceSeconds`, `ReloadFramerate`, `RetimeFramerate`, rate clamps.
- `game_shared/weapons/tf_shotgun_reload.h`: `PlannedDuration`.
- `game_shared/weapon_context.{h,cpp}`: `StartReloadPose`, `EndReloadPose`; `DefaultReload` uses them; `Holster` / `DefaultDeploy`
  cancel the pose.
- `game_shared/weapons/m3.cpp`: pose start, retime on entering After, cancel on stop; the comment at `:158` corrected.
- `server/player.{h,cpp}`: `m_flTfReloadPoseEnd`, `TF_StartReloadPose`, `TF_RetimeReloadPose`, `TF_EndReloadPose`, the hold rule, the
  landing rule, cancel on death / drop / give.
- `game_dir/delta.lst`: the player `framerate` multiplier.
- `client/tf_back_fit.{h,cpp}` (new), `client/tf_back_weapon_draw.cpp` (debug level 4 and the solve command),
  `client/render/gl_studio_draw.cpp` (pass the frame's bone matrices to the measurement; no behaviour change when debug is off).
- `game_shared/weapons/tf_back_weapon.cpp`: the eight solved rows, the default row (= the MP7 row) and the dev-primary row; the method
  comment.
- CMake lists; `TACTICAL_FORCE.md` (P12z section: every class has a reload pose, timed; P13e section: the fit method and the "close"
  check).

hl: the gitlink to `tf-base-57`; `evidence/` (logs, screenshots, the solve output).

## 8. Tests to define

| File | Function | Covers |
|---|---|---|
| `client/tf_player_anim_selftest.cpp` | `TestReloadPoseClasses` | `HasReloadPose` is true for all six classes; `ForClass( Pistol / Shotgun )` is still nullptr; `Resolve` gives `onehanded` / `shotgun` for them |
| same | `TestReloadRate` | `SequenceSeconds( 61, 30 ) == 2.0`; `ReloadFramerate` for every row of the §3.2 table (±1e-4); clamps at 0.1 and 10; 1 for 0, negative, NaN and inf durations; `RetimeFramerate` at frame 0 / 128 / 255 / 256 and remaining ≤ 0 |
| same | `TestReloadRateLive` (SKIP without `terror.mdl`) | for every registry weapon (deploy extension and reload time from the weapon's header constants), `ref_reload_<ext>` and `crouch_reload_<ext>` exist, and `SequenceSeconds( seq ) / rate` equals the reload time ±0.001 s. With the 1/256 network step, the client-side duration is within 0.5 % |
| same | `TestReloadPoseSimulation` | a frame loop (dt 1/100, 1/60, 1/30) advancing the frame by `rate × 256 / seqSeconds × dt` reaches 256 within one step of the reload time. An M3 simulation (clip 0, 3 and 7; reserve 0 to 10; Fire at the 2nd insert; reserve running out) ends the pose within one step of the end of `after_reload` |
| `client/tf_weapons_selftest.cpp` | `TestShotgunPlan` | `PlannedDuration` for clip 0..7 × reserve 1..10 equals `0.55 + min( 8 − clip, reserve ) × 0.45 + 1.0` |
| `client/tf_weapons_selftest.cpp` | `TestBackOverrideScope` | the dev override applies only to `tf_dev_backweapon_id` (another id gets its table row); clearing the id disables it; the slot's model change requests an instance release (a counter in the draw module) and resets the bone cache frame |
| `client/tf_weapons_selftest.cpp` | `TestBackFitMath` | `AxesOf` reproduces `matrix3x4( origin, angles )` for 50 seeded angle triples (all four constructor branches: roll, pitch-only, yaw-only, zero); `Solve` followed by `AxesOf` maps the thin axis to the local back normal, the long axis to the line Λ (muzzle toward B at the right shoulder blade, stock toward S at the butt) and the lean to atan( ΔR / ΔT ) within 0.5°, clamped to [8, 25]°; `ProminentPoint` returns the back-most surface cell inside a window (synthetic surfaces with one bump inside and one outside the window); `Rasterize` on two synthetic triangles returns the interpolated back-most N per cell, ignores triangles outside the bone set and never takes a front face; `Measure` on a plate tilted 30° against a flat synthetic back reports a large `gapMed` (the P13f / vertical-row failure) and on a plate laid on the back reports `gapMed` ≤ 0.6; the tilt and roll rest step on a synthetic two-bump back touches both bumps; `PrincipalAxes` on synthetic rotated plates (0°, ±30°, ±80°) recovers the in-plane angle within 0.5° and picks the narrow end as the muzzle; the lateral rule (start at max( 4.5, 0.5 + half-width ), step 0.5 toward the spine while a synthetic arm box clips, stop at 2 u right) and the vertical rule (centre at mid-torso, raise to knee + 2, head cap + 4, head rule wins) on synthetic lines; `Limbs` counts vertices inside a box and reports the depth; `Measure` on synthetic boxes (a 3-unit plate 0.5 u behind a plane gives gapMin 0.5 and depth 3; a tilted plate gives the right depth; no overlap gives NaN-safe results) |
| `client/tf_player_anim_selftest.cpp` | `TestBackFitLive` (SKIP if `terror.mdl` or a w_ model is missing) | Poses `terror.mdl` in the reference pose with the shared `CStudioBoneSetup` (`game_shared/bs_defs.h`), the same code the renderer uses. For each of the eight rows it skins the w_ model and asserts the reference-pose criteria of §3.3 (gapMin, gapMed, gapP90, depth, contact, lean, tipR, stockR, head and knee lines). It also poses the shown-pose set (§3.3) and asserts the per-pose criteria, headClip ≥ −0.5 and right-arm clip ≤ 0.5 u included. It also runs the solve for all eight weapons in three orders (the order check of §3.3) on the same posed body and asserts identical rows (bit-exact: the solve is pure), and a synthetic w_ with its root bone offset by 45 u solves to the same placed mesh as the same mesh at the origin. It prints `TFBACK fit` lines for the evidence |

The existing `TestBackWeapon` (every non-pistol weapon has a row; values finite; tag; anchor chain) and `TestBackAnchor` stay as they are
and keep passing.

**Smoke** (logged, `evidence/`):
- `thirdperson` in SP on `fy_dust_c11`: for every weapon, a tactical and an empty reload. Each logs
  `TFPANIM reload start … rate=` and `TFPANIM reload end why=done t=`, with `t` equal to the reload time ±0.05 s.
- M3: a full reload, a partial one (3 shells, reserve 3), and one interrupted by Fire.
- A reload while crouched, a jump during a reload (the pose survives the landing), and a switch during a reload
  (`why=cancel` at once).
- Listen server with a second client: client B sees A's USP and M3 reloads with the same timing as A's server log; a
  recording of one MP7 reload as seen from B.
- Back fit: the §3.3 pose set with `tf_backweapon_debug 4` for the eight primaries, MP7 first, plus the screenshots.
- No `Host_Error`.

### 8.1 Existing tests that must change

**None.** The pistol and shotgun fix goes through the new `HasReloadPose` rather than new `ForClass` rows, so the existing
`ForClass( Pistol / Shotgun ) == nullptr` check stays valid. The row values are not pinned by any existing test.

## 9. Risks

- **R-1** The 9-way aim blends move the spine, so the fit is solved in one reference pose and checked in the others with looser bounds
  (§3.3). If a pose fails the loose bound, it is reported in the PR with the measured numbers: no per-pose placement in P13g.
- **R-2** Rates below 0.5 (an M3 eight-shell reload, 0.485) make the shotgun gesture look slow. It is accepted: the human asked that
  the animation match the reload time.
- **R-3** The w_ models' muzzle end is not marked. The narrow-end rule (§3.3) picks it, and a per-row `flipLong` (default false) corrects a
  wrong pick after the screenshot review. The correction is recorded in the PR.
- **R-5** The muzzle end passes the right shoulder: it may touch the right clavicle or upper arm in the pistol aim pose (the arm rule
  reduces the lean). The stock rests on the buttocks, which move back when crouched (R-4). Both are measured in every shown pose and
  reported per weapon.
- **R-4** Crouched, a gun that hangs past the hip intersects the thighs (2.6 to 6.2 u measured statically). It is an accepted known
  limit with the 6.5-u bound of §3.3, because the human asked for a vertical sling. It is reported per weapon in the PR and in
  `TACTICAL_FORCE.md`.

## 10. Defaults chosen (the human asked for no questions)

| # | Default | Why |
|---|---|---|
| G1 | Every weapon class has a reload pose; pistols use `onehanded`, the M3 `shotgun` | The sequences exist in `terror.mdl`; CS plays them |
| G2 | The pose lasts exactly the weapon's reload time (`fDelay`); the M3 pose covers start + inserts + after_reload, retimed when after_reload begins early | "Player reload animation must match reload time of weapon" |
| G3 | A cancelled reload ends the pose at once; a jump keeps it; a duck change keeps the start sequence | No gesture without a reload; CS behaviour |
| G4 | Player `framerate` network multiplier 256 | Precision for scaled rates |
| G5 | Back-fit target: weapon flat on the back, contact gap 0.5 u (accepted −0.5 to 1.0) in the reference pose | "Attached closely"; a small positive gap avoids clipping through the body under skinning noise |
| G6 | **Line from the right shoulder blade to the butt (human changes 2026-11-30: diagonal, then vertical, then "barrel toward the head", finally "the stock of the weapon must lean toward to player's model butt"):** on the right side of the back, muzzle up behind the right shoulder, stock down at the buttocks near the midline; lean ≈ 16° from the torso axis (clamped 8° to 25°); flat on the back's tangent plane, through the two most prominent back points (shoulder blade, buttocks) | The human's final words. Using the two most prominent points as the line's anchors makes the gun rest on the back where it actually sticks out, instead of touching at one point |
| G8 | Lateral: set by the line (muzzle tip +4 to +13 u right, stock −2 to +3 u); if the right arm clips, B moves 0.5 u toward the spine at a time (less lean), down to 8° | The muzzle sits behind the right shoulder, the stock at the centre of the butt |
| G9 | Position along the line: stock end on S; slide down until top ≤ head top + 4 u; bottom ≥ knee + 2 u (the head rule wins); then slide down until the head is clear in every shown pose | Short guns span the butt to the shoulder blade; long guns overhang above the right shoulder by at most 4 u over the head top |
| G10 | Long axis = in-plane principal axis of the w_ mesh; muzzle = the narrower end (overridable per row) | Measured: several w_ models lie diagonally in their own plane, so a box axis would tilt the gun up to 80° |
| G11 | Torso vertical axis T = Spine1 → Neck, orthogonal to the back normal | Pelvis → Neck tilts 14.5° against the anchor when crouched (measured); the upper back is what the weapon rests on |
| G12 | Hug criterion on the whole gun: median gap ≤ 2 u and 90th percentile ≤ 4 u (reference), ≤ 3 / 6 u in every shown pose; the surface from skinned triangles | "The weapon is like floating": a one-point gap check passed while the rest of the gun stood 7 to 17 u off |
| G7 | Reference pose: standing, `ref_aim_onehanded` (USP in hand), pitch 0, legs `idle1` | The pose in which the human inspected the MP7, and the commonest one with a back weapon |

## 11. Contract (signatures only)

```cpp
// game_shared/weapons/tf_player_anim.h
constexpr float kMinReloadRate = 0.1f, kMaxReloadRate = 10.0f;
bool  HasReloadPose( tf_weapon_registry::WeaponClass c );
float SequenceSeconds( int numframes, float fps );
float ReloadFramerate( float sequenceSeconds, float duration );
float RetimeFramerate( float frame256, float sequenceSeconds, float remaining );
// game_shared/weapons/tf_shotgun_reload.h
float PlannedDuration( int clip, int maxClip, int reserve, const Timing &t );
// game_shared/weapon_context.h (server half only)
void CBaseWeaponContext::StartReloadPose( float duration );
void CBaseWeaponContext::EndReloadPose( const char *why );
// server/player.h
float m_flTfReloadPoseEnd;  // not saved
void TF_StartReloadPose( float duration );
void TF_RetimeReloadPose( float remaining );
void TF_EndReloadPose( const char *why );
// client/tf_back_fit.h
namespace tf_back_fit {
struct Vec3 { float x, y, z; };
struct BackPlane { Vec3 normal; Vec3 point; bool valid; };
struct Fit { float gapMin, gapMed, gapP90, gapMax, depth, contact, leanDeg, tipR, stockR, stockGap, headClip, armClip, topMinusHead, bottomMinusKnee; };
Vec3 ProminentPoint( const SurfaceMap &surface, float tMin, float tMax, float rMin, float rMax );  // the back-most cell in the window (T, R, N)
struct SurfaceMap;  // 0.5-unit (T, R) grid of the back-most N, from skinned triangles
SurfaceMap Rasterize( const studiohdr_t *body, const matrix3x4 bones[], const char *const *boneSet, int setCount, const BackFrame &back );
int  SkinVertices( const studiohdr_t *hdr, const matrix3x4 bones[], const int *boneFilter, int filterCount, Vec3 *out, int maxOut );
BackPlane FitBack( const Vec3 *torso, int n, const matrix3x4 &anchor );
Fit  Measure( const Vec3 *weapon, int nw, const Vec3 *torso, int nt, const Vec3 &normal );
struct BackFrame { Vec3 T, R, N, spineOrigin; float shoulder, hip, knee, neck, headTop; bool valid; };   // lines measured along T
struct WeaponAxes { Vec3 longAxis, widthAxis; float length, width, thin; bool muzzleAtPlus; };
struct SolveParams { float gapTarget = 0.5f, bladeRMin = 4.0f, bladeRMax = 9.0f, bladeDown = 8.0f, buttLateral = 2.0f, buttDown = 7.0f, leanMin = 8.0f, leanMax = 25.0f, restRangeDeg = 12.0f, restStepDeg = 0.5f, hipStep = 0.5f, armClipMax = 0.5f, headClipMax = 0.5f, kneeClear = 2.0f, headOver = 4.0f, slideStep = 1.0f, slideMax = 12.0f; bool flipLong = false; };
struct Clearance { int armCount; float armDepth; int legCount; float legDepth; };
BackFrame  BackAxes( const studiohdr_t *body, const matrix3x4 bones[], const BackPlane &plane );
WeaponAxes PrincipalAxes( const Vec3 *weapon, int nw );
tf_back_weapon::Placement Solve( int weaponId, const matrix3x4 &anchor, const Vec3 *weapon, int nw, const BackFrame &back,
                                 const SurfaceMap &torso, const SurfaceMap &head, const SolveParams &params );  // the shown-pose checks run after it
Clearance  Limbs( const Vec3 *weaponPlaced, int nw, const studiohdr_t *body, const matrix3x4 bones[], const BackFrame &back );
void AxesOf( const tf_back_weapon::Placement &p, Vec3 &fwd, Vec3 &left, Vec3 &up );  // = matrix3x4( origin, angles ) columns
}
```

## 12. Done when

All §8 self-tests pass (none of the existing ones changed). The clean x64 build passes. The smoke logs show every weapon's reload pose
ending within ±0.05 s of its reload time, and all eight back weapons meet the §3.3 criteria (shoulder-blade-to-butt line, stock toward the spine, flat and close along the whole gun, order check), with the MP7 numbers and screenshots first.
There is no `Host_Error` and no engine change. The fork is merged as `tf-base-57`, the hl PR bumps the gitlink with the evidence, and
`TACTICAL_FORCE.md` is updated.

## 13. Change record

- **2026-11-30, human (relayed by the coordinator), verbatim:** "as I inspect, the primary weapon (dragonoov, ...) was displayed diagonal,
  I want it to be attached straight vertically on the right of player model's back".
  - Replaced the diagonal sling (former G6, right hip to left shoulder) with G6 + G8-G11.
  - §3.3 now has the back frame, the mesh principal axes, the vertical/lateral solve, limb clearance, the new criteria and a static
    cross-check; §8 has the new test cases, §9 R-3 and R-4, §11 the new signatures.
  - The gap, depth and contact criteria are kept. Contact is now counted between the hip and shoulder lines, because a vertical long gun
    overhangs the 18-unit torso.
  - The developer holds the placement part of P13g for this revision. The reload part is unchanged.
- **2026-11-30, human (relayed by the coordinator), verbatim:** "the weapon is like floating at the back, the weapon's barrel must be leaned
  toward to player's head, it is not just point straight to the sky".
  - **Orientation:** the vertical axis is replaced by the sling line Λ (right hip → behind the head, about 16°, muzzle up) in the back's
    tangent plane (G6, G8, G9).
  - **Floating:** measured. The uncommitted vertical rows touch the body at one point and stand 7 to 12 u off at the median (up to 17 u),
    because the gun's plane is tilted against the back, not because the back is curved or the build is stale.
  - **Fixes:** surface from triangles; tilt and roll rest on the back's most prominent points; whole-gun criteria (`gapMed`, `gapP90`,
    G12); checks in the poses the human sees; head clearance (`headClip`, R-5).
  - §3.3, §8, §9, §10 and §11 updated.
- **2026-11-30, developer findings (relayed by the coordinator):**
  - The WIP rows give order-dependent results in one session: only the MP7 lands after an MP7-first run, while the AWP solved alone is
    right.
  - Added the "sequence-dependent results" causes and fixes (override scoped to one weapon id, instance release on a model swap, bone
    cache reset, per-slot debug timer, posed-mesh-only rule), the three-order evidence check and two self-tests.
- **2026-11-30, human correction (relayed by the coordinator), verbatim:** "I was wrong about weapon direction, the stock of the weapon must
  lean toward to player's model butt, not barrel leans toward to head."
  - Replaces the "barrel toward the head" line. The gun now runs from the right shoulder blade (muzzle up, behind the right shoulder) to
    the buttocks near the midline (stock), about 16°.
  - Its two anchors are the back's most prominent points, so it rests on them.
  - The criteria for tip, stock and lean are updated, with the right-arm clip at the muzzle end and the stock-on-buttocks check added.
  - The floating diagnosis and the sequence-dependence fixes still apply.
  - §3.3, §8, §9 (R-5), §10 (G6, G8, G9) and §11 updated.
