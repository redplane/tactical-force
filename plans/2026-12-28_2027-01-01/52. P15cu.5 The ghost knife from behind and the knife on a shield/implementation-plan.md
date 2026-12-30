# P15cu.5 The ghost knife from behind and the knife on a shield - implementation plan

Approved by the human 2026-12-30 ("I only care about the final result. Do it"); implemented straight after this plan.

## Changes (PrimeXT, branch `tf/p15cu5-ghost-backstab` from `tf-base-451`)

- `game_shared/tf_ghost_rules.{h,cpp}`: remove `kOneHitDamage`, `MeleeOneHitKills`, `MeleeHitDamage`; add `kBackArcHalfDeg`, `kBackMultiplier`, `RearOffDeg`, `FromBehind`, `KnifeMultiplier`.
- `server/tf_ghost_server.{h,cpp}`: `MeleeKillsAtOnce` replaced by `KnifeMultiplierFor` (living ghost, Special Force player victim, Ghost match, rear arc).
- `server/tf_shield_server.{h,cpp}`: `MeleeOnShield` (segment test, effects, `TFSHIELD hit ... kind=melee`, float reduction), `MeleeFiltered` scope, `FilterDamage` leaves melee alone while a scope is open.
- `server/tf_player_melee.{h,cpp}`: `ApplyMeleeDamage` = bot bonus -> x multiplier -> `MeleeOnShield` -> sounds (stopped all: no flesh sound, blood or pain) -> `TakeDamage` in a `MeleeFiltered` scope; `TFGHOST knife` log line (both builds, replaces `TFGHOST onehit`); test-build `DevLastSound`.
- Tests (test build): `client/tf_ghost_selftest.cpp` (`TestMeleeOneHit` replaced by `TestGhostBackArc`, `TestGhostKnifeMultiplier`, `TestGhostKnifeDamageOrder`), `server/tf_ghost_test.cpp` (`tf_test_ghost backstab`), `server/tf_shield_test.cpp` (`knife` asserts the sound, new `knifeback`), `server/bot/tf_bot_ghost_rebel_test.cpp` (comment only).
- `TACTICAL_FORCE.md`: the ghost knife from behind (P15cg.7 superseded), the knife on a shield.
- `hl`: this plan, `evidence.md`, the gitlink. No FGD, loadout, magazine, ballistics or asset change (no new weapon).

## Existing tests touched

Only `TestMeleeOneHit` (deleted, ordered by Q10). No other expectation changes.

## Database / env vars

None.

## Branch / PR plan

PrimeXT PR `tf/p15cu5-ghost-backstab` -> `master`, tag next free `tf-base-N`; then `hl` PR `features/p15cu5-ghost-backstab` bumps `game/primext`. Merge after task 50 (shared `tf_ghost_rules` / `tf_ghost_selftest`).
