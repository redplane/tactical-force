# P15ce.9: Create server: up to 32 players, never more than the map holds: implementation plan

Developer, 2026-12-23. Design APPROVED (Q9.1, Q9.2, Q9.3; the test change approved), plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce9-create-server-32-players` from `tf-base-326` (P15ce.8 included); hl branch `features/p15ce9-create-server-32-players`. No mainui change.

## Changes (fork `redplane/PrimeXT`)

- New `game_shared/tf_map_capacity.{h,cpp}` (pure): `SpawnCounts`, `CountSpawns` (BSP 29 / 30 / BSP2 / 2PSB entity lump, bounds checked, no 32-bit wrap), `Capacity( play, counts, spawnFilePoints )` in [2, 32].
- `game_shared/tf_create_server.{h,cpp}`: `kPlayers` 2..32 even (`kPlayerCount` 16), `kMinPlayers`, `kMaxPlayers`, `PlayersFor`, `PlayersWanted`; `Form` and `GameForm` gain `capacity` (default 0 = unknown): `Plan` clamps to it and accepts an odd capacity as a count (so the odd extra item of the list is a valid count, while 3 with no capacity still falls back to 8).
- `menu/tf_create_server_menu.cpp`: Players is a `CTFDropDownStr` (drop-up, in `m_drops`, the last control; 32 high, 270 wide, a hint label `max N on this map` right of it; the closed row hides while another list is open), `ApplyPlayers` after the map or game play changes (`map.onChanged`, `OnGamePlay`, `SetMap`, `LoadSaved`), per-visit cache of what each map holds (`FactsFor`: `COM_LoadFile` of `maps/<map>.bsp` and the spawn file), `SetPlayers` refuses over the capacity, logs `cap=`; the test-build `DevClick` gains `players`, `playersitem<k>` and `players:<N>` (opens the list and picks). The P15ce.8 segmented rows lose Players.
- CMake: menu gets `tf_map_capacity.cpp` and `tf_spawn_file.cpp`, the client `tf_map_capacity.cpp` and `tf_map_capacity_selftest.cpp`; `hud_spread_debug.cpp` registers the self-test.
- `TACTICAL_FORCE.md`: Create server rows and a Players bullet. No convention change in hl. No weapon, FGD, catalogue, cvar, env var or database change.

## Tests

- `client/tf_map_capacity_selftest.cpp` (27): `CountSpawns` on synthetic BSPs (3 T, 5 CT and 1 VIP spots, the origin spot skipped, other classes ignored, versions 29 / 30 / BSP2 / 2PSB, keys in any order and odd spacing, no entity; nullptr, short header, version 99, lump past the end, length 0, negative offset or length, an overflowing offset + length, an unterminated value -> refused or not counted); `Capacity` (Default 3 / 5 -> 6, TDM file 24 -> 24, 1 point -> 6, FFA 3 + 5 -> 8, 40 / 40 -> 32, 0 / 0 -> 2, unread -> 32, 1 / 9, odd 19, negative).
- `client/tf_create_server_selftest.cpp` `TestPlayers32` (100 in all): kPlayers 2..32 even; `PlayersFromSaved` 18 / 32 kept, 34 / 3 / 19 -> 8; `PlayersWanted`; `PlayersFor`; `Plan` and `PlanGame` with capacity (32 on a map of 20 -> 20, odd 19 kept, 24 on 18 -> maxplayers and `tf_bot_quota` 18).

## Existing tests touched (approved by the human 2026-12-22)

`client/tf_create_server_selftest.cpp` `TestSaved`: `PlayersFromSaved( "18" ) == 8` became 18 kept (2..32 even) and 34 takes its place as the out-of-range example; the message says 2..32. Everything else untouched (the `Plan: 3 players -> 8` check stays valid).

## Result (2026-12-23)

- `tf_create_server_selftest` 100 passed, 0 failed; `tf_map_capacity_selftest` 27 passed, 0 failed (`evidence/selftests-and-caps.txt`).
- Menu on the installed maps (`evidence/selftests-and-caps.txt`, `menu-and-start-lines.txt`): `as_oilrig` (21 Rebel, 15 Special Force spots) holds 30 for Default and Team Deathmatch and 32 for Free For All; `de_dust2_cz` (20 / 20, a 32-point spawn file) and `fy_dust_c11` (18 / 18) hold 32. On `as_oilrig`: `players 32` and `31` refused `over-capacity`, `30` set; `click players` opens the list (2 to 30, `evidence/form-players-list-open.jpg`), `click players:16`, `:2`, `:30` pick through the real mouse path, `:31` and `:34` refused `unknown-value`; with 30 chosen, a switch to `de_dust2_cz` keeps 30 (cap 32), 32 chosen there and back on `as_oilrig` becomes 30 (`form-map-max-30-on-oilrig.jpg`, hint "max 30 on this map").
- OK with Fill with bots, 30 players on `as_oilrig`: `TFCREATE start ... players=30 cap=30`, the server runs with `30 max`, `tf_bot_quota` 30 (28 bots wanted beside the host by the quota rule), no `Host_Error` / `Sys_Error`.
- The small-map case (a capacity below 18, an odd capacity in the list) is covered by the pure tests only: no installed play map holds fewer than 30.
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
