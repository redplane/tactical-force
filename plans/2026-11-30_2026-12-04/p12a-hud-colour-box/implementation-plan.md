# P12a implementation plan

Approval: the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session); the plan gate is treated as approved in advance.

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p12a-hud-colour-box` from `tf-base-24` (P12b already merged, so no `TACTICAL_FORCE.md` overlap), PR into `master`, tag `tf-base-25`:
  - new `client/hud_style.{h,cpp}` (pure colour revision rule and box geometry), `client/hud_style_draw.cpp` (`HUD_DrawBackingBox`, `pfnFillRGBABlend`), `client/hud_style_selftest.cpp` (`tf_hud_selftest`, `TF_DEV_TESTS`); `client/CMakeLists.txt` lists them.
  - `client/hud_msg.cpp` (defaults "235", `tf_hud_color_rev`, concussion icon), `client/hud_redraw.cpp` (one-time reset on the first redraw), `client/hud.h` / `hud.cpp` (`m_pCvarColorRev`, drop `RGB_YELLOWISH`, register the self-test), `client/health.cpp` (box, no read-out while dead), `client/ammo.cpp` (box), `client/scoreboard.cpp`, `client/motd.cpp`, `client/death.cpp` (`TF_NoTeamColor`), `client/statusbar.cpp`.
  - `TACTICAL_FORCE.md`: section "Soft-white HUD and backing boxes (P12a)".
- `hl` branch `features/p12a-hud-colour-box`: bump `game/primext` to `tf-base-25`, this plan, `evidence/`, and the product-owner / architect planning edits (p12a, p12c, p12d, p12e folders, goal.md, features.md, architecture.md, p9-minimap/description.txt).

## Test cases
- `tf_hud_selftest` (34 checks): defaults, `NeedsColorReset`, `Pad`, `CornerRadius`, `Union`, `BoxAround`, `HealthContent`, `AmmoContent`, `Row`, `RowGrey`, per design 7.2.
- Smoke runs E1 to E9 of design 7.3; see `evidence/README.md` for what was and was not run.

## Existing tests touched: none. Database impact: none. New environment variables: none (new archived game cvar `tf_hud_color_rev`).

## Judgement calls on the design's open readings
- R1: implemented as designed: the health read-out and its box are hidden while dead (HL showed 0). One guard in `CHudHealth::Draw` if the human wants it back.
- R2: kept the design constants (grey 96 to 32, alpha 153); readable on dark, mid and brightened scenes, no pure white wall reproduced (see evidence README).
