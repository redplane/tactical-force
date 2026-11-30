# P14a implementation plan: test map de_dust2_cz and its SyPB waypoint file

Phase: PLAN (no code written, no branch created). Design: `architecture-design.md` (APPROVED 2026-12-01). Spec: `description.txt`.

## 1. Branch / PR plan

- Repo `redplane/tactical-force` (hl), branch `features/p14a-de-dust2-cz-map` from `main`, PR into `main`, ready for review. No fork
  change, no `game/primext` gitlink bump. No unmerged dependency (P11n, P11l are merged), so not stacked.
- Do not touch P14b files (it runs in parallel). Conflict risk is limited to `scripts/import-dev-assets.bat`, `scripts/run.bat` and
  `README.md` if P14b edits them. I will rebase on `main` just before opening the PR.

## 2. Changes (exact paths)

| File | Change |
|---|---|
| `scripts/import-dev-assets.bat` | (a) header line 2 names `de_dust2_cz` and its waypoint; (b) header env list gains `TF_MAP_DUST2CZ_DIR` and `TF_NAV_WAYPOINT_DIR`; (c) default-setting lines for both next to the `TF_MAP_FY_DUST_DIR` line; (d) exit-code line and the final `echo ... of N files` go 157 -> 172; the exit-code line also lists the new all-or-nothing group (13 files); (e) new block "---- Test map de_dust2_cz (P14a)": 13 `:check` calls first (flag set like the existing groups, `M3OK` is shared by the `:check` subroutine, so I reuse it the way FAMAS/AUG/AR-10 do and add a `d2cz_skipped` / `d2cz_done` label pair), then 13 `:row` copies; (f) the waypoint row (own unit, source `%TF_NAV_WAYPOINT_DIR%\de_dust2_cz.pwf`, destination `maps\de_dust2_cz.pwf`) and the decal row (own unit, `%CS%\decals.wad` -> `decals.wad`); (g) a group comment: what is not imported and why (Q4: detail textures, `.nav`, overview, briefing) and that the CS `decals.wad` replaces the Half-Life one on every map (Q2). |
| `scripts/run.bat` | one line after line 23: `if not exist "%ROOT%\dist\%ARCH%\tactical-force\maps\de_dust2_cz.bsp" echo NOTE: de_dust2_cz not imported (see scripts\import-dev-assets.bat)` |
| `README.md` | imported-assets paragraph (line ~182) names `de_dust2_cz` and `maps\de_dust2_cz.pwf`; Environment Variables table (line ~303) gains the two new rows (name, purpose, optional, default, example). The paragraph's file count is stale (says 109, script says 157); I will update it to the new total 172 and say so in the PR. |
| `plans/2026-11-30_2026-12-04/p14a-de-dust2-cz-map/evidence/` | logs and small screenshots (see section 3) |

The 15 rows and their SHA-256 values are those of architecture-design.md section 4.1. Before pinning I re-compute every hash with
`certutil -hashfile <f> SHA256` (the design used `sha256sum`), and stop if one differs. The source of the CS decal WAD is
`%CS_ROOT%\cstrike\decals.wad` (existing variable, as the other `%CS%` rows).

