# P15bk.1: CSDM spawn point files for team deathmatch and free-for-all: architecture design

- **Task:** `p15bk1-csdm-spawn-files/`. Feature **F15bk.1** (not yet in `features.md`; the product-owner adds it with `description.txt`, see
  section 10). The human's request (2026-12-15), lightly cleaned: *"Refer to `...\csdm-2.1.2\addons\amxmodx\configs\csdm`. It contains the spawn
  points for team deathmatch and free-for-all. In these modes, if spawn point files are detected and valid, spawn the player randomly at the spawn
  points defined in the files. The spawn point files must be placed with the maps (inside the `maps` folder)."*
- **Depends on:** none in this sprint. Builds on P15b (mode strategy `ITfGameMode`, `tf_game_mode::Resolve`), P15s (team deathmatch,
  `CTeamDeathmatchMode`), P15y (free-for-all, `CFreeForAllMode`, `tf_ffa_rules::PickSpawn`), P15c (`tf_teams::Team`, CS team numbers), all in
  **tf-base-244** (read for this design; latest today).
- **Branches:** fork `tf/p15bk1-csdm-spawn-files` from the latest `tf-base-N` (tf-base-244 today), tag the next free `tf-base-N` at merge; hl
  `features/p15bk1-csdm-spawn-files` (the gitlink bump, the `scripts\import-dev-assets.bat` step, plan and evidence).
- **Status: READY, awaiting the human's approval of the design.** The six open questions were answered by the human on 2026-12-16 and are
  recorded as decisions in section 10 (D6, D8, D13, D1, D14, D9). No existing test changes (section 7.3). Product-owner items remain (section 10).
