# Architecture design - 90. P15da.1 The server keeps the profile and the count

- **Task:** 90, P15da.1, feature **F71**. Decisions L1-L5, L8, L10, L11, L13, L14 (server side), L15, L16 of
  `loadout-profile-change-p15da/goal.md` ("Decisions (final, 2027-01-01)").
- **Depends on:** none. Task 91 (the client and the screen) depends on this one; task 92 on both.
- **Code read:** PrimeXT `tf-base-493` (`ba095ae2`): `server/tf_loadout_server.{h,cpp}` (`CheckConnect`, `EnforceValid`, `OnUserInfo`,
  `PlayerSpawn`, `Equip`, `CurrentVerdict`, `SendStatus`, `ThinkStatus`, `Apply`, `ClientCommand`), `server/client.cpp` (`ClientConnect`,
  `ClientDisconnect`, `ClientCommand`, `ClientUserInfoChanged`, `ServerActivate`), `server/user_messages.cpp`, `server/tf_chat_server.{h,cpp}`
  (`LoadoutNotes`), `game_shared/tf_chat_notes.h`, `game_shared/tf_loadout_choice.h`, `server/tf_loadout_test.cpp`, the engine's
  `SV_GetClientIDString` (read only: `ID_BOT`, `ID_LOOPBACK`, `ID_LAN` when `sv_lan`, else `ID_<hashed cd key>`).
- **Repos:** PrimeXT only (`tf/p15da1-profile-lock` from the latest `tf-base-N`), then the hl gitlink bump.

## Goal

The server holds each human's loadout profile for the map (its 3 loadout wires and the selected tab, never the name), counts his profile
changes (2 per map load, the joining profile free), refuses what the rules refuse, ignores every loadout outside that profile, and tells his
client the result.

## Design overview

```
client (task 91)                         server
 InitHUD / Change ──tf_loadout_profile 1 "w1" "w2" "w3" <sel>──► tf_loadout_lock_server::Receive
                                                                   │ tf_loadout_lock::ParseRequest  (malformed?)
                                                                   │ tf_loadout_choice::Validate x3 (invalid?)
                                                                   │ tf_loadout_lock::Decide         (Registered / Same / Changed / refusals)
                                                                   │ Table entry updated (per map, by identity)
                                                                   │ Changed: the selected wire becomes his loadout;
                                                                   │   gate Allowed -> Equip( "profile" ) now, else at the next spawn
                                                                   │ centre print + chat notes (L15)
 ◄── TFLoadSet x3 (the registered wires) + TFLoadProf (left, event, reason, flags, tag) ──┘
 _tfl userinfo / tf_loadout_apply ──► tf_loadout_server::OnUserInfo / the apply command
                                        └── locked (a registered entry) and the wire is not one of the 3 -> ignored, logged
```

- **The pure rule and the table are in shared code** (`game_shared/tf_loadout_lock`), so the client self-test covers every decision,
  the identity, reconnects and the reset without a server. The server module (`server/tf_loadout_lock_server`) only wires it to the engine.
- **"A game" = one map load** (L1, L13): the table is cleared in `ServerActivate`, which runs for every map load: the end-of-match vote,
  `changelevel`, a restart, and in single-player every level transition and every loaded save. A new round never touches it.
- **Identity (L5):** `auth id + "|" + IP without the port` (`tf_loadout_lock::IdentityKey`). The engine's auth id alone is not unique
  (`ID_LAN` for every LAN player, `ID_LOOPBACK` for the listen host). When another *connected* player already holds the same key (two
  instances on one PC, a LAN), the newcomer's key gets `#<slot>` appended, so two connected players never share an entry. A player who left
  gives his entry back (unowned) and the next connection with the same key takes it again: the count survives a reconnect.
- **Lazy attach:** a player is attached to his entry the first time the lock is asked about him in this map (`EntryFor`), which covers
  `ClientPutInServer`, a single-player restore (no `ClientPutInServer` after a transition) and the test stages alike. A slot remembers
  `(map serial, entry index)`; `ClientConnect` and `ClientDisconnect` clear the slot record.
- **The lock applies only to an entry that has a registered set.** A connection that never registered on this map (an old client, L16) keeps
  today's path exactly. An entry restored by a reconnect already has a set, so the lock applies from his first spawn (L12) even before his
  client registers again; `EntryFor` then seeds his loadout with the registered selected wire.
