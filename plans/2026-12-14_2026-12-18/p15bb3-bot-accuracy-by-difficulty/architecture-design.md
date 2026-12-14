# P15bb.3: bot accuracy by difficulty: architecture design

- **Task:** `p15bb3-bot-accuracy-by-difficulty/`. Feature **F15bb.3** (human 2026-12-14; Q2-Q7).
- **Depends on:** none. Builds on P15o phase B (`AimAccuracy`, `AimDirection`, `DifficultyRow`) and P14d (`tf_npc_aim`, shared with the SP NPCs).
- **Branches:** fork `tf/p15bb3-bot-accuracy-by-difficulty` from the latest `tf-base-N`; hl `features/p15bb3-bot-accuracy-by-difficulty`.
- **Status: READY.** The existing self-test change of 6.3 (the pinned difficulty rows of `TestBotProfile` take the new accuracy numbers) was
  **approved by the human 2026-12-14** ("Approve all").
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today

- `DifficultyRow` (`game_shared/bot/tf_bot_profile.cpp` line 17): `aimMin` / `aimMax` / `aimIn` = 20 / 55 % in 1.6 s (easy), 35 / 75 % in 1.1 s, 50 / 88 % in
  0.7 s, 65 / 96 % in 0.4 s (expert). `AimAccuracy` interpolates by the time on target (`now - m_targetSince`); `AimDirection` deviates the shot axis with
  `tf_npc_aim::Deviate`: uniform over a disc of half-angle `45 deg x (1 - accuracy)`, the **same** mapping the SP NPCs use (`kMaxDeviationDeg` 45).
- The result is fired through the real weapon (`m_fireYaw` / `m_firePitch` replace the view for the shot), so the gun's own cone and the sustained-fire
  drop apply on top. Users: `FightStep` (`tf_bot_brain.cpp` line 452) and the last-seen fire (`tf_bot_ammo.cpp` line 340, 0.3 s on target).
- 90 % accuracy today = up to 4.5 degrees off = up to 62 u (1.6 m) at 787 u (20 m): most of those shots miss a man, which is why "accuracy" does not read
  as a hit share.
