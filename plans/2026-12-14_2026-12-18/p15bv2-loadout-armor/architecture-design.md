# P15bv.2: Loadout armour: Kevlar and Kevlar + Helmet: architecture design

- **Task:** P15bv.2 (`plans/2026-12-14_2026-12-18/p15bv2-loadout-armor/`). Feature: F15bv.2.
- **Depends on:** P15bv.1 (the scrolling catalogue and its `kCardW`; the sixth filter tab needs the narrower filter row of D8).
- **Branches:** fork `tf/p15bv2-loadout-armor` from the latest `tf-base-N`, PR into `master`, tag `tf-base-N+1`; hl `features/p15bv2-loadout-armor` (gitlink, plan, evidence). No mainui, engine or content change.
- **Status: CONFIRMED 2026-12-16** (the human answered "use the defaults": the self-test changes of 6.2 are approved; Q-VIP: the VIP armour includes a helmet; Q-USE: as designed; Q-BOT replaced, see below). Formerly: BLOCKED, awaiting human confirmation of the existing self-tests that must change (section 6.2) and of the open questions Q-VIP, Q-BOT, Q-USE (architect defaults are written in; the task can start on them if the human accepts the defaults).
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

A loadout has one Armor slot holding nothing, Kevlar or Kevlar + Helmet; a human spawns with armour 100 when it holds one, and the server records whether that armour has a helmet.

