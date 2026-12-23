> CHANGE 2026-12-24 (the human, verbatim): "I don't want the teammate completely hidden to Rebel, the rebel will see the same thing as Special force sees".
> Recorded by the developer on the main session's authority. This SUPERSEDES the "not sent to a Rebel" parts (Q7, Q9, Q10) below: a Rebel teammate, a Rebel spectator,
> a dead Rebel and a Rebel kill-cam watcher see a living ghost exactly as the Special Force do (not shown when still, 5-10 % when moving, 10 % for 1 s after a knife
> attack; the 40 % teammate view is gone, replaced by the Special Force rule). Q8 stays: the teammate gets the name + health + armour tag at the ghost's head, also while
> he is still and not drawn (the TFTagPos stream, Rebel clients only). The Q10 test pins (40 % / 102) now expect the Special Force amounts. A Rebel spectator whose
> camera watches a still ghost still gets an undrawn camera-only entity (nothing is drawn). Spectator / kill cam: the Special Force view, plus the tag where the tag rules allow it.
> 


# P15cg.2: The ghost is hidden from his teammates; they see only his name, health and armour: architecture design

- **Task:** P15cg.2 (`plans/2026-12-21_2026-12-25/p15cg2-ghost-hidden-from-teammates/`), feature F15cg.2, decisions Q7 to Q10 and Q14.
- **Depends on:** none (P15cf.7, P15cf.11, P15ca.15, P15ca.20 are merged; fork `519c3c0d`, `tf-base-338`). Build order Q14: after P15cg.3 (no shared
  code is required; if P15cg.3 is merged first, branch from its tag so `server/tf_killcam_server.cpp` and `server/tf_spectate.cpp` rebase cleanly).
- **Branches:** fork `tf/p15cg2-ghost-hidden-from-teammates` from the latest `tf-base-N`; hl `features/p15cg2-ghost-hidden-from-teammates` (or the
  sprint branch).
- **Status: ready.** Existing self-tests change, approved by the human (Q10, 2026-12-23): listed below. No `delta.lst` change. No minimum-client
  change (D2.4: an old client draws nothing for the one entity still sent, and simply shows no tag for a hidden ghost).
- **Author:** architect agent, 2026-12-23. Code read at fork `519c3c0d`. No production code.

## Goal

A living ghost's body (and everything drawn on it) is sent to no human client but himself under the teammate view; his Rebel teammates (alive, dead,
spectating) see his overhead tag (name, health, armour) at his head from a separate, Rebel-only position stream; the Special Force view, the kill cam
for Special Force watchers and everything else stay as P15cf.7 / P15cf.11 made them.

## Findings (code, confirmed)

- **The send decision:** `AddToFullPack` (`server/client.cpp:1473-1478`) calls `tf_ghost_server::Decide( host, ent, amt )` for every other player;
  `Decide` (`server/tf_ghost_server.cpp:311-343`) uses `tf_ghost_rules::ViewOf( host->m_tfTeam )` (Rebel -> Teammate, else Enemy) and
  `RenderAmtFor( Teammate, ... )` = 102 always (`game_shared/tf_ghost_rules.cpp:137-144`). A dead or spectating Rebel keeps `m_tfTeam` Rebel, so he
  is a Teammate viewer today (P15cf.7 D7.2). The ghost's own client (`host == ent`) is `NotGhost`.
- **Carried gear is not a separate entity:** a carried weapon is `EF_NODRAW`, `modelindex 0` (`server/weapons.cpp:776-790`); the weapon in hand is
  the player's `weaponmodel`, the back weapon and the back shield are client-side entities built from the player's state
  (`client/tf_back_weapon_draw.cpp:449-516`, they need the player in the packet), the C4 on the back is a body group. Not sending the player hides all
  of it.
- **The spectator camera reads the watched player's entity:** `V_CalcSpectatorRefdef` (`client/r_view.cpp:1131-1183`) takes `GET_ENTITY( target )`
  `->origin` and `->angles` for the in-eye and the chase view. A watched entity that is not sent freezes the camera (accepted by P15cf.7 D7.7 for a
  Special Force spectator of a still ghost; **not acceptable** for the Rebel spectators, who watch their ghost teammates all the time).
