# P11e — HK USP tracer: start at the muzzle, shorter: architecture design

- **Task:** P11e (`plans/2026-11-30_2026-12-04/p11e-hkusp-tracer/`). The requirement is in `description.txt` (an
  architect DRAFT; the product-owner owns it).
- **Feature ID:** proposed F11.5.
- **Depends on:** P11c and P11d (merged; fork at `tf-base-13`). **Blocks:** nothing.
- **Status:** **ready.** OQ-E1..E4 are answered (2026-11-28): a tracer on every shot, defaults 32 / 64 / 6000 as cvar defaults,
  shell ejection out of scope, attachment convention added to `CLAUDE.md`. No existing test changes.
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-13`,
  `engine/xash3d-fwgs` (read only, never edited), and the installed `dist\x64\tactical-force\models\weapons\hk-usp\*.mdl`
  (read-only inspection with a scratchpad script).

## 1. Goal

Draw each USP tracer from the muzzle the player actually sees: the view model in first person, and the weapon
in the shooter's hand otherwise. The tracer starts a fixed distance in front of the muzzle, is a short streak
with a fixed length, and ends at the impact point. The parameters can be tuned live.

## 2. Root cause (with evidence)

There are **two independent causes**, one per complaint.

### 2.1 The tracer never uses the muzzle: it starts from a fixed offset to the *left* of the eye

- `CHKUSPFireEvent::Execute` (`client/events/hkusp_fire_event.cpp`) calls
  `GameEventUtils::FireBullet( entindex, cameraMatrix, GetOrigin(), dir, 1 )`. `GetOrigin()` is the event
  origin, which the weapon sets to `params.origin = vecSrc = m_pLayer->GetGunPosition()`, the **eye**
  position.
- `GameEventUtils::CreateTracer` (`client/events/game_event_utils.cpp:47-57`) builds the start as:
  ```
  startPos = origin + Vector(0,0,-4) + camera.GetRight() * -6.f + camera.GetForward() * 10.f;
  ```
  - That is 6 units to the **left** of the eye (`right * -6`), 4 units down in *world* Z (wrong when looking
    up or down) and 10 units forward.
  - The USP view model holds the pistol on the **right**, below the centre. So the tracer appears to come
    from the left of the crosshair, nowhere near the barrel.
  - No attachment is read at all.
  - Half-Life's original `EV_HLDM` code used `right * 2` and `forward * 16`; PrimeXT's values point the
    other way.
- **The muzzle position is available.** The model inspection (attachments, bone chains) shows:

  | Model | Attachment | Bone | Meaning |
  |---|---|---|---|
  | `v_hk-usp.mdl` | 0 | `v_weapon.flash` (chain `HKP2000_Parent <- Bip01_R_Hand`), offset (0,0,0) | **muzzle** |
  | `v_hk-usp.mdl` | 1 | `v_weapon.shelleject`, offset (0,0,0) | ejection port |
  | `p_hk-usp.mdl` | 0 | `flash` (chain `Bip01 R Hand <- ...`), offset (0,0,0) | **muzzle** of the third-person pistol |
  | HL `player.mdl` (reference) | 0 | `Bip01 R Hand` + (20, 2, 5) | a generic "gun tip" in front of the right hand |
  | CS `v_p228.mdl` / `v_usp.mdl` (reference) | 0 | `Bone 04` + offset | muzzle |

  The addon is a P228 replacement and follows the CS convention: attachment 0 = muzzle. The model's own
  muzzle-flash event 5001 already uses attachment 0 (`client/entity.cpp:372`), which is why the flash sits
  correctly on the barrel while the tracer does not.
- **The view-model attachment is already in screen-consistent world space.** PrimeXT's
  `StudioCalcAttachments` (`client/render/gl_studio_draw.cpp:1467-1520`) runs `StudioFormatAttachment` for the
  view model (`:1511-1516`). That maps the point from the view-model FOV (`cl_viewmodel_fov`, adjusted in
  `ComputeCustomFov` `:2518-2540`) to the world FOV (`:2111-2136`). The `cl_righthand` mirror is applied to the
  view model's rotation matrix before the attachments are computed (`:471-475`). So `GET_VIEWMODEL()->attachment[0]`
  is where the barrel tip **appears on screen**, for any view-model FOV and either hand.
- **Third person and other players:** attachments are computed only for the **body** model
  (`gl_studio_draw.cpp:2382-2390` copies them into `cl_entity_t::attachment`). The `p_` weapon is merged onto
  the body (`StudioMergeBones`, `:2395-2405`), but its own `flash` attachment is never computed. The body's
  attachment 0 (HL `player.mdl`: hand + 20 forward) is only an approximation of a pistol muzzle.

### 2.2 The tracer is long because of the engine's default tracer cvars

The event calls `pEfxAPI->R_TracerEffect( start, end )`. In stock FWGS (read only):
- `R_TracerEffect` (`engine/client/cl_efx.c:1823-1841`):
  - moves the start forward by `traceroffset` (default **30**) plus a random −10..+9 units;
  - sets the velocity to `tracerspeed` (default **6000** u/s) and the life to distance / speed.
- `R_AllocTracer` (`cl_efx.c:247`) sets the length factor `ramp = tracerlength` (default **0.8**).
- `CL_DrawTracers` (`ref/gl/gl_rpart.c:186-191`) draws from `org` to
  `org + vel · ramp · min(lifeLeft, 0.1)`.

So the visible streak is **6000 × 0.8 × 0.1 = 480 units** long, which matches the report. It starts 20-39
units (random) past the already-wrong start point. These are global engine cvars (not archived); changing them
would affect every tracer, and the engine is not edited.

## 3. Design

### 3.1 Use `R_UserTracerParticle` with explicit parameters (no engine cvars)

`pEfxAPI->R_UserTracerParticle( org, vel, life, colorIndex, length, deathcontext, deathfunc )`
(`common/r_efx.h:165`, the stock client API) creates the same tracer particle, but with **our** start, velocity,
life and length factor, and no random offset:
- `org` = the tracer start (§3.3);
- `vel` = `dir · speed`;
- `life` = remaining distance / speed;
- `length` (ramp) = `L / (speed · 0.1)`, clamped to ≤ 1. The drawn streak is `speed · ramp · 0.1 = L` while
  more than 0.1 s of life is left. With ramp ≤ 1 the front never passes the impact point: the front is at
  `org + vel·ramp·lifeLeft`, and the impact is at `org + vel·lifeLeft`. That satisfies criterion 2 by
  construction;
- `colorIndex` = `TRACER_COLORINDEX_DEFAULT` (4), the same colour as today (from `tracerred` / `tracergreen` /
  `tracerblue` / `traceralpha`);
- `deathfunc` = NULL.

### 3.2 Muzzle source (pure decision, `client/tracer_math.h`)

```cpp
enum class MuzzleSource { ViewModel, WeaponModel, EyeFallback };
MuzzleSource ChooseMuzzleSource( bool isLocalShooter, bool thirdPerson,
                                 int viewModelAgeFrames, int weaponModelAgeFrames, int maxAgeFrames /*= 2*/ );
