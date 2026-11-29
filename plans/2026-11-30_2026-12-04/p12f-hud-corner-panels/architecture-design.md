# P12f — HUD corner panels (AC/HP bottom-left, AMMO bottom-right): architecture design

- **Task:** P12f (`plans/2026-11-30_2026-12-04/p12f-hud-corner-panels/`). `description.txt` belongs to the product-owner
  and is not edited here.
- **Feature ID:** F12.6 (follow-up to F12.1).
- **Depends on:** P12a (merged as `tf-base-25`, hl PR #36). No behavioural dependency on P12b to P12e. The fork branch is
  cut from the **latest `tf-base-N` tag when work starts**. P12e is in progress and is expected to be `tf-base-28`, so this
  task is expected to be **`tf-base-29`** (§9).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result";
  earlier "accept all recommendations"), relayed by the main session. There is no separate approval gate for this
  design. No questions were asked. Every ambiguity is resolved here and listed in §10.
- **Status:** **ready**. The only existing-test change is A9 (P12a's `TestHealth` and `TestAmmo` in `tf_hud_selftest`),
  which the human pre-approved (§7.1). The design changes no other existing test.
- **Author:** architect agent, 2026-11-29. No production code written. Sources read in `game/primext` at `tf-base-27`
  (read only): `client/hud_style.{h,cpp}`, `hud_style_draw.cpp`, `hud_style_selftest.cpp`, `health.cpp:79-231`,
  `ammo.cpp:40-160, 803-985`, `ammohistory.cpp:25-190`, `ammo_secondary.cpp`, `hud.h:550-640`, `hud.cpp:95-200`,
  `hud_redraw.cpp:100-290`, `saytext.cpp`, `hud_minimap.cpp:370-390`, `game_shared/weapons/tf_weapon_registry.{h,cpp}`,
  `tf_ammo.cpp`, `server/game.cpp:625-700`; the HL `valve/sprites/hud.txt` of the dev install; the M3's
  `content/tactical-force/sprites/weapon_m3.txt`; and the layout reference screenshot (layout only).

- **Extra human requirement (2026-11-29, relayed by the main session):** "remove | character from HP." The vertical
  divider bar that HL draws after the health number (`FillRGBA` in `CHudHealth::Draw`, kept by P12a) **must not be
  drawn** in the HP panel: nothing at all is drawn right of the HP number. A3 already lists the divider as replaced;
  this design makes it explicit (§4.3), tests it (`TestHealthPanel`, `TestNoDivider` in §7.2) and checks it in the
  smoke runs (E1, E4). The ammo panel separates clip and reserve with the " / " slash (§4.1). The old "|" bar of the
  ammo read-out is removed too. `description.txt` is not edited.

## 1. Goal

Replace the P12a health and ammo read-outs with two compact corner panels. The bottom-left panel is one gradient box
with the rows "AC 0" and "HP <health>". The bottom-right panel is one gradient box with "AMMO <clip> / <reserve>" and,
above it, the weapon's short name and its weapon-selection silhouette. The digits are smaller, and each row's label and
number are vertically centred on the row. Only the client DLL changes, plus one dev-only server command for the
low-health smoke run. No engine, network or content change.

## 2. Findings that shape the design

1. **The P12a digits are a fixed 20x24 px at every resolution.** At 640 px wide or more, `CHud::VidInit` uses the
   `640` entries of `hud.txt` (`number_0 640 640hud7 0 0 20 24`), so `m_iFontHeight` = 24 at 720, 1080 and 1440 lines.
   The HUD sprites do not scale with the resolution (only `hud_scale` scales the whole HUD space). A4's target is
   therefore 12 to 16.8 px at all three resolutions (50 % to 70 % of 24).
2. **Half-Life already ships smaller digits.** The `320` entries of the same `hud.txt` are
   `number_0..9 320 320hud2 <12*n> 0 12 16`: 12x16 px, which is **66.7 %** of 24, inside 50 % to 70 %. They are crisp
   pixel art drawn 1:1 with the same `SPR_Set`/`SPR_DrawAdditive` path as today, they follow `hud_scale`, and they need no
   new art. `CHud` keeps the whole list (`m_pSpriteList`, all resolutions) but only loads the `m_iRes` entries, and the
   list is `private`.
3. **Other ways to get small digits were rejected:**
   - *TriAPI-scaled 640 digits* (`SpriteTexture` on a quad, 24 → 14 px) give a non-integer scale, so the digits blur
     under linear filtering. They would also need a separate render path that ignores `SPR_AdjustSize`/`hud_scale`.
   - *The engine font* (`pfnDrawCharacter`, `DrawConsoleString`) has a size the client cannot set and a cap height that
     depends on the font file. Neither the 50 % to 70 % ratio nor the 1 px centring can be guaranteed or self-tested.
4. **No HUD art has letters, and no art has a "/".** The labels ("AC", "HP", "AMMO"), the weapon name and the slash
   need a text source whose glyph box is known exactly, so that "centred within 1 px" can be computed and tested. A
   small **5x7 bitmap font defined as a table in code** is drawn one horizontal pixel run at a time with
   `pfnFillRGBABlend` (the same call as P12a's box). Its cap height is exactly 7 px, half of a 14 to 16 px digit, as A4
   asks. It is a generic font written for this task, not copied from the reference (out of scope says "no fonts copied
   from the reference").
5. **The weapon name and silhouette (A5) are cheap. Decision: draw them.**
   - *Silhouette:* every TF weapon's `sprites/weapon_<x>.txt` has a `weapon` entry (for example the M3's
     `weapon 640 weapons/m3/select_m3 0 135 170 45`). `WeaponsResource::LoadWeaponSprites` already loads it into
     `WEAPON::hInactive`/`rcInactive` for the weapon list and pick-up history. Drawing it costs one `SPR_Set` and one
     `SPR_DrawAdditive`. All four weapons (USP, Colt Python, AWP and the new M3) have `select_*.spr` on the dev install
     (`dist/x64/tactical-force/sprites/weapons/*/`).
   - *Name:* the client has `WEAPON::szName` ("weapon_m3"), and `tf_weapon_registry::FindByClassname` maps it to the
     registry row. The registry has no display name, so one field (`hudName`) is added to its four rows (§4.6). The
     armoury table that P12e adds has its own name column. It is not reused, because it is keyed by armoury index and
     its meaning differs.
6. **Overlaps that the new panel causes (criterion 6):**
   - *Pick-up history:* item 0 is drawn at `ScreenHeight - (32 + 2*gap)` with `gap = gHR.iHistoryGap` (45 = the
     tallest weapon picture), right-aligned, so it covers y = H-122 to H-77. The ammo panel with the silhouette strip
     reaches about H-108 at 1080p. **The history base must move up** (§4.5).
   - *Secondary-ammo read-outs:* the row inside `CHudAmmo::Draw` (`iAmmo2Type > 0`, at `y - 1.25*fontH`) and
     `CHudAmmoSecondary` (`ScreenHeight - 4*fontH`) would both sit inside the new ammo panel. No TF weapon uses them
     today, but the criterion names them, so both are **re-anchored above the panel** (§4.5).
   - *Minimap and weapon selection:* both are top-left (minimap diameter 0.24H at a small margin; selection from y = 10,
     one weapon per slot since P11d, so below about 80 px). No conflict with panels in the bottom 15 % of the screen.
   - *Chat (saytext):* its last line ends at about H-60-line height. The health panel's top is at H-59, H-64 and H-73 for
     720, 1080 and 1440 lines. They do not overlap, but they come close at 1440 (R8).
7. **Red states today.** HP turns red at 25 or less (`CHudHealth::GetPainColor`, 250/0/0). At 15 or less the alpha is
   also forced to 255. **The P12a ammo read-out never turned red.** Only the weapon list and pick-up history use
   `RGB_REDISH`. Criterion 7 and the edge cases ask for red ammo numbers on an empty weapon, so this is added (R5).
8. **Visibility today (kept):** the health read-out is hidden for `HIDEHUD_HEALTH`, spectate-only, `m_iHealth <= 0` and
   `m_fPlayerDead` (P12a). The ammo read-out is hidden for `HIDEHUD_WEAPONS|HIDEHUD_ALL`, no `HUD_ACTIVE`, no
   `m_pWeapon`, or `iAmmoType <= 0`. Intermission draws only `HUD_INTERMISSION` elements, and `hud_draw 0` skips the
   HUD loop (`hud_redraw.cpp:110-125`).

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none. No user message, delta or event changes.
- **Environment variables:** none. **No new cvar and no player setting** (out of scope).
- **New dev-only server command** (compiled only with `TF_DEV_TESTS`, never in release builds), next to the P11d
  helpers in `server/game.cpp`:

| Command | Purpose | Read by | Validation |
|---|---|---|---|
| `tf_test_hurt <client#> <amount>` | deals `amount` `DMG_GENERIC` damage from the world to a client, so the low-health (red HP) screenshot can be taken (P12a's E4 could not be run) | server DLL, `Cmd_TestHurt_f` | fewer than 3 args → return; `TestClientArg` rejects non-clients; `amount` = `atoi`, clamped to 1..1000; logs `TFDEV hurt <client#> <amount> -> health <h>` at `at_console` |

## 4. Module design

### 4.1 Pure panel module: `client/hud_panels.{h,cpp}` (new, client DLL, no engine calls)

```cpp
#include "hud_style.h"	// Rect, Pad, CornerRadius
namespace hud_panels
{
using hud_style::Rect;

// ---- fixed values ----
constexpr int   kArmorPlaceholder = 0;	// A1: AC always shows 0 (not wired to armour)
constexpr float kMarginAt1080 = 16.0f;	// A2: panel distance from the screen edges at 1080 lines
constexpr float kRowPadAt1080 = 4.0f;	// space above and below the tallest item of a strip at 1080 lines
constexpr int   kMaxDisplay = 999;	// shown values are clamped to 0..999
constexpr int   kMinClipCells = 2;	// clip field is at least 2 digit cells (no width jump 10 -> 9)
constexpr int   kSmallDigitRes = 320;	// hud.txt resolution whose number_0..9 are the small digits (12x16)
constexpr int   kSmallDigitInkDy = 0;	// vertical ink correction of the small digits, px (see R3); 0 unless E4 measures otherwise
constexpr float kMinDigitRatio = 0.5f, kMaxDigitRatio = 0.7f;	// A4 / criterion 4
constexpr int   kLabelAlpha = 160;	// labels and weapon name: normal blend, soft white, about 63 %
constexpr int   kSilhouetteAlpha = 160;	// silhouette: additive, soft white scaled by this
constexpr bool  kDrawWeaponStrip = true;	// A5 decision (R6 is the one-line way back)
constexpr int   kHistoryLead = 32;	// the "32" of AMMO_PICKUP_PICK_HEIGHT (ammohistory.cpp)

// ---- 5x7 code font (labels, weapon name) ----
constexpr int kGlyphH = 7;
struct Glyph { unsigned char width; unsigned char rows[kGlyphH]; };	// rows[0] = top; bit (width-1) = leftmost column
const Glyph *FindGlyph( char c );	// 'A'-'Z' ('a'-'z' mapped to upper), '0'-'9', ' ', '-', '.'; anything else -> nullptr
bool IsCovered( const char *s );	// every char has a glyph; nullptr or "" -> false
int  TextWidth( const char *s, int scale );	// scale * ( sum of glyph widths + ( n - 1 ) ); uncovered chars count as ' '; nullptr/"" -> 0
struct Run { int x, w; };
int  RowRuns( unsigned mask, int width, Run *out, int maxRuns );	// left-to-right runs of set bits of one glyph row; returns count

// ---- the slash between clip and reserve (drawn at digit height) ----
constexpr int kSlashW = 4, kSlashH = 8;
extern const unsigned char kSlashRows[kSlashH];	// { 0x1, 0x1, 0x2, 0x2, 0x4, 0x4, 0x8, 0x8 }, bit 3 = leftmost

// ---- scale rules (all in HUD pixels, ScreenWidth x ScreenHeight) ----
int  Margin( int screenH );	// max( 2, round( 16 * screenH / 1080 ) ); screenH <= 0 -> 2
int  RowPad( int screenH );	// max( 2, round( 4 * screenH / 1080 ) );  screenH <= 0 -> 2
int  LabelScale( int digitH );	// max( 1, ( digitH + 7 ) / 14 ): 12/16 -> 1, 24 -> 2
int  SlashScale( int digitH );	// max( 1, digitH / kSlashH ): 16 -> 2
int  DisplayValue( int v );	// clamp( v, 0, kMaxDisplay )
int  Digits( int v );		// digit count of DisplayValue( v ): 1..3
bool DigitRatioOk( int smallH, int bigH );	// bigH > 0 && kMin <= smallH / bigH <= kMax
bool AmmoIsEmpty( bool hasClip, int clip, int reserve );	// ( !hasClip || clip <= 0 ) && reserve <= 0
int  DigitX( const Rect &field, int digitW, int value, int index, bool rightAlign );
	// x of the index-th printed digit (0 = most significant) of DisplayValue( value ) inside field
	// rightAlign: field.x + field.w - ( Digits( value ) - index ) * digitW;  left: field.x + index * digitW

// ---- layout ----
struct Metrics { int screenW, screenH, digitW, digitH; };	// digitW/H = the small digits actually loaded
struct RowLayout { Rect strip, label, field1, slash, field2; };	// an empty Rect (w or h <= 0) = not drawn
struct HealthLayout { Rect box; RowLayout ac, hp; };
HealthLayout LayoutHealth( const Metrics &m );

struct AmmoInput
{
	int clip, reserve, maxReserve;	// maxReserve = WEAPON::iMax1 (carry limit of the ammo type)
	bool hasClip;			// WEAPON::iClip >= 0
	int nameW;			// TextWidth( hudName, LabelScale ) or 0 = no name
	int silW, silH;			// silhouette sprite rect size or 0/0 = none
};
struct AmmoLayout { Rect box, nameStrip, name, silStrip, silhouette; RowLayout ammo; int clipCells, reserveCells; };
AmmoLayout LayoutAmmo( const Metrics &m, const AmmoInput &in );

// ---- neighbours (criterion 6) ----
int ReservedAmmoTop( const Metrics &m, int maxSilH );	// top of the tallest possible ammo panel (name + silhouette maxSilH + row)
int PickupHistoryBase( int screenH, int reservedTop, int pad, int gap );	// min( screenH, reservedTop - pad + kHistoryLead + gap )
int SecondaryRowY( int reservedTop, int pad, int fontH );	// reservedTop - pad - fontH
int AmmoSecondaryIconY( int reservedTop, int pad, int fontH );	// SecondaryRowY(...) - fontH - fontH / 4
}
```

**Font table (exact; 5 columns, value bit 4 = leftmost column; rows top to bottom).** The developer types it as given.
All letters and digits have ink in row 0 and row 6, so the ink box equals the 7 px glyph box and "centre" is exact.

| Glyph | rows (hex) | Glyph | rows (hex) | Glyph | rows (hex) |
|---|---|---|---|---|---|
| A | 0E 11 11 1F 11 11 11 | M | 11 1B 15 15 11 11 11 | Y | 11 11 0A 04 04 04 04 |
| B | 1E 11 11 1E 11 11 1E | N | 11 11 19 15 13 11 11 | Z | 1F 01 02 04 08 10 1F |
| C | 0E 11 10 10 10 11 0E | O | 0E 11 11 11 11 11 0E | 0 | 0E 11 13 15 19 11 0E |
| D | 1E 11 11 11 11 11 1E | P | 1E 11 11 1E 10 10 10 | 1 | 04 0C 04 04 04 04 0E |
| E | 1F 10 10 1E 10 10 1F | Q | 0E 11 11 11 15 12 0D | 2 | 0E 11 01 02 04 08 1F |
| F | 1F 10 10 1E 10 10 10 | R | 1E 11 11 1E 14 12 11 | 3 | 1F 02 04 02 01 11 0E |
| G | 0E 11 10 17 11 11 0F | S | 0F 10 10 0E 01 01 1E | 4 | 02 06 0A 12 1F 02 02 |
| H | 11 11 11 1F 11 11 11 | T | 1F 04 04 04 04 04 04 | 5 | 1F 10 1E 01 01 11 0E |
| I | 0E 04 04 04 04 04 0E | U | 11 11 11 11 11 11 0E | 6 | 06 08 10 1E 11 11 0E |
| J | 07 02 02 02 02 12 0C | V | 11 11 11 11 11 0A 04 | 7 | 1F 01 02 04 08 08 08 |
| K | 11 12 14 18 14 12 11 | W | 11 11 11 15 15 15 0A | 8 | 0E 11 11 0E 11 11 0E |
| L | 10 10 10 10 10 10 1F | X | 11 11 0A 04 0A 11 11 | 9 | 0E 11 11 0F 01 02 0C |

Width 5 for all of the above, plus `' '` (width 3, all 0), `'-'` (width 5: 00 00 00 1F 00 00 00) and `'.'` (width 5:
00 00 00 00 00 0C 0C).

**Layout rules** (with `P = hud_style::Pad( screenH )`, `M = Margin`, `RP = RowPad`, `k = LabelScale( digitH )`,
`Lh = 7k`, `ks = SlashScale( digitH )`, `Sw = 4ks`, `Sh = 8ks`, `sp = max( 1, digitW / 3 )`):

- **Every strip:** `strip.h` = height of its tallest item + `2 * RP`. Each item is placed at
  `y = strip.y + ( strip.h - itemH ) / 2` (integer division, so its centre is at most 0.5 px from the strip centre).
  For digits, `itemH = digitH` and `y` adds `kSmallDigitInkDy`.
- **Health panel** (`LayoutHealth`):
  - `labelW = max( TextWidth( "AC", k ), TextWidth( "HP", k ) )`, `numW = 3 * digitW`, `rowH = max( digitH, Lh ) + 2 * RP`.
  - `box = { M, screenH - M - 2*rowH, P + labelW + P + numW + P, 2*rowH }`.
  - Strip `ac` = top half and strip `hp` = bottom half, each the full box width.
  - In each row, `label = { box.x + P, centred, TextWidth( text, k ), Lh }` and
    `field1 = { box.x + box.w - P - numW, centred, numW, digitH }`. The number is right-aligned in `field1` (as HL's
    `DHN_3DIGITS`). `slash` and `field2` are empty.
- **Ammo panel** (`LayoutAmmo`):
  - `clipCells = max( kMinClipCells, Digits( clip ))` when `hasClip`, else 0.
  - `reserveCells = max( Digits( reserve ), Digits( maxReserve ))`, so the width is stable per weapon. The USP's carry of
    100 gives 3 cells, and the Colt, AWP and M3 give 2.
  - `group` = `clipCells*digitW + sp + Sw + sp + reserveCells*digitW` with a clip, or `reserveCells*digitW` without one (A8).
  - `rowW = P + TextWidth( "AMMO", k ) + P + group + P`.
  - With `kDrawWeaponStrip`: `nameStrip.h = Lh + 2*RP` when `nameW > 0`, otherwise 0. `silStrip.h = silH + 2*RP` when
    `silW > 0 && silH > 0`, otherwise 0.
  - `box.w = max( rowW, nameW ? P + nameW + P : 0, silW ? P + silW + P : 0 )` and
    `box.h = nameStrip.h + silStrip.h + rowH`, with `rowH = max( digitH, Lh ) + 2*RP`.
  - `box.x = screenW - M - box.w`, `box.y = screenH - M - box.h`.
  - Strips from top to bottom: `nameStrip`, `silStrip`, `ammo.strip`, each the full box width.
  - `name` and `silhouette` are **right-aligned** at `box.x + box.w - P` and vertically centred in their strips, as in
    the reference (name over the right end of the gun).
  - In the AMMO row:
    - `label = { box.x + P, ... }`; the number group is right-aligned: `gx = box.x + box.w - P - group`.
    - `field1` (clip) = `{ gx, ., clipCells*digitW, digitH }` with the clip right-aligned in it.
    - `slash = { gx + clipCells*digitW + sp, ., Sw, Sh }`.
    - `field2` (reserve) = `{ slash.x + Sw + sp, ., reserveCells*digitW, digitH }` with the reserve **left-aligned** in it.
    - Without a clip, `field1` and `slash` are empty and `field2 = { gx, ., reserveCells*digitW, digitH }`.
- **Neighbours:**
  - `ReservedAmmoTop = screenH - M - ( Lh + 2RP ) - ( maxSilH + 2RP ) - rowH`, or without the `maxSilH` strip when
    `maxSilH <= 0` or `!kDrawWeaponStrip`.
  - `PickupHistoryBase` places the bottom of history item 0 (`base - 32 - gap`) exactly at `reservedTop - pad`.

Worked values with synthetic metrics (`digitW 12`, `digitH 16`, the real 320 digits). They are the exact expected
values of the self-test:

| Screen | M | P | RP | Health box | M3 ammo box (name "M3", sil 170x45, 8/40, max 40) | Same without the weapon strip | ReservedAmmoTop (gap 45) | History base |
|---|---|---|---|---|---|---|---|---|
| 1280x720 | 11 | 4 | 3 | {11, 665, 59, 44} | {1091, 623, 178, 86} | {1170, 687, 99, 22} | 623 | 696 |
| 1920x1080 | 16 | 6 | 4 | {16, 1016, 65, 48} | {1722, 972, 182, 92} | {1799, 1040, 105, 24} | 972 | 1043 |
| 2560x1440 | 21 | 8 | 5 | {21, 1367, 71, 52} | {2353, 1321, 186, 98} | {2428, 1393, 111, 26} | 1321 | 1390 |

(The developer recomputes these from the rules while writing the test. If a value here is off by arithmetic, the
**rules** win and the row is corrected in the evidence README. Other values: 1080 clip-less, reserve 40 of max 40, no
strip → `{1839, 1040, 65, 24}`. USP 13/60 of max 100 → `clipCells 2`, `reserveCells 3`, `rowW 117`.)

### 4.2 Drawing: `client/hud_panels_draw.cpp` (new, client DLL)

```cpp
void HUD_PanelsVidInit( void );			// load the small digits; called from CHud::VidInit after m_HUD_number_0 is set
hud_panels::Metrics HUD_PanelMetrics( void );	// { ScreenWidth, ScreenHeight, small digit w, h }
bool HUD_SmallDigitsLoaded( void );		// the 320 set was found (false = fallback to the m_iRes digits)
void HUD_DrawPanelBox( const hud_style::Rect &box, const char *name );	// P12a's row loop, for a given box rect
int  HUD_DrawSmallNumber( const hud_style::Rect &field, int value, bool rightAlign, int r, int g, int b );
void HUD_DrawGlyphText( int x, int y, const char *s, int scale, int r, int g, int b, int a );	// normal blend
void HUD_DrawSlash( const hud_style::Rect &slash, int scale, int r, int g, int b, int a );	// additive, like the digits
void HUD_DrawHealthPanel( int health, int hpR, int hpG, int hpB );	// hp colour already ScaleColors'd by CHudHealth
void HUD_DrawAmmoPanel( const WEAPON *pw, int reserve, int r, int g, int b, int a );
```

- **Small digits (`HUD_PanelsVidInit`):** for `n` = 0..9, use `gHUD.FindListSprite( "number_<n>", kSmallDigitRes )` (new
  accessor, §4.4) and `SPR_Load( "sprites/<szSprite>.spr" )`. Keep the handles and rects in a file-static array. This
  runs on every `VidInit`, because `SPR_Load` returns the cached handle after a level change. If any of the ten is
  missing, fall back to `gHUD.GetSprite( m_HUD_number_0 + n )` and its rects, and log once at `at_console`:
  `TFHUD small digits: res 320 number_<n> missing, using res <m_iRes>`. On success, log once at `developer 2`:
  `TFHUD small digits <w>x<h> (P12a digits <w>x<h>)`.
- **`HUD_DrawPanelBox`:** the body of P12a's `HUD_DrawBackingBox`, minus `BoxAround`: the rows, the gradient, the
  rounded corners with an edge alpha, and the `TFHUD box <name> x= y= w= h= radius= screen=` log on change, with the
  same format. **`HUD_DrawBackingBox` is removed** because it has no caller left. `BoxAround` and `Union` stay in
  `hud_style` with their tests (§7.1).
- **`HUD_DrawSmallNumber`:** for each digit of `DisplayValue( value )`: `SPR_Set( h[d], r, g, b )` and
  `SPR_DrawAdditive( 0, DigitX(...), field.y, &rc[d] )`. A value of 0 draws a single "0".
- **`HUD_DrawGlyphText`:** for each char, each glyph row and each `RowRuns` run, call `gEngfuncs.pfnFillRGBABlend(
  x + run.x*scale, y + row*scale, run.w*scale, scale, r, g, b, a )`. The x position then advances by
  `( width + 1 ) * scale`. Uncovered chars are drawn as a space. Cost: under 60 fills for "AMMO" and under 150 for the
  longest name.
- **`HUD_DrawSlash`:** the same loop over `kSlashRows` with `FillRGBA` (**additive**, like HL's old "|" bar), so the
  slash matches the additive digits and takes the same colour, including red.
- **`HUD_DrawHealthPanel`:** `L = LayoutHealth( HUD_PanelMetrics() )`, then:
  1. `HUD_DrawPanelBox( L.box, "health" )`.
  2. Labels "AC" and "HP": soft white `gHUD.m_color` at `kLabelAlpha`.
  3. AC number `kArmorPlaceholder` right-aligned: `gHUD.m_color` scaled by `MIN_ALPHA`, never red.
  4. HP number `DisplayValue( health )` in the given colour.
- **`HUD_DrawAmmoPanel`:**
  1. Look up `e = tf_weapon_registry::FindByClassname( pw->szName )`. The name is `e && IsCovered( e->hudName ) ?
     e->hudName : none`.
  2. The silhouette is `pw->hInactive` with `rcInactive`, unless the handle is 0 or `gHUD.m_hHudError`; then there is
     none.
  3. Build the `AmmoInput` (`clip = pw->iClip`, `reserve` as passed, `maxReserve = pw->iMax1`, `hasClip = pw->iClip >= 0`).
  4. Draw the box, then the name (`kLabelAlpha`, blend), the silhouette (`SPR_Set( hInactive, m_color scaled by
     kSilhouetteAlpha )` + `SPR_DrawAdditive`), the "AMMO" label, the clip, the slash and the reserve.
  5. **Number colour:** if `AmmoIsEmpty`, red 250/0/0 at alpha 255. Otherwise the passed `r, g, b` (soft white scaled by
     `CHudAmmo`'s fade alpha `a`, as today).
  6. Log at `developer 2` when the weapon or the strip changes:
     `TFHUD ammo panel <classname> name=<hudName|-> silhouette=<w>x<h|none>`. This line is the A5 evidence.

### 4.3 Changes in the read-outs

- **`CHudHealth::Draw` (`health.cpp`):** keep every guard, the fade and the `GetPainColor`/`ScaleColors`. Inside the
  existing `if( m_iHealth > 0 && !gHUD.m_fPlayerDead )` block, the old box, the cross, the `DrawHudNumber` call and the
  divider bar are replaced by `HUD_DrawHealthPanel( m_iHealth, r, g, b )`. `DrawDamage` and `DrawPain` are unchanged.
  `m_HUD_cross` stays loaded but is no longer drawn (A3).
  - **No divider next to HP (human, 2026-11-29: "remove | character from HP").** The `iWidth = HealthWidth / 10` /
    `FillRGBA( x, y, iWidth, iHeight, ... )` lines are **deleted**, not moved into the panel. After this change
    `health.cpp` contains no `FillRGBA` call. `HUD_DrawHealthPanel` draws exactly these items and nothing else:
    the box, the "AC" and "HP" labels, and the two numbers. In both rows `slash` and `field2` are empty, and the number
    field ends at the box's right pad.
- **The old "|" ammo bar is also removed:** the `iBarWidth` / `FillRGBA` bar between clip and reserve in `CHudAmmo::Draw`
  goes with the replaced block. The ammo panel's only separator is the " / " slash (§4.1, `HUD_DrawSlash`).
- **`CHudAmmo::Draw` (`ammo.cpp`):** keep every guard, the fade and the colour. The `if( m_pWeapon->iAmmoType > 0 )`
  block (box, clip, bar, reserve, ammo icon) becomes
  `HUD_DrawAmmoPanel( pw, gWR.CountAmmo( pw->iAmmoType ), r, g, b, a )`. The ammo-type icon is not drawn here any more
  (A3); the pick-up history still uses it. In the `iAmmo2Type > 0` branch,
  `y = hud_panels::SecondaryRowY( ReservedAmmoTop( HUD_PanelMetrics(), gHR.iHistoryGap ), Pad, fontH )` replaces
  `y -= fontH + fontH/4`. The x position and drawing stay unchanged.
- **Visibility:** no new rule. The panels are drawn exactly where the read-outs used to be, so A7 holds by
  construction: dead, spectate-only, intermission, `hud_draw 0` and `HIDEHUD_*` hide both panels, and no weapon or no
  ammo type hides the ammo panel. The AC row is part of the health panel, so it shows and hides with HP.

### 4.4 `CHud` accessor (`hud.h`, `hud.cpp`)

```cpp
const client_sprite_t *FindListSprite( const char *name, int res ) const;	// public; nullptr if absent or no list
```

This is a linear search of `m_pSpriteList` over `m_iSpriteCountAllRes`. `CHud::VidInit` calls `HUD_PanelsVidInit()`
right after `m_iFontHeight` is set.

### 4.5 Neighbours moved clear of the ammo panel

- **`ammohistory.cpp`:** add a helper
  `static int HistoryBase( void )` = `hud_panels::PickupHistoryBase( ScreenHeight, ReservedAmmoTop( HUD_PanelMetrics(),
  gHR.iHistoryGap ), hud_style::Pad( ScreenHeight ), gHR.iHistoryGap )`. It replaces `ScreenHeight` in the three `ypos`
  formulas (lines 130, 162, 181). `AMMO_PICKUP_HEIGHT_MAX` becomes `( HistoryBase() - 100 )`. X positions are
  unchanged. Effect: the history starts about 40 px higher, and always clear of the tallest possible ammo panel.
- **`ammo_secondary.cpp`:** `y = AmmoSecondaryIconY( ReservedAmmoTop(...), Pad, fontH )` replaces
  `ScreenHeight - 4*fontH`.

### 4.6 Weapon registry short name (`game_shared/weapons/tf_weapon_registry.{h,cpp}`)

`WeaponEntry` gets a fourth field `const char *hudName;` ("the short name on the HUD ammo panel, P12f; A-Z 0-9 space
only"). The rows become `"USP"`, `"COLT PYTHON"`, `"AWP"` and `"M3"`. If P12e (or any later task) adds registry rows
before this task branches, each one needs a `hudName`; the self-test in §7.2 enforces it. No other registry code
changes. Existing callers (`give`, `TF_GiveWeapon`, `tf_weapons_selftest`) only read the first three fields.

## 5. Contract summary

- `hud_panels` (§4.1), the draw functions (§4.2), `CHud::FindListSprite` (§4.4), `WeaponEntry::hudName` (§4.6), and
  `tf_test_hurt` (§3, dev only).
- **Invariants:**
  - The health panel's left and bottom edges are at `Margin`. The ammo panel's right and bottom edges are at `Margin`.
  - Each panel is exactly one box, drawn before its contents with normal blending.
  - The label and number centres are within 1 px of their strip centre.
  - The digits are the `320` HL digits whenever `hud.txt` has them.
  - AC is always `kArmorPlaceholder` (0).
  - No divider bar ("|") is drawn next to HP. The only separator in the HUD panels is the ammo row's " / ".
  - Shown numbers are clamped to 0..999.
  - The ammo numbers are red only when the weapon is fully empty; HP is red at 25 or less (as P12a).
  - The pick-up history and the secondary-ammo rows stay above `ReservedAmmoTop`.

## 6. Files to create / change

Fork (`tf/p12f-hud-corner-panels` from the latest `tf-base-N`, expected `tf-base-28`):

| Path | Change |
|---|---|
| `client/hud_panels.{h,cpp}` | new: §4.1 (font table, scale rules, layouts) |
| `client/hud_panels_draw.cpp` | new: §4.2 |
| `client/hud_style.h`, `client/hud_style.cpp` | remove `HealthContent`, `AmmoContent`, `HUD_DrawBackingBox`; declare `HUD_DrawPanelBox` (or declare it in `hud_panels.h`) |
| `client/hud_style_draw.cpp` | `HUD_DrawBackingBox` → `HUD_DrawPanelBox( box, name )` (same row loop and log) |
| `client/hud_style_selftest.cpp` | A9: `TestHealth` and `TestAmmo` replaced by the panel tests of §7.2 (they may live in a new `client/hud_panels_selftest.cpp` called from `HudSelfTest_f`) |
| `client/CMakeLists.txt` | add `hud_panels.cpp`, `hud_panels_draw.cpp` (and `hud_panels_selftest.cpp` if split) to `CLDLL_SOURCES` |
| `client/hud.h`, `client/hud.cpp` | `FindListSprite`; call `HUD_PanelsVidInit()` in `VidInit` |
| `client/health.cpp` | §4.3 |
| `client/ammo.cpp` | §4.3 |
| `client/ammohistory.cpp`, `client/ammo_secondary.cpp` | §4.5 |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | §4.6 |
| `server/game.cpp` | `tf_test_hurt` (§3), `TF_DEV_TESTS` only |
| `TACTICAL_FORCE.md` | new section "HUD corner panels (P12f)": the layout and sizes, the small digits (HL's 320 set), the code font, the weapon strip, AC = 0, the red rules, the history and secondary moves, `tf_test_hurt`, the log lines. In the P12a section, the "Backing boxes" bullet now says the box is drawn around the P12f panels (`HealthContent`/`AmmoContent` are gone) |

`hl` (`features/p12f-hud-corner-panels`): the gitlink bump to the P12f tag, and in this folder the developer's
`implementation-plan.md` and `evidence/`. Also a one-row addition to `../architecture.md` (done by this design). No
script, content or README change (no new asset).

## 7. Tests to define

### 7.1 Existing tests that must change

| Test | File | Change | Approval |
|---|---|---|---|
| `TestHealth` (2 checks: `HealthContent` exact rect and containment) | `client/hud_style_selftest.cpp` | removed with `HealthContent`; replaced by `TestHealthPanel` | **A9, pre-approved by the human** |
| `TestAmmo` (4 checks: `AmmoContent` boxes, clip rect, clip-less rect, secondary-row clearance) | same | removed with `AmmoContent`; replaced by `TestAmmoPanel` and `TestNeighbours` | **A9, pre-approved** |

The other 28 P12a checks (`TestDefaults`, `TestReset`, `TestPad`, `TestRadius`, `TestUnion`, `TestBoxAround`,
`TestRow`, `TestGrey`) stay **unchanged**. That is why `BoxAround` and `Union` are kept. No other self-test reads the
changed code. Adding `hudName` changes no `tf_weapons_selftest` check: they read `code`, `classname` and `weaponId`
only. **If any other existing check fails or needs editing, the work stops and goes back to the human through the
product-owner** (description).

### 7.2 New checks in `tf_hud_selftest` (same Check/PASS/FAIL/summary pattern)

| Function | Cases |
|---|---|
| `TestPanelScale` | `Margin` 720/1080/1440 → 11/16/21, 0/−5 → 2; `RowPad` → 3/4/5, 0 → 2; `LabelScale` 12/16/24/0 → 1/1/2/1; `SlashScale` 16 → 2, 8 → 1, 0 → 1; `DisplayValue` −5/0/999/1000 → 0/0/999/999; `Digits` 0/9/10/99/100/999/5000 → 1/1/2/2/3/3/3 |
| `TestDigitRatio` | `DigitRatioOk( 16, 24 )` true (66.7 %); `( 12, 24 )` true; `( 24, 24 )` false; `( 11, 24 )` false; `( 17, 24 )` false; `( 16, 0 )` false. **Live:** `HUD_SmallDigitsLoaded()` and `DigitRatioOk( HUD_PanelMetrics().digitH, gHUD.m_iFontHeight )` (criterion 4 on the real sprites); live label cap height `7 * LabelScale` < small digit height |
| `TestFont` | rows of A, C, H, M, O, P exactly as in the §4.1 table; `kSlashRows` exact; every A–Z and 0–9 glyph has width 5, no bit at or above `1 << width`, and ink in row 0 and row 6; `FindGlyph( 'a' ) == FindGlyph( 'A' )`; `FindGlyph( '#' ) == nullptr`; `IsCovered( "AMMO" )` true, `( "a#" )` false, `( "" )`/nullptr false; `TextWidth( "AC", 1 ) == 11`, `( "AMMO", 1 ) == 23`, `( "AC", 2 ) == 22`, `( "COLT PYTHON", 1 ) == 63`, `( "", 1 ) == 0`; `RowRuns( 0x11, 5 )` → {0,1},{4,1}; `( 0x1F, 5 )` → {0,5}; `( 0, 5 )` → 0 runs; `( 0x0A, 5 )` → {1,1},{3,1} |
| `TestHealthPanel` | synthetic `{ W, H, 12, 16 }` at 1280x720, 1920x1080, 2560x1440: exact box (§4.1 table); `box.x == Margin` and `box.y + box.h == H - Margin` (criterion 1); the two strips are equal, adjacent and cover the box; for both rows `abs( 2*label.y + label.h - ( 2*strip.y + strip.h )) <= 2` and the same for `field1` (centres within 1 px, criterion 5, computed in half-pixels to stay integral); label and field inside their strip; `label.x + label.w < field1.x`; for HP 1, 2 and 3 digits (5, 42, 100) and 999, every `DigitX` cell lies inside `field1`; AC row uses `kArmorPlaceholder == 0`; box inside the screen. Also at 640x480 and 800x600: w, h > 0 and inside the screen (edge case "very small resolutions") |
| `TestNoDivider` (human requirement "remove \| from HP") | at the three resolutions and for HP 5, 42, 100 and 999: in both health rows `slash` and `field2` are empty (w = 0 or h = 0); `field1.x + field1.w == box.x + box.w - Pad` (the number is the right-most item: there is no room for a bar after it); no non-empty rect of the row starts right of `field1.x + field1.w`. In the ammo row with a clip, `slash.w == 4 * SlashScale( digitH )` and `slash.h == digitH`: a slash glyph, not a 1/10-digit-wide bar. `kSlashRows[0] != kSlashRows[kSlashH - 1]` (a diagonal, not a vertical "\|") |
| `TestAmmoPanel` | at the three resolutions, for `hasClip` true/false × strip on/off (name "M3" width 11 and sil 170x45, or 0) × clip {0, 8, 13, 100, 999} × reserve {0, 5, 40, 999} × maxReserve {40, 100}: `box.x + box.w == W - Margin`, `box.y + box.h == H - Margin` (criterion 2); every non-empty rect (label, field1, slash, field2, name, silhouette) inside the box and inside its strip; centre rule (≤ 1 px) for label, field1, slash and field2; `field1` right ≤ `slash.x`, slash right ≤ `field2.x`, label right < first number rect; name and silhouette bottoms ≤ `ammo.strip.y` (above the row, no overlap with the numbers); every digit cell of clip and reserve (1 to 3 digits) inside its field. **Exact rects** of §4.1's table (M3 with and without the strip, 1080 clip-less). **Width stability:** clip 13 → 9 and reserve 60 → 59 with max 100 give the same `box.w`. **A8:** `hasClip` false → `field1` and `slash` empty, `clipCells == 0`, `field2` holds the reserve. `AmmoIsEmpty`: (true,0,0) true, (true,0,5) false, (true,3,0) false (edge case "N / 0" stays white), (false,−1,0) true, (false,−1,7) false |
| `TestNeighbours` | at the three resolutions: health box and ammo box (strip on, 3-digit values) do not intersect; both box tops > H / 2 (clear of the top-left minimap at about 0.3H and the weapon selection); for gap 45 and gap 24: `PickupHistoryBase - kHistoryLead - gap <= ReservedAmmoTop - Pad` (history item 0 above the panel), `base <= H`, and the top of the last slot allowed by `AMMO_PICKUP_HEIGHT_MAX` is ≥ 0; `SecondaryRowY + fontH <= ReservedAmmoTop` and `AmmoSecondaryIconY + fontH <= SecondaryRowY` (fontH 24); every real ammo panel (any input of `TestAmmoPanel` with sil height ≤ 45) has `box.y >= ReservedAmmoTop( m, 45 )` |
| `TestWeaponNames` | for every `tf_weapon_registry::At( i )`: `hudName` non-null, `IsCovered`, length ≤ 12, `TextWidth( hudName, 1 ) <= 170`; `FindByClassname( "weapon_hkusp" / "weapon_coltpython" / "weapon_awp" / "weapon_m3" )->hudName` == "USP" / "COLT PYTHON" / "AWP" / "M3" |

The existing suites `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_crosshair_selftest`, `tf_scope_selftest`,
`tf_minimap_selftest` and any suite P12e adds must still pass unchanged.

### 7.3 Smoke runs and evidence

Same set-up as P12a: a dev build (`-DTF_DEV_TESTS`) for the self-tests and most runs, plus one run of the normal
release build. Logs go to `evidence/`. Full screenshots go to the git-ignored `.tools/p12f/`. Committed PNGs are crops,
under 150 KB each, made the same way as P12a's. For "both panels" shots, crop the bottom 20 % of the screen, keep the
left and right 25 %, and place them side by side in one PNG. Map `fy_dust_c11` (or `de_crossfire` as in P12a);
`developer 2`.

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build (`scripts\build-game.bat`) and the dev build; `tf_hud_selftest`, then every other `tf_*_selftest` | clean builds; all PASS (including `TestNoDivider`); summary lines in `E1-selftests.txt`. Source check recorded in the same file: `git grep -n "FillRGBA" client/health.cpp` prints nothing, so there is no divider bar in the HP read-out |
| E2 | SP, 1920x1080, spawn with the USP; `sv_cheats 1`; `give m3`; then `give awp`, `give coltpython` | both panels; the M3 shows "8 / 40", its name "M3" and silhouette above the row; switching weapons resizes the ammo panel at once and it stays on the right margin; `TFHUD ammo panel weapon_m3 name=M3 silhouette=170x45` logged (A5 evidence: "weapon strip drawn") |
| E3 | 1280x720, 1920x1080, 2560x1440 (windowed is fine) with the M3 held | screenshots `E3-720-panels.png`, `E3-1080-panels.png`, `E3-1440-panels.png`; the `TFHUD box health/ammo` lines show `x = Margin` (health), `x + w = W - Margin` (ammo) and `y + h = H - Margin` for both (criteria 1 and 2) |
| E4 | alignment and size check on the full 1080 screenshot (not by eye only) | for the AC and HP rows and the AMMO row, measure the top and bottom ink rows of the label and of the digits and compare their centres with the strip centre from the log. Each is within 1 px. The digit height is 16 px against P12a's 24 px (criterion 4). If the digit ink is off by more than 1 px, set `kSmallDigitInkDy`, rebuild, re-run E1 and E4, and record the value (R3). **No divider:** between the last HP digit and the box's right edge there are only box pixels; there is no lit vertical bar (also visible in `E3-*` and `E6`). The ammo row shows "/", not "\|". Numbers in the evidence README |
| E5 | 3-digit reserve: `tf_test_ammo 1 45acp 40` with the USP (reserve 60 → 100) | "13 / 100" (or 12) inside the box at 1080; the panel width is unchanged (`reserveCells` was already 3) |
| E6 | low health: `tf_test_hurt 1 80` (SP) | HP 20 in red with the AC row still "0" in soft white; screenshot `E6-1080-low-health.png` (criteria 7 and 11) |
| E7 | empty weapon: fire the Colt until clip and reserve are 0 | the clip, slash and reserve are red; with the reserve at 0 but the clip loaded (after a reload), "N / 0" is soft white |
| E8 | no weapon: G until no weapon is held | no ammo panel and no empty box; screenshot `E8-1080-no-weapon.png` (criteria 8 and 11) |
| E9 | hidden cases: `kill` (dead), `hud_draw 0`, spectator and intermission if available (as P12a's E7) | no panel at all; record what could not be run |
| E10 | AC is fixed: damage (`tf_test_hurt`), a pick-up, death and respawn, `changelevel` to the same map | AC reads 0 throughout (criterion 3) |
| E11 | pick-up history: drop the M3 and walk over it, take an ammo box | the history pictures sit fully above the ammo panel, with no overlap |
| E12 | MP: `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`, second client B connects; B `give m3`; host `tf_test_hurt 2 80` | both panels on host and B; B's HP is red; no `Host_Error`/`Sys_Error` in `log-mp-host.txt` or `log-mp-clientB.txt` (criterion 10) |
| E13 | release build (no `TF_DEV_TESTS`) SP run at 1080 | both panels, no error; `tf_test_hurt` and `tf_hud_selftest` do not exist |
| E14 (optional) | `hud_scale 2` at 1920x1080 (latched, restart) | the panels keep their corners and contain their contents; record if not run |

## 8. Done when

- The fork PR merges and is tagged (§9), and the `hl` PR bumps the gitlink.
- The x64 builds are clean.
- `tf_hud_selftest` (with the §7.2 checks) and every other self-test pass.
- E2 to E13 are recorded in `evidence/` with the four required screenshots (three resolutions, no weapon, low health)
  and no `Host_Error`.
- The A5 path taken is recorded in the evidence README.
- `TACTICAL_FORCE.md` is updated.
- Nothing third-party is committed.

## 9. Fork tag order

- Branch `tf/p12f-hud-corner-panels` from the **latest `tf-base-N` at the start of work**. P12e (`armoury_entity`) is
  in progress and is expected to be `tf-base-28`. P12f is then **`tf-base-29`**.
- If P12e is still unmerged when P12f starts, wait for it. Do not branch from `tf-base-27`. Both tasks touch
  `server/game.cpp` (`tf_test_hurt` next to P12e's dev command) and `TACTICAL_FORCE.md`, so starting after P12e avoids
  a rebase.
- `hl`: branch `features/p12f-hud-corner-panels` from `main` after P12e's `hl` PR is merged. Bump the gitlink to
  `tf-base-29`.

## 10. Risks and resolved ambiguities

- **R1: the digit size is 66.7 %, not "about 60 %".** HL's 320-set digits (12x16) fall inside the allowed 50 % to 70 %
  and need no new art or scaling. A 14 px digit would need TriAPI scaling and would blur (§2.3). If the human wants
  them smaller still, that means new digit art (out of scope).
- **R2: the digits do not grow with the resolution.** This is the same as P12a: HL HUD sprites are a fixed pixel size,
  while the margins, pads and corner radius scale. At 1440 lines the 16 px digits look small. `hud_scale` is the
  engine's remedy (E14).
- **R3: the ink of the 320 digit art may not be centred in its 16 px cell.** The geometry centres the cell. E4 measures
  the ink, and `kSmallDigitInkDy` corrects it (one constant; the self-test uses the same rule). The code font has ink
  in row 0 and row 6, so the labels are exact.
- **R4: thin labels.** At 1 px strokes and 7 px caps, the labels are small, as in the reference. `LabelScale` would
  double them only if the digits were 24 px or more. `kLabelAlpha` may be tuned from 128 to 220 after the screenshots;
  record the value.
- **R5: red ammo numbers are new behaviour.** Criterion 7 says "as in P12a", but P12a never coloured the ammo
  read-out red; only the weapon list and history did. This design makes the clip, slash and reserve red only on a fully
  empty weapon (the edge case "only a fully empty weapon is red"). "N / 0" stays soft white.
- **R6: the ammo panel is taller than the health panel.** With the weapon strip it is about 182x92 at 1080p, against
  65x48. That is the reference layout and the A5 "Should". If the human finds it too big, `kDrawWeaponStrip = false`
  gives 105x24, and the history base follows on its own.
- **R7: side effects of criterion 6.** The pick-up history starts about 40 px higher, and the secondary-ammo rows
  (unused by TF weapons) move above the panel.
- **R8: other bottom-left items not listed in criterion 6.** Chat lines end about 3 px above the health panel at 1440
  lines. HL's time-based damage icons (`DrawDamage`, bio/poison/etc.) could overlap the health panel, but TF deals none
  of those damage types. Neither is moved.
- **R9: below 640 px wide (`m_iRes` 320).** The P12a digits are already the 320 set, so the small digits equal them
  (ratio 100 %). This is outside the criteria resolutions. `hud_scale_minimal_width 640` keeps `hud_scale` out of this
  case.
- **R10: reserve width per weapon.** The reserve field is as wide as the carry limit, so the USP (carry 100) shows
  "13 / 60" with one empty cell before the right pad. This is deliberate: the box does not jump while firing.
- **R11: the silhouettes and select sprites are third-party or Valve-derived and exist on the dev install only**
  (`scripts\import-dev-assets.bat`). Without them, `hInactive` is the error sprite and the panel shows the name only.
  That is a defined fallback and is logged.
- **R12: registry field.** `hudName` is a fourth aggregate field. A registry row without it would compile as `nullptr`;
  `TestWeaponNames` fails on that row.
- **R13: spectator and intermission** may not be reproducible on a listen server, as in P12a. The guards are unchanged
  code.
- **R14: the "icon" reading.** Following A3, the human's "icon" is the row label, plus the silhouette in the ammo panel.
  The health cross, the divider bar and the ammo-type icon are no longer drawn in the panels.
