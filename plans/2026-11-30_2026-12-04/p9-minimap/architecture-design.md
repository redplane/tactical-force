# P9 — Circular HUD minimap: architecture design

- **Task:** P9 (`plans/2026-11-30_2026-12-04/p9-minimap/`), requirement in `description.txt` (product-owner
  owned, not edited here).
- **Feature IDs:** none assigned (the sprint has no `goal.md`, `features.md` or `architecture.md` yet).
- **Depends on:** P3 (build scripts), P4 (gameinfo, `run.bat`), P7 (fork at `tf-base-2`). All source
  references below are to `game/primext` at `tf-base-2`. No other sprint task exists yet.
- **Scope (human, relayed by the coordinator on 2026-11-28):** the mockup and **all its proposals are
  requirements**: the map rotates with the view, with a north-up option; a player arrow and view cone at the
  centre; N/E/S/W on the rim; teammates as blue dots; spotted enemies as orange diamonds, shown **only while
  you or a teammate can see them**; A/B objective badges; out-of-range teammates and objectives pinned to
  the rim; a zone name and heading label under the circle. **Out of scope:** health, armour, ammo, timer
  and crosshair (they were only context in the mockup).
- **Primary test map:** `de_crossfire` (`scripts\run.bat x64 +map de_crossfire`). `tf_lighttest` is a
  secondary check.
- **Status:** **ready for human review.** Nothing is BLOCKED: no existing test changes (there is no test
  suite), and the open questions (§14) have defaults the developer can build against. Q1–Q4 change
  game rules, so they should be answered before milestone M3 starts, not before M1.
- **Author:** architect agent, 2026-11-28. No production code was written.

## 1. Goal

Draw a circular, rotating minimap in the top-left of the HUD. It is generated automatically on the client
from the loaded BSP (no overview TGA, no spectator capture, no per-map step) and shows the local player,
teammates, spotted enemies and objectives in single-player and multiplayer, on Windows x64.

## 2. Findings that shape the design (from source at `tf-base-2` and the local `de_crossfire.bsp`)

| # | Finding | Evidence | Consequence |
|---|---|---|---|
| F1 | PrimeXT's renderer already has an **orthographic top-down path**: `RP_DRAW_OVERVIEW`. It builds an ortho frustum and projection from a `ref_overview_t` (`InitOrthogonal`, `CreateOrtho`), forces full visibility (no PVS), culls leaves against a 2D rectangle (`R_CullNodeTopView`, using `world->orthocenter/orthohalf`), culls faces by `normal.z`, skips subviews and 3D sky, and reverses the depth range. | `client/render/gl_rmain.cpp:336,397,428,472-476,782-810`; `gl_cull.cpp:162-176,220-237`; `gl_subview.cpp:622`; `gl_sky.cpp:427`; `gl_world_new.cpp:2236` (`Mod_SetOrthoBounds`) | The minimap bake reuses this path. Today it is driven only by the engine (`dev_overview`, which reads `GET_OVERVIEW_PARMS()` from the engine), so the bake needs its **own** ortho parameters (new pass flag, §5.2). |
| F2 | PrimeXT already **renders the world off-screen at map load**. The cubemaps are rendered on the first frame, inside `GL_BackendStartFrame` → `GL_LoadAndRebuildCubemaps`, with `R_PushRefState` → `CFrameBuffer::Bind` → `R_RenderScene(&rvp, flags)` → `R_ResetRefState` / `R_PopRefState` and `GL_BindFBO(oldFBO)`. | `gl_backend.cpp:406`; `gl_cubemap.cpp:604-707` | The bake has a tested place, a tested call sequence and a tested FBO class (`CFrameBuffer`, `gl_framebuffer.h`). This is what makes the GPU option cheap to build. |
| F3 | Render-to-texture helpers: `CFrameBuffer` (one colour **or** one depth texture, `FBO_LINEAR`, `FBO_LUMINANCE`), `R_AllocFrameBuffer` (depth renderbuffer, not readable), `CREATE_TEXTURE` (engine-registered texture), `GL_FindShader("common/<name>")` loading `game_dir/glsl/common/<name>_{vp,fp}.glsl`. | `gl_framebuffer.h`; `gl_backend.cpp:666-701`; `enginecallback.h:138`; `gl_debug_overlay_2d.cpp:52` | The bake needs colour **and** a readable depth texture in one FBO. That is a small new FBO wrapper written in the same style (§5.3). |
| F4 | Off-normal passes must be in `RP_NONVIEWERREF`, otherwise `RP_NORMALPASS()` is true and the pass stores efrags, precaches grass and resets the main viewport. | `gl_local.h:142-144`; `gl_rmain.cpp:278,298,365` | The new pass flag is added to `RP_NONVIEWERREF`. |
| F5 | Subview textures switch to float HDR when `gl_hdr` is on. | `gl_subview.cpp:406-410` | The minimap target is always RGBA8 (never `TF_ARB_FLOAT`), and the compose step normalises colour (risk R2). |
| F6 | The client can read the **BSP entity lump** (`worldmodel->entities`, parsed with `COM_ParseFile`). | `gl_rmisc.cpp:717-733` | Objectives and zones that are static in the map are read on the client at load. **No network message is needed for them.** |
| F7 | The HUD already draws screen-space polygons with **TriAPI** (`OrthoQuad`, `DrawSpriteAsPoly`), and `render_api` exposes `GL_Bind(tmu, texnum)` for engine textures. ImGui is the only custom-GLSL 2D drawing, and it runs inside `GL_BackendEndFrame` with a full GL state backup and restore, not in the HUD phase. | `client/render/tri.cpp:20-70`; `common/render_api.h:228`; `gl_backend.cpp:509`; `gl_imgui_backend.cpp:208-330` | The HUD disc is a TriAPI textured triangle fan (§6). No custom shader runs in the HUD phase. |
| F8 | The server sends other entities only when they are in the receiving client's PVS (`AddToFullPack` → `ENGINE_CHECK_VISIBILITY`). Team names reach the client through `TeamInfo` (`g_PlayerExtraInfo[i].teamname`). `CGameRules::PlayerRelationship` returns `GR_TEAMMATE`. | `server/client.cpp:1052-1090`; `client/hud.h:284,638`; `server/gamerules/gamerules.h:145` | Teammates out of the PVS and the "spotted" state are not known to the client. One new server → client message is needed (`TFRadar`, §7.3). |
| F9 | User-message limits on stock FWGS: payload ≤ 2048 bytes, ≤ 197 game messages (47 are registered today). World coordinates are within ±32768 (`WORLD_MAXS`). | `engine/common/common.h:136`; `engine/common/protocol.h:125`; `server/user_messages.cpp`; `common/bspfile.h:52` | `TFRadar` fits easily. Coordinates are sent as clamped signed shorts. |
| F10 | `gl_renderer 0` hands rendering back to the engine renderer (`GL_BackendStartFrame` returns 0). | `gl_backend.cpp:281-292`; `gl_cvars.cpp:159` | With `gl_renderer 0` the bake cannot run. The minimap is hidden and one warning is logged (OQ10). |
| F11 | **`de_crossfire` is third-party CS content.** It is `D:\Games\valve\maps\de_crossfire.bsp` (2.7 MB, BSP v30, 2011), in the human's local Half-Life install. `run.bat` mounts it read-only with `-rodir %HL_ROOT%` (default `D:\Games`). Its `.txt` says "Crossfire remaped by quemeaspen" (a CS 1.6 remake of HL's crossfire). A hand-made overview `D:\Games\valve\overviews\crossfire.{tga,bmp,txt}` is next to it. | local files; `scripts/run.bat` | It must **never be committed**, and neither may its screenshots (P8 precedent: `.tools\p8`). The overview TGA is never read by the feature. It may be used only as a local visual reference when the evidence is reviewed (OQ7). |
| F12 | **`de_crossfire` geometry (offline BSP scan):** world bounds X −1312..1184, Y −2976..1824, Z −2208..−640 (2496 × 4800 × 1568 units). 4743 world faces, 33 brush models. **Up-facing `sky` faces cover the whole map twice**: at z ≈ −672 (top) and z ≈ −2200 (bottom). Real floors run from z ≈ −1920 to −1152 (770 units of sloped terrain and levels). About 3.0 M of 7.1 M units² of floor at z −1856..−1728 lies under another up-facing surface at least 160 units higher (bounding-box test, so this is an estimate). Entities: one `func_bomb_target`, 20 `info_player_start`, 20 `info_player_deathmatch`, 14 `func_wall`, 4 `func_door`, 2 `func_water`, 4 `func_ladder`, `light_environment`, skyname `doom1`. | PowerShell BSP scan (scratch script, not committed) | (a) The bake **must skip `SURF_DRAWSKY`**, or the top sky layer hides the whole map. (b) A single top-down image cannot work: **height slicing is required** (stacked levels), and one flat cut is not enough either, because the terrain spans 770 units (§5.4). (c) Only an **A** objective exists, so the B badge needs a dev test (§12, E8). (d) The map is 4800 units long, so 3 units per texel gives an 832 × 1600 texture. |
| F13 | `run.bat` starts the engine with `-dev 2`, so console notify lines are drawn in the **top-left**, the minimap's corner. | `scripts/run.bat:30`; engine con_notify | This affects dev runs and screenshots only (OQ8). |

