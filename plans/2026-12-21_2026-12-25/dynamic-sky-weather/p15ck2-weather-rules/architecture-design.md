# P15ck.2: One weather plan per map, chosen by fixed rules: architecture design (foundation)

- **Task:** P15ck.2 (`dynamic-sky-weather/p15ck2-weather-rules/`), feature F15ck.2, proposal sections 4 and 10 (part W1).
- **Depends on:** none. P15ck.3 to P15ck.9 build on it.
- **Branches:** fork `tf/p15ck2-weather-rules` from the latest `tf-base-N`; hl `features/p15ck2-weather-rules`.
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. Code read (read only) in the main checkout's `game/primext`. No production code.

## Goal

The server makes one weather plan per multiplayer map load from fixed, self-tested rules (families, chances, fairness limits, per-map bans, host
settings, one-shot vote result), keeps the map's own look in single-player and with Off, sends the plan to every client and logs it. Nothing is drawn yet.

## Findings (code)

- The mode is picked once per map in `InstallGameRules` (`server/gamerules/gamerules.cpp:466-501`), called from `CWorld::Precache`
  (`server/world.cpp:715`) after the worldspawn keys were read (`CWorld::KeyValue`, `world.cpp:877`: `skyname` -> `sv_skyname`, `fog` -> `pev->impulse`).
  `UPDATE_PACKED_FOG( pev->impulse )` comes later in `CWorld::Precache` (`world.cpp:870`).
- `tf_game_mode::Resolution` has `mode`, `ghost`, `spDowngraded`; Zombie is `Mode::Zombie`. Multiplayer is `gpGlobals->deathmatch`.
- The engine cvar `sv_skyname` persists across maps. A map without a `skyname` key keeps the previous map's value. If we override it, a later map with no
  key would inherit our override (handled in D2.9).
- User messages: `server/user_messages.cpp` (`REG_USER_MSG`), client hooks `client/hud_msg.cpp`. Per-player state is sent from `CBasePlayer` InitHUD
  (as TFMode is).
- rapidjson is linked into the server and the client (`server/CMakeLists.txt:275`); `game_shared/tf_loadout_profile.cpp` already uses it.
- The vote changes the level in `CHalfLifeMultiplay::ChangeLevel( chosenMap, tfMode )` (`multiplay_gamerules.cpp:1228`), which sets `tf_mode` before
  `CHANGE_LEVEL`. Engine cvars survive a level change.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **Pure rules** in `game_shared/tf_weather_rules.{h,cpp}` (compiled into server and client; no engine calls). Enums `TimeOfDay { Original, Dawn, Dusk, Night }`, `Precip { None, Rain, Snow }`, `Fog { None, Light, Dense }`, `Family { Off, Sp, Open, Dark }`, `Why { Random, Forced, Voted, Off, Sp }`. A `Plan { TimeOfDay time; Precip precip; Fog fog; bool storm; uint16 seed; int8 windX, windY; Family family; Why why; }`. The sky slot is P15ck.3's (it adds `skySlot` to the server state, not to this pure plan). |
