# P12n — M3 crosshair does not expand when firing: architecture design

- **Task:** P12n (`plans/2026-11-30_2026-12-04/p12n-m3-crosshair-expand/`), a bug report from the human: "the crosshair does
  not expand when I fire the shotgun (M3)". There is no `description.txt`, as with P12k and P12l. The report and the human's
  follow-up decision (§1) are the requirement.
- **Feature IDs:** F12.4 (M3, P12d criterion 12 / M15, amended in §9) and the P10b dynamic crosshair. P10a OQ-A4 is unchanged:
  the M3 pellet cone stays fixed.
- **Depends on:** as merged: P10a (accuracy model), P10b (dynamic crosshair), P12d (M3), P12i (firing modes), P12k / P12l
  (crosshair fixes, `StepFrame`), P12m (`tf-base-36`, the current fork head).
- **Branches:** fork `tf/p12n-m3-crosshair-expand` from `tf-base-36`, a PR into `redplane/PrimeXT` `master`, tag `tf-base-37`.
  Then hl `features/p12n-m3-crosshair-expand`: bump the `game/primext` gitlink and add this folder, `implementation-plan.md` and `evidence/`.
- **Status:** **ready.** Revision 2 (2026-11-29) replaces the CS per-shot kick of revision 1 with the human's range model (§1).
  The human approved OQ-N1 (criterion 12 changes; the new wording is in §9), OQ-N2 (movement factors apply) and OQ-N3 (the
  existing recovery curve). One calibration constant is the architect's choice and is flagged in §4.1 as adjustable.
  No existing test changes.
- **Author:** architect agent, 2026-11-29. No production code is written here. Sources: `game/primext` at `tf-base-36`
  (`49e20e5`); [CSC] cs16-client `4120cba6` `cl_dll/ammo.cpp` (copy `.tools/p10b/ammo_cs.cpp`, git-ignored, read only); the P12l
  evidence `../p12l-crosshair-vanish-on-fire/evidence/E6-frame-geometry-summary.txt`.

## 1. Goal and requirement

The human's words: "For shotgun, it is a special case, by default, crosshair is about the spread of shotgun within 10m,
when it shoots, the crosshair enlarged to the spread of pellet in 60m."

At rest, the M3 dynamic crosshair shows the size of the pellet spread at 10 m. On each shot it opens to the size of the spread
at 60 m, then recovers to the 10 m size on the existing P10b curve. The pellet cone, the other weapons' crosshairs and all
networking stay as they are.

## 2. Root cause (proven from the code, and confirmed by P12l's logged geometry)

The P10b crosshair has no per-shot term. Its gap is drawn from the spread the next shot would have. The M3 fails for two
independent reasons. Each one alone is enough to keep the crosshair still.

### 2.1 Cause A: the M3's spread never changes on a shot (Fixed archetype, by design)