- **Bots** never reach the lock (every entry point returns early for `FL_FAKECLIENT`, as `OnUserInfo` and `Apply` do today).

## Database changes

None (no database). The per-map table lives in server memory and is never saved (a single-player save does not carry it: a loaded save is a
new map load, L13).

## API changes (client-server protocol; no HTTP API)

| Item | Kind | Contract |
|---|---|---|
| `tf_loadout_profile <v> "<wire1>" "<wire2>" "<wire3>" <selected>` | **new** client command (client -> server) | `v` = `tf_loadout_lock::kRequestVersion` (1). Each wire in double quotes (the engine splits an unquoted argument at commas), 0..79 characters (`tf_loadout_choice::kMaxWireLength`), `""` for an empty loadout (no profile: 3 empty wires, selected 1). `selected` 1..3. Exactly 6 arguments (argc 6). Handled in `tf_loadout_server::ClientCommand` before the mode commands. Any other shape = Malformed (refused, not counted, logged, no crash). The profile name is never an argument (L11). About 260 characters at most, below the engine's 2048 (`MAX_CMD_LINE`). |
| `TFLoadProf` | **new** user message (server -> one client), `REG_USER_MSG( "TFLoadProf", 6 )` | byte `left` 0..2; byte `event` (`ProfileEvent`: 0 Status, 1 Registered, 2 Changed, 3 Same, 4 Refused); byte `reason` (`Refusal`: 0 None, 1 NoChangesLeft, 2 Invalid, 3 ModeForbids, 4 Malformed); byte `flags` (bit 0 = Gun game now, the Change button greys; bit 1 = a registered set exists; bit 2 = applied now, bit 3 = kept for the next spawn); short `tag` = `SetTag` of the registered set (0 = none). **Sent only to a connection that has sent `tf_loadout_profile` on this map** (`Slot::knowsProfileMsg`): an old client never gets it (L16, AC14). When: after every `tf_loadout_profile`; at every spawn of such a connection; after `tf_loadout_status` from such a connection (the screen opening asks). |
| `TFLoadSet` | **new** user message (server -> one client), `REG_USER_MSG( "TFLoadSet", -1 )` | byte `index` 0..2; byte `selected` 0..2; string `wire` (<= 79 characters). Sent 3 times (index 0, 1, 2) **immediately before** each `TFLoadProf` whose flags bit 1 is set, same audience. Lets the screen show the registered loadouts when no saved profile matches any more (L12, task 91 AC3). Largest message 83 bytes. |
| `tf_loadout_apply` | **changed** (server side) | Before calling `Apply`, the command handler asks the lock: locked and the wire is not one of the 3 registered wires -> ignored (`TFLOADOUT profile lock ... src=apply`, a `SendStatus( Status )` so the screen does not wait, nothing equipped, no kick). An in-set wire -> `Apply` as today, and the entry's selected tab follows it (AC8: never counted). |
| `_tfl` userinfo | **changed** (server side) | `OnUserInfo` with source `userinfo` or `spawn`: locked and not in the set -> ignored (the player keeps the in-set wire he has; logged once per distinct ignored value). Source `test` (test build only) is never locked (see "Test-build exemption"). The P15bv.5 connect check (`CheckConnect`) and the kick for an invalid value (`EnforceValid`) run first and are unchanged. |
| `TFLoadout` | unchanged | Same 4 bytes. A profile change that equips now sends `Applied`, as Use now does. |

`tf_version.h` is not changed (L16).

## Environment variables

None. New test-build cvar only (`#ifdef TF_DEV_TESTS`): `tf_dev_loadout_profile_lock` (default `1`; `0` = the lock and the count are off:
every registration is free and nothing is ignored; for evidence recipes that set raw wires with `tf_dev_loadout_wire`). No real-game setting
(L2: the limit is a constant).

## Contract

### `game_shared/tf_loadout_lock.h` (new, pure: no engine calls; compiled into the server, the client and the menu DLL)

