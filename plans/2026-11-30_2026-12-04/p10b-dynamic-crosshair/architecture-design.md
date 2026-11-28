# P10b — Dynamic crosshair HUD: architecture design

- **Task:** P10b (`plans/2026-11-30_2026-12-04/p10b-dynamic-crosshair/`). The requirement is in
  `description.txt`, which the product-owner owns; this file does not edit it.
- **Feature IDs:** F10.2, F10.3, F10.4 and criterion 21 (`../features.md`, `description.txt` change note).
  Goal and decisions: `../goal.md` (approved 2026-11-28).
- **Depends on:** **P10a, done and merged** (PrimeXT PRs #5 and #6, tags `tf-base-5` and `tf-base-6`;
  `hl` PR #9). This task uses P10a's shipped `GetLocalAccuracySample` / `LocalNextSpread` and its
  profile registry (§2.7). **The fork branch starts from `tf-base-6`.**
- **Status:** **design refreshed against `tf-base-6`; mockup produced (`mockup.html`, §8). Waiting for
  the human to approve both.** No code until then (description "Gate"). No existing test changes.
- **Sources:** `game/primext` at `tf-base-6`, and the CS 1.6 client reference **[CSC]** cs16-client
  `https://github.com/Velaron/cs16-client` at commit `4120cba6ca205bed0e0b5e02a9ed51e08d73b080`,
  `cl_dll/ammo.cpp`. It gives the line drawing (`DrawCrosshair()`), the decay curve, the alpha dip and the
  movement factors. Its per-weapon `Distances[][]` table is **no longer used**, because of criterion 21
  (§4.2).
- **Author:** architect agent, 2026-11-28. Revision 2 the same day, after P10a shipped. No production
  code was written.


**Revision 3 (2026-11-28, after the human tried the build):**
- **Size limits like CS.** [CSC] `cl_dll/ammo.cpp` caps the gap: `#define MAX_XHAIR_GAP 15` (line 1283) and, in `GetCrosshairGap` (1292-1464), `xhairGap = min(xhairGap + deltaGap, MAX_XHAIR_GAP)` on a shot, `xhairGap = max(xhairGap, minGap)`, and the user gap is added after the cap. CS scales by height: `ScaleForRes(value, height) = rint(value * height / 480)` (lines 1286-1290), the same as our `s`. We now use one generic cap: **the target gap is limited to `kMaxGap` = 15 units (33.75 px at 1080p; was unlimited, 95 px at 1080p for a Glock secondary spray in the mockup), the user gap is added after the cap, and the circle radius is limited to the same `kMaxGap · s` px (was 324 px).** The line length stays `size + 0.5 · (gap - restGap)`, so with the gap capped it is at most about 10 units (CS: `(distance - minDistance) · 0.5 + 5`). Per-weapon `Distances`/`minGap` tables are still not used (criterion 21).
- **Transparency.** Default `tf_crosshair_alpha` 200 -> 130 (51 %). One alpha is applied to lines, dot, ring and the outline (the outline is not more opaque than the colour); the CS fire dip is relative: 40 units per shot down to 0.6 · alpha (78 at the default), recovering at 200 units/s up to alpha.
- **Circle exactness.** Because the circle is capped at 0.047 tangent units at 1080p (15 · 2.25 px / 720 px per unit), it is exact for the Glock primary, the Python and the MP5 up to the CS limit, but no longer for the Shotgun (resting spread 0.0675), the Glock secondary beyond 0.047, and airborne pistols. E4 reports the share of impacts inside the circle per state.

**Revision 4 (2026-11-28, circle minimum):** the human found the resting circle too small (7 px at 1080p). The minimum radius `rMin` is now `max(5 · s, dot/2 + thickness + 2)` px, 5 units = 11.25 px at 1080p (7.5 px at 720p, 15 px at 1440p). Reason: the 4.5 px dot has a radius of 2.25 px and the ring is 2.25 px thick, so r = 11.25 px leaves about 8 px of clear space between dot and ring (before: 2.5 px); it is a third of the CS maximum (33.75 px), so there is still room to grow. Below `rMin` the circle is larger than the spread, so the share of impacts inside it can only rise (criterion 5 is not hurt); the circle is exact (radius = spread) only from spread 0.0156 (11.25 px at 1080p) up to the cap 0.0469. The MP5 before its first shot, and a resting Glock (0.0100) or Python (0.0130), are drawn at the floor.

**Revision 5 (2026-11-28, real transparency and smooth ring):** the human saw a jagged circle and a "cheap" solid colour. Root cause: the engine TriAPI `Color4f(r, g, b, a)` in `kRenderTransTexture` mode multiplies the colour by `a` and sends alpha 1.0 to OpenGL (`ref/gl/gl_triapi.c` `TriColor4f`), so the vertex alpha only darkened the colour (alpha 130 = dark opaque green) and the 1 px edge feather faded to black instead of transparent (black specks, the "incisors"). Fix: alpha now lives in the texture. Twelve tiny 2x1 RGBA textures (alpha [0, A], linear filter, A from 0.6 x alpha up to alpha) are baked only when `tf_crosshair_alpha` changes; sampling u = 0.75 gives solid alpha A and u 0.25..0.75 a linear 1 px edge ramp; the vertex colour is plain r, g, b. The CS fire dip picks another texture level, so it changes real alpha. Lines are solid quads, the dot a fan with a soft rim, the ring three strips (inner edge, core, outer edge) with at least 48 segments (one per 2.5 px of circumference); the outline is drawn beside the shapes (not under them) so it never darkens the colour. Default `tf_crosshair_alpha` stays 130 (now truly 51 % transparent).
**Changes in revision 2:**
- base `tf-base-6`;
- the real P10a sample API and the 6-byte `TFAccuracy` payload;
- the line gap is now derived from the profile's spread, with no per-weapon table and no per-weapon event
  hooks (criterion 21; Python and Shotgun do not widen when spraying, per the change note);
- shots are detected generically from the sample;
- observer detection matches what PrimeXT actually has;
- the mockup is done.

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
   - the engine cvar `crosshair`.
   - **Spectating, as it actually exists at `tf-base-6`:** PrimeXT has no CS-style spectator modes.
     - `CBasePlayer::StartObserver` (`server/player.cpp:1334`) is only the HL death camera, and the
       player is dead then.
     - The `spectate` command is for HLTV proxies only (`FL_PROXY`, `server/client.cpp:479`).
     - Nothing sets `iuser1` (`UpdateClientData` does not copy it).
     - Observer detection is therefore: dead, or `FL_SPECTATOR`/`FL_PROXY` in the local clientdata
       flags, or `iuser1 != 0`. The last case covers a future spectator mode.
5. **The true field of view** is what the PrimeXT renderer used for the main pass: `rvp->fov_y` in
   `client/render/gl_backend.cpp:477`. It includes the underwater warp, and the engine has already
   applied its widescreen adjustment. Mirror, portal and other passes also write `RI->view`, so only the
   `RP_NORMALPASS()` value may be kept.
6. **Local shot events** run in `client/events/*_fire_event.cpp` with `IsEventLocal()`. CS increments its
   crosshair shot counter there ([CSC] `cl_dll/events/event_*.cpp`: `++g_iShotsFired`). **P10b does not
   use them:** that would be per-weapon crosshair code, which criterion 21 rules out. Shots are detected
   from the accuracy sample instead (§4.2).
7. **What P10a shipped (`tf-base-6`):**
   - `client/weapon_predicting_context.h` declares
     `bool GetLocalAccuracySample(LocalAccuracySample &out)` and
     `float LocalNextSpread(const LocalAccuracySample &s, double now)`.
   - `LocalAccuracySample` = `{ valid, weaponId, profile (nullptr = no profile), state {accuracy, shots,
     age}, movement {onGround, ducking, speed2D}, secondaryHeld, predicted, sampleTime
     (GetClientTime()), lastShotSpread }`.
   - The predicted sample is used while it is younger than 0.5 s and `cl_lw` > 0. Otherwise the
     `TFAccuracy` fallback is used, with movement from `V_CalcRefdef` and `EV_LocalPlayerDucking`.
   - **`TFAccuracy` is 6 bytes:** `BYTE weaponId, SHORT accuracy×1000, BYTE shots, SHORT
     lastShotSpread×10000`. It is sent on every counted shot and on deploy, reload and holster resets.
     The reset messages carry `lastShotSpread = 0`.
   - **Profile registry:** `tf_accuracy::GetProfile(id)` looks up `kRegistry[]` in
     `game_shared/weapons/tf_accuracy.cpp`. A new weapon is a `Profile` plus one registry row
     (documented in `tf_accuracy.h`, with M1911 and M4A1 examples).
   - **Glock secondary TF extension (PR #6):** moving = standing × 1.5 (0.45·(1−acc); 0.0450 at rest
     accuracy), so moving is wider than standing for every bullet weapon.
   - **The MP5 keeps `acc(0) = 0`** (P10a OQ-A5 default): its first shot after deploy, reload or full
     recovery has spread 0 in every state.
   - **No sustained-fire widening for Python or Shotgun** (P10a OQ-A2 and OQ-A4 defaults; evidence E5:
     Python flat at 0.0130).
   - Real values used by the mockup come from `../p10a-accuracy-model/evidence/group-tables.txt` and
     `E5-*.log`.

## 3. Database / API / environment changes

- **Database changes:** none.
- **API changes:** none. No new network messages; P10a's 6-byte `TFAccuracy` is reused unchanged, so
  there is no protocol change.
- **Environment variables:** none. Console variables, all `FCVAR_CLIENTDLL | FCVAR_ARCHIVE` (criteria 10,
  12, 14: client-side and archived to `config.cfg`, so a server cannot set them):

| Cvar | Default | Valid range / clamp | Meaning |
|---|---|---|---|
| `tf_crosshair_style` | `0` | integer 0..2; anything else → 0 | 0 CS lines, 1 CS lines + dot, 2 circle + dot |
| `tf_crosshair_size` | `5` | 1..40 (≤ 0 → 1) | line length in 480-line units (CS's base length is 5, [CSC]) |
| `tf_crosshair_thickness` | `1` | 0.5..10 (≤ 0 → 0.5); never under 1 physical pixel | line and ring thickness, 480-line units |
| `tf_crosshair_gap` | `0` | −4..20 | extra gap added to the base gap G0 = 4 (480-line units, the CS default `minGap`). Style 2 ignores negative values, so the circle never shrinks below the true spread |
| `tf_crosshair_color` | `"50 250 50"` | three integers 0..255; an unparsable or short string → default | CS green, the [CSC] `cl_crosshair_color` default |
| `tf_crosshair_alpha` | `130` (was 200, revision 3) | 25..255 | opacity of every part (lines, dot, ring, outline); the floor of 25 keeps it from vanishing (edge case). Hiding is `crosshair 0` |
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
  Hidden    if crosshair cvar == 0, dead, intermission, observing (§2.4), HIDEHUD_WEAPONS|HIDEHUD_ALL,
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
- **Observing:**
  - `HUD_TxferLocalOverrides` stores `client->flags` and `client->iuser1` into `gHUD.m_iLocalFlags` and
    `gHUD.m_iObserverMode`.
  - Observing = `m_fPlayerDead || (m_iLocalFlags & (FL_SPECTATOR|FL_PROXY)) || m_iObserverMode != 0`
    (criterion 17, §2.4).

### 4.2 Gap dynamics for styles 0 and 1 (CS-like, approximate; OQ7; criterion 21)

**Revision 2:**
- Revision 1 copied CS's per-weapon `Distances` table and a per-weapon fire-event kick. Both are
  per-weapon crosshair code, and criterion 21 forbids that.
- The kick also widened the lines when spraying weapons that do not really widen (Python, Shotgun),
  which the change note says must not happen.
- The lines now follow the profile's real spread and keep CS's look and timing. **One formula serves
  every weapon. A weapon gets its behaviour from its profile, or from having no profile.**

- **Target gap** (480-line units, then × `s`):
  `target = G0 · M(movement) + spreadPx/s + tf_crosshair_gap`, where:
  - `G0 = 4`, the [CSC] default `minGap`;
  - `spreadPx = SpreadToPixels(LocalNextSpread(sample, now))`, the same conversion as the circle (§4.3);
    it is 0 when the weapon has no profile;
  - `M` is the [CSC] movement factor: airborne ×2; otherwise ducking-and-still ×0.5; otherwise
    `lerp(1, 1.5, tf_accuracy::SpeedBlend(speed2D))`, the P10a speed blend, shipped.

  Movement therefore always moves the lines, even when the spread itself does not:
  - weapons with no profile (criterion 7);
  - the MP5 before its first shot (spread 0, §2.7).

  For bullet weapons the spread term adds the real effect of movement and sustained fire. The Python and
  Shotgun spread does not grow under sustained fire, so their lines do not widen either.
- **Shown gap:**
  - Rises at once to the target.
  - Falls on CS's decay curve, kept from [CSC] and made frame-rate independent:
    `excess = (excess + c)·0.987^(100·Δt) − c`, with `c = 0.1/0.013`, applied to `shown − target`
    (clamped at 0). At 100 fps this is CS's `gap −= 0.013·gap + 0.1` per frame.
- **Line length**, as in CS (length grows with the gap):
  `length = size + 0.5·(shown − restGap)`, clamped to `[size, 3·size]`.
  `restGap` is the target for a standing player with a reset state.
- **Shot detection (generic, for the alpha dip only):**
  - A shot = the sample's `state.age` dropped since the previous frame, for the same `weaponId`.
  - `TFAccuracy` fallback: a message with `lastShotSpread > 0` or `shots` increased. Reset messages have
    0 and 0. The MP5's spread-0 first shot raises `shots`, so it is still detected. No protocol change.
- **Alpha dip**, as in CS: −40 per shot, down to 120/255 of `tf_crosshair_alpha`, recovering at
  200 units/s.
- **`tf_crosshair_dynamic 0`:** `M = 1`, the spread term is the weapon's resting spread
  (`NextSpread` with a reset state, standing), and there is no alpha dip.

### 4.3 Circle radius for style 2 (exact; criteria 5 and 6)

- **Any weapon with a profile** (criterion 21; there is no weapon-ID branch):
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
  - `rMin = max(5·s, dot/2 + thickness + 2)` px (revision 4: 11.25 px at 1080p; it was 6.5 px). That floor only ever makes
    the circle *larger* than the truth, for example for the MP5's spread-0 first shot.
  - Rising is instant. Falling is smoothed with τ = 40 ms, so the circle is never smaller than the true
    spread at the moment of firing.
- **Upper clamp (revision 3):** the CS maximum, `kMaxGap · s` = 15 · ScreenHeight/480 px (33.75 px at 1080p), plus a positive `tf_crosshair_gap`. It was 0.6 · ScreenHeight/2 (324 px at 1080p). Above the cap the circle is no longer exact (accepted, OQ-B2). Most Glock, Python and MP5 states stay below it; the Shotgun and the sprayed Glock secondary do not (see the revision 3 note).
  the view). Above it the circle is no longer exact; only extreme airborne pistol spreads reach that (for
  example Python airborne at maximum, 0.675). These are not in the criterion 5 test states. See OQ-B2.
- **Other weapons and `tf_crosshair_dynamic 0`:**
  - Weapons with no profile: `r = shown line gap` from §4.2 (movement only, criterion 7).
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
	Visibility ComputeVisibility( void ) const; // pure on gHUD state + cvars

private:
	struct Settings { int style; float size, thickness, gap, dot; int r, g, b; float alpha; bool outline, dynamic; };
	Settings ReadSettings( void );              // clamps (§3)
	bool     DetectShot( const LocalAccuracySample &s );            // §4.2, generic (age drop / message rule)
	float    LineGapPx( const LocalAccuracySample &s, double now, float dt, const Settings &st ); // §4.2
	float    CircleRadiusPx( const LocalAccuracySample &s, double now, float lineGapPx, const Settings &st ); // §4.3
	void     DrawLines( const Settings &st, float gapPx, float lengthPx, float alpha );
	void     DrawDot( const Settings &st, float alpha );
	void     DrawRing( const Settings &st, float radiusPx, float alpha );

	Visibility m_visibility;
	SpriteHandle m_hZoom; wrect_t m_rcZoom;     // recorded by SetStockSprites
	SpriteHandle m_hStockApplied;               // last value passed to SetCrosshair
	float m_flShownGap, m_flAlpha, m_flShownRadius;
	int   m_iLastWeaponId; float m_flLastAge; int m_iLastShots; double m_flLastMsgTime;	// shot detection
	double m_flPrevTime;
};
```

Inputs come only from P10a's shipped API: `GetLocalAccuracySample`, `LocalNextSpread`,
`tf_accuracy::NextSpread`/`ResetState` (dynamic off), and `tf_accuracy::SpeedBlend`. **No weapon IDs
appear in P10b code.** Criterion 21 is met by construction: a new weapon added through `kRegistry`
gets lines and an exact circle automatically.

Pure helpers for the self-test, in `client/crosshair_math.h` (header-only or with a `.cpp`):

```cpp
namespace crosshair_math {
constexpr float kBaseGap = 4.0f;                                     // [CSC] default minGap (480 units)
float MovementFactor( const tf_accuracy::Movement &m );              // air 2, duck-still 0.5, else lerp(1, 1.5, SpeedBlend)
float TargetGap( float spreadPx480, const tf_accuracy::Movement &m, float userGap, bool dynamic ); // §4.2
float DecayExcess( float excess, float dt );                         // CS curve, closed form, >= 0
float LineLength( float shownGap, float restGap, float size );       // clamp [size, 3*size]
float SpreadToPixels( float spread, float fovYDeg, int screenH );    // §4.3
float FovYFallback( float fovXDeg );                                 // 4:3 rule
int   ClampStyle( float v );                                         // 0..2, else 0
bool  ParseColor( const char *s, int &r, int &g, int &b );           // false → caller uses default
float ClampSetting( float v, float lo, float hi, float fallback );   // non-finite → fallback
}
```

Other changes:
- `client/ammo.cpp`: the five `SetCrosshair` calls are replaced (§4.1).
- `client/hud.h` / `hud.cpp`: `CHudCrosshair m_Crosshair;` (after `m_SpreadDebug`), `Init`/`VidInit`,
  and `int m_iObserverMode, m_iLocalFlags;`.
- `client/hud_redraw.cpp`: `m_Crosshair.UpdateStock()` before the element loop.
- `client/entity.cpp`: `gHUD.m_iObserverMode = client->iuser1; gHUD.m_iLocalFlags = client->flags;`.
- `client/render/gl_backend.cpp` and `gl_local.h`: `tr.mainFovY` recorded for `RP_NORMALPASS()`.
- `client/CMakeLists.txt`: the new sources.
- **No changes** to `client/events/*`, `game_shared/weapons/*` or the P10a sample API.

## 6. Extensibility

- No per-weapon crosshair data at all. Everything comes from the P10a profile (criterion 21). A future
  M1911 or M4A1 needs only its `kRegistry` row.
- Styles are a `switch` over three small draw functions. A fourth style (for example a T-shape) is one
  more case plus a clamp change.
- All appearance is cvar-driven, which is ready for the deferred Options page (F10.5). That page will
  only write these cvars.

## 7. Files to create / change (fork, branch `tf/p10b-dynamic-crosshair` from `tf-base-6`)

| Path | Change |
|---|---|
| `client/hud_crosshair.cpp` | **new**, `CHudCrosshair` |
| `client/crosshair_math.h` (+ `.cpp`) | **new**, pure helpers |
| `client/crosshair_selftest.cpp` | **new**, `TF_DEV_TESTS` only |
| `client/hud.h`, `hud.cpp`, `hud_redraw.cpp`, `entity.cpp`, `ammo.cpp` | §5 |
| `client/render/gl_backend.cpp`, `client/render/gl_local.h` | `tr.mainFovY` |
| `client/CMakeLists.txt` | new sources |

In `hl` (branch `features/p10b-dynamic-crosshair`): the gitlink bump (to the next tag, `tf-base-7`), a
README "Crosshair" section (the cvar table from §3), the approved mockup reference recorded by the
product-owner in `description.txt`, and `evidence/`.

## 8. Mockup (produced 2026-11-28, waiting for approval)

**File:** `plans/2026-11-30_2026-12-04/p10b-dynamic-crosshair/mockup.html`.
- One self-contained HTML page with inline SVG, about 12 KB. No images, no game content.
- P9's mockup was a claude.ai artifact linked from `description.txt`. This one is a repo file in the task
  folder, as the coordinator asked.
- It was generated by a small Node script (not committed) that implements §4.2 to §4.4 with the default
  settings.
- Each panel is a 300×300 px crop at **true 1:1 scale** of a 1920×1080 screen, over a plain light/dark
  diagonal background.

Fixed values for every panel:
- `s = 2.25`, `G0 = 9 px`, line length 11.25 px, thickness 2 px, dot 5 px, `rMin` 6.5 px, `rMax` 324 px;
- `default_fov 90`, so fovY 73.74° and 1.0 spread = 720 px;
- colour 50 250 50, alpha 200.

**Main grid: the Glock** (Glock-18 profile). It is the one weapon that shows all three states clearly:
- moving is wider than standing (PR #6);
- the secondary sprays up to the 0.12 cap in 10 shots;
- the Python and Shotgun do not widen under sustained fire, and the MP5 is 0 before its first shot.

All spreads are real P10a values from `group-tables.txt` and `E5-glocksec.log`:

| Panel | Spread (source) | Styles 0/1: gap, line | Style 2: radius | Alpha |
|---|---|---|---|---|
| At rest (standing, primary) | 0.0100 (E3/E4 pri stand) | 16 px, 11 px | 7 px (spread 7.2 px) | 200 |
| Running (≥ 250 u/s, primary) | 0.0165 (E4 pri move) | 25 px (9×1.5 + 11.9), 16 px | 12 px | 200 |
| Spraying (secondary held, after 10 shots) | 0.1200 (E5 sec cap) | 95 px (9 + 86.4), 34 px (3× size cap) | 86 px | 94 (CS dip) |

**Second strip: the MP5** (MP5 Navy profile), styles 0 and 2. It shows OQ-B1:

| Panel | Spread | Style 0: gap, line | Style 2: radius |
|---|---|---|---|
| At rest (no shot yet) | 0 (E3) | 9 px, 11 px | 6.5 px (`rMin`) |
| Running (no shot yet) | 0 (acc(0) = 0) | 14 px (movement factor only), 14 px | 6.5 px (`rMin`): does not grow |
| Spraying (10 shots) | 0.0300 (E5 cap) | 31 px, 22 px | 22 px |

The clamp case is described in the formula notes rather than drawn: Python airborne at maximum would
need 0.675 → 486 px, and is drawn at 324 px. Once the mockup is approved, the product-owner records the
approval and the file reference in `description.txt`.

## 9. Tests to define

There is no automated test suite. Tests are a clean x64 build, a `TF_DEV_TESTS` self-test and logged
smoke runs. **Existing tests that must change: none.**

### 9.1 `tf_crosshair_selftest` (client, `TF_DEV_TESTS` only)

| Function | Cases (every branch) |
|---|---|
| `MovementFactor` | airborne (×2), ducking still (×0.5), ducking moving (blend from 1, not 0.5: CS precedence), still (1), speed 125.5 (≈1.25 via `SpeedBlend`), speed 400 (1.5) |
| `TargetGap` | spread 0 + still = G0; spread term added; user gap added (negative allowed); dynamic off → M = 1 |
| `DecayExcess` | the 100 fps step equals CS's `x − (0.013·x + 0.1)` (±1e-5); 1 s at 30/60/144/1000 fps step sizes gives the same result (±1e-4); never below 0 |
| `LineLength` | at rest = size; grows by half the excess; capped at 3× size; never below size |
| `CHudCrosshair::DetectShot` (on a sample stub) | age drop → shot; same age → none; weapon changed → none; message with `lastShotSpread > 0` → shot; with `shots` increased and spread 0 (MP5 first shot) → shot; reset message (0/0) → none |
| Criterion 21 | a stub profile not in the registry (an M1911-like `Pistol`) passed through `NextSpread` → `TargetGap`/radius gives the expected pixels, with no weapon-ID input |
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
| E3 | styles 0/1/2 with each weapon: rest, run, jump, crouch, spray | screenshots match the approved mockup; lines widen and recover with CS timing; style 1 has the dot; other weapons react to movement only; Python and Shotgun lines do not widen when spraying (change note); Glock secondary is wider moving than standing (1-4, 7) |
| E4 | style 2 circle check: `tf_spread_debug 1` + `tf_spread_log 1`, 50 shots per state (rest, running, crouched, after a 10-shot spray) for Glock, Python, MP5 and Shotgun pellets. The client logs `circle_tan = r_px·tan(fovY/2)/(H/2)` with each predicted shot | for ≥ 95 % of logged shots, `hypot(dx, dy) ≤ circle_tan` (computed from the log). Repeat at `default_fov 75/110`, at 1280×720 and 2560×1440, and zoomed-out after Python zoom (5, 6) |
| E5 | fresh config (delete `tf_crosshair_*` from `config.cfg`) | style 0, colour 50 250 50, dynamic 1 (9) |
| E6 | set every cvar to a valid value, then to each bad value in §9.1; restart the game | updates on the next frame; bad values are clamped or default and never crash or vanish; values persist after restart (10-12) |
| E7 | `tf_crosshair_dynamic 0` while running and spraying | the crosshair does not move; `tf_spread_log` still shows real spread (13) |
| E8 | listen server + second client: the server sets `tf_crosshair_style 2`; the client checks | the client is unaffected (14) |
| E9 | `crosshair 0` → `1`; die → respawn (the death camera is the only observer mode in PrimeXT); end-of-match intermission (`mp_timelimit`); `hud_draw 0`; SP start with no suit / no weapon | hidden / shown as required (15-18, 20) |
| E14 | criterion 21: in a `TF_DEV_TESTS` build, temporarily register a test profile for the crossbow ID (dev-only `tf_test_profile` command, not shipped) | the crossbow gets dynamic lines and an exact circle with no crosshair code change; `tf_spread_log` agrees with the circle (21) |
| E10 | crossbow and Python zoom in and out; die while zoomed; zoom at intermission; switch weapons quickly (mouse wheel spam) for 30 s, `host_framerate 0.01` recording | the stock zoom crosshair only while zoomed, never together with the new one, never the stock normal crosshair. Checked frame by frame in a 100 fps demo capture (19 and edge cases) |
| E11 | 1280×720, 1920×1080, 2560×1440, 1024×768, 2560×1080 | centred, crisp lines (no blurry half-pixels), the same size relative to height |
| E12 | `net_fakelag 150` on the second client, running and spraying | no stutter in the crosshair (prediction) |
| E13 | frame time with `r_speeds` / the P9 timing method, crosshair on and off | difference ≤ 0.05 ms |

## 10. Risks

- **R1 — Observer mode.** PrimeXT has no CS spectator modes (§2.4). Death-camera observing is covered by
  "dead". HLTV proxies are covered by `FL_SPECTATOR`/`FL_PROXY`. `iuser1` is checked for any future
  spectator mode, but nothing sets it today, and that is not this task's to add.
- **R4 — The E14 test profile hook.** `tf_test_profile` needs a dev-only override in `GetProfile`
  (`TF_DEV_TESTS`), touching P10a code. If that is unwanted, E14 becomes a self-test case only (§9.1,
  "Criterion 21").
- **R2 — `tr.mainFovY` before the first frame, or with `gl_renderer 0`.** Use the fallback formula. E4
  covers the main path.
- **R3 — CS-like lines can look small at 1080p+ with height scaling.** `tf_crosshair_size` and
  `thickness` cover it; the mockup confirms the defaults.

## 11. Open questions for the human (each has a default)

- **OQ-B1: The MP5's first-shot spread is 0.** P10a shipped `acc(0) = 0` (the OQ-A5 default). The style 2
  circle therefore stays at `rMin` (6.5 px) until the first shot, **even while running or jumping**,
  because a CS MP5 first shot is perfect in every state. The lines (styles 0/1) do react through the
  movement factor: 9 → 14 px running (mockup, MP5 strip).
  - Default: keep it (honest; the circle is exact).
  - The alternative needs a P10a change (`acc(0) = 0.45`, one profile behaviour), which would be a new
    P10a task. With it the circle is 13 px at rest, 20 px running and 65 px airborne. Tell me through
    the coordinator if the human wants it.
- **OQ-B2: The circle's upper clamp** at 60 % of half the screen height. Airborne pistol sprays can need
  more.
  - Default: clamp (the edge case says "does not fill the view"). The circle is then not exact in those
    extreme states only.
- **OQ-B3: Line scale by screen height** (the same relative size at every aspect ratio) rather than CS's
  width-based `cl_crosshair_size auto`.
  - Default: height. The edge case asks for the same relative size.
- **OQ-B4 (new, revision 2): Lines are profile-driven, not a copy of CS's per-weapon table.** Criterion
  21 and the change note required it. The lines still look and decay like CS, and still approximate the
  spread (OQ7). But a weapon's resting gap is now `G0` + its real resting spread rather than CS's fixed
  per-weapon `minGap`: Glock 16 px instead of CS's 18 px at 1080p.
  - Default: as designed.
- **OQ-B5: The small resting circle.** The exact circle for a resting Glock is 7 px around a 5 px dot,
  which looks crowded in the mockup.
  - Default: keep it exact. A player can raise `tf_crosshair_gap` (it adds to the radius) or lower
    `tf_crosshair_dot`.
  - Alternative: default `tf_crosshair_dot 1` (2 px) for a cleaner rest look.

## 12. Done when

- The mockup is approved and recorded in `description.txt` (by the product-owner). The fork PR
  `tf/p10b-dynamic-crosshair` (from `tf-base-6`) is merged and tagged `tf-base-7`. The `hl` PR
  `features/p10b-dynamic-crosshair` bumps the gitlink.
- `tf_crosshair_selftest` passes. E1-E14 have passed with logs in `evidence/`. There are no `Host_Error`
  lines in SP or on the listen server with a second client.
- No Valve/CS content or large screenshots are committed. The engine is unchanged.
- The conventions followed are: PrimeXT style (`CHudBase`, TriAPI with a white texture, `tr.` renderer
  globals), the `tf_` cvar prefix with `FCVAR_CLIENTDLL | FCVAR_ARCHIVE`, `TF_DEV_TESTS` self-tests, and
  the fork, tag and gitlink rules in `CLAUDE.md`.
