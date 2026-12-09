# P15as.3: the knife in every loadout and at spawn (melee unlocked in the catalogue and the menu), SP and MP: architecture design

- **Task:** P15as.3 (`plans/2026-12-07_2026-12-11/p15as3-knife-loadout-spawn/`). Feature: F15as.3 (P15as melee weapons).
  Goal: `../p15as-melee-knife/goal.md` (approved 2026-12-09; Q12 and Q14 answered).
- **Depends on:** P15as.1 (the knife, `tf_melee::kAutoSelectWeight`). Independent of P15as.2 (may run in parallel). Builds on the merged P15aq.1-P15aq.3
  (server equip, profiles menu, B change).
- **Branches:** fork `tf/p15as3-knife-loadout` from the latest `tf-base-N`; hl `features/p15as3-knife-loadout` (gitlink, wiring text). The menu screen
  is in PrimeXT `menu/` (no `redplane/mainui_cpp` change).
- **Status: READY** (after P15as.1). The existing tests that change (section 6.2) are the "melee locked" checks the human confirmed in Q12 (a) and the
  expectations that follow from Q12 (b) / (c) and Q14 (every loadout and every bot has the knife).
- **Author:** architect agent, 2026-12-09. No production code.

## 0. Decisions and open points

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Where the "always a melee weapon" rule lives | Three layers, each safe on its own: the **profile** fills an empty Melee slot with the knife (new and old data), the **menu** offers no Remove for the Melee row, the **server** fills a missing / rejected melee entry with the knife before it equips (old clients, hand-edited data, no profile at all). | architect |
| D2 | The spawn selection | `Equip` puts in hand the given loadout item with the **highest HL auto-switch weight** (`ItemInfo::iWeight`), ties in slot order, else the kept C4. Today's order (primary 20-75 > secondary 5-7 > grenades 2) is unchanged and the knife ranks by its weight, the same number `GetNextBestWeapon` uses after a drop or the last grenade. So **O2 is one constant** (`tf_melee::kAutoSelectWeight`, P15as.1) for spawn, drop and last grenade alike. | architect |
| D3 | An unknown stored melee name in a profile | Kept in the file (the P15aq rule "unknown names are kept"), shown as "Unknown: ..." in the menu, left out of the wire, so the server gives the knife. Only an **empty** Melee slot is filled with the knife in the profile. | architect |
| D4 | Bots with the knife before P15as.4 | Bots carry the knife (Q14); until P15as.4 a bot never attacks with a melee weapon (it never slashes the air). | architect |
| **O2 (open, human; from P15as.1)** | **Knife rank** | Assumed primary > secondary > knife > grenades (weight 4). With the knife always given, an empty loadout in bomb defuse puts the **knife** in hand and keeps the C4 carried (today the C4 is put in hand); the knife (4) also ranks above the C4 (3) after a drop. | **human** |

## 1. Goal

Every loadout always holds a melee weapon (today the knife) in its Melee slot, new and saved profiles alike; every human spawn, new game, bomb-defuse round
re-equip and B change gives it with the rest of the loadout, a bot gets it with the HK USP, and a player who runs out of other weapons ends on it; SP and
MP alike.

## 2. Database, API, environment

- **Database changes:** none. The profile file `loadouts.json` keeps format 1: an empty `"melee": ""` is read as the knife and written back as
  `"weapon_knife"` on the next save (no migration step, no format bump; an older build reads `weapon_knife` as an unknown name it keeps).
