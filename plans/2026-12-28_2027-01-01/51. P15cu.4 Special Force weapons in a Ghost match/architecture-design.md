# P15cu.4 Special Force weapons in a Ghost match - architecture design

- **Task:** 51, P15cu.4, feature F34 (`features.md` section P15cu). Goal Q7 (Special Force may carry the shield again), Q7a (Special Force bots carry no shield), Q13 (AWP, Scout, AR-10, Dragunov, AUG A3 banned), Q14 (loadout and pick-up, humans and bots), Q15 (one chat note per map). Overrides P15cg.4 (no shield for Special Force in Ghost) and its D4.6 (no shield in the VIP kit of a Ghost match).
- **Depends on:** 50 (the same Ghost filters in `tf_ghost_rules` / `tf_ghost_server`; branch from the tag that holds 50).
- **Shares files with:** 52 (`tf_ghost_rules.{h,cpp}`, `client/tf_ghost_selftest.cpp`), 54 (`server/tf_loadout_server.cpp`, `server/tf_vip_server.cpp`): merge one at a time; the hunks do not overlap.
- **Needed by:** 53, 56.
- **Code read:** PrimeXT `tf-base-451`: `game_shared/tf_ghost_rules.{h,cpp}` (`SpecialForceMayCarry`, `FilterSpecialForceLoadout`, `VipKitRowKept`), `server/tf_ghost_server.cpp` (`ApplyLoadout` Special Force branch, `WeaponBanned`), `server/gamerules/tf_team_round_mode.cpp` (`CTeamRoundModeBase::WeaponBanned` -> `tf_ghost_server::WeaponBanned`), `server/gamerules/tf_hostage_mode.cpp` and `tf_vip_mode.cpp` (`WeaponBanned` / `PickupBanned` chain to the base), `server/tf_vip_server.cpp` (`Banned`, `PickupBanned`, `RefusesBanned`, `ApplyBan`, `EquipKit` with `VipKitRowKept`), `server/bot/tf_bot_loadout_run.cpp` (`BuildPool` drops what `tf_vip_server::Banned` bans), `server/bot/tf_bot_perception.cpp` (pick-up targets filtered by `PickupBanned`), `server/bot/tf_bot_manager.cpp` (`ShieldsOn` / `ShieldBotsAllowed`: no bot shield carriers in a Ghost match), `game_shared/weapons/tf_weapon_registry.h` (`WeaponClass::SniperRifle` = AWP, Scout, AR-10, Dragunov; `MarksmanRifle` = AUG A3).
- **Scope:** multiplayer only (Ghost match).
- **Branches:** PrimeXT `tf/p15cu4-ghost-sf-weapons`; `hl` `features/p15cu4-ghost-sf-weapons`.

## Goal

In a Ghost match the Special Force never carry a sniper or marksman rifle (loadout, pick-up, give, bots), may carry the shield like in every other game play (humans; bots stay shield-free), and a human who loses his sniper at spawn is told once per map.

## Design decisions

