# P15cq.7: Hostages on the minimap of the team that controls them: architecture design

- **Task:** `21. P15cq.7 Hostages on the minimap`; feature: the human's item 9 (minimap); decision H75; reverses P15cm.5's "no hostage on the
  minimap".
- **Depends on:** P15cq.3 (`tf_hostage_control::RadarTeamFor`). Fork `tf/p15cq7-hostage-radar`; hl `features/p15cq7-hostage-radar`.

## Goal

A hostage shows on the minimap of the team that controls it (Rebels: Held, Going home, Led by a Rebel; Special Force: Led by Special Force;
nobody: Lost, Escaping alone), and its position is sent only to that team.

## Findings

- `CTFRadar::Think` builds one entry list per receiver and `SendTo` writes it (`gmsgTFRadar`, MSG_ONE_UNRELIABLE): entity index (short),
  flags (byte), x / y / z (shorts). Teammate markers go only to **living** receivers of a team (`if( alive ) ... pol.teammates && teamed`).
  NPCs appear only when hostile to the receiver (`IRelationship > R_NO`); a hostage is `R_NO`, so none is sent today.
- Flags used: bit 0 teammate, 1 spotted, 2 monster, 3 bomb, 4-5 the bomb kind (only with bit 3), 6 last known; **bit 7 is free**.
- Client: `client/minimap_markers.cpp` reads the entries and draws markers (`hud_minimap.cpp`); `client/minimap_selftest.cpp` tests it.

## Design

| # | Decision |
|---|---|
| D7.1 | **Flag:** `tf_radar_rules::kFlagHostage = 1 << 7` (also mirrored where `server/tf_radar.h` repeats the values). An entry with it is a hostage; no other bit is set with it. |
| D7.2 | **Pure audience rule** in `tf_radar_rules`: `bool HostageShownTo( int radarTeam, int clientTeam, bool clientAlive, bool hostageRound )` = hostage round, client alive, `radarTeam` (1 Rebels, 2 Special Force, 0 nobody) equals the client's team (`tf_teams` 1 / 2). Same audience as the teammate markers (living members of that team, H75); dead players and spectators get none. `tf_hostage_control::RadarTeamFor` maps the state to 0 / 1 / 2 (the server converts its enum). |
| D7.3 | **Server:** once per radar think, `tf_hostage_server::RadarList( out, cap )` gives each living, not rescued hostage's entity index, origin and `RadarTeamFor( ControlOf( h ))`. In the per-client loop, for a living client of team 1 or 2, every hostage whose radar team equals his is appended with `kFlagHostage` and its origin. Nothing is appended for any other client: **the position is never in another team's message** (anti-wallhack). The H24 entity culling of a following hostage is unchanged (an enemy still does not get the entity itself through walls). |
| D7.4 | **Order and size:** hostage entries count against the same entry cap as today (`tf_radar_order`): they are appended after players and the bomb and are the first to be dropped when the cap is reached (at most 4 hostages on stock maps; the cap is not changed). |
| D7.5 | **Client:** `minimap_markers` draws an entry with `kFlagHostage` as a distinct hostage icon: a small white-outlined square with a figure, team-neutral colour (light yellow), drawn under player markers; the developer proposes the look on a screenshot (Rebel and Special Force view, held and led) for the human. No marker for the client's own hostage state beyond what the entries say. Self-test of the parse: an entry with bit 7 is a hostage, never a teammate / enemy / bomb. |
| D7.6 | **Bots:** bots read hostages from the server (`tf_hostage_server::Snapshot`), not from the radar; nothing changes for them here (P15cq.9 uses `ControlOf` directly and only what the bot's team would see on its minimap, plus what it sees itself). |
| D7.7 | **Log:** `TFRADARHOSTAGE client=%d team=%d ent=%d shown=%d` when a client's view of a hostage changes (on / off), so the evidence can check each state. |

## Database / API / environment changes

None. Network: `TFRadar` entries gain the bit-7 flag (same message, same entry layout); no new message.

## Tests to define

- `client/minimap_selftest.cpp` new **`TestHostageShownTo`**: every radar team x client team (1, 2, 0, 3) x alive / dead x hostage round on /
  off; only the matching living team member in a hostage round.
- New **`TestHostageMarkerParse`**: an entry with `kFlagHostage` is classified as a hostage marker, not as teammate, enemy, monster or bomb;
  `kFlagHostage` collides with no other flag constant.
- `client/tf_hostage_selftest.cpp` **`TestHostageControl`** (from P15cq.3) already pins `RadarTeamFor`.
- Server stage `tf_test_hostage radar` on `cs_office` with one Rebel and one Special Force bot plus the listen-server human switched team by
  the test: held -> the Rebel client gets the entry, the Special Force client none; led by Special Force -> the reverse; the leader killed ->
  neither; a Rebel leads it -> the Rebel client again; `TFRADARHOSTAGE` lines for each change.
- Screenshots of both minimaps in each state (for the human's look approval).
- **Existing tests that change:** none.

## Files to create / change

- `game_shared/tf_radar_rules.h/.cpp`, `server/tf_radar.h/.cpp`, `server/tf_hostage_server.h/.cpp` (`RadarList`)
- `client/minimap_markers.h/.cpp`, `client/hud_minimap.cpp` (the icon), `client/minimap_selftest.cpp`, `server/tf_hostage_test.cpp`
- `game/primext/TACTICAL_FORCE.md` (minimap paragraph; the P15cm.5 "no hostage on the minimap" line removed)

## Contract

```cpp
namespace tf_radar_rules {
constexpr int kFlagHostage = 1 << 7;
bool HostageShownTo( int radarTeam, int clientTeam, bool clientAlive, bool hostageRound );
}
namespace tf_hostage_server {
struct RadarHostage { int ent; Vector origin; int radarTeam; };
int RadarList( RadarHostage *out, int cap );
}
```

## Done when

The self-tests pass, the stage logs each state per client, the screenshots are approved by the human, x64 builds clean, the real-build smoke
clean, `TACTICAL_FORCE.md` updated.
