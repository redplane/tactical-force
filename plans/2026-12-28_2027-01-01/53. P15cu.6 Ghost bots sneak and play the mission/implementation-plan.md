# P15cu.6 Ghost bots sneak and play the mission - implementation plan

Approved by the human ("I only care about the final result. Do it"): implemented in one go, no stop at this gate.

## Changes (PrimeXT branch `tf/p15cu6-ghost-bots-sneak` from `tf-base-457`; `hl` branch `features/p15cu6-ghost-bots-sneak`)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}` (new) | the pure rules of D6.1-D6.7: `PickGhostTarget`, `AttackSideFor`, `InSideArc`, `SidePoint`, `MayStartApproach`, `PaceFor`, `IsHeld`, `FlankEntryOk`, `AmbushScore`, `FrozenInFront` (reuses `tf_bot::ShieldCarry` of `tf_bot_shield.h`) |
| `server/bot/tf_bot_ghost_run.cpp` | `GhostSneakPick` (mission target from the known Special Force players), the side / wait / freeze / flash-worth / flank logic in `GhostRebelStep`, the sneaking pace, `GhostSneakMove` (wait, walk to the side point, crouch), the flank entry route, log lines `ghost-target`, `ghost-side`, `ghost-wait`, `ghost-approach-start`, `ghost-approach-pace`, `ghost-freeze`, `ghost-flank`, `ghost-flank-entry` |
| `server/bot/tf_bot_ghost_ambush.cpp` (new) | `GhostSpotUpdate` / `GhostSpotMove`: the ambush spots (D6.6: route Special Force spawn -> Rebel spawn, spots 3-10 m off it, `AmbushScore`) and the plant cover spot (D6.1) |
| `server/bot/tf_bot.h`, `tf_bot.cpp`, `tf_bot_brain.cpp` | the `GhostRebel` state, the brain prefers the ghost's mission target when he is in view, the `ghost-death` log line |
| `server/bot/tf_bot_ghost_rebel_test.cpp` | cvar `tf_dev_ghost_sneak` (test build, default 1; 0 = the previous behaviour for the baseline), stages `shield`, `check side / wait / nowait / sneak / flank / freeze` |
| `client/tf_bot_selftest.cpp` | `TestGhostTargetPick`, `TestGhostAttackSide`, `TestGhostMayStartApproach`, `TestGhostPace`, `TestGhostHeldAndFlank`, `TestGhostAmbushScore`, `TestGhostFrozen` |
| `TACTICAL_FORCE.md` | section "Ghost bots sneak and play the mission (P15cu.6)" |
| `hl`: `evidence.md`, gitlink | before / after numbers from the bot-round logs |

Not changed: Special Force bots, humans, the P15cl rules (`SafeToRun`, `GhostAttackSafe`, `ShouldFlee`, groups), the hostage files (`HunterPick` is not called: ghost bots never target hostages).

## Test cases
- Self-tests: every branch of the new rules (see the design's list), run by `tf_bot_selftest`.
- `tf_test_ghostrebel` stages: `setup` + `shield hand|back|none` + `check side`; `pair` + `check wait` then evict + `check nowait`; `check sneak`; `flash 1` on a held dummy + `check flank`; `check freeze`. Mission stages are shown by the bot rounds on as_, de_, cs_ (`ghost-target` lines).
- Existing tests touched: none intended; every `tf_test_ghostrebel` stage and the bot self-test are run before / after and any change listed in the PR.

## Database / environment
No database change. No new environment variable (the test-build cvar `tf_dev_ghost_sneak` only).

## FGD / catalogue
No weapon added: no FGD, loadout, magazine, ballistics, back-weapon or ground row.

## Added during implementation
- `server/gamerules/tf_hostage_mode.cpp`: a ghost keeps his flashbang in a hostage round (AC4 on cs_ maps).
- `server/tf_shield_test.cpp`: `tf_test_shield knife ... body full` expects 42 (was 49) for a bot attacker: a human-approved test change (bot knife x1.2).
- Test-build cvar `tf_dev_ghost_nomission` (evidence of a map with no mission); stages `ambush`, `away`.
