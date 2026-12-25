# P15cl.2 - Special Force bots in a Ghost match hit 30 % less often - architecture design

**Status: AWAITING HUMAN CONFIRMATION** (questions L2.1 - L2.4). Nothing is implemented. No existing test changes.

- **Task:** `p15cl2-sf-ghost-aim-cut` (P15cl.2, item 5 first part of the human's 2026-12-25 Ghost feedback; feature F15cl.2).
- **Depends on:** P15bb.3, P15cf.3, P15cf.9.
- **Goal:** a Special Force bot of a Ghost match lands 30 % fewer aimed shots on a ghost than today, at every distance.
- **Single-player / multiplayer:** bots and Ghost are multiplayer only; keyed on `tf_ghost_server::MatchOn()` and a ghost target, false in single-player.

---

## 0. QUESTIONS for the human

| # | Question | Architect's default |
|---|----------|---------------------|
| L2.1 | Only the Special Force **bots**, or also human Special Force players (their guns' spread)? | Bots only. |
| L2.2 | "30 %" = **30 % fewer hits** (today's hit share x 0.70), or 30 % wider spread (cone x 1.3, which is fewer than 30 % fewer hits at short range)? | 30 % fewer hits. |
| L2.3 | At what distance? Today's "x 0.5 against a ghost" (P15cf.9) is measured at 20 m; the aim error is an angle, so at 2 - 10 m (where a ghost charges) a bot still hits nearly every shot. **A**: 30 % fewer hits **at every distance** (the cut is computed at the shot's real distance); **B**: 30 % fewer at 20 m only (a further x0.7 on the 20 m share: almost no change at close range). | A (B would barely change what you saw). |
| L2.4 | On top of the existing x 0.5 (P15cf.9), or instead of it? | On top (both apply). |

Worked example (rule A, an expert rifleman, standing ghost; numbers to be confirmed by the self-test and the live measurement): today at 20 m about
32 % of the rays hit, at 5 m nearly 100 %; after the cut about 22 % at 20 m and about 70 % at 5 m.

---

## 1. What exists

- `tf_bot::BotAimAccuracy` (hit share at the 20 m reference), `GhostAimAccuracy` (x `kGhostAimFactor` 0.5, P15cf.9), `BotAimRadiusFor`,
  `BotAimConeDeg`, `BotAimDirection` -> `tf_npc_aim::DeviateByCone( axis, coneDeg, rollA, rollB )` (`game_shared/bot/tf_bot_aim.{h,cpp}`).
- `CTfBot::AimShot` (`server/bot/tf_bot_brain.cpp:643`) is the one place every bot shot gets its error, also the ghost check and attack shots
  (`server/bot/tf_bot_ghost_run.cpp`). The cone is fixed by the 20 m share, so the share at distance d grows as d shrinks.

## 2. Design

- **D1 (the rule).** A new pure function computes the aim cone that gives `kGhostSfHitCut` (0.70) times today's modelled share **at the shot's real
  distance**: today's disc radius at the reference `r0 = BotAimRadiusFor( acc, crouched )` (acc already x 0.5); the body rectangle projected to the
  reference plane at distance d: `halfW' = halfW x kAimRefRange / d`, `halfH' = ... `; today's share `s0 = DiscInRectShare( r0, halfW', halfH' )`;
  the wanted share `s1 = kGhostSfHitCut x s0`; the new radius `r1 = BotAimRadius( 100 x s1, halfW', halfH' )`; the cone `atan( r1 / kAimRefRange )`,
  capped at `tf_npc_aim::kMaxDeviationDeg`. d is clamped to at least 32 u (NaN or <= 0 -> 32 u).
- **D2 (where).** `CTfBot::AimShot` gets the distance to the target (already known by every caller: the fight, `GhostAttackFire`, the check step, P15cl.3's
  probe and guess fire) and, when the target is a living ghost of a Ghost match and the bot is a Special Force bot, uses D1's cone through
  `tf_npc_aim::DeviateByCone`; every other shot is unchanged.
- **D3 (log).** The existing test-build `TFBOT aim ... ghost=1` lines get `cut=0.70 share0=<s0> share=<s1>`.
- **D4 (constants).** `kGhostSfHitCut = 0.70f` in `game_shared/bot/tf_bot_ghost.h` beside `kGhostAimFactor`; changed only by the human.

## 3. Database changes
None.

## 4. API changes
None.

## 5. Environment variables
None.

## 6. Tests to define

- `client/tf_bot_selftest.cpp` `TestGhostSfHitCut`: for acc 32 / 34 / 50 %, standing and crouched, d = 3, 5, 10, 20, 40 m: the share of the new cone
  (computed back with `DiscInRectShare`) is 0.70 x s0 within 0.01; d = 0, negative, NaN use 32 u; the cone never exceeds `kMaxDeviationDeg`;
  acc 0 -> the cap; a target so near that s0 = 1 gives s1 = 0.70.
- `server/bot/tf_bot_aim_test.cpp` (`tf_test_botaim`, test build): a new mode `ghost <m>` that fires N = 400 aim rays of a Special Force bot at a ghost dummy at
  m metres through the real `AimShot` and traces the real hit boxes; ok when the measured share is 0.70 x the measured share with the cut off
  (`tf_dev_ghost_hitcut 0`, test-build cvar) within +-5 points, at 3, 5, 10 and 20 m.
- **Existing tests that must change:** none (`TestGhostAim` keeps `GhostAimAccuracy` as is).

## 7. Files to create / change

- `game/primext/game_shared/bot/tf_bot_ghost.{h,cpp}` (`kGhostSfHitCut`, `GhostSfAimConeDeg`), `game/primext/game_shared/bot/tf_bot_aim.h` (no change
  of existing signatures), `game/primext/server/bot/tf_bot.h` / `tf_bot_brain.cpp` (`AimShot` takes the distance), `tf_bot_ghost_run.cpp` (callers),
  `game/primext/server/bot/tf_bot_aim_test.cpp`, `game/primext/client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md` (the P15cf.9 Aim sentence).

## 8. Contract

```cpp
namespace tf_bot {
constexpr float kGhostSfHitCut = 0.70f;		// P15cl.2 (human 2026-12-25): a Special Force bot lands 30 % fewer aimed shots on a ghost, at every distance
// the aim cone (degrees) whose modelled hit share at distU is kGhostSfHitCut x the share of today's cone (accuracyPct is the 20 m share after GhostAimAccuracy)
float GhostSfAimConeDeg( float accuracyPct, float distU, bool targetCrouched );
}
// CTfBot
tf_bot::Vec3 AimShot( CBasePlayer *pl, int targetEnt, const tf_bot::Vec3 &axis, float distU, float timeOnTarget, float rollA, float rollB, float &acc, float &cone );
```
Test build only: cvar `tf_dev_ghost_hitcut` (default 1; 0 = the cut off, for the A/B measurement).

## 9. Evidence (test build)
`tf_test_botaim ghost 3|5|10|20` lines (both settings of `tf_dev_ghost_hitcut`), a short Ghost match on cs_italy_cz with the `TFBOT aim ... cut=` lines,
real-build smoke run.

## 10. Done when
Self-test and the live measurement pass; build clean; TACTICAL_FORCE.md updated; L2.1 - L2.4 answered.
