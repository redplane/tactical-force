# P15ce.6: Armour absorbs only 10 % of knife damage: implementation plan

Developer, 2026-12-23. Design APPROVED (Q6.1, Q6.2; the test change approved), plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce6-armour-melee` from `tf-base-325`; hl branch `features/p15ce6-armour-melee`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/tf_armour.{h,cpp}`: `kMeleeHealthShare` 0.90; `HealthShare( Kind::Melee, ... )` returns it whatever the penetration. The armour wears by what it absorbed with the CS bonus (the existing `Absorb` arithmetic).
- `client/tf_armour_selftest.cpp`: the approved change of the existing check (melee 0.5 -> 0.90, message without "melee") and a new `TestArmourMelee`.
- `server/tf_armour_test.cpp` (test build): stage `melee` (slash 35 and stab 80, Kevlar and Kevlar + Helmet), part of `all`.
- `TACTICAL_FORCE.md` armour section. hl: `CLAUDE.md` and the three agent wiring blocks: the "Damage kinds and armour (P15cd.2)" bullet gains the 10 % melee sentence.
- No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

`tf_armour_selftest` `TestArmourMelee`: `HealthShare( Melee )` 0.90 for penetration 1 / 5 / 0; the other kinds unchanged; slash 35 on Kevlar -> health 31.5, armour 98.25; the same with the helmet (helmet kept); stab 80 -> 72 / 96; head group with Kevlar not protected; armour 1 and an 80 stab -> health 78, armour 0, kind none; no armour -> 35; a bullet keeps the CS ratio. Server stages `melee-slash-kevlar`, `melee-slash-helmet`, `melee-stab-kevlar`, `melee-stab-helmet` compare the real `TakeDamage` with the model.

## Existing tests touched (approved by the human 2026-12-22)

`client/tf_armour_selftest.cpp`: `Near( HealthShare( Kind::Melee, 1.0f ), 0.5f )` became `0.90f` and the message no longer lists melee (it pinned exactly the behaviour the human asked to change). `tf_test_melee dslasharmour` is unchanged and still passes ("less than the full damage").

## Result (2026-12-23)

- `tf_armour_selftest` 47 passed, 0 failed.
- SP `tf_test_armour_hit 1 all` and `... melee`: every stage PASS, the melee ones included (`evidence/sp-engine.log`); MP classic with bots: `all`, `all bot` and `melee` / `melee bot` PASS for the human and the bot victim, lines `TFARMOUR hit ... dmgkind=melee dmg=35.0 health-31.5 armour-1.8 left=98.2` and `dmg=80.0 health-72.0 armour-4.0` (`evidence/mp-engine.log`).
- In `evidence/mp-engine.log` the 4 standalone `melee` stages of the human victim FAIL (`health lost 0`): by then an earlier stage of the same run had left the host dead (no hit landed, no `TFARMOUR hit` line); the same stages run on a fresh host PASS (`evidence/mp-melee-standalone-engine.log`).
- A real knife slash by the host on a bot with 100 armour (`tf_test_melee dslasharmour`): health lost 31.0, armour lost 1.8 (rule 35); with no armour 35.0.
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
