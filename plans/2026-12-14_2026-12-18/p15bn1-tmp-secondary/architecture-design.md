# P15bn.1: the TMP moves to the Secondary slot (machine pistol): architecture design

- **Task:** P15bn.1 (`plans/2026-12-14_2026-12-18/p15bn1-tmp-secondary/`). Feature: F15bn.1 (not yet in `features.md`; the description is a draft written at the main session's request).
- **Depends on:** **P15bl.1** (the Five-seveN) only for the HUD position (Five-seveN 4, TMP 5) and the self-test counts below, which assume the Five-seveN merged first; if this task merges first, the TMP still takes position 5 and the developer re-counts. Builds on done work: P15aw (the TMP), P11d / P11j (one weapon per slot, `TF_CountItemsInSlot`, `DecideGive`), P13e (back weapon = the HUD slot 0 weapon), P15aq.1 (catalogue, profiles), P15o phase D (bot primary pool), P15ba.4 (as_ ban by class).
- **Branches:** fork `tf/p15bn1-tmp-secondary` from the latest `tf-base-N` (after P15bl.1's tag if it merged first); hl `features/p15bn1-tmp-secondary` (gitlink, `weapon_tmp.json`, README, plan, evidence).
- **Status: READY.** The human answered every question and approved the self-test changes of section 7.2 on 2026-12-16 (section 10). Q4 was answered against the default: bots may spawn with the TMP as their secondary (D10, section 3a).
- **Author:** architect agent, 2026-12-16. No production code.

## 1. What decides a weapon's slot today (read at `tf-base-246`)

| Mechanism | Keyed on | TMP today | Consequence of the move |
|---|---|---|---|
| HUD bucket, key, one-per-slot pick-up / give / drop (`TF_CountItemsInSlot`, `tf_loadout::DecideGive`, `CanCarry`), the loadout server's HUD-slot check (`tf_loadout_test.cpp:415`) | `ItemInfo::iSlot` (`GetItemInfo`) | `iSlot 0`, position 17 | `iSlot 1`: the TMP shares the Secondary slot's rule: **max 1 secondary** (`kRules` Secondary maxItems 1). A player carries the TMP **or** a pistol, never both (Q1). |
| Server item list index | `iItemSlot()` | 1 | 2 (as every pistol) |
| Back weapon (`CBasePlayer::TF_BackWeaponId`, P13e) | `iSlot == 0` | drawn on the back while not in hand | never drawn on the back (automatic) |
| Weapon in hand at spawn (`tf_loadout_choice::PickInHand`) and the next-best weapon after a drop (`GetNextBestWeapon`) | `ItemInfo::iWeight` | 25 (CS `TMP_WEIGHT`, a primary's) | **must drop below every primary** (lowest primary: M3 / XM1014 / AR-10 / Dragunov / shield 20), else a player with an M3 + TMP would spawn holding the TMP: **D3** |
| Loadout catalogue / menu / profile validation | `tf_loadout_choice` row `Slot::` | `Slot::Primary` | `Slot::Secondary`; a stored profile with the TMP in its Primary slot is now `wrong-slot` (Q2) |
| Bot primary pool (`BuildPool`, server) and its client mirror (`RegistryPool`), bot pick-up (`ShouldPickUp` refuses `kClassPistol`), bot class table (`tf_bot_loadout` "every primary in exactly one class") | registry `WeaponClass` | `SubmachineGun` -> rolled as a sub-machine-gunner primary | must leave the pool (a bot would otherwise get it as its "primary" and lose the USP): **D2** |
| Catalogue invariant (`TestLoadoutCatalogue`: "a pistol is a secondary, ... the rest primary"), back-row guard (`TestBackWeapon`: "every non-pistol registry weapon has a placement row") | registry `WeaponClass` | SubmachineGun | satisfied by D2 with no test change |
| as_ ban (`tf_vip_rules::BannedWeapon`) | class | allowed | allowed (Pistol is allowed; `TestVipBanRegistry` keeps `weapon_tmp` in its allowed list) |
| Third-person hold | `holdExt` "onehanded" (the SMG class set has no hip member, so the deploy extension wins: `tf_player_anim::Resolve`) | onehanded | unchanged (Pistol has no set either) |
| Muzzle flash sprite scale (`tf_muzzle_flash::kClassScales`) | class | 0.30 (SMG) | 0.20 (pistol) with D2 (Q3) |
| Occlusion flash radius (`tf_occlusion`, by id) | id 40 | 30 (SMG row) | unchanged (it is still a loud SMG-calibre gun; the row is by id) |
| NPC weapons, `tf_npc_loadout` | class + `SpecFor` | not an NPC weapon | unchanged |
| Armoury item 1, FGD, sprites, sounds, model, ammo (9 mm shared with the Glock 17 and the MP5), chamber, modes, ballistics row, accuracy profile, sustained accuracy, weight in kg (speed) | id / tables | - | **unchanged** |

## 2. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Slot / HUD | `GetItemInfo`: `iSlot 1` (key 2), **`iPosition 5`** (USP 0, Colt Python 1, Glock 17 2, Desert Eagle 3, Five-seveN 4); `iItemSlot()` 2. Primary position 17 is left free. |
| D2 | Weapon class | Registry `WeaponClass::SubmachineGun` -> **`WeaponClass::Pistol`** (the TMP is a machine pistol; in this code base "Pistol" is the class of every Secondary-slot gun). This alone removes it from the bot primary pool and from bot pick-ups, keeps the catalogue and back-row invariants, and keeps the as_ rule. Alternative (not chosen): keep SubmachineGun and re-key four places (bot pool, bot pick-up, two self-test invariants) on the HUD slot. |
| D3 | Auto-select weight | `TMP_WEIGHT` 25 -> **7** (comment: [architect] below every primary (20-30) so the primary stays the spawn / next-best weapon; above the knife 4 and the grenades 2; the Desert Eagle's 7). The CS value 25 is a primary's weight. |
| D4 | Bots: primaries | Remove `{ WEAPON_TMP, BotClass::SubMachineGunner }` from `tf_bot_loadout.cpp` `kTable` (the table holds primaries only). Sub-machine gunners keep MP7, MP5, P90, MAC-10, UMP-45. A bot never rolls the TMP as a primary. |
| D10 | Bots: secondary (human, Q4 b) | Bots **may spawn with the TMP as their secondary**. The HK USP stays the default bot pistol (P15bl.1 F2); the bot secondary pool is exactly **{ HK USP, TMP }** (the Five-seveN, Glock 17, Colt Python and Desert Eagle are not bot secondaries). At each bot spawn loadout a roll picks the TMP with chance `tf_bot::kTmpSecondaryChance` = **0.25**, else the USP stays. Section 3a. |
| D5 | Catalogue | `tf_loadout_choice.cpp`: the `weapon_tmp` row moves from the Primary group to the end of the Secondary group (after the Five-seveN), `Slot::Secondary`, token `tmp`, display "TMP" unchanged. |
| D6 | Stored profiles (Q2) | **Human (Q2 a):** on reading `loadouts.json` (`tf_loadout_profile`), a stored weapon whose catalogue slot is not the slot it is stored in moves to its catalogue slot, replacing what is there; the slot it left becomes empty (for the TMP: Primary empty, Secondary = TMP). Counted in `LoadReport` (`movedSlots`) and saved back on the next save. New `int RelocateMisplacedAll( Store &s )` beside `EnsureMeleeAll`, called first in the read path. A wire / server that still receives `tmp` in the primary field keeps today's `wrong-slot` rejection (logged). |
| D7 | Back data file | `content/tactical-force/data/weapons/weapon_tmp.json`: the `backWeapon` block is **removed** (never drawn); the `ground` row stays unchanged. `TestBackWeapon` no longer requires it (Pistol). |
| D8 | SP / MP | All changes are in shared tables and contexts; pick-up / drop / give go through the shared slot rule in both rules classes. Evidence covers both, including the multi-item cases (Q1). |
| D9 | Docs | `TACTICAL_FORCE.md` TMP section ("Secondary slot position 5, class pistol (machine pistol), weight 7"), the slot lists of the Galil / MP5 notes that cite "17 TMP"; `README.md:201`. |

## 3. Contract

| Where | Change |
|---|---|
| `game_shared/weapons/tmp.h` | header comment: "Secondary slot (key 2, position 5), a machine pistol (P15bn.1)"; `#define TMP_WEIGHT 7 // [architect] P15bn.1 ...`; `int iItemSlot() override { return 2; }	// server item-list index = HUD slot + 1 (Secondary, P15bn.1)` |
| `game_shared/weapons/tmp.cpp` | `GetItemInfo`: `p->iSlot = 1; p->iPosition = 5;` with the position comment |
| `game_shared/weapons/tf_weapon_registry.cpp:58` | `WeaponClass::Pistol` (comment "P15bn.1: a machine pistol in the Secondary slot") |
| `game_shared/tf_loadout_choice.cpp` | row moved, `Slot::Secondary` |
| `game_shared/bot/tf_bot_loadout.cpp` | TMP removed from `kTable`; `#include "weapons/tmp.h"` removed if unused |
| `game_shared/tf_loadout_profile.{h,cpp}` | `int RelocateMisplacedAll( Store &s );	// P15bn.1: a stored weapon in a slot that is not its catalogue slot moves there (replacing); unknown names stay`; `LoadReport::movedSlots`; called in the read path before `EnsureMeleeAll` |
| `content/tactical-force/data/weapons/weapon_tmp.json` | `backWeapon` removed |
| `TACTICAL_FORCE.md`, `README.md` | D9 |

### 3a. Bot secondary (D10)

| Where | Change |
|---|---|
| `game_shared/bot/tf_bot_loadout.{h,cpp}` | `constexpr float kTmpSecondaryChance = 0.25f;	// P15bn.1 (human 2026-12-16): a bot may spawn with the TMP instead of the HK USP` and the pure `int RollSecondary( float roll );	// roll in [0,1): < kTmpSecondaryChance -> WEAPON_TMP, else WEAPON_HKUSP; NaN or out of range clamped (the Clamp01 rule): NaN -> HK USP` |
| `server/bot/tf_bot_loadout_run.cpp` | new `void CTfBot::GiveRolledSecondary( CBasePlayer *pl, const char *why );` with the same skips as `GiveRolledPrimary` (dead, the VIP kit, a melee-only fy_ / aim_ map, logged `skipped why=...`). Roll = `tf_bot_secondary_roll` when >= 0 (test build only, the `tf_bot_lowammo_roll` pattern), else `RANDOM_FLOAT( 0, 0.9999 )`. USP rolled: nothing changes. TMP rolled: the HUD-slot-2 items (the USP) are removed **without a drop** (the primary-strip loop with `iSlot != 1`), `GiveNamedItem( "weapon_tmp" )`, the reserve-init bit of its ammo cleared (P15t: the reserve top-up gives its magazines), the active weapon is **not** changed (the primary or the shield stays in hand). Log: `TFBOT loadout-secondary slot=<i> roll=<r> weapon=<class> stripped=<class|none> why=<why>`. |
| `server/bot/tf_bot.h` | the declaration; `extern cvar_t tf_bot_secondary_roll` (test build, registered with the other bot test cvars) |
| `server/bot/tf_bot_manager.cpp` (the spawn-loadout function around `:195-214`) | `b->GiveRolledSecondary( pl, why );` called for every bot loadout **before** the shield / primary branch, so it applies to shield carriers (their pistol is the secondary they keep) and to rolled primaries alike; not gated by `tf_bot_random_primary` |
| unchanged | `ShouldPickUp` still refuses pistols (a bot never picks up a TMP or swaps its pistol on the ground); `RateWeapon` rates the TMP as a pistol (the bot uses it when the primary is not usable, as the USP); `tf_bot_ammo` treats the pistol class as tap-fire, so a bot fires the TMP in short taps (accepted, no change); the VIP bot keeps its fixed kit |

No change: `tf_armoury`, FGD (item 1 stays `weapon_tmp (CS TMP) [TF]`), `tf_ballistics`, `tf_accuracy`, `tf_carry`, `tf_occlusion`, `tf_vip_rules`, sounds, models, import script.

## 4. Database / API / environment

None.

## 5. Behaviour after the change

- Loadout menu: the TMP is listed under Secondary; choosing it replaces the pistol; it can be combined with any primary (for example AK-47 + TMP, MP5 + TMP sharing the 9 mm reserve).
- Spawn: primary in hand when one is carried, else the TMP (weight 7 > knife 4).
- Key 2 selects the TMP; HUD bucket 2 shows it at position 5.
- Pick-up: a TMP on the floor or in armoury item 1 while carrying a pistol follows the slot rule (refused, the item stays) in SP and MP; while carrying a primary it is picked up into the secondary slot.
- Drop (G) of the TMP with a primary carried selects the primary (`GetNextBestWeapon`, weight); dropping the primary with the TMP carried selects the TMP.
- On death in MP it drops in the secondary order (primary first, OQ-P7).
- Never drawn on the back; bots never roll it as a primary or pick it up from the ground, but about one bot spawn in four gets it as the secondary instead of the HK USP (D10); on as_ maps it stays allowed; on fy_ / aim_ maps melee-only as before.

## 6. Risks

- **Saved single-player games** made before the change hold a TMP in the old item-list index 1; after loading, the TMP may sit in the primary list until dropped (development saves only; no migration designed).
- A human's existing profile with the TMP as Primary: handled by D6 (or Q2 alternatives).

## 7. Tests

### 7.1 New / extended

| Test | Covers |
|---|---|
| `TestTMP` (`client/tf_weapons_selftest.cpp`, extended) | registry class Pistol; `GetItemInfo` slot 1, position 5, weight 7, `iItemSlot() 2`; catalogue `tmp` in `Slot::Secondary`; `ClassForPrimary( WEAPON_TMP )` not found; not in the bot pool; `HasOwnPlacement( WEAPON_TMP, 0 )` false and a ground row present; `PickInHand` with weights { M3 20, TMP 7, knife 4 } -> Primary; still allowed on as_ |
| `TestHudSlotPositionsUnique` (new, `client/tf_weapons_selftest.cpp`) | no two registry weapons share (`iSlot`, `iPosition`) in either build (would catch a Five-seveN / TMP clash) |
| `TestProfileRelocate` (new, `client/tf_loadout_selftest.cpp`) | `RelocateMisplacedAll`: TMP stored as Primary with USP Secondary -> Primary empty, Secondary TMP, count 1; TMP already Secondary -> unchanged, 0; unknown name in Primary kept; Melee slot never touched; two loadouts in two profiles both fixed; an empty store -> 0 |
| `tf_test_loadout` server checks (existing command) | HUD slot of every catalogue row equals its catalogue slot (automatic, covers the TMP) |
| bot | `TestBotLoadout` covers the smaller primary pool (see 7.2) |
| `TestBotSecondaryRoll` (new, `client/tf_bot_selftest.cpp`) | `kTmpSecondaryChance == 0.25`; `RollSecondary( 0 )` and `( 0.2499 )` -> TMP; `( 0.25 )`, `( 0.9999 )` -> HK USP (boundary); `( -1 )` -> TMP (clamped to 0); `( 2 )` -> HK USP (clamped); NaN -> HK USP; every result is a catalogue `Slot::Secondary` row and never the Five-seveN, Glock 17, Colt Python or Desert Eagle |
| `tf_test_bot_secondary` (new server test command, test build, `server/bot/tf_bot_loadout_run.cpp`) | MP with at least one living non-VIP bot on a normal map: `tf_bot_secondary_roll 0` + respawn loadout -> the bot carries the TMP, no USP, no weaponbox was created, the primary stays active; `tf_bot_secondary_roll 0.9` -> the USP, no TMP; on a melee-only map -> `skipped why=melee-only-map`; prints passed / failed counts |

### 7.2 Existing tests that must change (approved by the human 2026-12-16; lines at `tf-base-246`)

| File:line | Today | After | Why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:2285` | `TMP_WEIGHT == 25` | `== 7` | D3 |
| `client/tf_weapons_selftest.cpp:2294-2297` (registry row) | `WeaponClass::SubmachineGun`, message "SubmachineGun" | `WeaponClass::Pistol`, "Pistol (machine pistol)" | D2 |
| `client/tf_weapons_selftest.cpp:2323` | `iSlot == 0 && iPosition == 17 && iWeight == 25 && iItemSlot() == 1` | `iSlot == 1 && iPosition == 5 && iWeight == 7 && iItemSlot() == 2` | D1, D3 |
| `client/tf_trigger_selftest.cpp:3232-3233` | `iSlot == 0 && iPosition == 17 && iWeight == 25`, "slot 0 (primary), position 17 ... weight 25" | slot 1, position 5, weight 7, "slot 1 (secondary)" | D1, D3 |
| `client/tf_trigger_selftest.cpp:3236-3237` | `iItemSlot() == 1`, "item slot 1" | `== 2`, "item slot 2" | D1 |
| `client/tf_loadout_selftest.cpp:80`, `:294` (after P15bl.1: Primary 19 / Secondary 5) | Primary 19, Secondary 5 | Primary **18**, Secondary **6**; total unchanged (27) | D5 |
| `client/tf_bot_selftest.cpp:1211` | `pool.count == 18` | `== 17` | D2 / D4 |
| `client/tf_bot_selftest.cpp:1226` | Sub-machine gunner = MP7, P90, MAC-10, **TMP**, UMP-45 | the TMP removed from the check and the message; a new check that the TMP is in no class | D4 |
| `client/tf_weapons_selftest.cpp` `TestBackWeapon` / `TestWeaponDataFiles` / `TestLoadoutCatalogue` / `TestVipBanRegistry` | - | **unchanged** (they key on class; D2 keeps them true) | - |

If a further test pins the TMP as a primary (grep `WEAPON_TMP`, `weapon_tmp`, `"tmp"`), stop and report it rather than change it.

### 7.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch)

1. Self-tests green; `tf_test_loadout` 0 failures.
2. **SP** `de_dust2_cz`, scratch profile Primary `m3`, Secondary `tmp`: spawn with the M3 in hand (weight rule), key 2 selects the TMP; HUD bucket screenshot (TMP in bucket 2 after the Five-seveN); third person: the TMP is **not** on the back while the M3 is in hand and the M3 is on the back while the TMP is in hand; drop the TMP (G) -> M3 selected; `give weapon_hkusp` refused while the TMP is carried (slot full) and the reverse (TMP armoury item 1 refused while the USP is carried); drop the M3 -> TMP selected.
3. **MP** `+maxplayers 4` with a second client and bots: the same on the host; the client sees the M3 on the host's back, not the TMP; 3 minutes of bots (`tf_mode classic`, `tf_bot_quota 6`): no `TFBOT loadout ... weapon=weapon_tmp` primary line and no bot pick-up of a TMP; `TFBOT loadout-secondary` lines show both `weapon=weapon_hkusp` and `weapon=weapon_tmp` (expected about 1 in 4; at least one, else force with `tf_bot_secondary_roll 0`); a screenshot of a bot firing the TMP after its primary ran dry (or `tf_test_give`-emptied); `tf_test_bot_secondary` 0 failures.
4. **Profile migration:** a scratch `loadouts.json` with `"primary": "weapon_tmp"` -> after the menu loads it, Primary empty and Secondary TMP; the file saved back.
5. `as_oilrig` non-VIP keeps the TMP at spawn; `fy_dust_c11` melee only.
6. Real-build smoke run SP and MP.

## 8. Files to create / change

Fork: `game_shared/weapons/tmp.{h,cpp}`, `game_shared/weapons/tf_weapon_registry.cpp`, `game_shared/tf_loadout_choice.cpp`, `game_shared/bot/tf_bot_loadout.{h,cpp}`, `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot.h`, `server/bot/tf_bot_manager.cpp`, `game_shared/tf_loadout_profile.{h,cpp}`, `TACTICAL_FORCE.md`, the self-test files of section 7. hl: `content/tactical-force/data/weapons/weapon_tmp.json`, `README.md`, the gitlink, this plan and its evidence.

## 9. Done when

The TMP is a Secondary-slot weapon (key 2, position 5) in SP and MP, chosen from the Secondary list, combined with any primary, never on the back, never the spawn weapon when a primary is carried, never rolled as a primary or picked up by bots, given to about one bot spawn in four as the secondary instead of the HK USP, with its handling unchanged; existing profiles migrate per Q2; self-tests and test commands pass; test and real builds succeed; evidence in `evidence/`.

## 10. Decisions of the human (2026-12-16, relayed by the coordinator)

| # | Question | Decision |
|---|---|---|
| Q1 | TMP and a pistol together? | **(a)** one weapon per slot: the TMP replaces the pistol; a primary + the TMP is allowed |
| Q2 | Saved loadouts with the TMP as Primary | **(a)** moved to Secondary on reading, replacing the stored pistol; Primary empty (D6) |
| Q3 | Muzzle flash size | **(a)** the pistol-size flash (0.20) is accepted; no override row |
| Q4 | Bots | **(b), against the default:** bots may spawn with the TMP as their secondary. Reconciled with P15bl.1 F2 (bots keep the HK USP as their default pistol): the bot secondary pool is { HK USP, TMP }, the TMP at 25 %, the Five-seveN and other pistols are never bot secondaries (D10, section 3a). The 25 % is an architect default the human did not name; it is one constant (`tf_bot::kTmpSecondaryChance`) if he wants another value. |
| T5 | Existing self-test changes of 7.2 | **Approved** |