| D2.2 | **The chance table** is one `constexpr` table per family in `tf_weather_rules.cpp`, in whole percent, exactly goal.md Q1: Dark: time Dusk 50 / Night 50; precip None 55 / Rain 45 / Snow 0; fog None 60 / Light 30 / Dense 10; storm 35 % of rainy plans. Open: time Original 40 / Dawn 20 / Dusk 20 / Night 20; precip None 70 / Rain 18 / Snow 12; fog None 80 / Light 15 / Dense 5; storm 30 % of rainy plans. `TestWeatherChances` pins every number. Only the human changes them. |
| D2.3 | **Deterministic pick:** `Pick( const PickInput & )` draws each field with a small PRNG seeded by `seed` (xorshift32, in the file), in a fixed order: time, precip, fog, storm, wind. Then it applies, in this order: (1) forced or voted values for each row, (2) the family filter (Dark: no Original, Dawn, Snow), (3) the map bans (D2.6), (4) the fairness limits, (5) the D4 rule. A refused or banned value is replaced by a re-draw from the allowed values of that row (same PRNG), and the result carries a `corrections` bit set (`RefusedFamily`, `Banned`, `NightDenseToLight`, `SnowOriginalToDawn`, `StormNeedsRain`) that the log prints. |
| D2.4 | **Fairness limits** (always, to random, forced and voted plans, D3): Night + Dense -> Light; Snow + Original -> Dawn; storm -> precip Rain (the storm sky is P15ck.3's rule). **Fog choice (D4):** a host or vote "Fog" means precip None, storm false, fog drawn from the family's Light / Dense chances conditioned on fog present (Night -> Light). "Clear" means precip None, fog None, storm false. "Rain" means Rain, no storm, fog random; "Snow" means Snow, no storm, fog random; "Thunderstorm" means Rain + storm, fog random. |
| D2.5 | **Host settings (real game, server cvars, `FCVAR_SERVER`):** `tf_weather` = `random` (default) / `off` / `clear` / `rain` / `snow` / `fog` / `storm`; `tf_weather_time` = `random` (default) / `original` / `dawn` / `dusk` / `night`. Words, letter case and spaces as `tf_game_mode::FromSetting`. An unknown word -> Random, logged `TFWEATHER refuse setting=<cvar> value=<v> why=unknown`. The words and labels live in a tiny shared header `game_shared/tf_weather_choice.{h,cpp}` (enums `HostKind`, `HostTime`, `SettingWord`, `Label`, `FromSetting`, `Offered( Family )`), compiled into server, client **and menu** (P15ck.8 and P15ck.9 use it; it also holds the `Bans` struct so the menu DLL, which compiles `tf_map_vote.cpp`, never needs the rules or rapidjson). No client cvar exists (Q11). |
| D2.6 | **Per-map data file** `content/tactical-force/data/weather/maps.json` (committed; our own data, not a third-party asset). Schema version 1: `{ "version": 1, "maps": [ { "match": ["de_dust*", "de_dust2_cz"], "ban": ["snow"], "urban": false, "note": "desert" } ] }`. `match` items: exact base map name, or a prefix ending in `*`; letter case ignored. `ban` items: `rain`, `snow`, `fog`, `storm` (banning rain also bans storm). `urban: true` marks maps for the city night sky (read by P15ck.3). Several rows may match: bans are united, urban is true if any matching row says so. Pure parser and lookup `game_shared/tf_weather_maps.{h,cpp}` (rapidjson). The server loads it with `LOAD_FILE_FOR_ME( "data/weather/maps.json" )` once per map load. Missing or broken -> no bans, one log line `TFWEATHER maps-file why=<missing|parse:<reason>>`, never a crash. First content: snow banned on `de_dust*` plus the desert maps the developer names from screenshots (D7); urban maps named from screenshots (D8); the PR lists both. |
| D2.7 | **Server flow** `server/tf_weather_server.{h,cpp}`: `BeginMap( const tf_game_mode::Resolution &res, bool multiplayer )` is called in `InstallGameRules` right after `tf_zombie_server::BeginMap`. Family: single-player -> Sp; `tf_weather off` -> Off; Ghost (`res.ghost`) or Zombie (`res.mode == Mode::Zombie`) -> Dark; else Open. Sp and Off make no plan (`time Original, precip None, fog None, storm false`) and never touch `sv_skyname` or fog. Seed = `RANDOM_LONG( 1, 0xFFFF )` (or the test-build replay seed). |
| D2.8 | **Vote handoff (one map only):** an internal server cvar `tf_weather_vote` (`FCVAR_SERVER`-less, `FCVAR_UNLOGGED`; value `"<timeWord> <kindWord>"`, a word may be `random`). P15ck.9 sets it in `ChangeLevel` just before `CHANGE_LEVEL`; `BeginMap` reads it (why = Voted for a non-random row) and **clears it** at once, so the next map without a vote uses the host settings again. A vote result for an Off server cannot exist (the stage is skipped). |
| D2.9 | **Map sky and fog memory** (used by P15ck.3 and P15ck.6, defined here because it is map-start state): `BeginMap` reads `sv_skyname` as the map's own sky, unless it still equals the value this module last wrote (a map without a `skyname` key), in which case it restores the value saved before that override. It keeps `mapSky` and the map's packed fog (`pev->impulse` handed in by `CWorld::Precache` through `NoteMapFog( int packed )`). This task stores them; it never writes `sv_skyname` (P15ck.3 does). |
| D2.10 | **Message `TFWeather`** (`REG_USER_MSG( "TFWeather", 10 )`), layout: byte version (1), byte time, byte precip, byte fog, byte flags (bit0 storm, bit1 sky darkened by time [P15ck.3 sets it], bit2 active), short seed, char windX, char windY, byte reserved 0. Pure `Encode( const Plan &, uint8 flags, uint8 out[10] )` / `Decode( const uint8 *, int, Plan &, uint8 &flags )` in `tf_weather_rules` (Decode refuses a wrong length, version 0 or out-of-range enums). Sent `MSG_ONE` from InitHUD to every human (late joiners included), and `MSG_ALL` when a test-build command changes the plan. **Never sent in single-player.** The client keeps it in `client/tf_weather_client.{h,cpp}` (`tf_weather_client::Current()`, reset to inactive on `VidInit` / map change); later tasks read it. A client that has no message (single-player, Off) behaves exactly as today. |
| D2.11 | **Log line**, both builds, one per map load: `TFWEATHER map=<map> family=<open|dark|off|sp> time=<original|dawn|dusk|night> sky=<name or "map:<name>"> precip=<none|rain|snow> fog=<none|light|dense> storm=<0|1> seed=<n> why=<random|forced|voted|off|sp>` + ` fix=<list>` when corrections apply. P15ck.3 fills the real sky; until then `sky=map:<mapSky>`. |
| D2.12 | **Test build only** (`#ifdef TF_DEV_TESTS`, `server/tf_weather_test.cpp`): `tf_dev_weather <time> <kind> [none|light|dense]` applies a plan now (re-sends TFWeather; P15ck.3 / .6 re-apply sky and fog), `tf_dev_weather_seed <n>` (the next map load uses this seed; `now` re-picks now), `tf_dev_weather_info` (prints the plan and the map row of the data file), `tf_test_weather` (the server self-test). All of them refuse in single-player with `TFWEATHER refuse cmd=<cmd> why=singleplayer`. |
| D2.13 | **A map's own weather:** when the plan is inactive (Off, Sp) or Original + None + no storm, nothing overrides the map's `env_rain` / fog. P15ck.5 and P15ck.6 implement the override side. |
| D2.14 | **CLAUDE.md** gets the "Dynamic sky and weather (P15ck)" bullet with the contents the description lists (in the hl PR), and the three `.claude/agents/*.md` "Project wiring" blocks are updated identically. |

## Database changes

None. New committed data file `content/tactical-force/data/weather/maps.json` (schema above).

## API changes (network messages, cvars, commands)

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Server cvar (real) | `tf_weather` | new | `random` default; `off clear rain snow fog storm`; unknown -> random (logged) |
| Server cvar (real) | `tf_weather_time` | new | `random` default; `original dawn dusk night`; refused for the family -> random (logged) |
| Server cvar (internal) | `tf_weather_vote` | new | one-shot `"<time> <kind>"`, cleared at map load |
| User message | `TFWeather` | new | 10 bytes, D2.10 |
| Test commands | `tf_dev_weather`, `tf_dev_weather_seed`, `tf_dev_weather_info`, `tf_test_weather` | new | D2.12 |

## Environment variables

None.

## Tests to define

- `server/tf_weather_test.cpp` (test build, command `tf_test_weather`, server self-test of the pure rules; also usable from the client):
  - `TestWeatherChances`: over seeds 1..10000 per family, each row's distribution is within 2 percentage points of the table; storm share of rainy plans within 2 points.
  - `TestWeatherDarkFamily`: Dark never gives Original, Dawn or Snow (10000 seeds); forced `snow` / `original` / `dawn` in Dark are refused (`RefusedFamily`) and re-drawn.
  - `TestWeatherFairness`: Night + Dense -> Light; Snow + Original -> Dawn; storm always Rain; each sets its correction bit.
  - `TestWeatherHostChoices`: every `HostKind` / `HostTime` maps to the D2.4 plan; `off` gives family Off with no plan; unknown words -> Random.
  - `TestWeatherVoted`: `tf_weather_vote` text parsed (both rows, one row random, junk -> random); why = Voted.
  - `TestWeatherMapsFile`: the parser on good JSON, prefix and exact matches, letter case, united bans, `rain` banning storm, urban, missing file, broken JSON, wrong version; a map whose file bans rain and snow still gets time and fog; a forced banned kind is re-drawn (`Banned`).
  - `TestWeatherSingleplayer`: family Sp gives no plan and never asks to send.
  - `TestWeatherWire`: Encode / Decode round-trip for every enum value; bad length, version 0, out-of-range values refused.
  - `TestWeatherShippedMapsFile`: the installed `data/weather/maps.json` parses and bans snow on `de_dust2` and `de_dust2_cz`.
- Client: `client/tf_weather_selftest.cpp` (new, command `tf_weather_selftest`): the client decode path (`tf_weather_client` keeps the last plan, a map change resets it).
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_weather_rules.{h,cpp}` | new: enums, chance tables, PRNG, Pick, corrections, Encode / Decode |
| `game_shared/tf_weather_choice.{h,cpp}` | new: host / vote choice enums, setting words, labels, `Offered( Family )` |
| `game_shared/tf_weather_maps.{h,cpp}` | new: maps.json parser and lookup |
| `server/tf_weather_server.{h,cpp}` | new: BeginMap, NoteMapFog, map sky memory, InitHUD send, log, cvars |
| `server/tf_weather_test.cpp` | new: test-build commands and self-tests |
| `server/gamerules/gamerules.cpp` | call `tf_weather_server::BeginMap( res, bMultiplayer )` in `InstallGameRules` |
| `server/world.cpp` | `tf_weather_server::NoteMapFog( pev->impulse )` before the `UPDATE_PACKED_FOG` line (P15ck.6 later changes that line) |
| `server/player.cpp` | InitHUD: `tf_weather_server::SendTo( this )` |
| `server/user_messages.{h,cpp}` | `gmsgTFWeather` |
| `server/game.cpp` | register cvars and (test build) dev commands |
| `server/CMakeLists.txt`, `client/CMakeLists.txt`, root `CMakeLists.txt` (menu target) | add the new sources (`tf_weather_choice.cpp` to all three; rules and maps to server and client) |
| `client/tf_weather_client.{h,cpp}`, `client/hud_msg.cpp`, `client/hud.h`, `client/tf_weather_selftest.cpp` | new message hook and store, self-test |
| `content/tactical-force/data/weather/maps.json` | new data file |
| `game/primext/TACTICAL_FORCE.md` | new section "Dynamic sky and weather (P15ck)": settings, data file, log line, test commands |
| hl `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md` | the convention bullet (D2.14) |

## Contract

```cpp
namespace tf_weather_rules {
enum class TimeOfDay : unsigned char { Original = 0, Dawn, Dusk, Night };
enum class Precip : unsigned char { None = 0, Rain, Snow };
enum class Fog : unsigned char { None = 0, Light, Dense };
enum class Family : unsigned char { Off = 0, Sp, Open, Dark };
enum class Why : unsigned char { Random = 0, Forced, Voted, Off, Sp };
enum Correction : unsigned { kRefusedFamily = 1, kBanned = 2, kNightDenseToLight = 4, kSnowOriginalToDawn = 8, kStormNeedsRain = 16 };
using Bans = tf_weather_choice::Bans;              // defined in tf_weather_choice.h so the menu DLL can use it without the rules
struct Plan { TimeOfDay time; Precip precip; Fog fog; bool storm; unsigned short seed; signed char windX, windY; Family family; Why why; unsigned corrections; };
struct PickInput { Family family; unsigned short seed; tf_weather_choice::HostTime time; tf_weather_choice::HostKind kind; bool timeVoted, kindVoted; Bans bans; };
Plan Pick( const PickInput &in );                 // Family Off / Sp: an inactive plan (Original, None, None, no storm)
bool Active( const Plan &p );                     // family Open or Dark
constexpr int kWireBytes = 10;
void Encode( const Plan &p, unsigned char flags, unsigned char out[kWireBytes] );
bool Decode( const unsigned char *in, int len, Plan &out, unsigned char &flags );
const char *TimeName( TimeOfDay ); const char *PrecipName( Precip ); const char *FogName( Fog ); const char *FamilyName( Family ); const char *WhyName( Why );
std::string CorrectionsText( unsigned c );        // "night-dense-to-light,banned" ...
}
namespace tf_weather_choice {
enum class HostKind : unsigned char { Random = 0, Off, Clear, Rain, Snow, Fog, Storm, Count };
enum class HostTime : unsigned char { Random = 0, Original, Dawn, Dusk, Night, Count };
const char *SettingWord( HostKind ); const char *SettingWord( HostTime );   // "random", "off", "storm", "dusk" ...
const char *Label( HostKind ); const char *Label( HostTime );               // "Random", "Off", "Thunderstorm", "Time of day" rows use these
bool FromSetting( const char *word, HostKind &out );                       // false = unknown (out = Random)
bool FromSetting( const char *word, HostTime &out );
bool OfferedInDark( HostKind k ); bool OfferedInDark( HostTime t );       // Snow, Original, Dawn: false
struct Bans { bool rain, snow, fog, storm; bool urban; };                 // per-map data file result (rain banned implies storm banned)
}
namespace tf_weather_maps {
struct MapRules { tf_weather_rules::Bans bans; };
struct File;                                     // parsed rows
bool Parse( const char *json, size_t len, File &out, std::string &error );
tf_weather_rules::Bans Lookup( const File &f, const char *mapBaseName );
}
namespace tf_weather_server {
void RegisterCvars( void );
void BeginMap( const tf_game_mode::Resolution &res, bool multiplayer );
void NoteMapFog( int packedFog );
const tf_weather_rules::Plan &CurrentPlan( void );
const std::string &MapSky( void ); int MapFog( void ); const tf_weather_rules::Bans &MapBans( void );
void SendTo( CBasePlayer *pl ); void Broadcast( void );
}
namespace tf_weather_client { const tf_weather_rules::Plan &Current( void ); unsigned char Flags( void ); bool Active( void ); void Reset( void ); }
```

## Evidence plan

Test build: TFWEATHER lines over several map loads in Default, Ghost (`tf_mode ghost`) and Zombie (`tf_mode zombie`); `tf_weather storm` + `tf_weather_time night`
(why=forced); `tf_weather_time dawn` in Ghost (refused, logged); `tf_weather snow` on de_dust2 (banned, re-drawn, logged); a second instance joining late
(its client logs the received plan: `TFWEATHERCL` line, test build); single-player `+map de_dust2` logging `family=sp` with no message. Real-build smoke run.

## Done when

`tf_test_weather` and `tf_weather_selftest` pass, the evidence lines are as above, both x64 builds succeed, the smoke runs are clean, CLAUDE.md and the
three wiring blocks carry the bullet.