- **`EF_NODRAW` cannot hide a sent player without breaking that camera:** the engine's `CL_LinkPlayers` skips an `EF_NODRAW` player **before**
  updating its `origin` (`engine/client/cl_frame.c:1027`). A player filtered in `HUD_AddEntity` (return 0) still gets its interpolated origin and
  angles (`cl_frame.c:1060-1078`, the add comes last), which is how the in-eye body is hidden today (`client/entity.cpp:59-60`).
- **Name tags:** the server's `TFTags` list (`server/tf_name_tags_server.cpp:52-71`) already includes a ghost teammate for a Rebel viewer (only
  non-Rebel viewers skip ghosts, P15cf.7 D7.10) and carries health and armour percent; the client draws a tag only for a subject whose entity is in
  this frame's packet (`client/tf_name_tags_client.cpp:121-128`, `Skip::NotInPacket`). `Classify` (`game_shared/tf_name_tags.cpp:136-150`) gives
  the rules (Self, Watched in-eye, in packet, no-draw, shadow-only, spectator, no team, behind the camera, off screen, beyond 52 m, behind a wall).
- **Kill cam:** the Rebel watcher's stream (`chunksTeam`) is encoded by `EncodeTracks( Teammate )` with every ghost sample set to 102
  (`server/tf_killcam_server.cpp:486-505`); the client puppet skips a sample with `renderAmt` 255 (`client/tf_killcam_client.cpp:697`) while the victim
  marker (`DrawMarker`, `:848`) still reads the victim's samples. The HUD (tags) is hidden while a kill cam plays (`HudAllows( killcam )`).
- `renderfx` 73 is `kRenderFxTfShadowOnly` (`game_shared/weapons/tf_occlusion.h:67`); 74 is free (`common/const.h:739-762`).

## Decisions