| # | Decision |
|---|---|
| D4.1 | **The rule is by weapon class:** `SpecialForceMayCarry( weaponClass )` is false for `SniperRifle` and `MarksmanRifle`, true for every other class **including `Shield`** (Q7). A future sniper or marksman rifle is banned by its class with no code change (edge). |
| D4.2 | **Loadout:** `FilterSpecialForceLoadout` clears a Primary whose registry class is sniper / marksman (slot and count; no refund) and keeps a shield Primary; Secondary, grenades, armour, melee and (task 54) ammo packs untouched. It runs in `tf_ghost_server::ApplyLoadout` before the mode's `ApplyBan`, so `ApplyBan` never prints its hostage / as_ note for these. In a Ghost hostage round the hostage ban (H55: no frag) still runs after it. |
| D4.3 | **Pick-up and give:** `tf_ghost_server::WeaponBanned` (Special Force branch) returns `!SpecialForceMayCarry( class )`; it reaches the touch, weapon box, armoury and bot pick-up paths through `ITfGameMode::WeaponBanned / PickupBanned` (`CTeamRoundModeBase`, `HostageRescue`, `Vip`), and the bot primary pool through `tf_vip_server::Banned` (AC4). Like the ghost shield ban of task 50, the Special Force sniper ban is checked **before** the test-build `DevGrantScope` bypass (AC3: no give path). The VIP is Special Force: he never gets one either (his kit has none). |
| D4.4 | **The note (Q15):** when D4.2 clears a sniper / marksman Primary of a **human**, he gets one `HUD_PRINTTALK` line, to him only: `Sniper rifles are not allowed for Special Force in Ghost`, at most once per map per player slot (`g_sniperNoteShown[33]`, cleared at the map start and when the slot disconnects). Log (both builds): `TFGHOST equip player=<n> team=sf kept=<classes> removed=<class> note=<0|1>`. |
| D4.5 | **The shield for Special Force:** nothing bans it in a Ghost match any more; the as_ VIP ban (P15ba.4) still keeps it from everybody but the VIP on as_ maps. `VipKitRowKept` keeps every row now (no Special Force class in the VIP kit is banned), so the VIP's fixed kit has its shield again in a Ghost match (as in every other game play; P15cg.4 D4.6 reversed). |
| D4.6 | **Special Force bots (Q7a):** unchanged: `ShieldBotsAllowed( ..., ghostMatch )` stays false in a Ghost match (no shield carriers drawn, `ShieldPickupOk` false because `ShieldsOn` is false), so no Special Force bot carries or picks up a shield. Their primary pool loses the five rifles through D4.3; the pool log line `TFBOT loadout pool vip-ban removed=<n>` is renamed `TFBOT loadout pool banned removed=<n> why=<vip|ghost|hostage>`. |

## Database changes

None.

## API changes

None.

## Environment variables

None.

## Contract

```cpp
// game_shared/tf_ghost_rules.h
// D4.1 (P15cu.4, Q13): the Special Force of a Ghost match never carry a sniper or marksman rifle; everything else (the shield too, Q7) they may
bool SpecialForceMayCarry( int weaponClass );		// false for WeaponClass::SniperRifle and ::MarksmanRifle only
// D4.2: clears a Primary whose class SpecialForceMayCarry refuses (slot and count); the shield and every other slot are kept. Returns the slots cleared (0 or 1).
int FilterSpecialForceLoadout( tf_loadout_choice::Loadout &l );	// unchanged signature; its body already looks the class up in the registry and calls SpecialForceMayCarry, so only D4.1 changes its result
constexpr const char *kSniperBanNote = "Sniper rifles are not allowed for Special Force in Ghost";
// VipKitRowKept: unchanged signature; with D4.1 every row of today's kit is kept

// server/tf_ghost_server.h
void OnMapStart( void );			// clears the note flags (called where the ghost match state is reset at the map start)
void OnDisconnect( int index );			// clears the slot's note flag
```

Only the body of `SpecialForceMayCarry` changes in `tf_ghost_rules.cpp` (it already includes the registry); `FilterSpecialForceLoadout` and `VipKitRowKept` follow from it.

## Tests to define

- `client/tf_ghost_selftest.cpp`:
  - **`TestSpecialForceMayCarry`** (changed): every SniperRifle and MarksmanRifle row of the registry no (AWP, Scout, AR-10, Dragunov, AUG A3 named), every other row yes including the shield; a row count check (5 banned today) so a sixth sniper shows up in the log.
  - **`TestFilterSpecialForceLoadout`** (changed): an AWP Primary is cleared (returns 1), pistol, knife, M61 x2, flashbang x3 and armour kept; the same with Scout, AR-10, Dragunov, AUG A3; AK-47, FAMAS G2, Galil, M4A1, SG 552, M3, XM1014, MAC-10, MP5, MP7, P90, UMP-45 kept (returns 0); a shield Primary kept (returns 0).
  - **`TestShieldPickupPerTeam`** (changed, Special Force half): the Special Force may take a shield.
  - **`TestVipKitInGhost`** (changed): all 5 rows kept in a Ghost match too.
  - **`TestSniperBanNote`** (new): the note text equals the decided wording.
  - `TestShieldBotsInGhost`: unchanged (still "a Ghost match -> none").
