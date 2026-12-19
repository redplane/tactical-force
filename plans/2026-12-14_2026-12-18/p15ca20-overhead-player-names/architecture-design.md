# P15ca.20: teammate names above their heads, with health and armour bars; no crosshair readout: architecture design

- **Task:** P15ca.20 (`plans/2026-12-14_2026-12-18/p15ca20-overhead-player-names/`). Feature: F15ca.20. Goal approved by the human 2026-12-20 (`goal.md`, Q1 to Q6).
- **Depends on:** none open. Builds on P15ca.4 (team colours), P15ca.15 (spectator mode), P15ca.14 (killcam), P13q (anti-wallhack), P15c (teams).
- **Branches:** fork `tf/p15ca20-overhead-player-names` from the latest `tf-base-N` (today `tf-base-294`), hl `features/p15ca20-overhead-player-names`.
- **Status: READY.** No existing test changes. One non-blocking note for the human (N1, the pure Spectator case).
- **Author:** architect agent, 2026-12-20. No production code.

## 1. Goal

Every visible living teammate within 52 m carries his name in his team colour, with health and armour bars, above his head; the crosshair name / health / armour readout is gone in SP and MP.

## 2. Findings (2026-12-20)

1. **The crosshair readout is server-built.** `CBasePlayer::UpdateStatusBar` (`server/player.cpp:1694-1780`, called every 0.2 s from `UpdateClientData`, line 4749) traces `MAX_ID_RANGE` 2048 u along the view; on a `CLASS_PLAYER` it sends `StatusText` "1 %p1 / 2 Health: %i2%% / 3 Armor: %i3%%" and `StatusValue` (target index; health and armour only for a `GR_TEAMMATE`). The client draws it in `client/statusbar.cpp` (`CHudStatusBar`), coloured with `GetClientColor`. Nothing else in the game sends `StatusText` (line 0 of the bar is always empty). No self-test touches the status bar.
2. **Team colours:** `tf_tdm_rules::HudColourForTeamName( teamname, Rgb& )` (Rebel 255 110 90, Special Force 110 165 255; false for no team); the client keys on `g_PlayerExtraInfo[i].teamname` (P15ca.4 decision: never the team number).
3. **Mode on the client:** `gHUD.m_tfMode` (TFMode message); `tf_game_mode::HasTeams( mode )` is true for bomb defuse, team rounds, VIP and TDM, false for classic and FFA. Single-player is always downgraded to classic. On the server: `g_pGameRules->Mode()->Kind()`.
4. **Other players' health and armour are NOT on the client today.** `AddToFullPack` writes `state->health` (`server/client.cpp:1622`), but `entity_state_player_t` in `game_dir/delta.lst` has no `health` field, so it is never transmitted; armour is not in the entity state at all. The client cannot tell a living player from a dead one from the entity state either (no deadflag, no health). So the server must tell the client whose tag to draw, and with what values (section 4).
5. **P13q does not make a received player visible.** `TF_Occlusion_Decide` sends a player while any line from the eye, a look-ahead point or a 16 u side-peek point to an 8 u expanded box is clear, keeps sending for 0.25 s (linger), always sends within 48 u, fails open when the 1024-trace frame budget is spent, sends shadow-only players (`renderfx 73`), and is off with `tf_anti_wallhack 0`, in single-player and co-op. Its traces are `ignore_monsters, ignore_glass` (world and brush entities such as doors block, glass and players do not). So the client must judge visibility itself (description criterion 4).
6. **Client building blocks that exist:** `WorldToScreen` (`client/utils.cpp`, nonzero = behind the camera, zoomed projection included), `GetVieworg()` (the camera of the frame, the watched player's eye when spectating in eye), the client trace pattern of `client/hud_meter.cpp:111-138` (`EV_SetUpPlayerPrediction`, `EV_PushPMStates`, `EV_SetSolidPlayers`, `EV_SetTraceHull( 2 )`, `EV_PlayerTrace`, `EV_PopPMStates`), `DrawConsoleString` / `ConsoleStringLen` / `FillRGBA`, the killcam's head marker drawing (`client/tf_killcam_client.cpp:602-655`), `TF_FlashEffect_Query( time ).white`, `tf_killcam_client::HidesHud()`, `tf_spectate_client::Target()`, `gHUD.m_iObserverMode`. The scope state `g_s.active` is file-static in `client/hud_sniper_scope.cpp` (needs an accessor).
7. **Teams on the server:** `CBasePlayer::m_tfTeam` (`tf_teams::Team`: Unassigned 0, Rebel 1, Special Force 2), `IsAlive()`, `pev->iuser1` (observer mode), `tf_spectate::IsSpectating`. Armour caps: `tf_vip_rules::ArmourCap( isVip )` (VIP 200, others 100); health max `pev->max_health` (100).

## 3. Decisions

| # | Decision |
|---|---|
| D1 | **Who gets a tag is decided by the server, where it is drawn by the client.** The server sends each human client the list of his *tag subjects* (index, health %, armour %): living teammates, or every living player on a team for a pure Spectator, or nobody. The client draws a subject only when it also passes the view checks (D5). One rule (`tf_name_tags::SubjectOf`), testable, and no enemy health ever reaches a player's client. |
| D2 | **New user message `TFTags`** (variable length, `MSG_ONE`, reliable): `byte n`, then n x { `byte index` 1-32, `byte health %` 1-100, `byte armour %` 0-100 }. n = 0 clears. Sent only when it changes: a change of the subject set (someone joins, dies, leaves, changes team, the mode or the viewer's team changes) is sent in the same server frame; a change of values only is sent at most every 0.1 s per receiver (`kValueResendGap`). Worst case 1 + 3 x 31 = 94 bytes; in a 16 v 16 fight about 1 + 3 x 15 = 46 bytes at 10 Hz = 0.46 KB/s per receiver, nothing when nothing changes (GoldSrc default `rate` 25 000 B/s). Bots receive nothing (no network client). |
| D3 | **Why not `delta.lst`:** adding health / armour to `entity_state_player_t` would send every player's health to every client that receives him (enemies included: readable by a modified client, against the spirit of P13q), costs bits on every entity update, and still does not say "this one is your teammate and alive". Rejected. |
| D4 | **Percent, not raw values:** health % = ceil( 100 x health / max_health ), clamped 1..100 for a living subject (a living player never shows an empty health bar); armour % = round( 100 x armorvalue / ArmourCap( isVip ) ), clamped 0..100 (the VIP's 200 fills the bar; 0 armour sends 0 and the bar is drawn empty, never hidden). |
| D5 | **Client view checks** for each subject (in this order, first failing one skips it; `tf_name_tags::Skip`): not the local player; not the watched target in first-person spectating; the entity is in the current packet (`ent->curstate.messagenum == local->curstate.messagenum`); not `EF_NODRAW`; not shadow-only (`renderfx 73`); not a spectator (`curstate.spectator`); his `teamname` gives a team colour; the head point is in front of the camera and the whole label fits on screen; distance from the camera to the head point is **at most** 2048 u (inclusive); the world trace from the camera to the head point is clear. |
| D6 | **"Hidden" is judged at the head** (human, goal assumptions): one point trace from `GetVieworg()` to the head point = origin + 30 u standing / origin + 12 u ducking (hull top 36 / 18 minus 6; ducking from `curstate.usehull`). Players are not solid for it (`EV_SetSolidPlayers( -1 )`), flags `PM_STUDIO_IGNORE | PM_GLASS_IGNORE`: the world and brush entities (doors) block, glass (non-normal render mode) and players do not, the same as the server's `ignore_monsters, ignore_glass`. Blocked when `tr.fraction < 1` or `tr.startsolid` / `allsolid`. One trace per drawn candidate per frame (at most 31). |
| D7 | **The 52 m boundary is inclusive:** a subject whose head point is at distance <= 2048.0 u (`kMaxRangeU`, = 52.02 m at 39.37 u/m) is shown, > 2048.0 is not. No hysteresis: the only on/off is the natural crossing (description edge case). |
| D8 | **Layout (fixed pixel size, constant at any distance; tuned by screenshot):** the anchor is the projection of origin + 44 u standing / + 26 u ducking (the killcam marker heights, `tf_name_tags::kTagHeightStand` / `kTagHeightDuck`). From the anchor up: a 3 px gap, the **armour bar** (2 px high), a 1 px gap, the **health bar** (4 px high), a 2 px gap, the name. Both bars are `kBarWidthPx` 48 px wide, centred, the filled part in the team colour (alpha 230), the empty part dark (0 0 0, alpha 160). **Two bars** (health on top, thicker; armour under it, thinner) rather than one split bar: each level reads on its own full width, and the thickness tells them apart without a second colour (both must be the team colour, Q5). The name is drawn twice like the killcam marker: a black shadow at +1 +1, then the team colour. Overlapping tags simply overdraw (farthest first, so the nearest tag is on top). |
| D9 | **Names: long and non-ASCII.** The name from `g_PlayerInfoList[i].name` is cleaned by a pure function: control bytes (< 0x20) and the engine colour codes `^0`..`^9` are removed (so the team colour holds); then, if wider than `kMaxNamePx` 200 px (measured with `ConsoleStringLen`), it is cut **on a UTF-8 code point boundary** (never inside a multibyte sequence) and ends with `...`. Non-ASCII UTF-8 is passed to `DrawConsoleString` as is (the engine maps it to its console charset and draws what it cannot as `?`); measuring and drawing use the same engine font, so centring stays correct. An empty result shows nothing for that subject. |
| D10 | **When nothing is drawn at all:** `hud_draw 0`, `HIDEHUD_ALL`, the intermission, the killcam (already returns before, `HidesHud`), the sniper scope overlay up (new accessor `HUD_SniperScopeActive()`), a flashbang white above 0 (`TF_FlashEffect_Query( time ).white > 0`), `gHUD.m_tfMode` without teams (classic, FFA) or a single-player client (`GetMaxClients() <= 1`). The server sends n = 0 in those modes anyway; the client check is a second guard. |
| D11 | **Draw order:** `TF_NameTags_Draw( flTime )` is called in `CHud::Redraw` after the killcam early return and **before** `m_SniperScope.DrawOverlay`, inside the `hud_draw` check, so every other HUD element (crosshair, scoreboard, kill feed, menus) draws over the tags. |
| D12 | **Watching (Q6):** the receiver kind comes from the viewer's team, not from being alive: a Rebel / Special Force viewer (alive, dead, or watching after his killcam) gets his living teammates; a viewer with no team in a team mode (a pure Spectator) gets every living player who is on a team. The client draws from the frame's camera (`GetVieworg()`), so a dead player watching a teammate in eye or chase sees the tags that view would see. |
| D13 | **Stale tags never survive:** the server's per-receiver cache is reset in `ServerActivate` and `ClientPutInServer` (forced full send) and a disconnected subject leaves every list in the frame `ClientDisconnect` runs; the client clears its list on `TFTags` n = 0, `InitHUD`, `ResetHUD`, `VidInit` and map change. A subject who dies is removed by the server in the frame of his death (set change, sent at once); a team switch changes the set (sent at once) and the colour (from `TeamInfo`). |
| D14 | **Crosshair readout removed (criterion 11):** `CBasePlayer::UpdateStatusBar`, its declaration, its call in `UpdateClientData`, `m_flNextSBarUpdateTime` use there, `MAX_ID_RANGE` and the `sbar_data` enum are deleted. This is the shared `CBasePlayer` path, so SP and MP lose it alike. `InitStatusBar` stays only if something else calls it (the developer greps; otherwise it goes too). The client `CHudStatusBar` is left as it is (it draws nothing when nothing is sent; the HL message names stay registered for compatibility). |
| D15 | **Real game and test build:** the feature and its `TFTAGS` log line are in both builds; the self-tests and the `tf_test_nametags` server command are `#ifdef TF_DEV_TESTS` only. |

## 4. How the client gets teammates' health and armour (the coordinator's question)

- **Today:** nothing networked carries another player's health or armour (finding 4). The old readout got them through `StatusValue`, only for the one teammate under the crosshair.
- **New:** `TFTags` (D2). The server builds, every frame in `StartFrame`, each human receiver's subject list from the pure rule `SubjectOf`, compares it with the last list sent to that receiver, and sends on change (set at once, values at most every 0.1 s).
- **P13q:** independent. `TFTags` carries no positions, so it reveals nothing about where a hidden teammate is beyond what the minimap already shows teammates (P15by.1); the tag is drawn only for a subject whose entity the client actually received this packet (D5), so P13q culling still decides whether a model (and so a tag) can appear, and the client trace then removes the ones P13q sent while not really visible.
- **Bandwidth:** D2 (at most 94 bytes per change, at most 10 value updates a second per receiver, reliable channel).

## 5. Contract

```cpp
// game_shared/tf_name_tags.h  (namespace tf_name_tags; compiled into both DLLs; pure, no engine calls)
constexpr float kMaxRangeU = 2048.0f;		// 52 m, inclusive (D7)
constexpr float kTagHeightStand = 44.0f, kTagHeightDuck = 26.0f;	// anchor above the origin (D8)
constexpr float kHeadStand = 30.0f, kHeadDuck = 12.0f;	// the visibility point above the origin (D6)
constexpr float kValueResendGap = 0.1f;		// s, value-only changes (D2)
constexpr int kMaxSubjects = 32;
constexpr int kBarWidthPx = 48, kHealthBarPx = 4, kArmourBarPx = 2, kMaxNamePx = 200;

enum class Viewer : unsigned char { None = 0, Teammates, Everyone };
Viewer ViewerOf( tf_game_mode::Mode mode, bool multiplayer, int viewerTeam );	// !multiplayer or !HasTeams -> None; team 1 / 2 -> Teammates; else Everyone
bool SubjectOf( Viewer v, int viewerIndex, int viewerTeam, int subjectIndex, int subjectTeam, bool subjectAlive, bool subjectObserver );
	// false for None, self, dead, observer, subject team not 1 / 2; Teammates: same team; Everyone: any team 1 / 2
int HealthPercent( float health, float maxHealth );	// ceil, 1..100 (maxHealth <= 0 -> 100 base); NaN -> 1
int ArmourPercent( float armour, int cap );		// round, 0..100; cap <= 0 -> 0

struct Entry { unsigned char index, health, armour; };
struct List { int n; Entry e[kMaxSubjects]; };
enum class Change : unsigned char { None = 0, Values, Set };
Change Compare( const List &sent, const List &now );	// Set if any index differs (order-insensitive, sorted by index), else Values if any number differs
bool SendDue( Change c, float now, float lastSent );	// Set -> true; Values -> now - lastSent >= kValueResendGap; None -> false
int Encode( const List &l, unsigned char *out, int outSize );	// returns bytes written (1 + 3n); n clamped to what fits
bool Decode( const unsigned char *in, int size, List &out );	// false (out.n = 0) on a short or bad message: n > 32, index 0 or > 32, health 0 or > 100, armour > 100

enum class Skip : unsigned char { None = 0, Self, Watched, NotInPacket, NoDraw, ShadowOnly, Spectator, NoTeam, BehindCamera, OffScreen, TooFar, Blocked };
const char *SkipName( Skip s );
struct Candidate { int index, localIndex, watchedIndex; bool inPacket, noDraw, shadowOnly, spectator, hasTeamColour, behindCamera, labelOnScreen; float distance; bool traceClear; };
Skip Classify( const Candidate &c );	// the D5 order; distance > kMaxRangeU -> TooFar (== kMaxRangeU shows)
bool HudAllows( bool hudDraw, bool hideAll, bool intermission, bool killcam, bool scope, float flashWhite, int mode, int maxClients );	// D10
float AnchorHeight( bool ducking ); float HeadHeight( bool ducking );

struct Layout { int nameX, nameY, barX, healthY, armourY, width, height; bool onScreen; };
Layout Place( float anchorX, float anchorY, int nameW, int nameH, int screenW, int screenH );	// D8; onScreen = the whole box inside the screen
int FilledPx( int percent, int barW );	// percent * barW / 100, rounded, 0..barW

using MeasureFn = int (*)( const char *utf8 );
void CleanName( const char *in, char *out, int outSize, int maxPx, MeasureFn measure );	// D9

// server/tf_name_tags_server.h  (namespace tf_name_tags_server)
void Reset( void );			// ServerActivate: every receiver's cache invalid
void OnPutInServer( int index );	// forced full send to this receiver; also invalid as a subject
void OnDisconnect( int index );		// removed from every list this frame
void Frame( void );			// StartFrame: build, Compare, SendDue, send TFTags; logs TFTAGS
#ifdef TF_DEV_TESTS
void RegisterDevCommands( void );	// tf_test_nametags
#endif

// server/user_messages.{h,cpp}
extern int gmsgTFTags;	// REG_USER_MSG( "TFTags", -1 ) : byte n, n x ( byte index, byte health %, byte armour % )

// client/tf_name_tags_client.h  (namespace tf_name_tags_client)
int MsgTFTags( const char *pszName, int iSize, void *pbuf );	// hooked in CHud::Init next to TFFlash
void Reset( void );			// InitHUD, ResetHUD, VidInit
void Draw( float flTime );		// CHud::Redraw (D11)
bool HasSubject( int index, int &health, int &armour );	// for the self-test and the dev dump

// client/hud_sniper_scope.cpp
bool HUD_SniperScopeActive( void );	// g_s.active
```

Log line (both builds, `ALERT( at_aiconsole )` on the server, `Con_DPrintf` on the client): `TFTAGS send client=<i> viewer=<none|teammates|everyone> n=<n> change=<set|values>` and `TFTAGS client n=<n>`.

## 6. Database / API / Environment variables

None. No new cvar (the 52 m limit and the layout are constants, D7 / D8; no client setting, out of scope).

## 7. Files to create / change

Fork (`game/primext`):
- create `game_shared/tf_name_tags.{h,cpp}` (both DLLs: add to `client/CMakeLists.txt` and `server/CMakeLists.txt` next to `tf_tdm_rules.cpp`);
- create `server/tf_name_tags_server.{h,cpp}`; hook `Reset` in `ServerActivate`, `OnPutInServer` in `ClientPutInServer`, `OnDisconnect` in `ClientDisconnect`, `Frame` in `StartFrame` (`server/client.cpp`); `RegisterDevCommands` next to the other `tf_test_*` registrations (`server/game.cpp`);
- `server/user_messages.{h,cpp}`: `gmsgTFTags`;
- `server/player.{h,cpp}`: delete `UpdateStatusBar`, its call, `MAX_ID_RANGE`, `sbar_data` (D14);
- create `client/tf_name_tags_client.{h,cpp}`; `client/hud_msg.cpp` (hook `TFTags`; `Reset` in InitHUD / ResetHUD); `client/hud.cpp` (`Reset` in VidInit); `client/hud_redraw.cpp` (the `Draw` call, D11); `client/hud_sniper_scope.cpp` (+ declaration in `client/hud.h`): `HUD_SniperScopeActive`;
- create `client/tf_name_tags_selftest.cpp` (test build), registered in `client/hud_spread_debug.cpp` like `TF_KillMark_RegisterSelfTest`;
- `TACTICAL_FORCE.md`: new section "Overhead teammate names (P15ca.20)" (rules, D2 message, D7, D8, D9); in the P15ca.4 paragraph (line ~1539) drop "and the status bar name".

hl: gitlink bump, this folder (`implementation-plan.md`, `evidence/`).

## 8. Tests

### 8.1 New client self-test `client/tf_name_tags_selftest.cpp` (command `tf_nametags_selftest`, test build)
- `ViewerOf`: SP (every mode) -> None; MP classic, FFA -> None; MP bomb defuse, team rounds, VIP, TDM with team 1 / 2 -> Teammates, with team 0 -> Everyone.
- `SubjectOf`: None -> false; self -> false; dead -> false; observer -> false; subject team 0 -> false; Teammates same team -> true, other team -> false; Everyone team 1 and 2 -> true.
- `HealthPercent`: 100/100 -> 100, 0.4/100 -> 1, 57.2/100 -> 58, 150/100 -> 100, maxHealth 0 -> base 100, NaN -> 1. `ArmourPercent`: 0 -> 0, 50/100 -> 50, 200/200 (VIP) -> 100, 100/200 -> 50, cap 0 -> 0, > cap -> 100.
- `Compare` / `SendDue`: same list -> None; reordered same entries -> None; value change -> Values (due only after 0.1 s; exactly 0.1 s due); added, removed or replaced index -> Set (due at once); empty vs empty -> None.
- `Encode` / `Decode` round trip (0, 1, 31 entries); Decode rejects: size 0, n larger than the bytes, n > 32, index 0 / 33, health 0 / 101, armour 101 (each -> false, n = 0).
- `Classify`: one case per `Skip` value in D5 order, and the boundary: distance 2048.0 -> None, 2048.01 -> TooFar.
- `HudAllows`: each of the D10 conditions alone turns it off; all clear in a team mode MP -> on; flash white 0 -> on, 0.01 -> off.
- `Place`: centred anchor -> on screen with name above health above armour; anchor near each edge -> onScreen false; `FilledPx` 0 -> 0, 100 -> barW, 50 -> barW / 2, out of range clamped.
- `CleanName` (fake `MeasureFn` = 8 px per code point): plain ASCII kept; `^1Bob^7` -> `Bob`; control bytes removed; 40 ASCII chars -> cut to fit 200 px ending in `...`; a 2-byte and a 3-byte UTF-8 name at the cut point is never split (the output is valid UTF-8); empty and null in -> empty.
- Client store: feeding `MsgTFTags` a buffer of 2 entries makes `HasSubject` true for both with their values; n = 0 and `Reset` clear it; a malformed buffer clears it.

### 8.2 New server test command `tf_test_nametags <case>` (test build, `server/tf_name_tags_server.cpp`, prints `TFTAGSTEST <case> PASS|FAIL ...`)
- `list`: with bots on both teams, the list built for a human receiver holds exactly his living teammates; after `kill` of one teammate the next frame's list drops him and a Set send is logged; enemy indexes never appear.
- `spectator`: a test-only switch makes the receiver team-less (see N1): the list holds every living player of both teams.
- `modes`: under classic and FFA (`tf_mode classic` / `ffa` after a restart) the list is empty and n = 0 is sent once.
- `nocrosshair` (SP and MP): with a player or NPC straight in front of the receiver for 0.5 s, no `StatusText` / `StatusValue` message is sent (counted through a test hook on `MESSAGE_BEGIN` of those two ids, or simply: the symbols no longer exist and the client status bar stays empty; the developer picks the cheaper check and states it).

### 8.3 Existing tests that must change
None (no self-test references the status bar; `tf_mode_selftest`'s `GetClientColor` checks are unchanged).

## 9. Evidence (test build, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`; screenshots in `evidence/`)

1. MP team mode (TDM, or a de_ map) with bots on both teams, `+maxplayers 8`: as a Rebel, teammates' names and both bars in red; then as Special Force (a second run or `tf_test_*` team switch) in blue; no tag on enemies in the same frame.
2. A teammate behind a wall (with `tf_anti_wallhack 0` so the entity is received): no tag; a door closed between: no tag; the teammate behind glass: tag.
3. A teammate just inside and just beyond 52 m (`tf_test_tp` / noclip): tag, then none.
4. A damaged teammate with 0 armour: health bar partly filled, armour bar empty but drawn.
5. Scoped AWP: no tags. Killcam: no tags. Flashbang: none while white. `hud_draw 0`: none.
6. Dead player on a team watching a teammate (in eye and chase): only his teammates' tags. Pure Spectator (N1): both colours with bars.
7. MP FFA and MP classic (`tf_mode classic`): no tags.
8. SP map with NPCs and MP: crosshair on an NPC / a player shows no text.
9. A long name (e.g. a bot renamed to 40 characters) and a non-ASCII name: cut with `...`, HUD intact.
10. `tf_nametags_selftest` and the `tf_test_nametags` cases PASS; no `Host_Error`.
11. Real-build smoke run (`scripts\smoke-map.bat`, quiet log clean) on a team map with bots.

## 10. Notes for the human (non-blocking)

- **N1. The pure Spectator is rare today.** In team modes every human gets a team at his first spawn (P15ca.16 has Auto / Rebel / Special Force, no Spectator choice), so a team-less viewer happens only for a client that has not been given a team yet. The rule is implemented and self-tested (D12), and the evidence uses a test-build switch inside `tf_test_nametags spectator` to make a team-less observer. If the human wants a real "join as Spectator" choice, that is a separate task.
- **N2. Look:** bar width, thickness, gaps and the 200 px name cut are starting values tuned by screenshot (visual-tuning rule); the human judges them on evidence 1 and 4.

## 11. Done when

The self-test and the server test cases pass; `scripts\build-game.bat x64 test` and `scripts\build-game.bat` build clean; the evidence above is in `evidence/` and checked against the description's acceptance criteria 1-12; the real-build smoke run is clean; `TACTICAL_FORCE.md` is updated; fork PR merged and tagged `tf-base-N+1`, hl gitlink PR merged.