```cpp
namespace tf_loadout_lock
{
constexpr int kChangesPerMap = 2;          // L2: changed only by the human
constexpr int kRequestVersion = 1;          // the first argument of tf_loadout_profile
constexpr int kLoadouts = 3;
constexpr int kMaxEntries = 64;             // table cap; when full the oldest unowned entry is dropped
constexpr float kLegacyAfter = 10.0f;       // seconds after the first spawn of a map with no tf_loadout_profile -> "legacy" logged once

struct ProfileSet { char wire[kLoadouts][tf_loadout_choice::kMaxWireLength + 1]; int selected; };   // selected 0..2
bool SameSet( const ProfileSet &a, const ProfileSet &b );      // the 3 wires byte-equal (the selected tab is ignored): a renamed copy is the same, L10
int IndexInSet( const ProfileSet &s, const char *wire );       // 0..2, -1 when not one of the 3 (exact compare; null -> -1)
unsigned SetTag( const ProfileSet &s );                         // FNV-1a over the 3 wires with a separator, folded to 16 bits, never 0

enum class Malformed : unsigned char { None = 0, Args, Version, TooLong, Selected };
struct Request { ProfileSet set; Malformed malformed; };
Request ParseRequest( int argc, const char *const *argv );      // argv[0] = "tf_loadout_profile"

enum class ProfileEvent : unsigned char { Status = 0, Registered, Changed, Same, Refused };
enum class Refusal : unsigned char { None = 0, NoChangesLeft, Invalid, ModeForbids, Malformed };
struct Entry { ProfileSet set; bool hasSet = false; int changes = 0; int owner = -1; unsigned order = 0; };  // owner: slot 1..32, -1 = left
int ChangesLeft( const Entry &e );                               // max( 0, kChangesPerMap - changes )

struct DecideIn
{
	const Entry *entry;              // never null
	const Request *req;
	bool modeForbids;                // Gun game (tf_gungame_server::MatchOn)
	bool allValid;                   // tf_loadout_choice::Validate( ParseWire( w )) is Valid for all 3 wires
	bool lockOff;                    // test build tf_dev_loadout_profile_lock 0
};
struct DecideOut { ProfileEvent event; Refusal refusal; bool counts; };
// order (AC20): Malformed -> Refused/Malformed; no set yet -> Registered (free, even in Gun game, even with 0 left);
// SameSet -> Same; modeForbids -> Refused/ModeForbids; !allValid -> Refused/Invalid; left == 0 (and !lockOff) -> Refused/NoChangesLeft;
// else Changed (counts = !lockOff). The first registration is stored as sent, whatever the validity of its wires (AC20 order: it is
// decided before the validity check): an invalid wire of it is still handled by today's P15bv.5 path (connect refusal, EnforceValid kick)
// the moment it is used; the profile he joins with was already checked by the menu gate and the connect check.
DecideOut Decide( const DecideIn &in );

// identity (L5)
std::string IdentityKey( const char *authId, const char *address );   // "<auth>|<ip>"; the port (":27005") removed; null -> ""
class Table                                                          // pure, one per server; the server module owns the instance
{
public:
	void Reset( void );                                             // map load: every entry and slot record gone; serial + 1
	int Attach( int slot, const char *authId, const char *address ); // the entry index for this slot: its own record if attached this map,
	                                                                 // else an unowned entry with the key (reconnect), else a new one;
	                                                                 // a key held by another connected slot -> key + "#<slot>"
	void Detach( int slot );                                         // disconnect: the entry stays (owner -1), the slot record clears
	Entry *At( int index );
	int Count( void ) const;
	unsigned Serial( void ) const;
};

// the in-game texts (shared with the menu, task 91)
const char *RefusalText( Refusal r );        // "", "No profile changes left on this map", "That profile has an invalid loadout",
                                             // "Loadouts are not used in Gun game", "The profile could not be read"
const char *EventName( ProfileEvent e );     // "status", "register", "change", "same", "refuse"
const char *RefusalName( Refusal r );        // "none", "no-changes-left", "invalid", "mode", "malformed"
}
```

### `server/tf_loadout_lock_server.h` (new)