| Step | Evidence |
|---|---|
| M3 uses the common fire path (this is not the bug) | `game_shared/weapons/m3.cpp:216` `ConsumeShotSpread( FireMode::Primary )`, `:237` `FireBullets( M3_PELLETS, …, flSpread, … )`, `:238` `NoteShotResult` — the same calls as the USP at `hk_usp.cpp:110-113`. |
| The shot is counted and detected | `weapon_context.cpp:607-629`: `ConsumeShot` then `m_uShotCounter++` (`:622`). The client's `CaptureAccuracySample` copies the counter (`weapon_predicting_context.cpp:371`). `crosshair_math.cpp:152` `DetectShot` fires on a counter change; with cl_lw 0 it fires on `lastShotSpread > 0` (`:157`), which is 0.0675 for the M3. P12l E6 logs `shots=2` / `outlineFrames=30` for `D_m3_STAND_CLICKS`. |
| The M3 profile is `Fixed` | `tf_accuracy.cpp:78-89` `kM3 = { ProfileKind::Fixed, kM3Tier, … }`. The comment at `:79` says it outright: "so the P10b dynamic crosshair does not widen under sustained fire". |
| Fixed: the state does not take part | `NextAccuracy` returns 1 by default (`tf_accuracy.cpp:213-214`). `NextSpread` returns the tier base (`:252-253`). `ConsumeShot` has no Fixed branch (`:257-277`). |
| The crosshair's only input is that spread | `hud_crosshair.cpp:393-401`: `spread = LocalNextSpread( sample, now )` → `SpreadToPixels`. `crosshair_math.cpp:234` `target = TargetGap( spreadPx / s, … )`. The gap grows only when `target` grows (`:238-241`). `in.shot` touches only the outline (`:246-248`). |
| Compare the USP (Pistol) | `ConsumeShot` lowers the accuracy by `window × rate` (`tf_accuracy.cpp:260-265`). The gap goes 6.6 → 9.2 units and recovers in 0.3 s. P12l E6: `D_usp_STAND_CLICKS gapPx=16..23`. The Colt expands the same way (`17..31`). |
| The AWP is not a comparison | Its crosshair is hidden at the hip and under the scope by design (P11o, `crosshair_math.cpp:126-133`). P12l E6 logs `frames=0` for every AWP phase. |

### 2.2 Cause B: the M3's rest gap is already at the cap (saturation)

- `TargetGap = kBaseGap × MovementFactor + spreadPx480`, capped at `kMaxGap` 15 (`crosshair_math.cpp:34-41`, `crosshair_math.h:17-18`).
  A standing M3 at the default FOV (vertical 73.74°, tan 0.75) has 0.0675 × 240 / 0.75 = **21.6 units** of spread, so its
  target is 25.6, which is capped to **15**. Every state except ducking is capped.
- The circle radius (`:259-262`) and the line length (`:52-58`, `:274`) are capped the same way.
- Logged proof: P12l E6 `D_m3_*` shows `gapPx=38..38 rMax=37.5` in every phase, and `17..17` on the listen-server client B.

### 2.3 Suspects checked and cleared

- **Multi-pellet path:** there is one `ConsumeShotSpread` per shot, before `FireBullets( 6, … )`.
- **Per-shell reload / pump:** `ResetAccuracy( "reload" )` runs once at reload start (`m3.cpp:169`). A Fixed state has nothing to
  reset, and `m_uShotCounter` is never reset. A reload `TFAccuracy` message has `lastShotSpread` 0, so it is not a shot.
- **P12i firing modes:** `kSemiOnly` (`m3.h:52`) only gates `PrimaryAttack`. **P12k / P12l drawing:** correct (no alpha dip, the outline is forced on the shot).

## 3. Mapping: how "spread at 10 m" and "spread at 60 m" become a crosshair size

A fixed cone subtends the same angle at every distance, so an angular (true-projection) crosshair cannot change size with
range. The intent is about the **world-space size of the pellet spread**: the radius on a target at distance d is
`R(d) = cone × d` (tangent units × world units). For the standing M3: R(10 m) = 0.0675 × 393.7 = 26.6 u (0.68 m), and
R(60 m) = 0.0675 × 2362.2 = 159.4 u (4.05 m). TF uses 1 m = 39.37 u, as in P12d.

**Chosen mapping (linear):** the gap is proportional to that world radius:

```
gap480( d, mv ) = K × cone( mv ) × d,   K = anchorGap / ( cone( stand ) × restRange )
              = anchorGap × coneRatio( mv ) × d / restRange,   coneRatio( mv ) = cone( mv ) / cone( stand )
```

