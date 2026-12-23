# P15cf.5: Hard and expert bots crouch to aim and throw more grenades: implementation plan

Follows `description.txt` and `architecture-design.md` (D5.1 to D5.6) without deviation. Approved in advance by the human (2026-12-23, "Approve. I only care about the final result"; the P15cf approval gates are delegated to the main session). Bots are multiplayer only.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15cf5-hard-expert-crouch-grenades` from `tf-base-331`, PR into `master`, tag `tf-base-332`. Then `hl` branch `features/p15cf5-hard-expert-crouch-grenades` bumps the `game/primext` gitlink.

- `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}`: `kHighGroundU` 48, `kCrouchRetryAfter` 4, `kCrouchLosRecheck` 0.5, `CrouchIn` / `CrouchToFire` (D5.1, D5.2), `OutmatchIn` / `Outmatched` (D5.3).
- `game_shared/bot/tf_bot_grenade.{h,cpp}`: `ThrowMultiplier`, `ThrowChance`, `ThrowCooldownFor`, `EntryRollGapFor` (D5.4, D5.5). `ThrowWill` and `kThrowCooldown` / `kEntryRollGap` are unchanged.
- `server/bot/tf_bot_tactics_run.cpp`: `CTfBot::CrouchWanted` (crouched-eye line of sight every 0.5 s, `CrouchToFire`, log), `CrouchSet`, `CheckOutmatched` (3 + 3 point traces once per hit, `BeginRetreat( "outmatched" )`).
- `server/bot/tf_bot_brain.cpp`: `FightStep` holds the duck button on the final stand-and-shoot `Send` for hard / expert; the outmatched check at the top of `FightStep`; `RunTask` ends the crouch when the fight branch is not the stand-and-shoot one (`why=moving`) or the task is not the fight (`why=fight-end`); `ResetLife` clears the state.
- `server/bot/tf_bot_react_run.cpp`: `OnHit` notes `m_lastHitAt` / `m_lastHitEnt`.
- `server/bot/tf_bot.h`: members, accessors, test-only reset.
- `server/bot/tf_bot_grenade_run.cpp` (entry roll and gap, opportunity roll, the two cooldowns, the abort half-cooldown) and `server/bot/tf_bot_shield_run.cpp` (the two cooldowns): `ThrowChance` / `ThrowCooldownFor` / `EntryRollGapFor`. The `TFBOT throw-roll` line prints the chance.
- New `server/bot/tf_bot_crouch_test.cpp` (test build) and its registration in `server/bot/tf_bot_manager.cpp`: `tf_test_botcrouch <bot#> <target#> reset | hit | status | check crouch|stand|never|closing|outmatched`.
- `client/tf_bot_selftest.cpp`: `TestThrowChance`, `TestCrouchToFire`, `TestOutmatched`.
- `TACTICAL_FORCE.md`: section "Hard and expert bots crouch to fire and throw more grenades (P15cf.5)".
- `hl`: this folder (description, design, plan, evidence), the gitlink bump.

No FGD change, no loadout / ballistics / back-weapon / ground rows (no weapon added). No database, no environment variable. `TestNavSourcePriority` is untouched (waypoints still win; evidence on `de_dust2_cz`, which has a `.pwf`).

## Test cases

`tf_bot_selftest` (client DLL, pure):
- `TestThrowChance`: multipliers 1 / 1 / 1.5 / 2, unknown difficulty 1; chances 0.4 / 0.75 / 1.0 / 1.0, always in (0, 1]; cooldowns 8 / 8 / 5.33 / 4; entry gaps 4 / 4 / 2.67 / 2; carry cap 2; `ThrowWill` unchanged.
- `TestCrouchToFire`: hard and expert, medium and long, still, firing, line clear -> true; close, no band, easy, normal, non-gun -> false; SMG closing (Cover, Rush) -> false, holding -> true; moving, reloading, not firing, line blocked -> false; 3.9 s after an outmatched stand-up -> false, 4.0 s -> true.
- `TestOutmatched`: not hit -> false; 48 u above -> true; 47 u above with him seen in full -> false; 47 u above with 1 of his points seen and 2 of mine -> true; none of his / all of mine -> true; 2 of his seen -> false; 1 of mine seen -> false.

Live `tf_test_botcrouch` (test build, MP, `de_dust2_cz`): expert and hard rifle bots crouched, still and firing at 15 m and at 35 m; stand at 5 m; a normal bot never crouches (and an easy one in the same checks); an SMG bot closing from 25 m does not crouch while it moves (hop / cover ticks, no crouch); a target 250 u above hits the crouched bot: it stands and starts `retreat why=outmatched`.

Grenades: summed `TFBOT throw slot= kind= result=thrown` lines and `TFBOT throw-roll` lines per difficulty over a 10-round run each (8 bots, `de_dust2_cz`).

## Existing tests touched

None (`TestBotThrowWill` keeps its values; the new functions are additions).

## Database impact / environment variables

None.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)

Self-test output, `tf_test_botcrouch` lines with the `TFBOT crouch` / `TFBOT outmatched` logs, screenshots, the throw counts per difficulty, the real-build smoke run (MP with bots and a single-player load, quiet `engine.log`).
