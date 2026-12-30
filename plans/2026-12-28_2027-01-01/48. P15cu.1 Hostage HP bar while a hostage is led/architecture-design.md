# P15cu.1 Hostage HP bar while a hostage is led - architecture design

- **Task:** 48, P15cu.1, feature F31 (`features.md` section P15cu). Decisions H115-H118, H120 (goal Q1-Q4, Q6) and Q12 (ghosts on cs_ follow every hostage rule).
- **Depends on:** none by the task list, but it reads the hostage control state that P15ct tasks **45** (strict follow, H104 hand-over) and **46** (zone run) change in `server/npc/npc_hostage.cpp` and `server/tf_hostage_server.{h,cpp}`. **Rebase order: 45 -> 46 -> 48** (branch from the `tf-base-N` that holds 45 and 46; if they are not merged yet, start on the latest tag and rebase; the only shared files are `server/tf_hostage_server.{h,cpp}` (new functions appended, no edit of theirs) and `client/tf_hostage_selftest.cpp` (new tests appended)). AC5's hand-over half needs 45.
- **Needed by:** 49 (the kill cam reuses the led rule, the per-team rule and the bar look), 56.
- **Code read:** PrimeXT `tf-base-451` (temporary worktree): `game_shared/tf_hostage_control.{h,cpp}` (`Control`, `Transition`: `StoppedBySf` keeps `LedBySf` while the hostage stops following, `StoppedByRebel` -> `GoingHome`, `LeaderDied` -> `Lost` / `GoingHome`), `server/npc/npc_hostage.h` (`ControlNow`, `Following`, `Cowering`), `server/tf_hostage_server.h` (`HostageEntities`, `RadarList`), `game_shared/tf_name_tags.{h,cpp}` (`ViewerOf`, `HealthPercent`, `Compare`, `SendDue`, `Classify`, `HudAllows`, `FilledPx`), `server/tf_name_tags_server.cpp` (`Frame`, the per-receiver cache), `client/tf_name_tags_client.cpp` (`Draw`, `HeadClear`, `DrawBar`), `server/user_messages.cpp`, `client/hud_msg.cpp`, `client/hud_redraw.cpp`, `server/npc/npc_hostage.cpp` (hull: stand 62 u, duck 36 u, origin at the feet).
- **Scope:** multiplayer only (hostage rounds, H3; H120: single-player has no hostages, nothing to draw). Every game play that runs a hostage round (Default and Ghost on cs_ maps, `tf_mode hostage`).
- **Branches:** PrimeXT `tf/p15cu1-hostage-hp-bar`; `hl` `features/p15cu1-hostage-hp-bar`.

## Goal

While a living player leads a hostage, his team (and a team-less spectator) sees a pale-yellow health bar above the hostage's head, with the health sent only to those clients.

## Design decisions (architect defaults, within H115-H118)

