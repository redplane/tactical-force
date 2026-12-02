# P14s — Radar: opaque background, thicker grey-gradient border, no rim ticks: architecture design

- **Task:** P14s (`plans/2026-11-30_2026-12-04/p14s-radar-background-border/`). Feature ID: **F12.18** (proposed; the
  product-owner adds it to `features.md`).
- **Depends on:** P9 (minimap), P12b (no rim letters), P12a / P12f / P12k (HUD gradient: `hud_style::RowGrey`,
  `kTopGrey` 96, `kBottomGrey` 32). No dependency on the P14 NPC tasks.
- **Branches:** fork `tf/p14s-radar-background-border` from the latest `tf-base-N` (today `tf-base-101`) -> PR into the
  fork's `master` -> tag `tf-base-N+1`. hl `features/p14s-radar-background-border` bumps the `game/primext` gitlink and
  adds `evidence/`.
- **Status:** **READY for the developer.** Every open question (section 9) was resolved on 2026-12-02: the human answered
  "accept suggestion", so every proposed default is the decision. No existing test changes (section 7), so nothing is BLOCKED.
- **Author:** architect agent, 2026-12-02. Design only, no production code.

## 1. Goal

The radar becomes a solid disc (no see-through), framed by one thicker ring coloured with the same top-to-bottom grey
gradient as the HP and Ammo panels (computed by the same `hud_style` function), and its rim ticks are gone.

## 2. Findings (fork `tf-base-101`)

| What | Where | Today |
| --- | --- | --- |
| Radar draw | `client/hud_minimap.cpp` `Minimap_DrawImpl` (~358-515) | Top-left disc, HUD pixel space. Diameter `tf_minimap_size` or `0.24 * ScreenHeight`, bounded 128..480. Centre `MARGIN_PX (16) + R + RIM_WIDTH (3)`. |
| Why it is transparent | `Minimap_DrawImpl` map fan: `Color4f( 1, 1, 1, tf_minimap_alpha )` (default 0.9, bounded 0.2..1); slice texture alpha from `game_dir/glsl/common/minimap_compose_fp.glsl`: floor 1.0, "upper level" **0.7**, void **0.55** (`VOID_COLOR` 0.04/0.06/0.09), outside the map / 1-texel edge **0.0** | Nothing is drawn under the map fan, so void, upper-level and outside-map areas (and everything at `tf_minimap_alpha` < 1) show the world through the radar. |
| Border | `hud_minimap.cpp:440-442` | `Tri_SoftRing( R + 1, 5 px, dark 0.03/0.04/0.06 a 0.95 )` + `Tri_SoftRing( R - 0.25, 3 px, light blue 0.72/0.82/1.0 a 0.9 )`; soft edges from `MakeLineProfile` textures `g_hLine5` / `g_hLine3`. |
| **Ticks** | `hud_minimap.cpp:443-448`, helper `Tri_RadialQuad` (~268) | 24 radial lines every 15 degrees, major (every 90 degrees, 9 px long, a 0.95) and minor (5 px, a 0.6), light blue, rotate with the map in rotating mode. The code comment calls them "ticks". Visible in `p12b-minimap-no-rim-labels/evidence/E3-after-rotating.png`. |
| HP/Ammo gradient | `client/hud_style.{h,cpp}`: `kTopGrey 96`, `kBottomGrey 32`, `kBoxAlpha 153`, `RowGrey( row, height )`; used by `HUD_DrawPanelBox` (`client/hud_panels_draw.cpp:230`) | Linear vertical grey, lighter at the top, one value per pixel row of a rounded rectangle, drawn at 60 % alpha (alpha via the `*tfhud_alpharamp` texture: the engine TriAPI ignores vertex alpha, P12k finding). |
| Pin to rim | `MinimapMath::PinToRim( off, R, radius + RIM_WIDTH )` (`minimap_markers.cpp:80`) | Out-of-range teammates/objectives sit at `R - radius - 3`, so they never touch the ring. |
| Self-tests | `client/minimap_selftest.cpp` (`tf_minimap_selftest`, 48 checks), `client/hud_style_selftest.cpp` (part of `tf_hud_selftest`: RowGrey monotonic, within [32, 96], height 1) | All `#ifdef TF_DEV_TESTS`. |

