# P15bi.2: a player who joins during the intermission sees the end-of-match view: architecture design

- **Task:** `p15bi2-intermission-late-joiner/`. Feature **F15bi.2** (goal `../p15bi-intermission-followups/goal.md`, Q4-Q7, all decided by the main
  session 2026-12-15 on the human's authorization).
- **Depends on:** none in P15bi (independent of P15bi.1). Builds on P15be.1 (the latched intermission view, the spots always sent, the
  `TFINTERMISSION` lines and the dev commands, PrimeXT tf-base-242) and P15o (bots), P15aq (loadout), P15az.7 (team rounds). Latest tag today:
  **tf-base-243** (P15bh.1 trigger self-test, test files only, nothing in common with this task).
- **Branches:** fork `tf/p15bi2-intermission-late-joiner` from the latest `tf-base-N` (tf-base-243 today), tag the **next free** `tf-base-N` at merge
  (tf-base-244 if nobody tagged first); hl `features/p15bi2-intermission-late-joiner`, which bumps the `game/primext` gitlink and carries the
  `scripts\run.bat` change (D10).
- **Status: READY.** No existing test changes (6.4). No decision is left for the human (section 9).
- **Author:** architect agent, 2026-12-15. No production code.

## 0. Root cause

**Conclusion: the joiner's HUD start never runs during the intermission, so the stock `SVC_INTERMISSION` of `InitHUD` is never sent to him; and he is
spawned with his loadout.** `CHalfLifeMultiplay::InitHUD` (multiplay_gamerules.cpp 295-343) does send `SVC_INTERMISSION` when `g_fGameOver` is set, but
it is reached only from `CBasePlayer::UpdateClientData` (player.cpp 4402-4418, the `m_fInitHUD` block), and `UpdateClientData` is called only from
`CBasePlayer::PreThink` (player.cpp 1813) **after** the stock early return `if ( g_fGameOver ) { ...; return; }` (player.cpp 1788-1792). A player whose
first `PreThink` falls inside the intermission therefore never gets `ResetHUD`, `InitHUD`, `TFMode`, `ScoreInfo` or `SVC_INTERMISSION` until the map
change. At the same time `ClientPutInServer` -> `CBasePlayer::Spawn` -> `g_pGameRules->PlayerSpawn` (player.cpp 3044) ignores `g_fGameOver`: the joiner
is placed by the mode's spawn picker and given his loadout.

### 0.1 The run 7.5 joiner log confirms it (P15be.1 worktree, `.tools/client2/engine.log`)

- Map 1 (de_dust2_cz, joined during the 120 s intermission): `client connected at 2.64 sec` (line 579), then `TFMELEE set w=knife` and
  `TFMELEE draw w=knife` (lines 581-582): the joiner **was spawned with the knife** during the intermission. There is **no** `TFMODE client`, no
  `TFROUND client`, no `TFLOADOUT client state` line on map 1: every one of them is sent from `InitHUD` (`Mode()->InitHUD`, `SendRound`, the loadout
  status), so `InitHUD` never ran.
- Map 2 (de_crossfire, a normal join after the map change): `TFMODE client mode=3`, `TFROUND client ...`, `TFLOADOUT client state ...` (lines 718-722)
  appear at once: the normal path works when `PreThink` is not cut short.

### 0.2 The other candidates

| Candidate | Finding | Covered by |
|---|---|---|
| TF's own InitHUD, mode or team-join code overriding the stock send | No override: `CHalfLifeMultiplay::InitHUD` keeps the stock `if ( g_fGameOver ) SVC_INTERMISSION` at its end; `Mode()->InitHUD` (tf_mode.cpp, tf_team_mode.cpp 124) only adds messages. The whole function is simply never called. | D2 |
| The spectate, team-menu or loadout path | TF has **no** team or class menu (a team is auto-assigned in `Spawn` by `Mode()->AssignTeam`; `jointeam` is a console command); `spectate` is for HLTV proxies only; the loadout screen opens only on B after a server verdict, and the verdict is `not-playing` while `g_fGameOver` (tf_loadout_server.cpp 489). Not the cause; AC4 already holds for the menus. One related gap: `jointeam` during the intermission kills and re-teams a player (tf_team_mode.cpp `RequestTeam`). | D7 |
| The client ignoring intermission before its HUD / VidInit | `svc_intermission` sets `cl.intermission = 1` unconditionally (engine cl_parse.c 2382). `CL_ParseServerData` runs `CL_ClearState` (zeroes `cl.intermission`) and `HUD_VidInit` **before** the client spawns, so an `SVC_INTERMISSION` that reached a client still connecting (the `MSG_ALL` of `GoToIntermission` is reliable and is delivered to `cs_connected` clients, sv_game.c 424) and was parsed before its serverdata is wiped. That is case (b) of AC1 and is covered by sending the message again after the spawn. | D2 |
| The P15be.1 latch reset by `HUD_VidInit` after the message | `HUD_VidInit` runs once per serverdata, before any message the server sends after `ClientPutInServer`; nothing else resets the latch (only `cdll_int.cpp` 183 calls `V_ResetIntermission`). Not the cause. | none |
| The engine (read only) | An `MSG_ONE` engine message (`SVC_INTERMISSION` is svc 30, not a user message) is reliable and goes to every non-fake client from `cs_connected` on (sv_game.c 400-430). Not the cause; no engine change. | none |
| A third defect found on the way: the player view with no prediction | When the first drawn frame is already an intermission frame (the joiner of D2 gets the message before he can draw), the engine never predicted: `CL_PredictMovement` returns at `if( cl.intermission )` (cl_pmove.c 1000) **before** it copies `simorg` and `viewheight`, so both are still the zeroes of `CL_ClearState`. The P15be.1 player-view fallback (`simorg + viewheight`) would then put the camera at the world origin: an invalid place (AC3). | D5 |
| A fourth one: telefrag at the hold place | The team and FFA spawn pickers kill the occupant when every spot is taken (tf_team_mode.cpp 246, tf_ffa_mode.cpp 513). A joiner placed by them during the intermission could kill a player after the match ended. | D3 |

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What "held" means | A player who **spawns while `g_fGameOver` is set** is *held* until the map change: `CBasePlayer::Spawn` calls `tf_intermission_server::Hold( this )` **instead of** `g_pGameRules->PlayerSpawn( this )` and places him by D3 **instead of** `g_pGameRules->GetPlayerSpawnSpot( this )`. Hold: no loadout, no `game_player_equip`, no `Mode()->PlayerSpawn`, no `OnBotSpawn`; `RemoveAllItems( FALSE )` (nothing carried, no ammo); `pev->effects = EF_NODRAW` (the model stays set so the host still receives his own entity), `SOLID_NOT` (no trigger or item touch: the engine touches only when `solid != SOLID_NOT`, sv_pmove.c 977), `MOVETYPE_NONE` (pmove does not move him), `DAMAGE_NO`, `FL_NOTARGET`, velocity 0; health stays (he is alive, not dead, not a spectator: Q4). New `CBasePlayer` members `bool m_bTfIntermissionHeld` and `Vector m_vecTfHoldOrigin` (not saved: a held player exists only in MP between the match end and the map change; the map change re-creates every player object, `SV_InitEdict`). `AssignTeam` stays (he is listed under his auto team with 0 kills, AC5). | AC1, AC5, AC6. Every held state is the same for a human and a bot. |
| D2 | The intermission reaches the joiner | Two sends, both stock messages: (1) `Hold` sends `SVC_INTERMISSION` (`MSG_ONE`) to the joiner at once (it is called inside `ClientPutInServer`, after his serverdata, so `CL_ClearState` can no longer wipe it, and his **first drawn frame** is already an intermission frame: no normal frame, weapon or HUD flashes first); (2) the `PreThink` game-over branch calls `tf_intermission_server::JoinerThink( this )`, which, while `m_fInitHUD` is pending, runs the HUD start: `ResetHUD`, `InitHUD`, `g_pGameRules->InitHUD` (TFMode, team info, round state, `ScoreInfo` to all and the others' scores to him, MOTD as for any joiner, and the stock `SVC_INTERMISSION` again: a duplicate only sets `cl.intermission = 1` again). The block of `UpdateClientData` that does this is moved unchanged into `CBasePlayer::SendInitHUD( bool fireMapTargets )`; `UpdateClientData` calls it with `true` (no behaviour change outside the intermission); `JoinerThink` with `false` (no `game_playerjoin` / `game_playerspawn` map triggers during the intermission: nothing spawned). The rest of `UpdateClientData` is not run during the intermission (stock). | AC1, AC2, AC5; case (a) and (b); a reconnect is a new connection and takes the same path. |
| D3 | The hold place (Q5, AC3) | `tf_intermission_server::PlaceHeld( pl )`: the spawn-point classes in the order of `tf_intermission_join::SpotClassOrder` (the player's team class `tf_teams::SpawnClass( team )`, the other team's, `info_player_deathmatch`, `info_player_start`, duplicates removed; a player with no team starts at `info_player_deathmatch`); the first class that has entities gives the list; `PickSpot( count, (unsigned)RANDOM_LONG( 0, 0x7fffffff ))` chooses one. **No occupancy test and no telefrag** (he is not solid). Origin = spot origin + (0 0 1) (as `CGameRules::GetPlayerSpawnSpot`), `angles` and `v_angle` = the spot's angles, `fixangle = 1` (his client looks the spot's way). When no class has an entity (no playable MP map is like that) he stays at the world origin and the log says `spot=none`. The client view then follows the P15be.1 rule unchanged: a random map spot when the map has one, else his own eye at this place (D5). | Q5 "the place he would be put at on joining, standing still"; never kills anyone. |
| D4 | Held bots wait (AC6) | Bots join through the same `ClientPutInServer`, so they are held by D1. In `tf_bot_manager::Add` the spawn kit is given only when `pl->IsAlive() && !tf_intermission_server::IsHeld( pl )`; in `tf_bot_manager::Frame` `RefillReserve` is skipped for a held bot; in `CTfBot::RunAlive` the freeze branch (`m_paused \|\| tf_mode::RoundFrozen()`) also takes `IsHeld( pl )`: the bot sends a zero move with no buttons every frame (the engine still gets its usercmd). The quota keeps running unchanged (a bot the quota adds during the intermission is held). Bots already in the match keep today's intermission behaviour (out of scope). | AC6; no new bot state. |
| D5 | The client's player-view eye (third defect) | `tf_intermission_view::PlayerEye( predicted, simorg, viewheight, packetValid, packetOrigin, standEye, out )`: predicted -> `simorg + viewheight` (P15be.1, unchanged for every player who drew a normal frame on this map); else the local player is in the latest packet -> `curstate.origin + ( 0, 0, standEye )`; else `None`. `predicted` = a non-intermission frame was drawn since `V_ResetIntermission` (new file-static `g_drewPlayFrame` in r_view.cpp, set at the end of every non-intermission `V_CalcRefdef`, cleared by `V_ResetIntermission`). `packetValid` = `GET_LOCAL_PLAYER()` non-NULL and its `curstate.messagenum` equal to the latest packet's (the same "latest" as `V_CollectIntermissionSpots`). `standEye` = the stand height of the local physics-info key `tfeye` (`tf_eye::Parse`, P15z), else `tf_eye::kStockStand`. `Resolve( chosen, playerReadable )` is unchanged; `playerReadable` becomes `PlayerEye(...) != EyeSource::None`. Angles stay `cl_viewangles` (set by the `fixangle` of D3). | AC3 "never an invalid place". |
| D6 | Log lines (both builds) | Server: `TFINTERMISSION join player=<i> bot=<0\|1> team=<rebel\|sf\|none> spot=<class\|none> ent=<i\|-1> origin=<x> <y> <z> angles=<p> <y> <r>` once per hold; `TFINTERMISSION inithud player=<i> bot=<0\|1>` when `JoinerThink` sends the HUD start; `TFINTERMISSION refuse cmd=jointeam player=<i>` (D7). Client: the P15be.1 line gets one field appended at its end, `eye=<predicted\|packet\|->` (`-` when the view is a spot or the previous frame); the fields before it are unchanged, so the P15be.1 parsers still work. | AC2, AC9 evidence counting. |
| D7 | `jointeam` during the intermission | Refused for everyone while `g_fGameOver`: `CGameRules::ClientCommand` (shared by both rules classes) answers `jointeam: the match is over; teams are chosen on the next map` to the console, logs D6, returns TRUE without calling the mode. Bots do not use the command (they call `RequestTeam` directly before their spawn, unchanged). | AC1 "cannot spawn" (a team change kills and respawns), AC4. |
| D8 | Menus (AC4) | **No change needed**, shown by evidence: TF opens no team, class or loadout menu by itself; B asks the server and the verdict is `not-playing` during the intermission (client log `TFLOADOUT client B decision=nothing verdict=not-playing`). The engine's own Esc menu is not a game menu. | AC4. |
| D9 | Disconnect, map change (AC7, AC8) | **No change:** `ClientDisconnect` keeps the stock early return during the intermission (after `tf_bot_manager::OnDisconnect`); a held player has nothing to drop and is not drawn. The map change re-creates every player (`SV_InitEdict`): `m_bTfIntermissionHeld` is false and the normal join flow (InitHUD, team, loadout) runs on the next map. Proven by evidence (7.6, 7.7). | AC7, AC8. |
| D10 | A second client instance from the worktree dist | `scripts\run.bat` gets an opt-in `TF_INSTANCE=<name>`: run.bat prepares `%ROOT%\.tools\instance\<name>\` (copies `*.exe` and `*.dll` of `dist\%ARCH%` with `xcopy /D /Y`, and `mklink /J` junctions `tactical-force` and, when present, `valve` to `dist\%ARCH%\...` when missing), then launches from that folder (its own `engine.log`) with `-port %TF_INSTANCE_PORT%` (default 27016) added. Everything else (`TF_NO_MOUSE`, `TF_WINDOW_SIZE`, `TF_EXPECT_KIND`, `TF_LOADOUT_DIR` passed through the environment, the crash handling of `start-unfocused.ps1`) is unchanged. Unset: run.bat behaves exactly as today. | Run rules: every client through run.bat and the worktree dist; replaces the P15be.1 ad hoc `.tools/client2` + `join2.sh`. |
| D11 | Test-build helpers | Server cvar `tf_dev_intermission_on_connect` (default 0): when 1, the next **human** client's `ClientConnect` (not `FL_FAKECLIENT`, entity index > 1) ends the match at once (`EndMultiplayerGame`, the path of `tf_dev_match_end`), logs `TFINTERMISSION dev match-end why=connect player=<i>` and sets the cvar back to 0: case (b) "connects before it and finishes loading during it" without timing luck. Server command `tf_test_intermission_join` (live, 6.2) and `tf_intermission_join_selftest` (pure, 6.1). | AC9 (b), repeatable runs. |
| D12 | SP / MP | Multiplayer only by nature (goal). The hold code is shared (`CBasePlayer::Spawn`, `CGameRules::ClientCommand`) and keyed on `g_fGameOver` alone; in single-player no player spawns while it is set (`CWorld::Spawn` clears it before the level's player spawns), so SP is unchanged; shown by the SP rows of 7.9. | Parity rule; goal "not a parity gap". |

## 2. Database / API / network / environment variables

- Database: none. API: none. Version (`tf_version.h`): unchanged (no new message, no wire change; `SVC_INTERMISSION` and the HUD messages are stock).
- Network: a joiner now receives `SVC_INTERMISSION` (twice) and the stock HUD start messages during the intermission.
- New real-game cvar or setting: none.
- Environment variables (hl `scripts\run.bat`, read only by run.bat, optional):

| Name | Purpose | Required | Default | Example | Read / validated |
|---|---|---|---|---|---|
| `TF_INSTANCE` | Launch a second (third...) game instance from `<repo>\.tools\instance\<name>\` built from this checkout's `dist\<arch>` | optional | unset = launch from `dist\<arch>` as today | `j1` | run.bat; letters, digits, `-` and `_` only, else `run: TF_INSTANCE must be a simple name` and exit 1 |
| `TF_INSTANCE_PORT` | The instance's own server port (`-port`) so two instances do not share one | optional | `27016` (only used when `TF_INSTANCE` is set) | `27017` | run.bat; passed as is |

  The existing `TF_LOADOUT_DIR`, `TF_EXPECT_KIND`, `TF_NO_MOUSE`, `TF_WINDOW_SIZE` are unchanged. No secret is involved.
- Test build only: cvar `tf_dev_intermission_on_connect`, commands `tf_test_intermission_join`, `tf_intermission_join_selftest`.

## 3. Contract

### 3.1 `server/tf_intermission_join.{h,cpp}` (new, pure: no engine headers)

```cpp
namespace tf_intermission_join
{
// a player who spawns while the match is over is held until the map change (D1)
bool HoldOnSpawn( bool gameOver );                                  // == gameOver

// PreThink of an intermission frame: send the deferred HUD start now (D2)
bool SendHudNow( bool gameOver, bool initHudPending );              // gameOver && initHudPending

// the hold place: (draw mod count), -1 when count <= 0
int PickSpot( int count, unsigned draw );

// the spawn classes tried in order (D3): teamClass, otherClass, "info_player_deathmatch", "info_player_start"; nullptr or "" entries skipped,
// duplicates (case-insensitive) removed; writes at most max entries to out, returns the count
int SpotClassOrder( const char *teamClass, const char *otherClass, const char **out, int max );

// a client command refused during the intermission (D7): gameOver and cmd is "jointeam" (case-insensitive); false for nullptr
bool RefuseCommand( bool gameOver, const char *cmd );
}
```

### 3.2 `server/tf_intermission_server.{h,cpp}` (changed)

```cpp
namespace tf_intermission_server
{
// ... P15be.1 functions unchanged ...
bool HoldsNewPlayers( void );                 // tf_intermission_join::HoldOnSpawn( g_fGameOver )
void PlaceHeld( CBasePlayer *pl );            // D3; stores pl->m_vecTfHoldOrigin
void Hold( CBasePlayer *pl );                 // D1 state, SVC_INTERMISSION to a human (D2 send 1), the D6 join line
bool IsHeld( const CBasePlayer *pl );         // pl && pl->m_bTfIntermissionHeld
void JoinerThink( CBasePlayer *pl );          // PreThink game-over branch: SendHudNow -> pl->SendInitHUD( false ) and the inithud line
#ifdef TF_DEV_TESTS
void OnClientConnect( edict_s *ent );         // D11 tf_dev_intermission_on_connect
// RegisterDevCommands also registers tf_dev_intermission_on_connect, tf_test_intermission_join, tf_intermission_join_selftest
#endif
}
```

### 3.3 `server/player.{h,cpp}` (changed)

- `player.h`: `bool m_bTfIntermissionHeld; Vector m_vecTfHoldOrigin;` (not in the save data), `void SendInitHUD( bool fireMapTargets );`.
- `Spawn`: `if( tf_intermission_server::HoldsNewPlayers()) tf_intermission_server::PlaceHeld( this ); else g_pGameRules->GetPlayerSpawnSpot( this );`
  at the place of today's call, and `if( m_bTfIntermissionHeld ) tf_intermission_server::Hold( this ); else g_pGameRules->PlayerSpawn( this );` at the
  place of today's `PlayerSpawn` (`PlaceHeld` sets the flag; `Hold` applies the rest). `m_bTfIntermissionHeld = false` at the top of `Spawn` (a reused
  object is never held by mistake).
- `PreThink`: the game-over branch becomes `{ m_tfDropKey.Reset(); tf_intermission_server::JoinerThink( this ); return; }`.
- `UpdateClientData`: `if( m_fInitHUD ) SendInitHUD( true );` with the moved block; `SendInitHUD( false )` skips only the two `UTIL_FireTargets`.

### 3.4 Other server changes

- `server/gamerules/gamerules.cpp` `CGameRules::ClientCommand`: first `if( tf_intermission_join::RefuseCommand( g_fGameOver, pcmd ))` -> console text,
  D6 line, `return TRUE`.
- `server/bot/tf_bot_manager.cpp`: `Add` kit condition and `Frame` `RefillReserve` condition (D4). `server/bot/tf_bot.cpp` `RunAlive`: freeze branch
  also on `tf_intermission_server::IsHeld( pl )`.
- `server/client.cpp` `ClientConnect`: `#ifdef TF_DEV_TESTS tf_intermission_server::OnClientConnect( pEntity ); #endif` after the handshake check passed.

### 3.5 `client/tf_intermission_view.{h,cpp}` and `client/r_view.cpp` (changed)

```cpp
namespace tf_intermission_view
{
enum class EyeSource : unsigned char { None = 0, Predicted = 1, Packet = 2 };
// predicted -> simorg + viewheight; else packetValid -> packetOrigin + ( 0, 0, standEye ); else None (out untouched). Null arrays count as not given.
EyeSource PlayerEye( bool predicted, const float simorg[3], const float viewheight[3], bool packetValid, const float packetOrigin[3], float standEye, float out[3] );
const char *EyeSourceName( EyeSource s );   // "-", "predicted", "packet"; any other value -> "?"
}
```

`r_view.cpp`: `static bool g_drewPlayFrame` (D5); `V_ChooseIntermissionView` computes the eye with `PlayerEye`, uses it for `Source::PlayerView`, and
appends `eye=<name>` to the client line. Nothing else in the P15be.1 path changes.

## 4. Files to create / change

Fork `game/primext`:

| File | Change |
|---|---|
| `server/tf_intermission_join.h`, `server/tf_intermission_join.cpp` | New, pure (3.1). |
| `server/tf_intermission_server.h`, `server/tf_intermission_server.cpp` | Hold, place, JoinerThink, IsHeld, D6 lines, D11 cvar, `tf_test_intermission_join`, `tf_intermission_join_selftest` (3.2). |
| `server/player.h`, `server/player.cpp` | 3.3. |
| `server/gamerules/gamerules.cpp` | `jointeam` refusal (3.4). |
| `server/bot/tf_bot_manager.cpp`, `server/bot/tf_bot.cpp` | D4. |
| `server/client.cpp` | D11 hook (test build). |
| `server/CMakeLists.txt` | `tf_intermission_join.cpp`. |
| `client/tf_intermission_view.h`, `client/tf_intermission_view.cpp` | `PlayerEye`, `EyeSourceName` (3.5). |
| `client/r_view.cpp` | D5, D6 client field. |
| `client/tf_intermission_selftest.cpp` | New cases (6.1). |
| `TACTICAL_FORCE.md` | The "Intermission view (P15be.1)" section gets a "Late joiner (P15bi.2)" paragraph: held state, the two sends, the hold place, bots, `jointeam`, the log lines, the dev helpers. |

hl repo: `scripts\run.bat` (D10, and its header comment lists `TF_INSTANCE` / `TF_INSTANCE_PORT`), the gitlink bump, `implementation-plan.md`, evidence,
F15bi.2 marked done in `features.md`. No content, FGD, data file or `tf_version.h` change.

## 5. Behaviour details

- **Case (a), connect during the intermission:** connect -> serverdata (`HUD_VidInit`: latch armed) -> precache -> `spawn`: `ClientPutInServer` ->
  `Spawn` -> `PlaceHeld` + `Hold` (`SVC_INTERMISSION` queued) -> signon -> first drawn frame is an intermission frame -> the latch chooses (spot, else
  `eye=packet`) -> client line. His first usercmd -> `PreThink` -> `JoinerThink` -> HUD start (scoreboard data, TFMode) -> `inithud` line.
- **Case (b), connected before, loading during:** the `MSG_ALL` of `GoToIntermission` may reach him before his serverdata and be wiped (0.2); the rest is
  case (a). If he had already spawned and drawn normal frames before the match ended he is an ordinary player (the `MSG_ALL` reaches him, `eye=predicted`).
- **A joiner's first `PreThink` exactly at the match end:** `m_fInitHUD` is still pending, so `JoinerThink` sends the HUD start; he is not held (he spawned
  before), which is the existing behaviour for anyone in the match.