| # | Decision |
|---|---|
| D2.1 | **Teammate view = not sent** (Q7): `tf_ghost_rules::RenderAmtFor( Teammate, look )` returns -1 for every look (still or moving, striking). `kTeammateOpacity` (0.40) is removed. A Rebel host, alive, dead or spectating, gets no packet entry for a living ghost (`NotSent`), so the body, the weapon in hand, the shield, the C4 on the back and the back weapon are gone for him. The Special Force (and no-team) view is unchanged (`Enemy`: not sent when still, 13-26 moving or striking, D7.7 kept). `NoShadow` is unchanged. The ghost's own client stays `NotGhost`. Dead ghosts are not ghosts (as today): their body is sent normally. |
| D2.2 | **The one exception: the camera of a Rebel spectator watching that ghost** (Q9, chase or in-eye). `Decide` returns the new `SendDecision::CameraOnly` when the host is a spectator whose `tf_spectate::WatchedPlayer( host )` is this ghost and the view is Teammate. `AddToFullPack` then sends the entity whatever the P13q decision says, with `renderfx = kRenderFxTfCameraOnly` (74), `rendermode = kRenderTransTexture`, `renderamt = 0`, `EF_NOSHADOW`, and no gear: `weaponmodel = 0`, `weaponanim = 0` (back weapon model) and the back-weapon id cleared in `playerclass` (pose bits kept). The client drops a `kRenderFxTfCameraOnly` player in `HUD_AddEntity` (never drawn, origin and angles still interpolated for the camera) and `tf_back_weapon_draw` skips it. The renderamt 0 also keeps an older client from drawing it. This is the only way the camera of a Rebel spectator keeps working; nothing of the body is drawn (Q9: "a spectator watching a ghost in the chase camera sees no body"). Logged as `state=camera`. |
| D2.3 | **The tag of a hidden ghost** (Q8) comes from a new Rebel-only user message **`TFTagPos`** (unreliable, `MSG_ONE_UNRELIABLE`), 20 Hz (`kPosGap` 0.05 s) per human receiver while its list is not empty, plus one empty message when it becomes empty. Body: byte n (at most `kMaxPos` 20, nearest first), then n x ( byte index, byte flags (bit 0 ducking), int16 x, int16 y, int16 z ) = 8 bytes each (origin rounded to 1 u, clamped to +-32767; at most 161 bytes, under the 192-byte user-message limit). A subject is listed for receiver r only when `tf_name_tags::HiddenPosFor` says so: a Ghost match, r's team is Rebel (alive, dead or spectating; never a Special Force or no-team receiver, never a bot), the subject is a living ghost in r's `TFTags` list (so the same teammate rules), not r himself, not r's watched player (D2.2 sends that one), and within `kMaxRangeU + kPosMarginU` (2048 + 256 u) of r's view origin (`pev->origin + pev->view_ofs`). Health and armour keep coming from `TFTags` (unchanged). No new information reaches the enemy: the stream never goes to a Special Force or no-team client; the teammate's position is already on the Rebel's minimap. |
| D2.4 | **Client tag:** `tf_name_tags_client` keeps a `PosTrack` per index from `TFTagPos` (a message replaces the whole set: an index not listed is dropped at once). In `Draw`, a subject whose entity is not in this frame's packet uses the track instead: position = `PosAt( now - kPosDelay 0.1 s )`, linear between the two latest samples (no extrapolation), the duck flag of the newer one; a track older than `kPosStale` 0.5 s is absent. Such a candidate counts as in the packet (`inPacket` true, `noDraw`/`shadowOnly`/`spectator` false) and then goes through the unchanged `Classify`: 52 m, on screen, behind the camera, the head trace (a wall hides it), the HUD rules (no tag in the kill cam, in a scope, while flashed). A `kRenderFxTfCameraOnly` subject in the packet is the watched player: new pure field `Candidate::cameraOnly` -> `Skip::Watched` (the spectator bar names him, no tag over the camera). The tag disappears when the ghost dies (he leaves `TFTags` and `TFTagPos`). |
| D2.5 | **Kill cam** (Q9): the Teammate stream sets every ghost sample of every slot but the killer's to `renderAmt` 255 (`kRenderAmtStill`, "not drawn"); samples are kept (not cut) so the victim marker still finds a ghost victim. The Enemy stream is unchanged (still ghosts cut, 13-26 moving). The killer's slot is never cut (P15cg.3 D3.6 decides its value). No tag in the kill cam (unchanged `HudAllows`). |
| D2.6 | **Logs** (server, both builds, the existing rate limit of 1 line per pair per second): `TFGHOST view ghost=<n> client=<n> view=<enemy|teammate> state=<still|faded|strike|hidden|camera> amt=<0-255>`; `hidden` is the teammate `NotSent`, `camera` is D2.2. Server `TFTAGS pos client=<n> n=<k>` (aiconsole, on a change of k); client `TFTAGS pos n=<k>` (`Con_DPrintf`, on change). The kill-cam `TFGHOST killcam view=teammate slot=<n> hidden=<count>` replaces the teammate line of `EncodeTracks`. |
| D2.7 | **Unchanged:** the Special Force view, the radar (teammates as today), bots (they do not render; P15cf.9 / P15cf.10 senses), blood, a thrown flashbang, a dropped or planted C4, sounds and footsteps, the test-build `tf_dev_ghost_reveal` (1 = everyone sees ghosts at 100 %, 2 = enemy opacity also when still, 3 = as a normal player), single-player and the other game plays (`MatchOn` false: `IsGhost` false). |

## Database changes / API changes / Environment variables

None. New user message `TFTagPos` (D2.3). No new cvar.

## Contract

