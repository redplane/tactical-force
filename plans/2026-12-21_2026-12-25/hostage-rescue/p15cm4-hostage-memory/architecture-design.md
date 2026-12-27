# P15cm.4: Hostage memory across rounds: architecture design

- **Task:** `p15cm4-hostage-memory`, feature F15cm.4. **Depends on:** P15cm.3.
- **Status:** ready. Fork branch `tf/p15cm4-hostage-memory`.

## Goal

A per-map memory of the hostage killers and of the hostages killed while following, which makes hostages refuse a known Special Force killer
and lowers every hostage's obey chance, plus the -1 frag for a hostage kill and the next-round penalty of the player who killed the last hostage.

## Decisions applied

H28 (the -1 frag), H30, H31, H32 (no stacking: architect conservative), H33 (global: architect conservative), H34 (bots and Rebels included:
architect conservative).

**Adaptation of H30 (reported to the human):** the accepted answer says "name plus the handshake client id when present". The handshake has no
client id (only the server's `sv_tf_id`). The design uses the engine's auth id (`GETPLAYERAUTHID`) as the client id when it is a real id; LAN /
bot / unknown ids (`BOT`, `STEAM_ID_LAN`, `VALVE_ID_LAN`, `UNKNOWN`, `HLTV`, `STEAM_ID_PENDING`, empty) count as absent, so such a player is keyed
by name only.

## Database changes / API changes / Environment variables

- Database: none (the memory is in server memory for the map; never written to disk). HTTP API: none. Environment variables: none.
- **Wire:** none. **Console (test build only):** `tf_dev_hostage_memory` (prints the memory), `tf_dev_hostage_memory_clear`.

## Contract

### `game_shared/tf_hostage_memory.{h,cpp}` (new, pure; client + server CMake lists)

```cpp
namespace tf_hostage_memory
{
constexpr int kMaxKillers = 32;
constexpr float kRefuseChance = 0.50f;				// H32, not stacked
constexpr float kRefuseBackAway = 5.0f * 39.37f;		// u, H32
constexpr float kDropPerDeath = 10.0f;				// percentage points, H33
constexpr float kBraveFloor = 30.0f, kNeutralFloor = 10.0f;	// H33
constexpr float kPenaltyChance = 0.80f;				// H34
struct PlayerKey { char name[32]; char id[40]; };		// id "" = absent
PlayerKey MakeKey( const char *name, const char *authId );	// a non-real auth id (the list above, case-insensitive) -> id ""
bool SameKey( const PlayerKey &a, const PlayerKey &b );		// both ids present: the ids equal; else the names equal (exact)
bool IsRealAuthId( const char *authId );

struct MapMemory
{
	PlayerKey sfKillers[kMaxKillers]; int nSfKillers;	// Special Force players who killed a hostage (H32), no duplicates
	int followingDeaths;				// hostages killed while following (H33), any killer (also the world)
	PlayerKey penalised; bool penaltyPending;	// the last-hostage killer of the round that just ended (H34), next round only
};
void Clear( MapMemory &m );					// map start (H31)
// a hostage died: killerIsSf adds the key (when the killer is a player on Special Force at the kill); wasFollowing adds a following death
void NoteHostageDeath( MapMemory &m, const PlayerKey *killer, bool killerIsSf, bool wasFollowing );
void NoteLastHostageKiller( MapMemory &m, const PlayerKey *killer );	// nullptr (world) -> no penalty
bool IsSfKiller( const MapMemory &m, const PlayerKey &k );
// H33: the obey chance with the drop; replaces P15cm.3's ObeyChance body (tf_hostage_rules::ObeyChance forwards here)
float ObeyChance( tf_hostage_rules::Trait t, int followingDeaths );	// Coward 0; Neutral max( kNeutralFloor, 50 - 10 d ); Brave max( kBraveFloor, 80 - 10 d ); d < 0 -> 0
bool RollRefuses( float roll );					// roll < kRefuseChance
bool RollPenalty( float roll );					// roll < kPenaltyChance
// H34: the penalty loadout: primary cleared, explosive and flashbang counts 0, the melee kept, the secondary kept or the HK USP when empty
void PenaltyLoadout( tf_loadout_choice::Loadout &l );
}
```

### Server

- **`server/tf_hostage_server.{h,cpp}`** owns one `MapMemory` (cleared in `BeginMap`), and:
  - `OnKilled` (P15cm.1) adds: the killer's key (a player attacker; the grenade's owner; the C4 planter), `NoteHostageDeath`, and for a player
    killer `AddPoints( -1, TRUE )` with the ScoreInfo update (H28). Log `TFHOSTAGE memory killer=<name> sf=<0|1> following=<0|1>
    followingDeaths=<n>`.
  - at the round end with `Why::LastHostageKilled`: `NoteLastHostageKiller` (the latched last killer; P15cm.1 latches his index and key at the
    kill, so a killer who left is still known by key).
  - `RoundStartRolls()` (called from `CHostageMode::OnRoundSpawned`, after the hostages were recreated): every hostage rolls `RollRefuses` once per
    entry of `sfKillers`; the refused keys are stored on the hostage. Log `TFHOSTAGE refuse ent=<e> killer=<name>` per refusal.
  - `ApplyPenalty()` (same call, before the rolls): for every player whose key matches `penalised` (human or bot, either team), `RollPenalty`;
    on success remove every item whose registry row is a Primary-slot weapon or a grenade (not the C4, which the bomb rules own; not the melee)
    and give `weapon_hkusp` when he has no Secondary-slot weapon (`tf_loadout_server::TF_GiveLoadoutItem` + `TopUpReserve`). A human's own
    loadout is not changed (the profile stays; next round he is equipped as usual). `penaltyPending` cleared. Log `TFLOADOUT hostage-penalty
    player=<name> roll=<r> applied=<0|1>`.
