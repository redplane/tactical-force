# P15cu.7 Ammo packs by calibre - architecture design

- **Task:** 54, P15cu.7, feature F37 (`features.md` section P15cu). Goal Q16-Q24, Q19a, Q21a. Overrides P15cr.3 (extra magazines per Primary / Secondary, priced by gun kind; profile keys `primaryMags` / `secondaryMags`; wire v4 as the way to buy). P15cr.2 (the free spare magazines at spawn) stays.
- **Human confirmations (2026-12-30, relayed by the coordinator, verbatim "1. Yes 2. Yes"):** (1) a player spawns with his bought pack rounds on fy_ / aim_ maps too (still only the melee weapon); (2) the VIP carries his bought pack rounds on top of his fixed kit. Both are settled and designed as rules; each sits in one isolated pure rule (`tf_ammo_packs::GivenAtSpawn`) so it stays a one-line change if ever revisited.
- **Depends on:** none (the menu is task 55).
- **Shares files with:** 50 and 51 (`server/tf_loadout_server.cpp` `Equip`, `server/tf_vip_server.cpp` `EquipKit`): one-line hunks each, no overlap. **Merge order: 50 -> 51 -> 54** when they are ready together; if 54 is ready first it merges first and 50 / 51 rebase (trivial).
- **Needed by:** 55, 56.
- **Code read:** PrimeXT `tf-base-451`: `game_shared/weapons/tf_magazines.{h,cpp}` (rows, `SpareAtSpawn`, `ExtraCost`, `ExtraCostFor`, `SpareText`, `kMaxReserve` 999), `game_shared/weapons/tf_ammo.{h,cpp}` (the 12 non-grenade TF ammo types and their names), `game_shared/tf_loadout_choice.{h,cpp}` (`Loadout::extraMags`, `kWireVersion` 4, `kBaseWireVersion` 3, `WireFieldCount`, `ParseWire`, `BuildWire`, `LoadoutCost`, `SlotCost`, `Validate`, `kMaxWireLength` 79), `game_shared/tf_loadout_profile.{h,cpp}` (`Loadout::mags`, `primaryMags` / `secondaryMags` JSON keys, `StepExtraMags`, `TryPlace` / `PlaceWeapon` / `ClearSlot` resetting the magazines), `server/tf_loadout_server.{h,cpp}` (`Equip`: `Strip` zeroes every ammo, `BeginEquip`, the map rule, ghost / zombie / VIP filters, `Give` -> `TopUpReserve( extraMags )`, the `TFMAG extra` line; `ApplyHostagePenalty`: zeroes a removed gun's ammo type unless a kept gun shares it), `server/tf_magazines_server.{h,cpp}` (`GiveSpare`, `BeforeNewGun`: the first gun of a type the loadout did not give raises the limit, `OnGunRemoved`, `CapFor`, `LogSpawn`), `server/tf_vip_server.cpp` (`EquipKit`), `server/player.cpp` (`PackDeadPlayerItems`: each dropped gun carries its type's reserve, the ammo no gun uses is lost), `server/tf_loadout_test.cpp` (the `mags-*` stages), `client/tf_loadout_selftest.cpp` (the P15cr.2 / P15cr.3 tests), `menu/tf_loadout_menu.cpp` (the magazine cards: task 55).
- **Scope:** single-player and multiplayer alike (the loadout and `Equip` are shared code; SP/MP parity). Bots unchanged (no profile, full reserve).
- **Branches:** PrimeXT `tf/p15cu7-ammo-packs`; `hl` `features/p15cu7-ammo-packs`.

## Goal

A loadout buys ammunition as packs of 12 ammo types at 1 point each; the rounds are carried from the spawn whatever the guns, raise that type's carry limit, feed any gun of the type picked up later, and old profiles and old clients convert their extra magazines to packs.

## Design decisions