- **Fired / rest = shotRange / restRange = 60 / 10 = 6** in every movement state.
- **Calibration `anchorGap` = 4 units** (the standing rest gap at 10 m), so K = 4 / 26.6 = 0.1505 units per world unit. This was
  chosen for these reasons:
  1. 4 units is `kBaseGap`, the P10b rest gap of every TF weapon: the tightest crosshair TF draws for a standing player (USP 6.6, Colt 6.8 at rest). The 10 m state therefore reads as a tight, usable crosshair, as the human asked.
  2. The fired standing gap is then 24 units, 1.11× the M3's true on-screen cone (21.6 units, §2.2). So the 60 m state is almost exactly where the pellets really go. That gives a cross-check that the calibration is not arbitrary.
  3. Ducking rest is 2 units (5 px at 1200p). That is still clear of the 2-unit dot, so no floor is needed and the ratio of 6 holds in every state.
  - `anchorGap` is profile data. If the rest crosshair feels too tight or too loose in play, the human can change one number without changing code.
- **Movement (OQ-N2):** `coneRatio( mv )` comes from the M3's own pellet tiers (`TierBase`: air ×2, move ×1.5 with the speed
  blend, duck ×0.5). These are the same factors as P10a OQ-A1 / [CSC]. Both states scale with movement, so the ratio of 6 holds.
  The crosshair therefore shows that running or jumping widens the pellets, both at rest and on the shot.
- **Cap (cause B):** the Spread model keeps `kMaxGap` 15. The new model has its own cap in the profile, **`maxGap` 48 units**: the
  airborne fired state (4 × 2 × 6). This is the largest state, so the fired size is visible and distinct in every movement state.
  48 units plus the largest line (3 × the 40 maximum size = 120) plus the largest user gap (20) = 188 < 240, so `FrameIsValid`
  (half extent < H/2) holds at every resolution. The M3 no longer saturates: its rest gap no longer comes from the 21.6-unit
  angular cone.
- **Shot rule (not additive):** on a shot, `shownGap = max( shownGap, fired( mv ) )`. Shots never stack, and the fired size is the
  60 m size regardless of how soon the next shot follows. With no shot, the gap decays toward `rest( mv )` on the existing P10b
  curve (OQ-N3). If the rest target rises above the shown gap (for example a jump), the gap snaps up, as today.

## 4. Design

The new model is profile data, not an `if( weaponId == WEAPON_M3 )`. This follows the P10a extension rule (`tf_accuracy.h:18-30`).
Every existing profile is value-initialised to `Spread`, so the USP, Colt and AWP produce bit-identical output.

### 4.1 Shared data: `game_shared/weapons/tf_accuracy.h` / `.cpp`, `game_shared/weapons/m3.h`

```
enum class CrosshairGap { Spread = 0, Range };	// Spread: P10b (gap = next shot's spread); Range: P12n (gap ∝ cone × distance)
struct CrosshairParams
{
	CrosshairGap gap;
	float restRange;	// world units: distance whose pellet spread the rest crosshair shows (Range only)
	float shotRange;	// world units: distance shown right after a shot
	float anchorGap;	// 480-line units drawn for the STANDING cone at restRange (the calibration K)
	float maxGap;		// 480-line units: this model's cap (Spread keeps crosshair_math::kMaxGap 15)
};
struct Profile { /* … existing … */ SettleParams settle; CrosshairParams crosshair; };	// trailing: existing initialisers = Spread
```

- `kM3`: `{}` for `settle`, then `{ CrosshairGap::Range, M3_XHAIR_REST_RANGE, M3_XHAIR_SHOT_RANGE, M3_XHAIR_ANCHOR_GAP, M3_XHAIR_MAX_GAP }`.
  Rewrite the comment at `:78-80`: the cone stays Fixed (OQ-A4), and the crosshair uses the P12n range model.
- Extend the header's "Adding a weapon's accuracy profile" note with one line on `crosshair`: Spread by default, Range only for
  Fixed-kind profiles. A self-test enforces this (§7.3), because the ratio in §4.2 is exact only for a fixed cone.
- `m3.h`:

