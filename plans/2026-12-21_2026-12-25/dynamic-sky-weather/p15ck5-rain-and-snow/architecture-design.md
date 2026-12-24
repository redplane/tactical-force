# P15ck.5: Rain and snow that stay outdoors, with their sounds: architecture design

- **Task:** P15ck.5 (`dynamic-sky-weather/p15ck5-rain-and-snow/`), feature F15ck.5, proposal section 6 (W5).
- **Depends on:** P15ck.1 (faded models no longer write depth), P15ck.2 (the plan on the client). P15ck.7 depends on it (storm rain, sound paths).
- **Branches:** fork `tf/p15ck5-rain-and-snow` from the latest `tf-base-N` that contains P15ck.1 and P15ck.2; hl `features/p15ck5-rain-and-snow` (test
  map, sound rows).
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

The PrimeXT rain and snow (`r_weather.cpp`) follow the server's plan, fall only in map columns open to the sky, never stop on entities, and come with a
rain loop (and a wind loop for snow and storms) whose volume follows how open the viewer's spot is.

## Findings (code)

- `client/render/r_weather.cpp`: `Rain` holds `dripsPerSecond`, `distFromPlayer`, `windX/Y`, `randX/Y`, `weatherMode` (0 rain, 1 snow), `globalHeight`.
  `ProcessRain` spawns drops in a square around `RI->view.origin` at `globalHeight`, traces each down with `EV_SetTraceHull( 2 )` and
  `EV_PlayerTrace( ..., PM_STUDIO_IGNORE, -1, ... )` to find where it dies (water -> rings). Hull 2 in pmove is the **point** hull; `PM_STUDIO_IGNORE`
  still hits other physents (predicted players). Caps: `MAXDRIPS` 40000, `MAXFX` 20000. Sprites `sprites/raindrop.spr`, `snowflake.spr`,
  `waterring.spr` are installed from `game_dir`.
- Settings come from `env_rain` via the `RainData` message (`server/player.cpp:4560-4625`, per player) or the map's rain file (`ParseRainFile`).
- `R_DrawWeather` is called once per scene pass after the translucent pass (`gl_rmain.cpp:1030`); `R_ResetWeather` on map change (`gl_rmisc.cpp:969`).
- Client sounds: `gEngfuncs.pEventAPI->EV_PlaySound( ent, origin, channel, sample, vol, attn, flags, pitch )` and `EV_StopSound`; a WAV with a cue chunk
  loops until stopped; `SND_CHANGE_VOL` changes the volume of a playing sound. CS RED `ambience\rain.wav` (54.5 s), `wind.wav`, `coldwind_1.wav` have cue
  loops; `thunder*.wav` do not.

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Driver:** new `client/render/tf_weather_precip.{h,cpp}` sets the `Rain` parameters from `tf_weather_client::Current()` each frame through a small setter added to `r_weather.cpp` (`R_SetWeatherParams( const RainParams & )`). When the plan has Rain or Snow, the TF values win and a `RainData` message is stored but not applied. When the plan has no precipitation (or no plan), `RainData` / the rain file work as today (a map's own `env_rain` keeps working, single-player included). |
| D5.2 | **Amounts** (pure `tf_weather_precip::ParamsFor( const Plan & )`, tuned on screenshots): rain 2500 drops/s, radius 1200 u; storm rain 4000 drops/s, radius 1200 u; snow 800 flakes/s, radius 1000 u. Wind = plan `windX/Y` x 4 u/s (rain), x 2 (snow), x 1.5 more in a storm; random spread `randX/Y` 20 u/s rain, 40 u/s snow. No client cvar changes them (Q11). |
| D5.3 | **Sky-column cache** `client/render/tf_weather_columns.{h,cpp}`: a 64 u grid in x / y over the world bounds, one byte per cell (Unknown, Open, Closed) plus a float `skyZ` for open cells, allocated on first use per map, freed on `R_ResetWeather`. A cell is resolved once, on demand: trace up from the drop candidate's (x, y) at the viewer's height + 64 u (clamped inside the world) with `PM_WORLD_ONLY` to the world top; the cell is Open when the point 2 u beyond the hit is `CONTENTS_SKY` (fallback: the hit texture name starts with "sky", `EV_TraceTexture`); `skyZ` = hit z - 4. Starting below the ceiling at the viewer's height means a roof above the viewer closes the cell even when the sky is higher. At most 256 new cells resolved per frame (the rest wait: no hitch); the pure grid math (index, bounds, clamping) lives in `tf_weather_columns` and is self-tested. |
| D5.4 | **Spawn rule:** a drop is created only in an Open cell, starting at `min( skyZ, view z + 1500 )`, traced **down** with the point hull and `PM_WORLD_ONLY` to its death height (water handling as today). Candidates in Closed cells are dropped without cost (no retry). Result: no rain under roofs or in tunnels; rain stops at roof edges at 64 u resolution; rain is seen outside through windows and doors. A map with no sky: every cell Closed, no drops, no sound. |
| D5.5 | **Entities never stop drops:** every weather trace uses `PM_WORLD_ONLY` (replacing `PM_STUDIO_IGNORE`), so no player, bot or ghost leaves a dry shape; drawing goes through P15ck.1's no-depth-write ghost. |
| D5.6 | **Openness and sounds** `client/tf_weather_sound.{h,cpp}`: openness = the share of Open cells in the 5x5 cells around the viewer (resolved cells only), smoothed by at most 0.1 per 0.1 s. Rain loop `weather/rain.wav` volume = `kRainVolume` 0.35 x ( 0.25 + 0.75 x openness ); wind loop `weather/wind.wav` (storm) or `weather/coldwind.wav` (snow) at 0.25 x the same curve. Played with `EV_PlaySound( localPlayerIndex, viewOrigin, CHAN_STATIC, ..., ATTN_NONE, 0, PITCH_NORM )`, updated with `SND_CHANGE_VOL`, stopped with `EV_StopSound` on map change, plan change or `R_ResetWeather`. The sound files are loaded by name on the client only (no server precache, no download); a missing file -> silence, `TFWEATHERCL sound-missing=<file>` once. |
| D5.7 | **Sound assets:** CS RED `ambience\rain.wav`, `wind.wav`, `coldwind_1.wav`, `thunder1.wav`, `thunder2.wav`, `thunder_clap.wav` -> `sound\weather\rain.wav`, `wind.wav`, `coldwind.wav`, `thunder1.wav`, `thunder2.wav`, `thunder_clap.wav` (the thunder files are installed here for P15ck.7). Six `call :row "%TF_MAP_DUST2CZ_DIR%\sound\ambience\<file>" "sound\weather\<name>" <sha256>` rows in `scripts\import-dev-assets.bat`, each a plain row on its own; the header comment totals are updated. Never committed. |
| D5.8 | **Kill cam and spectating** use `RI->view.origin`, so the weather and the openness follow the viewed position. Water rings stay as today. |
| D5.9 | **Test map** `content/tactical-force-src/maps/tf_weather.map` (test build only, P15by.1): a sky-roofed courtyard 1024 x 1024 u, a closed room with a roof and a window opening onto the courtyard, a 512 u tunnel, an `info_player_deathmatch` in each part. Built with `scripts\build-maps.bat tf_weather`. |
| D5.10 | **Test build:** `tf_dev_weather_cells 1` draws the resolved cells near the viewer (green Open, red Closed) with TriAPI lines; `tf_dev_weather_stats` prints drops alive, drops spawned / dropped per second, cells resolved, openness, volumes. |

## Database changes

None.

## API changes

No new message or real-game cvar. `RainData` keeps its format (client precedence rule D5.1). Test-build client commands `tf_dev_weather_cells`,
`tf_dev_weather_stats`.

## Environment variables

None new (`TF_MAP_DUST2CZ_DIR` already exists in `import-dev-assets.bat`).

## Tests to define

- `client/tf_weather_selftest.cpp` (new cases): `ParamsFor` for none / rain / storm / snow (amounts, radius, wind scaling); grid math (cell index of a point, bounds clamping, a point outside the world -> no cell, 64 u size); openness smoothing (step limit 0.1); volume curve (open 1 -> 0.35, closed -> 0.0875).
- `TestWeatherSkyColumns` (client, test build, command `tf_weather_columns_test`, run on `tf_weather`): resolves every cell of the map; the Open cells are exactly the courtyard's cells (the map's known extents, +-1 cell at the walls); 2000 simulated drops spawned around a viewer in the room all die above the courtyard floor or outside the room; a trace from inside the room never reports Open.
- `TestWeatherTraceIgnoresEntities` (same command): with a bot standing in the courtyard, the down trace through his position ends on the floor, not on him.
- **Existing tests that must change:** none.

## Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `client/render/r_weather.{h,cpp}` | `R_SetWeatherParams`, `RainData` precedence, spawn through the cell cache, `PM_WORLD_ONLY` traces |
| fork | `client/render/tf_weather_columns.{h,cpp}`, `client/render/tf_weather_precip.{h,cpp}`, `client/tf_weather_sound.{h,cpp}` | new |
| fork | `client/CMakeLists.txt` | new sources |
| fork | `client/tf_weather_selftest.cpp` | the cases and test commands |
| fork | `TACTICAL_FORCE.md` | rain / snow rules, sounds, test commands |
| hl | `content/tactical-force-src/maps/tf_weather.map` | new test map |
| hl | `scripts\import-dev-assets.bat` | six sound rows |

## Contract

```cpp
struct RainParams { int dripsPerSecond; float distFromPlayer, windX, windY, randX, randY; int mode /*0 rain, 1 snow*/; };
void R_SetWeatherParams( const RainParams *p );     // nullptr = give control back to RainData / the rain file
namespace tf_weather_precip { bool ParamsFor( const tf_weather_rules::Plan &p, RainParams &out ); }   // false = no TF precipitation
namespace tf_weather_columns {
enum class Cell : unsigned char { Unknown = 0, Open, Closed };
struct Grid { float minX, minY; int nx, ny; std::vector<unsigned char> cells; std::vector<float> skyZ; };
bool CellOf( const Grid &g, float x, float y, int &index );     // false outside the world
void Reset( void ); Cell Resolve( float x, float y, float viewZ, float &skyZ );   // on-demand, budgeted
float Openness( float x, float y );                         // 0..1 over the 5x5 cells
}
namespace tf_weather_sound { void Frame( const tf_weather_rules::Plan &p, float openness, float frametime ); void Stop( void );
    float RainVolume( float openness ); float WindVolume( float openness ); float Smooth( float cur, float target, float dt ); }
```

## Evidence plan

Test build, 1600x900, `TF_LOADOUT_DIR` scratch, listen server with bots: rain and snow on open ground (de_dust2 rain; snow on a map without a snow ban);
`tf_weather` map: rain stopping at the roof edge, none in the room, rain through the window, `tf_dev_weather_cells 1` overlay; a player and a moving ghost
in rain with no dry outline; FPS from `r_speeds` / the FPS counter, clear vs `tf_dev_weather night storm`, on the same de_dust2 view (at most 10 % drop);
the `tf_dev_weather_stats` volumes indoors vs outdoors. Real-build smoke run.

## Done when

The self-tests pass on `tf_weather`, the FPS budget holds, the screenshots show no indoor rain and no dry outline, both builds succeed, sounds come only
through the import rows.