- **API changes:** none. The wire `_tfl` keeps version 1: its melee field now carries `knife` instead of being always empty. An older server rejects it
  as `melee-locked` and still equips the rest (P15aq behaviour, the description's edge case).
- **Environment variables:** none new (`TF_LOADOUT_DIR` for every evidence run).

## 3. Design

### 3.1 Catalogue (`game_shared/tf_loadout_choice.{h,cpp}`)

- New row: `{ "weapon_knife", "knife", Slot::Melee, "Knife" }`.
- `ParseWire`: the Melee-slot special case is removed; the melee field is validated like every other field (unknown, wrong slot, not choosable).
  `Reject::MeleeLocked` and its name are removed (`RejectName` keeps the other four).
- New:

```cpp
constexpr const char *kDefaultMeleeClassname = "weapon_knife";
const Choice *DefaultMelee( void );			// the catalogue row of kDefaultMeleeClassname; never nullptr in a build with the knife
bool FillDefaultMelee( Loadout &l );			// slot[Melee] empty -> DefaultMelee(); returns true when it filled
bool IsMeleeChoice( const char *classname );		// a catalogue row in Slot::Melee
```

### 3.2 Profiles (`game_shared/tf_loadout_profile.{h,cpp}`, client and menu)

```cpp
bool EnsureMelee( Loadout &l );		// slot[Melee] empty -> kDefaultMeleeClassname; an unknown name is kept (D3); returns true when it changed
int EnsureMeleeAll( Store &s );		// every loadout of every profile; returns how many slots it filled
```

- `ParseJson` calls `EnsureMeleeAll` after reading (old data gets the knife; the report gains `int filledMelee`, logged by the client:
  `TFLOADOUT profile melee-filled=<n>`); `CreateProfile` fills its 3 loadouts.
- `ClearSlot( s, l, Slot::Melee )` returns **false** and changes nothing (the Melee slot is never emptied). `PlaceWeapon` of a melee choice replaces
  the slot as today.
- `WireForSelected` therefore always carries the knife (or the chosen melee weapon).

### 3.3 Menu (`menu/tf_loadout_menu.cpp`)

- The Melee row is no longer locked: drawn like the other rows, showing the stored melee weapon ("Knife").
- **No Remove button for the Melee row** (`m_rowRemove[Melee]` never shown); `OnRemove( Melee )` refuses with the status "A loadout always has a melee
  weapon".
- The Melee filter shows the knife card (the "No melee weapon is available yet." note goes; "Nothing to show." stays for a genuinely empty filter).
- The no-profile text: "Create a profile to start.\nWithout one you play with the knife only." / "No profile.\nYou play with the knife only."
- The in-game (read-only, P15aq.3) screen shows the knife in the Melee row. `StateLine` (the test hook) is unchanged in format.

### 3.4 Server equip (`server/tf_loadout_server.cpp`)

- **Effective loadout:** `Equip` works on a copy of `st.parsed.loadout` passed through `FillDefaultMelee`; when it filled, it logs
  `TFLOADOUT melee-default player=<idx> why=<empty|rejected|malformed>` (no chat notice: nothing went wrong for the player). A malformed wire still gives
  the knife (Q12 (c), the description's "unreadable data" edge case); the existing "could not read your loadout" notice stays.
- **Give order:** Primary, Secondary, **Melee**, Explosive, Flash. The NQ-1 rule extends to the Melee slot: a map item that fills it (a map's
  `game_player_equip` giving `weapon_knife`) is replaced (removed, never dropped).
- **Select (D2):** among the given loadout items, the highest `ItemInfoArray[id].iWeight`, ties in slot order; else the kept C4. A small pure helper
  makes it testable:

```cpp
// tf_loadout_choice (pure): index of the slot to put in hand, -1 = none; weights[s] < 0 = nothing given in slot s
int PickInHand( const int weights[kSlotCount] );	// highest weight, ties -> the lower slot index
```

- The `TFLOADOUT equip` line's `given=` lists the knife; `active=` shows what is in hand.
- `Strip` is unchanged (it removes the knife like any item; `CPlayerBaseMelee::Holster` ends a slash or stab with no damage).

### 3.5 Bots

- `tf_loadout::DefaultLoadout` (bots only) gains `{ "weapon_knife", nullptr, 0 }`; `TF_GiveDefaultLoadout` skips the ammo top-up when `ammoName` is
  null. `GiveRolledPrimary` strips only HUD slot 1, so the knife stays; a bomb-defuse survivor bot keeps what it carries (unchanged).
- `game_shared/bot/tf_bot_combat.h`: `kClassMelee = 9`; `RateWeapon` accepts class 9 with a row `{ 0, 0, 0 }` (a bot never prefers the knife over a
  gun; P15as.4 refines); `server/bot/tf_bot_brain.cpp` `FightStep`: `canAim` is false for `kClassMelee` (D4).

### 3.6 Running out of other weapons

Nothing new: `CGameRules::GetNextBestWeapon` (one implementation for SP and MP since P14z) picks the deployable item with the highest weight, so dropping
the primary selects the secondary (5-7) and dropping the secondary then selects the knife (4); `TF_RetireGrenadeWeapon` (the last grenade thrown) uses
the same function. A self-test and the evidence pin it.

## 4. Files to create / change

Fork: `game_shared/tf_loadout_choice.{h,cpp}`, `game_shared/tf_loadout_profile.{h,cpp}`, `game_shared/weapons/tf_loadout.cpp` (bot default),
`server/tf_loadout_server.cpp`, `server/player.cpp` (`TF_GiveDefaultLoadout` null ammo), `menu/tf_loadout_menu.cpp`, `client/tf_loadout_client.cpp`
(log the filled count), `game_shared/bot/tf_bot_combat.{h,cpp}`, `server/bot/tf_bot_brain.cpp`, `client/tf_loadout_selftest.cpp`,
`client/tf_weapons_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_loadout_test.cpp`, `TACTICAL_FORCE.md`.
hl: `CLAUDE.md` + the three agent wiring blocks (section 7), plan, evidence.

## 5. Contract

Section 3.1 (`kDefaultMeleeClassname`, `DefaultMelee`, `FillDefaultMelee`, `IsMeleeChoice`, `PickInHand`; `Reject::MeleeLocked` removed), 3.2
(`EnsureMelee`, `EnsureMeleeAll`, `LoadReport::filledMelee`, `ClearSlot( Melee )` false), 3.4 (effective loadout, give order, select), 3.5
(`kClassMelee`, `RateWeapon` row).

## 6. Tests to define

### 6.1 New (test build only)

**`client/tf_loadout_selftest.cpp`:**
- `TestMeleeCatalogue`: the knife row exists, in Slot::Melee only; `ParseWire( "1,,,knife,," )` accepts it; `knife` in the primary / secondary /
  explosive / flash field -> `WrongSlot`; `ak47` in the melee field -> `WrongSlot`; `c4` in the melee field -> `NotChoosable`; an unknown token ->
  `Unknown`; `DefaultMelee()` is the knife; `FillDefaultMelee` fills only an empty slot; `IsMeleeChoice`; every registry `WeaponClass::Melee` row
  (not dev) has a catalogue row in Slot::Melee (`TestLoadoutCatalogueCoversRegistry` already covers "has a row"; this adds "in the Melee slot").
- `TestMeleeProfile`: a new profile has the knife in its 3 loadouts; an old JSON with `"melee": ""` and with no melee key reads as the knife
  (`filledMelee` counts them), the rest unchanged; an unknown melee name is kept; `ClearSlot( Melee )` false and unchanged; `PlaceWeapon( knife )`
  places it in Melee; `WireForSelected` carries `knife`; the round trip `ToJson` -> `ParseJson` keeps it.
- `TestPickInHand`: { primary 25, secondary 5, melee 4, explosive 2, flash 2 } -> primary; no primary -> secondary; only melee + grenades -> melee;
  only grenades -> explosive (tie broken by slot order); all < 0 -> -1; a melee weight of 8 (the O2 alternative) beats the secondary.

**`client/tf_weapons_selftest.cpp`:** `TestDefaultLoadoutKnife`: the bot default holds the USP and the knife (null ammo name).

**`client/tf_bot_selftest.cpp`:** `RateWeapon( kClassMelee, d )` 0 for every band; class 10 -> 0 (out of range).

**`server/tf_loadout_test.cpp`, new stages of `tf_test_loadout`** (SP and MP):
- `knife-full`: a full loadout plus the knife: all given, the primary in hand, `TFLOADOUT equip given=` lists the knife.
- `knife-only`: the wire `1,,,knife,,`: the knife only, in hand.
- `knife-missing`: the wire `1,ak47,,,,` (an old client): the knife is added (`melee-default why=empty`), the AK-47 in hand.
- `knife-rejected`: the wire `1,,,ak47,,` and `1,,,zzz,,`: the knife given, the reject logged, no crash.
- `knife-malformed`: a malformed wire: the knife only, in hand.
- `knife-dropchain`: a loadout AK-47 + USP + M61: drop the AK-47 (USP in hand), drop the USP (knife in hand, not the M61), throw nothing; a second run
  with only the M61 and the knife: throw the last M61 -> the knife in hand.
- `knife-respawn`: carrying picked-up weapons, respawn: stripped (no boxes), the loadout and the knife.
- `knife-bot` (MP): a bot spawns with the USP and the knife; after `GiveRolledPrimary` it still has the knife.

### 6.2 Existing tests that change (confirmed by the human, Q12 (a)-(c), Q14)

| Test | Change | Why |
|---|---|---|
| `TestLoadoutCatalogue` (`tf_loadout_selftest.cpp`, line 78) | per-slot counts 14 / 3 / **1** / 1 / 1 | the knife row (Q12 (a)) |
| `TestLoadoutWireParse` (line 135) | "anything in the melee field is refused" becomes "the knife in the melee field is accepted; a non-melee token there is wrong-slot" | Q12 (a): melee unlocked |
| `RejectName` checks (line 153) | no `melee-locked` | the reject is removed |
| filter test (line 289) | All **20**, Melee **1** | the knife row |
| profile JSON test (line 207) | the empty melee reads as `weapon_knife` | Q12 (b): every loadout has the knife |
| `TestLoadoutAndPaths` and the reserve test (`tf_weapons_selftest.cpp`, lines 252 and 1793) | `DefaultLoadout` count 2 (USP, knife); the USP checks keep `items[0]` | Q14: bots carry the knife |
| `tf_test_loadout` stages (`server/tf_loadout_test.cpp`) | the test's `ItemCount` helper counts items **outside the Melee slot** and every stage also checks that exactly one knife is carried; stages whose meaning changes: `empty` and `change-empty` (the knife only, in hand, instead of nothing), `reject` and `malformed` (no gun, the knife), `c4` with an empty loadout (the knife in hand, the C4 carried, O2), `bot` (the bot also has the knife) | Q12 (b) / (c), Q14, O2 |
| menu `StateLine` expectations in the P15aq.2 / P15aq.3 evidence scripts (if any assert `Locked (none yet)` or `removeShown`) | the Melee row shows "Knife", its Remove is hidden | Q12 (a) |

Not BLOCKED: the human confirmed these changes in Q12 and Q14.

### 6.3 Evidence (test build, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

- A scratch `loadouts.json` with an **old** profile (empty melee) and a new profile; the client log shows `melee-filled`, the file after a save holds
  `weapon_knife`.
- Menu screenshots: the Melee row "Knife" with no Remove, the Melee filter showing the knife card; the in-game B screen's Melee row.
- SP and MP (listen server `+maxplayers 4` with a bot) on `de_dust2_cz` (a map without the fy_ / aim_ prefix, so the result does not depend on
  P15as.5): the stages of 6.1 and the changed P15aq stages, all `ok`.
- Real-build smoke run: a spawn with the knife plus the loadout, the menu's Melee row, the `TFLOADOUT equip` line, no `Host_Error`.

## 7. Wiring text to change (CLAUDE.md and the three agent wiring blocks, identical)

In "New weapon -> add a loadout catalogue row (P15aq.1)": "A human spawns with his chosen loadout (**the knife only** when he has none), a bot with the
default (HK USP **and the knife**)", and add: "Every loadout always holds a melee weapon (the knife by default, P15as.3): the profile fills an empty Melee
slot, the menu has no Remove for it, the server gives the knife when the melee entry is missing or rejected."

## 8. Done when

Fork PR merged and tagged, hl gitlink bumped; both builds compile; the self-tests of 6.1 and the changed tests of 6.2 pass; the SP and MP evidence of
6.3 (including an old saved profile, a knife-only loadout, a full loadout plus the knife, a respawn while carrying picked-up weapons, the drop chain
ending on the knife, a bot with the knife) is attached; the real-build smoke run is clean; `TACTICAL_FORCE.md`, CLAUDE.md and the wiring blocks updated.
