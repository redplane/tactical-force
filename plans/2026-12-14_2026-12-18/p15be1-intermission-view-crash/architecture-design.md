# P15be.1: the intermission view is always valid; a match end never crashes: architecture design

- **Task:** `p15be1-intermission-view-crash/`. Feature **F15be.1** (goal `../p15be-intermission-crash/goal.md`, Q1-Q8, all decided by the main
  session 2026-12-15 on the human's authorization).
- **Depends on:** none in P15be. Builds on P13q (anti-wallhack culling in `AddToFullPack`), P15ax.3 (locked rules, `mp_chattime`, next map), P15s /
  P15y / P15az.7 (the TDM, FFA and team-round match ends), all at **tf-base-235**.
- **Branches:** fork `tf/p15be1-intermission-view-crash` from the latest `tf-base-N` (tf-base-235 today), tag **tf-base-236** (or the next free one after
  a rebase); hl `features/p15be1-intermission-view-crash`, which bumps the `game/primext` gitlink.
- **Status: READY.** No existing test changes (section 6.4). One wording gap in the evidence list is resolved here, not by the human (D11).
- **Author:** architect agent, 2026-12-15. No production code.

## 0. Root cause

**Conclusion: a stale pointer across a map change (use after free).** `client/r_view.cpp` keeps the intermission view entity in the global
`cl_entity_t *v_intermission_spot`, sets it once (only while it is NULL) and never clears it. The first intermission of a client session stores
`clgame.entities + 1` (the local player; no map has a spot that reaches the client, 0.3). At the map change after that intermission the engine frees
the whole client entity array and allocates a new one. The **second** intermission of the same session skips the choice (the pointer is not NULL) and
line 684 reads `v_intermission_spot->origin` from the freed block: access violation.

### 0.1 The ffa15 run had two maps in one client session (evidence of P15bd.1)

`p15bd1-dropped-weapon-cleanup/evidence/ffa15.tfedicts.txt` holds two maps, not one: lines 1-7 are de_dust2_cz (`used` 177-190, `func_illusionary:31`)
up to `t=365.1`, where the kill limit ended the first FFA match; then `t=5.0 why=start used=130` again (no `func_illusionary`: another map chosen by
`tf_next_map`) with census lines up to `t=245.0`; the log stops there, with no `t=305` line. So the first intermission (end of match 1) went through and
the map changed; the crash came at the **end of the second match**, between `t=245` and `t=305` of the second map: the second intermission of the
session. `tdm15.tfedicts.txt` has the same shape (map 1 to the time limit at `t=605.1`, map 2 from `t=5.0` to the harness stop `t=286.5 why=cmd`) and
did **not** crash: its second match never ended, so the stale pointer was never read. Both runs fit the cause; no other suspect explains why the first
intermission worked and the second crashed.

### 0.2 What the engine does at the map change (read only, `engine/xash3d-fwgs`)

- `svc_changing` (sent by every `CHANGE_LEVEL`, MP `ChangeLevel()` after `mp_chattime`, SP `trigger_changelevel`): `cl_parse.c` 2581-2600 calls
  `CL_ClearState()` then `CL_InitEdicts( maxclients )`.
- `CL_ClearState()` (`cl_main.c` 1613) calls `CL_FreeEdicts()` (`cl_game.c` 1026: `Mem_Free( clgame.entities )`) and `memset( &cl, 0 )`, which also
  sets `cl.intermission = 0`. `CL_InitEdicts` (`cl_game.c` 1002) does `Mem_Calloc` of a **new** `clgame.entities`.
- `CL_ParseServerData` then calls the client's `HUD_VidInit` (`cl_parse.c` 800) on every map, change or new connection.
- `CL_GetLocalPlayer()` (`client.h` 927) is `CL_GetEntityByIndex( cl.playernum + 1 )`: NULL only while `clgame.entities` is NULL ("client entities are
  not initialized yet"). The array is re-created in the same parse that frees it, so while a game frame is drawn the local player is never NULL.
- Why a fault and not quiet garbage: `clgame.entities` is `maxEntities` (2048 here) x `sizeof( cl_entity_t )` (three `entity_state_t` plus 64
  `position_history_t`, about 3 KB) = about 6 MB. Xash's zone allocator uses `malloc`/`free`; the Windows heap serves a block that large with its own
  virtual allocation and returns it to the system on `free`, so a read through the old pointer faults unless the new array happens to land at the same
  address (then the view silently uses entity 1 of the new map: no crash, still wrong per Q3). The fault is therefore likely but not certain on every
  second intermission; step 7.1 reproduces it on the unfixed build.

### 0.3 The other suspects

| Suspect | Finding | Covered by |
|---|---|---|
| Stale `v_intermission_spot` across matches / maps | **The cause** (0.1, 0.2). Also within one map nothing ever resets it, so a second intermission without a map change (none today) would reuse the first spot. | D1, D2 |
| NULL local player | Not reachable while a frame is drawn (0.2). `V_FindIntermisionSpot` returns it unchecked and line 684 dereferences it unchecked, so it stays a latent crash. | D3 (no pointer is ever dereferenced without a check; fallback chain) |
| `spotindex[-1]` | Real (`RANDOM_LONG( 0, j )` is inclusive, then `spotindex[j-1]`): with 2 or more spots, 1 draw in `j+1` reads `spotindex[-1]` (stack garbage, then `GET_ENTITY( garbage )` is NULL or a wrong entity). Unreachable today only because no spot ever reaches the client; it becomes reachable as soon as Q4 is done. | D4 (pure `ChooseSpot`) |
| Spots never sent | Confirmed. `CInfoIntermission::Spawn` sets `effects = EF_NODRAW` and no model; `AddToFullPack` returns 0 at its first test (`effects == EF_NODRAW`) and again at the model test, so the `EFLAG_INTERMISSION` line (client.cpp 1473) is dead code. Also: even if sent, the spot's aim (`v_angle`, set in `Think` from its target) is not what `AddToFullPack` sends (`GetAbsAngles()`), and a far spot would be dropped by the PVS test. | D5, D6 (Q4 done in this task: small) |
| Old client fallback used the player entity's origin | `ent->origin` of the local player is the hull centre, about 28 u below the eye; the player view (Q2) is `simorg + viewheight`. Not a crash; corrected. | D3 |
| Old client read `ent->origin` of a spot | The engine fills `ent->origin` only in `CL_LinkPacketEntities`, which skips entities with no model or `EF_NODRAW` (`cl_frame.c` 1103); `curstate` is filled for every packet entity (`CL_ProcessPacket`, `cl_frame.c` 622). An invisible spot must be read from `curstate.origin` / `curstate.angles`. | D3 |

### 0.4 Everything else that runs at the start, during and at the end of an intermission (Q5, AC6)

| Path | Checked | Result |
|---|---|---|
| Server: who gets `EFLAG_INTERMISSION` | Only `info_intermission` (client.cpp 1473), never reached. | Replaced by the spot branch (D5). |
| Server: start (`GoToIntermission`, `SVC_INTERMISSION` to all) | Sets `g_fGameOver`; `PlayerThink` clears buttons; `Mode()->Think` only runs `DevPump` while `g_fGameOver` (tf_match_mode.cpp 57). No pointer kept. | No change; a log line (D9). |
| Server: a client joining during the intermission | `InitHUD` sends `SVC_INTERMISSION` (multiplay_gamerules.cpp 339): the client's first frames can already be intermission frames, with no non-intermission frame between. | Covered by the reset in `HUD_VidInit` (D2). |
| Server: end (`ChangeLevel`, `tf_next_map`, `g_fGameOver = FALSE` in `CWorld::Spawn`) | The TDM run passed it with 8 bots (0.1). | No change. |
| Server: bots (SyPB) during the intermission | Fake clients get no packets; their buttons are cleared like a human's. The P15bd.1 TDM / FFA runs passed the first intermission and the map change with 8 bots. | No change. |
| Server: `StartDeathCam` (`RANDOM_LONG( 0, 3 )` walk) | Uses its own server-side walk and `v_angle`; not involved (out of scope per the goal). | No change; `v_angle` keeps its meaning (D6). |
| Client: `V_CalcRefdef` other branches | Not run during the intermission. `V_CalcThirdPersonRefdef` (r_view.cpp 754) dereferences `GET_LOCAL_PLAYER()` unchecked: same file, same class of bug, never NULL while drawing. | One NULL guard added (D8). |
| Client: HUD at intermission (`HUD_INTERMISSION` items: scoreboard, say text; score panel, round clock) | `hud_round_clock.cpp` checks its local player; the scoreboard and say text hold no entity pointers; minimap, crosshair and scope switch off on `m_iIntermission`. | No change. |
| Client: the view model | `GET_VIEWMODEL()` returns `&clgame.viewent` (never NULL); `view->model = NULL` hides it. | Kept, with a NULL check (D3). |
| Client: input | `input_xash3d.cpp` 148 stops movement on `m_iIntermission`; its local player use is checked. | No change. |
| Client: other unchecked `GetLocalPlayer()` uses (entity.cpp 305, gl_shadows.cpp 374, gl_studio_draw.cpp 391 / 414 / 2621) | Not intermission paths and never NULL while a frame is drawn (0.2). | No change; recorded, no follow-up needed. |

No other crash cause found; nothing needs a follow-up.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | No pointer survives a frame | `v_intermission_spot` is deleted. The chosen view is latched **by value** (origin and angles copied) in a `tf_intermission_view::Latch`; no `cl_entity_t *` is kept between frames. | 0.1, AC2, AC3: the crash class (a pointer into a freed or reused entity array) cannot exist. |
| D2 | When the view is chosen again | The latch arms on every drawn frame with `pparams->intermission == 0` and on `HUD_VidInit` (every map load, map change, reconnect, new connection). The first intermission frame after an arm chooses; later intermission frames reuse the latched values (no jump). | Q3, AC3, edge "reconnect", edge "the match ends again on the same map". The engine zeroes `cl.intermission` at every map change (0.2), so even without the `HUD_VidInit` reset the next intermission chooses again; the reset covers a join straight into an intermission. |
| D3 | What the view shows (fallback chain) | 1. A spot: a random present spot (D4), its `curstate.origin` and `curstate.angles`. 2. No spot: the player's view at that frame, `pparams->simorg + pparams->viewheight` and `pparams->cl_viewangles`, when `GET_LOCAL_PLAYER()` is not NULL. 3. Else the previous drawn frame's `vieworg` / `viewangles` (kept by value at the end of every `V_CalcRefdef`), or, on the very first frame, `pparams->vieworg` / `viewangles` as the engine filled them. The weapon is hidden (view model `model = NULL`, NULL-checked) and the idle sway applied (`v_idlescale` 1), as today. | Q1, Q2, AC1, AC2. The player view is the eye (simorg + viewheight), not the hull centre the old code used. |
| D4 | The spot choice | Pure `tf_intermission_view::ChooseSpot( list, count, draw )`: only present entries count; returns the index of the `(draw mod presentCount)`-th present entry, `-1` when none. The caller passes `draw = (unsigned)RANDOM_LONG( 0, 0x7fffffff )` (modulo bias below 1e-8 for any real spot count). No upper limit on the list (a `std::vector`): more than 16 spots all count, each equally likely. | Q1, Q7, AC1, AC8, edge "> 16 spots"; removes `spotindex[-1]`. |
| D5 | Spots reach every client (Q4) | **In this task (small).** A new first branch of `AddToFullPack`: an `info_intermission` edict (cheap test first: `effects == EF_NODRAW` and `modelindex == 0`, then the class name) is filled by `tf_intermission_server::FillSpotState` and sent to every client **whatever the PVS**: `modelindex 0`, `effects EF_NODRAW`, `eflags EFLAG_INTERMISSION`, `SOLID_NOT`, `MOVETYPE_NONE`, origin and the spot's view angles (D6). The client engine stores it in `curstate` and never draws it (`CL_LinkPacketEntities` skips no-model / `EF_NODRAW`). The dead `EFLAG_INTERMISSION` lines further down are removed. | Q4, AC4. Always sent (not only during the intermission) so the first intermission frame already has them; a static entity costs no delta bytes after its first packet. |
| D6 | The spot's direction | `CInfoIntermission` gets a saved `Vector m_vecViewAngles`: set in `Spawn` from its map `angles`, replaced in `Think` by the aim at its `target` when the target exists (PrimeXT's `VectorAngles` already gives a view pitch: positive looks down). `v_angle` keeps its current value and meaning (the death camera still reads it). The class declaration moves from `player.cpp` to `server/info_intermission.h` so `AddToFullPack` can read it. | Q1 "looking the way the spot looks (its target, as the map maker set it)"; death camera out of scope. The sign of a map `angles` pitch is verified on a screenshot (7.6). |
| D7 | Anti-wallhack (P13q) | The spot branch returns before `TF_Occlusion_Decide` and touches only `info_intermission` edicts; every player, item, bomb and shadow-only decision is taken exactly as before. A spot carries only a map position and a direction (map data the client already has in the BSP); it says nothing about players. | AC4; P13q unchanged. |
| D8 | One more guard | `V_CalcThirdPersonRefdef`: return early when `GET_LOCAL_PLAYER()` is NULL. Nothing else outside the intermission path changes. | AC6 (0.4). |
| D9 | Log lines (both builds) | Client, once per intermission: `TFINTERMISSION client n=<serial> view=<spot\|player-view\|previous-frame> ent=<index\|-1> spots=<present>/<flagged> origin=<x> <y> <z> angles=<p> <y> <r> map=<level>`. Server, once per intermission start (MP `GoToIntermission`, SP `CChangeLevel::ExecuteChangeLevel`, the dev command): `TFINTERMISSION server begin rules=<multiplay\|singleplay> mode=<mode name> map=<map> spots=<n>`. | AC7; evidence counting. |
| D10 | SP / MP | One client rule (r_view.cpp is shared), one server rule (`AddToFullPack` runs for SP and MP). SP reaches it through `trigger_changelevel` (or the dev command, D12). | Parity rule (2026-12-02), Q6. |
| D11 | "classic on the kill limit and on the time limit" (AC5, AC9) | **Not a human decision; a fact:** since P15ax.3 the classic mode has no frag or time limit (`mp_fraglimit` / `mp_timelimit` locked to 0, multiplay_gamerules.cpp 196-200), so a classic match never ends by itself. The classic rows of the evidence end the match with the test-build command `tf_dev_match_end` (the same `EndMultiplayerGame` a `game_end` entity calls) and say so. The kill limit and the time limit are exercised in FFA and TDM (both have them). | AC5 / AC9 wording vs the locked rules; the implementation result states the substitution. |
| D12 | Test-build helpers | `tf_dev_match_end` (end the match now, any mode, SP too), `tf_dev_intermission_spot add\|aim\|clear\|list` and the cvar `tf_dev_intermission_autospots <n>` (spots at the first n spawn points on every map start), client `tf_dev_intermission_dump`. No installed map has an `info_intermission` (checked: de_dust2_cz, fy_dust_c11, as_oilrig, the tf_ test maps, valve de_crossfire), so maps with 1, several and more than 16 spots come from these. | Q6, Q8, AC9 "a test-build command may provide them". |

## 2. Database / API / network / environment variables

- Database: none. API: none. Version (`tf_version.h`): unchanged (the wire format of `entity_state_t` does not change; an old client simply also
  receives the spots and, today, crashes the same way it already does).
- Network: `info_intermission` entities are now in every client's packet entities (invisible, D5). No new message.
- New real-game cvar or setting: none.
- Environment variables: none new. The evidence runs set the existing `TF_LOADOUT_DIR` (`<worktree>\.tools\loadout`), `TF_EXPECT_KIND`,
  `TF_NO_MOUSE=1`.
- Test build only: `tf_dev_match_end`, `tf_dev_intermission_spot`, `tf_dev_intermission_autospots`, `tf_test_intermission` (server);
  `tf_intermission_selftest`, `tf_dev_intermission_dump` (client).

## 3. Contract

### 3.1 `client/tf_intermission_view.{h,cpp}` (new, pure: no engine headers, no globals other than the latch object owned by the caller)

```cpp
namespace tf_intermission_view
{
struct SpotCandidate
{
	int   entIndex;   // client entity index (for the log)
	bool  present;    // in the latest packet (curstate.messagenum == the local player's)
	float origin[3];  // curstate.origin
	float angles[3];  // curstate.angles (view convention)
};

enum class Source : unsigned char { Spot = 0, PlayerView = 1, PreviousFrame = 2 };

// -1 when list is nullptr, count <= 0 or no entry is present; else the index in list of the (draw mod presentCount)-th present entry
int ChooseSpot( const SpotCandidate *list, int count, unsigned draw );

// chosen >= 0 -> Spot; else playerReadable -> PlayerView; else PreviousFrame
Source Resolve( int chosen, bool playerReadable );

// "spot", "player-view", "previous-frame"; any other value -> "?"
const char *SourceName( Source s );

class Latch
{
public:
	void Reset();                       // forget the chosen view (HUD_VidInit); the next intermission frame chooses
	bool Begin( bool intermission );    // once per drawn frame: true exactly on the first intermission frame after Reset() or after a frame with
	                                    // intermission == false; false otherwise; a frame with intermission == false clears Has()
	void Store( Source s, int entIndex, const float origin[3], const float angles[3] );	// copies the values
	bool Has() const;
	Source Kind() const;
	int EntIndex() const;
	const float *Origin() const;
	const float *Angles() const;
	int Serial() const;                 // intermissions begun since the object was made (Begin() returned true); Reset() does not clear it
};
}
```

### 3.2 `client/r_view.cpp` (changed)

- Delete `cl_entity_t *v_intermission_spot`, `MAX_SPOTS` and `V_FindIntermisionSpot`.
- New file-static `tf_intermission_view::Latch g_intermissionView`, `Vector g_lastVieworg, g_lastViewangles`, `bool g_haveLastView`.
- `void V_ResetIntermission( void )` (new, declared in `client/view.h` or the header that declares `V_CalcRefdef`): `g_intermissionView.Reset()`,
  `g_haveLastView = false`. Called from `HUD_VidInit` (`client/cdll_int.cpp`).
- `V_CalcRefdef`: after the pause test, `const bool begin = g_intermissionView.Begin( pparams->intermission != 0 );` then the branches as today, with
  `V_CalcIntermisionRefdef( pparams, begin )`; at the end of every branch, `g_lastVieworg / g_lastViewangles = pparams->vieworg / viewangles`,
  `g_haveLastView = true`.
- `static void V_ChooseIntermissionView( ref_params_s *pparams )` (new): collects the candidates (entities `maxclients + 1` to `max_entities - 1`,
  `GET_ENTITY( i )` non-NULL, `curstate.eflags & EFLAG_INTERMISSION`, `present` = local player NULL or same `curstate.messagenum`), calls
  `ChooseSpot` and `Resolve`, fills the view per D3, `Store`s it, prints the D9 client line.
- `V_CalcIntermisionRefdef( ref_params_s *pparams, bool begin )`: `if( begin ) V_ChooseIntermissionView( pparams );` then, when `Has()`, copies the
  latched origin and angles into `pparams`; hides the view model (NULL-checked); the idle sway as today.
- `V_CalcThirdPersonRefdef`: NULL guard on `GET_LOCAL_PLAYER()` (D8).

### 3.3 Server: the spot entity and `AddToFullPack`

`server/info_intermission.h` (new): the `CInfoIntermission` declaration moved out of `player.cpp`, plus

```cpp
	DECLARE_DATADESC();                 // m_vecViewAngles saved (FIELD_VECTOR); BEGIN_DATADESC in player.cpp
	const Vector &ViewAngles( void ) const { return m_vecViewAngles; }
private:
	Vector m_vecViewAngles;             // D6: the map angles, or the aim at the target once found
```

`server/tf_intermission_server.{h,cpp}` (new):

```cpp
namespace tf_intermission_server
{
bool IsSpot( const edict_t *ent );     // ent valid, effects == EF_NODRAW, modelindex == 0, class name info_intermission (in that order)
int  FillSpotState( struct entity_state_s *state, int e, edict_t *ent );  // D5 fields; returns 1
int  CountSpots( void );               // info_intermission entities in the world
void LogBegin( void );                 // the D9 server line
#ifdef TF_DEV_TESTS
void RegisterDevCommands( void );      // tf_dev_match_end, tf_dev_intermission_spot, tf_dev_intermission_autospots, tf_test_intermission
void OnServerActivate( void );         // creates the autospots
#endif
}
```

`server/client.cpp` `AddToFullPack`: first statement `if( tf_intermission_server::IsSpot( ent )) return tf_intermission_server::FillSpotState( state,
e, ent );`; the `FClassnameIs( ..., "info_intermission" )` block is removed. `ServerActivate` calls `OnServerActivate()` (test build).

### 3.4 Test-build commands (server, `#ifdef TF_DEV_TESTS`)

| Command | Behaviour |
|---|---|
| `tf_dev_match_end` | MP: `g_pGameRules->EndMultiplayerGame()` in any mode (classic included), log `TFINTERMISSION dev match-end mode=<m>`. SP: sends `SVC_INTERMISSION` to all (the message `trigger_changelevel` sends), logs the D9 server line, and `<mp_chattime>` seconds later (clamped 1-120) changes level to the current map (`CHANGE_LEVEL( current, NULL )`), the same path as a level change. A second call during the intermission does nothing. |
| `tf_dev_intermission_spot add [x y z pitch yaw]` | Creates an `info_intermission` at the given place, or at player 1's eye (`origin + view_ofs`) with his `v_angle`; logs `TFINTERMISSION dev spot add ent=<i> origin=... angles=...`. |
| `tf_dev_intermission_spot aim <player>` | Creates a spot 200 u behind and 100 u above that player (a bot), with an `info_target` at his origin as its `target`: after its `Think` the view must show him in the middle (screenshot 7.6). |
| `tf_dev_intermission_spot clear` / `list` | Removes every `info_intermission` / prints each one (index, origin, view angles). |
| cvar `tf_dev_intermission_autospots <n>` (default 0) | On every map start (`ServerActivate`), creates `n` spots at the first `n` spawn points (`info_player_deathmatch`, then `info_player_start`): origin + 64 u up, yaw of the spawn, pitch 15 (looking slightly down). Survives map changes, so the twice-in-a-row runs have spots on every map. |
| `tf_test_intermission` | Live self-test (6.2). |

Client (test build): `tf_dev_intermission_dump` prints the candidates the client sees now (`TFINTERMISSION dump ent=<i> present=<0\|1> origin=...
angles=...`, then `TFINTERMISSION dump total=<flagged> present=<n>`) and the latch state.

## 4. Files to create / change (fork `game/primext`)

| File | Change |
|---|---|
| `client/tf_intermission_view.h`, `client/tf_intermission_view.cpp` | New, pure (3.1). |
| `client/tf_intermission_selftest.cpp` | New, test build: `tf_intermission_selftest` (6.1) and `tf_dev_intermission_dump`. |
| `client/r_view.cpp` | 3.2. |
| `client/cdll_int.cpp` | `HUD_VidInit` calls `V_ResetIntermission()`. |
| `client/hud_spread_debug.cpp` | Registers `TF_Intermission_RegisterSelfTest()` with the other self-tests. |
| `client/CMakeLists.txt` | The two new client sources. |
| `server/info_intermission.h` | New: `CInfoIntermission` declaration (3.3). |
| `server/player.cpp` | `CInfoIntermission`: include the header, `BEGIN_DATADESC`, `Spawn` sets `m_vecViewAngles` from the map angles, `Think` sets it from the target. |
| `server/tf_intermission_server.h`, `server/tf_intermission_server.cpp` | New (3.3, 3.4). |
| `server/client.cpp` | `AddToFullPack` spot branch, old flag lines removed; `ServerActivate` hook (test build). |
| `server/gamerules/multiplay_gamerules.cpp` | `GoToIntermission` calls `LogBegin()` after setting `g_fGameOver`. |
| `server/entities/trigger_changelevel.cpp` | `ExecuteChangeLevel` calls `LogBegin()`. |
| server registration point of the dev commands (where `tf_mode::RegisterCvars` is called) | `RegisterDevCommands()` (test build). |
| `server/CMakeLists.txt` | `tf_intermission_server.cpp`. |
| `TACTICAL_FORCE.md` | A short "Intermission view (P15be.1)" section: the choice, the fallback chain, spots always sent invisibly, the log lines, the dev commands. |

hl repo: the gitlink bump, this plan's `implementation-plan.md` and evidence, F15be.1 marked done in `features.md`. No content, FGD or script change.

## 5. Behaviour details

- **First intermission frame:** the server sends `SVC_INTERMISSION` (reliable) and the packet entities of the same server frame; the client parses
  both before it draws, so the spots are in `curstate` when the latch chooses. Spots are sent from map start anyway (D5).
- **Present test:** a spot removed by `tf_dev_intermission_spot clear` keeps its last `curstate` in the client list; `present` (same `messagenum` as
  the local player) keeps it out of the choice. After a map change the whole list is new (0.2).
- **During the intermission:** the client stops prediction (`cl_pmove.c` 1000), so `simorg` stays where the player was when the match ended; the
  latched view does not move except the idle sway.
- **After the intermission:** the map change zeroes `cl.intermission` and calls `HUD_VidInit`: the latch is armed twice over; the next map plays
  with the normal views.
- **Single-player:** `trigger_changelevel` (or `tf_dev_match_end` in SP) gives the same frames: the same client code, the same spot sending.

## 6. Tests to define

### 6.1 Pure: `client/tf_intermission_selftest.cpp`, command `tf_intermission_selftest`

Prints `PASS <name>` / `FAIL <name>` per check and `tf_intermission_selftest: <p> passed, <f> failed`. The draws use a fixed LCG so the run is
repeatable.

- `ChooseSpot` none: `nullptr` list, `count` 0, `count` -3, a list of 4 with no present entry -> -1 for draws 0, 1, 12345 and `0xFFFFFFFF`.
- `ChooseSpot` one: 1 present entry -> 0 for 1000 draws including 0 and `0xFFFFFFFF`.
- `ChooseSpot` several: 5 present, 10000 draws -> always in [0, 5), every index reached, each between 15 % and 25 % of the draws.
- `ChooseSpot` gaps: present flags {F, T, F, T, F} -> only 1 or 3, both reached; never an absent one.
- `ChooseSpot` more than 16: 40 present -> always in [0, 40), every index reached over 20000 draws.
- `Resolve`: (2, true) Spot, (2, false) Spot, (-1, true) PlayerView, (-1, false) PreviousFrame.
- `SourceName`: the three names; `(Source)7` -> `"?"`.
- `Latch` begin: a new latch: `Begin( false )` false and `Has()` false; `Begin( true )` true; `Begin( true )` again false (same intermission);
  `Begin( false )` then `Begin( true )` true (a new intermission); `Serial()` counts 2.
- `Latch` reset: inside an intermission, `Reset()` then `Begin( true )` true (a join or map change straight into an intermission); `Serial()` not reset.
- `Latch` store: `Store` copies (changing the source arrays afterwards does not change `Origin()` / `Angles()`); `Begin( false )` clears `Has()`.
- New intermission chooses again: 50 simulated intermissions over 4 present spots (`Begin`, `ChooseSpot` with the next LCG draw, `Store`) reach
  at least 2 different spots, and within each intermission 20 more `Begin( true )` frames keep the stored spot.

### 6.2 Live: `server/tf_intermission_server.cpp`, command `tf_test_intermission`

Needs a living player 1 (SP and MP). Prints `TFINTERMISSIONTEST <case> PASS|FAIL <what>` and `TFINTERMISSIONTEST summary passed=<p> failed=<f>
rules=<sp|mp>`; removes the spots it creates.

| Case | Checks |
|---|---|
| `send` | A spot created 4000 u away (outside the host's PVS; the case picks the farthest spawn point and checks `ENGINE_CHECK_VISIBILITY` is false first): `AddToFullPack( &state, e, spot, host, 0, 0, pvsOfHost )` returns 1; `modelindex` 0, `effects` `EF_NODRAW`, `eflags & EFLAG_INTERMISSION`, `solid` `SOLID_NOT`, origin equal. |
| `angles` | A spot with a `target` 100 u ahead and 100 u below: after its `Think`, `state.angles` pitch is +45 (looks down), yaw toward the target; a spot with no target sends its map `angles`. |
| `others` | An `info_target` made by the test with `effects = EF_NODRAW` and no model still returns 0 (only `info_intermission` is a spot); `IsSpot` is false for an `info_intermission` given a model. |
| `culling` | With `tf_anti_wallhack 1` in MP and a bot hidden behind a wall (the P13q live setup), the bot's `AddToFullPack` decision equals the one taken with no spot in the world (spots do not change player culling). Skipped in SP with a log line (P13q is MP only). |

### 6.3 Client live check

`tf_dev_intermission_dump` during evidence runs (7.4): with `tf_dev_intermission_autospots 4` the client lists 4 present spots on a map where the
player sees none of them.

### 6.4 Existing tests that must change

**None.** No test reads `v_intermission_spot`, `V_FindIntermisionSpot` or the `EFLAG_INTERMISSION` lines of `AddToFullPack`; the P13q tests call
`TF_Occlusion_Decide` directly and the spot branch only matches `info_intermission`. Re-run and stay green: `tf_occlusion_selftest`, `tf_mode_selftest`,
`tf_locked_rules_selftest`, `tf_test_tdm`, `tf_test_ffa`, `tf_test_round`, `tf_bot_selftest`, `tf_weapons_selftest`.

## 7. Evidence plan

All runs: a worktree of hl with its own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat
x64`), never the human's `dist\x64` or game; `scripts\run.bat x64 ...` (1600x900) with `TF_NO_MOUSE=1` (no mouse capture, no focus steal),
`TF_LOADOUT_DIR=<worktree>\.tools\loadout`, test build `TF_EXPECT_KIND=test` unless said; `+mp_chattime 5` to keep runs short. Logs and parsed
summaries go to `p15be1-intermission-view-crash/evidence/` (text, small screenshots only). Each run passes when: no `Host_Error`, no crash line, the
process reaches the next map's `TFEDICTS ... why=start` (or the expected map start log) after each intermission, one client `TFINTERMISSION client`
line per server `TFINTERMISSION server begin` line, with `n=` counting up within the session.

1. **Root cause reproduced (unfixed build, tf-base-235 test build):** FFA de_dust2_cz, 8 bots, `+tf_mode ffa`; end the match twice in one session
   with `tf_dev_ffa_score <bot> 29` (the next kill reaches the limit of 30) on map 1 and again on map 2. Expected: the first intermission and map
   change pass, the second intermission crashes in `V_CalcIntermisionRefdef`. Record the result either way (0.2: a reused address may not fault).
2. **Five consecutive match ends with bots in one client session (fixed build):** de_dust2_cz, `+maxplayers 12`, 8 bots,
   `tf_dev_intermission_autospots 0`, each through the intermission and the map change into the next match:
   (a) FFA kill limit (`tf_dev_ffa_score <bot> 29`); (b) FFA time limit (`tf_dev_round_time 5`); (c) TDM kill limit (`tf_dev_tdm_score 99 0`, then a
   Rebel kill); (d) TDM time limit (`tf_dev_round_time 5`); (e) classic match end (`tf_mode classic`, `tf_dev_match_end`, labelled forced, D11);
   (f) a round-mode map end: elimination on fy_dust_c11 (`tf_mode elimination`, `tf_rounds_target 5`; knives only on fy_, which is fine here), bots play
   the rounds (speed with `tf_dev_round_time 10` per round) until the `TFMATCH handover mode=elimination` line. Change `tf_mode` between ends with the
   console before the map change. Pass: 6 intermissions, 6 map changes, 6 client lines `view=player-view`, no crash.
3. **The stale-spot path, twice in a row in one session:** the same session as 2 already does it six times; in addition a dedicated short run:
   FFA, `tf_dev_match_end` x 3 on three consecutive maps, `tf_dev_intermission_autospots 4`: three client lines `view=spot` with `n=1,2,3`.
4. **Maps with 0, 1, several and more than 16 spots:** de_dust2_cz with `tf_dev_intermission_autospots` 0, 1, 4 and 20, each with `tf_dev_match_end`
   x 2 on the same map name (`tf_next_map` may pick another map; the autospots follow). `tf_dev_intermission_dump` before each end shows the spots
   present on the client. Pass: 0 -> `view=player-view`; 1 -> always `ent=` that spot; 4 and 20 -> `view=spot` with an `ent` among the dump's list;
   across the 20-spot ends at least 2 different `ent` values (run 4 ends for that row).
5. **Dead, spectating, not yet spawned:** an end while player 1 is dead (`tf_dev_kill 1` just before `tf_dev_match_end`, autospots 0): `view=player-view`
   or `previous-frame`, no crash. A second client joins (listen server, `+maxplayers 4`) during an intermission: its client line exists, no crash.
6. **Screenshots** (small, 1600x900 scaled down): the intermission view with spots (autospots 4: the view from 64 u above a spawn looking along its
   yaw) and without (the player's own view, weapon hidden); a spot with a target (`tf_dev_intermission_spot aim <bot>`, autospots 0) shows that bot in the middle of the
   view (this also settles the pitch convention of D6); compare each shot with its expectation side by side before relaying.
7. **Single-player:** no installed map has a `trigger_changelevel` intermission (checked), so the stock path is **skipped** and stated; the same client
   and server code runs in SP through `tf_dev_match_end` on fy_dust_c11 (`deathmatch 0`): twice in one session (two level changes), with
   autospots 0 and 2. Pass: two client lines each, no crash. `tf_test_intermission` in SP: PASS.
8. **Self-tests:** `tf_intermission_selftest` (PASS), `tf_test_intermission` on an MP listen server with a second client (PASS) and in SP (PASS),
   the suites of 6.4.
9. **Real-build smoke** (`scripts\build-game.bat x64`, `TF_EXPECT_KIND=game`): FFA de_dust2_cz, 8 bots, `mp_ffa_fraglimit 10` (the lowest allowed),
   two match ends in a row by the bots' own kills (no dev commands in the real build), each through the intermission and the map change; the two
   `TFINTERMISSION` client and server lines exist in the real build; SP fy_dust_c11 loads. No `Host_Error`, no crash.

## 8. Done when

- Fork: the new client and server files, the `r_view.cpp` rewrite of the intermission path and the `AddToFullPack` branch build in the real and the
  test x64 builds with no new warning; 6.1, 6.2 and the suites of 6.4 PASS in SP and MP.
- Evidence 7.1 to 7.9 meets its pass rules; the implementation result states the root cause (0.1, with the 7.1 outcome), the D11 substitution for the
  classic rows and the skipped stock SP map (7.7).
- PR in `redplane/PrimeXT` merged, tag **tf-base-236** (or the next free one); hl PR bumps the gitlink with the plan, the evidence and F15be.1 marked done
  in `features.md`. `TACTICAL_FORCE.md` documents the rule. No version change, no new real-game setting, the engine untouched.

## 9. Size and follow-ups

- **Size: small to medium.** About 120 lines of pure client code (3.1), 60 changed lines in `r_view.cpp`, 40 lines for the spot entity and
  `AddToFullPack`, 200 lines of test-build commands and live test, 200 lines of pure self-test; 14 files. Q4 is part of this task (not large).
- **Follow-ups:** none required. Noted only: the server's death camera (`StartDeathCam`, `RANDOM_LONG( 0, 3 )` walk) is biased toward the first spots
  and is out of scope per the goal.
