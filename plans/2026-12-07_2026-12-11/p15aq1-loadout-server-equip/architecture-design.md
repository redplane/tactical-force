# P15aq.1: the server equips a player with their chosen loadout (strip, then give a full carry), every mode, SP and MP: architecture design

- **Task:** P15aq.1 (`plans/2026-12-07_2026-12-11/p15aq1-loadout-server-equip/`). Feature: F15aq.1 (P15aq inventory loadouts).
  Goal: `../p15aq-inventory-loadouts/goal.md` (approved by the human 2026-12-09).
- **Depends on:** none (builds on merged P11c / P11d slot rules, P12m full carry, P15b-P15f and P15y game modes, P15ac / P15ag grenades, P15t drop).
  P15aq.2 (menu) and P15aq.3 (B change) build on it.
- **Branches:** fork `redplane/PrimeXT` `tf/p15aq1-loadout-equip` from the **latest `tf-base-N` tag when the work starts** (172 today); PR into the fork's
  `master`, tag `tf-base-N+1`; hl `features/p15aq1-loadout-equip` bumps the gitlink and carries the doc changes. **No engine change, no menu change** in
  this task (game code only, as the description says).
- **Status: READY.** Design approved by the human 2026-12-09 ("Approve" to the proposal): NQ-1 and NQ-2 take the defaults below, NQ-5 was decided
  the same day; the wiring rules of section 6 are approved. No existing test has to change (section 5.3).
- **Author:** architect agent, 2026-12-09. No production code.

## 0. Decisions (all decided by the human 2026-12-09)

**Approved by the human 2026-12-09 ("Approve" to the proposal): every default below is decided.**

| # | Question | Default used | Alternatives |
|---|---|---|---|
| **NQ-1** (decided: default approved [human] 2026-12-09) | A map's `game_player_equip` entity (some CS `fy_` maps have one) and the loadout. Today it is touched at every spawn, then the USP is given. | For a **human**: strip, then the map's `game_player_equip`, then the loadout. A loadout weapon whose slot the map already filled **replaces** the map's item (removed, never dropped). A slot the loadout leaves empty keeps the map's item. Bots: unchanged. | (b) Ignore `game_player_equip` for humans (the loadout only). (c) The map wins over the loadout. |
| **NQ-2** (decided: default approved [human] 2026-12-09) | Where the profile file lives. Q10 says "per Windows user". | `%APPDATA%\TacticalForce\loadouts.json` (per Windows user, outside the game folder, survives a reinstall and a rebuild of `dist`). The environment variable `TF_LOADOUT_DIR` overrides the folder (agents' evidence runs point it at a scratch folder, so they never touch the human's profiles). | (b) Inside the game folder (`tactical-force/loadouts.json`): one set per install, not per user. |
| **NQ-5** | ~~Bomb defuse: do survivors keep what they carry between rounds?~~ **Decided [human] 2026-12-09:** "No, player will not keep the weapon they picked up, the weapon will be given based on the inventory he selects." | At **every** round start (round 1 and every later round) every **human** player on a team, alive or dead, is stripped (never dropped) and given exactly their selected loadout. Bots unchanged (a surviving bot keeps its weapons, `OnRoundStart` rolls its primary). The C4 rule of the mode is unchanged. This replaces the OQ-A "new match only" assumption for bomb defuse. | - |

The goal's open points OQ-A (now decided by NQ-5: every bomb-defuse round start re-equips every human), OQ-C, OQ-D (the C4 survives a strip) and
OQ-E (an SP level change or a loaded save is not a new game) are used as written in `goal.md`.

## 1. Goal

Every human player's spawn (and every new game) strips what they carry and gives exactly the loadout their client sent, with a full carry, the same in
single-player and multiplayer; bots keep today's weapons.

## 2. Findings (fork `tf-base-172`, hl `main` 515fc5e)

- **Spawn give today:** `CHalfLifeRules::PlayerSpawn` (`server/gamerules/singleplay_gamerules.cpp:105`) and `CHalfLifeMultiplay::PlayerSpawn`
  (`multiplay_gamerules.cpp:409`) touch every `game_player_equip`, then call `TF_GiveDefaultLoadout` (`server/player.cpp:3746`, data
  `tf_loadout::DefaultLoadout`: `weapon_hkusp` + 100 `45acp`). MP skips it when `Mode()->SkipSpawnLoadout( pl )` (the bomb-defuse survivor,
  `tf_mode.cpp:207`), then `tf_bot_manager::OnBotSpawn` gives a bot its primary.