| # | Decision |
|---|---|
| D7.1 | **The pack table** (`tf_ammo_packs`, pure, compiled into the client, the server and the menu): 12 rows in a fixed order that is also the wire order (append-only): `338mag` .338 Lapua Magnum 10, `762nato` 7.62 NATO 10, `556nato` 5.56 NATO 30, `762x39` 7.62x39 mm 30, `9mm` 9x19 mm 30, `45acp` .45 ACP 30, `46x30` 4.6x30 mm 30, `57mm` 5.7x28 mm 30, `357sig` .357 SIG 26, `50ae` .50 AE 14, `357mag` .357 Magnum 12, `12gauge` 12-gauge 8; each pack costs 1 point (`kPackCost`); at most 10 packs of a type (`kMaxPacksPerType` = the budget; the budget is the real limit). The display names come from `tf_ammo` (the self-test checks they agree, and that every row names a `tf_ammo` type). |
| D7.2 | **Every gun names its ammo type in `tf_magazines`:** `Row` gains `ammo` (the `tf_ammo` name, e.g. `"556nato"`; the self-test checks it against `ItemInfo::pszAmmo1` of the registry), so the menu (which has no registry) can tell which pack a gun uses. **The rule for every new gun:** its ammo type has a pack row (`TestAmmoPackCoversGuns` fails otherwise; task 56 writes it into `CLAUDE.md`). The P15cr.3 per-kind prices (`ExtraCost`, `ExtraCostFor`) and `SpareText` are removed. |
| D7.3 | **The loadout:** `tf_loadout_choice::Loadout::extraMags[2]` is replaced by `packs[12]` (`tf_ammo_packs::kTypes`). Cost = slots (as today) + grenades x count + armour + **sum of packs x 1** (`LoadoutCost`); `SlotCost` is unchanged (packs are not a slot); `PacksCost` is new. Changing or removing a gun never changes the packs (Q19). |
| D7.4 | **Wire v5:** `5,<6 slot tokens>,<explosive count>,<flash count>,<packs>` = 10 fields; `<packs>` is exactly 12 characters, one per pack type in table order, `0`-`9` or `a` (10). `BuildWire` writes **v3** exactly as before when every pack is 0 (a 0-pack wire stays byte-identical, an old server keeps working with a loadout without packs), else v5. The longest v5 wire is 77 characters (`kMaxWireLength` 79 kept). `ParseWire` reads 1, 2, 3, **4** and 5: a v4 wire's two extra-magazine counts keep their old validation (0..10, digits, no count on an empty or rejected slot -> `Reject::BadCount`) and are then **converted** (D7.5); a bad `<packs>` field (length not 12, a character outside `0-9a`) is `Malformed::Packs` (new), refused like any malformed wire. `kWireVersion` 5, `kBaseWireVersion` 3, `WireFieldCount( 5 )` 10. `game_shared/tf_version.h` is not changed (Q22). |
| D7.5 | **Conversion of old extra magazines (Q22):** for the Primary (index 0) and the Secondary (1) gun, `packs[type of that gun] += ceil( extra x magazine / pack rounds )` (`tf_ammo_packs::PacksForRounds`), capped at `kMaxPacksPerType`; a gun with no pack type (none today) converts to nothing. Examples: AK-47 + 1 -> 1 pack of 7.62x39; HK USP + 2 (24 rounds) -> 1 pack of .45 ACP; P90 + 1 (50) -> 2 packs of 5.7x28; AWP + 1 -> 1 pack of .338. A conversion never raises the cost (an extra magazine cost 1 to 4 points and gives at least one pack of 1 point), so a valid old loadout stays valid. The same function converts an old **profile** (D7.6) and an old **client's** v4 wire on the server (AC9). |
| D7.6 | **The profile** (`loadouts.json`): `Loadout::mags[2]` becomes `packs[12]`; written as `"ammoPacks": { "556nato": 3, ... }` with only the non-zero types, and nothing when every pack is 0. Reading: an entry whose key is not a pack type, or whose value is not an integer 0..10, is dropped (counted in `LoadReport::rejectedPacks`), the rest loads (edge); the old keys `primaryMags` / `secondaryMags` are converted by D7.5 against the loadout's stored Primary / Secondary (`LoadReport::convertedMags`) and are never written again; the client saves the file at once when `convertedMags > 0` (the profile is saved in the new form, AC8). Profile ops: `StepPacks( Store &, int loadout, int type, int delta )` (`Set`, `NoProfile`, `NotPackType`, `OutOfRange` (below 0 or above 10), `OverBudget` ("+" only)); `StepExtraMags` and `CountResult::NotMagSlot` are removed; `PlaceWeapon`, `TryPlace` and `ClearSlot` no longer touch any count but the slot's own. |
| D7.7 | **Spawn (Equip, SP and MP):** after `Give` (the guns with their free spare magazines, P15cr.2), `tf_magazines_server::GivePacks( pl, eff.packs )` adds, per type, `rounds = packs x pack size` to the reserve **and** to the carry limit (`m_tfAmmoLimit`), clamped to `kMaxReserve` 999, records it in a new per-type `m_tfMagBought[]`, and does **not** mark the type as given by the loadout (`m_tfMagLoadoutTypes`), so the first gun of that type picked up later still raises the limit by its own free spare magazines (P15cr.2, Q21: AC5 60 + 60 = 120). Packs are given **whatever the guns**: no gun of the type, a gun removed by the fy_ / aim_ melee-only rule, the hostage weapon rules, the as_ ban or the Ghost rules (D7.8). Humans only (`Limited`): a bot keeps the full reserve and has no profile. The `TFMAG extra` line becomes `TFMAG packs player=<n> list=<type>:<packs>(<rounds>),...`, and `TFMAG spawn` lines are printed for every type the loadout's guns gave **or** packs bought, with `bought=<rounds>` added (AC11). |
| D7.8 | **The two confirmed rules** in one pure function, `tf_ammo_packs::GivenAtSpawn( bool meleeOnlyMap, bool vip )`, returning true for both today (human 2026-12-30 "1. Yes 2. Yes"): `Equip` passes `CurrentMapRule() == MeleeOnly`, `EquipKit` (the VIP) passes `vip = true`; the VIP's fixed kit is given first, then his packs from his parsed profile loadout (`pl->m_tfLoadout.parsed.loadout.packs`). |
| D7.9 | **Pick-up and refill:** unchanged code; `CapFor` already uses the player's limit, which now includes the bought rounds (AC3: an ammo box or a dropped M4A1 refills only up to 150). A picked-up gun brings its own magazine and its weapon box reserve on top (as today), up to the limit (AC5). |
| D7.10 | **Hostage penalty (a rule removing guns at a round start, Q21 "packs are never lost"):** `ApplyHostagePenalty` stops zeroing the ammo type of a removed gun for a limited human: `OnGunRemoved` takes the gun's free spare rounds off the limit (no extra-magazine argument any more) and the reserve is clamped to the new limit, which still holds the bought rounds; a bot keeps today's zeroing. |
| D7.11 | **Death (Q21a):** unchanged: each dropped gun carries its type's reserve (pack rounds included); rounds of a type no carried gun uses are not dropped (no loose box). Survivor (`tfsv` unlimited reserve) and Nemesis rounds: unchanged; their humans get their packs like every spawn. |

