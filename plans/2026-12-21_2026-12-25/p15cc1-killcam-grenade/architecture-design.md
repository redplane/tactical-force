# P15cc.1: The kill cam shows the grenade: architecture design

- **Task:** P15cc.1 (`plans/2026-12-21_2026-12-25/p15cc1-killcam-grenade/`). Feature F15cc.1. Multiplayer only (no kill cam in single-player).
- **Depends on:** none functionally. Last in the build order: rebases on P15cc.2, P15cc.5 (uses its world-sound rule) and P15cc.4 (both extend the wire).
- **Branches:** fork `tf/p15cc1-killcam-grenade` from the latest `tf-base-N`; hl `features/p15cc1-killcam-grenade`.
- **Status: READY.** Q1.1 resolved by the human 2026-12-22 ("Fix it"): the banner names the grenade.
- **Author:** architect agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307). No production code.

## Goal

The server records every thrown grenade (path, bounces, explosion) like it records players; a kill cam build adds the killing grenade for its whole
flight and the other grenades only while the killer could see them; the client draws them, plays their sounds and shows the blast, all as part of the
replay (marked, never live).

## 1. Root cause (verified in the code)

- Only players (`Record`, `server/tf_killcam_server.cpp:188`) and map brush entities (`RecordBrushes`, P15ca.18.4) are recorded; nothing records a
  `CPlayerGrenade` (`server/tf_player_grenade.cpp`). P15ca.14 K7 left projectiles out on purpose.
- During the replay the live grenade is dropped for the watcher (`tf_killcam::LiveEntityReachesWatcher`, P15ca.18.3: it has an owner and moves
  freely), its sounds and temp entities are gated, so nothing of it can appear: the human's report.
- The banner weapon of a grenade kill is the killer's active weapon at the kill (`WeaponOf`, `server/tf_killcam_server.cpp:610-616`, ignores the
  inflictor), often his rifle (Q1.1).

## 2. Change

### 2.1 Recording (server)

- A grenade record list in `tf_killcam_server` (like the brush records): `GrenadeRec { int key; int index; int serial; int weaponId; int modelIndex;
  int armedSequence; bool alive; std::vector<BrushSample> s; std::vector<GrenadeEvent> ev; float removedAt; }`, at most `kMaxGrenadeRecords` = 48,
  oldest dropped first; a record is pruned `kHistorySeconds` after its grenade is gone.
- Hooks in `server/tf_player_grenade.cpp` (multiplayer only, no effect when `tf_killcam` is 0):
  - `CPlayerGrenade::Throw` -> `tf_killcam_server::OnGrenadeThrown( CBaseEntity *g, int weaponId )`: a new record, first sample at the release point.
  - `CPlayerGrenade::BounceSound` -> `OnGrenadeEvent( g, GrenadeEventKind::Bounce )` (only when the bounce sound really plays, so the replay plays
    exactly the live sounds).
  - `CPlayerGrenade::Explode` -> `OnGrenadeEvent( g, GrenadeEventKind::Explode )` at the blast centre (after the wall offset), before the sound.
- `Frame()` samples every alive record at `kRecordHz` (30 Hz) next to the players: origin, angles, `kBrushExists | kBrushVisible` (visible cleared
  once `EF_NODRAW` is set at the explosion). A record whose edict is freed or reused (serial changed) is closed.
- The sample type is the existing `BrushSample` (time, origin, angles, flags, render fields unused): `BrushAt` already interpolates the origin and the
  angles by the shortest arc. Spin is at most 1080 deg/s, 36 degrees per sample: no aliasing.

### 2.2 Build (server)

- `OnKilled`: when the inflictor is a `CPlayerGrenade` (`pevInflictor` is the grenade; `Explode` passes `g.pev` to the damage), the build stores its
  record key as `killingGrenade`. A flashbang kill is a grenade kill too.
- `Advance` gains a step after the players: for each grenade record with samples in `[from, to]`:
  - the killing grenade: every sample in the window (`BrushWindow` gives the state at `from` for a grenade thrown before the window) and every event;
  - any other grenade: visibility at `kVisHz` (10 Hz) from the killer's recorded eye, inside `kViewConeDeg`, with `TF_Occlusion_ClearLine` against a
    box of +-4 u around the recorded origin (head = the origin); the visible times become intervals (`MergeIntervals`, `kLinger`); only samples and
    events inside an interval are sent. Traces count against `kMaxTracesPerFrame` like the players' (the build continues the next frame).
