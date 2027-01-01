# 78. P15cz.2 No loadout extras, pick-up or drop in Gun game - implementation plan

Status: pre-approved by the human 2027-01-01 ("Do it, i care about the final result"); implemented in the same run.
Inputs: `description.txt`, `architecture-design.md` (this folder), `../gun-game-p15cz/goal.md` (G16, G17, G15 ammo boxes).

## Branch / PR plan

- Worktree `d:\big-projects\hl-p15cz1` (the merged task 77 worktree, reused: its own `dist`, own `.tools`; never the human's `dist\x64` or the main checkout's `game/primext`).
- Fork `redplane/PrimeXT`: branch `tf/p15cz2-gungame-no-extras` from `tf-base-484`, PR into `master`, merge, tag the next free `tf-base-N`. No `Backport-of`.
- `hl`: branch `features/p15cz2-gungame-no-extras` from `main`: the `game/primext` gitlink bump, this plan, evidence logs.
- No FGD change (no weapon), no catalogue row, no `tf_version.h` change, no assets, no environment variables, no database change.

## Changes (paths under `game/primext/`)

1. `game_shared/tf_gungame_rules.{h,cpp}`: `PickupRefused( what )` (D2.2).
2. `server/tf_gungame_server.{h,cpp}`: `RefusesPickup`, `RefusesDrop`, `RefusesGive` (real build refuses in a match, test build never), `DeathDropsNothing`, `NoteLoadoutUnused` (called by `EquipSpawn`, once per map per slot, humans only, flag cleared by `BeginMap` and `OnDisconnect`), one shared log `TFGUNGAME refuse player= item= via= why=gungame` at most once a second; test build: `DevGiveScope` / `DevGiveActive` and the stages below.
3. `server/tf_vip_server.cpp`: `RefusesPickup` asks the Gun game first (outside a `GrantScope`), `RefusesDrop` asks it first. That covers the floor item touch, the weaponbox touch, the armoury touch, the ammo entity touch (only for refused names), `CanHavePlayerItem` and `CanHaveItem`, and every drop path (`TF_DropItem`).
4. `server/gamerules/multiplay_gamerules.cpp`: `DeadPlayerWeapons` / `DeadPlayerAmmo` return `GR_PLR_DROP_GUN_NO` / `GR_PLR_DROP_AMMO_NO` in a Gun game match (`PackDeadPlayerItems` then removes every item, leaves no box), log `TFGUNGAME death-drop none`.
5. `server/gamerules/tf_tdm_mode.cpp`, `tf_ffa_mode.cpp`: `PickupBanned` true in a Gun game match (bot searches ignore floor guns), else today's answer.
6. `server/client.cpp` (`give`): refused in a Gun game match in the real game ("give: not allowed in Gun game"); the test build opens a `DevGiveScope`. `server/game.cpp` (`tf_test_give`): `DevGiveScope`.
7. `client/tf_gungame_selftest.cpp`: `TestGunGamePickupRefused`.
8. `TACTICAL_FORCE.md`: the P15cz.2 paragraph in the Gun game section.

Ammo boxes (D2.7): no code; the carry limit of task 77 (0 for every type but the current gun's) already refuses other types and fills the current type only up to the limit; a stage checks it.

## Tests

- Client `tf_gungame_selftest`: `PickupRefused` true for weaponbox, armoury_entity, weapon_ak47, weapon_knife, weapon_, item_kevlar, item_assaultsuit, item_battery; false for item_healthkit, ammo_556nato, "", weapo, look-alikes, nullptr.
- Server `tf_test_gungame` (test build, TDM and FFA Gun game with bots): `extras` (full scratch profile with rifle, pistol, M61 x2, flashbang, Kevlar + Helmet, two 5.56 packs: after three spawns knife + one gun, armour 0, no grenade item or ammo, no pack rounds, one chat note, `_tfl` unchanged), `drop` (gun, G tap and hold, knife: nothing dropped, no weaponbox), `death` (rules say none, no weaponbox or ammo entity within 256 u, victim's items gone), `pickup` (floor gun by human and bot, weaponbox, armoury and armour names refused, health kit and ammo allowed, `PickupBanned` true), `ammo` (box refills to the limit, other type gives nothing), `give` (test build allowed; outside the scope the drop refusal is back), `noextras` (Default match: the drop makes a weaponbox, a death leaves one, refusals off, `PickupBanned` false).
- Existing tests touched: none.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, de_dust2, 5 bots, short)

TDM and FFA Gun game stage runs; a Default TDM run (`noextras`); `tf_dev_armoury` refusal in the log; one real-build smoke with `sv_cheats 1` and `give weapon_awp` in a Gun game match (`TFGUNGAME refuse ... via=give`).

## Result (2027-01-01)

Fork PR redplane/PrimeXT#486 merged, tag `tf-base-485`. Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, de_dust2, 5 bots; logs in `evidence/`):
- `tf_gungame_selftest` 47 passed, 0 failed (3 new checks).
- TDM and FFA Gun game: `extras` 7/0, `drop` 4/0, `death` 3/0, `pickup` 7/0, `ammo` 2/0, `give` 4/0; Default TDM `noextras` 6/0. Log lines: `TFGUNGAME note player=1 what=loadout` (once), `TFGUNGAME refuse ... via=pickup` (floor gun, armoury item `weapon_tmp` from `tf_dev_armoury`), `via=drop`, `TFGUNGAME death-drop none`, `TFGUNGAME give allowed ... why=test-build`.
- Real build (`kind=game`, Gun game TDM, `sv_cheats 1`, `give weapon_awp`): console "give: not allowed in Gun game"; quiet `engine.log` has no error.
- Deviation: the design's `TestGunGame` name list is the stage list above; the `PickupBanned` override asks `tf_gungame_server::BansFloorGuns()` (which stands down inside a server give and the test build's `DevGiveScope`) so the bots' rule never blocks the test-build give. The death stage calls `PackDeadPlayerItems()` itself because the engine runs it a moment after `Killed`. A map armour item is removed by the map filter at spawn, so the armour refusal is proven by `RefusesPickup` names, not a touch.
