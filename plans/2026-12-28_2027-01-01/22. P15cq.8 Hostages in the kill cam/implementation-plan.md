# P15cq.8: Hostages in the kill cam: implementation plan

The human approved the whole P15cq series ("go ahead, I only care about the final result"), so this plan is written and then implemented in the same run.
Design: `architecture-design.md` (D8.1 to D8.7). Branches: fork `tf/p15cq8-killcam-hostages`, hl `features/p15cq8-hostage-killcam`.

## Changes (all in the fork `game/primext`, then the hl gitlink bump)
- `game_shared/tf_killcam.h/.cpp`: `MsgType::Npc = 12`, `NpcSample`, `kNpcRecordHz` 15, `kMaxNpcRecords` 8, flags `kNpcAlive 1 / kNpcDucked 2 / kNpcVisible 4` and
  `kNpcExists 8` (added to the design: the entity is there; a rescued hostage's track ends with a sample with no flags), `EncodeNpcChunk`, `DecodeNpcChunk`
  (16 bytes a sample), `NpcSampleAt`, `NpcGate` (pure, the view gate: only samples inside the killer's visible intervals, a no-flag marker where a run ends).
- `server/tf_killcam_server.cpp`: `NpcRec` history (`RecordNpcs`, 15 Hz, every `hostage_entity`, 14 s), `AdvanceNpcs` (the player trace rule at `kVisHz`, shared trace budget, after the
  grenades), chunks before `End`, log `TFKILLCAM npcs sent= hidden= samples= visible=`; test build: stage `tf_test_killcam hostages [follow] [die] [hide]` (+ `hostagedie`) and the
  `check` clause (`TFKCNPCTEST check`). The stage lives in the kill cam server file (it needs `Kill`, the scene hold and the build tally) instead of `tf_hostage_test.cpp`.
- `client/tf_killcam_client.cpp`: `NpcTrack g_nt[]`, `MsgType::Npc` handler, `PoseNpcs` (a studio puppet through `CL_CreateVisibleEntity`, only at visible times), clear / handle reset, log lines.
- `client/tf_killcam_selftest.cpp`: `TestNpcChunk`, `TestNpcSampleAt`, `TestNpcGate` (new; no existing test changes).
- `TACTICAL_FORCE.md`: the kill cam paragraph "The hostages in the replay (P15cq.8)".
- hl: `game/primext` gitlink bump, this plan, `implementation-plan.md` listing. No FGD, no weapon, no loadout, no data file.

## Test cases
- `tf_killcam_selftest` `TestNpcChunk`: round trip (time 1 ms, origin 1/8 u, yaw 1.5 deg, sequence, frame within 1, framerate sign and 1/16, flags), a long track fills a chunk, the split keeps order,
  `written` stops at the cap, a short / truncated / wrong-type buffer is refused (nothing appended), the type byte is 12, an empty input or a too small cap encodes nothing, the 8-hostage budget.
- `TestNpcSampleAt`: empty track, before the first sample, interpolation of origin and yaw (short way round), the earlier sample's sequence / frame / flags, a dead hostage (no alive flag), no
  interpolation into or across a no-flag marker, the last sample, after the last.
- `TestNpcGate`: only samples inside an interval are sent and flagged visible, one marker where a run ends, a hidden position is never sent, no interval / empty window, a whole-window interval.
- `LiveEntityReachesWatcher` rows unchanged (a live NPC is still dropped).
- Live stage on `cs_office` (multiplayer, Special Force host, Rebel bots): `tf_test_killcam hostages follow die hide` then `kill` (personal) and `final` (final kill cam), `check`;
  screenshots of the replay; the server tally and the client `npcs: tracks=` line.

## Existing tests touched: none. Database impact: none. New environment variables: none.

## Result
- Fork PR redplane/PrimeXT#427 (`tf/p15cq8-hostage-killcam`), tag `tf-base-426`; hl PR bumps `game/primext` to it.
- Stage name: `tf_test_killcam hostages [follow] [die] [hide]` then `kill` or `final`, then `check` (log `TFKCNPCTEST`), in the kill cam server file instead of `tf_hostage_test.cpp`.
- Evidence (test build, `cs_office`, multiplayer, Special Force host, Rebel bots, `TF_LOADOUT_DIR` scratch): `tf_killcam_selftest` 335 passed, `tf_hostage_selftest` 418 passed;
  personal and final kill cam: `TFKILLCAM npcs sent=2 hidden=1`, client `npcs: tracks=2 posed-frames=292` (the hidden one, behind a wall, is not sent); screenshots show the hostages
  standing, running, falling and lying dead in the replay; the live hostage (rescued or dead) is not drawn. Real build: `smoke-map cs_office` and a listen run with bots, `logcheck --quiet` OK.
