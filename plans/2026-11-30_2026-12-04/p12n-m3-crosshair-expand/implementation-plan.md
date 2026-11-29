# P12n implementation plan — M3 crosshair opens on a shot (range model)

Status: **IMPLEMENTED** (plan approved by the human 2026-11-29). Fork PR redplane/PrimeXT#37, tag tf-base-37. Spec: `architecture-design.md` in this folder (revision 2, approved by the
human 2026-11-29: range model, OQ-N1 criterion 12 changes, OQ-N2 movement factors apply, OQ-N3 existing recovery curve). The
design is the spec; this plan only orders and details the work. No `description.txt` exists by the human's choice.

## 1. Branch / PR plan

| Repo | Branch | Base | PR target | After merge |
|---|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p12n-m3-crosshair-expand` | tag `tf-base-36` (if a newer tag exists, branch from it) | `master` | tag `tf-base-37` (latest + 1) |
| `redplane/tactical-force` (`hl`) | `features/p12n-m3-crosshair-expand` | `main` | `main` | none |

Order: fork PR (merge after self-tests and smoke runs pass) -> tag -> `hl` PR bumping the `game/primext` gitlink and adding this
folder (`implementation-plan.md`, `evidence/`). Not stacked. Merge commits; I may merge my own PRs once tests pass; no branch
deletion without confirmation. No `Backport-of` trailer (not an upstream backport). Attribution lines per the session reminder.

## 2. Changes (paths relative to `game/primext/`)

Order of work (each step compiles on its own):

1. `game_shared/weapons/tf_accuracy.h`: add `enum class CrosshairGap { Spread = 0, Range }`, `struct CrosshairParams
   { gap, restRange, shotRange, anchorGap, maxGap }`, trailing `Profile::crosshair` (value-initialised = Spread, so existing
   profile initialisers are unchanged); one line in the "Adding a weapon's accuracy profile" note.
2. `game_shared/weapons/m3.h`: `M3_XHAIR_REST_RANGE ( 10.0f * 39.37f )`, `M3_XHAIR_SHOT_RANGE ( 60.0f * 39.37f )`,
   `M3_XHAIR_ANCHOR_GAP 4.0f`, `M3_XHAIR_MAX_GAP 48.0f`, with the design's comments.
3. `game_shared/weapons/tf_accuracy.cpp`: `kM3` gets `{}` settle plus `{ CrosshairGap::Range, REST, SHOT, ANCHOR, MAX }`; rewrite the
   comment at ~78-80 (cone stays Fixed per OQ-A4; crosshair uses the P12n range model).
4. `client/crosshair_math.h/.cpp`: `FrameIn::gapModel = {}`; `kRangeGapLimit = 60`; `SanitizeGapModel`; `RangeGaps`; the Range
   branch of `StepFrame` exactly as design §4.2 (coneRatio = spreadPx/restPx when dynamic, shot = `max( shownGap, fired )`, no shot =
   snap up or `DecayExcess`, clamp to `gapMax`, circle and lines via existing helpers). The Spread branch is untouched.
5. `client/hud_crosshair.cpp`: `fi.gapModel = sample.profile ? sample.profile->crosshair : {}` in `DrawBody`; add `gm=` and `ratio=` to
   the `tf_spread_debug 4` trace.
6. `client/crosshair_selftest.cpp`, `client/tf_accuracy_selftest.cpp`: new test functions only (section 4), registered in the
   existing runners.
7. `TACTICAL_FORCE.md`: new section "M3 crosshair range model (P12n)" (root cause, mapping, tables, calibration note); reword the
   P12d M3 bullet (~line 350) to the new criterion 12 (design §9).

`hl` repo: gitlink bump to `tf-base-37`; this folder with `evidence/` (logs and small crops only). README: no change needed
(no new cvar or env var; will grep README for a stale "never widens" M3 sentence and fix it if present).

Not touched: server, network, engine, assets, scripts. No entity, DTO, service, endpoint or migration. No new message, cvar or command.

## 3. Database impact, environment variables

None. No database or DB diagram. No new environment variables or cvars; README Environment Variables table not touched.

## 4. Test cases (`TF_DEV_TESTS` self-tests; no automated suite or coverage tool exists, branch coverage is shown by the case list)

### 4.1 Existing tests touched

None. `gapModel` defaults to Spread, so existing `TestFiringKeepsCrosshair` M3 rows still run the Spread path. If any existing
assertion would need to change, I stop and ask.

### 4.2 `client/crosshair_selftest.cpp` (new functions, registered in `tf_crosshair_selftest`)

- `TestGapModelSanitize`: M3 params pass unchanged; fall back to Spread on NaN/inf in each field, enum 7, `restRange` 0 and negative,
  `shotRange < restRange`, `anchorGap` 0, all-zero; `maxGap` 5 -> 15, 1e30 -> 60; `anchorGap` clamped to `(0, maxGap]`.
- `TestRangeGaps` (M3 params, user gap 0): ratios 1 -> 4/24, 0.5 -> 2/12, 1.5 -> 6/36, 2 -> 8/48; ratio 3 capped 48/48; NaN, negative,
  inf, > 4 ratio treated as 1; user gap 3 -> 7/27 (added after the cap); fired/rest = 6 below the cap (1e-4).
- `TestStepFrameRange` (pure `StepFrame`, 1920x1200 and 960x540, dt 0.01, inputs from the real M3 profile at 73.74 deg): every row of
  design §5 rest and fired in exact px (standing 10->60 / 5->27, duck 5->30 / 2->14, run 15->90 / 7->41, walk 12->75 / 6->34,
  air 20->120 / 9->54, dynamic 0 constant 10 / 5, gap 3 18->68 / 8->30); lines 13 -> 38 px standing; strict shrink after a shot, 13 px
  +-1 at 0.875 s, at rest by 1.0 s standing and 1.4 s airborne; eight shots at the pump cycle all peak 60 px (no stacking), two shots one
  frame apart 60 px; jump during recovery snaps up, landing decays; `dynamic=false` no shot effect and no forced outline; circle style
  radius 12.5 -> 60 px, never below `MinRadiusPx`; every frame `FrameIsValid`, alpha always 130, outline on every shot frame; worst
  case (user gap 20, size 40, airborne fired) at 640x480 and 1280x720 valid.
- `TestSpreadModelUnchanged`: USP, Colt, AWP x still/run/air/duck x shots on/off x 200 frames: `FrameOut` with default `gapModel` ==
  explicit `{Spread,0,0,0,0}` == `{Spread, <M3 values>}` (field-by-field).
- `TestFiringM3Range`: the 400-frame grid (3 styles x 3 resolutions x 6 modes) with the M3 `crosshair`: zero invalid frames, no alpha
  dip, outline on each shot, max gap > rest gap in every mode.
- Hostile cases: Range model against the existing hostile spread, dt and scale lists including `restPx` 0, NaN, inf: all frames valid.

### 4.3 `client/tf_accuracy_selftest.cpp`: `TestCrosshairParams`

- M3 `crosshair == {Range, 393.7, 2362.2, 4, 48}` (+-1e-3); USP, Colt, AWP and `kFixture*` read Spread.
- Every registry profile (ids 0..31 via `GetProfile`) with `Range` has `ProfileKind::Fixed`.
- `TierBase( kM3, mv ) / TierBase( kM3, stand )` = 2 / 1.5 / 0.5 (air / run / duck).
- M3 `NextSpread` unchanged (0.0675 / 0.03375 / 0.10125 / 0.135); state unchanged after 10 `ConsumeShot`s.

Exceptions: none thrown (no exception types in this game code); invalid input is covered by the sanitiser cases.

### 4.4 Build, smoke and evidence (`evidence/`; scripted cfgs in git-ignored `.tools/p12n/`)

- Clean x64 release and `TF_DEV_TESTS` builds via `scripts\build-game.bat`; `tf_crosshair_selftest`, `tf_accuracy_selftest`,
  `tf_weapons_selftest` and the other suites give 0 failed (E0 `E-selftests.txt`). No lint step exists.
- **E1:** dev build, `fy_dust_c11`, 1920x1200 windowed, `give m3`, `tf_spread_debug 4`; phases standing, running, stop and recover,
  airborne, ducking; per-phase summary (`gapPx` min..max, `rMax`, `alphaMin`, outline frames, shots, invalid, `gm`, `ratio`). Expected
  standing 10..60, ducking 5..30, running 15..90, airborne 20..120, invalid 0, `gm=range`.
- **E2:** same summary for USP and Colt; must match P12l E6 rows within +-1 px.
- **E3:** crops before (`tf-base-36`) and after: standing rest, shot frame, +0.3 s, +0.875 s, +1.0 s; shot frame running, ducking,
  airborne, circle style. Small crops only.
- **E4:** listen server (`+maxplayers 4`) with a second client at 960x540, standing clicks with cl_lw 1 and cl_lw 0; expected `gapPx`
  5..27 on client B, opening seen on both paths.
- **E5:** SP and listen-server smoke logs: no `Host_Error`, no `TFCROSS invalid frame`.

## 5. Risks

- Calibration `M3_XHAIR_ANCHOR_GAP` 4 is the architect's choice; if play testing wants other numbers, only `ANCHOR` and `MAX` (= 12 x
  anchor) and the expected values change.
- `FrameIsValid` at extreme settings (worst case 188 < 240 units) is covered by the worst-case test.
- Recovery (~0.98 s standing) is slightly longer than the 0.875 s pump; accepted in OQ-N3 because shots set, not add.

## 6. Questions for the human

None block the plan. Notes: (1) coverage is by case list, not measured (no tool exists); (2) `tf-base-37` assumes no newer tag appears;
(3) the new criterion 12 wording (design §9) must be recorded in P12d by the product-owner; I do not edit P12d files.
