# P11e — HK USP tracer: start at the muzzle, shorter: implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt` (architect DRAFT; the product-owner is reviewing it and adding F11.5), `architecture-design.md`
  (ready; the human approved it and the four defaults OQ-E1 tracer on every shot, OQ-E2 offset 32 / length 64 / speed 6000 as
  cvar defaults, OQ-E3 shell ejection out of scope, OQ-E4 the attachment convention), `../architecture.md`; the fork at
  `tf-base-13` (`git describe` = `tf-base-13`).
- **Existing tests touched:** none (section 4). **Database impact:** none. **New environment variables:** none. **New client cvars:**
  `tf_tracer_offset`, `tf_tracer_length`, `tf_tracer_speed`, `tf_tracer_debug`.
- **description.txt gate:** I approve it as the requirement. Wording suggestions for the product-owner (no change to meaning):
  criteria 3 and 4 say "proposed" and "set value": once the PO reviews it, state 32 units / 64 units / speed 6000 as the **defaults**
  and say they are console-tunable (OQ-E2); criterion 8 can drop "see open question OQ-E1" because OQ-E1 is answered. I do not edit
  the file.

## 0. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p11e-hkusp-tracer` | tag `tf-base-13` | PR into `master` (merge commit), tag `tf-base-14`. |
| `redplane/tactical-force` (`hl`) | `features/p11e-hkusp-tracer` | `main` | gitlink bump, README "Weapons" note on the cvars, `CLAUDE.md` (the OQ-E4 line, as you asked), the `p11e-hkusp-tracer/` folder, the `architecture.md` edit, this plan with results, text-only `evidence/`. |

Commits end with the Co-Authored-By line. No Valve, CS or add-on asset is committed (I check the staged names before each commit).
The engine is not edited. I merge my own PRs once the checks pass.

**Step 0 (before coding; report any mismatch):**
1. Re-verify at `tf-base-13` the references the design relies on: `GameEventUtils::FireBullet` / `CreateTracer`
   (`client/events/game_event_utils.cpp:33-57`, the fixed `right * -6`, world `-4`, `forward * 10` start, and one shared
   `static count`), the single caller in `hkusp_fire_event.cpp:41`, `StudioCalcAttachments` (`gl_studio_draw.cpp:1500-1520`,
   `StudioFormatAttachment` for the view model), the weapon-merge block (`:2395-2410`), `ModelInstance_t` (`gl_studio.h:332`),
   `R_StudioAttachmentPosDir` (`gl_studio.h:737`), `cl_righthand` / `cl_viewmodel_fov` registration
   (`gl_studio_init.cpp:120-121`), `CL_IsThirdPerson` (`r_view.cpp:22`).
2. I checked while planning, in stock FWGS (read only): `R_UserTracerParticle( org, vel, life, colorIndex, length, ... )` exists
   (`engine/client/cl_efx.c:1848`) and stores `length` in `p->ramp`; `R_TracerEffect` (`:1823`) adds the cvar `traceroffset` plus a random
   -10..+9, and `R_AllocTracer` takes `ramp = tracerlength`. The client API exports `R_UserTracerParticle` (`common/r_efx.h:165`).
   So the design's mechanism works without any engine change.
3. Confirm the frame counter to use for the muzzle "age": `tr.realframecount` (used for `cached_frame` in the same file).
4. Confirm where the `tf_*` client cvars are registered so I follow the same pattern (the crosshair cvars in `hud_crosshair.cpp`);
   the tracer cvars will be registered in `CGameEventManager`'s constructor (client events), which runs after the cvar system is up.
5. Baseline self-test counts: `tf_weapons_selftest` 75, `tf_accuracy_selftest` 86, `tf_crosshair_selftest` 72, `tf_minimap_selftest` 48.

## 1. Changes (fork paths relative to `game/primext/`)

### M1: pure math and self-test (builds first; no gameplay change)

| File | Change |
|---|---|
| `client/tracer_math.h` | NEW, header-only, no engine calls (as `crosshair_math.h`): constants `kTracerStartOffset` 32, `kTracerLength` 64, `kTracerSpeed` 6000, `kMinTravel` 16, `kMaxMuzzleAgeFrames` 2; `TracerParams`, `SanitizeTracerParams` (clamps: offset 0..256, length 8..600 capped at `speed * 0.1`, speed 1000..20000; NaN or non-numeric gives the default); `MuzzleSource` and `ChooseMuzzleSource`; `ViewRelative` / `FromViewRelative`; `EyeFallbackMuzzle` (eye + right * (+4, or -4 when left-handed) + up * -4 + forward * 16, in camera axes); `TracerSpec` and `ComputeTracer`. |
| `client/tf_weapons_selftest.cpp` | New cases (section 2.1). |

