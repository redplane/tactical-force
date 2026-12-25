# P15cl.6 - A wounded ghost attacks when his group can take the fight, else the group flees and attacks later - architecture design

**Status: AWAITING HUMAN CONFIRMATION** (questions L6.1 - L6.6). Nothing is implemented. No existing self-test check changes; the P15cf.10 live
`check flee` scenario (one wounded ghost, one Special Force dummy) keeps its result under the default reading (alone -> flee).

- **Task:** `p15cl6-ghost-low-health-group-flee` (P15cl.6, item 3 of the human's 2026-12-25 Ghost feedback; feature F15cl.6).
- **Depends on:** P15cl.5 (groups, `GroupKnows`), P15cf.10 (flee spot, resume), P15cf.11 (a fleeing bot runs), P15cj.1 / P15cl.4 (flash, charge).
- **Goal:** the low-health decision of a ghost bot weighs its teammates against the Special Force near it: attack together, or flee together and come back.
- **Single-player / multiplayer:** keyed on `tf_ghost_server::IsGhost()`; bots and Ghost are multiplayer only.

---

## 0. QUESTIONS for the human

| # | Question | Architect's default |
|---|----------|---------------------|
| L6.1 | "low health" = which value? | Below 40 (of 100), today's flee threshold (`kFleeHealth`). |
| L6.2 | "fewer teammates (than the enemy)": count his **teammates without him** (2 ghosts vs 2 Special Force: 1 teammate < 2 -> flee) or **the group with him** (2 vs 2 -> attack)? | Without him, as written (so "alone" is always "fewer"). 2 ghosts vs 1 Special Force: attack; 3 vs 2: attack; 2 vs 2: flee. |
| L6.3 | "the enemy": which Special Force players count? | Those the group knows of (seen or heard in the last 3 s) within 20 m of the wounded ghost. |
| L6.4 | "he and his teammates will flee": the healthy teammates of his group flee with him? | Yes, every ghost bot of his group (each to its own safe spot). |
| L6.5 | "try to attack later": what does "later" look like? | After 10 s of quiet (today's resume rule) each bot goes back toward the last known position of the Special Force players it fled from (stalking, walking unless safe) for up to 30 s, then its mission. The C4 carrier goes straight back to its mission. |
| L6.6 | Today a ghost bot at **full** health also flees when 2 or more Special Force players are aware of it (P15cf.10). Keep that, or apply the same "teammates vs enemies" comparison to it? | Apply the comparison there too (a group that outnumbers them stays and fights); a lone ghost keeps fleeing. |

---

## 1. What exists
- `tf_bot::ShouldFlee( health, sfSeenMe, sfAware, sinceLastResume )` (`kFleeHealth` 40, `kFleeCooldown` 12 s), `PickFleeSpot`, `GhostRebelResume`,
  the flee states (0 none, 1 on the way, 2 at the spot) in `GhostRebelStep` (`server/bot/tf_bot_ghost_run.cpp`); `GhostStepRuns` makes a fleeing bot run.
- P15cl.5: `tf_ghost_bot::GroupOf`, `GroupSize`, `GroupKnows`.

## 2. Design

### D1 - the decision (pure)
- `enum class LowHealthChoice { None, Attack, Flee }`;
  `LowHealthChoice ChooseLowHealth( float health, int teammates, int enemiesNear, float sinceLastResume )`: NaN / health >= `kFleeHealth` -> None;
  enemiesNear <= 0 -> None (nothing to decide: the P15cf.10 rules go on); sinceLastResume < `kFleeCooldown` -> Attack when teammates >= enemiesNear,
  else None (no flee during the cooldown, as today); teammates < enemiesNear -> Flee; else Attack.
- `bool AwareFleeStays( int teammates, int aware )` (L6.6): teammates >= aware (the full-health "2+ aware" flee is skipped when it holds).
- `ShouldFlee` itself is unchanged (its self-test stays); in a Ghost match `GhostRebelStep` asks `ChooseLowHealth` first and uses `ShouldFlee` only for the
  full-health aware branch, filtered by `AwareFleeStays`.

### D2 - the group flee
- On `Flee`, the wounded bot flees as today and posts a group order `tf_ghost_bot::OrderGroupFlee( group, now, fromPositions )`; every other ghost bot of the
  group, at its next 10 Hz step, starts its own flee (its own `PickFleeSpot`; the cooldown is not checked for an ordered member) unless it is the C4 carrier
  inside a bomb zone planting, or already charging within `kMeleeLatchU`. Log: `TFBOT ghost-flee slot=<n> ... why=group-order from=<slot>`.
- Each bot remembers the fled-from positions (the group's last known Special Force positions at the order) as `revengePos[]` (at most 3).

### D3 - the later attack
- `GhostRebelResume` with a remembered `revengePos`: the bot takes a hunt goal at the nearest remembered position for up to `kRevengeSeconds` 30 s (walking
  unless `SafeToRun`; the normal approach and attack rules apply as soon as it sees one). The carrier skips it. Log: `TFBOT ghost-resume slot=<n> ... goal=revenge`.

### D4 - the group attack
- On `Attack`, the wounded bot takes the nearest known Special Force player as its target: it uses the normal
  approach (flash first when it has one and is beyond 4 m, P15cj.1) but `GhostAttackSafe`'s "unaware or busy" test is skipped (it goes even when he is
  aware); the group's other bots get the same target through `tf_ghost_bot::OrderGroupAttack( group, target, now )` and charge with the P15cl.5 rule.
- Log: `TFBOT ghost-attack slot=<n> target=<p> why=low-health-push teammates=<t> enemies=<e>`.

## 3. Database changes
None.

## 4. API changes
None.

## 5. Environment variables
None.

## 6. Tests to define
- `client/tf_bot_selftest.cpp`: `TestChooseLowHealth` (health 39 / 40 edge; alone vs 1 -> Flee; 1 vs 1 -> Attack; 1 vs 2 -> Flee; 2 vs 2 -> Attack; no
  enemy -> None; cooldown: 0 vs 1 -> None, 2 vs 1 -> Attack; NaN health -> None), `TestAwareFleeStays`.
- `server/bot/tf_bot_ghost_rebel_test.cpp`: setups with 1, 2 and 3 ghost bots and 1 or 2 Special Force dummies, the wounded bot set to 30 health
  (`setup ... hp <h>`); checks `check groupflee <n>` (n bots fled within 0.5 s), `check lowpush` (the charge with `why=low-health-push` and the teammates
  charging), `check revenge` (after the resume the goal is within 2 m of the remembered position).
- **Existing tests that must change:** none of the self-test checks. The live `check flee` scenario of P15cf.10 (one bot alone, one dummy) keeps its
  result under L6.2's default (0 teammates < 1 -> Flee). Under the other reading of L6.2 (the group with him: 1 vs 1 -> Attack) that scenario would
  charge instead of fleeing: **that reading changes an existing live expectation**, and this design would then be BLOCKED until the human confirms it.

## 7. Files to create / change
`game/primext/game_shared/bot/tf_bot_ghost.{h,cpp}`, `game/primext/server/bot/tf_bot_ghost_run.cpp`, `tf_bot_ghost_server.h`, `tf_bot.h`,
`game/primext/server/bot/tf_bot_ghost_rebel_test.cpp`, `game/primext/client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md` (P15cf.10 flee text).

## 8. Contract
```cpp
namespace tf_bot {
enum class LowHealthChoice : unsigned char { None = 0, Attack, Flee };
LowHealthChoice ChooseLowHealth( float health, int teammates, int enemiesNear, float sinceLastResume );
const char *LowHealthChoiceName( LowHealthChoice c );	// "none" "attack" "flee"
bool AwareFleeStays( int teammates, int aware );
constexpr float kLowHealthEnemyM = 20.0f, kRevengeSeconds = 30.0f; constexpr int kRevengeMax = 3;
}
namespace tf_ghost_bot {
void OrderGroupFlee( int group, float now, const Vector *from, int n );
void OrderGroupAttack( int group, int target, float now );
}
```

## 9. Evidence (test build, `tf_mode ghost`, bots)
Live-check lines for both branches; a natural match on de_dust2 and cs_italy_cz with `why=group-order`, `low-health-push` and `goal=revenge` lines;
a reveal-on screenshot of a group running to its spots; real-build smoke run.

## 10. Done when
Self-tests and live checks pass; build clean; TACTICAL_FORCE.md updated; L6.1 - L6.6 answered.
