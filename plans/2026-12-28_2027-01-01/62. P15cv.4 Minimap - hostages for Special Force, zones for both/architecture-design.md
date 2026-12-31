# P15cv.4 Minimap - hostages for Special Force, zones for both - architecture design

- **Task:** 62, P15cv.4, feature F43. Decisions C3 / H128 (`hostage-rescue-p15cv/goal.md`, approved 2026-12-31), including the human-named anti-wallhack exception (like the nemesis radar, P15cs.3). Replaces P15cq.7 (H75 "the team that controls it").
- **Depends on:** 60 (the control states). Uses `tf_hostage_rules::KnowsHostages` from 61 when 61 has landed; if 62 is built first it adds that helper itself (same signature, one definition).
- **Code read:** PrimeXT `tf-base-467`: `game_shared/tf_radar_rules.{h,cpp}` (`HostageShownTo`, `kFlagHostage`), `server/tf_radar.cpp` (`Think` receivers, `SendTo` hostage block, the nemesis leak guard), `server/tf_hostage_server.{h,cpp}` (`RadarList`, `BeginMap` zones), `game_shared/tf_hostage_rules.h` (`Zone`, `BrushZone`, `PointZone`, `SpawnZone`, `BuildZones`, `kSpawnRescueRadius`), `client/minimap_markers.{h,cpp}` (`ParseWorldEntities`, `SetBombSiteMode`), `client/hud_minimap.cpp`, `client/hud_msg.cpp`, `client/minimap_selftest.cpp`.
- **Scope:** multiplayer hostage rounds; single-player and other modes unchanged.
- **Branches / worktree:** PrimeXT `tf/p15cv4-minimap-hostages-zones`; `hl` `features/p15cv4-minimap-hostages-zones`. Own worktree and dist.

## Goal

Special Force (alive, dead, spectating) and team-less spectators see every living hostage live through walls; the Rebels never get a hostage position; every player sees every rescue zone in its real shape.

## Database changes / API changes / Environment variables

None. No new user message (technical call for the zones: see D2).

## Design

### D1 - hostage markers (H128)

- `tf_radar_rules::HostageShownTo( int clientTeam, bool hostageRound )` (the `radarTeam` and `clientAlive` arguments go): `hostageRound && tf_hostage_rules::KnowsHostages( clientTeam )` (Special Force or team-less, alive or not).
- `tf_hostage_server::RadarHostage` drops `radarTeam`; `RadarList` returns every living, not rescued hostage (every state). `tf_hostage_control::RadarTeamFor` is gone (task 60).
- `server/tf_radar.cpp` `SendTo`: the hostage block adds every listed hostage for a client that passes `HostageShownTo`, whatever its life state. Bots are not receivers (unchanged).
- **Leak guard (the nemesis pattern):** the one place entries are finally written checks every entry with `TFRADAR_FLAG_HOSTAGE`: for a client that fails `HostageShownTo` it is dropped and logged once per (client, hostage) `TFRADARHOSTAGE leak client=<n> team=<t> ent=<n>` (this line must never appear in evidence); `TFRADARHOSTAGE client=.. team=.. ent=.. shown=1|0` stays.
- Only positions are sent (the radar entry); the entity culling (P13q) is untouched, so no hostage model the culling holds back is sent.
- The entry order keeps hostages after players and the bomb; with 32 hostages and the 64-entry radar limit (`TFRADAR_MAX_ENTRIES`) the developer checks the evidence maps fit (cs_ maps carry 4-12 hostages).

### D2 - rescue zones on every minimap (C3)

Technical call: the client builds the zones itself from the map's entity lump, exactly as it already does for the bomb sites (`CMinimapMarkers::ParseWorldEntities`), using the same pure rule as the server (`tf_hostage_rules::BrushZone`, `PointZone`, `SpawnZone`, `BuildZones`). Reasons: zones never change during a map, are known to both teams (no secret, no anti-wallhack issue), appear from the first frame of every round with no message timing, and one shared rule keeps client and server shapes identical.