- **Last second / during the map change:** the map change re-creates him and the normal flow runs; a client still connecting when the level changes is
  sent the new serverdata by the engine (`SV_Spawn_f` spawncount check). No change.
- **Two joiners, reconnect:** each connection is independent; a `reconnect` is a new connection (new player object, held again, new client line).
- **Bots:** a bot added during the intermission (command or quota) is held, gets no kit, sends zero moves; on the next map it is re-put and spawns normally.

## 6. Tests to define

### 6.1 Pure

`server/tf_intermission_server.cpp`, command `tf_intermission_join_selftest` (test build). Prints `PASS <name>` / `FAIL <name>` and
`tf_intermission_join_selftest: <p> passed, <f> failed`.

- `HoldOnSpawn`: false -> false, true -> true.
- `SendHudNow`: the four combinations; only (true, true) is true.
- `PickSpot`: count 0 and -2 -> -1 for draws 0, 7 and `0xFFFFFFFF`; count 1 -> 0 for 100 draws; count 5 over 10000 LCG draws -> always in [0, 5), every
  index reached.
- `SpotClassOrder`: ("info_player_deathmatch", "info_player_start") -> 2 entries in that order (duplicates of the fixed tail removed); (nullptr, nullptr)
  -> the 2 fixed classes; ("", "x") -> "x" first; `max` 1 -> 1 entry; `out` nullptr or `max` 0 -> 0.
