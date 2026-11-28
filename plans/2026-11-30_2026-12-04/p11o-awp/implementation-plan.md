# P11o implementation plan: AWP (`weapon_awp`), .338 Lapua Magnum, one-level scope, mandatory movement blur

Status: PLAN ONLY, awaiting human approval. Nothing is implemented.
Authority: `description.txt` and `architecture-design.md` revision 5 (final). Author: developer agent, 2026-11-29.
Section numbers below ("D4.3" and so on) refer to the architecture design.

## 0. Dependencies, order and what can start before P11p

- **P11n** (fy_dust_c11, PR #31) is merged. The smoke check for that map needs `--no-world-lights`.
- **P11p** is not implemented. This plan is written as if P11o is stacked on it, using P11p's interface exactly as its design
  defines it (`plans/.../p11p-cs-move-speed/architecture-design.md` revision 2):
  - `virtual float CBaseWeaponContext::GetSpeedPenalty() const` (default 0), in `game_shared/weapon_context.h`;
  - `tf_speed::kBaseMaxSpeed` (250), `kMinMaxSpeed` (120), `SpeedFromPenalty( float )`, `EffectiveMaxSpeed( alive, observing, hasActiveWeapon, penalty )`;
  - the server (`CBasePlayer::PostThink`) and prediction (`CWeaponPredictingContext::PostThink`) wiring and the `TFSPEED max=<v> penalty=<p> weapon=<id>` log line.
  P11o adds none of these. It only overrides `GetSpeedPenalty()` in the AWP context and appends `zoomed=<0|1>` to the `TFSPEED` line.
  I do not touch P11p's folder or files.
- **Branches:** fork `tf/p11o-awp` from tag `tf-base-22` (P11p), PR into fork `master`, merge, tag `tf-base-23`. Then `hl`
  `features/p11o-awp`, **stacked on `features/p11p-cs-move-speed`** (its gitlink is at `tf-base-22`) and targeting it, while that
  PR is unmerged; if P11p has merged by then, from `main` targeting `main`. The gitlink bump goes to `tf-base-23`.
  If P11p's final code differs from its design (names, where the penalty is read), I adapt to the code and report it.
- **What can start before P11p lands** (no dependence on `GetSpeedPenalty()` or `tf_speed`). These can be built and
  self-tested on a branch from `tf-base-21` and rebased onto `tf-base-22` later (the merge risk is only the shared files
  `weapon_context.h`, `tf_weapons_selftest.cpp`, `player.cpp`, which P11p also edits):
  1. all pure code: `tf_scope`, `scope_math`, `tf_delayed_shells`, the data rows (ammo, ballistics, accuracy, registry, assets macro, `BULLET_PLAYER_338MAG`);
  2. the HUD overlay, crosshair `hipHidden`, the renderer pass `RenderScopeBlur` and the view-model gate;
  3. the two events, `ItemPostFrameBegin()` hook, the server entities, `iuser3` networking;
  4. the `hl` side: `import-dev-assets.bat`, `run.bat`, `weapon_awp.txt`, `.sc` files, README;
  5. self-tests and smoke E1 to E15, E17 to E19.
- **What must wait for P11p:** the `GetSpeedPenalty()` override in `CAWPWeaponContext`, the `awp::SpeedPenaltyFor` -> `tf_speed`
  cases (D10.2 "speed" row), the `zoomed=` suffix on the `TFSPEED` line, E16, acceptance criterion 12, the `tf-base-23` tag and the `hl` PR merge.
  Recommended: start P11o once P11p's fork PR is merged (`tf-base-22` exists); until then only the list above, as a local branch.

## 1. Changes

### 1.1 Fork `redplane/PrimeXT` (paths under `game/primext/`)

New:
- `game_shared/weapons/awp.{h,cpp}`: constants (D4.3), `awp_e`, `awp::SpeedPenaltyFor( bool )`, `CAWPWeaponContext` (PrimaryAttack D4.3.1, SecondaryAttack, Reload, Deploy, Holster, WeaponIdle, `ItemPostFrameBegin`, `IsSemiAuto`, `EmptySound`, `GetSpeedPenalty`).
- `game_shared/weapons/tf_scope.{h,cpp}`: `ScopeDef`, `GetScope`, `IsZoomedFov`, `ToggleFov`, `AccuracyMode`, `IsSteady`; constants `kSteadySpeed` 10, `kBlurFadeTime` 0.15, `kToggleDelay` 0.3. Row `{ WEAPON_AWP, 40, true, true, true, 1.5f }`.
- `server/weapons/weapon_awp.{h,cpp}` (`CAWP`, the `CColtPython` pattern; Precache of 3 models, fire/zoom/dryfire sounds, 5 baked sounds, shell model, 2 events).
- `server/entities/ammo_338mag.{h,cpp}` (`CAmmo338Mag`, copy of `ammo_357mag`).
- `client/events/awp_fire_event.{h,cpp}` (`events/awp.sc`: animation, tracer from attachment 0, fire sound, delayed shell), `client/events/awp_zoom_event.{h,cpp}` (`events/awpzoom.sc`: zoom click on CHAN_ITEM, vol 0.2, attn 2.4).
- `client/tf_delayed_shells.{h,cpp}` (queue of 16, `Queue`, `TakeDue`, `Clear`, `Process`).
- `client/scope_math.{h,cpp}` (`StepBlurAmount`, `BlurFactors`, `ChooseBlurPath`, `VeilAlpha`, `Layout`/`ComputeLayout`, `MaskAlpha`).
- `client/hud_sniper_scope.{h,cpp}` (`CHudSniperScope`; exports `TF_ScopeOverlayActive`, `TF_ScopeHidesViewModel`, `TF_GetScopeBlur`).
- `client/scope_selftest.cpp` (command `tf_scope_selftest`).

Changed:
- `game_shared/weapon_context.{h,cpp}`: `virtual void ItemPostFrameBegin() {}`, called first in `ItemPostFrame()` (D4.3.2). No other change (`GetSpeedPenalty` is P11p's).
- `game_shared/weapons/tf_ammo.cpp` (row id 18 `338mag`), `tf_ballistics.cpp` (`BULLET_PLAYER_338MAG` 115 / 0.99 / 8192), `tf_accuracy.cpp` (`kAWP` Fixed profile + registry row `{ WEAPON_AWP, &kAWP }`), `tf_weapon_registry.cpp` (`awp`), `tf_weapon_assets.h` (`TF_AMMO_SHELL`), `game_shared/item_info.h` (`BULLET_PLAYER_338MAG` appended). `tf_loadout` unchanged (spawn stays the HK USP).
- `server/weapons.cpp` (`W_Precache`: weapon_awp, ammo_338mag), `server/client.cpp` (`GetWeaponData`: `iuser3` for weapons with a scope row), `server/player.cpp` (only the `zoomed=` field of P11p's `TFSPEED` log, after P11p).
- `client/weapon_predicting_context.cpp` (`WEAPON_AWP` case; `Read/WriteWeaponSpecificData` for `iuser3`), `client/events/game_event_manager.{h,cpp}` (two events), the per-frame hook that calls `tf_delayed_shells::Process` (I will name it from the code, `HUD_CreateEntities` or the tempent update frame), `client/hud.{h,cpp}` (register the element), `client/hud_redraw.cpp` (draw the scope before the `m_pCvarDraw->value` check at line 87; the rest of the HUD still obeys `hud_draw`), `client/crosshair_math.{h,cpp}` + `client/hud_crosshair.cpp` (trailing `hipHidden`), `client/render/gl_postprocess.cpp` + `gl_local.h` + `gl_backend.cpp` (ungated `RenderScopeBlur` after `RenderNerveGasBlur()` at line 497; `TF_ScopeBlurShaderReady`), `client/render/gl_studio_draw.cpp` (`DrawViewModel` returns early when `TF_ScopeHidesViewModel()`).
- `client/CMakeLists.txt`, `server/CMakeLists.txt`: the `file(GLOB ...)` lists already cover `game_shared/weapons/*.cpp`, `events/*.cpp`, `render/*.cpp`, `entities/*.cpp`; I will re-run CMake and check the new `client/*.cpp` and `server/weapons/*.cpp` files are picked up, and add them only if a list is explicit.
- `TACTICAL_FORCE.md`: the AWP, `338mag`, scope, mandatory blur and fallback, speeds, hidden view model, deviations (no penetration, 2.9 s reload, blended tiers, dry fire keeps the zoom).
- Backport trailers: none (no upstream backport).

### 1.2 `hl` (`features/p11o-awp`)
- `scripts/import-dev-assets.bat`: 17 new rows (36 to 53), new env var `TF_AWP_ADDON_DIR` (default `%USERPROFILE%\Downloads\cso2_awp_on_unkn0wn_animation`), `CSV=%CS_ROOT%\valve\models`; full 64-digit SHA-256 from D2.1/D2.3 (re-hashed by me read-only before writing them in; any difference is reported, not guessed).
- `scripts/run.bat`: the dev-asset warning also checks `models\weapons\awp\v_awp.mdl`.
- `content/tactical-force/sprites/weapon_awp.txt` (10 rows, no `zoom` rows), `events/awp.sc`, `events/awpzoom.sc` (comment placeholders).
- `README.md` (the weapon, ammo, env var table row), gitlink bump `game/primext` to `tf-base-23`, `evidence/` under the task folder.
- No third-party file is committed; `.gitignore` already covers the destinations (checked).
- Assets are read-only inspected; nothing in the download or the CS install is executed.

## 2. Test cases (`TF_DEV_TESTS` self-tests; all new unless listed in section 3)

`tf_weapons_selftest` (added, new functions `TestAWP*`):
- `tf_ammo`: `ByName "338mag"`/`"338MAG"` -> id 18, max 30, pickup 10, `ammo_338mag`, ".338 Lapua Magnum"; `"338"`, `".338"` -> nullptr; `ById 18` -> 338mag; `ById 17` still 357mag.
- Ballistics: `GetBulletDef( BULLET_PLAYER_338MAG )` 115 / 0.99 / 8192; `DamageAtDistance` 0 -> 115, 250 -> 114, 500 -> 113, 1000 -> 112, 2000 -> 110, 4096 -> 105, 8192 -> 97, -1 -> 115.
- Asset macros: `TF_WEAPON_MODEL( "awp", "v" )`, `TF_WEAPON_SOUND( "awp", "zoom" )`, `TF_AMMO_SHELL( "338mag" )` exact strings; every AWP and `338mag` path (incl. `w_338magT.mdl`) < 64 characters.
- Registry: `FindByCode "awp"`/`"AWP"`, `Resolve "weapon_awp"` -> id 18; integrity loop over the three rows.
- Constants: clip 10, `AWP_CHAMBER` false, `AWP_EJECTS_SHELLS` true, `AWP_SHOOT1` 1, `AWP_RELOAD` 4, `AWP_DRAW` 5, penalty 40 / 100; reload math (flag false) clip 0 / 4 / 10 with reserve 30 -> load 10 / 6 / 0.
- Speed (needs P11p): `awp::SpeedPenaltyFor( false )` 40, `( true )` 100; `tf_speed::SpeedFromPenalty( 40 )` 210, `( 100 )` 150, both above the floor 120.
- Filter: `Find "weapon_awp"` and `Find "ammo_338mag"` -> nullptr.

`tf_accuracy_selftest` (added `TestAWP`): `GetProfile 18` Fixed, "AWP"; `NextSpread` Primary: stand 0.001, duck 0.0, run (>= 250) 0.25, air 0.85, walk 125 u/s 0.1250, scoped max 150 u/s 0.1500; Secondary: 0.081, 0.08, 0.33, 0.93, walk 0.2050, unscoped max 210 u/s 0.2900 (+-1e-4); unchanged after 5 consumed shots.

`tf_scope_selftest` (new, `client/scope_selftest.cpp`):
- `tf_scope`: `GetScope 18` row values; `GetScope` 16 / 26 / 0 / -1 / 99 -> nullptr; `IsZoomedFov` 0, 90, 120, -5, NaN false and 40, 10, 89.9 true; `ToggleFov` 0 -> 40, 90 -> 40, 40 -> 0, 10 -> 0; `AccuracyMode` (AWP zoomed -> Primary; AWP not zoomed -> Secondary, also with secondaryHeld; USP secondaryHeld -> Secondary; USP not -> Primary); `IsSteady` (still standing, still ducking, ducking at 200, standing at 10.0 true; standing 10.1, 150, 250, airborne still, airborne ducking false).
- `scope_math`: `StepBlurAmount` (not zoomed 1 -> 0; zoomed steady 1 by 0.075 s -> 0.5, by 1 s -> 0; zoomed moving 0 by 0.075 -> 0.5, by 1 s -> 1; dt 0, -1, NaN unchanged; fade time 0 jumps; 1 x 0.1 s equals 10 x 0.01 s within 1e-5); `BlurFactors` (amount 0 -> 0/0; 1920x1080 and 1280x720 pixel results; w or h <= 0 -> 0/0); `ChooseBlurPath` (0 -> None either way; 0.3 ready -> Shader; 0.3 not ready -> Veil, never None); `VeilAlpha` (0, 1 -> 0.45, 2 -> 0.45, -1 -> 0); `ComputeLayout` (1920x1080: left 420, right 1500, cx 960, cy 540, radius 540, line 1; 3840x2160 line 2; 1080x1080 no bars); `MaskAlpha` (centre 0, far corner 255, about half on the radius).
- `tf_delayed_shells`: 3 queued at t 0, 0.1, 0.2 (0.55 s): `TakeDue 0.6` -> 1, `0.76` -> 2, `9` -> 0; 17 queued -> 16 kept, oldest dropped; `Clear()` empty; negative delay due at once.

`tf_crosshair_selftest` (added cases only): `hipHidden` and not zoomed -> Hidden; `hipHidden` and zoomed without a zoom sprite -> Hidden; `hipHidden` false -> today's results.

Branch coverage: every branch of the pure modules (`tf_scope`, `scope_math`, `tf_delayed_shells`, `awp::SpeedPenaltyFor`, the data rows) is covered by the cases above. Not unit-testable in isolation (no harness for the player entity, GL or the HUD): `CAWPWeaponContext` attack/zoom flow, `Process` shell spawn, the GL passes, overlay drawing, the `PostThink` wiring. They are covered by smoke runs E3 to E19 and listed as such, with the logged evidence.

## 3. Existing tests touched (the four changes confirmed by the human, OQ-W14)

| File:line | Change |
|---|---|
| `client/tf_weapons_selftest.cpp:151-155` | in the "no other ammo ID" list `{ 0..12, 15, 18, 32, -1 }` replace `18` with `19`; the message "..., 15, 19, 32, -1 -> nullptr" |
| `client/tf_weapons_selftest.cpp:487-488` | `tf_ammo::ById( 18 ) == NULL` becomes `ById( 19 ) == NULL`; the message says "19 -> nullptr" |
| `client/tf_weapons_selftest.cpp:489` | `tf_ammo::Count() == 2` becomes `== 3`; message "three rows" |
| `client/tf_accuracy_selftest.cpp:116-120` | the guard also excepts `WEAPON_AWP` (`i != WEAPON_AWP`); message "except 16 (USP), 18 (AWP) and 26 (Colt Python)" |

Nothing else existing changes (no HK USP, Colt or crosshair assertion). Any other needed change stops the work and goes back to the human.
Verified line numbers against `tf-base-21`; I re-verify against `tf-base-22` (P11p adds a `TestSpeed` function but changes no assertion).

## 4. Smoke evidence (logs in `evidence/`, screenshots in `.tools\p11o\`; map `fy_dust_c11`, smoke check with `--no-world-lights`)

Clean x64 build with `TF_DEV_TESTS` then the plan of D10.3:
- E1 self-tests (all four commands PASS); E2 import twice (53 files, exit 0) and a changed copy (exit 6, download unchanged by listing and hashes);
- E3 give/select/draw/HUD; E4 zoom toggles (FOV 40 only); E5 overlay screenshot; E6 scoped shot, bolt, resume, tracer at the muzzle, shell at about 0.55 s; E7 blur matrix (still / walk / stop / crouch / crouch-walk / jump); E8 spread logs; E9 reload at 4, 0, 10 while zoomed; E10 holster, drop, death while zoomed; E11 11 presses; E13 slot rule;
- E12 listen server `+maxplayers 4` with a second client (`cl_lw 1` and 0): shot, zoom click, tracer and shell heard and seen by A; damage 113 at about 500 units;
- E14 mandatory blur with `gl_posteffects 0`, `r_postfx_enable 0`, `gl_hdr 0/1`, `hud_draw 0`, `crosshair 0`, `cl_lw 0`; E15 shader renamed away -> veil plus one `TFSCOPE blur fallback=veil reason=shader` line (shader restored afterwards);
- E16 move speed 250 / 210 / 150 / 210 / 250 chain with `TFSPEED` lines (needs P11p); E17 `models\weapons\awp` renamed away: no `Host_Error`, run.bat warns;
- **E19 hidden view model while zoomed (human requirement)**, SP then MP as client B with `cl_lw 1`, `developer 2`, a screenshot or capture at each step: (a) zoom in, no `v_` model inside the scope; (b) scoped shot: zoom drops, bolt animation visible, after 1.45 s the zoom returns and the model hides again; (c) unzoom: visible; (d) zoom then reload: visible with the reload animation; (e) zoom then key 2: the USP's model, never the AWP's; (f) zoom then `kill` (MP): none while dead, normal after respawn. Pass: at no step is a view model drawn while the zoomed FOV and overlay are shown, nor missing while unzoomed (except while dead). To make this checkable from logs, `TF_ScopeHidesViewModel()` transitions are logged at `developer 2` (`TFSCOPE viewmodel hidden=<0|1>`, change only); this adds one log line to the design's list, flagged below.
- E18 thirdperson look (cosmetic, R1).
No lint step exists. No `Host_Error` allowed in any run.

## 5. Database impact
None (no database, no DB diagram). Network: weapon ID 18 and ammo ID 18 on existing mechanisms, `weapon_data_t.iuser3` (already in `delta.lst`), no new message.

## 6. Environment variables / cvars
- New env var `TF_AWP_ADDON_DIR` (read only by `scripts\import-dev-assets.bat`; optional; default `%USERPROFILE%\Downloads\cso2_awp_on_unkn0wn_animation`; example `D:\assets\awp`). Added to the README Environment Variables table. No secrets.
- `CS_ROOT` (existing) now also covers `valve\models\` of the CS install.
- Game cvars: none in release builds; `TF_DEV_TESTS` builds only: `tf_dev_scope_blur` (default -1 = table; otherwise clamped [0.25, 6]).

## 7. Points for the human (none blocking the plan)
1. **Order:** I recommend implementing after P11p's fork PR is merged (`tf-base-22`); the P11p-independent work in section 0 could start earlier on a local branch from `tf-base-21`, but the shared files make a rebase likely.
2. **Extra dev log** `TFSCOPE viewmodel hidden=<0|1>` for E19 (developer 2 only), not in the design. I will add it unless you object.
3. P11p's `TFSPEED` line is edited by P11o (`zoomed=` suffix) in `server/player.cpp`; this is in the design (D4.3.4), noted for the P11p reviewer.
4. If a `tf-base-22` detail differs from P11p's design (for example where the penalty is read), I adapt and report it.

STOP: waiting for approval before any code is written.

---

## 8. Human changes during implementation (dated 2026-11-29, relayed by the coordinator)

These supersede the matching parts of `description.txt` and `architecture-design.md` (the product-owner and architect update those; I did not edit `description.txt`).

1. **Crosshair while zoomed.** The Half-Life default crosshair is never drawn while zoomed. First request: the CS sprite `ch_sniper`/`ch_sniper2`; **revised the same day:**
   use `scope_awp.spr` from the third-party pack `high_resolution_scopes_f1905\High resolution scopes\1main\sprites` instead.
   - Findings (read-only): `scope_awp.spr` is 556x556, one frame, SPR_ALPHTEST (index 255 transparent), 309 966 bytes, SHA-256 `065577cb795fbe55eb6b04f7ef4158b90cfbcc53eb2e1be57692d0228b46bbea`.
     It is **only a reticle** (a cross through the centre, thick at the edges and thin in the middle, with a few "worn" specks); the circle and the black surround of CS's scope come from `scope_arc.tga` (not needed).
     The pack's `1description.txt`: scopes of 556x556 on the base of the Pitereishon sight, working at 1920x1080. `1main` = the replacement sprites plus updated `weapon_*.txt` (for the AWP: `zoom 640 scope_awp 0 0 556 556`);
     `2backup_default` = the original CS files to restore (`sniper_scope.spr`, 256x256); `3alt` = alternative sets for other weapons (small mark for AUG/SG552, 556 with or without scratches). No other file is needed by `scope_awp`.
     CS's own `ch_sniper.spr` and `ch_sniper2.spr` are byte-identical except the palette and 57 bytes; the CS AWP uses `ch_sniper` (weapon_awp.txt line 6).
   - Case: **a reticle, not a full scope.** Done: keep the code-drawn circle and surround, draw the sprite as a square the size of the scope square (screen height), centred, tinted black. Imported to `sprites\weapons\awp\scope_awp.spr`
     (row 54 of `import-dev-assets.bat`, new optional env var `TF_SCOPE_ADDON_DIR`, default `%USERPROFILE%\Downloads\high_resolution_scopes_f1905\High resolution scopes\1main\sprites`).
   - The stock crosshair and the dynamic crosshair are forced hidden while the scope is shown (`crosshair_math::VisState::scopeActive`).
2. **No black cross lines** from code. Only the circle, the surround and the sprite reticle (which has its own lines).
3. **The blur covers the scope.** The overlay is now drawn by the renderer into the frame (`client/render/gl_scope_overlay.cpp`, shader `glsl/common/scope_overlay_*.glsl`) right before `RenderScopeBlur`, so the gaussian blur
   blurs the world, the circle, the surround and the reticle together; the rest of the HUD (minimap, health, ammo) is drawn later and **stays sharp** (feasible, so no compromise). It is still not gated by `gl_posteffects` or any cvar.
   The veil fallback (shader missing) now covers the whole scope including the overlay. If the renderer pass itself cannot run, `CHudSniperScope` draws the overlay in the HUD (sharp, with the veil).
   Self-tests changed accordingly (mine, new in P11o): `scope_math::Layout` has no `line`; `CrosshairSize` = screen height; `DecodeSpriteAlpha` cases; `VisState::scopeActive` cases.
   Smoke: E5 (overlay), E7 (blur incl. the overlay) and E14 (every setting) now also check the overlay blurs; E15 checks the veil covers the overlay.

## 9. Status when this section was written

Implemented and verified locally (not pushed): see `evidence/README.md`. One open item needs the human: a **fifth existing self-test change** that is not in OQ-W14, see the report.

### 8b. Later human changes the same day (2026-11-29), superseding item 3 above and the design's world blur

4. **Blur only the scope, not the world.** "Blur only the scope sprite and the scope circle, not the field of view; the world and the rest of the HUD stay sharp." Same trigger (in the air or on a ladder, or upright above
   10 u/s; crouched sharp), same 0.15 s fade, mandatory, the dev cvar clamped to [0.25, 6].
   - Done: the blur is a 2D effect on the overlay itself: `kBlurLevels` (6) pre-blurred copies of the circle mask and of the reticle are baked once (gaussian about 5 px at 1080 lines) and the copy for the current amount is drawn by `CHudSniperScope::DrawOverlay` (TriAPI, from `CHud::Redraw` before the `hud_draw` check). Works on any renderer.
   - **Removed (no longer serve a purpose):** the full-screen `RenderScopeBlur` pass and `TF_ScopeBlurShaderReady` (gl_postprocess.cpp), the renderer overlay pass `gl_scope_overlay.cpp` with its shader `glsl/common/scope_overlay_*.glsl` and the `gl_backend/gl_rmisc/gl_local` hooks (an intermediate step that is reverted), the frosted veil fallback and `kVeilAlpha`, `scope_math::BlurFactors/ChooseBlurPath/BlurPath/VeilAlpha/kShaderTap`, `TF_GetScopeBlur`, `TF_GetScopeVeil`, the `TFSCOPE blur fallback=veil` and `overlay path=` logs, and smoke E15 (veil).
   - Design lines this supersedes: D4.6 (the whole section: ungated RenderScopeBlur, shader readiness, the veil, `BlurFactors`), D4.7 "Fallback veil", D8 invariant "a blur is always applied ... the shader blur, or the veil", D9 files (`gl_postprocess.cpp`, `gl_local.h`, `gl_backend.cpp` rows), D10.2 `scope_math` row, E14 (blur with `gl_posteffects 0`), E15, R2, R6, OQ-W8 and OQ-W16; description criteria 10 and 11 (the blur and its veil), and the "Answers" blur line.
5. **Opacity floor 0.25.** "While blurred, the overlay never falls below 0.25 opacity ... never see-through." Done: `scope_math::kMinOpacity` 0.25 (byte 64) and `BlendBlurredAlpha` (a pixel drawn when sharp is never below min(sharp, 64) at any level); the black surround stays fully opaque at every level (`BlurredMaskAlpha` only widens the circle edge inward).
   - **Why it "sometimes" went transparent (found):** the blurred reticle is a gaussian of thin (1 to 2 px) lines, whose peak falls to about 0.1 to 0.3 at full blur, so at full blur the reticle was nearly invisible (and not at rest, which looks like "sometimes"); the circle edge also thinned the surround next to the circle. It was not the offset copies (there are none: pre-baked textures, one draw), not the blend mode (alpha texture with black colour, as the crosshair does) and not a per-frame flicker of the moving state in steady running (a 10 s strafe log shows only the expected transitions). One real cause of brief fades: reversing direction (strafing A-D) passes through speed 0 for a few frames, so `steady` flips for one or two frames and the amount dips by about 0.1 (level 5 to 4 and back); with the floor this is harmless, so no hysteresis was added (it would delay the required 0.15 s sharp fade). Said so here for the human to decide.
   - Self-tests (new): constants, a sweep over sharp, blurred and t, the chain fade time x toggling moving state, the surround, the inward-only edge. Smoke: `TFSCOPE baked ... min_alpha_surround=1.000 min_alpha_reticle=0.251 floor=0.25` and `TFSCOPE overlay level=<n> amount=<a> floor=0.25` on every level change, in a 10 s strafe run.
