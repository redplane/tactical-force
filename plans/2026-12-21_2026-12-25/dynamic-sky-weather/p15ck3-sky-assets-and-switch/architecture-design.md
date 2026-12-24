# P15ck.3: Imported skies and the sky swap, with a safe fallback: architecture design

- **Task:** P15ck.3 (`dynamic-sky-weather/p15ck3-sky-assets-and-switch/`), feature F15ck.3, proposal section 3 and the sky-brightness part of section 5 (W2).
- **Depends on:** P15ck.2 (plan, `tf_weather_server`, map sky memory, data file `urban`). P15ck.7 depends on it (storm sky, sky flash).
- **Branches:** fork `tf/p15ck3-sky-assets-and-switch` from the latest `tf-base-N` that contains P15ck.2; hl `features/p15ck3-sky-assets-and-switch`
  (this one carries most of the change: the manifest, the helper, the import block).
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

The approved sky slots are imported into a dev install from a committed names-and-hashes manifest. The server picks the plan's sky from the installed
slots only and sets it for every player before the world loads. Storm and overcast skies are drawn darker by the time of day. A missing sky never shows
the engine's `desert` fallback.

## Findings (code and assets)

- The engine loads `gfx/env/<name>{rt,lf,up,dn,ft,bk}.{dds,tga,bmp}` (`ref_common.c` `CheckSkybox` / `R_SetupSky`) when `sv_skyname` changes
  (`FCVAR_MOVEVARS`, delta to every client, `cl_parse.c:195`). A missing face -> `missed or incomplete skybox` warning and the `desert` sky.
- PrimeXT draws the sky in `gl_sky.cpp` (`R_DrawSkyBox`, uniforms at `:285-315`) with `forward/skybox_fp.glsl` (`u_LightDiffuse`, `u_FogParams`, output
  `gl_FragColor = vec4( diffuse, 1.0 )`). The default cubemap is built from the sky when the map loads (`gl_cubemap.cpp:449`).
