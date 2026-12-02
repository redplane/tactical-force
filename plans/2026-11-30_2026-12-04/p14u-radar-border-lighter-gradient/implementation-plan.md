# P14u - Radar: lighter, translucent, thinner grey-gradient border: implementation plan

- **Task:** P14u, feature F12.20. Inputs: `description.txt` (CONFIRMED 2026-12-02), `architecture-design.md` (READY).
  Followed without redesign. Scope: the radar ring only (200 -> 128 grey, 45 % opacity from the texture alpha, 7.5 px at
  1080 lines); the HP/Ammo panels and the opaque background disc are unchanged.
- **Phase:** plan approved by the human 2026-12-02 (relayed by the coordinator) after the file existed on disk; implemented (results in `evidence/README.md`).
- **Author:** developer agent, 2026-12-02.

## 1. Branch / PR plan

1. Worktree `D:\big-projects\hl-p14t` (reused; local git identity already set there and in its `game/primext`; no other
   git config touched). Own `dist`; `scripts\run.bat` resolves its root from its own location, so evidence runs never
   touch the user's `dist\x64`. I stop only processes I started, by PID.
2. Fork `redplane/PrimeXT`: branch `tf/p14u-radar-border-lighter-gradient` from `tf-base-103` (latest tag, re-checked at
   start). PR into `master`, merge commit after the tests pass, tag `tf-base-104` (or next free).
3. `hl`: branch `features/p14u-radar-border-lighter-gradient` from `origin/main` (checked out in the worktree). The PR
   contains: the `game/primext` gitlink bump, the p14u task folder (description, design, this plan, `evidence/`) and
   `features.md` with the F12.20 edit, copied from the main tree's uncommitted diff (diffed against origin/main first; the
   main tree is not modified).
4. The commit and PR bodies carry the attribution lines from the system reminder.

## 2. Changes (under `game/primext/`, fork)

| File | Change |
| --- | --- |
| `client/hud_style.h`, `client/hud_style.cpp` | `struct GreyRamp { float top, bottom; }`, `constexpr kPanelRamp = { kTopGrey, kBottomGrey }` (96, 32), `GradientGrey( t, ramp = kPanelRamp )`; same clamp and NaN rule. `RowGrey` and the panels untouched (default argument). |
| `client/minimap_markers.h`, `.cpp` | `kBorderAt1080 7.5f`, `kMinBorderPx 3`, `kBorderOverlapPx 0.0f`, `kFeatherPx 1.2f` (moved from `FEATHER_PX`), `kRingRamp {200,128}`, `kRingOpacity 0.45f`; `BorderGreyAt( L, y, ramp = kRingRamp )`; new `RingProfileAlpha( distFromOuterPx, borderPx, opacity )`. `Layout` keeps `cx = cy = kMarginPx + R + borderPx` and gets `ringInner = R`. |
| `client/hud_minimap.cpp` | shared rim cos/sin table used by `Tri_FillDisc`, the map fan and `Tri_GradientRing` (bit-identical inner ring vertices and disc rim); `MakeLineProfile` replaced by `MakeRingProfile( name, widthPx, opacity )` (RGB 255, alpha = 255 x `RingProfileAlpha`, one-sided outer feather), texture `*minimap_ring`, cache key `g_iBorderPx` + `g_iBorderAlpha`; `Tri_GradientRing( L, ramp, opacity )` with `Color4f( g, g, g, 1 )` (opacity never through vertex alpha: the TriAPI forces alpha 1); `FEATHER_PX` -> `MinimapMath::kFeatherPx`; style log line gains `grey=200..128 alpha=45` before `screen=` and in its change key; test build only: `tf_dev_radar_grey "<top> <bottom> [alpha%]"` (`sscanf "%d %d %d"`; 2 -> greys, 3 -> greys + alpha; greys clamped 0..255, alpha 0..100; any other result -> constants). `tf_dev_radar_border` unchanged. |
| `client/minimap_selftest.cpp`, `client/hud_style_selftest.cpp` | section 3. |
| `TACTICAL_FORCE.md` (keep CRLF; checked with `file`) | "Radar look": ring 200 -> 128 at 45 % (panels keep 96 -> 32, background opaque), 7.5 px at 1080 lines (6 px at 900), minimum 3 px, ring starts at the disc edge, opacity from the texture alpha because the TriAPI ignores vertex alpha, `tf_dev_radar_grey` in the test-build list, new log fields. |