## 3. Options for generating the top-down map

| | A. Runtime ortho render-to-texture (GPU) | B. CPU rasterisation of BSP faces | C. Disk cache keyed by map name + CRC |
|---|---|---|---|
| How | Reuse the `RP_DRAW_OVERVIEW` path (F1) from a new bake pass at load (F2), into an RGBA8 colour + depth FBO. Then a compose shader stylises the result and adds outlines. | Walk `worldmodel->surfaces`. Fill up-facing polygons into a CPU colour + height buffer (scanline) and draw wall footprints as lines. Upload with `CREATE_TEXTURE`. | An add-on to A or B. Write the baked image to `cache/minimap/<map>_<crc>_<band>.tga` and load it the next time the map loads. |
| Look | The real lit textures (lightmaps, materials), desaturated and tinted: "looks like the map". | Flat colours only. Texture colour is not available on the CPU (textures live in GL), so the look is height or normal colours. | Same as the source. |
| Multi-floor | Native: the near and far planes do the slicing, and the depth buffer gives the top surface per texel. | Needs a hand-written per-texel depth test, which re-implements the GPU. | n/a |
| Cost | About 1–5 ms GPU per pass at about 1–2 Mtexels (estimate, measured in E6). Runs once at load and again when the player changes height band. | Tens of ms per slice for 2 Mtexels (scanline plus per-texel depth), on the main thread. Slice changes would hitch. | Saves milliseconds. Adds stale-cache risk (map recompiled under the same name), a write into the game dir, and a CRC of a 2.7 MB file at every load. |
| Risk | Side effects of an extra `R_RenderScene` pass (R1), HDR (R2). Both have a precedent (cubemaps, F2). | Low GL risk. Large new code (rasteriser, clipping, depth). | Invalidation bugs. |
| Works with `gl_renderer 0` | No (F10). | Yes. | n/a |

**Recommendation: A, with no disk cache in v1.**
1. The renderer already has the ortho path, the load-time bake slot and the FBO class, so most of the work
   is wiring, not new rendering code.
2. Only A meets "auto-generated **and** looks like the map". B can only give flat colours.
3. Slicing is a near/far-plane change plus a depth texture. In B it is a hand-written depth buffer.
4. The bake cost is milliseconds, so a cache solves no measured problem and adds invalidation risk. If E6
   measures a full bake above 50 ms on the human's machine, C is added in a follow-up task, keyed by map
   name + `FILE_CRC32` of the BSP buffer passed to `R_ProcessWorldData`, under `cache/minimap/` (the
   `cache/glsl` precedent is in `gl_shader.cpp:836`).
