# P14s — Radar: opaque background, thicker grey-gradient border, no rim ticks: implementation plan

- **Task:** P14s, feature F12.18. Inputs: `description.txt` (confirmed 2026-12-02), `architecture-design.md` (READY, Q1-Q7
  resolved by the human on 2026-12-02). This plan follows them without redesign.
- **Phase:** IMPLEMENTED (plan approved by the human, 2026-12-02). Fork PR redplane/PrimeXT#103 merged, tag `tf-base-102`; hl PR bumps the gitlink.
- **Author:** developer agent, 2026-12-02.

## 1. Branch / PR plan (in this order)

1. Fork `redplane/PrimeXT`: branch `tf/p14s-radar-background-border` from tag `tf-base-101` (re-check the latest `tf-base-N`
   when starting; the fork may have moved). PR into the fork's `master`, ready for review, merge commit after the tests pass,
   tag `tf-base-102` (or next N+1).
2. `hl`: branch `features/p14s-radar-background-border` from `main`. It bumps the `game/primext` gitlink to the new tag and
   adds `plans/2026-11-30_2026-12-04/p14s-radar-background-border/evidence/` (cropped PNGs + logs + README only). PR into
   `main`, ready for review.
3. Work happens in a git worktree with its own `dist` (never the user's `dist\x64`; never kill the user's game). Both builds
   (real, test) are made from the worktree.

No backported upstream fix, so no `Backport-of:` trailer. Commit messages end with the Co-Authored-By line.

## 2. Changes (exact paths, all under `game/primext/` unless noted)

| File | Change |
| --- | --- |
| `client/hud_style.h` | Declare `float GradientGrey( float t );` (t clamped to [0,1]; 0 -> `kTopGrey` 96, 1 -> `kBottomGrey` 32). |
| `client/hud_style.cpp` | Implement `GradientGrey` = `kTopGrey + ( kBottomGrey - kTopGrey ) * clamp( t )`. Re-express `RowGrey( row, height )` as `RoundI( GradientGrey(( row + 0.5f ) / height ))` clamped to [kBottomGrey, kTopGrey]; same contract (height 1 case kept). `HUD_DrawPanelBox` is untouched. |
| `client/minimap_markers.h` | In `namespace MinimapMath` add the constants (`kMarginPx`, `kBorderAt1080`, `kMinBorderPx`, `kBorderOverlapPx`, `kPinGapPx`, `kRadarBgR/G/B`, `kRadarBgAlpha`), `struct RadarLayout`, and `Diameter`, `BorderWidth`, `Layout`, `BorderGreyAt` exactly as in architecture section 5. |
| `client/minimap_markers.cpp` | Implement them; `#include "hud_style.h"`. `BorderGreyAt` calls `hud_style::GradientGrey( ( y - ( cy - ringOuter )) / ( 2 * ringOuter ))` and scales to 0..255 (it returns the grey itself, 0..255; the draw divides by 255). `PinToRim` unchanged. |
| `client/hud_minimap.cpp` | (a) Layout (diameter, centre, ring radii, border width) via `MinimapMath::Diameter/BorderWidth/Layout`; delete `MARGIN_PX`, `RIM_WIDTH`. (b) New `Tri_FillDisc( cx, cy, r, rgb )`: `TRI_TRIANGLE_FAN`, 96 segments, `g_hWhite`, `kRenderTransTexture`, alpha 1.0, drawn first. (c) Map fan, view cone unchanged. (d) New `Tri_GradientRing( const RadarLayout & )`: `TRI_TRIANGLE_STRIP` from `ringInner` to `ringOuter`, bound to the cached `g_hBorder` profile texture (`MakeLineProfile`, width `borderPx`, 1.2 px feather each side); per-vertex colour `Color4f( g, g, g, 1.0 )`, `g = BorderGreyAt( L, vertexY ) / 255`. (e) Delete the 24-tick loop, `Tri_RadialQuad`, both `Tri_SoftRing` calls, `Tri_SoftRing`, `g_hLine3`, `g_hLine5`. (f) `g_hBorder` + `g_iBorderPx`: rebuilt when `borderPx` changes (resolution change, dev cvar), freed in `BuildMasks` / `VidInit` like the cone wedge. (g) `Con_DPrintf( "TFMINIMAP style diameter=%.0f border=%d ringInner=%.1f ringOuter=%.1f centre=%.1f bg=%d,%d,%d screen=%dx%d\n", ... )` when the layout changes (both builds). (h) Under `#ifdef TF_DEV_TESTS` only: register and read `tf_dev_radar_border` (int px; 0 = constant rule; clamped to >= 1 and a sane upper bound so the radar stays on screen) and `tf_dev_radar_bg` (`"r g b"` string, empty = constant); the real build reads the constants only. Pinned markers keep margin `radius + kPinGapPx`. |
| `client/minimap_selftest.cpp` | New `TestRadarStyle`, registered in `tf_minimap_selftest` (test build only). |
| `client/hud_style_selftest.cpp` | New `TestGradientGrey`, registered in `tf_hud_selftest` (test build only). |
| `TACTICAL_FORCE.md` | Minimap section: opaque background, one grey-gradient ring shared with the HUD panels (`hud_style::GradientGrey`), no rim ticks (P14s); the two dev cvars in the test-build list; the `TFMINIMAP style` log line. |

