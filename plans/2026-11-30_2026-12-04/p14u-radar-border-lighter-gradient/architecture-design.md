# P14u — Radar: lighter, translucent, thinner grey-gradient border: architecture design

- **Task:** P14u (`plans/2026-11-30_2026-12-04/p14u-radar-border-lighter-gradient/`). Feature ID: **F12.20** (proposed;
  the product-owner adds it to `features.md`).
- **Depends on:** P14s (ring, `MinimapMath::BorderWidth/Layout/BorderGreyAt`, `hud_style::GradientGrey`; tf-base-102),
  P14t (tf-base-103), P12a / P12f / P12k (panel gradient `kTopGrey` 96, `kBottomGrey` 32, `RowGrey`).
- **Branches:** fork `tf/p14u-radar-border-lighter-gradient` from the latest `tf-base-N` (today `tf-base-103`) -> PR into
  the fork's `master` -> tag `tf-base-N+1`. hl `features/p14u-radar-border-lighter-gradient` bumps the `game/primext`
  gitlink and adds `evidence/`.
- **Status:** **READY for the developer, pending product-owner confirmation** of `description.txt` and F12.20 in
  `features.md` (being updated in parallel by the product-owner). Every open question was decided by the human on
  2026-12-02 (section 9), including the existing self-test changes (Q5 approved), so nothing is BLOCKED.
- **Author:** architect agent, 2026-12-02; updated 2026-12-02 with the human's decisions. Design only, no production code.

## 1. Goal

The radar ring becomes a lighter, translucent, thinner frame: grey 200 at the top to 128 at the bottom at 45 % opacity,
7.5 px at 1080 lines (25 % thinner). The grey comes through a ramp parameter of the shared `hud_style::GradientGrey`; the
HP/Ammo panels and the opaque radar background stay as they are. Test-build cvars allow tuning greys, opacity and width
live.

## 2. Findings (fork `tf-base-103`)

| What | Where | Today |
| --- | --- | --- |
| Shared ramp | `client/hud_style.{h,cpp}`: `kTopGrey 96`, `kBottomGrey 32`, `GradientGrey( float t )` (clamps t, NaN -> 0) | One fixed ramp. |
| Panels | `RowGrey` -> `HUD_DrawPanelBox` (`client/hud_panels_draw.cpp` ~251), alpha 60 % from the `*tfhud_alpharamp` texture | 96 -> 32, soft-white 235 text on top. Unchanged by this task. |
| Ring grey | `MinimapMath::BorderGreyAt( L, y )` (`client/minimap_markers.cpp:121`) | Panel ramp. |
| Ring geometry | `BorderWidth( H )` = `max( 4, round( 10 * H / 1080 ))`; `Layout`: `ringInner = R - kBorderOverlapPx (1)`, `ringOuter = ringInner + borderPx`, `cx = cy = kMarginPx (16) + R + borderPx` | 8 px at 900; ring overlaps the disc by 1 px. |
| Ring draw | `Tri_GradientRing` (`client/hud_minimap.cpp:273`): `TRI_TRIANGLE_STRIP`, per-vertex `Color4f( g, g, g, 1 )`, bound to `MakeLineProfile( "*minimap_border", borderPx )` (32x2 RGBA, white, alpha = feather of `FEATHER_PX` 1.2 px on **both** sides), `kRenderTransTexture` | Opaque body, soft edges from texture alpha. |
| Background disc | `Tri_FillDisc( cx, cy, R, bg )` (`hud_minimap.cpp:257`), opaque, radius R; the map fan (radius R) is drawn over it | Vertex at angle a: `( cx + cosf( a ) r, cy - sinf( a ) r )`. The map fan walks the circle mirrored (`cy - off.y`, `off.y = -sinf( a ) R`). |
| Dev cvars | `hud_minimap.cpp:44-45, 332-333, 380-389` under `#ifdef TF_DEV_TESTS`: `tf_dev_radar_border` (px), `tf_dev_radar_bg` ("r g b") | |
| Log | `TFMINIMAP style diameter=... border=... ringInner=... ringOuter=... centre=... bg=r,g,b screen=WxH` | No grey or alpha field yet. |
| Self-tests | `minimap_selftest.cpp:224-261` (`TestRadarStyle`: BorderWidth, Layout, pin, BorderGreyAt), `hud_style_selftest.cpp:110-146` | Assert 10 px rule, 1 px overlap, panel ramp on the ring. |