5. `gl_renderer 0` is a developer fallback, not a shipped mode, so losing the minimap there is acceptable
   (OQ10).

## 4. Database / API / environment changes

- **Database changes:** none (no database).
- **API changes:** none (no HTTP API). The network contract is one new user message, `TFRadar` (§7.3).
- **Environment variables:** none. Configuration is console variables (§8). No secrets are involved.

## 5. Bake design (client renderer, `client/render/gl_minimap.{h,cpp}`)

### 5.1 Coordinate frame

- **North = +Y, East = +X** (Half-Life yaw 90° faces north, yaw 0° faces east).
  Bearing = `(90 − yaw) mod 360` (N = 0, E = 90).
- The world rectangle `R` = world model `mins.xy .. maxs.xy` plus a 64-unit margin.
  Texel size `t = tf_minimap_texel` (default 3 units). Texture size = `ceil(R / t)`, clamped to
  `[256, 4096]` per axis. If the clamp applies, `t` grows to fit. de_crossfire: 832 × 1600.
- `WorldToUV(x, y) = ((x − R.minx) / R.w, (y − R.miny) / R.h)`. Texture row 0 is south.
- Ortho camera: origin `(R.cx, R.cy, zTop)`, angles `(90, 90, 0)` (looking straight down, screen-up =
  +Y). `xLeft/xRight/yBottom/yTop = ±R.w/2, ±R.h/2`, `zNear = 0`, `zFar = zTop − zBottom`. The developer
  checks the orientation once against a known landmark (E3). If it is mirrored, the angles are fixed, not
  the UVs.

### 5.2 New pass flag and renderer hooks

- `RP_MINIMAPVIEW = BIT(16)` in `enum RefParams` (`gl_local.h`). It is added to `RP_NONVIEWERREF` (F4).
  The bake passes `RP_DRAW_WORLD | RP_DRAW_OVERVIEW | RP_MINIMAPVIEW | RP_NOSHADOWS | RP_NOGRASS |
  RP_FORCE_NOPLAYER`.
- `R_SetupViewCache` (`gl_rmain.cpp:336`): `ov = FBitSet(RI->params, RP_MINIMAPVIEW) ?
  g_Minimap.GetOrthoParms() : GET_OVERVIEW_PARMS()`.
- `R_CullNodeTopView` (`gl_cull.cpp:220`): use the minimap's rectangle when `RP_MINIMAPVIEW` is set,
  instead of `world->orthocenter/orthohalf`, which the engine owns.
- Clear (`gl_rmain.cpp:782`): RGBA `(0,0,0,0)` for `RP_MINIMAPVIEW` (alpha 0 means "no surface").
  This replaces the Valve green.
- Skip in `RP_MINIMAPVIEW`: `SURF_DRAWSKY` surfaces and the skybox (F12a), `SURF_DRAWTURB`/water and
  all translucent entities (water shows the floor below it), studio models, particles, beams, decals,
  dynamic lights, subviews (already skipped), 3D sky (already skipped).
- Entities drawn: the world, plus **opaque static brush entities** (`R_OpaqueEntity` &&
  `R_StaticEntity`, for example `func_wall`, a closed `func_door`, `func_illusionary`). They are drawn in
  their state at bake time.
- Bake hook: `GL_BackendStartFrame`, right after `GL_LoadAndRebuildCubemaps(params)` (`gl_backend.cpp:406`),
  calls `g_Minimap.RunPendingBakes(params)`. It returns at once unless it is a normal pass with
  `RP_DRAW_WORLD`, `tf_minimap` is on and a job is queued. It runs **at most one bake job per frame**.

### 5.3 Targets and passes

`CMinimapTarget` is an FBO with an RGBA8 colour texture (`CREATE_TEXTURE`, `TF_NOMIPMAP | TF_CLAMP |
TF_HAS_ALPHA`) and a `TF_RT_DEPTH` depth texture (the precedent is `GL_InitScreenFBOTextures`,
`gl_rmisc.cpp`). It is sized as in §5.1.

1. **Full pass** (once per map): `zTop = world maxs.z + 16`, `zBottom = world mins.z − 16`. Result: the
   top-most non-sky surface per texel, and its height (from the depth texture). It is kept for the whole
   map: `m_Full` = colour + depth.
2. **Band pass** (per height band, §5.4): the same camera with the band's `zTop/zBottom`, into a scratch
   target.
3. **Compose pass** (fullscreen quad, shader `common/minimap_compose`) writes the band's **final slice
   texture** (RGBA8, mipmapped with `pglGenerateMipmap`, `GL_LINEAR_MIPMAP_LINEAR`, the precedent is
   `gl_cubemap.cpp:627-629`). Per texel:
   - band hit (alpha > 0): floor colour = desaturated lit colour × floor tint. Brightness falls from 1.0
     (within ±48 units of the band reference) to 0.45 at `−tf_minimap_slice_below`.
   - no band hit, but the full pass hit **above** `zTop`: "upper level" = the full colour blended 65%
     toward the void colour (faint: hills and roofs above you).
   - otherwise: void (transparent dark, alpha 0.55 × `tf_minimap_alpha`).
   - outline: a light edge where hit/no-hit changes, or where |Δheight| > 20 units between neighbours.
     This gives the walls: in a top-down view walls are edge-on, so they show up as the gap between floors
     (F12).
   - a one-texel transparent border, so `TF_CLAMP` never smears the edge.

   The shader receives the depth-range convention (reversed in overview mode, `gl_rmain.cpp:799-807`) as a
   uniform. Heights are linear in ortho: `z = zTop − d·(zTop − zBottom)`.