## Database changes

None. (The profile file `loadouts.json` is a client file: the change is D7.6; it stays `kFormat` 1, readable by the old reader except the new key, which an old reader ignores.)

## API changes

None (no HTTP API). Game wire: loadout wire v5 (D7.4), v4 still accepted and converted.

## Environment variables

None (`TF_LOADOUT_DIR` already exists and is used by the evidence runs).

## Contract

### 1. `game_shared/weapons/tf_ammo_packs.{h,cpp}` (new; client, server, menu)

```cpp
namespace tf_ammo_packs
{
constexpr int kTypes = 12, kPackCost = 1, kMaxPacksPerType = 10;
struct Row { const char *ammo; const char *displayName; int rounds; };	// ammo = the tf_ammo name ("556nato"); displayName "5.56 NATO"
int Count( void );				// kTypes
const Row &At( int type );			// 0 .. kTypes - 1, the wire order
int IndexOf( const char *ammo );		// -1 unknown / null
int TypeOfGun( const char *classname );		// through tf_magazines::Find( classname )->ammo; -1 for no gun row
int RoundsFor( int type, int packs );		// packs x rounds; 0 out of range
int PacksForRounds( int type, int rounds );	// ceil( rounds / pack rounds ), 0 for rounds <= 0, capped at kMaxPacksPerType
int PacksCost( const int packs[kTypes] );	// sum x kPackCost (a negative entry counts 0)
bool Compatible( int type, const char *primaryClass, const char *secondaryClass );	// a gun of the two slots uses this type (task 55's warning)
int DisplayOrder( const char *primaryClass, const char *secondaryClass, int out[kTypes] );	// the Primary's type, then the Secondary's (if different), then the rest in table order; returns kTypes
int GunRowText( const char *displayName, int spare, int packRounds, char *out, int size );	// "M4A1 - 2 spare magazines + 60 rounds" / "M4A1 - 2 spare magazines" (packRounds 0); length; always terminated
// D7.8 (human 2026-12-30 "1. Yes 2. Yes"): are the bought packs given at this spawn? true for a fy_ / aim_ melee-only map and for the VIP
bool GivenAtSpawn( bool meleeOnlyMap, bool vip );
// D7.4: the 12-character wire token, '0'..'9' then 'a' = 10
int EncodeToken( const int packs[kTypes], char *out, int size );	// 12 or -1 (size < 13 or a value outside 0..10)
bool DecodeToken( const char *tok, int len, int packs[kTypes] );	// false (packs zeroed) when len != 12 or a character is not 0-9 / a
// D7.5: the old extra magazines of one slot's gun -> packs added (capped); returns the packs added
int ConvertExtraMags( const char *gunClass, int extraMags, int packs[kTypes] );
}
```

