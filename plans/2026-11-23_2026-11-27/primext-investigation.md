# PrimeXT adoption — investigation and technical design

- **Date:** 2026-11-28 (Saturday, filed under the week 2026-11-23 to 2026-11-27, like
  `stack-investigation.md`)
- **Author:** architect agent
- **Status:** **Option A accepted (2026-11-28); spike P1 approved.** P2 and later stay **BLOCKED**
  until P1 passes and the open questions in §8 (Q2, Q3, Q4, Q6, Q7, Q9–Q12) are answered. No code,
  submodule, fork or script has been changed by the architect.
- **Follow-up:** bug-fix gap analysis and task P7 in
  [`primext-fix-backport.md`](primext-fix-backport.md).
- **Sources read:** `SNMetamorph/PrimeXT` master `64fe05d5bd7408fa018eb1bfa5ea0795882421c0`
  (2026-10-16), shallow clone in a scratch directory (not in this repo): `README.md`,
  `CMakeLists.txt`, `CMakePresets.json`, `vcpkg.json`, `.github/workflows/nightly-builds.yml`,
  `documentation/docs/eng/*`, `game_dir/gameinfo.txt`, `game_dir/delta.lst`, `common/*.h`,
  `engine/*.h`, `client/render/*`, `server/CMakeLists.txt`, source license headers, GitHub repo
  metadata and releases. Compared against our pinned `engine/xash3d-fwgs` (`bc1b4515`,
  2026-11-24) and `game/hlsdk-portable` (`b5624906`).
- **Not done:** no PrimeXT build or run on this machine. Everything marked *(verify in spike)* is
  inferred from source and must be confirmed by task P1 (§7).

## 0. TL;DR

1. **The engine is not the problem.** PrimeXT runs on **unmodified upstream Xash3D FWGS** and only
   requires a *recent* build. Our pin (`bc1b4515`, 2026-11-24) is newer than PrimeXT HEAD, and every
   engine interface PrimeXT uses has the same version number as in our pin. **D5 (stock, unmodified
   engine) can be kept.**
2. **x86 and x64 are both supported on Windows** (CMake presets for both; upstream CI builds
   Windows x86 Debug, x64 Debug and x64 RelWithDebInfo, plus Linux x64). **D4 can be kept**, with
   one risk: **Windows x86 Release is not built by upstream CI** (only x86 Debug is).
3. **PrimeXT's game code replaces hlsdk-portable.** It is a separate HLSDK lineage (XashXT + Spirit
   of Half-Life) with its own `client` / `server` DLLs and its own shared code. **This conflicts
   with D6/D7 (all development in hlsdk-portable `master`).**
4. **The renderer is tied to PrimeXT's game DLLs.** It lives in the client DLL (~42k lines in
   `client/render`) and is driven by PrimeXT server entities, custom `EF_*` / `kRenderFx*` flags,
   custom user messages and about 31k lines of shared code. A "graphics only" port into
   hlsdk-portable is effectively a re-implementation. **Not recommended.**
5. **Porting cost of our own code is zero today.** `redplane/hlsdk-portable` is still identical to
   upstream `b5624906`, and `content/tactical-force/` only holds `gameinfo.txt`. If we switch,
   **now is the cheapest moment**; the cost grows with every gameplay commit made in hlsdk-portable.
6. **Recommendation: Option A** (PrimeXT game code on the stock pinned FWGS engine), **gated by a
   build-and-run spike (P1)** that verifies x86 Release + PhysX and that our engine pin runs
   PrimeXT. If the spike fails, or the human wants to keep hlsdk-portable, fall back to **Option C**
   (stay stock).
7. **Licensing needs a human decision:** PrimeXT has no LICENSE file and mixes Valve-SDK-licensed
   code with GPLv3+ code in the same DLLs (§4.4).

## 1. Engine compatibility (question 1)

