# P15cm.1: Hostage rescue mode on cs_ maps: architecture design

- **Task:** `p15cm1-hostage-mode`, feature F15cm.1. **Depends on:** none.
- **Status:** ready (decisions H1 to H40 accepted by the human 2026-12-26; the existing-test changes below are confirmed by H40).
- **Code read:** hl `28884ba`, fork `tf-base-392` (gitlink `6a667e3`). Fork branch `tf/p15cm1-hostage-mode` from `tf-base-392` (or the latest tag).

## Goal

A multiplayer team-round mode `Mode::HostageRescue` (7) that `cs_` maps (Default and Ghost game plays) and `tf_mode hostage` play, with
hostages placed from the map, rescue zones, the round decision of H25 to H27, and the hostages put back at every round start.

## Decisions applied

H1, H2, H3, H4 (removal / replacement part), H13, H25, H26, H27, H29, H40. The behaviour of the hostage (H5 to H24) is P15cm.2 and P15cm.3;
in this task the hostage is a **shell**: model, 100 HP, takes damage, dies (the CNpcBase corpse), can be rescued (a test command makes it follow
a player in a straight line so the zones and the round decision can be tested end to end).

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none.
- **Wire (game protocol), changed:** the `TFMode` byte gains the value **7** (`hostage-rescue`). An older client treats an unknown value as no
  team rounds (its HUD shows no team frames); `tf_version.h` is not changed (as P15ba.1 and P15ci.1). The handshake `sv_tf_gameplay` stays
  "Team Rounds" for this mode (no new key: the menu needs no change).
