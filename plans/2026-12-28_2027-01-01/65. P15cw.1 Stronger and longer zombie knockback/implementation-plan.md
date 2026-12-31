# 65. P15cw.1 Stronger and longer zombie knockback: implementation plan

Approved design: `architecture-design.md` (human 2027-01-01 "Approve all"; "approve, I care about the final result": implemented without a stop).

## Changes
Branches: fork `redplane/PrimeXT` `tf/p15cw1-zombie-knockback` from `tf-base-474` (PR into `master`, tag the next free `tf-base-N`); `hl` `features/p15cw1-zombie-knockback` (gitlink bump, plan, evidence).

Fork (`game/primext`):
- `game_shared/tf_knockback.h/.cpp`: hit 6.75 m/s, blast 9.0 m/s, stagger 0.3125 s; `GunShove` table (7 kind rows), `GunShoveFor/RowCount/RowAt`; `ZombieShoveSpeed/Max` take the gun kind (Bullet only); `ShoveIn::gun`.
- `game_shared/tf_zombie_class.cpp/.h`: Nemesis `shoveScale` 0.5 -> 0.8.
- `server/tf_zombie_server.cpp` `Shove`: the gun kind of the attacker's active item through `tf_magazines::Find`; log line gains `gun=`.
- `game_shared/weapons/tf_speed.h`: comment of `kZombieStaggerPhysKey`.
- Tests: `client/tf_zombie_selftest.cpp` (`TestZombieShove` changed, new `TestZombieShoveByKind`, guard), `client/tf_nemesis_selftest.cpp` (row 0.8, shove numbers), `server/tf_zombie_test.cpp` (`knock` texts and kind-aware numbers, `knock guns` live M3 / Glock / AWP pulls, new `stepback`, `chase` gives the rifle), `server/tf_nemesis_test.cpp` (`shove` 212.6 / 283.5).
- `TACTICAL_FORCE.md`: the Zombie knockback paragraph.
hl: `CLAUDE.md` and the agent wiring bullet "Hit knockback" Zombie exception numbers; gitlink bump; evidence.

## Test cases
As in the design "Tests to define" (selftest suites above; live `tf_test_zombie knock`, `knock climb`, `knock guns`, `tf_test_nemesis shove bullet|blast`, `stepback`, `chase`).

## Existing tests touched (approved by the human 2027-01-01)
`TestZombieShove`, the Nemesis row check and `TestNemesisShove`, the texts of `tf_test_zombie knock`, `tf_test_nemesis shove`. None deleted.

## Database / env / FGD / weapons
None. No new weapon, no new variable.

## Result
Implemented as planned: fork PR #479 (merged, tag `tf-base-478`), evidence in `evidence/results.md`. Departures: none from the design; the design's order self-test is checked from 60 damage (see results.md). Added: `tf_test_zombie knock guns`; `tf_test_zombie chase` gives the human a rifle.