### 5.4 Height slicing (multi-floor, required by F12b)

- Band index `b = floor((feetZ − worldMins.z) / step)`, with `step = tf_minimap_slice_step` (64).
  `feetZ = localplayer.origin.z + curstate.mins.z`. If `mins.z` is 0 (not sent yet), −36 is used.
- The band reference is `c = worldMins.z + (b + 0.5)·step`. `zTop = c + step/2 + tf_minimap_slice_above`
  (56), and `zBottom = c − step/2 − tf_minimap_slice_below` (384). So the cut is 56–120 units above your
  feet. That removes an upper floor of a normal 128-unit HL storey and the ceiling, but keeps crates,
  stairs and your own room. Lower areas within 384 units (courtyards, pits) show darker.
- **Hysteresis:** the band changes only when `feetZ` is more than 16 units outside the current band.
  This stops flicker on stairs and slopes.
- **LRU cache** of composed slices, `tf_minimap_cache` entries (default 6). A miss queues a band job. The
  HUD keeps drawing the previous slice until the new one is ready, so the disc never goes blank. After the
  current band is baked, bands `b ± 1` are pre-warmed, one per frame.
- **de_crossfire specifics:** the sky layers are removed by the sky skip (F12a). Standing on the ground
  (z ≈ −1856), stacked areas above (+160 or more) are cut and stay visible as faint "upper level". High
  terrain (up to −1152) is above `zTop`, so it appears through the full-pass fallback (faint), not as void.
  Walking the 770-unit slope crosses about 12 bands. With 6 cached and pre-warming, a stall is at most one
  bake (E6 measures it). Known edge case: a room more than 120 units **below** a hill, under the hill's
  footprint, shows inside the hill area while you stand on low ground. This is accepted and recorded as R4.
- **Memory:** about 5.3 MB per slice on de_crossfire (≈ 7 MB with mips) × 6, plus the full pass and scratch
  (≈ 21 MB): ≈ 63 MB VRAM. 4096 × 4096 worst case is capped by the clamp, and `tf_minimap_cache` can be
  lowered.

### 5.5 Lifecycle

- New map (`R_NewMap` / world load): free every target and slice, compute `R`, queue the full pass and the
  band of the first frame's player position.
- `vid_restart`, `gl_hdr` or `tf_minimap_texel` change: free and re-queue. `tf_minimap_slice_*` change:
  clear the LRU.
- Disconnect / `Mod_FreeWorld`: free everything (no texture leak, E8).
- `tf_minimap_rebake` (command): clear and re-queue. `tf_minimap_dump` (command): write the full pass and
  the current slice as TGA to `minimap_dump/<map>_full.tga` / `<map>_b<N>.tga` in the game dir, using
  `pglReadPixels` and `SAVE_FILE`. These are for evidence only and are never shipped.
- Log lines (developer ≥ 1): `Minimap: world WxH texels (t=3.0) full pass X.X ms`,
  `Minimap: band N (z A..B) X.X ms, cache k/6`. With `gl_renderer 0`: one line,
  `Minimap: disabled (gl_renderer 0)`.

## 6. HUD design (`client/hud_minimap.cpp`, `CHudMinimap`)

- **Placement:** top-left. Diameter `D = tf_minimap_size` px. 0 means auto: `0.24 × ScreenHeight`,
  clamped to 128..480. The margin is 16 px. The label sits under the disc. The element is hidden by
  `HIDEHUD_ALL`, during intermission, when `tf_minimap 0`, or when no slice exists yet.
- **Disc (circular mask, no stencil, no shader):** a TriAPI `TRI_TRIANGLE_FAN` with 64 segments, bound to
  the current slice texture with `gRenderfuncs.GL_Bind(0, texnum)` and `RenderMode(kRenderTransTexture)`.
  Each rim vertex gets the UV of the world point under it, so **rotation and translation are UV maths
  only**:
  `world = player.xy + Rot(θ)·(offset_px · zoom / (D/2))`, `uv = WorldToUV(world)`,
  with `θ = yaw − 90°` when `tf_minimap_rotate 1` (view-up), and 0 in north-up mode.
  - Comparison: a **stencil** mask needs stencil bits in the engine context and engine state changes in
    the HUD phase. A **shader** mask gives the softest edge, but custom GLSL in the HUD phase has no
    precedent (F7). An **alpha-mask texture** needs two textures, which TriAPI cannot do, or a per-frame
    intermediate FBO. The fan is exactly round, costs 64 triangles and uses only engine APIs.
  - The fan's edge aliasing is hidden by the rim.
  - *Fallback if TriAPI will not sample a client-created texture (R5):* draw the same fan from
    `GL_BackendEndFrame` with the ImGui-style GL state backup/restore (F7), where a shader mask is also
    possible. The M1 spike decides this.
- **Rim:** a `TRI_TRIANGLE_STRIP` ring, 3 px, dark outline plus light inner line. There are 24 tick marks
  and a larger tick every 90°.
- **N/E/S/W:** letters drawn on the rim at bearings 0/90/180/270, rotated with the map in rotate mode and
  fixed in north-up mode. N is accented. Small dark backing quads keep them readable.
- **Player arrow and view cone:** at the centre. The arrow points up in rotate mode, and points to the
  bearing in north-up mode. The cone is a fan with half-angle = current horizontal FOV / 2 (`gHUD.m_iFOV`,
  0 → 90). Its length is 0.45 × radius, and alpha fades from 0.35 to 0 (per-vertex `Color4f`).
- **Markers** (TriAPI untextured: bind a 1×1 white texture made with `CREATE_TEXTURE` at `VidInit`):
  - teammate: a blue dot (6 px). Out of range, it is **pinned to the rim**: a smaller dot on the rim at
    its bearing.
  - spotted enemy: an orange diamond (8 px), inside the range only (not pinned, per the mockup).
  - objective: a circular badge with its letter (A, B, …). Out of range, it is **pinned to the rim**.
  - height hint: a small ▲/▼ chevron next to a marker when |Δz| from your feet > 96.
  - Pinning: `p = centre + dir·(R − m)` when `|offset| > R − m`, with `m` = marker radius + rim width.