| Item | Finding | Evidence |
|---|---|---|
| Required engine | **Xash3D FWGS, latest builds only.** "Vanilla Xash3D or old FWGS builds will not work properly." Installed from FWGS `continuous` release, unpacked side by side with PrimeXT. | `documentation/docs/eng/installation.md` |
| Engine modifications needed | **None.** PrimeXT ships no engine code; its `engine/` folder holds only SDK interface headers. Its launcher `primext.exe` simply `LoadLibrary("xash.dll")` and calls `Host_Main`, so our `xash3d.exe` works too. | `engine/*.h`, `game_launcher/game.cpp` |
| Our pin vs. PrimeXT | Engine pin `bc1b4515` is from **2026-11-24**; PrimeXT HEAD is from **2026-10-16**, so our engine is newer, which matches "latest FWGS". | git logs |
| Interface versions | Identical: `CL_RENDER_INTERFACE_VERSION 37`, `CLDLL_INTERFACE_VERSION 7`, `SV_PHYSICS_INTERFACE_VERSION 6`, `INTERFACE_VERSION 140`. FWGS headers only **append** fields (`pfnGetNativeObject`, `pfnVoiceData`, `TF_PREMULTIPLIED`, `CONTEXT_TYPE_SOFTWARE`, `AVI_PAUSE/RESUME`), so the ABI stays backward compatible. | `diff` of `common/render_api.h`, `engine/physint.h`, `engine/cdll_int.h`, `engine/eiface.h` |
| Renderer backend | The custom renderer needs the engine's **`ref_gl`** (OpenGL with GLSL, VBO, VAO, hardware skinning). On missing features it logs "Custom renderer disabled" and the engine draws classic HL graphics. `ref_soft` / `gl4es` give no PrimeXT graphics. We already build `ref_gl`. | `client/render/gl_export.cpp` |
| Architectures / platforms | **Windows x86 + x64**, **Linux x86 + x64** (presets), Termux/ARM utilities only, Android work in progress, **no macOS**. Upstream CI: win x86 Debug, win x64 Debug, win x64 RelWithDebInfo, linux x64 Debug. The `continious` release ships only those 4 zips (**no x86 release build**). | `CMakePresets.json`, `nightly-builds.yml`, GitHub releases API |
| Library naming | Follows the FWGS library-naming scheme (`_amd64` postfix on x64), like hlsdk-portable. | `cmake/LibraryNaming.cmake` |

**Risk R1 (x86 Release):** PhysX 4.1.2 is built from vcpkg as `x86-windows-static`. Upstream proves
it in Debug only. A 32-bit process with HDR, cubemaps, shadow maps and PhysX also has a 2–4 GB
address-space ceiling. *(verify in spike)*

**Risk R2 (engine bumps):** "latest FWGS only" means each engine pin bump must be smoke-tested with
PrimeXT. The PrimeXT pin and the engine pin become a **pair**.

## 2. Game code: replacement for hlsdk-portable? (question 2)

**Yes, it is a replacement, not an add-on.**

- PrimeXT = XashXT + Spirit of Half-Life + PrimeXT features. Its own `server/` (~103k lines of
  `.cpp`), `client/` (~51k lines including the renderer), `game_shared/` (~31k lines: its own
  `Vector`/`matrix` maths, material system, mesh descriptions, IK, jiggle bones, player movement,
  weapon "layer" prediction), plus its own `common/` headers (`const.h` adds `EF_SKYCAMERA`,
  `EF_PROJECTED_LIGHT`, `EF_DYNAMIC_LIGHT`, `MOVETYPE_PHYSIC`, `FL_ABSTRANSFORM`, custom
  `kRenderFx*`, extra contents types …).
- It contains the HL1 monsters, weapons and entities (Spirit-flavoured), so the Half-Life campaign
  is meant to be playable *(verify in spike)*. Behaviour differs from vanilla HL in places, because
  of the Spirit/XashXT changes (parenting system, `aiscripted_sequence`, triggers).
- Different build and runtime layout: DLLs are `bin/server.dll` + `bin/client.dll`
  (`gamedll "bin/server.dll"`, `dllpath "bin"`), its own `delta.lst`, `glsl/` shaders,
  `scripts/materials.def`, `gfx/` textures, raised `max_edicts 2048` etc. in `gameinfo.txt`.
- It is single-player oriented (Spirit lineage). It states multiplayer support, but that is less
  exercised. *(open question Q5)*

**What happens to our existing custom code?** Today there is **none**:

| Item | State |
|---|---|
| `game/hlsdk-portable` (`redplane/hlsdk-portable`) | HEAD `b5624906` == upstream FWGS `master`. No Tactical Force commits. |
| `content/tactical-force/` | Only `gameinfo.txt` (to be rewritten for PrimeXT keys). |
| `scripts/*.bat` | `build-engine.bat` unchanged; `build-game.bat` rewritten; `run.bat` minor change. |

**Porting effort now: about 0 days of game code**, plus build/config work (§7). Future porting
effort if we keep hlsdk-portable and switch later: each feature has to be re-done against PrimeXT's
different base classes, maths types (`Vector` class, `matrix4x4`), prediction "weapon layer", save/
restore `datamap.h` and Spirit entity I/O. Estimate **one to two times the original effort per
feature** (rewrite rather than merge). Hence "decide now".

