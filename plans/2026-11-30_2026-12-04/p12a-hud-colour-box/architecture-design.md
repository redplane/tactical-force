# P12a — Soft-white HUD; health and ammo on grey rounded backing boxes: architecture design

- **Task:** P12a (`plans/2026-11-30_2026-12-04/p12a-hud-colour-box/`). `description.txt` is the product-owner's and is
  not edited here.
- **Feature ID:** F12.1 (OQ-H1 to OQ-H6 in `../goal.md`).
- **Depends on:** none (the HUD as delivered through P11, fork at `tf-base-23`). Runs in parallel with P12b; they share no
  behaviour and touch different files, except one line each in `TACTICAL_FORCE.md`.
- **Blocks:** nothing functionally. P12c branches from the tag that contains both P12a and P12b (see §9).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session. No separate approval gate for this design.
- **Status:** **ready**. No existing test changes.
- **Author:** architect agent, 2026-11-29. No production code written. Sources read: `game/primext` at `tf-base-23`
  (`client/hud_msg.cpp:77-79`, `client/hud_redraw.cpp:45-75`, `client/health.cpp:136-231`, `client/ammo.cpp:803-985`,
  `client/scoreboard.cpp`, `client/motd.cpp`, `client/death.cpp`, `client/statusbar.cpp`, `client/hud_msg.cpp:251`),
  the engine's `CL_FillRGBA` / `CL_FillRGBABlend` (`engine/client/dll_int/cl_game.c:1631`, `:3110`, read only).

## 1. Goal

Draw every HUD element that is yellow today in soft white (235/235/235), reset the saved yellow once on the first run of
the new build, and draw the health and ammo read-outs on their own grey, vertically graded, rounded, 60 % opaque backing
boxes. Client DLL only; no server, network or engine change.

## 2. Findings that shape the design

1. **The HUD colour is three archived cvars** registered in `CHud::InitHUDMessages` (`hud_msg.cpp:77-79`):
   `hud_color_red 255`, `hud_color_green 160`, `hud_color_blue 0`, `FCVAR_ARCHIVE`. `CHud::Think` copies them into
   `gHUD.m_color` every frame (`hud_redraw.cpp:45-47`). Health, ammo, weapon buckets, pick-up history, secondary ammo,
   flashlight and train all read `gHUD.m_color`. Changing the default strings fixes fresh installs only: an existing
   `config.cfg` holds `255/160/0` and overrides the new default when the engine executes it after client init.
2. **The engine runs `config.cfg` after the client DLL registered its cvars**, before any map. P11d already relies on this:
   its one-time "bind G to drop" check runs on the first `CHud::Redraw` (`hud_redraw.cpp:52-75`). The one-time colour reset
   uses the same point.