- **Label under the disc:** `"<zone> · <cardinal> <bearing>°"`, for example `Bombsite A · NE 042°`, drawn
  with the HUD font (`gHUD.DrawHudString`). Cardinal = 8-point compass from the bearing.
- **Zone name** (`CMinimapZones`, resolved on the client at 4 Hz):
  1. If the map has `func_tf_zone` brushes (key `zonename`): the zone whose bounds contain your feet
     (smallest volume wins).
  2. Otherwise, within 384 units of an objective's bounds: `Bombsite <letter>`.
  3. Otherwise: the 3 × 3 compass sector of the world rectangle (`North-West`, `North`, …, `Middle`).
     de_crossfire has no zones, so it uses steps 2 and 3.
- **Per-frame budget:** < 0.1 ms CPU. About 300 triangles plus a few strings. No GL state changes outside
  TriAPI.

## 7. Marker data

### 7.1 What the client already knows

| Data | Source | SP | MP |
|---|---|---|---|
| Local position, yaw, FOV | `gEngfuncs.GetLocalPlayer()`, view angles, `gHUD.m_iFOV` | yes | yes |
| Other players' positions while in your PVS | `cl_entity_t` with `curstate.messagenum == r_currentMessageNum` (`client/utils.cpp:568`) | — | yes, smooth at frame rate |
| Teams | `g_PlayerExtraInfo[i].teamname` (`TeamInfo`) | — | teamplay only |
| Static objectives | entity lump (F6): `func_bomb_target` (brush model `*N`, centre of its bounds), `info_bomb_target` (origin), new `info_tf_objective` (origin, key `label`) | yes | yes |
| Zones | entity lump: new `func_tf_zone` (brush `*N`, key `zonename`) | yes | yes |

Objective letters come from key `label` when it is set. Otherwise they are assigned A, B, C, … in
entity-lump order. de_crossfire gets **A** only.

### 7.2 What needs the server

- **Teammates outside your PVS:** their positions.
- **"Spotted" enemies:** the state "seen by you or a teammate right now". This needs line-of-sight checks
  that only the server can do. The PVS is not the same as "seen" (F8).

### 7.3 New message `TFRadar` (server → one client, unreliable, `tf_radar_hz` per second, default 5)

```
BYTE  count                      // 0..64 entries; entries beyond 64 are dropped (nearest first)
repeat count:
  SHORT entindex                 // 1..max_edicts
  BYTE  flags                    // bit0 TEAMMATE, bit1 SPOTTED_ENEMY, bit2 MONSTER; other bits 0
  SHORT x, y, z                  // world units, clamped to [-32767, 32767]
```

- 9 bytes per entry. Worst case 64 entries = 577 bytes, under 2048 (F9). Registered as
  `REG_USER_MSG("TFRadar", -1)`. 32 players at 5 Hz and ~20 entries is about 1 KB/s per client.
- **Client merge rule:** an entry replaces the radar state for that entity. Each message is the
  **complete** list: anything not in the latest message is dropped, which gives "shown only while seen".
  If the entity is also current in the PVS, the HUD uses the entity's interpolated origin (smoother) and
  the radar entry's flags.
- Robustness: when `count` is larger than the payload, the client reads only whole entries and logs one
  developer warning. The message never asserts, which keeps the P7 hardening style (`tf_test_usermsg`).

### 7.4 Server radar (`server/tf_radar.{h,cpp}`, `CTFRadar`)

- Called from `StartFrame` (`server/client.cpp:698`) after `g_pGameRules->Think()`. It runs when
  `gpGlobals->time ≥ next` (period `1/tf_radar_hz`) and `tf_radar 1`.
- Per tick, for each **side** (a team in teamplay, otherwise each player is a side of one):
  1. viewers = the side's living players.
  2. candidates = living players on other sides, plus (SP and coop) monsters with
     `IRelationship(player) > R_NO` that are alive and not `EF_NODRAW`.
  3. Candidate E is **spotted** if any viewer V has E's centre inside V's view cone
     (`dot(forward, dir) ≥ cos(tf_radar_fov/2)`, default fov 100) **and** a clear `UTIL_TraceLine`
     (`ignore_monsters`, `dont_ignore_glass`) from V's eye to E's eye, or to E's centre if the first trace
     is blocked. The checks stop at the first viewer that sees E.
  4. For each client on that side, send teammates (excluding itself) plus the side's spotted set.
- Cost bound: traces ≤ 2 × viewers × candidates per side per tick. 16 v 16 at 5 Hz is ≤ 5120 traces/s
  worst case, usually far fewer because of the early exit and the FOV pre-check (E6 measures it).
- **SP:** the player is a side of one. No teammates, unless OQ1 decides otherwise. Hostile monsters that
  the player sees are spotted. A listen server sends to itself through the same path.
- **DM without teams:** no teammates. Enemies are spotted by your own line of sight only.
- Anti-cheat note: the message only reveals teammates and enemies a teammate can see, which is less than
  the PVS already sends.

### 7.5 Inert server entities (`server/entities/tf_map_markers.cpp`)

`func_bomb_target`, `info_bomb_target`, `info_tf_objective` and `func_tf_zone` become no-op classes:
`SOLID_NOT`, `EF_NODRAW`, never sent to clients. This stops unknown-class spam on CS maps and reserves the
names for future game modes. There is **no objective game logic** (plant, capture) in P9 (OQ5).
`primext.fgd` gets `info_tf_objective` (keys `label`, `targetname`) and `func_tf_zone` (key `zonename`).

## 8. Configuration (console variables)