No engine, CMake, FGD, weapon-data, network, database or environment-variable change; no new source file; no new player
cvar. Rim check: the ring is `MakeLineProfile`'s only caller (re-verified by grep before removing it).
Fallback (design 4.4): a 1 px background-colour anti-aliasing skirt under the ring, added only if the 2x crops show
stair-steps on the disc/ring edge, and recorded in the evidence README.

## 3. Test cases (test build, `#ifdef TF_DEV_TESTS`)

`hud_style_selftest.cpp`, extend `TestGradientGrey` (existing checks unchanged):
- `GradientGrey( t ) == GradientGrey( t, kPanelRamp )` for 101 samples;
- ramp `{200,128}`: t 0 -> 200, 1 -> 128, 0.5 -> 164; -1 -> 200, 2 -> 128, NaN -> 200;
- inverted ramp `{32,96}`: 0 -> 32, 1 -> 96.

`minimap_selftest.cpp`, `TestRadarStyle`:
- **Existing checks that change (approved by the human, D7 / Q5)**, six:
  1. `BorderWidth` 720/900/1080/1440: 7/8/10/13 -> 5/6/8/10;
  2. minimum 4 -> `BorderWidth( 200 ) == 3 && BorderWidth( 0 ) == 3`;
  3. "thicker than the old 5 px outline" -> `BorderWidth( 900 ) == 6` and `* 4 == 8 * 3` (25 % thinner than P14s);
  4. Layout `ringInner == R - 1` -> `ringInner == R`; plus `ringOuter - ringInner == borderPx`, `cx == cy`,
     `cx - ringOuter == kMarginPx`; the pinned-objective check unchanged and still passing;
  5. `BorderGreyAt` 96/64/32 -> 200/164/128;
  6. `BorderGreyAt == GradientGrey( t )` -> `== GradientGrey( t, kRingRamp )`.
- New: ring lighter than the panels at both ends, lighter at the top, within 0..255; explicit ramp honoured
  (`{10,250}` -> 10 / 250 top / bottom).
- New `RingProfileAlpha`: body `( 3, 6, .45 ) == .45`; inner edge `( 6, 6, .45 ) == .45`; feather `( .6, 6, .45 ) == .225`,
  `( 1.2, 6, .45 ) == .45`; `d <= 0` -> 0; `d > borderPx` -> 0; opacity clamp (1.5 -> 1, -1 -> 0);
  `kRingOpacity == 0.45f` and `round( 255 * kRingOpacity ) == 115`.
- Background still opaque (`kRadarBgAlpha == 255`), existing check unchanged.

Branch coverage of the touched pure functions: every `if`/clamp in `GradientGrey`, `BorderWidth`, `BorderGreyAt`,
`RingProfileAlpha` (d <= 0, d > border, feather, body, opacity < 0, > 1). Not unit-testable (engine side): the dev-cvar
parser and the shared rim table; they are covered by the evidence run (`tf_dev_radar_grey "200 128"`, `"200 128 70"`,
`"abc"`, `""`, `"200"`, `"300 -5 999"` each re-log the style line with the expected values, no crash; 2x crops show no
seam). No test is deleted; no endpoint, so no host bootstrap test.

## 4. Evidence plan (`evidence/`, crops only; full screenshots git-ignored under `.tools/p14u/`)

Test build `scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`, `scripts\run.bat x64 +map de_dust2_cz` (`fy_dust_c11`
as fallback, never overwritten), default 1600x900, `developer 1`.

- E1 `tf_minimap_selftest` and `tf_hud_selftest` all PASS; the `TFMINIMAP style ... border=6 ... grey=200..128 alpha=45` line.
- E2 before (tf-base-103 dist, built from the same worktree before the change) vs after: rotating and north-up, bright
  and dark background, one frame with radar + HP panel (panels unchanged), same spots.