`HUD_DrawPanelBox` draws a rounded **rectangle** row by row; it cannot draw a ring, so the shared piece is the gradient
itself (constants + formula), not the box rasteriser (section 4.2).

## 3. Database / API / environment variables

- **Database changes:** none.
- **API changes:** none (no network message changes; `TFRadar` is untouched).
- **Environment variables:** none.
- **Cvars:** **no new player cvar** (the human asked for a fixed look; P12f/P12k kept HUD styling as constants).
  `tf_minimap_alpha` is kept with the same default and range; it now only blends the map image over the opaque
  background (Q4). Two **test-build-only** tuning cvars, compiled under `#ifdef TF_DEV_TESTS`, for screenshot tuning
  (Q5): `tf_dev_radar_border` (int px, 0 or empty = the constant rule) and `tf_dev_radar_bg` (`"r g b"`, empty = the
  constant). Real builds read the constants only.

## 4. Design

### 4.1 Draw order in `Minimap_DrawImpl` (new)

1. **Background disc (new):** a TriAPI `TRI_TRIANGLE_FAN` of `DISC_SEGMENTS` (96) segments, radius `R`, bound to the
   existing 1x1 `g_hWhite`, `kRenderTransTexture`, colour `kRadarBackground` with alpha 1.0 (texture alpha 255 => opaque).
2. **Map disc:** unchanged (slice texture fan with `tf_minimap_alpha`). Its transparent texels now show the background.
3. **View cone:** unchanged.
4. **Border ring (replaces both `Tri_SoftRing` calls):** one `TRI_TRIANGLE_STRIP` ring from `ringInner = R - 1` (1 px
   overlap hides the fan's polygon edge) to `ringOuter = R - 1 + borderPx`, bound to a line-profile texture of exactly
   `borderPx` width (`MakeLineProfile`, 1.2 px feather on both sides => anti-aliased edges), `kRenderTransTexture`.
   Every strip vertex gets its own grey: `g = MinimapMath::BorderGreyAt( layout, vertexY ) / 255`, colour
   `Color4f( g, g, g, 1.0 )` (alpha 1.0: vertex alpha is ignored by the engine TriAPI, the feather comes from the texture).
   Because the grey is linear in screen y and Gouraud interpolation is affine, the gradient across the ring is exactly
   the panel's linear ramp (96 at the ring's top, 32 at its bottom).
5. **Ticks: removed** (the 24-tick loop, and `Tri_RadialQuad`, which has no other caller).
6. Markers, pinned markers, arrow, badge letters: unchanged. Pin margin stays `radius + 3` (`kPinGapPx`), so pinned
   markers end at `R - 3` at most, inside `ringInner = R - 1`.

The profile texture is cached like the cone wedge: `g_hBorder` + `g_iBorderPx`, rebuilt when `borderPx` changes (screen
size or the dev cvar), freed in `BuildMasks` / `VidInit`. `g_hLine3`, `g_hLine5` and `Tri_SoftRing` lose their only
callers and are deleted (no dead code, no unused-function warnings).

### 4.2 Sharing the gradient with the HP/Ammo panels

New in `hud_style` (both builds):

```cpp
// The HUD gradient grey at t = 0 (top) .. 1 (bottom), clamped, unrounded: kTopGrey + ( kBottomGrey - kTopGrey ) * t.
float GradientGrey( float t );
```

