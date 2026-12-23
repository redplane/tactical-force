# P15cf.3: Smaller bot aim and knife bonus against humans: architecture design

- **Task:** P15cf.3 (`plans/2026-12-21_2026-12-25/p15cf3-bot-accuracy-knife-bonus/`), feature F15cf.3. Bots are multiplayer only.
- **Depends on:** none (independent of P15cf.1 / .2; build after P15cf.2 in the human's order, before P15cf.4: both touch the bot code).
- **Branches:** fork `tf/p15cf3-bot-accuracy-knife-bonus` from the latest `tf-base-N`; hl `features/p15cf3-bot-accuracy-knife-bonus`.
- **Status: ready.** The existing self-tests that pin the old values change; the human approved those changes (goal.md, decisions 1-2).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

Every bot's accuracy range becomes today's x 0.75 with the human's rounded values, and a bot's knife against a human does +20 % (35 -> 42) instead
of +40 % (35 -> 49), in every game play.

## Findings (code)

- The accuracy ranges are the `aimMin` / `aimMax` columns of `kDifficulty` (`game_shared/bot/tf_bot_profile.cpp:17-23`): 40-60, 60-70, 70-85, 85-90.
  `tf_bot::BotAccuracyRange` (`game_shared/bot/tf_bot_aim.cpp:38-45`) reads them and lifts the expert's high to 100 for a bolt-action rifle (the AWP,
  the Scout). The old `AimAccuracy` (kept for its test) reads the same columns. Nothing else reads them: the sustained-fire drop, moving and crouching
  act on the weapon's own accuracy, on top (unchanged, edge case 3).
- The knife bonus is one constant, `tf_melee::kBotVsHumanMultiplier = 1.4f`, applied by `tf_melee::BotBonusDamage` (round, never below the base)
  for a bot attacker and a human victim only (`game_shared/weapons/tf_melee.h:20, 67`), before armour (P15ce.6). Bots never stab, so only the slash
  meets it; the stab uses the same function. No mode check exists: every game play gets it (decision 3).

## Decisions

| # | Decision |
|---|---|
| D3.1 | The difficulty rows become: easy 30-45, normal 45-53, hard 53-64, expert 64-68 (the human's whole numbers, not 52.5 / 63.75 / 67.5). The other columns (reaction, turn rate, aim-in time, head shots, tap accuracy, hearing, burst) are unchanged. |
| D3.2 | The expert bolt-action high becomes `kBoltActionExpertHigh` 75 (was the literal 100): expert with the AWP or the Scout 64-75. The bonus stays expert only. |
| D3.3 | `kBotVsHumanMultiplier` 1.2 (35 -> 42). `BotBonusDamage` unchanged otherwise (round, never below the base; bot vs bot, human vs anyone: no bonus). |
| D3.4 | One log line per bot at spawn (both builds), so the evidence shows the table in game: `TFBOT accuracy slot=<n> difficulty=<name> range=<low>-<high> bolt-expert=<75 or ->`. |

## Database changes / API changes / Environment variables

None.

## Contract

```cpp
// game_shared/bot/tf_bot_profile.cpp: kDifficulty aimMin / aimMax = { 30, 45 }, { 45, 53 }, { 53, 64 }, { 64, 68 }
// game_shared/bot/tf_bot_aim.h
constexpr float kBoltActionExpertHigh = 75.0f;	// P15cf.3: was 100 (P15bb.3); x 0.75 of the bonus, the human's value
// game_shared/weapons/tf_melee.h
constexpr float kBotVsHumanMultiplier = 1.2f;	// P15cf.3 (human 2026-12-23): +20 %, 35 -> 42 (was 1.4, P15as.4)
```

## Files to change (fork)

- `game_shared/bot/tf_bot_profile.cpp`, `game_shared/bot/tf_bot_aim.{h,cpp}`, `game_shared/weapons/tf_melee.h` (constants and comments).
- `server/bot/tf_bot.cpp` (or the spawn hook in `tf_bot_manager.cpp`): the D3.4 line.
- Tests: `client/tf_bot_selftest.cpp`, `client/tf_melee_selftest.cpp`, `server/tf_melee_test.cpp` (below).
- `TACTICAL_FORCE.md`: the bot accuracy and knife bonus values; hl: gitlink bump, plan, evidence.

## Tests to define

Existing tests that must change (approved by the human, goal.md "decisions 1-2"):

| Test | Today | Change |
|---|---|---|
| `client/tf_bot_selftest.cpp:79-82` (profile rows) | aim 40/60, 60/70, 70/85, 85/90 | 30/45, 45/53, 53/64, 64/68 (other columns unchanged) |
| `TestBotAccuracyTable` (`client/tf_bot_selftest.cpp:2354-2377`) | rifle 40-60 ... 85-90; AWP / Scout expert 85-100; hard AWP 70-85, normal Scout 60-70; AR-10, Dragunov, shotgun, unknown id high 90; unknown difficulty low 60; hard `BotAimAccuracy` 70 / 85 / 77.5; AWP expert 100 / 85 | rifle 30-45, 45-53, 53-64, 64-68; AWP / Scout expert 64-75; hard AWP 53-64, normal Scout 45-53; the others high 68; unknown difficulty low 45; hard 53 / 64 / 58.5; AWP expert 75 / 64 |
| `client/tf_melee_selftest.cpp:263, 267-269` | 49, multiplier 1.4, rounding 5 -> 7 | 42, multiplier 1.2, rounding rows 1 -> 1, 0 -> 0, 5 -> 6 (5 x 1.2 = 6) |
| `server/tf_melee_test.cpp:29, 814, 842, 852, 862` (in-game `dslash` / `dslasharmour`) | 49 for a bot on a human | 42 |

New checks:
- `TestBotAccuracyTable`: every low / high equals round( old x 0.75 ) for the four rows and the bolt-action expert, so a later change of one value
  without the other fails visibly.
- The P15bb.3a burst test (`order` of burstRounds / burstResume) and `TestBotAimShare` are untouched; any other self-test that fails because it read
  the old rows is reported in the plan before it is changed (none expected: they read `RowFor` values, not literals).

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch)

1. `tf_bot_selftest` and `tf_melee_selftest` PASS lines.
2. A multiplayer run with an expert bot knifing a human: `dslash` (or a real slash) logging 42 before armour, the armoured hit lower (P15ce.6).
3. Four bots of each difficulty: their `TFBOT accuracy` lines; one `TFBOT aim ... range=64-68` line from an expert in a fight.
4. Real-build smoke run (quiet `engine.log`, no Host_Error); single-player smoke (NPCs unchanged).

## Done when

The changed and new self-tests pass, the in-game knife check shows 42, the accuracy lines show the new table, both builds are clean, the smoke runs
are clean, `TACTICAL_FORCE.md` holds the new values.
