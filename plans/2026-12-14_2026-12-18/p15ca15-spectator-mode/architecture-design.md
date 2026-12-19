# P15ca.15: Spectator mode (Team locked / Inter-team locked / Free look, server setting, Create server drop-down): architecture design

- **Task:** P15ca.15 (`plans/2026-12-14_2026-12-18/p15ca15-spectator-mode/`). Feature F15ca.15 (not in `features.md`; `description.txt` by the architect from the human's request of 2026-12-19).
- **Depends on:** none to start. **Merges after P15ca.16** (both add a Create server row); P15ca.14 merges after this task. Builds on P15az.7 / P15f (round phases, `FPlayerCanRespawn`), P15bs.2 / P15bt.1 (form, drop-down group), P13q (`tf_occlusion`), stock observer support (`pm_shared` `PM_SpectatorMove`, `OBS_*` in `pm_defs.h`, `iuser1` / `iuser2` already copied to the client in `client/entity.cpp` and `gHUD.m_iObserverMode`).
- **Branches / worktree:** `D:\big-projects\hl-p15ca15`; fork `tf/p15ca15-spectator-mode` from **`tf-base-284`**; hl `features/p15ca15-spectator-mode` from `main`. Expected tag in the merge order: `tf-base-286`.
- **Status: READY** (the human approved the 8.2 change on 2026-12-19, relayed by the coordinator; was: BLOCKED only for that yes). One existing self-test assertion changes: the Create server plan gets one more setting. Everything else is ready and the developer may start; the change is applied only after the yes.
- **Author:** architect agent, 2026-12-19. No production code.

## Goal

A dead human who cannot respawn now watches, from the server-chosen set of living players (or a free camera in Free look), the rest of the round; the host picks the set in Create server; the anti-wallhack rule holds because the server's view point for the spectator is the watched player's eye.

## 1. The three settings

| `tf_spectate_mode` | Form label | Watchable | Free roam |
|---|---|---|---|
| `team` (default; also any unknown value) | Team locked | living players of the spectator's own team | no |
| `all` | Inter-team locked | living players of any team | no |
| `free` | Free look | living players of any team | yes |

In a mode without teams every living player is "own team" (not reachable today: S2 limits spectating to round modes, which have teams).

## 2. Behaviour (server, `server/tf_spectate.cpp`)

- **Start (`PlayerDeathThink`)**: a human (not `FL_FAKECLIENT`), dead (`deadflag >= DEAD_DEAD`), for whom `g_pGameRules->FPlayerCanRespawn( this )` is false and the mode is a team-round mode (`ITfGameMode::Kind()` BombDefuse, Elimination, VipAssassination; the rule is `tf_spectate_rules::Applies( kind )`), starts spectating when `tf_spectate_rules::StartDue( now, diedAt, holdUntil )` (`now >= max( diedAt + 3, holdUntil )`; `holdUntil` = 0 in this task, the killcam end after P15ca.14). A late joiner held for the next round (the existing `m_joined` / dead path of `CTeamModeBase`) starts at once.
- **Start state**: `PFLAG_OBSERVER`, `pev->iuser1` = `OBS_IN_EYE` (default view), `iuser2` = the first target (S3: killer if allowed, else the nearest allowed living player to the body, else 0), `movetype MOVETYPE_NOCLIP` for free roam / `MOVETYPE_NONE` otherwise, `solid SOLID_NOT`, `takedamage DAMAGE_NO`, `modelindex 0` (the body is already in the body queue), `view_ofs` 0, `fixangle` on mode changes. With no target: `iuser1` 0 and the existing `StartDeathCam` view.
- **Every frame (`PlayerPostThink` of a spectator, `tf_spectate::Think`)**: in `OBS_IN_EYE` and `OBS_CHASE_FREE`, the spectator's origin is set to the target's eye (`origin + view_ofs`, ducking included) and its `v_angle` copied, so the engine's PVS (`SetupVisibility` uses the client's origin) and P13q's view point (`TF_Occlusion_SetView`) are the target's eye: the spectator is sent what the target sees, no more (S8). In `OBS_ROAMING` the client moves (stock `PM_SpectatorMove`) and the culling is from the camera.
- **View model in first person (S6)**: `UpdateClientData` of a spectator in `OBS_IN_EYE` fills `cd->viewmodel` with the target's `viewmodel`, `cd->weaponanim` with the target's `weaponanim`, `cd->fov` with the target's `fov`; the client's event code treats the watched player's fire events as local (`CBaseGameEvent::IsLocal`: `EV_IsLocal( idx ) || tf_spectate_client::WatchesInEye( idx + 1 )`) so the shoot animation, the first-person flash and the shell come from his view model. A change of `weaponanim` restarts the sequence on the client (the stock HL rule for `cd->weaponanim` when `cl_lw` does not predict a weapon for a spectator: the client has no local weapon while dead).
- **Controls**: read from the spectator's `m_afButtonPressed` in `tf_spectate::Think`: `IN_ATTACK` next, `IN_ATTACK2` previous, `IN_JUMP` next view (`tf_spectate_rules::NextView`). No client command is needed (and none can choose a target the setting forbids: the server only moves within the allowed list).
- **Target death (S5)**: the target stays for 2 s after his death (`tf_spectate_rules::kDeadTargetHold`), then `NextTarget`; none allowed: free roam (Free look) or the death view.
- **Stop**: `CBasePlayer::Spawn` (the round restart, a respawn of any kind) calls `tf_spectate::Stop` (clears `PFLAG_OBSERVER`, `iuser1..3`, restores `view_ofs` through the normal spawn). Disconnect clears the slot. Any spectator watching a player who disconnects moves to the next.
- **Messages**: `TFSpec` (new, to the spectator only) when the target or the view changes: byte view (`OBS_*`), byte target index (0 none), byte setting (0 team, 1 all, 2 free). The client draws the bar from it (names, health and team come from the existing scoreboard data and the target entity).
- **Log lines (both builds)**: `TFSPECTATE start player=<i> setting=<team|all|free> target=<i|0> view=<eye|chase|roam|death> why=<killer|nearest|none>`, `TFSPECTATE target player=<i> target=<i> why=<next|prev|dead|gone>`, `TFSPECTATE view player=<i> view=<...>`, `TFSPECTATE refused player=<i> candidate=<i> why=<enemy-team-locked|dead>` (test build only, debug level 1), `TFSPECTATE stop player=<i> why=<spawn|disconnect>`.

