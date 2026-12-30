# P15cu.3 Ghost equipment - armour, no shield - architecture design

- **Task:** 50, P15cu.3, feature F33 (`features.md` section P15cu). Goal Q7 (ghosts never have a shield), Q8 (ghost armour), Q9 (ghost bots: the ordinary bot armour rule). Overrides P15cf.6 (ghost shield, Armor slot cleared) and the shield part of P15cj.1 (70 % ghost-bot shield, the Back / Front approach styles).
- **Depends on:** none.
- **Shares files with:** 51 (`game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}`, `client/tf_ghost_selftest.cpp`, `server/tf_ghost_test.cpp`: **51 is built on top of this task**), 52 (`tf_ghost_rules.{h,cpp}`, `client/tf_ghost_selftest.cpp`: small separate hunks, merge one at a time), 53 (the ghost bot files: 53 starts from this task's removal of the shield styles), 54 (`server/tf_loadout_server.cpp` `Equip`: one line each; 54 rebases on 50 / 51 or the other way, trivially).
- **Needed by:** 51, 53, 56.
- **Code read:** PrimeXT `tf-base-451`: `game_shared/tf_ghost_rules.{h,cpp}` (`GhostMayCarry`, `ShieldAllowedOn`, `FilterLoadout`, `GhostShieldCount`, `kGhostShieldShare`), `server/tf_ghost_server.{h,cpp}` (`ApplyLoadout`, `WeaponBanned` with the `DevGrantScope` bypass, `ShieldAllowed`, `LogPickupRefused`), `server/tf_loadout_server.cpp` (`Equip`: map rule, ghost filter, zombie, VIP ban, `Give`, `ApplyArmour( ArmorOf( eff ))`), `server/bot/tf_bot_manager.{h,cpp}` (`GiveBotArmour` ghost branch, `GiveBotKit` ghost branch, `AssignGhostShieldCarriers`, `g_ghostCarrier`, `GhostShieldCountNow`, `GhostShieldCarriers`, `ShieldPickupOk` ghost branch), `server/bot/tf_bot_loadout_run.cpp` (`GiveGhostShieldKit`, `RemoveGhostShield`, `LogGhostEquip`), `server/bot/tf_bot.h` (`GhostRebel::style`), `game_shared/bot/tf_bot_ghost.{h,cpp}` (`GhostShieldStyle`, `GhostShieldStyleFor`, `NextGhostApproach`, `GhostApproachStep::ShieldFront / ShieldBack`, `kGhostShieldDropM`), `server/bot/tf_bot_ghost_run.cpp` (the style use, `kBackLatch`, `kBackHold`), `server/bot/tf_bot_perception.cpp` (the two ghost shield lines), `server/tf_ghost_test.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp`, `client/tf_ghost_selftest.cpp`, `client/tf_bot_selftest.cpp`.
- **Scope:** multiplayer only (a Ghost match exists only in multiplayer; single-player resolves `ghost` to classic).
- **Branches:** PrimeXT `tf/p15cu3-ghost-armour`; `hl` `features/p15cu3-ghost-armour`.

## Goal

A ghost (human or bot, every Ghost map) never holds a shield and wears the armour of his loadout (humans) or of the ordinary bot rule (bots), with the same armour model as everybody.

## Design decisions

| # | Decision |
|---|---|
| D3.1 | **The ghost kit:** `FilterLoadout` keeps Melee, Flash (its count) and **Armor**; clears Primary (any, the shield included, on every map), Secondary and Explosive. The C4 is not a loadout item (kept by the bomb code as today). No refund, no message (Q7). |
| D3.2 | **The shield is never a ghost's:** `GhostMayCarry( weaponClass, isFrag )` loses its `shieldAllowed` argument and answers false for `WeaponClass::Shield` (also every gun, the frag and the tools, as today). `tf_ghost_server::WeaponBanned` checks the ghost shield ban **before** the test-build `DevGrantScope` bypass, so no path gives a ghost a shield in a Ghost match: loadout, touch, weapon box, armoury, `give`, `tf_test_give` (AC2). Every other ghost ban keeps the bypass (the evidence runs still give a ghost other items). `ShieldAllowedOn` and `tf_ghost_server::ShieldAllowed` are removed (no caller is left once the 70 % draw goes; the as_ shield ban of P15ba.4 is a separate rule, `tf_vip_rules`). |
| D3.3 | **Ghost armour, humans:** `Equip` already applies `ApplyArmour( ArmorOf( eff ))` after the filters, so keeping the Armor slot is the whole change; the `TFGHOST equip` line prints `armour=<none|kevlar|kevlar-helmet>` instead of `armour=0`. Armour has no effect on speed, opacity, shadow or footsteps (none of those read the armour today; AC6 measures it). |
| D3.4 | **Ghost armour, bots (Q9):** `GiveBotArmour` loses its ghost branch: the ordinary rule `tf_bot::RollBotArmor` (hard and expert always, easy and normal 70 %, kind rolled). Its log line gains `ghost=<0|1>`. |
| D3.5 | **Ghost bots have no shield (P15cj.1 shield part removed):** `GiveBotKit` ghost branch: the knife, the flashbangs (`kGhostBotFlashbangs`), the armour; no shield draw, no shield kit. Removed: `tf_ghost_rules::kGhostShieldShare`, `GhostShieldCount`; `tf_bot_manager::AssignGhostShieldCarriers`, `g_ghostCarrier`, `GhostShieldCountNow`, `GhostShieldCarriers`, the ghost branch of `ShieldPickupOk` (a ghost bot never wants a shield: `ShieldPickupOk` returns false for a ghost); `CTfBot::GiveGhostShieldKit`, `RemoveGhostShield`; the `TFGHOST bot-shield` line. `LogGhostEquip` prints `TFGHOST bot-equip slot= flash= armour=<kind> trait= why=` (no `shield=`, no `style=`). |
| D3.6 | **The shield approach styles go (P15cj.1):** `tf_bot::GhostShieldStyle`, `GhostShieldStyleFor`, `GhostShieldStyleName`, `kGhostShieldDropM`, the approach steps `ShieldFront` / `ShieldBack`, `GhostApproachIn::style`, `GhostRebel::style`, `backTarget` / `backUntil` / `backLatchUntil` and the constants `kBackLatch`, `kBackHold` of `tf_bot_ghost_run.cpp`. `NextGhostApproach` keeps its other rows in the same order: the flash wait -> Flash; P15cl.4 guess-blind charge; a flashbang not thrown within `kGhostFlashM` -> Flash; `attackSafe` -> Charge; else Stalk. The log fields `style=` disappear from `TFBOT ghost-attack`, `ghost-flash`, `ghost-approach`. Task 53 then adds the new approach (from behind, the shield holder's uncovered side). |
| D3.7 | **Unchanged:** the flashbang part of P15cj.1 (ghost bots carry flashbangs), the concussion immunity, the Special Force side (task 51 changes it), every other game play, the shield's lighting fix (P15cg.6). |

## Database changes

None.

## API changes

None.

## Environment variables

None.

## Contract

```cpp
// game_shared/tf_ghost_rules.h
bool GhostMayCarry( int weaponClass, bool isFragGrenade );	// Melee, a non-frag grenade (the flashbang) and Equipment (the C4) yes; Shield, every gun class, the frag, the tools no
int FilterLoadout( tf_loadout_choice::Loadout &l );		// keeps Melee, Flash (count) and Armor; clears Primary, Secondary, Explosive (slot and count); returns the filled slots cleared
// removed: ShieldAllowedOn, kGhostShieldShare, GhostShieldCount

// server/tf_ghost_server.h
// ApplyLoadout: as before for a Rebel of a Ghost match (FilterLoadout); logs "TFGHOST equip player=<n> kept=<classes> removed=<classes> armour=<none|kevlar|kevlar-helmet>"
// WeaponBanned: a ghost and WeaponClass::Shield -> true before the DevGrantScope bypass; the rest as before
// removed: ShieldAllowed

// game_shared/bot/tf_bot_ghost.h
enum class GhostApproachStep : unsigned char { Stalk = 0, Flash, Charge };
struct GhostApproachIn { bool hasFlash, flashDone, flashWaiting; float distU; bool attackSafe, targetAware; bool guessBlind = false; };
GhostApproachStep NextGhostApproach( const GhostApproachIn &in );
const char *GhostApproachStepName( GhostApproachStep s );	// "stalk" "flash" "charge"
// removed: GhostShieldStyle, GhostShieldStyleFor, GhostShieldStyleName, kGhostShieldDropM

// server/bot/tf_bot.h: removed GiveGhostShieldKit, RemoveGhostShield, GhostRebel::style and the back-shield fields; LogGhostEquip kept (new fields)
// server/bot/tf_bot_manager.h: removed GhostShieldCountNow, GhostShieldCarriers
```

## Tests to define

- `client/tf_ghost_selftest.cpp`:
  - **`TestGhostMayCarry`** (changed): the shield row is now false in every case ("a ghost never carries a shield"); the knife, flashbang, C4 yes; M61 no; every gun row of the registry no.
  - **`TestFilterLoadout`** (changed): a full profile (AK-47, USP, M61, flashbangs x3, Kevlar + Helmet) -> AK-47, USP, M61 cleared (3), the knife, the 3 flashbangs and the **armour stay**; a shield Primary is cleared (de_, cs_, as_ alike: the function has no map input any more); only a shield and Kevlar -> the shield cleared, Kevlar kept; an empty loadout stays empty.
  - **`TestShieldPickupPerTeam`** (changed, Rebel half): a Rebel is refused the shield on de_, cs_ and as_. (Its Special Force half is changed by task 51.)
  - **`TestGhostShieldCount`**: deleted (the rule is removed).
- `client/tf_bot_selftest.cpp`:
  - **`TestGhostShieldStyle`**: deleted (and its call in the test list).
  - **`TestGhostApproach`** (changed): the rows that test `ShieldFront`, `ShieldBack` and the 4 m drop are removed; the remaining rows keep their expectations with no style field; the constants check drops `kGhostShieldDropM`.
  - **`TestGhostApproachGuessBlind`** (changed): the `GhostShieldStyle::Front` initialisers become the style-free struct; "beyond 15 m -> the old order (front shield)" becomes "beyond 15 m -> the old order (Stalk)".
- `server/tf_ghost_test.cpp` (`tf_test_ghost`):
  - **`equip`** (changed): a Rebel whose profile holds the shield spawns without it on de_ and cs_ (was: kept); a Rebel with Kevlar + Helmet spawns with armour 100 and the helmet (was: armour 0); a profile with no armour gives none.
  - **`pickup`** (changed, Rebel part): a Rebel touching a dropped shield, a weapon box with a shield and an armoury shield keeps nothing (was: takes it on de_ / cs_); new: `give weapon_ballisticshield` and `tf_test_give` on a ghost give nothing (`TFGHOST pickup refused` line).
  - **`botshield`** (changed): "70 % of the Rebel bots carry the shield" becomes "no Rebel bot carries a shield after 3 round starts and after a mid-round bot add"; and every ghost bot's `TFBOT armor ... ghost=1` line shows the ordinary rule.
  - new **`armour <n>`**: `n` (default 20) respawns of a normal-difficulty ghost bot: the share with armour lies within 50-90 % (AC5), hard / expert always armoured; and an armoured ghost's run speed (250 u/s with `tf_dev_ghost_drive`), opacity log and footstep rule equal the unarmoured values (AC6).
- `server/bot/tf_bot_ghost_rebel_test.cpp` (`tf_test_ghostrebel`): stage **`shield`** removed; checks **`shieldfront`** and **`shieldback`** removed; stage **`trait`** loses its `style=` part (the trait check stays).
- **Evidence (manual):** Ghost matches on a de_, a cs_ and an as_ map with a human Rebel (shield + Kevlar + Helmet profile) and bots: the `TFGHOST equip` and `TFBOT armor ... ghost=1` lines, a screenshot of the ghost HUD armour; damage checks of AC6 (`tf_test_ghost` damage helpers: bullet, knife 90 %, blast 98 %, flashbang immune); a real-build smoke run.

### Existing tests that must change (direct consequences of Q7 / Q8 / Q9; confirmed by the human's approval of the goal, listed again in the PR)

| Test | Change | Decision |
|---|---|---|
| `client/tf_ghost_selftest.cpp` `TestGhostMayCarry` | the shield is never allowed for a ghost | Q7 |
| `client/tf_ghost_selftest.cpp` `TestFilterLoadout` | the shield cleared on every map; the Armor slot kept | Q7, Q8 |
| `client/tf_ghost_selftest.cpp` `TestShieldPickupPerTeam` (Rebel rows) | a Rebel is refused the shield everywhere | Q7 |
| `client/tf_ghost_selftest.cpp` `TestGhostShieldCount` | deleted | Q7 (P15cj.1 70 % removed) |
| `client/tf_bot_selftest.cpp` `TestGhostShieldStyle` | deleted | Q7 (styles removed) |
| `client/tf_bot_selftest.cpp` `TestGhostApproach`, `TestGhostApproachGuessBlind` | the shield rows removed / changed to style-free | Q7 |
| `server/tf_ghost_test.cpp` stages `equip`, `pickup` (Rebel part), `botshield` | shield refused, armour kept, no bot shield | Q7, Q8, Q9 |
| `server/bot/tf_bot_ghost_rebel_test.cpp` stage `shield`, checks `shieldfront`, `shieldback`, the `style=` part of `trait` | removed | Q7 |

## Files to create / change (PrimeXT)

- Change: `game_shared/tf_ghost_rules.{h,cpp}`, `server/tf_ghost_server.{h,cpp}`, `server/bot/tf_bot_manager.{h,cpp}`, `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot.h`, `server/bot/tf_bot_ghost_run.cpp`, `server/bot/tf_bot_perception.cpp`, `game_shared/bot/tf_bot_ghost.{h,cpp}`, `server/tf_vip_server.h` (a stale comment), `server/tf_ghost_test.cpp`, `server/bot/tf_bot_ghost_rebel_test.cpp`, `client/tf_ghost_selftest.cpp`, `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md` (Ghost: "Ghost equipment (P15cu.3)", the P15cf.6 and P15cj.1 shield statements marked replaced).
- `hl`: `evidence.md` and small images, the gitlink.

## Done when

The changed and new tests pass, the evidence shows AC1-AC7 on de_, cs_ and as_ Ghost maps, clean x64 real and test builds, a real-build smoke run, PR merged, `tf-base-N+1` tagged, gitlink bumped.

## Status

**Ready.** The existing-test changes above are the ones the approved description itself orders (AC7: "the Ghost and loadout self-tests are updated only where they pinned the shield for ghosts or the cleared Armor slot (listed in the PR as direct consequences of Q7 / Q8)"), so no separate confirmation is needed; the PR lists them again. Start first in the Ghost lane.
