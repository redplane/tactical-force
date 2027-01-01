# 78. P15cz.2 No loadout extras, pick-up or drop in Gun game - architecture design

- **Task:** folder 78, P15cz.2, feature F59. Decisions G16, G17 and G15's ammo-box rule (`gun-game-p15cz/goal.md`, approved 2027-01-01).
- **Depends on:** 77 (`tf_gungame_server::MatchOn`, `EquipSpawn`, `tf_magazines_server::BeginGunGame`). **Needed by:** 80, 82. Fork branch
  `tf/p15cz2-gungame-no-extras` from the `tf-base-N` that contains 77; hl branch `features/p15cz2-gungame-no-extras`. Own worktree and dist.
  May run in parallel with 79 and 81.
- **Status:** ready after 77. No existing test changes.
- **Author:** architect agent, 2027-01-01. Code read at `tf-base-481`: `server/tf_vip_server.cpp` (`RefusesPickup`, `RefusesDrop`,
  `RefusesBanned`, `GrantScope`), `server/gamerules/gamerules.cpp` (`CanHavePlayerItem`), `multiplay_gamerules.cpp` (`CanHaveItem`,
  `DeadPlayerWeapons`, `DeadPlayerAmmo`), `server/player.cpp` (`PackDeadPlayerItems`, `TF_DropItem`), `server/weapons.cpp` (item and
  weaponbox touch), `server/entities/armoury_entity.cpp`, `server/client.cpp` (`give`), `server/tf_zombie_server.cpp` (`RefusesPickup`, the
  pattern), `server/tf_loadout_server.cpp` (`PrintNotices`, the parsed loadout), `server/tf_chat_server.h` (`Note`).
