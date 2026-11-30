# P14a — test map de_dust2_cz and its SyPB waypoint file: architecture design

- **Task:** P14a (`plans/2026-11-30_2026-12-04/p14a-de-dust2-cz-map/`). Given directly by the human (relayed by the coordinator,
  2026-12-01). No product-owner pass; `description.txt` is a DRAFT (P13i / P13o / P13p / P13q precedent).
- **Feature ID:** none yet (suggested F14.1).
- **Depends on:** P11n (map rows in `scripts/import-dev-assets.bat`), P11l (Half-Life base read from `%HL_ROOT%\valve` through
  `-rodir`). **No fork change**; hl branch `features/p14a-de-dust2-cz-map`. Can run in parallel with P14b.
- **Status:** **APPROVED 2026-12-01, READY for the developer.** Every question is decided: Q2 by the human (import CS
  `decals.wad`), Q1, Q3, Q4, Q5 approved at their defaults. Changed in the last round: the waypoint destination is `maps\de_dust2_cz.pwf`
  (P14b Q2). No existing test changes.
- **Author:** architect agent, 2026-12-01. No production code. Sources inspected (read only): the Counter Strike RED `cstrike`
  folder, `C:\Games\Counter-Strike Half-Life Edition`, `D:\Games\valve`, `dist\x64\tactical-force`, `github.com/CCNHsK-Dev/SyPB`
  (commit `4c364fb`, 2025-12-18) and `github.com/CCNHsK-Dev/SyPB_Waypoint` (branch `main`).

## 0. Questions (all decided by the human on 2026-12-01; a row without a DECIDED / APPROVED / CHANGED note was approved at its default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | The SyPB waypoint file: import it (like the map, never committed) or commit it? It is third-party data under Apache-2.0 (SyPB_Waypoint repository), with no Valve content. | **Import** it through `import-dev-assets.bat` from `%USERPROFILE%\Downloads\de_dust2_cz.pwf` (you already downloaded it; its SHA-256 matches the GitHub file). The project rule is that third-party assets are never committed, and the file is useless without the map, which is never committed. Option: commit it under `content/tactical-force/data/nav/` with an Apache-2.0 notice. |
| Q2 | Bombsite decals `{siteA` / `{siteB` exist only in Counter-Strike's `cstrike\decals.wad`; the arrow decals (`{arrow2cblack`, `{turn1bblack`, ...) exist in no `decals.wad` we have. Import CS `decals.wad`? | **DECIDED (human, 2026-12-01): import it.** The human accepts that a game-folder `decals.wad` replaces the Half-Life one on every map. Checked: the CS `decals.wad` (225 decals) contains **all 222 names** of the Half-Life one plus `{siteA`, `{siteB`, `{hrpoint`, so no decal the game uses goes missing (the images of shared names may differ slightly). The arrow / turn decals stay missing (in no `decals.wad`; one warning each, accepted). |
| Q3 | `czritual_standard.wad` is named in the map's `wad` key but supplies none of the 48 textures. Import it anyway? | **Yes** (3.3 MB): the map loads with no WAD warning and the import matches what the map declares. |
| Q4 | Detail textures (`de_dust2_cz_detail.txt`, `gfx/detail/dt_*.tga`) and the CZ bot file (`de_dust2_cz.nav`), the overview (`overviews/de_dust2_cz.*`) and the briefing (`maps/de_dust2_cz.txt`). | **Not imported.** The detail TGAs are not in the CS RED folder; the minimap is generated from the BSP (P9); the `.nav` is the Condition Zero bot format, not used (SyPB waypoints are used instead). |
| Q5 | Map rows all-or-nothing (as the weapons), or file by file (as fy_dust_c11)? | **All-or-nothing** (13 map files; the decal WAD and the waypoint are separate units): a half-imported map (BSP without its WAD) is worse than none. |

## 1. Goal

`scripts\import-dev-assets.bat` puts `de_dust2_cz` and everything it needs to load and play into a dev install, and the SyPB
waypoint file for it next to the map at `maps\de_dust2_cz.pwf`, with no committed Valve or third-party content.

