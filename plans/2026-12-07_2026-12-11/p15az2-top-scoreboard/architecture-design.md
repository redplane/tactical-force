# P15az.2: the top-centre score display on the default maps: architecture design

- **Task:** P15az.2 (`plans/2026-12-07_2026-12-11/p15az2-top-scoreboard/`). Feature F15az.2 (item 1 of the human's request of 2026-12-11).
- **Depends on:** none new. Builds on P15s / P15y (`HUD_DrawTdmScorePanel`, `HUD_DrawFfaScorePanel`, `ScoreAnchor`, `HUD_ScoreboardTop`), P15f / P15ax.3
  (`TFRound` bytes 5 to 7: Rebel wins, Special Force wins, the round target). Independent of P15az.1 (either order).
- **Branches:** fork `tf/p15az2-top-score` from the latest `tf-base-N`; hl `features/p15az2-top-score` (gitlink, TACTICAL_FORCE.md, plan).
- **Status: READY** (in development). **Update 2026-12-11:** the human chose team rounds on fy_ / aim_ / cs_ (P15az.7). The team display is keyed on
  "a team-round mode", not on de_: `PanelFor` answers Teams for every mode for which `tf_game_mode::PlaysTeamRounds( mode )` is true (BombDefuse today,
  Elimination once P15az.7 adds it; if P15az.2 merges first it adds `PlaysTeamRounds` returning BombDefuse only, and P15az.7 extends it). The Deathmatch
  display then remains for Default deathmatch maps (every map that is not de_ / fy_ / aim_ / cs_) and `tf_mode classic`.
- **Author:** architect agent, 2026-12-11. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What fy_ / aim_ / cs_ show | **Superseded 2026-12-11:** they play team rounds after P15az.7 and show the team display of D2 (see Status). The original text follows. They play deathmatch under the mode Default (P15ax.4, approved by the human, labels "deathmatch, melee only" / "deathmatch" in the Create server form). They show the free-for-all style frames: YOU, an empty middle frame, TOP. | No teams and no rounds exist there; the frag counts are what the scoreboard holds. If the human wants team rounds on those maps, that is a new mode (question in the report), and that mode would use the team display of D2. |
| D2 | What de_ shows | The team deathmatch frames: SF wins, round target N, REB wins. | The same look the human approved for team deathmatch; the data is already in `TFRound`. |
| D3 | Where the display rule lives | A pure function `tf_score_panel::PanelFor` in `game_shared` (both DLLs), so the self-test covers every branch and the HUD, the Tab scoreboard offset and the death notices ask one place. | Today the "shown" test is repeated in `hud_round_clock.cpp` and `HUD_ScoreboardTop` (mode 2 / 3 literals). |
| D4 | The leader in deathmatch | Computed by the client from the scoreboard data it already has (`g_PlayerExtraInfo[i].frags` of every connected player, `ScoreInfo`); no new message. | Classic deathmatch does not send `TFRound`. |
| D5 | Single-player | No display. | SP has no score (no other player, no teams, no rounds; the rules classes send no `ScoreInfo` frags in SP). It is a HUD display difference, not a gameplay rule: the SP/MP parity rule is about gameplay. |
| D6 | Phase for bomb defuse | Shown in Freeze, Live and Ended; hidden in Idle. | Idle = nobody on a team: no match. |

## 1. Goal

The HUD draws a top-centre score display for bomb defuse and Default deathmatch in multiplayer, chosen by one pure rule, with the existing frame drawing.

## 2. Database / API / environment

Database: none. API: none. Network messages: none new. Environment variables: none. Cvars: none.

## 3. Contract

### 3.1 `game_shared/tf_score_panel.{h,cpp}` (new, pure, both DLLs; no engine calls)

```cpp
namespace tf_score_panel
{
enum class Panel : unsigned char { None = 0, Teams, FreeForAll, Deathmatch };	// Teams: SF | limit or target | REB; FreeForAll: YOU | frag limit | TOP; Deathmatch: YOU | empty | TOP
// mode = tf_game_mode::Mode wire value (gHUD.m_tfMode), phase = tf_round_rules::Phase wire value, multiplayer = more than one client slot,
// intermission = the stock intermission is on (gHUD.m_iIntermission)
// Classic + multiplayer -> Deathmatch (not in the intermission); tf_game_mode::PlaysTeamRounds( mode ) -> Teams in Freeze / Live / Ended; TeamDeathmatch -> Teams in Live / Ended;
// FreeForAll -> FreeForAll in Live / Ended (the P15s / P15y rule, unchanged); single-player or an unknown mode -> None
Panel PanelFor( int mode, int phase, bool multiplayer, bool intermission );
// The middle number of a Teams panel: the kill limit (team deathmatch) or the round target (bomb defuse); both ride in TFRound byte 7. 0 = empty frame.
int MiddleNumber( int mode, int limitByte );
// The leader's frags among the connected players (connected[i] true); none connected -> 0. Negative frags count as they are (a -1 leader shows 0 via the clamp of the draw).
int TopFrags( const int *frags, const bool *connected, int count );
// The local player leads: he is connected, his frags > 0 and no connected player has more (ties lead)
bool LocalLeads( const int *frags, const bool *connected, int count, int localIndex );
}
```

### 3.2 Client drawing (`client/hud_round_clock.cpp`, `client/hud_panels_draw.cpp`, `client/hud_panels.h`)

- `CHudRoundClock::Draw` asks `PanelFor( gHUD.m_tfMode, gHUD.m_tfRoundPhase, gEngfuncs.GetMaxClients() > 1, gHUD.m_iIntermission != 0 )` once per frame
  and draws:
  - `Teams`: `HUD_DrawTdmScorePanel( gHUD.m_tfWins[2], gHUD.m_tfWins[1], MiddleNumber( mode, gHUD.m_tfKillLimit ))` (bomb defuse puts the target N in
    the limit byte since P15ax.3, so the middle frame shows N).
  - `FreeForAll`: the existing call, unchanged.
  - `Deathmatch`: `HUD_DrawFfaScorePanel( own, TopFrags( ... ), 0, LocalLeads( ... ))` with the arrays built from `g_PlayerExtraInfo[1..MAX_PLAYERS]`
    (frags) and the engine player info (connected = a non-empty name).
- The existing team-deathmatch / free-for-all branch keeps its clock frame code; the bomb-defuse branch keeps its bottom clock and "BEST OF N"; the new
  score drawing is added before them, so the clock paths are untouched.
- `HUD_ScoreboardTop()` and the death-notice offset use `PanelFor( ... ) != Panel::None` instead of the mode 2 / 3 literals.

## 4. Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_score_panel.h`, `.cpp` | new (3.1) |
| `client/CMakeLists.txt` | add `game_shared/tf_score_panel.cpp` |
| `client/hud_round_clock.cpp` | the display choice (3.2) |
| `client/hud_panels_draw.cpp` | `HUD_ScoreboardTop` and the death-notice offset use `PanelFor` |
| `client/hud_panels_selftest.cpp` | `TestScorePanel` (6.1) |
| `game/primext/TACTICAL_FORCE.md` | new section "Score display on the default maps (P15az.2)" |

The server DLL does not compile the new file (it has no use for it).

## 5. Edge cases

- A late joiner gets `TFMode` and `TFRound` in `InitHUD` (unchanged), so the display is right at once.
- Deathmatch with only the local player connected: YOU 0 | | TOP 0, not gold (frags 0).
- A player with negative frags (suicides): TOP may be negative if everyone is negative; the draw clamps to 0 as today.
- The intermission at a match end (bomb defuse after N rounds): `Ended` still shows the last scores; the stock intermission hides the Deathmatch panel.
- Narrow screens: `ScoreAnchor` already handles them (unchanged).

## 6. Tests

### 6.1 New self-test (test build, `client/hud_panels_selftest.cpp`, function `TestScorePanel`)

- `PanelFor`: Classic MP -> Deathmatch; Classic MP in the intermission -> None; Classic SP -> None; BombDefuse MP in Idle -> None, Freeze / Live / Ended ->
  Teams; BombDefuse SP (cannot happen, the server downgrades) -> None; TeamDeathmatch Live / Ended -> Teams, Freeze / Idle -> None; FreeForAll Live /
  Ended -> FreeForAll, Idle -> None; mode 99 -> None.
- `MiddleNumber`: bomb defuse 9 -> 9; team deathmatch 50 -> 50; Classic -> 0.
- `TopFrags`: none connected -> 0; one connected; the highest of several; a disconnected slot with more frags is ignored; all negative -> the highest
  negative.
- `LocalLeads`: leads alone; tie leads; 0 frags never leads; not connected -> false; another player higher -> false.

### 6.2 Existing tests that must change

None. The team deathmatch / free-for-all display rule keeps its answers (pinned by the new test too).

### 6.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, 1600x900 via run.bat)

1. Self-tests green (`TestScorePanel`).
2. MP `de_dust2_cz` `+maxplayers 4`, one bot on each team: screenshot in round 1 (SF 0 | 9 | REB 0); `tf_dev_round_restart rebel`; screenshot after the
   restart (REB 1).
3. MP `fy_dust_c11` with a bot: screenshot (YOU 0 | | TOP 0); kill the bot (`tf_dev_kill`, or a knife hit); screenshot (YOU 1 gold | | TOP 1).
4. MP on a non-de_ map that is not fy_ / aim_ (a cs_ map if installed): the deathmatch display.
5. MP `+tf_mode tdm`: unchanged display (regression screenshot).
6. SP `fy_dust_c11`: no display (screenshot).
7. Tab scoreboard open in 2 and 3: it starts below the display.
8. Real-build smoke: SP and MP load, no `Host_Error`.

## 7. Done when

`TestScorePanel` and every self-test pass; x64 test and real builds succeed; the screenshots of 6.3 are in the plan and checked against the team
deathmatch reference side by side; fork PR merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md updated.