- The build log line gains `grenades=<sent keys> grenadeHidden=<keys> killingGrenade=<key|0>`.
- The final kill cam uses the same build (F8), so every watcher gets the same grenades.
- A grenade of a thrower who died or disconnected is still recorded (the record belongs to the grenade, not to the player); the kill is still a kill cam
  when the K5 rule holds at the explosion (unchanged; a disconnected thrower leaves no player killer and therefore no kill cam, as today).

### 2.3 Wire (`game_shared/tf_killcam.*`)

```cpp
enum class MsgType : unsigned char { ..., Grenade = 10, GrenadeEvents = 11 };
enum class GrenadeEventKind : unsigned char { Bounce = 1, Explode = 2 };
struct GrenadeEvent { float time; GrenadeEventKind kind; float origin[3]; };
constexpr int kMaxGrenadeRecords = 48;
constexpr unsigned char kGrenadeKilling = 1;		// header flag: the grenade that made this kill
// a grenade track chunk: key, weapon id, model index, the armed sequence, flags, samples (BrushSample: ms, origin 1/8 u, angles 16-bit, flags)
int EncodeGrenadeChunk( int key, int weaponId, int modelIndex, int sequence, unsigned char flags, const BrushSample *s, int count, float windowStart,
                        unsigned char *out, int cap, int &written );
bool DecodeGrenadeChunk( const unsigned char *in, int len, float windowStart, int &key, int &weaponId, int &modelIndex, int &sequence,
                         unsigned char &flags, std::vector<BrushSample> &appendTo );
int EncodeGrenadeEvents( int key, const GrenadeEvent *e, int count, float windowStart, unsigned char *out, int cap, int &written );
bool DecodeGrenadeEvents( const unsigned char *in, int len, float windowStart, int &key, std::vector<GrenadeEvent> &appendTo );
// which grenades go into a build: the killing one always, another only inside the killer's visible intervals
bool GrenadeSampleSent( bool killing, const std::vector<Interval> &visible, float t );
```

Chunks are streamed with the others (2 per viewer per frame, `kChunkBytes`), before `End`. A typical grenade kill adds about 2 KB.

### 2.4 Playback (client, `client/tf_killcam_client.cpp`)

- The client keeps up to `kMaxGrenadeRecords` grenade tracks per replay (cleared with the replay).
- `CreateEntities` poses each track that has a visible sample at the replay time, as `PoseBrushEntities` does: its own `cl_entity_t`, the recorded
  model (the p_ model, as live), the armed sequence, `curstate.iuser2 = tf_ground_weapon::MakeTag( weaponId )` (the live grenade's ground row tag, so
  it is drawn the same), origin / angles from `BrushAt`, `messagenum` current, added with `CL_CreateVisibleEntity( ET_NORMAL, ... )` under
  `g_puppetAdd` (so the live-entity suppression lets it through).
- Events at their time:
  - Bounce: the type's bounce sound (`tf_grenade::DefFor( weaponId )->bounceSound`, volume 0.5, `ATTN_NORM`, as live) as a positioned world sound
    (`ReplaySoundEntity` rule of P15cc.5: entity 0) at the event origin, on `CHAN_AUTO`, remembered in `g_played` and stopped at the replay end.
  - Explode, frag (`BlastKind::Frag`): the explosion sound (`explodeSound`, `explodeVolume`, `explodeAttn` of the row, as live) the same way; the
    fireball sprite (`sprites/zerogxplode.spr`, the same as the live `TE_EXPLOSION`, scale 8.0 = 80 / 10, 15 fps) made with `R_TempSprite` and marked
    with `MarkReplayTempEntity`; a dynamic light (radius 250, orange, 0.3 s) at the centre. No scorch decal (persistent world state, held back by the
    P15ca.18.3 rule) and no screen shake (the watcher was not there).
  - Explode, flashbang (`BlastKind::Flash`): its sound; the world effect of the live `TE_DLIGHT` (white, radius `blastRadius / 10` tens of units, life
    0.3 s, decay 8) as a client dynamic light, and a short white marked sprite. **No blinding:** the replay never calls the flash HUD effect or the
    tinnitus (`TF_ApplyFlash` is server-side for real players only, and the gate holds the live `Flash` / `Fade` messages from a watcher).
  - Sparks made by the engine's `R_SparkShower` cannot be marked (no handle) and are left out of the replay.
- Log (developer >= 1): `TFKILLCAM client grenade key=<k> weapon=<id> killing=<0|1> samples=<n> events=<n>` once per track;
  `TFKILLCAM client grenade event key=<k> kind=<bounce|explode> t=<s> at=(x y z)`.

### 2.5 The banner weapon (Q1.1, resolved: name the grenade)

`WeaponOf( killer, inflictor, id )` returns the grenade's `m_iWeaponId` when the inflictor is a `CPlayerGrenade`, else today's active weapon. The kill
cam banner then names the M61 (or the flashbang) for a grenade kill. One line, no other effect.