## 2. Findings

### 2.1 The map (`cstrike\maps\de_dust2_cz.bsp`, 3 855 112 bytes, SHA-256 `06e1246e…0f2f0c`)

- BSP version 30 (GoldSrc). `mapversion 220`, `skyname dust`, `MaxRange 8192`.
- `wad` key: `czde_dust.wad; czritual_standard.wad; halflife.wad` (network paths; the engine keeps the file names only).
- **48 textures, all external** (no embedded miptex). 45 are in `czde_dust.wad` (CS RED `cstrike` folder), 3
  (`+0~fifties_lgt2`, `+a~fifties_lgt2`, `generic011`) in `halflife.wad`, which every dev install already reads from
  `D:\Games\valve` through `-rodir`. None comes from `czritual_standard.wad`.
- Entities: `info_player_start` 20, `info_player_deathmatch` 20, `func_breakable` 10 (bomb-target crates, `spawnflags 1` only
  trigger, `gibmodel models/mil_crategibs.mdl`, material 2 metal), `func_bomb_target` 2, `func_buyzone` 2, `func_illusionary` 31,
  `func_wall` 16, `cycler_sprite` 15 (studio props), `infodecal` 24, `trigger_camera` 3, `info_target` 3, `light_environment` 1,
  `light` 1. No `ambient_generic`, no doors, no ladders, no water.
- Studio props (`cycler_sprite`): `models/props/du_awn128x208.mdl`, `du_awn212x208.mdl`, `du_awn236x208.mdl`, `du_barl2.mdl`
  (single files, textures inside, no `T.mdl`, no sequence groups). Only in the CS RED folder (Condition Zero content).
- `models/mil_crategibs.mdl` and the metal debris sounds (`sound/debris/metal*.wav`, `bustmetal*.wav`) are in `D:\Games\valve`
  (kept by the minimal base, P11l).
- Sky `gfx/env/dust{up,dn,lf,rt,ft,bk}.tga`: only in the CS RED folder (the CS 1.6 install has no `dust` sky).
- Decals: `{target2` is in the Half-Life `decals.wad`; `{siteA`, `{siteB` only in CS `cstrike\decals.wad`; the arrow / turn decals
  in no `decals.wad`. The CS `decals.wad` (`C:\Games\Counter-Strike Half-Life Edition\cstrike`, 960 012 bytes) is a superset of the
  Half-Life one (all 222 names, plus `{siteA`, `{siteB`, `{hrpoint`); it is imported (Q2, decided).
- Fork support: `func_bomb_target` is a TF marker (P9), `info_target`, `trigger_camera`, `func_breakable`, `cycler_sprite`,
  `infodecal`, `light_environment` exist. **`func_buyzone` has no class**: the engine logs "no spawn function" once per brush and
  frees it (an invisible trigger; harmless, accepted, as on fy_dust_c11).

### 2.2 The SyPB waypoint file

- The SyPB code repository (`CCNHsK-Dev/SyPB`, GPL-3.0) ships **no waypoint**. The bot downloads them from the separate
  repository `CCNHsK-Dev/SyPB_Waypoint` (Apache-2.0, 6 664 files): `waypoint.cpp:1202` builds
  `https://github.com/CCNHsK-Dev/SyPB_Waypoint/raw/main/Waypoints/%s.pwf`.
- **`Waypoints/de_dust2_cz.pwf` exists** (97 388 bytes, last changed 2023-01-29, commit `d721e42`). SHA-256
  `67888927203d89357ffddae28f33507b508a0aff5abc68c30d2052c5957bcb70`, identical to `%USERPROFILE%\Downloads\de_dust2_cz.pwf`.