- **`server/npc/npc_hostage.{h,cpp}`**: `bool Refuses( const CBasePlayer *pl ) const` fills `CallFacts::refusesCaller`; `ObeyChance` uses
  `followingDeaths` from the server memory; a refused SF player within `kRefuseBackAway`: the hostage walks 3 m away from him along the navigation
  (not to cover; at most once per 2 s; never while following someone, H32), `Say( Flee )`.
- **`server/gamerules/tf_hostage_mode.cpp`**: `OnRoundSpawned` calls `ApplyPenalty` then `RoundStartRolls`; `OnLevelStart` clears through
  `BeginMap`.

## Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_hostage_memory.{h,cpp}` | new |
| `game_shared/tf_hostage_rules.cpp` | `ObeyChance` forwards to the memory rule |
| `server/tf_hostage_server.{h,cpp}` | memory, frags, rolls, penalty |
| `server/npc/npc_hostage.{h,cpp}` | refusal, back-away |
| `server/gamerules/tf_hostage_mode.cpp` | the round-start calls |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | `game_shared/tf_hostage_memory.cpp` |
| `client/tf_hostage_selftest.cpp` | tests below |
| `TACTICAL_FORCE.md` | the memory rules |

## Tests to define (`client/tf_hostage_selftest.cpp`)

- `TestHostageKeys`: `IsRealAuthId` for each non-real value (case-insensitive) and `STEAM_0:1:123`; `MakeKey` blanks a LAN id; `SameKey`: both ids
  equal with different names -> same; both ids different with the same name -> not; one id absent -> by name; long names cut at 31.
- `TestHostageMemory`: `Clear`; `NoteHostageDeath` with an SF killer (added once on two kills), a Rebel killer (not added), the world (nullptr:
  only the following death counts), following / not following; `IsSfKiller`; `NoteLastHostageKiller` nullptr -> no pending penalty.
- `TestObeyDrop`: d = 0..6 for neutral (50, 40, 30, 20, 10, 10, 10) and brave (80 ... 30, 30), coward 0, d = -1 -> as 0.
- `TestRolls`: `RollRefuses` 0.49 / 0.50, `RollPenalty` 0.79 / 0.80.
- `TestPenaltyLoadout`: a full loadout -> primary empty, grenades 0, secondary and melee kept; no secondary -> `weapon_hkusp`; the result passes
  `tf_loadout_choice::Validate` (the budget is not exceeded).

**Server stages** (added to `tf_test_hostage`): `memory-refuse` (an SF bot kills a hostage; next round with a forced roll the refusal lines and a
call -> Refused even at 1 m; the back-away), `memory-drop` (two hostages killed while following; next round a neutral's obey chance is 30 in the
call line), `penalty-human` and `penalty-bot` (the last hostage killed by each; next spawn: no primary, no grenade, the secondary and the knife;
a forced failing roll -> full kit), `penalty-rebel`, `memory-clear` (a `changelevel` clears it).

**Existing tests that must change:** none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

`cs_office`, 3 v 3 bots and the host: the stages above, the `TFHOSTAGE memory`, `TFHOSTAGE refuse` and `TFLOADOUT hostage-penalty` lines; a
screenshot of the penalised host's weapon slots (secondary and knife only); the scoreboard frag change after a hostage kill and after a rescue.
Real-build smoke on `cs_office`.

## Done when

Both builds compile, the tests and stages pass, the evidence is recorded, the fork PR is merged and tagged, the hl gitlink PR merged.