All client cvars are `FCVAR_CLIENTDLL | FCVAR_ARCHIVE`, registered in `CHudMinimap::Init` (HUD) or
`CMinimapBaker::Init` (bake), and clamped on read. They use the `tf_` prefix (precedent:
`tf_test_usermsg`).

| Cvar | Side | Default | Range | Purpose |
|---|---|---|---|---|
| `tf_minimap` | client | 1 | 0/1 | enable |
| `tf_minimap_size` | client | 0 | 0, 128..480 | diameter px (0 = 0.24 × screen height) |
| `tf_minimap_zoom` | client | 1500 | 400..6000 | world units from the centre to the rim |
| `tf_minimap_rotate` | client | 1 | 0/1 | 1 = rotate with view, 0 = north-up |
| `tf_minimap_alpha` | client | 0.9 | 0.2..1 | disc opacity |
| `tf_minimap_texel` | client | 3 | 1..16 | world units per texel (rebake) |
| `tf_minimap_slice_step` | client | 64 | 32..256 | band height |
| `tf_minimap_slice_above` | client | 56 | 16..512 | cut height above the band top |
| `tf_minimap_slice_below` | client | 384 | 64..2048 | depth shown below the band |
| `tf_minimap_cache` | client | 6 | 1..16 | cached slices |
| `tf_minimap_debug` | client | 0 | 0..2 | 1 = log bakes and band changes, 2 = draw the unsliced full pass |
| `tf_radar` | server | 1 | 0/1 | send `TFRadar` |
| `tf_radar_hz` | server | 5 | 1..20 | radar rate |
| `tf_radar_fov` | server | 100 | 30..180 | spotting cone, degrees |

Commands: `tf_minimap_rebake`, `tf_minimap_dump` (client). Under `TF_DEV_TESTS` only:
`tf_test_radar <client#> <case>` (server: `teammate_far`, `enemy`, `oversize`, `truncated`, `clear`) and
`tf_minimap_selftest` (client, §12.1).

## 9. Files to create / change

**Fork `redplane/PrimeXT`, branch `tf/p9-minimap` from `tf-base-2`, merged into `master` and tagged
`tf-base-3`.** One commit per milestone (§11).

| Path | Change |
|---|---|
| `client/render/gl_minimap.h`, `.cpp` | NEW. `CMinimapBaker`, `CMinimapTarget` (picked up by the `render/*.cpp` glob) |
| `client/render/gl_local.h` | `RP_MINIMAPVIEW`, `RP_NONVIEWERREF` |
| `client/render/gl_rmain.cpp` | ortho source, clear colour, skip lists |
| `client/render/gl_cull.cpp` | `R_CullNodeTopView` rectangle source |
| `client/render/gl_backend.cpp` | bake hook after cubemaps |
| `client/render/gl_world_new.cpp`, `gl_sky.cpp` | skip sky/turb surfaces and the skybox in `RP_MINIMAPVIEW`; free on world unload |
| `client/minimap_markers.h`, `.cpp` | NEW. `CMinimapMarkers` (radar state, objectives, teammates), `CMinimapZones`, pure maths helpers |
| `client/hud_minimap.cpp` | NEW. `CHudMinimap` |
| `client/hud.h`, `client/hud.cpp` | class declaration, `gHUD.m_Minimap`, `Init`/`VidInit` |
| `client/CMakeLists.txt` | add `hud_minimap.cpp`, `minimap_markers.cpp` (the root list is explicit) |
| `game_dir/glsl/common/minimap_compose_vp.glsl`, `_fp.glsl` | NEW. Compose shader |
| `server/tf_radar.h`, `.cpp` | NEW. `CTFRadar`; add to the explicit list in `server/CMakeLists.txt` |
| `server/user_messages.cpp` (+ its header) | `gmsgTFRadar` |
| `server/client.cpp` | `StartFrame` → `g_TFRadar.Think()` |
| `server/game.cpp` | server cvars; `tf_test_radar` under `TF_DEV_TESTS` |
| `server/entities/tf_map_markers.cpp` | NEW. Inert classes (glob) |
| `game_dir/primext.fgd` | `info_tf_objective`, `func_tf_zone` |
| `TACTICAL_FORCE.md` | "Minimap (P9)" section: cvars, message, files |

**`hl` repository, branch `features/p9-minimap`:** bump the `game/primext` gitlink to `tf-base-3`; add a
"Minimap" section to `README.md` (cvars, commands); add `plans/2026-11-30_2026-12-04/p9-minimap/
implementation-plan.md` and `evidence/` (logs and text only, §10). No content files are needed: the
shaders ship from `game_dir/glsl`, which `build-game.bat:41` already copies.

## 10. Contract (signatures only)

