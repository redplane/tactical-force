# P14t — Radar: bomb-site letter centred in its circle: architecture design

- **Task:** P14t (`plans/2026-11-30_2026-12-04/p14t-radar-bombsite-markers/`). Feature ID: **F12.19** (proposed; the
  product-owner adds it to `features.md`).
- **Depends on:** P9 (minimap), P12b (no rim letters), P14s (opaque background, grey border; fork `tf-base-102`, hl #119).
  No dependency on the P14 NPC tasks.
- **Branches:** fork `tf/p14t-radar-bombsite-markers` from the latest `tf-base-N` (today `tf-base-102`) -> PR into the
  fork's `master` -> tag `tf-base-N+1`. hl `features/p14t-radar-bombsite-markers` bumps the `game/primext` gitlink and
  adds `evidence/`.
- **Status:** **READY for the developer, pending the product-owner's confirmation of `description.txt` / `features.md`**
  (being updated in parallel). Every open question is decided (section 9, human 2026-12-02). Not BLOCKED: no existing
  test changes (section 7).
- **Scope change (human, 2026-12-02):** "So keep the arrow, just center the letter." The height chevron stays for every
  marker type, bomb sites included; only the letter centring remains.
- **Author:** architect agent, 2026-12-02. Design only, no production code.

## 1. Goal

The letter of every objective badge (bomb sites A/B, `info_tf_objective` letters) is centred in its circle,
measured on the letter's visible pixels from the real HUD-font glyph; everything else, the height arrow included, is
unchanged.

## 2. Findings (fork `tf-base-102`)

| What | Where | Today |
| --- | --- | --- |
| Marker types | `client/minimap_markers.h` `MinimapMarkerType { Teammate, SpottedEnemy, Objective }` | Objectives come from `func_bomb_target`, `info_bomb_target`, `info_tf_objective` (`ParseWorldEntities`); label is **one character** (`label[0]`, `label[1] = 0`): the `label` key's first letter or A, B, C ... in lump order. |
| **The arrow** | `client/hud_minimap.cpp` `Minimap_DrawImpl`, end of the marker loop (~line 522): `if( fabsf( dz ) > 96.0f ) Tri_Chevron( sx + radius + 4.0f, sy, dz > 0.0f );` with `dz = m.origin.z - player->origin.z`; `Tri_Chevron` (~309) draws `g_hTriangle` (4 px mask), white, half size 3.5 px, up or down | **Stays (human, 2026-12-02).** Drawn for **all three types**: Objective (radius 8, chevron centre 12 px right of the badge), Teammate (3.5) and SpottedEnemy (5). It is the "arrow next to" A/B in the P14s screenshots (`E9a-real-build-1600x900.png`: every A/B badge and the orange enemy diamonds carry it). Note: `dz` uses the player's **origin**, not the feet; unchanged here. |
| The badge | same loop, `else` branch: `Tri_FillCircle( sx, sy, 9, yellow 1.0/0.78/0.2 )`, then `Tri_FillCircle( sx, sy, 7.5, dark 0.06/0.07/0.1 )`; pushes `Badge { x = sx, y = sy, label }` | `sx, sy` are floats (no pixel snapping). |
| **The letter** | after the TriAPI pass: `DrawCenteredString( b.x, b.y - gHUD.m_scrinfo.iCharHeight * 0.5f, label, 255, 200, 50 )`; `DrawCenteredString` = `x = (int)( cx - StringWidth * 0.5f )`, `gHUD.DrawHudString` -> engine `pfnDrawCharacter` | Centres the **character cell**, not the ink: (a) `charWidths[c]` is the glyph's advance, which includes the font's right-side spacing, so the ink sits left of centre; (b) `iCharHeight` is the font's `rowheight`, which includes the space above capitals and the descender space below the baseline, so the ink of a capital sits **above** centre; (c) `(int)` truncates (towards 0) instead of rounding, up to 1 px more to the left / up. Matches the screenshots: A/B look up-left of centre. |
| Engine HUD font | FWGS `engine/client/cl_scrn.c` `SCR_LoadCreditsFont`; `cl_font.c` `Con_LoadVariableWidthFont`, `CL_DrawCharacter`; `cl_game.c` `pfnDrawCharacter` (flags `FONT_DRAW_HUD`) | The font is `creditsfont_<con_charset>.fnt` (default `cp1251`, from FWGS `extras.pk3`) when `gfx.wad` is the stock one (CRC `0x49eb9f16`), else `gfx/creditsfont.fnt` (from `gfx.wad`), else `gfx/conchars` (fixed width). A `qfont_t` lump (`common/qfont.h`): `width, height, rowcount, rowheight, fontinfo[256] { startoffset, charwidth }`, then 8-bit pixels (`sizeof( qfont_t ) - 4` from the start), then `short numcolors` (256 or 768 accepted) and a 768-byte palette. Texture width = `width * 16` for the 1.1.0.0 layout (exact size check), else 256 (old style). Palette index **255 is transparent** (`LUMP_MASKED`). Glyph cell: `left = startoffset % texW`, `top = startoffset / texW`, `charwidth` x `rowheight` texels; drawn at `( x, y )` with size `cell * hud_fontscale` (`font->scale`); `charWidths[c] = rint( charwidth * scale )`, `iCharHeight = rint( rowheight * scale )`. Render mode `hud_fontrender` 0 = **additive** (dark texels are invisible). `SPR_AdjustSize` is a no-op unless `hud_scale` is set (default 0). |
| Client file access | `client/enginecallback.h` `LOAD_FILE( path, &len )` = `gEngfuncs.COM_LoadFile( path, 5, &len )`, `FREE_FILE` | Same engine filesystem as the engine's own font load (finds pk3 files and `gfx.wad` lumps by the same path). |
| Self-tests | `client/minimap_selftest.cpp` (`tf_minimap_selftest`, 59 checks after P14s), `#ifdef TF_DEV_TESTS` | Pure `MinimapMath` functions are tested there. |

## 3. Database / API / environment variables / cvars

- **Database changes:** none.
- **API changes:** none (no network message; `TFRadar` untouched).
- **Environment variables:** none.
- **Cvars:** none new, in either build. The existing engine cvars `con_charset` and `hud_fontscale` are **read** (not
  registered) to follow the engine's font choice.

## 4. Design

### 4.1 Height arrow: unchanged

No `HeightHint` function is added; the `dz` test, the 96-unit threshold, `Tri_Chevron` and its mask are untouched for
every marker type. The only interaction with 4.2: for an objective the chevron is placed relative to the **drawn**
circle centre (`p.inkCx, p.inkCy`, see 4.2 step 2) instead of `( sx, sy )`, i.e. `Tri_Chevron( p.inkCx + radius + 4.0f,
p.inkCy, dz > 0.0f )`, so it keeps exactly today's offset from the circle (12 px right, vertically centred) after the
<= 0.5 px snap. Teammates and enemies keep `( sx, sy )`.

### 4.2 Letter centred on its visible pixels (glyph ink box)

**Principle:** centre the **ink bounding box** of the real glyph (the rectangle of its visible texels) on the circle,
computed once from the same font file the engine draws with; no hard-coded nudge. The bounding box (not the
pixel centroid) is used because that is what the eye reads as "centred" for a single capital (an A's centroid sits
low).

New module `client/hud_font_metrics.{h,cpp}` (both builds; generic HUD-font reader, no minimap dependency):

```cpp
namespace hud_font
{
	constexpr int kTransparentIndex = 255;	// LUMP_MASKED: palette index 255 is transparent
	constexpr int kInkMinBright = 64;	// a texel is ink when max( r, g, b ) >= this (additive font: darker is invisible)

	// a view into a qfont_t lump held in memory (no copy); valid only while the buffer lives
	struct QFontView
	{
		int texW, texH, rowHeight;
		int charWidth[256];			// fontinfo[i].charwidth (texels)
		int cellLeft[256], cellTop[256];	// from startoffset
		const byte *pixels;			// texW * texH palette indices
		const byte *palette;			// 256 * RGB
	};
	// validates sizes (header, 1.1.0.0 vs old 256-wide layout as in FWGS Image_LoadFNT, numcolors 256 or 768,
	// every non-empty cell inside the texture); false on anything truncated or malformed, never reads out of bounds
	bool ParseQFont( const byte *buf, int size, QFontView &out );

	// ink box of one glyph in cell texels, half-open [x0, x1) x [y0, y1); valid = false for an empty glyph
	struct InkBox { bool valid; int x0, y0, x1, y1; };
	InkBox GlyphInk( const QFontView &f, int ch, int minBright = kInkMinBright );

	// true when this file is the font the engine loaded: rint( charWidth[i] * scale ) == engineWidths[i] for all 256
	// and rint( rowHeight * scale ) == engineCharHeight
	bool MatchesEngine( const QFontView &f, float scale, const int engineWidths[256], int engineCharHeight );

	// where to draw glyph ch (integer HUD pixels, as pfnDrawCharacter takes) so that its ink centre lands as close as
	// possible to ( cx, cy ); also returns the exact ink centre that results (inkCx, inkCy). Without a valid ink box
	// the character cell ( advance x iCharHeight ) is centred instead. Rounds to nearest, never truncates.
	struct GlyphPlacement { int drawX, drawY; float inkCx, inkCy; bool fromInk; };
	GlyphPlacement CentreGlyph( float cx, float cy, const InkBox &ink, float scale, int cellAdvancePx, int cellHeightPx );

	// runtime cache: the engine's HUD font, loaded on demand and kept per video mode
	class CInkCache
	{
	public:
		void Reset();					// VidInit: drop everything, reload lazily
		const InkBox &Get( int ch );			// cached ink box (valid = false when the font could not be matched)
		float Scale() const;				// hud_fontscale (1 when unset/0)
		bool Matched() const;				// the file matched the engine metrics
		const char *Source() const;			// file name used, or "none"
	};
	extern CInkCache g_InkCache;
}
```

**Loading (CInkCache, first `Get` after `Reset`)**: `scale = CVAR_GET_FLOAT( "hud_fontscale" )`, 1 if <= 0.
Candidates in the engine's order: `creditsfont_<con_charset>.fnt` (`CVAR_GET_STRING( "con_charset" )`), then
`gfx/creditsfont.fnt`. The client cannot repeat the engine's `gfx.wad` CRC test, so instead it takes **the first
candidate that `MatchesEngine` against `gHUD.m_scrinfo.charWidths` / `iCharHeight`**; that proves it is the same font
(the 256 advances and the row height must all agree). For the matched file it computes the 256 ink boxes, then frees
the file buffer (nothing keeps a pointer into it). If no candidate matches (for example the fixed-width `conchars`
fallback, or an unreadable file) every `Get` returns `valid = false` and the letter falls back to cell centring.
Exactly one log line per load, in both builds:
`TFMINIMAP badge font <file|none> matched <0|1> scale <s> A ink <x0>,<y0>-<x1>,<y1> B ink <...>`.

**Drawing (hud_minimap.cpp)**, objective branch of the marker loop (the loop keeps a `chevX, chevY` pair: the drawn
circle centre for objectives, `sx, sy` otherwise):

1. `GlyphPlacement p = hud_font::CentreGlyph( sx, sy, g_InkCache.Get( label[0] ), g_InkCache.Scale(),
   gHUD.m_scrinfo.charWidths[label[0]], gHUD.m_scrinfo.iCharHeight );`
2. The two `Tri_FillCircle` calls use **`( p.inkCx, p.inkCy )`** as the circle centre instead of `( sx, sy )`. The
   letter must be drawn on whole pixels; moving the circle by at most 0.5 px onto the letter's exact ink centre makes
   the centring exact at every resolution instead of "within half a pixel". The pin margin (`kPinGapPx` 3) absorbs the
   0.5 px, so a pinned badge still ends inside the P14s ring (the existing `Layout` pin check covers it; 6.1 adds the
   0.5 px to it).
3. `Badge` stores `drawX, drawY` (ints) and the label; the text pass calls `gHUD.DrawHudString( b.drawX, b.drawY,
   ScreenWidth, b.label, 255, 200, 50 )` directly. `DrawCenteredString` / `StringWidth` lose their only caller and are
   deleted.

`CentreGlyph` maths (all HUD pixels; ink box in texels, `s = scale`):
`inkMidX = ( x0 + x1 ) * 0.5 * s`, `inkMidY = ( y0 + y1 ) * 0.5 * s`; `drawX = RoundI( cx - inkMidX )`,
`drawY = RoundI( cy - inkMidY )`; `inkCx = drawX + inkMidX`, `inkCy = drawY + inkMidY`. Fallback (no ink):
`inkMid = ( advance * 0.5, cellHeight * 0.5 )`, same rounding, `fromInk = false`. `RoundI` = `floor( v + 0.5 )`.

**`CHudMinimap::VidInit`** calls `hud_font::g_InkCache.Reset()` (the engine reloads the HUD font on a video restart;
the matching step re-checks it). A cheap guard in `Get`: if `gHUD.m_scrinfo.iCharHeight` differs from the value seen
at load, reset and reload once (covers a `hud_fontscale` change without VidInit).

### 4.3 Is the font-file reader proportionate?

Yes: it is the smallest approach that meets "centre the visible glyph, no hard-coded nudge" on the stock engine. The
client API exposes only each glyph's advance (`charWidths`) and the row height (`iCharHeight`); where the ink sits
inside the cell (space above capitals, baseline, right-side spacing) is stored only in the font file. Every simpler
option either centres the cell (today's bug) or bakes in a measured offset (a nudge that breaks with `hud_fontscale`,
`con_charset` or another `gfx.wad`). Reading back screen pixels (`glReadPixels`) would also work but stalls the GPU and
is not reachable cleanly through TriAPI. To keep it small the developer should: compute ink boxes lazily, only for the
characters actually used (one per objective letter); keep the module to one header and one source (about 150 lines);
and keep `MatchesEngine`, which is what makes the result reliable (it proves the client read the engine's font;
otherwise the letter falls back to cell centring and the log says so).

### 4.4 Rejected alternatives

- **Hard-coded offset** (e.g. "+1 px right, +2 px down"): breaks with `hud_fontscale`, `con_charset`, a different
  `gfx.wad`, and the requirement asks for real centring.
- **Draw the letters ourselves** as procedural mask textures (like the arrow and circles): exact by construction, but
  changes the font look (Q3 says unchanged) and needs a vector glyph for every possible label letter.
- **Engine change** to expose glyph metrics: forbidden (stock engine).
- **Cell centring with rounding only** (fix the `(int)` truncation, keep `charWidths` / `iCharHeight`): still centres
  the cell, not the letter; the vertical error (a capital sits above the cell centre) remains.

## 5. Behaviour summary

| Case | Before (tf-base-102) | After |
| --- | --- | --- |
| Any marker > 96 units above/below | marker + white chevron at +radius+4 px | unchanged (for objectives the chevron follows the snapped circle) |
| Letter in badge | cell-centred, truncated: up-left by 1 to 3 px | ink box centred, error 0 px (circle snapped by <= 0.5 px) |
| Font unreadable / unmatched | n/a | cell centre with rounding (still better than today), log `matched 0` |

## 6. Tests to define (test build only, `#ifdef TF_DEV_TESTS`)

### 6.1 `client/minimap_selftest.cpp` (`tf_minimap_selftest`): new `TestGlyphCentre`, `TestBadgeLiveFont`

`TestGlyphCentre` (pure, synthetic `qfont_t` buffers built in the test, both layouts):
- `ParseQFont`: a valid 1.1.0.0-layout buffer parses (texW = width * 16); an old-style buffer (size mismatch) gets
  texW 256; truncated header, truncated pixels, missing palette, numcolors not 256/768, a cell outside the texture
  -> false; NULL / size 0 -> false.
- `GlyphInk`: a glyph with ink in columns 1..5 and rows 3..12 of an 8 x 16 cell -> [1,6) x [3,13); a cell of only
  index 255 -> invalid; texels darker than `kInkMinBright` are not ink; texels of the neighbouring cell are not read.
- `CentreGlyph`: symmetric ink in an even cell -> ink centre == (cx, cy) exactly for integer and fractional cx/cy
  (0.0, 0.25, 0.5, 0.75); asymmetric ink (right padding, top padding) -> |inkCx - cx| <= 0.5 and |inkCy - cy| <= 0.5
  and `inkCx == drawX + inkMidX` (the circle-snap invariant); scale 1.5 and 2; rounding is to nearest (cx = 10.5 case
  differs from truncation); invalid ink -> cell centre, `fromInk == false`.
- `MatchesEngine`: equal widths/height at scale 1 and 2 -> true; one width differs -> false; row height differs -> false.
- A new, separate check next to the P14s `Layout` pin check: a pinned objective moved by 0.5 px still ends inside the
  ring, and its chevron offset from the drawn circle centre is exactly `radius + 4` horizontally and 0 vertically.

`TestBadgeLiveFont` (live, uses the font the running engine loaded):
- `g_InkCache.Matched()` is true with the stock install (a FAIL names `Source()`; this is the check that proves the
  client read the engine's font).
- Ink boxes of 'A' and 'B' are valid and lie inside their cells; their ink height is > 0 and <= `iCharHeight`.
- For 'A' and 'B' at sx/sy in { 100.0, 100.5, 100.25 } the placement's ink centre is within 0.5 px of (sx, sy).

No existing check is changed or removed.

### 6.2 Visual / runtime evidence (`evidence/`, crops git-committed small, full frames git-ignored in `.tools/p14t/raw/`)

All runs through `scripts\run.bat x64` (1600x900 default; `TF_WINDOW_SIZE=1280x720` and `1920x1080` for E4), map
`de_dust2_cz`, an agent-owned dist/worktree (never the user's `dist\x64`).

| ID | What | Criterion |
| --- | --- | --- |
| E1 | `tf_minimap_selftest` and `tf_hud_selftest` output, 0 failed, new checks listed; the `TFMINIMAP badge font` line | real-glyph centring, self-tests |
| E2 | test build, rotating + north-up, player on a different level from A and B (> 96 units, e.g. via `setpos`), before (tf-base-102) vs after side by side: letters centred, the chevron still beside A/B in the same place | centring, arrow kept |
| E3 | the same with the player level with the sites (no chevron, as today), and with a site pinned to the rim | centring, rest unchanged |
| E4 | 8x nearest-neighbour crops of A and B at 1600x900, 1280x720, 1920x1080, before vs after, with the measured offset (ink box of the yellow letter pixels vs the yellow ring's centre, from a small analysis script in `.tools/p14t/`) printed under each crop: after <= 0.5 px | centring at three resolutions |
| E5 | real build at 1600x900: the E2 view and an A/B crop; `tf_minimap_selftest` is an unknown command | centring, test-build-only checks |
| E6 | smoke logs: single-player and listen server `+maxplayers 4` with a second client, both builds, 0 `Host_Error` / `Sys_Error` | smoke runs |

Every comparison is checked side by side before it is listed (visual-evidence rule).

## 7. Existing tests that must change

None. All 59 `tf_minimap_selftest` checks and `tf_hud_selftest` stay as they are (the P14s pin-to-ring check is
extended by a new, separate check, not edited). If the developer finds one must change, the work stops and goes back
to the human.

## 8. Files to create / change

Fork (`game/primext`):

| File | Change |
| --- | --- |
| `client/hud_font_metrics.h` (new) | `hud_font` namespace: `QFontView`, `ParseQFont`, `InkBox`, `GlyphInk`, `MatchesEngine`, `GlyphPlacement`, `CentreGlyph`, `CInkCache g_InkCache` (both builds). |
| `client/hud_font_metrics.cpp` (new) | Implementation; reads `common/qfont.h` layout; the `TFMINIMAP badge font` log line. |
| `client/CMakeLists.txt` | Add `hud_font_metrics.cpp` to the client sources (next to `minimap_markers.cpp`). |
| `client/hud_minimap.cpp` | Objective branch uses `CentreGlyph`; circles and chevron at the drawn ink centre; `Badge` with `drawX/drawY`; the text pass draws at those; delete `DrawCenteredString`, `StringWidth`; `VidInit` calls `g_InkCache.Reset()`. Chevron logic otherwise untouched. |
| `client/minimap_selftest.cpp` | `TestGlyphCentre`, `TestBadgeLiveFont` (+ the new pin / chevron-offset check), all under the existing `#ifdef TF_DEV_TESTS`. |
| `TACTICAL_FORCE.md` | Radar section: badge letter centring rule (ink box of the real HUD-font glyph; circle and chevron snapped to it). |

hl:

| File | Change |
| --- | --- |
| `game/primext` | gitlink bump to the new `tf-base-N+1`. |
| `plans/2026-11-30_2026-12-04/p14t-radar-bombsite-markers/implementation-plan.md` (new, developer), `evidence/` | plan and evidence. |
| `plans/2026-11-30_2026-12-04/features.md` | F12.19 entry (product-owner). |

No FGD, weapon data, asset or engine change.

## 9. Decisions (human, 2026-12-02)

| # | Question | Decision |
| --- | --- | --- |
| Q1 | Remove the height arrow for bomb sites only, or for every marker? | **Neither: keep the arrow** for every marker type, bomb sites included ("So keep the arrow, just center the letter."). |
| Q2 | Another up/down cue for bomb sites? | Moot (the arrow stays); none added. |
| Q3 | Letter size and colour? | Unchanged (HUD font, current size, 255/200/50). |
| Q4 | Centring tolerance? | <= 0.5 px on each axis, measured on the visible letter pixels (the design reaches 0 px by snapping the circle). |
| Q5 | `info_tf_objective` badges? | Same centring as bomb sites. |

No open questions remain.

## 10. Done when

- `description.txt` and `features.md` (F12.19) confirmed by the product-owner.
- Clean x64 build of the real game and the test game; `tf_minimap_selftest` and `tf_hud_selftest` pass with the new
  checks and every existing one; the real build has no `tf_minimap_selftest`.
- Evidence E1 to E6 in `evidence/` with a README mapping each file to its criterion; fork PR merged and tagged, hl PR
  bumps the gitlink.