### 2.1 How the engine TriAPI treats alpha (stock FWGS, `engine/xash3d-fwgs/ref/gl/gl_triapi.c`, read only)

- `TriColor4f( r, g, b, a )`: in every render mode except `kRenderTransAlpha` it calls `pglColor4f( r*a, g*a, b*a, 1.0 )`
  (premultiplies RGB, **forces alpha 1**). In `kRenderTransAlpha` it goes through `TriColor4ub`, which also sends
  alpha **1.0**. So vertex alpha never reaches GL (the P12k / P14s finding), and `Color4f` with `a < 1` only darkens.
- `TriRenderMode( kRenderTransTexture )`: `GL_MODULATE`, blend `GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA`.
- Therefore fragment alpha = 1.0 x **texture alpha**. The only engine-free way to get a 45 % ring is to put the 45 % into
  the bound texture's alpha, exactly like the panels (`*tfhud_alpharamp`) and the existing ring feather.

## 3. Database / API / environment variables

- **Database changes:** none.
- **API changes:** none (no network message, no server change).
- **Environment variables:** none.
- **Cvars:** no new player cvar. Test build only (`#ifdef TF_DEV_TESTS`, `FCVAR_CLIENTDLL`, read every frame):
  - **new** `tf_dev_radar_grey "<top> <bottom> [alpha%]"`, default empty (= the constants). `sscanf( "%d %d %d" )`:
    result 2 -> greys only (alpha stays the constant), 3 -> greys and alpha; greys clamped 0..255, alpha clamped 0..100
    (percent); any other result (empty, letters, one number) -> all constants.
  - **existing** `tf_dev_radar_border <px>` (0 = the constant rule) tunes the width; unchanged.

## 4. Design

### 4.1 Grey: ramp as a parameter of the shared function (Q1: ring only)

- `hud_style`: `struct GreyRamp { float top, bottom; }`, `constexpr kPanelRamp = { kTopGrey, kBottomGrey }` (96, 32),
  `float GradientGrey( float t, const GreyRamp &ramp = kPanelRamp )` = `ramp.top + ( ramp.bottom - ramp.top ) * clamp01( t )`
  (same clamp and NaN rule as today; no ordering enforced). `RowGrey` and the panels are untouched (default argument).
- `MinimapMath`: `constexpr hud_style::GreyRamp kRingRamp = { 200.0f, 128.0f }`; `BorderGreyAt( L, y, ramp = kRingRamp )`
  -> `GradientGrey( t, ramp )`. No grey formula in the minimap code.

### 4.2 Opacity 45 % on stock FWGS (reverses P14s "border fully opaque", ring only)

The grey gradient stays in the **vertex RGB**, the opacity and the anti-aliasing live in the **texture alpha**:

1. Render mode `kRenderTransTexture` (blend `SRC_ALPHA, ONE_MINUS_SRC_ALPHA`, `GL_MODULATE`), as today.
2. Per vertex `Color4f( g, g, g, 1.0f )`: with a = 1 the engine sends `( g, g, g, 1 )` unchanged, so the gradient is
   exact. **Never pass the 45 % through `Color4f`'s alpha**: it would only darken the grey (premultiply) and stay opaque.
3. The ring texture (replaces the `*minimap_border` line profile): 32x2 RGBA, RGB 255, alpha per column =
   `255 * MinimapMath::RingProfileAlpha( distFromOuterPx, borderPx, opacity )`, where `RingProfileAlpha` =
   `opacity * min( 1, d / kFeatherPx )` for `d > 0`, else 0, and `d` = distance from the **outer** edge in pixels.
   So the body is 45 % (alpha 115) and the outer edge ramps 0 -> 45 % over `kFeatherPx` (1.2 px): anti-aliased. The
   **inner** side has no feather (full 45 % to the inner edge; see 4.4 why). Linear filtering, `TF_CLAMP`, no mipmaps as
   today; u = 0 at the inner vertex, u = 1 at the outer vertex (unchanged mapping).
4. Result on screen: `out = 0.45 * grey(y) * feather + dst * ( 1 - 0.45 * feather )`: a light silvery ring through which
   the world shows at 55 %.