- **Strip today:** `CBasePlayer::RemoveAllItems` (`player.cpp:596`) holsters the active item and calls `Drop()` on each item: in this code base `Drop()`
  removes the entity (no weapon box). It also removes the C4. `CGrenadeWeaponContext::Holster` makes a pin-out grenade safe (no live release); only
  `TF_ReleaseLiveGrenade` (death) throws it. `StripC4` (`tf_mode.cpp`) shows the "remove one item" pattern (`RemovePlayerItem` + `Kill`).
- **New match restarts:** TDM / FFA call `CMatchModeBase::RespawnDead` (`tf_match_mode.cpp:130`: `RemoveAllItems` then `respawn`) for every player, so
  `PlayerSpawn` runs: they get the loadout with no extra code. Bomb defuse: `StartRound` respawns survivors with `RespawnSurvivor` (keeps weapons via
  `m_keepFor`) and the dead with `RespawnDead`; `m_round` counts from 1 per map; the match end goes to intermission and a map change.
- **Userinfo:** the engine keeps up to 256 bytes of userinfo per client (`MAX_INFO_STRING`), a key / value at most 127 chars (`MAX_KV_SIZE` 128), and
  **never sends keys that start with `_` to other clients** (`sv_client.c:1312`, `Info_RemovePrefixedKeys( info, '_' )`). A client-DLL cvar registered
  with `FCVAR_USERINFO` is put in the userinfo and every change is sent to the server (`cvar.c` `Cvar_UpdateInfo`).
  `ClientUserInfoChanged` (`server/client.cpp:716`) returns early before the player entity exists, so the very first value must also be read at spawn from
  the info buffer (`pfnGetInfoKeyBuffer`, as `player.cpp:774` does for `model`).
- **Registry:** `tf_weapon_registry` rows hold `classname`, `code`, `weaponClass`; the class names are stable (the asset codes changed in P15q / P15u, the
  class names did not). The test build adds dev rows (`weapon_devgrenade1-3`, `weapon_meter`); `weapon_tf_devprimary` exists only as an entity.
- **Bots:** `FL_FAKECLIENT`; `tf_bot_manager::IsBot`.
- **JSON:** rapidjson is available to the client (vcpkg feature `client`), used by `client/tf_weapon_data.cpp`.

## 3. Design

### 3.1 Data flow (this task)

```
%APPDATA%\TacticalForce\loadouts.json         (or %TF_LOADOUT_DIR%\loadouts.json)
        | read at client start (HUD_Init) and after every tf_dev_loadout_* command
        v
client.dll: tf_loadout_client  --sets-->  cvar _tfl (FCVAR_USERINFO)  "1,ak47,glock17,,m61,flashbang"
        | the engine sends the userinfo on connect and on every change (never to other clients: "_" prefix)
        v
server.dll: tf_loadout_server::OnUserInfo  (ClientUserInfoChanged, and a read of the info buffer at every equip)
        | ParseWire + validate against tf_loadout_choice (the catalogue)  -> per-player cached Loadout + notices
        v
PlayerSpawn (both rules classes, one shared function) -> Strip (keep the C4) -> game_player_equip -> Give (full carry) -> select -> TFLOADOUT log
```

### 3.2 The catalogue (`game_shared/tf_loadout_choice`, pure, compiled into client, server and later the menu)

One table, the only list of choosable weapons. A row: class name, wire token (the class name without `weapon_`), loadout slot, display name.
19 rows: 14 primaries, 3 secondaries, `weapon_m61` (Explosive), `weapon_flashbang` (Flash). Melee has no row. The C4, the dev weapons and any future weapon
are not choosable until a row is added. A self-test checks the table against the registry both ways (section 5).

Slots: `Primary`, `Secondary`, `Melee`, `Explosive`, `Flash` (5; the order of the wire fields).

### 3.3 The wire format (client to server)

