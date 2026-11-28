# P10b — Dynamic crosshair HUD: architecture design

- **Task:** P10b (`plans/2026-11-30_2026-12-04/p10b-dynamic-crosshair/`). The requirement is in
  `description.txt`, which the product-owner owns; this file does not edit it.
- **Feature IDs:** F10.2, F10.3, F10.4 (`../features.md`). Goal and decisions: `../goal.md` (approved
  2026-11-28).
- **Depends on:** **P10a** (`../p10a-accuracy-model/architecture-design.md`). This task uses P10a's
  `GetLocalAccuracySample` / `LocalNextSpread` (P10a §6.4) and its profile table. The fork branch starts
  from the tag P10a produces (`tf-base-5`).
- **Status:** **design ready for human review. Implementation is gated** on two things: (1) P10a is
  merged; (2) the human approves the mockup (OQ9, description "Visual mockup: REQUIRED"). §8 says what
  the mockup must show. No existing test changes.
- **Sources:** `game/primext` at `tf-base-4`, and the CS 1.6 client reference **[CSC]** cs16-client
  `https://github.com/Velaron/cs16-client` at commit `4120cba6ca205bed0e0b5e02a9ed51e08d73b080`,
  `cl_dll/ammo.cpp` (`DrawCrosshair()`, the classic `cl_crosshair_*` path; `GetWeaponAccuracyFlags`;
  `Distances[][]`).
- **Author:** architect agent, 2026-11-28. No production code was written.

## 1. Goal

Replace the stock static crosshair with three drawn CS-style crosshairs (lines, lines + dot, circle +
dot), driven by P10a's real spread, set from the console, and hidden whenever it is not useful.

## 2. Findings that shape the design

1. **The engine draws the stock crosshair.** The client only hands it a sprite with
   `SetCrosshair(hspr, rc, r, g, b)` (`client/enginecallback.h:55`). `CHudAmmo` sets it in five places in
   `client/ammo.cpp`: the reset at 281, `MsgFunc_HideWeapon` 521/525, and `MsgFunc_CurWeapon` 556/591/592
   (normal, autoaim) and 597/598 (zoomed). Passing `0` stops the engine drawing anything. **The engine is
   untouched.**
2. **Zoom is FOV-driven.** `MsgFunc_CurWeapon` picks the zoomed sprites when `gHUD.m_iFOV < 90`. The
   Python MP zoom sets FOV 40; the crossbow zoom sets FOV 20. Several message handlers (`CurWeapon`,
   `SetFOV`, `HideWeapon`) touch the crosshair at different times. That is how "both crosshairs for one
   frame" could happen (edge case). **Design rule: exactly one owner decides the stock sprite every
   frame** (§4.1).
3. **HUD element pattern:** a `CHudBase` subclass, a member of `CHud` (`client/hud.h:579-590`),
   `Init`/`VidInit` in `client/hud.cpp`, and drawing with TriAPI and a 1×1 white texture. This is the P9
   `CHudMinimap` precedent: `client/hud_minimap.cpp`, `Tri_BindWhite`, `RenderMode(kRenderTransTexture)`.
   `CHud::Redraw` calls `Draw` only for `HUD_ACTIVE` elements and skips them all under `HIDEHUD_ALL`
   (`client/hud_redraw.cpp:61-79`).
4. **Visibility inputs that already exist:**
   - `gHUD.m_fPlayerDead`, `gHUD.m_iIntermission`, `gHUD.m_iHideHUDDisplay` (`HIDEHUD_WEAPONS`,
     `HIDEHUD_ALL`);
   - `gHUD.HasWeapon(WEAPON_SUIT)`, `gHUD.m_Ammo.m_pWeapon`;
   - `gHUD.m_iFOV` against `default_fov`;
   - the spectator mode `clientdata_t::iuser1`, seen in `HUD_TxferLocalOverrides`
     (`client/entity.cpp:100`; the `g_iUser1` store is commented out);
   - the engine cvar `crosshair`.
