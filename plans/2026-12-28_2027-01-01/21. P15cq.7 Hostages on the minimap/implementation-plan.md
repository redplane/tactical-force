# P15cq.7: Hostages on the minimap: implementation plan

Branches: fork `tf/p15cq7-hostage-minimap` from `tf-base-422`, PR into the fork's `master`, tag the next free `tf-base-N`; hl `features/p15cq7-hostage-minimap`.
The human approved the whole P15cq series and asked to go straight to implementation (no approval stop).

## Changes (fork `game/primext`)
- `game_shared/tf_radar_rules.h/.cpp`: `kFlagHostage` (bit 7), `kHostageEntryOtherBits`, `IsHostageEntry( flags )` (bit 7 alone), `HostageShownTo( radarTeam, clientTeam, alive, hostageRound )`.
- `server/tf_hostage_server.h/.cpp`: `RadarHostage`, `RadarList()` (entity, origin, `RadarTeamFor( ControlOf())` per living, not rescued hostage).
- `server/tf_radar.h/.cpp`: `TFRADAR_FLAG_HOSTAGE`; once per think the hostage list; per living client of the controlling team the entries are appended after players and bomb (the first to go at the 64 cap);
  `TFRADARHOSTAGE client team ent shown` log on change; audit check; dev `TFRadar_DevLastHostages`.
- `client/minimap_markers.h/.cpp`: `MinimapMarkerType::Hostage`, `kHostageRgb`, hostage entries parsed (bit 7 alone), listed before the players; `TFRADARRX hostages=N` log.
- `client/hud_minimap.cpp`: `Tri_Hostage` icon (pale yellow square, white outline, dark figure), distinct from the blue dot, red diamond and red-orange C4 square.
- `client/minimap_selftest.cpp`: `TestHostageShownTo`, `TestHostageMarkerParse`.
- `server/tf_hostage_test.cpp`: stage `tf_test_hostage radar` (every control state x Rebel / Special Force receiver, then the kill).
- `TACTICAL_FORCE.md`: minimap paragraph.
## Changes (hl)
- gitlink bump; `CLAUDE.md` and `.claude/agents/*.md` wiring blocks: "no hostage on the minimap" replaced by the P15cq.7 rule.
- FGD, loadout, weapon files: none (no weapon).

## Tests
`tf_minimap_selftest` (new cases above, all existing unchanged); stage `radar` + `tf_test_radar_audit`; real-build smoke run; screenshots of the icon.
Existing tests touched: none. Database: none. Environment variables: none.

## Result (implemented; fork tf-base-428, PrimeXT PR 429)
- `tf_minimap_selftest`: 215 passed, 0 failed (new: `TestHostageShownTo`, `TestHostageMarkerParse`).
- Stage `tf_test_hostage radar` (Rebel host switched between the teams, every control state, then the kill): `0 of 17 rows wrong`; `tf_test_radar_audit`: PASS (7 checks, hostage check included).
- Second client run (Rebel host + a real Special Force client on a listen server, `TFRADARHOSTAGE` per client): the Special Force client (client 4) gets the entry only while Led by Special Force (`shown=1`, then `shown=0` when Lost); the Rebel client never gets that hostage while Special Force leads it.
- Screenshots: `minimap-icon.png` in this folder (Rebel and Special Force view, Held and Led by Special Force, plus an 8x zoom of the icon). The look is my proposal for the human's review (pale-yellow square, white outline, dark figure; larger than the C4 square, neutral to both teams).
- Real build: `smoke-map.bat cs_office` logcheck OK; real listen-server run with a second client: no error, no crash.
- Doc changes: `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md` ("no hostage on the minimap" replaced), `TACTICAL_FORCE.md` section "Hostages on the minimap".