- Userinfo key **`_tfl`** (private: the engine never sends `_` keys to other players).
- Value: `<version>,<primary>,<secondary>,<melee>,<explosive>,<flash>`; version `1`; each field empty or a token. Example
  `1,ak47,glock17,,m61,flashbang` (29 chars; the longest real combination is 35). At most **63** characters.
- Validation (server, `ParseWire`):
  - **Malformed** (the whole loadout is empty, one log line, one notice): longer than 63 chars; not exactly 6 fields; version not `1`.
  - **Per slot** (that slot is empty, the rest is kept, one notice naming it): a token that is not `[a-z0-9]{1,16}` or not a known weapon -> `unknown`
    ("AK47" in capitals is unknown: no forgiving match, never matched to another weapon); a choosable weapon in another slot's field -> `wrong-slot`;
    a known weapon that is not choosable (C4, dev weapons, the meter) -> `not-choosable`; anything in the melee field -> `melee-locked`.
  - An empty string or a missing key = an empty loadout (no message: a player with no profile simply gets nothing).
- The server keeps the **last** value it parsed; it re-parses only when the raw string changes (spam costs a string compare).

### 3.4 Equip (server, `server/tf_loadout_server.cpp`)

`tf_loadout_server::PlayerSpawn( pl, keepCarried )` is called by **both** rules classes in place of `TF_GiveDefaultLoadout` (SP/MP parity: one function):

1. Bot (`FL_FAKECLIENT`): today's path, unchanged (`game_player_equip`, `TF_GiveDefaultLoadout`, then `OnBotSpawn` in MP). `DefaultLoadout` stays as the
   bot loadout (renamed in a comment only; the data and its self-tests are unchanged).
2. Human: record the spawn point (`m_vecTfSpawnPoint`, `m_fTfHasSpawnPoint = true`) and clear `m_fTfWeaponUsed` (the weapon-used latch, renamed after the human's 2026-12-09 rule that any weapon action locks the B change; this task only stores and resets it at spawn, P15aq.3 sets and reads it; recorded here so
   the spawn hook is touched once). Refresh the cached loadout from the info buffer (`OnUserInfo( pl, value, "spawn" )`, a no-op when unchanged).
3. `keepCarried` is now never true for a human (NQ-5): `SkipSpawnLoadout` only answers true for a **bot** survivor. The parameter stays for bots only.
4. Else `Equip( pl, why )`: **Strip** -> touch `game_player_equip` (NQ-1) -> **Give** -> **select** -> log -> pending notices printed.

**Strip** (`Strip( pl, why )`): cancel a pending switch (`TF_CancelPendingSwitch`) and the drop key (`TF_DropKeyCancel`), abort a C4 plant in progress
(`tf_bomb::PlantAbort`), holster the active item (a pin-out grenade becomes safe; never `TF_ReleaseLiveGrenade`), then remove every item except the C4
(`TF_IsBomb()`) with `RemovePlayerItem` + `Kill` (never a weapon box), zero every ammo type except the C4's, clear `pev->viewmodel` / `weaponmodel` when
nothing is left, send `CurWeapon 0` like `RemoveAllItems`. Returns the count removed.

**Give** (`Give( pl, loadout, why )`): in slot order Primary, Secondary, Explosive, Flash: for a slot already holding a map item of that slot (NQ-1),
remove that item first; create the weapon with `TF_GiveLoadoutItem` (like `GiveNamedItem`, but returns the item and removes the entity if the touch did not
give it, so nothing is left on the floor); then top up its ammo type to `tf_ammo` `maxCarry` (`GiveAmmo( maxCarry - have )`): a gun keeps the loaded
rounds a new weapon of that class has (a full magazine), its reserve becomes the full carry of its type; MAC-10 + USP share `45acp`, the second top-up
finds it full (not doubled). A grenade's count is its ammo type: topped up to `maxCarry` = 2.

**Select:** primary, else secondary, else the explosive grenade, else the flashbang, else the kept C4, else nothing; selected with the first draw
(`draw_initial`), the same call the pickup deploy uses.