```
#define M3_XHAIR_REST_RANGE	( 10.0f * 39.37f )	// [human] P12n: at rest the crosshair shows the pellet spread at 10 m
#define M3_XHAIR_SHOT_RANGE	( 60.0f * 39.37f )	// [human] P12n: a shot opens it to the spread at 60 m (6x)
#define M3_XHAIR_ANCHOR_GAP	4.0f	// P12n calibration: standing rest gap = kBaseGap (480-line units); fired 24 ~ the true 21.6 cone
#define M3_XHAIR_MAX_GAP	48.0f	// P12n: = airborne fired (4 x 2 x 6), so every fired state is visible
```

### 4.2 Pure crosshair math: `client/crosshair_math.h` / `.cpp`

- Add a trailing member with a default to `FrameIn`: `tf_accuracy::CrosshairParams gapModel = {};` (C++17, `CMakeLists.txt:23`).
  `FrameIn fi;` in `SimFrame` (`crosshair_selftest.cpp:294`) and the `memset` at `:391` still give `Spread`.
- Add `tf_accuracy::CrosshairParams SanitizeGapModel( const tf_accuracy::CrosshairParams &g );`. It falls back to `Spread` on any
  non-finite field, an unknown enum value, `restRange <= 0`, `shotRange < restRange` or `anchorGap <= 0`. `maxGap` is clamped to
  `[kMaxGap, kRangeGapLimit]`, with the new `constexpr float kRangeGapLimit = 60.0f`, and `anchorGap` to `(0, maxGap]`.
- Add `void RangeGaps( const tf_accuracy::CrosshairParams &g, float coneRatio, float userGap, float &rest, float &fired );`:
  - `rest = min( anchorGap × coneRatio, maxGap ) + userGap`
  - `fired = min( anchorGap × coneRatio × shotRange / restRange, maxGap ) + userGap`
  - `coneRatio` must be finite and in `[0, 4]`, otherwise it is 1.
- In `StepFrame`, after the existing input sanitising, `g = SanitizeGapModel( in.gapModel )`. If `g.gap == Spread`, the current code
  runs unchanged. If `g.gap == Range`:
  1. `coneRatio = st.dynamic && restPx > 0 ? spreadPx / restPx : 1`. For a Fixed profile, `spreadPx / restPx` is exactly
     `TierBase( mv ) / TierBase( stand )`: `LocalNextSpread` → `NextSpread` returns the tier base (§2.1), and `restPx` is the standing
     reset spread (`hud_crosshair.cpp:396-397`). No new input is needed. `dynamic 0` gives a ratio of 1 and no shot effect, the existing static rule.
  2. `RangeGaps( g, coneRatio, st.gap, rest, fired )`. `gapMax = g.maxGap + max( st.gap, 0 )`. The line rest gap is the standing `anchorGap + st.gap`.
  3. Shot (`st.dynamic && in.shot`): `shownGap = max( shownGap, fired )`.
  4. No shot: `rest >= shownGap` → `shownGap = rest`, else `rest + DecayExcess( shownGap − rest, dt )` (the existing curve).
  5. Clamp to `[0, gapMax]`. Circle: `r = shownGap × s` clamped to `[rMin, gapMax × s]` with the existing shrink smoothing.
     Lines: the existing `LineLength( shownGap, restGap, size )`.
  6. Alpha, outline (`kFireHold`), thickness, `valid` and `FrameIsValid` are unchanged.

### 4.3 HUD: `client/hud_crosshair.cpp`

- In `DrawBody` (`:405-415`), set `fi.gapModel = sample.profile ? sample.profile->crosshair : tf_accuracy::CrosshairParams{};`.
- Add `gm=<spread|range>` and `ratio=%.3f` to the `tf_spread_debug 4` per-frame trace (`:435`).

### 4.4 Documentation: `TACTICAL_FORCE.md`

- Add a new section, "M3 crosshair range model (P12n)", with the root cause, the mapping in §3, the tables in §5 and the calibration note.
- In the P12d M3 bullet (`:350`), replace "so the dynamic crosshair never widens under sustained fire" with the new criterion 12 (§9).