## 2. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | A sixth loadout slot | `Slot::Armor` is appended to `tf_loadout_choice::Slot` (index 5, `kSlotCount` 5 -> 6). `SlotName` "armor", `SlotLabel` "Armor". Using a slot (not a separate field) reuses the catalogue, `PlaceWeapon` (one per slot = "one of them, not both"), `ClearSlot`, `LoadoutMarks`, the profile JSON loop, the wire loop, the as_ ban marks and the dev `remove armor` action unchanged. |
| D2 | Catalogue rows | Two rows, CS entity names as class names (they are not weapons, never in the weapon registry): `{ "item_kevlar", "kevlar", Slot::Armor, "Kevlar" }`, `{ "item_assaultsuit", "assaultsuit", Slot::Armor, "Kevlar + Helmet" }`. Token rule: a weapon's class is `weapon_<token>`, an armour item's `item_<token>`. |
| D3 | Armour kind | New pure `enum class ArmorKind : unsigned char { None = 0, Kevlar, KevlarHelmet }`; `ArmorKind ArmorOf( const Loadout & )`; `constexpr int kSpawnArmour = 100;`. `ArmorKindName`: "none", "kevlar", "kevlar-helmet". |
| D4 | Wire v2 | `kWireVersion` 1 -> 2. v2 = 7 fields: `2,<primary>,<secondary>,<melee>,<explosive>,<flash>,<armor>` (armor token or empty). `ParseWire` accepts v1 (exactly 6 fields, armour empty) and v2 (exactly 7); any other version -> `Malformed::Version`, a wrong field count for the version -> `Malformed::Fields`. A token in the Armor field that is not an Armor row: `WrongSlot` if it is another catalogue row, else `Unknown` (never `NotChoosable`: no armour is in the registry). `BuildWire` always writes v2. Longest v2 wire: `2,ballisticshield,coltpython,knife,m61,flashbang,assaultsuit` = 60 <= `kMaxWireLength` 63 (unchanged; pinned by a new check). |
| D5 | Profile file | `format` stays 1. The loadout object gains the key `"armor"` (written by the existing `FieldName` loop; empty string = none). A file without it reads as no armour. An older build reading a new file ignores the key (it would drop it on its next save; accepted, same as an unknown weapon class today). `RelocateMisplacedAll` moves an armour stored in a weapon slot into `armor` (generic code, no change). |
| D6 | Server give | `tf_loadout_server::Give` skips `Slot::Armor` in its item loop (it is not an item). `Equip` then calls the new `ApplyArmour( pl, ArmorOf( eff ))`: `pev->armorvalue = min( kSpawnArmour, ArmourCap() )` and `m_iTfArmorKind = kind` for Kevlar / KevlarHelmet; `armorvalue = 0`, `m_iTfArmorKind = None` for None. The `TFLOADOUT equip` line gains ` armor=<kind> armour=<value>`. `PickInHand` gets weight -1 for the Armor slot (never put in hand). |
| D7 | Map rule, VIP, bots | `tf_map_loadout::SlotGiven( MeleeOnly, Slot::Armor )` = true (human: armour on every map prefix incl. fy_ / aim_). `tf_vip_rules::BannedChoice` does not ban armour (not in `kBannedPrimaries`; the human banned shields, sniper rifles and explosive grenades only). The VIP keeps `EquipKit` (armour 200; Q-VIP: is it a helmet?). Bots keep `TF_GiveDefaultLoadout` (no armour, Q-BOT). |
| D8 | Menu: Equipment tab | `Filter::Equipment` appended (`kFilterCount` 5 -> 6), label "Equipment", matches `Slot::Armor`; "All" matches everything (today's rule). Card kind text "Armor". Six filter buttons: `kFilterX` 428, `kFilterW` 88, `kFilterGap` 6 (428 + 6 x 88 + 5 x 6 = 986 < 1000); judged on a screenshot. The catalogue scrolls (P15bv.1). |
| D9 | Menu: left panel | One more row, "Armor", for the selected loadout: the item name or "Empty", Remove pre-join (shown when filled; it is not the Melee slot, so Remove is allowed). New layout of the left panel (virtual 1024 x 768; final values judged on screenshots, P15az.3 in-game look kept): weapon rows `kRowH` 56, `kRowStep` 62 (y 164, 226, 288); grenade cells `kGrenY` 352, `kGrenH` 96; Armor row `kArmorY` 456, `kArmorH` 40, one line (title left, name, Remove right); y 504 to 528 is reserved for the points bar of P15bv.5 (empty until then); the in-game lines move down: `kInUseY` 536 (h 24), `kStateY` 562 (h 30), `kUseY` 598 (h 36), `kHintY` 640 (h 44, ends 684 < 690). The arrays `m_rowBg / m_rowKind / m_rowName / m_rowRemove / m_rowText / m_rowBanned` already have `kSlotCount` entries; the geometry switch in `_Init` gains the Armor case. |
| D10 | Use now (B) | `Apply` re-equips through `Equip`, so D6 runs: armour set exactly as at a spawn (Q-USE default). |
| D11 | Player state | New `CBasePlayer` member `int m_iTfArmorKind` (saved in the player's save table, `FIELD_INTEGER`, so a single-player save keeps the helmet), reset to `None` in `CBasePlayer::Spawn` next to `armorvalue = 0`. P15bv.3 reads it and clears it when the armour reaches 0. |

## 3. Contract

`game_shared/tf_loadout_choice.h` (changed / new; everything else unchanged):

```
enum class Slot : unsigned char { Primary = 0, Secondary, Melee, Explosive, Flash, Armor };
constexpr int kSlotCount = 6;
constexpr int kWireVersion = 2;			// BuildWire writes it; ParseWire reads 1 and 2
constexpr int kMinWireVersion = 1;
int WireFieldCount( int version );		// 1 -> 6, 2 -> 7, else 0
enum class Filter : unsigned char { All = 0, Primary, Secondary, Melee, Grenade, Equipment };
constexpr int kFilterCount = 6;
enum class ArmorKind : unsigned char { None = 0, Kevlar, KevlarHelmet };
constexpr int kSpawnArmour = 100;
ArmorKind ArmorOf( const Loadout &l );		// from slot[Armor]: item_kevlar -> Kevlar, item_assaultsuit -> KevlarHelmet, else None
ArmorKind ArmorKindOfClassname( const char *classname );
const char *ArmorKindName( ArmorKind k );	// "none", "kevlar", "kevlar-helmet"; "" out of range
bool IsArmorChoice( const char *classname );	// a catalogue row in Slot::Armor
```

`server/tf_loadout_server.h`: `void ApplyArmour( CBasePlayer *pl, tf_loadout_choice::ArmorKind k );`.
`server/player.h`: `int m_iTfArmorKind;	// P15bv.2: tf_loadout_choice::ArmorKind of the armour worn (None when armorvalue is 0)`.
`game_shared/weapons/tf_map_loadout.cpp`: `SlotGiven( MeleeOnly, s )` = `s == Melee || s == Armor`.

## 4. Database / API / Environment variables

None (no database, no HTTP API, no new cvar or environment variable; evidence runs keep `TF_LOADOUT_DIR`).

## 5. SP / MP

One code path: both rules classes call `tf_loadout_server::PlayerSpawn` -> `Equip` -> `ApplyArmour`. The evidence covers SP and MP, a loadout with armour and a weapon set (the non-trivial case), and fy_ (melee only + armour).

## 6. Tests to define

### 6.1 New tests

`client/tf_loadout_selftest.cpp`:
- `TestLoadoutArmorCatalogue()`: two Armor rows; `item_kevlar` / `kevlar` / "Kevlar", `item_assaultsuit` / `assaultsuit` / "Kevlar + Helmet"; neither is in the weapon registry; `IsArmorChoice` true for both, false for `weapon_ak47`, nullptr, ""; `ArmorKindOfClassname` and `ArmorKindName` for all three kinds and out of range; `MatchesFilter( Equipment )` exactly the two rows; `FilterLabel( Equipment )` "Equipment"; `SlotName( Armor )` "armor", `SlotLabel( Armor )` "Armor".
- `TestLoadoutArmorWire()`: v2 parse of a full wire with `kevlar` and with `assaultsuit`; v1 6-field wire still parses (armour None); v2 with 6 fields and v1 with 7 fields -> `Fields`; version 3 -> `Version`; `ak47` in the Armor field -> `WrongSlot`, `xyz` -> `Unknown`, `kevlar` in the Primary field -> `WrongSlot`; `BuildWire` round trip with each armour; the longest v2 wire (D4) has length 60 and `<= kMaxWireLength`.
- `TestLoadoutArmorProfile()`: JSON with `"armor":"item_assaultsuit"` reads and writes back; JSON without the key reads as empty; `PlaceWeapon( item_kevlar )` then `PlaceWeapon( item_assaultsuit )` leaves only the helmet in `armor` (one of them, not both); `ClearSlot( Armor )` empties it; `LoadoutMarks` for armour; `WireForSelected` ends with `,assaultsuit`.
- `TestMapRule` gains: `SlotGiven( MeleeOnly, Armor )` true; `Apply( MeleeOnly )` keeps the armour.

`server/tf_loadout_test.cpp` (`tf_test_loadout <client#> <stage>`), new stages:
- `armor-kevlar`: wire `2,ak47,hkusp,knife,,,kevlar` -> armorvalue 100, kind Kevlar, the AK-47 in hand.
- `armor-helmet`: `...,assaultsuit` -> 100, KevlarHelmet.
- `armor-none`: `...,` -> 0, None; and a v1 wire -> 0, None.
- `armor-melee-map`: with `tf_dev_melee_only 1`: knife only and armour 100.
- `armor-use-now`: Apply from a Kevlar loadout to a no-armour one and back (D10).
- `armor-vip` (in the VIP test file or here): the VIP's kit armour stays 200.
Each logs `TFLOADOUT armor-test stage=<s> armour=<v> kind=<k> pass=<0|1>`.

### 6.2 Existing tests that must change (BLOCKED until the human confirms)

| Test | Why |
|---|---|
| `TestLoadoutCatalogue` (client) | count 27 -> 29; `per[]` gains the Armor slot (2); the token rule becomes "weapon_ or item_ + token"; the registry check exempts Armor rows; the slot-name checks add Armor. |
| `TestLoadoutFilter` | `kFilterCount` 6; All 29; Equipment 2; label check adds "Equipment". |
| `TestLoadoutWireRoundTrip`, `TestLoadoutProfileJson`, `TestLoadoutProfileOps`, `TestLoadoutMenuModelFlow`, `TestMeleeProfile` | every expected `WireForSelected` / `BuildWire` string goes from `1,...` (6 fields) to `2,...,` (7 fields, trailing empty armour). |
| `TestLoadoutFullCarry` | loops the catalogue through the weapon registry: Armor rows are skipped. |
| `TestPickInHand` | the weight arrays get a sixth element (-1); the expected picks are unchanged. |
| `TestMapRule` | its loop asserted `SlotGiven( MeleeOnly, s ) == ( s == Melee )`; now Melee or Armor. |
| `server/tf_loadout_test.cpp` stages that compare a printed wire or `equipped` string | expected strings gain the v2 armour field (the v1 inputs they send still parse). |
| `server/tf_vip_test.cpp` (2 wire literals) | only if they compare a built wire; inputs stay valid. |

### 6.3 Evidence (test build, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat`)

Self-tests green; the stages of 6.1 in **SP** (`+map` a de_ map) and **MP** (listen server `+maxplayers 4`, `tf_mode classic`, one bot); screenshots: the Equipment tab, the Armor row with "Kevlar + Helmet" in loadout 1 and the mark on the card, the HUD showing AC 100 after spawn in SP and MP, fy_dust_c11 knife + AC 100. Real build: SP and MP smoke (spawn with armour, no `Host_Error`).

## 7. Files to change

| File | Change |
|---|---|
| `game/primext/game_shared/tf_loadout_choice.{h,cpp}` | D1 to D4, D8 filter |
| `game/primext/game_shared/tf_loadout_profile.cpp` | none expected (generic slot loop); verify `ParseJson` reads the new key through `FieldName` |
| `game/primext/game_shared/weapons/tf_map_loadout.cpp` | D7 |
| `game/primext/server/tf_loadout_server.{h,cpp}` | D6, D10, log line |
| `game/primext/server/player.{h,cpp}` | D11 member, reset, save field |
| `game/primext/menu/tf_menu_style.h`, `menu/tf_loadout_menu.{h,cpp}` | D8, D9 |
| `game/primext/client/tf_loadout_selftest.cpp`, `server/tf_loadout_test.cpp` | 6.1, 6.2 |
| `game/primext/TACTICAL_FORCE.md` | the loadout section: Armor slot, wire v2 |
| `plans/2026-12-14_2026-12-18/p15bv2-loadout-armor/implementation-plan.md` | the developer's plan |

## 8. Done when

Clean x64 real and test builds; new and changed self-tests pass; SP and MP evidence and the real-build smoke runs are in the PR; fork PR merged and tagged; hl PR bumps the gitlink.

## 9. Resolved questions (human, 2026-12-16)

- **Q-VIP:** the VIP's 200 armour includes a helmet (P15bv.3 sets `m_iTfArmorKind = KevlarHelmet` in `EquipKit`).
- **Q-USE:** "Use now" (B) sets armour exactly as a spawn does (100 with an armour item, 0 without): as D10.
- **Q-BOT (replaced by the human's later rule):** D7 "bots get no armour" is replaced: hard and expert bots always spawn with armour 100; easy and normal bots with a 70 % chance per spawn (`tf_bot::kBotEasyArmorChance`); the kind is Kevlar or Kevlar + Helmet by a fair coin (`kBotHelmetChance` 0.5), rolled at each bot spawn and round start (`GiveBotKit`, so it varies round to round; the pure helper `tf_bot::RollBotArmor( difficulty, chanceRoll, kindRoll )`, self-test `TestBotArmorRoll`). The VIP bot keeps its fixed kit. Bots are multiplayer only: the single-player / multiplayer parity exception for bots applies. Log `TFBOT armor slot= difficulty= kind= armour= why=`; server stage `tf_test_loadout <client#> armor-bots`.
- **Existing self-test changes of 6.2:** approved.