### 2. `game_shared/weapons/tf_magazines.h`

`struct Row { const char *classname; Kind kind; int magazine; const char *ammo; };` (the 26 rows gain their type); removed: `ExtraCost`, `ExtraCostFor`, `SpareText`.

### 3. `game_shared/tf_loadout_choice.h`

```cpp
constexpr int kWireVersion = 5;		// reads 1..5; 4 = the P15cr.3 extra magazines (converted to packs on reading), 5 = packs
constexpr int kBaseWireVersion = 3;	// written when no pack is bought
constexpr int kPackTypes = 12;		// = tf_ammo_packs::kTypes (static_assert in the .cpp)
constexpr int kMaxExtraMags = 10;	// v4 parse sanity only
struct Loadout { const Choice *slot[kSlotCount]; int count[kSlotCount]; int packs[kPackTypes]; };
enum class Malformed : unsigned char { None = 0, TooLong, Fields, Version, Packs };	// Packs appended
int WireFieldCount( int version );	// 1 -> 6, 2 -> 7, 3 -> 9, 4 -> 11, 5 -> 10, else 0
int LoadoutCost( const Loadout &l );	// slots + grenades x count + PacksCost( packs )
// removed: kMagSlots, MagSlotIndex, Loadout::extraMags
const char *MalformedName( Malformed m );	// adds "packs"
```

### 4. `game_shared/tf_loadout_profile.h`

```cpp
struct Loadout { std::string slot[kSlotCount]; int count[kSlotCount] = {}; int packs[tf_loadout_choice::kPackTypes] = {}; };
struct LoadReport { ...; int convertedMags = 0; int rejectedPacks = 0; };	// appended
enum class CountResult { Set, NoProfile, NotGrenadeSlot, Empty, OutOfRange, OverBudget, NotPackType };	// NotMagSlot -> NotPackType
CountResult StepPacks( Store &s, int loadout, int type, int delta );
// removed: StepExtraMags
```