| # | Decision |
|---|---|
| D1.1 | **"Led" (H115)** = control state `LedByRebel` or `LedBySf` **and** the hostage is following its leader (`CNpcHostage::Following()`). A `LedBySf` hostage its rescuer stopped (H59: control stays `LedBySf`, not following) is **not** led: no bar (H118 "stopped"). Paused (a neutral in a gunfight under a Rebel lead) still follows: led. Held, Going home, Lost, Escaping alone, cowering, Rescued, Dead: not led. The leader's team is taken from the control state (`LedByRebel` -> Rebels, `LedBySf` -> Special Force), never from the player entity, so a ghost leader (a Rebel) needs no special case (Q12, AC8). |
| D1.2 | **Who receives (H116)** = the name-tag viewer rule `tf_name_tags::ViewerOf`: a human on team Rebel gets the Rebel-led hostages, on Special Force the Special Force-led ones, a human on no team in a team mode (a pure spectator) gets every led hostage. Dead and observing players keep their team (`m_tfTeam`), so a dead Rebel spectating anybody still gets the Rebel-led bars (AC6). Bots (`FL_FAKECLIENT`) get no message. Single-player and modes without teams: nobody. |
| D1.3 | **Wire:** a new user message **`TFHostHP`** (variable size): byte n, then n x ( short entity index, byte health % ). The health % is `tf_name_tags::HealthPercent` (ceil, 1..100: a living hostage never shows an empty bar, AC3). Nothing else is sent: no trait, no leader, no position (anti-wallhack: the client draws a bar only on a hostage entity it already has in the packet). |
| D1.4 | **When:** every server frame the list each human is owed is rebuilt and compared with what he was sent (`tf_name_tags::Compare`): a change of the set (a hostage became led, stopped being led, changed team, died, was rescued) is sent **at once** (same frame, H118); a change of health only is sent at most every `kValueResendGap` 0.1 s (AC3: within 0.2 s). An empty list is sent once when the last bar goes, then nothing (edge "0 led hostages"). A new receiver (put in server, map start) gets one full send. |
| D1.5 | **Look (H117):** one bar, 64 x 5 px (`kBarWidthPx`, `kHealthBarPx`), 1 px dark outline and dark empty part exactly as `tf_name_tags_client` draws a teammate's health bar, filled **pale yellow** (the hostage minimap colour `MinimapMath::kHostageRgb` { 1.0, 0.92, 0.45 } of `client/minimap_markers.h` = rgb 255 235 115; one constant `tf_hostage_hp::kBarRgb` checked against the minimap constant by the self-test), no armour bar, no name. Anchor: the hostage's origin (feet) + `maxs.z` of its entity state (62 standing, 36 ducked) + 6 u; the visibility point is origin + `maxs.z` - 6 u. |
| D1.6 | **Draw rule (H117 = the name-tag rules):** drawn only when `tf_name_tags::HudAllows` passes (hud_draw on, HUD not hidden, no intermission, no kill cam, no sniper scope, no flash white-out, multiplayer with teams), the hostage entity is in the current packet and not `EF_NODRAW`, its anchor is in front of the camera and the bar fully on screen, the head point is within `kMaxRangeU` 2048 u (52 m) of the view origin, and one point trace from the camera to the head point is clear of the world (`HeadClear`, the same trace as name tags). Several bars: the farthest first. Name tags and bars are drawn in one pass order: name tags first, then hostage bars (both farthest first within their own list; they never overlap the same entity, no flicker). |
| D1.7 | **Clean-up:** the client store is cleared on `Reset` (InitHUD, ResetHUD, VidInit) and by every message (the message is the whole list). The server cache is cleared at `ServerActivate`, `ClientPutInServer`, `ClientDisconnect`, and the round reset sends the (empty) list because every hostage is re-created (new entity indexes, the set changed). |

## Database changes

None.

## API changes

None (no HTTP API). Game wire: new user message `TFHostHP` (server -> client, `MSG_ONE`, variable size, D1.3). An older client has no hook and the engine skips it by size.

## Environment variables

None.

## Contract

### 1. Pure rules: `game_shared/tf_hostage_hp.{h,cpp}` (new; client and server DLL; no engine calls)

```cpp
namespace tf_hostage_hp
{
enum class LedTeam : unsigned char { None = 0, Rebels = 1, SpecialForce = 2 };	// the values of tf_teams::Team for the two teams
constexpr int kMaxHostages = 32;					// = tf_hostage_server::kMaxRecords (the self-test checks they agree)
constexpr unsigned char kBarRgb[3] = { 255, 235, 115 };		// the pale yellow of the hostage minimap marker (self-test: round( 255 x MinimapMath::kHostageRgb ))
constexpr float kAnchorAboveU = 6.0f, kHeadBelowTopU = 6.0f;	// anchor = feet + top + 6; visibility point = feet + top - 6
constexpr float kStandTopU = 62.0f, kDuckTopU = 36.0f;		// the hull tops (used when the entity state carries no maxs, and by the kill cam from its ducked flag)

// D1.1: control (tf_hostage_control::Control as int) + following -> the team that leads it; None for every not-led state, an out-of-range control, or !following
LedTeam LedTeamOf( int control, bool following );
// D1.2: does this receiver get a hostage led by `led`? viewer = tf_name_tags::Viewer as int (None 0, Teammates 1, Everyone 2), viewerTeam = tf_teams::Team as int
//   None -> false; led None -> false; Everyone -> true; Teammates -> viewerTeam == (int)led
bool Shows( int viewer, int viewerTeam, LedTeam led );

struct Entry { unsigned short ent; unsigned char health; };		// entity index (33..2047), health % 1..100
struct List { int n; Entry e[kMaxHostages]; };
// Set when the set of entity indexes differs (order-insensitive), else Values when a health differs, else None (tf_name_tags::Change values)
int Compare( const List &sent, const List &now );			// returns (int)tf_name_tags::Change
int Encode( const List &l, unsigned char *out, int outSize );		// byte n, n x ( u16 little-endian ent, u8 health ); bytes written; 0 when outSize < 1; n clamped to what fits
bool Decode( const unsigned char *in, int size, List &out );		// false and out.n = 0 on: size < 1, n > kMaxHostages, size != 1 + 3n, health 0 or > 100, ent 0
// D1.5: the anchor / head heights above the feet for an entity top (maxs.z); top <= 0 or NaN -> ducked ? kDuckTopU : kStandTopU
float AnchorHeight( float top, bool ducked );
float HeadHeight( float top, bool ducked );
}
```

### 2. Server: `server/tf_hostage_hp_server.{h,cpp}` (new)