### M2: render side (muzzle positions)

| File | Change |
|---|---|
| `client/render/gl_studio.h` | `ModelInstance_t` gets `Vector weaponMuzzle; int weaponMuzzleFrame;`; a static cache for the view-relative view-model muzzle and its frame; accessors `R_StudioGetViewModelMuzzleRel( Vector &rel, int &ageFrames )` and `R_StudioGetWeaponMuzzle( const cl_entity_t *ent, Vector &pos, int &ageFrames )` next to `R_StudioAttachmentPosDir`. |
| `client/render/gl_studio_draw.cpp` | In `StudioCalcAttachments`, for the view model also store attachment 0 relative to the rendered view (`rel = ( att - RI->view.origin )` projected on the view's forward/right/up) and `tr.realframecount`. In the weapon-merge block, after `StudioMergeBones`, compute the weapon model's attachment 0 (its bone transform concatenated with the attachment offset) and store it in the instance with the frame; if the weapon model has no attachment, fall back to the body's `attachment[0]`. |

### M3: event code

| File | Change |
|---|---|
| `client/events/game_event_utils.{h,cpp}` | `FireBullet( entIndex, isLocal, camera, eyeOrigin, direction, tracerFreq )`: trace as today; resolve the muzzle with `ChooseMuzzleSource` (view model only for the local first-person shooter, weapon model for others and for third person, else the eye fallback; for the view model the point is rebuilt from the cached view-relative offset with the event's current eye and axes, so it does not lag during a fast turn); `ComputeTracer`; `R_UserTracerParticle( start, vel, life, TRACER_COLORINDEX_DEFAULT, lengthFactor, 0, NULL )` when `draw` and the frequency counter allow it. The tracer counter becomes per shooter (`count[entIndex]`). One `tf_tracer_debug` console line per tracer. |
| `client/events/hkusp_fire_event.cpp` | Pass `IsEventLocal()`; nothing else changes (shell, flash, decal, sound, damage untouched). |
| `client/events/game_event_manager.cpp` | Register the four cvars (`tf_tracer_offset`, `tf_tracer_length`, `tf_tracer_speed` with `FCVAR_CLIENTDLL | FCVAR_ARCHIVE`; `tf_tracer_debug` `FCVAR_CLIENTDLL`), defaults from the named constants; values are read each shot through `SanitizeTracerParams`. |

### M4: docs

`TACTICAL_FORCE.md` (the tracer section and the OQ-E4 attachment rule); in `hl`: `CLAUDE.md` (OQ-E4 line), README note on the cvars, the P11e folder, `architecture.md`.

## 2. Test cases

### 2.1 `tf_weapons_selftest` (client, `TF_DEV_TESTS`), new cases
- `SanitizeTracerParams`: defaults unchanged; offset -5 gives 0 and 999 gives 256; length 1 gives 8 and 9999 is capped at `speed * 0.1`;
  speed 10 gives 1000 and 1e6 gives 20000; NaN in each field gives that field's default.
- `ChooseMuzzleSource`: local, first person, view-model age 0 or 2 gives ViewModel; age 3 gives WeaponModel when the weapon age is 0,
  else EyeFallback; age -1 (never) behaves as stale; local in third person gives WeaponModel (view model ignored); remote with
  weapon age 1 gives WeaponModel; remote with a stale weapon gives EyeFallback.
- `ViewRelative` / `FromViewRelative`: round trip with identity axes, with yaw 90 degrees, and with pitch -30 plus yaw 45 (1e-4); a point
  10 forward, 5 right, -3 up gives (10, 5, -3).
- `EyeFallbackMuzzle`: right-handed +4 right, -4 up, +16 forward in camera axes; left-handed -4 right; at pitch 60 the "down" offset
  follows the camera up vector, not world Z.
- `ComputeTracer`: muzzle (0,0,0), impact (1000,0,0), defaults gives start (32,0,0), vel (6000,0,0), life 0.16133, lengthFactor 0.10667,
  draw; impact at 40 gives remaining 8 below 16 so no draw; impact at 48 draws with life 16/6000; length 700 at speed 6000 gives
  lengthFactor 1 (capped); zero distance gives no draw and no NaN.
- No overshoot: for 20 pseudo-random muzzle/impact pairs, `start + vel * life` equals the impact (1e-3) and `lengthFactor` is at most 1.

### 2.2 Smoke evidence (design 7.2; logs in `evidence/`; screenshots in `.tools\p11e\`, not committed)
Test map: a de_crossfire copy as before; dev build; `tf_tracer_debug 1`, `sv_cheats 1`, 512 units from a flat wall; at most two
game instances, each in its own install folder. The `tf_test_*` dev commands from P11d help stage the second client.

| ID | Run | Pass condition |
|---|---|---|
| E1 | release and `TF_DEV_TESTS` builds; self-tests | clean; PASS counts reported (weapons 75 plus the new cases; the other three unchanged) |
| E2 | first person, 5 shots, a screenshot each | debug line `viewmodel`; the streak lies on the line from the barrel tip as drawn to the decal; it appears 32 units out and is about 64 units long |
| E3 | `cl_righthand 1`; `cl_viewmodel_fov 50`, then 120 | the streak still points back to the barrel as drawn |
| E4 | fire while turning fast (`+right` with `+attack`) | the start stays at the barrel; nothing from the left side |
| E5 | `tf_tracer_offset 64`, `tf_tracer_length 16`; then `-5` and `abc` | the change is visible at once; invalid values are clamped or default; no crash |
| E6 | `cl_lw 0` | the same debug lines (source, offset, length) as `cl_lw 1` |
| E7 | listen server, second client fires at a wall, first client watches; the shooter also in `thirdperson` | the watcher's debug line says `weaponmodel`, start at the `p_hk-usp` barrel plus 32; third person also `weaponmodel` |
| E8 | the second client fires from behind the first | the debug line says `eye`; the tracer still appears at the shooter's right side |
| E9 | fire point blank (under 48 units) | no tracer; decal and sound unchanged |
| E10 | 12 shots | one tracer per shot; shell, flash, decal and sound unchanged; no `Host_Error` in SP or on the listen server |

Anything not verifiable here (no Half-Life maps; a camera that cannot be rotated in third person, as P11c found) goes in
`evidence/NOT-VERIFIED.txt`. I will look at the screenshots myself and report what they show, not only the debug lines.

## 3. Risks and open points
- R1 (design): the view-model muzzle is from the previous rendered frame; the view-relative rebuild removes the camera-motion part,
  a small animation part remains (E2 and E4 check).
- R2 (design): a future `p_` model without an attachment 0 at the muzzle falls back to the body's attachment; OQ-E4 (in `CLAUDE.md`)
  makes "attachment 0 = muzzle, attachment 1 = shell ejection" the convention.
- Third-person camera rotation did not work in this engine build during P11c, so the third-person view of one's own weapon may be
  hard to screenshot; the debug line (`weaponmodel`) still proves the source. I will say so if it limits E7.
- With `cl_lw 0` the event origin and angles come from the server, a few units from the rendered view; the view-relative rebuild uses
  the event's own eye, so the start stays at the barrel to within that difference (E6 compares).
- The tracer particle is drawn by the engine particle pass, as today's `R_TracerEffect` tracers are; E2 confirms the look.

## 4. Existing tests that must change

None. All existing expected values stay; the new cases are additions to `tf_weapons_selftest`. `FireBullet`'s signature changes but its only
caller is the USP event, which I update.

## 5. Approval needed
Nothing beyond the plan itself.

## 6. Result (phase 2, 2026-11-28)

- Fork PR redplane/PrimeXT#14 merged, tag `tf-base-14`. This hl PR bumps the gitlink and adds `CLAUDE.md` (OQ-E4), the P11e folder,
  the `architecture.md`, `goal.md` and `features.md` changes, the README note, and text evidence.
- Self-tests (dev build): `tf_weapons_selftest` 100/0 (75 + 25 new), `tf_accuracy_selftest` 86/0, `tf_crosshair_selftest` 72/0,
  `tf_minimap_selftest` 48/0. Release and dev builds clean.
- Smoke: see `evidence/`. Muzzle sources seen: `viewmodel` (local first person), `weaponmodel` (other player drawn; local third
  person), `eye` (other player not drawn). Point blank gives no tracer; 12 shots give 12 tracers; `cl_lw 0` equals `cl_lw 1`; invalid cvar
  values are clamped or default.
- Deviations from the plan: (1) the pure helpers take the forward / right / up vectors instead of a `matrix3x3` (the header needs no
  matrix type); (2) a non-numeric cvar string is detected with `strtod` and read as NaN (the plan said "falls back to the default",
  the engine's `cvar->value` would have read it as 0); (3) the debug line also prints the eye, the offset and the two muzzle ages,
  to make the checks readable; (4) the ModelInstance fields are set to 0 in `ClearInstanceData`.
- Not fully verified: see `evidence/NOT-VERIFIED.txt`.
