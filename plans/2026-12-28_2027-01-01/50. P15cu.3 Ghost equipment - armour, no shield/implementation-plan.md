# P15cu.3 Ghost equipment - armour, no shield - implementation plan

Human approval: "I only care about the final result. Do it" (2026-12-30): plan written, implemented straight away.

## Changes

PrimeXT (branch `tf/p15cu3-ghost-armour` from `tf-base-451`, PR into `master`, next free tag `tf-base-N+1`):

- `game_shared/tf_ghost_rules.{h,cpp}`: `GhostMayCarry( class, isFrag )` (shield false), `FilterLoadout( l )` keeps Melee, Flash, Armor; removed `ShieldAllowedOn`, `kGhostShieldShare`, `GhostShieldCount`.
- `server/tf_ghost_server.{h,cpp}`: `WeaponBanned` bans the ghost shield before the `DevGrantScope` bypass; `ApplyLoadout` logs `armour=<kind>`; removed `ShieldAllowed`.
- `server/tf_loadout_server.cpp`: comment only (`Equip` already applies `ArmorOf( eff )` after the filter).
- `server/bot/tf_bot_manager.{h,cpp}`: `GiveBotArmour` ordinary rule (+ `ghost=` field), `GiveBotKit` ghost branch without shield, removed `AssignGhostShieldCarriers`, `g_ghostCarrier`, `GhostShieldCountNow`, `GhostShieldCarriers`, ghost branch of `ShieldPickupOk` (now false for a ghost).
- `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot.h`: removed `GiveGhostShieldKit`, `RemoveGhostShield`, `GhostWeaponStep` decl, `GhostRebel::style` and back-shield fields; `LogGhostEquip` new fields.
- `game_shared/bot/tf_bot_ghost.{h,cpp}`: removed `GhostShieldStyle*`, `kGhostShieldDropM`, `ShieldFront` / `ShieldBack`; `GhostApproachIn` loses `style`.
- `server/bot/tf_bot_ghost_run.cpp`: shield styles, back latch, shield approach movement, face, `GhostWeaponStep` removed; `style=` gone from the log lines.
- Tests (existing, listed in the design table, direct consequences of Q7 / Q8 / Q9): `client/tf_ghost_selftest.cpp` (`TestGhostMayCarry`, `TestFilterLoadout`, `TestShieldPickupPerTeam` changed; `TestGhostShieldCount` deleted), `client/tf_bot_selftest.cpp` (`TestGhostShieldStyle` deleted, its two `TraitName` checks kept as `TestGhostTraitName`; `TestGhostApproach`, `TestGhostApproachGuessBlind` changed), `server/tf_ghost_test.cpp` (`equip`, `pickup`, `botshield` changed; new `armour [n]`), `server/bot/tf_bot_ghost_rebel_test.cpp` (stage `shield`, checks `shieldfront`, `shieldback`, `style=` of `trait` removed).
- `TACTICAL_FORCE.md`: "Ghost equipment (P15cu.3)", the P15cf.6 / P15cj.1 shield statements marked replaced.

`hl` (branch `features/p15cu3-ghost-armour`): `evidence.md` + small images in this task folder, the `game/primext` gitlink bump.

No FGD change (no weapon added), no loadout catalogue change, no DB, no env vars, no version change.

## Test cases

See the design "Tests to define": the self-tests above (`tf_ghost_selftest`, `tf_bot_selftest` run at startup in the test build), `tf_test_ghost equip|pickup|botshield|armour`, `tf_test_ghostrebel trait`. Evidence: Ghost matches on de_, cs_, as_ with a human Rebel (shield + Kevlar + Helmet profile in a scratch `TF_LOADOUT_DIR`) and bots, damage checks (bullet, knife, blast, flashbang immune), speed unchanged; real-build smoke run.

## Existing tests touched

Only those in the design table (approved by the human's approval of the goal and by the task instruction); all listed in the PR.

## Database / env

None.