- `client/minimap_markers.{h,cpp}`: `ParseWorldEntities` also collects `func_hostage_rescue` (submodel bounds), `info_hostage_rescue` (origin) and `info_player_start` origins, then `tf_hostage_rules::BuildZones` (brush and point zones, else the 4 m fallback round every `info_player_start`, H29) into `std::vector<tf_hostage_rules::Zone> m_rescueZones`. `SetBombSiteMode( mode )` is renamed `SetModeObjectives( mode )` and also sets `m_showRescueZones = ( mode == 7 )` (hostage rescue); `RescueZones()` returns the list only while shown. Log once per change `TFMINIMAP rescue zones shown|hidden count=<n> brush=<n> point=<n> fallback=<n>` (compared with the server's `TFHOSTAGE zones func= info= fallback=` line in the evidence).
- `client/hud_minimap.cpp`: drawn under the markers, over the map picture: a Brush or Point zone as its XY footprint rectangle, a SpawnFallback zone as a circle of `kSpawnRescueRadius` (24 segments); green outline 2 px (`MinimapMath::kRescueZoneRgb` = 60, 220, 90) with a 20 % fill of the same green; clipped to the minimap like other map objects; no floor / layer rule (edge case: zones on several floors are drawn like the other objects).
- Server side: nothing new (`BeginMap` is the server's copy of the same rule).

## Tests to define

- `client/minimap_selftest.cpp`:
  - **`TestHostageShownTo` (changed, H128):** SF alive and dead -> true; team 0 -> true; Rebel alive and dead -> false; any team outside a hostage round -> false.
  - **`TestRescueZoneParse` (new):** an entity-lump string with one `func_hostage_rescue` (a submodel table), one `info_hostage_rescue` and two `info_player_start` -> 2 zones (Brush, Point; no fallback); a string with only `info_player_start` points -> SpawnFallback zones; mode 7 shows them, modes 0-6 and 8 hide them.
  - **`TestRescueZoneShape` (new):** the footprint corners of a Brush and a Point zone (128 u square) and the circle radius of a SpawnFallback.
- `server/tf_hostage_test.cpp`: **new stage `radar`** (for one radar think: every SF client and a team-less spectator got every living hostage, a Rebel client got none, the leak counter is 0; a rescued or killed hostage gone in the next think; a team change of the host from SF to Rebel drops them in the next think: `TFHOSTAGETEST multiplayer radar: ok|FAIL sf=<n> spec=<n> rebel=<n> leaks=<n>`).
- **Existing tests that change:** `TestHostageShownTo` (H128 replaces H75), compile-level updates of `TestHostageMarkerParse` only if it builds `RadarHostage`. Forced by the approved H128, so **not** blocked.

## Evidence (short)

Test build, cs_office and cs_italy, 5 v 5 bots plus a human client, about 3 rounds each: minimap screenshots from an SF player alive, dead and spectating (markers through walls, Held, Led, Lost, Escaping alone), from a Rebel and a ghost (no marker), the `TFRADARHOSTAGE` log with no `leak` line; zones on one map per kind: brush (cs_office or the map whose `TFHOSTAGE zones` line shows `func>0`), point (a map with `info>0`, if one is installed) and the fallback (cs_assault), each from both teams and a spectator.

## Files to create / change

- PrimeXT change: `game_shared/tf_radar_rules.{h,cpp}`, `game_shared/tf_hostage_rules.{h,cpp}` (`KnowsHostages` if 61 is not in yet), `server/tf_radar.cpp`, `server/tf_hostage_server.{h,cpp}` (`RadarHostage`, `RadarList`), `client/minimap_markers.{h,cpp}`, `client/hud_minimap.cpp`, `client/hud_msg.cpp` and `client/hud.cpp` (the renamed `SetModeObjectives`), the minimap math header holding `kHostageRgb` (`kRescueZoneRgb`), `client/minimap_selftest.cpp`, `server/tf_hostage_test.cpp`.
- `hl`: gitlink, evidence.

## Done when

Self-tests pass, the `radar` stage is ok, no `TFRADARHOSTAGE leak` line in any evidence log, clean x64 real and test builds, PR merged and tagged, gitlink bumped.
