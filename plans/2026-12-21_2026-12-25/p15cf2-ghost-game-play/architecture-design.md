# P15cf.2: The Ghost game play: architecture design

- **Task:** P15cf.2 (`plans/2026-12-21_2026-12-25/p15cf2-ghost-game-play/`), feature F15cf.2. Multiplayer only.
- **Depends on:** none. P15cf.6 to P15cf.10 build on it (`tf_ghost_server::MatchOn`, `IsGhost`).
- **Branches:** fork `tf/p15cf2-ghost-game-play` from the latest `tf-base-N`; hl `features/p15cf2-ghost-game-play`.
- **Status: ready.** Two existing self-tests change; both follow from decision 13 (four game plays) approved by the human 2026-12-23 and are listed
  below. No minimum-client change (D2.8).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

A fourth game play, Ghost, offered by Create Server and the end-of-match vote on de_ / cs_ / as_ maps only, that plays the map's Default mission in
rounds (bomb defuse, VIP, elimination) with the Rebels marked as the ghost team; no equipment, visibility or speed change yet.

## Findings (code)

- Create Server and the vote share `tf_create_server::GamePlay { Default, TeamDeathmatch, FreeForAll, Count }` (`game_shared/tf_create_server.h:57`),
  `GamePlayName`, `ModeFor` -> `Mode` -> `ModeSetting` ("" / "tdm" / "ffa"), the map rule `MapFits` and `IsRoundBased`. The form lists every value
  below `Count` (`menu/tf_create_server_menu.cpp:215`); the vote too (`tf_map_vote::PlayOptions`, `menu/tf_vote_menu.cpp:57`), capped by
  `tf_map_vote::kMaxPlayOptions` 3; the vote writes `tf_mode` from `ModeSetting( ModeFor( winner ))` (`server/tf_map_vote_server.cpp:335`) and reads
  the current play back with `tf_map_vote::CurrentPlay( tf_mode )`.
- The server picks the mode once per map from `tf_mode`, else the prefix (`tf_game_mode::Resolve`, `server/gamerules/gamerules.cpp:463-489`).
  `FromSetting` reports an unknown word as Classic. de_ -> BombDefuse, as_ -> VipAssassination, cs_ -> Elimination (hostages missing), all three in
  rounds (`CTeamRoundModeBase`); no side swap exists in any mode.
- The server browser column shows the handshake key `sv_tf_gameplay` (`tf_handshake::GameplayName`); `ParseAnswer` ignores unknown keys
  (`game_shared/tf_handshake.h:62`), so a new optional key reaches new menus and is invisible to old ones.
- The server description (`CGameRules::GetGameDescription`, `gamerules.cpp:440`) comes from the mode.
- The scoreboard shows no game-play name (it reads `m_tfMode` for its layout only), so the client needs no new message for this task.

## Decisions

