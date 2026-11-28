# P5 — Map pipeline and first PrimeXT test map (`tf_lighttest`)

- **Task:** P5 (`plans/2026-11-23_2026-11-27/p5-map-pipeline/`). Source requirement:
  `../primext-investigation.md` §7 P5, plus the human decisions of 2026-11-28 (Q6 = Git + Git LFS; no
  PrimeXT Google Drive pack; no Valve/CS content; x64 only). This design **supersedes the file list in
  §7 P5** (for example `scripts/compile-map.bat` becomes `scripts/build-maps.bat`).
- **Feature IDs:** none assigned (the sprint has no `features.md`).
- **Depends on:** P3 (`build-tools.bat` builds `pxcsg/pxbsp/pxvis/pxrad` into
  `dist\x64\tactical-force\devkit`; checked: the exes exist), P4 (gameinfo + `run.bat`), P7 (fork at
  `tf-base-2`; all source references below are to that tag). It runs **in parallel with P8**
  (`content/tactical-force/gfx/flashlight.dds`). P5 does not touch that file, but see OQ1 for LFS.
- **Status:** **ready for human review.** No item is BLOCKED. OQ1 (ordering with P8) must be settled
  before the P5 PR is merged, not before work starts.
- **Gate note:** like P1–P4 and P7, this task folder has no product-owner `description.txt`. The
  requirement is taken from the investigation §7 P5 and the human's 2026-11-28 brief. The
  product-owner may add one; this design does not depend on it.
- **Author:** architect agent, 2026-11-28. No production code, script or content was written.

## 1. Goal

Add a reproducible, scripted pipeline (procedural textures → `.map` → `pxcsg → pxbsp → pxvis →
pxrad` → BSP check → `dist`) that produces maps which visibly use PrimeXT, plus one test map,
`tf_lighttest`, that shows deluxemapped normal and specular lighting, parallax, cubemap reflections,
a sun with shadows, dynamic and projected lights with shadows, and PhysX props. The human can launch
it with `scripts\run.bat x64 +map tf_lighttest`.

## 2. Findings that shape the design (from source at `tf-base-2`)