The profile loaders (`client/tf_loadout_client.cpp`, `menu/tf_loadout_gate.cpp`, `menu/tf_loadout_menu.cpp`: every caller of `LoadFile`) save at once when `report.convertedMags > 0` (one `TFLOADOUT profile converted mags=<n>` line); the menu's loader does the same.

### 5. Server

```cpp
// server/tf_magazines_server.h
int GiveSpare( CBasePlayer *pl, const char *classname );			// the extraMags argument removed
int GivePacks( CBasePlayer *pl, const int packs[tf_ammo_packs::kTypes] );	// D7.7; returns the rounds added; humans only (Limited)
void OnGunRemoved( CBasePlayer *pl, const char *classname );			// the extraMags argument removed; the reserve is clamped to the new limit
int BoughtRounds( const CBasePlayer *pl, int ammoIndex );			// m_tfMagBought (0 for a bot)
// server/player.h: int m_tfMagBought[MAX_AMMO_SLOTS]; (cleared by ResetLimits)
// server/tf_loadout_server.h: void TopUpReserve( CBasePlayer *pl, const char *classname );	// the extraMags argument removed
```

`Equip`: after `Give` (in the same `EquipScope`): `if( tf_ammo_packs::GivenAtSpawn( mapRule == MeleeOnly, false )) GivePacks( pl, eff.packs );`. `EquipKit` (VIP): after the kit, `if( GivenAtSpawn( false, true )) GivePacks( pl, pl->m_tfLoadout.parsed.loadout.packs );`. `ApplyHostagePenalty`: D7.10.

## Tests to define

- `client/tf_loadout_selftest.cpp` (`tf_loadout_selftest`):
  - **`TestAmmoPackTable`** (new, pinned, changed only by the human): exactly the 12 rows of D7.1 in that order with those sizes, cost 1 each; every row's `ammo` is a `tf_ammo` non-grenade type and its display name equals `tf_ammo`'s; `IndexOf` of every name, null, "", "m61" (-1).
  - **`TestAmmoPackCoversGuns`** (new): every gun row of `tf_magazines` has `ammo` equal to the registry's `pszAmmo1` and a pack row (`TypeOfGun >= 0`); every pack type is used by at least one gun.
  - **`TestAmmoPackHelpers`** (new): `RoundsFor`, `PacksForRounds` (24 -> 1, 30 -> 1, 31 -> 2, 0 -> 0, 400 -> 10), `PacksCost` (negatives 0), `Compatible` (M4A1 / 5.56 yes, M4A1 + Glock / 9 mm yes, M4A1 / 7.62x39 no, knife only / every type no), `DisplayOrder` (M4A1 + USP -> 5.56, .45, then the rest in table order; MP5 + Glock -> 9 mm once; null + null -> table order), `GunRowText` (both forms, a small buffer cut and terminated), `GivenAtSpawn` (true, true; true for a normal spawn), `EncodeToken` / `DecodeToken` (round trip with 0 and 10, 11 refused, length 11 / 13 refused, `b` refused), `ConvertExtraMags` (the D7.5 examples, a knife converts to nothing, a cap at 10).
  - **`TestLoadoutPackWire`** (replaces `TestLoadoutMagWire`): a v3 wire parses with no packs; a v5 wire `5,m4a1,hkusp,knife,,,,,003000000000` parses 3 packs of 5.56 (cost 4 + 2 + 3 = 9); `BuildWire` writes v3 for 0 packs and v5 otherwise, round trip; `WireFieldCount( 5 ) == 10`, `kWireVersion == 5`; bad pack fields (11 or 13 chars, `x`, `b`, `-`) -> `Malformed::Packs`; the longest v5 wire is 77 characters; a v4 wire `4,ak47,hkusp,knife,,,,,,1,2` converts to 1 pack of 7.62x39 and 1 pack of .45 (cost 9, valid); the v4 bad-count cases keep their `Reject::BadCount` verdicts.
  - **`TestLoadoutPackCost`** (replaces `TestLoadoutMagCost`): M4A1 (4) + HK USP (2) + 4 packs = 10 valid; 5 packs -> 11 over budget with the "over 10 points" text; the knife stays free; packs with no guns cost their points (a knife-only loadout with 10 packs is valid, 11 is not).
  - **`TestLoadoutPackProfile`** (replaces `TestLoadoutMagProfile`): a file without the key loads 0 packs and writes nothing; `StepPacks` + / - / below 0 / over budget / bad type / bad loadout index; `ammoPacks` round trip; placing another gun or clearing a slot keeps the packs; an old file with `"primary":"weapon_ak47","primaryMags":1` and `"secondary":"weapon_hkusp","secondaryMags":2` loads as 1 pack of 7.62x39 and 1 of .45 (`convertedMags` 2) and `ToJson` writes `ammoPacks` and no `primaryMags`; a hand-edited `"ammoPacks":{"556nato":3,"badtype":2,"9mm":-1,"45acp":"x"}` keeps the 5.56 entry, `rejectedPacks` 3.
  - **`TestMagazineTable`** (changed only by adding the `ammo` column check), **`TestMagazineTableCoversGuns`**, **`TestMagazineSizesAgree`**: unchanged expectations.
