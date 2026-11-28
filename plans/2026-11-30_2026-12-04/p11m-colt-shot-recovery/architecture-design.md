# P11m — Colt Python shot penalty and recovery: architecture design

- **Task:** P11m (`plans/2026-11-30_2026-12-04/p11m-colt-shot-recovery/`). **There is no `description.txt` yet.** The
  architect does not write it. The product-owner (or the human) creates it from the draft in §12.
- **Feature ID:** proposed F11.13 (P11l uses F11.12).
- **Depends on:** P11i (the Colt, `tf-base-18`), P10a (the accuracy model, its `Pistol` archetype, networking and
  prediction) and P10b (the dynamic crosshair), all merged. Fork branch `tf/p11m-colt-shot-recovery` from the latest
  tag **`tf-base-20`**, tagged **`tf-base-21`**; then an `hl` PR `features/p11m-colt-shot-recovery` bumps the gitlink.
  **Blocks:** nothing. Independent of the P11l work being applied to `D:\Games` (no shared files; this task touches no
  install and no P11l file).
- **Status:** **ready.** Three assertions of the P11i Colt self-test change (§10.1). The human accepted that
  implicitly by choosing a real accuracy penalty (2026-11-29, relayed by the coordinator): the P11i check "every shot
  0.00873 after a burst" contradicts the chosen behaviour and cannot survive it. The coordinator should still name
  the three assertions to the human when presenting this design. No HK USP test changes.
- **Author:** architect agent, 2026-11-29. No production code was written. Sources: `game/primext` at `tf-base-20`
  (`tf_accuracy.{h,cpp}`, `colt_python.{h,cpp}`, `weapon_context.cpp`, `weapon_predicting_context.cpp`,
  `server/client.cpp`, `server/player.cpp`, `hud_crosshair.cpp`, `crosshair_math.{h,cpp}`, both self-tests), and the
  P10a, P10b and P11i designs.

## 0. The human's decision (2026-11-29, relayed by the coordinator)

- **Problem:** the Colt uses a `ProfileKind::Fixed` profile at Half-Life's `VECTOR_CONE_1DEGREES` (0.00873), so the
  P10b crosshair never moves. The gun has high damage (54) and high recoil (punch −10), and the human expects the
  crosshair to open when it fires.
- **Options offered:** (a) a visual-only crosshair kick; (b) a **real accuracy penalty**. **The human chose (b):**
  - each shot widens the spread for a short time, so quick follow-up shots are less accurate;
  - the crosshair opens after the shot and closes as the gun recovers. It always shows the true spread, because
    one function (`tf_accuracy::NextSpread`) drives both the bullet and the crosshair;
  - the first shot after full recovery stays at exactly HL's 1° cone (0.00873).
- This partly supersedes the P11i rule of 2026-11-28 ("a fixed cone: no ... burst penalty, no recovery"). The
  recoil (−10), the fire interval (0.75 s) and the rest cone (0.00873) stay the HL weapon_357 values.

## 1. Goal

Give the Colt Python a per-shot accuracy penalty that recovers over about one second, using the existing P10a `Pistol`
archetype, so that bullets and the P10b crosshair widen after a shot and return to exactly 0.00873.

## 2. Findings (code at `tf-base-20`)

- **The mechanism exists.** `ProfileKind::Pistol` (used by the HK USP) is a burst/recovery model:
  - `NextAccuracy = clamp( acc + rate * age, accMin, accMax )`;
  - spread `= tierBase * ( 1 − NextAccuracy )`;
  - a shot stores `Quantize( NextAccuracy − window * rate )` and sets `age = 0`. A shot therefore costs
    `window * rate` accuracy, and with no further shots full recovery takes exactly `window` seconds.
- **Everything else is profile-driven.** The state (`fuser1` accuracy, `iuser1` shots, `fuser4` age) is networked for
  every weapon that has a profile (`server/client.cpp:1693-1700`). The server ages it every frame
  (`server/player.cpp:2304`), the client prediction per command (`weapon_predicting_context.cpp:149`) and re-quantises
  the accuracy on read (`:209`). With `cl_lw 0` the `TFAccuracy` message carries it (`weapon_context.cpp:409-420`). The
  P10b crosshair and the `tf_spread_debug` readout call `LocalNextSpread → NextSpread`.
- **So P11m is a data change.** One profile row in `tf_accuracy.cpp` and four constants in `colt_python.h`. There are
  no changes to the model, networking, prediction, crosshair or weapon fire code (only comments).