```cpp
namespace tf_hostage_hp_server
{
void Reset( void );				// ServerActivate: every receiver cache invalid
void OnPutInServer( int index );		// a forced full send to this receiver
void OnDisconnect( int index );
void Frame( void );				// StartFrame (after tf_name_tags_server::Frame): build, compare, send TFHostHP; logs TFHOSTHP
int BuildFor( int receiver, tf_hostage_hp::List &out );	// the list this receiver is owed now (also the test stage); returns n
#ifdef TF_DEV_TESTS
bool DevSent( int receiver, tf_hostage_hp::List &out );	// the last list sent to him (false: none yet)
int DevSends( int receiver );				// how many TFHostHP messages he got this map
#endif
}
```

- `BuildFor` walks `tf_hostage_server::HostageEntities` (living, not rescued), casts to `CNpcHostage`, `LedTeamOf( (int)h->ControlNow(), h->Following())`, `Shows( ViewerOf( mode, mp, team ), team, led )` -> entry ( `entindex`, `HealthPercent( health, max_health )` ).
- `Frame`: humans only (`FL_FAKECLIENT` skipped, its cache invalidated); `Compare` + `tf_name_tags::SendDue`; `MESSAGE_BEGIN( MSG_ONE, gmsgTFHostHP, nullptr, pl->pev )`.
- **Log (both builds, `at_console`):** `TFHOSTHP send client=<i> team=<rebel|sf|none> n=<n> list=<ent>:<pct>,... change=<set|values>` per send; at most one `values` line per client per second (a `set` line always).

### 3. Client: `client/tf_hostage_hp_client.{h,cpp}` (new)

```cpp
namespace tf_hostage_hp_client
{
int MsgTFHostHP( const char *pszName, int iSize, void *pbuf );	// replaces the whole store; logs "TFHOSTHP client n=<n> list=<ent>:<pct>,..." (Con_DPrintf)
void Reset( void );					// InitHUD, ResetHUD, VidInit
void Draw( float flTime );				// CHud::Redraw, right after tf_name_tags_client::Draw
bool Has( int ent, int &health );			// self-test / dev dump
int Count( void );
// the one bar painter shared with the kill cam (task 49): the outline, the dark empty part and the pale-yellow fill at a projected anchor; false when the bar is not fully on screen
bool DrawBarAt( float anchorX, float anchorY, int healthPct );
}
```

- `Draw` mirrors `tf_name_tags_client::Draw` (same `HudAllows`, `Classify` with a `Candidate` filled from the hostage entity: `inPacket` = `messagenum` matches, `noDraw` = `EF_NODRAW`, `hasTeamColour` = true, `spectator` = false), `HeadClear` from `GetVieworg()`, the farthest first, and one `TFHOSTHP draw drawn=<n> <skip>=<n> ...` line when it changes (at most every 0.25 s). The local `HeadClear` / `DrawBar` helpers of `tf_name_tags_client.cpp` move to a small shared internal header `client/tf_overhead_draw.h` (static inline `HeadClear`, `DrawBar`) used by both files, with no behaviour change for name tags.

### 4. Wiring

- `server/user_messages.{h,cpp}`: `int gmsgTFHostHP`; `REG_USER_MSG( "TFHostHP", -1 )` with the comment of D1.3.
- `server/client.cpp` (`StartFrame` line 1030 calls `tf_name_tags_server::Frame`) and the call sites of `tf_name_tags_server::Reset / OnPutInServer / OnDisconnect`: the same four calls for `tf_hostage_hp_server`.
- `client/hud_msg.cpp`: `gEngfuncs.pfnHookUserMsg( "TFHostHP", tf_hostage_hp_client::MsgTFHostHP )`; the `Reset` next to `tf_name_tags_client::Reset`.
- `client/hud_redraw.cpp`: `tf_hostage_hp_client::Draw( flTime )` after `tf_name_tags_client::Draw`.
- CMake: `game_shared/tf_hostage_hp.cpp` in `client/CMakeLists.txt` and `server/CMakeLists.txt`; `tf_hostage_hp_server.cpp` in the server list, `tf_hostage_hp_client.cpp` in the client list.

## Tests to define

