# P14t - Radar: bomb-site letter centred in its circle: implementation plan

- **Task:** P14t, feature F12.19. Inputs: `description.txt` (CONFIRMED 2026-12-02), `architecture-design.md` (READY).
  Followed without redesign. Scope: centre the letter of objective badges only; the height arrow is unchanged.
- **Phase:** plan written to disk 2026-12-02; approved by the human (relayed by the coordinator) after the file existed; implemented (results in `evidence/README.md`).
- **Author:** developer agent, 2026-12-02.

## 1. Branch / PR plan

1. Fork `redplane/PrimeXT`: branch `tf/p14t-radar-bombsite-markers` from `tf-base-102` (latest tag, checked 2026-12-02;
   re-check at start). PR into `master`, merge commit after tests pass, tag `tf-base-103` (or next free).
2. `hl`: branch `features/p14t-radar-bombsite-markers` from `origin/main` (the user's local main is behind and is not touched).
   PR contains: gitlink bump, the p14t task folder (description, design, this plan, `evidence/`), and `features.md` with the
   F12.19 edit (copied from the main tree's uncommitted diff; diffed against origin/main first).
3. Worktree `D:\big-projects\hl-p14t` with its own `dist`. `scripts\run.bat` resolves ROOT from its own location, so the
   worktree's `run.bat` launches the worktree's dist (never the user's `dist\x64`). Evidence runs use `run.bat` at 1600x900
   (`TF_WINDOW_SIZE=WxH` for other sizes). I only stop processes I started, by PID.

## 2. Changes (under `game/primext/`)

| File | Change |
| --- | --- |
| `client/hud_font_metrics.h` (new) | `namespace hud_font`: `QFontView`, `ParseQFont`, `InkBox`, `GlyphInk`, `MatchesEngine`, `GlyphPlacement`, `CentreGlyph`, `CInkCache`, `g_InkCache` (both builds). |
| `client/hud_font_metrics.cpp` (new) | Implementation; font candidates `creditsfont_<con_charset>.fnt`, then `gfx/creditsfont.fnt`; first that `MatchesEngine`. One `TFMINIMAP badge font ...` log line per load. |
| `client/CMakeLists.txt` | add the new source next to `minimap_markers.cpp`. |
| `client/hud_minimap.cpp` | objective badge circles and chevron at the snapped ink centre; letter drawn at integer `drawX/drawY`; delete `DrawCenteredString`/`StringWidth`; `VidInit` resets the cache. Chevron rule (`dz > 96`) and `Tri_Chevron` untouched. |
| `client/minimap_selftest.cpp` | `TestGlyphCentre`, `TestBadgeLiveFont` under `#ifdef TF_DEV_TESTS`. |
| `TACTICAL_FORCE.md` | radar section: badge letter centring rule. |

No engine, FGD, weapon-data, cvar, network, database or environment-variable change.

## 3. Test cases (test build only; no existing test changes)

`TestGlyphCentre` (synthetic `qfont_t` buffers): `ParseQFont` valid (1.1.0.0 and old 256-wide), NULL, size 0, truncated header,
truncated pixels, missing palette, bad numcolors (768 accepted), cell outside texture; `GlyphInk` box, empty glyph, brightness
threshold, no read of neighbour cell; `CentreGlyph` symmetric/asymmetric ink at fractional centres, scales 1/1.5/2, round-to-nearest,
fallback when ink invalid; `MatchesEngine` equal / width off / height off; pin check (0.5 px move still inside ring, chevron offset
exactly `radius + 4`, 0 vertical).
`TestBadgeLiveFont`: engine font matched, A and B ink valid and inside cell, placement within 0.5 px of (sx, sy) for fractions 0/.25/.5.

## 4. Evidence (`evidence/`)

E1 self-test logs and the `TFMINIMAP badge font` line; E2 rotating and north-up, different level (arrow kept), before (tf-base-102 dist)
vs after side by side; E3 same level and rim-pinned; E4 8x crops with measured ink-centre offset at 1600x900, 1280x720, 1920x1080;
E5 real build; E6 smoke logs (single-player, listen server `+maxplayers 4` with a second client, both builds, no `Host_Error`).
`evidence/README.md` maps files to criteria. If `de_dust2_cz` has no `info_tf_objective`, D5 is covered by the unit check.