- E3 2x nearest-neighbour crops of the ring inner and outer edges at top and bottom: smooth outer edge, no dark inner
  line, no light seam (decides the skirt fallback).
- E4 live tuning sheet: `tf_dev_radar_grey "200 128 45"` vs `"200 128 60"`, `tf_dev_radar_border 5/6/7`.
- E5 `TF_WINDOW_SIZE=1280x720` (5 px) and `1920x1080` (8 px) after-crops.
- E6 real build (`scripts\build-game.bat x64`): after-crops (rotating, north-up, radar + HP, bright background); dev cvars
  and self-test commands absent; single-player and listen server `+maxplayers 4` with a second client, no `Host_Error`.
- E7 **visual target:** each after-crop is put side by side with the last column ("200->128, 45%, -25%") of
  `C:\Users\TECHBA~1\AppData\Local\Temp\claude\20dfbc2e00a5f591\a5d2766a-43da-4596-88b7-bd92c0e3c957\scratchpad\radar-ring-proposal-2.png`
  and checked by eye (grey, see-through, thickness) before I call it done. Known difference: the mock-up kept the outer
  circle; the design keeps the inner edge, so the centre shifts 2 px at 900 lines.
- `evidence/README.md` maps files to acceptance criteria 1 to 9.

## 5. Existing tests touched, DB, env

- Existing tests touched: the six radar-style checks above (human-approved). No others.
- Database impact: none. New environment variables: none (README table unchanged).

## 6. Open points for the human

- None blocking. Note: bright backgrounds may make the light see-through ring read weakly (edge case in the description);
  I will report it from the evidence and add no outline.

## 7. Change note (2026-12-02, scope change from the human, relayed by the coordinator)

The human said: "Make the border thickness lighter, I think the thickness should be about 3px". Applied: `kBorderAt1080` 7.5 -> **3.6** (3 px
at 900 lines, round half up: 720 -> 2, 900 -> 3, 1080 -> 4, 1440 -> 5), `kMinBorderPx` 3 -> **2**. Feather: the 1.2 px outer feather stays
for rings of 3 px or more (1.8 px of solid body) and shrinks to 40 % of the ring width below that (`kRingFeatherFrac`; a 2 px ring has a
0.8 px feather and 1.2 px of body). The width self-test expectations (2/3/4/5, minimum 2, 3 px at 900) and `TACTICAL_FORCE.md` follow. Grey 200 -> 128
and 45 % are unchanged. The mock-up (about 6 px) is judged for grey and opacity only. Nothing had been merged when the change arrived.
`description.txt` D4 is product-owner text: the wording to add is in the PR and the report; the developer did not edit it.

## 8. Deviations found while implementing

- The 45 % alpha was cut by a stale `GL_ALPHA_TEST` (func 0.5), see `evidence/README.md`; fixed client-side with `Tri_AlphaTest`.
- The opaque disc's polygon edge showed stair-steps once the ring no longer overlapped it, so the design's fallback 1 px background skirt (4.4) is in.
- Self-test counts: `tf_minimap_selftest` 100 passed, `tf_hud_selftest` 155 passed.

## Change note 2 (2026-12-02, the human tried 4 px live)

The human tried `tf_dev_radar_border 4` in the tf-base-104 test build and said "Looks good to me, merge code". `kBorderAt1080` 3.6 -> **4.8**
(round half up: 720 -> 3, 900 -> 4, 1080 -> 5, 1440 -> 6), minimum stays 2 px. Feather rule rechecked: at 4 px the 1.2 px feather applies
(2.8 px of body); the 40 % cap only matters below 3 px. Supersedes the 3 px width of the first change note; grey 200 -> 128 and 45 % unchanged.
Self-test: `tf_minimap_selftest` 101 passed, `tf_hud_selftest` 155 passed. Evidence: `evidence/E8-default-4px-test-and-real.png`. Fork tag tf-base-105.
