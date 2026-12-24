# P15ci.7 implementation plan

Branches: fork `redplane/PrimeXT` `tf/p15ci7-zombie-random-spawns` from `tf-base-350` (rebase onto the next free tag before tagging; P15ci.3 may merge first),
PR into `master`, tag the next free `tf-base-N`. hl `features/p15ci7-zombie-random-spawns` from `main`: gitlink bump, this folder, evidence.

## Changes
- `game/primext/game_shared/tf_spawn_file.cpp`, `.h`: `ModeUsesFile` includes `Mode::Zombie`.
- `game/primext/server/gamerules/tf_zombie_mode.cpp`: `GetPlayerSpawnSpot` tries `tf_spawn_file_server::Pick( pl, false )` first, include `tf_spawn_file_server.h`.
- `game/primext/TACTICAL_FORCE.md`: the "Spawn point files (P15bk.1)" section names the Zombie game play.
- No change to `scripts\import-dev-assets.bat` (the CSDM copy already takes every file; Part B, the GitHub download, was withdrawn by the human).
- No FGD, loadout, weapon or database change. No new environment variable.

## Self-tests (test build)
- `client/tf_mode_selftest.cpp` `TestSpawnFileModes` (+3): `ModeUsesFile( Zombie )`; zombie in single-player resolves to classic (no file); zombie on de_ in multiplayer uses the file, a refused fy_ map does not.
- `server/tf_spawn_file_server.cpp` `tf_test_spawnfile` (+1 in a Zombie match with a valid file): `GetPlayerSpawnSpot` gives a file point for a human-side and a zombie-side player (16 of 16 each); every existing case runs in Zombie mode too (file picks, view angles, world checks, fallback on invalid text).
- Existing tests touched: none changed (additions only).

## Evidence
Test build, `TF_LOADOUT_DIR` scratch, a map with a file (de_dust2_cz) and one without (as_oilrig): `tf_test_spawnfile` in a Zombie match, spawn log lines, real-build smoke run, single-player smoke (unchanged).

## Result (2026-12-24)
- Fork PR #351 merged, tag `tf-base-351` (P15ci.3 had not merged yet; no rebase needed). hl PR bumps `game/primext` to `tf-base-351`.
- One existing test changed, because the human changed Z9: `tf_test_zombie look` (`server/tf_zombie_test.cpp`) accepts a file point as the spawn spot when the map has a spawn file; with no file it still checks the look's spawn class.
- Self-tests (test build): `tf_mode_selftest` 270/0 (+3), `tf_test_spawnfile` 17/0 (Zombie, de_dust2_cz, with file, +1), 14/0 (as_oilrig, no file), 5/0 (single-player); `tf_test_zombie` 6/0 + look 5/0.
- Evidence: `evidence/*.txt`; real build smoke clean.
- Spawn files for Zombie maps: the CSDM 2.1.2 folder has 65 files, all under 1.4 KB, all copied by `:csdmspawns` (nothing skipped), so no script change. Zombie-capable maps of the CZ manifest with no file in that folder keep the map-spawn fallback: as_oilrig, cs_militia_cz, cs_office_cz, de_chateau_cz, de_fastline_cz, de_piranesi_cz, de_prodigy_cz, de_stadium_cz, de_tides_cz, de_torn_cz.