```cpp
namespace tf_loadout_lock_server
{
void LevelStart( void );                                     // ServerActivate: Table::Reset, log "TFLOADOUT profile reset map=<name>"
void OnConnect( edict_t *e, const char *address );           // ClientConnect: remember the address of the slot, clear its record
void OnDisconnect( edict_t *e );                              // ClientDisconnect: Table::Detach
tf_loadout_lock::Entry *EntryFor( CBasePlayer *pl );          // humans only (null for a bot); lazy Attach; seeds the loadout on a restored set
bool Locked( CBasePlayer *pl );                               // an entry with a set (and the test-build lock on, not suspended)
bool Allows( CBasePlayer *pl, const char *wire, const char *src );  // !Locked or in the set; a refusal logs (once per distinct value per source)
void NoteInSetWire( CBasePlayer *pl, const char *wire );      // an accepted in-set wire (apply, userinfo): the entry's selected tab follows it
void Receive( CBasePlayer *pl, int argc, const char *const *argv );  // the tf_loadout_profile command (the test stages call it too)
void SendState( CBasePlayer *pl, tf_loadout_lock::ProfileEvent e, tf_loadout_lock::Refusal r, unsigned flagsExtra );  // TFLoadSet x3 + TFLoadProf, only to a knowing connection
void OnSpawn( CBasePlayer *pl );                              // PlayerSpawn (humans): the state to a knowing connection; the legacy timer starts
void Think( CBasePlayer *pl );                                // from ThinkStatus: "TFLOADOUT profile legacy player=" once, kLegacyAfter after the first spawn
#ifdef TF_DEV_TESTS
void RegisterDevCvar( void );                                 // tf_dev_loadout_profile_lock
void TestSuspend( CBasePlayer *pl );                          // OnUserInfo( "test" ) calls it: the lock is off for him until his next Receive
void TestReconnect( CBasePlayer *pl );                        // Detach + Attach of his slot with the same identity (the reconnect path)
void TestIdentity( CBasePlayer *pl, const char *auth, const char *address );  // stage override of the identity
int TestLines( const char *kind );                            // counts of "TFLOADOUT profile <kind>" lines
#endif
}
```

### Changes in existing server code

- `server/tf_loadout_server.cpp`
  - `OnUserInfo( pl, wire, source )`: after the unchanged-value compare and before storing, `if( !tf_loadout_lock_server::Allows( pl, wire,
    source ))` return (the stored value, `parsed` and `equipped` stay; no `EnforceValid`, no notices). An allowed value from `userinfo`
    calls `NoteInSetWire`. Source `test`: `TestSuspend( pl )` first (test build only).
  - New internal `SetFromProfile( pl, wire )`: stores the wire as the player's value, bypassing the lock (the same body as the store part of
    `OnUserInfo`, source `profile`).
  - `PlayerSpawn` (humans): `EntryFor( pl )` before the `OnUserInfo( ..., "spawn" )` re-read (seeds a restored set), `OnSpawn( pl )` at the end.
  - `ClientCommand`: `tf_loadout_profile` -> `Receive`; `tf_loadout_apply` -> `Allows( pl, wire, "apply" )` first (refused: log, `SendStatus(
    Status )`, return), then `Apply` as today and `NoteInSetWire`. `tf_loadout_status` additionally calls `SendState( Status )` for a knowing
    connection. `Apply()` itself is unchanged (the existing stages call it directly).
  - `ThinkStatus`: calls `tf_loadout_lock_server::Think( pl )`.
- `Receive` flow (in `tf_loadout_lock_server.cpp`): `ParseRequest` -> validate the 3 wires (`Validate( ParseWire( w, IsKnownWeapon ))`) ->
  `Decide` (`modeForbids = tf_gungame_server::MatchOn()`) -> on Registered / Changed store the set (Changed: `changes + 1`) and call
  `SetFromProfile( selected wire )`; Same: `SetFromProfile( selected wire )` (an in-set tab, no count); then for **Changed only**:
  `CurrentVerdict( pl ) == Allowed` and the wire differs from `equipped` -> inside `CTfServerSwitchScope( pl, "loadout-profile" )`
  `Equip( pl, "profile" )`, `SendStatus( Applied )`, centre print "Profile changed (N changes left on this map)", `LoadoutNotes( Applied )`
  (today's him + teammates texts); otherwise centre print and the self-only note of L15. Refused: centre print and the self note of the
  reason. Registered: nothing printed. Always `SendState`. The double-click case is two commands judged in order (the second is Same).
- `server/client.cpp`: `ClientConnect` -> `tf_loadout_lock_server::OnConnect( pEntity, pszAddress )` (after the two connect checks);
  `ClientDisconnect` -> `OnDisconnect( pEdict )`; `ServerActivate` -> `LevelStart()` (next to `tf_chat_server::LevelStart`).
- `server/user_messages.cpp` and its header: `gmsgTFLoadProf`, `gmsgTFLoadSet` (definitions above).
- `game_shared/tf_chat_notes.{h,cpp}`: `ApplyOutcome` gains `ProfileNextSpawn` and `ProfileRefused` (appended; existing values keep their
  numbers); `LoadoutFacts` gains `int changesLeft` and `const char *refusal`. Texts: `ProfileNextSpawn` -> self only "Profile changed (N
  changes left on this map). Its Loadout <n> will be used at your next spawn" (the already-in-use variant: "Profile changed (N changes left on
  this map)."), `ProfileRefused` -> self only "<RefusalText>" (Invalid: "That profile has an invalid loadout (Loadout <n>: <ValidityText>)");
  Same -> self only "Same profile: nothing changed". Never the profile name (AC16), never to an enemy (the audience code is unchanged).