## 5. Expected behaviour (defaults: `tf_crosshair_size 5`, gap 0, dynamic 1; px = `(int)( units × s + 0.5 )`)

| State (M3) | Units rest → fired | 1920x1200 (s = 2.5) rest → fired | 960x540 (s = 1.125) rest → fired |
|---|---|---|---|
| Standing | 4 → 24 | 10 → 60 px | 5 → 27 px |
| Ducking still | 2 → 12 | 5 → 30 px | 2 → 14 px |
| Running (≥ 250 u/s) | 6 → 36 | 15 → 90 px | 7 → 41 px |
| Walking 125 u/s (blend 0.498) | 5.0 → 29.9 | 12 → 75 px | 6 → 34 px |
| Airborne | 8 → 48 (cap) | 20 → 120 px | 9 → 54 px |
| `tf_crosshair_dynamic 0` | 4, static | 10 px, no change | 5 px, no change |
| `tf_crosshair_gap 3`, standing | 7 → 27 | 18 → 68 px | 8 → 30 px |

- **Lines:** at rest the length is `size` (13 px at 1200p). A standing shot gives `5 + 0.5 × (24 − 4)` = 15 = the 3 × size cap (38 px).
- **Circle (style 2):** the radius follows the gap, with a floor at `MinRadiusPx` (12.5 px at 1200p). The rest circle therefore
  draws at 12.5 px standing and ducking. The fired circle is 60 px standing, 30 px ducking, 90 px running and 120 px airborne.
- **Recovery** uses the P10b `DecayExcess` (OQ-N3), from the 60 m size back to the 10 m size:

| State | Excess | Half-way | 0.875 s later (next pump) | Back to rest |
|---|---|---|---|---|
| Standing | 20 units | about 0.34 s | 5.1 units (13 px at 1200p) | about 0.98 s |
| Ducking | 10 | about 0.25 s | 2.0 (rest) | about 0.64 s |
| Running | 30 | about 0.39 s | about 10.3 | about 1.21 s |
| Airborne | 40 | about 0.42 s | about 15.5 | about 1.39 s |

  Shots never stack, because the shot sets the fired size and does not add to it. A shot taken at the next pump opens to the same
  60 m size every time.
- **Unchanged:** the USP, Colt and AWP crosshairs; the M3 pellet spread (0.0675 / 0.03375 / 0.10125 / 0.135); networking (both
  prediction with cl_lw 1 and the `TFAccuracy` path with cl_lw 0 already give the shot to `DetectShot`); and the server.

## 6. Database, API, environment variables

None. There is no database or API. There are no new cvars or env vars. The existing `tf_crosshair_*` cvars keep their meaning.

## 7. Tests to define (`TF_DEV_TESTS` dev build)

### 7.1 Existing tests that must change

None. `FrameIn::gapModel` defaults to `Spread`, and `Profile::crosshair` is value-initialised. The existing `TestFiringKeepsCrosshair` M3
rows go through `SimFrame` without a `gapModel` (the Spread path) and still test validity, alpha and outline. The new tests below cover the Range path.

### 7.2 New cases: `client/crosshair_selftest.cpp` (new functions only, registered in `tf_crosshair_selftest`)

- `TestGapModelSanitize`: the M3 params pass through unchanged. These fall back to `Spread`: NaN or inf in any field, enum value 7,
  `restRange` 0 or negative, `shotRange < restRange`, `anchorGap` 0, and an all-zero value. `maxGap` 5 → 15 and 1e30 → 60.
- `TestRangeGaps`: these cases use the M3 params with user gap 0.
  - Ratios: 1 → 4 / 24; 0.5 → 2 / 12; 1.5 → 6 / 36; 2 → 8 / 48.
  - A ratio of 3 is capped at 48 / 48. A NaN or negative ratio is treated as 1.
  - User gap 3 → 7 / 27, added after the cap.
  - Fired / rest = 6 for every ratio below the cap (±1e-4).
