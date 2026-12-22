# P15ce.9: Create server: up to 32 players, never more than the map holds: architecture design

- **Task:** P15ce.9 (`plans/2026-12-21_2026-12-25/p15ce9-create-server-32-players/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** P15ce.8 (same screen; the Players row it fixes is replaced here).
- **Branches:** fork `tf/p15ce9-create-server-32-players` from the `tf-base-N` that contains P15ce.8; hl `features/p15ce9-create-server-32-players`.
  No mainui change.
- **Status: APPROVED** by the human 2026-12-22: the test change below is approved, Q9.1, Q9.2 and Q9.3 as designed. Build order: 9th (after P15ce.8).
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> Also, I want to support maximum 32 players; if the selected map supports less than that, take the maximum players the map can support.

## Goal

The Players row offers up to 32 players (the engine's limit); for the chosen map and game play it offers no more than the map can hold, and a saved or
chosen count above that becomes the map's maximum.

## Findings (code)

- The values are `tf_create_server::kPlayers = { 2, 4, …, 16 }` (`game_shared/tf_create_server.h:30-33`), `PlayersFromSaved` accepts only them
  (`tf_create_server.cpp:126-133`), and the row is a `CMenuSwitch` of 8 segments (`menu/tf_create_server_menu.cpp:226-230`). OK sets `maxplayers`
  and, with Fill with bots, `tf_bot_quota` to that count (`tf_create_server.cpp:439`, menu `:758`, `:770`).
- The engine allows 32 clients (`MAX_CLIENTS` 32, `engine/xash3d-fwgs/common/xash3d_types.h:21`); the server's per-player arrays are sized 33. 32 is
  therefore the hard top.
- What a map "holds": in the team game plays a player spawns at his team's class, Rebel `info_player_deathmatch`, Special Force `info_player_start`
  (`game_shared/tf_teams.cpp:45-53`), spots at the origin are skipped, and when every spot is taken the round start **telefrags** whoever stands on
  the reused spot (`CTeamModeBase::PickSpot`, `server/gamerules/tf_team_mode.cpp:277-308`). Teams are auto-balanced (`tf_teams::AutoAssign`), so a
  team game holds `2 x min( Rebel spots, Special Force spots )` players without a telefrag. Team Deathmatch and Free For All use the CSDM spawn file
  `maps/<map>.spawns.cfg` when it has at least `tf_spawn_file::kMinPoints` usable points (P15bk.1), else the map's spots.
- The menu already loads files through the engine (`EngFuncs::COM_LoadFile` / `COM_FreeFile`, `external/mainui_cpp/enginecallback_menu.h:310-321`,
  used for `maps.lst` at `menu/tf_create_server_menu.cpp:295`). The entity lump of a BSP (v29, v30 and BSP2) is lump 0, so the spawn classes can be
  counted from the map file without the engine.
- The map list has no change hook today (only Game play has `onChanged`, `:191`).

## Decisions

| # | Decision |
|---|---|
| D9.1 | New pure module `game_shared/tf_map_capacity.{h,cpp}` (menu and client self-test): `CountSpawns( const unsigned char *bsp, int length, SpawnCounts & )` reads the BSP header (version 29 / 30 / BSP2: lump 0 offset and length, bounds checked), walks the entity text, and counts `info_player_deathmatch`, `info_player_start` and `info_vip_start` whose `origin` is not `0 0 0`; `Capacity( GamePlay, const SpawnCounts &, int spawnFilePoints )` -> Default: `2 x min( rebel, sf )`; TDM: `spawnFilePoints` when >= `kMinPoints`, else `2 x min( rebel, sf )`; FFA: `spawnFilePoints` when >= `kMinPoints`, else `rebel + sf`; always clamped to [2, 32]; an unreadable map gives 32 (no limit known). Default of Q9.1. |
| D9.2 | `kPlayers` becomes every even count **2 to 32** (16 values; Q9.2), `kPlayerCount` 16, `kMaxPlayers = 32`, default 8 unchanged. `PlayersFromSaved` accepts them. New `tf_create_server::PlayersFor( int wanted, int capacity )` -> `wanted` when it is <= `capacity`, else `capacity` (the map's maximum; when odd it is offered as an extra item, so a map of 19 offers 2..18 and 19). |
| D9.3 | The Players row becomes a drop-down (`CTFDropDownStr players`, added to `m_drops`, `bDropUp = true`: it sits low on the screen; 17 rows of 36 fit above it at 1024x768 virtual). Its items are rebuilt (`Clear` / `AddItem`) whenever the map or the game play changes: the offered values up to the capacity, plus the capacity when odd. The chosen count is kept when still offered, else it becomes the largest one offered (the map's maximum). A hint label right of the row: "max <N> on this map" when the capacity is below 32. |
| D9.4 | The screen caches `SpawnCounts` per map name (a map file is read once per screen visit: `COM_LoadFile( "maps/<map>.bsp" )`, counted, freed; `maps/<map>.spawns.cfg` read with the existing `tf_spawn_file::Parse`). A new `map.onChanged = CbMap` calls `ApplyPlayers()`; `OnGamePlay` calls it after `RefreshMaps`. |
| D9.5 | OK and the saved `ui_tf_cs_players` use the count shown (never above the capacity). `PlanGame` is unchanged apart from the wider list: `maxplayers` and, with Fill with bots, `tf_bot_quota` follow it. Log: `TFCREATE start ... players=<N> cap=<C>`; `TFCREATESTATE ... players=<N> cap=<C>`. |
| D9.6 | The test-build commands: `tf_dev_createserver players <N>` (exists) refuses a value above the capacity (`refused over-capacity`); `click players` / `click playersitem<k>` open and pick the drop-down (like `mapitem`). |
| D9.7 | Server: nothing changes. A console `maxplayers 32` on a small map still telefrags at the round start, as today (only the menu limits it). See Q9.3. |

## Contract

```cpp
// game_shared/tf_map_capacity.h (P15ce.9; pure, built into the menu and the client self-test)
namespace tf_map_capacity
{
struct SpawnCounts { int rebel, sf, vip; bool read; };	// read false: not a BSP we understand
constexpr int kMaxPlayers = 32, kMinPlayers = 2;
bool CountSpawns( const unsigned char *bsp, int length, SpawnCounts &out );
int Capacity( tf_create_server::GamePlay play, const SpawnCounts &c, int spawnFilePoints );	// [2, 32]; !c.read -> 32
}
// game_shared/tf_create_server.h
constexpr int kPlayerCount = 16;	// 2, 4, ..., 32
int PlayersFor( int wanted, int capacity );	// min( wanted, capacity ), both already valid
```

## Tests to define

- New `client/tf_map_capacity_selftest.cpp` (registered with the other client self-tests): `CountSpawns` on synthetic buffers: a v30 header with 3 T
  and 5 CT spots -> 3 / 5; a spot at `0 0 0` not counted; keys in any order, quoted values, extra entities ignored; a BSP2 header; truncated header,
  lump past the end, length 0, nullptr, version 99 -> false. `Capacity`: Default 3 / 5 -> 6; TDM with a spawn file of 24 -> 24, with 1 point -> 6;
  FFA without a file 3 + 5 -> 8; 40 / 40 -> 32; 0 / 0 -> 2; unread -> 32.
- `client/tf_create_server_selftest.cpp`: `kPlayers` is 2..32 even; `PlayersFromSaved( "18" ) == 18`, `( "32" ) == 32`, `( "34" )`, `( "3" )` -> 8;
  `PlayersFor( 32, 20 ) == 20`, `( 32, 19 ) == 19`, `( 8, 20 ) == 8`, `( 16, 2 ) == 2`; `Plan` with 18 players keeps 18.
- Menu evidence (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900): `de_dust2` (large) offers up to its capacity, a small `fy_` / `aim_` map
  offers less (log `cap=`), changing the map from 32 to a small one shows its maximum; OK starts with `maxplayers` = the shown count (console
  `maxplayers`), Fill with bots fills to it; screenshots of the open list. Real-build smoke run.

## Existing tests that must change (approved by the human 2026-12-22)

- `client/tf_create_server_selftest.cpp:79-82` "PlayersFromSaved: 2..16 even kept; 3, 18, empty, abc, nullptr -> 8": 18 becomes a valid count, so the
  `PlayersFromSaved( "18" ) == 8` check becomes `== 18` and the message says 2..32 (34 takes 18's place as the out-of-range example).

## Files to create / change (fork)

New `game_shared/tf_map_capacity.h`, `.cpp`, `client/tf_map_capacity_selftest.cpp`; `game_shared/tf_create_server.h`, `.cpp`;
`menu/tf_create_server_menu.cpp`; `client/tf_create_server_selftest.cpp`; the menu and client CMake source lists; `TACTICAL_FORCE.md` (Create server
rows: Players 2 to 32, capped by the map).

## Decisions of the human (2026-12-22, relayed by the coordinator)

- **Q9.1** Approved as designed: Default and TDM `2 x min( Rebel spots, Special Force spots )`, FFA every spot, a CSDM spawn file counts for TDM and FFA, clamped to 2..32.
- **Q9.2** Approved as designed: a drop-down of every even count 2 to 32, plus the map's maximum when it is odd.
- **Q9.3** Approved as designed: only the menu caps the count.

## Done when

Self-tests pass; the menu evidence shows the cap per map and game play; a 32-player listen server with bots runs on a large map without
Host_Error; clean builds.