**New game:** SP new game / `map`, an MP map change, a TDM / FFA match restart (already strip + respawn), a new bomb-defuse match (a new map) all go through
`PlayerSpawn`. **Bomb defuse, every round start (NQ-5):** `CBombDefuseMode::StartRound` keeps its order: `StripC4` on every player, then the respawns,
then the C4 is given to one random Rebel, then `tf_bot_manager::OnRoundStart`. Changes:
`SkipSpawnLoadout( pl )` returns `pl == m_keepFor && FBitSet( pl->pev->flags, FL_FAKECLIENT )` (bots only); `RespawnSurvivor( p )` keeps its ammo
copy-back and the re-deploy of the active weapon **only for a bot**. For a human survivor it is the same `respawn( p, FALSE )`, so
`tf_loadout_server::PlayerSpawn` runs `Equip( pl, "round" )`: strip (picked-up weapons and the last round's weapons are removed, never a weaponbox; a pulled
pin made safe), then the loadout with a full carry. A dead human goes through `RespawnDead` (`RemoveAllItems` + `respawn`) and gets the same `Equip`.
**C4 at round start:** `StripC4` has already taken the old C4 before the respawns, so the strip finds none (and would keep one if found, OQ-D); the new C4 is
given **after** every `Equip`, so the strip can never remove it. If the C4 carrier's loadout is empty the C4 ends up in hand (the select rule: the C4 when
nothing else is carried); otherwise the loadout's primary stays in hand (a pickup never replaces the held weapon, P12m). The C4 is only kept by a strip
during a round (the B change of P15aq.3). An SP level change and a loaded save restore the player (no `Spawn`), so they keep what they carry (OQ-E);
the restore clears `m_fTfHasSpawnPoint` (no B change until the next spawn, P15aq.3).

### 3.5 Notices and logs

- A per-slot reject or a malformed value is remembered as **pending notices** with the parse; they are printed (`ClientPrint`, `HUD_PRINTTALK`) at the
  next equip (or at once when the player is alive), once per new raw value:
  `Loadout: Glock 17 was not given (it is not a primary weapon)`, `Loadout: "xyz" is not a weapon on this server`,
  `Loadout: the C4 cannot be chosen`, `Loadout: no melee weapon can be chosen yet`, `Loadout: the server could not read your loadout; you get nothing`.
- Log lines (real and test build; `ALERT( at_console )`):
  - `TFLOADOUT recv player=<i> src=<userinfo|spawn|apply|test> primary=<class|-> secondary=.. melee=- explosive=.. flash=.. rejected=<n> malformed=<none|too-long|fields|version>`
    (only when the raw value changes; at most `kLogBurst` 4 lines per player per `kLogWindow` 10 s, then the next line carries `suppressed=<n>`).
  - `TFLOADOUT reject player=<i> slot=<slot> token=<sanitised> why=<unknown|wrong-slot|not-choosable|melee-locked>`
  - `TFLOADOUT equip player=<i> why=<spawn|new-match|change|test> stripped=<n> kept-c4=<0|1> map-equip=<n> given=<class,..|none> active=<class|none> mode=<mode> sp=<0|1>`
  - `TFLOADOUT equip ... why=round round=<n>` for every human at a bomb-defuse round start (no `skip` line for humans any more).

### 3.6 The client side of this task (`client/tf_loadout_client.cpp`, shared `game_shared/tf_loadout_profile`)

- Registers `_tfl` (`FCVAR_USERINFO`, not archived: the file is the truth) in `HUD_Init`, loads the profile file and sets `_tfl` to
  `WireForSelected( store )` (empty when there is no profile or the file cannot be read; then a console line
  `Loadout: your saved loadouts could not be read (<reason>); you will get nothing`).
- The profile file model (`tf_loadout_profile`, client now, menu in P15aq.2): the JSON below, load / save (write to `loadouts.json.tmp`, then replace),
  operations (create / rename / delete / select profile, select loadout, place a weapon, clear a slot), marks, the wire.
- **Test build only** (`#ifdef TF_DEV_TESTS`), until the menu exists: `tf_dev_loadout_show`, `tf_dev_loadout_profile <name>` (create or select),
  `tf_dev_loadout_select <1-3>`, `tf_dev_loadout_set <1-3> <primary|secondary|melee|explosive|flash> <classname|->`, `tf_dev_loadout_wire "<raw>"`
  (sets `_tfl` raw, bypassing the file, for the malformed cases). Each file command saves and updates `_tfl`.

Profile file (format 1):