| # | Decision |
|---|---|
| D2.1 | **Ghost is an overlay, not a mode class.** `tf_mode ghost` resolves the mission from the map prefix (de_ bomb defuse, as_ VIP, cs_ elimination) exactly like Default, plus `Resolution::ghost = true`. The round rules, the win conditions, the round time and the teams are Default's (decision 15, 16). |
| D2.2 | **Map rule:** Ghost fits de_, cs_ and as_ maps only, letter case ignored: `tf_create_server::MapFits( Ghost, map )` and `tf_ghost_rules::MapAllowsGhost( map )` (the same prefix list; a self-test pins that they agree). `tf_mode ghost` on another map (console only) plays that map's Default mode without ghosts and logs `TFMODE ghost refused map=<map> reason=prefix` (fy_ / aim_ / other maps). Single-player: `ghost` is never set (`spDowngraded` as for every team mode). |
| D2.3 | **Create Server:** `GamePlay::Ghost` (before `Count`), name "Ghost", `Mode::Ghost`, setting "ghost", `IsRoundBased( Ghost )` true, `RoundsActive( Mode::Ghost, map )` true on de_ / cs_ / as_, `PlanGame` sends the Default round settings (`mp_roundtime`, `tf_rounds_target`, spectate, bots) with `tf_mode ghost`. The saved `ui_tf_cs_play` "Ghost" restores it; older saved values load as today; a saved Ghost with a non-fitting map is corrected by the form's existing first-fitting-map rule. The VIP ban marking of the loadout screen treats Ghost like Default (`BanContextForCreate`). Description text "Rounds: the Rebels are near-invisible knife fighters". |
| D2.4 | **Vote:** `kMaxPlayOptions` 4; `PlayOptions` returns Ghost (enum order, last) when a de_ / cs_ / as_ map is installed; `CurrentPlay( "ghost" )` is Ghost (letter case and spaces ignored as in `FromSetting`); the map stage uses `MapFits( Ghost )` (P15cd.1: the current map first when it fits). `tf_vote_menu.cpp` gets the Ghost description; the menu already loops over `Count`. |
| D2.5 | **Server flag:** new `tf_ghost_server::BeginMap( const Resolution & )` called in `InstallGameRules` right after the mode is created; `MatchOn()` is the one question every later task asks. `CGameRules::GetGameDescription` returns "Tactical Force - Ghost" when `MatchOn()`. Log `TFGHOST match=on mode=<mode> map=<map>` (or `match=off`), both builds. |
| D2.6 | **Who is a ghost** (used from P15cf.6 on): `tf_ghost_server::IsGhostTeam( pl )` = `MatchOn()` and `pl->m_tfTeam == Rebel`; `IsGhost( pl )` = `IsGhostTeam( pl )` and alive and not an observer. Defined here so that later tasks share it. |
| D2.7 | **Handshake / server browser:** new optional key `sv_tf_ghost` ("1" in a Ghost match, else "0"), published with the others (`tf_handshake_server::Publish`, which now takes the resolution's `ghost`). `tf_handshake::Answer::ghost` (false when the key is missing, so older servers parse); `tf_handshake::DisplayName( const Answer & )` = "Ghost" when `ghost`, else `GameplayName`. The join menu's mode column, its sort and the mode filter use `DisplayName`; the filter list gains "Ghost". `kFormat` stays 1 (an optional key is not a field change). |
| D2.8 | **Version:** no minimum-client change. An older client joining a Ghost server is accepted by the unchanged version check, plays the same rounds, and (once P15cf.7 / .8 exist) sees ghosts faded because the server sends the render state per client; only his own ghost run prediction would lag (no physinfo reading): acceptable, the human runs one build. `tf_version.h` is not touched. |
| D2.9 | **Docs:** `CLAUDE.md` (hl) "Maps per game play" gains Ghost (de_, cs_, as_); the memory note "Create Server: 3 game plays" is superseded (the developer tells the coordinator; the note is the human's to update); `TACTICAL_FORCE.md` gets a "Ghost game play (P15cf)" section. The three agent wiring blocks do not name the game plays: unchanged. |

## Database changes / API changes / Environment variables

None (no database, no HTTP API, no environment variable). The server setting `tf_mode` gains the word `ghost` (existing cvar).

## Contract

```cpp
// game_shared/tf_create_server.h
enum class Mode : unsigned char { Default = 0, TeamDeathmatch, FreeForAll, Ghost };		// ModeName "Ghost", ModeSetting "ghost"
enum class GamePlay : unsigned char { Default = 0, TeamDeathmatch, FreeForAll, Ghost, Count };	// P15cf.2: four (reverses P15bs.2 "only three")
bool IsRoundBased( GamePlay g );		// Default and Ghost
bool RoundsActive( Mode m, const char *map );	// Default or Ghost and a map that plays rounds (Ghost: de_ cs_ as_ only)
bool MapFits( GamePlay g, const char *map );	// Ghost: de_ cs_ as_ maps only (letter case ignored)

// game_shared/tf_map_vote.h
constexpr int kMaxPlayOptions = 4;
tf_create_server::GamePlay CurrentPlay( const char *tfModeSetting );	// + "ghost" -> Ghost

// game_shared/tf_game_mode.h
bool IsGhostSetting( const char *value );	// the word "ghost", spaces around and letter case ignored
struct Resolution { ...; bool ghost = false; bool ghostRefused = false; };	// appended; ghost: multiplayer, setting ghost, a de_ / cs_ / as_ map
// Resolve: setting ghost -> the prefix resolution (source Setting) + ghost / ghostRefused

// game_shared/tf_ghost_rules.h (new, pure; client and server DLLs)
namespace tf_ghost_rules
{
bool MapAllowsGhost( const char *map );		// de_ cs_ as_ prefix, letter case ignored; nullptr / "" false
}

// server/tf_ghost_server.h (new)
namespace tf_ghost_server
{
void BeginMap( const tf_game_mode::Resolution &res );	// InstallGameRules; logs TFGHOST
bool MatchOn( void );
bool IsGhostTeam( const CBasePlayer *pl );		// MatchOn and a Rebel
bool IsGhost( const CBasePlayer *pl );			// IsGhostTeam, alive, not an observer
}

// game_shared/tf_handshake.h
constexpr const char *kGhostKey = "sv_tf_ghost";
struct Answer { ...; bool ghost = false; };	// appended; "1" -> true, missing / anything else -> false
const char *DisplayName( const Answer &a );	// "Ghost" or GameplayName( a.gameplay )
```

## Files to create / change (fork)

- New: `game_shared/tf_ghost_rules.{h,cpp}` (client and server `CMakeLists.txt` lists), `server/tf_ghost_server.{h,cpp}` (server list).
- `game_shared/tf_create_server.{h,cpp}`, `game_shared/tf_map_vote.{h,cpp}`, `game_shared/tf_game_mode.{h,cpp}`, `game_shared/tf_handshake.{h,cpp}`,
  `game_shared/tf_server_list.cpp` (filter by `DisplayName`), `game_shared/tf_vip_rules.cpp` (`BanContextForCreate` for Ghost).
- `server/gamerules/gamerules.cpp` (`BeginMap`, `GetGameDescription`), `server/tf_handshake_server.{h,cpp}` (the key), `server/tf_map_vote_server.cpp`
  (no logic change: it already uses the shared rules; check the log line).
- `menu/tf_create_server_menu.cpp` (description, the `rounds` branch for Ghost), `menu/tf_vote_menu.cpp` (description), `menu/tf_join_server_menu.cpp`
  (`DisplayName`, filter "Ghost"), the menu build list if it names the shared files.
- Tests: `client/tf_create_server_selftest.cpp`, `client/tf_map_vote_selftest.cpp`, `client/tf_mode_selftest.cpp`, `client/tf_handshake_selftest.cpp`,
  `client/tf_server_list_selftest.cpp`, new `client/tf_ghost_selftest.cpp` (command `tf_ghost_selftest`, registered in `client/hud.cpp`; P15cf.6 to
  .8 add to it).
- `TACTICAL_FORCE.md`; hl: `CLAUDE.md` line, gitlink bump, plan, evidence.

## Tests to define

Client self-tests (test build, pure):
- `tf_create_server_selftest`: `TestGamePlays` four names, `GamePlayFromSaved( "ghost" )` (any case) -> Ghost, the three old saved values unchanged;
  `TestMapFits` Ghost rows: de_dust2_cz, CS_office, as_oilrig fit; fy_iceworld, aim_map, crossfire, tf_arena, "", nullptr do not;
  `TestPlanGame` Ghost: `tf_mode ghost`, the round settings, `BadRoundTime` checked; `RoundsActive( Mode::Ghost, fy_x )` false.
- `tf_map_vote_selftest`: `TestPlayOptions` (rows below); `CurrentPlay( "ghost" )`, `"GHOST"`, `" ghost "` -> Ghost; `TestPickMaps` Ghost with an fy_
  current map -> not offered.
- `tf_mode_selftest`: `IsGhostSetting` rows; `Resolve( "ghost", "de_x", true )` -> BombDefuse, ghost; as_ -> VipAssassination, ghost; cs_ ->
  Elimination, ghost; fy_ -> Elimination, ghost false, ghostRefused; crossfire -> Classic, ghostRefused; single-player -> Classic, ghost false.
- `tf_handshake_selftest`: an answer without `sv_tf_ghost` parses, ghost false; with "1" ghost true and `DisplayName` "Ghost"; with "0" or "x" false.
- `tf_ghost_selftest` (new): `MapAllowsGhost` agrees with `MapFits( Ghost )` over a list of 12 names.

Existing tests that must change (decision 13, approved by the human 2026-12-23):

| Test | Today | Change |
|---|---|---|
| `client/tf_create_server_selftest.cpp:170` | `(int)GamePlay::Count == 3` | `== 4`, and the name loop includes "Ghost" |
| `client/tf_map_vote_selftest.cpp:79` | the full map list -> Default, TDM, FFA | -> Default, TDM, FFA, Ghost |
| `client/tf_map_vote_selftest.cpp:85` | one as_ map -> 3 plays | -> 4 plays |

Server in-game test (test build) `tf_test_ghostmatch`: prints `MatchOn`, the resolution and `GetGameDescription`; PASS when they agree with the map
and `tf_mode`.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

1. Create Server screenshots: Ghost selected, its map list (de_ / cs_ / as_ only).
2. A Ghost round to the end with bots on de_dust2_cz, as_oilrig and a cs_ map: `TFGHOST match=on`, the `TFMODE` / round end lines with the win
   condition.
3. The end-of-match vote offering Ghost (screenshot, `TFVOTE` line).
4. Real-build smoke: a Ghost server start (`+tf_mode ghost +map de_dust2_cz`) with a quiet `engine.log`, no Host_Error; single-player smoke unchanged.

## Done when

The self-tests pass; the evidence shows the four game plays, the Ghost map list, three Ghost rounds and the vote; x64 real and test builds are
clean; the smoke runs are clean; `CLAUDE.md` and `TACTICAL_FORCE.md` name Ghost.
