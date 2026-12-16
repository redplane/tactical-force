# P15by.1 - Condition Zero maps with SyPB waypoints, de_crossfire removed, tf_ test maps only in the test build: architecture design

## Task

- **Folder:** `plans/2026-12-14_2026-12-18/p15by1-cz-waypoint-maps/`
- **Feature:** F15by.1 (the product-owner adds it to `features.md`; `description.txt` is an architect draft written at the coordinator's request, flagged for the product-owner).
- **Depends on:** none open. Builds on done work: **P14a** (de_dust2_cz import, `.pwf` next to the map), **P14g** (`build-maps.bat` publishes a `.pwf`), **P14e** (`BUILD_KIND.txt`, real vs test build), **P11k / P11l** (Half-Life clean-up tool, quarantine, groups), **P15ba.1** (as_oilrig from the CZ install, OQ-1.1: quarantined HL sounds are left out), **P15bk.1** (CSDM spawn files, already bulk-copied for most of these maps).
- **Repositories:** **hl only** (`features/p15by1-cz-waypoint-maps`). No PrimeXT change, no mainui change, no engine change, so no `tf-base-N` tag.
- **Status:** **READY once the human answers OQ-1 to OQ-5** (each has a default). No existing test changes (nothing is BLOCKED on that rule).

## Goal

Install every CZ map that SyPB ships a waypoint for (with its waypoint and the resources the CZ folder holds) through the import script, retire de_crossfire through the clean-up tool, and keep tf_ maps out of the real-game install.

## Findings (read-only, 2026-12-17)

| Item | Result |
|---|---|
| CZ maps | `C:\Games\Counter-Strike Condition Zero\cstrike\maps` holds **43 `.bsp`** (all BSP 30) plus `.nav`, briefings `.txt`, 20 `*_detail.txt`, `de_storm.res`, `default.res`. Seven `.nav` files have no `.bsp` (`$2000$`, `cs_assault_cz`, `cs_mansion`, `de_dust2_2x2`, `de_nuke_cz`, `fy_pool_day`, `fy_snow`): nothing to copy. The install has no `czero` folder (only `cstrike`, `cstrike_hd`, `valve`). |
| SyPB source | `github.com/CCNHsK-Dev/SyPB_Waypoint`, branch `main`, commit **`6d152c987f7abb19c56e9c3488c3c81e10a80b41`** (pushed 2024-07-12), licence **Apache-2.0**, folder `Waypoints/`, **6661** `.pwf` files (git tree API, not truncated; the contents API stops at 1000 entries). |
| Intersection | **All 43 CZ maps have a waypoint** (name match ignoring case, no duplicates). `de_crossfire` has none (only an unrelated `crossfire.pwf`). |
| Waypoints | All 43 downloaded to a scratch folder and checked: magic `PODWAY!`, version 7, node count 234 to 1023 (<= 1024), size = 80 + 204 x count, header map name = file name. `de_dust2_cz.pwf` and `as_oilrig.pwf` hash equal to the rows already pinned in `import-dev-assets.bat`. Total for the 41 new ones: 4.1 MB. |
| Already imported | `as_oilrig` (P15ba.1, CZ source) and `de_dust2_cz` (P14a, Counter Strike RED source): their CZ BSPs hash equal to the pinned rows. They stay in their blocks. |
| Textures | Every external texture of every map resolves (miptex lump parsed, then the map's own `wad` key order): CZ `cstrike\*.wad`, HL base `halflife.wad` / `liquids.wad` / `xeno.wad`, or a WAD an existing block installs (`cs_dust.wad`, `czde_dust.wad`, `czritual_standard.wad`, `tswad.wad`). Five maps embed all textures (`cs_siege`, `de_airstrip`, `de_aztec`, `de_inferno`, `de_survivor`; their wad keys name WADs that exist nowhere, which the engine only warns about). |
| WAD clash | CZ `cs_dust.wad` differs from the CS 1.6 one the fy_dust_c11 row installs; the installed one holds every texture `de_dust` / `de_dust2` need, so it is kept (dependency, not copied). `decals.wad` of CZ = the pinned CS 1.6 one. |
| Skies | 35 maps take their sky from CZ `gfx\env`, 3 from the HL base (`cliff`, `desert`, `dusk`), 1 from the de_dust2_cz block (`dust`). **4 skies exist nowhere in this install**: `winter_xbox` (cs_office_cz), `jungle` (de_aztec_cz), `night2` (de_inferno_cz), `london` (de_stadium_cz). Not in the Counter Strike RED download either. |
| Detail textures | No `gfx\detail` in the CZ install, so `*_detail.txt` are useless here (same as P14a Q4). |
| Entity resources | 139 model / sprite / sound files exist only in CZ `cstrike`; 5 come from the HL base (present); **36 are HL files in the P11k quarantine** (ambient sounds, `flare1/2.spr`, `glow03/04.spr`, `models/scientist.mdl`, `skeleton.mdl`, ...); **12 sounds exist nowhere** (CZ-only `ambience\fastline\*`, `forest_amb*`, `chainlink`, `waterfall4`, `mine_jungleamb_loop`, `downed\cough`). Studio companions found: e.g. `models\hostage.mdl` sequence groups, `*T.mdl` texture files (the orangeT.mdl lesson of P15ba.1). |
| Size | 41 new maps: about **306 unique files, 311 MB** from CZ `cstrike`, plus 41 waypoints (4.1 MB). |
| de_crossfire | `D:\Games\valve\maps\de_crossfire.bsp` + `de_crossfire.txt` ("Crossfire remaped by quemeaspen", a third-party CS map in the **HL base** folder; no import block or script ships it). The Create Server list shows it because the engine lists base-folder maps. HL overview files `D:\Games\valve\overviews\crossfire.{bmp,tga,txt}` exist (for the HL map `crossfire`, which is not installed). Mentions: `scripts\run.bat` usage line, `README.md` line 41. `tactical-force-cs.fgd` line 663 is a stock entity description ("as seen on the bunker door in Crossfire"), not a map reference. Plans' old evidence files are history (not edited). No game code names it. |
| tf_ maps | `content\tactical-force-src\maps\` holds 6 sources (`tf_armourytest`, `tf_breaktest` (+`.pwf`), `tf_eyetest`, `tf_flashtest`, `tf_grenadetest`, `tf_lighttest`). `scripts\build-maps.bat` copies each `.bsp` (and `.pwf`) **straight into `dist\x64\tactical-force\maps`**, whatever build kind is installed; `build-game.bat` does not touch maps. So today the real game carries them. The clean-up tool's "never a candidate" rule includes `maps/` (hard-coded in its scope), so de_crossfire cannot be retired with today's tool. |

## Selected maps (43; 41 new)

Source of truth: SyPB_Waypoint commit `6d152c98...`, folder `Waypoints/`; rule: a `.bsp` in `%TF_CZ_ROOT%\cstrike\maps` whose name (ignoring case) has `Waypoints/<name>.pwf`. "Gaps" = files the map names that this design does not install (left out, see D6 / OQ-2 / OQ-3).

| Map | Block | Nodes | pwf SHA-256 (16) | Sky (source) | WADs used | Gaps |
|---|---|---|---|---|---|---|
| as_oilrig | existing block | 487 | `190e134f2fe187fd` | blue (CZ) | halflife.wad, liquids.wad, tswad.wad | drips, rocket_groan1-3, wind2, apache/ap_rotor4 (HL, quarantined; P15ba.1 OQ-1.1) |
| cs_747 | new | 390 | `7291a2bdcaaa6978` | backalley (CZ) | cs_747.wad, cstrike.wad, halflife.wad | computalk2, jetflyby1, mechwhine, wind2, sprites/flare1 (HL, quarantined) |
| cs_assault | new | 1023 | `2677c21a49e06eea` | city1 (CZ) | cs_assault.wad, halflife.wad | - |
| cs_backalley | new | 378 | `1d96ebe5c29ef56f` | backalley (CZ) | cs_bdog.wad, halflife.wad | models/scientist, wind2, buttons/latchlocked2, flare1 (HL, quarantined) |
| cs_downed_cz | new | 347 | `b75a63a73c4cdf74` | tornsky (CZ) | czcs_downed.wad | chainlink, forest_amb1/2/6_verb, mine_jungleamb_loop, waterfall4, downed/cough (missing); waterfall2, xsmoke1 (HL, quarantined) |
| cs_estate | new | 404 | `a49343e6fda23ab9` | morningdew (CZ) | cs_bdog.wad, cstrike.wad, halflife.wad | cricket, deadsignal1, wren1 (HL, quarantined) |
| cs_havana | new | 400 | `0310e33f8643739b` | hav (CZ) | chateau.wad, cs_havana.wad, halflife.wad | glow03 (HL, quarantined) |
| cs_havana_cz | new | 360 | `98d9d73bae8a406b` | hav (CZ) | czcs_havana.wad | - |
| cs_italy | new | 429 | `04ab03d36ea6a80e` | green (CZ) | halflife.wad, itsitaly.wad | models/scientist, flare1 (HL, quarantined) |
| cs_italy_cz | new | 481 | `2916c9607a1a55c7` | green (CZ) | czcs_italy.wad | flare1 (HL, quarantined) |
| cs_militia | new | 605 | `0e630884a890542b` | cliff (HL base) | ajawad.wad, cstrike.wad, halflife.wad | models/scientist, drips (HL, quarantined) |
| cs_militia_cz | new | 378 | `4ebbac510a272398` | tornsky (CZ) | czcs_militia.wad | drips (HL, quarantined) |
| cs_office | new | 357 | `7ab7a7bea1997661` | office (CZ) | cs_bdog.wad, halflife.wad | tankidle2, wind2 (HL, quarantined) |
| cs_office_cz | new | 377 | `f4f96e8740aabd00` | **winter_xbox (missing)** | czcs_italy.wad, czcs_office.wad | sky |
| cs_siege | new | 559 | `96e15bb4c179bb87` | grnplsnt (CZ) | none (embedded) | drips, glow03 (HL, quarantined) |
| de_airstrip | new | 501 | `4cc5df16bdc2b01f` | tornsky (CZ) | none (embedded) | glow03 (HL, quarantined) |
| de_airstrip_cz | new | 536 | `38841cc379eb55c5` | tornsky (CZ) | czde_airstrip.wad | cricket (HL, quarantined) |
| de_aztec | new | 510 | `171c5cd967efdf99` | doom1 (CZ) | none (embedded) | models/abone_template1, models/skeleton (HL, quarantined) |
| de_aztec_cz | new | 534 | `72f8c982315b05ae` | **jungle (missing)** | czde_aztec.wad | sky; crickets (HL, quarantined) |
| de_cbble | new | 541 | `1ab0cb836c15379d` | green (CZ) | cs_cbble.wad, halflife.wad | - |
| de_cbble_cz | new | 631 | `743d888203a35c85` | green (CZ) | cs_cbble.wad, czritual_standard.wad, halflife.wad | - |
| de_chateau | new | 541 | `80bbcbcbe5cd0d89` | cx (CZ) | chateau.wad | xfireball3 (HL, quarantined) |
| de_chateau_cz | new | 382 | `199b9718f8ac6a5b` | cx (CZ) | czde_chateau.wad | xfireball3 (HL, quarantined) |
| de_dust | new | 542 | `3347e164951f5e23` | des (CZ) | cs_dust.wad (installed), halflife.wad | metalplategibs_green (HL, quarantined) |
| de_dust2 | new | 861 | `a90ff29a3d043528` | des (CZ) | cs_dust.wad (installed), halflife.wad | - |
| de_dust2_cz | existing block | 477 | `67888927203d8935` | dust (import block) | czde_dust.wad, halflife.wad | - |
| de_dust_cz | new | 522 | `4df669df49678819` | dust (de_dust2_cz block) | czde_dust.wad, czritual_standard.wad (installed), halflife.wad | metalplategibs_green (HL, quarantined) |
| de_fastline_cz | new | 307 | `ec9268e027597931` | morningdew (CZ) | czde_fastline.wad | ambience/fastline/* x5 (missing) |
| de_inferno | new | 494 | `7a1f08d821b75f25` | green (CZ) | none (embedded) | - |
| de_inferno_cz | new | 515 | `490f7973ce722fb4` | **night2 (missing)** | czde_chateau.wad, czde_inferno.wad, czritual_standard.wad | sky |
| de_nuke | new | 619 | `0196f2f0ddbd1be1` | desert (HL base) | cstrike.wad, halflife.wad | cricket, flare1 (HL, quarantined) |
| de_piranesi | new | 544 | `bed4a73fb67606a8` | cx (CZ) | de_piranesi.wad, halflife.wad | tankidle2 (HL, quarantined) |
| de_piranesi_cz | new | 579 | `5961777b8c9193ae` | cx (CZ) | czde_piranesi.wad | tankidle2 (HL, quarantined) |
| de_prodigy | new | 355 | `293e55f39a79e6d2` | dusk (HL base) | cstrike.wad, halflife.wad, prodigy.wad | industrial4, wind1 (HL, quarantined) |
| de_prodigy_cz | new | 294 | `8818fbb420ced2a9` | tornsky (CZ) | czde_prodigy.wad | industrial4, wind1 (HL, quarantined) |
| de_stadium_cz | new | 313 | `20418d4ee6622f8a` | **london (missing)** | czde_stadium_pi.wad | sky |
| de_storm | new | 490 | `49786603c5e5f886` | de_storm (CZ) | de_storm.wad | models/skeleton (HL, quarantined) |
| de_survivor | new | 631 | `abd94a3371d7b3a1` | snowlake_ (CZ) | none (embedded) | wind1, flare1 (HL, quarantined) |
| de_tides_cz | new | 234 | `4b26ff9081aeb018` | green (CZ) | czde_tides.wad | sprites/fire, yelflare2 (HL, quarantined) |
| de_torn | new | 480 | `1dbb0fb94683ed2f` | tornsky (CZ) | torntextures.wad | burning1, cricket, drips, jetflyby1, glow04, xffloor, xsmoke1, xssmke1 (HL, quarantined) |
| de_torn_cz | new | 699 | `0d2733808e7d2dd0` | tornsky (CZ) | torntextures.wad | same 8 as de_torn (HL, quarantined) |
| de_train | new | 605 | `2df51c7b319c76c3` | trainyard (CZ) | cs_bdog.wad, halflife.wad | boomer, flies, jetflyby1, tankidle1, wren1, flare1 (HL, quarantined) |
| de_vertigo | new | 428 | `7f9cac8bde562ba3` | tsccity_ (CZ) | cstrike.wad, de_vertigo.wad, halflife.wad | wind2, flare2 (HL, quarantined) |

**Excluded and why:** no CZ map is excluded by the waypoint rule (all 43 qualify). Not imported per map: `.nav` (CZ bot data; SyPB waypoints are used), briefings `maps\<map>.txt` (no briefing screen), `overviews\*` (the minimap is built from the BSP, P9), `*_detail.txt` (the detail textures are not in the install), `.res` (download lists, unused on a dev install). The seven `.nav`-only names have no map. Also not imported: `de_crossfire` (no waypoint, and the human asked to remove it).

## Decisions

| # | Decision | Source |
|---|---|---|
| D1 | **Selection is data, pinned:** the committed manifest records the SyPB commit SHA and the selected maps; the generator selects by the rule above from the git tree listing of that commit. A map whose `.bsp` is already pinned in `import-dev-assets.bat` (as_oilrig, de_dust2_cz) is excluded from the manifest (its block stays unchanged). | human rule; P14a / P15ba.1 blocks proven |
| D2 | **Manifest + Python installer, not 700 batch rows.** `scripts\assets\cz-maps.tsv` (names and SHA-256 only, no content) is generated once by `scripts\assets\cz_maps.py generate` and committed; `import-dev-assets.bat` calls `cz_maps.py install` through one `call :czmaps` line placed **after** the fy_dust_c11, de_dust2_cz and as_oilrig blocks and the decals.wad row (so dependency rows find their files). Python is already a dev requirement (`build-maps.bat`, `clean-hl-dev-install.bat`, `PYTHON` default the same); a missing Python skips the CZ block with one line and sets `MISSING` (the import still only warns in `build-game.bat`). The 359 count of pinned rows is unchanged; the CZ block prints its own totals (as the CSDM bulk copy does). | consistency with the pinned-row rule, maintainability |
| D3 | **All-or-nothing per map, waypoint included.** A map unit = its `.bsp`, its `.pwf`, and every `file` row it owns. All sources are checked (exists, SHA-256) before any copy; one failure skips that map with `CZ map <m> skipped: <reason>` and none of its files is copied. A file shared by several maps (a WAD, a sky) is copied when at least one map that needs it passes. Unlike P14a (waypoint a separate unit), the waypoint is part of the unit because the human's rule is "only maps with a waypoint". | human rule |
| D4 | **Never overwrite.** A destination that exists with the pinned hash counts as `present`; one that exists with a different hash is `kept` and reported (never replaced; covers fy_dust_c11-style hand edits and the CS 1.6 `cs_dust.wad`). A file another import block installs (pinned destination in `import-dev-assets.bat`) is a `dep` row: checked at the destination, never copied by this block; missing -> warning only. | memory "fy_dust_c11 is user-modified"; P15bk.1 D14 |
| D5 | **Waypoints come from a local folder, fetched once by an explicit command.** `TF_SYPB_WAYPOINT_DIR` (default `%USERPROFILE%\Downloads\SyPB_Waypoint`); `python -I scripts\assets\cz_maps.py fetch` downloads exactly the manifest's `.pwf` files from `https://raw.githubusercontent.com/CCNHsK-Dev/SyPB_Waypoint/<pinned commit>/Waypoints/<map>.pwf` into that folder (its own folder, data only, SHA-256 checked, a mismatch is deleted and reported). `install` never uses the network; a missing `.pwf` prints the fetch command. | security rules for downloads; offline import |
| D6 | **Gaps are recorded, not filled** (default of OQ-2 / OQ-3, same as P15ba.1 OQ-1.1): HL files in the P11k quarantine are not restored and CZ copies of HL files are not imported; CZ-only files absent from this install and the 4 missing skies are not substituted. The manifest lists them as `gap` rows (`quarantine` or `missing`) so the import prints a per-map gap count and the evidence knows what to look for. A map whose load Host_Errors because of a gap is a stop-and-ask (not silently dropped). | P15ba.1 OQ-1.1; memory "minimal valve install", "restore, never re-import" |
| D7 | **Resources from the BSP, bounded parsing.** The generator reads only: the BSP header and entity lump (wad key, skyname, every value ending in `.mdl` / `.spr` / `.wav`; `\` -> `/`, a leading `/` dropped, sound values prefixed `sound/`, values starting with `!` (sentences) and `*` (brush models) skipped), the miptex lump (external textures: `offsets[0] == 0`), WAD3 directories, and the studio header (`numtextures == 0` -> `<name>T.mdl`, `numseqgroups > 1` -> `<name>01.mdl` ...). Every offset and length is bounds-checked; a malformed file stops generation with its name. Destinations are allowed only under `maps/`, `gfx/env/`, `models/`, `sprites/`, `sound/` or as a root `*.wad`; `..`, drive letters and absolute paths are refused at generate and at install. | third-party data rule |
| D8 | **de_crossfire is retired through the P11k tool, not deleted.** New scope directive `retire <glob>` (inside a group): a matching file is a candidate even under a never-candidate folder (`maps/`) and even when something references it. New group `retired` in `hl-asset-scope.txt` with `retire maps/de_crossfire.bsp`, `retire maps/de_crossfire.txt` (and, per OQ-4, `retire overviews/crossfire.*`). New option `--only-group <name>` limits `--list` / `--apply` (and so the confirm token) to one group, so the human confirms just these files. `--apply` keeps its rule: it runs only with the human's `TF_CLEAN_CONFIRM` token; the files go to the quarantine with a manifest and `--restore-group retired` brings them back. | memory "minimal valve install" (removal always through the tool, never delete); human request |
| D9 | **tf_ maps: a test-map store outside dist.** Prefix rule: a map whose name starts with `tf_` (any case) is a test map. `build-maps.bat` copies a compiled tf_ `.bsp` / `.pwf` to `%ROOT%\.tools\testmaps\x64\maps\` and **also** to `dist\x64\tactical-force\maps\` only when `bin\BUILD_KIND.txt` says `test` (else it prints where the map is kept and that `build-game.bat x64 test` installs it). A non-tf_ map is published to dist as today. New `scripts\install-test-maps.bat <arch> <game|test>`, called by `build-game.bat` after the import: **game** = move every `maps\tf_*.*` of the install into the store (a move, so a map built before this change is never lost; same name in the store is replaced by the newer install copy), **test** = copy the store into the install. A failure exits `build-game.bat` with code 4. | human request; P14e kinds |
| D10 | Generated textures (`dist\...\textures`, 19 MB, our own procedural textures used by tf_ maps) and `gfx\env` from `build-maps.bat` are **not** gated (they are not maps and are ours); see OQ-5. | scope |
| D11 | Docs: `README.md` line 41 example -> `+map de_dust2` and "`tf_lighttest` (test build only)"; `scripts\run.bat` usage line -> `de_dust2`; `smoke-map.bat` "Map not built" message adds "a tf_ map is installed only by build-game.bat x64 test"; `docs\map-pipeline.md` gains the test-map store paragraph and the CZ map import paragraph; `import-dev-assets.bat` header lists the new env vars and the CZ block; `hl-asset-scope.txt` header documents `retire`. `tactical-force-cs.fgd` line 663 is left as is (stock entity text). | consistency |
| D12 | SP / MP: the maps, waypoints (SP NPC navigation and MP bots both read `maps\<map>.pwf`, TFNAV) and the tf_ rule are identical in both. Evidence covers both (bots are MP only, recorded exception). No game code changes. | CLAUDE.md SP/MP parity |

## Database changes

None.

## API changes

None (no network message, cvar or command in the game). New script CLIs (below) are dev tools.

## Environment variables

| Name | Purpose | Required | Default | Example | Read by | Binding / validation |
|---|---|---|---|---|---|---|
| `TF_CZ_ROOT` (existing) | CZ install; its `cstrike` folder is the source | optional | `C:\Games\Counter-Strike Condition Zero` | `E:\Games\CZ` | `import-dev-assets.bat` -> `cz_maps.py install --cz` | folder must exist, else every CZ map is `skipped (source missing)` |
| `TF_SYPB_WAYPOINT_DIR` (new) | folder of the downloaded SyPB `.pwf` files | optional | `%USERPROFILE%\Downloads\SyPB_Waypoint` | `D:\dl\sypb` | `import-dev-assets.bat` -> `install --waypoints`; the `fetch` command's `--dest` | read as data; each file SHA-256 checked |
| `PYTHON` (existing) | Python 3 | optional | `%LOCALAPPDATA%\Programs\Python\Python314\python.exe` | `C:\Python312\python.exe` | `import-dev-assets.bat` (`:czmaps`) | `--version` probe; missing -> block skipped, `MISSING=1` |

No secret is involved. Paths are passed as arguments (not secrets).

## Contracts

### `scripts\assets\cz-maps.tsv` (committed, generated)

UTF-8, LF, tab-separated, `#` comments. Header comments: `# generator`, `# sypb_repo CCNHsK-Dev/SyPB_Waypoint`, `# sypb_commit 6d152c987f7abb19c56e9c3488c3c81e10a80b41`, `# source TF_CZ_ROOT\cstrike`. Columns:

| Column | Values |
|---|---|
| `map` | lower-case map name (the unit) |
| `kind` | `file` (copied from the CZ folder), `pwf` (copied from the waypoint folder), `dep` (installed by another block: checked at the destination), `gap` (named by the map, not installed) |
| `path` | destination relative to the game folder, `/` separators, original case of the source file |
| `sha256` | 64 hex for `file` / `pwf` / `dep`; for `gap`: `quarantine` or `missing` |

A path may appear under several maps (shared WAD or sky) with the same hash (a disagreement is a generation error).

### `scripts\assets\cz_maps.py` (new, standard library only, run with `python -I`)

```
cz_maps.py generate --cz <cstrike> --hl-root <HL root> --quarantine <dir> --import-script <bat> --sypb-tree <tree.json | -> --sypb-commit <sha> --waypoints <dir> --out <tsv>
cz_maps.py fetch    --manifest <tsv> --dest <dir>
cz_maps.py install  --manifest <tsv> --cz <cstrike> --waypoints <dir> --dest <game dir>
cz_maps.py check    --manifest <tsv>            (well-formedness only; used by the tests and the developer)
```
Exit codes: 0 ok; 1 usage; 5 a root folder missing; 6 at least one hash mismatch (map skipped); 7 at least one source missing (map skipped); 8 manifest invalid; 9 generation refused (malformed BSP / WAD / MDL, unresolved texture, unsafe path, two hashes for one path).

Functions the tests call (signatures, not code):

```python
def read_entities(bsp_bytes: bytes) -> list[dict[str, str]]          # BSP 30 header + entity lump, bounds-checked; ValueError
def external_textures(bsp_bytes: bytes) -> list[str]                  # lower-case names with offsets[0] == 0
def wad_names(wad_bytes: bytes) -> set[str]                           # WAD3/WAD2 directory
def entity_resources(ents: list[dict]) -> set[str]                     # normalised mdl/spr/wav paths (D7 rules)
def studio_companions(mdl_bytes: bytes, rel: str) -> list[str]         # T.mdl and NN.mdl names
def check_pwf(pwf_bytes: bytes, map_name: str) -> int                  # node count; ValueError(reason) on magic/version/count/size/name
def select_maps(cz_maps: list[str], sypb_paths: list[str], pinned_maps: set[str]) -> list[str]
def pinned_destinations(import_script_text: str) -> set[str]           # destinations of :row / :repair / :convert lines, lower-case, '/' separators
def safe_dest(rel: str) -> bool                                        # D7 allowed roots
@dataclass class Row: map: str; kind: str; path: str; sha256: str
def write_manifest(rows, header: dict, path) / read_manifest(path) -> (header, rows)   # ValueError on any malformed row
def install(rows, cz_dir, waypoint_dir, dest_dir, out=print) -> InstallResult   # D3 / D4 semantics; never writes outside dest_dir
@dataclass class InstallResult: installed_maps: list; skipped: dict[str, str]; copied: int; present: int; kept: list; dep_missing: list; gaps: int; missing: bool; mismatch: bool
def fetch(rows, dest_dir, commit: str, opener=urllib.request.urlopen) -> int   # injectable opener for tests
```

Import output (one line per map plus a total), e.g. `CZ map cs_italy: installed (15 copied, 0 present, 2 gaps)` and `CZ maps: 41 of 41 installed, 306 files copied, 0 kept, 5 dependencies, 134 gaps (see scripts\assets\cz-maps.tsv)`.

### `import-dev-assets.bat` (changed)

- Header: `TF_SYPB_WAYPOINT_DIR`, the `PYTHON` line, the CZ block in the description and exit-code text ("the CZ maps are a manifest block, not counted in 359").
- After the decals.wad row: `call :czmaps`; new label `:czmaps` runs `"%PYTHON%" -I "%~dp0assets\cz_maps.py" install --manifest "%~dp0assets\cz-maps.tsv" --cz "%TF_CZ_ROOT%\cstrike" --waypoints "%TF_SYPB_WAYPOINT_DIR%" --dest "%DST%"`; exit 6 -> `MISMATCH=1`, 7 -> `MISSING=1`, 5 / 8 / other non-zero -> `MISSING=1` with a line.

### `hl_unused_assets.py` / `hl-asset-scope.txt` / `clean-hl-dev-install.bat` (changed)

- Scope grammar: `retire <glob>` (inside a group; outside a group -> `ValueError("retire outside a group")`). Retire globs are excluded from the never-candidate and reference filters; a retire file that does not exist is simply not listed.
- `build_list(..., only_group: str | None = None)` and `render_list` honour it; the confirm token is computed from the rendered (filtered) list, so a token from the full list does not apply a filtered one and vice versa.
- CLI: `--only-group <name>` (unknown -> exit 1). `clean-hl-dev-install.bat --list [group]` / `--apply [group]` pass it through; usage text updated.
- `hl-asset-scope.txt`: new last group `retired` with the D8 rows and a header line documenting `retire`.

### `scripts\install-test-maps.bat` (new) and `build-maps.bat` / `build-game.bat` (changed)

- `install-test-maps.bat [x64] game|test`: store `%ROOT%\.tools\testmaps\<arch>\maps`; game -> `move /y` every `dist\<arch>\tactical-force\maps\tf_*.*` into the store, print `test maps: N moved out of the real game`; test -> `copy /y` store `tf_*.*` into the install, print `test maps: N installed` (empty store -> `test maps: none built yet (scripts\build-maps.bat)`, exit 0). Exit 0 ok, 1 usage, 4 move/copy failed.
- `build-game.bat`: `call "%~dp0install-test-maps.bat" %ARCH% %KIND% || exit /b 4` after the import call, before writing `BUILD_KIND.txt`.
- `build-maps.bat` `:one`: tf_ -> store, plus dist when the installed kind is `test`; header comment updated.

## Tests to define

All Python tests: standard library `unittest`, throw-away temp folders only (never `D:\Games`, never the CZ install, never the network), run with `python -I -m unittest discover -s scripts\assets\tests`.

### New `scripts/assets/tests/test_cz_maps.py`

| Test | Covers |
|---|---|
| `test_read_entities_bsp30` / `_bad_version` / `_lump_out_of_range` | entity parsing; `ValueError` on a non-30 version and on an offset or length past the end |
| `test_external_textures` | `offsets[0] == 0` listed, embedded skipped, `-1` offsets skipped, bounds error -> `ValueError` |
| `test_wad_names_wad3_and_wad2` / `_not_a_wad` | directory read; empty set for another magic; truncated directory -> `ValueError` |
| `test_entity_resources_normalisation` | `\` -> `/`, leading `/` dropped, `.wav` gets `sound/`, `!SENTENCE` and `*12` skipped, case lowered for matching but original kept for the path |
| `test_studio_companions` | `numtextures 0` -> `T.mdl`; 3 seq groups -> `01`, `02`; normal model -> none; non-IDST -> none |
| `test_check_pwf_ok` / `_bad_magic` / `_bad_version` / `_count_zero` / `_count_over_1024` / `_size_mismatch` / `_name_mismatch` | each branch, `ValueError` with the reason |
| `test_select_maps_rule` | case-insensitive match; a map without a pwf excluded; a pinned map (as_oilrig) excluded; a pwf without a map ignored |
| `test_pinned_destinations` | parses `:row`, `:repair`, `:convert` destinations from a sample bat text; ignores `:check` and comments |
| `test_safe_dest` | allowed roots true; `..`, `C:/`, `/abs`, `bin/x.dll`, `maps/../x` false |
| `test_manifest_round_trip` / `_rejects_bad_rows` | header + rows; unknown kind, bad hash, unsafe path, two hashes for one path -> `ValueError` |
| `test_install_all_or_nothing` | one missing source in map A: no file of A copied, map B installed, shared WAD copied once (B needs it), `missing` true |
| `test_install_hash_mismatch` | mismatch -> map skipped, `mismatch` true, exit code 6 via `main` |
| `test_install_present_and_kept` | same-hash destination -> `present` (no write, mtime unchanged); different-hash destination -> `kept`, not overwritten |
| `test_install_dep_rows` | dep present -> ok; dep missing -> warning in `dep_missing`, map still installed |
| `test_install_missing_pwf_names_fetch` | message contains the `fetch` command; map skipped |
| `test_install_never_writes_outside_dest` | a crafted manifest path is refused before any copy (exit 8) |
| `test_install_idempotent` | second run copies 0, all present |
| `test_fetch_uses_pinned_commit_and_checks_hash` | fake opener: URL holds the commit; a wrong body is not left on disk and counts as failure |
| `test_main_exit_codes` | 0, 1 (usage), 5 (root missing), 6, 7, 8 |
| `test_committed_manifest_is_valid` | `scripts/assets/cz-maps.tsv` passes `check`; holds exactly the 41 new maps of this design, each with one `.bsp` `file` row and one `pwf` row; the sypb_commit header equals `6d152c98...`; no `as_oilrig` / `de_dust2_cz` unit; every path safe |

### `scripts/assets/tests/test_hl_unused_assets_v2.py` (extended; new tests only, no existing test changes)

| Test | Covers |
|---|---|
| `test_retire_under_maps_is_candidate` | a fake `valve/maps/de_crossfire.bsp` is listed under group `retired` although `maps/` is never a candidate |
| `test_retire_ignores_references` | listed even when a fake BSP references it |
| `test_retire_outside_group_is_error` | `load_scope` raises `ValueError` |
| `test_only_group_filters_list_and_token` | `--only-group retired` lists only the retired files; its token differs from the full list's; applying with the full token is refused (exit 8) |
| `test_only_group_unknown` | exit 1 |
| `test_apply_and_restore_retired` | `--apply --only-group retired` moves both files with a manifest; `--restore-group retired` puts them back byte for byte |

### Batch scripts (no unit harness in the repo): covered by the evidence runs E5 to E8 below, each branch named.

### Existing tests that must change

None. (Existing `test_hl_unused_assets*.py` and `scripts/maps/tests` stay as they are and must still pass.)

## Evidence plan (developer, worktree dist only; `TF_LOADOUT_DIR=<worktree>\.tools\loadout`; `TF_NO_MOUSE=1`; never the human's `dist\x64`; never `--apply` on `D:\Games` without the human's token)

| # | Run | Shows |
|---|---|---|
| E1 | `python -I -m unittest discover -s scripts\assets\tests` and `-s scripts\maps\tests` | all green |
| E2 | `cz_maps.py fetch` then `import-dev-assets.bat x64` (via `build-game.bat x64 test`) | `41 of 41 installed`; per-map lines; second import: 0 copied, all present; `fy_dust_c11.bsp` untouched (hash before = after) |
| E3 | test build, MP listen server `+maxplayers 4` with bots, each of the 41 new maps loaded once (one run per map or a `changelevel` cycle ending in `quit`), then `logcheck.py engine --map <m> --no-world-lights` per map | no `Host_Error`; `TFNAV load map=<m> result=ok` for every map; bots move (a few `TFBOT` lines) on a sample of 5 |
| E4 | test build, SP `+map de_dust2`, `+map cs_italy`, `+map de_torn_cz` | loads, `TFNAV ... result=ok`, NPC navigation unchanged |
| E5 | screenshots (1600x900): de_dust2, cs_italy_cz, de_aztec_cz (missing sky), de_stadium_cz (missing sky), de_torn (quarantined sprites) | textures and models visible; what a missing sky looks like (for OQ-2) |
| E6 | `build-game.bat x64` (real) on a worktree dist that holds tf_ maps | `test maps: N moved out of the real game`; `dir maps\tf_*` empty; store holds them; real build MP + SP smoke on de_dust2 (with a second client), console `map tf_lighttest` -> not found; Create Server (TDM, every map) list screenshot without tf_ maps |
| E7 | `build-game.bat x64 test` | `test maps: N installed`; `+map tf_lighttest` loads; the self-tests that use tf_flashtest / tf_breaktest run as before |
| E8 | `build-maps.bat -fast tf_lighttest` with the real build installed, then with the test build installed | first: store only + the message; second: store and dist; empty-store branch shown once on a fresh worktree |
| E9 | `clean-hl-dev-install.bat --list retired` against the real `D:\Games` (read-only) | exactly `maps/de_crossfire.bsp`, `maps/de_crossfire.txt` (+ overviews per OQ-4) and the token; the **human** runs `--apply retired`; afterwards the Create Server list has no de_crossfire (screenshot) |
| E10 | `git grep -i crossfire -- scripts README.md docs` | no hit (FGD stock text and old plan evidence excepted) |

## Files to create / change

| File | Change |
|---|---|
| `scripts/assets/cz_maps.py` | new (D2-D7) |
| `scripts/assets/cz-maps.tsv` | new, generated, committed (names and hashes only) |
| `scripts/assets/tests/test_cz_maps.py` | new |
| `scripts/assets/hl_unused_assets.py` | `retire` directive, `--only-group` |
| `scripts/assets/hl-asset-scope.txt` | group `retired`, header line |
| `scripts/assets/tests/test_hl_unused_assets_v2.py` | new tests (D8) |
| `scripts/clean-hl-dev-install.bat` | `[group]` argument for `--list` / `--apply`, usage |
| `scripts/import-dev-assets.bat` | header, `call :czmaps`, `:czmaps` label |
| `scripts/install-test-maps.bat` | new (D9) |
| `scripts/build-game.bat` | call `install-test-maps.bat` |
| `scripts/build-maps.bat` | tf_ maps to the store; dist only for the test kind |
| `scripts/run.bat`, `scripts/smoke-map.bat`, `README.md`, `docs/map-pipeline.md` | D11 text |
| `plans/2026-12-14_2026-12-18/p15by1-cz-waypoint-maps/implementation-plan.md`, `evidence/` | developer |

`.gitignore` already ignores `.tools/` and `dist/` (the store and the scratch downloads live there).

## Done when

Python tests green; the import installs 41 of 41 maps idempotently in a worktree dist; every new map loads in MP (bots) with `TFNAV ... result=ok` and no Host_Error, a sample in SP; the real build holds no tf_ map and the test build holds them all and its self-tests pass; `--list retired` shows the de_crossfire files and the human has applied it (or chosen to apply later); no committed third-party content; README / run.bat / docs updated; PR in `redplane/tactical-force` with the evidence.

## Open questions for the human

| # | Question | Default (architect) |
|---|---|---|
| OQ-1 | The CZ copies of as_oilrig and de_dust2_cz equal the installed ones. Leave their existing import blocks as they are? | Yes: unchanged; the new block covers the other 41. |
| OQ-2 | Four maps name skies this install does not have (cs_office_cz `winter_xbox`, de_aztec_cz `jungle`, de_inferno_cz `night2`, de_stadium_cz `london`; they ship in the real CZ `czero` folder). | Import the maps anyway and show the result (E5); if the sky looks wrong, a follow-up gets the real skies (you supply a folder) rather than faking them with another sky. |
| OQ-3 | 36 Half-Life files these maps name are in the P11k quarantine (ambient sounds, `flare1/2`, `glow03/04`, `scientist.mdl`, `skeleton.mdl`...), and 12 CZ-only sounds are absent. | Same as P15ba.1 OQ-1.1: leave them out (the maps load without them); restoring would grow the valve folder. If a map fails to load because of one, the developer stops and asks. |
| OQ-4 | Retire also `D:\Games\valve\overviews\crossfire.{bmp,tga,txt}` (the overview of the HL map `crossfire`, which is not installed)? | Yes, with de_crossfire.bsp / .txt in the same `retired` group (restorable). |
| OQ-5 | Gate the generated textures (`dist\...\textures`, 19 MB, our own) with the tf_ maps too? | No: they are not maps, they are ours; only maps are gated. |
| OQ-6 | Add one wiring line to `CLAUDE.md` and the three agent blocks: "tf_ maps are test-build only: build-maps.bat keeps them in `.tools\testmaps`, build-game.bat x64 test installs them, the real build removes them; CZ maps come from `scripts\assets\cz-maps.tsv`." | Yes, after your approval (agents never edit the wiring blocks unasked). |
| OQ-7 | You run `scripts\clean-hl-dev-install.bat --apply retired` with the token printed by `--list retired` (the tool's rule: the human confirms every move in `D:\Games`). | You run it after the PR merges; the developer shows the list. |