- `server/tf_chat_server.{h,cpp}`: `LoadoutNotes` gains the two new outcomes through a new overload `ProfileNotes( pl, outcome, number, left,
  refusalText, given )` (multiplayer only, as today; single-player gets the centre print only, AC15).
- The build lists: `game_shared/tf_loadout_lock.cpp` into the server, the client and the menu targets; `server/tf_loadout_lock_server.cpp`
  and `server/tf_loadout_lock_test.cpp` into the server target.

### Log lines (both builds; never a profile name, AC16, AC19)

- `TFLOADOUT profile register player=<n> id=<first 8 of key> left=<l> tag=<t> sel=<1-3>`
- `TFLOADOUT profile change player=<n> id= left=<l> tag=<t> sel= applied=now|next-spawn|in-use verdict=<VerdictName>`
- `TFLOADOUT profile same player=<n> left=<l> tag=<t>`
- `TFLOADOUT profile refuse player=<n> left=<l> why=<no-changes-left|invalid|mode|malformed> [loadout=<1-3> detail="<ValidityText>"] [arg=<Malformed>]`
- `TFLOADOUT profile lock player=<n> src=<userinfo|spawn|apply> why=not-in-profile tag=<WireTag of the ignored wire>` (once per distinct value per source)
- `TFLOADOUT profile legacy player=<n>` (once per map per connection)
- `TFLOADOUT profile reset map=<name> entries=<n>`; `TFLOADOUT profile attach player=<n> id= entry=<i> restored=0|1 clash=0|1`
- `TFLOADOUT profile sent player=<n> event=<name> left=<l> flags=<f>` (developer 2, the AC17 check)

### Test-build exemption (keeps every existing stage unchanged)

Every existing server test (`tf_test_loadout`, `tf_test_gungame`, zombie, survivor, nemesis, VIP, armour, ghost stages) sets wires through
`OnUserInfo( pl, wire, "test" )` and `Apply()` directly. With a current client connected, that client has registered at its HUD start, so
those wires would be locked. Therefore, in the test build only, `OnUserInfo( ..., "test" )` calls `TestSuspend( pl )`: the lock is off for
that player until his next `Receive` (his client registers again only at the next map or a Change). `Apply()` is unchanged (the lock sits
in the command handler). No existing test file changes.

## Tests to define

### Client self-test (`client/tf_loadout_selftest.cpp`, added to the existing run list; pure functions of `tf_loadout_lock`)

- `TestProfileRequestParse`: good request; argc 5 and 7 (Args); version 0 and 2 (Version); an 80-character wire (TooLong); selected 0 and 4
  (Selected); empty wires accepted; null argv entries do not crash.
- `TestProfileDecideOrder`: every outcome and its order: malformed beats everything; first registration is free with 0 left, in Gun game and
  never counts; same set (selected tab different) -> Same; Gun game -> ModeForbids before Invalid; invalid before NoChangesLeft; 0 left ->
  NoChangesLeft; 2 then 1 left -> Changed with `counts`; `lockOff` -> Changed, not counted.
- `TestProfileSetCompare`: `SameSet` ignores the selected tab; a renamed copy (same wires) is the same; same name with one wire different is
  not (the name is not in the set at all); `IndexInSet` exact (a wire differing by one character, `""`, null).
- `TestProfileSetTag`: stable, never 0, differs for two sets that differ in one wire, differs when two wires swap places.
- `TestProfileIdentity`: `IdentityKey` strips the port, keeps `loopback`, null-safe; `Table`: attach, detach, re-attach restores the entry
  (count and set kept); two connected slots with the same key get two entries (clash suffix) and the second never overwrites the first; the
  listen host (`ID_LOOPBACK|loopback`) is apart from a LAN instance on 127.0.0.1; `Reset` clears everything and bumps the serial; the cap
  drops the oldest unowned entry, never an owned one.