3. **Yellow literals outside `m_color`:** `scoreboard.cpp:112-124` (header text and separator line, 255/140/0),
   `scoreboard.cpp:252` (`RGB_YELLOWISH` ping column), `motd.cpp:92` (255/180/0), `hud_msg.cpp:251` (concussion status
   icon 255/160/0), `death.cpp:44` / `:55` and `statusbar.cpp:67` (`g_ColorYellow` = the "no team" name colour, which in TF
   is every player's name in the kill notices and the status bar, because TF has no teams yet).
4. **`FillRGBA` is additive** (`kRenderTransAdd`, `cl_game.c:1642`): it cannot darken a bright background, so it cannot
   draw a grey box over a white wall. **`pfnFillRGBABlend`** (`cdll_int.h:303`, engine `cl_game.c:3110`) uses
   `kRenderTransTexture` (normal alpha blending) and goes through the same `SPR_AdjustSize` as the HUD sprites, so it stays
   aligned with the digits under `hud_scale`. The box is drawn with it, row by row.
5. **Read-out widths are fixed:** both read-outs use `DHN_3DIGITS`, which always advances three digit cells, so a 1-, 2-
   or 3-digit value (and the chambered 13 of the USP, P11f) occupies the same width. The box therefore only depends on
   the screen size, the HUD sprite set and whether the weapon has a clip.
6. **Red warnings:** health ≤ 25 is drawn red by `CHudHealth::GetPainColor` (literal 250/0/0); an empty weapon is drawn
   red in the weapon list and the pick-up history (`RGB_REDISH`). Neither reads `m_color`, so they stay red unchanged (H2).
7. **Visibility today:** the ammo read-out returns early with no weapon, no ammo type, `HIDEHUD_WEAPONS`, dead (no
   `m_pWeapon`), spectator (no weapon) and intermission (the HUD loop only draws intermission elements);
   `hud_draw 0` skips the whole loop. The health read-out returns early for `HIDEHUD_HEALTH` and spectators, **but is drawn
   (showing 0) while dead**. Acceptance criterion 7 lists "dead" as a case where the read-outs are hidden; see §4.4.

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none. No user message, delta or event changes.
- **Environment variables:** none. New **game cvar** (not an environment variable, no secret):

| Name | Purpose | Flags | Default | Read by | Validation |
|---|---|---|---|---|---|
| `tf_hud_color_rev` | which HUD colour revision the saved `hud_color_*` values belong to; drives the one-time reset (H6) | `FCVAR_ARCHIVE` | `"0"` | client DLL, `CHud::Redraw` first frame | `hud_style::NeedsColorReset( value )`: anything below 1, negative or NaN means "reset" |

No other setting is added (out of scope: "no new player setting for the box").

## 4. Module design

### 4.1 Pure style module — `client/hud_style.{h,cpp}` (new, client DLL, no engine calls)

```cpp
namespace hud_style
{
struct Rgb { int r, g, b; };
constexpr Rgb kDefaultColor = { 235, 235, 235 };	// H1 soft white
constexpr Rgb kOldDefaultColor = { 255, 160, 0 };	// the HL yellow it replaces (documentation and tests)
#define TF_HUD_DEFAULT_COLOR_STR "235"			// used by the three CVAR_REGISTER calls (string literal)
constexpr int kColorRevision = 1;			// bump to force another one-time reset in a future task

bool NeedsColorReset( float savedRevision );		// !( savedRevision >= kColorRevision ): 0, -1, NaN -> true; 1, 2 -> false

// Backing box (H4, H5). All values are pixels of the HUD coordinate space (ScreenWidth x ScreenHeight).
constexpr int kTopGrey = 96;		// vertical gradient: lighter grey at the top ...
constexpr int kBottomGrey = 32;		// ... darker at the bottom
constexpr int kBoxAlpha = 153;		// 60 % of 255
constexpr float kRadiusAt1080 = 8.0f;	// corner radius at 1080 lines, scaled with ScreenHeight
constexpr float kPadAt1080 = 6.0f;	// gap between the read-out and the box edge at 1080 lines

struct Rect { int x, y, w, h; };	// w or h <= 0 = empty

int Pad( int screenH );					// max( 2, round( 6 * screenH / 1080 ) ); screenH <= 0 -> 2
int CornerRadius( const Rect &box, int screenH );	// round( 8 * screenH / 1080 ), clamped to [0, min( w, h ) / 2]; empty box -> 0
Rect Union( const Rect &a, const Rect &b );		// an empty operand is ignored
Rect BoxAround( const Rect &content, int screenW, int screenH );	// content grown by Pad on each side, clipped to the screen; empty content -> empty

// The two read-outs, with exactly the arithmetic of CHudHealth::Draw and CHudAmmo::Draw (3-digit cells)
Rect HealthContent( int screenH, int digitW, int fontH, int crossW, int crossH );
Rect AmmoContent( int screenW, int screenH, int digitW, int fontH, int iconW, int iconH, bool hasClip );

// One row of the box, top row 0. inset = whole pixels cut from each side by the rounded corner;
// edgeAlpha = alpha (0..alpha) of the single anti-aliasing pixel just inside the inset on each side (0 = none).
struct RowSpan { int inset; int edgeAlpha; };
RowSpan Row( int row, int height, int radius, int alpha );	// rows outside [0, height) -> { 0, 0 }
int RowGrey( int row, int height );				// lerp kTopGrey -> kBottomGrey at the row centre; never outside [32, 96]
}
```

Geometry rules (the developer implements exactly these, and the self-test checks them):

- `HealthContent`: `y = screenH - fontH - fontH / 2`; `x0 = crossW / 2`; the digits start at `crossW + digitW / 2` and take
  `3 * digitW`; the divider bar starts `digitW / 2` later and is `digitW / 10` wide; so
  `x1 = crossW + digitW / 2 + 3 * digitW + digitW / 2 + digitW / 10`. Rect = `{ x0, y, x1 - x0, max( fontH, crossH ) }`.
- `AmmoContent` (`hasClip`): `y` as above; `iOffset = iconH / 8`; `x0 = screenW - 8 * digitW - iconW`; then
  `3 * digitW` (clip) + `digitW / 2` + `digitW / 10` (bar) + `digitW / 2` + `3 * digitW` (reserve) + `iconW` (icon).
  Without a clip: `x0 = screenW - 4 * digitW - iconW`, then `3 * digitW + iconW`. Vertically
  `top = min( y, y - iOffset )`, `bottom = max( y + fontH, y - iOffset + iconH )`.
- `Row`: for a row whose centre `cy = row + 0.5` lies within `radius` of the top (`dy = radius - cy`) or the bottom
  (`dy = cy - ( height - radius )`), `inset_f = radius - sqrt( radius² - dy² )`; `inset = floor( inset_f )`,
  `edgeAlpha = round( alpha * ( 1 - ( inset_f - inset ) ) )` when `inset_f - inset > 0.001`, else `edgeAlpha = 0` and the
  inset pixel is fully covered by the main span. Other rows: `{ 0, 0 }`. The result is symmetric (`Row( r ) == Row( h-1-r )`)
  and `2 * inset + 2 < w` for every row of a valid box (the box never inverts, edge case "very small resolutions").

### 4.2 Drawing — `client/hud_style_draw.cpp` (new, client DLL)

```cpp
void HUD_DrawBackingBox( const hud_style::Rect &content );	// draws nothing for an empty rect
```

- `box = BoxAround( content, ScreenWidth, ScreenHeight )`, `radius = CornerRadius( box, ScreenHeight )`.
- For each row `r` in `[0, box.h)`: `grey = RowGrey( r, box.h )`, `span = Row( r, box.h, radius, kBoxAlpha )`;
  `gEngfuncs.pfnFillRGBABlend( box.x + span.inset + e, box.y + r, box.w - 2 * ( span.inset + e ), 1, grey, grey, grey,
  kBoxAlpha )` where `e = span.edgeAlpha ? 1 : 0`; if `span.edgeAlpha`, one more 1×1 blend fill on each side at
  `box.x + span.inset` and `box.x + box.w - 1 - span.inset` with alpha `span.edgeAlpha`.
- Never `FillRGBA` (additive, §2.4). Cost: about 3 calls per row, about 45 rows per box at 1080p, two boxes: under
  300 fills per frame, negligible next to the P9 minimap.
- `developer 2` log on the first draw and whenever a box rect changes: `TFHUD box <health|ammo> x=.. y=.. w=.. h=..
  radius=.. screen=WxH`.

### 4.3 Colour default and one-time reset

- `hud_msg.cpp:77-79`: the three defaults become `TF_HUD_DEFAULT_COLOR_STR` ("235"). Register
  `tf_hud_color_rev` next to them, `"0"`, `FCVAR_ARCHIVE`.
- `hud_redraw.cpp`, in `CHud::Redraw` beside the P11d drop-bind check (first redraw, after `config.cfg` ran):
  ```text
  static bool s_colorChecked = false;
  if( !s_colorChecked ) {
      s_colorChecked = true;
      if( hud_style::NeedsColorReset( rev->value ) ) {
          Cvar_Set hud_color_red/green/blue to TF_HUD_DEFAULT_COLOR_STR; Cvar_Set tf_hud_color_rev "1";
          copy the three cvars into m_color at once (no yellow frame);
          ALERT( at_console, "TFHUD colour reset once to 235 235 235 (rev %g -> 1)\n", old )
      } else ALERT( at_aiconsole, "TFHUD colour kept %d %d %d (rev %g)\n", ... )
  }
  ```
  `gEngfuncs.Cvar_Set` (the client engine function) is used; the engine writes the archived values to `config.cfg` on
  quit, so the reset happens exactly once per install. A player who later sets `hud_color_*` keeps it: the revision stays 1.
  Deleting `config.cfg` makes the reset run again, which is harmless (the default is already soft white).
- `hud.h`: `RGB_YELLOWISH` is removed (its only user is replaced below) so no new code can reintroduce the yellow.

### 4.4 What turns soft white (H3) and what stays

| Element | Today | Change |
|---|---|---|
| Health, ammo, weapon buckets, selection, pick-up history, secondary ammo icons, flashlight, train | `gHUD.m_color` | none in code: they follow the new default/reset |
| Scoreboard header text and separator (`scoreboard.cpp:112-124`) | literal 255/140/0 | `gHUD.m_color` |
| Scoreboard ping column (`scoreboard.cpp:252`) | `RGB_YELLOWISH` | `gHUD.m_color` |
| MOTD text (`motd.cpp:92`) | literal 255/180/0 | `gHUD.m_color` |
| Concussion status icon (`hud_msg.cpp:251`) | literal 255/160/0 | `gHUD.m_color` |
| "No team" player-name colour in kill notices and the status bar (`death.cpp:55`, `statusbar.cpp:67`) | `g_ColorYellow` 1.0/0.7/0.0 | new `float *TF_NoTeamColor()` in `death.cpp` that fills a static `float[3]` from `gHUD.m_color / 255` and is returned for team 0 and used as the status-bar default. Team 3 keeps `g_ColorYellow` (a real team colour, unused in TF today) |
| Low health (≤ 25) red, empty weapon red (`RGB_REDISH`) | red | unchanged (H2) |
| Minimap, dynamic/stock crosshair, AWP scope overlay | own colours | unchanged (out of scope) |
| `tf_spread_debug` read-out (cream 255/220/120), menu `\y` markup, engine console / FPS / net graph | own colours | unchanged: a developer read-out, server-authored menu markup and engine text (see §10) |

**Dead player (criterion 7):** the health read-out and its box are not drawn while `m_iHealth <= 0 || gHUD.m_fPlayerDead`
(one extra guard around the read-out block of `CHudHealth::Draw`; `DrawDamage` and `DrawPain` after it still run). The ammo
read-out is already hidden while dead. This makes criterion 7 true as written; it is a small behaviour change (HL showed
"0" while dead) recorded in §10.

### 4.5 Changes in the two read-outs

- `CHudHealth::Draw` (`health.cpp`): after the hide guards and before `SPR_Set( m_HUD_cross )`, compute
  `HealthContent( ScreenHeight, digitW, gHUD.m_iFontHeight, crossW, crossH )` (with the sprite rects already read there) and
  call `HUD_DrawBackingBox`. Then draw the cross, digits and divider as today (additive, on top of the box).
- `CHudAmmo::Draw` (`ammo.cpp`): inside `if( m_pWeapon->iAmmoType > 0 )`, before the first `DrawHudNumber`, compute
  `AmmoContent( ScreenWidth, ScreenHeight, AmmoWidth, gHUD.m_iFontHeight, iIconWidth, iconH, pw->iClip >= 0 )` and call
  `HUD_DrawBackingBox`. The secondary-ammo row (no TF weapon has one) and `CHudAmmoSecondary` get no box (H4).
- Nothing else in these functions changes (positions, fades, red warning colours).

### 4.6 Self-test command — `client/hud_style_selftest.cpp` (new, `TF_DEV_TESTS` only)

`tf_hud_selftest`, registered from `CHud::Init` (`hud.cpp`) under `#ifdef TF_DEV_TESTS`, same Check/PASS/FAIL/summary
pattern as `scope_selftest.cpp`.

## 5. Contract summary

- `hud_style` (§4.1) and `HUD_DrawBackingBox` (§4.2), `TF_NoTeamColor` (§4.4).
- Invariants: the default HUD colour is 235/235/235; the reset runs once per install (`tf_hud_color_rev` goes 0 → 1 and
  never back); the health and ammo boxes are drawn exactly when their read-outs are drawn, before them, with normal alpha
  blending; no other element gets a box; red warning colours are untouched.

## 6. Files to create / change

Fork (`tf/p12a-hud-colour-box`, see §9 for the base tag):

| Path | Change |
|---|---|
| `client/hud_style.{h,cpp}` | new: §4.1 |
| `client/hud_style_draw.cpp` | new: §4.2 |
| `client/hud_style_selftest.cpp` | new: §4.6 |
| `client/CMakeLists.txt` | add the three new files to `CLDLL_SOURCES` (the client list is explicit) |
| `client/hud_msg.cpp` | defaults "235"; register `tf_hud_color_rev`; concussion icon uses `m_color` |
| `client/hud_redraw.cpp` | one-time reset on the first redraw (§4.3) |
| `client/hud.h`, `client/hud.cpp` | remove `RGB_YELLOWISH`; `tf_hud_color_rev` cvar pointer; register the self-test |
| `client/health.cpp` | dead guard; health box (§4.4, §4.5) |
| `client/ammo.cpp` | ammo box (§4.5) |
| `client/scoreboard.cpp`, `client/motd.cpp` | literals → `gHUD.m_color` |
| `client/death.cpp`, `client/statusbar.cpp` | `TF_NoTeamColor()` for team 0 and the status-bar default |
| `TACTICAL_FORCE.md` | new section "Soft-white HUD and backing boxes (P12a)": colour, the reset cvar, the box rules, the elements that keep their colour |

`hl` (`features/p12a-hud-colour-box`): the gitlink bump to the P12a tag, `plans/.../p12a-hud-colour-box/` (this design,
the developer's `implementation-plan.md`, `evidence/`). No script, content or README change (no new asset; README has no
HUD colour text).

## 7. Tests to define

### 7.1 Existing tests that must change

None. No existing self-test reads the HUD colour, `RGB_YELLOWISH`, the scoreboard or the health draw (searched
`client/*selftest*.cpp`). If one turns out to need a change, the work stops and goes back to the human through the
product-owner (description).

### 7.2 New self-test cases (`tf_hud_selftest`, `client/hud_style_selftest.cpp`)

| Function | Cases |
|---|---|
| defaults | `kDefaultColor` = 235/235/235; `atoi( TF_HUD_DEFAULT_COLOR_STR ) == kDefaultColor.r` and `== .g == .b`; `kOldDefaultColor` = 255/160/0; `kColorRevision == 1` |
| `NeedsColorReset` | 0 → true, −1 → true, 0.5 → true, NaN → true, 1 → false, 2 → false |
| `Pad` | 720 → 4, 1080 → 6, 1440 → 8, 240 → 2 (floor), 0 / −5 → 2 |
| `CornerRadius` | box 200×40: 720 → 5, 1080 → 8, 1440 → 11 (criterion 6, "about 8 px at 1080p"); box 200×6 at 1080 → 3 (clamped to h/2); box 4×40 → 2; empty box → 0 |
| `Union` | two overlapping rects; disjoint rects; with an empty operand → the other |
| `BoxAround` | content grown by `Pad` on each side; content touching the bottom edge → clipped to the screen, never beyond `screenH` or `screenW`; empty content → empty |
| `HealthContent` | synthetic sprites (digitW 20, fontH 24, cross 24×24) at 1920×1080: exact rect from the §4.1 formula; the rect contains all three digit cells and the divider for 1, 2 and 3 digit values (same width by construction) |
| `AmmoContent` | same sprites, icon 24×24, `hasClip` true and false at 1280×720, 1920×1080, 2560×1440: exact rects; the clip rect contains clip cells, bar, reserve cells and icon; the box of each resolution stays inside the screen; at 1920×1080 the ammo box top is below `screenH - 4 * fontH + iconH` (no overlap with the secondary-ammo row) |
| `Row` | radius 8, height 40: row 0 inset > 0; rows 8..31 → `{ 0, 0 }`; symmetric (`Row( r ) == Row( 39 - r )` for all r); insets non-increasing from row 0 to row 7; `edgeAlpha` in [0, 153]; radius 0 → every row `{ 0, 0 }`; row −1 and row 40 → `{ 0, 0 }`; for every row of boxes 200×40 and 10×6 `2 * inset + 2 < w` |
| `RowGrey` | row 0 of 40 ≥ row 39 of 40; monotonic non-increasing; values within [32, 96]; height 1 → a value in range |

### 7.3 Smoke runs and evidence (`evidence/` logs; full screenshots in `.tools\p12a\`, git-ignored; only small crops of the
box regions, under 100 KB each, are committed)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build (`scripts\build-game.bat`), `TF_DEV_TESTS` build, `tf_hud_selftest`, then `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_crosshair_selftest`, `tf_scope_selftest`, `tf_minimap_selftest` | clean build; all PASS |
| E2 | fresh install: rename `dist\x64\tactical-force\config.cfg` away; `scripts\run.bat x64 +map fy_dust_c11` | health, ammo, buckets (press 1/2), pick-up history (`give` + `ammo_45acp`), flashlight (F) in soft white; `TFHUD colour reset once` logged; after quit `config.cfg` contains `hud_color_red "235"` ... and `tf_hud_color_rev "1"` |
| E3 | existing install: restore a `config.cfg` with `hud_color_* 255 160 0` and no `tf_hud_color_rev`; start | reset logged once; soft white; quit; restart: no reset line ("colour kept"); then `hud_color_red 0; hud_color_green 255; hud_color_blue 0`, quit, restart: green kept, no reset |
| E4 | warnings: `sv_cheats 1`, damage yourself below 25 (fall damage or `hurt`), empty a weapon and its reserve | health digits red; the empty weapon red in the weapon list |
| E5 | bright and dark scene: face a sunlit wall / the sky on fy_dust_c11, then a dark corner (or `r_fullbright`/`gamma` unchanged, just the two places) | numbers readable on both boxes; screenshots (crop committed) |
| E6 | resolutions 1280×720, 1920×1080, 2560×1440 (`vid_mode` / `width`/`height`, windowed is fine), with the USP (12 and 13 loaded), the Colt and the AWP | each box contains its read-out with visibly rounded corners (`TFHUD box ... radius=5/8/11`); no overlap with other elements; screenshots |
| E7 | hidden cases: drop all weapons (G twice; no ammo box), die (MP, `kill`: no health/ammo box), spectator (`spectate` on a listen server, if available), intermission (`changelevel` end or `mp_timelimit 0.1`), `hud_draw 0` | no box without its read-out; no box at all with `hud_draw 0` |
| E8 | MP: listen server `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`, second client B connects; scoreboard (TAB), kill notices after a kill, MOTD on connect | header, ping and "no team" names soft white; no `Host_Error` on host or B |
| E9 | `hud_scale 2` (FWGS; latch, restart) at 1920×1080 | boxes stay aligned with the scaled digits |