Not changed: FGD (no weapon), `gameinfo.txt`, mapcycle, the engine, the fork, any existing test. No back-weapon / ground JSON
(no weapon). Nothing from the Valve/CS/CZ content or the waypoint file is committed (`dist\` is git-ignored).

Database impact: none (no DB diagram). New environment variables: `TF_MAP_DUST2CZ_DIR`, `TF_NAV_WAYPOINT_DIR` (optional, defaults in
the design, documented in the script header and the README table; no secrets, nothing in a `.env`).

## 3. Test cases (there is no automated suite; each is a logged run, output saved in `evidence/`)

Import script (`scripts\import-dev-assets.bat x64`):
1. First run: exit 0, final line `172 of 172`; all 15 destination files exist and their SHA-256 matches the pin.
2. Second run (idempotent): exit 0, `172 of 172`, no file changed.
3. Waypoint source renamed away: exit 7, the 13 map files and the decal WAD still copied, waypoint reported missing; rename restored.
4. Map group all-or-nothing, negative: one map source (a WAD) hidden in a temp-env copy: exit 7 and none of the 13 map files is newly
   copied (tested on a clean temp destination via a throwaway copy of the dist folder, never touching real sources).
5. Hash mismatch branch: `TF_MAP_DUST2CZ_DIR` pointed at a scratch folder holding a modified copy of one tga: exit 6, group skipped.
6. `TF_NAV_WAYPOINT_DIR` / `TF_MAP_DUST2CZ_DIR` overrides honoured (case 3-5 use them); defaults used when unset.
7. `decals.wad` row: hash pinned; its checks show the 222 HL decal names kept plus `{siteA`, `{siteB` (design says verified; I re-verify
   with a small read-only script in the scratchpad).

Map and waypoint:
8. `python scripts\maps\bspcheck.py dist\x64\tactical-force\maps\de_dust2_cz.bsp --expect-entity info_player_start=20 --expect-entity info_player_deathmatch=20` exits 0.
9. Waypoint header check (scratchpad script, not committed): `maps\de_dust2_cz.pwf` has magic `PODWAY!`, version 7, 477 waypoints,
   map name `de_dust2_cz`, size 80 + 477 x 204 = 97 388 bytes.

Runs (build is not needed: no code changes, but I confirm `dist\x64\tactical-force` already holds a built game):
10. Single-player `scripts\run.bat x64 +map de_dust2_cz`: `scripts\maps\logcheck.py` on the engine log finds no `Host_Error`; no
    `missing` / `couldn't load` for a world texture, the sky or the four prop models. Expected and listed in the evidence: one line
    per missing arrow / turn decal, the `func_buyzone` "no spawn function" lines, the P9 minimap bake time. Screenshots (small): long A,
    B site with barrels and awnings, the sky, a `{siteA` / `{siteB` decal.
11. Listen server `+maxplayers 4 +map de_dust2_cz` plus a second client: both spawn at `info_player_deathmatch`, walk, `give mp7`, shoot;
    no `Host_Error`.
12. `run.bat` NOTE: with the BSP temporarily moved away (in a scratch copy of the dist folder) the NOTE line prints; with it present it does not.
13. Regression: `+map fy_dust_c11` still loads (the CS `decals.wad` replaces the HL one); spot-check one decal (bullet hole / blood) shows.

Existing tests touched: none.

## 4. Questions for the human

1. Test 11 needs a second client; I plan to run it on this machine (second instance, `connect 127.0.0.1`). Say if you want something else.
2. README file count: the paragraph says 109 while the script says 157; I will correct it to 172 (docs only). OK?
3. Architect leftover (harmless): P14a design Q1 still names `data/nav/` as the rejected option; the decided location is `maps\de_dust2_cz.pwf`, which this plan follows.

## 5. Results (implementation, 2026-12-01; logs in `evidence/`)

- Import: all 13 map files, the waypoint and `decals.wad` copied with pinned hashes (no mismatch). On this machine the run ends
  `171 of 172`, exit 6, because the user-modified `fy_dust_c11.bsp` has a known hash mismatch (memory: expected, never overwrite);
  `172 of 172` needs the original fy_dust_c11. Second run identical (`import-run2.log`). Tested in a scratch copy of the script
  (`negative-tests.log`): a missing WAD skips the whole map group (exit 7, no map file copied), a missing waypoint is its own
  unit, a hash mismatch skips the group (exit 6); decals.wad still copied.
- `bspcheck.py` OK (v30, 48 textures, 20 + 20 spawns); waypoint header `PODWAY!`, 477 waypoints, `de_dust2_cz`, 97 388 bytes.
- SP smoke (`sp-smoke.txt`, `sp-engine.log`): logcheck OK, 0 Host_Error, `SKY: dustrt ... done`, the 4 prop models loaded, `czde_dust.wad`
  (92) and CS `decals.wad` (225) added, minimap baked (full pass 28 ms). Only decal gaps: `{arrow2cblack`, `{arrow2dblack`, `{turn2bblack`,
  `{turn2cblack` (accepted); no `{siteA`/`{siteB` warning. Screenshots by eye (not committed): textured world, blue sky, awnings.
  Not separately screenshot: the siteA/B decals and barrels.
- Listen server (`mp-engine.log`): `+maxplayers 4`, second instance `+connect 127.0.0.1:27015`: `players: 2 active`, `give weapon_mp7` OK, 0 Host_Error.
- Regression `fy_dust_c11` smoke OK (`regression-fy_dust_c11.txt`).
- Unrelated generic warnings (missing particle textures, material footstep sounds, grass) are from the minimal base, not the map.