- The weapon context starts with `m_accuracy.accuracy = 0.9` (`weapon_context.cpp:64`). With `accMax = 0.875`
  `NextAccuracy` clamps that to 0.875, and `Deploy` calls `ResetState` (→ 0.875) anyway. No change.

## 3. The numbers (proposed defaults; OQ-M1)

| Field | Value | Constant (`colt_python.h`) | Meaning |
|---|---|---|---|
| `accMax` | **0.875** | `COLTPYTHON_ACC_MAX` | rest accuracy; `1 − 0.875 = 0.125` = 1/8, exact in `float` |
| `accMin` | **0.625** | `COLTPYTHON_ACC_MIN` | the floor; caps the spread at 3 × the rest cone |
| `rate` | **0.5 acc/s** | `COLTPYTHON_RECOVERY_RATE` | recovery speed |
| `window` | **1.0 s** | `COLTPYTHON_RECOVERY_TIME` | one shot costs `window * rate` = 0.5; full recovery from one shot takes 1.0 s |
| tier base (all four tiers, both modes) | **0.06984** | computed: `COLTPYTHON_CONE / ( 1 − COLTPYTHON_ACC_MAX )` | `0.06984 × 0.125 = 0.00873` |

The spread is a multiple of the rest cone `c = 0.00873`: `spread = c × 8 × ( 1 − acc )`. Every state the cadence
produces is a multiple of 1/8, so each value is exact in `float` and survives the 0.001 quantisation unchanged.

### 3.1 Shots at the fastest cadence (0.75 s, standing; every tier is the same)

| Shot | `NextAccuracy` before the shot | Spread | × rest | Stored after the shot |
|---|---|---|---|---|
| 1 (rested) | 0.875 | **0.00873** | 1 | 0.375 |
| 2 at +0.75 s | 0.375 + 0.375 = 0.750 | **0.01746** | 2 | 0.250 |
| 3 at +0.75 s | 0.250 + 0.375 = 0.625 | **0.02619** | 3 | 0.125 |
| 4+ at +0.75 s | 0.125 + 0.375 = 0.500 → clamped to 0.625 | **0.02619** | 3 (cap) | 0.125 |

### 3.2 Recovery (the crosshair; `NextSpread` while no shot is fired)

| After | 0 s | 0.5 s | 0.75 s | 1.0 s | 1.25 s | 1.5 s |
|---|---|---|---|---|---|---|
| 1 shot (stored 0.375) | 3× | 3× | 2× | **1× (rest)** | 1× | 1× |
| 2 quick shots (0.250) | 3× | 3× | 3× | 2× | 1× | 1× |
| 3+ quick shots (0.125) | 3× | 3× | 3× | 3× | 2× | **1× (rest)** |

- Full recovery takes **1.0 s after a single shot** and at most **1.5 s** after sustained fire.
- Right after a shot the crosshair opens to the 3× cap, holds there briefly, then closes linearly to rest. The hold
  comes from the `accMin` clamp (the CS Desert Eagle behaves the same way). See OQ-M3.

### 3.3 Why these numbers

- **The cadence makes the follow-up shot noticeably wider.** The Colt cannot fire faster than 0.75 s, so a shot fired
  "as fast as possible" is at 0.75 s, and it is **2× the cone** (a 2° cone instead of 1°). Waiting 1 s restores
  full accuracy. That rewards the slow, deliberate rhythm of a high-damage revolver.
- **The cap is mild (3×, 0.0262).** For comparison, the CS Desert Eagle spreads from 0.013 to 0.0585 (4.5×). The
  Colt remains a precise weapon, as it is in HL. Sustained fire costs accuracy but does not make the gun useless.
- **It fits the P10b crosshair without clipping.** At 1080p and the default fovY 73.74°, the line gap is
  `4 + spread × 320` units (480-line units): rest **6.79**, 2× **9.59**, 3× **12.38**. All of them are below
  `kMaxGap` 15, so the crosshair and the circle show the exact spread at every moment. Opening from 15 px to 28 px
  at 1080p is clearly visible. A 4× cap would read 15.2, which clips.
- **Recovery takes about 1 s**, as asked, and equals `window`: one number to tune.
- **Rest is exact.** `COLTPYTHON_CONE / 0.125` and `× 0.125` are power-of-two scalings, so the first rested shot
  returns `0.00873f` bit-for-bit. A `static_assert` (§8) pins it.
- **Prediction is lossless at the cadence points.** The stored accuracies 0.375 / 0.25 / 0.125 are exact at the
  0.001 network step, so the server and the predicting client hold identical states (§5).

