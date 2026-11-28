# P1 results: PrimeXT on the pinned FWGS engine (x86 + x64, incl. multiplayer)

Run 2026-11-28. Nothing committed. Engine: pin `bc1b4515`, unmodified (stock `dist\<arch>` build).
PrimeXT: `SNMetamorph/PrimeXT` master `64fe05d5` (built "commit 64fe05d" is printed in the console).
Machine: Windows 11, MSVC 14.44 (VS 2022 BuildTools), NVIDIA RTX A2000 Laptop GPU (OpenGL, `ref_gl`).
Evidence: `evidence\` next to this file (logs, screenshots, PE check, patch).

## Verdict

- **x64: PASS** (build, SP, listen server + 2nd client, dedicated server + client, PhysX init, dynamic light replication).
- **x86: PARTIAL, blocked by upstream build bugs and an unexplained intermittent hang.**
  - `RelWithDebInfo` does not link on x86 (upstream hardcodes `/dynamicdeopt`, x64-only).
  - `Release` links but `install` fails (no `.pdb`), DLLs copied by hand.
  - After those workarounds the x86 DLLs run, but 3 of ~28 launches hung ("Not Responding", never recovered) during the first seconds with PhysX enabled; the hang was not seen with `sv_allow_PhysX 0` (1 run). Cause not found.
- **Test data limitation:** the HL install on this machine has **no `c1a0`..campaign maps** (no `pak0.pak`; `D:\Games\valve\maps` holds only `de_crossfire`). So the SP campaign checks (c1a0 to c1a1 transition, c2a5 memory) were **not testable**. `de_crossfire` (HL, deathmatch) and CS `de_dust2` were used instead.
- Recommendation for the human/architect: A with x64 as the primary target is proven. D4 (x86) needs a decision after a deeper x86 look (see "Findings", F2, F3).

## Build

| ID | Check | x64 | x86 |
|---|---|---|---|
| B1 | vcpkg deps (fmt, imgui, PhysX 4.1.2) | PASS after workaround F1 | PASS (same overlay) |
| B2 | Configure, compile, link, install | PASS (RelWithDebInfo) | RelWithDebInfo: **FAIL** link (F2). Release: link PASS, install **FAIL** no pdb (F3). With scratch patch (guard `/dynamicdeopt`, `evidence\x86-dynamicdeopt-guard.patch`): RelWithDebInfo PASS. Debug PASS. |
| B3 | PE machine type | PASS `8664` both DLLs | PASS `14C` both DLLs (`evidence\pe-check.txt`) |
| B4 | Library naming | PASS `client_amd64.dll` / `server_amd64.dll`, engine loads them | PASS `client.dll` / `server.dll` |
| B5 | Cold build time | about 13 min wall (3:49 to 4:02, includes one failed attempt, then PhysX built in the vcpkg step, then about 4.5 min compile+link of 461 targets) | vcpkg configure 3 min (4:04 to 4:07), compile about 4 min until the link error |
| B6 | Warm rebuild | 4.5 min (vcpkg cached) | 1.3 to 1.5 min (patched RelWithDebInfo / Debug re-link) |
| B7 | Repo untouched | PASS: `git status` shows only the new `plans\` files; `engine` and `game` submodules clean | same |

Dependencies of the DLLs (`dumpbin /dependents`): only `USER32`, `KERNEL32`, `IMM32` (client) and `KERNEL32`, `WS2_32` (server). No extra runtime DLLs (static CRT and static PhysX work).
Size note: x86 Release `client.dll` is 56 MB, x64 RelWithDebInfo `client_amd64.dll` is 3.7 MB (not investigated).
vcpkg: the build used the VS-bundled vcpkg (`VCPKG_ROOT` is set by vcvars), not the `external/vcpkg` submodule. The submodule was not needed.

## Single player (map `de_crossfire`, 1 player; c1a0 not available)

| ID | Check | x64 | x86 |
|---|---|---|---|
| S1 | Game DLLs load, no `Host_Error` | PASS ("Running PrimeXT ... commit 64fe05d, architecture amd64") | PASS when it starts ("architecture i386"); see hang below |
| S2 | Custom renderer active | PASS: `R_InitRenderAPI: initailized extended RenderAPI ver. 37`, no "Custom renderer disabled", PrimeXT GLSL shaders compile, PrimeXT `r_speeds` stats and HUD shown (`evidence\x64-sp-crossfire.png`) | PASS (same log lines) |
| S3 | PhysX initialised | PASS: `*Physic Initialized!` in server log, no `InitPhysic` error. On save/load: 8 PhysX errors "Dynamic actor with illegal collision shapes" and "RestoreBody: invalid actor type 6" (F5) | PASS in Debug / hang risk, see F3 |
| S4 | 5 min stable | PASS: about 4.6 min with the window open, still responding, 520 log lines, no error flood. Earlier run also >3 min. | PASS (Release DLLs), same duration |
| S5 | c1a0 to c1a1 transition | **not testable** (no campaign maps installed) | not testable |
| S6 | Save / load | PASS (`save s1`, `load s1`, game continues); with the PhysX errors above | PASS in the Debug run |
| S7 | Flashlight shadow | **not testable-headless** (flashlight on, scene visible; no judgement of shadows possible on a stock lightmapped map) | same |
| S8 | x86 memory | n/a | PASS: private bytes 304 to 407 MB, peak working set 234 to 350 MB, far below 2 GB (c2a5 not available; measured on `de_crossfire`, 2 clients) |
| S9 | x64 memory | 723 MB private bytes after ~5 min | n/a |
| S10 | Frame rate | 38 to 62 fps with two instances on one laptop GPU (indicative only) | similar |
| CS | CS `de_dust2` (copied with `cs_dust.wad`, `cstrike.wad` into `dist\x64\primext`, git-ignored) | PASS: loads and renders with textures (`evidence\x64-cs-de_dust2.png`). CS entities (e.g. `func_bomb_target`) are unknown to PrimeXT, as expected. | not run |

Common log noise (not failures): missing `gfx/particles/*` textures (the Drive content pack), `Could not load model models/m_flash1.mdl`, `sound/materials/pstep_*.wav` (materials sounds), "failed to get address of HUD_ChatInputPosition ..." (older client API names).

## Multiplayer (`de_crossfire`, `maxplayers 4`, loopback, two or three processes on one PC)

| ID | Check | x64 | x86 |
|---|---|---|---|
| M1 | MP capability | PASS: `maxplayers 4` starts a deathmatch session, `info_player_deathmatch` used | PASS (Debug build) |
| M2 | Listen server | PASS | PASS (Debug build; one launch hung, F3) |
| M3 | Second client joins | PASS: `status` shows 2 players, ping 17 to 23 ms, loss 0, 2nd client reaches in-game state (`evidence\x64-mp-client2-engine.log`, `x64-mp-client2-netgraph.png`) | PASS (Debug build) |
| M4 | Both players see each other | **not testable-headless** (spawns are different DM spawn points, I cannot steer blind) | same |
| M5 | Dedicated server | PASS: unmodified FWGS dedicated engine (`xash.exe`, built with waf `-d`) loads `server_amd64.dll`, PhysX initialises, 4-slot server starts, a normal client joins and plays (`x64-ds-*` logs). PrimeXT has no dedicated build of its own; its server DLL loads fine with no renderer. x86 dedicated: server starts and stays responsive with the Release DLLs. Quirk: `ent_create env_dynlight` printed "No spawn function" on the DS but the entity existed (`ent_info` returned it). | PASS (startup only) |
| M6 | PhysX state sync | **not testable** with stock maps: a `func_physbox` spawned with `ent_create` (models/w_weaponbox.mdl) reports a constant server origin `0 0 -1344` at two times; not moved by players, not visible in screenshots. So physics replication was **not validated**. | not testable |
| M7 | Dynamic light sync | PASS for `env_dynlight` created on the server (red, radius 400): visible on the second client (listen) and on a client of the dedicated server, lighting the room red (`evidence\x64-mp-client2-dynlight.png`, `x64-ds-client-dynlight.png`). Entity state matches on the server (`ent_info`: `renderfx 71`). Flashlight and muzzle flash on remote players: not testable-headless. | not run |
| M8 | Bandwidth (net_graph, 2 players) | PASS: idle in 1.6 kB/s, out 2.0 kB/s; moving and shooting in 4.6 kB/s, out 4.7 kB/s; loss 0; choke 0 (one transient choke 12 right when the entity and shaders were created). Far below 50 kB/s per client. Only 2 players and a stock map: this does **not** predict a full server with PhysX props. | not measured |
| M9 | `delta.lst` / protocol mismatch | PASS: no "bad delta" or overflow. Warning at join: `CL_ParseUserMessage: No pfn ServerName 83` (client lacks a message handler, harmless). `Couldn't create instance for entity N` is logged when a player model loads (see F6). | same |
| M10 | Reconnect / map change with two clients | not run | not run |
| M11 | x86 listen-server memory | n/a | 360 to 407 MB private bytes with 2 clients, fine |

## Findings

- **F1 vcpkg PhysX patch hash.** `physx` 4.1.2 port downloads three GitHub `.patch` URLs; GitHub now returns different bytes, so vcpkg stops with "unexpected hash". Fix used (outside the repo): an **overlay port** `.tools\primext-spike\overlay-ports\physx` with the three SHA512 values updated, `VCPKG_OVERLAY_PORTS` env var. Needed in P3 (build script) or a pinned vendored port in the fork.
- **F2 x86 RelWithDebInfo does not link.** `client/CMakeLists.txt` and `server/CMakeLists.txt` add `/dynamicdeopt` (compile and link) for RelWithDebInfo; MSVC 14.44 `LNK1246: '/DYNAMICDEOPT' not compatible with 'x86'`. Tiny fix: guard with `CMAKE_SIZEOF_VOID_P EQUAL 8` (patch saved, applied only in the scratch clone). This is a candidate for the P2 fork or an upstream PR.
- **F3 x86 Release `install` fails** (`client.pdb` not produced; install rule expects it). DLLs were copied by hand.
- **F3b x86 intermittent hang.** Launches: Release (first, cold shader cache) hung; RelWithDebInfo (first launch after build) hung; Debug listen server hung once. Then Release 5/5, RelWithDebInfo 5/5, Debug 7/7 launches were fine, and a build with `sv_allow_PhysX 0` was fine. Hang point: after "peak used uniforms" in the first frames; main thread in a wait, process "Not Responding", 32 PhysX worker threads present (`hardware_concurrency` = 32 here). Suspects: PhysX x86 threading or first-run state; **cause unknown**. x64: 0 hangs in about 8 launches. A debugger session (WinDbg) is needed to go further; this machine has no debugger installed.
- **F4 Engine pin compatible.** Unmodified pinned FWGS (`bc1b4515`) runs PrimeXT on x64 and x86; RenderAPI ver. 37 and PhysicAPI ver. 6 negotiate. D5 holds.
- **F5 PhysX errors on save/load**: "computeMassAndInertia: Dynamic actor with illegal collision shapes", "RestoreBody: invalid actor type 6" on `load` in `de_crossfire`. Probably map-specific (HL maps without PrimeXT physics data) but unverified.
- **F6** `Couldn't create instance for entity N` at player model load; `models/player/gordon/gordon.mdl` is the default model; effect unclear (players still render with viewmodel). Needs a look.
- **F7 No campaign data.** `D:\Games\valve` is a CS-edition valve folder: no `pak0.pak`, no `c1a*` maps. P4/P5 smoke tests must use another map or the human must supply HL data.
- **F8 `ent_create` needs `sv_enttools_enable 1`** (engine cvar, default 0) and `sv_cheats 1`; `ent_info` prints on the issuing client.
- **F9 Quirk:** in the first listen run the client console printed "Unknown command: ent_create" until the host enabled enttools.

## Commands and layout used (reproducible)

- Clone: `git clone --recursive https://github.com/SNMetamorph/PrimeXT .tools\primext-spike\src`
- Build (from vcvars32/64, `VCPKG_DEFAULT_BINARY_CACHE=.tools\vcpkg-cache`, `VCPKG_OVERLAY_PORTS=.tools\primext-spike\overlay-ports`):
  `cmake -G Ninja -S src -B build\<arch> -DCMAKE_BUILD_TYPE=RelWithDebInfo -DVCPKG_TARGET_TRIPLET=<arch>-windows-static -DGAMEDIR=primext -DBUILD_GAME_LAUNCHER=OFF -DENABLE_PHYSX=ON -DBUILD_UTILS=OFF -DCMAKE_INSTALL_PREFIX=D:\big-projects\hl\dist\<arch>` then `cmake --build build\<arch> --target install`; `game_dir\*` copied to `dist\<arch>\primext`.
- Run: `dist\<arch>\xash3d.exe -rodir D:\Games -game primext -dev 2 -log -windowed +map de_crossfire` (+ `+maxplayers 4 +sv_enttools_enable 1` for MP; second client `-port 27016 +connect 127.0.0.1`).
- Dedicated engine: unmodified `engine\xash3d-fwgs` copied to `.tools\primext-spike\ds\src`, `waf configure -o build/<arch> -d -T release [-8]`, binary `xash.exe`.
- Scripted checks via `+exec <cfg>` files with `wait` loops, `status`, `screenshot`, `net_graph 3`, `ent_create`, `ent_info`, `save`, `load`.
- Files outside git: everything under `.tools\` and `dist\` (both in `.git/info/exclude`). Valve/CS content copied only into `dist\x64\primext` (`maps\de_dust2.bsp`, `cs_dust.wad`, `cstrike.wad`), never committed.

## Manual checklist for the human (about 10 minutes)

On x64 (`scripts`-style run: `cd dist\x64`, `xash3d.exe -rodir D:\Games -game primext -dev 2 -console -windowed +map de_crossfire`):
1. Press `impulse 100` (flashlight): do you see a shadow of nearby geometry, a soft light cone? (S7)
2. Open the console and run `sv_cheats 1`, `sv_enttools_enable 1`, `ent_create env_dynlight renderamt 400 rendercolor "255 60 60"` aimed at a wall: does a red light with shadows appear? Then spawn `ent_create func_physbox model models/w_weaponbox.mdl` in the air: does it fall and can you push it? (M6)
3. Listen server with 2 windows (`+maxplayers 4`, second window `-port 27016 +connect 127.0.0.1`): walk until the players see each other; is the other player model visible and smooth? Shoot a weapon and watch muzzle flash lights on both. (M4, M7)
4. If you have HL campaign data: `+map c1a0`, play to `c1a1`, save/load. (S5, S6)
5. Re-run the x86 build several times (`dist\x86`) to see whether the hang (F3b) reproduces on your GPU/CPU.
6. Optional: confirm the PrimeXT effects (bloom, soft shadows) look right and that no flickering occurs when a dynamic light moves.