- Pack facts (proposal 3.1): `skies\<n>\` 256x256 TGA (type 2, some type 10 RLE, some 32-bit, upper-case `.TGA` in 87/90/96); `high resolution skies\0n\0n.rar` = six
  1024x1024 24-bit BMP named `mdtsky*`. 7-Zip is at `C:\Program Files\7-Zip\7z.exe` on the human's machine.
- `scripts\import-dev-assets.bat` installs pinned rows (`call :row <src> <dst> <sha256>`) and delegates the CZ maps to `scripts\assets\cz_maps.py`
  (manifest `scripts\assets\cz-maps.tsv`, exit codes 6 mismatch / 7 missing / 5 / 8).
- Server file listing: `GET_FILES_LIST( "maps/*.bsp", &num, 0 )` is used in `ChangeLevel`; the same works for `gfx/env/tf_*`.

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Slots** (catalogue `game_shared/tf_weather_skies.{h,cpp}`, one row per slot: name, source folder in the pack, source stem, pool, `darkenByTime`, `urbanOnly`, `face size`): `tf_dawn1` skies\23 morning (Dawn); `tf_dawn2` skies\22 morningdew_ (Dawn); `tf_dusk1` skies\16 dusk; `tf_dusk2` skies\62 desdusk; `tf_dusk3` skies\43 sunset02; `tf_dusk4` hi-res 05 (Dusk, 1024); `tf_night1` skies\25 night; `tf_night2` skies\13 dashnight256; `tf_night3` skies\60 c2nite (Night, urbanOnly); `tf_storm1` skies\38 nuclear_winter (Storm, darkenByTime); `tf_overcast1` hi-res 07 (Overcast, darkenByTime, 1024); `tf_snow1` skies\58 arcn (SnowNight); `tf_snow2` skies\50 xt_cold (SnowDay); `tf_snow3` hi-res 01 (SnowDusk, 1024). Installed names are always `tf_<slot>`, which fixes the `des` and `mdtsky` name clashes. |
| D3.2 | **Pool rule** (pure `tf_weather_skies::PoolFor( const Plan &, bool urban )`): storm -> {storm1}. Rain or fog (no storm): Original / Dawn -> {overcast1}; Dusk / Night -> {storm1, overcast1}. Snow: Dawn -> {snow2}; Dusk -> {snow3, snow1}; Night -> {snow1} (Snow + Original never happens: P15ck.2 makes it Dawn). Clear: Original -> the map's own sky (no slot); Dawn -> {dawn1, dawn2}; Dusk -> {dusk1..dusk4}; Night -> {night1, night2} plus night3 when the map is urban. The slot = installed pool members in catalogue order, index `seed % count`. |
| D3.3 | **Sky brightness:** a `darkenByTime` slot is drawn at Original 1.00, Dawn 0.85, Dusk 0.60, Night 0.32 (tuned on screenshots). Other slots are already painted for their time (factor 1.0). The server sets TFWeather flags bit1 (`kSkyDarkened`); the client computes the factor from the plan's time (`tf_weather_skies::SkyBrightness( time, darkened )`) and passes it as a new uniform `u_SkyBrightness` (float) in `gl_sky.cpp`. `skybox_fp.glsl` multiplies `sky_color` by it before the sun and the fog. P15ck.7 adds the flash on top of it through the same uniform. |
| D3.4 | **When the sky is set:** `tf_weather_server::BeginMap` (P15ck.2) calls `ApplySky()` at map start, before clients load the world, so the cubemap and every client (late joiners through movevars) are right. Original clear -> `sv_skyname` = the map's own sky (restored, D2.9). The test-build `tf_dev_weather` re-applies the sky now (the client reloads; reflections stay from the map start, accepted in the test build only). |
| D3.5 | **Availability:** once per map load, `GET_FILES_LIST( "gfx/env/tf_*", &num, 0 )` gives the installed files; a slot is installed when all six `tf_<slot><side>.tga` are listed (letter case ignored). A pool member that is not installed is skipped and logged `TFWEATHER sky-missing=<slot>` (once per slot per map). An empty pool -> the map's own sky, the plan's darkness unchanged, the log line says `sky=map:<name> fallback=1`. The engine never gets a name whose faces are missing. |
| D3.6 | **Import helper** `scripts\assets\tf_skies.py` (Python standard library only, run as `python -I`): `install --manifest scripts\assets\tf-skies.tsv --pack <dir> --dest <dist game dir> [--sevenzip <exe>] [--unpack <scratch dir>]` and `verify` (hashes only). Per slot, all or nothing: (1) for hi-res rows, extract the named `.rar` with 7-Zip into `<worktree>\.tools\skies-unpack\<n>` (never into the pack); 7-Zip missing -> skip the three 1024 px slots with `SKIP <slot> no-7zip` (exit stays 0 when nothing else failed); (2) check the SHA-256 of each of the six source files (the BMPs after extraction, and the `.rar` itself too); (3) read the TGA (type 2 or 10, 24 or 32 bit, any origin bit) or the BMP (24-bit uncompressed, bottom-up), (4) write `gfx\env\tf_<slot><side>.tga` as 24-bit uncompressed TGA, bottom-left origin; (5) never overwrite an existing file (a slot whose six targets all exist is reported `KEEP`). Exit codes as `cz_maps.py`: 0 ok, 1 usage, 6 hash mismatch, 7 source missing (the bad slot is skipped, the others continue). Prints totals. |
| D3.7 | **Manifest** `scripts\assets\tf-skies.tsv` (committed; names and hashes only): columns `slot`, `side`, `source` (relative to the pack, e.g. `skies\16\duskbk.tga` or `high resolution skies\05\05.rar|mdtskyBK.bmp`), `sha256`. One row per face (84 rows) plus one row per archive. The catalogue-vs-manifest drift check is a **build-free Python test** (`scripts\assets\tests\test_tf_skies.py`, standard `unittest`, reads the manifest and parses `tf_weather_skies.cpp`'s slot table by regex) plus the in-game check of D3.8. |
| D3.8 | **import-dev-assets.bat block:** new env var `TF_SKY_PACK_DIR` (default `%USERPROFILE%\Downloads\counter_strike_sky`) and `TF_7ZIP` (default `C:\Program Files\7-Zip\7z.exe`), documented in the header comment, one `python -I scripts\assets\tf_skies.py install ...` call whose exit codes 6 / 7 set the script's existing mismatch / missing flags, like the CZ-map block. Not counted in the pinned-row total. |
| D3.9 | No real-game change for missing assets: the real game without the pack falls back to the map sky (D3.5). Sky images are never committed. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Server cvar (engine) | `sv_skyname` | written by `tf_weather_server` | the plan's slot or the map's own sky |
| User message | `TFWeather` | flag bit1 used | `kSkyDarkened` |
| Shader uniform | `u_SkyBrightness` | new | float, 1.0 when no weather |
| Script | `tf_skies.py install / verify` | new | D3.6 |

## Environment variables

| Name | Purpose | Required | Default | Example | Read by |
|---|---|---|---|---|---|
| `TF_SKY_PACK_DIR` | the human's sky pack folder | optional | `%USERPROFILE%\Downloads\counter_strike_sky` | `D:\packs\counter_strike_sky` | `import-dev-assets.bat` -> `tf_skies.py --pack` (folder must exist, else the block is skipped with a message) |
| `TF_7ZIP` | 7-Zip executable for the 1024 px skies | optional | `C:\Program Files\7-Zip\7z.exe` | same | `tf_skies.py --sevenzip` (missing -> the three hi-res slots skipped) |

## Tests to define

- `scripts\assets\tests\test_tf_skies.py` (unittest, no game): manifest has six faces per catalogue slot and no slot outside the catalogue; TGA reader on synthetic type 2 / type 10 / 32-bit / top-left-origin images; BMP reader on a synthetic 24-bit image; the writer output header (24-bit, type 2); never-overwrite and all-or-nothing behaviour on a temporary folder; hash mismatch -> exit 6; missing source -> exit 7; no 7-Zip -> hi-res skipped, exit 0.
- `server/tf_weather_test.cpp` (new cases in `tf_test_weather`): `TestSkyPools` (every plan class gives the D3.2 pool; urban adds night3; Snow + Original never asked); `TestSkyPick` (seed modulo over installed members; a missing member never picked; an empty pool -> map sky with `fallback`); `TestSkyInstalled` (test build, reads the dev install: every installed slot has six faces with a TGA header of 256x256 or 1024x1024, 24-bit, logged per slot; a slot not installed is reported, not failed).
- `client/tf_weather_selftest.cpp` (new case): `SkyBrightness` for each time with and without `darkened`.
- **Existing tests that must change:** none.

## Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/tf_weather_skies.{h,cpp}` | new: catalogue, pools, pick, brightness (added to `server/CMakeLists.txt` and `client/CMakeLists.txt`) |
| fork | `server/tf_weather_server.cpp` | `ApplySky`, availability listing, sky-missing log, `sky=` in TFWEATHER, flag bit1 |
| fork | `client/render/gl_sky.cpp`, `game_dir/glsl/forward/skybox_fp.glsl`, the uniform table (`gl_shader.cpp` / uniform enum) | `u_SkyBrightness` |
| fork | `server/tf_weather_test.cpp`, `client/tf_weather_selftest.cpp` | the cases above |
| fork | `TACTICAL_FORCE.md` | the sky slots and fallback |
| hl | `scripts\assets\tf-skies.tsv`, `scripts\assets\tf_skies.py`, `scripts\assets\tests\test_tf_skies.py` | new |
| hl | `scripts\import-dev-assets.bat` | env vars and the block (CRLF kept) |
| hl | `.gitignore` (if needed) | `.tools\skies-unpack` already under `.tools` (ignored) |

