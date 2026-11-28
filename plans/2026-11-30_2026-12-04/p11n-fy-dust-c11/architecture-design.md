# P11n — Test map `fy_dust_c11` on the dev install: architecture design

- **Task:** P11n (`plans/2026-11-30_2026-12-04/p11n-fy-dust-c11/`). **There is no `description.txt` yet.** The architect
  does not write it. The product-owner (or the human) creates it from the draft in §9.
- **Feature ID:** proposed F11.14 (P11m uses F11.13).
- **Depends on:** nothing new. It uses the merged `scripts\import-dev-assets.bat` (P11c/P11i), `scripts\smoke-map.bat`
  and `scripts\maps\logcheck.py` (P5). **`hl` only, no fork change, no gitlink bump.** Branch `features/p11n-fy-dust-c11`.
  **Blocks:** P11o (the AWP is tested on this map). Both tasks edit `import-dev-assets.bat`, so they run in order.
- **Status:** **ready** (approved by the human on 2026-11-29, relayed by the coordinator; OQ-N1..N4 accepted at their
  defaults, §10). No existing test changes. It waits only for the `description.txt` (product-owner, from §9).
- **Requirement (the human, relayed by the coordinator, 2026-11-29):** bring `fy_dust_c11` from
  `C:\Users\Techbank Software\Downloads\fy_dust_c11` into the game and use it to test the AWP. Missing resources may be
  copied from `C:\Games\Counter-Strike Half-Life Edition`, to the dev install only, never committed.
- **Author:** architect agent, 2026-11-29. No production code was written. The download and the CS install were read
  only: a read-only BSP/WAD reader (Node, run from the session scratch folder, never from the download) dumped the
  header, the entity lump and the texture directory.

## 1. Goal

