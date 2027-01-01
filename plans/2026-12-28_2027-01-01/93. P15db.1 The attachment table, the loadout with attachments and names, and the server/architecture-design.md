# Architecture design - 93. P15db.1 The attachment table, the loadout with attachments and names, and the server

- **Task:** 93, P15db.1, feature **F74**. Decisions V4, V5 (server half), V6, V11, V15, V16, V19, V-TEST and readings R7, R8 of
  `weapon-variants-p15db/goal.md` ("Decisions (final, 2027-01-02)"); the architecture draft is `weapon-variants-p15db/proposal.md` sections
  5.2, 5.3 and 5.6 (superseded where the goal's table differs: cost 0, the name reaches the server, bots and Gun game draw variants in task 97).
- **Depends on:** P15da merged (tasks 90-92: PrimeXT `tf-base-497` and `origin/master` `7e057c53`, P15da.3). Tasks 94 and 96 depend on this
  one; 95 on 94; 97 on 93 and 96; 98 on all.
- **Code read (PrimeXT `origin/master` `7e057c53`, P15da.1-3 merged; P15dc not merged):** `game_shared/tf_loadout_choice.{h,cpp}` (catalogue,
  wire v1-v5, `ParseWire`, `BuildWire`, `Validate`, costs), `game_shared/tf_loadout_lock.{h,cpp}` (`ProfileSet`, `SameSet`, `Decide`),
  `game_shared/tf_loadout_profile.{h,cpp}` (`CheckName`), `client/tf_loadout_client.cpp` (`SendWire`, `SendProfile`, `Apply_f`,
  `TF_Loadout_OnInitHUD`), `server/tf_loadout_server.{h,cpp}` (`PlayerState`, `CheckConnect`, `OnUserInfo`, `Equip`, `Give`,
  `TF_GiveLoadoutItem`, `Apply`, `ClientCommand`), `server/client.cpp` (`ClientCommand`, unknown-command reply), `game_shared/tf_chat_notes.{h,cpp}`
  (`LoadoutFacts`, `LoadoutNotes`, `LoadoutList`), `server/weapons.cpp` (save table `DEFINE_CUSTOM_FIELD( m_iRateOfFire ...)`, `AddToPlayer`,
  `AddDuplicate`, the weaponbox), `game_shared/weapons/tf_gun_weapon.h` (`CBasePlayerGun`, the P15x per-instance RPM pattern),
  `server/game.cpp` (`tf_test_give`), `client/tf_loadout_selftest.cpp` (the four version-6 checks at lines 167-168, 835, 858, 1424).
- **Repos:** PrimeXT only (`tf/p15db1-attach-wire` from the latest `tf-base-N`), then the hl gitlink bump.

## Goal

One attachment table for the whole game, a loadout wire that carries each gun's attachment (only when one is set), a side channel that
carries the variant names, a server that checks both, mounts the ACOG on the given gun instance and keeps it with that instance (drop,
pick-up, single-player save), and a teammates' note that names the variant.

## Design overview

```
menu / client (task 94 builds them)             server
 _tfl = "6,m4a1,tmp,knife,,,kevlar,,,000000000000,aa"   (v6 only when an attachment is set; v3 / v5 byte-identical otherwise)
 tf_loadout_names 1 "<wire>" "Long range" "TMP ACOG"  ──► tf_loadout_server::ClientCommand -> names table (per player, keyed by the wire)
 tf_loadout_profile / tf_loadout_apply (unchanged)    ──► ParseWire (v6) -> Validate (attachment rules) -> Equip -> Give
                                                              │  TF_GiveLoadoutItem( classname ) then tf_attach_server::Mount( gun, ACOG, "loadout" )
                                                              │  the CBasePlayerGun instance keeps m_attach (save table, weaponbox, pick-up)
                                                              └─ LoadoutNotes: mates "<name> changed loadout: M4A1 (Long range), TMP"
```

### The variant-name carrier (AC3; the architect's decision)

**Decision: a separate client command `tf_loadout_names`, keyed by the exact wire it names.** The client sends
`tf_loadout_names 1 "<wire>" "<primary name>" "<secondary name>"` (`""` = Default) **just before** each wire it sends that has at least one
variant name: before it sets `_tfl` (join, map change, `TF_Loadout_Reload`), before `tf_loadout_profile` (one command per loadout of the profile
that has a name, **the selected loadout last**) and before `tf_loadout_apply` (Use now). The server keeps, per player, the last
`kMaxNameSets` = 8 (wire -> names) pairs, most recent first (the same wire replaces its pair), and looks the names up by the wire it actually
applies.

Rationale and the alternatives rejected:

- **The wire cannot hold it** (proposal fact 3: the longest v6 wire is 73 of 79 characters; two 24-character names would take it to 125).
- **A second userinfo key** (`_tfn`) shares the engine's 256-byte userinfo with `name`, `model`, the rates and `_tfl` (up to 79): two names
  would risk the limit, and userinfo carries only the current loadout, not the 3 of a P15da profile, whose note is built on the server at
  the moment it accepts a change, before the client re-sends `_tfl`.
- **Widening P15da's `tf_loadout_profile`** (request version 2) would change a just-merged, pinned request and still leave `tf_loadout_apply`
  and the join without names.
- **Keyed by the wire, not by a tab number**: the server already matches everything to wires (the P15da lock, `IndexInSet`, `equipped`), so
  the names follow exactly the loadout applied, and a stale or missing name costs only a plain gun name in a note (never a refusal, never
  gameplay). When two loadouts of one profile share a wire but not their names (same gun and attachment, two variant names), "the selected
  loadout last" makes the selected one win, which is the one a profile change applies.
- **Old servers never see it:** a name exists only for a player variant, a player variant always has at least one attachment (task 94 AC2),
  so a wire with a name is a v6 wire, which an old server refuses at connect (AC13). A Default-only client sends no new command at all.
- **Engine limits:** a string command of at most `16 + 79 + 2 x 24 + 10` = 153 characters (P15da already sends about 270); no userinfo,
  delta or message-size change.

**A name-only profile difference is not a different loadout (the architect's decision, edge case of the description).** P15da compares the
three wires byte for byte (`SameSet`); names are not in the wires, so two profiles whose loadouts differ only by variant names are the Same
profile: no change is counted, nothing is re-equipped (the names table is still updated by the names sent before the request, so a later note
uses the new names). Rationale: a name changes nothing in play; counting it would spend one of the 2 changes per map on a label. An
attachment change **is** a different loadout (the wire differs: `0` / `a`), which the self-test pins.

## Database changes

None (no database). The names table is server memory, per player slot, cleared at connect, disconnect and every map load (`ServerActivate`);
never saved. The gun's attachment is saved with the weapon entity in a single-player save (below).

## API changes (client-server protocol; no HTTP API)

| Item | Kind | Contract |
|---|---|---|
| Loadout wire **v6** (`_tfl` userinfo, `tf_loadout_apply`, `tf_loadout_profile` wires) | new version | `6,<primary>,<secondary>,<melee>,<explosive>,<flash>,<armor>,<expCount>,<flashCount>,<packs>,<attach>`: **11 fields**. `<packs>` is the v5 12-character field, always present in v6 (`000000000000` when no pack). `<attach>` is exactly **2 characters**: the Scope item code of the Primary, then of the Secondary (`0` none, `a` ACOG; `tf_weapon_attach::Item::wireCode`). `BuildWire` writes v6 **only when at least one attachment is set**, else v3 / v5 exactly as today. Max length stays 79. |
| `tf_loadout_names <v> "<wire>" "<primary>" "<secondary>"` | new client command | `v` = `kNamesVersion` 1. Exactly 5 arguments; the wire at most 79 characters; each name `""` or a valid variant name (`CheckVariantName`). A bad version / argument count / wire length: the whole command is ignored and logged `TFLOADOUT names bad why=<args|version|wire>`. A bad name (AC6): that name is ignored (Default), logged `TFLOADOUT names ignored slot=<primary|secondary> why=<empty|too-long|bad-char|spaces|reserved|no-attachment>`; the other is kept. A name on a slot whose wire carries no attachment there is ignored (`why=no-attachment`). At most `kNamesPerSecond` 8 accepted per second per player (the rest dropped, one log line per window). Bots: ignored. Nobody is kicked for a name. |
| Old server + new client | unchanged behaviour | a v6 wire is `Malformed::Version` on a pre-P15db server: refused at connect with the reason (V15, the v5 precedent). |
| Old client + new server | unchanged | v1-v5 parse as today; no `tf_loadout_names`; notes show gun names. |

## Environment variables

None.

## Contract

### `game_shared/weapons/tf_weapon_attach.{h,cpp}` (new, pure: no engine calls, no weapon ids; compiled into the server, the client and the menu DLL)

```cpp
namespace tf_weapon_attach
{
enum class SlotKind : unsigned char { Scope = 0 };	// V6: appended later (Muzzle, Grip ...), never reordered
constexpr int kSlotKinds = 1;
const char *SlotLabel( SlotKind s );			// "Scope"; "" out of range
const char *SlotToken( SlotKind s );			// "scope" (profile file key, logs)

enum class ItemId : unsigned char { None = 0, Acog = 1 };	// the value is the network code (hand / back / floor / weapon data, task 96)
constexpr int kMaxItemCode = 3;				// 2 bits per slot on the network today
struct Item
{
	ItemId id;
	SlotKind slot;
	char wireCode;			// 'a'; '0' is never an item (it means none)
	const char *token;		// "acog" (profile file, logs, tf_test_give)
	const char *displayName;	// "ACOG" (the pool variant name, task 97; menus)
	int cost;			// V11: 0 (attachments cost no loadout points for now)
	float weightKg;			// V10: 0.45
	const char *viewModel;		// "models/weapons/acog/v_acog.mdl" (V13; TF_WEAPON_MODEL( "acog", "v" ))
	const char *playerModel;	// "models/weapons/acog/p_acog.mdl"
	const char *mountBone;		// "scope_mount"
};	// the zoom link of a scope item (the AUG A3's row, V9) needs a weapon id: it lives in tf_weapon_attach_ids (task 97), not here
int ItemCount( void );
const Item &ItemAt( int index );
const Item *FindItem( ItemId id );			// nullptr for None / unknown
const Item *FindItemByCode( char code );		// '0' and unknown -> nullptr
const Item *FindItemByToken( const char *token );	// exact, lower case; nullptr for null / unknown

// which weapon class takes which item: exactly weapon_mp5navy, weapon_mp7, weapon_tmp, weapon_galil, weapon_m4a1, weapon_sg552 x Acog today
struct Support { const char *classname; ItemId item; };
int SupportCount( void );
const Support &SupportAt( int index );
bool Supports( const char *classname, ItemId item );	// None is "supported" by every class (nothing mounted)
bool TakesAny( const char *classname );			// at least one item
int SlotsFor( const char *classname, SlotKind out[kSlotKinds] );	// the Create page's slot column; 0 = "This weapon takes no attachments yet"
int ItemsFor( const char *classname, SlotKind slot, ItemId *out, int cap );	// the scope list (without None)

// the set of attachments on one gun (one item per slot)
struct Mounted { ItemId item[kSlotKinds] = {}; };
bool IsEmpty( const Mounted &m );
float WeightKg( const Mounted &m );			// the sum of the items' weights (task 97 reads it)
int Cost( const Mounted &m );				// the sum of the items' costs (0 today)
std::string NameFor( const Mounted &m );		// the display names joined with " + " ("ACOG"); "" for none (task 97's pool names)
const char *ItemName( ItemId id );			// "none", "acog" (logs)
}
```

Server and client (not the menu: it needs weapon ids) also get `game_shared/weapons/tf_weapon_attach_ids.{h,cpp}`:
`bool SupportsById( int weaponId, tf_weapon_attach::ItemId item )` (through `tf_weapon_registry::FindById( id )->classname`) and
`int ScopeItemWeaponIds( int *out, int cap )` (the ids of the classes that take a Scope item; task 96 and 97 precache and pool with it);
task 97 adds `int ScopeLikeWeaponId( tf_weapon_attach::ItemId )` here (Acog -> `WEAPON_AUGA3`). The menu DLL includes `tf_weapon_attach.h`
only (it works by class name and never needs a weapon id).

### `game_shared/tf_loadout_choice.{h,cpp}` (changed)

```cpp
constexpr int kWireVersion = 6;		// was 5; kBaseWireVersion stays 3, kMinWireVersion 1, kMaxWireLength 79
// WireFieldCount: 6 -> 11 (1 -> 6, 2 -> 7, 3 -> 9, 4 -> 11, 5 -> 10 unchanged; any other 0)
constexpr int kAttachSlots = 2;		// Primary, Secondary (the only loadout slots that hold guns)
struct Loadout { const Choice *slot[kSlotCount]; int count[kSlotCount]; int packs[kPackTypes]; tf_weapon_attach::Mounted attach[kAttachSlots]; };	// attach: empty for v1-v5
enum class Reject : unsigned char { None = 0, Unknown, WrongSlot, NotChoosable, BadCount, BadAttachment };	// appended
enum class Malformed : unsigned char { None = 0, TooLong, Fields, Version, Packs, Attachments };		// appended
const char *RejectName( Reject r );	// + "bad-attachment"
const char *MalformedName( Malformed m );	// + "attachments"
// BadAttachment: an item on an empty Primary / Secondary, or on a gun that does not take it (the ballistic shield included); SlotReject.token = the gun token (or "-")
// Attachments: the v6 field is not exactly 2 characters, each '0' or a known wireCode

// the variant name rule (V7), the one rule of the client, the menu and the server (task 94 adds the per-weapon uniqueness on top)
constexpr int kVariantNameMax = 24;
enum class VariantName : unsigned char { Ok = 0, Empty, TooLong, BadChar, Spaces, Reserved };
VariantName CheckVariantName( const char *name );	// 1..24 bytes, each 0x20..0x7E except '"' and '\\', no leading / trailing space, not "default" in any letter case
const char *VariantNameWhy( VariantName v );		// "ok", "empty", "too-long", "bad-char", "spaces", "reserved"
bool VariantCharAllowed( int c );			// the menu field filter uses the same test
```

- `ParseWire` reads v6 (11 fields); `Validate` order unchanged (malformed, then rejects, then over budget); `BadAttachment` is a reject like
  today's (P15bv.5: connect refused by `CheckConnect`, the kick by `EnforceValid`). `LoadoutCost` / `SlotCost` add `tf_weapon_attach::Cost`
  (0 today, so an ACOG gun costs the plain gun, AC4). `BuildWire` writes v6 only when `attach[0]` or `attach[1]` is not empty.
- **Character set reading of V7:** the profile-name rule (`tf_loadout_profile::CheckName`: no control, DEL, `"` or `\`) restricted to
  printable ASCII, because the name is shown in a chat note and the chat is Latin-only (P15co: 127 Latin characters), plus no leading or
  trailing space (task 94 AC2). Recorded as the architect's reading of "the profile-name characters".

### `game_shared/tf_variant_names.{h,cpp}` (new, pure; server, client and menu)

```cpp
namespace tf_variant_names
{
constexpr int kNamesVersion = 1, kMaxNameSets = 8, kNamesPerSecond = 8;
struct Names { char name[2][tf_loadout_choice::kVariantNameMax + 1]; };	// "" = Default
enum class Bad : unsigned char { None = 0, Args, Version, Wire };
struct Request { char wire[tf_loadout_choice::kMaxWireLength + 1]; Names names; Bad bad; tf_loadout_choice::VariantName why[2]; bool noAttachment[2]; };
Request ParseRequest( int argc, const char *const *argv );	// argv[0] = "tf_loadout_names"; a bad name is cleared and its why / noAttachment set (the wire parsed with ParseWire to check the slot's attachment)
class Table
{
public:
	void Clear( void );
	void Put( const char *wire, const Names &n );		// most recent first, the same wire replaced, at most kMaxNameSets
	const Names *Find( const char *wire ) const;		// nullptr when unknown
};
bool Format( int argc, char *out, int size, const char *wire, const Names &n );	// the client's command text (quoted); false when it does not fit
}
```

### `server/tf_attach_server.{h,cpp}` (new)

```cpp
namespace tf_attach_server
{
// mounts items on a gun instance the player holds: refused (logged TFATTACH refuse) when the weapon is not a gun or SupportsById says no
bool Mount( CBasePlayer *pl, CBasePlayerItem *item, const tf_weapon_attach::Mounted &m, const char *why );	// why: loadout | test (task 97: bot | gungame)
void LogPickup( CBasePlayer *pl, CBasePlayerItem *item );	// AddToPlayer of a gun that carries an item: "TFATTACH set ... why=pickup"
void RegisterDevCommands( void );	// none in the real game; the test build extends tf_test_give
}
```

### Changes in existing code

- **`game_shared/weapons/tf_gun_weapon.h`:** `CBasePlayerGun` gains `tf_weapon_attach::Mounted m_attach;` (per instance, like
  `m_iRateOfFire`), `const tf_weapon_attach::Mounted &Attachments() const`, `void SetAttachments( const tf_weapon_attach::Mounted &m )`
  (no checks: callers check), `tf_weapon_attach::ItemId ScopeItem() const`. It is not networked in this task (task 96 adds the carriers).
- **`server/weapons.cpp`:** the weapon save table gets `DEFINE_CUSTOM_FIELD( m_tfAttachScope, FIELD_INTEGER, ... )` in the pattern of
  `m_iRateOfFire` (reads / writes `gun->m_attach.item[Scope]`, an unknown code restored as None and logged) (AC9: save, load, level
  transition). The instance travels into the `weaponbox` and back unchanged (the same `CBasePlayerWeapon` entity, as the RPM does), so a drop
  (Drop key, death drop, the P15cw.4 infection drop) keeps it and whoever picks the gun up gets it (AC8); `AddToPlayer` calls
  `tf_attach_server::LogPickup`. `AddDuplicate` (a gun of a class already carried) is unchanged: the gun the player ends with shows what that
  instance carries (edge case).
- **`server/tf_loadout_server.cpp`:** `Give` mounts `l.attach[0]` / `l.attach[1]` on the gun `TF_GiveLoadoutItem` returned for the Primary /
  Secondary, **only when that slot is still filled after the map, Ghost, hostage, Zombie, VIP and fy_ / aim_ rules** (a rule that clears the
  slot clears its attachment too: the rules keep operating on the `Loadout` copy; `PlayerState::given` carries the attachments really given).
  `PlayerState` gains `tf_variant_names::Table names;`. `ClientCommand` handles `tf_loadout_names` (humans only) and clears the table on
  connect / disconnect; `ServerActivate` clears it (the client re-sends at its InitHUD registration). `Equip`'s `TFLOADOUT equip` line gains
  ` attach=primary:<acog|none>,secondary:<...>` and, when the names table has the equipped wire, ` names="<p>"|"<s>"` (AC15: the only line
  with a name). Armoury items, map-placed weapons, the VIP kit, `give`, `tf_test_give` without the new argument, bots and Gun game give a plain
  gun (AC12; bots and Gun game get their draw in task 97).
- **`game_shared/tf_chat_notes.{h,cpp}`:** `LoadoutFacts` gains `const char *variant[2] = { nullptr, nullptr };` (the names of the given
  Primary / Secondary, from the names table by the applied wire, only when `given` still holds that slot's gun with its attachment);
  `LoadoutList( l, true, variant )` writes `M4A1 (Long range)` for a named slot and the display name alone for Default (AC10, R7). Only the
  **mates** text uses the names; the player's own "You now use ..." text and every enemy text are unchanged (the names are shown only in
  the teammates' note and in logs, AC10). `tf_chat_server::LoadoutNotes` passes them. The note is cut to `tf_chat::kMaxNoteText` as today;
  the names are plain text arguments, never a format string.
- **`server/game.cpp` `tf_test_give <client#> <classname> [acog]` (test build):** with `acog` the gun is given and `Mount( ..., "test" )`;
  a class that does not take it is given plain and logged `TFATTACH refuse weapon=<class> item=acog why=not-supported` (AC12).
- **`client/tf_loadout_client.cpp`:** the send points above call `SendNames( wire, names )` when a name is set (the names come from task
  94's `tf_loadout_profile::NamesForLoadout`; until task 94 lands no loadout has a name, so nothing is sent: the function and the server are
  testable here through the test-build `tf_dev_loadout_names "<wire>" "<p>" "<s>"`, which sends the command raw).
- **Precache:** `tf_attach_server` precaches nothing in this task (the models are task 96's).

### Log lines (both builds)

- `TFLOADOUT equip ... attach=primary:acog,secondary:none names="Long range"|""` (names only when known).
- `TFATTACH set player=<i> weapon=<class> item=acog why=<loadout|pickup|test>`; `TFATTACH refuse player=<i> weapon=<class> item=<token> why=<not-supported|not-a-gun>`.
- `TFLOADOUT reject ... why=bad-attachment slot=<primary|secondary> token=<t>` and `TFLOADOUT malformed why=attachments` (the existing
  reject / malformed lines with the new reasons; the connect refusal text comes from `ValidityText`: "Loadout: an attachment does not fit its
  weapon (<gun>)", "Loadout could not be read (attachments)").
- `TFLOADOUT names ok player=<i> wire=<w> p="<p>" s="<s>"` (test build detail), `TFLOADOUT names ignored|bad ...` (both builds).

## Tests to define

### Existing tests that must change (approved by the human, V-TEST, 2027-01-02: not blocking)

`client/tf_loadout_selftest.cpp` (current line numbers on `origin/master`):

- lines 167-168: `ParseWire( "6,ak47,,,,,,,,," )` expected `Malformed::Version` -> the input becomes `"7,ak47,,,,,,,,,,"` (version 7 is the first
  unknown one); the message names version 7.
- line 835: `ParseWire( "6,,,,,," )` is Version -> `"7,,,,,,"`.
- line 858: `WireFieldCount( 6 ) == 0 && kWireVersion == 5` -> `WireFieldCount( 6 ) == 11 && WireFieldCount( 7 ) == 0 && kWireVersion == 6`.
- line 1424: the same pair -> `WireFieldCount( 6 ) == 11 && WireFieldCount( 7 ) == 0 && kWireVersion == 6`.

The final report lists these four. No other existing check changes (the new enum values are appended; `LoadoutFacts::variant` defaults to
null, so `tf_chat_selftest` lines 627 and 653 keep their texts).

### Client self-tests (test build; `client/tf_weapon_attach_selftest.cpp` new, command `tf_attach_selftest`, plus additions to `tf_loadout_selftest`)

- `TestAttachTable`: exactly the six classes x Acog in `SupportAt`; `Supports( "weapon_ak47", Acog )` false; the ballistic shield, the knife,
  every grenade, the C4, every armour row false; `FindItemByCode( '0' )` and `FindItem( None )` null; wire codes unique and not `'0'`; tokens
  unique; Acog: cost 0, weight 0.45, slot Scope, bone `scope_mount`, models under `models/weapons/acog/`; every supported class is a
  catalogue row in the Primary or Secondary slot (`TestAttachSupport`); `NameFor` of {Acog} is "ACOG", of {} is "".
- `TestWireV6RoundTrip`: M4A1 + ACOG and TMP + ACOG built and parsed back (both attachments, every other field equal); only the Primary;
  only the Secondary; with packs; v6 with `000000000000` packs.
- `TestWireNoAttachmentUnchanged`: every existing wire fixture (a v3 loadout, a v5 loadout with packs) builds byte-identical to today when no
  attachment is set (the strings pinned literally).
- `TestWireAttachmentRefusals`: field of 1 and 3 characters, an unknown character (`x`) -> `Malformed::Attachments`; ACOG on an AK-47, on an
  empty Primary, on the Serbu (Secondary), on the ballistic shield -> `Reject::BadAttachment` with the slot and token; order: a malformed field
  wins over a reject, a reject over the budget.
- `TestAttachCost`: an ACOG M4A1 costs what the M4A1 costs; a full 10-point loadout plus two ACOGs is still valid.
- `TestWireV6Longest`: the longest possible v6 wire (ballistic shield is refused with an attachment, so: the longest Primary token that takes
  the ACOG, the longest Secondary token that takes it, the longest melee, grenades, armour, counts, a full pack field, `aa`) is <= 79, and the
  longest v6 wire with no attachment rule applied is <= 79.
- `TestVariantNameRule`: every `VariantName` branch (empty, 25 bytes, `"`, `\`, a byte 0x80, a control byte, leading / trailing space,
  "Default", "DEFAULT", "default"), a 24-character name Ok, "Default range" Ok.
- `TestNamesRequest` (`tf_variant_names`): a good request; 4 and 6 arguments -> Args; version 0 / 2 / text -> Version; an 80-character wire ->
  Wire; a bad primary name cleared with its why while the secondary stays; a name on a slot with no attachment cleared (`noAttachment`);
  `Format` then `ParseRequest` round trip; `Table`: put 9 -> the oldest dropped, the same wire replaced and moved first, `Find` of an unknown
  wire null.
- `TestNotesWithVariant` (in `tf_chat_selftest`): mates "Hawk changed loadout: M4A1 (Long range), TMP"; both named; Default only (unchanged
  text); a named slot whose gun the rules removed shows nothing for it; the self text unchanged.
- `TestProfileSetAttach` (in `tf_loadout_lock_selftest.inc`): two sets differing only by an ACOG on one loadout are not `SameSet` (a
  different loadout, counted by `Decide`); two profiles with the same wires and different variant names are the Same profile (names are
  not part of the set).

### Server stages (`server/tf_loadout_test.cpp`, `tf_test_loadout <client#> <stage>`, added to the usage line)

- `attach-equip` (SP and MP): a scratch v6 wire M4A1 + ACOG, TMP + ACOG: both instances carry Acog; a plain loadout of the same guns carries
  none; `given` carries both.
- `attach-drop` (MP, two clients): the first drops the ACOG M4A1 (Drop key path), the second picks it up: his instance carries Acog
  (`TFATTACH set ... why=pickup`); the first still has his ACOG TMP; a death drop and the infection-drop helper (`TF_DropLoadoutWeapons`)
  keep it too; SP: dropping the ACOG Primary selects the ACOG TMP (the P14z parity case).
- `attach-save` (SP): save, load, level change: both instances still carry Acog.
- `attach-note` (MP, a teammate and an enemy): `tf_loadout_names` then `tf_loadout_apply`: the teammate gets "... M4A1 (Long range), TMP", the
  enemy nothing; a wire without names: gun names.
- `attach-names-bad`: each bad name of AC6 is ignored and logged, the player is not kicked, the gun is still given.
- `attach-refuse` (MP): a hand-made `_tfl` with ACOG on an AK-47 is refused at connect (the P15bv.5 connect path) and, set later, kicks; a
  malformed field likewise.
- `attach-rules`: an ACOG M4A1 as a Rebel on a cs_ map is cleared by the hostage ban like a plain M4A1 (its attachment gone with it); an ACOG
  TMP for a Ghost Special Force player is kept (not a sniper); fy_ / aim_ gives the knife only; `give weapon_m4a1` and an armoury M4A1 are
  plain; `tf_test_give <n> weapon_ak47 acog` refused and given plain.
- `attach-oldclient`: a v5 wire (packs) and a v3 wire equip exactly as before; no `tf_loadout_names` is needed.

The old-server refusal (AC13) needs no new code: a pre-P15db server's `ParseWire` already answers `Malformed::Version` to any version-6 wire
(pinned by the very checks V-TEST changes). It is shown by one short run of a new client with an ACOG loadout against a server built from
`tf-base-497` (kept in a scratch dist), and the old-client path by `attach-oldclient` (task 98 AC7 repeats both).

## Files to create / change

- New: `game_shared/weapons/tf_weapon_attach.{h,cpp}`, `game_shared/weapons/tf_weapon_attach_ids.{h,cpp}`, `game_shared/tf_variant_names.{h,cpp}`,
  `server/tf_attach_server.{h,cpp}`, `client/tf_weapon_attach_selftest.cpp`.
- Changed: `game_shared/tf_loadout_choice.{h,cpp}`, `game_shared/tf_chat_notes.{h,cpp}`, `game_shared/weapons/tf_gun_weapon.h`,
  `server/weapons.cpp`, `server/tf_loadout_server.{h,cpp}`, `server/tf_chat_server.cpp`, `server/client.cpp` (`ServerActivate` clear),
  `server/game.cpp` (`tf_test_give`), `server/tf_loadout_test.cpp`, `client/tf_loadout_client.cpp`, `client/tf_loadout_selftest.cpp`,
  `client/tf_loadout_lock_selftest.inc`, `client/tf_chat_selftest.cpp`, the CMake source lists (server, client, menu: `tf_weapon_attach.cpp`,
  `tf_variant_names.cpp` (the profile module of task 94, compiled into the menu too, returns its `Names`); server, client:
  `tf_weapon_attach_ids.cpp`).
- hl: the gitlink bump; `plans/.../93. .../evidence.md`.

## Done when

The x64 real and test builds are clean; `tf_loadout_selftest`, `tf_attach_selftest`, `tf_chat_selftest` and every existing self-test pass
(the four V-TEST checks changed as listed); the `attach-*` stages pass in SP and MP with `TF_LOADOUT_DIR` set to a scratch folder; one
real-build smoke run (`scripts\smoke-map.bat`, logcheck quiet clean); the PR lists the four changed checks.