## 3. Graphics-only: PrimeXT renderer on our hlsdk-portable client? (question 3)

**Technically possible, practically a fork of PrimeXT. Not recommended.**

The engine side would accept it: `ref_gl` hands the custom render interface (RenderAPI v37) to any
client DLL that asks for it. But the renderer's inputs come from PrimeXT game code:

| Coupling | Examples (from source) |
|---|---|
| Server entities that create the visuals | `env_dynlight`, `env_projector`, `env_static`, `env_sky` (3D sky), `env_cubemap`, `func_monitor`, `func_screenmovie`, portals, mirrors, `env_particle`, rain/weather |
| Network flags/protocol | Custom `EF_*` bits (9–18, 26), `kRenderFxDynamicLight = 71`, `CF_STATIC_*` flags on entity state; custom `delta.lst`; user messages `PostFxSettings`, `StudioDecal`, `SetupBones`, `SetBody`, `SetSkin`, `RainData`, `KillPart`, `Particle`, `CustomDecal` |
| Shared code | `game_shared/` maths, `material.cpp`, `meshdesc*`, `bone_setup.cpp`, `ikcontext`, `jigglebones`, `virtualfs`, `filesystem_manager` (~31k lines) |
| Client internals | HUD and view code (`r_view.cpp`, `postfx_controller.cpp`, `hud_redraw.cpp`) call into the renderer; ImGui; `utlarray`/`utldict` containers |
| Data | `glsl/` shaders, `gfx/` (BRDF LUT, spotlight textures), `scripts/materials.def`, extended BSP lumps (§4.1) |

Doing Option B means copying ~42k renderer lines plus most of `game_shared` into the hlsdk-portable
client, re-adding the server entities and messages, and replacing hlsdk's `vec3_t` maths in the
touched code. The result is no longer hlsdk-portable and no longer PrimeXT, so neither upstream can
be merged cleanly again. **Rough estimate: 6–12 developer-weeks** for a first working version, plus
permanent merge cost. It also puts GPLv3 renderer code into our Valve-licensed client DLL, which is
the same licence mix as Option A (§4.4) with none of the upstream support.

## 4. Content, assets, licensing (question 4)

### 4.1 Do existing maps run unmodified?

- **Yes, they load.** PrimeXT reads standard **BSP v30** (also Q1 v29 and P2:Savior v32). Its
  extra data lives in optional extended lumps (`LUMP_LIGHTVECS` deluxemaps, `LUMP_CUBEMAPS`,
  `LUMP_VERTNORMALS`, `LUMP_WORLDLIGHTS`, `LUMP_VERTEX_LIGHT`, `LUMP_SURFACE_LIGHT`, …,
  `EXTRA_VERSION 4`), which are absent from vanilla maps.
- **What vanilla maps get without recompiling** *(verify in spike)*: the classic baked lightmaps,
  plus runtime features that need no map data: flashlight / dynamic lights with shadows from
  game code, post-processing (bloom, colour correction, depth of field), improved studio model
  rendering, decals on models. No normal/parallax-lit world, no cubemap reflections, no per-pixel
  static lighting, no `env_dynlight` / `env_projector` unless an entity is placed in the map.
- **Valve's HL maps** (`D:\Games\valve`) have no `.map` sources, so they **cannot be relit**. They
  stay classic-looking with the runtime extras above. They must not be redistributed anyway.
- **Tactical Force maps:** none exist yet. Every new map should be built with the PrimeXT pipeline
  from the start.

### 4.2 What must be (re)compiled with PrimeXT tools

| Asset | Tool (built from `utils/`) | Needed for |
|---|---|---|
| Maps (`.map` from J.A.C.K. / TrenchBroom with `game_dir/primext.fgd`) | `pxcsg` → `pxbsp` → `pxvis` → `pxrad` | Deluxemaps (normal-mapped static lighting), cubemaps, vertex normals, world lights for model relighting, static model lighting (`env_static`), extended limits |
| Models (`.qc` + `.smd`) | `pxstudiomdl` | Up to 4 bone weights per vertex, larger limits, IK/jiggle bones, material per mesh. Classic `.mdl` still load. |
| Textures | `pxmakewad` + material scripts (`scripts/materials.def`, `*.mat`) + normal/gloss maps | Normal, parallax and specular materials. Without them, surfaces use diffuse only. |
| Viewers | `pxmv` (model viewer), `pxsv` (sprite viewer) | Authoring only |