```cpp
// client/render/gl_minimap.h
struct MinimapSlice {
    TextureHandle texture;      // composed RGBA8, mipmapped
    int           band;         // band index b
    float         zTop, zBottom, refZ;
};
struct MinimapFrame {           // world → texture mapping, valid while HasWorld()
    Vector2D worldMins, worldSize;   // rectangle R
    float    texelSize;
};
class CMinimapBaker {
public:
    void Init();                                   // cvars, commands
    void OnWorldLoaded();                          // compute R, queue full pass
    void OnWorldFreed();
    void RunPendingBakes(RefParams params);        // from GL_BackendStartFrame; ≤1 job per frame
    const ref_overview_t *GetOrthoParms() const;   // for R_SetupViewCache in RP_MINIMAPVIEW
    bool  IsMinimapPass() const;
    bool  GetOrthoRect(Vector2D &center, Vector2D &half) const; // for R_CullNodeTopView
    const MinimapSlice *AcquireSlice(float feetZ); // returns current or last-good slice; queues misses
    const MinimapFrame &GetFrame() const;
    bool  HasWorld() const;
    bool  IsAvailable() const;                     // false with gl_renderer 0
};
extern CMinimapBaker g_Minimap;

// client/minimap_markers.h
enum class MinimapMarkerType { Teammate, SpottedEnemy, Objective };
struct MinimapMarker { MinimapMarkerType type; int entindex; Vector origin; char label[4]; };
class CMinimapMarkers {
public:
    void ParseWorldEntities(const char *entities); // objectives (+ zones via CMinimapZones)
    int  MsgFunc_TFRadar(const char *name, int size, void *buf);
    void Collect(std::vector<MinimapMarker> &out) const;  // merges PVS entities + radar state
    void Reset();
};
class CMinimapZones {
public:
    void ParseWorldEntities(const char *entities, const Vector &worldMins, const Vector &worldMaxs);
    const char *Resolve(const Vector &feet, const std::vector<MinimapMarker> &objectives) const;
};
namespace MinimapMath {                             // pure, covered by tf_minimap_selftest
    float    BearingFromYaw(float yawDeg);           // (90 - yaw) mod 360
    const char *Cardinal8(float bearingDeg);         // "N","NE",...
    int      BandIndex(float feetZ, float worldMinZ, float step);
    bool     KeepBand(int band, float feetZ, float worldMinZ, float step, float hysteresis);
    Vector2D WorldToUV(const Vector2D &w, const MinimapFrame &f);
    Vector2D WorldToDisc(const Vector2D &w, const Vector2D &player, float thetaDeg, float zoom, float radiusPx);
    Vector2D PinToRim(const Vector2D &discPos, float radiusPx, float marginPx, bool *pinned);
}

// client/hud_minimap.cpp (declared in hud.h)
class CHudMinimap : public CHudBase {
public:
    int  Init() override;  int VidInit() override;  int Draw(float flTime) override;
    void Reset() override; void InitHUDData() override;
    int  MsgFunc_TFRadar(const char *pszName, int iSize, void *pbuf);
};

// server/tf_radar.h
class CTFRadar {
public:
    void Think();                                  // StartFrame; rate-limited by tf_radar_hz
    void Reset();                                  // map change
private:
    bool IsSpottedBy(CBaseEntity *viewer, CBaseEntity *target) const;
    void SendTo(CBasePlayer *client, const std::vector<CBaseEntity*> &teammates,
                const std::vector<CBaseEntity*> &spotted);
};
extern CTFRadar g_TFRadar;
```

## 11. Milestones (one commit each in the fork)

- **M1 — spike and bake:** `RP_MINIMAPVIEW`, full pass, `tf_minimap_dump`, plus a plain square TriAPI
  draw to prove R5. **Decision point:** if TriAPI cannot sample the texture, switch to the
  `GL_BackendEndFrame` draw (§6) and report.
- **M2 — slicing and HUD disc:** bands, LRU, compose shader, circular fan, rim, N/E/S/W, arrow, cone,
  rotate/north-up, heading label (sector zones).
- **M3 — markers:** entity-lump objectives, inert entities, `TFRadar` server and client, teammates,
  spotted enemies, pinning, height chevrons.
- **M4 — zones and polish:** `func_tf_zone`, objective-proximity names, FGD, docs, evidence.

The product-owner may split P9 into P9a (M1+M2), P9b (M3) and P9c (M4). The design already follows these
cuts (OQ9).

## 12. Tests to define

There is no automated test suite in this repo. Tests are a clean x64 build, a logged smoke run, and a
`TF_DEV_TESTS` self-test command (the `tf_test_usermsg` precedent). **Existing tests that must change:
none.**

### 12.1 `tf_minimap_selftest` (client, `TF_DEV_TESTS` only; prints `PASS`/`FAIL <case>`, exit summary line)

| Function | Cases (every branch) |
|---|---|
| `BearingFromYaw` | 0→90, 90→0, 180→270, 270→180, −90→180, 450→0 |
| `Cardinal8` | 0, 22.4, 22.5, 45, 337.5, 359.9 boundaries |
| `BandIndex` / `KeepBand` | below world min (clamp 0), exactly on a boundary, inside hysteresis (keep), outside (switch) up and down |
| `WorldToUV` | corners → (0,0)/(1,1), centre → (0.5,0.5), outside → <0 / >1 (not clamped) |
| `WorldToDisc` | θ = 0 and 90 (rotation sign), zoom scaling |
| `PinToRim` | inside (unpinned), exactly on `R − m`, outside (pinned, direction kept), zero vector |
| `MsgFunc_TFRadar` parse | 0 entries; 64 entries; count > payload (whole entries only, one warning); unknown flag bits ignored; complete-list rule removes stale entries |
| `CMinimapZones::Resolve` | inside a zone, nested zones (smallest wins), near objective, each of the 9 sectors |
| `ParseWorldEntities` | `func_bomb_target` with `*N`, `info_bomb_target`, `info_tf_objective` with `label`, automatic A/B lettering order, malformed lump (no crash) |

### 12.2 Evidence (all logs in `plans/.../p9-minimap/evidence/`; screenshots and dumps in `.tools\p9\`, not committed, F11)

