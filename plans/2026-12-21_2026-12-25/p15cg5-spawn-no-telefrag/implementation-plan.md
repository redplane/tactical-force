# P15cg.5: implementation plan

Approved in advance by the main session (the human said "Fix that").

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cg5-spawn-no-telefrag` from `tf-base-343`, PR into `master`, merge, tag the next free `tf-base-N`.
- hl: `features/p15cg5-spawn-no-telefrag` from `origin/main` (7854f2d), bumps the `game/primext` gitlink, carries this folder, `goal.md` / `features.md` rows and the evidence.

## Changes (fork)
- New: `game_shared/tf_spawn_pick.{h,cpp}` (+ `client/CMakeLists.txt`, `server/CMakeLists.txt`).
- `server/gamerules/tf_team_mode.cpp` (`PickSpot`), `server/player.cpp` (`IsSpawnPointValid`, `EntSelectSpawnPoint` fallback), `server/gamerules/tf_ffa_mode.cpp`
  (no kill), `server/gamerules/tf_team_round_mode.cpp` (`alive=` in `TFROUND start`), `client/tf_mode_selftest.cpp` (`TestSpawnPick`), `TACTICAL_FORCE.md`.
- No FGD, loadout, weapon, data file or `tf_version.h` change; the engine untouched.

## Tests
`TestSpawnPick`: no spots; taken below 64 and free at 64; a taken spot skipped; start free; start modulo; all taken -> least crowded + fallback; tie; 16 players on a
20-spot 96 u row all fit; dead players (unbounded distance) leave every spot free; 20 of 20 held -> farthest, fallback, no kill. Existing tests touched: none.

## Evidence
de_dust2_cz, maxplayers 16, 15 bots + host: Default and Ghost, 6+ rounds each, host auto and host on Rebels; `TFROUND start ... alive=` equals players every round, spawn
lines per spot, `crowded` lines counted; a before run of the old code; real-build smoke.

## Database / environment
None.