### 4.3 Content not in git

The PrimeXT **content pack** (demo maps, textures) is a Google Drive download. The runtime data in
`game_dir/` (shaders, `gfx/`, `scripts/`, fonts, `delta.lst`, `primext.fgd`, WADs) **is** in the
repository and is all the engine needs to run.

### 4.4 Licensing for a free mod — flag for the human

| Component | Licence | Note |
|---|---|---|
| PrimeXT repository | **No LICENSE file; GitHub reports `license: null`.** | Per-file headers are the only licence statements. |
| Valve-derived files | Valve HL1 SDK licence (non-commercial, ~640 files with Valve headers across `server`, `client`, `game_shared`, `utils`) | Same terms as hlsdk-portable today; OK for a free mod (D3). |
| Uncle Mike / PrimeXT files | **GPLv3+** (~250 files, incl. 63 of the renderer files) | GPLv3 obliges us to publish the source of the DLLs we ship. A public fork does that. |
| The mix | GPLv3 forbids "further restrictions"; the Valve licence restricts to non-commercial use. **Formally incompatible** in one binary. | Long-standing state of XashXT and its mods (distributed free on ModDB). Low practical risk for a free mod, but not legally clean. **Human must accept this risk (Q3).** |
| Dependencies | PhysX 4.1.2 (BSD-3), Dear ImGui (MIT), fmt (MIT), cgltf/miniz/rapidjson (MIT/BSD, tools only) | Fine. Ship notices. |
| Engine | GPLv3+, unmodified | Unchanged from today. |
| PrimeXT runtime assets (`game_dir/*.wad`, `gfx/`) and the Drive content pack | **Not stated** | Do not redistribute the content pack. Ask upstream before shipping `zhlt.wad` / `develops.wad`; ship only what the renderer needs (shaders, `gfx/`, `scripts/`). |

Option B has the same GPL/Valve mix. Only Option C avoids it.

## 5. Build and run impact (question 5)

### 5.1 Toolchain delta (Option A)