- `TestStepFrameRange`: pure `StepFrame`, 1920x1200 and 960x540, dt 0.01. Inputs are `spreadPx` / `restPx` from the real M3 profile (`SpreadToPixels` at 73.74°).
  - Every row of the §5 table, rest and fired, at both resolutions, exactly in px. The lines are 13 → 38 px when standing.
  - The gap shrinks strictly after a shot. At 0.875 s it is 13 px ±1. It reaches rest by 1.0 s standing and by 1.4 s airborne.
  - Eight shots at the pump cycle: every peak is 60 px, so nothing stacks. Two shots one frame apart still give 60 px.
  - Jumping during recovery snaps the gap up to the airborne rest. Landing decays it to the standing rest.
  - `dynamic=false`: a constant 10 px, with no shot effect and no forced outline.
  - Style 2: the radius is 12.5 → 60 px and recovers, never below `MinRadiusPx`.
  - Every frame passes `FrameIsValid`. The alpha is always 130, and the outline is on every shot frame.
  - Worst case: user gap 20, size 40, airborne fired, at 640x480 and 1280x720. The frame is still valid.
- `TestSpreadModelUnchanged`: for the USP, Colt and AWP across still, run, air and duck, with and without shots, 200 frames each:
  the `FrameOut` with the default `gapModel` equals the `FrameOut` with an explicit `{Spread, 0, 0, 0, 0}` and with
  `{Spread, <M3 values>}` (field-by-field compare). This shows the Spread path ignores the parameters.
- `TestFiringM3Range`: the 400-frame grid of `TestFiringKeepsCrosshair` for the M3 only (3 styles × 3 resolutions × 6 modes), with
  `gapModel = GetProfile( WEAPON_M3 )->crosshair`. Zero invalid frames, no alpha dip, the outline on every shot, and in every mode the maximum gap is greater than the rest gap.
- Hostile cases: the Range model with the existing hostile spread, dt and scale lists, including `restPx` 0, NaN and inf. Every frame is valid.

### 7.3 New cases: `client/tf_accuracy_selftest.cpp`

- `TestCrosshairParams`:
  - `GetProfile( WEAPON_M3 )->crosshair` is `{Range, 393.7, 2362.2, 4, 48}` (±1e-3).
  - The USP, Colt and AWP profiles and the `kFixture*` profiles read `Spread`.
  - Every registry profile whose crosshair is `Range` has `ProfileKind::Fixed`. Ids 0..31 are checked through `GetProfile`.
  - `TierBase( kM3, mv ) / TierBase( kM3, stand )` is 2 / 1.5 / 0.5 for air, run and duck (the `coneRatio` source).
  - The M3 `NextSpread` values are unchanged (0.0675 / 0.03375 / 0.10125 / 0.135), and the state does not change after 10 `ConsumeShot`s.

### 7.4 Build, smoke and evidence (`evidence/`; crops only; scripted cfgs in git-ignored `.tools/p12n/`)

- A clean x64 build of the release and dev builds: `scripts\build-game.bat`. The self-test suites `tf_crosshair_selftest`,
  `tf_accuracy_selftest` and `tf_weapons_selftest` (and the rest) give 0 failed (E0 `E-selftests.txt`).
- **E1:** dev build, `fy_dust_c11`, 1920x1200 windowed, `give m3`, `tf_spread_debug 4`. Phases: standing clicks, running clicks, stop
  and recover, airborne fire and ducking clicks. Make a per-phase summary (`gapPx` min..max, `rMax`, `alphaMin`, outline frames, shots,
  invalid frames, `gm`, `ratio`). Expected (§5): standing `10..60`, ducking `5..30`, running `15..90`, airborne `20..120`, `invalid=0`, `gm=range`.
