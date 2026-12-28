# P15cm.10 implementation plan: two failing client self-tests

No approval gate (the human: "Fix the issues", "I only care about the final result").

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cm10-client-selftest-fixes` from `tf-base-413`, PR into `master`, tag the next free `tf-base-N` (re-checked with `git ls-remote --tags` right before tagging).
- hl: `features/p15cm10-client-selftest-fixes`, merge origin/main, bump the `game/primext` gitlink, plus this folder.

## Findings (details in evidence.md)
1. `tf_hud_texture_selftest` (2 failed): not a game bug. The hook `TF_HudPanels_TestEnsure` ("the redraw path") only rebuilds the eager
   glyphs. The lazy glyphs (clock colon, clock icon, fire-mode bullet, ammo icons) are rebuilt by their own draw function, whose first
   step is `Live()` (nulls a handle whose slot another texture took). In a team round that has drawn the round clock these glyphs exist,
   so after the forced map change the audit finds `*tfhud_colon` / `*tfhud_clockicon` set on slots now named `*tftest_map..`. In the real
   game the draw function runs `Live()` first, so none of them is ever freed or drawn stale. Fix (test hook, test build only): the hook runs
   that same first step on every glyph. The audit and the three checks are unchanged.
2. `tf_player_anim_selftest` (1 failed, P13j2 m4a1 standing idle gap 1.05 u, limit 0 to 1.0): the same 1.05 on tf-base-171 (the task that
   added the M4A1), 240, 301 and 413, so no code change caused it. The installed `p_m4a1.mdl` is the human's own file (TF_SKINS_DIR, not hash
   pinned), rebuilt on 2026-12-19 (attachment fix), after the row was tuned on 2026-12-08. The row `weapon_m4a1.json` is re-fitted with the
   documented tool `tf_dev_backweapon_fit m4a1 0.85 save`. The test is not touched.

## Changes
- `game/primext/client/hud_panels_draw.cpp`: `TF_HudPanels_TestEnsure` (inside `#ifdef TF_DEV_TESTS`) runs `Live()` on every glyph.
- `content/tactical-force/data/weapons/weapon_m4a1.json`: back row re-fitted (data file, listed in the PR).
- `plans/2026-12-28_2027-01-01/p15cm10-client-selftest-fixes/`: description, this plan, evidence.
- No FGD change (no weapon added), no new environment variable, no database.

## Tests
- Both suites at 0 failed; all other `tf_*_selftest` commands re-run (test build, de_dust2_cz); real-build smoke `scripts\smoke-map.bat` + logcheck.
- Existing tests touched: none edited (a hook used by `tf_hud_texture_selftest` changes, not its checks).