Make `scripts\run.bat x64 +map fy_dust_c11` load a fully textured, correctly lit and skied `fy_dust_c11` in single
player and on a listen server, with every non-TF file copied hash-checked into `dist\` only.

## 2. Findings (read-only, 2026-11-29)

### 2.1 The download

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `fy_dust_c11.bsp` | 741 272 | `fe851c5ce394084cb30449a6bbc8aa2740db1a2d8d26fc66bc8d0b5fe66998ab` | BSP v30 (GoldSrc); lighting and visibility lumps present |
| `fy_dust_c11.log` | 311 | — | **not a compile log**: an author note ("Map CS 1.6 created by: Pegelistul", 09/02/2026, objectives text). It contains an e-mail and a Steam ID; it is **not imported** and its personal data is not copied anywhere |

No licence and no readme. Like the weapon downloads, it is personal-use, dev-install only.

### 2.2 What the map needs

- **Worldspawn:** `wad` = `\cs\cstrike\cstrike.wad;\cs\cstrike\cs_dust.wad;\cs\valve\halflife.wad`, `skyname` = `blue`,
  `MaxRange` 6500, `mapversion` 220.
- **Textures:** 7 miptex, **all external** (none embedded): `-0csSandWall`, `-1csSandWall`, `SandCCrete`, `SandTrim`,
  `aaatrigger`, `clip`, `sky`.

| Texture(s) | Found in | Available to TF today? |
|---|---|---|
| `-0csSandWall`, `-1csSandWall`, `SandCCrete`, `SandTrim` | CS `cstrike\cs_dust.wad` (28 lumps) | **no** → import |
| `aaatrigger`, `clip`, `sky` | `halflife.wad` (in `D:\Games\valve`, identical hash to the CS copy) | **yes**, via `-rodir %HL_ROOT%` (`run.bat:30`); never drawn anyway |
| — | CS `cstrike\cstrike.wad` | listed by the map but **no texture is used from it** → not imported (OQ-N1) |

  The engine looks WADs up by file name in the search path, so the absolute `\cs\...` paths in the map are harmless.
- **Sky `blue`:** `gfx\env\blue{bk,dn,ft,lf,rt,up}.tga` exist only in CS `cstrike\gfx\env\` (not in `D:\Games\valve`) →
  import the six files.
- **Entities (137):** `worldspawn` 1, `info_player_start` 18, `info_player_deathmatch` 18, `light` 26,
  `light_environment` 1, `func_ladder` 4, `func_illusionary` 4, **`armoury_entity` 64**, **`info_map_parameters` 1**.
  - `func_ladder`, `func_illusionary`, `light_environment` and both spawn classes exist in the fork
    (`server/entities/func_ladder.cpp:18`, `func_illusionary.cpp:18`, `server/lights.cpp:275`). 18 SP and 18 MP spawns.
  - `armoury_entity` (CS weapon pick-ups) and `info_map_parameters` (CS buy rules) do not exist in TF. The engine
    frees them with its normal "no spawn function" developer message. No `Host_Error`, and `logcheck.py` does not flag
    it. Items placed: 1, 2, 3, 4 (12 ×), 5, 6 (13 ×), 7, 10 (4 ×, which is `ARMOURY_AWP`), 11, 12, 13, 15 (6 ×). OQ-N2.
- **No model, sprite or sound is referenced by the entity lump** (no `model`/`message`/`noise` file paths other than the
  inline brush models `*1`..`*8`).
- The map has 26 `light` entities, so `logcheck.py`'s required "N world lights" line is expected.

## 3. Design

### 3.1 Install layout (all under `dist\x64\tactical-force\`, git-ignored)

| Destination | Source | SHA-256 |
|---|---|---|
| `maps\fy_dust_c11.bsp` | `%TF_MAP_FY_DUST_DIR%\fy_dust_c11.bsp` | `fe851c5ce394084cb30449a6bbc8aa2740db1a2d8d26fc66bc8d0b5fe66998ab` |
| `cs_dust.wad` (game-dir root, where the engine searches WADs) | `%CS%\cs_dust.wad` | `f6f5b83318d5445a0c44b1c783dfcb04dba568e5670c9271cf1f93071787fa19` |
| `gfx\env\bluebk.tga` | `%CS%\gfx\env\bluebk.tga` | `7010077572958f1dde891e9bc610b871ecaee03a61091efe7f76ea1b96403542` |
| `gfx\env\bluedn.tga` | `%CS%\gfx\env\bluedn.tga` | `7ff8e3cefd6533b519f54647109b406cadb39488dfbd2ba0761223cb7eb15014` |
| `gfx\env\blueft.tga` | `%CS%\gfx\env\blueft.tga` | `28dcfda74548cd8483c74f0c1c89ebd0bdff71c90910d92f44a8ef8a80d7107e` |
| `gfx\env\bluelf.tga` | `%CS%\gfx\env\bluelf.tga` | `bebcbb243a31a4be1165c7279f2de6c0271c20d448a5f8bad8d9178f04ebd20c` |
| `gfx\env\bluert.tga` | `%CS%\gfx\env\bluert.tga` | `65011f382aba0b59a926bae42de4e287b84c7e015033bcd3e06e28a54681861a` |
| `gfx\env\blueup.tga` | `%CS%\gfx\env\blueup.tga` | `7feade919622dca601b48cf9f4ae22f22f17c8cbd5c3ab4784c56c98741a7c58` |

`%CS%` is the script's existing `%CS_ROOT%\cstrike`. Map and sky files keep their original names: the asset-name
convention covers weapons and ammo only, and the map's `skyname` and `wad` keys require these names.

### 3.2 `scripts\import-dev-assets.bat` (extended)

- A new section "Test map fy_dust_c11 (P11n)" with the 8 rows above, through the existing hash-checked `:row` routine
  (unchanged). The total goes from 28 to **36** files: the summary line (`%COPIED% of 36`), the usage text, the comment
  header and the exit-code comment are updated.
- New optional env var `TF_MAP_FY_DUST_DIR` (§5). The download folder is only read: never written, renamed or deleted,
  and nothing in it is executed.
- The "no two rows share a destination" rule still holds (8 new, distinct destinations).
- **Not affected:** the P11k/P11l scanner (`scripts/assets/hl_unused_assets.py:446-468`) reads only `%HL_ROOT%`, `%HLV%`
  and `%AMMO%` rows; these rows read `%CS%` and the download, so they are ignored there. WADs, `gfx/` and `maps/` are
  never cleanup candidates (`hl-asset-scope.txt:9-10`), so `halflife.wad` stays in `D:\Games\valve`.

### 3.3 Other `hl` changes

- `scripts\run.bat`: one more advisory line in the existing dev-asset checks: if `maps\fy_dust_c11.bsp` is missing,
  print `NOTE: fy_dust_c11 not imported (see scripts\import-dev-assets.bat)`. Only a note: the other maps do not need it.
- `.gitignore` (defensive, so a copy under `content/` can never be committed):
  `/content/tactical-force/maps/fy_*.bsp`, `/content/tactical-force/*.wad`, `/content/tactical-force/gfx/env/`.
  `content/tactical-force/gfx/flashlight.dds` stays tracked (it is not under `gfx/env/`).
- `README.md`: the map, how to import it, and the new env-var row.
- **No change** to `smoke-map.bat` or `logcheck.py`. `smoke-map.bat` already accepts any map that exists in `maps\`
  (its "not built" message only names `build-maps.bat`, which is acceptable).

## 4. Database / API changes

- **Database changes:** none.
- **API changes:** none (no HTTP API; no network change).

## 5. Environment variables (read only by `scripts\import-dev-assets.bat`)

| Name | Purpose | Required | Default | Example | Bound / validated |
|---|---|---|---|---|---|
| `TF_MAP_FY_DUST_DIR` (new) | the folder holding the downloaded `fy_dust_c11.bsp` | optional | `%USERPROFILE%\Downloads\fy_dust_c11` | `D:\assets\maps\fy_dust_c11` | missing file → row skipped, exit 7; per-file SHA-256 |
| `CS_ROOT` (existing) | the CS install; `cstrike\cs_dust.wad` and `cstrike\gfx\env\blue*.tga` are read | optional | `C:\Games\Counter-Strike Half-Life Edition` | — | unchanged |

None is a secret.

## 6. Contract

- After a successful import, the dev install contains exactly the 8 files of §3.1 in addition to P11c/P11i's 28.
- `scripts\import-dev-assets.bat` exit codes are unchanged: 0 all copied, 1 usage, 6 hash mismatch (skipped),
  7 source missing (skipped).
- `+map fy_dust_c11` must never `Host_Error`, also when the import was not run (the engine then reports a missing map,
  as for any unknown map name).

## 7. Files to create / change (`hl`, branch `features/p11n-fy-dust-c11`)

| Path | Change |
|---|---|
| `scripts/import-dev-assets.bat` | the 8 rows, env default, counts and comments |
| `scripts/run.bat` | the advisory note |
| `.gitignore` | three defensive patterns |
| `README.md` | the map and `TF_MAP_FY_DUST_DIR` |
| `plans/2026-11-30_2026-12-04/p11n-fy-dust-c11/evidence/` | the logs below |

## 8. Tests to define

There is no automated test suite; this task's tests are the import run plus logged smoke runs. Screenshots go to
`.tools\p11n\` (not committed); logs go to `evidence/`.

**Existing tests that must change:** none.

| ID | Run | Pass condition |
|---|---|---|
| N1 | `scripts\import-dev-assets.bat x64`, twice | `36 of 36 files copied`, exit 0 both times. The download folder and the CS install are unchanged (listing and hashes before and after) |
| N2 | change one byte in a **copy** of the BSP, point `TF_MAP_FY_DUST_DIR` at it | `HASH MISMATCH, skipped`, exit 6, the installed BSP unchanged |
| N3 | `TF_MAP_FY_DUST_DIR` at an empty folder | `MISSING source`, exit 7; the other 35 rows still copied |
| N4 | `scripts\smoke-map.bat fy_dust_c11 60` | exit 0 (`logcheck.py`: no `Host_Error`, `Spawn Server: fy_dust_c11`, the world-lights line) |
| N5 | `run.bat x64 +map fy_dust_c11`, `developer 2`, look around | walls show the sand textures (no checkerboard: no "Unable to find ... .mip" for the four `cs_dust` textures); the blue sky is drawn; the console shows the "no spawn function" messages for `armoury_entity` / `info_map_parameters` only (OQ-N2); screenshot |
| N6 | listen server `+maxplayers 4 +map fy_dust_c11`, second client joins (as in P11c E9) | both spawn on `info_player_deathmatch`, can see and shoot each other; no `Host_Error` in either log (`logcheck.py engine --map fy_dust_c11`, client mode for the second log) |
| N7 | climb one ladder (SP) | `func_ladder` works |
| N8 | rename `dist\x64\tactical-force\cs_dust.wad` away and load the map | no `Host_Error`; missing-texture messages only; `run.bat` still starts. Restore afterwards |

## 9. Proposed `description.txt` (for the product-owner / human to create)

Title: P11n — fy_dust_c11 test map on the dev install.
User story: as the developer/tester, I can load `fy_dust_c11` in single player and multiplayer, so the AWP (P11o) can
be tested on a map with long sight lines.
Acceptance criteria:
1. `scripts\import-dev-assets.bat` copies `fy_dust_c11.bsp`, `cs_dust.wad` and the six `blue` sky images into the dev
   install, hash-checked; nothing from the download or the CS install is committed.
2. `scripts\run.bat x64 +map fy_dust_c11` loads the map with all wall textures and the sky, in SP and on a listen server
   with a second client, with no `Host_Error`.
3. The CS-only entities in the map (`armoury_entity`, `info_map_parameters`) are ignored without errors.
4. Without the import, the game still starts.

## 10. Open questions (all resolved 2026-11-29: the human accepted every default)

- **OQ-N1 — `cstrike.wad`:** **Resolved (2026-11-29): default accepted.** default **not imported**. The map lists it but uses none of its 123 textures, so a copy
  only removes a harmless "missing WAD" developer message. Alternative: import it too (2.6 MB, one more row).
- **OQ-N2 — CS weapon pick-ups (`armoury_entity`, 64 on this map, 4 of them AWPs):** **Resolved (2026-11-29): default accepted.** default **ignored** (as any unknown
  CS entity); the AWP is given with `give awp` in P11o. Alternative: a later task adds a small, data-driven
  `armoury_entity` that spawns the TF weapon for the CS items TF has (today only item 10 → `weapon_awp`) and removes
  the rest. That is a separate feature, not part of this task.
- **OQ-N3 — Map location:** **Resolved (2026-11-29): default accepted.** default the dev install only (`dist\x64\tactical-force\maps\`), like every third-party
  asset. Alternative: none recommended (committing a third-party BSP is against the project rules).
- **OQ-N4 — The `.log` note file:** **Resolved (2026-11-29): default accepted.** default not copied (it is an author note with personal contact data, not a game
  file).
