# P15b — Game-mode parameter and rules selection by map prefix: architecture design

- **Task:** P15b (`plans/2026-11-30_2026-12-04/p15b-game-mode-selection/`). Feature ID **F15.2**.
- **Depends on:** nothing new. **Blocks** P15c to P15i (they plug into the mode strategy defined here). Fork branch
  `tf/p15b-game-mode-selection` from the latest `tf-base-N`; hl branch `features/p15b-game-mode-selection`.
- **Status: READY** (Q-B1 and Q-B2 answered by the human on 2026-12-03 as proposed; the single-player rule of 3.1 follows the human's answer to P15f Q-F1; section 3.5, bomb sites outside bomb defuse, is the human's
  requirement of 2026-12-03, fully specified, no question).
- **Author:** architect agent, 2026-12-03. Code read at `tf-base-110`.
- **References:** the human's own Counter Strike RED / TFM AMX plugins (read only):
  `addons/amxmodx/scripting/examples/TFM_GamePlayManager.sma` (a launcher-set game-play id, `LauncherGameplay.cfg`; 0 = undefined) and
  `GamePlay_DeathMatch.sma:389-407` `is_valid_map()` (prefix table, below; used when the game-play is `GAMEMODE_BY_PREFIX`).
  ReGameDLL_CS `1f16a7f2` `multiplay_gamerules.cpp:1640-1660` `CheckMapConditions` (CS decides the scenario by entities, not by prefix).

## 0. Questions (answered by the human 2026-12-03)

