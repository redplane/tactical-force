# P15cf.6: Ghost equipment: architecture design

- **Task:** P15cf.6 (`plans/2026-12-21_2026-12-25/p15cf6-ghost-equipment/`), feature F15cf.6. Multiplayer only (Ghost).
- **Depends on:** P15cf.2 (`tf_ghost_server::MatchOn`, `IsGhostTeam`, `tf_ghost_rules`). P15cf.7 and P15cf.10 build on it.
- **Branches:** fork `tf/p15cf6-ghost-equipment` from the latest `tf-base-N` (after P15cf.2); hl `features/p15cf6-ghost-equipment`.
- **Status: ready.** No existing self-test changes. One reading of the text is recorded as a decision (D6.2: no armour for a ghost).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

In a Ghost match a Rebel carries only his melee weapon, his flashbangs and (on de_ / cs_ maps) his shield, a Rebel bot the knife and 1 flashbang;
no Rebel can pick up a gun or an explosive grenade, but he carries and plants the C4; the Special Force keep their normal loadout.

## Findings (code)

- **One gate already decides every carry:** `ITfGameMode::WeaponBanned( pl, weaponId )` (`server/gamerules/tf_mode.h:49`). It is asked by the spawn
  loadout (`tf_vip_server::ApplyBan` in `tf_loadout_server::Equip`, `server/tf_loadout_server.cpp:468`), by every pick-up
  (`CGameRules::CanHavePlayerItem` -> `tf_vip_server::RefusesBanned`, `server/gamerules/gamerules.cpp:108`; used by a weapon touch, a weaponbox and an
  armoury, `server/weapons.cpp:699, 1379-1432`), by the bot pools (`tf_bot_loadout_run.cpp:49`), the bot shield (`tf_bot_manager.cpp:1141`), the
  bot grenade give (`tf_bot_grenade_run.cpp:116`) and the bot pick-up targets (`tf_bot_perception.cpp:110-123, 532-539`). Only the VIP mode overrides
  it today (`server/gamerules/tf_vip_mode.cpp:91`).
- The human spawn (`tf_loadout_server::Equip`) strips, applies the fy_ / aim_ map rule (`tf_map_loadout::Apply`), the VIP ban, gives, then sets the
  armour from the Armor slot (`ArmorOf` / `ApplyArmour`). The B change mid-round goes through `Equip` too. The shield is a Primary-slot item
  (`WeaponClass::Shield`); flashbangs are the Flash slot with a count.
- Bots: `TF_GiveDefaultLoadout` (`server/player.cpp:3707`: HK USP + knife, melee only on fy_ / aim_), `GiveRolledPrimary` / `GiveRolledSecondary`
  (`server/bot/tf_bot_loadout_run.cpp`, skipped for the VIP and on melee-only maps), `GiveRoundGrenades` (`BotGrenadeCounts`), the shield draw
  (`tf_bot_manager.cpp:1141`), the bot armour (`ApplyArmour` from the manager).
- The C4 is `WeaponClass::Equipment`; only a Rebel carries it (`CBombDefuseMode::CanHavePlayerItem`).

## Decisions

| # | Decision |
|---|---|
| D6.1 | **The rule** `tf_ghost_rules::GhostMayCarry( weaponClass, isFragGrenade, shieldAllowed )`: Melee yes; a Grenade that is not a frag (the flashbang) yes; Equipment (the C4) yes; Shield only when `shieldAllowed`; everything else (every gun class, the frag, tools) no. `shieldAllowed` = the map is not an as_ map (`tf_vip_rules::IsVipMapName`), so the as_ VIP ban and the ghost rule agree. |
| D6.2 | **Human Rebel spawn:** `tf_ghost_rules::FilterLoadout( loadout, shieldAllowed )` keeps the Melee slot, the Flash slot (its count) and the Primary slot only when it holds the shield and the shield is allowed; it clears Secondary, Explosive, a non-shield Primary **and the Armor slot** ("everything else is removed", "like fy_ map": the fy_ melee-only rule also gives no armour). Applied in `Equip` after the map rule and before the VIP ban, only for `tf_ghost_server::IsGhostTeam( pl )`. An empty / invalid loadout gives the knife only (the P15as.3 default, unchanged). The B change applies the same filter (it is `Equip`). |
| D6.3 | **The gate:** `CTeamRoundModeBase::WeaponBanned` (new override) returns `!GhostMayCarry(...)` for `IsGhostTeam( pl )`, false otherwise; `CVipMode::WeaponBanned` returns the base answer OR its VIP rule. Every pick-up path (weapon, weaponbox, armoury), the bot pools, the bot shield and the bot pick-up targets follow automatically. The C4 stays governed by `CBombDefuseMode::CanHavePlayerItem` (a Rebel may carry it). A refused pick-up logs `TFGHOST pickup refused player= weapon=` at most once a second (both builds). |
| D6.4 | **Rebel bots:** knife and `kGhostBotFlashbangs` 1, no shield, no gun, no armour. `TF_GiveDefaultLoadout` gives only the melee items to a ghost bot (as on a melee-only map); `GiveRolledPrimary` / `GiveRolledSecondary` skip with `why=ghost`; `BotGrenadeCounts` gains `ghostRebel` (frag 0, flash exactly 1); the shield draw and `ShieldPickupOk` refuse a ghost bot (decision 17: no shield even on de_ / cs_); the manager gives no armour. A surviving Rebel bot keeps what it carries (it can only carry allowed items). |
| D6.5 | **Special Force** (human or bot, the VIP included): unchanged (`IsGhostTeam` is false). |
| D6.6 | **Test build:** `give` and `tf_test_give` run inside `tf_ghost_server::DevGrantScope` (test build only), which the D6.3 gate honours, so evidence runs can still give anything. The real game has no bypass. |
| D6.7 | **Logs:** the `TFLOADOUT equip` line gains `ghost=<0|1>`; `TFGHOST equip player=<n> kept=<classes> removed=<classes> armour=0` (both builds); `TFBOT loadout ... why=ghost` for the skipped bot rolls. |