```

- The local shooter in first person, with a view-model muzzle at most 2 frames old → `ViewModel`.
- Otherwise (another player, or the local player in third person), with a weapon-model muzzle at most 2 frames
  old → `WeaponModel`.
- Otherwise → `EyeFallback` (criterion 7).

A negative age means "never computed" and counts as stale.

### 3.3 Where each muzzle comes from (render side, `client/render/gl_studio_draw.cpp`, `gl_studio.h`)

1. **View model, made lag-free.**
   - Events run before this frame's render, so `attachment[0]` is from the *previous* rendered frame. During a
     fast turn that is several units off.
   - So `StudioCalcAttachments`, when drawing the view model, also stores attachment 0 **relative to the
     rendered view**: `rel = ( attWorld − RI->view.origin ) · [forward, right, up]` of the rendered view axes.
     It stores the frame number with it.
   - The event rebuilds the point with the **current** eye origin and angles:
     `muzzle = eyeOrigin + rel.x·forward + rel.y·right + rel.z·up`, using the event's camera matrix. This
     keeps the barrel-on-screen relationship through view motion.
   - Accessor: `bool R_StudioGetViewModelMuzzleRel( Vector &rel, int &ageFrames )`.
2. **Weapon model (`p_`) for every player entity.**
   - In the weapon-merge block (`:2395-2405`), after `StudioMergeBones` has filled `m_pwpnbones`, compute the
     weapon model's attachment 0: `m_pwpnbones[att.bone]` concatenated with the attachment's `org` offset.
   - Store it in the `ModelInstance_t` (`gl_studio.h:332`) as `Vector weaponMuzzle; int weaponMuzzleFrame;`.
   - Accessor: `bool R_StudioGetWeaponMuzzle( const cl_entity_t *ent, Vector &pos, int &ageFrames )`, beside
     `R_StudioAttachmentPosDir` (`gl_studio.h:737`).
   - If the weapon model has no attachments, it falls back to the body's `attachment[0]`.
3. **Eye fallback.** `eye + right·(+4) + up·(−4) + forward·16`, in **camera** axes, not world Z. The side
   flips with `cl_righthand` for the local player, so it is never on the wrong side (criterion 7).

### 3.4 Tracer geometry (pure, `client/tracer_math.h`)

```cpp
struct TracerSpec { bool draw; Vector start; Vector vel; float life; float lengthFactor; };
TracerSpec ComputeTracer( const Vector &muzzle, const Vector &impact,
                          float startOffset, float length, float speed );
