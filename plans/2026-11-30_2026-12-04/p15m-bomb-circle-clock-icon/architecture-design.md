# P15m - bomb icon in a circle, clock icon in the frame, same background as HP / AMMO: architecture design (only what changes)

- **Task:** P15m (HUD follow-up of P15l / F15.10). Fork branch `tf/p15k-bomb-circle-clock-icon` from `tf-base-122`, tag `tf-base-123`; hl branch `features/p15k-bomb-circle-clock-icon`.
- **Reference:** the approved proposal (`.tools/bombicon-proposal/`, `mock.py`). H = the frame height (`LayoutClock().box.h`, 45 px at 1600x900, the proposal drew 46).
- Client only (no server, no message, no cvar). Multiplayer bomb defuse only: both pieces are drawn by elements that already return early outside `m_tfMode == 1`.

## D1. One layout, pure (`hud_panels::LayoutClock`)
`ClockLayout` gains `icon`, `circle`, `pad`, `iconGap`; every value is a ratio of H (the proposal's pixels at H = 46, scaled with H and rounded):
| Value | Rule | 1600x900 |
|---|---|---|
| clock icon | square, `kClockIconOfH` = 0.50 H, vertically centred on the frame | 23 |
| left pad / right pad | `kClockPadAtRef` 10 x H / 46 | 10 |
| icon to digits | `kClockIconGapAtRef` 7 x H / 46 | 7 |
| frame width | pad + icon + gap + 4 digits + colon + pad, centred on the screen | |
| bomb circle | diameter `kCircleOfH` = 1.00 H, same top as the frame (vertically centred), `kCircleGapOfH` = 0.12 H left of the frame | 45, gap 5 |
The digit cells, colon and the frame's bottom margin / radius are unchanged.

## D2. Bomb glyph in the circle (`tf_bomb_notify::PlaceInCircle`)
Replaces `PlaceBeside` (and `kIconGapOfFrame`). The canvas rectangle is scaled so the **ink bounding box of the TGA** is `kIconInkOfFrame` = 0.60 of H high (P15l: 0.80) and the centre of that ink box is the circle centre, x and y. The ink box is the alpha > 0 box of `gfx/icons/bomb_notification.tga`: x 80..173, y 22..105 (94 x 84, centre 127, 64); P15l used the alpha > 127 box (centre 126.5, 64.5). A self-test reads the TGA and compares it with the constants (skipped, and logged, when the asset is not installed: it is never committed). Pulse, fades, bands, hide rules are untouched (`Pulse`, `PulseAfterHide`, `BandColour`).

## D3. The circle: the HP / AMMO box code with a radius of half its size
Choice: **neither a new baked texture nor a polygon fan**. `HUD_DrawPanelBox` already draws a rounded box as one quad per pixel row (grey from `hud_style::RowGrey`, alpha from the shared ramp texture at `kBoxAlpha`, the corner span and anti-aliased edge pixel from `hud_style::Row`). A circle is that box with `w == h` and `radius == h / 2`, so `HUD_DrawBombCircle` calls `HUD_DrawPanelBox( circle, "bomb", D / 2 )`: the same gradient, the same alpha and the same constants by construction, nothing copied, and no per-alpha texture copies (the circle is solid; only the glyph needs the baked alpha levels of P15g). The pulse stays on the glyph.
Visibility (`CHudBombNotify::Draw`): the circle is drawn while the bomb is planted (`m_active`, from the plant, also during the first second before the first pulse) and, after a defuse / explosion / round end, only while the pulse that was running finishes its fade-out (`look.visible`); with no pulse running it hides at once. The dev override (`tf_dev_bomb_notify`) draws it too.

## D4. The clock icon (`hud_bake::BakeClockIcon`)
Drawn in code (no asset, nothing third-party): a ring, a minute hand up (0.30 d), an hour hand right (0.22 d), a centre dot, stroke `round( 0.12 d )` (>= 2), exactly the proposal's `clock_icon`, with 4 x 4 supersampling; baked as a grey-coverage RGBA like the digits and drawn by `DrawGlyph` additive and tinted with the **same r, g, b as the digits** (`HUD_DrawClockPanel( text, r, g, b )`: white normally, red in the last 10 s, blue-grey in the freeze), so it follows the digits for round time and bomb time alike.

## D5. Why the frame looked darker than HP / AMMO (human item 4)
Investigation in the implementation plan (evidence section). The drawing path, constants and the blend are the same function for HP, AMMO and the frame (`HUD_DrawPanelBox`, `kBoxAlpha`, the shared alpha ramp); the finding and the fix (if one is needed) are recorded there.

## Existing tests touched
`tf_bomb_selftest` `TestClockLayoutAndIcon`: P15l's `PlaceBeside` assertions (glyph 80 % of H, left of the frame) describe the replaced behaviour and are rewritten for the new layout (the circle, the 60 % glyph, the clock icon, the frame width). The rest of P15l's tests are untouched.

## Out of scope
Server rules, the round clock's timing and text, the TFBomb message, other game modes, the top-centre P15g position.
