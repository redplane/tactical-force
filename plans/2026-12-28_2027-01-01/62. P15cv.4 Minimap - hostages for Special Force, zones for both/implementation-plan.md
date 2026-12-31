# 62. P15cv.4 Minimap - hostages for Special Force, zones for both - implementation plan

Design: `architecture-design.md` (final). Added scope: goal.md Q14 / H134 (a spectator never joins a round in progress), AC6 in description.txt.
Base: PrimeXT `tf-base-469`, hl `main`. Branches: PrimeXT `tf/p15cv4-minimap-hostages-zones`, hl `features/p15cv4-minimap-hostages-zones`.
Tag: the next free `tf-base-N` at merge time (the spawns task 59 is built in parallel; fetch and rebase first).

## Changes (PrimeXT, `game/primext/`)

- `game_shared/tf_radar_rules.{h,cpp}`: `HostageShownTo( int clientTeam, bool hostageRound )` = `hostageRound && tf_hostage_rules::KnowsHostages( clientTeam )` (reuses task 61's helper).
- `server/tf_hostage_server.{h,cpp}`: `RadarHostage { ent, origin }` (no `radarTeam`); `RadarList` returns every living hostage in every state.
- `server/tf_radar.{h,cpp}`: the hostage block gives every listed hostage to a client that passes `HostageShownTo` whatever its life state; leak guard (nemesis pattern) drops and
  logs `TFRADARHOSTAGE leak client= team= ent=` for a client that fails the rule; test-build hooks `TFRadar_DevHostageLeaks / ProbeLeaks / IgnoreRule`; the audit accepts a dead receiver.
- `client/minimap_markers.{h,cpp}`: `ParseWorldEntities` also collects `func_hostage_rescue` (submodel bounds), `info_hostage_rescue`, `info_player_start` and builds `m_zones` with
  `tf_hostage_rules::BuildZones` (the server's rule); `SetModeObjectives( mode )` (`SetBombSiteMode` stays as an inline alias) shows them in mode 7 only; `MinimapMath::ZonePolygon`,
  `kRescueZoneRgb`; log `TFMINIMAP rescue zones shown|hidden count= brush= point= fallback=`.
- `client/hud_minimap.cpp`: `DrawRescueZones` (green 2 px outline + 20 % fill, real shape, clipped to the disc) under the markers.
- `client/hud.cpp`, `client/hud_msg.cpp`: call `SetModeObjectives`.
- Q14: `game_shared/tf_round_rules.{h,cpp}` `MaySpawnLate( spectatedSinceLive, modeAllowsLateSpawn )`; `server/gamerules/tf_team_round_mode.{h,cpp}` `m_spectated[]`,
  `NoteSpectators` (every Live frame, team-less humans), `HandleJoiners` uses `MaySpawnLate` and skips the void-restart for a spectator; `server/gamerules/tf_hostage_mode.cpp`
  `SpectatorWaitsForNextRound() = true`.
- No FGD, weapon, catalogue, wire, `tf_version.h` or DB change. No new environment variable.

## Test cases

- `client/minimap_selftest.cpp`: `TestHostageShownTo` (changed by H128: SF and team-less true, Rebel false, unknown team false, outside a hostage round false, 10 combinations),
  `TestRescueZoneParse` (brush + point, fallback only from `info_player_start`, mode 7 shows / 0-6, 8, 9 hide, bad index / malformed / NULL, Reset), `TestRescueZoneShape` (brush
  corners, 128 u point square, 24-point 4 m circle, too-small buffer).
- `client/tf_bomb_selftest.cpp`: `TestMaySpawnLate` (AC6 pure rule).
- `server/tf_hostage_test.cpp`: stage `radar` rewritten (every control state x Rebel / Special Force / team-less spectator, the leak guard probe, the kill; real leaks 0).
- `server/gamerules/tf_hostage_mode.cpp`: stage `tf_test_hostage spectator` (team-less in a Live round, jointeam accepted, not spawned inside the 20 s window, spawns next round).
- Existing tests touched: `TestHostageShownTo` (replaced by H128, approved) and the `radar` stage table; nothing else.

## Database impact: none. Environment variables: none.

## Evidence (short, test build, TF_LOADOUT_DIR scratch)

Screenshots of the minimap as Special Force (alive, dead, spectating; hostages through walls) and as a Rebel (zones, no hostage); `TFRADARHOSTAGE` log with no `leak` line; zones of
each kind; `tf_test_hostage radar` and `spectator`; about 3 natural rounds on a cs_ map; one real-build smoke run.
