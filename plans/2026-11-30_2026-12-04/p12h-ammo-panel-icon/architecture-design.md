# P12h — Ammo panel: the ammo-type icon replaces the "AMMO" label: architecture design

- **Task:** P12h (`plans/2026-11-30_2026-12-04/p12h-ammo-panel-icon/`). `description.txt` belongs to the product-owner
  and is not edited here.
- **Feature ID:** F12.8 (follow-up to F12.6 / P12f).
- **Depends on:** P12f (merged as `tf-base-29`, hl PR #40). No behavioural dependency on P12g (AWP recoil). P12g is in
  development in the fork and is expected to be `tf-base-30`. The fork branch for this task is cut from the **latest
  `tf-base-N` when work starts** (expected `tf-base-30`, so this task is expected to be **`tf-base-31`**, §9).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session. There is no separate approval gate for this design. No questions were asked. Every
  ambiguity is settled here and listed in §10.
- **Status:** **ready**. The only existing-test changes are the P12f ammo-panel checks named in A8, which the human
  pre-approved (§7.1). The design is laid out so that no other existing check changes (§7.1, last paragraph).
- **Author:** architect agent, 2026-11-29. No production code was written. Sources read in `game/primext` at
  `tf-base-29`: `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp`, `client/hud_panels_selftest.cpp`,
  `client/ammo.cpp` (`LoadWeaponSprites`, `CHudAmmo::Draw`), `client/ammohistory.{h,cpp}`, `client/ammo_secondary.cpp`,
  `content/tactical-force/sprites/weapon_*.txt`, and the engine's `pfnSPR_Load` (`cl_game.c`, read only).

## 1. Goal

The bottom-right ammo panel shows the held weapon's ammo-type icon, from its existing HUD data, where the "AMMO" label
was. The icon is vertically centred in the AMMO row, followed by the unchanged "clip / reserve", and is tinted like the
numbers. Nothing is drawn if the weapon has no icon.

## 2. Findings that shape the design

1. **The icon is already loaded.** `WeaponsResource::LoadWeaponSprites` (`ammo.cpp:145-153`) reads the `ammo` entry of
   `sprites/weapon_<x>.txt` for `m_iRes` into `WEAPON::hAmmo` and `WEAPON::rcAmmo`. If there is no entry, it sets
   `hAmmo = 0`. All four TF weapons have one, the same for res 320 and 640:

   | Weapon | `ammo` entry (sprite, x y w h) |
   |---|---|
   | `weapon_hkusp` | `ammo/45acp/hud_45acp 96 72 24 24` |
   | `weapon_coltpython` | `ammo/357mag/hud_357mag 24 72 24 24` |
   | `weapon_awp` | `ammo/338mag/hud_338mag 24 96 24 24` |
   | `weapon_m3` | `ammo/12gauge/hud_12gauge 0 72 24 24` |

   The `.spr` files are on the dev install (`dist/x64/tactical-force/sprites/ammo/*/`, from
   `scripts\import-dev-assets.bat`). **No new loading code and no new asset paths are needed.** The panel uses
   `pw->hAmmo` and `pw->rcAmmo`.
2. **A missing file gives handle 0.** `pfnSPR_Load` returns 0 when `CL_LoadSpriteModel` fails. So "no entry" and "file
   missing" both end with `hAmmo == 0`. Those two cases, plus an empty `rcAmmo`, are the whole A5 fallback condition
   (§4.2).
3. **The 24 px icon does not fit P12f's AMMO strip.** P12f's row height is `max( digitH, 7k ) + 2*RowPad`, which is
   22 / 24 / 26 px at 720 / 1080 / 1440 lines. HUD sprites are a fixed pixel size: they do not scale with the resolution,
   only with `hud_scale` (P12f §2.1). A 24 px icon overflows the strip at 720 lines and has no padding at 1080.
4. **Scaling the icon down is the poor option.** Drawing a 24 px sprite at 16 px means a TriAPI quad at a non-integer
   scale (0.67). That blurs pixel art and needs a second render path outside `SPR_DrawAdditive` / `hud_scale`. P12f
   rejected the same idea for the digits (P12f §2.3).
5. **The neighbours depend on the row height.** `ReservedAmmoTop` (used by the pick-up history in `ammohistory.cpp:30`,
   the secondary row in `ammo.cpp:866` and `ammo_secondary.cpp:76`) assumes the P12f row height. If the row grows, the
   reserve must grow with it, or the history would overlap the taller panel.
6. **The P12f self-test builds `AmmoInput` with 7-value brace lists.** New fields appended at the end are
   zero-initialised there, so every existing call means "no icon" and keeps compiling unchanged (§7.1).

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none. This is a client HUD change. There is no network message and no server code.
- **Environment variables / cvars:** none. The icon is always on. No setting brings the label back (out of scope).

## 4. Module design

### 4.1 A3 decision: the row grows, the icon is drawn 1:1

**Decision: the AMMO row grows to fit the icon at its native size. The icon is never scaled.**

- `rowH = max( digitH, 7k, iconH ) + 2*RP`, so the icon gets the same top and bottom padding (`RowPad`) as the
  digits had. With the 24 px icons this is 30 / 32 / 34 px at 720 / 1080 / 1440 lines (it was 22 / 24 / 26). With
  `hud_scale 2` at 1920x1080 (HUD space 960x540, `RP` 2) it is 28 px.
- The growth applies only to the ammo row and only when an icon is drawn. Without an icon, `iconH = 0` and the row is
  exactly P12f's. The health panel does not change.
- Why: this is pixel-exact (the icon is 1:1, like the digits and the silhouette), it is one formula, it holds at every
  resolution and `hud_scale`, and it cannot spill out of the box, because the strip is built around the icon.
- Cost: the ammo panel is 8 px taller, and the pick-up history and secondary rows move up 8 px with it. The ammo row
  and the HP row no longer share a height (32 against 24 at 1080). R1 and R2 cover this.
- The evidence README records "A3: row grows (icon 1:1), rowH 30/32/34".

### 4.2 Pure layout: `client/hud_panels.{h,cpp}` (changed)

Contract changes. Everything not listed stays as at `tf-base-29`.

```cpp
// hud_panels.h
struct AmmoInput
{
	int clip, reserve, maxReserve;
	bool hasClip;
	int nameW;
	int silW, silH;
	int iconW, iconH;		// NEW (appended): ammo icon rect size, or 0/0 = no icon (A5)
};
struct AmmoLayout { Rect box, nameStrip, name, silStrip, silhouette, icon; RowLayout ammo; int clipCells, reserveCells; };
//                                                              ^^^^ NEW: empty Rect = no icon
// ammo.label is now always empty: the ammo row has no text label.

int ReservedAmmoTop( const Metrics &m, int maxSilH, int maxIconH = 0 );	// NEW defaulted parameter
```

`LayoutAmmo` rules. This is P12f §4.1 with the label replaced, and the symbols are the same as P12f's:

- `hasIcon = in.iconW > 0 && in.iconH > 0`. If either value is 0 or less, there is no icon. Both are then treated as 0.
- `rowH = max( max( digitH, Lh ), hasIcon ? iconH : 0 ) + 2*RP`.
- `rowW = P + ( hasIcon ? iconW + P : 0 ) + group + P`. With an icon, this is P12f's formula with
  `TextWidth( "AMMO", k )` (23) replaced by `iconW` (24). Without one, the leading slot and its gap are gone.
- `box.w`, `box.h`, `box.x`, `box.y`, the strips, `name` and `silhouette` are as in P12f, with the new `rowH`.
- `icon = hasIcon ? Centered( ammo.strip, box.x + P, iconW, iconH ) : Rect{0,0,0,0}`. This is the label's old place:
  the left of the row at `box.x + P`, vertically centred with the same integer rule, so the centre is at most 0.5 px off.
  No ink correction (R3).
- `ammo.label = Rect{0,0,0,0}` always.
- The number group stays right-aligned at `gx = box.x + box.w - P - group`, with the same `field1`, `slash` and `field2`
  rules, including the clip-less layout (A6 / P12f A8).
- **Gap to the clip number (A2):** the gap is `field1.x - ( icon.x + icon.w )`. It is exactly `P` (6 px at 1080) when
  the row sets the box width, and more when the weapon strip makes the box wider. That is the same rule P12f used
  between "AMMO" and the clip, so the look is unchanged. In the clip-less layout the gap is to `field2`.

`ReservedAmmoTop( m, maxSilH, maxIconH )` uses the same row formula:
`rowH = max( max( digitH, Lh ), maxIconH > 0 ? maxIconH : 0 ) + 2*RP`. Everything else is unchanged. With the default
`maxIconH = 0` it returns exactly P12f's values, which keeps P12f's exact `ReservedAmmoTop` checks valid (§7.1).

Worked values (synthetic metrics `{ W, H, 12, 16 }`, M3 8/40 of max 40, name width 11, silhouette 170x45, icon 24x24).
These are the expected values of the self-test. If one of them is off by arithmetic, the **rules** win and the
evidence README records the correction (as in P12f).

| Screen | rowH (icon / none) | M3 box with strip + icon | M3 box no strip + icon | M3 box no strip, no icon | `ReservedAmmoTop( m, 45, 24 )` | History base (gap 45) |
|---|---|---|---|---|---|---|
| 1280x720 | 30 / 22 | {1091, 615, 178, 94} | {1169, 679, 100, 30} | {1197, 687, 72, 22} | 615 | 688 |
| 1920x1080 | 32 / 24 | {1722, 964, 182, 100} | {1798, 1032, 106, 32} | {1828, 1040, 76, 24} | 964 | 1035 |
| 2560x1440 | 34 / 26 | {2353, 1313, 186, 106} | {2427, 1385, 112, 34} | {2459, 1393, 80, 26} | 1313 | 1382 |

Other values at 1080:
- Clip-less, reserve 40 of max 40: with icon `{1838, 1032, 66, 32}`, without `{1868, 1040, 36, 24}`.
- USP 13/60 of max 100, no strip: `clipCells 2`, `reserveCells 3`, `box.w` 118 with the icon (P12f's 117 + 1) and 88
  without.
- Icon of the M3 with no strip, with icon: `{1804, 1036, 24, 24}`, `field1.x = 1834`, gap 6 = `P`. The digits are at
  y = 1040 (the centre of both is 1048).

### 4.3 Drawing: `client/hud_panels_draw.cpp` (changed)

`HUD_DrawAmmoPanel( pw, reserve, r, g, b, a )`:

1. **Icon source:** a new file-static helper
   `static bool AmmoIcon( const WEAPON *pw, int &w, int &h )`. It returns true and the rect size only when
   `pw->hAmmo != 0`, `pw->hAmmo != gHUD.m_hHudError`, and `rcAmmo` has `w > 0 && h > 0`. Otherwise it returns false
   with `w = h = 0`. `in.iconW` and `in.iconH` come from it.
2. **Log line (A5 "one-line note"):** extend the existing `developer`-level `TFHUD ammo panel` line. It is printed once
   whenever the weapon, silhouette size or icon size changes. Add `icon=<w>x<h>` or `icon=none` at the end, for example
   `TFHUD ammo panel weapon_m3 name=M3 silhouette=170x45 icon=24x24`. `icon=none` names the weapon that has no icon. Add
   `iconW` and `iconH` to the change detection (`s_lastW` / `s_lastH` style statics).
3. **Order:** box, name, silhouette, then **the red override** (`AmmoIsEmpty` → 250/0/0, `a` 255). This block moves
   above the icon draw, then the icon, then the clip, slash and reserve.
4. **Icon draw (A4):** if `L.icon.w > 0`, call `SPR_Set( pw->hAmmo, r, g, b )` and then
   `SPR_DrawAdditive( 0, L.icon.x, L.icon.y, &pw->rcAmmo )`. `r, g, b` are the same values the digits get:
   - `gHUD.m_color` (soft white 235/235/235) scaled by `CHudAmmo`'s fade alpha, so the brightness matches the numbers
     and the pick-up flash too;
   - or 250/0/0 when the weapon is fully empty.

   So "6 / 0" stays white, icon included, and "0 / 0" turns the icon red with the numbers. This is the path HL itself
   used for `hAmmo`.
5. **Remove** the `DrawGlyphText( ..., "AMMO", ... )` call. After the change, the string `"AMMO"` appears in no
   `client/` source file except the unchanged font checks in `hud_panels_selftest.cpp` (§7.1).

### 4.4 Live reserve for the neighbours: `client/ammohistory.h`, `client/ammo.cpp`, `client/ammo_secondary.cpp`, `client/ammohistory.cpp`

- `HistoryResource` gets `int iAmmoIconMaxH;` next to `iHistoryGap`, with the same lifetime. It is zero-initialised
  where `iHistoryGap` is set up. Like `iHistoryGap`, it only ever grows, with no reset. That is fine: the value is
  24 for every TF weapon.
- In `LoadWeaponSprites`, after `hAmmo` is loaded, set
  `gHR.iAmmoIconMaxH = Q_max( gHR.iAmmoIconMaxH, rcAmmo height )`, but only when `hAmmo != 0` and the rect is
  non-empty.
- The three live callers of `ReservedAmmoTop` (`ammohistory.cpp:30`, `ammo.cpp:866`, `ammo_secondary.cpp:76`) pass
  `gHR.iAmmoIconMaxH` as the new third argument. The pick-up history then stays above the taller panel (criterion 4).
- Update the P12f comment at `ammo.cpp:853` ("no ammo icon") to say that the ammo icon now leads the row.

### 4.5 Docs

`TACTICAL_FORCE.md`, section "HUD corner panels (P12f)": add a "P12h" paragraph. It covers the icon from the weapon's
`ammo` HUD entry, 1:1, at the left of the AMMO row, the row height formula, the tint and red rule, the fallback and the
log field.

## 5. Contract summary

| Item | Kind | Change |
|---|---|---|
| `hud_panels::AmmoInput::iconW, iconH` | field | new, appended (0 = no icon) |
| `hud_panels::AmmoLayout::icon` | field | new |
| `RowLayout ammo.label` in `LayoutAmmo` | behaviour | always empty |
| `hud_panels::LayoutAmmo` | function | row height and width use the icon (§4.2) |
| `hud_panels::ReservedAmmoTop( m, maxSilH, maxIconH = 0 )` | function | new defaulted parameter |
| `HistoryResource::iAmmoIconMaxH` | field | new |
| `HUD_DrawAmmoPanel` | function | same signature. Draws the icon and drops the label |

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p12h-ammo-panel-icon`:

- `client/hud_panels.h`, `client/hud_panels.cpp`: §4.2.
- `client/hud_panels_draw.cpp`: §4.3.
- `client/ammohistory.h`, `client/ammohistory.cpp`, `client/ammo.cpp`, `client/ammo_secondary.cpp`: §4.4.
- `client/hud_panels_selftest.cpp`: §7.
- `TACTICAL_FORCE.md`: §4.5.

No new files, no CMake change, no server or `game_shared` change, no content change (the `weapon_*.txt` entries already
exist).

`hl`, branch `features/p12h-ammo-panel-icon`: bump `game/primext` to the new tag, plus this folder (design,
`implementation-plan.md`, `evidence/`).

## 7. Tests to define

All checks live in `client/hud_panels_selftest.cpp` (`tf_hud_selftest`, `TF_DEV_TESTS` only) and use the existing
`Check` / `Empty` / `Eq` / `In` / `Centred` / `Overlap` helpers. Synthetic metrics are `{ W, H, 12, 16 }` at
1280x720, 1920x1080 and 2560x1440 (`kW` / `kH`).

### 7.1 Existing tests that must change (A8, pre-approved by the human)

| Existing check (exact name string) | Function | Change |
|---|---|---|
| "ammo items inside the box and the screen" | `TestAmmoPanel` | item list: `&L.ammo.label` → `&L.icon`. The loop gains the icon dimension (below). The name string stays |
| "ammo label, clip, slash, reserve centred in the AMMO strip (within 1 px) and inside it" | `TestAmmoPanel` | `&L.ammo.label` → `&L.icon` in `rowItems`. Renamed "ammo icon, clip, slash, reserve centred in the AMMO strip (within 1 px) and inside it" |
| "ammo clip < slash < reserve, label left of the numbers" | `TestAmmoPanel` | `label.x + label.w < field1.x` → for a drawn icon `icon.x + icon.w < field1.x` and `!Overlap( icon, field1 )`. Renamed "ammo clip < slash < reserve, icon left of the numbers, no overlap" |
| "A8: clip-less weapon shows only the reserve" | `TestAmmoPanel` | the `label` term → `icon` (`icon.x + icon.w < field2.x` when an icon is drawn). Name: "A8: clip-less weapon shows (icon then) only the reserve" |
| "M3 ammo box exact with and without the weapon strip at 720/1080/1440" | `TestAmmoPanel` | new expected values: with strip + icon, no strip + icon, no strip without icon (§4.2 table, three columns) |
| "clip-less 1080 box exact" | `TestAmmoPanel` | `{1838, 1032, 66, 32}` with the icon and `{1868, 1040, 36, 24}` without |
| "USP 13/60 of 100: 2 clip cells, 3 reserve cells, row width 117" | `TestAmmoPanel` | input with icon 24x24 → `box.w == 118`. Renamed "... row width 118 with the icon" |

**Not changed, on purpose:**
- `TestFont`'s "IsCovered AMMO true, a#, empty, null false" and "TextWidth AC/AMMO/AC x2/COLT PYTHON/empty/null ...".
  A8 allowed replacing them. They test the 5x7 font, which this task does not touch, and they still pass, so leaving
  them is the smaller change.
- `TestHealthPanel`, `TestNoDivider` (its ammo slash check uses an input without an icon, so it is unchanged),
  `TestNeighbours`, including both "ReservedAmmoTop and history base exact ..." checks (the defaulted `maxIconH = 0`
  keeps P12f's values) and the 640x480 / 800x600 check, `TestWeaponNames`, every P12a check, and the other suites
  (`tf_weapons`, `tf_accuracy`, `tf_crosshair`, `tf_scope`, `tf_minimap`, and P12g's checks once merged).

**If any other existing check fails or needs editing, the work stops and goes back to the human through the
product-owner** (description). The likely trigger would be a P12g edit to the same file, which is not expected.

**Loop change inside `TestAmmoPanel`:** the input loop gains one dimension, `icon ∈ { 0x0, 24x24 }`, passed as the new
last two `AmmoInput` values. With the five existing dimensions (resolution × clip × strip × clip value × reserve ×
max), that doubles the cases. The existing `corner`, `above`, `cells` and `stable` checks then also cover icon layouts,
with no change to their names.

### 7.2 New checks (new function `TestAmmoIcon`, called after `TestAmmoPanel` in `TF_HudPanelsSelfTest`)

| Check name | Cases |
|---|---|
| "icon centred in the AMMO strip within 1 px at 720/1080/1440" | icon 24x24, all clip / strip / clip-less inputs: `Centred( icon, ammo.strip )` (criterion 2) |
| "icon inside the AMMO strip and the box" | `In( icon, ammo.strip ) && In( icon, box )`, and also for icon 24x30 and 24x40 (taller than any digit: the row grows, edge case) (criterion 3) |
| "icon left of the first number, no overlap, 1-3 digits both sides" | clip {0, 8, 13, 100, 999} × reserve {0, 5, 40, 999}: `icon.x + icon.w < first number rect .x` and no `Overlap` with `field1`, `slash` or `field2` (criterion 3) |
| "icon gap to the clip is Pad when the row sets the width" | no strip, M3 8/40: `field1.x - ( icon.x + icon.w ) == Pad( H )` at the three resolutions. With strip: `>= Pad` (A2) |
| "icon at box.x + Pad" | `icon.x == box.x + Pad( H )` for every input with an icon (A2: start of the row) |
| "row grows to the icon: rowH = max( digitH, iconH ) + 2 RowPad" | icon 24 → `ammo.strip.h` 30 / 32 / 34. No icon → 22 / 24 / 26. Icon 10x10 (shorter than the digits) → 22 / 24 / 26 |
| "no ammo label rect" | `Empty( L.ammo.label )` for every input (criterion 1: no "AMMO" text) |
| "no-icon fallback: no icon rect, row is P + group + P, box contains everything" | iconW/H (0,0), (24,0), (0,24), (−1,24): `Empty( icon )`, `box.w == max( 2P + group, strip widths )`, `ammo.strip.h == P12f's rowH`, every number rect `In` the box, the right / bottom edges at the margin (criterion 7) |
| "icon panel edges at the margin" | `box.x + box.w == W - Margin` and `box.y + box.h == H - Margin` within 0 px for every icon input (criterion 4, exact) |
| "icon panel exact rects" | the three `with icon` columns of the §4.2 table, the clip-less value and the icon rect `{1804, 1036, 24, 24}` with `field1.x == 1834` at 1080 |
| "ReservedAmmoTop with icon 24 exact; every icon panel inside it" | `ReservedAmmoTop( m, 45, 24 )` == 615 / 964 / 1313, `PickupHistoryBase` == 688 / 1035 / 1382. Every `TestAmmoPanel` icon input with silhouette ≤ 45 has `box.y >= ReservedAmmoTop( m, 45, 24 )`. The health and ammo boxes (999 / 999 with strip and icon) do not overlap. `SecondaryRowY + 24 <= ReservedAmmoTop( m, 45, 24 )` (criterion 4) |
| "ReservedAmmoTop maxIconH 0 equals the two-argument form" | `ReservedAmmoTop( m, 45, 0 ) == ReservedAmmoTop( m, 45 )` and the icon-10 value equals it too (no growth below the digit height) |
| "hud_scale 2 space 960x540: icon panel inside the screen, icon centred" | `Metrics { 960, 540, 12, 16 }`, icon 24: box inside the screen, `Centred` and `In` |

**Live info line (not a PASS / FAIL):** for each registry row (`tf_weapon_registry::At( i )`),
`gWR.GetWeapon( weaponId )` → print `TFHUD live ammo icon <classname> <w>x<h>|none`. The line depends on the installed
assets and on the weapon list having been received, so it is evidence, not a check. E1 expects `24x24` for all four
weapons on the dev install.

Expected `tf_hud_selftest` total: P12f's 81 checks plus the 13 above. Check names that were renamed keep their count.
The evidence records the exact number.

### 7.3 Smoke runs and evidence

Set-up as in P12f: dev build (`-DTF_DEV_TESTS`) for the self-tests and most runs, plus one release run. Map
`fy_dust_c11`, `developer 2`, windowed, scripted from cfg files with a `wait` before each `screenshot` (P12f note). Full
screenshots go to the git-ignored `.tools/p12h/full/`. Committed PNGs are **crops of the bottom-right corner (the ammo
panel plus about 20 px around it), under 150 KB each**, in `evidence/`. Logs go to `evidence/log-*.txt`.

**Looking at the screenshots is part of the pass condition (criterion 11).** For every PNG, the developer opens the
image (with the Read tool on the PNG, not just checks that the file exists). In the README row, the developer records
what is seen: which icon (shape described in a few words, for example "three shotgun shells" or "a single long rifle
round"), that it matches the weapon, that it sits left of the numbers and is centred in the row, that the numbers are
as expected, that there is no "AMMO" text, and the colour. A row without that description fails E-check.

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 release build (`scripts\build-game.bat`) and dev build; `tf_hud_selftest`, then every other `tf_*_selftest` | clean builds; all PASS; summary lines and the four `TFHUD live ammo icon ... 24x24` lines in `E1-selftests.txt`. Source check in the same file: `git grep -n '"AMMO"' client/` prints only the two `TestFont` lines |
| E2 | SP 1920x1080: spawn with the USP; `sv_cheats 1`; `give m3`, `give awp`, `give coltpython`; select each in turn | screenshots `E2-1080-usp.png`, `E2-1080-colt.png`, `E2-1080-awp.png`, `E2-1080-m3.png`; log `TFHUD ammo panel weapon_<x> ... icon=24x24` for all four; switching changes the icon at once, the right edge stays on the margin (`TFHUD box ammo` x + w = 1904) (criteria 1, 6) |
| E3 | 1280x720 and 2560x1440 with the M3 held | `E3-720-m3.png`, `E3-1440-m3.png`; `TFHUD box ammo` lines match the §4.2 table (`{1091, 615, 178, 94}`, `{2353, 1313, 186, 106}`), and 1080 from E2 matches `{1722, 964, 182, 100}` (criteria 2, 4) |
| E4 | measure on the full 1080 M3 screenshot (pixel rows, not by eye) | the AMMO strip rows derived from the logged box `y 964 h 100`: strip y = 964 + 15 + 53 = 1032, rows 1032 to 1063, centre 1047.5. The icon cell is rows 1036 to 1059 (centre 1047.5). Measure the icon cell centre and the **icon ink** top and bottom rows; the digit ink centre. Record all numbers. Pass: the cell centre is within 1 px (geometry). The ink offset is recorded per weapon from the E2 shots (R3) |
| E5 | fully empty: fire the Colt dry (clip and reserve 0) | `E5-1080-colt-0-over-0-red.png`: icon, numbers and slash red. Also `E5-1080-colt-6-over-0-white.png` after a reload with no reserve: all soft white (criterion 5) |
| E6 | pick-up while held: `tf_test_ammo 1 45acp 40` with the USP | icon unchanged, only the reserve changes; the history pictures sit fully above the taller panel (`E6-1080-pickup.png`) (edge cases, criterion 4) |
| E7 | P12f unchanged items: no weapon (drop all), `kill`, `hud_draw 0` | no ammo panel, no stray icon; the health panel and the weapon strip unchanged in E2 (criterion 8). Screenshot `E7-1080-no-weapon.png` |
| E8 (optional, criterion 7 says optional) | fallback live: rename `sprites/ammo/45acp/hud_45acp.spr` on the **dev install** (`dist\`, never in git), restart, hold the USP, then rename it back | `TFHUD ammo panel weapon_hkusp ... icon=none`; the row shows "13 / 60" only, inside the box, no error. Record if not run |
| E9 | MP: `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`, second client B connects; B `give m3` | `E9-mp-clientB-m3.png` shows the 12-gauge icon on B; no `Host_Error` or `Sys_Error` in `log-E9-mp-host.txt` or `log-E9-mp-clientB.txt` (criterion 10) |
| E10 | release build (no `TF_DEV_TESTS`) SP at 1080 with the USP | `E10-release-1080.png` with the icon, no error, `tf_hud_selftest` unknown (criterion 10) |
| E11 (optional) | `hud_scale 2` at 1920x1080 | the icon inside the row and the box; record the `TFHUD box ammo` line or "not run" |

Criterion 11's set is: one per weapon at 1080 (E2 ×4), one at 720 and one at 2560x1440 (E3), and one fully empty (E5).
Each one is looked at and described.

## 8. Done when

- The fork PR merges and is tagged (§9). The `hl` PR bumps the gitlink.
- The x64 release and dev builds are clean.
- `tf_hud_selftest` passes with §7.1 and §7.2, and every other self-test passes unchanged.
- E1 to E7, E9 and E10 are recorded in `evidence/README.md`, with the required screenshots looked at and described.
- The A3 path ("row grows, icon 1:1") and the E4 ink numbers are recorded.
- `TACTICAL_FORCE.md` is updated.
- Nothing third-party is committed (the icons stay dev-install only).

## 9. Fork tag order

- Branch `tf/p12h-ammo-panel-icon` from the **latest `tf-base-N` when work starts**. P12g (AWP recoil and accuracy) is in
  development and is expected to be `tf-base-30`. P12h is then **`tf-base-31`**.
- If P12g is still unmerged when P12h starts, wait for it. Do not branch from `tf-base-29`. Both tasks edit
  `TACTICAL_FORCE.md`, and P12g may touch the self-test registration. Starting after it avoids a rebase.
- `hl`: branch `features/p12h-ammo-panel-icon` from `main` after P12g's `hl` PR is merged. Bump the gitlink to the new
  tag.

## 10. Risks and resolved ambiguities

- **R1 (A3 settled): the row grows.** The ammo panel is 8 px taller at every resolution (for example 182x100 against
  182x92 at 1080). The pick-up history and the secondary rows move up 8 px with it. Scaling down to fit was rejected
  because it blurs (§2.4).
- **R2: the AMMO row is taller than the HP row** (32 against 24 at 1080). The two panels never shared a baseline, since
  the ammo panel already had the weapon strip, so nothing aligned is broken. If the human wants equal rows, the health
  row could adopt the same height (a separate request).
- **R3: icon ink is not necessarily centred in its 24x24 cell.** These are third-party CS-style icons. The geometry
  centres the cell (criterion 2 and the self-test). E4 measures the ink per weapon and records it. There is no
  per-icon correction, because one constant cannot fix four different pictures, and per-weapon offsets would be data
  for a later task if the human asks.
- **R4: A2's "gap about P12f's gap"** is read as the same rule (icon at the row start, numbers right-aligned, minimum gap
  `Pad`). With the weapon strip, the box is wider than the row, so the gap is larger, exactly as the "AMMO" label's gap
  was. The icon is not moved next to the numbers.
- **R5: `ReservedAmmoTop` gets a defaulted parameter** instead of a changed formula. That keeps P12f's two exact
  neighbour checks valid without editing them. The live callers pass the real icon height. `iAmmoIconMaxH` never
  shrinks (as `iHistoryGap`), so an icon-less custom weapon after a TF weapon still reserves 24 px. That is harmless.
- **R6: a missing sprite file must give handle 0.** The engine's `pfnSPR_Load` returns 0 when the load fails (§2.2).
  If an engine build ever returned a placeholder handle instead, the panel would draw that placeholder. E8 is the
  optional live check.
- **R7: the icon is additive.** On a bright background it washes out the same way the numbers do. This is the
  accepted P12a / P12f behaviour (edge case "bright and dark backgrounds").
- **R8: A8's font checks are kept, not replaced** (§7.1). They are about the font, not the panel, and they still pass.
- **R9: self-test growth.** The doubled `TestAmmoPanel` loop is pure arithmetic (about 1,000 layouts), so it costs
  nothing noticeable.
- **R10: icon art and files are third-party and dev-install only** (`scripts\import-dev-assets.bat`). A clean install
  without the import shows the A5 fallback, by design.
- **Aside (not part of this task):** the P12f folder has a stray file `p12f-hud-corner-panels/evidence$2` (a small
  PNG, apparently a mis-named screenshot). The developer may tell the product-owner. This design does not touch it.