- `RefuseCommand`: (true, "jointeam") true; (true, "JoinTeam") true; (false, "jointeam") false; (true, "say") false; (true, nullptr) false.

`client/tf_intermission_selftest.cpp` (`tf_intermission_selftest`, the P15be.1 command), new checks:

- `PlayerEye` predicted: simorg (1 2 3) + viewheight (0 0 28) -> (1 2 31), `Predicted`, whatever the packet arguments.
- `PlayerEye` packet: predicted false, packetValid true, origin (10 20 30), standEye 17.25 -> (10 20 47.25), `Packet`.
- `PlayerEye` none: predicted false and packetValid false -> `None`, `out` untouched (a sentinel value is kept); predicted true with a null `simorg` ->
  falls to the packet branch; all nulls -> `None`.
- `EyeSourceName`: the three names; `(EyeSource)9` -> `"?"`.
- Joiner sequence: a new `Latch`, `Reset()`, then `Begin( true )` on the first frame is true (a join straight into an intermission chooses on the first
  drawn frame; the P15be.1 group already covers it and stays).

### 6.2 Live: `tf_test_intermission_join` (server, test build, MP)

Needs a running intermission (`tf_dev_match_end` first; else `TFINTERMISSIONJOIN SKIP no intermission` and a summary with 0/0). Staged over frames (a
test-build think entity, as `tf_dev_sp_end` does). Prints `TFINTERMISSIONJOIN <case> PASS|FAIL <what>` and
`TFINTERMISSIONJOIN summary passed=<p> failed=<f> held=<n> humans=<h> bots=<b>`.

