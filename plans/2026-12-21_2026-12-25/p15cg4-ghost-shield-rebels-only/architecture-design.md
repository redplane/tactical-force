# P15cg.4: In a Ghost match only the ghosts may use a shield: architecture design

- **Task:** P15cg.4 (`plans/2026-12-21_2026-12-25/p15cg4-ghost-shield-rebels-only/`), feature F15cg.4. Multiplayer only (Ghost is multiplayer only).
- **Depends on:** none to build (P15cf.6 Ghost equipment, P15bb.6 / P15bc.1 bot shield carriers and P15ba.3 / P15ba.4 VIP are merged). Independent of
  P15cg.1 to P15cg.3.
- **Branches:** fork `tf/p15cg4-ghost-shield-rebels-only` from the latest `tf-base-N` (today `tf-base-340`); hl `features/p15cg4-ghost-shield-rebels-only`.
- **Status: ready.** No existing self-test assertion changes (every test change below adds checks). No database, no API, no environment variable, no
  `delta.lst` change, no `tf_version.h` change, no menu change, the engine untouched.
- **Author:** architect agent, 2026-12-24. Code read at fork `52cb29a5` (`tf-base-340`). No production code.

## Goal

In a Ghost match a Special Force player (human, bot or the VIP) never spawns with, picks up or is given a shield; the Rebels keep the P15cf.6 shield
rules; every other game play and single-player are unchanged.

## Code facts confirmed (tf-base-340)

| Fact in the description | Confirmed where |
|---|---|
| `tf_ghost_rules::GhostMayCarry( weaponClass, isFrag, shieldAllowed )`, `ShieldAllowedOn( map )` (= not `tf_vip_rules::IsVipMapName`), `FilterLoadout( l, shieldAllowed )` (keeps Melee, Flash, a shield Primary where allowed; clears the rest incl. Armor) | `game_shared/tf_ghost_rules.{h,cpp}` lines 23-27 / 38-84 |
| `tf_ghost_server::ApplyLoadout( pl, l )`: Rebel only (`IsGhostTeam`), filters, logs `TFGHOST equip player= kept= removed= armour=0`, returns true; false and untouched for anyone else | `server/tf_ghost_server.cpp:406-423` |
| `tf_ghost_server::WeaponBanned( pl, id )`: false in a `DevGrantScope` (test build) and for anyone not `IsGhostTeam` (so today never true for the Special Force) | `server/tf_ghost_server.cpp:425-437` |
| The gate: `ITfGameMode::WeaponBanned` (default false); `CTeamRoundModeBase::WeaponBanned` returns `tf_ghost_server::WeaponBanned`; `CVipMode::WeaponBanned` ORs the base answer **first** with its VIP rule (the VIP is exempt only from the VIP rule, not from the base answer) | `server/gamerules/tf_mode.h:50`, `tf_team_round_mode.cpp:55-58`, `tf_vip_mode.cpp:91-102` |
| Callers of the gate: spawn `tf_vip_server::ApplyBan` (after `ApplyLoadout` in `tf_loadout_server::Equip`, `tf_loadout_server.cpp:469-470`; it prints a `Not allowed on as_ maps` chat line for a human); every pick-up `CGameRules::CanHavePlayerItem` -> `tf_vip_server::RefusesBanned` (weapon touch, weaponbox, armoury, `game_player_equip`); the bot pools, the bot pick-up targets and `ShieldPickupOk` via `tf_vip_server::Banned` | `gamerules.cpp:105-111`, `tf_vip_server.cpp:87-133`, `tf_bot_manager.cpp:1175-1190` |
| `RefusesBanned` logs `TFGHOST pickup refused` only when `IsGhostTeam( pl )`, else `TFVIP ban refused ... via=pickup` | `tf_vip_server.cpp:92-108` |
| Bot shield carriers: `ShieldsOn` (-> `tf_bot::ShieldBotsAllowed( rule, vipRound )`: false on a melee-only map and in a VIP round), the round pick `AssignShieldCarriers` (a Ghost Rebel is not a candidate), the spawn rule in `GiveBotKit` (a Ghost Rebel returns before the shield branch), `CTfBot::GiveShieldKit`, `ShieldPickupOk` (`in.allowed = ShieldsOn`, `in.banned = Banned || IsGhostTeam`) | `server/bot/tf_bot_manager.cpp:86-94, 207-238, 1092-1138, 1175-1190`; `game_shared/bot/tf_bot_shieldcarry.{h,cpp}` |
| A bot never carries a shield outside a grant / `ShieldPickupOk` (`CanHavePlayerItemDefault`) | `gamerules.cpp:113-125` |
| The VIP kit: `tf_vip_rules` `g_kit` = ballistic shield, Deagle (full reserve, in hand), knife, M61 x1, flashbang x1; `tf_vip_server::EquipKit` gives every row inside a `GrantScope` (human and bot VIP; `tf_loadout_server.cpp:520-523, 549-550`) | `game_shared/tf_vip_rules.cpp:51-57`, `server/tf_vip_server.cpp:159-191` |
| A Ghost match is fixed per map (`BeginMap` at `InstallGameRules`), so the game play changes only with a map load, where every player spawns fresh; a human's spawn always strips first (`Equip` -> `Strip`); the loadout change mid-round goes through `Equip` | `tf_ghost_server.cpp:34-50`, `tf_loadout_server.cpp:449-470, 666` |