```cpp
// game_shared/tf_ghost_rules.h (P15cf.2 file)
// removed: kTeammateOpacity
int RenderAmtFor( View v, const GhostLook &g );			// Teammate -> -1 always (D2.1); Enemy unchanged
enum class Send : unsigned char { NotSent = 0, Faded, CameraOnly };
Send SendFor( View v, const GhostLook &g, bool hostWatchesThisGhost, int &renderAmt );	// Teammate: watched -> CameraOnly, else NotSent; Enemy: RenderAmtFor (-1 -> NotSent, else Faded with the amount)

// server/tf_ghost_server.h
enum class SendDecision : unsigned char { NotGhost = 0, NotSent, Faded, CameraOnly };	// CameraOnly appended (D2.2)

// server/tf_spectate.h
int WatchedPlayer( const CBasePlayer *pl );			// the target index while spectating in the in-eye or chase view, else 0

// game_shared/weapons/tf_occlusion.h (beside kRenderFxTfShadowOnly)
constexpr int kRenderFxTfCameraOnly = 74;			// a sent player drawn by nobody: the camera of the spectator watching a hidden ghost

// game_shared/tf_name_tags.h (P15ca.20 file): add
constexpr float kPosGap = 0.05f, kPosMarginU = 256.0f, kPosDelay = 0.1f, kPosStale = 0.5f;
constexpr int kMaxPos = 20, kPosBytes = 8;
struct Pos { unsigned char index; bool ducking; float x, y, z; };
struct PosList { int n; Pos p[kMaxPos]; };
int EncodePos( const PosList &l, unsigned char *out, int outSize );	// byte n, then n x 8 bytes; returns the bytes written (0 when outSize < 1); n clamped to what fits
bool DecodePos( const unsigned char *in, int size, PosList &out );	// false and out.n = 0 on a short or bad message (n > kMaxPos, size != 1 + n x 8)
// D2.3: does receiver get the position of this subject? viewerRebel: the receiver's team is Rebel; subjectGhost: a living ghost; inTagList: the subject is in the receiver's TFTags list
bool HiddenPosFor( bool matchOn, bool viewerRebel, bool viewerIsBot, bool subjectGhost, bool inTagList, bool isSelf, bool isWatched, float dist );
struct PosTrack { bool hasA = false, hasB = false; float tA = 0.0f, tB = 0.0f; Pos a = {}, b = {}; };
void PushPos( PosTrack &t, const Pos &p, float now );		// B becomes A, p becomes B
bool PosAt( const PosTrack &t, float now, float out[3], bool &ducking );	// at now - kPosDelay, linear between A and B (clamped to them); false when no sample or B is older than kPosStale
// Candidate gains: bool cameraOnly;	Classify: after Self, cameraOnly -> Skip::Watched

// server/user_messages.{h,cpp}: int gmsgTFTagPos = REG_USER_MSG( "TFTagPos", -1 );
// client/tf_name_tags_client.h: int MsgTFTagPos( const char *pszName, int iSize, void *pbuf ); bool HiddenPos( int index, float now, float out[3], bool &ducking );
```

## Files to change (fork `redplane/PrimeXT`)

- `game_shared/tf_ghost_rules.{h,cpp}` (D2.1, `SendFor`), `server/tf_ghost_server.{h,cpp}` (`Decide` -> `SendFor`, `CameraOnly`, the log states).
- `server/client.cpp` (`AddToFullPack`: `CameraOnly` is sent whatever the occlusion says, with the D2.2 state; `NotSent` as today).
- `server/tf_spectate.{h,cpp}` (`WatchedPlayer`).
- `game_shared/weapons/tf_occlusion.h` (`kRenderFxTfCameraOnly`).
- `client/entity.cpp` (`HUD_AddEntity`: drop a `kRenderFxTfCameraOnly` player), `client/tf_back_weapon_draw.cpp` (skip it).
- `game_shared/tf_name_tags.{h,cpp}` (D2.3, D2.4 pure parts, `Candidate::cameraOnly`), `server/tf_name_tags_server.cpp` (the `TFTagPos` pass in
  `Frame`), `server/user_messages.{h,cpp}`, `client/hud_msg.cpp` (hook), `client/tf_name_tags_client.{h,cpp}` (store, `Draw` uses it).
- `server/tf_killcam_server.cpp` (`EncodeTracks( Teammate )`: ghosts 255, D2.5).
- Tests: `client/tf_ghost_selftest.cpp`, `client/tf_name_tags_selftest.cpp`, `server/tf_ghost_test.cpp`, `server/tf_name_tags_server.cpp`
  (`tf_test_nametags` gains `ghostpos`).
- `TACTICAL_FORCE.md` (Ghost visibility: teammates see the tag, not the body; overhead names: the hidden-ghost position stream).
- hl: gitlink bump, `implementation-plan.md`, evidence.

## Tests to define

Client self-test `tf_ghost_selftest` (pure):
- `TestRenderAmt` (changed row, Q10): `RenderAmtFor( Teammate, still / run / slash )` -> -1 (was 102); the generic `RenderAmt( 0.40 ) == 102` row
  stays (it tests `RenderAmt`, not the teammate view).
- `TestSendFor` (new): Teammate not watching, still / running / striking -> `NotSent`; Teammate watching -> `CameraOnly` (amount untouched); Enemy
  still -> `NotSent`, running at 250 -> `Faded` 26, walking -> `Faded` 13, striking while still -> `Faded` 26, Enemy watching a still ghost ->
  `NotSent` (D7.7 kept).