- The pinned self-test `TestBotProfile` (`client/tf_bot_selftest.cpp` line 56) checks all eight columns of the four rows.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | The ranges | `DifficultyRow::aimMin` / `aimMax` become **easy 40 / 60, normal 60 / 70, hard 70 / 85, expert 85 / 90**. `aimIn` (1.6 / 1.1 / 0.7 / 0.4 s), `reaction`, `turnRate`, `headshot` (5 / 15 / 30 / 45), `tapAccuracy` and `hearing` are unchanged. | Q3 / Q4 / Q6: low on first sight, rising to high while it stays on him; the rise times are not part of the request. |
| D2 | Bolt-action at expert | Pure `tf_bot::BotAccuracyRange( Difficulty, weaponId )` returns the row's range, except **expert with the AWP or the Scout -> 85 / 100**. `IsBoltAction( weaponId )` = `{ WEAPON_AWP, WEAPON_SCOUT }` (a self-test pins the set against the registry: every other SniperRifle / MarksmanRifle row, the AR-10 and the Dragunov included, is not bolt-action). | Q4: "expert 85-90 % for every gun except the AWP and the Scout (85-100 %)". |
| D3 | What the percentage means (Q2 (b)) | Accuracy p = the share of aimed shots whose **aim ray** lands on the target's body at the **reference range `kAimRefRange` 787 u (20 m)**, a still target, before the weapon's cone and the sustained-fire drop. Model: the aim error stays uniform over a disc (the shape `Deviate` already uses); the target is a rectangle centred on the aim point, **half-width `kBodyHalfWidth` 12 u, half-height `kBodyHalfHeight` 32 u standing / 20 u crouched** (starting values, calibrated in game, D6). Pure `BotAimRadius( p, halfW, halfH )` finds by bisection the largest disc radius c (u, at 787 u) whose share inside the rectangle, `DiscInRectShare( c, halfW, halfH )` (closed form: the disc area inside |x| <= halfW, |y| <= halfH over the disc area), is at least p; the cone half-angle is `atan( c / 787 )` and is **fixed by accuracy, not by the shot distance**, so a farther target is hit less often and a nearer one more (edge cases). Results with the starting values: 40 % -> c 35.0 u (2.54 deg), 60 % -> 24.4 u (1.78), 70 % -> 20.5 u (1.49), 85 % -> 16.1 u (1.18), 90 % -> 14.9 u (1.08), 100 % -> 12.0 u (0.87: every ray on the body). | AC1: "reads as the share of aimed shots that land on the target's body at normal fighting range". 20 m is a normal CS-style engagement range indoors and on dust2 mid; the architect states it as AC1 asks. |
| D4 | Bots only; NPCs unchanged | New `tf_npc_aim::DeviateByCone( axis, coneDeg, rollA, rollB )` (the existing disc sampling with the cone given in degrees); `Deviate` becomes a one-line call of it with `ConeHalfAngleDeg( accuracy )`, so the NPC results are bit-for-bit the same (its self-tests stay). The bots call the new `tf_bot::BotAimDirection( axis, accuracy, targetCrouched, rollA, rollB )`. `AimDirection` (the old bot mapping) stays for its existing self-test and is no longer called by bot code; a comment says so. | Q7, AC6. |
| D5 | Where it applies | `FightStep` (every gun, shotgun pull = one aimed shot: the deviated axis is one view, the pellets spread from it), the last-seen fire (`tf_bot_ammo.cpp`, with `BotAccuracyRange` and 0.3 s on target, as today), the P15ba.8 aimed parts (the aim point is the part; the error is the same). Not: the knife (`MeleeFightStep` has no aim error), grenade throws (`SolveAim`), the head-shot roll, tap fire (`DecideFire` reads the weapon's sustained accuracy, unchanged). The test log `TFBOT aim` prints the new cone. | Q5, Q6, AC4 / AC5. |
| D6 | Calibration against the real hitboxes | The test stage `tf_test_botaim` (6.2) traces the bot's deviated aim rays (no shot fired, so no weapon cone and no sustained drop) against a still standing target at 787 u and counts the rays that meet his body hitboxes (`tr.pHit == target`, hit group 1-7). The developer sets `kBodyHalfWidth` / `kBodyHalfHeight` so the measured share is within **+-5 points** of p at both ends of every row (400 rays per point); the values are documented in TACTICAL_FORCE.md. | The model rectangle is a stand-in for the model's hitboxes; the in-game number is what the human asked for. |
| D7 | The sustained-fire rule and the weapon cone | Unchanged and on top (the shot leaves through the weapon). The real hit share in a long burst is lower (edge case). | Project rule. |
| D8 | Bots and SP / MP | Bots are multiplayer only; SP NPC aim identical (D4). | Bots-MP-only decision; Q7. |

## 2. Database / API / network / environment

None.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_aim.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kAimRefRange = 787.0f;		// u (20 m): the range at which the accuracy reads as a hit share
constexpr float kBodyHalfWidth = 12.0f, kBodyHalfHeight = 32.0f, kBodyHalfHeightCrouched = 20.0f;	// D3, calibrated by D6
struct AccuracyRange { float low, high; };
bool IsBoltAction( int weaponId );					// AWP, Scout
AccuracyRange BotAccuracyRange( Difficulty d, int weaponId );		// D1, D2
float BotAimAccuracy( Difficulty d, int weaponId, float timeOnTarget );	// low -> high over the row's aimIn (tf_npc_aim::CurrentAccuracy)
float DiscInRectShare( float radius, float halfW, float halfH );	// 1 for radius <= min( halfW, halfH ); 0 for NaN / radius <= 0 handled as 1
float BotAimRadius( float accuracyPct, float halfW, float halfH );	// D3 bisection (30 steps); p >= 100 -> min( halfW, halfH ); p <= 0 -> the 45 degree cap
float BotAimConeDeg( float accuracyPct, bool targetCrouched );		// atan( radius / kAimRefRange ), at most tf_npc_aim::kMaxDeviationDeg
Vec3 BotAimDirection( const Vec3 &axis, float accuracyPct, bool targetCrouched, float rollA, float rollB );
}
```

### 3.2 `game_shared/npc/tf_npc_aim.{h,cpp}`

`tf_nav::Vec3 DeviateByCone( const tf_nav::Vec3 &axis, float coneDeg, float rollA, float rollB );` and `Deviate` calls it (D4).

### 3.3 `game_shared/bot/tf_bot_profile.cpp`

The four rows: columns 3 and 4 as D1. Nothing else.

### 3.4 Server

- `server/bot/tf_bot_brain.cpp` `FightStep`: the accuracy is `BotAimAccuracy( m_difficulty, activeWeaponId, now - m_targetSince )`, the direction
  `BotAimDirection( axis, acc, targetCrouched, m_aimRollA, m_aimRollB )` (`targetCrouched`: the target entity's `FL_DUCKING`); the `TFBOT aim` test log adds
  `cone=<deg> range=<lo>-<hi>`.
- `server/bot/tf_bot_ammo.cpp`: the same for the last-seen fire.
- `server/bot/tf_bot_aim_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botaim` (6.2).

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_aim.{h,cpp}` (new) | 3.1 |
| fork | `game_shared/npc/tf_npc_aim.{h,cpp}` | 3.2 |
| fork | `game_shared/bot/tf_bot_profile.cpp` | 3.3 |
| fork | `server/bot/tf_bot_brain.cpp`, `tf_bot_ammo.cpp`, `tf_bot_aim_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt` | 3.4 |
| fork | `client/tf_bot_selftest.cpp` | 6.1, 6.3 |
| fork | `TACTICAL_FORCE.md` | "Bot accuracy (P15bb.3)": the table, the 20 m definition, the model and the calibrated body values; the P15o phase B aim line corrected |
| hl | plan folder | implementation plan, evidence, gitlink bump |

## 5. Edge cases

