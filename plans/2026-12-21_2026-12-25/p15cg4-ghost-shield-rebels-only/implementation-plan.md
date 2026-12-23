# P15cg.4 implementation plan (approved in advance by the main session)

Follows `architecture-design.md` (decisions D4.1 to D4.8) exactly.

## Changes
Fork `redplane/PrimeXT`, branch `tf/p15cg4-ghost-shield-rebels-only` from `tf-base-340`:
- `game_shared/tf_ghost_rules.{h,cpp}`: `SpecialForceMayCarry`, `FilterSpecialForceLoadout`, `VipKitRowKept`.
- `server/tf_ghost_server.cpp`: `ApplyLoadout` (non-Rebel shield filter + `TFGHOST equip ... team=sf` log), `WeaponBanned` (non-Rebel in a match: shield banned).
- `server/tf_vip_server.cpp`: `RefusesBanned` logs the TFGHOST line whenever the Ghost rule refuses; `EquipKit` skips the shield row in a Ghost match (`why=vip-kit` log).
- `game_shared/bot/tf_bot_shieldcarry.{h,cpp}`: `ShieldBotsAllowed( rule, vipRound, ghostMatch = false )`.
- `server/bot/tf_bot_manager.cpp`: `ShieldsOn` passes `tf_ghost_server::MatchOn()`, skip reason `ghost`.
- `TACTICAL_FORCE.md`: the P15cg.4 rule.
- No FGD, catalogue, ban-list, ballistics or data-file change (no new weapon). No env var, no DB, no menu change.
hl: `game/primext` gitlink bump, this folder, sprint files.

## Tests
- `client/tf_ghost_selftest.cpp`: `TestSpecialForceMayCarry`, `TestFilterSpecialForceLoadout`, `TestShieldPickupPerTeam`, `TestVipKitInGhost`, `TestShieldBotsInGhost`.
- `server/tf_ghost_test.cpp`: added checks in `tf_test_ghost equip` (no SF shield, armour kept, no SF bot carrier) and `pickup` (dropped, armoury 19, weaponbox shield refused); new `tf_test_ghost vipkit`.
- Existing tests touched: none (checks only added).

## Evidence
Per the design: test-build runs (Ghost de_, as_, Default de_), real-build smoke run. Results in `evidence.md`.