- `TestProfileNoteTexts`: the new `tf_chat_notes` texts for ProfileNextSpawn (N = 1, 0), ProfileRefused (each reason), Same; no text contains a
  profile name passed in by mistake (the facts carry none).
- **Existing client self-tests changed: none.**

### Server stages (`server/tf_loadout_lock_test.cpp`, reached through one new `else if( RunProfileStage( pl, stage, r ))` line and the usage
text in `tf_test_loadout`'s dispatcher; each stage calls `Receive` with a built argv, as the command does)

`profile-register`, `profile-change` (2 -> 1 -> 0, the set and the selected wire stored), `profile-same` (renamed copy, selected tab changes,
nothing counted), `profile-limit` (the third refused, the loadout kept), `profile-invalid` (over budget and a rejected token: refused with the
loadout number, no kick, no count), `profile-malformed` (each Malformed), `profile-lock-userinfo` (a `_tfl` of another profile through the real
`ClientUserInfoChanged` path: ignored, no kick, one log line; an in-set wire accepted and the selected tab follows), `profile-lock-apply` (the
command path refuses, `Apply()` with an in-set wire works, not counted), `profile-now` (alive at the spawn: equipped at once, `TFLoadout`
Applied, the Applied notes), `profile-next-spawn` (dead, far, weapon used, before the first spawn: not equipped, used at the respawn, counted),
`profile-reconnect` (`TestReconnect`: count and set kept; a different profile with 1 left counts; with 0 left the registered one is equipped
at the spawn, AC13), `profile-clash` (`TestIdentity` gives a second human the same auth id and address: two entries), `profile-mapchange`
(`LevelStart`: 2 left, the next registration free; a pending next-spawn change is gone), `profile-gungame` (with `tf_dev_gungame_force`:
refused ModeForbids, first registration still free), `profile-legacy` (no `Receive`: any valid wire used, no `TFLoadProf` sent, one legacy line
after 10 s), `profile-bot` (a bot's `Receive` and `Allows` do nothing), `profile-rounds` (bomb defuse: a round restart keeps the count),
`profile-notes` (MP: him and a teammate get the texts, an enemy nothing; SP: centre print only). Run in **single-player** (`profile-register`,
`-change`, `-limit`, `-now`, `-next-spawn`, `-mapchange` via a level transition, `-lock-userinfo`) and **multiplayer** (all). Each prints
`TFLOADOUTTEST <stage>: ok|FAIL <why>`.

- **Existing tests that must change: none** (the test-build exemption above keeps every existing stage's path; the dispatcher only gains a
  branch and usage words).

## Files to create / change

- Create: `game/primext/game_shared/tf_loadout_lock.h`, `game/primext/game_shared/tf_loadout_lock.cpp`,
  `game/primext/server/tf_loadout_lock_server.h`, `game/primext/server/tf_loadout_lock_server.cpp`,
  `game/primext/server/tf_loadout_lock_test.cpp` (test build only).
- Change: `game/primext/server/tf_loadout_server.{h,cpp}`, `game/primext/server/client.cpp`, `game/primext/server/user_messages.cpp` (and its
  header), `game/primext/game_shared/tf_chat_notes.{h,cpp}`, `game/primext/server/tf_chat_server.{h,cpp}`,
  `game/primext/server/tf_loadout_test.cpp` (dispatcher branch and usage only), `game/primext/client/tf_loadout_selftest.cpp` (new cases),
  the CMake source lists of the server, client and menu targets.
- Plan folder: `implementation-plan.md` (developer), `evidence.md` (developer).

## Evidence (short; test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

One multiplayer listen run (`+maxplayers 4`, a bot) running the stage list, one single-player run of the SP stages, both logs scanned for
`TFLOADOUTTEST ... FAIL`, `Host_Error` and a profile name; the client self-test output; one real-build smoke (`scripts\smoke-map.bat`).

## Done when

The test and real builds succeed (x64); `tf_loadout_selftest` passes with the new cases; every `profile-*` stage prints ok in single-player
and multiplayer; the existing `tf_test_loadout` stages still pass (spot run: `change`, `twice`, `budget-over-kick`, `packs-apply`); the smoke
run is clean; conventions met (test code `#ifdef TF_DEV_TESTS`, logs in both builds, no engine change, `tf_version.h` untouched).