- `client/tf_hostage_selftest.cpp` (`tf_hostage_selftest`), new:
  - **`TestHostageHpLed`:** `LedTeamOf` for every `Control` x following: `LedByRebel`+following -> Rebels, `LedBySf`+following -> SpecialForce; `LedBySf` not following (stopped, H59) -> None; Held, GoingHome, Lost, EscapingAlone, Rescued, Dead (following true or false) -> None; control -1 and `Count` -> None.
  - **`TestHostageHpShows`:** viewer None -> false for every team; Teammates Rebel sees Rebels only, Special Force sees SpecialForce only; Everyone sees both; led None -> false for every viewer; viewerTeam 0 with Teammates -> false.
  - **`TestHostageHpWire`:** Encode / Decode round trip of 0, 1 and 32 entries (ent 33 and 2047, health 1 and 100); short buffer, n 33, size mismatch, health 0, health 101, ent 0 each -> false with n 0; `Compare` Set on a changed set (order-insensitive), Values on a health change only, None on equal; `kMaxHostages == tf_hostage_server`'s 32 (by literal, the selftest has no server header), `kBarRgb` equals round( 255 x `MinimapMath::kHostageRgb` ).
  - **`TestHostageHpHeights`:** `AnchorHeight( 62, false ) == 68`, `( 36, true ) == 42`, `( 0, false ) == 68`, `( NaN, true ) == 42`; `HeadHeight` 56 / 30.
  - **`TestHostageHpClientStore`:** `MsgTFHostHP` with a 2-entry buffer -> `Count() == 2`, `Has` both; an empty message -> 0; a bad message -> 0 (the store is cleared, never left stale).
- `server/tf_hostage_test.cpp` (`tf_test_hostage`), new stage **`hpbar <rebel|sf|takeover|handover|stop|health|spectator|states>`** on a cs_ map with a second human client (`+maxplayers 4`, listen server; the second client joins the other team) and bots; each prints `TFHOSTAGETEST hpbar-<case> PASS|FAIL <why>` from `DevSent` per receiver:
  - `rebel` (AC1): a Rebel bot leads a hostage (Use within 2 m, `RebelLead`); every Rebel human's last list holds it, the Special Force human's holds nothing; bots got no send (`DevSends` 0).
  - `sf` (AC2): the mirror with a Special Force bot calling it.
  - `health` (AC3): the led hostage is set to 40 HP; within 0.2 s the Rebel's list says 40; at 0.4 HP it says 1.
  - `stop`, `states` (AC4): the leader's second Use, a rescue, a kill, Lost (leader killed with no hand-over candidate), Escaping alone, Held, Going home, a cowering hostage: the hostage is out of every list in the same frame (`set` line with the frame time equal to the event's).
  - `takeover`, `handover` (AC5): a Special Force call takes a Rebel-led hostage: in the same frame the Rebels' list loses it and the Special Force list gains it; `handover` (needs task 45): the leader is killed with a second Special Force bot within 10 m: the Special Force list keeps it with no frame without it.
  - `spectator` (AC6): the second human is moved to Spectator (no team): his list holds every led hostage; then he joins Special Force and is killed: watching a Rebel, his list holds no Rebel-led hostage.
  - Every existing `tf_test_hostage` stage and `tf_hostage_selftest` / `tf_nametags_selftest` keep passing.
- **Evidence (manual, test build, `TF_LOADOUT_DIR` scratch, run.bat 1600x900, no mouse capture):** cs_office and cs_italy, Default and Ghost (AC8: a ghost bot leads a hostage home; the Special Force client shows no bar; the bar is the same whether the ghost is faded or still), screenshots for AC1, AC2, AC3 (40 %), AC7 (behind a wall: no bar; 60 m: none; scope; flash; `hud_draw 0`), the `TFHOSTHP` server and client lines; a real-build smoke run.

### Existing tests that must change

None.

## Files to create / change (PrimeXT)

- Create: `game_shared/tf_hostage_hp.{h,cpp}`, `server/tf_hostage_hp_server.{h,cpp}`, `client/tf_hostage_hp_client.{h,cpp}`, `client/tf_overhead_draw.h`.
- Change: `client/tf_name_tags_client.cpp` (uses `tf_overhead_draw.h`, no behaviour change), `server/user_messages.{h,cpp}`, `server/client.cpp` and the other call sites of `tf_name_tags_server::Reset / OnPutInServer / OnDisconnect / Frame` (the same four calls), `client/hud_msg.cpp`, `client/hud_redraw.cpp`, `client/CMakeLists.txt`, `server/CMakeLists.txt`, `client/tf_hostage_selftest.cpp`, `server/tf_hostage_test.cpp`, `TACTICAL_FORCE.md` ("Hostage rescue on cs_ maps": a subsection "Hostage HP bar (P15cu.1, H115-H118, H120)").
- `hl`: this folder's `evidence.md` and small images, the gitlink bump.

## Done when

The self-tests and the `hpbar` stages pass, the evidence shows AC1-AC9 on cs_office and cs_italy (Default and Ghost), clean x64 real and test builds, a real-build smoke run with a clean `engine.log`, the PR merged, `tf-base-N+1` tagged and the gitlink bumped.

## Status

**Ready** (no existing test changes). Start after 45 and 46 are merged (or rebase on them).