## 3. Behaviour (client)

- `client/r_view.cpp`: a spectator branch in `V_CalcRefdef` after the intermission branch (and, after P15ca.14's rebase, after the killcam branch): `gHUD.m_iObserverMode != 0` -> `V_CalcSpectatorRefdef`: in-eye = the target entity's interpolated origin + its view height (standing / ducking from `curstate.usehull`) and its angles (pitch from the networked player angles, times -3 as HL sends it), the view model drawn; chase = `V_GetChaseOrigin` behind the target at `cl_chasedist`, the view model hidden; roam = the local `simorg` / `cl_viewangles` (stock pmove).
- `client/entity.cpp`: `HUD_AddEntity` does not draw the watched player in first person (his own body would block the camera).
- `client/hud_spectate.cpp` (new): the bar (S7). The existing `m_iObserverMode` checks already hide the crosshair, ammo, scope and meter; first person keeps the watched player's crosshair hidden too (no crosshair while spectating, as today's observer check).
- `client/tf_spectate_client.{h,cpp}` (new): `TFSpec` handler, `WatchesInEye( entIndex )`, `Target()`, `View()`, `Setting()`.

## 4. Create server (menu DLL)

- `game_shared/tf_create_server.{h,cpp}`: `enum class Spectate : unsigned char { TeamLocked = 0, InterTeamLocked, FreeLook, Count }`, `SpectateName( s )` ("Team locked", "Inter-team locked", "Free look"), `SpectateSetting( s )` ("team", "all", "free"), `SpectateFromSaved( const char * )` (a name or a setting, case-insensitive; else TeamLocked), `kDefaultSpectate = Spectate::TeamLocked`; `GameForm` gains `Spectate spectate`; `PlanGame` appends `{ "tf_spectate_mode", SpectateSetting( f.spectate ) }` **after** `tf_bot_difficulty` (the last setting, for every game play).
- `menu/tf_create_server_menu.cpp`: label "Spectate", a `CTFDropDownStr spectate` (three items), registered in `m_drops` as `"spectate"`, cvar `ui_tf_cs_spectate` (archive, default "Team locked"), `LoadSaved` / `SaveChoices` / `Start` / `State` (`spectate=<team|all|free>`), the dev actions `spectate <name>`, `opendrop spectate`, `click spectate`. Draw order: the drop-down is added before `botDiff` so a list opened above it draws over it (the file's rule: items added later draw over earlier ones; a list opens downward over the rows below it). Row: after "Rounds / Time limit" (row index 5 before P15ca.16, 6 after it); `kRowH` 52 -> **48** (11 rows fit: 210 + 10 x 48 + 36 = 726 of 768).

## 5. Contract

### 5.1 `game_shared/tf_spectate_rules.h` (new, pure; compiled into server and client)

```cpp
namespace tf_spectate_rules
{
enum class Setting : unsigned char { TeamLocked = 0, InterTeamLocked, FreeLook };
Setting FromCvar( const char *value );			// "team" | "all" | "free" (case-insensitive); anything else TeamLocked
const char *CvarValue( Setting s );
enum class View : unsigned char { InEye = 0, Chase, Roam, DeathView };
int ObsMode( View v );					// OBS_IN_EYE, OBS_CHASE_FREE, OBS_ROAMING, OBS_NONE
View NextView( Setting s, View v );			// InEye -> Chase -> (Roam if FreeLook) -> InEye; DeathView -> InEye
constexpr float kStartDelay = 3.0f, kDeadTargetHold = 2.0f;
bool Applies( tf_game_mode::Mode m );			// BombDefuse, Elimination, VipAssassination
bool StartDue( float now, float diedAt, float holdUntil );
struct Candidate { int index; int team; bool alive; bool bot; float distToBody; bool isKiller; };
bool MayWatch( Setting s, int spectatorTeam, const Candidate &c );	// alive and (team == spectatorTeam unless s != TeamLocked); team 0 = no teams = allowed
int FirstTarget( Setting s, int spectatorTeam, const Candidate *c, int n );	// killer if allowed, else nearest allowed, else 0
int NextTarget( Setting s, int spectatorTeam, const Candidate *c, int n, int current, int dir );	// dir +1 / -1, scoreboard order (team, index), wraps, 0 when none
bool SwitchAfterDeath( float now, float targetDiedAt );	// now >= targetDiedAt + kDeadTargetHold
}
```

### 5.2 `server/tf_spectate.h` (new)

```cpp
namespace tf_spectate
{
void RegisterCvars( void );				// tf_spectate_mode (FCVAR_SERVER, "team")
bool MayStart( CBasePlayer *pl, float holdUntil );	// the start rule of section 2
void Start( CBasePlayer *pl, CBasePlayer *killer );
void Think( CBasePlayer *pl );				// PostThink of a spectator: buttons, follow, target death
void Stop( CBasePlayer *pl, const char *why );
bool IsSpectating( const CBasePlayer *pl );
void FillClientData( const CBasePlayer *pl, struct clientdata_s *cd );	// UpdateClientData, in-eye only
void OnDisconnect( CBasePlayer *pl );
#ifdef TF_DEV_TESTS
void RegisterDevCommands( void );			// tf_test_spectate
#endif
}
```

### 5.3 Messages, cvars, commands ("API")

| Item | Contract |
|---|---|
| `TFSpec` (new user message, 3 bytes) | server -> the spectator: view, target, setting |
| `tf_spectate_mode` (server cvar, real game) | `team` (default), `all`, `free`; read at each spectator start and each target change (a change applies at once) |
| `ui_tf_cs_spectate` (menu cvar, archive) | the remembered drop-down label |
| `tf_dev_createserver spectate <name>` / `opendrop spectate` / `click spectate` (test build) | form actions |
| `tf_test_spectate <stage>` (test build, server) | `setup` (bomb defuse or team rounds with 2 bots per team, the host killed by `kill`), `cycle` (presses next 4 times), `check` (asserts the targets seen by setting: no enemy under `team`, enemies under `all`, roam reachable only under `free`), `targetdeath`, `roundend`; prints `TFSPECTATETEST <stage>: ok|FAIL <what>` |

No database, no environment variable.

## 6. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_spectate_rules.{h,cpp}` | new (5.1) |
| `server/tf_spectate.{h,cpp}` | new (5.2) |
| `server/player.h`, `server/player.cpp` | `PlayerDeathThink`: the start rule (before today's `StartDeathCam` branch); `PostThink`: `Think` for a spectator; `Spawn`: `Stop`; member `m_flTfDiedAt` already exists (P15bm.1) and is the `diedAt` |
| `server/client.cpp` | `UpdateClientData`: `FillClientData`; `ClientDisconnect`: `OnDisconnect` |
| `server/user_messages.{h,cpp}` | `gmsgTFSpec` |
| `server/game.cpp` | cvar and dev command registration |
| `client/tf_spectate_client.{h,cpp}`, `client/hud_spectate.cpp` | new |
| `client/r_view.cpp` | spectator branch (section 3) |
| `client/entity.cpp` | hide the watched player in first person |
| `client/events/base_game_event.cpp` | `IsLocal` (section 2) |
| `client/hud.h`, `client/hud.cpp`, `client/hud_redraw.cpp` | the bar element |
| `game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.cpp` | section 4 |
| `client/tf_create_server_selftest.cpp` | new cases + the 8.2 change |
| `client/tf_spectate_selftest.cpp` | new `tf_spectate_selftest` |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | new sources (the menu DLL already compiles `tf_create_server.cpp`) |
| `TACTICAL_FORCE.md` | new section "Spectator mode (P15ca.15)" |
| hl: `README.md`, this folder, `implementation-plan.md`, `evidence/` | |

## 7. Single-player / multiplayer

`Applies` needs a team-round mode and `FPlayerCanRespawn` false; single-player has neither, so no spectating there (S9); the same code runs under both rules classes. Evidence: one single-player death (reload as today, no `TFSPECTATE` line).

## 8. Tests

### 8.1 New

- `client/tf_spectate_selftest.cpp`: `FromCvar` (each value, case, empty, null, junk); `NextView` for each setting (Roam only in FreeLook; DeathView); `Applies` per mode; `StartDue` (before 3 s, at, after; holdUntil later than 3 s); `MayWatch` matrix (3 settings x own / enemy / no-team x alive / dead); `FirstTarget` (killer allowed, killer enemy under TeamLocked -> nearest teammate, none -> 0); `NextTarget` (forward, backward, wrap, skip dead, skip forbidden, single candidate, none); `SwitchAfterDeath` borders.
- `client/tf_create_server_selftest.cpp` (added cases): `SpectateName` / `SpectateSetting` / `SpectateFromSaved` (names, settings, junk -> TeamLocked); `PlanGame` for each game play carries `tf_spectate_mode` with the chosen value as its last setting.
- `tf_test_spectate` stages (5.3) in bomb defuse (`de_` map) and team rounds (`cs_` map) for each setting.

### 8.2 Existing tests that must change (approved by the human 2026-12-19)

`client/tf_create_server_selftest.cpp` lines 256 to 258 (`PlanGame: Default settings in order, no limits`): `p.settings.size() == 6` becomes `7`, the `names[]` list gains `"tf_spectate_mode"` as its 7th entry and the loop bound 6 becomes 7. Why: the plan now always carries the spectate setting. No other assertion changes (the other `PlanGame` checks use `Is` / `Find`, which an extra setting does not break).

### 8.3 Evidence (test build, own `dist`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch)

Create server screenshots (the Spectate list open, 11 rows at 1600x900 and 1280x1024 after the P15ca.16 rebase); for each setting in a bomb-defuse round with bots: first person (view model visible, a shot), chase, Free look roam, `TFSPECTATE` lines, `tf_anti_wallhack_debug 2` lines showing the culling from the target's eye (team locked: a hidden enemy culled); target death switch after 2 s; round restart returns the HUD; a second client; TDM / FFA (no spectating); single-player unchanged; real-build smoke run.

## 9. Overlap and merge

Merges **after P15ca.16**: rebase conflicts in `menu/tf_create_server_menu.cpp` (both rows: keep both, final order of `description.txt`, `kRowH` 48 in both), `TACTICAL_FORCE.md`, CMake lists. P15ca.14 later rebases on this task (its section 7). P15ca.17 shares only `server/user_messages.*` and CMake lists.

## Done when

Builds succeed; `tf_spectate_selftest`, `tf_create_server_selftest` (after the 8.2 yes) and every existing suite pass; `tf_test_spectate` passes for each setting; evidence in `evidence/`; fork PR merged and tagged; hl PR bumps the gitlink.
