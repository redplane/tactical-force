# 85. P15cz.8 - implementation plan

Pre-approved by the human 2027-01-01 ("Do it, i care about the final result"); the design's two existing-test changes are confirmed.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cz8-bot-stab` from `tf-base-487`; hl branch `features/p15cz8-bot-stab`)
- New `game_shared/bot/tf_bot_melee.{h,cpp}` (pure `StrikeDistance`, `PredictStabDamage`, `JudgeStab`, `DecideMeleeButtons`, names) exactly as the design's contract.
- New `server/bot/tf_bot_stab_test.cpp` (test build: `tf_test_botstab` stages, cvars `tf_dev_bot_stab`, `tf_dev_bot_stab_force`).
- `server/bot/tf_bot.h`, `tf_bot_brain.cpp`: `m_stab`, `JudgeStabFor`, `MeleeButtons( pl, target, in, fire, now )` (the target is passed in because the ghost's hostage swing has no `m_targetEnt`); `MeleeFightStep` sends the rule's buttons (attack2 during the approach too: the stab starts up to 24 u beyond the stab reach); state reset at spawn / death / weapon switch.
- `server/bot/tf_bot_ghost_run.cpp` (hostage swing) and `tf_bot_hostage_run.cpp` (hunter holding a melee weapon) use `MeleeButtons`.
- `server/tf_shield_server.{h,cpp}` `MeleeShieldQuery` (read-only, `MeleeOnShield` calls it); `server/tf_zombie_server.{h,cpp}` `WouldInfect` (`OnMeleeHit` calls it).
- `game_shared/bot/tf_bot_combat.h` comment (G20 replaces P15as.4); `TACTICAL_FORCE.md` paragraph.
- Tests: `client/tf_bot_selftest.cpp` new `TestStabStrikeDistance`, `TestJudgeStab`, `TestDecideMeleeButtons`; the listed existing-test changes (`TestBotMelee` comment + static_assert message; `botreport` pass condition "no stab left b alive"); stages of `tf_test_botstab`: predict, weak, healthy, ghost, nemesis, infect, shield, nofreeze.
- hl: gitlink bump + this task folder. No DB, no env vars, no FGD/weapon tables (no new weapon).

## Existing tests touched (approved)
`TestBotMelee` (comment and static_assert message), `tf_test_melee botreport` (pass condition).

## Evidence
Self-test 0 failed; `tf_test_botstab` stages; `tf_test_melee botduel/botreport`; short Default/TDM, Ghost, Nemesis, Classic runs; one real-build smoke run.

## Result (test build, own dist, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, 1600x900)
- `tf_bot_selftest`: 2735 passed, 0 failed (`evidence/selftest.txt`); new `TestStabStrikeDistance`, `TestJudgeStab`, `TestDecideMeleeButtons`.
- `tf_test_botstab` (classic on fy_dust_c11): predict PASS (predicted = dealt), weak PASS (one-hit kill by a stab), healthy PASS (slash, `too-healthy`), nofreeze PASS in most runs (the wind-up ends with give-up / release, the bot keeps closing), shield PASS (`decision=slash why=shield shield=1`); Default on de_dust2 weak / healthy PASS; Ghost: stab from behind `mult=1.50` PASS (first a slash on a full Kevlar man, then the stab kills); Nemesis bot: `pred=172.8 decision=stab why=kills`, dealt 144 on 100 HP + Kevlar PASS; Classic zombie: `why=infects`, a slash, host infected PASS. Real build smoke (`smoke-map de_dust2 60`): logcheck OK.
- Deviations from the design: `MeleeButtons( pl, target, in, fire, now )` takes the target (the ghost's hostage swing has no `m_targetEnt`); **added beyond the design after the first live runs showed a bot walking into its target during the wind-up and dealing the minimum (48 instead of 96)**: the Hold releases only while the release still kills at the current distance (`ButtonsIn::releaseKills`, timeout 0.5 s as designed) and `tf_bot_melee::StabSpacing` (back off inside 40 u while the blade is out, never stops the approach beyond the reach); `infects` is judged before `no-damage`. The ghost-front case (`too-healthy`) could not be scripted (the ghost bot's own sneak / flashbang plan decides when it engages); its slash-on-a-healthy-target is shown by the first decision of the behind run and by the classic healthy stage.
- Known, unrelated: `tf_test_melee botreport` reports `gaps under the cycle 1` in this harness also with `tf_dev_bot_stab 0` (old slash-only bot, `evidence/botreport-ab.txt`); its stab condition passes.