### 2.6 Anti-wallhack

Unchanged rules plus the human's Q1 answer: the killing grenade is the cause of death and is always sent (like the victim's own track); every other
grenade is sent only inside the killer's visible intervals. No live grenade is sent to a watcher (P15ca.18.3 unchanged).

## 3. Database, API, environment variables

None. Two new kill cam message types (10, 11) inside the existing `TFKillcam` user message. Server log additions in section 2.2.

## 4. Tests to define

New, `client/tf_killcam_selftest.cpp`:
- `TestGrenadeWire`: `EncodeGrenadeChunk` / `DecodeGrenadeChunk` round trip (key, weapon, model, sequence, flags, every sample's time within 1 ms,
  origin within 1/8 u, angles within 0.01 degree), a track split over two chunks keeps order, a truncated chunk is rejected; the same for
  `EncodeGrenadeEvents` (both kinds, origin, time).
- `TestGrenadeSelection`: `GrenadeSampleSent` killing -> true at every time, also outside every interval; not killing -> true only inside an interval
  (borders included, as `InIntervals`).
- `TestGrenadeWindow`: a grenade thrown 1 s before the window start gives its state at `from` as the first sample (`BrushWindow`), an exploded one
  ends with a not-visible sample.

New, `tf_test_killcam` stages (server, test build):
- `grenade`: with the staged scene, the bot throws an M61 at the host's feet (`TF_ThrowPlayerGrenade` with the bot aimed down, `tf_dev_grenade_fuse`
  1.5) and the host is killed by it; `check` asserts `TFKILLCAM start` with `weapon=<M61 id>`, a build line with `killingGrenade=<k>` and that key in
  `grenades=`, and the sent events contain one `Explode`.
- `grenade hidden`: the bot throws over a wall so the grenade leaves its view: the killing grenade is still sent with all its samples; a second
  grenade thrown by another bot behind a wall during the window is in `grenadeHidden`.
- `grenade final`: the round-winning kill is a grenade kill (the `final` stage with a grenade): `TFKILLCAM final start` carries the grenade.

Existing tests that must change: **none** (new message types; existing round trips unchanged).

Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch):
- A bot kills the host with a frag (personal kill cam): screenshots of the grenade in flight, at a bounce, and the explosion in the replay; the client
  log of the grenade track and events; the listener's note on the bounce and blast sounds.
- A round won by a grenade kill (final kill cam): the same for a watcher.
- The grenade out of the killer's sight for part of its flight (thrown over a wall): still drawn the whole way (screenshot behind the wall's edge).
- A flashbang going off in the killer's view in a replay: the light seen, the watcher not blinded (screenshot).
- The server log lines of what was sent (`grenades=`, `grenadeHidden=`).
- Real-build smoke run.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_killcam.{h,cpp}` | grenade wire, `GrenadeEvent`, `GrenadeSampleSent`, message types 10 and 11 |
| `server/tf_killcam_server.{h,cpp}` | grenade records, `OnGrenadeThrown`, `OnGrenadeEvent`, the build step, streaming, `WeaponOf`, the test stages, log lines |
| `server/tf_player_grenade.cpp` | the three hooks |
| `client/tf_killcam_client.cpp` | grenade tracks: decode, pose, events (sounds, sprite, light), clear |
| `client/tf_killcam_selftest.cpp` | the tests of section 4 |
| `TACTICAL_FORCE.md` | the kill cam section: grenades (P15cc.1), K7 lifted |
| hl `plans/.../p15cc1-killcam-grenade/` | this design, `implementation-plan.md`, `evidence/` |

## 6. Contract

```cpp
namespace tf_killcam_server
{
void OnGrenadeThrown( CBaseEntity *grenade, int weaponId );			// CPlayerGrenade::Throw
void OnGrenadeEvent( CBaseEntity *grenade, tf_killcam::GrenadeEventKind kind );	// BounceSound, Explode
}
```

plus the wire contract of section 2.3.

## 7. Question (resolved)

- **Q1.1 (banner weapon).** The kill cam banner names the killer's weapon; today, for a grenade kill, it names the weapon in his hand at the blast.
  Default included in this design: name the grenade (M61, flashbang).
  - **Answer (human, 2026-12-22): "Fix it".** The banner names the grenade (section 2.5).

## 8. Done when

The self-tests and the `grenade` stages pass; the screenshots show the grenade's flight, bounces and blast in a personal and a final kill cam, the
killing grenade even out of the killer's sight, and a replayed flashbang that does not blind; the existing `tf_test_killcam` stages still pass; x64
real and test builds clean; real-build smoke run clean.
