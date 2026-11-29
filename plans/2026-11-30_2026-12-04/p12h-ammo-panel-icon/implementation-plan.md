# P12h implementation plan

Approval: the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session); this plan's approval gate is treated as approved in advance. Approved existing-test changes: the P12f `TestAmmoPanel` label-geometry checks listed in `architecture-design.md` 7.1, and (human requirement 2, below) the exact ammo-panel sizes. Nothing else was changed in an existing test except the `TestNeighbours` ReservedAmmoTop exact values, which follow from requirement 2 (reported in the PR and evidence README).

## Human requirements added during the task (2026-11-29, relayed by the main session)
1. **Smooth slash.** "the slash looks a bit jittery. Make it smooth." Found: the slash was a 4x8 stair-step bitmap drawn at scale 2 (2 px steps every 4 rows), brighter and heavier than the digit strokes. Its position was already stable (see test). Fix: `SlashCoverage`, an anti-aliased diagonal.
2. **Compact panel.** "The ammo panel is too big; I want it to be small as before." `kDrawWeaponStrip = false` (strip code kept), one row, pick-up history and secondary rows follow (`ReservedAmmoTop`). The icon is **not scaled** (decision: scaling needs an unverified filtered TriAPI quad and risks blur; the design's no-scale rule stays). Row height = `max(digitH, iconH) + 2 RowPad`.
3. **Icon centred on its ink.** "The .45 ACP ammo icon is drawn at the bottom of the ammo bar." (design R3). The `ammo` rect of each `weapon_*.txt` is trimmed to the ink rows measured in the `.spr` (USP 96 80 24 15, Colt 24 73 24 21, AWP 24 97 24 23, M3 0 73 24 22), so the layout centres the ink. The panel height follows the icon.

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p12h-ammo-panel-icon` from `tf-base-30`, tag `tf-base-31`:
  `client/hud_panels.{h,cpp}` (AmmoInput icon fields, `AmmoLayout::icon`, no label, `ReservedAmmoTop` 3rd arg, `SlashCoverage`, `kDrawWeaponStrip=false`), `client/hud_panels_draw.cpp` (icon draw, AA slash, log field), `client/ammohistory.{h,cpp}`, `client/ammo.cpp`, `client/ammo_secondary.cpp` (`iAmmoIconMaxH`), `client/hud_panels_selftest.cpp`, `TACTICAL_FORCE.md`.
- `hl` branch `features/p12h-ammo-panel-icon`: gitlink bump, `content/tactical-force/sprites/weapon_{hkusp,coltpython,awp,m3}.txt` (trimmed `ammo` rects), this folder, the P12f description change note, removal of the stray `p12f-hud-corner-panels/evidence$2`.

## Test cases (`tf_hud_selftest`, 81 -> 105)
- `TestAmmoPanel`: loop doubled with icon 0/24; renamed and updated exact sizes.
- `TestAmmoIcon`: centred, inside, left of numbers, gap = Pad, at box.x+Pad, row growth, no label, fallback (0,0)/(24,0)/(0,24)/(-1,24), margins, exact rects, ReservedAmmoTop, hud_scale 2.
- `TestAmmoIconInk`: the four ink rects centred within 1 px at 720/1080/1440; live rects equal the trimmed rects.
- `TestSlash`: coverage range, symmetry, no empty row, centre moves less than 0.5 px per row, thickness 1.5 to 2.1 px, slash x independent of clip and reserve values.

## Existing tests touched
P12f `TestAmmoPanel` checks of design 7.1 (approved); exact box sizes (requirement 2); `TestNeighbours` "ReservedAmmoTop and history base exact" (two checks, new values, follow from requirement 2). No other.

## Database impact: none. New environment variables: none.
