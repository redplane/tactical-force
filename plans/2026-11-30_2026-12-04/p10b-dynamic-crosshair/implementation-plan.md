# P10b — Dynamic crosshair: implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt`, `architecture-design.md` (revision 2; the human approved it and the mockup with
  all defaults: OQ-B1..OQ-B5 and R4), `mockup.html`, `../goal.md`, `../architecture.md`. Built against what P10a
  actually shipped in `game/primext` at `tf-base-6` (checked 2026-11-28: `GetLocalAccuracySample`,
  `LocalNextSpread`, `tf_accuracy::SpeedBlend/NextSpread/ResetState`, `kRegistry`, 6-byte `TFAccuracy`).
- **Test map:** de_crossfire (SP and a listen server with a second client). At most 2 game instances at a time, each
  in its own install folder (`dist\x64` and the `.tools\p10b\client2` copy, as in P10a; the logs are unique per
  slot).
- **Existing tests touched:** none. The P10a self-test is not changed. **Database impact:** none.
  **New environment variables:** none (cvars only; the README gets a "Crosshair" section with the cvar table).

## 0. description.txt confirmation gate (I do not edit the file)

**Change request (OQ-B4): APPROVED.** Reason: criterion 21 forbids per-weapon crosshair code, so the lines cannot
copy CS's per-weapon gap table; the human already accepted approximate lines (OQ7) and the exact indicator is the
circle (criterion 5). Nothing the human approved is weakened: the difference is a resting gap a few pixels off
CS's per weapon. Exact wording to add next to criterion 4:

  4a. (Note on criterion 4.) The lines of styles 0 and 1 approximate the spread from each weapon's accuracy
      profile: a base gap plus the weapon's real spread, with CS-like movement factors, decay and shot fade. They
      do not copy CS's per-weapon gap table, so a weapon's resting line gap can differ a little from CS's (for
      example the Glock about 16 px instead of 18 px at 1080p). The exact indicator of the spread is style 2
      (criterion 5).

Two small notes for the product-owner (no change request): (1) criterion 20 "HUD hidden" will include `hud_draw 0`
as well as `HIDEHUD_*`; (2) for the MP5 the style 2 circle stays at its minimum radius until the first shot, in
every state (OQ-B1, already approved).

## 1. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p10b-dynamic-crosshair` | tag `tf-base-6` | Fork PR into `master` (commits per milestone M1-M4), merge commit, tag `tf-base-7`. |
| `redplane/tactical-force` (`hl`) | `features/p10b-dynamic-crosshair` | `main` | PR: gitlink bump to `tf-base-7`, README "Crosshair" section, this plan, `evidence/` (text only). Ready for review; merged once the checks pass (standing authorisation); no branch or tag deletions. |

