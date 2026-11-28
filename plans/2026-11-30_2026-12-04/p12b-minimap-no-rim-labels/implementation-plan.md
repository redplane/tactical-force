# P12b implementation plan

Approval: the human said "just do, I only care about the final result" (2026-11-29, relayed by the main session); the plan gate is treated as approved in advance.

## Changes
- Fork `redplane/PrimeXT`, branch `tf/p12b-minimap-no-rim-labels` from `tf-base-23`, PR into `master`, tag `tf-base-24`:
  - `client/hud_minimap.cpp`: delete the N/E/S/W backing-disc loop and the letters array and loop in `Minimap_DrawImpl`; update comments as in architecture-design section 4.
  - `TACTICAL_FORCE.md`: HUD line no longer lists N/E/S/W; P12b note.
- `hl` branch `features/p12b-minimap-no-rim-labels`: bump `game/primext` to `tf-base-24`, add this plan and `evidence/`.

## Tests
- No new self-test (pure deletion of draw calls, design 8.2). Existing `tf_minimap_selftest` and `tf_weapons_selftest` run unchanged in a `TF_DEV_TESTS` build.
- Smoke: E2 to E6 per the design; see `evidence/README.md` for what was and was not run.

## Existing tests touched: none. Database impact: none. New environment variables: none.