5. The texture is cached and rebuilt when **either** `borderPx` or the alpha byte changes (key `g_iBorderPx` +
   `g_iBorderAlpha`), freed in `BuildMasks` / `VidInit` as today. Rename `"*minimap_border"` -> `"*minimap_ring"` so a
   stale P14s texture name is never reused. The ring is `MakeLineProfile`'s only caller (checked at tf-base-103), so it
   is replaced by `MakeRingProfile( name, widthPx, opacity )` (no dead code).

### 4.3 Width: 25 % thinner, rounding and minimum

- `kBorderAt1080 = 7.5f` (was 10), `kMinBorderPx = 3` (was 4). `BorderWidth( H ) = max( 3, floor( 7.5 * H / 1080 + 0.5 ))`
  (round half up, same expression as today):

  | Screen lines | 720 | 900 (default window) | 1080 | 1440 | 200 / 0 |
  | --- | --- | --- | --- | --- | --- |
  | Before (P14s) | 7 | 8 | 10 | 13 | 4 |
  | After (P14u) | 5 | **6** | 8 | 10 | 3 |

- Minimum 3 px: with only one 1.2 px feather (outer side) a 3 px ring keeps 1.8 px of full-strength body, so it still
  reads as a ring on tiny screens; 2 px would be mostly feather.

### 4.4 Which edge stays fixed, and what shows through the translucent ring