- **Author:** architect agent, 2026-12-16 (revised the same day with the human's answers). No production code.

## 0. What the CSDM files are (verified)

Read from the download as data only (nothing executed): `configs\csdm\*.spawns.cfg` (**65 files**; the folder's other 2 entries are the
`extraconfigs` and `items` subfolders, not spawn files) and the plugin sources
`scripting\csdm_spawn_preset.sma` (the reader) and `scripting\spawn_editor.sma` (the writer).

- **Columns** (writer `spawn_editor.sma` 310, format `"%d %d %d %d %d %d 0 %d %d %d"`; reader `csdm_spawn_preset.sma` `readSpawns`):
  1-3 **origin** x y z (the recording player's `pev->origin`, i.e. the **hull centre**: feet 36 u lower for a standing player);
  4-6 **angles** pitch yaw roll (the player's body `pev->angles`); 7 **team** (the editor always writes `0`; the reader comment says
  "Team (0 = ALL) - ignore", ":TODO: Implement team specific spawns"); 8-10 **v_angle** pitch yaw roll (the view angles).
- **Observed data:** 1645 lines of 10 columns, **151 lines of 6 columns** (de_prodigy, de_storm, de_survivor, de_torn, de_train, de_vertigo: origin
  and angles only, no team, no v_angle), 4 empty lines, all integers, every column 7 is `0`, CRLF line ends, ASCII. **10 to 40 points per file**
  (the largest: de_dust2 and its 40 points, 1329 bytes; de_airstrip 38; **de_dust2_cz 32**). Every file is far below the 128-point cap and the
  64 KiB size cap (D6).
- **Angles in the data:** column 5 equals column 9 (yaw) on every 10-column line. **Roll (columns 6 and 10) is 0 on every line** of all 65
  files. The body pitch (column 4) is the GoldSrc body pitch derived from the view pitch (column 8), about -3 times it (view -3 / body 10,
  view -18 / body 55): the two describe the same look, in two conventions. The 151 six-column lines all have pitch 0 and roll 0.
- **CSDM's own rules:** a line shorter than 2 characters or starting with `[` is skipped; at most 60 points; fewer than 2 points = preset spawning
  off (normal spawns); at spawn time a random point is tried, rejected if the hull there is blocked (`csdm_trace_hull`) or a living player is within
  250 u; if no point qualifies, the normal spawn is used.
- **Map check:** `dist\x64\tactical-force\maps\de_dust2_cz.bsp` (the imported map) has 40 `info_player_*` spots around (-1024..-448, -896..-704,
  160..192), the same coordinate frame as the file's points (e.g. `-2198 -538 179`): the file matches the map we install. It is the only map of the
  dev import that has a CSDM file (fy_dust_c11 and as_oilrig have none).

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Which modes | **Team deathmatch and free-for-all only** (`tf_game_mode::Mode::TeamDeathmatch`, `FreeForAll`). Classic, bomb defuse, team rounds (elimination) and VIP rounds keep the map's spawns. One pure predicate `tf_spawn_file::ModeUsesFile`. | The human named TDM and FFA, and confirmed on 2026-12-16 (Q4) that classic / the default mode uses the map's own spawns. Round modes need the two team spawn areas the map defines. |
| D2 | SP / MP parity | Nothing to do in SP: TDM and FFA are multiplayer-only modes (human decisions 2026-12-03 / 2026-12-04), `tf_game_mode::Resolve` downgrades them to classic in SP, so `ModeUsesFile( Kind())` is false and SP spawns at `info_player_start` as today. The rule lives in shared code that both rules classes reach (`CGameRules::GetPlayerSpawnSpot` -> `Mode()->GetPlayerSpawnSpot`), so it cannot differ by rules class. Bots are MP only and go through the same hook, so they use the file like humans. SP is still covered by the self-test and an evidence run (SP with `tf_mode tdm` on a map with a file: no file use). | CLAUDE.md SP/MP parity rule; bots MP only (2026-12-03). |
| D3 | File location and lookup | `maps/<mapname>.spawns.cfg` relative to the game, read with `g_engfuncs.pfnLoadFileForMe( path, &len )` and freed with `g_engfuncs.pfnFreeFile`. `<mapname>` = `STRING( gpGlobals->mapname )` as the engine gives it (no extension). The engine file system searches the mod folder first (`tactical-force/maps/`), then its base folder, i.e. exactly where it finds the map's `.bsp`. The CSDM name is kept unchanged so the files are dropped in as they are. A map name holding `/`, `\`, `:` or `..`, empty, or longer than 64 characters is not looked up (`reason=bad-name`). | "Placed with the maps (inside the maps folder)"; same lookup as `sound/sentences.txt` (`server/sound.cpp` 1464). |
| D4 | When it is read | Once per map load, in `ServerActivate` right after `Mode()->OnLevelStart()` (`server/client.cpp` 858): `tf_spawn_file_server::OnLevelStart( Mode()->Kind(), IsMultiplayer())`. A mode that does not use it reads nothing and logs one `result=off` line. The file is not re-read during the map (test build: `tf_dev_spawnfile_load`). | One place, after the map entities exist (the world checks need the world). |
| D5 | Parsing | A line is split on spaces and tabs. Skipped silently (comments): empty / whitespace-only lines, lines whose first non-blank character is `[` (CSDM), `;`, `#`, or `//`. A UTF-8 BOM at the file start is skipped. CRLF and LF both end a line. A point line has **exactly 6 or exactly 10** numeric tokens (decimal, optional sign, optional fraction; the whole token must be consumed: `12abc` is bad). 6 columns: origin, body angles, team = any, no view angles (the body angles serve as the view, D9). 10 columns: origin, body angles, team (column 7: `0` any, `1` Rebel, `2` Special Force, the CS numbers, `tf_teams::Team`; anything else is a bad line), view angles. Every column is kept on the point (D9, D10). | Accepts all 65 shipped files (both shapes); strict enough that a wrong file shows up as bad lines. |
| D6 | Bad lines (**decided by the human 2026-12-16, Q1**) | A bad line is **skipped and counted**; the file stays usable if enough good points remain (D8). Kinds: `columns` (not 6 or 10 tokens), `number` (a token is not a finite number), `range` (an origin coordinate beyond +-65536, a sanity bound), `team` (column 7 not 0/1/2), `too-long` (more than 256 characters). The first 4 bad lines are logged with their line number and kind. Points after the first **128** are ignored and counted (`ignored=`). A file over **64 KiB** is not parsed (`reason=too-large`). **Cap check (Q2):** the largest of the 65 CSDM files has 40 points (de_dust2) and 1329 bytes; CSDM itself stops at 60. 128 points and 64 KiB are well above both, so the cap is **not raised**; a hand-made file of up to 128 points is used whole. | Tolerant like CSDM, visible in the log. Bounds keep the parser safe on untrusted text; 128 also bounds the hidden entities (D10) and fits the 128-candidate arrays the FFA pick already uses. |
| D7 | Points in solid / out of the world | At load, each parsed point is checked against the world with the **standing player hull** (`human_hull`, `ignore_monsters`, `UTIL_TraceHull( p, p )`): **clear** -> kept. **Blocked** -> tried once 18 u higher (a point recorded crouched: duck hull centre is 18 u below the standing one); clear there -> kept with the raised origin (`lifted`), else rejected (`solid`; outside the world is solid in the clip hull, so this also catches points out of the world). Kept points then trace the hull **down 256 u**: no ground hit (`fraction == 1`) -> rejected (`no-floor`: a point over a void or far above the map). | "Points inside solid / out of the world" in the request; the lift saves crouch-recorded points instead of dropping them. |
| D8 | "Valid" and the fallback (**decided by the human 2026-12-16, Q2: "more is ok"**) | The file is **used** when the mode uses files, the file was found, its size is within 64 KiB and at least **2** points survive D6 and D7 (CSDM's own minimum; more points are always accepted, up to the 128 cap of D6). Otherwise every player spawns exactly as today and one `TFSPAWNFILE ... result=fallback reason=<missing\|empty\|too-large\|too-few\|bad-name>` line is logged (`at_console`, both builds). | The request: "if detected and valid"; fallback to the map's normal spawns. |
| D9 | Spawn angles (**decided by the human 2026-12-16, Q6: "use all the information in the file"**) | **View angles of the spawn:** a 10-number line -> columns **8-10** (pitch, yaw, roll); a 6-number line -> its body angles, columns **4-6**, used as the view as well. **Body angles:** columns 4-6 on every line. At the spawn (D10) the player gets `v_angle` = the view angles and his view is set to them (pitch included: GoldSrc view pitch, positive looks down), clamped to **[-89, 89]** (the client's pitch limits; `check=pitch-clamped` logged). **Pitch** is therefore the file's view pitch, not a level view. **Body:** the spawn has a single angle channel to the client: the engine's `fixangle` sends the player's `pev->angles` as his view (`engine/server/sv_frame.c` 541-545), and from the first movement frame the engine recomputes the body angles from the view for every player. So the body columns cannot be shown separately from the view; they are used as follows: on a 6-number line they **are** the view; on a 10-number line they are checked against the view (yaw within 1 degree; `check=angles-disagree` logged at `at_aiconsole` when not, the view wins). On all 1645 shipped 10-number lines they agree (same yaw; body pitch is the GoldSrc derivation of the view pitch), so the body the player shows after his first frame is the recorded one. CSDM set `angles` = body and `v_angle` = view with `fixangle`, which made the client look at the body pitch (down 10 degrees for a recorded view of up 3): this design avoids that. **Roll** (columns 6 and 10) is read, kept on the point and logged, but **applied as 0**: no input ever changes roll, so a non-zero roll would tilt the player's view for his whole life; a non-zero roll logs `check=roll-ignored` once per point. All 65 shipped files have roll 0 on every line, so no information in the data is lost. Angles are normalised to (-180, 180]. | The human's Q6 answer; the engine's one-channel spawn view (read in the engine source, never edited). |
| D10 | How a point becomes a spot | Each kept point becomes one hidden point entity **`tf_spawnfile_point`** (`CPointEntity`, no model so never sent to clients, `pev->angles` = the body angles, `pev->v_angle` = the view angles of D9 (roll 0, pitch clamped), `pev->team = 0/1/2`, `pev->iuser1 = ` the file line number for the logs), created at load and removed (all of that class) before a reload. The mode returns it from `GetPlayerSpawnSpot` like any map spot, so the placement code (origin + 1 z, velocity 0, `punchangle` 0, `fixangle`, `target` firing) is reused. **One branch is added** in `CGameRules::GetPlayerSpawnSpot`: when the spot is a `tf_spawnfile_point`, the two angle lines (`v_angle = 0`, `angles = spot angles`) are replaced by `tf_spawn_file_server::ApplySpawnView( pPlayer, spot )` (`v_angle` = `angles` = the spot's view angles, `fixangle` TRUE). Map spots keep today's lines. | Reuses `IsSpawnPointValid`, `UTIL_FindEntityByClassname` and the placement path; the branch is the only place that knows the view (D9). At most 128 edicts. |
| D11 | Random choice and occupancy | Candidates: the `tf_spawnfile_point` entities the player's team may use (D12). For each: `free` = `IsSpawnPointValid( pl, e )` (no other player within 128 u); `nearestEnemy` = distance to the nearest **living enemy**: in FFA every other living player, in TDM every living player of the other team (`kNoEnemy` when none). Pick with the existing pure `tf_ffa_rules::PickSpawn( cand, n, RANDOM_FLOAT( 0, 0.9999 ), telefrag )` (random among the free points in the farthest third). Bots go through the same hook. | Random, away from enemies, the FFA rule already tested; occupied points are never used. |
| D12 | Team field | FFA: every point. TDM: points with team 0 or the player's team. If that leaves no point for the team (a file with only the other team's points), every point is used and `TFSPAWNFILE team-fallback team=<t>` is logged once per team per map. A TDM player on no team (`Team::Unassigned`) keeps today's path (no file pick). | The 65 shipped files are all team 0 (both teams share the points, which is what CSDM does); a hand-made file may split them. |
| D13 | Every point occupied (**decided by the human 2026-12-16, Q3**) | No telefrag: when `PickSpawn` reports `telefrag` (no free candidate), the file pick returns "none" and the mode uses its existing map-spawn pick for this one spawn; `TFSPAWNFILE full player=<n> points=<n> fallback=map` (`at_aiconsole`). | CSDM does the same (normal spawn when no point qualifies); nobody dies for a spawn. |
| D14 | How the files reach a dev install (**decided by the human 2026-12-16, Q5: "once map is loaded, load its spawn file only"**) | **Run time:** only the current map's file is ever read (D3, D4). **Import:** third-party data, never committed. `scripts\import-dev-assets.bat` gets a new optional source `TF_CSDM_SPAWNS_DIR` (default `%USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm`) and copies **every `*.spawns.cfg` of that folder** into `maps\` (65 today), so any installed map that has a file can use it. Two parts (3.6): (a) the **evidence map's file is a pinned row** like every other import row: `de_dust2_cz.spawns.cfg` -> `maps\de_dust2_cz.spawns.cfg`, SHA-256 `8960de46e8d82273b833a6054498296978211a29735224547fede15fb224a6b4`; (b) a **bulk step** copies every other `*.spawns.cfg` of the folder, unpinned, under these limits: only names matching `*.spawns.cfg`, only files of at most 65536 bytes (a larger one is reported and skipped: the game would reject it anyway), plain copy only (nothing is opened or run), and an existing `maps\<name>` is **kept, not overwritten** (a hand-edited file in the dev install survives a re-import; reported as `kept`). It prints `CSDM spawn files: copied <n>, kept <n>, skipped <n>`. A missing source folder reports `MISSING source` and the rest of the import completes (exit 7, as for every row). | The human's Q5 answer. The bulk copy is a documented exception to the script's "every file pinned" rule: 64 small text files read as data, size-bounded here and parsed by a bounded parser in the game (D5, D6); the one file the evidence depends on keeps the pinned hash. |

## 2. Database / API / network / environment variables

- **Database:** none. **API / network messages:** none (the point entities are never sent; the spawn itself is the existing path).
- **Environment variables:** one new, read only by `scripts\import-dev-assets.bat`:

  | Name | Purpose | Required | Default | Example | Read by |
  |---|---|---|---|---|---|
  | `TF_CSDM_SPAWNS_DIR` | the CSDM download's `configs\csdm` folder holding `<map>.spawns.cfg` | optional | `%USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm` | `D:\downloads\csdm-2.1.2\addons\amxmodx\configs\csdm` | the import script (`if "%TF_CSDM_SPAWNS_DIR%"=="" set ...`, documented in the header `rem Env` list) |

- **Cvars / real-game settings:** none (always on in TDM and FFA when a valid file exists). Test build only: the commands of 3.4.
- **Version (`tf_version.h`):** unchanged.

## 3. Contract

### 3.1 `game_shared/tf_spawn_file.h` / `.cpp` (new, pure: no engine calls; compiled into the server and the client like `tf_ffa_rules`)

```cpp
#pragma once
#include "tf_game_mode.h"
#include "tf_teams.h"

namespace tf_spawn_file
{
constexpr int   kMaxPoints    = 128;	// points after this are ignored (counted)
constexpr int   kMinPoints    = 2;	// fewer usable points: the file is not used (CSDM's minimum)
constexpr int   kMaxFileBytes = 65536;	// a larger file is not parsed
constexpr int   kMaxLineChars = 256;
constexpr int   kMaxMapName   = 64;
constexpr float kMaxCoord     = 65536.0f;	// |origin| sanity bound
constexpr float kLiftUnits    = 18.0f;	// standing minus duck hull half-height (D7)
constexpr float kFloorSearch  = 256.0f;	// no ground within this below a point: no-floor (D7)
constexpr int   kLoggedBadLines = 4;

enum class LineError : unsigned char { None = 0, Columns, Number, Range, Team, TooLong };
constexpr float kMaxViewPitch = 89.0f;	// the view pitch is clamped to [-89, 89] (D9)
// body = columns 4-6; view = columns 8-10 (10 columns) or a copy of body (6 columns, hasView false); team Unassigned = any (column 7 = 0 or a 6-column line)
struct Point { float origin[3]; float body[3]; float view[3]; bool hasView; tf_teams::Team team; int line; };
struct ParseStats
{
	int lines, comments, parsed, bad, ignored;
	int badLine[kLoggedBadLines]; LineError badWhy[kLoggedBadLines];	// the first bad lines, in order
};

// text need not be NUL-terminated; length <= kMaxFileBytes is the caller's check. Returns the number of points written (<= maxOut).
int Parse( const char *text, int length, Point *out, int maxOut, ParseStats &stats );
bool FileName( const char *map, char *out, int outSize );	// "maps/<map>.spawns.cfg"; false for null / empty / too long / '/', '\\', ':' or ".."
bool ModeUsesFile( tf_game_mode::Mode m );	// TeamDeathmatch, FreeForAll
bool TeamAllows( tf_teams::Team pointTeam, tf_teams::Team playerTeam, bool modeHasTeams );	// FFA: true; TDM: any-point or same team
float NormalizeAngle( float a );	// (-180, 180]
// D9: the view a spawn applies: view (or body when !hasView), each angle normalised, pitch clamped to +-kMaxViewPitch, roll 0.
// pitchClamped / rollIgnored / disagree (10 columns: |body yaw - view yaw| > 1 degree) report what was changed or found, for the logs.
struct SpawnView { float angles[3]; bool pitchClamped, rollIgnored, disagree; };
SpawnView ViewFor( const Point &p );

enum class Reason : unsigned char { Used = 0, Off, BadName, Missing, Empty, TooLarge, TooFew };
// modeUses false -> Off; !nameOk -> BadName; !found -> Missing; bytes > kMaxFileBytes -> TooLarge; parsed == 0 -> Empty; usable < kMinPoints -> TooFew; else Used
Reason Decide( bool modeUses, bool nameOk, bool found, int bytes, int parsed, int usable );
const char *ReasonName( Reason r );	// "used", "off", "bad-name", "missing", "empty", "too-large", "too-few"
const char *LineErrorName( LineError e );	// "", "columns", "number", "range", "team", "too-long"
}
```

### 3.2 `server/tf_spawn_file_server.h` / `.cpp` (new, both builds)

```cpp
namespace tf_spawn_file_server
{
enum class WorldCheck : unsigned char { Ok = 0, Lifted, Solid, NoFloor };
WorldCheck CheckPoint( const Vector &in, Vector &out );	// D7; out = in or in + kLiftUnits z

struct LoadResult { tf_spawn_file::Reason reason; tf_spawn_file::ParseStats stats; int solid, noFloor, lifted, used; };
// D4: removes every tf_spawnfile_point, then (when ModeUsesFile and multiplayer) reads maps/<map>.spawns.cfg and creates one entity per usable point
LoadResult OnLevelStart( tf_game_mode::Mode mode, bool multiplayer );
// the same from a text (the file path above and the test-build commands); sourceName is only for the log
LoadResult LoadText( const char *text, int length, const char *sourceName, tf_game_mode::Mode mode );
void Clear( void );	// removes the entities; Active() false
bool Active( void );	// the last load was Used
int  Count( void );	// live tf_spawnfile_point entities

// D11-D13: a file point for this player, or nullptr (not active, unassigned in a team mode, or every allowed point occupied).
// playerTeam = Team::Unassigned and modeHasTeams false for FFA. ignoreEnemies: the self-test (every distance unbounded).
CBaseEntity *Pick( CBasePlayer *pl, bool modeHasTeams, bool ignoreEnemies = false, bool *fullOut = nullptr );

bool IsFilePoint( const CBaseEntity *spot );	// a tf_spawnfile_point
// D9 / D10: called by CGameRules::GetPlayerSpawnSpot instead of its two angle lines when the spot is a file point:
// pl->pev->v_angle = pl->pev->angles = the spot's v_angle (the SpawnView), pl->pev->fixangle = TRUE
void ApplySpawnView( CBasePlayer *pl, CBaseEntity *spot );

void RegisterCommands( void );	// test build: 3.4; called from the server's command registration beside tf_test_tdm
}
```

`tf_spawnfile_point`: `class CTfSpawnFilePoint : public CPointEntity {}` + `LINK_ENTITY_TO_CLASS( tf_spawnfile_point, CTfSpawnFilePoint )` in the
same `.cpp`. Created with `CBaseEntity::Create( "tf_spawnfile_point", origin, body, nullptr )` (`pev->angles` = the body angles as read, roll
included), then `pev->v_angle` = `ViewFor( point ).angles` (roll 0, pitch clamped), `pev->team`, `pev->iuser1` = line; no `SET_MODEL`,
`SOLID_NOT`, `MOVETYPE_NONE`. Not in the FGD (not a mapper entity).

### 3.3 Mode hooks (`server/gamerules/`)

- `tf_ffa_mode.cpp` `CFreeForAllMode::GetPlayerSpawnSpot`: first `tf_spawn_file_server::Pick( pl, false )`; a non-null result -> `spot` =
  it, return true; else today's `PickSpot( pl, false, spot )`. `PickSpot` itself is unchanged (the existing `tf_test_ffa` keeps calling it).
- `tf_tdm_mode.cpp` `CTeamDeathmatchMode`: **new override** `GetPlayerSpawnSpot`: when `pl->m_tfTeam != Team::Unassigned` and
  `tf_spawn_file_server::Pick( pl, true )` returns a point -> use it; else `CTeamModeBase::GetPlayerSpawnSpot( pl, spot )` (today's path).
  `CTeamModeBase`, the round modes and the VIP mode are not touched.
- `server/gamerules/gamerules.cpp` `CGameRules::GetPlayerSpawnSpot` (D10): after the origin and velocity lines, `if(
  tf_spawn_file_server::IsFilePoint( pSpawnSpot )) tf_spawn_file_server::ApplySpawnView( pPlayer, pSpawnSpot ); else` today's two lines
  (`v_angle = g_vecZero`, `SetAbsAngles( spot angles )`); `punchangle` and `fixangle` stay as they are for both.
- `server/client.cpp` `ServerActivate`, right after `g_pGameRules->Mode()->OnLevelStart()`:
  `tf_spawn_file_server::OnLevelStart( g_pGameRules->Mode()->Kind(), g_pGameRules->IsMultiplayer() != FALSE );`

### 3.4 Test-build commands (`#ifdef TF_DEV_TESTS`, in `tf_spawn_file_server.cpp`)

- `tf_test_spawnfile` - the live self-test (7.2).
- `tf_dev_spawnfile_load [<game-relative path>]` - re-reads a file (default the map's) with the running mode and recreates the points; logs the
  `TFSPAWNFILE` load line. Lets an evidence run try a broken scratch file without restarting.
- `tf_dev_spawnfile_list` - one line per point: `TFSPAWNFILE point ent=<n> line=<n> team=<any|rebel|special-force> origin=(x y z) body=(p y r)
  view=(p y r) cols=<6|10>`.

### 3.5 Log lines (`TFSPAWNFILE`, both builds)

| When | Level | Line |
|---|---|---|
| each map load | `at_console` | `TFSPAWNFILE map=<map> mode=<tf_game_mode::Name> rules=<sp\|mp> file=maps/<map>.spawns.cfg result=<used\|off\|fallback> reason=<ReasonName> lines=<n> parsed=<n> bad=<n> ignored=<n> solid=<n> nofloor=<n> lifted=<n> used=<n> min=2` |
| each logged bad line (D6) | `at_console` | `TFSPAWNFILE bad line=<n> why=<LineErrorName>` |
| each rejected / lifted point | `at_aiconsole` | `TFSPAWNFILE point line=<n> check=<lifted\|solid\|no-floor> origin=(x y z)` |
| each point whose angles were changed or disagree (D9) | `at_aiconsole` | `TFSPAWNFILE point line=<n> check=<pitch-clamped\|roll-ignored\|angles-disagree> body=(p y r) view=(p y r)` |
| each file spawn | `at_aiconsole` | `TFSPAWNFILE spawn player=<n> team=<any\|rebel\|special-force> line=<n> origin=(x y z) view=(p y r) nearest=<d> free=<n>/<n>` |
| no free point (D13) | `at_aiconsole` | `TFSPAWNFILE full player=<n> points=<n> fallback=map` |
| team fallback (D12) | `at_console` | `TFSPAWNFILE team-fallback team=<rebel\|special-force> points=<n>` |

`result=off` for a mode without files, `fallback` for a file mode whose file is missing or invalid, `used` otherwise.

### 3.6 `scripts\import-dev-assets.bat` (hl repo)

- Header line 2: add "the CSDM spawn point files (maps\*.spawns.cfg; de_dust2_cz's pinned)".
- `rem Env` list: `TF_CSDM_SPAWNS_DIR` (2, table).
- Exit-code comment: "all 352 files" -> "all 353 files" (the pinned rows); add "The CSDM spawn file of de_dust2_cz (1 file, P15bk.1) is a plain
  row; the other CSDM spawn files are a bulk copy, not pinned and not counted in 353 (P15bk.1, D14)."
- Default: `if "%TF_CSDM_SPAWNS_DIR%"=="" set "TF_CSDM_SPAWNS_DIR=%USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm"`.
- (a) Pinned row, after the de_dust2_cz map unit:
  `call :row "%TF_CSDM_SPAWNS_DIR%\de_dust2_cz.spawns.cfg" "maps\de_dust2_cz.spawns.cfg" 8960de46e8d82273b833a6054498296978211a29735224547fede15fb224a6b4`
- (b) Bulk step right after it, a new subroutine `:csdmspawns` (contract, the batch text is the developer's):
  - source folder missing -> `echo MISSING source: <folder>`, `set MISSING=1`, return;
  - `for %%F in ("%TF_CSDM_SPAWNS_DIR%\*.spawns.cfg")`: skip `de_dust2_cz.spawns.cfg` (the pinned row owns it); size `%%~zF` above 65536 ->
    `echo SKIPPED (over 64 KiB): <name>`, count `skipped`; `%DST%\maps\%%~nxF` exists -> count `kept`; else `copy` (no `/y`) into
    `%DST%\maps\`, count `copied` (a failed copy -> `COPY FAILED`, `set MISSING=1`);
  - prints `CSDM spawn files: copied <n>, kept <n>, skipped <n>`.
  It never writes outside `%DST%\maps\`, reads the source only, and runs nothing from it.

### 3.7 `game/primext/TACTICAL_FORCE.md`

Under "Game modes (P15b)", a new subsection **"Spawn point files (P15bk.1)"**: the file name and lookup (D3), the format (section 0, D5), the
rules D6-D13, the modes (D1, D2), the log lines (3.5), the test commands (3.4), and that the files are third-party (CSDM 2.1.2) and reach a dev
install only through `import-dev-assets` (D14).

## 4. Files to create / change

Fork `game/primext`:

| File | Change |
|---|---|
| `game_shared/tf_spawn_file.h`, `game_shared/tf_spawn_file.cpp` | new (3.1) |
| `server/tf_spawn_file_server.h`, `server/tf_spawn_file_server.cpp` | new (3.2, 3.4, 3.5), the `tf_spawnfile_point` class |
| `server/CMakeLists.txt` | add `game_shared/tf_spawn_file.cpp` and `tf_spawn_file_server.cpp` |
| `client/CMakeLists.txt` | add `game_shared/tf_spawn_file.cpp` (the pure self-test) |
| `server/client.cpp` | the `OnLevelStart` call (3.3) |
| `server/gamerules/gamerules.cpp` | the file-point branch for the spawn view in `CGameRules::GetPlayerSpawnSpot` (3.3) |
| `server/gamerules/tf_ffa_mode.cpp` | file pick before `PickSpot` (3.3) |
| `server/gamerules/tf_tdm_mode.cpp` | `GetPlayerSpawnSpot` override (3.3); `tf_spawn_file_server::RegisterCommands()` beside `tf_test_tdm` (or in `game.cpp` with the other `tf_test_*`) |
| `client/tf_mode_selftest.cpp` | the pure cases of 7.1 |
| `TACTICAL_FORCE.md` | 3.7 |

hl: `scripts/import-dev-assets.bat` (3.6), `plans/2026-12-14_2026-12-18/p15bk1-csdm-spawn-files/implementation-plan.md` and `evidence/`, the
gitlink bump. No FGD, weapon, loadout, ballistics or asset-data change. Nothing from the CSDM download is committed.

## 5. Behaviour summary

| Situation | Result |
|---|---|
| MP, `tf_mode tdm` or `ffa`, valid `maps/<map>.spawns.cfg` | every human and bot (re)spawns at a random free file point away from enemies, looking where the file says (view yaw and pitch, roll 0) |
| same, all allowed points occupied | that one spawn uses the map's spawns as today (no telefrag from the file) |
| same, file missing, too large, unparseable, fewer than 2 usable points | map's spawns as today; one `result=fallback reason=...` line |
| MP, any other mode (classic, de_ bomb defuse, fy_ / aim_ / cs_ team rounds, as_ VIP) | map's spawns, `result=off` |
| SP, any `tf_mode` | map's `info_player_start`, `result=off` (TDM / FFA are downgraded to classic in SP) |
| TDM player with no team, spectators, intermission view | unchanged (map entities) |

## 6. Risks

- A file made for another version of the map: the world checks drop points in solid or over a void, and the evidence shows the spawns from
  screenshots; points that are valid but odd (e.g. on a roof) are the file author's choice, as in CSDM.
- Spawn protection, the 7 s respawn and the match restart are unchanged: they act on the player after the spot is chosen.
- `tf_spawnfile_point` entities survive the TDM / FFA match restart (`tf_map_reset` only restores its own listed classes and removes gibs and
  grenades), so the points stay for the whole map.

## 7. Tests to define

### 7.1 Pure: `client/tf_mode_selftest.cpp` (test build, `tf_mode_selftest`)

New functions called from the command, each `Check`ing every branch with synthetic numbers (no CSDM data in the source):

- `TestSpawnFileName`: `"de_dust2_cz"` -> `"maps/de_dust2_cz.spawns.cfg"`; null, `""`, 65 characters, `"a/b"`, `"a\\b"`, `"c:x"`, `"..x"` -> false; a
  too-small `outSize` -> false.
- `TestSpawnFileModes`: `ModeUsesFile` true for TeamDeathmatch and FreeForAll, false for Classic, BombDefuse, Elimination, VipAssassination;
  `Resolve( "tdm", "de_x", false ).mode` and `Resolve( "ffa", ..., false ).mode` (SP) are not file modes.
- `TestSpawnFileParse`: a 10-column line (origin, body, view, `hasView` true, team any, line number); a 6-column line (body, `hasView` false,
  team any); team 1 -> Rebel, 2 -> SpecialForce;
  decimals and negatives; CRLF, LF, no final newline, a BOM; blank, whitespace-only, `[x]`, `;`, `#`, `//` lines are comments; 5 and 11 tokens ->
  `Columns`; `12abc`, `x`, `nan`, `inf` -> `Number`; `70000` -> `Range`; team `3` and `-1` -> `Team`; a 300-character line -> `TooLong`; the first 4 bad
  lines recorded in order and the 5th only counted; 130 good lines -> 128 points, `ignored` 2; `maxOut` smaller than the points respected; empty
  text and `length` 0 -> 0 points; text not NUL-terminated (length shorter than the buffer) parses only `length` bytes.
- `TestSpawnFileDecide`: each `Reason` from its inputs, in the order of 3.1 (modeUses false wins over everything; usable 1 -> TooFew; usable 2 ->
  Used); `ReasonName` and `LineErrorName` for every value and `""` out of range.
- `TestSpawnFileTeam`: FFA allows every team; TDM: any-point allows both teams, a Rebel point only Rebel, a Special Force point only Special Force.
- `TestSpawnFileAngles`: `NormalizeAngle` 0, 180, -180 -> 180, 270 -> -90, -190 -> 170, 720 -> 0. `ViewFor`: a 10-column point uses columns
  8-10 (view pitch -3 stays -3, not the body pitch 10); a 6-column point uses its body angles; view pitch 120 -> 89 and -95 -> -89 with
  `pitchClamped`; a non-zero roll -> 0 with `rollIgnored` (a zero roll leaves it false); body yaw 10 / view yaw 12 -> `disagree`, 10 / 10.5 -> not;
  a 6-column point never `disagree`.

### 7.2 Live: `tf_test_spawnfile` (test build, server, in `tf_spawn_file_server.cpp`)

Prints `PASS|FAIL tf_test_spawnfile <case>`, `SKIP ...: <why>` (not counted), a `TFSPAWNFILETEST map=<map> mode=<mode> rules=<sp|mp>` line and
`tf_test_spawnfile: <p> passed, <f> failed`. It leaves the state as it found it (ends with `OnLevelStart( Kind, multiplayer )` again).

| Case | Applies | Checks |
|---|---|---|
| `mode gate` | always | `Active()` == (`ModeUsesFile( Kind())` and multiplayer and the map's file was valid) |
| `sp uses no file` | SP | `!Active()`, `Count() == 0`, `g_pGameRules->GetPlayerSpawnSpot( host )` leaves the host on an `info_player_start` origin |
| `points match the load` | file used | `Count()` == the load's `used`; every point passes `CheckPoint` as `Ok` |
| `picks are file points` | file used | 32 `Pick( host, teams, true )` all return a `tf_spawnfile_point`; at least min(used, 4) distinct |
| `the spawn places the player` | file used | `g_pGameRules->GetPlayerSpawnSpot( host )` on a forced file point: host origin == point origin + 1 z; `v_angle` and `angles` == the point's `v_angle` (pitch included, roll 0); `fixangle` set |
| `view pitch from the file` | MP | `LoadText` of 2 points (map spots) with view pitch 10 and -20 and body pitch -30 / 60: a spawn on each gives `v_angle.x` 10 / -20 (the view, not the body); a 6-column point with body pitch 5 gives 5 |
| `map spots keep the level view` | MP | a spawn on a map spot (file inactive): `v_angle` == 0 and `angles` == the spot's angles, as today |
| `world checks` | MP | `CheckPoint`: a map spot's origin -> Ok; that origin with z = floor + 18 (floor found by a trace down) -> Lifted, out z + 18; `( 60000, 60000, 60000 )` -> Solid; a map spot 2000 u up -> Solid or NoFloor |
| `occupied point skipped` | MP, a second living player | `LoadText` of 2 points (two map spots >= 300 u apart), the other player moved onto point A: 16 picks for the host return only B |
| `all occupied -> map spawn` | MP, two other living players | `LoadText` of 2 points (two map spots), one other player moved onto each: `Pick` returns null with `full` true; the mode's `GetPlayerSpawnSpot` puts the host on a map `info_player_*` spot; nobody took damage; SKIP with fewer than 3 players |
| `team filter` | TDM | `LoadText` with one team-1 and one team-2 point (map spots): a Rebel host picks only the team-1 point, a Special Force player only the team-2 point |
| `team fallback` | TDM | `LoadText` with two team-2 points: a Rebel picks one of them and the `team-fallback` line is logged |
| `invalid text falls back` | MP | `LoadText` of 1 valid point -> `TooFew`, `Count() == 0`, `!Active()`; `LoadText` of garbage -> `Empty` |
| `off modes keep map spawns` | MP, a mode without files | `!Active()`, `Count() == 0` |
| `restored` | always | after the final reload, `Active()` and `Count()` equal their values at the start |

Exact case wording and the order are the developer's choice, as long as every row above is asserted.

### 7.3 Existing tests

No existing test changes. Re-run and stay green: `tf_mode_selftest` (old cases), `tf_test_tdm`, `tf_test_ffa` (its spawn-class case calls
`PickSpot` directly, which is unchanged), `tf_test_round`, `tf_test_intermission`, `tf_bot_selftest`, `tf_test_botroam` (uses the map spot
centroids, unchanged).

## 8. Evidence plan

All runs: an hl worktree with its own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`; the real build at the end), never
the human's `dist\x64` or game; assets via `scripts\import-dev-assets.bat` into that dist (fy_dust_c11 is hand-edited by the human: never copy it
over); launched with `scripts\run.bat x64 ...` (1600x900) with `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `developer 2`,
`sv_cheats 1`, `TF_EXPECT_KIND=test` unless said. Logs and small screenshots in `p15bk1-csdm-spawn-files/evidence/`. Each run passes with no
`Host_Error` and no crash.

1. **Import:** `import-dev-assets.bat x64` copies `maps\de_dust2_cz.spawns.cfg` (pinned row OK) and prints `CSDM spawn files: copied 64, kept 0,
   skipped 0`; `dir maps\*.spawns.cfg` lists 65; a second run prints `copied 0, kept 64`; a hand-edited scratch copy in the worktree dist survives
   the re-import (bulk files only); with `TF_CSDM_SPAWNS_DIR` pointed at a missing folder it reports `MISSING source` and the rest completes.
   `git status` in hl and the fork shows no `.spawns.cfg`.
2. **TDM, de_dust2_cz, MP:** `+maxplayers 8 +tf_mode tdm`, `tf_bot_quota 6`, play 3 minutes with `tf_test_kill` on the host every 20 s. Show:
   the load line `result=used used=32` (de_dust2_cz has 32 points; or fewer with `solid` / `nofloor` counts explained); >= 30 `TFSPAWNFILE spawn` lines, humans and bots, both
   teams, every origin a point of the file (a parsed table: line -> count, >= 10 distinct points); no spawn at an `info_player_*` origin unless a
   `full` line precedes it. **Screenshots:** the host right after 4 respawns (standing view), each paired with its `spawn` line, and one side
   view (third person or a spectator camera) of a bot standing at a file point: the player stands on the floor, not in a wall, facing the yaw.
   For 2 of the host's spawns, a screenshot shows the view tilted by the file's view pitch (the `spawn` line's `view=` pitch not 0), and the log
   shows that no other file is read (`TFSPAWNFILE map=de_dust2_cz ... file=maps/de_dust2_cz.spawns.cfg` is the only load
   line of the map although 65 files are installed).
3. **FFA, de_dust2_cz, MP:** the same with `tf_mode ffa` (team `any` on every line).
4. **Team rounds keep the map spawns:** de_dust2_cz with no `tf_mode` (bomb defuse) and `tf_mode elimination`: `result=off`, every spawn at the
   team's map spots (`TFTEAM spawn ... class=info_player_*`).
5. **SP:** `scripts\run.bat x64 +map de_dust2_cz` with `tf_mode tdm` (SP): `result=off`, the player at `info_player_start`; `tf_test_spawnfile`
   passes (SP cases).
6. **Fallbacks:** fy_dust_c11 with `tf_mode tdm` (no file): `reason=missing`, map spawns. In the worktree dist only, `tf_dev_spawnfile_load
   maps/p15bk1_bad.spawns.cfg` with a scratch file of 1 good line and garbage: `reason=too-few`, the `bad line=` lines, map spawns after a respawn;
   then `tf_dev_spawnfile_load` (the real file) -> `used` again.
7. **Self-tests:** `tf_mode_selftest`, `tf_test_spawnfile` in TDM and FFA (3 to 4 bots) and in elimination and SP, `tf_test_tdm`, `tf_test_ffa`:
   0 failed.
8. **Real build smoke:** `scripts\build-game.bat x64`, TDM on de_dust2_cz with 4 bots for 2 minutes: the `TFSPAWNFILE ... result=used` line and
   `spawn` lines (developer 2), no `Host_Error`; the test commands do not exist (`tf_test_spawnfile` unknown).

## 9. Done when

Both builds compile clean (x64 real and test); 7.1 and 7.2 pass and 7.3 stays green; the evidence of section 8 is in the folder and judged from the
screenshots; `TACTICAL_FORCE.md` and `import-dev-assets.bat` updated; the fork PR merged and tagged, the hl PR bumps the gitlink; no CSDM file is
committed anywhere.

## 10. Decisions taken by the human (2026-12-16) and what remains open

The six questions of the first version were answered by the human on 2026-12-16 (relayed by the coordinator); each answer is recorded in the
named decision.

| Q | Question | Answer | Where |
|---|---|---|---|
| Q1 | Bad lines | Skip them; keep the file if enough good points remain | D6 |
| Q2 | Minimum points | "More is ok": minimum stays 2; the 128-point cap was checked against the largest of the 65 files (40 points, de_dust2) and is kept | D6, D8 |
| Q3 | Every point taken | Use the map's spawn points for that spawn | D13 |
| Q4 | Classic / default mode | Uses the map's own spawns; the files are only for TDM and FFA | D1 |
| Q5 | Import | At run time only the current map's file is read; the import copies all the CSDM files into `maps\` (uncommitted), the evidence map's file pinned by hash | D14, 3.6 |
| Q6 | View at spawn | Use all the information: view angles (8-10) incl. pitch from 10-number lines, body angles (4-6) as the view for 6-number lines; roll read but applied as 0 (stated) | D9, D10 |

**Still open (none blocks the design):**
- **For the human, information only (D9):** the engine gives a spawn one angle channel to the client (`fixangle` sends `pev->angles` as the
  view), and from the first movement frame it derives the body from the view. So the body columns (4-6) cannot be shown independently of the
  view: they are the view on 6-number lines and a consistency check on 10-number lines (they agree on every shipped line). If the human wanted
  the body pitch itself used as the view pitch (what CSDM actually did, which looks down about 3 times too far), that is a one-line change in
  `ViewFor`.
- **For the human, information only (D14):** the bulk copy is the first unpinned step in `import-dev-assets.bat`; the evidence map's file stays
  pinned. Pinning all 65 instead would need 64 more hash rows (practical, but the human asked for "all files in the folder", which a pinned list
  would stop following if the folder changes).
- **For the product-owner:** add F15bk.1 to `features.md` (a new "P15bk - CSDM spawn point files" section) and write `description.txt` in this
  folder; the design uses the id **P15bk.1** (P15bj.1 is the last merged task). The folder holds 65 spawn files, not 67 as first reported (the
  other 2 entries are subfolders).