Client self-test `tf_name_tags_selftest` (pure, new rows; nothing existing changes):
- `TestPosWire`: 0, 1 and 20 entries survive `EncodePos` / `DecodePos` (index, duck flag, coordinates rounded: 100.4 -> 100, -2047.6 -> -2048,
  40000 -> 32767, -40000 -> -32767); a truncated message, n = 21 and a size mismatch -> false with n 0; `outSize` too small -> fewer entries.
- `TestHiddenPosFor`: true only for match on, Rebel, human receiver, living ghost subject in the tag list, not self, not watched, dist <= 2304;
  false when each one of those is flipped (Special Force receiver, a bot receiver, a dead ghost, not in the list, self, watched, dist 2304.1, NaN).
- `TestPosTrack`: one sample -> that position; two samples 0.05 s apart -> the midpoint at the right delayed time; before A -> A, after B -> B; B older
  than 0.5 s -> false; the duck flag of B.
- `TestClassifyCameraOnly`: a candidate with `cameraOnly` -> `Watched`; `Self` still wins over it.
- `TestPosStore`: `MsgTFTagPos` with two entries then one -> the dropped index is absent at once; an empty message clears all.

Server in-game test `tf_test_ghost view` (test build, `tf_mode ghost`, a de_ map, bots; `TFGHOSTTEST`; changed rows approved by Q10):
`server/tf_ghost_test.cpp:308` and `:338` become "a Rebel teammate does not get the still ghost / the running ghost (`NotSent`)" (were `Faded` 102);
new rows: a dead Rebel host -> `NotSent`; a Rebel spectator chasing the ghost -> `CameraOnly`; a Special Force host unchanged (still -> `NotSent`,
running -> 26); the ghost's own host -> `NotGhost`; a Special Force spectator chasing a still ghost -> `NotSent` (D7.7).

Server in-game test `tf_test_nametags ghostpos` (test build; a Ghost match with a Rebel host and a bot ghost teammate placed with `tf_test_nametags
place`; `TFTAGSTEST`): the host's `TFTagPos` list holds the ghost within 2304 u and not beyond; a Special Force host's list is always empty (the
message is never sent to him); the ghost's own host never lists himself; a dead ghost leaves the list within one send.

Kill cam (in `tf_test_ghost view` or the existing kill-cam stage): a stream recorded with a moving ghost puppet gives the teammate encoding
`renderAmt` 255 for every ghost sample (count kept), the enemy encoding 13-26.

Existing tests that must change (approved by the human, Q10): `client/tf_ghost_selftest.cpp:181` (Teammate 102 -> -1), `server/tf_ghost_test.cpp:308`
and `:338` (Faded 102 -> NotSent). No other existing test changes.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch; a second client or bots)

From a Rebel teammate: a still and a running ghost (no body, the tag with name, health and armour at his head, moving smoothly); the same ghost from a
Special Force view (unchanged: nothing still, faint moving); the server log with `TFGHOST view ... view=teammate state=hidden` and the client log with
`TFTAGS pos`; a Rebel spectator in the chase view of a ghost (no body, the camera follows him) and in the in-eye view; a kill cam watched by a Rebel
(no ghost body, no tag); self-test and in-game test PASS lines. Real-build smoke run (quiet `engine.log`, no `Host_Error`) and a single-player smoke
run.

## Risks

- **D2.2 is a narrow exception to "sent to no human client except himself"**: the Rebel spectator watching that ghost receives an entity that is never
  drawn, because the stock engine and the spectator camera need it. It carries no model (renderamt 0, filtered, no gear) and goes only to a teammate.
  If the human wants it strictly never sent, the alternative is to move the spectator camera to the server-sent spectator origin and a new angle
  field (larger change, not designed).
- The tag of a hidden ghost moves on a 20 Hz unreliable stream with 0.1 s of delay; on a lossy link it can lag a little behind a fast ghost
  (250 u/s = 25 u per delay). Judged on screenshots.

## Done when

The self-tests (with the three approved test changes) and the in-game tests pass, both builds compile, the evidence shows each view, the smoke runs
are clean and `TACTICAL_FORCE.md` documents the rules.