```json
{
  "format": 1,
  "selectedProfile": "Linh",
  "profiles": [
    {
      "name": "Linh",
      "selectedLoadout": 1,
      "loadouts": [
        { "primary": "weapon_ak47", "secondary": "weapon_glock17", "melee": "", "explosive": "weapon_m61", "flash": "weapon_flashbang" },
        { "primary": "weapon_awp",  "secondary": "weapon_hkusp",   "melee": "", "explosive": "",           "flash": "weapon_flashbang" },
        { "primary": "",            "secondary": "weapon_coltpython", "melee": "", "explosive": "", "flash": "" }
      ]
    }
  ]
}
```

Load rules: `format` missing or not 1 -> `NewerFormat` / `Unreadable` (nothing is overwritten without telling, P15aq.2); more than 10 profiles -> the first
10 kept; a duplicate name (case-insensitive) or an invalid name -> that profile dropped; `selectedLoadout` outside 1-3 -> 1; `selectedProfile` not found ->
the first profile; a slot naming a class this version does not know is **kept in the file** but left out of the wire (shown as unknown in P15aq.2).

## 4. Contract (signatures only)

```cpp
// game_shared/tf_loadout_choice.h  (pure; client, server, menu)
namespace tf_loadout_choice
{
enum class Slot : unsigned char { Primary = 0, Secondary, Melee, Explosive, Flash };
constexpr int kSlotCount = 5;
constexpr int kWireVersion = 1;
constexpr int kMaxWireLength = 63;
constexpr int kMaxTokenLength = 16;
constexpr const char *kUserInfoKey = "_tfl";
const char *SlotName( Slot s );		// "primary", "secondary", "melee", "explosive", "flash"; "" out of range
const char *SlotLabel( Slot s );	// "Primary", "Secondary", "Melee", "Explosive grenade", "Flashbang"

struct Choice { const char *classname; const char *token; Slot slot; const char *displayName; };	// { "weapon_ak47", "ak47", Slot::Primary, "AK-47" }
int Count( void );
const Choice &At( int index );
const Choice *FindByClassname( const char *classname );	// exact match; nullptr if not choosable
const Choice *FindByToken( const char *token );		// exact match

struct Loadout { const Choice *slot[kSlotCount]; };	// nullptr = empty
enum class Reject : unsigned char { None = 0, Unknown, WrongSlot, NotChoosable, MeleeLocked };
enum class Malformed : unsigned char { None = 0, TooLong, Fields, Version };
struct SlotReject { Slot slot; Reject why; char token[kMaxTokenLength + 1]; };	// token sanitised (printable, cut to 16)
struct Parsed { Loadout loadout; Malformed malformed; int rejectCount; SlotReject rejects[kSlotCount]; };
// isKnownWeapon: true for any class this build knows (the server passes a registry lookup); nullptr = every non-choosable token is Unknown
Parsed ParseWire( const char *wire, bool ( *isKnownWeapon )( const char *classname ));
int BuildWire( const Loadout &loadout, char *out, int size );	// length written, -1 if size is too small
const char *RejectName( Reject r );		// "", "unknown", "wrong-slot", "not-choosable", "melee-locked"
const char *MalformedName( Malformed m );	// "none", "too-long", "fields", "version"
}

// game_shared/tf_loadout_profile.h  (client + menu; rapidjson; std::string)
namespace tf_loadout_profile
{
constexpr int kFormat = 1, kMaxProfiles = 10, kLoadouts = 3, kNameMax = 24;
constexpr const char *kFileName = "loadouts.json";
constexpr const char *kDirEnv = "TF_LOADOUT_DIR";
struct Loadout { std::string slot[tf_loadout_choice::kSlotCount]; };	// stored class names, "" empty; unknown names kept
struct Profile { std::string name; int selectedLoadout = 0; Loadout loadouts[kLoadouts]; };	// 0-based in memory, 1-based in the file
struct Store { std::vector<Profile> profiles; int selectedProfile = -1; };
enum class LoadResult { Ok, Missing, Unreadable, NewerFormat };
struct LoadReport { LoadResult result; std::string detail; int droppedProfiles; };
LoadReport ParseJson( const char *text, Store &out );		// pure
std::string ToJson( const Store &store );			// pure
bool Directory( std::string &out );				// %TF_LOADOUT_DIR%, else %APPDATA%\TacticalForce; false if neither resolves
LoadReport LoadFile( const std::string &dir, Store &out );
enum class SaveResult { Ok, CannotCreateDir, CannotWrite };
SaveResult SaveFile( const std::string &dir, const Store &store, bool keepUnreadableCopy, std::string *keptAs );	// tmp then replace; P15aq.2 sets keepUnreadableCopy
enum class NameCheck { Ok, Empty, TooLong, Duplicate, BadChar, TooMany };
NameCheck CreateProfile( Store &s, const char *name );		// selects the new profile
NameCheck RenameProfile( Store &s, int index, const char *name );
bool DeleteProfile( Store &s, int index );			// the selected one -> the next, else the previous, else none
bool SelectProfile( Store &s, int index );
bool SelectLoadout( Store &s, int loadout );			// 0-2
enum class PlaceResult { Placed, NotChoosable, NoProfile };
PlaceResult PlaceWeapon( Store &s, int loadout, const char *classname, tf_loadout_choice::Slot *placed );	// into its own slot, replacing
bool ClearSlot( Store &s, int loadout, tf_loadout_choice::Slot slot );
unsigned LoadoutMarks( const Profile &p, const char *classname );	// bit i set = in loadout i + 1
std::string WireForSelected( const Store &s );			// "" when no profile; unknown names left out
}

// server/tf_loadout_server.h
namespace tf_loadout_server
{
constexpr int kLogBurst = 4;
constexpr float kLogWindow = 10.0f;
void OnUserInfo( CBasePlayer *pl, const char *wire, const char *source );	// re-parses only when the raw value changed
void PlayerSpawn( CBasePlayer *pl, bool keepCarried );				// both rules classes; bots take today's path
void Equip( CBasePlayer *pl, const char *why );					// Strip, game_player_equip (humans, NQ-1), Give, select, log, notices
int Strip( CBasePlayer *pl, const char *why );					// everything but the C4; never a weapon box
void Give( CBasePlayer *pl, const tf_loadout_choice::Loadout &l, const char *why );
CBasePlayerItem *TF_GiveLoadoutItem( CBasePlayer *pl, const char *classname );	// the given item, or nullptr (the entity is removed)
void OnRestore( CBasePlayer *pl );						// level change / save load: no spawn point until the next spawn
}

// server/player.h (CBasePlayer, new members; the first two saved in DATADESC)
Vector m_vecTfSpawnPoint; BOOL m_fTfHasSpawnPoint; BOOL m_fTfWeaponUsed;			// written here, read by P15aq.3
char m_szTfLoadoutRaw[64]; tf_loadout_choice::Parsed m_tfLoadout;			// the last parsed value (not saved: re-read from the userinfo)
bool m_fTfLoadoutNotice; int m_iTfLoadoutLogCount; float m_flTfLoadoutLogWindow; int m_iTfLoadoutSuppressed;

// server/gamerules/tf_mode.cpp, CBombDefuseMode
bool SkipSpawnLoadout( CBasePlayer *pl ) override { return pl && pl == m_keepFor && FBitSet( pl->pev->flags, FL_FAKECLIENT ); }	// NQ-5: bots only
void RespawnSurvivor( CBasePlayer *p );	// ammo copy-back and re-deploy only for a bot; a human survivor is re-equipped by PlayerSpawn
```

