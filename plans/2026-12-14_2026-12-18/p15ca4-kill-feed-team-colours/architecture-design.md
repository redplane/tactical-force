# P15ca.4: kill feed names in team colours: architecture design

- **Task:** P15ca.4 (`plans/2026-12-14_2026-12-18/p15ca4-kill-feed-team-colours/`). Feature: F15ca.4.
- **Depends on:** none open.
- **Branches:** fork `tf/p15ca4-kill-feed-team-colours`, hl `features/p15ca4-kill-feed-team-colours`. Stack position 5th (`tf-base-275`), see `../p15ca-execution.md`.
- **Status: READY.** Open point O1 (the Tab scoreboard's Rebel row changes from sand to red) has a default; not blocking.
- **Author:** architect agent, 2026-12-17. No production code.

## 1. Goal

The kill feed draws each player's name in his team colour (Rebel red, Special Force blue), the same colours as the score display and the scoreboard.

## 2. Findings (2026-12-17)

1. `client/death.cpp` stores `KillerColor` / `VictimColor` from `GetClientColor( index )` (lines 200, 219) but **never uses them**: `CHudDeathNotice::Draw` (lines 108-152) calls `DrawConsoleString` for both names with no `DrawSetTextColor` before it (the HL SDK set it; PrimeXT dropped it). So every name is drawn in the default console colour.
2. `GetClientColor` (death.cpp:58-71) maps `g_PlayerExtraInfo[i].teamnumber` 1 -> blue, 2 -> red. The team number is `GetTeamIndex( m_szTeamName ) + 1` (`server/gamerules/multiplay_gamerules.cpp:318, 484`): the order of the server's team list, **not** `tf_teams::Team` (Rebel 1, Special Force 2). Even if the colours were applied, Rebel would come out blue. The reliable key is the team name `g_PlayerExtraInfo[i].teamname` ("Rebel" / "Special Force"), which the scoreboard already uses (`client/scoreboard.cpp:275-276`).
3. Team colours in the client today:
   - the score display (P15s / P15y, top centre): `tf_tdm_rules::HudColour` (`game_shared/tf_tdm_rules.cpp:148`): **Special Force 110 165 255 (blue), Rebel 255 110 90 (red)**;
   - the Tab scoreboard team rows (P15c) and the wins column: hard-coded Special Force 150 185 235 (blue-grey), **Rebel 225 190 120 (sand, not red)** (`scoreboard.cpp:275-276, 327-329`).
   The human asks for "Rebels red ... the same colours as the scoreboard": only `HudColour` is red / blue.
4. `GetClientColor` is also used by `client/saytext.cpp:194` (chat names) and `client/statusbar.cpp:147` (the name under the crosshair).

## 3. Decisions

| # | Decision |
|---|---|
| D1 | One source of the team colour: `tf_tdm_rules::HudColour`. New pure helper `bool tf_tdm_rules::HudColourForTeamName( const char *teamName, Rgb &out )` = `HudColour( tf_teams::FromDisplayName( teamName ), out )` (case-insensitive; empty / unknown / null -> false). |
| D2 (O1) | The Tab scoreboard team rows and their wins column use `HudColour` too (Rebel 255 110 90, Special Force 110 165 255), replacing the P15c sand / blue-grey, so the kill feed, the score display and the scoreboard show one pair of colours and Rebels are red everywhere. **Flagged for the human** (it changes the look of the scoreboard rows); reverting is two lines. |
| D3 | `GetClientColor( int clientIndex )` (death.cpp) returns a colour from the team **name**: a static float triple per team filled from `HudColour` / 255 (Rebel, Special Force), else `TF_NoTeamColor()` (no team). The `teamnumber` switch and the unused `g_ColorBlue` / `g_ColorRed` / `g_ColorYellow` / `g_ColorGreen` / `g_ColorGrey` go (check no other file uses them; `TF_NoTeamColor` stays). |
| D4 | `CHudDeathNotice::Draw`: before the killer name `if( KillerColor ) DrawSetTextColor( KillerColor[0], KillerColor[1], KillerColor[2] );`, before the victim name the same with `VictimColor` (the HL SDK pattern; the engine resets the colour after each string). A non-player victim (`iNonPlayerKill`) keeps the default colour (`VictimColor` null). The colours are taken when the message arrives (as today), so a later team change does not recolour an old notice. |
| D5 | Chat and status bar follow automatically through `GetClientColor` (acceptance criterion). |

## 4. Contract

```cpp
// game_shared/tf_tdm_rules.h
bool HudColourForTeamName( const char *teamName, Rgb &out );	// P15ca.4: "Rebel" / "Special Force" (any case) -> HudColour; else false

// client/death.cpp
float *GetClientColor( int clientIndex );	// unchanged signature; by team name; never null for a valid index (TF_NoTeamColor when no team)
```

## 5. Database / API / Environment variables

None.

## 6. Files to create / change

Fork: `game_shared/tf_tdm_rules.{h,cpp}`, `client/death.cpp`, `client/scoreboard.cpp` (team rows 274-276 and wins 327-329 through `HudColourForTeamName`), `client/tf_mode_selftest.cpp`, `TACTICAL_FORCE.md` (a "kill feed and scoreboard team colours (P15ca.4)" line next to the P15s colours).
hl: gitlink, this folder, `evidence/`.

## 7. Tests

### 7.1 New (`client/tf_mode_selftest.cpp`, next to the "TDM HUD colours" check at line 262)
- `HudColourForTeamName( "Rebel" )` == 255 110 90; `"special force"` (lower case) == 110 165 255; `""`, `"Spectator"`, `nullptr` -> false.
- A check that `GetClientColor` keys on the name: needs `g_PlayerExtraInfo`; if reachable from the self-test (it is a client global), set a scratch entry's `teamname` to "Rebel" with `teamnumber` 2 and expect the Rebel colour (the inverted-number bug), then restore the entry. If not reachable, the pure helper test plus the evidence cover it.

### 7.2 Existing tests that must change
None (line 262 stays; the scoreboard colours are not pinned by a test today; the developer greps `150, 185, 235` / `225, 190, 120` in the self-tests to confirm).

### 7.3 Evidence (test build, own worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)
- **MP** team mode (`de_dust2_cz` bomb defuse or `+tf_mode tdm`, `+maxplayers 6`, bots on both teams): screenshots of the kill feed with a Rebel killing a Special Force and the reverse (names red / blue, icon unchanged), a team kill if friendly fire allows, a suicide; the Tab scoreboard team rows in the same colours (D2); a chat line from each team.
- **MP** free-for-all or classic: names in the HUD colour (no team).
- **SP**: kill an NPC and die once: the notice looks as before.
- Self-tests green. Real-build smoke (MP team mode): kill feed shows, no `Host_Error`.

## 8. Done when

Kill feed names are red (Rebel) and blue (Special Force), matching the score display and the scoreboard rows; no-team names unchanged; self-tests green; both builds succeed; evidence in `evidence/`.

## 9. Open points

| # | Question | Default |
|---|---|---|
| O1 | The Tab scoreboard's Rebel row is sand (225 190 120) today, not red. Make it the score display's red (and Special Force the score display's blue) so all three match? | **Yes (D2)** |
