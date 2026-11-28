# P10a — Accuracy model: implementation plan

- **Phase:** PLAN ONLY. No code, no branches, no commits, no changes to `game/primext` until the human approves.
- **Inputs:** `description.txt`, `architecture-design.md` (human: "defaults are fine", so OQ-A1..OQ-A5, OQ-B1..OQ-B3
  and deviations D1-D4 stand as the architect wrote them), `../goal.md`, `../architecture.md`. P10b was read only
  for the API P10a must expose (`GetLocalAccuracySample`, `LocalNextSpread`, the profile table, `Movement`).
- **Test map:** `de_crossfire` (the human said that is enough), listen server plus one single-player check.
- **Existing tests touched:** none (the repo has no test suite). **Database impact:** none, no DBML.
- **New environment variables:** none. Config is cvars (`tf_spread_debug`, `tf_spread_log`). The README gets an
  "Accuracy" section (cvars, test method), not an Environment Variables row.

## 0. description.txt confirmation gate (I do not edit the file)

All three change requests are **approved**. The product-owner applies the wording below. Reasons and exact text:

### OQ-A1 (MP5 and Shotgun movement terms borrowed from CS crosshair factors): APPROVED

Reason: CS 1.6 has no moving or crouch term for the MP5 Navy and no state term at all for the M3, so criteria 2, 3
and 4 (and 9 for the Shotgun) cannot be met by literal CS numbers. The human accepted the defaults. The factors come
from CS's own crosshair rules, so the feel stays CS-like. One consequence the architect did not spell out: with
OQ-A5 (MP5 first shot has zero spread) the MP5 first shot is 0 in every state including air, so criteria 2, 3 and 4
cannot be shown on a single MP5 first shot. They must be shown on a burst (second shot onward). The wording below
states this so the tester does not file a false failure.

Suggested wording (replace criteria 2, 3, 4):

  2. Running gives a wider shot group than resting; walking falls in between. For the MP5 the comparison is made on
     the shots after the first (the CS MP5 first shot has zero spread in every state).
  3. Airborne (jumping or falling) gives a wider shot group than running. Same MP5 rule as criterion 2.
  4. Crouched and still gives a tighter shot group than standing still. Same MP5 rule as criterion 2.

Suggested addition to the "Decided input" block:

  - CS 1.6 has no moving or crouch spread term for the MP5 Navy, and no state term for the M3. Tactical Force adds
    them using CS's own crosshair factors: moving x1.5 (blended by speed, up to 250 u/s), crouched x0.5, and for the
    Shotgun only airborne x2 (the MP5 keeps CS's own airborne x5). The Shotgun secondary resting spread
    (0.1345) is the M3 value scaled by Half-Life's double/single ratio. These are TF extensions, not CS values.

### OQ-A2 (keep CS's real-time recovery formula; Python never widens, Glock primary barely): APPROVED

Reason: the CS formula is the only source for "CS-profile" values (criterion 7), and the alternative changes recovery
times away from the CS profile (criterion 6). The cost is that criterion 5 cannot hold literally for the Python at
Half-Life's 0.75 s cycle (it recovers fully in 0.4 s). My own check of the numbers: Glock primary at its 0.3 s cycle
loses net 0.0069 accuracy per shot (spread rises about 0.0007 per shot), so it only reaches its maximum after about
43 shots, more than a 17-round magazine. Glock secondary (0.2 s cycle) reaches maximum in about 9 shots; MP5 in 10.

Suggested wording (replace criterion 5):

  5. Holding fire widens the spread with each shot, up to the weapon's CS-profile maximum, at Half-Life's existing
     fire rate. This is measurable for the Glock secondary (maximum after about 9 shots) and the MP5 (maximum from
     the 10th shot). The Glock primary widens slightly per shot and does not reach its maximum within one magazine.
     The Python does not widen at its 0.75 s cycle because the CS recovery (0.4 s) is shorter than the cycle. The
     Shotgun does not widen (see criterion 7). These are consequences of keeping CS's real-time formula.

Suggested addition to criterion 6 (end): "The Python's partial recovery is only observable if it is fired again
within 0.4 s of a shot."

### OQ-A4 (no sustained-fire widening for the Shotgun): APPROVED

Reason: CS's M3 has a fixed cone, so a CS-profile Shotgun has no widening, maximum or recovery to match. The human
accepted the default. Criterion 9 only needs the movement, crouch and air rules, which OQ-A1 supplies.

Suggested wording (replace criteria 7 and 9):

  7. Each bullet weapon's resting spread, widening per shot, maximum and recovery match its CS profile. The
     architecture design lists the values and their source. The Shotgun has no widening, maximum or recovery (the
     CS M3 has none). Its resting spread is the CS M3 cone (primary) and the same cone scaled by Half-Life's
     secondary/primary ratio (secondary).
  9. The Shotgun's pellet pattern follows the same movement, crouch and air rules (TF extension factors, see
     "Decided input"); primary and secondary keep their relative difference. Holding fire does not widen it.

