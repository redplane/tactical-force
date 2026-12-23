# P15cg.5: architecture

Bug fix, approved by the main session. No new feature surface.

## Pure rule
`game_shared/tf_spawn_pick.{h,cpp}` (both DLLs, in the client and server CMake lists): `Taken( nearestLiving )` (below `kTakenRadius` 64 u), `Pick( nearest[], n, start,
fallback& )`: the first spot from `start` (round robin, wrapping) that is not taken; all taken: the largest distance (first from `start` on a tie), `fallback` true.
The rule has no damage: it cannot ask for a kill.

## Server
- `CTeamModeBase::PickSpot` (`tf_team_mode.cpp`) measures per spot the distance to the nearest living other player (a trigger-off spot is 0), calls `Pick`, keeps the
  per-team cursor, logs `TFTEAM spawn crowded` on a fallback. The `TakeDamage( 300 )` loop is removed. Spots are searched per class as before.
- `IsSpawnPointValid` (`player.cpp`) ignores dead players (`IsAlive`): it serves the classic deathmatch, Free For All and the spawn file (radius 128 kept there).
- `EntSelectSpawnPoint` (`player.cpp`): the "kill any guy at the first spawn point" fallback becomes the least crowded `info_player_deathmatch` through `Pick`,
  logged `TFSPAWN crowded`.
- `tf_ffa_mode.cpp` `PickSpot`: the `rules::kSpawnClearRadius` kill is removed; `PickSpawn` already returns the farthest spot when none is free; logged
  `TFFFA spawn crowded`. `tf_spawn_file_server.cpp`: no change.
- `TFROUND start` gains `alive=<n>` (living players after every respawn) so a spawn death is visible in the log (alive < players).
- Map capacity (`tf_map_capacity`, 2 x min spots) is unchanged: it is a Create Server limit and still safe.

## Why this is enough
Players are SOLID_SLIDEBOX; the engine's PM_CheckStuck nudges players overlapping another player, so two players on one spot separate on their first frames.

## Tests
Pure `TestSpawnPick` in `client/tf_mode_selftest.cpp` (`tf_mode_selftest`). In game: de_dust2_cz, 16 players, Default and Ghost, host on either team, 6 rounds each.