Commit messages end with the Co-Authored-By line. No Valve/CS content or large screenshots are committed (they
stay in `.tools\p10b\`). The engine submodule is not touched.

**Step 0 (before coding; report any mismatch, do not work around it):**
1. Re-verify the file:line references against `tf-base-6`: `client/ammo.cpp` SetCrosshair at 281, 521, 525, 556,
   591, 592, 597, 598; `hud_redraw.cpp` `CHud::Redraw`; `entity.cpp` `HUD_TxferLocalOverrides`;
   `render/gl_backend.cpp:477` (`RI->view.fov_y`) and `RP_NORMALPASS()`.
2. Confirm that `gHUD.m_pCvarDraw` (`hud_draw`) and the `crosshair` cvar can be read each frame, and what
   `default_fov` is called in this fork.
3. Confirm the P10a sample's `predicted` freshness window (0.5 s) does not make the crosshair flicker between the
   predicted and `TFAccuracy` paths while standing still with `cl_lw 1` (the sample is captured only when
   `runfuncs` is true).
4. Confirm `TF_DEV_TESTS` is available in the client build used for E14 and that a `TF_DEV_TESTS`-only override in
   `tf_accuracy::GetProfile` leaves the P10a self-test (78 cases) unchanged when no override is set.

## 2. Milestones

### M1: pure helpers and self-test (no gameplay change)

| File (fork, under `game/primext/`) | Change |
|---|---|
| `client/crosshair_math.h`, `client/crosshair_math.cpp` | NEW. Namespace `crosshair_math`: `kBaseGap`, `MovementFactor`, `TargetGap`, `DecayExcess`, `LineLength`, `SpreadToPixels`, `FovYFallback`, `ClampStyle`, `ParseColor`, `ClampSetting`, exactly as design 5. No engine calls, no weapon ids. |
| `client/crosshair_selftest.cpp` | NEW, `TF_DEV_TESTS` only. Console command `tf_crosshair_selftest`: prints PASS/FAIL per case and a summary. |
| `client/CMakeLists.txt` | add the new sources. |

M1 exit: clean x64 build (E1), selftest passes.

### M2: ownership of the stock crosshair and visibility

| File | Change |
|---|---|
| `client/hud.h`, `client/hud.cpp` | `class CHudCrosshair`, member `m_Crosshair` (after `m_SpreadDebug`), `Init`/`VidInit` calls; `int m_iObserverMode, m_iLocalFlags`. |
| `client/hud_crosshair.cpp` | NEW. `Init` (nine `tf_crosshair_*` cvars, `FCVAR_CLIENTDLL \| FCVAR_ARCHIVE`, cached pointers), `ReadSettings` (clamping every frame, colour string re-parsed only when its text changes), `SetStockSprites`, `UpdateStock`, `ComputeVisibility` (Hidden / Dynamic / StockZoom; includes `crosshair 0`, dead, intermission, observer, `HIDEHUD_WEAPONS\|ALL`, `hud_draw 0`, no suit, no weapon), `Draw` that does nothing yet except the visibility decision. `SetCrosshair` is called only when the result changes. |
| `client/ammo.cpp` | the eight `SetCrosshair` calls (five sites) replaced by `gHUD.m_Crosshair.SetStockSprites(...)`; the reset and hide paths record `nullptr`. No stock autoaim sprite. |
| `client/hud_redraw.cpp` | `m_Crosshair.UpdateStock()` once per frame before the element loop, regardless of `HUD_ACTIVE` and `HIDEHUD_ALL`. |
| `client/entity.cpp` | `HUD_TxferLocalOverrides` stores `client->flags` and `client->iuser1` into `gHUD.m_iLocalFlags` and `gHUD.m_iObserverMode`. |

M2 exit: with the new HUD element drawing nothing, the stock crosshair appears only in `StockZoom` (E9, E10 partial);
never in the normal state.

### M3: drawing and gap dynamics

| File | Change |
|---|---|
| `client/render/gl_local.h`, `client/render/gl_backend.cpp` | `tr.mainFovY` recorded from `RI->view.fov_y` for `RP_NORMALPASS()` at line 477. |
| `client/hud_crosshair.cpp` | `DetectShot` (generic: `state.age` drop for the same weapon, or a `TFAccuracy` message with `lastShotSpread > 0` or `shots` increased), `LineGapPx`, `CircleRadiusPx` (profile spread via `LocalNextSpread`, pixels via `tr.mainFovY` or the 4:3 fallback with `gl_renderer 0`, `rMin`, clamp 0.6 x half height, rise instant and fall tau 40 ms), `DrawLines` (pixel-snapped quads), `DrawDot` (feathered fan), `DrawRing` (feathered strip, 32..128 segments), outline, alpha dip, `tf_crosshair_dynamic 0` (resting spread via `NextSpread`/`ResetState`, M = 1, no dip). TriAPI on `Tri_BindWhite` in `kRenderTransTexture`, as P9. No weapon ids anywhere. |
| `client/hud_crosshair.cpp` (dev log) | with `tf_spread_debug 1`, on every detected shot one `TFCROSS` console line: weapon id, style, circle radius in px, `circle_tan = r_px * tan(fovY/2) / (H/2)` of the radius drawn the frame before the shot, and the time. It is paired in the analysis with the `TFSPREAD client` line of the same shot (P10a). This needs no change in `game_shared`. |

M3 exit: E3, E4, E7, E11 pass.

### M4: dev-only criterion 21 hook, README, evidence, PR

| File | Change |
|---|---|
| `game_shared/weapons/tf_accuracy.cpp` | R4 (approved): under `#ifdef TF_DEV_TESTS` only, `GetProfile` first consults an optional override table (weapon id -> profile). It is empty by default, so behaviour and the 78 P10a self-test cases are unchanged; the shipped build does not contain it. |
| `client/crosshair_selftest.cpp` / client | dev-only command `tf_test_profile <weaponId> <glock\|python\|mp5\|shotgun\|clear>` sets that override on the client for E14. It affects the client only (the server DLL has no such command). |
| `README.md` (hl) | "Crosshair" section: the cvar table, behaviour, hiding rules, `crosshair 0/1`, how to test. |

Then E1-E14 evidence, fork PR, merge, tag `tf-base-7`, hl PR with the gitlink bump.

## 3. Test cases

### 3.1 `tf_crosshair_selftest` (client, `TF_DEV_TESTS`): cases per function and per branch

| Function | Cases |
|---|---|
| `MovementFactor` | airborne x2 (any duck/speed); ducking and still x0.5; ducking and moving blends from 1 (not 0.5); still ground 1; speed 125.5 about 1.25; speed 400 gives 1.5. |
| `TargetGap` | spread 0 + still = 4; spread term added; user gap added; negative user gap allowed; dynamic off makes the movement factor 1 and ignores movement. |
| `DecayExcess` | the 100 fps step equals `x - (0.013x + 0.1)` (1e-5); 1 s at 30/60/144/1000 fps steps agree (1e-4); never below 0; 0 stays 0. |
| `LineLength` | at rest = size; grows by half the excess; capped at 3 x size; never below size. |
| `SpreadToPixels` | spread 0 -> 0; 0.75 at fovY 73.74 deg and H 1080 -> 540 px; H doubled -> px doubled; tan(fovY/2) halved -> px doubled. |
| `FovYFallback` | 90 -> 73.74 deg; 40 -> 30.51 deg. |
| `ClampStyle` | -1, 0, 1, 2, 3, 7, 2.6, NaN give 0, 0, 1, 2, 0, 0, 2, 0. |
| `ParseColor` | "50 250 50" ok; "300 -5 10" -> 255 0 10; "red", "", "1 2" -> false (default used). |
| `ClampSetting` | below, inside, above, NaN, +inf, -inf. |
| `DetectShot` (sample stub) | age drop -> shot; same age -> none; weapon changed -> none; message with `lastShotSpread > 0` -> shot; `shots` increased with spread 0 (MP5 first shot) -> shot; reset message (0, 0) -> none. |
| `ComputeVisibility` (state stub) | each Hidden cause alone (crosshair 0, dead, intermission, observer by flags and by `iuser1`, `HIDEHUD_WEAPONS`, `HIDEHUD_ALL`, `hud_draw 0`, no suit, no weapon); zoomed with a recorded sprite -> StockZoom; zoomed without a sprite -> Hidden; zoomed and dead -> Hidden; normal -> Dynamic. |
| Criterion 21 | a stub `Profile` not in the registry (M1911-like Pistol) through `NextSpread` -> `TargetGap` and `SpreadToPixels` gives the expected pixels, with no weapon id used. |
| `ReadSettings` (pure part) | every out-of-range value in the cvar table (style 7, size <= 0, thickness 0, alpha 0 and 999, bad colour, dot 0) clamps or falls back and never returns an invisible crosshair. |

### 3.2 Smoke runs (E1-E14 from the design, same pass conditions)

E1 clean builds (release and `TF_DEV_TESTS`); E2 selftest plus no `Host_Error`; E3 styles x weapons x states with
screenshots against the mockup (Python and Shotgun lines do not widen when spraying; Glock secondary wider moving
than standing; other weapons react to movement only); E4 circle check, at least 95 % of logged impacts with
`hypot(dx, dy) <= circle_tan` for Glock, Python, MP5, Shotgun in rest, running, crouched and after a 10-shot spray,
repeated at `default_fov` 75/110, 1280x720 and 2560x1440, and after Python zoom; E5 fresh config defaults; E6 every
cvar valid and invalid, and persistence across a restart; E7 `tf_crosshair_dynamic 0`; E8 listen server plus second
client (the server setting style 2 does not change the client); E9 `crosshair 0/1`, death and respawn, intermission,
`hud_draw 0`, SP no suit / no weapon; E10 zoom in/out, dying while zoomed, weapon-switch spam, no frame with both
crosshairs or the stock normal one; E11 resolutions 1280x720, 1920x1080, 2560x1440, 1024x768, 2560x1080; E12
`net_fakelag 150` on the client; E13 frame cost <= 0.05 ms; E14 criterion 21 with the dev-only test profile.

Two-instance split (never more than 2 at a time, each in its own folder): single-player and self-test runs
alternate between `dist\x64` and `.tools\p10b\client2`; E8, E12 use both slots as host and client.

### 3.3 What cannot be tested automatically (stated honestly)

- Visual crispness and the match with the approved mockup (E3, E11) are judged on screenshots; the circle's
  exactness is checked numerically (E4).
- E10 "no single frame with both crosshairs": the design asks for a frame-by-frame 100 fps demo capture. I will
  check it by logging, every frame, the visibility value and the sprite last passed to `SetCrosshair`
  (`TFCROSS` debug lines) while the scenario is scripted; a visual capture is a stretch goal.
- E14 differs from the design text in one point: the crossbow's fire code does not call `ConsumeShotSpread`, so
  `tf_spread_log` cannot agree with the circle there. E14 checks the circle radius and lines against the expected
  pixels of the test profile (with `tf_spread_debug 1` readout and the `TFCROSS` line), not against server shots.
- E12 (`net_fakelag`) and the frame-time cost (E13) are measured, not asserted by code.

## 4. Items for the human

1. Approve the OQ-B4 wording in section 0 (through the product-owner).
2. Nothing else is open: OQ-B1..OQ-B5 and R4 follow the approved defaults (MP5 circle stays at its minimum before
   the first shot; clamp at 0.6 x half height; height-based scale; profile-driven lines; exact small circle).
3. Known limit to keep in mind: the circle is not exact only above the clamp (extreme airborne pistol sprays, for
   example Python airborne at maximum), outside the E4 states.

## 5. Revision 3 (human feedback after trying the build, 2026-11-28)

Implemented in the same fork branch before the PR (no scope outside the crosshair, plus one small P10a sample field):
1. **Windowed circle "too small": checked, not a bug.** The pixel scale follows the real render height and the real
   main-view fovY: radius_px = circle_tan * (H/2) / tan(fovY/2) with fovY 73.74 deg at every size. A Glock at rest
   (spread 0.0100) is 4.8 px at 720p, 7.2 px at 1080p, 9.6 px at 1440p (E11, `TFCROSS` lines), and fullscreen
   1920x1080 gives exactly the same numbers as windowed 1920x1080. The circle is exact, so a resting pistol is
   small; criterion 5 forbids inflating it. Options for the human (not applied): a larger minimum radius `rMin` or a
   non-zero default `tf_crosshair_gap`.
2. **Size limits like CS** (design revision 3): gap capped at 15 units (CS `MAX_XHAIR_GAP`, [CSC] ammo.cpp:1283), user
   gap added after the cap, circle capped at the same px; CS scales by height / 480 like we do.
3. **Default `tf_crosshair_alpha` 200 -> 130**; alpha applies to every part, the outline is no more opaque, the fire
   dip is relative (0.6 x alpha floor).
4. **Shot detection fix (found by E4):** `DetectShot` used the accuracy state age, which never changes for Fixed
   profiles (Shotgun) and missed the first shot after an idle gap. It now uses a per-weapon counted-shot counter
   (`LocalAccuracySample::shotCounter`, `CBaseWeaponContext::m_uShotCounter`, a client-only side effect of the P10a
   `ConsumeShotSpread` path) and keeps its baseline over stale samples.

**Change request for description.txt (approved by me as the gate; the product-owner applies it)**

  4b. The gap of styles 0 and 1 and the line length never exceed the largest CS 1.6 crosshair: the gap is capped at
      15 units of a 480-line screen (about 34 px at 1080p), as CS's `MAX_XHAIR_GAP`, and any user gap setting is
      added after the cap.
  5b. The circle of style 2 equals the current spread up to the same maximum radius (about 34 px at 1080p, spread
      0.047). Above it the circle is capped and no longer exact. At that cap the circle is not exact for the Shotgun
      (resting spread 0.0675), for the Glock secondary above 0.047, and for airborne states. For weapons with a
      secondary mode the circle shows the mode of the button held; a first secondary shot fired by a click from
      rest lands in the wider spread of that mode.
  Settings default: `tf_crosshair_alpha` 130 (was 200), see the settings table in the design. Edge case "very high
  spread": the crosshair is bounded by the CS maximum.
  Impact to confirm: criterion 5 ("at least 95 % of impacts inside the circle") now holds only where the spread is
  below the cap. Numbers (E4, after caps): Glock primary 100 / 100 / 96.7 % (duck / move / stand), 40 % airborne;
  Python 90 / 100 / 100 %, 20 % airborne; MP5 97 / 94 / 96 %, 38 % airborne; Shotgun well under 95 % (see the
  report). If the human wants the Shotgun circle exact, the cap would have to rise to about 22 units (49 px at 1080p).