| Item | Today (hlsdk-portable) | PrimeXT |
|---|---|---|
| Generator | CMake + Ninja, MSVC v143, vcvars | Same (CMake ≥ 3.19; VS 2022 bundled CMake is fine) |
| C++ standard | hlsdk default | C++17 |
| Dependencies | none | **vcpkg (git submodule `external/vcpkg`) in manifest mode**: `fmt`, `imgui` (client), `physx` 4.1.2 (server), `cgltf`/`miniz`/`rapidjson` (utils). Triplets `x86-windows-static` / `x64-windows-static`. |
| First build | ~1 min | **Long and needs network**: vcpkg bootstrap + PhysX build per arch (roughly 15–40 min, then cached in vcpkg's binary cache). *(measure in spike)* |
| Submodules | none | `external/vcpkg`, `external/tracy` → must clone with `--recursive` |
| Build dir | `build\<arch>` via `-B` | Presets hard-code `binaryDir ${sourceDir}/build`. Use `-B build\<arch>` and pass `VCPKG_TARGET_TRIPLET` / `CMAKE_BUILD_TYPE` ourselves rather than `--preset`, so both arches can coexist. |
| Build type | Release | `RelWithDebInfo` (presets' "release"). Static CRT by default (`ENABLE_STATIC_CRT_LINKING ON`). |
| Install | `--target install`, prefix `dist\<arch>` | Same mechanism: installs to `<prefix>\<GAMEDIR>\bin` and `<GAMEDIR>\devkit` (tools). Runtime data from `game_dir\` must be copied separately (CI does `cp -r game_dir/*`). |
| Options we set | `-DGAMEDIR=tactical-force`, `-D64BIT=ON` | `-DGAMEDIR=tactical-force`, `-DBUILD_GAME_LAUNCHER=OFF` (we launch `xash3d.exe`), `-DENABLE_PHYSX=ON`, `-DBUILD_UTILS=ON` on one arch only (x64) for the map tools |
| Engine | unchanged | **unchanged** (`build-engine.bat` stays) |

### 5.2 Run impact

- `run.bat` keeps `xash3d.exe -rodir %HL_ROOT% -game tactical-force …`. `basedir "valve"` still
  mounts Valve data read-only.
- `gameinfo.txt` must switch to PrimeXT keys: `gamedll "bin/server.dll"`, `dllpath "bin"`,
  `max_edicts`, `max_tempents`, `max_beams`, `max_particles`, `hull0..3`, `internal_vgui_support`,
  `render_picbutton_text`.
- Minimum hardware rises to an OpenGL driver with GLSL, VAO and hardware skinning. Older or Intel
  iGPUs may fall back to classic rendering.

## 6. Options

| | **A. Full switch to PrimeXT game code, stock engine** | **B. Port PrimeXT renderer into our hlsdk-portable client** | **C. Stay stock (hlsdk-portable + FWGS ref_gl)** |
|---|---|---|---|
| Graphics | Full PrimeXT feature set | Partial, whatever we port | Classic GoldSrc look |
| Engine stays stock (D5) | **Yes** | Yes | Yes |
| hlsdk-portable only (D6/D7) | **No: replaced by a PrimeXT fork** | Nominally yes, but becomes a hybrid that tracks neither upstream | Yes |
| x86 + x64 (D4) | Yes, x86 Release unproven upstream (R1) | Yes | Yes (verified) |
| Effort to adopt | ~3–5 dev-days (spike, fork, scripts, gameinfo, first test map) | 6–12 dev-weeks + permanent merge cost | 0 |
| Porting existing code | 0 (none exists) | n/a | n/a |
| Licence | GPLv3 + Valve mix (Q3) | Same mix | Valve SDK only (clean for free mod) |
| Upstream support | Active (PrimeXT Discord, monthly commits); self-described "primal state" | None | FWGS, very active |
| Physics | PhysX rigid bodies | No | No |
| Main risks | x86 Release/PhysX, 32-bit memory, Spirit behaviour vs vanilla HL, PrimeXT maturity | Huge scope, divergence | No visual upgrade |

**Recommendation: A, gated by spike P1.** It is the only option that delivers the requested
graphics at a reasonable cost, and it keeps the stock pinned engine. The switch is free now because
no Tactical Force game code exists yet. If P1 shows x86 Release cannot be built or run reliably,
the human chooses between **A with x64-only** (drops part of D4) or **C**.

(Variant worth naming, not recommended: **C+**, stay on hlsdk-portable and only add higher-quality
assets plus `ref_gl` options. Cheap, but none of the dynamic shadows, normal maps or
post-processing.)

## 7. Proposed task breakdown (Option A) — for the product-owner to formalise

These are **proposals**. Task folders and `description.txt` files are owned by the product-owner
and have **not** been created. Once the human picks Option A and the product-owner creates the
folders (numbering may change), each section below becomes that task's `architecture-design.md`.
There is no database and no HTTP API in this project, so "Database changes" and "API changes" are
"none" throughout. "Tests" mean build checks and smoke runs (no automated harness exists yet).

### P1. Spike: build and run PrimeXT on the pinned engine (x86 + x64)

- **Depends on:** human choice of Option A (or a request to de-risk before choosing).
- **Goal:** prove PrimeXT builds (Release-type) for x86 and x64 with PhysX and runs on engine pin
  `bc1b4515` with our `-rodir` layout, without touching the repo's committed files.
- **Work:** clone `--recursive` PrimeXT into a **git-ignored** location (e.g.
  `d:\big-projects\hl\.tools\primext-spike\`, or the scratch dir); from a vcvars32 / vcvars64
  prompt: `cmake -G Ninja -B build\<arch> -S . -DCMAKE_BUILD_TYPE=RelWithDebInfo
  -DVCPKG_TARGET_TRIPLET=<arch>-windows-static -DGAMEDIR=primext -DBUILD_GAME_LAUNCHER=OFF
  -DCMAKE_INSTALL_PREFIX=d:\big-projects\hl\dist\<arch>` → `cmake --build build\<arch> --target
  install`; copy `game_dir\*` into `dist\<arch>\primext\`.
- **Checks (record results in this doc, §8):** PE machine type of `bin\client[_amd64].dll` and
  `bin\server[_amd64].dll`; first-build time; `xash3d.exe -rodir D:\Games -game primext -dev 2
  -console -windowed +map c1a0` on both arches: console shows custom renderer enabled (no
  "Custom renderer disabled"), no `Host_Error`, flashlight casts shadows, PhysX initialised
  (server log), play 5 minutes of `c1a0`–`c1a1` (level transition, save/load); x86 memory use in
  Task Manager after loading `c2a5`.
- **Multiplayer checks (added 2026-11-28, Q5 = SP and MP):** the developer plans the details in
  `plans/2026-11-23_2026-11-27/p1-primext-spike/`. The architect does not edit that folder. Minimum
  set:
  - **Listen server + second client** on the same machine or LAN (`+maxplayers 4 +map <dm map>`
    on host; `+connect <ip>` on client 2), on both arches and mixed (x86 host + x64 client and the
    reverse). Expected: connect, spawn, chat, scoreboard, kill/respawn, disconnect/reconnect with no
    `Host_Error`, no "delta" or "user message" errors, and no `SV_` / `CL_` overflow warnings.
  - **Dedicated server:** find out whether PrimeXT's server DLL runs under FWGS's dedicated server
    (`xash3d.exe -dedicated` or the `xashds` build of our engine pin). Record yes/no. If yes, repeat
    the two-client test against it.
  - **PhysX sync:** a map with PhysX props (`MOVETYPE_PHYSIC`, e.g. the P5 test map, or a PrimeXT
    demo map with props). Both clients push or shoot the same prop; positions and angles must match
    on both clients and the server (no jitter or snapping beyond interpolation), including after a
    client joins mid-game.
  - **Dynamic lights and projected lights:** `env_dynlight` / `env_projector` and the flashlight of
    the *other* player are visible, correctly placed and switch on and off on both clients
    (`EF_DYNAMIC_LIGHT`, `EF_PROJECTED_LIGHT`, `kRenderFxDynamicLight` replicated).
  - **Prediction:** with `cl_lw 1`, fire each HL weapon on client 2 with simulated latency
    (`fakelag 100`). There must be no double animations, no ammo or clip desync and no "ghost" shots.
    This also covers the weapon-layer behaviours listed as N/A in `primext-fix-backport.md` §3.
  - **Bandwidth:** `net_graph 3` on client 2 during a 4-player-equivalent scene; record the
    in/out rate and any choke. Extended entity data must not exceed the default `rate`.
  - **Known source-level MP defects** (from `primext-fix-backport.md` §2) are expected during this
    spike, e.g. infinite slide on `func_friction` and a server crash on a `DeathNotice` with no
    inflictor. Log them, but do not count them as spike failures. They are fixed in P7.
- **Environment variables:** `VCPKG_ROOT` optional (if unset, the submodule vcpkg is used),
  `VCPKG_DEFAULT_BINARY_CACHE` optional (cache dir, e.g. `d:\big-projects\hl\.tools\vcpkg-cache`).
  No secrets.
- **Files to create/change:** none committed (findings appended to this doc only).
- **Done when:** both arches build and pass the checks, or the failure is documented with logs and
  the human decides (A x64-only / C).

### P2. Fork PrimeXT and replace the game submodule

- **Depends on:** P1 passed; human approval of fork + submodule change (Q1, Q2).
- **Goal:** `game/primext` submodule → `https://github.com/redplane/PrimeXT` (remote `upstream`
  → `SNMetamorph/PrimeXT`), pinned to the P1-tested commit; `game/hlsdk-portable` removed from
  `hl` (fork on GitHub kept or archived, per Q2).
- **Files:** `.gitmodules` (credential-free URLs), `game/primext` (gitlink). Nested submodules
  `external/vcpkg`, `external/tracy` are initialised with `git submodule update --init --recursive`.
- **Done when:** fresh `git clone --recursive` of `hl` yields a buildable tree.

### P3. Build scripts for PrimeXT

- **Depends on:** P2.
- **Goal:** `scripts\build-game.bat x86|x64` builds PrimeXT DLLs into
  `dist\<arch>\tactical-force\bin` and copies runtime data; `scripts\build-tools.bat` builds the
  map/model compilers (x64 only) into `dist\x64\tactical-force\devkit`.
- **Contract (`build-game.bat`):** args `x86|x64` (default x86); calls vcvars32/64; configure
  `cmake -G Ninja -B build\%ARCH% -S "%ROOT%\game\primext" -DCMAKE_BUILD_TYPE=RelWithDebInfo
  -DVCPKG_TARGET_TRIPLET=%ARCH%-windows-static -DGAMEDIR=tactical-force -DBUILD_UTILS=OFF
  -DBUILD_GAME_LAUNCHER=OFF -DENABLE_PHYSX=ON -DCMAKE_INSTALL_PREFIX="%ROOT%\dist\%ARCH%"`;
  build `--target install`; copy `game\primext\game_dir\{glsl,gfx,scripts,sprites,particles,
  delta.lst,*.fnt}` then `content\tactical-force\*` over it (ours wins); exit codes 1–5 as today.
- **Environment variables:** `VCPKG_DEFAULT_BINARY_CACHE` (optional; default
  `%ROOT%\.tools\vcpkg-cache`, created if missing) — read by vcpkg. `PYTHON` no longer used by
  this script.
- **Files:** `scripts/build-game.bat` (rewrite), `scripts/build-tools.bat` (new),
  `.gitignore`/`.git/info/exclude` entry for `.tools/vcpkg-cache` if needed.
- **Tests:** run both arches from a clean `build\` and from an incremental build; verify PE types;
  verify a missing vcvars or a failed configure returns a non-zero code.
- **Done when:** `build-engine.bat` + `build-game.bat` for x86 and x64 produce runnable `dist\`
  trees.

### P4. Tactical Force gameinfo and run script for PrimeXT

- **Depends on:** P3.
- **Goal:** `content/tactical-force/gameinfo.txt` uses PrimeXT keys (`gamedll "bin/server.dll"`,
  `dllpath "bin"`, `max_edicts 2048`, `max_tempents`, `max_beams`, `max_particles`, `hull0..3`,
  `internal_vgui_support "1"`, `basedir "valve"`, our `title`/`startmap`/`version`). `run.bat`
  keeps its interface; only checks for `bin\` instead of `dlls\`.
- **Files:** `content/tactical-force/gameinfo.txt`, `scripts/run.bat`, a `LICENSES/` or
  `content/tactical-force/licenses/` folder with Valve SDK licence, GPLv3, PhysX BSD-3, ImGui/fmt
  MIT texts (per Q3).
- **Tests:** smoke run both arches with `+map c1a0` and the P5 test map.
- **Done when:** `scripts\run.bat x86` and `x64` start Tactical Force with the PrimeXT renderer.

### P5. Map pipeline and first PrimeXT test map

- **Depends on:** P3 (tools), P4.
- **Goal:** a documented compile pipeline (`pxcsg → pxbsp → pxvis → pxrad`) and one small test map
  `tf_lighttest` that exercises `env_dynlight`, `env_projector`, `env_cubemap`, a normal-mapped
  material and a PhysX prop.
- **Files:** `content/tactical-force-src/maps/tf_lighttest.map` (source), `scripts/compile-map.bat
  <name>`, `content/tactical-force/scripts/*.mat` and textures, `docs/map-pipeline.md`. Compiled
  `.bsp` goes to `dist\…\maps` (decide in Q6 whether compiled maps are committed).
- **Done when:** the map compiles without errors and shows shadows, normal mapping and reflections
  on both arches.
- **Superseded (2026-11-28)** by [`p5-map-pipeline/architecture-design.md`](p5-map-pipeline/architecture-design.md)
  (x64 only, `scripts/build-maps.bat`, procedural textures, LFS layout).

### P6. Wiring and conventions update (human-approved text only)

- **Depends on:** P2–P4 accepted.
- **Goal:** replace hlsdk-portable with PrimeXT in the "Project wiring — hl" block of the three
  agent files and in `CLAUDE.md` Conventions (stack, layout `game/primext/{client,server,
  game_shared}`, build commands, licence notes, engine/PrimeXT pin pairing). Drafted by the
  architect, applied only after the human approves.

### P7. Backport hlsdk-portable / FWGS game-code fixes into the PrimeXT fork

- **Depends on:** P2 (the `redplane/PrimeXT` fork exists). It can run in parallel with P3–P5. It
  **must land before MP playtests outside the team**.
- **Goal:** port the 37 missing or partial fixes found by the gap analysis (8 × P0 security / remote
  crash, 21 × P1 crash / MP correctness, 8 × P2 robustness) into the fork. There is one traceable
  commit per fix (`Backport-of: FWGS/hlsdk-portable@<sha>`), and each fix is verified on x86 and x64
  with listen and dedicated servers. Generic fixes are offered upstream to PrimeXT.
- **Full design** (candidate table, files, contract, tests, estimate of about 4 dev-days):
  [`primext-fix-backport.md`](primext-fix-backport.md) §5.

## 8. Open questions for the human

**Decisions recorded on 2026-11-28 (human):**

- **Q1 — resolved: yes.** Option A is accepted. Game code moves from hlsdk-portable to a
  `redplane/PrimeXT` fork on our stock pinned FWGS engine (D5 kept; D6/D7 superseded once P2 lands).
- **Q5 — resolved: both.** Tactical Force must support **single-player and multiplayer**. P1 is
  extended with MP checks (§7 P1: listen server + second client, dedicated server if PrimeXT builds
  one, PhysX and dynamic-light sync, prediction, bandwidth).
- **Q8 — resolved: yes.** Start with spike P1. The developer is planning it in
  `plans/2026-11-23_2026-11-27/p1-primext-spike/`.
- **New requirement:** "bring bug fixes from xash3d to PrimeXT (if any)". The analysis is in
  [`primext-fix-backport.md`](primext-fix-backport.md); the new task is P7 (§7).

**Decisions recorded on 2026-11-28 after P1 (human, "accept all the rest"):**

- **Q2 — resolved: delete `redplane/hlsdk-portable` if unused.** Only after P2 has swapped the game
  submodule and a check confirms nothing (submodules, scripts, docs, CI, other repos) still
  references it. The deletion itself is done by the main session after a final confirmation, not
  by an agent.
- **Q3 — resolved: accept** the GPLv3 + Valve-SDK licence mix (free distribution only, publish the
  fork's source, ship both licence texts). Ask upstream for a licence statement and permission to
  ship the `game_dir` WADs.
- **Q4 — resolved: x64-only for now.** x86 is deferred because of the intermittent startup hang
  (P1 F3b). It becomes a later investigation; the F2 `/dynamicdeopt` guard still goes into the fork.
- **Q7 — resolved: accept** an OpenGL 3.x-class GPU with GLSL as the minimum.
- **Q9 — resolved:** port the P2-priority fixes **except** the two gameplay-changing ones (corpse
  angles, HL25 movement code).
- **Q10 — resolved: yes**, offer the P0/P1 fixes upstream as small PRs from the `redplane` account;
  report the chat overflow to hlsdk-portable.
- **Q11 — resolved: yes**, multiplayer spectator mode becomes a separate feature task (product-owner).
- **Q12 — resolved:** the sampled coverage is enough; no full pass over the unchecked commits.

**Decision recorded on 2026-11-28 (human, for P5):**

- **Q6 — resolved: Git + Git LFS** in `redplane/tactical-force`. Text sources (`.map`, material
  scripts, `.fgd`, `.qc`) go in normal git. Binaries under `content/` (`.bsp`, `.dds`/`.tga`/`.png`
  textures, `.mdl`, `.wad`, …) go in LFS (GitHub free quota 1 GB). The PrimeXT Google Drive content
  pack is not used (no licence). Test-map textures are generated by our own scripts or taken from
  the fork's `game_dir` under its terms. No Valve or CS content. Layout, `.gitattributes` and the
  recommendation to **build rather than commit compiled `.bsp`** are in
  [`p5-map-pipeline/architecture-design.md`](p5-map-pipeline/architecture-design.md) §5 (OQ2 there).

**Still open:** none from this list. P5's own open questions are in its design §12.


1. **[RESOLVED 2026-11-28: yes, Option A]** **Q1 — Scope change (D6/D7):** may Tactical Force development move from hlsdk-portable `master`
   to a PrimeXT fork (`redplane/PrimeXT`)? This is the only hard conflict with the current scope.
   D5 (stock engine) is **kept** in Option A.
2. **Q2 — `redplane/hlsdk-portable`:** keep it (archived) or delete it after the switch? It has no
   custom commits.
3. **Q3 — Licence:** do you accept the GPLv3 + Valve-SDK-licence mix inherited from XashXT/PrimeXT
   (free distribution only, publish our fork's source, ship both licence texts)? Should we ask
   upstream for a statement and for permission to ship `game_dir` WADs?
4. **Q4 — x86:** if P1 shows that x86 Release (PhysX static, 32-bit memory) is unreliable, is
   **x64-only** acceptable, or is x86 a hard requirement (then Option C)?
5. **[RESOLVED 2026-11-28: both SP and MP; MP checks added to P1]** **Q5 — Game type:** is Tactical Force single-player, multiplayer or both? PrimeXT is strongest
   in single-player; multiplayer needs extra validation (PhysX sync, bandwidth from extended
   entity data).
6. **[RESOLVED 2026-11-28: Git + Git LFS, see P5 design]** **Q6 — Assets in git:** will map sources, compiled maps, textures and models be committed to
   `hl` (consider Git LFS), or kept elsewhere?
7. **Q7 — Minimum hardware:** is an OpenGL 3.x-class GPU with GLSL acceptable as the minimum?
8. **[RESOLVED 2026-11-28: yes, P1 starts now]** **Q8 — Spike first?** May P1 be run now (downloads vcpkg and PhysX sources, builds in a
   git-ignored folder, writes to `dist\`), before the final choice?