| # | Question | Answer |
|---|---|---|
| **Q-B1** | **Name and how it is set.** "mode" alone is generic; every TF setting is `tf_*`. The engine executes `+<cvar> <value>` from the command line before `+map`, as `+tf_hl_allow npcs +map ...` already does. | **[human] as proposed:** a server cvar **`tf_mode`** (default `""` = undefined), set in the console, `game.cfg` / `server.cfg`, or on the command line (`scripts\run.bat x64 +tf_mode de +map de_dust2_cz`; `run.bat` already passes extra arguments). Read once per map load (in `InstallGameRules`). No separate `-mode` launch flag. |
| **Q-B2** | **Prefix table** for the modes that do not exist yet. | **[human] as proposed:** `de_` -> **bomb defuse**. `cs_` (hostage rescue), `as_` (VIP assassination), `es_` (escape): **not implemented -> classic**, with a log line naming the missing mode. `fy_`, `aim_`, `awp_`, `dm_`, `ka_` and any other name -> **classic** (today's rules: single-player rules in SP, free-for-all deathmatch in MP). Same table as the human's TFM plugin (`FY_`/`AIM_` fight yard, `DE_` defuse, `CS_` hostage, `DM_` normal, `AS_` VIP), case-insensitive. |

## 1. Goal

At every map load the server picks one game mode (from `tf_mode`, else from the map-name prefix), installs it as a strategy behind the
existing rules classes, logs the choice, and tells every client; the classic mode keeps today's behaviour exactly, except that outside bomb defuse no bomb-site entity survives map start and the radar
draws no bomb site.

## 2. Findings

- `server/gamerules/gamerules.cpp:335-349` `InstallGameRules()` runs from `CWorld::Precache` (`server/world.cpp:677`) after
  `exec game.cfg`; it returns `CHalfLifeRules` (SP, `deathmatch 0`) or `CHalfLifeMultiplay` (MP). Log `TFGAMERULES rules=...`.
- `CGameRules` (`gamerules.h`) has no mode concept; `IsTeamplay()` is `FALSE` since P13a. The client still has the HL team scoreboard path
  (`gHUD.m_Teamplay` from the `GameMode` message, `client/scoreboard.cpp`).
- Map name: `STRING( gpGlobals->mapname )` is set before `CWorld::Precache`.

## 3. Design

### 3.1 Modes and resolution (pure, both DLLs)

`game_shared/tf_game_mode.{h,cpp}`, namespace `tf_game_mode`:

| Setting value (`tf_mode`, case-insensitive, trimmed) | Result | `source` |
|---|---|---|
| `""` or `auto` | by map prefix (table Q-B2) | `prefix` (or `default` when no prefix row matched) |
| `classic`, `dm`, `ffa` | Classic | `setting` |
| `de`, `defuse`, `bomb`, `bombdefuse` | BombDefuse | `setting` |
| anything else | Classic | `setting-unknown` (logged, the value echoed) |

**Single-player (human decision 2026-12-03, P15f Q-F1: bomb-defuse rounds run in multiplayer only; a recorded exception to the SP/MP parity
rule).** When the server runs single-player (`gpGlobals->deathmatch == 0`), a resolution of BombDefuse (by prefix or by `tf_mode`) becomes
**Classic**: a `de_` map in SP plays exactly as today (SP rules, no teams, no rounds, no planting), with one log line
`TFMODE singleplayer: bomb-defuse is multiplayer only, using classic map=<name> source=<prefix|setting>`. Everything else in the table is the
same in SP and MP.

A forced mode is used even when the map does not fit it (bomb defuse on a map with no bomb target: P15e then finds no bomb site,
so nobody can plant; logged by P15e as `TFBOMB map has no bomb target`).

### 3.2 Strategy (server)

`server/gamerules/tf_mode.{h,cpp}`: interface `ITfGameMode`, two implementations, one factory. `CGameRules` owns the instance
(`m_pTfMode`, created in `InstallGameRules`, deleted in the rules destructor). **Both** `CHalfLifeRules` (SP) and `CHalfLifeMultiplay` (MP)
delegate the listed hooks to it, so a mode needs no second rules class (today only the classic mode can run in SP, see 3.1).

Hooks (each has a Classic implementation that returns "not handled", so the rules keep their code path):

| Hook | Called from | Used by |
|---|---|---|
| `OnLevelStart()` | end of `InstallGameRules` and `CWorld::Precache` after entities | P15e (find bomb targets), P15f (reset rounds) |
| `Think()` | `CHalfLifeRules::Think` / `CHalfLifeMultiplay::Think` (start) | P15e (bomb think hooks), P15f (round clock) |
| `HasTeams()` | `CGameRules::IsTeamplay()` (now returns `Mode()->HasTeams()`) | P15c |
| `PlayerModelKey( pl )` / `PlayerModelPath( pl )` | `TF_ForcePlayerModelKey`, `CBasePlayer::Spawn` | P15c |
| `GetPlayerSpawnSpot( pl, out )` | `CGameRules::GetPlayerSpawnSpot` | P15c |
| `ClientCommand( pl, cmd )` | both rules' `ClientCommand` | P15c (`jointeam`) |
| `InitHUD( pl )` | both rules' `InitHUD` | P15b (`TFMode`), P15c (teams), P15f / P15g (late-joiner state) |
| `PlayerSpawn( pl )`, `PlayerKilled( victim, killer )`, `ClientDisconnected( pl )` | both rules | P15c, P15f |
| `FPlayerCanRespawn( pl, defaultAnswer )`, `FPlayerCanTakeDamage( pl, attacker, defaultAnswer )`, `PlayerRelationship( pl, target, defaultAnswer )` | both rules | P15c, P15f |
| `CanHavePlayerItem( pl, item, defaultAnswer )` | `CGameRules::CanHavePlayerItem` | P15d (only Rebels carry the C4) |
| `GetGameDescription()` | both rules | "Tactical Force" / "Tactical Force - Bomb Defuse" |

P15b ships `CClassicMode` (every hook "not handled") and a `CBombDefuseMode` **skeleton** (only `Kind()`, `Name()`, `GetGameDescription()` and the
`TFMode` message; P15c to P15f fill it). With P15b alone, a `de_` map runs exactly as today plus the log lines and the message.

### 3.3 Client notification

New user message **`TFMode`** (`REG_USER_MSG( "TFMode", 1 )`: byte = `tf_game_mode::Mode`), sent `MSG_ONE` in `InitHUD` (every connect, level change
and SP load). Client: `gHUD.m_tfMode` (`int`, 0 until received), read by P15c (scoreboard) and P15g (HUD). `VidInit` / `InitHUDData` reset it to 0.

### 3.4 Logs (both builds)

`TFGAMERULES rules=singleplay|multiplay deathmatch=<n> mode=<classic|bomb-defuse> source=<setting|setting-unknown|prefix|default> map=<name>
setting="<tf_mode>"`, and when a prefix maps to a mode that does not exist: `TFMODE prefix=<cs_|as_|es_> mode=<hostage|vip|escape> not
implemented, using classic`. Client (developer 1): `TFMODE client mode=<n>`.

### 3.5 Bomb sites outside bomb defuse (human requirement 2026-12-03)

**Rule.** When the resolved mode is **not** bomb defuse (classic on `fy_` / `aim_` / any map, the `cs_` / `as_` / `es_` fallbacks, a forced
`tf_mode classic`, and a `de_` map in single-player after the multiplayer-only downgrade of 3.1), every bomb-site entity is removed at map
start, and neither the server nor the client radar ever shows a bomb site. In bomb defuse they are kept.

**Entity classes** (from ReGameDLL_CS `1f16a7f2`: `triggers.cpp` / `subs.cpp` / `wpn_c4.cpp` `LINK_ENTITY_TO_CLASS`, `multiplay_gamerules.cpp:1640-1655`):

| Class | ReGameDLL | Bomb-related | Outside bomb defuse |
|---|---|---|---|
| `func_bomb_target` | `CBombTarget` (brush zone) | yes | **removed** |
| `info_bomb_target` | `CPointEntity` (256 u zone) | yes | **removed** |
| `weapon_c4` placed by the map | `CC4` (pick-up, or pre-planted when named) | yes (the bomb itself) | **removed** (map entities only; `give c4` at run time still works, P15d D8) |
| `info_map_parameters` | `CMapInfo` (`bombradius`, `buying`) | partly (a setting, no zone, no position) | kept (inert outside bomb defuse; P15e reads it only in bomb defuse) |
| `func_buyzone` | `CBuyZone` | no (buying; no buy menu in TF) | kept, untouched (listed as asked; a separate question) |
| `func_hostage_rescue`, `info_hostage_rescue`, `hostage_entity` | hostage scenario | no | kept, untouched |
| `func_vip_safetyzone`, `info_vip_start` | VIP scenario | no | kept, untouched |
| `func_escapezone` | escape scenario | no | kept, untouched |
| `info_tf_objective` | TF marker (P9) | no (generic objective letter) | kept |

**Where and when (server).** `InstallGameRules()` runs inside `CWorld::Precache`, i.e. while `worldspawn` (always the first entity of the BSP
lump) spawns, so the mode is known before any other map entity spawns. The removal is a new list in the existing **map filter at the top of
`DispatchSpawn`** (`game_shared/weapons/tf_map_filter.{h,cpp}`, the P11a mechanism: count, `FL_KILLME`, return -1): a class of the "removed"
rows above is refused when `!g_pGameRules->Mode()->KeepsBombSites()`. `func_bomb_target` / `info_bomb_target` are refused at any time; `weapon_c4`
only while map entities load (a flag `tf_map_filter::LoadingMapEntities()`, set in `CWorld::Precache`, cleared in `ServerActivate`), so a run-time
`give c4` is not affected. Every map load re-runs `InstallGameRules`, so a `tf_mode` change followed by `map` / `changelevel` / `restart` applies
the new answer. **Old SP saves:** a save made before this task can hold the inert P9 marker entities; their class (P15e `CBombTarget` /
`CBombTargetPoint`, or the P9 `CTFMapMarker` until P15e lands) removes itself in its restore when the mode does not keep bomb sites.
Log (both builds, `ServerActivate`, `developer 1`): `TF map filter: removed bomb sites mode=<name> func_bomb_target=<n> info_bomb_target=<n>
weapon_c4=<n>`; `developer 2` adds one line per entity with its origin.

**Radar (client).** The radar's bomb-site badges do **not** come from the server: `client/render/gl_minimap.cpp:231` (`CMinimapBaker`, world load)
calls `CMinimapMarkers::ParseWorldEntities` (`client/minimap_markers.cpp:244-286`), which reads `func_bomb_target` (brush centre) and
`info_bomb_target` / `info_tf_objective` from the **local BSP entity lump** into `m_objectives`, drawn by `client/hud_minimap.cpp:566-600` as
lettered badges (P14t centring). The baked map picture itself skips brush entities (P9), so no zone shape is drawn. Change: each parsed objective
records `isBombSite` (true for the two bomb classes); `CMinimapMarkers` returns bomb sites only when `gHUD.m_tfMode == BombDefuse`, else they are
filtered out of `Objectives()` / the draw list (`info_tf_objective` badges stay). The default before `TFMode` arrives is "not bomb defuse", so
nothing is drawn until the server says bomb defuse; a later `TFMode` simply changes the filter (no re-bake). Log (client, developer 1):
`TFMINIMAP bomb sites hidden mode=<n> count=<n>` / `shown`.

**What is sent.** Outside bomb defuse the server sends no bomb-site data at all: the entities are gone (and were `EF_NODRAW` anyway), `TFRadar`
carries none (P15i adds bomb entries only in bomb defuse), `TFBomb` / `TFBombSnd` are never sent. The client's own map file still contains the
lump (every client has the BSP); the client ignores those entries outside bomb defuse.

**Mode hook:** `ITfGameMode::KeepsBombSites()` (classic false, bomb defuse true).

## 4. Database / API / environment

Database: none. API: none. **Settings:** `tf_mode` (server cvar, `FCVAR_SERVER`, default `""`, both builds, not archived; values in 3.1; read at
map load, a change takes effect at the next map load). No environment variables, no secrets.

## 5. Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_game_mode.{h,cpp}` | new: enum, `FromSetting`, `FromMapName`, `Resolve`, `Name`, `SourceName`, prefix table. Add to both CMake source lists. |
| `server/gamerules/tf_mode.{h,cpp}` | new: `ITfGameMode`, `CClassicMode`, `CBombDefuseMode` skeleton, `tf_mode::Create`, the `tf_mode` cvar + `RegisterCvars()` (called from `GameDLLInit`). |
| `server/gamerules/gamerules.{h,cpp}` | `CGameRules::m_pTfMode`, `Mode()`, destructor; `InstallGameRules` resolves, creates, logs; `IsTeamplay()` delegates; `GetPlayerSpawnSpot` / `CanHavePlayerItem` delegate. |
| `server/gamerules/singleplay_gamerules.cpp`, `multiplay_gamerules.cpp` | delegate the hooks of 3.2 (Think, InitHUD, PlayerSpawn, PlayerKilled, ClientCommand, ClientDisconnected, FPlayerCanRespawn, FPlayerCanTakeDamage, PlayerRelationship, GetGameDescription). |
| `server/user_messages.{h,cpp}` | `gmsgTFMode`. |
| `client/hud.h`, `client/hud_msg.cpp` | `m_tfMode`, `MsgFunc_TFMode`. |
| `client/tf_mode_selftest.cpp` (new, `TF_DEV_TESTS`) | `tf_mode_selftest` command and the tests of section 6. |
| `game_shared/weapons/tf_map_filter.{h,cpp}` | 3.5: the bomb-site list, `LoadingMapEntities()`, counters, the summary log line. |
| `server/world.cpp`, `server/client.cpp` (`DispatchSpawn` filter, `ServerActivate`) | 3.5: set / clear the loading flag, ask `KeepsBombSites()`, log; test-build command `tf_test_bombsites` (counts the three classes). |
| `server/entities/tf_map_markers.cpp` | the bomb classes remove themselves on restore outside bomb defuse (old SP saves). |
| `client/minimap_markers.{h,cpp}`, `client/hud_minimap.cpp` | `isBombSite`, the mode filter (3.5). |
| `client/minimap_selftest.cpp` | the radar tests of section 6. |
| `TACTICAL_FORCE.md` | new section "Game modes (P15b)": the setting, the table, the logs, the bomb-site rule; the "Map filter" and "Minimap" sections updated. |

## 6. Tests to define

| File | Test | Branches covered |
|---|---|---|
| `client/tf_mode_selftest.cpp` | `TestModeFromSetting` | `""`, `"  "`, `auto`, `AUTO` -> undefined; `classic`/`dm`/`ffa` -> Classic; `de`/`DE`/`defuse`/`bomb`/`bombdefuse` -> BombDefuse; `xyz` -> Classic + unknown; `nullptr` -> undefined. |
| same | `TestModeFromMapName` | `de_dust2_cz`, `DE_Aztec` -> BombDefuse; `cs_office`, `as_oilrig`, `es_trinity` -> Classic + not-implemented flag with the right name; `fy_dust_c11`, `aim_map`, `awp_india`, `dm_x`, `ka_x` -> Classic; `de` (no underscore), `dex_`, `""`, `nullptr`, `maps/de_x` (a path is not stripped: the engine gives the bare name) -> Classic default. |
| same | `TestModeSingleplayer` | `Resolve( "", "de_dust2_cz", false )` -> Classic, `spDowngraded` true, source prefix; `Resolve( "de", "fy_x", false )` -> Classic, downgraded, source setting; `Resolve( "classic", "de_x", false )` -> Classic, not downgraded; every MP case of `TestModeResolve` with `multiplayer` true is unchanged and never downgraded. |
| same | `TestModeResolve` | setting wins over prefix (`classic` on `de_x` -> Classic/setting; `de` on `fy_x` -> BombDefuse/setting); undefined -> prefix; unknown setting -> Classic/setting-unknown even on `de_x`; `Name()` / `SourceName()` strings exact; out-of-range enum -> `""`. |
| logged run (test build) | SP and listen server, `de_dust2_cz` and `fy_dust_c11`, each with `tf_mode` unset, `+tf_mode classic`, `+tf_mode de`: the `TFGAMERULES ... mode= source=` line is right in all 12 runs (**every SP run is classic**; the SP `de_dust2_cz` unset and the SP `+tf_mode de` runs also log `TFMODE singleplayer ...`); the client logs `TFMODE client mode=`; a second client joining gets the message. |
| `client/tf_mode_selftest.cpp` | `TestBombSiteFilterList` | `IsBombSiteClass`: `func_bomb_target`, `INFO_BOMB_TARGET` (case) -> true; `weapon_c4` -> true only with `mapLoading`; `func_buyzone`, `func_hostage_rescue`, `info_hostage_rescue`, `hostage_entity`, `func_vip_safetyzone`, `info_vip_start`, `func_escapezone`, `info_map_parameters`, `info_tf_objective`, `""`, nullptr -> false. `ShouldRemove( cls, keepsBombSites, mapLoading )` over the full truth table. |
| `client/minimap_selftest.cpp` | `TestObjectivesByMode` | a lump with 2 `func_bomb_target`, 1 `info_bomb_target`, 1 `info_tf_objective`: mode 0 (unset) and Classic -> only the `info_tf_objective` badge; BombDefuse -> all 4; switching Classic -> BombDefuse -> Classic without re-parsing changes the list each time; letters of the kept badges unchanged. |
| logged run (test build), **non-bomb-defuse with bomb targets**, MP | listen server + 2nd client, `+tf_mode classic +map de_dust2_cz`: `TF map filter: removed bomb sites mode=classic func_bomb_target=2 ...`; the test command `tf_test_bombsites` (new, test build: prints the count of `func_bomb_target`, `info_bomb_target`, map `weapon_c4` entities) prints 0 0 0; both clients log `TFMINIMAP bomb sites hidden`; radar screenshot without A / B badges; `TFRadar` dump (developer 2) has no bomb entries. |
| logged run (test build), **non-bomb-defuse with bomb targets**, SP | `scripts\run.bat x64 +map de_dust2_cz` (SP downgrade): the same removal line and counts 0, no badges (screenshot). Save, load: still 0. |
| logged run (test build), **bomb defuse keeps them**, MP | listen server `de_dust2_cz` (prefix): no removal (`func_bomb_target=0` removed), `tf_test_bombsites` prints 2 ..., badges A / B drawn (screenshot). |
| logged run (test build), **mode change + restart** | in the bomb-defuse server above: `tf_mode classic` then `restart` -> removed, no badges; `tf_mode ""` then `restart` -> kept, badges back. |
| logged run | `fy_dust_c11` (no bomb targets): removal line with zeros, gameplay unchanged; `give c4` still gives the C4 after start (run-time creation is not filtered). |
| real-build smoke | `de_dust2_cz` SP + listen server, no `Host_Error`; classic gameplay unchanged on `fy_dust_c11` (spawn, fire, drop). |

Branch coverage of `tf_game_mode.cpp` is 100 % by these cases. **Existing tests that must change:** none.

## 7. Contract

```cpp
// game_shared/tf_game_mode.h
namespace tf_game_mode
{
enum class Mode : unsigned char { Classic = 0, BombDefuse = 1 };	// wire value of the TFMode message
enum class Source : unsigned char { Default = 0, Prefix, Setting, SettingUnknown };
enum class Missing : unsigned char { None = 0, Hostage, Vip, Escape };	// a prefix row whose mode does not exist yet

bool FromSetting( const char *value, Mode &out, bool &known );	// false = undefined ("" / auto / null); known false = unrecognised word (out = Classic)
Mode FromMapName( const char *map, Missing &missing );		// the Q-B2 table, case-insensitive
bool KeepsBombSites( Mode m );	// BombDefuse only
struct Resolution { Mode mode; Source source; Missing missing; bool spDowngraded; };	// spDowngraded: BombDefuse turned into Classic because SP
Resolution Resolve( const char *setting, const char *map, bool multiplayer );
const char *Name( Mode m );		// "classic", "bomb-defuse"; "" out of range
const char *SourceName( Source s );	// "default", "prefix", "setting", "setting-unknown"
const char *MissingName( Missing m );	// "", "hostage", "vip", "escape"
}

// server/gamerules/tf_mode.h
class CBasePlayer; class CBaseEntity; class CBasePlayerItem;
class ITfGameMode
{
public:
	virtual ~ITfGameMode() {}
	virtual tf_game_mode::Mode Kind() const = 0;
	virtual const char *GetGameDescription() const = 0;
	virtual void OnLevelStart() {}
	virtual void Think() {}
	virtual bool HasTeams() const { return false; }
	virtual const char *PlayerModelKey( CBasePlayer *pl ) const { return nullptr; }	// nullptr = not handled (terror)
	virtual const char *PlayerModelPath( CBasePlayer *pl ) const { return nullptr; }
	virtual bool GetPlayerSpawnSpot( CBasePlayer *pl, CBaseEntity *&spot ) { return false; }
	virtual bool ClientCommand( CBasePlayer *pl, const char *cmd ) { return false; }
	virtual void InitHUD( CBasePlayer *pl );		// sends TFMode
	virtual void PlayerSpawn( CBasePlayer *pl ) {}
	virtual void PlayerKilled( CBasePlayer *victim, entvars_t *killer ) {}
	virtual void ClientDisconnected( CBasePlayer *pl ) {}
	virtual bool FPlayerCanRespawn( CBasePlayer *pl, bool defaultAnswer ) { return defaultAnswer; }
	virtual bool FPlayerCanTakeDamage( CBasePlayer *pl, CBaseEntity *attacker, bool defaultAnswer ) { return defaultAnswer; }
	virtual int PlayerRelationship( CBaseEntity *pl, CBaseEntity *target, int defaultAnswer ) { return defaultAnswer; }
	virtual bool CanHavePlayerItem( CBasePlayer *pl, CBasePlayerItem *item, bool defaultAnswer ) { return defaultAnswer; }
	virtual bool KeepsBombSites() const { return false; }	// CBombDefuseMode: true (3.5)
};
namespace tf_mode
{
ITfGameMode *Create( tf_game_mode::Mode m );	// never null (unknown -> Classic)
void RegisterCvars( void );			// tf_mode
const char *Setting( void );			// the cvar string
}
// CGameRules: ITfGameMode *Mode() const;  (never null after InstallGameRules)
```

```cpp
// game_shared/weapons/tf_map_filter.h (added, 3.5)
namespace tf_map_filter
{
bool IsBombSiteClass( const char *classname, bool mapLoading );	// func_bomb_target, info_bomb_target always; weapon_c4 only while mapLoading
bool ShouldRemove( const char *classname, bool keepsBombSites, bool mapLoading );
bool LoadingMapEntities( void );
}
// client/minimap_markers.h: struct MinimapMarker gains bool isBombSite; CMinimapMarkers::Objectives() applies the mode filter
```

## 8. Done when

Builds (real + test) clean; `tf_mode_selftest` and `tf_minimap_selftest` pass; the 12 logged runs and the bomb-site runs (SP, MP, mode
change, bomb defuse kept) match, with the radar screenshots; real-build smoke passes; classic behaviour unchanged;
TACTICAL_FORCE.md updated; PRs merged, tag, gitlink bump.