- A moving target: the bot aims at the 10 Hz memory position; the share falls (edge case, expected).
- A target at 40 m: the same cone covers twice the radius: about a quarter to a half of the 20 m share.
- A crouched target: the smaller rectangle gives a smaller cone for the same p, so the share at 20 m stays p.
- The P15ba.8 aimed part (an exposed arm): the cone is the body cone, so a small part is hit less often than p (correct: p is for the body).
- An unknown weapon id (the knife never reaches this code): the row range.

## 6. Tests

### 6.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotAccuracyTable`: `BotAccuracyRange` for every difficulty with a rifle (40/60, 60/70, 70/85, 85/90), the AWP and the Scout at expert (85/100) and at
  hard (70/85), the AR-10 and the Dragunov at expert (85/90); `IsBoltAction` over every registry row is true exactly for `weapon_awp` and `weapon_scout`;
  `BotAimAccuracy` at 0 s = low, at `aimIn` = high, halfway = the middle.
- `TestBotAimShare`: `DiscInRectShare` (radius 0 / below the half-width -> 1; a huge radius -> the rectangle area over the disc area; monotonic decreasing);
  `BotAimRadius` inverts it within 0.5 points for p = 40, 60, 70, 85, 90, 100; a deterministic 64 x 64 roll grid through `BotAimDirection` against the model
  rectangle at 787 u gives, for each difficulty, the low value at 0 s and the high value at `aimIn` within **+-2 points** (AC7 at the pure level); at 1574 u
  the share is lower than at 787 u; a crouched target at 787 u keeps the share.
- `TestNpcAimUnchanged`: `Deviate( axis, acc, a, b )` equals `DeviateByCone( axis, ConeHalfAngleDeg( acc ), a, b )` on a grid of inputs (NPCs bit-for-bit).
- The existing aim checks (`TestBotCombat`, lines 612-621) stay as they are and pass.

### 6.2 `tf_test_botaim <bot#> <target#> [dist] [n] [crouch]` (server, test build; `TFBOTAIMTEST ... ok|FAIL`)

Places the target still, standing (or crouched) at `dist` (default 787 u) in the open in front of the bot, with no head roll (`m_headAim` false); for the start
(0 s on target) and the settled value (`aimIn`) takes n deviated rays (default 400) and traces each from the bot's eye; prints `share-low=<%> share-high=<%>
expected=<lo>-<hi> weapon=<class>`; ok when both are within +-5 points. Also `fire <s>`: the bot shoots for real (weapon cone and sustained drop on top) and
the stage prints the real hit share (information only, expected lower than the table).

### 6.3 Existing tests that must change (approved by the human 2026-12-14: change `TestBotProfile`)

- **`TestBotProfile`** (`client/tf_bot_selftest.cpp` lines 59-65): the expected `aimMin` / `aimMax` columns change from 20/55, 35/75, 50/88, 65/96 to
  40/60, 60/70, 70/85, 85/90 (the human's table). No other column and no other check changes. Why: the row is the single source of the bot's accuracy range;
  the test pins it.
- **Alternative with no test change** (if the human prefers): keep the old row numbers, mark the two columns "unused by bots since P15bb.3", and put the new
  ranges only in `BotAccuracyRange`. Not recommended: the row would then show numbers no code uses.

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

1. Self-tests green, `TestNpcAimUnchanged` included.
2. Calibration (D6), MP de_dust2_cz `tf_mode classic`, one bot per difficulty with the AK-47, at 787 u in a long open line: `tf_test_botaim` standing and
   crouched; the table of measured shares in `evidence/extract-aim.txt`; the final `kBodyHalfWidth` / `kBodyHalfHeight` values.
3. Expert with the AWP and the Scout: share-high within +-5 of 100; expert with the AR-10: within +-5 of 90.
4. A shotgun (M3) at 787 u for hard: the aim share as the table (the pellets are not counted, one ray per pull).
5. `fire 10` per difficulty (real shots, information): the real hit share, lower than the table.
6. SP regression: SP fy_dust_c11 with the `tf_test_npc*` aim stage of P14d (or the NPC self-tests) unchanged.
7. Real-build smoke: MP de_dust2_cz with bots for 2 rounds, no `Host_Error`; SP fy_dust_c11 loads.

## 7. Risks

- Much deadlier bots: an expert now lands about 9 of 10 aimed shots at 20 m before the weapon cone (today, on the same model, about 6 of 10 once settled at 96 % and about 1 in 100 at its start value 65 %, a 15.8 degree cone). Combined with P15bb.2 a human
  outside the first seconds of a fight loses most duels against hard and expert bots; that is the request. Easy at 40-60 % is also stronger than today
  (20-55 % on the old mapping hit far less), so easy bots become harder too; the human asked for these numbers.
- The model rectangle is a stand-in for the hitboxes: D6 calibrates it; a player model change would need a re-run of `tf_test_botaim`.

## 8. Done when

6.1 self-tests pass; `tf_test_botaim` ok for every difficulty with the evidence table; the 6.3 test change confirmed by the human and applied; x64 test and real
builds succeed; the real-build smoke run is clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence.