No CMake change (no new source file), no shader change, no engine change, no FGD change (no weapon), no back-weapon or
ground data file (no weapon), no network message change.

hl repo: `game/primext` gitlink; `plans/.../p14s-radar-background-border/implementation-plan.md` (this file) and `evidence/`.
`features.md` F12.18 is the product-owner's (already present as an uncommitted edit in the working tree; I will not touch it,
and will ask that it is committed with the hl PR or before).

## 3. Test cases (all under `#ifdef TF_DEV_TESTS`, new checks only)

Self-test output goes to the log as `TFTEST ... PASS/FAIL` lines in the style of the neighbouring tests.

`TestGradientGrey` in `client/hud_style_selftest.cpp`:
1. `GradientGrey( 0 ) == 96`, `( 1 ) == 32`, `( 0.5 ) == 64` (tolerance 0.001).
2. Clamp branches: `GradientGrey( -1 ) == 96` and `GradientGrey( 2 ) == 32`.
3. Monotonic non-increasing over 101 samples of t in [0, 1].
4. Parity with `RowGrey`: heights 1, 2, 40, 108, 1080, every row: `RowGrey( r, h ) == clamp( round( GradientGrey(( r + 0.5 ) / h )))`.

`TestRadarStyle` in `client/minimap_selftest.cpp`:
1. `BorderWidth`: 720 -> 7, 900 -> 8, 1080 -> 10, 1440 -> 13; 200 -> 4 and 0 -> 4 (minimum branch); `BorderWidth( 900 ) > 5`.
2. `Diameter`: cvar 0 at 900 -> 216 (default branch); 50 -> 128 (lower bound); 999 -> 480 (upper bound); 300 -> 300.
3. `Layout` for heights 720/900/1080/1440 x diameters 128 / default / 480: `ringInner == R - 1`; `ringOuter - ringInner == borderPx`;
   `cx == cy`; `cx - ringOuter >= kMarginPx`; `cx + ringOuter` inside a 16:9 width of that height; the largest pinned marker
   (objective, drawn radius 9, pin radius 8) ends inside `ringInner` (`R - ( 8 + kPinGapPx ) + 9 <= ringInner`).
4. `BorderGreyAt`: `cy - ringOuter` -> 96; `cy + ringOuter` -> 32; `cy` -> 64 (+-0.5); monotonic down the ring; equals
   `hud_style::GradientGrey` for the same t (shared-code check).
5. Background: `kRadarBgAlpha == 255`; `kRadarBg{R,G,B} == 10,15,23`.

Branch coverage: both clamp ends of `GradientGrey`, `BorderWidth` minimum clamp and scaling, `Diameter` default / low / high /
pass-through, `RowGrey` height-1 path. No exceptions exist in this code, so no exception tests.
The pure functions are in both builds; the tests run in the test build (that is where self-tests live by project rule).
The drawing code (fan, ring, texture) is GL and not unit-testable; it is covered by the screenshot evidence below.

**Existing tests touched: none.** The `RowGrey` checks (`hud_style_selftest.cpp` ~110-120), the `PinToRim` checks and the other
48 minimap checks must pass unchanged. If any needs a change, I stop and go back to the human.

## 4. Verify

