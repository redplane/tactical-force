# Dynamic sky and weather: design proposal (for review, not approved)

Status: PROPOSAL. Nothing is coded. The human reviews and answers the open questions (section 13) first.
Author: architect agent, 2026-12-25. Sources read: the sky pack, `TFM_WeatherEffect.sma`, PrimeXT
`client/render` (`r_weather.cpp`, `gl_sky.cpp`, `gl_rmain.cpp`, `gl_rmisc.cpp`, `gl_dlight.cpp`,
`gl_backend.cpp`, `gl_studio_draw.cpp`), `server/world.cpp`, `server/player.cpp`, the Ghost and Zombie
rules, and the stock FWGS engine (read only).

The request: "Ghost and Zombie are darker (dusk or early night), sometimes rain or fog. The fog and
rain pass through the ghost body. The other modes pick at random: dawn, dusk, night or original,
sometimes rain, snow or fog. Every mode can have a thunderstorm. Skies we use are copied into the game."

---

## 1. Feasibility: what works without engine edits

PrimeXT draws the whole 3D scene itself (`HUD_RenderFrame` replaces the engine renderer). Sky, fog,
light styles, particles and post effects are all in our client code. Almost everything is possible.

| Need | Possible? | How (no engine edit) |
|---|---|---|
| Change the sky per map, even in the middle of a match | Yes | Set the server cvar `sv_skyname` (engine flag `FCVAR_MOVEVARS`). The engine sends it to every client in movevars, and each client reloads the six faces from `gfx/env/<name>{rt,lf,up,dn,ft,bk}.{dds,tga,bmp}` (FWGS `cl_parse.c` -> `R_SetupSky`). |
| Darker world (dawn, dusk, night) | Yes | Scale light style 0 on the client (PrimeXT `R_AnimateLight` -> `tr.lightstyle[0]`). World lightmaps, decals and studio models all read it. Add a colour tint with PrimeXT's `CPostFxController` (brightness, R/G/B levels, saturation). |
| Rain and snow | Yes, the code exists | PrimeXT `r_weather.cpp` (BUzer/Paranoia rain): client particles, drops traced to the ground, water rings, rain and snow sprites (`sprites/raindrop.spr`, `snowflake.spr`, `waterring.spr` are already installed from `game_dir`). Today `env_rain` drives it; we drive it from our weather state instead. |
| Fog | Yes | Server `UPDATE_PACKED_FOG` -> movevars `fog_settings` -> PrimeXT `R_UpdateFogParameters` -> forward exponential fog in every shader (world, models, decals, grass, sky at half density). |
| Thunder and lightning flash | Yes | Client: a short boost of the style-0 factor and of the sky brightness, and a delayed thunder sound, triggered by a server event message. |
| Fog and rain through the ghost body | Yes, but needs a renderer fix (section 7) | Today the ghost's translucent body writes depth, so rain drawn after it is cut out around the ghost. |
| Rain stops under roofs | Yes | Drops start only in map columns open to the sky (section 6). |
| A real moving sun with new shadows on CS maps | **No** | CS / GoldSrc maps bake sun and lamps together into light style 0. PrimeXT's dynamic sun (`r_sun_daytime`) needs maps compiled with PrimeXT tools (the `LS_SKY` style). We darken and tint the whole map evenly instead. |
| Stop a player from raising his own `brightness` / `gamma` | **No**, only partly | These are engine video settings. The client DLL could force them, the way `tf_debug_cvars` forces debug cvars, but that overrides the player's own settings. See open question Q10. |
| Reflections (cubemaps) follow a sky changed mid-match | Partly | PrimeXT builds the default cubemap from the sky when the map loads. When the sky is set when the map starts (proposed), the cubemap is right. A later change keeps the old reflections unless we rebuild them (our code, possible). |

**Engine trap to avoid:** if a sky's faces are missing, the engine falls back to the sky `desert`
and logs a warning. The server must check that all six faces of a chosen sky exist before it sets
`sv_skyname` (section 3.4).

