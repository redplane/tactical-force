# P15cf.3 implementation plan

Follows description.txt and architecture-design.md (approved in advance by the main session for the human, 2026-12-23).

## Changes (fork `tf/p15cf3-bot-accuracy-knife-bonus` from tf-base-329, then tag tf-base-330)
- `game_shared/bot/tf_bot_profile.cpp`: kDifficulty aimMin/aimMax 30-45, 45-53, 53-64, 64-68.
- `game_shared/bot/tf_bot_aim.{h,cpp}`: `kBoltActionExpertHigh` 75 replaces the literal 100.
- `game_shared/weapons/tf_melee.h`: `kBotVsHumanMultiplier` 1.2 (35 -> 42).
- `server/bot/tf_bot.cpp`: one `TFBOT accuracy slot= difficulty= range= bolt-expert=` line per bot spawn.
- `TACTICAL_FORCE.md`: new values.
- hl: gitlink bump, plan, evidence, description.txt + architecture-design.md. CLAUDE.md / agent wiring do not state these values (checked): no change.
- No FGD, DB, env var, weapon-asset change.

## Tests
- Changed (approved): `client/tf_bot_selftest.cpp` profile rows and `TestBotAccuracyTable`; `client/tf_melee_selftest.cpp` `TestBotBonusDamage` (49 -> 42, multiplier 1.2, rounding 5 -> 6); `server/tf_melee_test.cpp` dslash / dslasharmour (49 -> 42).
- New: `TestBotAccuracyTable` check that every value equals round( old x 0.75 ).
- Other self-tests that fail from old rows are reported if found.

## Evidence
Test build selftests, MP `dslash` bot->human 42 and armoured hit lower, `TFBOT accuracy` lines for four difficulties, an expert `TFBOT aim range=64-68`, real-build smoke.

## Result (fork PR redplane/PrimeXT#330, tag tf-base-330)
- Test build self-tests (evidence/selftests.txt): tf_bot_selftest 1084/0, tf_melee_selftest 168/0, tf_loadout 355/0, tf_mode 257/0, tf_grenade 184/0, tf_weapons 1304/4: the 4 failures are the P13l/P13p data-file tests, the same ones failing in earlier baselines (evidence/selftests-failures.txt), unrelated.
- MP (evidence/mp-knife-and-accuracy.txt): `TFBOT accuracy` easy 30-45, normal 45-53, hard 53-64, expert 64-68 (bolt-expert=75); `TFBOT aim ... range=64-68` from the expert; dslash bot on human 42, armoured (armour 100) 37 with 2.1 armour lost, bot on bot 35. One cfg line (a human `dslash` on a bot without placing it, "miss") is my cfg's misuse, not a rule failure.
- Real build: smoke-map de_dust2_cz logcheck OK, MP run with two bots: quiet engine.log, no Host_Error (evidence/smoke-real-build.txt, engine-real-mp.log).
- No existing-test deviation beyond the approved ones; CLAUDE.md / agent wiring do not state these values: unchanged.