`RowGrey( row, height )` keeps its contract and is re-expressed as `RoundI( GradientGrey( ( row + 0.5f ) / height ))`
clamped to [kBottomGrey, kTopGrey] (identical results; its existing checks prove it). The radar calls `GradientGrey`
through `MinimapMath::BorderGreyAt`; no grey constant or formula is repeated in the minimap code. Opacity is **not**
shared: the panels keep `kBoxAlpha` (60 %), the radar border is opaque (Q3).

### 4.3 Layout and style as pure functions (testable, both builds)

Moved out of `hud_minimap.cpp` (`MARGIN_PX`, `RIM_WIDTH` and the inline diameter/centre maths) into `MinimapMath`
(`client/minimap_markers.{h,cpp}`, already pure and self-tested; `minimap_markers.cpp` includes `hud_style.h`).

### 4.4 Logging (both builds)

One developer line when the layout changes (like `TFHUD box`): `Con_DPrintf( "TFMINIMAP style diameter=%.0f
border=%d ringInner=%.1f ringOuter=%.1f centre=%.1f bg=%d,%d,%d screen=%dx%d\n", ... )`. Evidence greps it.

## 5. Contract

`client/hud_style.h` (add):

```cpp
float GradientGrey( float t );	// t clamped to [0, 1]; 0 -> kTopGrey (96), 1 -> kBottomGrey (32)
```

`client/minimap_markers.h`, `namespace MinimapMath` (add):

```cpp
constexpr float kMarginPx        = 16.0f;	// was MARGIN_PX
constexpr float kBorderAt1080    = 10.0f;	// ring width at 1080 HUD lines (Q2)
constexpr int   kMinBorderPx     = 4;
constexpr float kBorderOverlapPx = 1.0f;	// the ring starts 1 px inside the map disc
constexpr float kPinGapPx        = 3.0f;	// was RIM_WIDTH in the PinToRim margin (unchanged behaviour)
constexpr int   kRadarBgR = 10, kRadarBgG = 15, kRadarBgB = 23;	// = the compose shader VOID_COLOR (Q1)
constexpr int   kRadarBgAlpha = 255;	// opaque

float Diameter( float sizeCvar, int screenH );	// sizeCvar <= 0 -> 0.24 * screenH; bounded 128..480 (today's rule)
int   BorderWidth( int screenH );	// max( kMinBorderPx, round( kBorderAt1080 * screenH / 1080 ) ): 720->7, 900->8, 1080->10, 1440->13
struct RadarLayout { float R, cx, cy, ringInner, ringOuter; int borderPx; };
RadarLayout Layout( float diameter, int borderPx );	// R = d/2; ringInner = R - 1; ringOuter = ringInner + borderPx;
						// cx = cy = kMarginPx + R + borderPx (outer edge 1 px inside the margin box)
float BorderGreyAt( const RadarLayout &L, float y );	// 0..255: hud_style::GradientGrey( ( y - ( L.cy - L.ringOuter )) / ( 2 * L.ringOuter ))
```

`client/hud_minimap.cpp` (internal statics): `Tri_FillDisc( cx, cy, r, rgb )`, `Tri_GradientRing( const
MinimapMath::RadarLayout & )`, `g_hBorder` / `g_iBorderPx`. Removed: `Tri_RadialQuad`, `Tri_SoftRing`, `g_hLine3`,
`g_hLine5`, `MARGIN_PX`, `RIM_WIDTH`.

## 6. Files to create / change

Fork (`game/primext`):

- `client/hud_style.h`, `client/hud_style.cpp` — `GradientGrey`; `RowGrey` via it.
- `client/minimap_markers.h`, `client/minimap_markers.cpp` — constants and `Diameter`, `BorderWidth`, `Layout`,
  `BorderGreyAt`.
- `client/hud_minimap.cpp` — background disc, gradient ring, ticks and old rings removed, layout via `MinimapMath`,
  `TFMINIMAP style` log; `#ifdef TF_DEV_TESTS` registration and reads of `tf_dev_radar_border` / `tf_dev_radar_bg`.