So today the Special Force get no Ghost rule at all; the four places below are all that is missing.

## Decisions

| # | Decision |
|---|---|
| D4.1 | **The pure rule** `tf_ghost_rules::SpecialForceMayCarry( weaponClass )`: false for `WeaponClass::Shield`, true for every other class (the other bans, the VIP rule and the C4 rule stay where they are). "Special Force" here means every player of a Ghost match who is not a Rebel (`!IsGhostTeam`); an unassigned player carries nothing anyway. |
| D4.2 | **The gate** `tf_ghost_server::WeaponBanned( pl, id )`: unchanged for a Rebel; in a Ghost match (`MatchOn`) for anyone else it returns `!SpecialForceMayCarry( class )`; outside a match false; inside a `DevGrantScope` false (test build). Because `CTeamRoundModeBase` and `CVipMode` already ask it first, every pick-up path (dropped weapon, weaponbox, armoury item 19, `game_player_equip`), the spawn ban, the bot pools, the bot pick-up targets and `ShieldPickupOk` refuse the shield for the Special Force with no further change. `CVipMode::WeaponBanned` needs only its comment updated (the base answer now also bans the VIP's shield in a Ghost match). |
| D4.3 | **Human spawn and loadout change:** `tf_ghost_rules::FilterSpecialForceLoadout( l )` clears the Primary slot when it holds a shield (slot and count), nothing else: Secondary, Explosive, Flash (their counts), Melee and **Armor are kept**; returns the number of slots cleared (0 or 1). `tf_ghost_server::ApplyLoadout` calls it for a non-Rebel in a Ghost match, **before** `ApplyBan` (so the spawn never shows the as_ chat line; no on-screen message, Q19) and, only when it removed the shield, logs `TFGHOST equip player=<n> team=sf kept=<classes> removed=weapon_ballisticshield` (the Rebel line is unchanged). It still returns false for him (the `ghost=` field of `TFLOADOUT equip` means "he is a ghost"). No refund, nothing in its place; `Equip` then gives the rest and picks the weapon in hand as for a loadout with no primary (today's code). |
| D4.4 | **Pick-up log:** `tf_vip_server::RefusesBanned` logs the `TFGHOST pickup refused player=<n> weapon=<classname>` line whenever the Ghost rule itself refuses (`tf_ghost_server::WeaponBanned( pl, id )`) instead of only for `IsGhostTeam`; a Rebel's lines are unchanged (on as_ his Ghost rule already covers every VIP-banned weapon), a Special Force player's refused shield gets the TFGHOST line, his VIP-banned AWP on as_ keeps the `TFVIP ban refused` line. The shield stays where it is (the refused touch leaves the item, the weaponbox keeps it: today's code). A bot is refused earlier, silently, in `CanHavePlayerItemDefault` (today's bot path; bots never target it, D4.5). |
| D4.5 | **Bots:** `tf_bot::ShieldBotsAllowed( rule, vipRound, ghostMatch = false )` returns false when `ghostMatch`; `ShieldsOn` passes `tf_ghost_server::MatchOn()` and the skip reason `ghost` (checked before the others). Hence in a Ghost match: no count is drawn, no round carrier is picked (`TFBOT shield-skip why=ghost` once a round), the spawn rule gives no shield kit, `ShieldPickupOk` is false (`allowed` false, `banned` true by D4.2); the bot pick-up targets skip the shield through the gate. The default argument keeps every existing caller and the existing `ShieldBotsAllowed` checks unchanged. Rebel bots: unchanged (already no shield). `tf_bot::ThroughShieldDamage` and the shield-holder fighting are untouched. |
| D4.6 | **The VIP (Q20):** pure `tf_ghost_rules::VipKitRowKept( classname, ghostMatch )` = `!ghostMatch` or the row's registry class may be carried by the Special Force (D4.1). `tf_vip_server::EquipKit` skips a row it rejects; when it skipped the shield it logs `TFGHOST equip player=<n> team=sf kept=<given> removed=weapon_ballisticshield why=vip-kit`; the `TFVIP kit ... given=` line lists what was given (no shield). Deagle in hand, armour 200 with helmet, the other rows unchanged. He cannot pick a shield up (`AllowsWorldPickup` already refuses every pick-up for the VIP, and D4.2 bans it). Outside Ghost the kit is the 5 rows of today. The kit table itself (`g_kit`, `KitCount`, `InKit`) and `tf_vip_rules::kBannedPrimaries` / `TestVipBanAgreement` are unchanged. |
| D4.7 | **Carried-over shield:** no extra code. A Ghost match only begins at a map load (`BeginMap`), where every player spawns with nothing carried; a human is stripped at every spawn; a Special Force bot can no longer get a shield in the match (D4.2, D4.5) except by the test-build give. Team change between rounds: the next spawn runs `ApplyLoadout` with the new team (Rebel filter or D4.3). The game play changing away from Ghost is a new map load (`MatchOn` false): the normal rules return. |
| D4.8 | **Test build:** `give` / `tf_test_give` already open `DevGrantScope`, so evidence can still give a Special Force player a shield (D4.2 honours it). The real game has no bypass. |

## Database changes / API changes / Environment variables

None. (No new cvar: the rule is always on in a Ghost match.)

## Contract

```cpp
// game_shared/tf_ghost_rules.h (P15cf.2 file)
bool SpecialForceMayCarry( int weaponClass );					// D4.1: false only for WeaponClass::Shield
int FilterSpecialForceLoadout( tf_loadout_choice::Loadout &l );		// D4.3: clears a shield Primary (slot + count); returns 0 or 1; armour and every other slot kept
bool VipKitRowKept( const char *classname, bool ghostMatch );		// D4.6: !ghostMatch || SpecialForceMayCarry( registry class of classname ); unknown class -> true

// server/tf_ghost_server.h (P15cf.2 file): contracts change, signatures do not
bool ApplyLoadout( CBasePlayer *pl, tf_loadout_choice::Loadout &l );	// + D4.3 for a non-Rebel in a match (logs only when it removed the shield); returns IsGhostTeam( pl ) as today
bool WeaponBanned( const CBasePlayer *pl, int weaponId );		// + D4.2: a non-Rebel in a match is banned the shield

// game_shared/bot/tf_bot_shieldcarry.h
bool ShieldBotsAllowed( ShieldMapRule rule, bool vipRound, bool ghostMatch = false );	// D4.5: false in a Ghost match
```

Log lines (both builds): `TFGHOST equip player=<n> team=sf kept=<classes> removed=weapon_ballisticshield [why=vip-kit]`,
`TFGHOST pickup refused player=<n> weapon=weapon_ballisticshield` (at most once a second, the existing limiter), `TFBOT shield-skip why=ghost`.

## Files to create/change (fork `redplane/PrimeXT`)

- `game_shared/tf_ghost_rules.{h,cpp}`: D4.1, D4.3 filter, D4.6 kit rule.
- `server/tf_ghost_server.cpp`: `ApplyLoadout` (D4.3), `WeaponBanned` (D4.2); header comments in `server/tf_ghost_server.h`.
- `server/tf_vip_server.cpp`: `RefusesBanned` log condition (D4.4), `EquipKit` row skip and log (D4.6).
- `server/gamerules/tf_vip_mode.cpp`: comment of `WeaponBanned` only.
- `game_shared/bot/tf_bot_shieldcarry.{h,cpp}`: `ShieldBotsAllowed( ..., ghostMatch )`.
- `server/bot/tf_bot_manager.cpp`: `ShieldsOn` (pass `tf_ghost_server::MatchOn()`, why `ghost`). The P15cf.6 `IsGhostTeam` guards in `GiveBotKit`, `AssignShieldCarriers` and `ShieldPickupOk` stay.
- Tests: `client/tf_ghost_selftest.cpp` (new functions, registered in `TF_Ghost_RegisterSelfTest`), `server/tf_ghost_test.cpp` (added checks and the `vipkit` sub-command).
- `TACTICAL_FORCE.md`: the "Ghost equipment (P15cf.6 ...)" bullet ("the Special Force are never touched" becomes the P15cg.4 shield rule) and a short P15cg.4 note; the bot shield-carrier section gains "none in a Ghost match".
- hl: `game/primext` gitlink bump, `implementation-plan.md`, evidence under this folder. No FGD, loadout catalogue, `kBannedPrimaries`, ballistics or data-file change (no new weapon).

## Tests to define

Client self-tests (pure, `client/tf_ghost_selftest.cpp`; the new bot check sits here, not in `tf_bot_selftest.cpp`, to stay out of P15cg.1's file):
- `TestSpecialForceMayCarry`: the ballistic shield (and every `WeaponClass::Shield` row of the registry) no; every other registry row (pistols,
  shotguns, rifles, SMGs, marksman, sniper, grenades, melee, the C4, tools) yes.
- `TestFilterSpecialForceLoadout`: profile shield + HK USP + knife + M61 x2 + flashbang x3 + Kevlar + Helmet -> Primary cleared (slot and count),
  USP, knife, M61 x2, flashbang x3, Kevlar + Helmet kept, returns 1; profile AK-47 + the same rest -> unchanged, returns 0; empty loadout -> unchanged,
  0; Primary empty -> unchanged, 0.
- `TestShieldPickupPerTeam`: Special Force `SpecialForceMayCarry( Shield )` false on every map (rule has no map input); Rebel
  `GhostMayCarry( Shield, false, ShieldAllowedOn( map ))` true on `de_dust2`, `cs_office`, `DE_X`, false on `as_oilrig`, `AS_X` (P15cf.6 unchanged).
- `TestVipKitInGhost`: over `KitAt( 0 .. KitCount()-1 )`: `ghostMatch` true keeps 4 rows, drops exactly `weapon_ballisticshield`, keeps `kKitInHand`;
  `ghostMatch` false keeps all 5; nullptr / "" / an unknown class -> true.
- `TestShieldBotsInGhost`: `ShieldBotsAllowed( Normal, false, true )` false, `( Normal, true, true )` false, `( MeleeOnly, false, true )` false;
  `( Normal, false, false )` true and the 2-argument forms as today (outside Ghost unchanged).

Server in-game test (test build, `tf_mode ghost`, `TFGHOSTTEST ok|FAIL`; `server/tf_ghost_test.cpp`):
- `tf_test_ghost equip`: added checks in the Special Force branch of `EquipOne`: in a Ghost match a Special Force human or bot carries no shield
  (`c.shield == 0`); a Special Force human's armour equals his profile's armour (not 0). The existing "keeps his normal loadout (guns >= 1 or
  shield >= 1)" check is unchanged (the evidence profile holds a pistol). The Rebel branch is unchanged.
- `tf_test_ghost pickup <client#>` on a Special Force player: added after the AK-47 check: touching a dropped shield is refused (every map);
  an armoury item 19 (the shield) is refused and stays shown; a weaponbox holding a shield (a Rebel on de_ given the shield inside a
  `DevGrantScope`, then `TF_DropItem`) is refused and the box keeps it. The Rebel branch is unchanged (shield taken on de_ / cs_, refused on as_).
- New `tf_test_ghost vipkit` (as_ map): the living VIP carries the kit minus the shield (`KitCount() - 1` items, Deagle in hand, armour 200), and a
  shield touch is refused. Outside Ghost the existing `tf_test_vip` kit stages are the regression (run on an as_ map with `tf_mode default`; they are
  not run in a Ghost match).
- Bot shield count: in `tf_test_ghost equip` add a check that no living Special Force bot is a shield carrier
  (`tf_bot_manager::ShieldCarriersOf( 2, nullptr ) == 0` and `ShieldCountOf( 2 ) == 0`) in a Ghost match.

Existing tests that must change: none (every change above adds checks; no existing assertion is altered or removed).

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch with a profile: ballistic shield, HK USP, M61 x2, flashbang x2, Kevlar + Helmet)

1. de_ map, `tf_mode ghost`, the human on Special Force: HUD weapon slots screenshot (no shield; USP, knife, grenades present), the `TFGHOST equip ...
   team=sf removed=weapon_ballisticshield` and `TFLOADOUT equip` lines, armour on the HUD.
2. A Rebel (bot given a shield with `give` in a grant, or the human switched to Rebel with the same profile) drops a shield; the Special Force human
   walks over it: screenshot of the shield still on the floor and `TFGHOST pickup refused ... weapon=weapon_ballisticshield`.
3. The human on Rebel with the same profile on de_ keeps the shield (HUD screenshot, the P15cf.6 `TFGHOST equip` line).
4. Special Force bots over at least 3 rounds: `TFBOT shield-skip why=ghost`, no `TFBOT shield-carrier` line, `tf_test_ghost equip` PASS.
5. as_ map Ghost match: `TFVIP kit ... given=` without the shield, the `TFGHOST equip ... why=vip-kit` line, `tf_test_ghost vipkit` PASS.
6. The same Special Force profile in a Default match (de_) keeps the shield (HUD screenshot, no TFGHOST equip line); the VIP on as_ Default keeps it
   (`TFVIP kit` line).
7. The self-test PASS lines; the real-build smoke run (quiet `engine.log`, no `Host_Error`); a single-player smoke run.

## Overlap with P15cg.1 (bot stuck re-route, `D:\big-projects\hl-p15cf1`)

P15cg.1 changes navigation and the stuck logic (`tf_bot_reroute*`, `tf_nav_*`, `tf_bot.cpp`, `tf_bot_mission_run`, `tf_bot_map`, `tf_bot_ghost_run`)
and adds tests to `client/tf_bot_selftest.cpp`. P15cg.4 changes `server/bot/tf_bot_manager.cpp` only in `ShieldsOn` (lines 86-94) and does not touch
`tf_bot_loadout_run.cpp` or `tf_bot_selftest.cpp` (its bot check lives in `tf_ghost_selftest.cpp`). Expected conflicts: none in code; at most
`TACTICAL_FORCE.md` (different sections) and the sprint files. Whichever merges second rebases on the other's `tf-base` tag.

## Done when

The new self-tests and `tf_test_ghost equip` / `pickup` / `vipkit` pass, the existing ghost, VIP and bot-shield tests still pass, the evidence shows
each rule (Special Force without a shield in Ghost, Rebels unchanged, the as_ VIP without a shield, Default unchanged), both builds and the
smoke runs (multiplayer real build, single-player) are clean, and `TACTICAL_FORCE.md` documents the rule.