## Database changes / API changes / Environment variables

None.

## Contract

```cpp
// game_shared/tf_ghost_rules.h (P15cf.2 file)
constexpr int kGhostBotFlashbangs = 1;
bool GhostMayCarry( int weaponClass, bool isFragGrenade, bool shieldAllowed );	// D6.1 (tf_weapon_registry::WeaponClass as int)
bool ShieldAllowedOn( const char *map );						// !tf_vip_rules::IsVipMapName( map )
int FilterLoadout( tf_loadout_choice::Loadout &l, bool shieldAllowed );		// D6.2; returns how many slots it cleared

// server/tf_ghost_server.h (P15cf.2 file)
bool ApplyLoadout( CBasePlayer *pl, tf_loadout_choice::Loadout &l );	// Equip: IsGhostTeam -> FilterLoadout + TFGHOST equip; false (untouched) otherwise
bool WeaponBanned( const CBasePlayer *pl, int weaponId );		// IsGhostTeam && !GhostMayCarry; false inside a DevGrantScope
#ifdef TF_DEV_TESTS
struct DevGrantScope { DevGrantScope(); ~DevGrantScope(); };
#endif

// server/gamerules/tf_team_round_mode.h
bool WeaponBanned( const CBasePlayer *pl, int weaponId ) const override;	// tf_ghost_server::WeaponBanned
// game_shared/bot/tf_bot_grenade.h
GrenadeCounts BotGrenadeCounts( bool bannedFrag, bool meleeOnly, bool isVip, const int held[2], const int maxCarry[2], bool ghostRebel = false );
```

## Files to change (fork)

- `game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}`.
- `server/tf_loadout_server.cpp` (`Equip`: `ApplyLoadout`, the `ghost=` field).
- `server/gamerules/tf_team_round_mode.{h,cpp}`, `server/gamerules/tf_vip_mode.cpp` (D6.3).
- `server/player.cpp` (`TF_GiveDefaultLoadout`), `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot_grenade_run.cpp`,
  `server/bot/tf_bot_manager.cpp` (shield, armour), `game_shared/bot/tf_bot_grenade.{h,cpp}`.
- The test-build `give` / `tf_test_give` handlers (D6.6).
- Tests: `client/tf_ghost_selftest.cpp`, `client/tf_bot_selftest.cpp`, new `server/tf_ghost_test.cpp` (`tf_test_ghost`, test build; P15cf.7 and .8
  add sub-commands); `TACTICAL_FORCE.md`; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-tests (pure):
- `tf_ghost_selftest` `TestGhostMayCarry`: knife yes; flashbang yes; M61 no; C4 yes; shield de_ yes / as_ no; every pistol, shotgun, rifle,
  marksman, sniper and SMG row of the registry no; tools no.
- `TestFilterLoadout`: a full profile (AK-47, USP, knife, M61 x2, flashbang x3, Kevlar + Helmet) on de_ -> knife, flashbang x3, nothing else; with the
  shield as Primary on de_ -> shield kept; on as_ -> shield cleared; no flashbang -> none added; empty -> empty (the server adds the knife);
  `ShieldAllowedOn` de_ / cs_ yes, as_ no (any case).
- `tf_bot_selftest` `TestBotGrenadeCountsGhost`: ghostRebel -> frag 0, flash 1 (held 0 or 2: the target is 1); ghostRebel false -> today's rows.

Server in-game test `tf_test_ghost equip` (test build, `tf_mode ghost`, a de_ and an as_ map, `TFGHOSTTEST ok|FAIL`): a human Rebel with a full
scratch profile spawns with knife + flashbangs (+ shield on de_), armour 0; a Rebel bot with knife + 1 flashbang only; a Special Force player with his
full loadout; a Rebel touching a dropped AK-47, a weaponbox and an armoury AWP keeps nothing; touching the dropped C4 carries it; a dropped flashbang is
taken; a dropped shield is taken on de_ and refused on as_; an M61 is refused.

Existing tests that must change: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch with a full profile: gun, pistol, frag, flashbangs, shield)

Screenshots of the HUD weapon slots of a human Rebel on a de_ and an as_ map; a Rebel bot's `TFGHOST equip` / `TFBOT grenades` lines; a Rebel walking
over a gun without picking it up (`TFGHOST pickup refused`); a Rebel picking up and planting the C4; a Special Force player's full loadout; the
self-test and `tf_test_ghost equip` PASS lines; real-build and single-player smoke runs.

## Done when

The self-tests and `tf_test_ghost equip` pass, the evidence shows each rule, both builds and the smoke runs are clean, `TACTICAL_FORCE.md` documents
the ghost equipment.