- **Console (server, both builds), new word:** `tf_mode hostage` (also `hr`, `rescue`, letter case and spaces ignored).
- **Console (test build only), new:** `tf_test_hostage <stage>` (scripted stages, below), `tf_dev_hostage_follow <hostage ent> <player>` (the
  shell's straight-line follow; removed again in P15cm.3 when the real following exists).
- Environment variables: none.

## Contract

### `game_shared/tf_game_mode.{h,cpp}` (changed)

```cpp
enum class Mode : unsigned char { Classic = 0, BombDefuse = 1, TeamDeathmatch = 2, FreeForAll = 3, Elimination = 4, VipAssassination = 5,
                                  Zombie = 6, HostageRescue = 7 };	// P15cm.1: 7 = hostage rescue team rounds
// FromSetting: "hostage" / "hr" / "rescue" -> HostageRescue (known)
// FromMapName: "cs_" -> HostageRescue, missing = None (Missing::Hostage stays in the enum, never produced again, as Missing::Vip)
// HasTeams, PlaysTeamRounds: + HostageRescue
// Resolve: single-player downgrades HostageRescue to Classic (spDowngraded, requested = HostageRescue); Ghost on cs_ -> HostageRescue + ghost
// Name( HostageRescue ) == "hostage-rescue"
bool KeepsHostages( Mode m );	// HostageRescue only (the map filter and the rescue zones ask it)
```

### `game_shared/tf_round_rules.{h,cpp}` (changed)

```cpp
enum class Why : unsigned char { ..., HumansInfected, ZombiesEliminated,
	HostagesRescued, HostagesNotRescued, LastHostageKilled, HostagesDead };	// P15cm.1: appended
enum class HostageKiller : unsigned char { None = 0, Rebel, SpecialForce };	// the team of the player who killed the last hostage; None = the world
struct HostageCounts { int total, alive, rescued, dead; HostageKiller lastKiller; };	// alive = living and not rescued; total = alive + rescued + dead
// P15cm.1 (H25 to H27), first match wins: nobody on a team -> none; the one-team rule off and a team with no player -> none;
// total == 0 -> DecideElimination( c, clockExpired, roundsWithOneTeam ) (H1: a map with no hostage);
// (a) dead == total -> lastKiller Rebel: SpecialForce / LastHostageKilled; lastKiller SpecialForce: Rebel / LastHostageKilled; None: Draw / HostagesDead;
// (b) alive == 0 && rescued > 0 -> SpecialForce / HostagesRescued;
// (c, d) Eliminated( c, false ) (every Rebel dead -> SF; every SF dead -> Rebel; both -> Draw / AllDead);
// (e) clockExpired && alive > 0 -> Rebel / HostagesNotRescued (no majority rule, H25 architect conservative); clockExpired otherwise -> Draw / TimeUp.
Decision DecideHostage( const Counts &c, const HostageCounts &h, bool clockExpired, bool roundsWithOneTeam );
// WhyName: "hostages-rescued", "hostages-not-rescued", "last-hostage-killed", "hostages-dead"
```

### `game_shared/tf_hostage_rules.{h,cpp}` (new, pure, client + server + menu-free)

```cpp
namespace tf_hostage_rules
{
constexpr float kInchesPerMeter = 39.37f;
constexpr float kHealth = 100.0f;					// H12
constexpr float kInfoRescueHalfWidth = 64.0f, kInfoRescueHalfHeight = 64.0f;	// H29: info_hostage_rescue, a 128 u box (as tf_navmesh_world)
constexpr float kSpawnRescueRadius = 4.0f * kInchesPerMeter;		// H29: the fallback, within 4 m of a Special Force spawn point
constexpr float kSpawnRescueHeight = 72.0f;				// u above and below the spawn point's origin
enum class ZoneKind : unsigned char { Brush = 0, Point, SpawnFallback };
struct Zone { ZoneKind kind; float mins[3], maxs[3]; float centre[3]; float radius; };	// Brush / Point: the box; SpawnFallback: centre + radius (+/- height)
Zone BrushZone( const float mins[3], const float maxs[3] );
Zone PointZone( const float origin[3] );
Zone SpawnZone( const float origin[3] );
bool Inside( const Zone &z, const float point[3] );
// the zones of a map: the brush and point zones when there is at least one; else one SpawnFallback per Special Force spawn; returns the count (<= cap)
int BuildZones( const Zone *brushAndPoint, int nBrushAndPoint, const float (*sfSpawns)[3], int nSpawns, Zone *out, int cap );
bool InsideAny( const Zone *zones, int n, const float point[3] );
// the map filter (H2, H3, H4): true = the entity is refused at spawn
bool IsHostageClass( const char *classname );			// hostage_entity, func_hostage_rescue, info_hostage_rescue (case-insensitive)
bool IsScientistOnCsMap( const char *classname, const char *map );	// monster_scientist on a cs_ map
bool ShouldRemove( const char *classname, const char *map, bool keepsHostages );	// a hostage class outside hostage rescue, or a scientist on a cs_ map outside it
bool ReplaceScientist( const char *classname, const char *map, bool keepsHostages );	// a scientist on a cs_ map in hostage rescue: becomes a hostage_entity (H4)
HostageKiller KillerOf( int attackerTeam );	// tf_teams numbers: Rebel -> Rebel, Special Force -> SpecialForce, anything else (world, none, spectator) -> None
}
```

### `server/gamerules/tf_mode.h` (changed)

```cpp
virtual bool KeepsHostages() const { return false; }			// P15cm.1: CHostageMode true
virtual void OnHostageKilled( CBaseEntity *hostage, CBaseEntity *attacker ) {}	// P15cm.1: the latch of the last killer; P15cm.4 adds the memory
virtual void OnHostageRescued( CBaseEntity *hostage, CBasePlayer *leader ) {}
```

### `server/gamerules/tf_hostage_mode.{h,cpp}` (new): `CHostageMode : CTeamRoundModeBase`

```cpp
namespace tf_hostage_mode
{
ITfGameMode *Create( void );
void RegisterCvars( void );		// test build: tf_test_hostage, tf_dev_hostage_follow
bool RunTestStage( const char *what );
}
// CHostageMode (in the .cpp, as CVipMode):
//   Kind() HostageRescue; GetGameDescription() "Tactical Force - Hostage Rescue"; KeepsHostages() true; MatchKind() "hostage-rescue";
//   OnLevelStart(): tf_hostage_server::BeginMap() (zones, records); DecideRound(): DecideHostage( c, tf_hostage_server::Counts(), clockExpired, oneTeam );
//   OnRoundCleanup(): tf_hostage_server::ResetRound() (removes every hostage and corpse, recreates them from the records); returns the count;
//   OnHostageKilled / OnHostageRescued: forward to tf_hostage_server, then CheckRoundNow();
//   OnRoundEnded(): logs the decision with the counts; SendModeState as CTeamRoundModeBase.
```

### `server/tf_hostage_server.{h,cpp}` (new)

```cpp
namespace tf_hostage_server
{
struct Record { Vector origin, angles; int skin, body; char model[64]; char trait[12]; };	// one per map hostage, kept for the map (H6 keys; trait used by P15cm.2)
void BeginMap( void );				// zones (func / info / fallback), logs TFHOSTAGE zones func=<n> info=<n> fallback=<n>
void NoteMapHostage( const Record &r );		// CNpcHostage::Spawn of a map-placed hostage (first spawn only)
int ResetRound( void );				// remove live hostages and hostage corpses, recreate from the records; returns the number created
tf_round_rules::HostageCounts Counts( void );	// total = records; alive / rescued / dead of this round; lastKiller latched by OnKilled
void OnKilled( CBaseEntity *hostage, CBaseEntity *attacker );		// latches KillerOf( attacker team ) and the attacker index; logs TFHOSTAGE killed
void OnRescued( CBaseEntity *hostage, CBasePlayer *leader );		// logs TFHOSTAGE rescued
bool InRescueZone( const Vector &p );
int LastKillerIndex( void );			// the player index of the last killer this round (0 = world); P15cm.4 and P15cm.5 read it
}
```

### `server/npc/npc_hostage.{h,cpp}` (new, shell): `CNpcHostage : CNpcBase`

`LINK_ENTITY_TO_CLASS( hostage_entity, CNpcHostage )`. `Classify()` `CLASS_NONE`-like passive (no NPC or bot fights it); `Faction()` none; team
`TF_NPC_NO_TEAM`; `CanFight()` false; `CombatSchedule()` the idle; `Spawn()`: model from the type row (`models/npc/hostage/hostage.mdl`; until
P15cm.2 imports it, the installed `models/hostage.mdl` is the fallback), `pev->health = kHealth`, `takedamage DAMAGE_YES`, solid slidebox,
records itself once (`NoteMapHostage`) when `tf_map_filter::LoadingMapEntities()`; `TakeDamage` passes **every** damage kind (no team
check: H13); `Killed()` -> `CNpcBase::Killed` (the corpse settles on the floor, unchanged) then `Mode()->OnHostageKilled`. Rescue: while it
follows (`m_hLeader` set), every 0.1 s `InRescueZone( origin )` -> `Mode()->OnHostageRescued`, then hidden and removed (H29). `KeyValue`:
`skin`, `body`, `model`, `trait` stored for the record. One NPC type row `hostage` in `tf_npc_types.cpp` (abilities walk / run / crouch,
`maxHealth` 100, `defaultTeam` -1, no weapon, `defaultMission` Idle).

### Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_game_mode.{h,cpp}` | Mode 7, words, prefix, HasTeams / PlaysTeamRounds, SP downgrade, `KeepsHostages`, Name |
| `game_shared/tf_round_rules.{h,cpp}` | Why values, `HostageKiller`, `HostageCounts`, `DecideHostage`, WhyName |
| `game_shared/tf_hostage_rules.{h,cpp}` | new (pure) |
| `game_shared/tf_create_server.cpp` | `DefaultPlayFor`: HostageRescue -> `DefaultPlay::TeamRounds` (the label "team rounds" is unchanged, H2) |
| `game_shared/tf_handshake.cpp` | `GameplayFor`: HostageRescue -> `Gameplay::TeamRounds` |
| `game_shared/tf_spectate_rules.cpp` | `Applies`: + HostageRescue |
| `game_shared/tf_score_panel.{h,cpp}` | `kHostageRescue = 7`, the team frames as the other team rounds |
| `server/gamerules/tf_mode.{h,cpp}` | the three hooks; `Create`: HostageRescue -> `tf_hostage_mode::Create()`; `RegisterCvars` |
| `server/gamerules/tf_hostage_mode.{h,cpp}` | new |
| `server/gamerules/gamerules.cpp` | the `TFMODE prefix=cs_ ... not implemented` line now only for `es_` |
| `server/tf_hostage_server.{h,cpp}` | new |
| `server/npc/npc_hostage.{h,cpp}` | new (shell) |
| `game_shared/npc/tf_npc_types.cpp` | the `hostage` type row |
| `server/entities/tf_hostage_zone.{h,cpp}` | new: `func_hostage_rescue` (`CBaseTrigger`, invisible, no touch logic: the hostage asks the zones) and `info_hostage_rescue` (`CPointEntity`); `tf_hostage_zone::Count`, `Bounds` (as `tf_vip_zone`) |
| `server/dll_int.cpp` (`DispatchSpawn`) | after the bomb-site filter: `tf_hostage_rules::ShouldRemove( classname, map, Mode()->KeepsHostages())` -> removed (log `TF map filter: removed hostage class ...`); `ReplaceScientist` -> a `hostage_entity` created at its origin / angles with its `skin` / `body` / `model`, the scientist removed |
| `client/hud_msg.cpp` | nothing beyond `m_tfMode` 7 (HasTeams / PlaysTeamRounds already drive the HUD) |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | `game_shared/tf_hostage_rules.cpp` (server `npc/`, `gamerules/`, `entities/` are globbed) |
| `client/tf_hostage_selftest.cpp` (new), `client/CMakeLists.txt` | the `tf_hostage_selftest` command (test build) |
| `client/tf_mode_selftest.cpp`, `client/tf_bomb_selftest.cpp` | the changed and added checks (below) |
| `TACTICAL_FORCE.md` | section "Hostage rescue on cs_ maps (P15cm)": mode, decision, zones, filter, logs |
| hl: `CLAUDE.md` + the three agent wiring blocks | one bullet "Hostage rescue (P15cm)" after the P15cm.8 acceptance (not in this task) |

## Tests to define

**`client/tf_hostage_selftest.cpp`** (command `tf_hostage_selftest`, test build; pure):
- `TestHostageZones`: `BrushZone` inside / outside / on the edge; `PointZone` 64 u half-width (63.9 in, 64.1 out, the height); `SpawnZone`
  4 m radius (157.4 in, 157.6 out) and the height band; `BuildZones`: brush + point given -> no fallback; none given + 3 spawns -> 3
  fallbacks; none + 0 spawns -> 0 (logged by the server); the cap.
- `TestHostageFilter`: `IsHostageClass` (the three classes, case-insensitive; `hostage_entityx`, `""`, nullptr false); `ShouldRemove`
  (hostage class, keepsHostages false -> true; true -> false; `monster_scientist` on `cs_x` false keeps -> true, on `de_x` -> false, in hostage
  rescue -> false); `ReplaceScientist` only `cs_` + keepsHostages.
- `TestHostageKiller`: `KillerOf` for Rebel, Special Force, Unassigned, Spectator, -1.

**`client/tf_bomb_selftest.cpp`** (the round rules live there), new `TestDecideHostage`, every row: nobody on a team; one-team rule off; total 0 ->
the elimination answers (three cases); (a) all dead with each `HostageKiller`; (a) before (c) (all hostages dead and all Rebels dead, a Rebel
killer -> SF LastHostageKilled); (b) 2 rescued + 2 dead -> SF HostagesRescued; (b) not when rescued 0; (c) / (d) / both dead with hostages
alive; (e) clock out with 1 alive -> Rebel HostagesNotRescued, also when 3 of 4 rescued (no majority rule); clock out with alive 0 (unreachable,
TimeUp draw); `WhyName` of the four new values and `""` past the end.

**`client/tf_mode_selftest.cpp`** new checks: `FromSetting` "hostage", " HR ", "Rescue" -> HostageRescue known; `Resolve( "", "cs_x", true )` ->
HostageRescue / Prefix / Missing::None; `Name( HostageRescue )`; `HasTeams` / `PlaysTeamRounds` / `KeepsHostages`; `Resolve( "hostage", "de_x",
true )` -> HostageRescue / Setting.

**Existing tests that must change (confirmed by the human, H40):**

| Test | Today | After |
|---|---|---|
| `client/tf_mode_selftest.cpp:84` | `Map( "cs_office", Mode::Elimination, Missing::Hostage )` | `Mode::HostageRescue, Missing::None` (message text updated) |
| `client/tf_mode_selftest.cpp:105` | `Res( "", "cs_x", true, Mode::Elimination, Source::Prefix, Missing::Hostage, false )` | `Mode::HostageRescue, ..., Missing::None` |
| `client/tf_mode_selftest.cpp:126` | `Res( "", "cs_x", false, Mode::Classic, Source::Prefix, Missing::Hostage, true )` | `Missing::None` (still Classic, downgraded) |
| `client/tf_mode_selftest.cpp:312` | Ghost on `CS_x` -> `Mode::Elimination && r.ghost && r.missing == Missing::Hostage` | `Mode::HostageRescue && r.ghost && r.missing == Missing::None` |

`client/tf_create_server_selftest.cpp:57, 64` (cs_ maps are "team rounds") are **not** changed: `DefaultPlayFor` maps HostageRescue to
`TeamRounds` on purpose (H2: no Create Server change). The `tf_mode_selftest.cpp:521-527` filter checks are unchanged (`hostage_entity` is still
not a bomb site).

**Server stages** `tf_test_hostage <stage>` (in `tf_hostage_mode.cpp`, test build, one `TFHOSTAGETEST <stage> ok|FAIL ...` line each): `zones`
(the zone count and kind of the map), `reset` (kill one hostage, end the round, the next round has every hostage alive at its record),
`rescue` (`tf_dev_hostage_follow` a hostage to a zone: the round ends SF / hostages-rescued when it is the last), `lastkill-rebel`,
`lastkill-sf`, `lastkill-world` (kill every hostage, the last by each kind: the winner), `timeout` (clock forced out with one alive: Rebels).
They run in multiplayer only; in single-player the command prints that the mode is not active.

## Logs (both builds)

`TFHOSTAGE zones func=<n> info=<n> fallback=<n> map=<name>`; `TFHOSTAGE round=<n> hostages=<total>`; `TFHOSTAGE killed ent=<e> attacker=<i>
team=<rebel|sf|none> alive=<a> rescued=<r> dead=<d>`; `TFHOSTAGE rescued ent=<e> leader=<i> ...`; `TF map filter: removed hostage class <c>
mode=<name>`; `TF map filter: scientist -> hostage at (x y z)`. The round end reuses the `TFROUND` line with the new why names.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

1. `cs_office`, listen server, `+maxplayers 8`, 3 v 3 bots: `TFGAMERULES ... mode=hostage-rescue source=prefix`, `TFHOSTAGE zones ...`, every
   `tf_test_hostage` stage ok, `tf_hostage_selftest` / `tf_bomb_selftest` / `tf_mode_selftest` all passed.
2. `cs_office` with `tf_mode tdm`: no `hostage_entity` alive (filter lines). Ghost game play on `cs_office`: mode hostage-rescue, ghost on.
3. Single-player `cs_office`: classic, downgraded, no hostage, no error.
4. Real-build smoke run on `cs_office` (quiet `engine.log`, no `Host_Error`).

## Done when

Both builds compile (x64), every self-test above passes, the evidence is in `evidence.md`, the fork PR is merged and tagged, and the hl PR
bumps the gitlink.