## 5. Tests to define

### 5.1 Client suite (new `client/tf_loadout_selftest.cpp`, command `tf_loadout_selftest`, registered in `client/hud.cpp` like `tf_grenade_selftest`; test build)

| Test | Covers |
|---|---|
| `TestLoadoutCatalogue` | 19 rows; 14 / 3 / 0 / 1 / 1 per slot; every class name in the registry; the slot matches `ItemInfo.iSlot` (0 primary, 1 secondary) and the grenade slot (M61 1 = Explosive, flashbang 2 = Flash); token = class name minus `weapon_`; display names unique and non-empty; no `Equipment` / `Tool` class, no dev class. |
| `TestLoadoutCatalogueCoversRegistry` | every non-dev registry row of class Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle, SubmachineGun or Grenade has a catalogue row (a future weapon fails here until it gets one); the C4 has none. |
| `TestLoadoutWireParse` | valid full; partial; `""` and nullptr (empty, malformed None); `1,,,,,` empty; wrong slot (`glock17` as primary, `m61` in the flash field, `flashbang` in the explosive field); unknown (`xyz`, `AK47`, a 17-char token); not-choosable (`c4`; `devgrenade1` and `meter` in the test build); melee non-empty (melee-locked, the rest kept); malformed too-long (64 chars), 5 fields, 7 fields, version `2`; reject tokens sanitised. |
| `TestLoadoutWireRoundTrip` | `BuildWire` then `ParseWire` for every row in its own slot; the longest real combination is <= 63; `BuildWire` with a too-small buffer returns -1. |
| `TestLoadoutUserInfoKey` | `_tfl` starts with `_` (private); key + longest value fit `MAX_KV_SIZE` 128. |
| `TestLoadoutFullCarry` | for every row: its ammo type resolves in `tf_ammo`, `maxCarry > 0`; M61 and flashbang `maxCarry == 2`; MAC-10 and USP resolve to the same type. |
| `TestLoadoutProfileJson` | valid file; `Missing`; garbage -> `Unreadable`; `format 2` -> `NewerFormat`; 11 profiles -> 10 kept, `droppedProfiles 1`; duplicate name dropped; `selectedLoadout 0 / 4` -> 1; unknown selected profile -> the first; an unknown class name kept in the store but absent from the wire; `ToJson` / `ParseJson` round trip. |
| `TestLoadoutProfileOps` | create (empty, 25 chars, duplicate in other case, a `"` / control char, an 11th: refused with the right `NameCheck`); rename (own name in other case allowed); delete the selected (next, previous, none); `PlaceWeapon` puts each row in its own slot and replaces; `weapon_c4` -> `NotChoosable`; no profile -> `NoProfile`; `ClearSlot`; `LoadoutMarks` bits with the same weapon in loadouts 1 and 3; `WireForSelected`. |

