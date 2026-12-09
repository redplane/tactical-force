# P15as.4: bots slash with the knife (49 against a human player, 35 against bots and NPCs), multiplayer: implementation plan

- **Task folder:** `plans/2026-12-07_2026-12-11/p15as4-bot-knife-slash/` (description.txt, architecture-design.md). Status: the architect design is READY.
- **Approval:** the human approved the goal and delegated the intermediate gates ("I only care about the final result", 2026-12-09); this plan is written and implemented in the same run.
- **Branches / PRs:** fork `redplane/PrimeXT`: `tf/p15as4-bot-knife` from tag `tf-base-182`, PR into `master`, merge, tag `tf-base-183`. hl: `features/p15as4-bot-knife` from `main` (c07777d), PR into `main`
  bumping the `game/primext` gitlink to `tf-base-183`; it also carries the three product-owner edits of the "knife given by default" rule (`features.md`, `p15as-melee-knife/goal.md`,
  `p15as3-knife-loadout-spawn/description.txt`) and this folder.

## Changes

Fork (`game/primext`):
- `game_shared/weapons/tf_melee.{h,cpp}`: `BotBonusDamage( damage, attackerIsBot, victimIsHumanPlayer )` (35 -> 49, never below the base); `kBotVsHumanMultiplier` comment.
- `server/tf_player_melee.cpp`: `ApplyMeleeDamage` (the one function every knife hit goes through) applies the bonus from the facts of the hit (`FL_FAKECLIENT` attacker, non-`FL_FAKECLIENT`
  player victim); the `TFMELEE slash` log gains `bot-bonus=` `bot=` `attack2=0`, the `TFMELEE stab` log gains `bot=`.
- `game_shared/bot/tf_bot_combat.{h,cpp}`: `kMeleeChaseDirect`, `MeleeFireInput` / `MeleeFireOutput` (attack and approach only: no attack2, so a bot never stabs), `DecideMeleeFire`,
  `WeaponUsable`, `ShouldSwitchWeapon`; the melee rating row stays 0.
- `server/bot/tf_bot.h`, `server/bot/tf_bot_brain.cpp`: `MeleeFightStep` replaces the P15as.3 guard in `FightStep`; `WeaponStep` uses `WeaponUsable` / `ShouldSwitchWeapon` and selects the
  knife when no gun is usable; log `TFBOT melee slot= target= reach= action=`.
- Test build only: `client/tf_bot_selftest.cpp` (`TestBotMelee`), `client/tf_melee_selftest.cpp` (`TestBotBonusDamage`), `server/tf_melee_test.cpp` (stages `botknife`, `dslash`, `botduel`,
  `botreport`, `botidle`, `botidlereport`; single-player prints `skip: bots are multiplayer only`).
- `TACTICAL_FORCE.md`: "Bots and the knife (P15as.4)".

hl: this folder (plan, evidence), the gitlink bump, the three product-owner files. No FGD change (no new weapon), no new data file, no catalogue row, no environment variable, no database.

## Test cases

- `TestBotMelee`: attack in reach / at exactly the reach; approach just out of reach; neither out of the cone, with a friend in line, frozen (near and far), cannot aim, NaN distance;
  `static_assert` that `MeleeFireOutput` has no secondary attack; `WeaponUsable` (empty gun with / without a knife, gun with clip or reserve, melee, no-magazine weapon);
  `ShouldSwitchWeapon` (gun to gun +15, knife to any usable gun, gun never to the knife, no best).
- `TestBotBonusDamage`: (35 bot human) 49; (35 bot other) 35; (35 human bot) 35; (35 human human) 35; rounding (1 -> 1, 0 -> 0, 5 -> 7); multiplier 1.4; knife slash -> 49.
- `tf_test_melee` MP stages: forced slash bot on human 49, human on bot 35, bot on bot 35, bot on NPC 35; `botduel` / `botreport` (the bot walks in and slashes the human: every hit 49, gaps follow
  the 0.4 / 0.35 s cycle, zero stabs); bot against bot (35 each); `botidle` (no slash with no enemy); weapon choice (empty gun with the knife carried -> knife; gun refilled -> gun).
- Existing tests touched: none changed (the P15as.3 knife rating test still holds: the rating row stays 0).

## Evidence (test build, `TF_LOADOUT_DIR` scratch, MP listen server `+maxplayers 4`, own worktree dist) and a real-build smoke run: `evidence/`.

## Results (2026-12-09)

- Self-tests (test build, `evidence/log-selftests.txt`): all 23 suites 0 failed; `tf_bot_selftest` 409 passed (`TestBotMelee`), `tf_melee_selftest` 168 passed (`TestBotBonusDamage`).
- MP, test build (`log-func-mp.txt`, `log-func-mp_botbot.txt`, `log-choice.txt`): forced slash bot on human 49 (`bot-bonus=1`), human on bot 35, bot on bot 35, bot on NPC 35; bot duel against the
  human: 9 slashes, 9 hits of 49, no gap under the cycle, 0 stabs; bot against bot: 10 hits of 35 each way, 0 stabs; a knife bot with no enemy: 0 slashes; empty AK-47 with the knife carried:
  the bot switches to the knife, a refilled AK-47: back to the gun. Screenshots: `bot-slashes-human-first-person.jpg`, `bot-vs-bot-slash-side-view.jpg`.
- Real build smoke (`real-build-mp-smoke.txt`): MP listen server, two bots, 5 minutes, no Host_Error. The real build cannot strip a bot to the knife (the test commands are test-build only; a
  knife-only bot spawn is P15as.5), so no bot knifed in that run: the knife fight is shown in the test build.