## 8. Done when

The fork PR merges with the tag of §9, the `hl` PR bumps the gitlink; clean x64 build; `tf_hud_selftest` and every existing
self-test pass; E2-E9 recorded in `evidence/` with no `Host_Error`; `TACTICAL_FORCE.md` updated; nothing third-party
committed.

## 9. Fork tag order (P12a and P12b in parallel)

- Both branch from **`tf-base-23`**: `tf/p12a-hud-colour-box` and `tf/p12b-minimap-no-rim-labels`.
- Tags follow **merge order**, never task letters: the first of the two fork PRs to merge into the fork's `master` is
  tagged **`tf-base-24`**. The second must then merge `master` (or rebase onto `tf-base-24`), resolve the one-line
  `TACTICAL_FORCE.md` overlap, rebuild and re-run its self-tests and smoke E1 before merging, and is tagged
  **`tf-base-25`**. Recommended: P12b first (a deletion-only change), so P12a takes `tf-base-25`.
- The `hl` PRs follow the same order: the first bumps the gitlink to `tf-base-24`; the second rebases on `hl` `main` and
  bumps to `tf-base-25` (which contains both).
- P12c then branches from `tf-base-25` (→ `tf-base-26`), P12d from `tf-base-26` (→ `tf-base-27`), P12e from `tf-base-27`
  (→ `tf-base-28`).