- `client/minimap_selftest.cpp`, `client/hud_style_selftest.cpp` — new checks (section 7).
- `TACTICAL_FORCE.md` — Minimap section: "opaque background, one grey-gradient ring shared with the HUD panels
  (`hud_style::GradientGrey`), no rim ticks (P14s)"; the dev cvars in the test-build list.
- No CMake change (no new source file). No shader change. No engine change.

hl:

- `game/primext` gitlink bump.
- `plans/2026-11-30_2026-12-04/p14s-radar-background-border/{implementation-plan.md (developer), evidence/}`.
- `plans/2026-11-30_2026-12-04/features.md` — F12.18 (product-owner).

## 7. Tests to define (test build only, `#ifdef TF_DEV_TESTS`)

`client/hud_style_selftest.cpp` (in `tf_hud_selftest`), new `TestGradientGrey`:

- `GradientGrey( 0 ) == 96`, `GradientGrey( 1 ) == 32`, `GradientGrey( 0.5 ) == 64` (within 0.001).
- Clamping: `GradientGrey( -1 ) == 96`, `GradientGrey( 2 ) == 32`; monotonic non-increasing over 101 samples.
- Parity: for heights 1, 2, 40, 108, 1080 and every row, `RowGrey( r, h ) == clamp( round( GradientGrey( ( r + 0.5 ) / h )))`.

`client/minimap_selftest.cpp` (in `tf_minimap_selftest`), new `TestRadarStyle`:

- `BorderWidth`: 720 -> 7, 900 -> 8, 1080 -> 10, 1440 -> 13; 200 -> 4 and 0 -> 4 (minimum); `BorderWidth( 900 ) > 5`
  (thicker than today's 5 px dark outline).
- `Diameter`: cvar 0 at 900 -> 216; cvar 50 -> 128; cvar 999 -> 480; cvar 300 -> 300.
- `Layout` for screen heights 720/900/1080/1440 x diameters 128/default/480: `ringInner == R - 1`,
  `ringOuter - ringInner == borderPx`, `cx == cy`, `cx - ringOuter >= kMarginPx`, `cx + ringOuter` within a 16:9 screen
  width of that height, and the largest pinned marker (objective, drawn radius 9, pin radius 8) ends inside `ringInner`
  (`R - ( 8 + kPinGapPx ) + 9 <= ringInner`).
- `BorderGreyAt`: at `cy - ringOuter` -> 96, at `cy + ringOuter` -> 32, at `cy` -> 64 (within 0.5), monotonic down the
  ring, and equal to `hud_style::GradientGrey` for the same t (shared-code check).
- Background: `kRadarBgAlpha == 255`.

Branches covered: minimum clamp, scaling, both diameter bounds and the cvar-0 default, clamp of t, parity at height 1.
No exceptions exist in this code (C++ HUD code without exceptions).

**Existing tests that must change:** none. The RowGrey checks in `hud_style_selftest.cpp:110-120` and the PinToRim
checks keep passing unchanged (PinToRim is not changed; its caller passes the same margin).

## 8. Evidence plan (developer; worktree with its own dist, never the user's `dist\x64`)

Test build `scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`, launched with `scripts\run.bat x64 ...` (1600x900
default window), `developer 1`:

1. **Self-tests:** `tf_minimap_selftest` and `tf_hud_selftest` all PASS (log in `E1-selftests.txt`).
2. **Before** (current `main`, `tf-base-101`) and **after**, same map and spot (`de_crossfire` as in P12b, or
   `fy_dust_c11`), crops of the top-left radar plus full screenshots kept git-ignored in `.tools/p14s/`:
   - rotating and north-up (`tf_minimap_rotate 0/1`);
   - over a bright background (sky / sand) and a dark one;
   - a spot where the radar shows void / outside the map (proves opaque); also with `tf_minimap_alpha 0.2`;
   - one frame showing the radar and the HP panel together (gradient comparison; a side-by-side crop of the ring's top
     and bottom vs the panel's top and bottom rows);
   - the `TFMINIMAP style` log line.
3. **Scaling:** `TF_WINDOW_SIZE=1280x720` and `1920x1080` after-shots (border 7 px / 10 px).
4. **Listen server** `+maxplayers 4` with a second client: radar on both, no `Host_Error`.
5. **Real build** (`scripts\build-game.bat x64`): the same 1600x900 after-screenshots (rotating, north-up, void spot) and
   a smoke run (single-player + listen server with a second client), no `Host_Error`; `tf_dev_radar_*` and the
   self-test commands report "unknown command" / are absent.
6. Screenshots are checked side by side against the before shots and the HP panel before they are relayed (memory:
   verify visual evidence first). Kept PNGs are crops (no large screenshots committed).

## 9. Open questions: RESOLVED (human, 2026-12-02: "accept suggestion")

Decisions, binding for the developer:

- **Q1:** background RGB 10/15/23, fully opaque (`kRadarBg*`, `kRadarBgAlpha 255`).
- **Q2:** border 10 px at 1080 lines, scaled with the screen height, minimum 4 px (8 px at 1600x900).
- **Q3:** border fully opaque, panel gradient grey 96 -> 32 top to bottom.
- **Q4:** `tf_minimap_alpha` kept (default 0.9); it only fades the map picture over the opaque background.
- **Q5:** `tf_dev_radar_border` and `tf_dev_radar_bg` added, test build only (`#ifdef TF_DEV_TESTS`).
- **Q6:** only the 24 rim tick marks are removed; the player arrow and the height chevrons stay.
- **Q7:** the single grey-gradient ring replaces both the dark outline and the light-blue inner line.

The questions as asked, kept for the record:

- **Q1 Background colour.** Default: **RGB 10/15/23** (the radar's existing dark blue-black "void" colour), fully opaque,
  so empty areas look as today, just solid. Alternative: grey 32 (the panels' bottom grey) or another colour you name.
- **Q2 Border thickness.** Default: **10 px at 1080 lines, scaled with the screen height: 8 px at the 1600x900 window**
  (7 px at 720p, 13 px at 1440p), never under 4 px. Today the visible rim is a 5 px dark outline plus a 3 px light line.
  Say a different pixel value at 900 if you prefer.
- **Q3 Border opacity.** Default: **fully opaque** (the radar should not be transparent), with the panels' gradient
  colours 96 -> 32 top to bottom. Alternative: the panels' 60 % opacity (the world would show slightly through the ring).
- **Q4 `tf_minimap_alpha`.** Default: **keep it** (same default 0.9); it only fades the map picture over the opaque
  background, the radar stays opaque. Alternative: remove the setting and draw the map at full strength.
- **Q5 Test-build tuning cvars** `tf_dev_radar_border` and `tf_dev_radar_bg`. Default: **add them** (test build only) so
  thickness and colour can be tried live before fixing the constants. Alternative: constants only.
- **Q6 Which "tick symbol".** Default: **the 24 rim tick marks** (the short radial lines around the inside of the rim,
  4 long ones at the quarter points and 20 short ones). Other marks on the radar that could be read as a tick: the white
  notched **player arrow** in the centre (a chevron), and the small **height chevrons** next to markers above or below
  you. Only the rim ticks are removed unless you say otherwise.
- **Q7 Old rim lines.** Default: the dark outline and the light-blue inner line are **both replaced** by the single grey
  gradient ring (no extra dark or light line inside it).

## 10. Done when

Both x64 builds (real and test) are clean; `tf_minimap_selftest` and `tf_hud_selftest` pass with the new checks;
evidence 1-6 is in `evidence/` with a README; fork PR merged and tagged `tf-base-N+1`; hl PR bumps the gitlink and
lists the evidence; `TACTICAL_FORCE.md` updated; conventions met (no engine edit, dev code under `TF_DEV_TESTS`, no
large screenshots or Valve content committed).