**Decision: the map disc (inner edge) keeps its radius R, and the ring's top-left outer edge stays where it is on
screen.** `Layout` keeps `cx = cy = kMarginPx + R + borderPx` and gets `ringInner = R` (overlap 0), so
`cx - ringOuter = kMarginPx` exactly as today (the 16 px margin; the ring's outer top and left tangents do not move). The
centre and the bottom/right outer edge move 2 px towards the corner at 900 lines (the radar is 4 px smaller across).

Why the inner edge and not the whole outer circle:

- The map disc radius R is what `DiscToWorld( off, ..., zoom, R )` scales by. Keeping R keeps the map scale, zoom, marker
  positions, rim pinning (`PinToRim( ..., R, radius + kPinGapPx )`) and the P14t letter checks exactly as delivered.
  Keeping the whole outer circle would grow R by 2 px (about 2 % zoom change) and would need the old 10 px rule inside
  the new layout maths.
- The visible difference from the mock-up (outer circle fixed) is 2 px of centre shift at 900 lines, and the screen-corner
  margin the human sees is unchanged.

What shows through the ring, and why there is no dark band:

- **Under the ring there is only the world.** The background disc and the map fan stop at R; the ring starts at
  `ringInner = R` (P14s overlapped by 1 px, which with an opaque ring hid the disc's polygon edge; at 45 % that 1 px of
  dark disc would show as a thin dark inner line). With overlap 0 nothing dark lies under the ring, and the ring looks
  the same everywhere: 45 % grey over the world.
- **No gap between the disc and the ring:** the ring's inner vertices must be bit-identical to the background disc's rim
  vertices so the two polygons share an edge exactly (GL rasterisation fills each pixel of a shared edge once: no seam,
  no double blend). Design: one shared rim table, `static float g_rimCos[DISC_SEGMENTS + 1], g_rimSin[...]`, filled
  once, used by `Tri_FillDisc`, the map fan and `Tri_GradientRing`, all computing `cx + c * r` and `cy - s * r` in the same
  order with the same `r` value (`L.R`, `L.ringInner == L.R`). The map fan switches from its mirrored walk to the same
  table (same points, so the map edge also coincides with the disc edge).
- **That is why the inner side has no feather:** a feather there would let the world show at full strength in a thin
  circle between the disc and the ring (a light seam). The inner edge of the ring is now the disc's edge, a hard circle
  between the opaque disc and the translucent ring, the same edge the map had before P14s.
- **Fallback if that edge looks jagged in the evidence crops** (judged by eye, not a test): draw a 1 px anti-aliasing
  skirt of the background colour from `R` to `R + 1` with a 1 -> 0 alpha texture, under the ring. That is pixel coverage,
  not a band; the developer only adds it if the 2x crop shows stair-steps and records it in the evidence README.
- The view cone, markers and pinned markers are inside R as today (`R - ( 8 + kPinGapPx ) + 9 <= ringInner` holds with
  `ringInner = R`).

### 4.5 Draw path

`Minimap_DrawImpl` resolves `ring` (ramp) and `ringAlpha` (0..1) once per frame from `kRingRamp` / `kRingOpacity`,
overridden in the test build by `tf_dev_radar_grey`, and calls `Tri_GradientRing( L, ring, ringAlpha )`. Draw order
unchanged: background disc, map fan, cone, ring, markers, arrow, letters.

### 4.6 Logging (both builds)

The existing style line gains two fields before `screen=` and they join its change key:
`TFMINIMAP style diameter=... border=... ringInner=... ringOuter=... centre=... bg=r,g,b grey=200..128 alpha=45 screen=WxH`.

## 5. Contract

`client/hud_style.h` (change):

```cpp
struct GreyRamp { float top, bottom; };					// 0..255 greys at t = 0 (top) and t = 1 (bottom)
constexpr GreyRamp kPanelRamp = { (float)kTopGrey, (float)kBottomGrey };	// HP/Ammo panels: 96 -> 32
float GradientGrey( float t, const GreyRamp &ramp = kPanelRamp );	// t clamped to [0, 1] (NaN -> 0), unrounded
```

`client/minimap_markers.h`, `namespace MinimapMath` (change):

```cpp
constexpr float kBorderAt1080    = 7.5f;	// P14u: 25 % thinner (was 10)
constexpr int   kMinBorderPx     = 3;		// P14u (was 4)
constexpr float kBorderOverlapPx = 0.0f;	// P14u: the ring starts exactly at the disc edge (was 1)
constexpr float kFeatherPx       = 1.2f;	// moved from hud_minimap.cpp FEATHER_PX (same value, all users switch)
constexpr hud_style::GreyRamp kRingRamp = { 200.0f, 128.0f };	// P14u: lighter, silvery ring (ring only)
constexpr float kRingOpacity     = 0.45f;	// P14u: 45 % (the background disc stays opaque)

int   BorderWidth( int screenH );	// max( kMinBorderPx, round( kBorderAt1080 * screenH / 1080 )): 720->5, 900->6, 1080->8, 1440->10
float BorderGreyAt( const RadarLayout &L, float y, const hud_style::GreyRamp &ramp = kRingRamp );
float RingProfileAlpha( float distFromOuterPx, int borderPx, float opacity );	// 0..1; opacity * min( 1, d / kFeatherPx ), 0 for d <= 0
										// or d > borderPx; opacity clamped to [0, 1]
```

`client/hud_minimap.cpp` (internal): `MakeRingProfile( const char *name, int widthPx, float opacity )`;
`Tri_GradientRing( const MinimapMath::RadarLayout &L, const hud_style::GreyRamp &ramp, float opacity )`;
`g_iBorderAlpha`; the shared rim table; `#ifdef TF_DEV_TESTS static cvar_t *tf_dev_radar_grey`.

## 6. Files to create / change

Fork (`game/primext`):

- `client/hud_style.h`, `client/hud_style.cpp` — `GreyRamp`, `kPanelRamp`, `GradientGrey( t, ramp )`.
- `client/minimap_markers.h`, `client/minimap_markers.cpp` — constants above, `BorderGreyAt( L, y, ramp )`,
  `RingProfileAlpha`.
- `client/hud_minimap.cpp` — shared rim table (disc, map fan, ring); `MakeRingProfile` (one-sided feather, opacity in
  alpha); `Tri_GradientRing( L, ramp, opacity )`; `FEATHER_PX` -> `MinimapMath::kFeatherPx`; `tf_dev_radar_grey`
  (test build only); log fields.
- `client/minimap_selftest.cpp`, `client/hud_style_selftest.cpp` — section 7.
- `TACTICAL_FORCE.md` (keep CRLF) — "Radar look": ring 200 -> 128 grey at 45 % (P14u; panels keep 96 -> 32, the
  background stays opaque), width 7.5 px at 1080 lines (6 px at 900), minimum 3 px, ring starts at the disc edge, opacity
  from the texture alpha because the TriAPI ignores vertex alpha; `tf_dev_radar_grey` in the test-build list; new log
  fields.
- No CMake, shader or engine change; no new source file.

hl:

- `game/primext` gitlink bump.
- `plans/2026-11-30_2026-12-04/p14u-radar-border-lighter-gradient/{implementation-plan.md (developer), evidence/}`.
- `description.txt` and `features.md` — product-owner only (in progress).

## 7. Tests to define (test build only, `#ifdef TF_DEV_TESTS`)

`client/hud_style_selftest.cpp`, extend `TestGradientGrey`:

- Default argument: `GradientGrey( t ) == GradientGrey( t, kPanelRamp )` for 101 samples (panels unchanged).
- Ramp `{ 200, 128 }`: t 0 -> 200, 1 -> 128, 0.5 -> 164; t -1 -> 200, 2 -> 128, NaN -> 200.
- Inverted ramp `{ 32, 96 }`: 0 -> 32, 1 -> 96.
- Every existing check (96/64/32, RowGrey range, parity) unchanged.

`client/minimap_selftest.cpp`, `TestRadarStyle`:

- **Changed:** "BorderWidth 720/900/1080/1440 -> 7/8/10/13" -> "-> 5/6/8/10".
- **Changed:** "never below the 4 px minimum" -> `BorderWidth( 200 ) == 3 && BorderWidth( 0 ) == 3` ("3 px minimum").
- **Changed:** "BorderWidth at 900 is thicker than the old 5 px outline" -> "BorderWidth( 900 ) == 6, 25 % thinner than
  P14s's 8" (`BorderWidth( 900 ) * 4 == 8 * 3`).
- **Changed:** Layout check `ringInner == R - 1` -> `ringInner == R` (no overlap); `ringOuter - ringInner == borderPx`,
  `cx == cy`, `cx - ringOuter == kMarginPx` (outer top-left edge on the margin), on screen; the pinned-objective check
  unchanged (still passes).
- **Changed:** "BorderGreyAt 96 at the ring top, 64 middle, 32 bottom" -> 200 / 164 / 128 (`kRingRamp`).
- **Changed:** "BorderGreyAt equals hud_style::GradientGrey (shared code)" -> compare with `GradientGrey( t, kRingRamp )`.
- New: ring lighter than the panels (`kRingRamp.top > kPanelRamp.top`, `.bottom > .bottom`), lighter at the top, within
  0..255; explicit ramp honoured (`BorderGreyAt( L, y, { 10, 250 } )` -> 10 / 250 at top / bottom).
- New `RingProfileAlpha`: body `( 3.0, 6, 0.45 ) == 0.45`; inner edge `( 6.0, 6, 0.45 ) == 0.45` (no inner feather);
  outer feather `( 0.6, 6, 0.45 ) == 0.225`, `( 1.2, 6, 0.45 ) == 0.45`; `d <= 0` -> 0; `d > borderPx` -> 0; opacity
  clamp (`1.5` -> 1, `-1` -> 0); `kRingOpacity == 0.45f` and `round( 255 * kRingOpacity ) == 115`.
- Background still opaque (`kRadarBgAlpha == 255`), unchanged check.

The pure-function self-tests do not cover the dev-cvar parsing or the shared rim table (engine side); the evidence run
does: `tf_dev_radar_grey "200 128"`, `"200 128 70"`, `"abc"`, `""` each re-log the style line with the expected
values, and a 2x crop shows no seam between the disc and the ring.

**Existing tests that change:** the six `minimap_selftest.cpp` checks marked "Changed" above. Approved by the human
2026-12-02 (Q5), so not BLOCKED.

## 8. Evidence plan (developer; own worktree and dist, never the user's `dist\x64`)

Test build `scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`, launched with `scripts\run.bat x64 +map de_dust2_cz`
(bomb sites in frame; `fy_dust_c11` also fine) at the default 1600x900, `developer 1`:

1. **Self-tests:** `tf_minimap_selftest` and `tf_hud_selftest` all PASS (`E1-selftests.txt`).
2. **Before** (tf-base-103) and **after**, same spots: rotating and north-up, over a bright background (sky / sand) and a
   dark one, one frame with the radar and the HP panel together (panels unchanged), the `TFMINIMAP style ...
   border=6 ... grey=200..128 alpha=45` line. Crops side by side with the coordinator's approved mock-up for comparison.
3. **Edge check:** a 2x (nearest-neighbour) crop of the ring's inner and outer edges at the top and bottom: outer edge
   smooth, no dark inner line, no light seam between disc and ring (decides the 4.4 fallback).
4. **Live tuning:** `tf_dev_radar_grey "200 128 45"` vs `"200 128 60"` and `tf_dev_radar_border 5/6/7`, one sheet, in case
   the human wants a nudge.
5. **Scaling:** `TF_WINDOW_SIZE=1280x720` (5 px) and `1920x1080` (8 px) after-crops.
6. **Real build** (`scripts\build-game.bat x64`), same `run.bat` 1600x900: after-crops (rotating, north-up, radar + HP
   panel, bright background); `tf_dev_radar_grey` / `tf_dev_radar_border` and the self-test commands absent;
   single-player and a listen server `+maxplayers 4` with a second client, no `Host_Error`.
7. Crops compared side by side with the before shots and the mock-up before relaying (verify visual evidence first).
   Full screenshots git-ignored under `.tools/p14u/`; only crops committed.

## 9. Decisions (the human, 2026-12-02, after the coordinator's two mock-up sheets)

- **Q1 (2026-12-02): ring only.** The HP/Ammo panels are unchanged (96 -> 32, 60 %). Supersedes P14s D3/criterion 3
  "same values as the HP/Ammo panels" for the ring; the ring still uses the shared `GradientGrey`.
- **Q2 (2026-12-02): ring ramp 200 at the top -> 128 at the bottom.**
- **New, opacity (2026-12-02): the ring is 45 % opaque.** Reverses the P14s "border fully opaque" decision (D3/Q3) for
  the ring only; the background disc stays opaque (P14s D2). Human's words: "I want the color to be lighter (more
  transparent) and the border should be a bit thinner by 25%"; then chose 200 -> 128 at 45 % with the ring 25 % thinner.