- `server/tf_ghost_test.cpp` (`tf_test_ghost`):
  - **`pickup`** (changed, Special Force part): a Special Force player touching a dropped shield, a weapon box with a shield and an armoury shield **keeps it** (was: refused); new rows: touching a dropped AWP, Scout, AR-10, Dragunov, AUG A3 and a weapon box holding one keeps nothing (`TFGHOST pickup refused`), and `give weapon_awp` / `tf_test_give weapon_awp` on him gives nothing.
  - **`vipkit`** (changed): the VIP **carries** the shield in a Ghost match on as_ (was: none); "the VIP touching a shield keeps nothing" stays (the VIP refuses every world pick-up, P15ba.3).
  - new **`sfsniper`**: a Special Force human with an AWP + Glock 18 + flashbang profile spawns twice on the same map: the first spawn removes the AWP and prints the note once (chat line count 1, `note=1`), the second spawn removes it with `note=0`; the second human client gets no note; on a Default match the AWP is kept.
  - new **`sfbots`**: 10 respawns of every Special Force bot in a Ghost match: no primary of the five classes in any `TFBOT loadout` line, no shield (`ShieldCarrier` false); a dropped AWP 3 m from a Special Force bot is never chosen as a pick-up target (`TFBOT pickup` lines).
- **Evidence (manual):** Ghost on de_, cs_ (with hostages: the H55 frag rule still holds) and as_; a Default match with an AWP and a shield on the same map unchanged (AC7); screenshots of the note and of a Special Force human with the shield on de_; a real-build smoke run.

### Existing tests that must change (direct consequences of Q7 / Q13, ordered by the description's AC8)

| Test | Change | Decision |
|---|---|---|
| `client/tf_ghost_selftest.cpp` `TestSpecialForceMayCarry` | shield yes; sniper and marksman no | Q7, Q13 |
| `client/tf_ghost_selftest.cpp` `TestFilterSpecialForceLoadout` | clears a sniper / marksman Primary, keeps the shield | Q7, Q13 |
| `client/tf_ghost_selftest.cpp` `TestShieldPickupPerTeam` (Special Force row) | the Special Force may take a shield | Q7 |
| `client/tf_ghost_selftest.cpp` `TestVipKitInGhost` | the shield row stays in a Ghost match | Q7 (P15cg.4 D4.6 reversed) |
| `server/tf_ghost_test.cpp` stages `pickup` (Special Force part), `vipkit` | shield kept, snipers refused, VIP keeps his shield | Q7, Q13, Q14 |

## Files to create / change (PrimeXT)

- Change: `game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}` (Special Force branch of `ApplyLoadout`, `WeaponBanned`, note flags, `OnMapStart` / `OnDisconnect` call sites in `server/client.cpp` or the ghost match reset), `server/bot/tf_bot_loadout_run.cpp` (log rename), `server/tf_ghost_test.cpp`, `client/tf_ghost_selftest.cpp`, `TACTICAL_FORCE.md` (Ghost: "Special Force weapons in Ghost (P15cu.4)", P15cg.4 marked replaced).
- `hl`: `evidence.md`, small images, the gitlink. The FGD is untouched (no new weapon).

## Done when

Tests pass, the evidence shows AC1-AC8, clean x64 real and test builds, a real-build smoke run, PR merged, tag and gitlink bumped.

## Status

**Ready** once 50 is merged. The test changes above are the ones the approved description orders (AC8: "the self-tests that pinned 'no shield for Special Force in Ghost' are changed as a direct consequence of Q7 (listed in the PR)"); the `TestVipKitInGhost` / `vipkit` change follows from the same Q7 answer ("as in every other game play") and is listed in the PR for the human.