## 4. Movement and jump penalties (OQ-M2): **stay off (default)**

- All four tiers stay equal (0.06984). Standing, ducking, moving and airborne all give the same spread for the same
  accuracy state. The penalty comes only from shots.
- Reasons:
  - it keeps the HL weapon_357 feel the human asked for on 2026-11-28 (HL's Python has no movement term);
  - this request is about recoil only;
  - a movement term would also change the "1° after recovery" promise to "1° after recovery **while standing**".
- If wanted later, it is a data change: set `air` (e.g. ×4) and `move` (e.g. ×2) in the tier, with no code change.
- **Note (unchanged, pre-existing):** P10b still applies the CS *visual* movement factor (`MovementFactor`: air ×2,
  run ×1.5, duck ×0.5) to the 4-unit **base gap** of the line crosshair for every weapon, the Colt included. Today
  that is the only thing that moves the Colt's crosshair. The spread part of the gap and the circle stay exact. P11m
  does not change it.

## 5. Prediction and multiplayer

- **The server is authoritative, and the client predicts with the same pure function.** `ConsumeShot` and
  `NextSpread` are compiled into both DLLs from `game_shared/weapons/tf_accuracy.cpp`, so the same state gives the
  same spread.
- **State sync:** the state syncs through the existing P10a path, unchanged.
  - The server writes `fuser1 = acc + 0.0004` and `fuser4 = age + 0.0004`, a bias against the delta encoder's
    ×1000 truncation.
  - The client re-quantises `acc` and takes `age`.
  - The worst age disagreement (≤ 0.001 s) moves the spread by at most `0.06984 × 0.5 × 0.001 ≈ 3.5e-5`, below the
    0.0001 that `TFSPREAD` prints. The USP (`0.1 × 0.275 × 0.001`) has the same order of error, already accepted in
    P10a E-rows and P11c.
- **Server and client age at slightly different rates.** The server uses frametime, the client the command msec.
  This is the existing P10a behaviour. At the cadence it is irrelevant, because a 0.75 s shot is on the linear part
  of the curve, and the server's value is what fires the bullet.
- **`cl_lw 0`:** the server sends `TFAccuracy` (accuracy at shot time, age reset to 0 on the client). The crosshair
  then opens and recovers from the message sample, as it does for the USP.
- **Other players:** each client draws only its own crosshair. The fire event is unchanged (spread is not in the
  event), so the bullets other players see are the server's.
- **Reset points** are unchanged (Pistol `ResetState` → `accMax`): deploy, reload and holster.
  - A reload (2.7 s) outlasts the 1.5 s worst-case recovery, so a reset there changes nothing.
  - A weapon swap and back costs at least 2 × 0.75 s of deploy delay, so it gains almost nothing.
- **No new network field, user message or delta change.**

## 6. Database / API / environment changes

- **Database changes:** none.
- **API changes:** none (no HTTP API; no network protocol change).
- **Environment variables:** none.

## 7. Files to create / change

Fork (`tf/p11m-colt-shot-recovery` from `tf-base-20`):

| Path | Change |
|---|---|
| `game_shared/weapons/colt_python.h` | add the four constants of §3; change the `COLTPYTHON_CONE` comment to "the rest cone (first shot after full recovery)" |
| `game_shared/weapons/tf_accuracy.cpp` | `kColtPython` becomes `ProfileKind::Pistol` (§8); comment cites the human's choice of 2026-11-29; `static_assert` of the exact rest cone |
| `game_shared/weapons/colt_python.cpp` | comment only, at line 110: "Pistol profile: 0.00873 at rest, widens per shot, recovers in 1 s (P11m)" |
| `client/tf_accuracy_selftest.cpp` | `TestColtPython` rewritten (§10.1); `TestUSP` untouched |
| `client/crosshair_selftest.cpp` | one new case (§10.2) |
| `TACTICAL_FORCE.md` | the Colt section: replace "a `ProfileKind::Fixed` profile ... no recovery" with the P11m numbers |

`hl` (`features/p11m-colt-shot-recovery`): the gitlink bump to `tf-base-21`, the `evidence/` logs of §10.3 and this
folder's `implementation-plan.md` (developer). Screenshots go to `.tools\p11m\` (git-ignored), not into `evidence/`.

**Must not change:** `kUSP` and every other line of `tf_accuracy.cpp` outside the Colt block, `tf_accuracy.h`, the
model functions, `weapon_context.*`, `weapon_predicting_context.*`, `server/client.cpp`, `server/player.cpp`, the P10b
crosshair code, and the engine. The PR diff of `tf_accuracy.cpp` must touch only the Colt block.

## 8. Contract

```cpp
// game_shared/weapons/colt_python.h (added; COLTPYTHON_CONE stays 0.00873f)
#define COLTPYTHON_ACC_MAX        0.875f  // P11m: rest accuracy; 1 - 0.875 = 1/8 keeps the rest cone exact
#define COLTPYTHON_ACC_MIN        0.625f  // P11m: floor -> spread cap 3 x COLTPYTHON_CONE
#define COLTPYTHON_RECOVERY_RATE  0.5f    // P11m: accuracy recovered per second
#define COLTPYTHON_RECOVERY_TIME  1.0f    // P11m: Pistol `window`; one shot costs window * rate = 0.5, recovered in 1.0 s

// game_shared/weapons/tf_accuracy.cpp (replaces the Fixed kColtPython)
constexpr float kColtPythonBase = COLTPYTHON_CONE / ( 1.0f - COLTPYTHON_ACC_MAX );   // 0.06984
static_assert( kColtPythonBase * ( 1.0f - COLTPYTHON_ACC_MAX ) == COLTPYTHON_CONE, "P11m: the rested Colt shot is exactly HL's 1 degree cone" );
constexpr Tier kColtPythonTier = { kColtPythonBase, kColtPythonBase, kColtPythonBase, kColtPythonBase };   // no movement / jump term (OQ-M2)
constexpr Profile kColtPython = {
	ProfileKind::Pistol,
	kColtPythonTier,
	kColtPythonTier,
	COLTPYTHON_ACC_MIN, COLTPYTHON_ACC_MAX, COLTPYTHON_RECOVERY_TIME, COLTPYTHON_RECOVERY_RATE,   // accMin accMax window rate
	0.0f, 0.0f, 0.0f, 0.0f, 0.0f, 0,
	"Colt Python"   // unchanged: logs and the readout
};
```

The registry row `{ WEAPON_COLTPYTHON, &kColtPython }` is unchanged. If MSVC rejects the `float` `static_assert` in a
constant expression, the developer moves it to the self-test as an exact `==` check and says so in the PR.

## 9. Extensibility

- Tuning the Colt is a matter of four constants. Adding a penalty to another weapon is a profile row, as P10a
  intended.
- The "exact rest cone" construction (`base = cone / ( 1 − accMax )` with `1 − accMax` a power of two) is the
  pattern for any future weapon that must keep an HL cone at rest. It is documented in the `tf_accuracy.h` "Adding a
  weapon's accuracy profile" comment, which gets a single extra line. That is a comment only; the header's
  declarations are unchanged.

## 10. Tests to define

### 10.1 `client/tf_accuracy_selftest.cpp` — `TestColtPython` (rewritten)

**Existing assertions that change.** The human accepted these implicitly by choosing option (b) on 2026-11-29, and
the coordinator restates them to the human:

| Line (`tf-base-20`) | Today | After P11m | Why |
|---|---|---|---|
| 456 | "GetProfile 26 -> the Colt Python, **Fixed** archetype" | the same, with `ProfileKind::Pistol` | the profile becomes a Pistol |
| 466-473 | **"Colt 6 shots at 0.75 s: every shot 0.00873 (no burst penalty)"**: the P11i "0.00873 after a burst" check | replaced by the §3.1 sequence | the human chose a per-shot penalty |
| 474-475 | "Colt fast fire, moving: still 0.00873; secondary tier equal" | replaced: 6 shots at 0.1 s moving → 0.02619 (cap); secondary = primary | as above |

Kept unchanged:
- line 465, "Colt resting: stand, duck, move, air all 0.00873";
- line 476, the constants `COLTPYTHON_CONE == 0.00873f`, punch −10 and cycle 0.75 s;
- `TestGetProfile`, `TestUSP` and every fixture test.

New cases (spreads ±1e-6 unless stated):

| Case | Assertion |
|---|---|
| kind | `GetProfile( WEAPON_COLTPYTHON )->kind == Pistol`, `csName "Colt Python"`, `accMin 0.625`, `accMax 0.875`, `window 1.0`, `rate 0.5` |
| exact rest | after `ResetState`, `NextSpread( STILL ) == COLTPYTHON_CONE` (**exact `==`**), and DUCK, RUN, AIR and the secondary mode are equal |
| 1, 2, 3 quick shots | `FireBurst` 6 shots at 0.75 s (1 step): `out[0] == 0.00873` (exact), `out[1] 0.01746`, `out[2] 0.02619`, `out[3..5] 0.02619` (cap); non-decreasing |
| after 1 shot | age 0 / 0.5 / 0.75 / 1.0 → 0.02619 / 0.02619 / 0.01746 / **0.00873** (the last exact) |
| after 3 shots | age 1.0 / 1.25 / 1.5 → 0.02619 / 0.01746 / **0.00873** (the last exact) |
| first shot after recovery | after a 6-shot burst, `AdvanceAge( 1.5 )`, then `ConsumeShot` returns exactly `COLTPYTHON_CONE` |
| partial | after 1 shot, age 0.9 → strictly between rest and 2× |
| fast fire | 6 shots at 0.1 s while moving → `out[5] 0.02619` (cap); never above `3 × COLTPYTHON_CONE` |
| movement off | in the 2× state (1 shot, age 0.75), STILL, DUCK, RUN, walk 96 u/s and AIR are all equal |
| frame rate | the 6-shot 0.75 s burst stepped as 1/30, 1/60, 1/144 and 1/1000 s frames (23, 45, 108, 750 steps per interval) → each shot within **0.0001** of the 1-step reference (the 0.001 accuracy quantisation step × base 0.07) |
| prediction round trip | after each of 3 quick shots, emulate the network: `acc' = Quantize( trunc( ( acc + 0.0004 ) × 1000 ) / 1000 )` and `age' = trunc( ( age + 0.0004 ) × 1000 ) / 1000` for ages 0.25 / 0.5 / 0.75 / 1.0. `NextSpread` of the client state is within **0.0001** of the server state, and `acc' == acc` exactly at the cadence points |
| constants | `COLTPYTHON_ACC_MAX == 0.875f`, `ACC_MIN == 0.625f`, `RECOVERY_RATE == 0.5f`, `RECOVERY_TIME == 1.0f` |

**USP guard:** `TestUSP` is unchanged and must still pass all its cases (rest, maximum, the 10-shot 0.15 s sequence,
recovery at 1.464 s, frame rate). Any USP failure fails the task.

### 10.2 `client/crosshair_selftest.cpp` (one new case, `TestColtPythonGap`)

At 1080p and fovY 73.74, using `TargetGap( SpreadToPixels( spread, 73.74f, 1080 ) / 2.25f, STILL, 0, true )`:
- the Colt's rest, 2× and 3× spreads give gaps **6.79 / 9.59 / 12.38** (±0.02);
- the gaps strictly increase;
- all are below `kMaxGap` (no clipping).

The spreads come from `GetProfile( WEAPON_COLTPYTHON )` and `NextSpread`, not from literals, so the test proves
that the crosshair reads the same function as the bullet.

### 10.3 Smoke evidence (logs in `evidence/`, screenshots in `.tools\p11m\`)

Setup: `scripts\run.bat x64 +map de_crossfire` (SP) with `developer 2`, `tf_spread_debug 1` (client `TFSPREAD`,
`TFCROSS` and the readout) and `tf_spread_log 1` (server `TFSPREAD`). Then `sv_cheats 1`, drop the USP (G),
`give colt-python`, `give ammo_357mag`.

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build of `scripts\build-game.bat` with `TF_DEV_TESTS`; `tf_accuracy_selftest`, `crosshair_selftest`, `tf_weapons_selftest` | build clean; all PASS, 0 failed (`E1-selftests.txt`) |
| E2 | SP: rest ≥ 2 s, fire 1 shot | `TFSPREAD ... w=Colt Python ... acc=0.875 ... spread=0.0087` on the client and on the server |
| E3 | SP: press fire as fast as allowed for 4 shots | the logged spreads rise: 0.0087, then ≈ 0.0175, then 0.0262, 0.0262. Each line's `spread` equals `0.06984 × (1 − clamp(acc + 0.5 × age, 0.625, 0.875))` from its own `acc` and `age` (±0.0001); human timing makes the ages ≥ 0.75 s, so the formula check is the criterion |
| E4 | SP: after E3, wait 0.5 s, fire; rest 2 s; fire 1, wait ≈ 1.0 s, fire | the shot after 0.5 s is wider than rest; the shot after ≥ 1.0 s logs `spread=0.0087` again (recovery) |
| E5 | SP crosshair: screenshots at rest, ≈ 0.2 s after a shot, ≈ 0.8 s after, ≈ 1.6 s after; line style and circle style (`tf_crosshair_style`) | the crosshair is visibly open after the shot and back to rest at 1.6 s; the `tf_spread_debug` readout's "next shot" reads 0.0262 → ≈ 0.0175 → 0.0087 in the same frames; the line gap never clips (below 15 units) |
| E6 | SP: the E3 sequence while running, ducking and jumping | the same spreads as standing (movement off, OQ-M2); only the base gap of the line crosshair moves with movement (pre-existing P10b factor) |
| E7 | listen server `+maxplayers 4` + a second client B with the Colt, `cl_lw 1`, then `cl_lw 0`; B fires 4 quick shots and 1 rested shot | for every shot, B's client `TFSPREAD` matches the server's within ±0.0001. With `cl_lw 0` B's crosshair still opens and closes (the `TFAccuracy` message path). No `Host_Error` (`E7-listen.txt`) |
| E8 | USP regression: SP with the USP, 10 shots at the fastest rate | the logged spreads equal the P11c sequence (0.0080 … 0.0400) |

### 10.4 Lint

None (the project has no lint step).

## 11. Risks

- **R1: the plateau.** A single shot holds the crosshair at the 3× cap for 0.5 s before it closes. Players may read
  that as "stuck". It is true to the spread, but OQ-M3 offers the alternative.
- **R2: the circle style at rest.** The rest radius (6.3 px at 1080p) is below `kMinRadius` (11.25 px), so the circle
  is drawn at its minimum at rest and at 2× (12.6 px) it barely grows. The 3× radius (18.9 px) is clearly larger.
  The line style, the default, shows every step. This is pre-existing P10b behaviour, so it is only noted.
- **R3: human timing in E3.** Shots are never exactly 0.75 s apart. The pass criterion is therefore the formula
  check on each logged `acc` and `age`, not fixed values (except for the rested shot).

## 12. Proposed `description.txt` (for the product-owner / human to create)

```
P11m — Colt Python: per-shot spread penalty and recovery (requested by the human on 2026-11-29)

Feature F11.13 (proposed). Depends on: P11i (the Colt), P10a (accuracy model), P10b (dynamic crosshair), as merged.
Fork base: tf-base-20 (release tf-base-21). Blocks: nothing.

Requirement (human's words, relayed by the coordinator):
  "The Colt has high damage and high recoil, so I expect the crosshair to expand when it fires." The human chose a
  REAL accuracy penalty over a visual-only kick (2026-11-29).

User story:
  - As a player, I see the Colt's crosshair open after each shot and close as the gun settles, and my quick follow-up
    shots are really less accurate than a rested shot.

Acceptance criteria:
  1. The first shot after full recovery has exactly Half-Life's 1-degree cone (spread 0.00873).
  2. Each shot widens the spread for a short time: a shot fired at the fastest rate (0.75 s) has twice the rested
     spread, the next one three times; it never exceeds three times.
  3. With no further shots, the spread returns to 0.00873 within 1 second after one shot and within 1.5 seconds after
     rapid fire.
  4. The crosshair opens after a shot and closes during recovery. It always shows the spread the next bullet would
     have (the same calculation drives both).
  5. Moving, ducking and jumping do not change the Colt's spread (Half-Life feel kept).
  6. Single-player and multiplayer, with weapon prediction on and off (cl_lw 1 and 0): the client's spread agrees
     with the server's.
  7. The HK USP behaves exactly as before.
  8. The recoil (punch -10), damage, fire rate (0.75 s), magazine and all other Colt behaviour are unchanged.

Existing tests: the P11i self-test checks "every Colt shot is 0.00873 after a burst" and "the Colt is a Fixed
profile"; both change (accepted by the human's choice of a real penalty, 2026-11-29).
```

## 13. Open questions (defaults chosen; none blocks)

- **OQ-M1 — Numbers.** Default: §3 (2× at the cadence, 3× cap, recovery 1.0 s / 1.5 s). Alternatives:
  - gentler (`rate 0.25`, `window 1.0`, `accMin 0.75`, which gives 1.5× at the cadence and a 2× cap);
  - stronger (`accMin 0.5`, which gives a 4× cap, but the line gap then clips at 1080p).
- **OQ-M2 — Movement and jump penalties.** Default: **off** (§4).
- **OQ-M3 — The hold at the cap after one shot.** Default: **keep it** (true spread, CS-like). The alternative is
  `accMin 0.375` (no hold after one shot, but a 5× cap that clips the crosshair). Not recommended.
- **OQ-M4 — Reset on deploy and reload.** Default: unchanged (back to rest). It is moot in practice (§5).