- `server/tf_loadout_test.cpp` (`tf_test_loadout`), SP and MP (listen server with bots), stages replacing the P15cr.3 ones:
  - `packs-spawn` (AC3): `5,m4a1,,knife,,,,,003000000000` -> M4A1 30 loaded, reserve and limit 150; an ammo box and a dropped M4A1 refill only to 150; the HUD reserve (the AmmoX value) 150.
  - `packs-shared` (AC4): `5,mp5navy,glock18,knife,,,,,000020000000` -> 9 mm 190 + 60 = 250 / 250.
  - `packs-nogun` (AC5): `5,m4a1,,knife,,,,,000200000000` -> 60 rounds of 7.62x39 (limit 60); a weapon box with an AK-47 (30 loaded, 60 spare) touched -> AK reserve 120, limit 120 (`TFMAG raise`).
  - `packs-cleared <melee|hostage|ghost>` (AC6): an AWP + 2 packs of .338 on a melee-only map (`tf_dev_melee_only 1`), as a Rebel in a hostage round, as Special Force in a Ghost match (needs task 51; `--` skip with the reason before it): no AWP, 20 rounds of .338; a picked-up AWP has 20 + its own.
  - `packs-death` (AC7): M4A1 with 150 reserve and 60 rounds of 7.62x39 killed: the dropped M4A1 box carries 150, no box of 7.62x39.
  - `packs-old-wire` (AC9): `OnUserInfo` with `4,ak47,hkusp,knife,,,,,,1,2` -> no kick, equipped with 1 pack of 7.62x39 (30) and 1 of .45 (30) on top of the spare magazines.
  - `packs-budget`: an over-budget v5 wire is refused (kick line, connect refused); a malformed pack field is refused.
  - `packs-apply`: the B change applies new packs at once (as the loadout), and back.
  - `packs-penalty` (D7.10): an AK-47 + Glock 18 loadout with 1 pack of 7.62x39 (the stage builds the token with `EncodeToken`, never by hand) is penalised: the AK-47 is removed, the Glock 18 kept with its reserve, and 30 rounds of 7.62x39 stay with a limit of 30; the same loadout with no pack leaves 0 / 0 as today.
  - `packs-vip` (AC10): the VIP (as_ map) with 2 packs of 9 mm in his profile: his fixed kit unchanged plus 60 rounds of 9 mm.
  - `packs-bots`, `packs-survivor`, `packs-nemesis` (AC10): bots' full reserve unchanged; a survivor's reserve still unlimited; a Nemesis-round human gets his packs.
  - `packs-hud-*` (screenshots): the HUD reserve above 254.
