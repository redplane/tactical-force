# P11n — fy_dust_c11 test map on the dev install: implementation plan

Status: PLAN, awaiting human approval. No code written yet.
Task folder: `plans/2026-11-30_2026-12-04/p11n-fy-dust-c11/`. Feature F11.14. Inputs: `description.txt`, `architecture-design.md`
(both approved 2026-11-29). Guidelines: none installed; follow CLAUDE.md and the neighbouring import rows.

## Verification already done (read-only)

I re-hashed the 8 sources (SHA-256) and all match the design table in section 3.1 of the design:
the BSP in the download, and `cs_dust.wad` plus `blue{bk,dn,ft,lf,rt,up}.tga` in `C:\Games\Counter-Strike Half-Life Edition\cstrike`.
Nothing in either folder was written or executed.

## Branch / PR plan

- Repo `hl` only. No fork change, no gitlink bump, no engine change.
- Branch `features/p11n-fy-dust-c11` from `main`. No unmerged dependency, so not stacked. PR into `main`, ready for review.
  Title: "P11n: fy_dust_c11 test map on the dev install". Per the repo's merge authorization, I may merge once the tests pass.
- Commit trailer and PR footer as given by the attribution reminder.

## Changes (exact paths)

1. `scripts/import-dev-assets.bat`
   - Header comments: add `TF_MAP_FY_DUST_DIR` to the Env list; change "all 28 files" to "all 36 files"; say the title covers the test map.
   - Env default: `if "%TF_MAP_FY_DUST_DIR%"=="" set TF_MAP_FY_DUST_DIR=%USERPROFILE%\Downloads\fy_dust_c11`.
   - New section "Test map fy_dust_c11 (P11n)" with 8 `call :row` lines using the unchanged `:row` routine (hash check, missing and mismatch handling):
     - `%TF_MAP_FY_DUST_DIR%\fy_dust_c11.bsp` -> `maps\fy_dust_c11.bsp`
     - `%CS%\cs_dust.wad` -> `cs_dust.wad` (game-dir root)
     - `%CS%\gfx\env\blue{bk,dn,ft,lf,rt,up}.tga` -> `gfx\env\blue{..}.tga`
     - pinned hashes exactly as in the design section 3.1. All 8 destinations are distinct from the existing 28.
   - Summary line `%COPIED% of 36`. Exit-code comment updated. Exit codes unchanged (0, 1, 6, 7).
   - The `.log` author note is not imported (N4); `cstrike.wad` is not imported (N1).
2. `scripts/run.bat`: after the existing dev-asset warnings (line ~20), add
   `if not exist "%ROOT%\dist\%ARCH%\tactical-force\maps\fy_dust_c11.bsp" echo NOTE: fy_dust_c11 not imported (see scripts\import-dev-assets.bat)`.
   Advisory only, no exit.
3. `.gitignore`: add under the "Third-party" block `/content/tactical-force/maps/fy_*.bsp`, `/content/tactical-force/*.wad`,
   `/content/tactical-force/gfx/env/`. `content/tactical-force/gfx/flashlight.dds` stays tracked (I will confirm with `git check-ignore`).
4. `README.md`: update the line-106 paragraph ("28 files" -> "36 files", mention the map); add a short "Test map fy_dust_c11" paragraph
   (what it is, `scripts\import-dev-assets.bat`, `+map fy_dust_c11`, where the download is looked for, CS-only entities ignored,
   dev install only); add the `TF_MAP_FY_DUST_DIR` row to the Environment Variables table.
5. `plans/.../p11n-fy-dust-c11/evidence/`: logs of the runs below (no assets, no personal data from the `.log` note).

Not touched: `smoke-map.bat`, `logcheck.py`, `hl_unused_assets.py` (the scanner only reads HL_ROOT/HLV/AMMO rows), the engine, the fork.
Database diagram: not applicable (no change). New environment variable: `TF_MAP_FY_DUST_DIR` (optional, default
`%USERPROFILE%\Downloads\fy_dust_c11`, example `D:\assets\maps\fy_dust_c11`, not a secret); documented in README. No `.env.example` exists for scripts.

## Test cases (no automated suite; import runs plus logged smoke runs, as in the design section 8)

Existing tests touched: none.

| ID | Run | Pass condition |
|---|---|---|
| N1 | Record SHA-256 listing of the download folder and of the 8 CS source files, run `scripts\import-dev-assets.bat x64` twice, re-list | `36 of 36 files copied`, exit 0 both times (acceptance 1); listings identical before/after (acceptance 2); the 8 destination hashes match |
| N1b | `git status` after import, plus `git check-ignore` on a dummy `content/tactical-force/maps/fy_x.bsp`, `.../cs_dust.wad`, `.../gfx/env/bluebk.tga` | nothing untracked from the import; the three are ignored; `gfx/flashlight.dds` not ignored |
| N2 | Copy the BSP to a scratch folder, flip one byte, point `TF_MAP_FY_DUST_DIR` at it | `HASH MISMATCH, skipped`, exit 6; installed BSP hash unchanged |
| N3 | `TF_MAP_FY_DUST_DIR` at an empty scratch folder | `MISSING source`, exit 7; the other 35 rows still copied (acceptance 3) |
| N4 | `scripts\smoke-map.bat fy_dust_c11 60` | exit 0 (no `Host_Error`, `Spawn Server`, world-lights line) (acceptance 8) |
| N5 | `scripts\run.bat x64 +map fy_dust_c11` with `developer 2` | no checkerboard on the sand walls, no ".mip not found" for the 4 cs_dust textures, blue sky drawn, only "no spawn function" messages for `armoury_entity`/`info_map_parameters` (acceptance 4, 6); screenshot to `.tools\p11n\` |
| N6 | Listen server `+maxplayers 4 +map fy_dust_c11` plus a second client | both spawn on `info_player_deathmatch`, see and shoot each other; `logcheck.py` clean on both logs, no `Host_Error` (acceptance 5) |
| N7 | Climb a ladder in SP | `func_ladder` works (acceptance 4) |
| N8 | Temporarily rename `dist\x64\tactical-force\cs_dust.wad`, load the map; restore afterwards | no `Host_Error`, only missing-texture messages; game starts |
| N9 | Rename the installed BSP away (no import state), run `run.bat x64 +map fy_dust_c11`; restore | the NOTE line prints, the game starts, the engine reports a missing map, no `Host_Error` (acceptance 7) |

Branch coverage of the script: the `:row` routine is unchanged; its present, mismatch and missing branches are each exercised
by N1, N2 and N3 on the new rows. The `run.bat` note has both branches covered by N9 (missing) and N5 (present, no note).
N6/N7 are interactive; I will drive them as far as the environment allows and state plainly in the report anything I could
not verify (for example a visual check or a second client), rather than claim it.

## Build / lint

No C++ change, so no game rebuild is needed; the build gate is a working `run.bat`/engine run on the existing `dist\`. If `dist\x64`
is not built, I will run `scripts\build-engine.bat x64` and `scripts\build-game.bat` first. No lint step.

## Open questions

None. One note: `:row` reports exit 7 over 6 if both occur in one run (existing behaviour, unchanged).
