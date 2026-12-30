# P15cu.2 Hostage HP bar in the kill cam - implementation plan

Approved by the human ("I only care about the final result. Do it"): implemented in the same run. Design: `architecture-design.md` (D2.1-D2.5).

## Changes (PrimeXT branch `tf/p15cu2-hostage-hp-killcam` from `tf-base-460`; hl branch `features/p15cu2-hostage-hp-killcam`)
- `game_shared/tf_killcam.{h,cpp}`: `NpcSample` gets `bar` (wire), `ledTeam`, `health` (server record only); `kNpcBytes` 16 -> 17 (last byte `bar`; decode and encode treat > 100 as 0); `NpcView`, `WatcherView`, `NpcBarFor` (via `tf_hostage_hp::Shows`), `NpcViewName`.
- `server/tf_killcam_server.cpp`: `RecordNpcs` records led team and health %; `Build` gets `chunksAll`, `npcBegin/npcEnd`, per-view counters; `EncodeNpcs` encodes the hostage chunks per view (three streams); `Viewer::rebelView` -> `view` (`WatcherView` at the first chunk); logs `TFKILLCAM npc-hp` and `npc-view`; test build: `tf_test_killcam hostages led | ledrebel | hurt`, stage `hostagehurt`, `check` asserts the per-view bar samples (from the build's per-view counters instead of a per-viewer stream accessor: the streams are built by the same function).
- `client/tf_killcam_client.{h,cpp}`, `client/hud_redraw.cpp`: `DrawNpcBars()` before `DrawBanner()` (D2.5); eye = the replay view origin; log `TFKILLCAM client npc-bars`.
- `client/tf_killcam_selftest.cpp`: new `TestNpcBarWire`, `TestNpcBarPerView`, `TestNpcBarSampleAt`.
- `TACTICAL_FORCE.md`: "The HP bar in the replay (P15cu.2)".
- hl: this folder (`implementation-plan.md`, `evidence.md`, screenshots), gitlink bump.

## Test cases
- `TestNpcBarWire`: bar 0/1/100 round trip, chunk = 7 + 3 x 17, one byte short refused, bar 150 decoded as 0, bar 200 encoded as 0, ledTeam/health never on the wire.
- `TestNpcBarPerView`: every view x led team x health; `WatcherView` 1, 2, 0, 3, -1; view names.
- `TestNpcBarSampleAt`: the bar is the earlier sample's value, origin interpolated.
- `tf_test_killcam hostages led|ledrebel [hurt]` + `check`.

## Existing tests touched
`TestNpcChunk` pins the sample size: three constants 16 -> 17 (`7 + 16 * 3 + 5`, `7 + 16 * 3`, the eight-hostage size bound `* 16`), a direct consequence of the appended byte (design: a pinned size changes and is listed in the PR). No assertion is relaxed.

## Database / env
None.