| Case | Checks |
|---|---|
| `held` (every held player now, human or bot) | `effects & EF_NODRAW`, `solid == SOLID_NOT`, `movetype == MOVETYPE_NONE`, `takedamage == DAMAGE_NO`, no active item, every item slot empty, every ammo count 0, `IsAlive()`. |
| `hud` (every held human) | `m_fGameHUDInitialized` true and `m_fInitHUD` false (the HUD start ran during the intermission). |
| `bot-add` | `tf_bot_manager::Add` (auto team) during the intermission: the new player is held, has no item after `Add` returned. |
| `bot-still` | 2 s later the bot's origin is within 1 u of `m_vecTfHoldOrigin`, still no item, buttons 0. |
| `place` | every held player's origin equals his hold origin; `m_vecTfHoldOrigin` is not (0 0 0) on a map with spawn points. |
| `kick` | kicks the test bot (`tf_bot_kick #<userid>`); 1 s later the server still runs the intermission (`g_fGameOver`), the slot is free, no other held player changed. |

### 6.3 Evidence-only checks

AC4 (B refused), D7 (`jointeam` refused), AC3 screenshots, AC7 / AC8 (map change, disconnect) are shown by the runs of section 7.

### 6.4 Existing tests that must change

**None.** The P15be.1 tests are kept as they are (`tf_intermission_selftest` only gains checks; `tf_test_intermission` is untouched). No test reads the
`UpdateClientData` block moved into `SendInitHUD`, and no test spawns a player while `g_fGameOver` is set. Re-run and stay green: `tf_intermission_selftest`,
`tf_test_intermission` (MP and SP), `tf_mode_selftest`, `tf_locked_rules_selftest`, `tf_test_ffa`, `tf_test_tdm`, `tf_bot_selftest`,
`tf_weapons_selftest`, the `tf_test_loadout` stages.