- `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both clean (no new warnings; deleted statics leave no
  unused-function warnings). No lint step exists.
- `tf_minimap_selftest` and `tf_hud_selftest`: all PASS, old and new checks (log kept as `evidence/E1-selftests.txt`).
- Coverage: no coverage tool exists in this project; branches are listed in section 3.
- Database impact: none (no database, no DB diagram). Environment variables: none (the two cvars are test-build-only and are
  listed in `TACTICAL_FORCE.md`, not in a README env table).

## 5. Evidence plan

All runs: `scripts\run.bat x64 ...` (1600x900 window, `developer 1`), from the worktree's own dist. Test build with
`TF_EXPECT_KIND=test`. Full screenshots stay git-ignored in `.tools/p14s/`; only cropped PNGs go to `evidence/`.

| ID | Shot / log | Build |
| --- | --- | --- |
| E1 | `E1-selftests.txt`: `tf_minimap_selftest`, `tf_hud_selftest` all PASS; `TFMINIMAP style` log line | test |
| E2 | Before (current `tf-base-101`) vs after, same map and spot (`de_crossfire`, as P12b), top-left crops: rotating (`tf_minimap_rotate` on) | test |
| E3 | Same, north-up | test |
| E4 | Radar over a bright background (sky / sand) and over a dark one | test |
| E5 | A spot showing void / outside the map, also with `tf_minimap_alpha 0.2` (opaque proof) | test |
| E6 | Frame with radar and HP panel together; side-by-side crop of ring top/bottom vs panel top/bottom rows (gradient comparison) | test |
| E7 | `TF_WINDOW_SIZE=1280x720` and `1920x1080` after-shots (border 7 px / 10 px, log line shows the values) | test |
| E8 | `tf_dev_radar_border` / `tf_dev_radar_bg` change the ring and background live (two shots) | test |
| E9 | Real build: 1600x900 after-shots rotating, north-up, void spot; `tf_dev_radar_*`, `tf_minimap_selftest`, `tf_hud_selftest` report unknown command | real |
| E10 | Smoke logs: single-player and listen server `+maxplayers 4` with a second client, radar on both, no `Host_Error` (test and real) | both |

Per project memory, I compare every screenshot side by side with the before shot and the HP panel before reporting it as
done. `evidence/README.md` indexes the files and states what each proves against the acceptance criteria 1-8. Ring edges
(anti-aliasing), the 1 px overlap with the map fan, and pinned markers staying inside the ring are checked on zoomed crops.

## 6. Risks and notes (no decision needed unless the human disagrees)

- Engine TriAPI ignores vertex alpha (P12k finding), so the ring opacity comes from alpha 1.0 plus the profile texture; the
  per-vertex grey is RGB only. The plan relies on Gouraud colour interpolation being linear across the strip; E6 verifies it.
- The ring is a strip with vertices only at the inner and outer radius, one pair per segment; with 96 segments the vertical
  grey interpolation between vertices is close to the true linear-in-y ramp. If E6 shows banding at the ring's left/right,
  I will raise the segment count for the ring (internal, no contract change) and note it.
- Dev cvar bounds (`tf_dev_radar_border`): clamped so `cx - ringOuter >= kMarginPx` still holds; stated here as an
  implementation detail, not a design change.
- `features.md` is modified but uncommitted in the main tree (product-owner's F12.18 edit); it is not part of my branch
  unless told otherwise.

## 7. Needs from the human

Nothing blocking. Approve this plan and I start Phase 2.

## 8. Implementation notes (added after the work)

- Implemented exactly as planned; no design change. 96 ring segments gave no visible banding (E6), so the segment count was not raised.
- `BorderGreyAt` returns the grey in 0..255 units (32..96 range), the ring colour is that value / 255.
- Evidence runs used `xash3d.exe` with the exact `run.bat` flags (windowed, `-width/-height`, `-dev 2 -log`), launched from a script so the
  "before" build (`tf-base-101` test build, own copy `dist-before\`) and the "after" build could run the same cfg; both dists are inside the
  worktree (`hl-p14s`), never the user's `distd`. Process kills were limited to the worktree's own xash3d processes (none needed).
- Dark background evidence = the spawn room of `de_dust2_cz` (dim); bright = looking at the sky; void = `tf_dev_setpos` outside the map (test) and
  flying out with `noclip` (real build, `E9b`).
- Existing tests touched: none. Self-tests: `tf_minimap_selftest` 59/0 (48 old + 11 new), `tf_hud_selftest` 151/0.
- Files in the hl PR: `game/primext` gitlink (tf-base-102), `plans/.../p14s-radar-background-border/` (description, design, this plan, `evidence/`),
  `plans/2026-11-30_2026-12-04/features.md` (F12.18, the product-owner's edit).