## 10. Risks and remaining ambiguity

- **R1 — Dead player.** Hiding the health read-out while dead (§4.4) makes criterion 7 literal; HL showed "0". If the human
  prefers "0" with its box while dead, remove the one guard; no other change.
- **R2 — Additive digits on a grey box.** The digits stay additive (the HL number sprites are made for it). On the
  60 % box over a white wall the background under the digits is about 160 (top) to 120 (bottom) and the dim digits add
  about 92, so the contrast is moderate; E5 decides. If E5 is not readable, the developer may darken `kTopGrey`/
  `kBottomGrey` (for example 72/24) or raise `kBoxAlpha` up to 190 and records the values; these are constants in one
  header and change no contract.
- **R3 — "No team" name colour.** Turning the team-0 name colour soft white follows H3 ("every element that is yellow
  today"); a future team task will define real team colours anyway.
- **R4 — Not changed on purpose:** the `tf_spread_debug` read-out (cream; a developer read-out and probably the human's
  reference text), the server menu `\y` markup and engine text. Each is a one-line change if the human wants it.
- **R5 — `hud_scale`.** The box uses the same engine scaling as the sprites (`pfnFillRGBABlend`), so E9 should pass; if it
  does not, the box is still drawn inside the screen (clipping) and the finding is recorded.