- **E2:** the same summary for the USP and the Colt. It must match the P12l E6 rows within ±1 px (no regression).
- **E3:** crops before (`tf-base-36`) and after: the standing M3 at rest, on the shot frame, then 0.3 s, 0.875 s and 1.0 s later.
  Also the shot frame running, ducking and airborne, and the circle style.
- **E4:** listen server (`+maxplayers 4`) with a second client at 960x540: standing clicks with cl_lw 1 and with cl_lw 0. Expected
  `gapPx` 5..27 on client B, and the opening seen on both paths.
- **E5:** an SP and listen-server smoke log with no `Host_Error` and no `TFCROSS invalid frame`.

## 8. Files to create / change

| Path | Change |
|---|---|
| `game/primext/game_shared/weapons/tf_accuracy.h` | `CrosshairGap`, `CrosshairParams`, trailing `Profile::crosshair`, extension note |
| `game/primext/game_shared/weapons/tf_accuracy.cpp` | `kM3` crosshair row and comment |
| `game/primext/game_shared/weapons/m3.h` | `M3_XHAIR_REST_RANGE`, `M3_XHAIR_SHOT_RANGE`, `M3_XHAIR_ANCHOR_GAP`, `M3_XHAIR_MAX_GAP` |
| `game/primext/client/crosshair_math.h` / `.cpp` | `FrameIn::gapModel`, `kRangeGapLimit`, `SanitizeGapModel`, `RangeGaps`, the Range branch of `StepFrame` |
| `game/primext/client/hud_crosshair.cpp` | pass `gapModel`; `gm=` / `ratio=` in the trace |
| `game/primext/client/crosshair_selftest.cpp` | new test functions only (§7.2) |
| `game/primext/client/tf_accuracy_selftest.cpp` | new `TestCrosshairParams` only (§7.3) |
| `game/primext/TACTICAL_FORCE.md` | P12n section; P12d M3 bullet wording |
| hl: `game/primext` gitlink → `tf-base-37`; `plans/2026-11-30_2026-12-04/p12n-m3-crosshair-expand/{implementation-plan.md, evidence/}` | |

No server, network, engine, asset or script change is needed.

## 9. Decisions (human-approved 2026-11-29) and the amended criterion

- **OQ-N1, approved:** P12d criterion 12 changes. **New wording, for the product-owner to record in P12d:** "12. The M3 dynamic
  crosshair shows the size of the pellet spread at 10 m at rest and opens to the size of the pellet spread at 60 m on each shot
  (gap proportional to cone × distance, so the fired size is 6× the rest size). It then recovers to the 10 m size on the shared
  P10b curve, follows the pellet movement tiers (duck ×0.5, run ×1.5, air ×2), and never stacks across shots. The pellet cone
  itself stays fixed (P10a OQ-A4)." M15 should read the same way.
- **OQ-N2, approved:** movement factors apply, through the M3's pellet tiers, to both the 10 m and the 60 m size (§3).
- **OQ-N3, approved:** the existing P10b recovery curve applies, from the 60 m size to the 10 m size (§5 recovery table). Standing
  recovery (about 0.98 s) is slightly longer than the 0.875 s pump. That is acceptable because shots set the size and do not add to it.
- **Calibration (architect's choice, adjustable data):** `anchorGap` 4 units (§3). If play testing shows the rest crosshair is too
  tight or too loose, only `M3_XHAIR_ANCHOR_GAP` changes, and with it `M3_XHAIR_MAX_GAP` (= 12 × anchor) and the §5 / §7 expected values.

## 10. Done when

The fork PR is merged and tagged `tf-base-37`; the hl PR bumps the gitlink and adds the plan and the evidence. The x64 release
and dev builds are clean. Every self-test suite gives 0 failed, including the new cases in §7. E1–E5 are collected and match §5.
SP and the listen server run with no `Host_Error`. The USP and Colt geometry is unchanged. The conventions are met: the CLAUDE.md
fork flow and citations in the code.