| # | Finding | Evidence | Consequence |
|---|---|---|---|
| F1 | The compilers find the game directory by searching the map path for the **first** `maps` substring (case-insensitive). The part before it is the game dir, which must hold `gameinfo.txt`. Its parent is the root, and `basedir`/`gamedir` from gameinfo are mounted below it. | `utils/common/basefs.cpp` `FS_Init` (`Q_stristr(workdir, "maps")`), `FS_ReadGameInfo`, `FS_Rescan` | Compile in a **staging game dir** `…\tactical-force\maps\<name>.map`. No other path component may contain `maps` (e.g. a folder named `tf-maps` or `bitmaps` breaks it). The script guards against this. The staging root has no `valve` folder, so no Valve texture can be used by accident. |
| F2 | `pxcsg` and `pxrad` load textures that are **not in a WAD** from `textures/<name>.{bmp,tga,dds,png}`. pxcsg then writes a header-only miptex (no pixels) into the BSP. | `utils/pxcsg/textures.cpp` `TEX_LoadMiptex` (`wadnum = -1`), `LoadLump`; `utils/pxrad/textures.cpp:77`; `utils/common/imagelib/imagelib.cpp:91-95` | **No WAD, no `pxmakewad`.** Worldspawn has no `wad` key. The engine then logs `Unable to find <tex>.mip` (developer level, `engine/common/mod_bmodel.c` `Mod_LoadTextureData`). This is expected; the PrimeXT client replaces the texture with `textures/<name>` (F3). The log check allows these lines. |
| F3 | The world material lookup per BSP texture `<n>`: diffuse `textures/<n>`, normal `textures/<n>_norm` (alt `_local`), gloss `textures/<n>_gloss` (alt `_spec`), height `textures/<n>_hmap` (alt `_bump`), luma `textures/<n>_luma`. A `.mat` entry may override diffuse/normal/gloss paths. | `client/render/gl_world_new.cpp` `Mod_LoadWorldMaterials` (lines 129-270) | The texture naming convention (§5). |
| F4 | The **gloss map is a packed PBR map**: R = smoothness, G = metalness, B = ambient occlusion, A = specular intensity. | `game_dir/glsl/material.h` `MaterialFetchTexture` | Gloss maps are RGBA. The generator packs them. |
| F5 | Normal maps are uncompressed RGB, decoded as `2*rgb-1`, then **`N.y = -N.y`**. | `game_dir/glsl/texfetch.h` `normalmap2D` | Generator writes the DirectX ("green down") convention by default. This must be checked visually (checklist C4); the generator has a `--green-up` switch in case it is wrong. |
| F6 | Material scripts: every `scripts/*.mat` is loaded (client and server). An entry is keyed by the **bare BSP texture name** (case-insensitive). Keys: `smoothness` (0..1), `ReflectScale` (0..1), `RefractScale`, `ReliefScale` (0..1, parallax depth), `AberrationScale`, `detailmap`, `detailScale`, `diffuseMap`, `normalMap`, `glossMap`, `SwayHeight`, `material` (a type from `scripts/materials.def`: `default`, `metal`, `wood`, `glass`, `kafel`, `grass`, `dirt`, `shlak`, `electronic`). An unknown key logs `COM_LoadMaterials: unknown material token`. | `game_shared/material.cpp` `COM_LoadMaterials`, `COM_InitMaterials`; `game_dir/scripts/materials.def` | §5.3 `.mat` contract. **Cubemap reflection on a non-water surface requires `ReflectScale > 0`** (`gl_world_new.cpp:947`). Parallax requires an `_hmap` and `ReliefScale > 0` (`gl_world_new.cpp:917`). |
| F7 | `env_cubemap` (key `cubemapsize`, 16–512) is collected by **pxcsg** into `LUMP_CUBEMAPS` (8 bytes each). The client **renders the cubemaps at map load** (`GL_LoadAndRebuildCubemaps`) and on the `buildcubemaps` command. No cubemap images are compiled or shipped. | `utils/pxcsg/map.cpp:1149-1162`; `client/render/gl_cubemap.cpp` | The BSP check counts cubemap entries. Nothing extra is stored. |
| F8 | pxrad writes **deluxemaps (`LUMP_LIGHTVECS`) whenever the BSP has the XASH extra header**, which pxbsp always writes in PrimeXT mode (the default `-compat`). pxrad prints a size table with `deluxdata` and `cubemaps` rows at the end of its log. | `utils/pxrad/lightmap.cpp:3878-3883`; `utils/common/bspfile.cpp` `PrintBSPFileSizes` | Two checks: the compile log table, and an independent BSP lump reader (§6.3). No special flag is needed (do **not** pass `-worldspace`). |
| F9 | **No `env_projector` class exists.** A projected light is an **`env_dynlight` with `scale` > 0** (cone angle). `rendermode` 0–7 picks `gfx/spotlight<N>` (0 = built-in default projector texture). `renderamt` = radius in units (server divides by 8 to fit the 8-bit delta, client multiplies by 8, so max 2040). Spawnflags: 1 start off, 2 no shadow, 4 no bump, 8 lens flare. It can be toggled by `Use`. `EF_PROJECTED_LIGHT` is only a constant. | `server/lights.cpp` `CDynamicLight` (lines 568-740); `client/entities/cl_env_dynlight.cpp`; `client/render/gl_scene.cpp` `R_HandleLightEntity` | Entity keys in §7.3. `gfx/spotlight1..6.dds` come from `game_dir/gfx` (already copied by `build-game.bat`, covered by Q3). |
| F10 | **Sun:** `light_environment` gives baked sun light and shadows (pxrad) and sets `sv_skyvec_*`/`sv_skycolor_*`. The **dynamic sun with cascaded shadow maps** is only created when the map has a sky texture **and** `r_sun_allowed` is 1 (time-of-day from `r_sun_daytime`) or 2 (direction from the map's `light_environment`). The default is `r_sun_allowed 0`. `gl_sun_shadows 1` is the default. | `server/lights.cpp` `CEnvLight`; `client/render/gl_backend.cpp:297-345`; `gl_cvars.cpp:174-176`; `gl_shadows.cpp:666` | The test map gets baked sun shadows by default. Dynamic sun shadows need `+r_sun_allowed 2` on the command line (the smoke run passes it). Changing the shipped default is OQ3. |
| F11 | `func_physbox` = brush PhysX body (`MOVETYPE_PHYSIC`), needs an `ORIGIN` brush. Spawnflags 128 breakable, 256 crowbar, 512 holdable. `material` selects gibs and sounds, which are loaded at run time from the user's `valve` folder. | `server/entities/env_physbox.cpp`; `game_dir/primext.fgd:2147-2196`; `devkit/example_maps/func_physbox.map` | No model is needed. `env_physbox` and `env_static` need a `.mdl`, so they are deferred (OQ6). |
| F12 | Map format: **Valve 220** (`"mapversion" "220"`, `[ ux uy uz off ] [ vx vy vz off ] rot sx sy`) is parsed by pxcsg. A plane `( p0 ) ( p1 ) ( p2 )` has the outward normal `(p0 − p1) × (p2 − p1)`. Verified against `devkit/example_maps/parallax_test.map`. | `utils/pxcsg/map.cpp:425-470` | Brush writer contract in §7.1. |
| F13 | Tool behaviour: each tool exits 1 on `COM_FatalError` and 0 on success. pxcsg creates `<map>.log` and the others append to it. A leak prints `=== LEAK in hull N ===` and writes `<map>.lin`/`.pts`, **but the compile continues**. `pxmakewad`/`pxstudiomdl` wait for a key press (not used here). | `utils/common/cmdlib.cpp`; `pxcsg/qcsg.cpp:777`; `pxbsp/outside.cpp:398`, `portals.cpp:377` | The script treats a leak as a failure (exit 8). |
| F14 | There is **no run-time log line** that says "deluxemap loaded" or "cubemaps built". The client logs `%d world lights` (`gl_world_new.cpp:565`, from pxrad's `LUMP_WORLDLIGHTS`), `GL_RenderCubemap: failed to allocate cubemap` and `Mod_LoadCubemaps: funny lump size` on failure. `r_lightmap 2` shows the deluxe light vectors (`LIGHTVEC_DEBUG`), and `r_show_cubemaps 1` draws the probes. | `client/render/gl_world_new.cpp`, `gl_cubemap.cpp`, `gl_cvars.cpp` | Deluxe and cubemap presence is proven by the **offline BSP check** plus two **screenshots** (C2, C6), and the engine log check looks for failure lines. Adding a log line to the fork is optional (OQ7). |
| F15 | Engine log: `run.bat` passes `-log`, so the log is `dist\x64\engine.log`. It is overwritten on each start. | `dist\x64\engine.log` on this machine | The log check reads that file. |

## 3. Database changes

None (no database in this project).

## 4. API changes

None (no HTTP API). The "contracts" of this task are script command lines, file layouts and map
entity keys (§6–§7).

## 5. Asset storage, layout and conventions (Q6 = Git + Git LFS)

### 5.1 Directory layout

```
.gitattributes                         NEW  LFS rules, scoped to content/ (5.2)
.gitignore                             NEW  /dist/, /.tools/, compiler by-products under content/ (5.2)
content/
  tactical-force/                      RUNTIME game-dir content. build-game.bat xcopies it verbatim into dist.
    gameinfo.txt, licenses/            existing
    gfx/flashlight.dds                 P8 (not touched by P5)
    scripts/tf_dev.mat                 NEW  text. Material script for the tf_dev texture set (5.3)
    textures/                          future: AUTHORED runtime textures (LFS). Empty in P5.
    models/ sound/ sprites/ gfx/env/   future: authored runtime binaries (LFS)
  tactical-force-src/                  AUTHORING sources. Never copied to dist.
    maps/tf_lighttest.map              NEW  text, generated by gen_lighttest_map.py and committed (7.4)
    texgen/tf_dev.json                 NEW  text. Recipes for the procedural textures (5.4)
scripts/
  build-maps.bat                       NEW  pipeline driver (6)
  smoke-map.bat                        NEW  timed smoke run + engine log check (8.2)
  maps/mapgen.py                       NEW  Valve-220 brush/entity writer library (7.1)
  maps/gen_lighttest_map.py            NEW  writes tf_lighttest.map (7.2-7.4)
  maps/gen_textures.py                 NEW  procedural diffuse/_norm/_gloss/_hmap + sky + special textures (5.4)
  maps/bspcheck.py                     NEW  offline BSP lump check (6.3)
  maps/logcheck.py                     NEW  compile-log and engine-log checks (6.3, 8.2)
  maps/tests/test_*.py                 NEW  stdlib unittest (8.1, see OQ4)
docs/map-pipeline.md                   NEW  how to author, compile, test a map; editor setup (FGD path)
README.md                              CHANGED  git-lfs prerequisite, build-maps step, PYTHON row also used by build-maps
```

Output (all git-ignored):

```
.tools\build\bsp-x64\tactical-force\            staging game dir (F1). Holds gameinfo.txt, textures\, gfx\env\, maps\
.tools\build\bsp-x64\tactical-force\maps\<map>.{map,bsp,log,prt,...}
dist\x64\tactical-force\maps\<map>.bsp          compiled map, ready to run
dist\x64\tactical-force\textures\*.tga          generated textures (and authored ones copied by build-game.bat)
dist\x64\tactical-force\gfx\env\tf_sky*.tga     generated sky
```

Rules:
- **Sources vs runtime:** anything the engine reads at run time lives under
  `content/tactical-force/` (same relative path as in the game dir). Anything only the tools read
  (`.map`, recipes, later `.qc`/`.smd`, `.psd`/`.blend` masters) lives under
  `content/tactical-force-src/`.
- **Generated is not committed:** procedural textures and compiled BSPs are build output. Only their
  inputs (recipes, generator scripts, `.map`) are committed. This keeps the test map's LFS cost at
  **zero**.
- **Compiled `.bsp`: build, do not commit (recommended, decision for the human in OQ2).** Reasons:
  pxrad output is not bit-for-bit reproducible (threads), every recompile would add a new LFS object
  against the 1 GB quota, and the pipeline is fast and scripted. Releases should ship BSPs as GitHub
  Release assets (built from a tag), not as LFS objects. The `.bsp` LFS rule stays as a safety net.

### 5.2 `.gitattributes` and `.gitignore`

`.gitattributes` (new). LFS patterns are **scoped to `content/`**, because `plans/**/evidence/*.png`
and `*.log` are already committed as normal blobs. A global `*.png` rule would make them appear
modified.

```
# Text sources: normal git
*.map  text
*.mat  text
*.fgd  text
*.qc   text
*.smd  text
*.rad  text
*.json text

# Binary assets under content/: Git LFS (GitHub free quota: 1 GB storage, bandwidth also metered)
content/**/*.bsp  filter=lfs diff=lfs merge=lfs -text
content/**/*.dds  filter=lfs diff=lfs merge=lfs -text
content/**/*.tga  filter=lfs diff=lfs merge=lfs -text
content/**/*.png  filter=lfs diff=lfs merge=lfs -text
content/**/*.bmp  filter=lfs diff=lfs merge=lfs -text
content/**/*.jpg  filter=lfs diff=lfs merge=lfs -text
content/**/*.mdl  filter=lfs diff=lfs merge=lfs -text
content/**/*.spr  filter=lfs diff=lfs merge=lfs -text
content/**/*.wad  filter=lfs diff=lfs merge=lfs -text
content/**/*.wav  filter=lfs diff=lfs merge=lfs -text
content/**/*.ogg  filter=lfs diff=lfs merge=lfs -text
content/**/*.avi  filter=lfs diff=lfs merge=lfs -text
content/**/*.psd  filter=lfs diff=lfs merge=lfs -text
content/**/*.blend filter=lfs diff=lfs merge=lfs -text
```

Do not add `eol=` attributes (this would renormalise the existing `.bat` files; not in scope).

`.gitignore` (new; today these live only in the local `.git/info/exclude`):

```
/dist/
/.tools/
# by-products if a map is compiled in place by an editor (J.A.C.K./TrenchBroom compile profiles)
/content/tactical-force-src/maps/*.bsp
/content/tactical-force-src/maps/*.log
/content/tactical-force-src/maps/*.prt
/content/tactical-force-src/maps/*.lin
/content/tactical-force-src/maps/*.pts
/content/tactical-force-src/maps/*.p[0-9]
/content/tactical-force-src/maps/*.b[0-9]
/content/tactical-force-src/maps/*.hsz
/content/tactical-force-src/maps/*.wic
/content/tactical-force-src/maps/*.err
```

(The developer confirms the exact pxcsg intermediate extensions after the first compile and adjusts
the list.)

LFS quota guidance for `docs/map-pipeline.md`: 1 GB storage on the free plan. Each version of a
binary counts. A 512² RGBA TGA is 1 MB, so prefer DDS (BC1/BC3/BC5) or PNG for authored runtime
textures, keep masters (`.psd`, `.blend`) out of git unless the human approves, and check usage on
the repository's GitHub billing page before large imports. `git lfs install` is a one-time
prerequisite (git-lfs 3.8.1 is installed on this machine).

### 5.3 Material and texture conventions

**Texture names** (the BSP miptex name, max **15 characters**, lower case, `[a-z0-9_]`):
`tf_<set>_<what>`. For P5 the set is `dev`, for example `tf_dev_concrete`. Special compiler names
are used as is: `sky`, `origin`, `null`, `clip`, `hint`, `skip`.

**Files per texture `<n>`** (looked up by the renderer, F3), in `textures/` of the game dir:

| File | Content | Format | Required |
|---|---|---|---|
| `<n>.tga` | albedo/diffuse (sRGB) | 24-bit RGB, or 32-bit if alpha | yes (also used by pxcsg for the size, and by pxrad for bounce colour) |
| `<n>_norm.tga` | tangent-space normal, DirectX green-down convention (F5) | 24-bit RGB | for normal mapping |
| `<n>_gloss.tga` | packed: R smoothness, G metalness, B AO, A specular intensity (F4) | 32-bit RGBA | for specular |
| `<n>_hmap.tga` | height, white = high | 24-bit grey (R=G=B) | for parallax (with `ReliefScale`) |
| `<n>_luma.tga` | emissive | 24-bit RGB | optional (not used in P5) |

Sizes are powers of two. P5 uses 512×512 at map texture scale 0.5 (one tile = 256 units, one
lightmap luxel = 8 units).

Sky: `gfx/env/<skyname>{rt,bk,lf,ft,up,dn}.tga`, 256×256, 24-bit. P5 skyname: `tf_sky`.

**Material script** `content/tactical-force/scripts/<set>.mat`, one entry per texture that needs
non-default constants. Contract for P5 (`tf_dev.mat`):

| Texture | Pattern | `material` | `smoothness` | `ReflectScale` | `ReliefScale` | Gloss G (metal) | Purpose |
|---|---|---|---|---|---|---|---|
| `tf_dev_concrete` | noise + cracks | `default` | 0.25 | 0 | 0 | 0 | courtyard floor, pillars, ceilings; normal map |
| `tf_dev_bricks` | brick bond | `default` | 0.2 | 0 | 0.6 | 0 | courtyard walls; normal + **parallax** |
| `tf_dev_plate` | riveted panels | `metal` | 0.6 | 0.25 | 0 | 0.8 | hall walls; normal + **specular** + slight reflection |
| `tf_dev_tiles` | square tiles + grout | `kafel` | 0.7 | 0.4 | 0.2 | 0 | hall floor; specular + reflection |
| `tf_dev_chrome` | flat, faint brush marks | `metal` | 0.95 | 1.0 | 0 | 1.0 | mirror strip: **cubemap reflection** |
| `tf_dev_crate` | planks + frame | `wood` | 0.3 | 0 | 0 | 0 | physics crates |

Entry format (exact syntax parsed by `COM_LoadMaterials`):

```
"tf_dev_plate"
{
	"material"     "metal"
	"smoothness"   "0.6"
	"ReflectScale" "0.25"
}
```

`smoothness` in the `.mat` file and R in `_gloss` should agree (the generator reads the same recipe
values). The `.mat` file is runtime content, so it is committed under `content/tactical-force/scripts/`
and reaches `dist` through `build-game.bat`'s xcopy. No change to `build-game.bat` is needed.

### 5.4 Procedural textures (`scripts/maps/gen_textures.py`)

Pure Python 3 standard library (`struct`, `zlib.crc32`, `math`, `json`, `random`). **No Pillow or
numpy.** Python 3 is already a prerequisite (engine build). Deterministic: each texture's RNG seed
is `zlib.crc32(name)`, so the output is identical on each run.

Recipe file `content/tactical-force-src/texgen/tf_dev.json`, schema:

```json
{
  "size": 512,
  "textures": [
    {
      "name": "tf_dev_bricks",                // <= 15 chars, [a-z0-9_]
      "pattern": "bricks",                     // flat | noise | bricks | tiles | plates | planks
      "pattern_args": { "rows": 8, "cols": 4, "mortar": 6 },
      "base": [150, 70, 55], "variation": 0.12, "secondary": [190, 185, 175],
      "height_strength": 3.0,                  // normal map strength (Sobel scale)
      "gloss": { "smoothness": 0.2, "metalness": 0.0, "ao_from_height": true, "specular": 0.4 },
      "maps": ["diffuse", "norm", "gloss", "hmap"]
    }
  ],
  "specials": ["sky", "origin", "null", "clip"],   // 16x16 flat placeholders so pxcsg finds a size
  "skies": [ { "name": "tf_sky", "size": 256, "zenith": [60, 110, 190], "horizon": [190, 205, 220], "ground": [70, 65, 60] } ]
}
```

Algorithm contract: the pattern gives a tileable height field h∈[0,1] (all patterns wrap at the
edges), and the diffuse is `base`/`secondary` modulated by h and value noise. The normal comes from
central differences with wrap-around: `n = normalize(-dh/dx·s, -dh/dy·s, 1)`, Y negated unless
`--green-up`, encoded as `(n+1)/2·255`. Gloss is `(smoothness, metalness, AO = mix(1, h, 0.5) if
ao_from_height else 1, specular)·255`. The height map is h·255. Output is uncompressed TGA with the
top-left origin bit set.

## 6. Pipeline: `scripts\build-maps.bat`

### 6.1 Command-line contract

```
scripts\build-maps.bat [-fast] [map ...]
  map     base name(s) under content\tactical-force-src\maps\ (no extension). Default: every *.map there.
  -fast   iteration quality: pxvis -fast, pxrad without -extra. Default: final quality.
Env (optional):
  PYTHON  Python 3 interpreter. Default %LOCALAPPDATA%\Programs\Python\Python314\python.exe (same as build-engine.bat).
Exit codes (1-5 as in the other scripts, 6-9 new):
  1 usage / unsafe path (a 'maps' substring before the staging maps dir, F1) / unknown map name
  4 copy to dist failed
  5 missing tools (dist\x64\tactical-force\devkit\px*.exe -> "run scripts\build-tools.bat") or missing Python
  6 texture generation failed
  7 a compiler stage returned non-zero
  8 leak (pxbsp wrote <map>.lin, or "LEAK in hull" in the log)
  9 validation failed (bspcheck or compile-log check)
Prints "MAPS x64 OK (<n> maps)" on success.
```

No vcvars needed (the tools are static exes). x64 only. It does not need `build-game.bat` to have
run, but `run.bat` does.

### 6.2 Steps

| # | Step | Command (paths abbreviated: `DEV=dist\x64\tactical-force\devkit`, `STG=.tools\build\bsp-x64\tactical-force`, `M=%STG%\maps\<map>`) | Fail → exit |
|---|---|---|---|
| 0 | Checks | tools exist; Python runs; `%ROOT%\.tools\build\bsp-x64` contains no `maps` (case-insensitive); each requested `.map` exists | 5 / 1 |
| 1 | Stage | create `%STG%\maps`; copy `content\tactical-force\gameinfo.txt` → `%STG%`; mirror `content\tactical-force\{textures,gfx\env,models}` → `%STG%` if present (authored assets win over generated ones with the same name: copy them **after** step 2); delete stale `%M%.*` | 4 |
| 2 | Textures | `"%PYTHON%" scripts\maps\gen_textures.py --recipes content\tactical-force-src\texgen --out %STG%` (all `*.json`; skips a texture whose outputs are newer than its recipe file and the script) | 6 |
| 3 | Copy source | `content\tactical-force-src\maps\<map>.map` → `%M%.map` | 4 |
| 4 | CSG | `%DEV%\pxcsg.exe -dev 2 %M%` | 7 |
| 5 | BSP | `%DEV%\pxbsp.exe -dev 2 %M%`; then leak check: `%M%.lin` exists or `logcheck.py compile %M%.log` finds `LEAK in hull` | 7 / 8 |
| 6 | VIS | final: `%DEV%\pxvis.exe -dev 2 %M%`; `-fast`: add `-fast` | 7 |
| 7 | RAD | final: `%DEV%\pxrad.exe -dev 2 -extra %M%`; `-fast`: `%DEV%\pxrad.exe -dev 2 %M%`. Defaults kept on purpose: tangent-space deluxe (no `-worldspace`), 8 bounces, chop 128, gamma 2.2, `-compat` PrimeXT. | 7 |
| 8 | Validate | `"%PYTHON%" scripts\maps\bspcheck.py %M%.bsp --require-deluxe --min-cubemaps 1 --require-worldlights` and `"%PYTHON%" scripts\maps\logcheck.py compile %M%.log` | 9 |
| 9 | Publish | copy `%M%.bsp` → `dist\x64\tactical-force\maps\`; mirror `%STG%\textures` → `dist\x64\tactical-force\textures`, `%STG%\gfx\env` → `dist\x64\tactical-force\gfx\env`; print the log path `%M%.log` | 4 |

House rule enforced by step 8: **every Tactical Force map must have deluxe data, world lights and at
least one `env_cubemap`.** A map without them is the "looks like GoldSrc" failure this task fixes.

**Plugging into the build:** `build-maps.bat` stays a separate, explicit step (like
`build-tools.bat`). It is not called from `build-game.bat`, because it needs the tools and Python and
adds compile time. `build-game.bat` is **unchanged**: its xcopy of `content\tactical-force` never
deletes `dist\x64\tactical-force\maps` or `textures`, so maps survive a game rebuild. README build
order: `build-engine` → `build-game` → `build-tools` → `build-maps` → `run`.

### 6.3 Checker contracts (Python, stdlib only)

`scripts/maps/bspcheck.py`

```python
class BspFormatError(Exception): ...            # bad magic/size, truncated lump, lump size not a multiple of the record size

@dataclass(frozen=True)
class BspInfo:
    version: int                                 # must be 30 (HLBSP_VERSION)
    extra_version: int | None                    # 4 when the 'XASH' extra header follows dheader_t, else None
    light_bytes: int                             # LUMP_LIGHTING filelen
    deluxe_bytes: int                            # extra LUMP_LIGHTVECS (index 0) filelen
    num_cubemaps: int                            # extra LUMP_CUBEMAPS (index 2) filelen / 8
    num_worldlights: int                         # extra LUMP_WORLDLIGHTS (index 5) filelen / sizeof(dworldlight_t) (developer reads the size from common/bspfile.h)
    textures: list[str]                          # miptex names from LUMP_TEXTURES
    entities: list[dict[str, str]]               # parsed LUMP_ENTITIES

def read_bsp(path: str) -> BspInfo               # layout: dheader_t = int32 version + 15 x (int32 ofs, int32 len) = 124 bytes,
                                                 # then dextrahdr_t = int32 id ('XASH' LE = 0x48534158), int32 version, 12 x lump
def check(info: BspInfo, *, require_deluxe: bool, min_cubemaps: int, require_worldlights: bool,
          expect_entities: dict[str, int]) -> list[str]   # returns failure messages, empty = pass
def main(argv: list[str]) -> int                 # 0 pass, 9 any failure, 2 BspFormatError/IO; prints a one-line summary:
                                                 # "tf_lighttest.bsp: v30 extra4 light=…B deluxe=…B cubemaps=3 worldlights=… textures=…"
# CLI: bspcheck.py <bsp> [--require-deluxe] [--min-cubemaps N] [--require-worldlights] [--expect-entity CLASS=N ...]
```

Rule: `require_deluxe` passes only if `extra_version == 4`, `deluxe_bytes > 0` and `deluxe_bytes ==
light_bytes` (pxrad sizes them the same, F8).

`scripts/maps/logcheck.py`

```python
@dataclass(frozen=True)
class LogFinding: severity: str  # "error" | "warning"
                  line_no: int; text: str; rule: str

COMPILE_ERRORS = [r"Fatal Error", r"LEAK in hull", r'Texture ".*" failed to load', r"MAX_MAP_\w+ limit"]
ENGINE_ERRORS  = [r"Host_Error", r"Custom renderer disabled", r"Mod_LoadCubemaps: funny lump size",
                  r"GL_RenderCubemap: failed to allocate", r"COM_LoadMaterials: (found|unknown material token|EOF)",
                  r"couldn't load grassinfo"]     # last one only if the map uses grass (not in P5): kept as a warning
ENGINE_ALLOW   = [r"Unable to find tf_\w+\.mip", r"Unable to find (sky|origin|null|clip)\.mip",   # F2: expected
                  r"SDL: \[Error\] Unknown sensor type"]                                       # seen in P1 logs, harmless
ENGINE_REQUIRE = [r'Dll loaded for game "Tactical Force', r"\d+ world lights"]                 # F14, needs -dev 2

def scan(text: str, errors: list[str], allow: list[str]) -> list[LogFinding]
def check_compile(path: str) -> list[LogFinding]
def check_engine(path: str, map_name: str) -> list[LogFinding]   # also requires the map name to appear in a map-load line
def main(argv: list[str]) -> int   # "compile <log>" | "engine <log> --map <name>"; 0 pass, 9 errors, 2 IO
```

The developer confirms the exact engine "map loaded" line and the `world lights` line from the first
smoke log (P1 logs used `de_crossfire` and did not record them) and pins the regexes.

## 7. Authoring the test map without a GUI editor

### 7.1 `scripts/maps/mapgen.py` (library)

```python
class MapGenError(Exception): ...                  # invalid texture name (>15 chars or bad chars), degenerate box (min >= max on an axis),
                                                   # worldspawn not first, brush entity without brushes, ORIGIN missing on func_physbox

Vec3 = tuple[int, int, int]
FACES = ("-x", "+x", "-y", "+y", "-z", "+z")

@dataclass(frozen=True)
class Face:
    p0: Vec3; p1: Vec3; p2: Vec3                    # outward normal = (p0 - p1) x (p2 - p1)  (F12)
    texture: str
    u: tuple[float, float, float, float]            # Valve 220 [ ux uy uz offset ]
    v: tuple[float, float, float, float]
    rotation: float = 0.0
    scale: tuple[float, float] = (0.5, 0.5)

def box(mins: Vec3, maxs: Vec3, texture: str | Mapping[str, str], scale: float = 0.5) -> list[Face]
    # texture: one name, or a map from FACES to names (missing keys -> "null")
    # planes, with (x1,y1,z1)=mins, (x2,y2,z2)=maxs, exactly as in example_maps/parallax_test.map:
    #   -x: (x1 y1 z2) (x1 y1 z1) (x1 y2 z2)   u [0 1 0 0]  v [0 0 -1 0]
    #   +x: (x2 y2 z2) (x2 y2 z1) (x2 y1 z2)   u [0 1 0 0]  v [0 0 -1 0]
    #   -y: (x2 y1 z2) (x2 y1 z1) (x1 y1 z2)   u [1 0 0 0]  v [0 0 -1 0]
    #   +y: (x1 y2 z2) (x1 y2 z1) (x2 y2 z2)   u [1 0 0 0]  v [0 0 -1 0]
    #   -z: (x1 y2 z1) (x1 y1 z1) (x2 y2 z1)   u [1 0 0 0]  v [0 -1 0 0]
    #   +z: (x2 y1 z2) (x1 y1 z2) (x2 y2 z2)   u [1 0 0 0]  v [0 -1 0 0]
    # world-aligned texture axes: tiles line up across brushes.

def hollow_room(mins: Vec3, maxs: Vec3, thickness: int, textures: Mapping[str, str]) -> list[list[Face]]
    # six wall/floor/ceiling brushes that overlap at the corners (sealed, no leak); textures keys: floor, ceiling, walls

@dataclass
class Entity:
    classname: str
    keys: dict[str, str] = field(default_factory=dict)   # written in insertion order, values str()
    brushes: list[list[Face]] = field(default_factory=list)

def validate(entities: Sequence[Entity]) -> None   # raises MapGenError
def write_map(entities: Sequence[Entity], fp: TextIO) -> None
    # line 1: "// Generated by scripts/maps/gen_lighttest_map.py - edit the generator, not this file"
    #         (if pxcsg rejects '//' comments, the developer drops the line and records it in docs/map-pipeline.md)
    # numbers: integers for points, '%g' for floats; LF line ends; deterministic output (same input -> same bytes)
```

### 7.2 `scripts/maps/gen_lighttest_map.py`

```
python scripts\maps\gen_lighttest_map.py [--out content\tactical-force-src\maps\tf_lighttest.map] [--check]
  --check  regenerate into memory and exit 1 if it differs from the committed file (drift guard)
Exit: 0 ok, 1 differs (--check), 2 MapGenError
```

The generated `.map` is committed and stays a valid input for TrenchBroom/J.A.C.K. with
`game/primext/game_dir/primext.fgd`. If someone later edits the map by hand in an editor, the
generator is retired for that map (documented in `docs/map-pipeline.md`).

### 7.3 `tf_lighttest` layout (units; z = 0 is the floor top)

Two areas, 2048 × 1024 inside, joined by a doorway. The player spawns in the doorway looking into
the courtyard, so the first screenshot shows sun, sky, parallax bricks and pillar shadows.

```
 y +512 ┌──────────── courtyard (sky) ────────────┬───────────── hall (roofed) ──────────────┐
        │  P1(-768,256)        P3(-384,256)        │   L1(512,256,320)      chrome strip      │
        │                                          │   ┌──────────────┐  x 640..896          │
        │        crates C1..C3 (-640..-512, 0)    door  spot S1 → wall   │  y -64..64      │
        │                                          │   C4..C6 stack (768,-256)  btn on +y wall │
        │  P2(-768,-256)       P4(-384,-256)       │   L2(512,-256,320)  omni D1 (768,0,200) │
 y -512 └──────────────────────────────────────────┴──────────────────────────────────────────┘
       x -1024                                    x 0                                      x +1024
```

**worldspawn** keys: `"classname" "worldspawn"`, `"mapversion" "220"`, `"skyname" "tf_sky"`,
`"message" "Tactical Force light test"`, `"sounds" "0"`, `"MaxRange" "8192"`. **No `wad` key** (F2).

**World brushes** (`box(mins, maxs, tex)`; walls 32 thick, sealed by overlap):

| Brush | mins → maxs | Texture |
|---|---|---|
| courtyard floor | (-1056,-544,-32) → (0,544,0) | `tf_dev_concrete` |
| hall floor | (0,-544,-32) → (1056,544,0) | `tf_dev_tiles` |
| chrome strip (raised 2) | (640,-64,0) → (896,64,2) | `tf_dev_chrome` |
| courtyard walls W / N / S | (-1056,-544,0)→(-1024,544,384); (-1024,512,0)→(0,544,384); (-1024,-544,0)→(0,-512,384) | `tf_dev_bricks` |
| hall walls E / N / S | (1024,-544,0)→(1056,544,384); (0,512,0)→(1024,544,384); (0,-544,0)→(1024,-512,384) | `tf_dev_plate` |
| divider (doorway y −96..96, z 0..160) | (-16,-512,0)→(16,-96,384); (-16,96,0)→(16,512,384); (-16,-96,160)→(16,96,384) | `-x` faces `tf_dev_bricks`, `+x` faces `tf_dev_plate`, others `tf_dev_concrete` |
| courtyard sky lid | (-1056,-544,384) → (0,544,416) | `sky` (all faces) |
| hall ceiling | (0,-544,384) → (1056,544,416) | `tf_dev_concrete` |
| pillars P1–P4, 64 × 64 × 256 centred on the plan points | e.g. P1 (-800,224,0)→(-736,288,256) | `tf_dev_concrete` |

**Point entities:**

| Entity | Keys (all values are strings) | Shows |
|---|---|---|
| `info_player_start` | `origin "-64 0 36"`, `angles "0 180 0"` | SP spawn facing the courtyard |
| `info_player_deathmatch` ×2 | `origin "896 384 36"`, `angles "0 225 0"`; `origin "896 -384 36"`, `angles "0 135 0"` | listen-server second client |
| `light_environment` | `origin "-512 0 128"`, `angles "-50 30 0"`, `pitch "-50"`, `_light "255 240 210 400"`, `_diffuse_light "120 140 180 60"` | baked sun + sky light with pillar shadows; `sv_skyvec` for the dynamic sun (F10) |
| `light` L1, L2 | `origin "512 256 320"` / `"512 -256 320"`, `_light "255 225 190 220"` | baked hall light on the normal/specular plates (deluxemaps) |
| `env_dynlight` D1 (omni) | `targetname "dyn_omni"`, `origin "768 0 200"`, `rendercolor "255 140 70"`, `renderamt "512"`, `brightness "2.0"`, `scale "0"`, `spawnflags "0"` | dynamic omni light with shadows of the crate stack; toggled by the button |
| `env_dynlight` S1 (projected) | `targetname "dyn_spot"`, `origin "384 -448 300"`, `angles "35 45 0"`, `rendercolor "255 255 255"`, `renderamt "1024"`, `brightness "3.0"`, `scale "50"`, `rendermode "1"`, `spawnflags "0"` | projected texture (`gfx/spotlight1`) on the hall floor/east wall, shadows of crates C4–C6 |
| `env_cubemap` ×3 | `origin "-512 0 96"`, `"512 0 96"`, `"768 0 48"`; `cubemapsize "256"` | reflections (courtyard, hall, chrome strip) |
| `weapon_crowbar`, `weapon_9mmhandgun`, `ammo_9mmclip` | `origin "-96 64 16"`, `"-96 -64 16"`, `"-96 -96 16"` | to push or shoot the crates. Models and sounds load at run time from the user's `valve` folder; nothing is shipped. |

**Brush entities:**

| Entity | Brushes | Keys |
|---|---|---|
| `func_physbox` C1–C3 (courtyard) and C4–C6 (hall, stacked at (768,-256)) | crate `box(c-16, c+16, "tf_dev_crate")` (32³) **plus** an `ORIGIN` brush `box(c-4, c+4, "origin")` at the crate centre `c` | `spawnflags "512"` (holdable, unbreakable), `material "1"` (wood), `density "500"`, `health "25"`, `angles "0 0 0"`. Crate centres: C1 (-640,-64,16), C2 (-576,48,16), C3 (-512,-16,16); C4 (768,-256,16), C5 (768,-256,48), C6 (772,-252,80) |
| `func_button` B1 | `box((760,500,96),(792,512,128), "tf_dev_plate")` on the hall north wall | `target "dyn_omni"`, `wait "1"`, `sounds "0"`, `spawnflags "1"` (don't move), `angles "0 0 0"` |

Everything above is deliberately out of reach of the outer void: brush entities are inside the sealed
hull, and the doorway joins two sealed areas.

Angle signs: for `light_environment`, a negative pitch points down (HL/ZHLT convention). The sign
convention of `env_dynlight` `angles` for the spot direction is not verified. If S1 points at the
ceiling in the first smoke run, the developer flips the pitch sign in the generator and notes it in
`docs/map-pipeline.md`.

### 7.4 Not in P5

`env_static`/`env_physbox` (need our own `.mdl`, OQ6), `env_sky` 3D skybox, grass
(`gfx/grass/grassinfo.txt` plus our own grass sprites), `func_water`, mirrors/portals, `light_spot`
baked spots, `_luma` emissive surfaces. Each can be a follow-up map feature.

## 8. Tests

There is no automated harness in the repo. P5's tests are: (1) stdlib unit tests for the new Python
helpers (proposed, OQ4), (2) a clean compile through `build-maps.bat`, (3) a logged smoke run in SP
and on a listen server with a second client, and (4) a human screenshot checklist.

### 8.1 Unit tests (`python -m unittest discover -s scripts\maps\tests`)

| File | Covers |
|---|---|
| `scripts/maps/tests/test_mapgen.py` | `box()` gives six faces whose normals `(p0-p1)×(p2-p1)` point outward on every axis (`-x … +z`); per-face texture mapping and the `"null"` default; `validate()` raises `MapGenError` for a 16-char texture, an upper-case or invalid character, a degenerate box, worldspawn not first, a brush entity without brushes, and a `func_physbox` without an `origin` brush; `write_map()` is byte-identical across two runs and emits `mapversion 220` and `[ u ] [ v ] rot sx sy`; `hollow_room()` brushes overlap at all 12 edges (no gap). |
| `scripts/maps/tests/test_gen_lighttest_map.py` | the generated map has exactly 1 `info_player_start`, 2 `info_player_deathmatch`, 1 `light_environment`, 2 `env_dynlight` (one with `scale` > 0 and `rendermode` 1), 3 `env_cubemap`, 6 `func_physbox`, 1 `func_button` targeting `dyn_omni`, no `wad` key; every texture used is in `tf_dev.json` or the specials list; `--check` returns 0 on the committed file and 1 on a modified copy (temp dir). |
| `scripts/maps/tests/test_gen_textures.py` | small (16×16) recipe in a temp dir: each pattern tiles (left/right and top/bottom edge texels continue the pattern); a flat height gives normal `(128,128,255)`; a +x slope gives R < 128, and the G sign flips with `--green-up`; gloss channels equal the recipe values (AO=255 when `ao_from_height` is false); TGA header fields (type 2, 24/32 bpp, top-left bit); same output bytes on two runs; `RecipeError` for a missing `name`, a name over 15 chars, an unknown pattern, a size that is not a power of two; a skip when the outputs are newer. |
| `scripts/maps/tests/test_bspcheck.py` | synthetic BSPs built in the test (header + lumps): v30 with no extra header → `extra_version None` and `require_deluxe` fails; XASH v4 with deluxe = light size → pass; deluxe 0 → fail; deluxe ≠ light → fail; cubemap lump of 24 bytes → 3, and of 20 bytes → `BspFormatError`; truncated file → `BspFormatError`; version 29 → failure message; `main()` exit codes 0/9/2. |
| `scripts/maps/tests/test_logcheck.py` | each `COMPILE_ERRORS`/`ENGINE_ERRORS` pattern is detected with the right line number; `ENGINE_ALLOW` lines are not reported; a missing `ENGINE_REQUIRE` line is an error; `main()` exit codes 0/9/2. |

Target: at least 80% branch coverage of the five modules (measure with `coverage` if it is available
locally. It is not a required dependency).

### 8.2 Compile and smoke tests (developer, recorded in `p5-map-pipeline/evidence/`)

| # | Test | Pass criteria |
|---|---|---|
| T1 | `scripts\build-tools.bat` (if the devkit is older than `tf-base-2`), then `scripts\build-maps.bat tf_lighttest` from a clean `.tools\build\bsp-x64` | exit 0, `MAPS x64 OK`; `bspcheck` summary shows `extra4`, `deluxe == light > 0`, `cubemaps=3`, `worldlights ≥ 3`; the pxrad table in `tf_lighttest.log` shows non-zero `deluxdata` and `cubemaps 3`; no `Texture "…" failed to load`. Save the log as `evidence/compile-final.log`. |
| T2 | `build-maps.bat -fast tf_lighttest` and a second run with no changes | both exit 0; the second run skips texture generation |
| T3 | Negative tests (in a temp copy, not committed): remove the sky lid brush (leak) → exit 8; remove all `env_cubemap` → exit 9; point `PYTHON` to a missing exe → exit 5; `build-maps.bat nosuchmap` → exit 1 | exit codes as listed |
| T4 | `python scripts\maps\gen_lighttest_map.py --check` | exit 0 (committed map matches the generator) |
| T5 | SP smoke: `scripts\smoke-map.bat tf_lighttest 60` (see contract below) | the game stays up for 60 s; `logcheck engine` passes: no `Host_Error`, no `Custom renderer disabled`, `Dll loaded for game "Tactical Force`, the map load line, `N world lights`; only allowed `Unable to find tf_*.mip` lines. Save `evidence/sp-engine.log`. |
| T6 | Listen server: `scripts\run.bat x64 +maxplayers 4 +r_sun_allowed 2 +map tf_lighttest`; second instance from a copy of `dist\x64` with `-port 27016 +connect 127.0.0.1` (README procedure) | both logs pass `logcheck engine`; the second client sees the dynamic omni light turn on and off when the host presses the button, sees the projected spot, and both see the same crate positions after the host pushes them (P1 MP checks, now on our own map). Save `evidence/mp-host-engine.log`, `mp-client2-engine.log`. |
| T7 | Rebuild the game (`build-game.bat`) and run again | `dist\x64\tactical-force\maps\tf_lighttest.bsp` and `textures\` still present; the map still loads |

`scripts\smoke-map.bat` contract:

```
scripts\smoke-map.bat <map> [seconds=60]
  Starts dist\x64\xash3d.exe with the same arguments as run.bat (-rodir %HL_ROOT% -game tactical-force -dev 2 -log -console -windowed)
  plus +r_sun_allowed 2 +map <map>, waits <seconds>, closes it (taskkill /im xash3d.exe, only the PID it started),
  then runs: "%PYTHON%" scripts\maps\logcheck.py engine dist\x64\engine.log --map <map>
Exit: logcheck's exit code (0 pass, 9 errors, 2 log missing); 1 usage; 5 engine/game/map not built.
Env: HL_ROOT, PYTHON (as in run.bat / build-maps.bat).
```

`run.bat` is not changed. `smoke-map.bat` duplicates its argument list; the developer keeps the two
in sync, and a comment in each file points to the other.

### 8.3 Human screenshot checklist (before/after)

Launch with `scripts\run.bat x64 +r_sun_allowed 2 +map tf_lighttest`, then `sv_cheats 1` and
`noclip` to move. Take screenshots with the `screenshot` command (they go to
`dist\x64\tactical-force\scrshots\`). The developer copies them to `p5-map-pipeline/evidence/` as
PNG or JPEG under 1 MB each. These are normal git files, outside the LFS scope.

| # | Where | Before (A) | After (B) | What you should see in B |
|---|---|---|---|---|
| C0 | any | P1's `evidence/x64-sp-crossfire.png` (stock map) | spawn view of `tf_lighttest` | overall: PrimeXT look vs GoldSrc look |
| C1 | spawn view | `gl_renderer 0` (classic engine renderer, same map) | `gl_renderer 1` | per-pixel lighting, bumps, reflections appear |
| C2 | hall wall near L1 | `r_lightmap 1` (plain lightmap) | `r_lightmap 2` | coloured light-direction debug = **deluxemap present**. Grey means none. Reset with `r_lightmap 0`. |
| C3 | hall plates near L1 | `gl_bump 0` | `gl_bump 1` | rivets and panel seams lit from the light's direction |
| C4 | courtyard bricks in sun, then hall plates | (normal-map convention check) | `gl_bump 1` | mortar reads as **recessed** and bricks as raised. If they look inverted, rerun the generator with `--green-up` (F5) and record which convention is right. |
| C5 | hall plates, look along the wall towards L2 | `gl_specular 0` | `gl_specular 1` | moving highlights on the metal |
| C6 | chrome strip | `r_cubemap_reflection 0` | `r_cubemap_reflection 1`; plus one shot with `r_show_cubemaps 1` | the room is reflected in the strip; the probe spheres are drawn at the 3 cubemap positions |
| C7 | courtyard bricks at a grazing angle | `gl_parallax 0` | `gl_parallax 2` | bricks gain depth (parallax occlusion) |
| C8 | courtyard floor | — | default | **baked** sun shadows of the 4 pillars on the floor (pxrad) |
| C9 | courtyard crates | `r_sun_allowed 0` | `r_sun_allowed 2` with `gl_sun_shadows 1` | **dynamic** sun shadows of the crates, which move when a crate is pushed |
| C10 | hall crate stack | button off (D1 off) | button on (D1 on); also `r_shadows 0` vs default `4` | orange omni light, crate shadows on floor and walls |
| C11 | hall floor/east wall under S1 | `r_shadows 0` | default | the projected `spotlight1` pattern, with crate shadows inside the cone |
| C12 | crates | before pushing | after `+use` to pick up / crowbar / pistol | crates tumble and come to rest (PhysX). In MP the second client agrees (T6). |

The human signs off P5 when C1–C3, C5, C6, C8–C12 show the expected effect (C4 and C7 are
quality checks; a wrong C4 is fixed by the generator switch, not by blocking the task).

### 8.4 Existing tests that must change

None. No test files exist.

## 9. Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding/validation |
|---|---|---|---|---|---|---|
| `PYTHON` (existing, now also used by `build-maps.bat` and `smoke-map.bat`) | Python 3 interpreter for the texture/map generators and checkers | optional | `%LOCALAPPDATA%\Programs\Python\Python314\python.exe` | `C:\Python312\python.exe` | `build-maps.bat`, `smoke-map.bat` | The script runs `"%PYTHON%" --version`; a failure gives exit 5. The helpers check `sys.version_info >= (3, 10)` and otherwise exit 2. |
| `HL_ROOT` (existing) | Half-Life folder for `smoke-map.bat` | optional | `D:\Games` | `D:\Games` | `smoke-map.bat` | same check as `run.bat` (`valve\liblist.gam` exists) |

No new variables. No secrets. README "Environment Variables" table: update the `PYTHON` row's
"Purpose" to mention `build-maps.bat`/`smoke-map.bat`.

## 10. Files to create/change

| Path | Change |
|---|---|
| `.gitattributes` | new (5.2) |
| `.gitignore` | new (5.2) |
| `content/tactical-force/scripts/tf_dev.mat` | new (5.3) |
| `content/tactical-force-src/texgen/tf_dev.json` | new (5.4) |
| `content/tactical-force-src/maps/tf_lighttest.map` | new, generated (7.3) |
| `scripts/build-maps.bat` | new (6) |
| `scripts/smoke-map.bat` | new (8.2) |
| `scripts/maps/mapgen.py`, `gen_lighttest_map.py`, `gen_textures.py`, `bspcheck.py`, `logcheck.py` | new (6.3, 7.1, 7.2, 5.4) |
| `scripts/maps/tests/test_mapgen.py`, `test_gen_lighttest_map.py`, `test_gen_textures.py`, `test_bspcheck.py`, `test_logcheck.py` | new (8.1) |
| `docs/map-pipeline.md` | new: authoring with TrenchBroom/J.A.C.K. (`game/primext/game_dir/primext.fgd`, Valve 220, `tactical-force-src/maps`), naming, texture/material conventions, entity cheat-sheet (§7.3 keys, F9–F11), compile commands, checks, LFS quota guidance |
| `README.md` | `git lfs install` before clone, `build-maps.bat` in "Build and run", `PYTHON` row text |
| `plans/2026-11-23_2026-11-27/p5-map-pipeline/implementation-plan.md`, `evidence/` | developer |
| `scripts/build-game.bat`, `scripts/run.bat`, `scripts/build-tools.bat`, `game/primext` | **unchanged** |
| `content/tactical-force/gfx/flashlight.dds` | **not touched** (P8; see OQ1) |

Code style for the new files: batch files follow the existing scripts (header comment with usage,
env and exit codes, `setlocal`, `ROOT` from `%~dp0..`, `|| exit /b N`). Python follows PEP 8 with
type hints, stdlib only, `if __name__ == "__main__": sys.exit(main(sys.argv[1:]))`, no global state,
and paths passed as arguments.

## 11. Done when

- `build-maps.bat tf_lighttest` passes from a clean staging dir (T1–T4). The unit tests pass (8.1).
- The SP smoke (T5) and the listen server with a second client (T6) pass the engine log check with
  no `Host_Error`. T7 passes.
- The human has seen and accepted the checklist screenshots C1–C3, C5, C6, C8–C12.
- `.gitattributes` is in place, `git lfs ls-files` lists no file outside `content/`, and
  `git status` is clean after a full build (no build output inside the repo).
- Conventions are met (§10); `docs/map-pipeline.md` and README are updated.

## 12. Open questions (each with a recommendation)

| # | Question | Recommendation |
|---|---|---|
| OQ1 | **P8 and the new LFS rule.** `content/**/*.dds` will match P8's `gfx/flashlight.dds`. If P8 merges first with a normal blob, then after P5 merges git shows the file as "should be a pointer" until it is renormalised. | Merge **P5's `.gitattributes` first** (or put it in a tiny standalone PR now), then P8 commits the file through LFS with no extra step. If P8 is already merged, P5's PR adds one commit `git add --renormalize content/tactical-force/gfx/flashlight.dds` (content unchanged, only the storage moves). That commit needs the human's OK because it touches P8's file. |
| OQ2 | Commit compiled `.bsp` files? | **No. Build them** (5.1). Ship release BSPs as GitHub Release assets. Revisit if a map gets so expensive to compile that contributors need prebuilt BSPs. |
| OQ3 | The dynamic sun (cascaded shadows) is off by default (`r_sun_allowed 0`, F10). Should Tactical Force default it to 2? | Not in P5. P5 passes `+r_sun_allowed 2` in smoke and checklist runs. Decide the shipped default in a later graphics-settings task after a performance check. That task would also choose the mechanism (a default config in the game dir, or a fork change to the cvar default with a `tf/<slug>` PR). |
| OQ4 | P5 would add the repo's first automated tests (stdlib `unittest` for the Python helpers). Is that welcome as a new convention? | **Yes.** No new dependency, it runs in seconds, and it guards the brush-winding and BSP-layout logic that is easy to get wrong. If declined, drop §8.1 and keep T1–T7. |
| OQ5 | No product-owner `description.txt` exists for P5 (same as P1–P4, P7). | Proceed on the investigation and the human's brief. The product-owner may add `description.txt` later; it should not change this design. |
| OQ6 | Studio-model effects (`env_static` lit by pxrad, `env_physbox`, model normal maps) need our own `.mdl`. We could generate a box `.smd` + `.qc` and compile it with `pxstudiomdl`. | Defer to a follow-up task ("first TF model pipeline"). Brush `func_physbox` covers physics props for P5. `pxstudiomdl` also waits for a key press (F13), which needs handling in a script. |
| OQ7 | Add a run-time log line (for example "deluxemap: yes, cubemaps: N") to the fork's client, to make the log check direct? | Not needed: the offline BSP check plus checklist C2/C6 prove it without a game-code change. If wanted, it is a one-line `ALERT(at_console, …)` in `Mod_LoadWorld` via a `tf/<slug>` fork PR (offer upstream). |
| OQ8 | Normal-map green convention (F5) is inferred from the shader, not verified on screen. | Not blocking: checklist C4 verifies it and the generator has `--green-up`. Record the answer in `docs/map-pipeline.md` for future authored textures. |
| OQ9 | GitHub LFS quotas: 1 GB storage (the human's figure). Bandwidth is metered too, and every clone or CI checkout downloads LFS objects. | P5 adds no LFS objects. When CI appears, use `GIT_LFS_SKIP_SMUDGE=1` for jobs that do not need assets. Check the billing page before the first big asset import. |

## 13. Estimate

| Item | Dev-days |
|---|---|
| `gen_textures.py` + recipe + tests | 0.75 |
| `mapgen.py` + `gen_lighttest_map.py` + tests | 0.75 |
| `build-maps.bat`, `bspcheck.py`, `logcheck.py`, `smoke-map.bat` + tests | 0.75 |
| `.gitattributes`, `.gitignore`, README, `docs/map-pipeline.md` | 0.25 |
| First compiles, tuning lights and materials, T1–T7, screenshots | 0.5–1.0 |
| **Total** | **about 3–3.5 dev-days** |

Risks: the pxcsg `//` comment and intermediate-file names (cheap to adjust), the normal-map
convention (C4), and light balance (`_light` values may need two or three compile iterations). The
compile time for a map this size is expected to be under a minute (not measured).
