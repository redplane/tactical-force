# P12f implementation plan

Approval: the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session); the plan gate is treated as approved in advance. The existing-test change A9 (P12a `TestHealth` and `TestAmmo`) is pre-approved. No other existing test is changed.

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p12f-hud-corner-panels` from `tf-base-28`, PR #29 into `master`, tag `tf-base-29`:
  - new `client/hud_panels.{h,cpp}` (pure layout, 5x7 font table, scale rules), `client/hud_panels_draw.cpp` (small digits, box, text, slash, health and ammo panels), `client/hud_panels_selftest.cpp` (panel checks of `tf_hud_selftest`).
  - `client/hud_style.{h,cpp}`: remove `HealthContent`, `AmmoContent`, `HUD_DrawBackingBox` declaration; `client/hud_style_draw.cpp` deleted (its row loop is `HUD_DrawPanelBox`).
  - `client/health.cpp` (panel call, no `FillRGBA` divider), `client/ammo.cpp` (panel call, secondary row above the panel), `client/ammohistory.cpp` (`HistoryBase`), `client/ammo_secondary.cpp`, `client/hud.{h,cpp}` (`FindListSprite`, `HUD_PanelsVidInit` call), `client/CMakeLists.txt`.
  - `game_shared/weapons/tf_weapon_registry.{h,cpp}`: `hudName`.
  - `server/game.cpp`: `tf_test_hurt` (`TF_DEV_TESTS` only).
  - `TACTICAL_FORCE.md`: section "HUD corner panels (P12f)" and the P12a "Backing boxes" bullet.
- `hl` branch `features/p12f-hud-corner-panels`: bump `game/primext` to `tf-base-29`, this folder (description, design, plan, evidence).

## Test cases
- `tf_hud_selftest`: the 28 unchanged P12a checks plus 53 new ones (`TestPanelScale`, `TestDigitRatio`, `TestFont`, `TestHealthPanel`, `TestNoDivider`, `TestAmmoPanel`, `TestNeighbours`, `TestWeaponNames`), design 7.2.
- Smoke runs E1 to E14 of design 7.3; see `evidence/README.md` for what was and was not run.

## Existing tests touched
P12a `TestHealth` (2 checks) and `TestAmmo` (4 checks) in `hud_style_selftest.cpp`, replaced (A9, approved). Nothing else.

## Database impact: none. New environment variables: none.
