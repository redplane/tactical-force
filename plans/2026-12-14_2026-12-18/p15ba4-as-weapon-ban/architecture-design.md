# P15ba.4: weapon ban on as_ maps: architecture design

- **Task:** `p15ba4-as-weapon-ban/` (task 4 of 6). Feature **F15ba.4**.
- **Depends on:** `p15ba2-vip-rounds` (`IsVip`), `p15ba3-vip-equipment` (the VIP's kit is given under the grant scope; the exemption). Builds on P15aq.1 / P15aq.2
  loadout server and menu, P12e armoury, P11d weapon box, P15o-D bot primary roll.
- **Branches:** fork `tf/p15ba4-as-weapon-ban`; hl `features/p15ba4-as-weapon-ban` (gitlink; the wiring line of D8 after approval).
- **Status: READY** (after tasks 2 and 3). No existing test changes. OQ-4.1 resolved by the human 2026-12-13 (default, D6); the D8 wiring line approved the same day (the coordinator applies it).
- **Author:** architect agent, 2026-12-13. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What is banned | **By kind, not by name:** registry class `WeaponClass::Shield` (every shield), `WeaponClass::SniperRifle` (today AWP, AR-10, Dragunov, Scout), and every grenade whose `tf_grenade::Def::blastKind` is `Frag` (today the M61). AUG A1 (`MarksmanRifle`) and SG552 (`Rifle`) stay allowed; the flashbang (`Flash`) stays allowed. Pure function `tf_vip_rules::BannedWeapon( WeaponClass, bool fragGrenade )`. | Q2 names exactly the four sniper rifles, which are exactly the `SniperRifle` class; "every shield" and "every explosive grenade" are kinds. A future sniper or shield is banned without a code change. |
| D2 | When | Only in a VIP round: the active mode is `CVipMode` (multiplayer as_ maps, or `tf_mode vip`). Classic, bomb defuse, team rounds, TDM, FFA and every SP game: nothing banned. | F15ba.4 "a non-as_ map: nothing is banned"; the ban is a VIP rule, MP only (features.md shared terms). |
| D3 | Who | Everybody except the current VIP: `CVipMode::WeaponBanned( pl, weaponId )` = `!IsVip( pl ) && BannedWeapon( ... )`. The VIP's kit is given under the grant scope anyway. | Q1. |
| D4 | Spawn | `tf_loadout_server::Equip` (humans): after the map rule, `tf_vip_server::ApplyBan( pl, eff )` clears every banned slot of the effective loadout (the slot stays empty, no replacement, the rest is given), one `TFLOADOUT vip-ban player=<n> slot=<slot> weapon=<classname>` line per cleared slot, and the player gets one console / notice line "Not allowed on as_ maps: <display name>". Bots: `GiveRolledPrimary` builds its pool without banned classes (the Sniper class falls back to another primary: `RollPrimary` already handles an empty category); the bot default loadout (HK USP, knife) has nothing banned. | Q3 / F15ba.4 criterion 2. |
| D5 | Pickup | `CGameRules::CanHavePlayerItem`: after `CanHavePlayerItemDefault` and before the mode's own answer, `mode->WeaponBanned( pl, id )` -> refuse (one `TFVIP ban refused player=<n> weapon=<classname> via=<touch>` line a second). This covers a loose weapon, a weapon box (the whole box stays when nothing in it can be taken: P11d), the armoury (its give touches the item), a grenade box and `give`. Bot perception: `FindWeaponsInReach` and the bot pickup rating skip a banned class, so a bot never walks to one. | F15ba.4 criterion 3, F15ba.6 "other bots never carry or pick up banned weapons". |
| D6 | The loadout menu (OQ-4.1, default approved 2026-12-13) | A map context cvar **`tf_loadout_ban`** (`""` or `"vip"`, not archived, registered by both the client and the menu: the same engine cvar): the client sets it from `TFMode` (5 -> `"vip"`, anything else -> `""`) and clears it on disconnect; the Create server screen sets it from its chosen map and mode when it opens Loadouts (Default + as_ map -> `"vip"`), the main menu's Loadouts clears it. With `"vip"` the Loadouts screen marks every banned weapon "Not on as_ maps" (the warning colour) on its catalogue cards and on the loadout rows that hold one; before joining, clicking a banned card is refused with the status "Not available on as_ maps (VIP rounds)". In a game the screen is read-only as today; the marked rows show what the server will not give. | "Shown as unavailable and cannot be chosen for this map" with profiles that are global and edited before joining. The server is the judge whatever the menu shows (D4). |
| D7 | Catalogue view of the ban | The menu has no weapon registry, so `tf_vip_rules::BannedChoice( const tf_loadout_choice::Choice & )` decides from the catalogue: `Slot::Explosive`, or the class name in the list `kBannedPrimaries` (`weapon_ballisticshield`, `weapon_awp`, `weapon_ar10`, `weapon_dragunov`, `weapon_scout`). A self-test pins that both views agree for every catalogue row (`TestVipBanAgreement`): a new sniper or shield that is not added to the list fails it. | One rule, two views, kept equal by a test (the repo's pattern for the catalogue and the registry). |
| D8 | Wiring note (approved by the human 2026-12-13; applied by the coordinator) | Add to CLAUDE.md and the three agent wiring blocks, next to the loadout catalogue rule: "**New shield, sniper rifle or explosive grenade -> as_ ban list (P15ba.4):** on as_ maps (VIP rounds) shields, sniper rifles and explosive grenades are banned for everyone but the VIP; a new shield or sniper rifle adds its class name to `tf_vip_rules::kBannedPrimaries` (`game_shared/tf_vip_rules.cpp`); `TestVipBanAgreement` fails without it." | Keeps future weapons consistent. |

## 1. Goal

On VIP rounds every player but the VIP spawns without, cannot pick up and cannot choose shields, explosive grenades and sniper rifles; elsewhere nothing changes.

## 2. Database / API / network / environment

Database: none. HTTP API: none. Network: none new (the client reads the mode from `TFMode`). Environment variables: none. Cvars: `tf_loadout_ban`
(client + menu, not archived, a context value, not a setting).

## 3. Contract

### 3.1 `game_shared/tf_vip_rules.{h,cpp}` (additions; the file is in the client, server and menu targets)

```cpp
bool BannedWeapon( tf_weapon_registry::WeaponClass c, bool fragGrenade );	// Shield, SniperRifle, or a Frag grenade   (server + client; not in the menu target: guard with a header split
                                                                             // if needed: tf_vip_rules.h holds the menu-safe part, tf_vip_ban.h the registry part)
bool BannedChoice( const tf_loadout_choice::Choice &c );			// Slot::Explosive or kBannedPrimaries (menu-safe)
extern const char *const kBannedPrimaries[];
extern const int kBannedPrimaryCount;
constexpr const char *kBanCvar = "tf_loadout_ban";
constexpr const char *kBanVip = "vip";
const char *BanContextForMode( int tfMode );					// 5 -> "vip", else ""
const char *BanContextForCreate( bool defaultMode, const char *map );		// Default + IsVipMapName( map ) -> "vip", else ""
```

### 3.2 Server

- `ITfGameMode`: `virtual bool WeaponBanned( const CBasePlayer *pl, int weaponId ) const { return false; }`; `CVipMode` implements D3 (registry class
  + `tf_grenade::DefFor( id )->blastKind == Frag`).
- `server/tf_vip_server.{h,cpp}`: `int ApplyBan( CBasePlayer *pl, tf_loadout_choice::Loadout &l );` (returns the number of cleared slots, logs D4).
- `server/tf_loadout_server.cpp` `Equip`: calls `ApplyBan` after `tf_map_loadout::Apply`.
- `server/gamerules/gamerules.cpp` `CanHavePlayerItem`: the D5 refusal.
- `server/bot/tf_bot_loadout_run.cpp` `BuildPool`: skip banned classes when `mode->WeaponBanned( pl, id )`; log `TFBOT loadout pool vip-ban removed=<n>` once a round.
- `server/bot/tf_bot_perception.cpp` `FindWeaponsInReach` and the ground-weapon rating: skip a weapon the mode bans for this bot.

### 3.3 Client and menu

- `client/tf_loadout_client.cpp`: register `tf_loadout_ban`; `client/hud_msg.cpp` `MsgFunc_TFMode` sets it with `BanContextForMode`; cleared on `VidInit` / disconnect.
- `menu/tf_create_server_menu.cpp` `OpenLoadouts`: sets it with `BanContextForCreate`; the main menu entry to Loadouts sets `""` (`menu/tf_menu_entry.cpp`).
- `menu/tf_loadout_menu.cpp`: reads it in `Refresh`; banned cards and rows get the mark "Not on as_ maps" (`st::Warn()`); `OnCard` refuses a banned card in the
  `"vip"` context (status text above). The dev state dump (`tf_dev_loadoutmenu state` or equivalent) adds `ban=<context>` and `[banned]` per marked card.
- Root `CMakeLists.txt` (menu target) already gets `tf_vip_rules.cpp` from task 1.

## 4. Files to create / change (fork)

`game_shared/tf_vip_rules.{h,cpp}` (and `tf_vip_ban.h` if the split is needed), `server/gamerules/tf_mode.h`, `server/gamerules/tf_vip_mode.{h,cpp}`,
`server/tf_vip_server.{h,cpp}`, `server/tf_loadout_server.cpp`, `server/gamerules/gamerules.cpp`, `server/bot/tf_bot_loadout_run.cpp`,
`server/bot/tf_bot_perception.cpp`, `client/tf_loadout_client.cpp`, `client/hud_msg.cpp`, `menu/tf_create_server_menu.cpp`, `menu/tf_menu_entry.cpp`,
`menu/tf_loadout_menu.cpp`, `client/tf_vip_selftest.cpp`, `server/tf_vip_test.cpp`, `TACTICAL_FORCE.md` (section "VIP assassination": the ban).
hl: `CLAUDE.md` and `.claude/agents/*` wiring line (D8) only after the human approves it.

## 5. Edge cases

- A loadout of AWP + Glock + M61 + flashbang: spawns with Glock, knife, flashbang (two `vip-ban` lines).
- A loadout whose only primary is the shield: no primary (slot empty, no replacement).
- The VIP drops nothing (task 3); when he dies his shield box lies on the floor: nobody can take it; his Desert Eagle box can be taken.
- A Rebel walks over an armoury item 19 (shield) or an AWP armoury: nothing, the armoury stays full (one line a second).
- `tf_mode classic` on as_oilrig, or any other map: nothing banned (mode not VIP).
- A weapon box holding a banned weapon and ammo: the whole box stays (P11d: no ammo taken when no weapon can be).
- A menu opened from the main menu after playing as_oilrig: the context is `""` (cleared), nothing marked.

## 6. Tests

### 6.1 Self-test (test build) `client/tf_vip_selftest.cpp`

- `TestVipBanKinds`: `BannedWeapon` true for Shield, SniperRifle, (Grenade, frag true); false for Pistol, Shotgun, Rifle, MarksmanRifle, SubmachineGun, Melee,
  Equipment, Tool, (Grenade, frag false).
- `TestVipBanRegistry`: over every registry row: AWP, AR-10, Dragunov, Scout, ballistic shield, M61 banned; AUG A1, SG552, flashbang, knife, Desert Eagle, every
  pistol, SMG and shotgun allowed.
- `TestVipBanAgreement`: for every catalogue row, `BannedChoice( row )` equals `BannedWeapon( registry class, frag )` of its registry row.
- `TestVipBanContext`: `BanContextForMode( 5 )` "vip", 0..4 and 9 ""; `BanContextForCreate( true, "as_oilrig" )` "vip", `( false, "as_oilrig" )` "", `( true, "de_x" )` "", nullptr "".
- `TestVipBanLoadout`: a pure helper used by `ApplyBan` (`tf_vip_rules::ClearBanned( Loadout &, bool active )` returning the cleared slot mask): AWP / Glock / knife /
  M61 / flashbang -> mask Primary | Explosive, inactive -> 0, an all-allowed loadout -> 0.
- `tf_bot` selftest (existing file `tf_bot_selftest` or the one that tests `RollPrimary`): `RollPrimary( Sniper, 100 %, pool without sniper rifles )` returns a pool member.

### 6.2 `tf_test_vip` stages

`ban <client#> <classname>` (prints the mode's answer); `banspawn <client#>` (sets the client's `_tfl` to awp,glock17,knife,m61,flashbang, respawns him: holds glock17,
knife, flashbang only); `banpickup <client#> <classname>` (spawns the weapon / a weapon box / uses an armoury of that item at his feet: not taken; the same for the
VIP of task 3 is refused for his own reason); `banbot` (every living non-VIP bot holds no banned class, prints the carried primaries).

### 6.3 Existing tests that must change

None.

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch with profiles holding an AWP + M61 and a shield, 1600x900)

1. Self-tests green.
2. MP as_oilrig, the host a non-VIP with the AWP profile: the `TFLOADOUT vip-ban` lines, HUD without AWP and M61; walking over a dropped AWP (`tf_test_give` on a
   bot then drop) and an armoury: nothing taken; screenshot of the HUD and the console lines.
3. `tf_bot_quota 8`, 5 rounds: `tf_test_vip banbot` every round ok; no bot ever holds a sniper rifle or a shield (log scan).
4. Menu: Create server with as_oilrig -> Loadouts: banned cards marked, a click refused; in game on as_oilrig: the loadout rows mark the AWP; main menu Loadouts: nothing
   marked (screenshots of the three).
5. Regression: the same profile on de_dust2_cz MP: AWP and M61 given; SP as_oilrig: given (no VIP rules in SP).
6. Real-build smoke: SP and MP as_oilrig, no `Host_Error`; the menu opens.

## 7. Done when

All self-tests pass; x64 test and real builds succeed; the menu DLL builds; evidence 6.4 in the plan; fork PR merged and tagged; hl gitlink bumped;
TACTICAL_FORCE.md updated; the D8 wiring line applied (approved 2026-12-13).
