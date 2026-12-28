# P15cq.8: Hostages in the kill cam: architecture design

- **Task:** `22. P15cq.8 Hostages in the kill cam`; feature: the human's item 5.
- **Depends on:** P15cq.2 (the models it poses). Fork `tf/p15cq8-killcam-hostages`; hl `features/p15cq8-killcam-hostages`.

## Goal

A personal or final kill cam shows the hostages the killer could see during the replay window, where they were and as they were animated.

## Findings

- The replay is built from rings of player samples (`Ring g_ring[33]`, 30 Hz, `kHistorySeconds` 6), brush entity records (P15ca.18.4) and
  grenade records (`GrenadeRec`, `MsgType::Grenade` / `GrenadeEvents`, puppets on the client `g_gt[]`). A player track is gated by the
  killer's view (`MergeIntervals` of the times he was visible, `kVisHz` traces, `kLinger`).
- During a replay `tf_killcam::LiveEntityReachesWatcher` drops every live player **or NPC** for the watcher (`isPlayerOrNpc`), and nothing
  replays NPCs: hostages vanish from the replay.

## Design

| # | Decision |
|---|---|
| D8.1 | **Sample** (pure, `tf_killcam.h`): `struct NpcSample { float time; float origin[3]; float yaw; short sequence; float frame, framerate; unsigned char flags; };` flags: `kNpcAlive` 1, `kNpcDucked` 2, `kNpcVisible` 4 (the killer's view gate, D8.4). Wire per sample about 16 bytes (time as a 16-bit offset from the window start like the tracks, origin as 3 shorts, yaw a byte, sequence a byte, frame a byte (0-255 of the sequence), framerate a signed byte x 1/16, flags a byte). |
| D8.2 | **Message:** `MsgType::Npc = 12` (appended): `int EncodeNpcChunk( int key, int modelIndex, const NpcSample *s, int count, float windowStart, unsigned char *out, int cap, int &written )` / `bool DecodeNpcChunk( ..., int &key, int &modelIndex, std::vector<NpcSample> &appendTo )`; `bool NpcSampleAt( const std::vector<NpcSample> &track, float t, NpcSample &out )` (origin and yaw interpolated, sequence and flags of the earlier sample, frame advanced by framerate like `SampleAt`). `kMaxNpcRecords` 8, `kNpcRecordHz` 15 (a hostage walks slowly; interpolation smooths it). |
| D8.3 | **Server recording:** `RecordNpcs( now )` next to `RecordGrenades`, at 15 Hz, for every `hostage_entity` (alive, dying or dead this round; a rescued one until it is removed): key = entity index + serial, its model index, the sample. History `kHistorySeconds`. Records are cleared at the round restart (`ResetRound` removes the hostages). |
| D8.4 | **View gate:** as for players: at `kVisHz` the killer's eye is traced to the hostage's chest (shared trace budget `kMaxTracesPerFrame`; hostages after players), and only samples in the killer's visible intervals (with `kLinger`) carry `kNpcVisible`; the client draws a puppet only for visible samples (anti-wallhack inside a replay, as players). |
| D8.5 | **Build and stream:** `AdvanceNpcs( Build &b )` after `AdvanceGrenades`, sending at most `kMaxNpcRecords` tracks in `kChunkBytes` chunks within `kMaxChunksPerFrame` (the stream already waits for all chunks before Play). Log: `TFKILLCAM npcs sent=%d samples=%d visible=%d`. |
| D8.6 | **Client puppets:** on `MsgType::Npc` the client keeps `NpcTrack g_nt[kMaxNpcRecords]`; while the replay plays it draws each track's puppet like the grenade puppets (a client temp entity with the model index, `curstate.sequence`, `frame`, `angles`, `renderamt` normal; `iuser4 = kReplayMark` so the replay's own entity passes `ClientDrawsTempEntity`), only at times with `kNpcVisible`. A dead hostage keeps its last death frame (the corpse). The live hostages stay held back by `LiveEntityReachesWatcher` (unchanged: no live leak). |
| D8.7 | **Final kill cam** uses the same build (it is the same `Build`). |

## Database / API / environment changes

None. Network: one appended kill cam message type inside the existing kill cam user message.

## Tests to define

- `client/tf_killcam_selftest.cpp` new **`TestNpcChunk`**: encode / decode round trip (origin to 1 u, yaw to 1.5 deg, sequence, frame within
  1/255, framerate sign, flags), `written` stops at the cap, a short or corrupt buffer is refused, the type byte is 12.
- New **`TestNpcSampleAt`**: interpolation between two samples, the earlier sample's sequence and flags, before the first / after the last
  sample, an empty track.
- **`TestLiveEntity...`** rows (`NoPresent player or npc dropped`) unchanged: live NPCs are still held back.
- Server stage `tf_test_hostage killcam` on `cs_office`: a Special Force bot leads two hostages past a Rebel bot who kills a human Special
  Force player in front of them (the stage forces the kill): `TFKILLCAM npcs sent=2` and a screenshot of the replay showing both hostages
  following; a second run kills a hostage during the window: the replay shows it falling and lying.
- **Existing tests that change:** none.

## Files to create / change

- `game_shared/tf_killcam.h/.cpp`, `server/tf_killcam_server.cpp`, `client/tf_killcam_client.h/.cpp`, `client/tf_killcam_selftest.cpp`,
  `server/tf_hostage_test.cpp`, `game/primext/TACTICAL_FORCE.md` (kill cam paragraph)

## Contract

```cpp
namespace tf_killcam {
constexpr float kNpcRecordHz = 15.0f;
constexpr int kMaxNpcRecords = 8;
constexpr unsigned char kNpcAlive = 1, kNpcDucked = 2, kNpcVisible = 4;
struct NpcSample { float time; float origin[3]; float yaw; short sequence; float frame, framerate; unsigned char flags; };
// MsgType::Npc = 12
int EncodeNpcChunk( int key, int modelIndex, const NpcSample *s, int count, float windowStart, unsigned char *out, int cap, int &written );
bool DecodeNpcChunk( const unsigned char *in, int len, float windowStart, int &key, int &modelIndex, std::vector<NpcSample> &appendTo );
bool NpcSampleAt( const std::vector<NpcSample> &track, float t, NpcSample &out );
}
```

## Done when

The self-tests pass, the stage logs and screenshots show hostages in a personal and a final kill cam (alive and dying), no live hostage leaks
(checked in the same run), x64 builds clean, the real-build smoke clean.