- **Evidence:** the stages in SP and on a listen server with bots (`TF_LOADOUT_DIR` scratch profiles, including an old file with `primaryMags` to show the conversion and the rewritten file), the `TFMAG spawn ... bought=` and `TFMAG packs` lines; a real-build smoke run.

### Existing tests that must change (direct consequences of Q16-Q22; the description's AC1 / AC11 order them)

| Test | Change | Decision |
|---|---|---|
| `client/tf_loadout_selftest.cpp` `TestMagazineCosts` | deleted (the P15cr.3 per-kind prices are gone), replaced by `TestAmmoPackTable` | Q16, Q17 |
| `TestMagSpareText` | deleted (`SpareText` replaced by `GunRowText`, tested in `TestAmmoPackHelpers`) | Q24 |
| `TestLoadoutMagWire` | replaced by `TestLoadoutPackWire`: v5; a v4 wire now converts (its "12 points, over budget" case becomes valid at 9) | Q22 |
| `TestLoadoutMagCost` | replaced by `TestLoadoutPackCost` | Q17 |
| `TestLoadoutMagProfile` | replaced by `TestLoadoutPackProfile` (placing / clearing a gun no longer resets anything) | Q19, Q22 |
| `TestMagazineTable` | one added check (the `ammo` column); existing expectations unchanged | - |
| `server/tf_loadout_test.cpp` stages `mags-bought`, `mags-bought-shared`, `mags-bought-cleared`, `mags-budget`, `mags-apply`, `mags-bought-penalty`, `mags-hud-bought`, `mags-hud-both` | replaced by the `packs-*` stages (the old v4 wires now convert to packs; `mags-bought-cleared`'s "a melee-only life holds 0 rounds" becomes "holds the pack rounds", Q21; `mags-bought-penalty`'s "the removed gun's bought magazine leaves" becomes "bought rounds stay", Q21) | Q16-Q22 |
| the P15cr.2 stages `mags-spawn`, `mags-shared`, `mags-limit`, `mags-pickup`, `mags-bot`, `mags-cleared`, `mags-penalty`, `mags-vip`, `mags-wide`, `mags-hud-*` | unchanged (no packs bought) | - |

## Files to create / change (PrimeXT)

- Create: `game_shared/weapons/tf_ammo_packs.{h,cpp}`.
- Change: `game_shared/weapons/tf_magazines.{h,cpp}`, `game_shared/tf_loadout_choice.{h,cpp}`, `game_shared/tf_loadout_profile.{h,cpp}`, `client/tf_loadout_client.cpp`, `menu/tf_loadout_gate.cpp` (the save-on-convert), `server/tf_magazines_server.{h,cpp}`, `server/tf_loadout_server.{h,cpp}`, `server/tf_vip_server.cpp`, `server/player.h` (`m_tfMagBought`), `server/tf_loadout_test.cpp`, `client/tf_loadout_selftest.cpp`, `menu/tf_loadout_menu.cpp` (**compile only**: the P15cr.3 magazine cards call removed functions; this task removes those cards and their `tf_dev_loadoutmenu mags` action and leaves the Equipment tab with the armour cards only; task 55 adds the pack cards), `CMakeLists.txt` (menu list), `client/CMakeLists.txt`, `server/CMakeLists.txt` (`tf_ammo_packs.cpp`), `TACTICAL_FORCE.md` (the magazines section: "Ammo packs by calibre (P15cu.7)", P15cr.3 marked replaced).
- `hl`: `evidence.md`, the gitlink.

## Done when

The self-tests and stages pass in SP and MP, the evidence shows AC1-AC11, clean x64 real and test builds (menu included), a real-build smoke run, PR merged, tag and gitlink bumped.

## Status

**Ready.** The two points the coordinator asked about are confirmed by the human (D7.8). The listed test changes are ordered by the approved description (AC1: "the P15cr.3 per-kind extra-magazine prices are gone and their tests changed as a direct consequence (listed in the PR)").