## 7. Evidence plan

All runs: a worktree of hl with its own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat x64`),
never the human's `dist\x64` or game; every instance through `scripts\run.bat x64 ...` with `TF_NO_MOUSE=1` (no mouse capture, no focus steal),
`TF_LOADOUT_DIR=<worktree>\.tools\loadout` (the same scratch folder for every client), `TF_EXPECT_KIND=test` unless said. The host is a listen server
(`+maxplayers 6`); a joiner is `set TF_INSTANCE=j1` (and `j2`) with `TF_WINDOW_SIZE=1600x900` and `+connect 127.0.0.1` plus `+exec <its cfg>` for its
own timed actions (screenshot, B, `jointeam 1`, `disconnect`). The host is started first; a small driver waits for `TFINTERMISSION server begin` (case a)
in the host's `dist\x64\engine.log` before it starts the joiner. `mp_chattime 60` unless said. Logs, parsed summaries and small scaled screenshots go to
`p15bi2-intermission-late-joiner/evidence/`. Each run passes when: no `Host_Error`, no crash line or `crash-dialog.txt` in any instance; per joiner, a
server `TFINTERMISSION join` and `inithud` line and a client `TFINTERMISSION client` line during the same intermission; the map change follows and the
next map's start lines appear in every instance still connected.

1. **Before (unfixed tf-base-243 test build, same driver):** FFA de_dust2_cz, 4 bots, `tf_dev_match_end`, joiner j1 during the intermission. Expected
   (the root cause): no client line, no `TFMODE client` line, a `TFMELEE draw w=knife` line in j1's log. Record the result either way.
2. **(a) on a map with spots:** the same with the fixed build and `tf_dev_intermission_autospots 4`. Pass: j1 `view=spot` with an `ent` that
   `tf_dev_intermission_dump` (j1 cfg) lists as present; server `join ... spot=<class>`; no `TFMELEE` line in j1 during the intermission; j1's screenshot
   shows the spot view with no weapon and no HUD but the scoreboard. j1 then presses B (`tf_loadout_menu`): `TFLOADOUT client B decision=nothing
   verdict=not-playing`; types `jointeam 1`: server `TFINTERMISSION refuse cmd=jointeam`. Through the map change: j1 prints `TFMODE client` and a loadout
   spawn on the next map.
3. **(a) on a map without spots:** autospots 0, TDM (`tf_mode tdm`) on de_dust2_cz. Pass: j1 `view=player-view eye=packet` (or `predicted` if a normal frame
   came first: record which), its `origin` within 1 u (+ the stand eye on z) of the server `join` origin; the screenshot shows a normal place of the map
   (compare side by side with a host screenshot taken at that spawn point before the end), not the void.
4. **(b) connects before, loads during:** `tf_dev_intermission_on_connect 1`, then start j1 (no driver wait). Pass: the host log shows
   `dev match-end why=connect` before j1's `join` line; j1 prints its client line; once with autospots 4 and once with 0.
5. **Two joiners and a bot during the same intermission:** j1 and j2 (ports 27016 and 27017) during one intermission; on the host `tf_bot_add` and
   `tf_bot_quota` raised by 1; then `tf_test_intermission_join`. Pass: both client lines, two human and two bot `join` lines, the live test 0 failed (the held bots carry no item);
   on the next map the bots spawn and play (`TFBOT` task lines).
6. **Disconnect and reconnect during the intermission:** j1 runs `disconnect` 10 s after its client line; j2 runs `reconnect`. Pass: the host and j2
   continue, j2 prints a second `join` and client line, the map change happens on time (`TFNEXTMAP` / `CHANGE LEVEL`), no crash.
7. **Round-mode map end:** elimination on fy_dust_c11 (`tf_mode elimination`), match ended with `tf_dev_match_end` (labelled forced, as P15be.1 D11),
   j1 joins: the same pass rules as 2 (on this knife-only map the held joiner has no knife either).
8. **Last second:** `mp_chattime 8`, j1 started 6 s after the server begin line. Pass: no crash; j1 is either held with its client line, or arrives on the
   next map through the engine's reconnect; record which.
9. **Self-tests:** `tf_intermission_join_selftest` and `tf_intermission_selftest` (PASS), `tf_test_intermission` MP and SP (PASS, unchanged), the suites
   of 6.4; SP fy_dust_c11 (`deathmatch 0`): `tf_dev_match_end` twice: client lines as in P15be.1 7.7, no `TFINTERMISSION join` line (SP never holds).
10. **Real-build smoke** (`scripts\build-game.bat x64`, `TF_EXPECT_KIND=game`, host and j1 both real build): FFA de_dust2_cz, 8 bots,
    `mp_ffa_fraglimit 10`, `mp_chattime 60`; the bots end the match by their own kills (no dev commands); the driver starts j1 on the server begin line.
    Pass: the server `join` and `inithud` lines and j1's client line exist in the real build, both instances go through the map change, no `Host_Error`, no
    crash; SP fy_dust_c11 loads.

## 8. Done when

- Fork: the new and changed files build in the real and the test x64 builds with no new warning; 6.1 and 6.2 PASS; the suites of 6.4 stay green in MP
  and SP.
- Evidence 7.1 to 7.10 meets its pass rules; the implementation result states the root cause with the 7.1 outcome, and which eye source 7.3 got.
- PR in `redplane/PrimeXT` merged, tagged the next free `tf-base-N`; hl PR with the gitlink bump, `scripts\run.bat`, the plan, the evidence and F15bi.2
  marked done in `features.md`. `TACTICAL_FORCE.md` documents the rule. No version change, no new real-game setting, the engine untouched.

## 9. Size, open decisions and follow-ups

- **Size: small to medium.** About 60 lines of pure server code and 20 of pure client code, 90 lines of server glue (hold, place, think, refusal, bot
  conditions), a 30-line move into `SendInitHUD`, 25 lines in `r_view.cpp`, about 230 lines of test-build tests and helpers, 30 lines of `run.bat`;
  14 fork files and 1 script.
- **Open decisions: none for the human.** Taken here: the joiner keeps his auto team on the scoreboard (D1; CS would show him unassigned, both meet
  AC5); `jointeam` is refused for everyone during the intermission (D7); bots already in the match keep today's intermission behaviour (D4).
- **Follow-ups:** none required. Noted only: bots already playing when the match ends still run their movement during the intermission (buttons cleared
  by the stock rules); nobody sees it (everyone has the intermission view) and the goal leaves it out.