Criteria 1, 8, 10-14 need no change. Criterion 6 and 7 wording above is the only other text touched.

## 1. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (fork, `game/primext`) | `tf/p10a-accuracy-model` | tag `tf-base-4` | One PR into fork `master`, four commits (M1-M4), merge commit, tag `tf-base-5`. |
| `redplane/tactical-force` (`hl`) | `features/p10a-accuracy-model` | `main` | One PR: gitlink bump to `tf-base-5`, README "Accuracy" section, this plan, `evidence/` (text logs only). Ready for review, not draft. |

Order: fork PR first (merged and tagged only after M1-M4 evidence passes), then the `hl` PR. Per the standing merge
authorization I may merge my own PRs once tests pass; no branch or repo deletions. Fork commits carry no
`Backport-of` trailer. Commit messages end with the Co-Authored-By line. No Valve/CS content or screenshots are
committed (they live in `.tools\p10a\`, git-ignored). The engine submodule is not touched. P10b branches from
`tf-base-5`, so the tag must exist before P10b starts.

**Step 0 (first thing after approval), report before coding if anything does not match:**
1. Re-verify every file:line in the design against `tf-base-4` (`mp5.cpp:89`, `shotgun.cpp:86,156`, `python.cpp:135`,
   `client.cpp:1630-1695`, `player.cpp:2609`, `weapon_predicting_context.cpp:96,135,170-288`, `cdll_int.cpp:343`).
2. Re-check every number in section 3 of the design against the ReGameDLL commit `1f16a7f2...` (fetch the five
   files; they are reference only and are not copied into the repo; the code table carries `[RGD] file:line` comments).
3. Confirm `TF_DEV_TESTS` wiring in the fork (P9 `tf_minimap_selftest` precedent) and that `delta.lst` is copied by
   `scripts\build-game.bat` (R2), and that `iuser1`, `fuser1` for the four weapons are unused.
4. Confirm `ENGINE_CANSKIP` reflects `cl_lw` (R4); if not, use the userinfo fallback from the design.
5. Confirm how `CBaseWeaponContext` instances persist between predicted frames on the client (state must round-trip
   only through `weapon_data_t`, so a re-run command reproduces the same result).

## 2. Milestone M1: pure model and self-test (no gameplay change yet)

| File (fork, under `game/primext/`) | Change |
|---|---|
| `game_shared/weapons/tf_accuracy.h`, `tf_accuracy.cpp` | NEW. Namespace `tf_accuracy`, API exactly as design 6.1: `ProfileKind`, `FireMode`, `Tier`, `Profile`, `Movement`, `State`, `kRunRef`, `kAgeCap`, `GetProfile`, `ResetState`, `NextAccuracy`, `TierBase`, `NextSpread`, `ConsumeShot`, `AdvanceAge`, `Quantize`, `TierName`. Constexpr profile table with `[RGD]`/`[CSC]` citations and a `TF extension` comment on every number that is not CS. Pure functions, no engine calls, so they compile into both DLLs and into the selftest. Picked up by the existing `game_shared/weapons/*.cpp` GLOBs. |
| `client/tf_accuracy_selftest.cpp`, `client/CMakeLists.txt` | NEW, `TF_DEV_TESTS` only. Console command `tf_accuracy_selftest`; prints `PASS`/`FAIL <case>` and a summary line. |

M1 exit: E1 (clean x64 build, new files warning-free), selftest passes. Gameplay is unchanged at this point.

## 3. Milestone M2: weapons and prediction (server and client agree)

| File | Change |
|---|---|
| `game_shared/weapon_layer.h` | add `virtual int GetPlayerFlags() = 0;` |
| `server/server_weapon_layer_impl.h/.cpp` | `GetPlayerFlags()` returns `m_pWeapon->m_pPlayer->pev->flags`. |
| `client/client_weapon_layer_impl.h/.cpp` | `GetPlayerFlags()` returns `m_playerState.flags`. |
| `client/weapon_predicting_context.cpp/.h` | `ReadPlayerState`: `flags` from `to->client.flags` (post-move, line 96); `Read/WriteWeaponSpecificData` and weapon-state read/write carry `fuser1` (accuracy), `iuser1` (shots), `fuser4` (age) for profiled weapons; `UpdateWeaponTimers` calls `AdvanceAge(..., cmd->msec / 1000.0f)`. |
| `game_shared/weapon_context.h/.cpp` | member `tf_accuracy::State m_accuracy` (reset in constructor), `AccuracyProfile()`, `ConsumeShotSpread(FireMode)` (builds `Movement` from the layer: flags, `GetAbsVelocity`-equivalent speed; quantises; logs under `tf_spread_log`); `ResetState` on `DefaultDeploy` (after `CanDeploy`), `DefaultReload` (success), `Holster`, shotgun special reload start. Not added to `DATADESC`, so SP load starts at resting. |
| `game_shared/weapons/glock.cpp`, `python.cpp`, `mp5.cpp`, `shotgun.cpp` | literal spread replaced by `ConsumeShotSpread(mode)`, placed after the empty, underwater and clip checks (so a dry click changes nothing, D3) and before `FireBullets`; `IsMultiplayer()` spread branches removed (`mp5.cpp:89`, `shotgun.cpp:87,157`); pellet counts and view punch calls untouched. |
| `server/client.cpp` | `GetWeaponData` writes the three fields for profiled weapons. |
| `server/player.cpp` | `UpdateWeaponTimers`: `AdvanceAge(..., gpGlobals->frametime)`. |
| `game_dir/delta.lst` | add `DEFINE_DELTA( fuser4, DT_SIGNED \| DT_FLOAT, 22, 1000.0 )` to `weapon_data_t`. |
| `server/game.cpp` (where `tf_radar_hz` is registered) | `tf_spread_log` cvar. |

M2 exit: E3, E4, E5, E6, E7, E9, E10 (weapon switch, reload, dry click, SP save/load), E13, E14 pass with
`cl_lw 1` (prediction on); no `Host_Error`.

## 4. Milestone M3: client sample API, fallback message, readout

| File | Change |
|---|---|
| `client/weapon_predicting_context.h/.cpp` | `LocalAccuracySample`, `GetLocalAccuracySample`, `LocalNextSpread` exactly as design 6.4 (this is the P10b contract; signatures must not drift). Sample captured at the end of `PostThink` when `runfuncs` is true. `cl_lw 0` path rebuilt from `TFAccuracy` plus `ref_params` and `gHUD` duck state. |
| `server/user_messages.cpp` (+ header), `server/player.cpp` | `gmsgTFAccuracy`, `REG_USER_MSG("TFAccuracy", -1)`; sent on every counted shot and on reset, to a client that does not predict (`!ENGINE_CANSKIP`), unreliable. Payload: `BYTE weaponId`, `SHORT accuracy*1000`, `BYTE shots`. |
| `client/hud.cpp`, `client/hud.h` | `HOOK_MESSAGE(TFAccuracy)`, `CHudSpreadDebug` member, `Init`/`VidInit`. |
| `client/hud_spread_debug.cpp`, `client/CMakeLists.txt` | NEW readout drawn with `DrawHudString` when `tf_spread_debug 1` (default 0, layout as design 6.5, shows `[predicted]` or `[server]`). |

M3 exit: E8 (listen server plus second client, `cl_lw 1` and `0`), E11, E12.

## 5. Milestone M4: evidence, README, PR

- Run E1-E14 per design 9.2. Logs (text) go to `plans/.../p10a-accuracy-model/evidence/` with an `evidence/README.md`
  mapping each run to the criterion. Group metric (RMS and max of `hypot(dx, dy)`) computed by a script in `.tools\`
  (not committed). Screenshots stay in `.tools\p10a\`.
- Shot-group runs use `sv_cheats 1`, `skill 3` / `sv_aim 0`, `tf_spread_log 1`, `tf_spread_debug 1`, 256 units from a
  flat wall.
- README "Accuracy" section: cvars, the tester readout, the shot-group method, the OQ-A1/A2/A4 consequences.
- Fork PR, merge, tag `tf-base-5`; then the `hl` PR with the gitlink bump. Ready for review.

## 6. Test cases

There is no test framework; tests are the `TF_DEV_TESTS` selftest `tf_accuracy_selftest` (client, pure-function
cases, defined in `client/tf_accuracy_selftest.cpp`) plus the logged smoke runs E1-E14 from the design. Branch
coverage target: every `if`/clamp/`switch` in `tf_accuracy.cpp` is hit by at least one selftest case.

### 6.1 Selftest, per function

| Function | Cases |
|---|---|
| `GetProfile` | Glock, Python, MP5, Shotgun return non-null with kinds Pistol, Pistol, Shots, Fixed; every other weapon ID (crowbar, satchel, snark, tripmine, egon, gauss, crossbow, RPG, hornet, handgrenade), 0, -1, `MAX_WEAPONS` return nullptr. |
| `TierBase` | air (any duck, any speed) returns the air tier; ground still standing -> stand; ground still ducking -> duck; speed 1 -> t = 0; speed 125.5 -> t = 0.5; speed 250 -> t = 1; speed 400 -> t = 1 (clamped); speed 0.5 (below the 1 u/s dead zone, t clamped to 0); ducking and moving blends from the duck tier; `Secondary` uses the secondary tier. |
| `NextAccuracy` Pistol | first shot after `ResetState` = accMax; accuracy at accMin boundary clamps low (age 0 after a long burst); partial age linear (`+K*age`); long age clamps to accMax. |
| `NextAccuracy` Shots | kEff 0 -> 0; age < 0.4 no decay; age 0.4 + 3*0.0225 -> 3 fewer shots; decay beyond shots -> 0 (no negative); cap 0.75 for k >= 9. |
| `ConsumeShot` | Pistol stores `accNext - W*K`, age 0; Shots stores `min(kEff+1, 15)` (cap case) and age 0; Fixed leaves state untouched; returned spread equals `NextSpread` evaluated just before. |
| `NextSpread` | Pistol `base*(1-acc)`, Shots `base*acc`, Fixed `base`. |
| Profile table | every Resting and Maximum cell of design 3.2 recomputed within 1e-4 (Glock primary 0.0100/0.0400, secondary 0.0300/0.1200, Python 0.0130/0.0585, MP5 ground 0/0.0182/0.0187/0.0196/0.0209/0.0225/0.0245/0.0269/0.0296 then 0.0300, MP5 air x5, Shotgun 0.0675 and 0.1345 with ratio 1.992); Glock secondary > primary in all four tiers (criterion 8). TF extension rows: MP5 moving 0.06 and duck 0.02 base, Shotgun moving x1.5, duck x0.5, air x2. |
| Sequences | Glock secondary 10 shots at 0.2 s reach accuracy 0.6 by shot 10, back to 0.9 at age 1.42 s, partial at 0.7 s; Glock primary 17 shots at 0.3 s widens monotonically by about 0.0007 per shot and stays below the 0.0400 maximum (documents OQ-A2); Python 6 shots at 0.75 s stays at 0.0130 (documents OQ-A2); MP5 30 shots at 0.1 s hits 0.0300 cap; 0.2 s pause unchanged; 0.6 s pause gives kEff 7 and spread 0.0269; 0.8 s pause gives kEff 0 (resting, spread 0); Shotgun repeated shots never change. |
| Frame-rate independence | the same 10-shot MP5 and Glock sequences with `AdvanceAge` in steps of 1/30, 1/60, 1/144, 1/1000 s give identical spreads (within 1e-6 for Shots, within 0.001 for Pistol, the quantisation step). |
| `AdvanceAge` | negative input ignored; cap at 10. |
| `Quantize` | 0.12345 -> 0.123; 0.1235 -> 0.124; idempotent. |
| `ResetState` | Pistol (accMax, age 10), Shots (shots 0, age 10), Fixed (no change). |
| `TierName` | "air", "move" (t = 1), "walk" (0 < t < 1), "duck", "stand". |

### 6.2 Smoke runs (per design 9.2, pass conditions as written there)

E1 clean build; E2 `tf_accuracy_selftest` all PASS on `de_crossfire`; E3 resting values; E4 group order
crouched < standing < walking < running < airborne (MP5 on shots after the first; Python criterion 5 per the OQ-A2
wording); E5 holds and recovery; E6 Shotgun modes and the 1.99 ratio; E7 SP equals MP; E8 listen server with a second
client, predicted vs server lines equal (spread within 0.001, `(dx, dy)` within 0.0005), group stats equal with
`cl_lw 1` and `0`, readout shows `[server]` with `cl_lw 0`; E9 `fps_max 30/60/144/0`; E10 resets and dry click;
E11 two firing players independent; E12 ladder, swimming, wading, landing; E13 Python zoom; E14 other weapons
unchanged and view punch unchanged. All logs scanned for `Host_Error` and new warnings.

### 6.3 Not testable automatically (stated honestly)

- Visual view-punch comparison (criterion 13) is a manual check against `tf-base-4` behaviour; no automated test.
- Network disagreement from a mismatched `delta.lst` (R2) is caught only by E8, not by the selftest.
- `cl_lw 0` quantisation: server age accumulates float `frametime`, the client integer `msec`; an occasional 0.001
  difference in accuracy is expected and is within the stated E8 tolerance.

## 7. Risks carried from the design

R1 client/server disagreement (mitigated by one shared implementation, quantised state, post-move flags, E8
line-by-line), R2 `delta.lst` mismatch, R3 single-player becomes harder (accepted), R4 `ENGINE_CANSKIP` semantics.

## 8. Items for the human to decide

1. Apply the criteria wording in section 0 through the product-owner (the MP5 first-shot caveat on criteria 2-4 is
   new information relative to the architect's note).
2. Whether to revisit OQ-A5 (the architect recommended `acc(0) = 0.45`, the human said the defaults stand). The plan
   follows the default. With it, the P10b MP5 circle does not react to movement before the first shot.