**Existing bug found:** `R_UpdateFogParameters` reads the fog colour with
`fog_settings & 0xFF000000 >> 24`. `>>` binds tighter than `&`, so red, green and blue all read the
density byte. Map fog colours are wrong today. The fog task fixes it (with a self-test).

---

## 2. Reference plugin: `TFM_WeatherEffect.sma` (summary)

| Plugin part | What it does | Our version |
|---|---|---|
| Per-map config file `TFM_WeatherConfig.cfg` (weather type, sky, light letter, rain amount) | Map-by-map hand settings | Random selection by rules (section 4). A per-map exclusion file is optional (Q7). |
| `create_entity("env_rain")` / `env_snow` + `cl_weather <n>` sent to clients | Engine/CS built-in weather | PrimeXT `r_weather.cpp`, driven by our `TFWeather` message. |
| `env_fog` with density 0.0018 and colour 128 128 128 | Fog entity | Packed fog in movevars (same path a map's own `fog` key uses). |
| `set_cvar_string("sv_skyname", ...)`, and it reads the map's own `skyname` from the BSP to restore it | Sky change | Same `sv_skyname` cvar. We keep the map's own sky name from `CWorld::KeyValue` for "original". |
| `set_lights("c".."g")` (Zombie: random 2 to 6) | Darkness by light letter (`a` dark .. `m` normal .. `z` bright, 22/256 a step) | A finer client factor on style 0, plus a tint. |
| Lightning: every 0.25 to 4 s, raise the light letter by 0 to 9 steps for 0.15 to 0.3 s | Flash by light letters (a reliable message each time) | One event message per strike; the client plays the flash pattern from a seed. Less traffic, smooth. |
| Thunder: `spk ambience/thunder1|2|thunder_clap.wav` every 1 to 10 s | Global sound | Same sounds, played by the client after the flash with a 0.3 to 3 s delay (distance feel). |
| Rain and wind sounds: `spk` repeated by the file length | Global loops | Client loop (`rain.wav` already has loop cue points), louder outdoors, quieter indoors. |
| Zombie chances: thunder 40 %, wind 50 %, lightning 20 % | Starting point | Used for the proposed chances below (section 4). |

---

## 3. Sky assets

### 3.1 What the pack holds

`C:\Users\Techbank Software\Downloads\counter_strike_sky`:

- **Root `01.jpg` .. `127.jpg`, `11ver1.jpg`, `11ver2.jpg`:** 1024x512 equirectangular **previews**, not sky faces.
- **`skies\<n>\` (127 folders, `11` has `ver1` and `ver2`):** real GoldSrc skyboxes, six faces
  `<name>{bk,dn,ft,lf,rt,up}.tga`, all **256x256**, mostly 24-bit uncompressed TGA (type 2). A few are
  RLE (type 10: `04 sildom2`, `26 rubble`, `66 doubledash1_`, part of `92`, `95`) or 32-bit
  (`24 des`, `32`-`34`, `36`, `37`, `47`, `67`, `69`). FWGS reads all of these. Upper-case `.TGA` in `87`, `90`, `96`.
  Name clash: `des` is both `24` and `55`. Several are Valve's own Half-Life skies (`dusk`, `morning`, `night`,
  `desert`, `2desert`, `city`, `cliff`, `neb6`, `neb7`), which are also in `D:\Games\valve\gfx\env`.
- **`high resolution skies\01..07\<n>.rar`:** each holds six **1024x1024 24-bit BMP** faces, all named
  `mdtsky*` (every archive the same name, so they must be renamed). Previews are `high resolution skies\0n.jpg`.
  They need 7-Zip to unpack (`C:\Program Files\7-Zip\7z.exe` is installed).

### 3.2 Proposed choice per sky slot (picked from the previews)

Every panorama also shows ground below the horizon (mountains, snow, sea). A snowy-ground sky
only goes with snow, and sea skies are skipped (they look wrong on inland maps).

| Slot (installed name) | Pack source | Look |
|---|---|---|
| `tf_dawn1` | `skies\23` `morning` | Clear morning, desert rocks (same scene as dusk1 / night1) |
| `tf_dawn2` | `skies\22` `morningdew_` | Orange sunrise clouds |
| `tf_dusk1` | `skies\16` `dusk` | Orange-blue dusk, desert rocks |
| `tf_dusk2` | `skies\62` `desdusk` | Low sun, warm clouds, desert |
| `tf_dusk3` | `skies\43` `sunset02` | Sunset behind green mountains |
| `tf_dusk4` (hi-res) | `high resolution skies\05` | Orange dusk clouds over dark fields (1024 px) |
| `tf_night1` | `skies\25` `night` | Dark blue night, clouds, desert rocks |
| `tf_night2` | `skies\13` `dashnight256` | Black night, moon, mountains |
| `tf_storm1` | `skies\38` `nuclear_winter` | Dark heavy storm clouds (rain, storm, fog) |
| `tf_overcast1` (hi-res) | `high resolution skies\07` | Grey overcast (rain and fog by day or dawn) |
| `tf_snow1` | `skies\58` `arcn` | Snowy night, moon (snow at dusk or night) |
| `tf_snow2` | `skies\50` `xt_cold` | Cold overcast with snowy ground (snow at dawn or original) |
| `tf_snow3` (hi-res) | `high resolution skies\01` | Snowfield at blue dusk (1024 px) |
| (optional) `tf_night3` | `skies\60` `c2nite` | City skyline at night: urban maps only (Q8) |

Rain, fog and storm at **dusk or night** reuse `tf_storm1` / `tf_overcast1`, drawn darker by a
sky-brightness factor (section 5). One overcast sky then covers every time of day.

### 3.3 How the skies reach the game (never committed)

Following the project rule (third-party assets reach a dev install only through
`scripts\import-dev-assets.bat`) and the CZ-map manifest pattern (P15by.1):

- **New committed manifest** `scripts\assets\tf-skies.tsv`. One row per face: source path relative to
  the pack, target `gfx\env\tf_<slot><side>.tga`, the SHA-256 of the source file. It holds names and
  hashes only, no image data.
- **New helper** `scripts\assets\tf_skies.py` (run with `python -I`, standard library only): `install --pack <dir> --dest <dist game dir>`.
  - It checks each source hash. Each sky is all-or-nothing, and an existing file is never overwritten.
  - It converts each face to **24-bit uncompressed TGA** with the target name (RLE, 32-bit and BMP sources are read in pure Python).
  - For the hi-res rows it unpacks the `.rar` with 7-Zip (`TF_7ZIP`, default
    `C:\Program Files\7-Zip\7z.exe`) into `.tools\skies-unpack`. If 7-Zip is missing, it skips those rows and logs them.
  - Exit codes follow `cz_maps.py`: 6 hash mismatch, 7 source missing.
- **`import-dev-assets.bat`:** a new env var `TF_SKY_PACK_DIR` (default
  `%USERPROFILE%\Downloads\counter_strike_sky`) and one block that calls the helper, with the totals in its header comment.
- The 256 px faces keep their size. The 1024 px faces stay 1024 (fine for GL; about 3 MB a face). Estimated total: about 14 skies, about 25 MB.
- A new `tf_skies::Catalogue` (game_shared) lists the slots. A self-test checks that every catalogue
  slot has a manifest row, so the code and the import cannot drift apart.

### 3.4 Missing skies at run time

The server checks the six faces with `g_engfuncs.pfnFileExists` / a load probe. If they are missing (a real-game
install without the imported assets), it drops that sky from the pool. If the pool is then empty,
it keeps the **map's original sky** with the chosen darkness. It logs `TFWEATHER sky-missing=<slot>` and never
lets the engine fall back to `desert`.

---

## 4. Weather selection (server, once per map)

A new pure rule `game_shared/tf_weather_rules.{h,cpp}` has no engine calls, so self-tests cover every branch.

```
enum class TimeOfDay : uint8 { Original, Dawn, Dusk, Night };
enum class Precip    : uint8 { None, Rain, Snow };
enum class Fog       : uint8 { None, Light, Dense };
struct Plan { TimeOfDay time; Precip precip; Fog fog; bool storm; uint8 skySlot; uint16 seed; int8 windX, windY; };
Plan Pick( Family family, const char *map, uint32 seed, const Overrides &forced, const SkyAvailability &skies );
enum class Family : uint8 { Dark /* Ghost, Zombie */, Open /* Default, TDM, FFA, single-player */ };
```

- **When:** at map start (`CWorld` precache, after the map's own `skyname` / `fog` keys are read).
  This happens before clients load the world, so they load the right sky and cubemap.
  Single-player (`CHalfLifeRules`) and multiplayer (`CHalfLifeMultiplay`) call the same function (SP/MP parity).
  Single-player is family Open. Ghost and Zombie are multiplayer only, so family Dark never occurs in single-player.
- **Proposed chances (the human names the final numbers, Q1):**

| | Ghost, Zombie (Dark) | Default, TDM, FFA, single-player (Open) |
|---|---|---|
| Time of day | Dusk 50 %, Night 50 % (never Original or Dawn) | Original 40 %, Dawn 20 %, Dusk 20 %, Night 20 % |
| Precipitation | None 55 %, Rain 45 % (no snow, Q6) | None 70 %, Rain 18 %, Snow 12 % |
| Fog (independent) | None 60 %, Light 30 %, Dense 10 % | None 80 %, Light 15 %, Dense 5 % |
| Thunderstorm | 35 % of rainy maps (about 16 % overall; plugin: thunder 40 %) | 30 % of rainy maps (about 5 % overall) |

  Fairness limits: Night + Dense fog is not allowed (it becomes Light). Snow + Original time becomes Dawn
  (snow skies). A thunderstorm always has rain and the storm sky.
- **Sky:** Original keeps the map sky. Clear weather uses the time-of-day pool. Rain, fog or storm use
  `tf_storm1` / `tf_overcast1`. Snow uses the snow pool. The pick is `seed % poolSize` among the installed slots.
- **Networking:** the sky goes through `sv_skyname` and the fog through packed fog (both movevars, so every client,
  late joiners included). Everything else goes in a new user message `TFWeather` (about 10 bytes: version, time, precip,
  intensity, fog, storm, seed, wind). It is sent `MSG_ONE` when a client spawns and `MSG_ALL` when it changes, on the same
  path as `RainData` today. In single-player, a restored save re-sends it, and the plan is stored in the save so a loaded game looks the same.
- **Log line (both builds):** `TFWEATHER map=de_dust2 family=open time=dusk sky=tf_dusk2 precip=rain fog=light storm=0 seed=12345`.
- A map's own `env_rain` / `env_fog` keeps working when the weather is Original + None (TF weather overrides it otherwise).

---

## 5. Darkness (dusk, night) and fairness

- **World and models:** the client multiplies light style 0 by a time-of-day factor in `R_AnimateLight`
  (even when `gl_lightstyles 0`). Proposed factors, tuned by screenshot (visual-tuning rule): Dawn 0.80, Dusk 0.60,
  Night 0.38. Other styles (switchable map lights) and fullbright textures stay at full brightness, so lit signs and
  lamps glow at night. Muzzle flashes and other dynamic lights are unchanged, so a shooter lights up at night.
- **Visibility floor for players:** studio models get a minimum light of about 0.5 of normal at night, so a player standing
  in shade is never black. It applies the same to all players and bots. The ghost keeps its own opacity rules.
- **Tint:** `CPostFxController` levels: Dawn warm pink (R 1.05, B 0.95), Dusk orange (R 1.08, G 0.95, B 0.85),
  Night blue and slightly desaturated (R 0.85, G 0.92, B 1.10, saturation 0.8). This is a scene post effect, drawn
  before the HUD, so the **HUD, crosshair, scope overlay, name tags, minimap and menus are unchanged**.
- **Sky brightness:** a new factor in the skybox shader (`gl_sky.cpp`), so one overcast sky works at dusk and at night.
- **Minimap:** the minimap bake (`gl_minimap.cpp`, after light styles) bakes at the normal style-0 value,
  never the night value, so the radar stays readable.
- **Flashbang:** its white-out is a screen effect and is unchanged.
- **Bots and single-player NPCs:** today `tf_bot_perception` has no light model, so bots see in the dark as by day.
  Whether night or fog should shorten bot sight is open question Q4 (proposed: fog yes, night no for v1).

---

## 6. Rain and snow (client), indoor handling

The existing `r_weather.cpp` is reused, with these changes:

- **Driven by `TFWeather`**, not only by `env_rain`. Rain: about 2500 drops/s in a 1200 u radius (heavy storm about 4000).
  Snow: about 800 flakes/s in 1000 u. Wind comes from the plan. All values are tuned on screenshots.
- **Indoors: no rain under a roof.** Today drops start at a fixed height (the `env_rain` origin) and are
  traced down with hull 2. For CS maps we add a **sky-column cache**: a 64 u grid over the map. For each cell, trace up
  once with the point hull from the floor near the viewer to the first surface. The cell is "open" when that surface is
  a sky face (`CONTENTS_SKY` just beyond the hit). The drop starts just under the sky hit and is traced down to the first
  solid (roof edge, ground, water). A drop is created only in open cells. The cache fills lazily and is cleared when the map changes.
  Result: no rain or snow inside buildings or tunnels, rain visible through windows and doors, and rain stopping at roof edges.
- **The trace ignores every entity** (`PM_WORLD_ONLY`, point hull). Today it can hit predicted players, so a
  drop would stop on a player's head. On a ghost that would show a "dry" ghost-shaped gap.
- **Sound:** `rain.wav` (54.5 s, already has a loop cue) as a client loop. Its volume follows how open the viewer is
  (share of open cells within about 300 u): full in the open, about 25 % inside. Snow and storm add `wind.wav` / `coldwind_1.wav`.
  Sounds come from the CS RED folder already used for de_dust2_cz (`TF_MAP_DUST2CZ_DIR\sound\ambience`),
  installed as `sound/weather/rain.wav`, `thunder1.wav`, `thunder2.wav`, `thunder_clap.wav`, `wind.wav`, `coldwind.wav` by
  `call :row` lines with SHA-256. A missing file means silence and never an error.
- Rain may hide footsteps; the volume is kept moderate (Q9).

---

## 7. Ghost mode: rain and fog through the ghost body

**The problem.** A visible ghost is a studio model in `kRenderTransTexture` at renderamt 13 to 26 (5 to 10 %).
`R_RenderTransList` draws translucent meshes **with depth write on** (comment in `gl_rmain.cpp`:
"yes, we rendering translucent objects with enabled depthwrite"). Then `R_DrawWeather` draws the rain and
snow **after** it, with depth test on. Every drop behind the ghost fails the depth test against the ghost's nearly
invisible body. The ghost then shows as a **sharp rain-free silhouette**, much easier to spot than the ghost itself.
The same happens to particles drawn after the translucent pass (`R_DrawParticles( true )`) and to the depth-based
effects (sun shafts, depth of field).

**The fix (renderer, our code):**
1. A studio model drawn in `kRenderTransTexture` with renderamt < 255 (the ghost, and any faded model) draws with
   **depth write off** in the translucent pass. It still depth-tests against walls. Rain and particles behind it are then drawn
   normally, and the ghost tints them by only its 5 to 10 %.
2. The weather trace is world-only (section 6), so a ghost never blocks a drop and never leaves a gap in the snow.
3. Fog is forward fog in the ghost's own shader: its colour is fogged and then blended at its alpha, so in fog it fades with
   the background and never stands out. The self-test and the evidence check that the shader keeps alpha at
   texture alpha x renderamt when fog is on, so the fog never turns the ghost opaque.
4. A still ghost is not sent at all (P15cg anti-wallhack). Nothing changes there.

Evidence (test build): a moving ghost in front of heavy rain, light fog and dense fog, compared side by side
with the same view without the ghost. No outline may be visible.

---

## 8. Fog

- Weather fog is set by the server with `UPDATE_PACKED_FOG` (colour by time of day: dusk grey-orange, night dark blue-grey,
  day grey). Light about 0.0008, dense about 0.0018 (the plugin's value), tuned by screenshot. When the weather has no fog,
  the map's own fog is restored.
- Fix the colour-precedence bug (section 1).
- **Anti-wallhack:** fog limits what an honest client draws, but a changed client could switch it off. Proposal: for
  human viewers, the server's visibility cull (P13q) also skips players and NPCs beyond the distance where the fog is about 98 %
  opaque. Bots are exempt (memory rule). Sounds and the 25 m minimap shooter marker are unchanged.
- The player cannot turn fog or darkness off: they are not client settings.

---

## 9. Thunderstorm

- The server picks the next strike every 6 to 25 s (random) and sends `TFThunder` (`MSG_ALL`: a seed byte).
  Every client, and single-player, plays the same strike:
  - **Flash:** 1 to 3 pulses of 0.08 to 0.25 s that lift the style-0 factor (+0.5 at most) and the sky brightness (x3).
    It is global (CS maps cannot light only the outdoors), so indoor walls brighten too. It is kept weaker indoors only by the sky
    being seen through openings, an accepted limit. It never whites out the screen (no confusion with a flashbang).
  - **Thunder:** `thunder1`, `thunder2` or `thunder_clap`, chosen from the seed, after a 0.3 to 3 s delay, as a local
    (not positioned) sound.
- Storm sky `tf_storm1`, heavy rain, stronger wind.
- The strike is client-side, so bots ignore it (no gameplay effect).

---

## 10. Settings

**Real game (server cvars, `FCVAR_SERVER`, set by the host / Create Server):**
- `tf_weather` (default `1`): `0` = every map plays its original sky, light and fog, with no weather.
- `tf_weather_time` (default `""` = random): `original|dawn|dusk|night`. In Ghost / Zombie, `original` / `dawn` are refused and logged.
- `tf_weather_kind` (default `""` = random): `clear|rain|snow|fog|storm`.
- The chances are constants in `tf_weather_rules`, not cvars (the human names them, a self-test pins them).
  A Create Server "Weather: Random / Off" row is optional (Q5).

**Test build only (`#ifdef TF_DEV_TESTS`):**
- `tf_dev_weather <time> <kind> [fog]`: applies a plan now (sky, light, fog, rain) for evidence.
- `tf_dev_thunder`: one strike now. `tf_dev_weather_info`: prints the plan and the sky-column stats.
- `tf_dev_weather_seed <n>`: replays a seed. A debug overlay draws open sky cells (`tf_dev_weather_cells 1`).
- Self-test command(s) `tf_test_weather` (server rules) and the client checks (section 11).

---

## 11. Performance, self-tests, evidence

**Performance:** the drop pool is capped (`MAXDRIPS` 40000, real use under 10000). There is one down trace per new
drop, and up-traces only when a cell is first seen (cached). Fog and tint are a few shader uniforms. A sky swap
loads six textures once per map. Check: `r_speeds` / FPS in the test build on de_dust2 with heavy rain against
clear weather; the budget is at most a 10 % FPS drop. Players may lower the drop density with a client cvar
`cl_tf_weather_density` 0.25 to 1 (rain never fully off; Q11).

**Self-tests (test build):**
- `TestWeatherPick`: the distribution over 10000 seeds is within 2 % of the table; Dark never gives Original or Dawn or snow;
  the fairness limits; forced cvars; refused values; single-player uses Open.
- `TestWeatherSkyCatalogue`: every slot has six manifest rows; every installed slot has six faces of a valid size;
  a missing slot is never picked; an empty pool falls back to the original sky.
- `TestWeatherWire`: `TFWeather` / `TFThunder` encode and decode round-trip.
- `TestFogPackedColour`: the colour unpack (the precedence bug).
- `TestWeatherSkyColumns` (client, on a new test map `tf_weather` with a courtyard, a roofed room with a window and a
  tunnel): open cells are exactly the courtyard cells, and no drop ends inside the room.
- `TestGhostTranslucentDepth`: a `kRenderTransTexture` studio model with renderamt < 255 is drawn with depth write off;
  a normal model with it on.
- `TestWeatherDarkFactor`: the factors, the model floor, and the minimap bake at the normal value.
- `TestFogCull`: the fog cull distance and that bots are exempt.

**Evidence (screenshots at 1600x900, `TF_LOADOUT_DIR` set, test build, plus one real-build smoke run):**
- Default mode on de_dust2: Original, Dawn, Dusk, Night (same view each), rain, snow, light fog, dense fog,
  a storm flash. Single-player (`+map de_dust2`) and multiplayer (listen server + bot) for each time of day.
- Indoors: rain stops at a roof edge, none inside a room, rain seen through a window.
- Ghost: a moving ghost in front of rain, light fog and dense fog, side by side with the same view without him.
- Zombie: dusk and night (with the zombie HUD visible, to show the HUD is unchanged).
- HUD, crosshair, scope and minimap unchanged at night (side by side with day).
- The `TFWEATHER` log lines, and a missing-sky run (the slot removed) showing the fallback.

---

## 12. Suggested task split (dependency order)

| # | Task | Depends on |
|---|---|---|
| W1 | Weather rules and selection: `tf_weather_rules`, the server pick at map start (SP and MP), `TFWeather` message, cvars, log line, save/restore, dev commands | none |
| W2 | Sky assets and sky switch: manifest, `tf_skies.py`, `import-dev-assets.bat` block, catalogue, availability check and fallback, sky-brightness factor | W1 |
| W3 | Darkness and tint: style-0 factor, model floor, post-fx tint, minimap at normal light | W1 |
| W4 | Ghost translucency fix: depth write off for faded studio models (small; can go first) | none |
| W5 | Rain and snow: drive `r_weather.cpp` from `TFWeather`, sky-column cache, world-only point traces, rain and wind loops, sound rows in the import script | W1, W4 |
| W6 | Fog: weather fog, the colour bug fix, fog cull for human viewers, (bot sight cap if Q4 = yes) | W1, W3 |
| W7 | Thunderstorm: strike events, flash, thunder, storm sky | W2, W3, W5 |

Recommended start: W4 (independent, removes a ghost giveaway that already affects particles today), then W1.

---

## 13. Open questions for the human

1. **Chances:** are the percentages in section 4 right (time of day, rain, snow, fog, thunderstorm per family)?
2. **When it changes:** once per map (proposed), or new weather each round in the round-based play (Default rounds, Ghost, Zombie)? A slow change during the match (dusk turning into night) is possible later.
3. **Darkness level:** is "Night 0.38 with a model floor of 0.5" dark enough for Ghost / Zombie but still fair? (To be tuned on screenshots.)
4. **Bots and NPCs:** should fog (and/or night) shorten bot and single-player NPC sight? Proposed: fog yes (cap at the fog distance), night no.
5. **Settings:** a "Weather: Random / Off" row (and maybe forced time / kind) in Create Server, or server cvars only?
6. **Snow:** allowed in Ghost / Zombie? Allowed on desert maps (de_dust*, de_dust2_cz)? Proposed: no snow in Ghost / Zombie; a per-map "no snow" list for desert maps.
7. **Per-map exclusions:** do you want a data file (`content/tactical-force/data/weather/maps.json`) to ban kinds per map (for example no rain on an indoor-only map)?
8. **Sky choice:** do you approve the slots in section 3.2? Include the city-night sky `c2nite` for urban maps? Include the three 1024 px skies (they need 7-Zip during import)?
9. **Sounds:** use the CS RED `ambience` files (rain, thunder1/2, thunder_clap, wind, coldwind)? Is rain masking footsteps a problem (volume)?
10. **Brightness:** should the client lock the player's `brightness` / `gamma` during dusk and night (it overrides the player's own setting), or leave it as is?
11. **Client density setting:** may players lower the rain density (performance), and may they turn it off completely?
12. **Single-player:** SP uses the Open family. Is that right for SP maps that are indoor or story maps, or should SP weather be off by default?
13. **Lightning indoors:** is a global flash (indoor walls brighten a little too) acceptable?