### 5.2 Server test `tf_test_loadout <client#> <stage>` (`server/game.cpp`, test build; prints `TFLOADOUTTEST <single-player|multiplayer> <stage>: ok|FAIL <why>`)

Stages run in **SP and MP** (map `fy_dust_c11` or a test map): `full` (AK-47 / Glock 17 / M61 / flashbang: 4 items, AK in hand, reserves at `maxCarry`, 2 + 2
grenades), `partial` (empty secondary: nothing for it), `empty` (nothing carried, no USP), `strip` (give a picked-up M4A1 and a Colt Python first, respawn:
they are gone, **no weaponbox** counted), `shared` (MAC-10 + USP: `45acp` = `maxCarry`), `pin` (pull an M61 pin, respawn: no live `CPlayerGrenade`,
`TF_LiveGrenadeCount` unchanged), `c4` (MP bomb defuse: the C4 is kept through `Equip`), `reject` (`1,glock17,ak47,,flashbang,m61`: nothing given for any of
the 4, 4 notices), `malformed` (64 chars: empty, one line), `spam` (100 `OnUserInfo` with alternating values: no crash, at most `kLogBurst` lines plus a
`suppressed=` line, the last value kept), `bot` (MP: a bot spawns with today's weapons, no `TFLOADOUT equip` line), `round` (MP bomb defuse, NQ-5, run
with `tf_dev_round_restart`: round 1 and round 2 each re-equip a **surviving** human who picked up an M4A1 and spent ammo: the M4A1 is gone, no weaponbox,
exactly the loadout with full reserves; a **dead** human gets the same; a human who changed `_tfl` during the round gets the new loadout), `round-c4`
(the Rebel who receives the C4 at the round start still holds it after his `Equip`, carries exactly one C4 and his loadout; the previous carrier no longer
has one), `round-bot` (a surviving bot keeps its weapons and gets its rolled primary as today; no `TFLOADOUT equip` line for it).

### 5.3 Existing tests that must change

**None.** `tf_loadout::DefaultLoadout` stays (now the bot loadout), so `TestDefaultLoadout`-style checks at `client/tf_weapons_selftest.cpp:252` and `:1791`
keep passing. The server tests in `server/game.cpp` give their weapons explicitly. If the developer finds a self-test or scripted run that relies on a human
spawning with the USP, it must be listed and this task goes **BLOCKED - awaiting human confirmation** before it is changed.
Note for every agent after this lands: an evidence run that needs a weapon gives it (`give`) or sets a scratch profile (`TF_LOADOUT_DIR`).

