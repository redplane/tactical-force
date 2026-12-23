# P15cf.6: Ghost equipment: implementation plan

Approved in advance by the human (2026-12-23, "Approve. I only care about the final result"; the P15cf approval gates are delegated to the main session). The plan follows `description.txt` and `architecture-design.md` without deviation.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cf6-ghost-equipment` from `tf-base-332`; tag `tf-base-333`)

- `game_shared/tf_ghost_rules.{h,cpp}`: `kGhostBotFlashbangs` 1, `GhostMayCarry`, `ShieldAllowedOn`, `FilterLoadout` (D6.1, D6.2).
- `server/tf_ghost_server.{h,cpp}`: `ApplyLoadout` (+ `TFGHOST equip` log), `WeaponBanned`, `LogPickupRefused`, test-build `DevGrantScope` (D6.2, D6.3, D6.6, D6.7).
- `server/gamerules/tf_team_round_mode.{h,cpp}`: `WeaponBanned` override; `server/gamerules/tf_vip_mode.cpp`: the VIP override ORs the base answer (D6.3).
- `server/tf_vip_server.cpp`: `RefusesBanned` logs `TFGHOST pickup refused` for a Rebel of a Ghost match.
- `server/tf_loadout_server.cpp`: `Equip` calls `ApplyLoadout` before the VIP ban; `TFLOADOUT equip ... ghost=0|1`.
- Bots (D6.4): `server/player.cpp` (`TF_GiveDefaultLoadout`: knife only), `server/bot/tf_bot_loadout_run.cpp` (`why=ghost` skips), `server/bot/tf_bot_grenade_run.cpp` + `game_shared/bot/tf_bot_grenade.{h,cpp}` (`BotGrenadeCounts` `ghostRebel`: frag 0, flash exactly 1), `server/bot/tf_bot_manager.cpp` (no armour, no shield draw, never a carrier candidate, `ShieldPickupOk` refuses).
- Test-build `give` / `tf_test_give` in `server/client.cpp`, `server/game.cpp` open `DevGrantScope` (D6.6).
- Tests: `client/tf_ghost_selftest.cpp` (`TestGhostMayCarry`, `TestFilterLoadout`), `client/tf_bot_selftest.cpp` (`TestBotGrenadeCountsGhost`), new `server/tf_ghost_test.cpp` (`tf_test_ghost equip|pickup`, registered from `TF_Ghost_RegisterTest`), `server/CMakeLists.txt`.
- `TACTICAL_FORCE.md`: "Ghost equipment" bullet in the Ghost section.
- `hl`: gitlink bump to `tf-base-333`, this plan, the architect's design, `description.txt`, `evidence/`.
- FGD, loadout catalogue, back-weapon / ground data, ballistics, VIP ban list: not touched (no new weapon).

## Test cases

- `tf_ghost_selftest` (client, pure): `GhostMayCarry` per class (knife, flashbang, M61, C4, shield de_ yes / as_ no, every gun class row of the registry no, tools no); `FilterLoadout` (full profile on de_; shield kept on de_ / cs_, cleared on as_; no flashbang adds none; empty stays empty; armour cleared); `ShieldAllowedOn` de_ / cs_ yes, as_ no any case.
- `tf_bot_selftest`: `TestBotGrenadeCountsGhost` (frag 0, flash 1 for held 0 and 2; `ghostRebel` false and the default argument keep 2 + 2).
- `tf_test_ghost equip` (server, test build): human Rebel, Rebel bot, Special Force human and bot per player: no gun / frag / tool, knife, armour 0, bot exactly 1 flashbang and no shield, shield only where allowed, Special Force keeps his loadout.
- `tf_test_ghost pickup <client#>`: a Rebel touching a dropped AK-47, AWP, pistol, an M61, an armoury AWP and another player's weaponbox keeps no gun; picks up a flashbang, the shield (de_ yes, as_ refused) and the C4; a Special Force player still picks up a gun.

## Existing tests touched

None changed. `BotGrenadeCounts` gains a defaulted parameter, so every existing call compiles unchanged.

## Database impact / environment variables

None.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`; own dist)

`evidence/`: `ghost-de.log` (human Rebel profile A gun + pistol + flashbang, then profile B shield + M61 + flashbang + Kevlar on de_dust2_cz, `tf_test_ghost equip` 14 / 14 and `pickup` 9 / 9 twice, screenshots), `ghost-as_oilrig.log` (the shield goes, the VIP bot keeps his kit), `ghost-sf-human-and-selftests.log` (Special Force human, `tf_ghost_selftest` 19, `tf_bot_selftest` 1176), `ghost-c4-plant.log` (a Rebel bot with knife + flashbang picks up and plants the C4), `default-unchanged-and-selftests.log` (non-Ghost: nothing filtered, `tf_loadout_selftest` 355, `tf_vip_selftest` 72, `tf_mode_selftest` 257, `tf_create_server_selftest` 111), `smoke-real-build.txt` (real build, MP Ghost with bots and single-player load, quiet engine.log, no Host_Error).
