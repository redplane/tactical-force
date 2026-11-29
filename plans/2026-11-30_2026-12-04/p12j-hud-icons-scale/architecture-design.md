# P12j — HUD icons for HP and AC, panels that scale with the screen (25 % caps): architecture design

- **Task:** P12j (`plans/2026-11-30_2026-12-04/p12j-hud-icons-scale/`). `description.txt` belongs to the product-owner
  and is not edited here.
- **Feature ID:** F12.10 (follow-up to F12.6 / P12f and F12.8 / P12h).
- **Depends on:** P12f (merged, `tf-base-29`) and P12h (merged, `tf-base-31`, hl PR #42). No behavioural dependency on
  P12i (firing modes). P12i is in development in the fork and is expected to be `tf-base-32`. The fork branch for this
  task is cut from the **latest `tf-base-N` when work starts** (expected `tf-base-32`, so this task is expected to be
  **`tf-base-33`**, §9).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session. There is no separate approval gate for this design. No questions were asked. Every
  ambiguity is settled here and listed in §10.
- **Status:** **ready**. The existing-test changes are the A11 exact-geometry checks listed in §7.1, which the human
  pre-approved. The contract in §4 is shaped so that **no other existing check changes** (§7.1, "kept on purpose").
  If anything else fails or needs editing (including P12i's `tf_trigger_selftest`), the work stops and goes back to the
  human through the product-owner.
- **Author:** architect agent, 2026-11-29. No production code was written. Sources read in `game/primext` at
  `tf-base-31` (read only): `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp`, `client/hud_panels_selftest.cpp`,
  `client/hud_style.h`, `client/hud_minimap.cpp` (TriAPI + `CREATE_TEXTURE` pattern), `client/hud_sniper_scope.cpp` and
  `client/scope_math.cpp` (`.spr` decode precedent), `client/ammo.{h,cpp}`, `client/ammohistory.cpp`,
  `client/ammo_secondary.cpp`, `client/health.cpp`, `client/enginecallback.h`, `common/render_api.h`,
  `content/tactical-force/sprites/weapon_*.txt`. Engine (read only, never edited): `engine/client/dll_int/cl_game.c`
  (`CL_GetScreenInfo`, `SPR_AdjustSize`, `SPR_DrawGeneric`), `engine/client/dll_int/cl_render.c` (`PARM_SCREEN_*`),
  `ref/gl/gl_draw.c` (`R_Set2DMode`), `ref/gl/gl_triapi.c` (`TriRenderMode`). Art measured offline from the dev
  install: `valve/sprites/hud.txt`, `320hud2.spr`, `640hud7.spr`, `tactical-force/sprites/ammo/*/hud_*.spr`.

## 1. Goal

The health panel shows HL's health cross and suit icons instead of "HP" / "AC". Both corner panels grow with the screen
height using one shared row height R, never exceed 25 % of the screen width or height, and draw their digits, slash and
icons sharp at every resolution.

## 2. Findings that shape the design

1. **The engine has no sharp scaled sprite path for the client.** `SPR_DrawAdditive` draws at the native size. The only
   scaling the engine does is `hud_scale`: `CL_GetScreenInfo` shrinks the HUD space and `SPR_AdjustSize` multiplies
   every HUD draw by `refState.width / scrInfo.iWidth` (a float). The texture is sampled with the sprite's filter
   (`SPR_AdjustTexCoords` adds half-texel insets when filtering), so non-integer factors come out either blurred
   (linear) or with uneven doubled columns (nearest). There is no exported "draw sprite rect at size w x h" call.
2. **The client already draws its own textures in real pixels.** The minimap, crosshair and scope use
   `CREATE_TEXTURE( name, w, h, rgba, flags )` + `GL_Bind` + `gEngfuncs.pTriAPI` quads during the HUD pass. The 2D
   projection is `R_Set2DMode`'s ortho over the **real** framebuffer (`gpGlobals->width/height`), so TriAPI vertices
   are real pixels, whatever `hud_scale` says. `RENDER_GET_PARM( PARM_SCREEN_WIDTH / HEIGHT, 0 )` returns the real size
   (`refState.width/height`). TriAPI `kRenderTransAdd` is `GL_SRC_ALPHA, GL_ONE` with `GL_MODULATE`, the same as
   `SPR_DrawAdditive`; `kRenderTransTexture` is `GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA`, the same as
   `pfnFillRGBABlend`.
3. **The client already decodes `.spr` files.** `hud_sniper_scope.cpp` loads `scope_awp.spr` with `LOAD_FILE` and
   `scope_math::DecodeSpriteAlpha` decodes it. Every sprite this task needs is HL sprite version 2, one frame,
   `texFormat 1` (additive): `320hud2.spr` 128x128, `640hud7.spr` 256x128, `hud_45acp/338mag/12gauge.spr` 256x256,
   `hud_357mag.spr` 256x128.
4. **TrueType is not an option.** Stock FWGS has no client-callable TrueType renderer (its fonts are bitmap console
   fonts; engine text is out of scope), there is no font file in the mod, and it would change the digit look.
5. **Measured art (offline, dev install).** Ink = max(R,G,B) of a pixel above a threshold.
   - 320 small digits `number_0..9` (12x16 cells, `320hud2`): union ink rows 2..13 (12 rows), centred in the cell.
     Strokes are already anti-aliased in the source.
   - `cross` 640 (`640hud7` 80 24 32 32): a soft glow covers almost the whole cell. Crop box at threshold 16:
     26x26 at (3,3); ink box at threshold 48: 22x22 at (2,2) inside the crop (centred). 320 version 16x16.
   - `suit_full` 640 (`640hud7` 0 24 40 40): crop box 33x37 at (5,2); ink box 32x36 at (0,0) inside the crop. Its
     left part is HL's own dotted bar beside the suit figure; A1 says "drawn whole", so it stays. 320 version 20x20.
   - Ammo icons (trimmed P12h rects, unchanged): USP 21x15 (crop starts at x 1), Colt 8x21 (x 8), AWP 22x23, M3 22x22
     (x 2); their ink fills the crop vertically.
6. **Integer scaling alone cannot meet A4.** With R = round(H / 22.5) the digit target 2R/3 is 21.3 / 32 / 42.7 / 64 px.
   Integer multiples of the 16 px source digit (16, 32, 48, 64) or the 24 px 640 digit (24, 48) miss the ±10 % band at
   720 (19.2-23.5) and 1440 (38.4-46.9). Ammo icons at 0.75R are 1.0x / 1.5x / 2.0x / 3.0x the 24 px cell: 1080 is
   fractional. A pure integer approach would have to break A4 at three of five resolutions.
7. **Prototype (architect, offline, not committed).** The area-resampling below was prototyped in Python on the real
   sprites and composed into health and ammo rows at 720, 1080, 1440 and 2160, then looked at as x4 crops:
   - 1080 and 2160: digits are pixel-exact 2x / 4x replicas, as crisp as today's 1:1 digits.
   - 720 (digits x1.3125) and 1440 (x2.6875): every stroke has the same weight; edges have one partial pixel; no
     doubled columns. A nearest-neighbour render of the same sizes, made for comparison, showed visibly uneven strokes
     (some "1" and "0" strokes 1 px wider than others). That is the A6 failure mode, and area-resampling removes it.
   - The cross looks soft because HL's cross art **is** a glow (the 1:1 HL HUD shows the same); its core edges are
     sharp. The 1.5x ammo icons at 1080 are clean thin outlines.
8. **`hud_scale` is latched and has a floor.** `hud_scale` is `FCVAR_LATCH`, and the engine ignores it if the scaled
   width would be below `hud_scale_minimal_width` (640). `hud_scale 2` therefore applies at 1280x720 and up, but not at
   1024x768 or 640x480. A value ≥ 320 means "virtual width". The design reads the **effective** factor
   `realH / ScreenHeight` (1 when not applied), so every form of `hud_scale` is handled the same way as the rest of the
   HUD.
9. **The neighbours live in HUD space.** The pick-up history (`ammohistory.cpp:30`) and the secondary-ammo rows
   (`ammo.cpp:868`, `ammo_secondary.cpp:76`) are drawn by engine calls in HUD space and position themselves from
   `ReservedAmmoTop`. With `hud_scale 1` HUD space is real space. With a factor above 1 the reserve must be converted.
10. **The P12f/P12h self-test builds `Metrics` with four values and `AmmoInput` with seven or nine.** Appended fields
    are zero-initialised. Zero must therefore mean "hud scale 1, no ink information (the whole rect is ink), no health
    icons". With that rule every existing check outside A11 keeps compiling and passing unchanged (§7.1).

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none. Client HUD only. No network message, no server or `game_shared` code.
- **Environment variables / cvars:** none new. The existing engine cvar `hud_scale` is read indirectly (effective factor,
  §2.8). No setting brings the text labels back.

## 4. Module design

### 4.1 Sharp scaling technique (A6): CPU area-resampled glyph textures, drawn 1:1 in real pixels

**Decision.** Every glyph the panels draw (digits 0-9, the slash, the health cross, the suit icon and the held
weapon's ammo icon) is:

1. **decoded** from its `.spr` file (palette RGB of frame 0) with a new pure decoder;
2. **cropped** to its rect from `hud.txt` / `weapon_*.txt`, then to the **crop box** (pixels with max channel > 16), and
   the **ink box** (max channel > 48) is measured inside the crop;
3. **area-resampled** (separable box filter: every output pixel is the exact area-weighted average of the source
   pixels it covers) to the exact integer target size computed by the layout;
4. **uploaded** as an RGBA texture (alpha 255) with `TF_NEAREST | TF_NOMIPMAP | TF_CLAMP`;
5. **drawn** with a TriAPI quad whose size equals the texture size, at integer real-pixel coordinates, `kRenderTransAdd`,
   `Color4ub( r, g, b, 255 )`. Each screen pixel samples exactly one texel centre, so the screen shows exactly the CPU
   result. The look matches `SPR_DrawAdditive` (same blend, same tint).

The slash is generated, not decoded: the P12h analytic coverage (`SlashCoverage`) is generalised to any cell size and
baked the same way (grey = coverage).

**Why this meets A6 at every resolution:**

- **Integer ratio** (digits at 1080 = 2x, 4K = 4x; ammo icons at 720 = 1x, 1440 = 2x, 4K = 3x): every output pixel lies
  inside one source pixel, so area-resampling **is** pixel replication. The output is identical to integer nearest
  scaling, with no filtering at all ("as crisp as today's 1:1 digits").
- **Non-integer ratio** (digits at 720 x1.3125 and 1440 x2.6875; ammo icons at 1080 x1.5; cross and suit at every
  resolution): every source pixel contributes exactly its area. All strokes of the same source width carry the same
  total weight, and each stroke edge has at most one partial-coverage pixel. There is no doubled column (the
  nearest-neighbour failure) and no wide blur (the bilinear failure, which spreads each edge over two or more pixels
  and halves contrast). This is the standard "sharp pixel-art scaling" result. It is the best possible rendering of
  fixed art at a non-integer size short of redrawing the art (out of scope).
- **Cross and suit** come from the **640 HUD set** (higher-resolution art: 26 px and 37 px crops). At 720 they are
  downsampled (anti-aliased, no aliasing). From 1080 up they are upsampled by 1.16x-2.29x. The 320 set is the fallback
  if a 640 entry is missing.
- **Digits** come from the **320 small digits** (P12f's look) at every resolution. This keeps one glyph design across
  resolutions and gives exact 2x at 1080 and 4x at 4K, the two most common sizes. The 640 digits would be 1.04x at
  1080: soft everywhere at the most important size (rejected).
- **No engine change**, no new art, Valve's `hud.txt` untouched.

**Rejected:** engine `hud_scale` / stretched `SPR_*` draws (float factor, filter-dependent blur or uneven doubling,
§2.1); integer-only scaling (breaks A4 at 720, 1080 icons and 1440, §2.6); filtered TriAPI quads over the engine's
sprite textures (bilinear blur at non-integer factors, and no control over the sprite texture's filter); the 640 digit
set (soft at 1080); TrueType (§2.4); per-pixel `FillRGBA` drawing (P12h's slash method: tens of thousands of fills per
frame at 4K).

**Non-integer ratio, stated plainly:** at 1280x720 and 2560x1440 (and 3440x1440) the digits, and at 1080 the ammo icons,
are non-integer scales. They are area-resampled. At x4 magnification each edge shows one grey transition pixel.
Strokes are even and the glyph shape is exact. At 100 % they read as sharp anti-aliased text. If the human judges any
of these not sharp enough on the evidence crops, A6's escape clause applies: the evidence names the resolution and it
goes back through the product-owner. §10 R1 lists the fallback options.

### 4.2 Layout maths: one shared R, caps and shrink (pure, `client/hud_panels.{h,cpp}`)

All values are **real screen pixels**. `round(x)` = `floor(x + 0.5)`. `s_hud = max(1, m.hudScale)` (0 means 1).

**Shared row height R** (`PanelScale( m )`):

```
R0 = max( kMinRow, round( m.screenH * s_hud / 22.5 ) )            // kMinRow = 8, kRowDivisor = 22.5
R  = largest R in [kMinRow, R0] with Fits( R ), or kMinRow if none fits
Fits( R ) = HealthW( R ) <= floor( screenW / 4 ) && 2R <= floor( screenH / 4 )
         && AmmoWorstW( R ) <= floor( screenW / 4 ) && R <= floor( screenH / 4 )
```

`HealthW(R)` uses the real health icon sizes (from `m.cross`, `m.suit`). `AmmoWorstW(R)` is the widest possible ammo
panel: a 24 px HUD cell icon at the ammo scale, 3 clip cells, the slash, 3 reserve cells. The cap is decided by the
**worst case**, never by the current values or weapon. So R depends only on the screen, `hud_scale` and the two health
icons: it does not jump when "99" becomes "100", the textures are re-baked only on a video change, and criterion 4
holds for every read-out by construction. Both layouts call `PanelScale` with the same `Metrics`, so they always share
one R (A5).

**Sizes derived from R** (`PanelScale` returns them all in `Scaled`):

| Quantity | Formula | 720 | 1080 | 1440 | 2160 |
|---|---|---|---|---|---|
| R (row height) | above | 32 | 48 | 64 | 96 |
| `digitH` (cell) | `max(1, round(2R/3))` | 21 | 32 | 43 | 64 |
| `digitW` (cell) | `max(1, round(digitH * srcDigitW / srcDigitH))` (12/16) | 16 | 24 | 32 | 48 |
| digit scale | `digitH / srcDigitH` | 1.3125 | 2 | 2.6875 | 4 |
| `slashW x slashH` | `max(2, round(digitH/2)) x digitH` | 11x21 | 16x32 | 22x43 | 32x64 |
| `sp` (digit-slash gap) | `max(1, round(digitW/3))` | 5 | 8 | 11 | 16 |
| `pad` P (box padding) | `max(2, round(R/8))` | 4 | 6 | 8 | 12 |
| `iconGap` G (health icon to number) | `max(2, round(R/6))` | 5 | 8 | 11 | 16 |
| `margin` M | `max(2, round(R/3))` | 11 | 16 | 21 | 32 |
| `radius` | `max(2, round(R/6))`, then capped at `min(w, h)/2` | 5 | 8 | 11 | 16 |
| health icon ink height | `= digitH` (one scale per icon: `digitH / inkH`) | 21 | 32 | 43 | 64 |
| ammo scale | `min( 0.75R/24, 0.8R/inkH, round(0.75R)/cropW )` | 1.0 | 1.5 | 2.0 | 3.0 |

At `hud_scale 1` with no cap binding, P and M equal P12f's `hud_style::Pad(H)` and `Margin(H)` at 720, 1080, 1440, 2160, 960x540, 640x480 and 800x600, and the radius equals `hud_style::CornerRadius` at 720/1080/1440 (at 800x600 it is 5 against 4; no existing check reads the panel radius). All of this is checked in §7.2. Old checks that use
`Pad( kH )` / `Margin( kH )` therefore stay true. With `hud_scale 2` or a binding cap they follow R (A4: "margins scale
with the panels").

"Digit height" in A4 is the **digit cell** height (the 12x16 cell scaled), as in the description's table (32 at 1080 =
2 x 16). The visible digit ink is 3/4 of the cell (24 px at 1080). The health icons' ink equals the cell height, within
A4's 15 %. That is also HL's own proportion (the 640 cross is slightly taller than the 640 digits).

**Glyph scaling** (`ScaleGlyph( const GlyphSrc &g, float s )` → `ScaledGlyph`): `texW = max(1, round(g.cropW * s))`,
`texH = max(1, round(g.cropH * s))`. Ink centre inside the texture:
`inkCX = (g.inkX + g.inkW/2) * texW / g.cropW` and `inkCY = (g.inkY + g.inkH/2) * texH / g.cropH` (floats). A `GlyphSrc`
with `inkW` or `inkH` 0 means "the whole crop is ink".

**Ink-centring rule** (every icon, digit field and the slash): `y = strip.y + round( R/2 - inkCY )`. The ink centre is
then within 0.5 px of the strip centre (criterion 2's 1 px with margin). The digits use one `inkCY` for all ten (the
union ink box of 0-9), so they share a baseline. **This is how the cross and suit are ink-centred without editing
Valve's `hud.txt`:** the ink box is measured from the decoded pixels at bake time.

**Health panel** (`LayoutHealth( m )`):

```
colW   = max( cross.texW, suit.texW )          // 0 if neither icon loaded
gapH   = colW > 0 ? G : 0
numW   = 3 * digitW
box    = { M, screenH - M - 2R, P + colW + gapH + numW + P, 2R }
ac.strip = { box.x, box.y, box.w, R };  hp.strip = { box.x, box.y + R, box.w, R }
acIcon = suit,  hpIcon = cross: x = box.x + P + round( colW/2 - inkCX ), y by the ink rule; empty if not loaded
field1 (both rows) = { box.x + P + colW + gapH, y by the digit ink rule, numW, digitH }   // ends at box right - P
label, slash, field2 = empty
```

The two icons share one column (ink centres within 0.5 px horizontally) and both numbers start at `field1.x` (A2).
**The health and armour numbers are drawn left-aligned** in `field1` (`DigitX( ..., rightAlign = false )`), so "0" and
"100" start at the same x. The field stays 3 cells wide, so the box width does not change with the value.

**Ammo panel** (`LayoutAmmo( m, in )`): P12h's rules with the scaled sizes, and the row height fixed at R:

```
icon   = in.iconW,iconH > 0 ? ScaleGlyph( {in.iconW, in.iconH, in.iconInkX.., }, ammoScale ) : none
group  = hasClip ? clipCells*digitW + sp + slashW + sp + reserveCells*digitW : reserveCells*digitW
rowW   = P + ( icon ? icon.texW + P : 0 ) + group + P          // the ammo icon gap stays P (P12h rule, see R6)
box    = { screenW - M - rowW, screenH - M - R, rowW, R }        // weapon strip off (kDrawWeaponStrip = false)
icon   = { box.x + P, ink rule, texW, texH }
field1 / slash / field2: right-aligned group at box right - P (P12h), y by the digit ink rule; slash y = strip.y + (R - slashH)/2
```

The clip-less layout (icon then reserve), `clipCells = max(2, digits)`, `reserveCells = max(digits(reserve),
digits(max))`, the 999 clamp and `AmmoIsEmpty` are unchanged. If `kDrawWeaponStrip` is ever set back to true, the name
and silhouette strips keep their P12f formulas above the row (scaling them is out of scope, R9).

**Exact values** (these are the expected values of §7.2; source dims as measured in §2.5; M3 8/40 of max 40; if one is
off by arithmetic the **rules** win and the evidence README records the correction):

| Screen (hud scale) | R | Health box | M3 ammo box | Ammo worst case | Cap W x H |
|---|---|---|---|---|---|
| 1280x720 (1) | 32 | {11, 645, 86, 64} | {1150, 677, 119, 32} | 153 x 32 | 320 x 180 |
| 1920x1080 (1) | 48 | {16, 968, 130, 96} | {1725, 1016, 179, 48} | 230 x 48 | 480 x 270 |
| 2560x1440 (1) | 64 | {21, 1291, 174, 128} | {2299, 1355, 240, 64} | 308 x 64 | 640 x 360 |
| 3440x1440 (1) | 64 | {21, 1291, 174, 128} | {3179, 1355, 240, 64} | 308 x 64 | 860 x 360 |
| 3840x2160 (1) | 96 | {32, 1936, 260, 192} | {3450, 2032, 358, 96} | 460 x 96 | 960 x 540 |
| 1024x768 (1) | 34 | 92 x 68 | 127 x 34 | 164 x 34 | 256 x 192 |
| 640x480 (1) | 21 | 60 x 42 | 82 x 21 | 106 x 21 | 160 x 120 |
| 1920x1080 (2) | 96 | {32, 856, 260, 192} | {1530, 952, 358, 96} | 460 x 96 | 480 x 270 |
| 1280x720 (2) | 64 | 174 x 128 | 240 x 64 | 308 x 64 | 320 x 180 |
| 1024x768 (2) | R0 68 → **53** (cap binds) | 142 x 106 | 197 x 53 | 253 x 53 | 256 x 192 |
| 640x480 (2) | R0 43 → **32** (cap binds) | 86 x 64 | 119 x 32 | 153 x 32 | 160 x 120 |

The two shrinking rows are pure-function cases: in game the engine does not apply `hud_scale 2` below 1280 px width
(§2.8). They prove the A5/A10 shrink. Glyph sizes at 1080: cross texture 38x38 (ink 32), suit 29x33 (ink 32), digits
24x32, slash 16x32; ammo icons USP 32x23, Colt 12x32, AWP 33x35, M3 33x33 (all ink ≤ 0.8R = 38). At 720: USP 21x15,
Colt 8x21, AWP 22x23, M3 22x22 (exact 1x). At 4K: 63x45, 24x63, 66x69, 66x66 (exact 3x).

Other values at 1080 (hud scale 1): clip-less reserve 40 of max 40 with the M3 icon `{1805, 1016, 99, 48}`, without an
icon `{1844, 1016, 60, 48}`. USP 13/60 of max 100 with the USP icon: `box.w` 202. Health: suit icon
`{27, 976, 29, 33}`, cross `{22, 1021, 38, 38}`, `field1` `{68, 976, 72, 32}` (AC row) and `{68, 1024, 72, 32}` (HP
row).

**Neighbours.** `ReservedAmmoTop( m, maxSilH, maxIconH )` returns, in **HUD space**,
`floor( ( screenH - M - R [- strip heights if kDrawWeaponStrip] ) / s_hud )`. `maxIconH` is accepted and ignored (rows
are always R now; the parameter is kept so the callers and an existing check stay unchanged, R7). The three callers are
unchanged. They pass `HUD_PanelMetrics()`, which now carries the real size and the factor. The pick-up history and the
secondary rows therefore move up with the bigger panel. At 1080 the reserve is 1016 (was 1032 for the tallest P12h
row); at 1080 with `hud_scale 2` it is 476 in the 960x540 HUD space (952 real). `PickupHistoryBase`, `SecondaryRowY`
and `AmmoSecondaryIconY` are unchanged.

### 4.3 Contract (`client/hud_panels.h`, changed)

Everything not listed stays as at `tf-base-31`, including `Margin`, `RowPad`, `LabelScale`, `SlashScale`, the 5x7 font,
`DisplayValue`, `Digits`, `DigitRatioOk`, `AmmoIsEmpty`, `DigitX`, `PickupHistoryBase`, `SecondaryRowY`,
`AmmoSecondaryIconY` and `kDrawWeaponStrip`.

```cpp
// ---- P12j scale constants ----
constexpr float kRowDivisor = 22.5f;	// R = round( screenH * hudScale / 22.5 )
constexpr int   kMinRow = 8;
constexpr float kCapFraction = 0.25f;	// each panel <= floor( W / 4 ) x floor( H / 4 )
constexpr int   kAmmoCell = 24;		// HL ammo icon cell; drawn at 0.75 R
constexpr float kAmmoCellOfRow = 0.75f, kAmmoInkMaxOfRow = 0.8f;
constexpr int   kCropThreshold = 16, kInkThreshold = 48;	// max(R,G,B) above this = crop / ink

struct GlyphSrc { int cropW, cropH, inkX, inkY, inkW, inkH; };	// source px; crop 0 = absent; ink 0 = whole crop
struct ScaledGlyph { int texW, texH; float inkCX, inkCY; };	// texW/H 0 = absent
ScaledGlyph ScaleGlyph( const GlyphSrc &g, float scale );

struct Metrics
{
	int screenW, screenH, digitW, digitH;	// REAL screen pixels; digitW/H = SOURCE digit cell (12x16)
	float hudScale;				// NEW: effective hud scale (real / HUD height); 0 or < 1 = 1
	int digitInkY, digitInkH;		// NEW: union ink rows of 0-9 in the source cell; 0/0 = whole cell
	GlyphSrc cross, suit;			// NEW: health icons; zero = not loaded
};
struct Scaled
{
	int R, digitW, digitH, slashW, slashH, sp, pad, iconGap, margin, radius;
	float digitScale, hudScale;
	ScaledGlyph cross, suit;
	int digitY;				// round( R/2 - digit inkCY ): digit field offset inside a strip
	int capW, capH;
};
Scaled PanelScale( const Metrics &m );			// R, cap shrink (4.2), all derived sizes
int HealthWidth( const Scaled &s );			// P + colW + gap + 3 digitW + P
int AmmoWorstWidth( const Scaled &s );			// 24 px cell icon, 3 + 3 cells, slash
float AmmoScale( const Scaled &s, const GlyphSrc &icon );	// min( 0.75R/24, 0.8R/inkH, round(0.75R)/cropW )

struct HealthLayout { Rect box; RowLayout ac, hp; Rect acIcon, hpIcon; Scaled s; };	// acIcon/hpIcon NEW
HealthLayout LayoutHealth( const Metrics &m );

struct AmmoInput
{
	int clip, reserve, maxReserve;
	bool hasClip;
	int nameW;
	int silW, silH;
	int iconW, iconH;		// ammo icon CROP size in source px (P12h field, meaning kept), 0/0 = none
	int iconInkX, iconInkY, iconInkW, iconInkH;	// NEW (appended): ink box inside the crop; 0 = whole crop
};
struct AmmoLayout { Rect box, nameStrip, name, silStrip, silhouette, icon; RowLayout ammo; int clipCells, reserveCells; Scaled s; };
AmmoLayout LayoutAmmo( const Metrics &m, const AmmoInput &in );

int ReservedAmmoTop( const Metrics &m, int maxSilH, int maxIconH = 0 );	// HUD space; maxIconH ignored since P12j
int SlashCoverageWH( int px, int py, int w, int h );	// NEW: coverage 0..255 of a w x h slash cell, thickness 0.9*h/8
// SlashCoverage( px, py, scale ) becomes SlashCoverageWH( px, py, 4*scale, 8*scale ): identical values
```

Draw-side declarations (bottom of `hud_panels.h`): unchanged names. `HUD_PanelMetrics()` now fills the real size
(`RENDER_GET_PARM( PARM_SCREEN_WIDTH/HEIGHT, 0 )`), `hudScale = realH / (float)ScreenHeight`, the digit source cell and
ink, and the cross / suit `GlyphSrc` measured at bake time. `HUD_DrawPanelBox( box, name )` gains a defaulted
`int radius = -1` (−1 = the P12f rule) and draws in real pixels (§4.5).

### 4.4 Pure bake module: `client/hud_glyph_bake.{h,cpp}` (new, no engine calls)

```cpp
namespace hud_bake
{
// HL sprite v2, frame 0 only. Palette count read from the file (<= 256). texFormat 0/1 (normal/additive): palette RGB;
// 2 (index alpha): palette[255] * index / 255; 3 (alpha test): index 255 -> black. Other formats, a frame group,
// a short file or a frame larger than capacity -> false.
bool DecodeSpriteRgb( const unsigned char *data, int size, unsigned char *rgb, int capacity, int &w, int &h );

// Bounding box of pixels with max(R,G,B) > threshold inside rect r of an RGB image (stride = w * 3); empty if none.
hud_style::Rect InkBox( const unsigned char *rgb, int w, int h, const hud_style::Rect &r, int threshold );

// Crop box (kCropThreshold) and ink box (kInkThreshold, relative to the crop) of rect r; cropW 0 if nothing visible.
hud_panels::GlyphSrc MeasureGlyph( const unsigned char *rgb, int w, int h, const hud_style::Rect &r, hud_style::Rect &cropOut );

// Separable area (box) resample of src rect -> dst RGBA (alpha 255), dw x dh. Integer ratios = exact replication.
void AreaResample( const unsigned char *rgb, int w, const hud_style::Rect &src, unsigned char *rgba, int dw, int dh );

// The slash cell as RGBA (grey = SlashCoverageWH).
void BakeSlash( unsigned char *rgba, int w, int h );

// Ink centre (rows/cols with max channel > threshold) of an RGBA buffer, -1 if empty: for the self-test.
float InkCentreY( const unsigned char *rgba, int w, int h, int threshold );
float InkCentreX( const unsigned char *rgba, int w, int h, int threshold );
}
```

`AreaResample` contract: for output pixel (i, j) the source interval is `[i*sw/dw, (i+1)*sw/dw)` per axis. The weight of
source pixel k is the overlap length, normalised so the weights sum to 1. The result is rounded to the nearest byte.
Computing in fixed point or float is the developer's choice. Buffers are file-static in the draw module (largest:
256x256x3 decoded, 192x192x4 baked at 4K with `hud_scale 2`; capacities checked, failure → that glyph is absent).

### 4.5 Drawing: `client/hud_panels_draw.cpp` (changed)

**Glyph cache** (file-static):

- `struct BakedGlyph { TextureHandle tex; int w, h; float inkCX, inkCY; };`. Digits `[10]`, slash, cross, suit, and
  an ammo cache `[MAX_WEAPONS]` keyed by weapon `iId`, each storing the R it was baked for and the source sprite + rect.
- The source records (the decoded `GlyphSrc` of each digit, cross and suit, plus their files and rects) are read **once
  per `HUD_PanelsVidInit`**. Order: digits `number_N` at res 320, else res 640, else none. Cross and suit at res 640,
  else 320, else none. Entries come from `gHUD.FindListSprite( name, res )` (P12f) and files from
  `LOAD_FILE( "sprites/<szSprite>.spr" )` / `FREE_FILE`. The digit ink is the union over 0-9.
- **Re-bake rule:** at the start of `HUD_DrawHealthPanel` and `HUD_DrawAmmoPanel`, compute `PanelScale( HUD_PanelMetrics() )`.
  If R, the digit size or the real screen size differ from the cached bake, free and re-bake the digits, slash, cross
  and suit (`FREE_TEXTURE` then `CREATE_TEXTURE( "*tfhud_<name>", w, h, rgba, TF_NEAREST | TF_NOMIPMAP | TF_CLAMP )`,
  the minimap pattern). This covers a video mode change or window resize even if no `VidInit` arrives (edge case
  "no stale size"). The ammo icon of the held weapon is baked on first use and re-baked when R or its source changes.
- **Log** (`developer` level, printed once per change): `TFHUD scale R=<R> hud=<f> digits <w>x<h> slash <w>x<h> cross
  <w>x<h>|none suit <w>x<h>|none caps <W>x<H> screen <W>x<H>`; and the existing `TFHUD ammo panel ...` line gains
  `icon=<texW>x<texH>` (baked size) or `icon=none`.

**Ammo icon source:** `WEAPON` gains `char szAmmoSprite[64]` (`client/ammo.h`), set in `LoadWeaponSprites` next to
`hAmmo` from the same `client_sprite_t::szSprite` (empty string when there is no `ammo` entry). `AmmoIcon()` stays the
fallback gate (`hAmmo == 0`, `m_hHudError` or an empty rect → no icon). A non-empty `szAmmoSprite` whose file fails to
load or decode also → no icon (A5 fallback). `gHR.iAmmoIconMaxH` and its update stay; it is no longer read by the layout.

**Real-pixel drawing:**

- `HUD_DrawPanelBox`: the gradient rows are drawn as TriAPI quads with a 1x1 white texture (`*tfhud_white`),
  `kRenderTransTexture`, `Color4ub( grey, grey, grey, alpha )`, one quad per run, the same `hud_style::Row` /
  `RowGrey` maths with `radius = s.radius` (capped at `min(w, h)/2`). Same pixels as `pfnFillRGBABlend` at
  `hud_scale 1`; correct at any factor.
- Glyph quad: `GL_Bind( 0, tex )`, `RenderMode( kRenderTransAdd )`, `CullFace( TRI_NONE )`, `Color4ub( r, g, b, 255 )`,
  `Begin( TRI_QUADS )` with corners `(x, y) (x+w, y) (x+w, y+h) (x, y+h)` and UVs `(0,0) (1,0) (1,1) (0,1)`, integer
  `x, y`. Check the V orientation once against the minimap's convention: its row 0 is the bottom of the texture. Bake
  the rows to match, so the glyph is not upside down.
- `HUD_DrawHealthPanel( health, hpR, hpG, hpB )`: box; AC row: suit icon and "0" in `gHUD.m_color` scaled by
  `MIN_ALPHA` (P12f's AC colour); HP row: cross and the health number in `hpR, hpG, hpB` (red at low health, both
  together, A8). Numbers left-aligned. `DrawGlyphText( "AC" / "HP" )` calls are **removed**: the strings "AC" and "HP"
  appear in no drawing code.
- `HUD_DrawAmmoPanel`: unchanged order (box, optional strip, red override, icon, clip, slash, reserve), with baked
  glyphs and the slash texture. "6 / 0" stays white; "0 / 0" turns icon, digits and slash red.
- `HUD_SmallDigitsLoaded()` = the digits were baked from the res-320 source. If no digits can be baked at all, the
  panels draw box and icons only and log `TFHUD panels: no digits` once (never a crash).
- State: every TriAPI block sets its own render mode. Restore `RenderMode( kRenderNormal )` after the panel, as the
  scope does.

### 4.6 Docs

`TACTICAL_FORCE.md`, section "HUD corner panels (P12f)": add "P12j: icons and scaling". Cover the shared R formula and
caps, the area-resampled textures in real pixels, the 640 cross / suit, the left-aligned health numbers, the
`hud_scale` handling, the fallbacks and the new log lines.

## 5. Contract summary

| Item | Kind | Change |
|---|---|---|
| `hud_panels::Metrics::hudScale, digitInkY/H, cross, suit` | fields | new, appended (zero = scale 1 / whole cell / no icon) |
| `hud_panels::GlyphSrc`, `ScaledGlyph`, `Scaled`, `ScaleGlyph`, `PanelScale`, `HealthWidth`, `AmmoWorstWidth`, `AmmoScale` | types / functions | new |
| `HealthLayout::acIcon, hpIcon, s`; `AmmoLayout::s` | fields | new |
| `AmmoInput::iconInkX/Y/W/H` | fields | new, appended |
| `LayoutHealth`, `LayoutAmmo` | functions | R-based layout (4.2); labels always empty |
| `ReservedAmmoTop` | function | R-based, HUD space; `maxIconH` ignored |
| `SlashCoverageWH`; `SlashCoverage` | functions | new; old one becomes a wrapper (same values) |
| `hud_bake::*` | module | new, pure |
| `HUD_DrawPanelBox`, `HUD_DrawHealthPanel`, `HUD_DrawAmmoPanel`, `HUD_PanelMetrics`, `HUD_PanelsVidInit` | functions | same names; real-pixel TriAPI drawing, baked glyphs |
| `WEAPON::szAmmoSprite` | field | new (`client/ammo.h`) |

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p12j-hud-icons-scale`:

- `client/hud_glyph_bake.h`, `client/hud_glyph_bake.cpp`: **new** (§4.4).
- `client/CMakeLists.txt`: add `hud_glyph_bake.cpp` to the explicit list next to `hud_panels.cpp`.
- `client/hud_panels.h`, `client/hud_panels.cpp`: §4.2, §4.3.
- `client/hud_panels_draw.cpp`: §4.5.
- `client/ammo.h`, `client/ammo.cpp` (`LoadWeaponSprites`; update the P12f/P12h comments at the panel call).
- `client/hud_panels_selftest.cpp`: §7.
- `TACTICAL_FORCE.md`: §4.6.

Not changed: `health.cpp` (same call), `ammohistory.cpp`, `ammo_secondary.cpp` (same `ReservedAmmoTop` calls),
`hud_style.{h,cpp}` and its P12a tests, any `game_shared` / server file, the content files (`weapon_*.txt` rects stay
as P12h trimmed them), the engine.

`hl`, branch `features/p12j-hud-icons-scale`: bump `game/primext` to the new tag, plus this folder (design,
`implementation-plan.md`, `evidence/`).

## 7. Tests to define

All checks live in `client/hud_panels_selftest.cpp` (`tf_hud_selftest`, `TF_DEV_TESTS` only), with the existing helpers
(`Check`, `Empty`, `Eq`, `In`, `Centred`, `Overlap`). Add one helper: `InkCentred( const Rect &r, float inkCX, float
inkCY, const Rect &strip )` = `|r.y + inkCY − (strip.y + strip.h/2)| ≤ 1`. Resolution set `k5W/k5H` = 1280x720,
1920x1080, 2560x1440, 3440x1440, 3840x2160; cap set adds 1024x768 and 640x480; scale set {1, 2}.

Synthetic glyph constants mirror the measured art (§2.5): `kCross = {26,26, 2,2,22,22}`, `kSuit = {33,37, 0,0,32,36}`,
digit cell 12x16 with ink rows 2..13, ammo crops USP 21x15, Colt 8x21, AWP 22x23, M3 22x22 (ink = whole crop). Plus an
**off-centre** synthetic glyph `kTopHeavy = {20,20, 0,0,20,8}` (ink in the top 8 rows) to prove ink centring rather
than rect centring.

### 7.1 Existing tests that must change (A11, pre-approved by the human)

Each check below pins P12f/P12h exact geometry (box sizes, row heights, label rects, the 12x16 cell, the 8x16 slash, the
P12a digit ratio). It is **replaced in place**: same function, same position, new name and expected values from §4.2.

| Existing check (exact name) | Function | Replacement |
|---|---|---|
| "health box exact at 720/1080/1440" | `TestHealthPanel` | "health box exact at the five resolutions" (table §4.2, with kCross/kSuit) |
| "health label and number centred in their strip (within 1 px)" | `TestHealthPanel` | "health icons and numbers ink-centred in their strip (within 1 px)" |
| "health label and number inside the strip, label left of the number" | `TestHealthPanel` | "health icons and numbers inside the strip, icon left of the number, no overlap" |
| "ammo slash is a 4x8 glyph at scale 2 (8x16), not a bar" | `TestNoDivider` | "ammo slash is slashW x digitH (16x32 at 1080), a diagonal, not a bar" |
| "M3 ammo box exact with and without the weapon strip at 720/1080/1440" | `TestAmmoPanel` | "M3 ammo box exact at the five resolutions, with and without the icon" |
| "clip-less 1080 box exact" | `TestAmmoPanel` | same name, values `{1805,1016,99,48}` / `{1844,1016,60,48}` |
| "USP 13/60 of 100: 2 clip cells, 3 reserve cells, row width 118 with the icon" | `TestAmmoPanel` | "... row width 202 with the USP icon at 1080" |
| "row grows to the icon: rowH = max( digitH, iconH ) + 2 RowPad" | `TestAmmoIcon` | "ammo row is R for every icon height (A7)" |
| "no-icon fallback: no icon rect, row is P + group + P, box contains everything" | `TestAmmoIcon` | same name, group from the scaled sizes, row h = R |
| "icon panel exact rects" | `TestAmmoIcon` | same name, 1080 M3 icon `{1731, 1024, 33, 33}`, `field1.x` 1770 |
| "ReservedAmmoTop with icon 24 exact; every icon panel inside it" | `TestAmmoIcon` | same name, 677/1016/1355, history base 720/1080/1440 |
| "slash x does not depend on clip (0-99) or reserve (0-40) value" | `TestSlash` | same assertion, slash width compared with `s.slashW` instead of `4 * SlashScale( 16 )` |
| "AMMO row height follows the ink height (15 rows fit the 16 px digits)" | `TestAmmoIconInk` | "AMMO row is R for every ink-trimmed icon (A7)" |
| "ReservedAmmoTop and history base exact at 1080" | `TestNeighbours` | same name, 1016 / 1080 |
| "ReservedAmmoTop and history base exact at 720 and 1440" | `TestNeighbours` | same name, 677 / 720 and 1355 / 1440 |
| "live: small digit height is 50-70 % of the P12a digit height" | `TestDigitRatio` | "live: scaled digit height is 2/3 R within 10 % at the current screen" |

Expected icon x at 1080 for the exact check: `1725 + 6 = 1731`; `field1.x = 1731 + 33 + 6 = 1770`.

**Kept on purpose (unchanged, verified against the new rules):** every other check, in particular `TestPanelScale`
(Margin/RowPad/LabelScale/SlashScale), `TestFont` (including the "AMMO"/"AC" font checks), the first two `TestDigitRatio`
checks and the "live: small digits loaded" and "label cap height" checks, `TestHealthPanel` corner / strips / cells /
AC 0 / onscreen / 640x480-800x600, `TestNoDivider` noBar / rightmost / nothingRight / "slash rows are a diagonal",
`TestAmmoPanel` corner / inside / centre / order / above / cells / stable / A8 / AmmoIsEmpty, `TestAmmoIcon` centred /
inside / left / gap (the ammo icon gap stays P) / atX / noLabel / edges / apart / "maxIconH 0" / "hud_scale 2 space
960x540", `TestSlash` coverage checks (the wrapper keeps the values), `TestAmmoIconInk` centred / inside / live rects,
`TestNeighbours` apart / upper / hist / sec / reserved, `TestWeaponNames`. They hold because: zero appended fields mean
scale 1, whole-rect ink and no health icons; P, M and radius equal `Pad(H)` / `Margin(H)` at 720/1080/1440/540/480/600;
`field1` still ends at `box right − P`; the ammo icon is still at `box.x + P` with gap ≥ P; boxes still sit on the
margins; `ReservedAmmoTop` still bounds every panel. The developer runs the suite **before** editing any check. Any
check outside the table above that fails is a **stop**: it goes back to the human through the product-owner, not
edited. The other suites (`tf_weapons`, `tf_accuracy`, `tf_crosshair`, `tf_scope`, `tf_minimap`, P12i's
`tf_trigger_selftest`) are not touched; P12j edits none of their files.

### 7.2 New checks

New functions `TestScaleP12j`, `TestBake`, `TestHealthIcons`, `TestCapsAndShare`, `TestNeighboursScaled`, `TestLiveBake`,
called after `TestNeighbours` in `TF_HudPanelsSelfTest`.

| Check name | Cases (criterion) |
|---|---|
| "R = round(H / 22.5) at hud scale 1: 32/48/64/64/96" | five resolutions, kCross/kSuit (3) |
| "digit cell 2/3 R within 10 %, digit width 3/4 of the height" | five resolutions × scale {1,2} (3) |
| "health icon ink height = digit height (within 15 %)" | five resolutions (A4) |
| "ammo icons: one scale for all, cell 0.75 R, no ink above 0.8 R" | four crops × five resolutions; synthetic 24x40 icon clamps to 0.8 R (A4) |
| "health panel 2R tall, ammo panel R tall, every weapon" | four crops × clip/no clip × five resolutions (3, A7) |
| "P, G, M, radius from R; P and M equal Pad/Margin of P12f at scale 1" | P, M at 720/1080/1440/2160/540/480/600; radius = CornerRadius at 720/1080/1440; formulas at 3440 (A4) |
| "every icon and digit field ink-centred within 1 px" | health icons, digit fields, four ammo icons and `kTopHeavy` (its rect is **not** centred, its ink is) at five resolutions × scale {1,2} (2) |
| "health icons share one column (ink centres within 1 px), numbers start at the same x" | five resolutions; also with only one icon loaded (A2) |
| "health icon left of its number, no overlap; gap round(R/6)" | five resolutions; health 1, 42, 100, 999 (A2, 8) |
| "health numbers left-aligned in a 3-cell field ending at box right − P" | values 1, 42, 100, 999 (A2) |
| "no-icon health fallback: missing cross, suit or both" | three cases: missing icon rect empty, number still inside the box and on the margins; both missing → colW 0 and no gap (edge case) |
| "no label rects in the health rows" | `Empty( ac.label ) && Empty( hp.label )` (1) |
| "caps: each box ≤ floor(W/4) x floor(H/4)" | 5 resolutions + 1024x768 + 640x480, scale {1,2}, values {0, 8, 99, 100, 999} both sides, every icon, clip/clip-less; also `AmmoWorstWidth ≤ capW` (4) |
| "cap binds: R shrinks, both panels share the shrunk R" | 1024x768 and 640x480 at scale 2: R 53 and 32 (exact), `LayoutHealth(m).s.R == LayoutAmmo(m,in).s.R` (4, 5, A5) |
| "both panels share R and digit size at all inputs" | every case of the caps loop (5) |
| "R does not depend on the read-out values or the weapon" | values / icons varied at fixed screen → same R (4, stability) |
| "hud scale 2 multiplies R (no cap): 1080 → 96, 720 → 64" | (A10) |
| "panels inside the screen, no overlap with each other, tops in the lower half" | every caps-loop case, plus 5:4 (1280x1024) and 32:9 (5120x1440) (6) |
| "panel edges on the R-margin" | health left/bottom and ammo right/bottom = M at every case (6) |
| "ReservedAmmoTop in HUD space bounds the ammo panel at scale 1 and 2" | `box.y / s_hud ≥ ReservedAmmoTop`; `SecondaryRowY + fontH ≤ top`; history checks as P12f at scale 2 (6, A9) |
| "clip-less layout: icon then reserve, scaled" | (A8) |
| "ScaleGlyph: sizes, ink centre, zero ink = whole crop, zero crop = absent" | pure cases |
| "SlashCoverageWH equals SlashCoverage at integer scales; ink in every row at 11x21, 16x32, 22x43, 32x64" | (A6) |
| "DecodeSpriteRgb: valid v2 additive, index alpha, alpha test; rejects bad magic, v1, group frame, short file, too big" | synthetic byte buffers built in the test |
| "InkBox / MeasureGlyph: crop and ink thresholds, empty rect, nothing visible" | synthetic |
| "AreaResample at integer ratios equals pixel replication" | synthetic 12x16 glyph → 24x32, 48x64 byte-exact (A6) |
| "AreaResample conserves ink and keeps stroke weight even at 1.3125x / 2.6875x / 1.5x" | synthetic 2-px vertical strokes at different source columns: column-sum weight of each output stroke equal within 1 %; no output column of a stroke exceeds the source maximum (A6: no uneven doubling) |
| "AreaResample ink centre within 0.5 px of the predicted inkCY" | kTopHeavy and a digit-like glyph at the five digit sizes |
| "live: digits, slash, cross and suit baked at the current R; ink centres within 1 px of prediction" | `TestLiveBake`: decode the real files the draw path uses, bake, `InkCentreY` vs `ScaleGlyph`; textures created with `PARM_TEX_WIDTH/HEIGHT == w/h` (not resized by the renderer, R4) |
| "live: each weapon's ammo icon bakes at the shared scale, ink within 0.8 R" | for every registry weapon with an icon at the current resolution |
| "live: scaled panel inside the caps at the current screen" | `HUD_PanelMetrics()` → both layouts within caps, same R |

**Live info lines** (evidence, not PASS/FAIL), one per glyph: `TFHUD live glyph <name> src <file> rect <x y w h>
crop <w>x<h> ink <w>x<h> -> tex <w>x<h> inkC <x>,<y>`. Plus `TFHUD live scale ...` as in §4.5.

Expected `tf_hud_selftest` total: P12h's 105 checks (the replaced ones keep their count) plus about 30 new. The evidence
records the exact number.

### 7.3 Smoke runs, screenshots and evidence

Set-up as in P12h: dev build (`-DTF_DEV_TESTS`) for the self-tests and most runs, one release run. Map `fy_dust_c11`,
`developer 2`, windowed, scripted from cfg files with a `wait` before each `screenshot`. Full screenshots go to the
git-ignored `.tools/p12j/full/`. Crop and x4 scripts live in `.tools/p12j/` (git-ignored, nearest-neighbour upscaling
only). Committed images are in `evidence/`, each under 150 KB (PNG; JPEG allowed for large ones, as P12h E6).

**Looking is part of the pass condition (criterion 10).** For every image the developer opens the PNG with the Read
tool and writes in the README what is seen: the icons present and which (red cross / suit figure / the weapon's
round), that no "HP", "AC" or "AMMO" text exists, the numbers, the colour, that icons and numbers look centred in their
rows, the measured box size against the table, and for x4 crops **the sharpness verdict** (even stroke widths, one
transition pixel at most, no doubled columns, no smear). A row without a description does not count.

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 release and dev builds; `tf_hud_selftest`, then every other `tf_*_selftest` incl. `tf_trigger_selftest` | all PASS; summary and live lines in `E1-selftests.txt`. Source check: `git grep -n '"HP"\|"AC"' client/hud_panels_draw.cpp` prints nothing |
| E2 | SP 1920x1080, `hud_scale 0`; USP, then `give` Colt, AWP, M3, select each | `E2-1080-{usp,colt,awp,m3}.png` (crop of both panels or each corner); log `TFHUD scale R=48`, `TFHUD box health x=16 y=968 w=130 h=96`, ammo boxes per §4.2 with right edge at 1904, h 48 for all four (3) |
| E3 | the same at 1280x720, 2560x1440, 3440x1440 and 3840x2160 (windowed `-width -height`; if the desktop cannot host a 3440 or 4K window, record that and rely on the self-test) | `E3-<res>-panels.png` for each; `TFHUD scale` and `TFHUD box` lines equal the §4.2 table within 1 px (3, 4, 6) |
| E4 | **x4 crops for A6**: from the full shots of E2/E3 crop the HP row, AC row and the ammo row, nearest x4 | `E4-<res>-{health,ammo}-x4.png` for the five resolutions (or the ones run). The README gives a sharpness verdict per image and, at 720 and 1440, says explicitly that the strokes are even (A6) |
| E5 | **ink measurement** on the full 1080 and 1440 shots (pixel rows, not by eye; threshold brightness > box + 45 as P12h) | table per row: strip rows/centre, icon ink rows/centre, digit ink rows/centre, offset; all ≤ 1 px (2) |
| E6 | low health: `sv_cheats 1`, damage to ≤ 15 HP (fall or `hurtme`-style trigger) | `E6-1080-lowhp.png`: cross and HP number red, AC row white (7) |
| E7 | fully empty Colt (`0 / 0` red) and `6 / 0` white | `E7-1080-colt-0-0.png`, `E7-1080-colt-6-0.png` (7) |
| E8 | `hud_scale 2` at 1920x1080 (latched: set, then restart) | `E8-1080-hudscale2.png`: log R=96, boxes `{32,856,260,192}` and the M3 per §4.2; panels within 480x270; x4 crop `E8-...-x4.png` sharp (A10, 4) |
| E9 | neighbours: `tf_test_ammo 1 45acp 40` with the USP (pick-up history), then a weapon with secondary ammo if any; open the weapon selection | `E9-1080-pickup.png`: history above the ammo panel, no overlap; selection and minimap clear (6) |
| E10 | resolution change in game: 1080 → 720 via `vid_mode` / window size, then back | log a new `TFHUD scale R=32` and back to 48 without restart; screenshots after each change show the new size, no stale size (edge case) |
| E11 | fallback (optional): rename `sprites/ammo/45acp/hud_45acp.spr` on the **dev install**, restart, hold the USP, restore | `icon=none`, "12 / 60" only in the box (edge case). Record "not run" if skipped |
| E12 | MP: `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`, second client B; B `give m3` | `E12-mp-clientB.png` shows both scaled panels with icons; no `Host_Error`/`Sys_Error` in either log (9) |
| E13 | release build SP at 1080 and `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights` | `E13-release-1080.png`; logcheck OK; `tf_hud_selftest` unknown (9) |

The evidence README also contains the **measured size table** (R, health box, ammo box per weapon, margin, caps) against
the A4 numbers and §4.2 (criterion 10).

## 8. Done when

- The fork PR merges and is tagged (§9). The `hl` PR bumps the gitlink.
- x64 release and dev builds are clean.
- `tf_hud_selftest` passes with §7.1 replacements and §7.2 additions. Every other suite passes unchanged.
- E1-E10, E12 and E13 are recorded with every image opened and described. The x4 sharpness verdicts and the ink table
  are in the README. Any resolution that fails A6 is named there and goes back to the human.
- `TACTICAL_FORCE.md` is updated. Nothing third-party is committed beyond the screenshot crops (as P12h).

## 9. Fork tag order

- Branch `tf/p12j-hud-icons-scale` from the **latest `tf-base-N` when work starts**. P12i is expected to be
  `tf-base-32`, so P12j is **`tf-base-33`**. If P12i is not merged yet, wait. P12i and P12j both edit
  `client/CMakeLists.txt` (different lines) and `TACTICAL_FORCE.md`. Starting after P12i avoids a rebase.
- `hl`: branch `features/p12j-hud-icons-scale` from `main` after P12i's `hl` PR is merged. Bump the gitlink to the new
  tag.

## 10. Risks and resolved ambiguities

- **R1 (A6 judgement).** At non-integer ratios (digits at 720/1440/3440, ammo icons at 1080, cross/suit everywhere)
  edges carry one anti-aliased pixel. It is the sharpest rendering of fixed pixel art at those sizes and the strokes are
  even, but "sharp" is a human judgement on the x4 crops. Fallbacks if rejected, in order: (a) snap the digit
  scale to the nearest half-integer within A4's ±10 % (720: 1.25x → 20 px, 1440: 2.5x → 40 px) so the pattern repeats
  every 2 px; (b) at 720/1440 take the digits from the 640 set; (c) new art (out of scope, back to the human).
- **R2 (the cross is soft by design).** HL's `cross` is a glow sprite. Its scaled version keeps the glow, and the x4 crop
  shows it. That is the art, not resampling blur (the 1:1 HL HUD looks the same). The ink box (threshold 48) is the
  core used for sizing and centring.
- **R3 (the suit's dotted bar).** HL's `suit_full` includes a dotted vertical bar to the left of the figure. A1 says
  "drawn whole", so it is kept, and it makes the suit icon 29 px wide at 1080 against the cross's 38. Both share one
  column, centred by ink.
- **R4 (TriAPI coordinates and NPOT textures).** The design relies on the 2D ortho being real pixels (`R_Set2DMode`)
  and on the renderer keeping non-power-of-two texture sizes (desktop GL). Both are checked: E8 (`hud_scale 2`)
  shows any coordinate mismatch at once, and `TestLiveBake` asserts `PARM_TEX_WIDTH/HEIGHT == w/h`. If NPOT were
  resized, the fix is to bake into a power-of-two atlas with the glyph in a sub-rect (same contract, different UVs).
- **R5 (health numbers left-aligned).** A2's "the HP and AC numbers start at the same x" is read literally: both are
  left-aligned in the 3-cell field. P12f right-aligned them. The box width is unchanged by value.
- **R6 (two gaps).** A2's gap ≈ R/6 applies to the health icons (8 px at 1080). The ammo icon keeps P12h's gap = P
  (6 px at 1080), which also keeps P12h's "gap is Pad" check unchanged. The difference is 2 px at 1080.
- **R7 (`ReservedAmmoTop`'s `maxIconH`)** is now ignored but kept. Removing it would change an existing check outside
  A11. `iAmmoIconMaxH` stays maintained and unused by the layout.
- **R8 (worst-case caps).** The cap shrink uses the worst-case ammo panel (3 + 3 digits, full 24 px icon cell). So a
  cap can bind slightly before the real panel would reach it, and R never changes with values. At `hud_scale 1` no cap
  binds at any listed resolution (worst case 230 of 480 px at 1080).
- **R9 (weapon strip).** `kDrawWeaponStrip` stays false. If set true, its 5x7 name and the silhouette keep their unscaled
  P12f formulas and HUD-space `pfnFillRGBABlend` drawing. With `hud_scale > 1` they would be misplaced. Out of scope (A8).
- **R10 (`hud_scale` effective factor).** The engine applies `hud_scale` only when the scaled width is ≥ 640 and only
  after a restart (latched). The panels follow the **effective** factor like every other HUD element. So `hud_scale 2`
  at 1024x768 changes nothing in game. The self-test still proves the shrink there with a synthetic factor.
- **R11 (minimap with `hud_scale`).** The minimap draws TriAPI in `ScreenHeight` units. With `hud_scale > 1` it is
  already smaller and nearer the corner than intended (existing behaviour, not this task). The panels cannot overlap
  it (top-left against bottom corners, both ≤ 25 % of the height). Noted for a later task.
- **R12 (texture churn).** Re-baking happens only when R or the screen changes (about 14 small textures, well under 1 ms
  of CPU at 4K) and when a new weapon's icon is first drawn. No per-frame allocation.
- **R13 (A11 scope).** §7.1 replaces 16 checks. Two of them ("ammo slash is a 4x8 glyph at scale 2 (8x16)" and the
  slash-width term of "slash x does not depend on ...") pin the slash size rather than a box. They are treated as
  A11's "today's exact geometry (the 12x16 digit cell)" because the slash is sized from the digit cell. If the human
  reads A11 more narrowly, these two are the ones to confirm.
- **R14 (P12i overlap).** P12i edits no HUD file. Its `tf_trigger_selftest` is untouched and must pass unchanged in
  E1. Any change there, or any other existing check outside §7.1, stops the work and goes back to the human through the
  product-owner.
- **R15 (third-party art).** Decoding reads the dev-install sprites at run time. Nothing is copied into the repo. A
  clean install without the import shows the A5 fallbacks.