- **New, width (2026-12-02): 25 % thinner**, 7.5 px at 1080 lines, rounded half up, minimum 3 px (6 px at 1600x900).
  Architect's choice (section 4.4): the map disc radius stays and the outer top-left edge stays on the 16 px margin.
- **Q3 (2026-12-02): test-build tuning cvar added**, `tf_dev_radar_grey "<top> <bottom> [alpha%]"`; width via the
  existing `tf_dev_radar_border`.
- **Q4 (2026-12-02): plain vertical linear ramp, no outline.**
- **Q5 (2026-12-02): approved**; the existing radar self-test checks may change as needed (section 7).

## 10. Done when

Both x64 builds (real and test) are clean; `tf_minimap_selftest` and `tf_hud_selftest` pass; evidence 1-7 is in
`evidence/` with a README; the fork PR is merged and tagged `tf-base-N+1`; the hl PR bumps the gitlink and lists the
evidence; `TACTICAL_FORCE.md` is updated; conventions met (no engine edit, dev code under `TF_DEV_TESTS`, no Valve content
or large screenshots committed).

## Change note (2026-12-02, scope change from the human, recorded by the developer)

The human said: "Make the border thickness lighter, I think the thickness should be about 3px". Width: `kBorderAt1080` 3.6 (3 px at 900 lines;
720/900/1080/1440 -> 2/3/4/5), `kMinBorderPx` 2; the 1.2 px outer feather is kept for rings of 3 px or more and capped at 40 % of the
width below that (`kRingFeatherFrac`). Sections 4.3 (width table and minimum) and the self-test numbers in section 7 are superseded by
these values; everything else (grey 200 -> 128, 45 %, inner edge fixed, no outline) is unchanged.

Developer finding (2026-12-02): section 2.1 assumed the texture alpha always reaches the blend. In the HUD pass `GL_ALPHA_TEST` is on with a
stale `glAlphaFunc( GL_GREATER, 0.5 )` (left by masked studio textures), so alpha under 50 % is discarded. The client switches the alpha test off for the
ring through an off-screen one-pixel `SPR_DrawAdditive` and back on through `SPR_Draw`; no engine change. The section 4.4 anti-aliasing skirt fallback was needed and is in.

## Change note 2 (2026-12-02, the human tried 4 px live)

The human tried `tf_dev_radar_border 4` in the tf-base-104 test build and said "Looks good to me, merge code". `kBorderAt1080` 3.6 -> **4.8**
(round half up: 720 -> 3, 900 -> 4, 1080 -> 5, 1440 -> 6), minimum stays 2 px. Feather rule rechecked: at 4 px the 1.2 px feather applies
(2.8 px of body); the 40 % cap only matters below 3 px. Supersedes the 3 px width of the first change note; grey 200 -> 128 and 45 % unchanged.
Self-test: `tf_minimap_selftest` 101 passed, `tf_hud_selftest` 155 passed. Evidence: `evidence/E8-default-4px-test-and-real.png`. Fork tag tf-base-105.
