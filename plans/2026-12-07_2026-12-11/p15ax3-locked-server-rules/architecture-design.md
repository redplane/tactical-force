# P15ax.3: locked server rules, bomb-defuse matches as best of N rounds, and the map change when a match ends: architecture design

- **Task:** P15ax.3 (`plans/2026-12-07_2026-12-11/p15ax3-locked-server-rules/`). Feature: F15ax.3. Goal: `../goal.md` (approved 2026-12-10; point 7,
  OQ4, OQ5, OQ16, D3, D8).
- **Depends on:** none. P15ax.4 (the Target row) and P15ax.5 (the game play a server reports) build on it.
- **Status: BLOCKED: awaiting human confirmation** of the existing-test change in 4.3 (three checks of the server self-test `tf_test_ffa` assert that a
  free-for-all match restarts on the same map after its end pause; D8 of the goal replaces that with a map change). Everything else is ready.
- **Branches:** PrimeXT `tf/p15ax3-locked-rules` from the latest `tf-base-N`, tag `tf-base-N+1`; hl `features/p15ax3-locked-rules` bumps the gitlink.
  No mainui change.
- **Author:** architect agent, 2026-12-10; revised the same day after the human's answer on drawn rounds and the map change (goal D8). No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | The locked values | `mp_falldamage 0`, `mp_weaponstay 0`, `mp_forcerespawn 1`, `mp_footsteps 1`, `mp_autocrosshair 0`, `mp_fraglimit 0`, `mp_timelimit 0`, and the engine's aim-assist cvar `sv_aim 0` (Half-Life's aim assist bends shots towards a target when `sv_aim` is on; "auto crosshair off" alone would only hide the crosshair hint). One table, `game_shared/tf_locked_rules.cpp`. | [human] OQ4; `sv_aim` architect |
| D2 | Where they are enforced (locked, OQ5 a) | Two layers in the **server DLL** (no engine edit): (a) the game rules no longer read these cvars: they use the locked constants (fall damage flat 10, no weapon stay, force respawn, footsteps by the walk / run rule, no auto-aim crosshair, no frag / time limit); (b) a watcher sets each cvar back to its locked value and logs the attempt, so the engine-side readers (`mp_footsteps` is a movevar sent to every client, `sv_aim` is read by the auto-aim code) and the server's rules answer (P15ax.5) show the locked value. | architect |
| D3 | When the watcher runs | At DLL init (after the cvars are registered), in `InstallGameRules` right after `exec game.cfg` (so a config file never wins, even for the first round), and every server frame in `StartFrame` (a console command, `rcon`, `server.cfg`, `listenserver.cfg`, the command line). Single-player and multiplayer alike. | architect |
| D4 | The log line | `TFLOCKED cvar=<name> tried="<value>" kept=<locked> when=<init|map-start|frame>`, once per change attempt (numeric compare: "1", "1.0", "1.000000" are the same value and are not logged). Both builds. | architect |
| D5 | The round target cvar | New server cvar `tf_rounds_target` (`FCVAR_SERVER`, default "9"), latched when a match starts. Valid: 5, 7, 9, 11, 13; anything else uses 9 and logs `TFROUND target invalid="<value>" used=9`. P15ax.4's Target row sets it; it survives the map change (a cvar). | architect |
| D6 | Best of N | After each round (when its restart delay ends, instead of starting the next round): a team with `N / 2 + 1` wins takes the match (`why=majority`); else, when N rounds have been played, the match ends: more wins takes it, equal wins is a drawn match (`why=rounds`). A drawn round scores for nobody but counts as played, so a match never lasts more than N rounds. | [human] OQ16, D8 |
| D7 | `mp_maxrounds` | Retired: the round target replaces it (D6 already caps a match at N rounds). Its cvar is no longer registered (an old config line setting it prints the engine's unknown-command line and changes nothing). The pure `MatchOver( roundsPlayed, maxRounds )` is reused with `maxRounds = N`; `ClampMaxRounds` and `kDefaultMaxRounds` stay in `tf_round_rules` (unused by the game, still covered by `tf_bomb_selftest`). | architect |
| D8 | The HUD | Today's bomb-defuse HUD shows the score but not N. The `TFRound` message's last byte (the kill limit, "0 in bomb defuse") carries N in bomb defuse; the bomb-defuse clock frame adds the small text "Best of N" under the clock. | architect (description: a new HUD only if today's cannot show N) |
| D9 | Single-player parity | Fall damage, footsteps and aim assist exist in both: single-player now also takes the flat 10 fall damage (today speed-based) and has no auto-aim (today on Easy skill). Weapon stay, force respawn, frag / time limit, best of N and the map change exist only in multiplayer (bomb defuse, team deathmatch and free for all are multiplayer only since P15b / P15s / P15y). | [human] description; architect |
| D10 | The kind of a map (pinned by the self-test) | The map's base name (after the last `/` or `\`, without `.bsp`), lower-cased; its **prefix** is the text up to and including the first `_`, when that `_` is not the first character: `de_dust2` -> `de_`, `DE_Nuke` -> `de_`, `aim_map` -> `aim_`, `fy_pool_day` -> `fy_`, `awp_india` -> `awp_`, `cs_office` -> `cs_`. A name with no `_`, or starting with `_`, has no prefix: kind "" (`crossfire`, `_test`, `datacore`). Two maps are of the same kind when their kinds are equal. | [human] D8 (the architect states what counts as a prefix) |
| D11 | Which matches change map | Every match that ends: bomb defuse (D6), team deathmatch and free for all (their built-in time / kill / frag limits). The mode's own end pause runs as today (the result images), then the same path for all three: `EndMultiplayerGame` (the stock intermission scoreboard, `mp_chattime`, 10 s) and `ChangeLevel`. Today team deathmatch and free for all restart a new match on the same map after their end pause; that restart goes. A Default deathmatch has no limit (D1), so it never reaches the intermission and never changes map by itself. | [human] D8 |
| D12 | The next map | `ChangeLevel` no longer reads `mapcyclefile`: it lists the installed maps (`maps/*.bsp` through the engine's file list, `GET_FILES_LIST`), keeps those of the current map's kind except the current map, keeps those the engine accepts (`IS_MAP_VALID`; "a map that fails to load is skipped"), and picks one uniformly at random. None left: the current map is restarted. `CHANGE_LEVEL( next )`: players stay connected; mode (`tf_mode`), server name, password, player count and round target are cvars and stay; scores reset with the map. Log `TFNEXTMAP current=<map> kind=<kind> candidates=<n> skipped=<n> next=<map> why=<random|same-map>`. | [human] D8 |

## 1. Goal

Every Tactical Force server plays with the same fixed rules, whatever a config, console or command line sets; a bomb-defuse match is a best of N rounds
(N = 5, 7, 9, 11 or 13, default 9, never more than N rounds); and when any match ends the server moves to a random installed map of the same kind,
same mode.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none.
- **Environment variables:** none. New server cvar `tf_rounds_target` (D5; real game). `mp_maxrounds` retired (D7). `mapcyclefile` no longer used.

## 3. Design

### 3.1 Pure module (new): `game_shared/tf_locked_rules.{h,cpp}` (client and server DLLs; the client self-test runs it)

```cpp
namespace tf_locked_rules
{
struct Row { const char *cvar; const char *value; };	// D1, fixed order
int Count();
const Row &At( int i );
const Row *Find( const char *cvar );			// case-insensitive; nullptr when not locked
bool SameValue( const char *current, const char *locked );	// numeric compare when both parse as numbers, else exact text; nullptr / "" never equal
constexpr float kFallDamage = 10.0f;			// the stock fixed fall damage (mp_falldamage 0)
constexpr bool kWeaponStay = false, kForceRespawn = true, kFootsteps = true, kAutoCrosshair = false;
}
```

### 3.2 Pure round rules (added to `game_shared/tf_round_rules.{h,cpp}`; nothing existing changes)

```cpp
constexpr int kDefaultRoundTarget = 9;
int RoundTarget( const char *value, bool &valid );	// 5/7/9/11/13 (also "9.0") -> that, valid; anything else -> 9, valid=false
int WinsNeeded( int target );				// target / 2 + 1
enum class MatchWhy : unsigned char { None = 0, Majority, Rounds };
struct MatchEnd { bool over; Winner winner; MatchWhy why; };	// winner Rebel / SpecialForce / Draw when over
MatchEnd CheckMatch( int rebelWins, int sfWins, int roundsPlayed, int target );	// D6 (Majority first, then MatchOver( roundsPlayed, target ))
const char *MatchWhyName( MatchWhy w );			// "majority", "rounds"; "" otherwise
```

### 3.3 Pure next-map rule (new): `game_shared/tf_next_map.{h,cpp}` (client and server DLLs)

```cpp
namespace tf_next_map
{
std::string BaseName( const char *map );		// after the last '/' or '\', without ".bsp", lower-cased
std::string Kind( const char *map );			// D10
struct Pick { std::string next; int candidates; int skipped; bool sameMap; };
// installed: the map names; valid: the engine's map check (a test passes a table); seed: the random draw
Pick Choose( const std::vector<std::string> &installed, const char *current, bool (*valid)( const char *map, void *user ), void *user, unsigned seed );
}
```

`Choose`: the same-kind maps other than the current one (compared by `BaseName`), the invalid ones counted in `skipped` and dropped, one picked by
`seed % count`; none left: `next` = the current map, `sameMap` true.

### 3.4 Server

- New `server/tf_locked_server.{h,cpp}`: `void Enforce( const char *when )` (D3 / D4), called from `GameDLLInit` ("init"), `InstallGameRules` after
  `exec game.cfg` / `COMMAND_EXECUTE` ("map-start"), `StartFrame` ("frame").
- `gamerules/multiplay_gamerules.cpp`: `FlPlayerFallDamage` returns `kFallDamage`; `AllowAutoTargetCrosshair` returns `kAutoCrosshair`; the two weapon-stay
  branches use `kWeaponStay`; `PlayFootstepSounds` drops the `g_footsteps` check (keeps the walk / run rule); `Think` uses no frag or time limit;
  `ChangeLevel` is replaced by D12 (`GET_FILES_LIST( "maps/*.bsp", &n, 0 )`, `IS_MAP_VALID`, `tf_next_map::Choose` with a `RANDOM_LONG` seed,
  `TFNEXTMAP`, `CHANGE_LEVEL`).
- `gamerules/singleplay_gamerules.cpp`: `FlPlayerFallDamage` returns `kFallDamage`; `AllowAutoTargetCrosshair` returns `kAutoCrosshair` (D9).
- `player.cpp`: the force-respawn test uses `kForceRespawn`; a log line where fall damage is applied, both builds: `TFFALL speed=<u/s> damage=<n>`.
- `gamerules/tf_mode.cpp` (bomb defuse): register `tf_rounds_target`, drop `mp_maxrounds` (D7); latch the target at match start (`TFROUND target=<N>`, or
  the D5 invalid line); in `Phase::Ended` call `CheckMatch`; the match-end line becomes
  `TFROUND match end rounds=<r> score=<a>-<b> target=<N> winner=<rebel|sf|draw> why=<majority|rounds>`, then `EndMultiplayerGame()` as today.
  `tf_match_mode.cpp`: the `TFRound` kill-limit byte carries N in bomb defuse (D8).
- `gamerules/tf_tdm_mode.cpp`, `tf_ffa_mode.cpp`: in `Phase::Ended`, when the end pause is over, `EndMultiplayerGame()` instead of `StartMatch()` (D11),
  logged `TFTDM match handover` / `TFFFA match handover`. A test-build seam for the self-test: `tf_next_map_dev::CaptureMatchEnd( bool )`; while capture
  is on (only `tf_test_ffa` turns it on), `EndMultiplayerGame()` from a mode only records the request (`Captured()`), so the self-test can check the
  handover without leaving the map.
- `game.cpp`: the old `falldamage`, `weaponstay`, `forcerespawn`, `aimcrosshair`, `fraglimit`, `timelimit` cvars stay registered (the watcher keeps them
  locked; the rules answer shows them).

### 3.5 Client

- `client/hud_round_clock.cpp`: in bomb defuse, when the limit byte is 5..13, draw "Best of N" under the clock (D8).

### 3.6 Docs

- `TACTICAL_FORCE.md`: "Locked server rules (P15ax.3)" (table, watcher, log), "Best of N" in the bomb-defuse section, "Map change at the end of a match"
  (the kind rule, the pick, the log), and the note that `mp_maxrounds` and `mapcyclefile` are no longer used.
- `content/tactical-force/settings.scr` is changed by P15ax.4.

## 4. Tests to define

### 4.1 New client self-test `tf_locked_rules_selftest` (`client/tf_locked_rules_selftest.cpp`, test build)

- Table: exactly the 8 rows of D1 with their values; `Find` case-insensitive; nullptr for `mp_friendlyfire`.
- `SameValue`: "1" = "1.0" = "1.000000"; "0" != "0.5"; "1" != ""; nullptr never equal; "abc" = "abc"; "abc" != "abd".
- `RoundTarget`: "5", "7", "9", "11", "13", "9.0" valid; "", "0", "3", "8", "15", "abc", "-9", nullptr -> 9 invalid. `WinsNeeded`: 3, 4, 5, 6, 7.
- `CheckMatch`, target 9: 5-0 after 5 rounds Rebel majority; 0-5 SpecialForce majority; 4-4 after 8 rounds not over; 4-4 after 9 rounds (one draw)
  Draw / rounds; 4-3 after 9 rounds (two draws) Rebel / rounds; 4-3 after 7 rounds not over; target 5: 3-2 after 5 Rebel majority; 2-2 after 5
  Draw / rounds; 0-0 after 5 (all drawn) Draw / rounds; a match never continues past `target` rounds (every score with `roundsPlayed == target` is over).
- `Kind` (D10): `de_dust2` "de_", `DE_Nuke` "de_", `maps/de_aztec.bsp` "de_", `aim_map` "aim_", `fy_pool_day` "fy_", `awp_india` "awp_", `cs_office`
  "cs_", `crossfire` "", `_test` "", `datacore` "", "" "", nullptr "".
- `Choose`: installed {de_dust2, de_nuke, de_aztec, fy_snow, crossfire}: current de_dust2 -> never de_dust2, only de_nuke / de_aztec; every seed 0..299
  picks each of the two at least 100 times (fair); current fy_snow (only one of its kind) -> fy_snow, sameMap; current crossfire -> crossfire (no other
  map without a prefix), sameMap; with de_nuke invalid -> always de_aztec, skipped 1; with both invalid -> de_dust2, sameMap; current `DE_DUST2` with
  installed `de_dust2` is the same map (case ignored).

### 4.2 New server test-build command `tf_test_locked` (`server/tf_locked_test.cpp`)

Sets each locked cvar to a wrong value (`mp_footsteps 0`, `mp_falldamage 1`, `sv_aim 1`, ...), calls `Enforce( "test" )`, checks every value back and one
`TFLOCKED` line per cvar, calls it again and checks no line. Run in single-player and in multiplayer.

### 4.3 Existing tests that must change (BLOCKED until the human confirms)

`tf_test_ffa` (`server/gamerules/tf_ffa_mode.cpp`, `SelfTest`), three checks assert that after the end pause a new free-for-all match starts on the
same map, which goal D8 replaces with a map change:

| Check today | Proposed |
|---|---|
| "the restart zeroes frags and deaths and starts the next match" | "after the end pause the match hands over to the map change" (with `CaptureMatchEnd( true )`: one captured request, phase still Ended); the self-test then calls `StartMatch()` itself to continue its later cases, and checks the zeroed frags and deaths there |
| "after the restart every player is respawned and protected" | the same check, after the self-test's own `StartMatch()` |
| "the draw restarts a new match" | "the draw hands over to the map change" (one captured request) |

The other `tf_test_ffa` checks, `tf_test_tdm` (it does not drive a match end) and `tf_bomb_selftest` are unchanged. (`tf_bomb_selftest`'s `MatchOver`
case keeps passing; its name text still says "mp_maxrounds", which D7 retires: a wording-only update of that name can ride with this change if the
human agrees.)

### 4.4 Evidence (test build; real-build smoke; `TF_LOADOUT_DIR` scratch)

- Self-tests: `tf_locked_rules_selftest`, `tf_test_locked` (SP and MP), `tf_test_ffa` (after the confirmed change) all PASS.
- A scratch `game.cfg` / `listenserver.cfg` setting `mp_footsteps 0`, `mp_timelimit 5`, `mp_falldamage 1`, `sv_aim 1`: `TFLOCKED ... when=map-start` for
  each, the values stay locked; `mp_footsteps 0` typed during play: `TFLOCKED ... when=frame`.
- A fall from a ledge in SP and in MP: `TFFALL ... damage=10` in both.
- Bomb defuse on a `de_` map (listen server, second client, bots), `tf_rounds_target 5`: the match ends at 3 wins (`why=majority`), no 6th round; the
  HUD shows "Best of 5"; a joiner mid-match sees it. A forced draw sequence (`tf_dev` round steps of P15f) reaching 5 rounds at 2-2: `winner=draw
  why=rounds`. `tf_rounds_target 8`: `TFROUND target invalid="8" used=9`.
- Map change: after the bomb-defuse match end, `TFNEXTMAP current=<de_ map> kind=de_ ... next=<another de_ map> why=random` and the server loads it with
  the same mode, name, password, player count and target; the second client stays connected. With only one `de_` map installed in the scratch
  install: `why=same-map`, the same map restarts with scores at 0. Team deathmatch on a `fy_` map, its match ended by its kill limit (the test-build
  score helpers the TDM / FFA self-tests use, or a bot match left to run): `TFTDM match handover`, `TFNEXTMAP kind=fy_`. Free for all the same. A Default deathmatch runs past 10 minutes with
  no map change.
- Bots play under the locked values and follow the map change.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| PrimeXT | `game_shared/tf_locked_rules.{h,cpp}`, `game_shared/tf_next_map.{h,cpp}` | new (3.1, 3.3) |
| PrimeXT | `game_shared/tf_round_rules.{h,cpp}` | add 3.2 |
| PrimeXT | `server/tf_locked_server.{h,cpp}`, `server/tf_locked_test.cpp` | new |
| PrimeXT | `server/game.cpp`, `server/client.cpp` (`StartFrame`), `server/player.cpp`, `server/gamerules/gamerules.cpp`, `multiplay_gamerules.cpp`, `singleplay_gamerules.cpp`, `tf_mode.cpp`, `tf_match_mode.cpp`, `tf_tdm_mode.cpp`, `tf_ffa_mode.cpp` (including its `SelfTest`, 4.3) | 3.4 |
| PrimeXT | `client/hud_round_clock.cpp`, `client/tf_locked_rules_selftest.cpp` (new) | 3.5, 4.1 |
| PrimeXT | `client/CMakeLists.txt`, `server/CMakeLists.txt`, `TACTICAL_FORCE.md` | sources, docs |
| hl | gitlink; `implementation-plan.md`, `evidence/` | |

## 6. Done when

The human has confirmed 4.3; clean x64 builds (test and real); the self-tests PASS in SP and MP; the evidence of 4.4; PRs merged and tagged.