### 5.4 Evidence runs (test build, `TF_EXPECT_KIND=test`, worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`)

SP map and MP listen server with a second client: the full, partial, empty, strip, shared and reject cases with their `TFLOADOUT` lines, a restart of the
game showing the same loadout sent (remembered), a TDM match restart and an FFA restart resetting everyone, a bomb-defuse round restart re-equipping a surviving human who picked up a weapon (screenshot before and after: the picked-up weapon gone, the loadout in
hand, no weaponbox on the floor) and a dead one, the C4 carrier holding the C4 plus the loadout, a surviving bot keeping its weapons,
screenshots of the HUD after a spawn with a full loadout and with an empty one. **Real-build smoke run:** SP spawn with a profile, the `TFLOADOUT recv` and
`equip` lines, no `Host_Error`.

## 6. Files to create / change

Fork `game/primext`:
- new `game_shared/tf_loadout_choice.{h,cpp}`, `game_shared/tf_loadout_profile.{h,cpp}`
- new `server/tf_loadout_server.{h,cpp}`; change `server/player.{h,cpp}` (members, DATADESC, restore hook; `TF_GiveDefaultLoadout` comment: bots only),
  `server/gamerules/singleplay_gamerules.cpp` and `multiplay_gamerules.cpp` (`PlayerSpawn` calls `tf_loadout_server::PlayerSpawn`),
  `server/gamerules/tf_mode.cpp` (`SkipSpawnLoadout` bots only, `RespawnSurvivor` ammo copy-back bots only), `server/client.cpp` (`ClientUserInfoChanged` -> `OnUserInfo`), `server/game.cpp`
  (`tf_test_loadout`), `server/CMakeLists.txt`
- new `client/tf_loadout_client.{h,cpp}`, `client/tf_loadout_selftest.cpp`; change `client/hud.cpp` (init, self-test registration), `client/CMakeLists.txt`
- `TACTICAL_FORCE.md`: a "Loadouts (P15aq)" section (wire, catalogue, equip order, logs, `TF_LOADOUT_DIR`); update the lines that say every spawn gives
  the USP (113, 252, 1297, 1481: now "bots").

hl: `scripts\run.bat` header comment documents `TF_LOADOUT_DIR` (the variable passes through the environment; no logic change). Wiring rules **approved by the
human 2026-12-09** (the developer applies them in this task's hl PR, identical in `CLAUDE.md` and the three agents' "Project wiring - hl" blocks): **"New weapon -> add a loadout catalogue row"** in
`tf_loadout_choice` (`TestLoadoutCatalogueCoversRegistry` fails without it) and "evidence runs set `TF_LOADOUT_DIR` to a scratch folder".

## 7. Database, API, environment variables

- Database: none (one local JSON file per Windows user, section 3.6).
- API: none (game protocol: userinfo key `_tfl`, section 3.3).
- Environment variable **`TF_LOADOUT_DIR`**: optional; the folder of `loadouts.json`; default `%APPDATA%\TacticalForce`; example
  `D:\big-projects\hl\.tools\loadout`; read by client.dll (and the menu in P15aq.2) through `getenv` in `tf_loadout_profile::Directory`; a missing folder is
  created on the first save; not a secret.

## 8. Risks

- **Userinfo room:** the 256-byte userinfo already holds name, model, colours, rates and others. `_tfl` adds at most 4 + 63 chars. The evidence logs the
  userinfo length once; if the engine refuses the key (`Info string length exceeded` in the console) the fallback is a client command after connect
  (design note, not built now).
- **First spawn timing:** SP spawns the player in the same frame as the connect; the userinfo is already in the info buffer, so the read at spawn sees it.
  The evidence must show an SP first spawn with the loadout.
- **Map `game_player_equip`** may conflict with a slot: NQ-1 defines it.

## 9. Done when

Client suite and `tf_test_loadout` pass in SP and MP; x64 test and real builds succeed; evidence and the real-build smoke run are in
`p15aq1-loadout-server-equip/evidence/`; fork PR merged and tagged; hl PR bumps the gitlink; `TACTICAL_FORCE.md` updated.