```

- `d = |impact − muzzle|` and `dir = (impact − muzzle) / d`.
- `remaining = d − startOffset`. If `remaining < kMinTravel` (16 units), set `draw = false`: there is no
  tracer for point-blank shots.
- `start = muzzle + dir·startOffset`, `vel = dir·speed`, `life = remaining / speed`,
  `lengthFactor = min( length / (speed·0.1), 1 )`.
- The tracer aims from the muzzle to the **impact point** of the eye-ray trace (`FireBullet`'s
  `tr.endpos`). The parallax between the barrel and the eye is intended, as in HL and CS.

### 3.5 Shared event code (`client/events/game_event_utils.{h,cpp}`)

- `FireBullet( int entIndex, bool isLocal, const matrix3x3 &camera, const Vector &eyeOrigin, const Vector &dir,
  int tracerFreq )`:
  1. traces as today;
  2. resolves the muzzle (§3.2, §3.3);
  3. calls `ComputeTracer`;
  4. calls `R_UserTracerParticle` when `draw` and the frequency counter allow it.
- **The tracer counter becomes per shooter** (`count[entIndex]`). Today it is one `static int32_t count`
  shared by every player and weapon (`game_event_utils.cpp:49`), so with a frequency above 1, other players'
  shots would shift yours.
- `CHKUSPFireEvent::Execute` passes `IsEventLocal()`. Nothing else in the event changes (criterion 9).
- Because it lives in the shared helper, future weapons get the same tracer behaviour.

### 3.6 Tuning: cvars, with the defaults as named constants (recommended)

These are client-only visuals, so cvars are safe: the server is never involved and prediction is not
affected. They also let the human tune live (criterion 4). The defaults are named constants in
`tracer_math.h` and are the cvars' default strings. Once the human is happy, the tuned values become the
new constants in a follow-up commit.

| Cvar | Flags | Default (constant) | Clamp | Meaning |
|---|---|---|---|---|
| `tf_tracer_offset` | `FCVAR_CLIENTDLL \| FCVAR_ARCHIVE` | **32** (`kTracerStartOffset`) | 0..256 | units in front of the muzzle where the tracer appears |
| `tf_tracer_length` | same | **64** (`kTracerLength`) | 8..600 (capped by `speed·0.1`) | visible streak length in units (today about 480) |
| `tf_tracer_speed` | same | **6000** (`kTracerSpeed`, the engine default, so travel time is unchanged) | 1000..20000 | travel speed in u/s |
| `tf_tracer_debug` | `FCVAR_CLIENTDLL` | 0 | 0/1 | one console line per tracer: source (`viewmodel` / `weaponmodel` / `eye`), muzzle, start, impact, life, length factor |

- Values are clamped on read (`SanitizeTracerParams`, pure). A non-numeric value falls back to the default.
- **Why these numbers:**
  - 32 units is about 0.8 m in HL scale (1 unit ≈ 1 inch). It clears the barrel and the muzzle flash sprite,
    which is the "a bit further out" in the request.
  - 64 units (about 1.6 m) gives a short streak that still reads on screen at 1080p from 200 to 2000 units
    away. It is one eighth of today's 480.
  - Keeping a speed of 6000 keeps the travel time familiar: about 0.16 s to 1000 units.
- **How to tune:** `tf_tracer_debug 1`, stand 512 units from a wall on de_crossfire, fire, and adjust
  `tf_tracer_offset` / `tf_tracer_length` live. Report the values, and they become the constants.

## 4. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API, no network change: the event payload is unchanged and tracers are client-only.
  The engine is not edited; only the stock `R_UserTracerParticle` export is used.
- **Environment variables:** none. The client cvars are in §3.6.

## 5. Contract (signatures)

```cpp
// client/tracer_math.h (new, header-only, pure: no engine calls)
namespace tf_tracer {
constexpr float kTracerStartOffset = 32.0f, kTracerLength = 64.0f, kTracerSpeed = 6000.0f, kMinTravel = 16.0f;
constexpr int   kMaxMuzzleAgeFrames = 2;
struct TracerParams { float startOffset, length, speed; };
TracerParams SanitizeTracerParams( float startOffset, float length, float speed );   // clamps per §3.6
enum class MuzzleSource { ViewModel, WeaponModel, EyeFallback };
MuzzleSource ChooseMuzzleSource( bool isLocalShooter, bool thirdPerson, int viewModelAgeFrames, int weaponModelAgeFrames, int maxAgeFrames = kMaxMuzzleAgeFrames );
Vector ViewRelative( const Vector &world, const Vector &viewOrigin, const matrix3x3 &viewAxes );   // -> (fwd, right, up) components
Vector FromViewRelative( const Vector &rel, const Vector &viewOrigin, const matrix3x3 &viewAxes );
Vector EyeFallbackMuzzle( const Vector &eye, const matrix3x3 &camera, bool leftHanded );          // eye + right*(±4) + up*(-4) + fwd*16
struct TracerSpec { bool draw; Vector start; Vector vel; float life; float lengthFactor; };
TracerSpec ComputeTracer( const Vector &muzzle, const Vector &impact, const TracerParams &p );
}
// client/render/gl_studio.h
bool R_StudioGetViewModelMuzzleRel( Vector &rel, int &ageFrames );
bool R_StudioGetWeaponMuzzle( const cl_entity_t *ent, Vector &pos, int &ageFrames );
// client/events/game_event_utils.h
void FireBullet( int entIndex, bool isLocal, const matrix3x3 &camera, const Vector &eyeOrigin, const Vector &direction, int tracerFreq );
```

## 6. Files to create / change (fork `redplane/PrimeXT`, branch `tf/p11e-hkusp-tracer` from `tf-base-13`)

| Path | Change |
|---|---|
| `client/tracer_math.h` | **new** (§5) |
| `client/events/game_event_utils.{h,cpp}` | `FireBullet` / `CreateTracer`: muzzle source, `ComputeTracer`, `R_UserTracerParticle`, per-shooter counter, debug line |
| `client/events/hkusp_fire_event.cpp` | pass `IsEventLocal()` |
| `client/render/gl_studio.h` | `ModelInstance_t` fields, the view-model muzzle cache, the two accessors |
| `client/render/gl_studio_draw.cpp` | store the view-relative view-model muzzle in `StudioCalcAttachments`; compute the `p_` attachment 0 after `StudioMergeBones` |
| `client/hud.cpp` (or wherever the `tf_*` client cvars are registered) | the four `tf_tracer_*` cvars |
| `client/tf_weapons_selftest.cpp` | **new cases** (§7.1) |
| `TACTICAL_FORCE.md` | the tracer section |

In `hl` (`features/p11e-hkusp-tracer`): the gitlink bump to `tf-base-14`, a README "Weapons" note on the
`tf_tracer_*` cvars, and `evidence/`.

## 7. Tests to define

**Existing tests that must change: none.**

### 7.1 `tf_weapons_selftest` (added cases, `TF_DEV_TESTS`)

| Function | Cases (every branch) |
|---|---|
| `SanitizeTracerParams` | defaults unchanged; offset −5 → 0, 999 → 256; length 1 → 8, 9999 → capped at `speed·0.1`; speed 10 → 1000, 1e6 → 20000; NaN in each field → its default |
| `ChooseMuzzleSource` | local + first person + vm age 0 → ViewModel; vm age 2 → ViewModel; vm age 3 → WeaponModel if wm age 0, else EyeFallback; vm age −1 (never) → same as stale; local + third person → WeaponModel (vm ignored); remote + wm age 1 → WeaponModel; remote + wm stale → EyeFallback |
| `ViewRelative` / `FromViewRelative` | round trip with identity axes, with yaw 90°, and with pitch −30° + yaw 45° (±1e-4); a point 10 forward, 5 right, −3 up gives (10, 5, −3) |
| `EyeFallbackMuzzle` | right-handed: +4 right, −4 up, +16 forward in camera axes; left-handed: −4 right; pitch 60° moves the "down" offset along camera up, not world Z |
| `ComputeTracer` | muzzle (0,0,0), impact (1000,0,0), defaults → start (32,0,0), vel (6000,0,0), life 0.16133, lengthFactor 0.10667, draw; impact at 40 → remaining 8 < 16 → no draw; impact at 48 → draw, life 16/6000; length 700 with speed 6000 → lengthFactor 1 (capped, no overshoot); zero distance → no draw, no NaN |
| no overshoot | for 20 random muzzle/impact pairs: `start + vel·life` equals the impact (±1e-3) and `lengthFactor ≤ 1` |

### 7.2 Smoke evidence (logs in `evidence/`; screenshots in `.tools\p11e\`, not committed)

Setup: `tf_tracer_debug 1`, de_crossfire, 512 units from a flat wall, `sv_cheats 1`.

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`, `tf_weapons_selftest` | clean x64 build; all PASS |
| E2 | first person, 5 shots, screenshot each (`host_framerate 0.01` to freeze motion) | the debug line says `viewmodel`; the drawn streak lies on the line from the barrel tip on screen to the decal; it first appears 32 units out; it is about 64 units long (measured from the debug `start` and `lengthFactor`) (1, 2, 3) |
| E3 | `cl_righthand 1`; `cl_viewmodel_fov 50`, then `120` | the streak still points back to the barrel as drawn (1) |
| E4 | fire while turning quickly (scripted `+right` and `+attack`) | the start stays at the barrel (view-relative cache); no streak from the left side (1) |
| E5 | `tf_tracer_offset 64`, `tf_tracer_length 16`; then `-5` and `abc` | the change is visible at once; invalid values are clamped or use the default; no crash (4) |
| E6 | `cl_lw 0` | identical debug lines (source, offset, length) to `cl_lw 1` (5) |
| E7 | listen server + second client; client B fires at a wall while A watches from the side; B in `thirdperson` | A's debug line says `weaponmodel`, start at B's `p_hk-usp` barrel + 32; B in third person also uses `weaponmodel` (6) |
| E8 | B fires from behind A (B's model not drawn on A this frame) | A's debug line says `eye`; the tracer still appears, starting at B's right side (7) |
| E9 | fire point-blank into a wall (< 48 units) | no tracer; decal and sound unchanged (3, 9) |
| E10 | 12 shots | one tracer per shot (8); shell, flash, decal and sound unchanged (9); no `Host_Error` in SP or MP (10) |

## 8. Risks

- **R1 — One-frame animation lag:** the view-model muzzle is from the previous rendered frame. The
  view-relative rebuild removes the camera-motion part. The remaining part, the gun moving within its own
  animation, is a few units at most on the first shot frame. E2 and E4 check this visually.
- **R2 — `p_` attachment differences between models:** a future `p_` model without an attachment 0 at the
  muzzle falls back to the body's `attachment[0]`. The asset convention could add "attachment 0 = muzzle" as a
  rule. It is mentioned in §11, not enforced.
- **R3 — `R_UserTracerParticle` and PrimeXT's renderer:** tracers are drawn by the engine particle pass
  (`R_DrawParticles` → engine `CL_DrawTracers`), the same path as today's `R_TracerEffect`, so the
  appearance is unchanged apart from position and length. E2 confirms it.

## 9. Extensibility

The tracer parameters are one `TracerParams` set. Per-weapon tracer values (for example a rifle with a longer
streak) would be a field on the weapon's data, passed to `FireBullet`. That is not built now: there is one
weapon.

## 10. Done when

- The fork PR is merged and tagged `tf-base-14`, and the `hl` PR bumps the gitlink.
- `tf_weapons_selftest` passes and E1-E10 pass with logs and screenshots. No `Host_Error` in SP or MP.
- The engine is untouched. No Valve/CS content is committed.
- The conventions followed are: PrimeXT style, pure math in a header with a `TF_DEV_TESTS` self-test (as
  `crosshair_math.h`), the `tf_` cvar prefix, and the fork branch, tag and gitlink rules.

## 11. Open questions for the human (each has a default the developer builds)

- **OQ-E1 — Tracer frequency:** [every shot, as today]. CS 1.6 shows tracers far less often; the developer can
  confirm the CS pistol value in [CSC] `EV_FireUSP` / `EV_HLDM_FireBullets`. The alternative is every Nth shot,
  with N as a cvar `tf_tracer_every` (default 1). The per-shooter counter (§3.5) supports either.
- **OQ-E2 — Default numbers:** [start offset 32 units, length 64 units, speed 6000]. Tune live with the cvars
  (§3.6) and send back the preferred values.
- **OQ-E3 — Shell ejection origin:** it uses the same kind of fixed eye offset (`hkusp_fire_event.cpp`
  `shellOrigin`). The view model has a real `shelleject` attachment (1). [Out of scope here]; it can be a
  follow-up using the same muzzle-source mechanism.
- **OQ-E4 — Convention addition:** should "attachment 0 = muzzle, attachment 1 = shell ejection" be added to
  the asset convention, so every future weapon model must follow it? [Yes, recommended.]