- Parsed (architect's scratch reader, format in P14b section 2.1): magic `PODWAY!`, version 7, **477 waypoints**, map name
  `de_dust2_cz`, author `official waypoint file`; size = 80 + 477 x 204 exactly. Flags: crouch 35, crossing 40, camp 29, goal 5,
  CT 6, T 5; **no ladder, no lift**. 2 709 links, **23 jump links**. Strongly connected: 474 of 477 nodes in one component; **with
  jump links and crouch nodes removed (a walk-only NPC, P14c) 419 of 442 nodes stay in one component**, so a foot-only NPC reaches
  almost the whole map.

## 3. Database / API / environment

- Database: none. API: none.
- **Environment variable (new, optional), read by `scripts\import-dev-assets.bat` only:**

| Name | Purpose | Required | Default | Example |
|---|---|---|---|---|
| `TF_MAP_DUST2CZ_DIR` | the Counter Strike RED `cstrike` folder that holds `maps\de_dust2_cz.bsp`, the WADs, `gfx\env` and `models\props` | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike` | `D:\cs-red\cstrike` |
| `TF_NAV_WAYPOINT_DIR` | the folder holding downloaded SyPB `.pwf` files | optional | `%USERPROFILE%\Downloads` | `D:\downloads\SyPB_Waypoint\Waypoints` |

  Both are documented in the script header with the others; the script never writes to them (existing rule).

## 4. Design

### 4.1 Rows (new block "---- Test map de_dust2_cz (P14a)" in `import-dev-assets.bat`)

Original names are kept (the map's `wad` and `skyname` keys and the props' entity keys require them). All 13 files are first
verified with `:check`; only when all match are they copied with `:row` (the M3 / FAMAS all-or-nothing pattern, flag `D2OK`).

| Source (under `%TF_MAP_DUST2CZ_DIR%` unless noted) | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|
| `maps\de_dust2_cz.bsp` | `maps\de_dust2_cz.bsp` | `06e1246e6481387fa996630c294fd2598986c5de832361081c4fc703b00f2f0c` |
| `czde_dust.wad` | `czde_dust.wad` | `998663bb87745509fdad6b3351d5d826f4014035190f1b5b7e7aaeb6ed48cccb` |
| `czritual_standard.wad` (Q3) | `czritual_standard.wad` | `9b9f86fea7d4a533c17c0b36989150c266d0b61f1e543eded3cf420aa8a9a0f1` |
| `gfx\env\dustUP.tga` | `gfx\env\dustUP.tga` | `c5d1a0fb396d0ffc25ac4952d4edca54804b6391bb599a2b399dffefc9eb95df` |
| `gfx\env\dustDN.tga` | `gfx\env\dustDN.tga` | `fbeea2b37b440aa44a8a000416067ec25c40f3382f858a6b2ae8625a98e8e4da` |
| `gfx\env\dustLF.tga` | `gfx\env\dustLF.tga` | `37907cc65755c0400fb1a9a1bf7613a57bb42fe52544295ce0de6b38c0a0de0c` |
| `gfx\env\dustRT.tga` | `gfx\env\dustRT.tga` | `af83aecc911d9828c447a444e4f542f62f74705f470d2c140b3044985b4f82df` |
| `gfx\env\dustFT.tga` | `gfx\env\dustFT.tga` | `a4472e9d849f67c9703baa146c2617583a476a38c434673ff2d2fbbba4eeb851` |
| `gfx\env\dustBK.tga` | `gfx\env\dustBK.tga` | `9fd47eac51e4c41dfaf7a4b40cdfc45724325a8ca424e5020f952d128aee1be7` |
| `models\props\du_awn128x208.mdl` | same path | `d47bcdcc5198cc1c8426ec107671d768f288d64eb84489c143891a1e21180f1c` |
| `models\props\du_awn212x208.mdl` | same path | `c658b9186f1b04de7f5eefbef46eaec8c27659db8d7c7715d838d01397f1ee7b` |
| `models\props\du_awn236x208.mdl` | same path | `e125ab86dd2e3e35da130836e46232c0f30fd3ab30766de7c5344b4e2421d951` |
| `models\props\du_barl2.mdl` | same path | `31ba8066a868966bde9959b5be4bd79170147761445da5ff4a6ccd2d19d39f59` |
| `%TF_NAV_WAYPOINT_DIR%\de_dust2_cz.pwf` | `maps\de_dust2_cz.pwf` (P14b Q2, changed 2026-12-01) | `67888927203d89357ffddae28f33507b508a0aff5abc68c30d2052c5957bcb70` |
| `%CS%\decals.wad` (`%CS_ROOT%\cstrike`, the existing CS install variable; Q2) | `decals.wad` | `c9e852b60197177f1e6f54992c3f0e886425ab6e6cafe9f1b1e5e6b3bf80850c` |

(15 rows: 13 map files, the waypoint and the CS decal WAD. The waypoint row and the decal row are each their own unit so a missing
download does not block the map. The decal row is global: it changes the decals of every map in the dev install, as the human
accepted.) The developer re-computes every hash with `certutil` before pinning (the table was computed with `sha256sum`).

### 4.2 Script and runner

- `import-dev-assets.bat`: header line 2 lists `de_dust2_cz` and its waypoint; the env list gains the two variables; the exit-code
  line and the final `echo ... of N files` go from 157 to **172**; a group comment states what is not imported and why (Q4) and that `decals.wad` replaces the Half-Life one
  on every map (Q2).
- `run.bat`: one more `NOTE` line, `if not exist ...\maps\de_dust2_cz.bsp echo NOTE: de_dust2_cz not imported (see scripts\import-dev-assets.bat)`.
- The waypoint sits next to its map (P14b Q2, changed by the human 2026-12-01). P14b reads `maps/<map>.pwf` through the engine file system (game folder
  first, then the `valve` base), so a waypoint can also be dropped there by hand for other maps.

### 4.3 Not changed

- No fork change, no FGD change (no weapon), no `gameinfo.txt` change (`sp_entity info_player_start`, `mp_entity
  info_player_deathmatch` stay), no `mapcycle`.

## 5. Contract

- Destination paths above are the contract P14b relies on: `maps/<mapname>.pwf`, the map name in lower case as the engine
  reports it (`STRING( gpGlobals->mapname )`).

## 6. Files to create / change

| File | Change |
|---|---|
| `scripts/import-dev-assets.bat` | new env vars, 15 rows (map group all-or-nothing, waypoint row, decal row), header, counts (157 -> 172) |
| `scripts/run.bat` | NOTE line for `de_dust2_cz` |
| `README.md` | the imported-assets paragraph names `de_dust2_cz` and its `maps\de_dust2_cz.pwf` waypoint |
| `plans/2026-11-30_2026-12-04/p14a-de-dust2-cz-map/evidence/` | logs, screenshots (small, per the rule on large screenshots) |

## 7. Tests

There is no automated suite; the evidence is logged.

1. `scripts\import-dev-assets.bat x64` twice: exit 0, `172 of 172`; with the waypoint file renamed: exit 7, the map still copied.
2. Offline: `python scripts\maps\bspcheck.py dist\x64\tactical-force\maps\de_dust2_cz.bsp --expect-entity info_player_start=20
   --expect-entity info_player_deathmatch=20` exits 0.
3. Single-player `scripts\run.bat x64 +map de_dust2_cz`: `scripts\maps\logcheck.py` on the engine log finds no `Host_Error`; the
   log has no `missing` / `couldn't load` line for a world texture, the sky or a prop model. Expected and listed: one line per
   missing arrow / turn decal, the `func_buyzone` spawn lines. Screenshots: long A, B site (props), the sky.
4. Listen server `+maxplayers 4 +map de_dust2_cz` plus a second client: both spawn, move, `give mp7`, shoot; no `Host_Error`.
5. Existing tests that must change: **none**.

## 8. Risks

- The BSP is 3.8 MB with `MaxRange 8192`: the P9 minimap bakes a larger area than fy_dust_c11 (check the bake time in the log).
- PrimeXT renders GoldSrc v30 maps with WAD textures (fy_dust_c11 proves it); no lightmap rebuild is needed.

## 9. Done when

All 15 rows import with pinned hashes; the bombsite decals `{siteA` / `{siteB` are drawn (screenshot); single-player and listen-server smoke runs logged with no `Host_Error` and no missing world
texture, sky or prop; the cosmetic gaps listed; `run.bat` NOTE added; PR in `redplane/tactical-force` merged.