## Contract

```cpp
namespace tf_weather_skies {
enum class Pool : unsigned char { Dawn, Dusk, Night, Storm, Overcast, SnowDay, SnowDusk, SnowNight };
struct Slot { const char *name; Pool pool; bool darkenByTime; bool urbanOnly; int faceSize; };
int SlotCount( void ); const Slot &SlotAt( int i ); int FindSlot( const char *name );     // -1 unknown
// candidate slot indices for the plan, catalogue order; empty = the map's own sky
std::vector<int> PoolFor( const tf_weather_rules::Plan &p, bool urban );
// the chosen slot among the installed candidates: -1 = the map's own sky
int Pick( const std::vector<int> &candidates, const bool *installed /*SlotCount*/, unsigned short seed, std::vector<int> *missing );
float SkyBrightness( tf_weather_rules::TimeOfDay t, bool darkened );    // 1.0 when !darkened
}
```

## Evidence plan

Import script output (first run and a re-run). Test build at 1600x900, `TF_LOADOUT_DIR` scratch: one screenshot per installed slot (same view on de_dust2
via `tf_dev_weather`), the storm sky at dawn, dusk and night, a missing-sky run (one slot's face deleted in the worktree's dist) with `TFWEATHER sky-missing=`
and no engine sky warning in `engine.log`. Real-build smoke run with and without the imported skies.

## Done when

The Python tests and `tf_test_weather` pass, the screenshots show each slot, the fallback run is clean, both builds succeed, no image is committed.
