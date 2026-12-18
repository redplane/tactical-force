# P15ca.14: Killcam like Call of Duty (server-recorded replay through the killer's eyes): architecture design

- **Task:** P15ca.14 (`plans/2026-12-14_2026-12-18/p15ca14-killcam/`). Feature F15ca.14 (not in `features.md`; `description.txt` written by the architect from the human's request of 2026-12-19, as P15ca.13).
- **Depends on:** none to start. **Merges after P15ca.15** (spectator mode) and rebases on it (section 7). Builds on P13q (`server/tf_occlusion.*`), P15ca.6 (killer found in `PlayerKilled`), P15s / P15y (7 s respawn, `tf_respawn_protect`), P15az.7 (team rounds), P15o (bots), P15be.1 (intermission view in `V_CalcRefdef`).
- **Branches / worktree:** `D:\big-projects\hl-p15ca14`; fork `tf/p15ca14-killcam` from **`tf-base-284`**; hl `features/p15ca14-killcam` from `main`. Expected tag in the merge order of `../p15ca-execution.md`: `tf-base-287` (always "latest + 1" at merge time).
- **Status: READY.** No existing test changes (section 8.2). Decisions K1 to K10 and the final killcam F1 to F9 (the human's addition of 2026-12-19, section 2.6) of `description.txt` are architect defaults (approved by the human with the design, 2026-12-19).
- **Author:** architect agent, 2026-12-19. No production code.

## Goal

When another player kills a human in multiplayer, the server sends that human a recorded, anti-wallhack-filtered replay of the last 5 s seen from the killer's eyes, which the client plays with client-side puppets, then hands the dead player back to the normal flow (respawn or spectator); the kill that ends a round or a match is replayed the same way to every human on the server (final killcam), and the round restart and the end-of-match vote wait for it.

## 1. Why a server-recorded, client-played replay

GoldSrc has no replay system and the engine is never edited. Three options were weighed:

| Option | Verdict |
|---|---|
| Live view of the killer (CS death cam) | Not a killcam: shows the present, not how the player died. Rejected (K1). |
| Server replays the past by moving real entities | Would move the killer and others for every client. Impossible. |
| **Server records a short history of every player; on a kill it builds the window, filters it by what the killer could see, streams it to the victim; the victim's client draws it** | Chosen. The server stays the only judge of what is sent (anti-wallhack); bots are recorded like humans (they are players on the server); no engine change. |

## 2. Behaviour (server)

### 2.1 Recording (`server/tf_killcam_server.cpp`, every server frame from `StartFrame`)

- A ring buffer per player slot (1..32) at `tf_killcam::kRecordHz` = 30 Hz, holding `tf_killcam::kHistorySeconds` = 6 s (180 samples): `time`, origin, `v_angle` (pitch, yaw), view height (`view_ofs.z`, ducking included), `sequence`, `gaitsequence`, `frame`, `framerate`, the p_ model index (`weaponmodel`), the v_ model index (`viewmodel`), `weaponanim`, the time `weaponanim` last changed (detected by comparing with the previous sample), `alive`, `ducking`, team.
- A shot list per slot (ring of 64): `time`, weapon id; noted in the one server shot path `CServerWeaponLayerImpl::FireBullets` (`server/server_weapon_layer_impl.cpp`) for every player (bots too); a knife slash or stab is noted from the melee path (`server/tf_player_melee.cpp`) with its weapon id (sound only, no flash).
- A player's ring is cleared at his spawn (so a window never crosses a respawn: K2) and at disconnect.
- Bots: `pev->weaponanim` must change on a bot as on a human. The developer verifies it on a bot in step 1 of the plan; if the shared `SendWeaponAnim` path does not set `pev->weaponanim` for a fake client, it is set there (shared weapon code, no per-weapon change).

### 2.2 Trigger (`CBasePlayer::Killed`, after the existing kill bookkeeping)

`tf_killcam_server::OnKilled( victim, pevAttacker, pevInflictor )` starts a killcam when every one of `tf_killcam::Eligible(...)` holds:
`tf_killcam` cvar != 0, multiplayer rules, the victim is a human (not `FL_FAKECLIENT`), the killer entity (the attacker, or the owner of a grenade inflictor) is a player other than the victim, the inflictor is not the planted C4 (`TF_BombKind() == 2`), and the killer has at least `kMinWindow` = 1.0 s of history. Same rule under both rules classes (single-player never has a player killer: K10).

### 2.3 Build (spread over frames, during the 1.5 s death hold)

At `killTime + kAfter` (0.5 s, so the after part is recorded), the server builds the window `[max( killTime - kBefore, killerSpawnTime ), killTime + kAfter]` (`kBefore` 4.5 s):
1. Killer track: every killer sample in the window (always sent).
2. Victim track: every victim sample in the window (always sent; he is the target).
3. Other players: for each other player slot with samples in the window, visibility is sampled at `kVisHz` = 10 Hz: the killer's recorded eye (origin + view height) against the target's recorded box with the P13q target points and world trace (new `TF_Occlusion_ClearLine`, section 4.4), limited to a 120 degree horizontal cone around the killer's recorded yaw. Visible sample times become intervals widened by `kLinger` = 0.25 s each side and merged (`tf_killcam::MergeIntervals`); only samples inside an interval are sent. A player never visible is never sent.
4. Shots of the killer and of every sent player inside their sent intervals.
The traces are budgeted: at most `kMaxTracesPerFrame` = 300 per server frame for all killcams together; the build continues the next frame.

### 2.4 Streaming

Reliable `TFKillcam` messages to the victim only (`MSG_ONE`), each at most `kChunkBytes` = 1000 bytes of payload (the engine limit is 2048), at most 2 per victim per server frame: one `Begin` (killer index, victim index, weapon id, team of the killer, window start and length, kill time offset, sample counts), `Track` chunks (one player slot, its samples), `Shots` chunks, one `End`. A typical 5 s killcam with 3 visible players is about 8 KB: 4 to 6 server frames.

### 2.5 Playback state on the server

`Playing` from the moment the victim's client confirms `End` was received (client command `tf_killcam_ready`, so a late stream still plays from its start) or from `killTime + kDeathHold` (1.5 s), whichever is later, for the window length. While `Playing` or `Streaming`:
- `PlayerDeathThink` returns before the respawn and death-cam code (one early return guarded by `tf_killcam_server::Holds( this )`), except that the TDM / FFA forced respawn (`tf_respawn_protect`, 7 s) and a round restart still respawn the player; `Spawn` ends the killcam (`tf_killcam_server::Stop( pl, "respawn" )`).
- `SetupVisibility`: for a victim in a killcam, the **PVS** is taken at the current replay camera position (the killer's recorded eye at the playback time, computed by the server from the same samples) so brush entities (doors, lifts) near the camera are sent; the **PAS** stays at the victim's own position (no live sound from the killer's old spot).
- `AddToFullPack`: for a host in a killcam, every entity of a cull class (player, item, bomb: `tf_occlusion` class not `None`) other than the host itself returns 0. Brush entities and the world are sent as usual.
- Skip: `IN_JUMP` pressed (in `m_afButtonPressed`) during `Playing` calls `Stop( pl, "skip" )`. In classic deathmatch the press that skips is consumed (the dead player must release and press again to respawn: `PlayerDeathThink` already waits for "all buttons released").
- End: `Stop` sends `TFKillcam End-playback` (type 5), clears the state, and, in a mode where the player cannot respawn now, hands over to the spectator (after the P15ca.15 rebase: `tf_spectate_rules::StartDue( now, diedAt, holdUntil )` receives the killcam's end time as `holdUntil`).
- Log lines (both builds, `at_console`): `TFKILLCAM start victim=<i> killer=<i> bot=<0|1> weapon=<id> window=<s>`, `TFKILLCAM build players=<n> sent=<list of indices> hidden=<list> samples=<n> shots=<n> bytes=<n> chunks=<n> traces=<n> frames=<n>`, `TFKILLCAM play victim=<i>`, `TFKILLCAM stop victim=<i> why=<end|skip|respawn|round|disconnect|off>`, `TFKILLCAM skip-none why=<suicide|world|npc|bomb|bot-victim|off|short-history|singleplayer>`.

### 2.6 Final killcam (the human's addition, 2026-12-19: "when a round end (last kill), every body in the server will watch it")

- **Which kill (F1)**: `tf_killcam::FinalEligible( facts )`: the K5 killer rule (another player; a bot victim is allowed here) and the kill ends the round or the match:
  - Default round modes: `CTeamRoundModeBase::EndRound` with `Why::SfEliminated`, `Why::RebelsEliminated`, `Why::AllDead` or `Why::VipAssassinated`, and the server's last recorded player kill (time, killer, victim) happened within `kFinalKillMatch` = 1.0 s before the round end and its victim is the last one counted (eliminated team) or the VIP. Any other `Why` (`TargetBombed`, `BombDefused`, `TargetSaved`, `TimeUp`, `VipEscaped`, `VipNotEscaped`), or a last death that fails the killer rule: none (log `TFKILLCAM final-none why=<reason|suicide|world|npc|bomb>`).
  - Team Deathmatch and Free For All: `ITfGameMode::IsMatchWinningKill( killer )` true at the end of `PlayerKilled` (the P15ca.6 hook). A match ended by its time limit has none.
- **Viewers (F2)**: every connected human (not `FL_FAKECLIENT`), whatever his state. No human: none, and no wait.
- **Build once, send to all (F8)**: the same build as 2.3 (killer, victim, the players the killer could see), started at `killTime + kAfter`; the encoded chunks are kept once and streamed to each viewer at the 2.4 rate (2 chunks per viewer per frame). The P13q filter is the killer's view, the same data for everyone; while it plays, `InKillcam( host )` is true for every viewer, so no live player, item or bomb is sent to anyone (the round or match is over).
- **Replaces (F5)**: `StartFinal` stops every personal killcam that is streaming or playing (why `final`), including the victim's own; the victim is a viewer like the others.
- **Timeline (F3, F4)**: playback starts at `killTime + kFinalDelay` (1.0 s) or when the viewer's stream is complete, whichever is later (a viewer whose stream is late starts late and is cut at the common end). Common end = `killTime + kFinalDelay + window length`. `FinalHoldUntil()` = common end + `kFinalTail` (1.0 s); 0 when no final killcam runs.
  - Round modes: `EndRound` sets `m_phaseEnd = max( today's value, tf_killcam_server::FinalHoldUntil())` after calling `tf_killcam_server::OnRoundEnd( why, now )` (which starts the final killcam). Log `TFROUND restart-wait final=<s>`.
  - Match end (TDM, FFA, the round that wins a Default match): the intermission starts at the kill as today (`GoToIntermission`, `g_fGameOver`, players frozen); the client draws the final killcam over the intermission view; P15ca.17's vote begins at `max( now, FinalHoldUntil())` (its `holdUntil` argument, section 7). Until P15ca.17 is merged, `CHalfLifeMultiplay::Think` extends `m_flIntermissionEndTime` to at least `FinalHoldUntil() + mp_chattime` so the level does not change during the replay.
- **Alive players (F6)**: while it plays, an alive viewer is frozen like the round freeze time (no move, no fire: `tf_killcam_server::FreezesPlayers()` read where `tf_mode::RoundFrozen()` is read today, `pm_shared` max speed and the weapon fire gate), and the HUD is the banner: "ROUND-WINNING KILL" or "MATCH-WINNING KILL", killer (team colour), weapon, victim, "SPACE: skip", progress.
- **Skip (F7)**: Space ends it for that viewer only (`Stop( pl, "skip" )`: his live view returns, still frozen and still receiving no live entity until the common end); the hold time does not change.
- **After (F5)**: a dead viewer in a round mode returns to spectating (P15ca.15, `StartDue` with `holdUntil` = the common end); the restart then respawns everyone.
- **Off (F9)**: `tf_killcam 0`: no final killcam, `FinalHoldUntil()` 0, today's timing.
- **Spectators (P15ca.15)**: `tf_spectate::Think` does nothing while its player is a final-killcam viewer (the observer state is kept and resumes after).
- **Messages**: the `Begin` header carries a flags byte (bit 0 final, bit 1 match) and the victim's index; `Play` carries the common end so every client shows the same progress.
- **Log lines**: `TFKILLCAM final start killer=<i> victim=<i> why=<round|match> viewers=<n> bytes=<n>`, `TFKILLCAM final play viewer=<i>`, `TFKILLCAM final stop viewer=<i> why=<end|skip|disconnect>`, `TFKILLCAM final end hold=<s>`.

## 3. Behaviour (client)

- `client/tf_killcam_client.cpp` reads the messages into a `tf_killcam::Replay` (pure container). On `End` it sends `tf_killcam_ready`.
- Playback clock: client time from the `Play` message (type 4, sent by the server when it switches to `Playing`); the replay time is `windowStart + clock`.
- View: a new branch in `V_CalcRefdef`: a **final** killcam is checked first, before the intermission branch (it plays over the match-end intermission, F4); a personal killcam right after the intermission branch: `if( tf_killcam_client::Active()) V_CalcKillcamRefdef( pparams )`. Eye = the killer's samples interpolated linearly (origin, view height; angles by shortest arc). FOV = the normal FOV (zoom is not replayed).
- View model: the client view model entity (`GET_VIEWMODEL()`) is set each frame to the killer's recorded v_ model index and `weaponanim` sequence, its frame computed from the recorded start time of that animation (`(t - animStart) * fps`, from the model); the converted view-model settings of P15bu.1 apply as for the local player (they read the model). The P15r tilt is not applied (out of scope).
- Puppets: during playback, `HUD_AddEntity` returns 0 for every player entity and the local player is not drawn; `HUD_CreateEntities` adds one entity per sent track that has a sample at the replay time (the killer's own body is not drawn, as in first person). **Preferred technique:** reuse the player's own `cl_entity_t` (`gEngfuncs.GetEntityByIndex( slot )`; the server does not send live players during the killcam, so the slot is free) with `curstate` / `latched` / `origin` / `angles` overridden from the interpolated sample (sequence, gaitsequence, frame, framerate, weaponmodel, ducking origin), then `CL_CreateVisibleEntity( ET_PLAYER, ent )`, so the player renderer, its p_ weapon and the P13e back weapon work unchanged. **Fallback** (only if the spike of step 2 shows the renderer rejects it): a temporary entity copy with `player = 1`. The developer records which one was used.
- Shots: at each recorded shot time the client plays the weapon's fire sound (the registry's fire sound of that weapon id, `EV_PlaySound` at the shooter's interpolated position; for the killer at the camera) and a muzzle flash: on the killer's view model through the existing first-person flash path (`TF_VmFlash` / `HUD_MuzzleFlash` with the weapon id), on a puppet through `TF_RemoteMuzzleFlash` with the puppet's eye and forward.
- HUD: `client/hud_killcam.cpp` draws the banner (description) with the existing HUD fonts and team colours (P15ca.4); the other HUD elements check `tf_killcam_client::Active()` the way they check `m_iObserverMode` today (crosshair, ammo, health, radar, minimap, scope, meter: one shared helper `tf_killcam_client::HidesHud()`).
- Log lines (client, `Con_DPrintf`): `TFKILLCAM client begin killer=<i> tracks=<n> bytes=<n>`, `TFKILLCAM client play`, `TFKILLCAM client stop why=<...>`, `TFKILLCAM client puppet slot=<i> technique=<own|copy>` once per killcam.

## 4. Contract

### 4.1 `game_shared/tf_killcam.h` (new, pure, no engine calls; compiled into server and client)

```cpp
namespace tf_killcam
{
constexpr float kRecordHz = 30.0f, kHistorySeconds = 6.0f, kBefore = 4.5f, kAfter = 0.5f, kMinWindow = 1.0f;
constexpr float kDeathHold = 1.5f, kVisHz = 10.0f, kLinger = 0.25f, kViewConeDeg = 120.0f;
constexpr int kMaxTracesPerFrame = 300, kChunkBytes = 1000, kMaxChunksPerFrame = 2, kMaxShotsPerSlot = 64;
constexpr float kFinalDelay = 1.0f, kFinalTail = 1.0f, kFinalKillMatch = 1.0f;	// 2.6

struct Sample { float time; float origin[3]; float pitch, yaw; float viewHeight; short sequence, gaitSequence; float frame, framerate;
                short weaponModel, viewModel; unsigned char weaponAnim; float weaponAnimStart; bool alive, ducking; unsigned char team; };
struct Shot { float time; unsigned char weaponId; };
struct Interval { float from, to; };

enum class SkipWhy : unsigned char { None = 0, Off, SinglePlayer, BotVictim, Suicide, World, Npc, Bomb, ShortHistory };
struct KillFacts { bool enabled, multiplayer, victimIsBot, killerIsPlayer, killerIsVictim, killerIsNpc, inflictorIsBomb; float killerHistory; };
SkipWhy Eligible( const KillFacts &f );		// None = start a killcam
// 2.6: the final killcam. roundEndWhy = tf_round_rules::Why as int (0 for a TDM / FFA match end); lastKillAge = round end time - last player kill time
enum class FinalKind : unsigned char { None = 0, Round, Match };
struct FinalFacts { bool enabled, multiplayer, anyHuman; int roundEndWhy; bool matchWinningKill; bool killerIsPlayer, killerIsVictim, killerIsNpc, inflictorIsBomb; bool victimWasLastOrVip; float lastKillAge; float killerHistory; };
FinalKind FinalEligible( const FinalFacts &f );
float FinalEnd( float killTime, float windowLength );		// killTime + kFinalDelay + windowLength
float FinalHoldUntil( float finalEnd );				// finalEnd + kFinalTail
float RestartAt( float todaysRestart, float holdUntil );	// max; holdUntil 0 = today's
const char *SkipName( SkipWhy w );

struct Window { float from, to, killTime; };
Window MakeWindow( float killTime, float killerSpawnTime );	// from = max( kill - kBefore, spawn ), to = kill + kAfter

std::vector<Interval> MergeIntervals( const std::vector<float> &visibleTimes, float linger, float from, float to );	// sorted, clipped, overlaps merged
bool InIntervals( const std::vector<Interval> &iv, float t );
bool InViewCone( float viewerYawDeg, const float eye[3], const float target[3], float coneDeg );

// timeline of a victim: what the server does at `now`
enum class Phase : unsigned char { None = 0, Hold, Streaming, Playing, Done };
Phase PhaseAt( float now, float killTime, bool streamDone, bool clientReady, float playStart, float length );

// wire (the server writes, the client reads; little-endian bytes, positions as 1/8 u in 24 bits, angles as 16-bit, times as ms from the window start)
enum class MsgType : unsigned char { Begin = 1, Track = 2, Shots = 3, Play = 4, Stop = 5, End = 6 };
struct Header { unsigned char killer, victim, weaponId, killerTeam, flags; float windowLength, killOffset; unsigned short tracks, shots; };	// flags: 1 final, 2 match
int EncodeHeader( const Header &h, unsigned char *out, int cap );
bool DecodeHeader( const unsigned char *in, int len, Header &h );
// a track chunk: slot, first sample number, count, samples; returns bytes written (<= kChunkBytes) and how many samples fitted
int EncodeTrackChunk( int slot, const Sample *samples, int count, float windowStart, unsigned char *out, int cap, int &written );
bool DecodeTrackChunk( const unsigned char *in, int len, float windowStart, int &slot, std::vector<Sample> &appendTo );
int EncodeShots( int slot, const Shot *shots, int count, float windowStart, unsigned char *out, int cap, int &written );
bool DecodeShots( const unsigned char *in, int len, float windowStart, int &slot, std::vector<Shot> &appendTo );

// playback: the sample at t (linear between neighbours, angles by the shortest arc, discrete fields from the earlier one); false outside the track
bool SampleAt( const std::vector<Sample> &track, float t, Sample &out );
}
```

### 4.2 `server/tf_killcam_server.h` (new)

```cpp
namespace tf_killcam_server
{
void RegisterCvars( void );				// tf_killcam (FCVAR_SERVER, "1")
void Frame( void );					// StartFrame: record every player, advance builds and streams (trace budget)
void OnSpawn( CBasePlayer *pl );			// clears the ring; ends a killcam of this player ("respawn" or "round")
void OnDisconnect( CBasePlayer *pl );
void OnShot( CBasePlayer *pl, int weaponId );		// FireBullets / melee
void OnKilled( CBasePlayer *victim, entvars_t *pevAttacker, entvars_t *pevInflictor );
bool Holds( const CBasePlayer *pl );			// Streaming or Playing: PlayerDeathThink waits
bool InKillcam( const edict_t *host );			// AddToFullPack / SetupVisibility
bool CameraOrigin( const edict_t *host, Vector &out );	// the replay eye at the server's playback time
void OnButtons( CBasePlayer *pl );			// skip on IN_JUMP pressed
void ClientReady( CBasePlayer *pl );			// client command tf_killcam_ready
void Stop( CBasePlayer *pl, const char *why );
float EndTime( const CBasePlayer *pl );			// 0 when none; the spectator hand-over (section 7); a final-killcam viewer: the common end
// 2.6 final killcam
void OnRoundEnd( int roundEndWhy, float now );		// CTeamRoundModeBase::EndRound, before the restart time is set
void OnMatchWinningKill( CBasePlayer *killer, CBasePlayer *victim );	// end of PlayerKilled when IsMatchWinningKill
float FinalHoldUntil( void );				// round restart and vote hold; 0 = none
bool FreezesPlayers( void );				// alive players frozen while a final killcam plays
bool IsFinalViewer( const CBasePlayer *pl );
#ifdef TF_DEV_TESTS
void RegisterDevCommands( void );			// tf_test_killcam, tf_dev_killcam_dump
#endif
}
```

### 4.3 Client (new `client/tf_killcam_client.{h,cpp}`, `client/hud_killcam.cpp`)

```cpp
namespace tf_killcam_client
{
void Init( void );					// HOOK_MESSAGE( TFKillcam ), cvars
bool Active( void );					// playing now
bool HidesHud( void );
void CalcRefdef( struct ref_params_s *pparams );	// V_CalcKillcamRefdef
void CreateEntities( void );				// HUD_CreateEntities: puppets, view model, shot effects
bool SuppressEntity( int type, const struct cl_entity_s *ent );	// HUD_AddEntity: true = do not draw
}
```

### 4.4 `server/tf_occlusion.{h,cpp}` (changed: one new exported function, nothing else changes)

```cpp
// P15ca.14: the P13q line test between a recorded eye and a recorded player box (the same target points, margin and world trace), for the killcam build
bool TF_Occlusion_ClearLine( const Vector &eye, const Vector &absmin, const Vector &absmax, const Vector &head, edict_t *ignore );
```

### 4.5 Messages and commands ("API" of this task)

| Item | Direction | Contract |
|---|---|---|
| `TFKillcam` (new user message, size -1) | server -> the victim only, reliable | byte `MsgType`, then the encoded body of 4.1. `Stop` carries a byte why (0 end, 1 skip, 2 respawn, 3 round, 4 off). |
| `tf_killcam_ready` (client command) | victim -> server | no argument; ignored unless the sender has a killcam in `Streaming` state. |
| `tf_killcam` (server cvar, real game) | | `1` default; `0` no new killcam (a running one is stopped with why `off`). |
| `tf_test_killcam <stage>` (test build) | server console | stages `setup` (adds a bot, places it facing the host, gives it a gun), `kill` (the bot fires until the host dies), `check` (asserts the log facts of section 8.1), `final` (a round mode with one bot per team: the host's teammate bot is killed last by the enemy bot; asserts `TFKILLCAM final start ... viewers=` with the host, the host frozen, `TFROUND restart-wait`, the restart after `FinalHoldUntil`), `finalnone` (the round ends by `tf_dev` time-out: `final-none`); prints `TFKILLCAMTEST <stage>: ok|FAIL <what>`. |
| `tf_dev_killcam_dump` (test build) | server console | prints the last build (tracks, intervals, bytes). |

No database, no environment variable. Evidence runs use the existing `TF_LOADOUT_DIR`, `TF_NO_MOUSE`, `TF_INSTANCE`.

## 5. Files to create / change (fork `game/primext` unless noted)

| File | Change |
|---|---|
| `game_shared/tf_killcam.{h,cpp}` | new, pure module (4.1) |
| `server/tf_killcam_server.{h,cpp}` | new (4.2) |
| `server/player.h`, `server/player.cpp` | `Killed`: `OnKilled`; `PlayerDeathThink`: early return while `Holds`, `OnButtons`; `Spawn`: `OnSpawn`; members none (state lives in the module, per slot) |
| `server/client.cpp` | `StartFrame`: `Frame`; `ClientDisconnect`: `OnDisconnect`; `ClientCommand`: `tf_killcam_ready`; `SetupVisibility`: PVS at `CameraOrigin`; `AddToFullPack`: the cull-class early return for `InKillcam( host )` |
| `server/server_weapon_layer_impl.cpp`, `server/tf_player_melee.cpp` | `OnShot` |
| `server/tf_occlusion.{h,cpp}` | `TF_Occlusion_ClearLine` |
| `server/user_messages.{h,cpp}` | `gmsgTFKillcam` |
| `server/game.cpp` | `RegisterCvars`, dev commands |
| `client/tf_killcam_client.{h,cpp}`, `client/hud_killcam.cpp` | new (4.3) |
| `client/r_view.cpp` | the killcam branches of `V_CalcRefdef` (final: before intermission; personal: after intermission, before the spectator branch of P15ca.15) |
| `server/gamerules/tf_team_round_mode.cpp` | `EndRound`: `OnRoundEnd`, restart time `RestartAt` (2.6) |
| `server/gamerules/multiplay_gamerules.cpp` | `PlayerKilled` end: `OnMatchWinningKill`; `Think` while game over: the interim intermission hold (removed by P15ca.17's rebase, which holds the vote instead) |
| `game_shared/pm_shared` / `playermove.cpp`, the weapon fire gate (where `tf_mode::RoundFrozen()` is read today) | also frozen while `FreezesPlayers()` |
| `client/entity.cpp` | `HUD_AddEntity`: `SuppressEntity`; `HUD_CreateEntities`: `CreateEntities` |
| `client/hud.h`, `client/hud.cpp`, `client/hud_redraw.cpp` | the banner element; `HidesHud` checks in `hud_crosshair.cpp`, `ammo.cpp`, `health.cpp`, `hud_minimap.cpp`, `hud_sniper_scope.cpp`, `hud_meter.cpp` (one condition each, next to the existing `m_iObserverMode` check) |
| `client/tf_killcam_selftest.cpp` | new: `tf_killcam_selftest` (8.1) |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | the new sources |
| `TACTICAL_FORCE.md` | new section "Killcam (P15ca.14)" |
| hl: `README.md` | one paragraph (the killcam, Space to skip, `tf_killcam`) |
| hl: `plans/.../p15ca14-killcam/` | this folder, `implementation-plan.md`, `evidence/` |

## 6. Single-player / multiplayer

The trigger rule is one function used by both rules classes; single-player never meets "the killer is another player", so it never shows a killcam (K10). The evidence includes one single-player NPC death showing no killcam and no `TFKILLCAM start` line.

## 7. Overlap and merge (see `../p15ca-execution.md`)

Merges **after P15ca.15**. Rebase conflicts to expect: `server/player.cpp` (`PlayerDeathThink`: keep the spectator start of P15ca.15 and put the killcam early return before it; pass `tf_killcam_server::EndTime( this )` as `holdUntil` to `tf_spectate_rules::StartDue`), `client/r_view.cpp` (branch order intermission, killcam, spectator, camera, third person, first person), `client/entity.cpp` (both hooks: killcam suppression first), `client/hud*.cpp` (both hide conditions), `server/client.cpp` (different functions), `server/user_messages.*`, CMake lists, `TACTICAL_FORCE.md`. Until the rebase, the killcam's end in a round mode simply returns to today's dead view. The final killcam (2.6) adds the branch order final killcam, intermission, killcam, spectator, ... in `client/r_view.cpp` and the pause of `tf_spectate::Think` for a final viewer.

**P15ca.17 (merges after this task)**: its `tf_map_vote_server::Begin( now, holdUntil )` starts the vote's result stage at `max( now, holdUntil )`; P15ca.17's rebase passes `tf_killcam_server::FinalHoldUntil()` and removes this task's interim intermission hold in `CHalfLifeMultiplay::Think` (2.6). If P15ca.17 were merged first (allowed reorder), this task's rebase does the same wiring instead.

## 8. Tests

### 8.1 New

- `client/tf_killcam_selftest.cpp` (`tf_killcam_selftest`, test build): `Eligible` for every `SkipWhy` and the start case; `MakeWindow` (normal, spawn inside the window, kill at spawn + 0.5 s gives a window below `kMinWindow` and `ShortHistory`); `MergeIntervals` (empty, one time, overlapping, touching, clipped at both window ends, unsorted input); `InIntervals` borders; `InViewCone` (ahead, 59 and 61 degrees, behind, yaw wrap at 180); `PhaseAt` (each phase and every transition, a late stream, a client that never confirms plays at `kDeathHold`); encode / decode round trips for the header, a track chunk that does not fit in one chunk (two chunks, sample order kept), shots, position quantisation within 1/8 u, angles within 0.01 degree, a truncated buffer rejected; `SampleAt` (before, at, between, after, yaw across 180, discrete fields from the earlier sample).
- `tf_test_killcam` (server, test build) in multiplayer with one bot: `setup`, `kill`, `check` asserts `TFKILLCAM start ... bot=1`, a `build` line with the bot's index in `sent`, `play`, `stop why=end`, then the 7 s respawn (TDM) or the spectator hand-over (a round mode, after the rebase). A second bot placed behind a wall (on `tf_` test map or `de_dust2` positions given by the stage) must appear in `hidden`, not in `sent`.

### 8.2 Existing tests that change

None. (`tf_occlusion` gains a function; its existing tests are untouched. The round restart time is only lengthened when a final killcam runs; the round self-tests do not run one: `tf_killcam` is honoured and their kills are dev kills or bomb ends. If a round self-test turns out to end on a player kill and assert the 5 s restart, it sets `tf_killcam 0` in its setup: a test setup change, not an assertion change.)

### 8.3 Evidence (test build, own `dist`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, 1600x900)

TDM with bots (`tf_mode tdm`): screenshots of the death hold, three killcam frames (start, a shot with flash, the kill), the banner, the respawn at 7 s; a skip with Space (`TFKILLCAM stop why=skip`); bomb defuse round: killcam then the spectator view (after the rebase); classic: killcam then respawn by key; FFA; a second client (`TF_INSTANCE`) killed by a bot; a grenade kill; a knife kill; the wall case log; a suicide and a fall (no killcam); single-player NPC death (no killcam); 16 players with bots for 5 minutes (no overflow). Final killcam: bomb defuse with bots, the round-winning kill seen by the alive host and a dead spectating second client (screenshots of both, the banner "ROUND-WINNING KILL"), the restart wait in the log, Space skip on one client only; a round won by the bomb (none); TDM with a low kill limit: the match-winning kill seen by everyone, then the intermission (and, after the P15ca.17 rebase of that task, the vote starting after it). Real-build smoke run.

## Done when

The test and real builds succeed; `tf_killcam_selftest` and every existing self-test suite pass; `tf_test_killcam` passes in TDM and a round mode; the evidence above is in `evidence/`; the fork PR is merged and tagged; the hl PR bumps the gitlink.
