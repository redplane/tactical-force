# P15ct.3 evidence (test build, 5 v 5 bots + host, worktree dist, `TF_LOADOUT_DIR` scratch folder)

Self-tests (client console, one run per map): `tf_mode_selftest: 338 passed, 0 failed` (new `TestHostageSpawnSources`, `TestHostageSpawnGenerate`, `TestSpawnClassFor`), `tf_navmesh_selftest: 233 passed, 0 failed` (`TestNavSourcePriority` unchanged).

## Per map, first load (no file in the game folder), then the second load

| map | CSDM near zone | generated | ms | first load `rebel=` | second load |
|---|---|---|---|---|---|
| cs_office | 6 | 6 | 2.7 | zone-gen, 12 points, file-kind=generated | rebel=zone-file (reads the file, no spawngen) |
| cs_italy | 2 | 10 | 1.0 | zone-gen, 12 points | zone-file |
| cs_assault (10 fallback zones) | 5 | 7 | 5.6 | zone-gen, 12 points | zone-file |
| cs_siege | 6 | 6 | 3.4 | zone-gen, 12 points | zone-file |
| cs_militia_cz (no CSDM file) | 0 | 12 | 0.9 | zone-gen, 12 points | zone-file |

All five maps: `nav-source=waypoints` (`TFNAV source=waypoints pwf=valid`): the waypoint file wins. `tf_test_hostage spawns` over 4 restarted rounds on every map: `ok rebels=5 near=5 sf=4 atDm=4 apart=1`, the Rebel start positions differ between rounds (`distinct` 5 to 10 positions in 4 rounds). `tf_test_hostage spawngen` (missing -> generated file written; reload reads the file and does not generate; header `map-crc` edited -> `why=stale-map` regenerated; hand file of 3 points kept byte for byte and completed in memory, `saved=no why=hand-file`): `ok` on all five maps. Slowest generation 5.6 ms (cs_assault, 10 zones), under the 50 ms limit.

## Other cases
- Ghost (`+tf_mode ghost`, cs_italy): `TFGHOST match=on mode=hostage-rescue`, `spawns ok rebels=5/4 near=5/4 sf=4/5 atDm` over 3 rounds, ghosts near the zone.
- Team switch in a hostage round (`jointeam 2` on cs_office): next round `TFHOSTAGE spawn player=1 team=sf source=rebel-spawn`; the bots that joined late in round 1 (`TFROUND late-join`) spawned on the swapped spawns too.
- Hostage mode on a map with no hostage (`+tf_mode hostage`, de_dust2_cz): `TFHOSTAGE spawns swap=0 map=de_dust2_cz`, `TFTEAM spawn team=rebel class=info_player_deathmatch`, `team=sf class=info_player_start` (as today).
- Team Deathmatch (`+tf_mode tdm`): no `TFHOSTAGE spawns` line, the TDM spawn files unchanged.
- Screenshots (in the worktree `.tools\ev\cs_siege`): Rebel start in the open yard beside the rescue zone, Special Force start in the hostage cell with the hostages (not committed).
- Committed spawn files: none needed; the generated points on cs_siege look right in the screenshots (an open yard beside the zone for the Rebels), so no hand-recorded file is committed (`content/tactical-force/maps/` is not created).