- **Conventions followed:** as task 77; refusals go through the existing choke points (`tf_vip_server::RefusesPickup` / `RefusesDrop`, the
  rules' `DeadPlayerWeapons` / `DeadPlayerAmmo`, the `give` command) like the VIP and Zombie refusals, each logged at most once a second.

## Goal

In a Gun game match nobody gets the loadout's grenades, armour or ammo packs, and nobody drops, picks up or leaves a gun; map ammo boxes still
refill the current gun up to its carry limit.

## What task 77 already gives

`EquipSpawn` gives only the knife and one gun (or the knife), sets armour 0, gives no ammo pack and no grenade, and refuses the B change
(`AllowsLoadoutChange` false). This task adds the note, the refusals and the proof.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **Loadout note (G16):** at a human's first Gun game spawn of the map, when his parsed loadout (`m_tfLoadout.parsed.loadout`) holds a Primary, Secondary, Explosive, Flash or Armor slot, or any ammo pack, he gets the chat note "Gun game: your loadout is not used" (`tf_chat_server::Note( Audience::One( slot ), ... )`), once per map per slot (flag cleared by `BeginMap` and the slot's disconnect; logged `TFGUNGAME note player=%d what=loadout`). Bots: nothing. His saved loadout and the userinfo are never changed; nothing is refunded (there is no refund to make: points are not money). |
| D2.2 | **Pick-up (G17):** `tf_gungame_server::RefusesPickup( pl, what )` is true in a Gun game match for `tf_gungame_rules::PickupRefused( what )`: `weaponbox`, `armoury_entity`, every `weapon_*`, and the armour items `item_kevlar`, `item_assaultsuit`, `item_battery`; anything else (`item_healthkit`, ammo entities) is allowed. It is called first in `tf_vip_server::RefusesPickup` (`if( !GrantActive() && !DevGiveActive() && tf_gungame_server::RefusesPickup(...)) return true;`), which already guards the item touch (`weapons.cpp`), the weaponbox touch, the armoury touch (`armoury_entity.cpp`), `CanHavePlayerItem` and `CanHaveItem`. The server's own give (task 77 `Reequip`) runs inside `GrantScope`, so it passes. Log `TFGUNGAME refuse player=%d item=%s via=pickup why=gungame` at most once a second. The item stays where it is; a map's own item is never removed (other game plays keep it). |
| D2.3 | **Bots' pick-up targets:** the TDM and FFA modes override `PickupBanned( pl, id )` -> `tf_gungame_server::MatchOn() && !tf_vip_server::GrantActive()` (else the base answer), so every bot search that asks `tf_vip_server::PickupBanned` (the primary-slot weapon search, the low-ammo pick-up, the item list) ignores guns on the floor, in boxes and armouries. The real refusal stays D2.2 (it runs before `RefusesBanned`, so no misleading `TFVIP ban` line). Task 80 turns the bots' pick-up walks off as a whole. |
| D2.4 | **Drop (G17):** `tf_gungame_server::RefusesDrop( pl, what )` true in a Gun game match, called first in `tf_vip_server::RefusesDrop`, which guards `CBasePlayer::TF_DropItem` (the G tap, the G hold, `drop`, `dropreserve`, the pick-up swaps). The gun and the knife stay in hand; no weaponbox. Log `TFGUNGAME refuse ... via=drop`. |
| D2.5 | **Death (G17):** `CHalfLifeMultiplay::DeadPlayerWeapons` returns `GR_PLR_DROP_GUN_NO` and `DeadPlayerAmmo` `GR_PLR_DROP_AMMO_NO` in a Gun game match, so `PackDeadPlayerItems` removes every item (`RemoveAllItems`) and no box or loose ammo is left. Log `TFGUNGAME death-drop none player=%d`. |
| D2.6 | **`give` (G17):** in the real game, `give` (which already needs `sv_cheats 1`) is refused in a Gun game match with the console line "give: not allowed in Gun game" and `TFGUNGAME refuse ... via=give`. In the test build it works as before inside `tf_gungame_server::DevGiveScope` (the refusals of D2.2 / D2.4 let it through; logged `TFGUNGAME give allowed why=test-build`). |
| D2.7 | **Ammo boxes (G15):** unchanged code: the carry limit of task 77 (only the current gun's type above 0, bots included) makes `CapFor` refuse every other type and refill only up to the limit. Checked by a stage. |
| D2.8 | Default TDM / FFA: `MatchOn()` false, so every path is today's (the checks come first and return false). |

## Database changes

None.

## API changes

None.

## Environment variables

None. No new cvar.

## Contract

```cpp
// game_shared/tf_gungame_rules.h (addition)
bool PickupRefused( const char *what );		// D2.2: "weaponbox", "armoury_entity", "weapon_*", "item_kevlar", "item_assaultsuit", "item_battery"; false for nullptr and anything else

// server/tf_gungame_server.h (additions)
bool RefusesPickup( CBasePlayer *pl, const char *what );	// D2.2 (logs once a second)
bool RefusesDrop( CBasePlayer *pl, const char *what );		// D2.4
bool RefusesGive( CBasePlayer *pl );				// D2.6: real build only; the test build returns false
bool DeathDropsNothing( void );					// D2.5: MatchOn()
void NoteLoadoutUnused( CBasePlayer *pl );			// D2.1, called by EquipSpawn for a human
#ifdef TF_DEV_TESTS
struct DevGiveScope { DevGiveScope(); ~DevGiveScope(); };	// the test build's give
bool DevGiveActive( void );
#endif

// server/gamerules/tf_tdm_mode.cpp, tf_ffa_mode.cpp
bool PickupBanned( const CBasePlayer *pl, int weaponId ) const override;	// D2.3
```

## Files to create / change

Fork: `game_shared/tf_gungame_rules.{h,cpp}`, `server/tf_gungame_server.{h,cpp}`, `server/tf_vip_server.cpp` (the two calls),
`server/gamerules/multiplay_gamerules.cpp` (`DeadPlayerWeapons`, `DeadPlayerAmmo`), `server/gamerules/tf_tdm_mode.cpp`,
`server/gamerules/tf_ffa_mode.cpp` (`PickupBanned`), `server/client.cpp` (`give`), `client/tf_gungame_selftest.cpp`,
`TACTICAL_FORCE.md` (the Gun game paragraph: no extras, pick-up, drop, death). hl: the gitlink.

## Tests to define

Client `tf_gungame_selftest` (new function):
- `TestGunGamePickupRefused`: `weaponbox`, `armoury_entity`, `weapon_ak47`, `weapon_knife`, `item_kevlar`, `item_assaultsuit`, `item_battery`
  refused; `item_healthkit`, `ammo_556nato`, "", nullptr, `weapo` allowed.

Server `tf_test_gungame` (new stages, test build, a Gun game TDM or FFA match with bots):
- `extras`: player 1 with a scratch profile holding a rifle, M61 x2, a flashbang, Kevlar + Helmet and two 5.56 packs (`TF_LOADOUT_DIR`
  scratch) spawns with the knife and one pool gun only: no grenade item, grenade ammo 0, armour 0, no pack rounds in any reserve;
  the chat note was sent once (`TFGUNGAME note` count 1 after two respawns); his userinfo `_tfl` is unchanged.
- `drop`: `drop` and the G tap with the gun and with the knife in hand: the item stays, no `weaponbox` entity appears.
- `death`: a kill: no `weaponbox` and no ammo entity within 256 u of the body a frame later.
- `pickup`: a `weapon_ak47` spawned on player 1's feet, a `weaponbox` with a gun, an `armoury_entity`: none is taken, each stays; a bot
  touching them (teleported onto them) takes nothing.
- `ammo`: player 1's reserve emptied; an ammo entity of his gun's type refills to the limit and no further; one of another type gives 0.
- `give`: in the test build `give weapon_awp` works (logged `why=test-build`); the real-build refusal is shown by reading the smoke log of a
  real build with `sv_cheats 1` and `give weapon_awp` in its script (`TFGUNGAME refuse ... via=give`).
- `default`: after a reload with `tf_deathmatch_type default`: the G drop makes a weaponbox, a death leaves one, the armoury gives.

Existing tests that must change: **none** (the Default paths are untouched; `tf_zombie_test`'s refusal checks run in a Zombie match).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch with a full profile, `TF_NO_MOUSE=1`; short)

1. `tf_gungame_selftest` and the new `tf_test_gungame` stages: 0 failed.
2. One short Gun game TDM match with bots on a map with an armoury (e.g. a cs_ or de_ map with `armoury_entity`): the log has refusals and no
   `weaponbox` creation; screenshots: the chat note, the HUD with no grenade slot and armour 0, a gun on the floor left untouched.
3. One short Default TDM match: drop, pick-up and the death box as today.
4. Real-build smoke (the `give` refusal line).

## Done when

The self-tests pass; the evidence shows every item; builds succeed; fork PR merged and tagged; hl PR merged.