| ID | Run | Pass condition |
|---|---|---|
| E1 | `scripts\build-game.bat` (and a `TF_DEV_TESTS` configure) | clean x64 build, no new warnings in new files |
| E2 | `scripts\run.bat x64 +map de_crossfire`, then `tf_minimap_selftest` | all PASS; `engine.log` has no `Host_Error`, has the `Minimap:` bake lines |
| E3 | de_crossfire: `tf_minimap_dump` at spawn | the full-pass TGA shows the layout, with **no sky layer covering it** (F12a). North matches the landmark check. Compared locally against `D:\Games\valve\overviews\crossfire.tga` (reference only, OQ7) |
| E4 | de_crossfire: walk from ground into a stacked/covered area and onto high terrain (`tf_minimap_debug 1`) | band changes logged with hysteresis (no flapping on stairs or slopes); the upper level is faint, not opaque; high terrain is faint, not void; the disc is never blank |
| E5 | de_crossfire: rotate on/off, `tf_minimap_zoom` 600/3000, `tf_minimap_size` 128/480, at 1280×720 and 1920×1080 | the circle is round at every aspect ratio; N/E/S/W correct (face north: N on top in both modes); heading label matches `cl_showpos` yaw |
| E6 | de_crossfire timings | full pass ≤ 50 ms, band ≤ 10 ms, HUD draw ≤ 0.1 ms CPU (logged); VRAM estimate logged; radar: traces/s logged with `developer 2` |
| E7 | listen server `+maxplayers 4 +mp_teamplay 1 +map de_crossfire` and a second client (the P1 `x64-ds-client` setup) | teammate dot in range and pinned out of range; enemy diamond appears only while one of you sees them and disappears within ≤ 1 radar period; A badge pinned when far |
| E8 | `tf_test_radar` cases + B objective (`info_tf_objective` via `tf_lighttest` variant or dev test) | B badge drawn; `oversize`/`truncated` cause no crash (one warning) |
| E9 | `map de_crossfire` → `map tf_lighttest` → `map de_crossfire` | no leak (texture count stable in `r_speeds` / log); tf_lighttest disc correct (secondary map) |
| E10 | `gl_renderer 0` | minimap hidden, exactly one `Minimap: disabled` line, no error |
| E11 | SP (`+map de_crossfire`, `sv_cheats 1`, spawn a hostile monster) | the monster shows as a diamond only while in your line of sight |

## 13. Risks

| # | Risk | Mitigation |
|---|---|---|
| R1 | The extra `R_RenderScene` pass leaks state (frame lists, efrags, occlusion queries, dynamic lights). | Use the same sequence as the cubemaps (F2), add the flag to `RP_NONVIEWERREF`, bake before the main pass, at most one job per frame, push/pop the ref state. E2/E9. |
| R2 | The world shaders output HDR or gamma-dependent colour, so the bake is too dark or too bright. | RGBA8 target; the compose normalises (desaturate plus tint); E3 visual check. |
| R3 | Sky or void layers hide the map (de_crossfire has two, F12a). | Skip `SURF_DRAWSKY` and the skybox; E3. |
| R4 | Slicing heuristics: slopes cause band churn; a room deep under a hill shows inside the hill area. | Hysteresis, LRU, pre-warm, tunable cvars, `tf_minimap_debug 2`. Accepted edge case, documented. |
| R5 | TriAPI does not sample a `CREATE_TEXTURE` texture bound through `GL_Bind`. | M1 spike; fallback draw in `GL_BackendEndFrame` with GL state backup (§6). |
| R6 | Spotting cost on big servers. | Early exit, FOV pre-check, `tf_radar_hz`; E6 measures it. |
| R7 | Maps of 32k units: the texel clamp makes the texture coarse (8 u/texel). | Acceptable for a minimap; logged. |
| R8 | Console notify text overlaps the disc in `-dev 2` runs. | Dev only (OQ8). |
| R9 | Third-party map content leaks into git. | Screenshots and dumps go to `.tools\p9\` only; the dump folder is in the game dir under `dist/` (git-ignored). |

## 14. Open questions for the human

1. **SP teammates:** should allied NPCs (Barney or scientists while following you) show as blue dots?
   *Default: no. SP has no teammates.*
2. **Spotting rule:** the cone is 100° and line-of-sight is checked to the eye or centre, with no distance
   limit, and the enemy is removed as soon as nobody sees them (≤ 1/5 s). Do you want a short linger, like
   CS:GO (for example 1 s)? *Default: no linger.*
3. **SP enemies:** should hostile monsters you can see be "spotted enemies"? *Default: yes.* In DM
   without teams, every other player is an enemy, spotted by your own sight only. Confirm.
4. **Zone names:** they come from `func_tf_zone` brushes in TF maps. Without them (de_crossfire), the
   fallback is `Bombsite A` near an objective, else a compass sector (`North-West`). Do you also want spawn
   names (`T Spawn`/`CT Spawn` from CS spawn entities)? TF has no CT/T teams yet. *Default: no spawn
   names.*
5. **Objectives:** in P9 they are static map markers only (letters from the BSP). There is no plant or
   capture state until a game mode exists. Confirm.
6. **Style:** the default is the map's real lit textures, desaturated and tinted, with light outlines.
   The alternative is a flat-colour "radar" look. *Default: tinted textures.*
7. **de_crossfire evidence:** it is third-party content. Screenshots and dumps stay local in `.tools\p9`
   (P8 precedent). Is it acceptable to compare locally against its hand-made `overviews/crossfire.tga`?
   The feature never reads it.
8. **Dev overlap:** `run.bat` uses `-dev 2`, so console notify lines overlap the top-left disc. Keep
   it, or should `run.bat` use `-dev 1` / `con_notifytime`? *Default: leave `run.bat` alone.*
9. **Task split:** should the product-owner split P9 into P9a/P9b/P9c (§11)?
10. **`gl_renderer 0`:** the minimap is hidden there. Acceptable? *Default: yes.*

## 15. Done when

- The fork PR `tf/p9-minimap` is merged and tagged `tf-base-3`, and the `hl` PR `features/p9-minimap`
  bumps the gitlink.
- E1–E11 have passed, with logs in `evidence/` and local screenshots listed in the implementation plan.
- `tf_minimap_selftest` passes. There are no `Host_Error` lines on de_crossfire SP or on the listen server
  with a second client.
- No Valve/CS content is committed. The engine submodule is unchanged.
- The conventions followed are: PrimeXT style (tabs, `CHudBase` elements, `R_`/`GL_` renderer naming,
  `glsl/common/<name>_{vp,fp}.glsl`), the `tf_` cvar prefix, and the fork branch, tag and gitlink rules
  in `CLAUDE.md`.