5. **The true field of view** is what the PrimeXT renderer used for the main pass: `rvp->fov_y` in
   `client/render/gl_backend.cpp:477`. It includes the underwater warp, and the engine has already
   applied its widescreen adjustment. Mirror, portal and other passes also write `RI->view`, so only the
   `RP_NORMALPASS()` value may be kept.
6. **Local shot events** run in `client/events/*_fire_event.cpp` with `IsEventLocal()`. CS increments its
   crosshair shot counter in the same place ([CSC] `cl_dll/events/event_*.cpp`: `++g_iShotsFired`).

## 3. Database / API / environment changes

- **Database changes:** none.
- **API changes:** none (no new network messages; P10a's `TFAccuracy` is reused unchanged).
- **Environment variables:** none. Console variables, all `FCVAR_CLIENTDLL | FCVAR_ARCHIVE` (criteria 10,
  12, 14: client-side and archived to `config.cfg`, so a server cannot set them):

| Cvar | Default | Valid range / clamp | Meaning |
|---|---|---|---|
| `tf_crosshair_style` | `0` | integer 0..2; anything else → 0 | 0 CS lines, 1 CS lines + dot, 2 circle + dot |
| `tf_crosshair_size` | `5` | 1..40 (≤ 0 → 1) | line length in 480-line units (CS's base length is 5, [CSC]) |
| `tf_crosshair_thickness` | `1` | 0.5..10 (≤ 0 → 0.5); never under 1 physical pixel | line and ring thickness, 480-line units |
| `tf_crosshair_gap` | `0` | −4..20 | extra gap added to the dynamic gap. Style 2 ignores negative values, so the circle never shrinks below the true spread |
| `tf_crosshair_color` | `"50 250 50"` | three integers 0..255; an unparsable or short string → default | CS green, the [CSC] `cl_crosshair_color` default |
| `tf_crosshair_alpha` | `200` | 25..255 | opacity; the floor of 25 keeps it from vanishing (edge case). Hiding is `crosshair 0` |
| `tf_crosshair_outline` | `0` | 0/1 | 1-pixel black outline behind every shape |
| `tf_crosshair_dot` | `2` | 0.5..8 | dot diameter in 480-line units; ignored by style 0 |
| `tf_crosshair_dynamic` | `1` | 0/1 | 0 = always the resting size (display only; P10a accuracy still applies, criterion 13) |

Values are clamped when read, every frame, from cached `cvar_t*` pointers. They are never written back, so
the player's typed value survives. The colour string is re-parsed only when its text changes. Changes
take effect on the next frame (criterion 11).

## 4. Design

### 4.1 Ownership of the stock crosshair (criteria 8 and 19; edge cases)

- `CHudAmmo` no longer calls `SetCrosshair` with a sprite. In all five places it calls
  `gHUD.m_Crosshair.SetStockSprites(const WEAPON *w, bool onTarget)`, which only *records* the weapon's
  zoomed sprite and rect. The reset and hide paths record `nullptr`.
- `CHud::Redraw` calls `m_Crosshair.UpdateStock()` once per frame, **before** the element loop and
  regardless of `HUD_ACTIVE` or `HIDEHUD_ALL`. It computes a visibility value:

```
Visibility = Hidden | Dynamic | StockZoom
  Hidden    if crosshair cvar == 0, dead, intermission, observer mode != 0, HIDEHUD_WEAPONS|HIDEHUD_ALL,
            no suit, no current weapon
  StockZoom else if m_iFOV < default_fov (zoomed) and a zoomed sprite is recorded
  Dynamic   otherwise
```

  - It calls `SetCrosshair` **only when the result changes**: the zoomed sprite (white, as today) for
    `StockZoom`, and `0` for everything else.
  - `CHudCrosshair::Draw` draws only when the same frame's value is `Dynamic`.
  - Because one function decides both, the stock crosshair and the new one can never show in the same
    frame. That covers dying while zoomed, zooming during intermission and fast weapon switching.
- **Autoaim:** the stock autoaim sprite is no longer used anywhere (decision 9: no "on target"
  indication).
- **Observer mode:** `HUD_TxferLocalOverrides` stores `client->iuser1` into a new `gHUD.m_iObserverMode`
  (spectator, criterion 17).

### 4.2 Gap dynamics for styles 0 and 1 (CS-like, approximate; OQ7)

This is the [CSC] classic `DrawCrosshair()` algorithm, kept intact but made frame-rate independent.

- **Per-weapon `(minGap, deltaGap)`, from [CSC] `Distances` and `GetCrosshairGap`:**

  | HL weapon | CS weapon | minGap | deltaGap | Movement flags |
  |---|---|---|---|---|
  | Glock | Glock-18 | 8 | 3 | air, run, duck |
  | Python | Desert Eagle | 8 | 3 | air, run, duck |
  | MP5 | MP5 Navy | 6 | 2 | air (CS) + run, duck (P10a OQ-A1 extension) |
  | Shotgun | M3 | 8 | 6 | none in CS; air, run, duck (P10a OQ-A1) |
  | crowbar | knife | 7 | 3 | air, run, duck (OQ2 a) |
  | hand grenade, satchel, snark, tripmine | HE grenade | 8 | 3 | air, run, duck (OQ2 a) |
  | crossbow (unzoomed), RPG, hornet gun, egon, gauss, MP5 grenade launcher | CS default | 4 | 3 | air, run, duck (OQ2 a) |

  The MP5 grenade launcher shares the MP5 weapon ID, so firing a grenade (`mp5_fire_event`'s
  grenade path) does not count as a shot.

- **Movement factor**, applied to `minGap` using P10a's `Movement` from the sample:
  - airborne ×2;
  - otherwise ducking-and-still ×0.5;
  - otherwise ×`lerp(1, 1.5, t)`, with the same speed blend `t` as P10a §4.2 (CS: ×1.5 when moving);
  - `tf_crosshair_dynamic 0` → factor 1 and no shot kick.
- **Shot kick:** each local bullet-weapon fire event (`IsEventLocal()`, in the Glock, Python, MP5
  bullets and Shotgun events) calls `gHUD.m_Crosshair.OnLocalShot()`. That does
  `gap = min(gap + deltaGap, 15)`. Other weapons never kick (criterion 7).
- **Decay:**
  - CS runs `gap −= 0.013·gap + 0.1` per frame at 100 fps.
  - TF uses the exact closed form for any frame time Δt:
    `gap = (gap + c)·0.987^(100·Δt) − c`, with `c = 0.1/0.013`.
  - Then `gap = max(gap, minGap·factor)`. At 100 fps this is the same as CS.
- **Line length**, as in CS: `length = (gap − minGap)·0.5 + tf_crosshair_size`.
- **Alpha dip**, as in CS: −40 per shot, down to 120/255 of `tf_crosshair_alpha`, recovering at
  200 units/s.

### 4.3 Circle radius for style 2 (exact; criteria 5 and 6)

- **Bullet weapons:**
  - `spread = LocalNextSpread(sample, now)`, P10a's spread if fired now. It uses the secondary mode when
    `sample.secondaryHeld`.
  - Convert to pixels: `rTrue = spread · (ScreenHeight/2) / tan(fovY/2)`.
  - This is exact for a perspective projection, because the spread is a tangent offset on the plane at
    unit distance (P10a §2.2).
  - With HL/CS's triangular `x, y` distribution, a circle of radius `spread` holds **97.5 %** of shots
    (Monte-Carlo, 2·10⁶ samples, 2026-11-28; 95 % radius = 0.9375·spread). So the radius is
    `1.0 · spread`, which meets "≥ 95 % inside" with margin.
- **`fovY`:**
  - The renderer records `RI->view.fov_y` of the `RP_NORMALPASS()` main view into `tr.mainFovY` each
    frame (`gl_backend.cpp:477`). This follows resolution, `default_fov`, widescreen and zoom
    automatically (criterion 6).
  - Fallback when the PrimeXT renderer is off (`gl_renderer 0`):
    `fovY = 2·atan(tan(m_iFOV/2)·3/4)`, the engine's 4:3-defined horizontal FOV.
- **Drawn radius:**
  - `r = max(rTrue + max(gap, 0)·s, rMin)`.
  - `rMin = dot/2 + thickness + 2 px`. That floor only ever makes the circle *larger* than the truth, for
    example for the MP5's spread-0 first shot.
  - Rising is instant. Falling is smoothed with τ = 40 ms, so the circle is never smaller than the true
    spread at the moment of firing.
- **Upper clamp:** `0.6 · ScreenHeight/2` (edge case: very high spread stays on screen and does not fill
  the view). Above it the circle is no longer exact; only extreme airborne pistol spreads reach that (for
  example Python airborne at maximum, 0.675). These are not in the criterion 5 test states. See OQ-B2.
- **Other weapons and `tf_crosshair_dynamic 0`:**
  - Other weapons: `r = gap_px` from §4.2 (movement only).
  - Dynamic off: `rTrue` uses the weapon's resting spread (`NextSpread` with a reset state, standing),
    so the circle does not move.

### 4.4 Drawing (crisp and anti-aliased, criterion 9 and the resolution edge case)

- **Scale:** `s = ScreenHeight / 480` for every 480-unit setting. This gives the same relative size at
  every aspect ratio. CS scales by width, which would grow the crosshair on ultra-wide screens.
- **Lines (styles 0/1):**
  - four axis-aligned quads, **snapped to whole pixels**;
  - thickness `max(1, round(thickness·s))`, centred like [CSC] (`x0 = cx − t/2`);
  - drawn with TriAPI quads on a white texture (`Tri_BindWhite`, P9).
- **Dot (styles 1/2):** a triangle fan with a 1-pixel feathered rim. Each vertex gets its own colour:
  alpha 1 inside, 0 on the outer feather ring. Sub-pixel sizes are drawn at least 1 px.
- **Ring (style 2):** a triangle strip with three rings: inner feather (alpha 0→1, 1 px), core
  (thickness), and outer feather (1→0, 1 px). Segments = `clamp(2πr/3, 32, 128)`. Per-vertex alpha gives
  anti-aliasing at any radius without new textures (no new art assets).
- **Outline:** the same shapes in black, 1 px larger, drawn first.
- **Render mode:** `kRenderTransTexture` (alpha blend). Additive is not offered; the default CS look
  comes from the green colour.
- **Cost:** at most about 400 vertices a frame, so well under 0.05 ms (edge case: frame time).
- **Lag:** the crosshair reads the latest predicted command (P10a sample) and ages it to `now`, so it
  follows the local predicted state with no network stutter. With `cl_lw 0` it follows the `TFAccuracy`
  fallback.

## 5. Module map and contract (signatures only)

New `client/hud_crosshair.cpp`, class in `client/hud.h`:

```cpp
class CHudCrosshair : public CHudBase
{
public:
	enum class Visibility { Hidden, Dynamic, StockZoom };

	int  Init( void ) override;                 // cvars, HUD_ACTIVE, AddHudElem
	int  VidInit( void ) override;              // reset gap/alpha/smoothing; forget sprites
	int  Draw( float flTime ) override;         // draws only when m_visibility == Dynamic

	void SetStockSprites( const WEAPON *weapon, bool onTarget ); // called by CHudAmmo instead of SetCrosshair
	void UpdateStock( void );                   // called by CHud::Redraw every frame (§4.1)
	void OnLocalShot( int weaponId );           // called by local bullet fire events (§4.2)
	Visibility ComputeVisibility( void ) const; // pure on gHUD state + cvars

private:
	struct Settings { int style; float size, thickness, gap, dot; int r, g, b; float alpha; bool outline, dynamic; };
	Settings ReadSettings( void );              // clamps (§3)
	float    LineGap( const LocalAccuracySample &s, float dt );     // §4.2
	float    CircleRadiusPx( const LocalAccuracySample &s, double now, float gapPx ); // §4.3
	void     DrawLines( const Settings &st, float gapPx, float lengthPx, float alpha );
	void     DrawDot( const Settings &st, float alpha );
	void     DrawRing( const Settings &st, float radiusPx, float alpha );

	Visibility m_visibility;
	SpriteHandle m_hZoom; wrect_t m_rcZoom;     // recorded by SetStockSprites
	SpriteHandle m_hStockApplied;               // last value passed to SetCrosshair
	float m_flGap, m_flAlpha, m_flShownRadius;
	double m_flPrevTime;
};
```

Pure helpers for the self-test, in `client/crosshair_math.h` (header-only or with a `.cpp`):

```cpp
namespace crosshair_math {
struct GapProfile { float minGap, deltaGap; bool air, run, duck; };
const GapProfile &GetGapProfile( int weaponId );                     // §4.2 table, default row for unknown IDs
float MovementFactor( const GapProfile &p, const tf_accuracy::Movement &m );
float DecayGap( float gap, float minGap, float dt );                 // closed form, §4.2
float KickGap( float gap, float deltaGap );                          // min(gap + delta, 15)
float SpreadToPixels( float spread, float fovYDeg, int screenH );    // §4.3
float FovYFallback( float fovXDeg );                                 // 4:3 rule
int   ClampStyle( float v );                                         // 0..2, else 0
bool  ParseColor( const char *s, int &r, int &g, int &b );           // false → caller uses default
float ClampSetting( float v, float lo, float hi, float fallback );   // non-finite → fallback
}
```

Other changes:
- `client/ammo.cpp`: the five `SetCrosshair` calls are replaced (§4.1).
- `client/hud.h` / `hud.cpp`: `CHudCrosshair m_Crosshair;`, `Init`/`VidInit`, and
  `int m_iObserverMode;`.
- `client/hud_redraw.cpp`: `m_Crosshair.UpdateStock()` before the element loop.
- `client/entity.cpp`: `gHUD.m_iObserverMode = client->iuser1;`.
- `client/events/glock_fire_event.cpp`, `python_fire_event.cpp`, `mp5_fire_event.cpp` (bullet path only),
  `shotgun_fire_event.cpp`: `if (IsEventLocal()) gHUD.m_Crosshair.OnLocalShot(id);`.
- `client/render/gl_backend.cpp` and `gl_local.h`: `tr.mainFovY` recorded for `RP_NORMALPASS()`.
- `client/CMakeLists.txt`: the new sources.

## 6. Extensibility

- The gap profiles are a table keyed by weapon ID, like P10a's accuracy profiles.
- Styles are a `switch` over three small draw functions. A fourth style (for example a T-shape) is one
  more case plus a clamp change.
- All appearance is cvar-driven, which is ready for the deferred Options page (F10.5). That page will
  only write these cvars.

## 7. Files to create / change (fork, branch `tf/p10b-dynamic-crosshair` from `tf-base-5`)

| Path | Change |
|---|---|
| `client/hud_crosshair.cpp` | **new**, `CHudCrosshair` |
| `client/crosshair_math.h` (+ `.cpp`) | **new**, pure helpers |
| `client/crosshair_selftest.cpp` | **new**, `TF_DEV_TESTS` only |
| `client/hud.h`, `hud.cpp`, `hud_redraw.cpp`, `entity.cpp`, `ammo.cpp` | §5 |
| `client/events/glock_fire_event.cpp`, `python_fire_event.cpp`, `mp5_fire_event.cpp`, `shotgun_fire_event.cpp` | `OnLocalShot` |
| `client/render/gl_backend.cpp`, `client/render/gl_local.h` | `tr.mainFovY` |
| `client/CMakeLists.txt` | new sources |

In `hl` (branch `features/p10b-dynamic-crosshair`): the gitlink bump (`tf-base-6`), a README "Crosshair"
section (the cvar table from §3), the approved mockup link recorded by the product-owner in
`description.txt`, and `evidence/`.

## 8. Mockup to approve before implementation (OQ9)

The mockup is a static page (as P9's was) at 1920×1080 showing a 3×3 grid: styles 0, 1 and 2 × at rest,
running, and after a 10-shot spray. Each cell is drawn with the numbers this design produces:
- **Styles 0/1:** Glock lines.
  - rest: gap 8·2.25 = 18 px, length 11 px;
  - running: gap 12·2.25 = 27 px;
  - spray: gap at the 15 cap = 34 px, length (15 − 8)·0.5 + 5 = 8.5 → 19 px.
- **Style 2** at the default 90° (fovY 73.74°, `tan(fovY/2)` 0.75, so `px = spread·720` at 1080p):
  - Glock: rest 0.0100 → 7 px; running 0.0165 → 12 px; after 10 secondary shots 0.12 → 86 px.
  - MP5: rest and running stay at `rMin` ≈ 7 px (spread 0, OQ-B1); after a 10-shot spray 0.030 → 22 px.
  - Also show a Python airborne-spray cell: 0.675 → 486 px, clamped to 324 px, to show the clamp
    (OQ-B2).
- **Appearance:** default colour `50 250 50`, alpha 200, thickness 1 (2 px at 1080p), dot 2 (5 px), on
  one bright and one dark de_crossfire background crop.

The mockup can be produced by the developer, or by me on request. It must be approved, and the link
added to `description.txt` by the product-owner, before code starts.

## 9. Tests to define

There is no automated test suite. Tests are a clean x64 build, a `TF_DEV_TESTS` self-test and logged
smoke runs. **Existing tests that must change: none.**

### 9.1 `tf_crosshair_selftest` (client, `TF_DEV_TESTS` only)

| Function | Cases (every branch) |
|---|---|
| `GetGapProfile` | each of the 4 bullet weapons; crowbar; a thrown weapon; a projectile weapon; unknown ID → default row |
| `MovementFactor` | airborne (×2), ducking still (×0.5), ducking moving (blend from 1, not 0.5: CS precedence), still (1), speed 125.5 (1.25), speed 400 (1.5), a profile with a flag off (×1) |
| `DecayGap` | the 100 fps step equals CS's `gap − (0.013·gap + 0.1)` (±1e-5); 1 s at 30/60/144/1000 fps step sizes gives the same result (±1e-4); never below `minGap` |
| `KickGap` | adds delta; caps at 15 |
| `SpreadToPixels` | spread 0 → 0; 0.75 at fovY 73.74°, H 1080 → 540 px; doubling H doubles px; halving tan(fovY/2) doubles px (zoom) |
| `FovYFallback` | 90 → 73.74°; 40 → 30.51° |
| `ClampStyle` | −1, 0, 1, 2, 3, 7, 2.6, NaN → 0, 0, 1, 2, 0, 0, 2 (truncate, then range), 0 |
| `ParseColor` | `"50 250 50"` ok; `"300 -5 10"` → clamped 255 0 10; `"red"`, `""`, `"1 2"` → false |
| `ClampSetting` | below, inside, above, NaN, ±inf |
| `ComputeVisibility` | each Hidden cause on its own (crosshair 0, dead, intermission, observer, HIDEHUD_WEAPONS, HIDEHUD_ALL, no suit, no weapon); zoomed with sprite → StockZoom; zoomed without sprite → Hidden; zoomed and dead → Hidden; normal → Dynamic |

### 9.2 Evidence (logs in `plans/2026-11-30_2026-12-04/p10b-dynamic-crosshair/evidence/`; screenshots in `.tools\p10b\`, not committed)

| ID | Run | Pass condition (criteria) |
|---|---|---|
| E1 | build and `TF_DEV_TESTS` build | clean x64, no new warnings |
| E2 | `scripts\run.bat x64 +map de_crossfire`, `tf_crosshair_selftest` | all PASS; no `Host_Error` |
| E3 | styles 0/1/2 with each weapon: rest, run, jump, crouch, spray | screenshots match the approved mockup; lines widen and recover with CS timing; style 1 has the dot; other weapons do not kick when firing (1-4, 7) |
| E4 | style 2 circle check: `tf_spread_debug 1` + `tf_spread_log 1`, 50 shots per state (rest, running, crouched, after a 10-shot spray) for Glock, Python, MP5 and Shotgun pellets. The client logs `circle_tan = r_px·tan(fovY/2)/(H/2)` with each predicted shot | for ≥ 95 % of logged shots, `hypot(dx, dy) ≤ circle_tan` (computed from the log). Repeat at `default_fov 75/110`, at 1280×720 and 2560×1440, and zoomed-out after Python zoom (5, 6) |
| E5 | fresh config (delete `tf_crosshair_*` from `config.cfg`) | style 0, colour 50 250 50, dynamic 1 (9) |
| E6 | set every cvar to a valid value, then to each bad value in §9.1; restart the game | updates on the next frame; bad values are clamped or default and never crash or vanish; values persist after restart (10-12) |
| E7 | `tf_crosshair_dynamic 0` while running and spraying | the crosshair does not move; `tf_spread_log` still shows real spread (13) |
| E8 | listen server + second client: the server sets `tf_crosshair_style 2`; the client checks | the client is unaffected (14) |
| E9 | `crosshair 0` → `1`; die → respawn; `spectate` / observer modes; end-of-round intermission; `hud_draw 0`; SP start with no suit / no weapon | hidden / shown as required (15-18, 20) |
| E10 | crossbow and Python zoom in and out; die while zoomed; zoom at intermission; switch weapons quickly (mouse wheel spam) for 30 s, `host_framerate 0.01` recording | the stock zoom crosshair only while zoomed, never together with the new one, never the stock normal crosshair. Checked frame by frame in a 100 fps demo capture (19 and edge cases) |
| E11 | 1280×720, 1920×1080, 2560×1440, 1024×768, 2560×1080 | centred, crisp lines (no blurry half-pixels), the same size relative to height |
| E12 | `net_fakelag 150` on the second client, running and spraying | no stutter in the crosshair (prediction) |
| E13 | frame time with `r_speeds` / the P9 timing method, crosshair on and off | difference ≤ 0.05 ms |

## 10. Risks

- **R1 — Observer mode.** It depends on the server copying `pev->iuser1` into `clientdata_t`. If PrimeXT's
  `UpdateClientData` does not, add the copy there (one line in `server/client.cpp`). E9 checks it.
- **R2 — `tr.mainFovY` before the first frame, or with `gl_renderer 0`.** Use the fallback formula. E4
  covers the main path.
- **R3 — CS-like lines can look small at 1080p+ with height scaling.** `tf_crosshair_size` and
  `thickness` cover it; the mockup confirms the defaults.

## 11. Open questions for the human (each has a default)

- **OQ-B1: The MP5's first-shot spread is 0** (P10a OQ-A5). Its circle therefore stays at the minimum
  size, about 7 px, until the first shot, **even while running or jumping**, because a CS MP5 first shot is
  perfect in every state. It only grows once you fire.
  - Default: keep it (honest and CS-faithful).
  - My recommendation is P10a's OQ-A5 alternative (`acc(0) = 0.45`). With it the MP5 circle reacts to
    movement before firing: 0.018 → 13 px at rest, 0.027 → 20 px running, 0.09 → 65 px airborne. That
    choice is made in P10a; this design follows it automatically.
- **OQ-B2: The circle's upper clamp** at 60 % of half the screen height. Airborne pistol sprays can need
  more.
  - Default: clamp (the edge case says "does not fill the view"). The circle is then not exact in those
    extreme states only.
- **OQ-B3: Line scale by screen height** (the same relative size at every aspect ratio) rather than CS's
  width-based `cl_crosshair_size auto`.
  - Default: height. The edge case asks for the same relative size.

## 12. Done when

- The mockup is approved and linked in `description.txt` (by the product-owner). The fork PR
  `tf/p10b-dynamic-crosshair` is merged and tagged `tf-base-6`. The `hl` PR
  `features/p10b-dynamic-crosshair` bumps the gitlink.
- `tf_crosshair_selftest` passes. E1-E13 have passed with logs in `evidence/`. There are no `Host_Error`
  lines in SP or on the listen server with a second client.
- No Valve/CS content or large screenshots are committed. The engine is unchanged.
- The conventions followed are: PrimeXT style (`CHudBase`, TriAPI with a white texture, `tr.` renderer
  globals), the `tf_` cvar prefix with `FCVAR_CLIENTDLL | FCVAR_ARCHIVE`, `TF_DEV_TESTS` self-tests, and
  the fork, tag and gitlink rules in `CLAUDE.md`.
