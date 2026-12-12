# P15az.1: a team round ends when a team is wiped out, even alone (every team-round map): architecture design

- **Task:** P15az.1 (`plans/2026-12-07_2026-12-11/p15az1-round-end-team-wiped/`). Feature F15az.1 (item 2 of the human's request of 2026-12-11).
- **Depends on:** none new. Builds on P15f (rounds, `tf_round_rules::Decide`), P15h (mission-result image), P15ax.3 (best of N).
- **Branches:** fork `redplane/PrimeXT` `tf/p15az1-round-end-alone` from the latest `tf-base-N` tag (199 today); PR into `master`, tag `tf-base-N+1`;
  hl `features/p15az1-round-end-alone` bumps the gitlink and updates `TACTICAL_FORCE.md` (in the fork, section "Bomb defuse: rounds") and this plan.
- **Status: READY.** The human approved the existing self-test changes of section 6.2 on 2026-12-11 (answer to question 1).
- **Order:** P15az.1 before P15az.7 (P15az.7 calls `Eliminated` for fy_ / aim_ / cs_).
- **Author:** architect agent, 2026-12-11. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What "default map" and "(for now, round is not ended)" mean | The rule applies to every team-round map: bomb defuse (`de_`) through `Decide`, and the fy_ / aim_ / cs_ team rounds of P15az.7 through the same elimination rows (`Eliminated`, 3.1), which P15az.7's `DecideElimination` calls (the human, 2026-12-11: "Default game play is team round"). The parenthesis describes today's behaviour, which the self-test pins (`client/tf_bomb_selftest.cpp` lines 358-359: "a lone Rebel dead -> no extermination", "a lone Special Force dead -> no decision"). This task makes the round end. | The code confirms the reading: rows 4 to 6 of `Decide` need a player in both teams, so a lone player's death decides nothing and the round waits for the clock. |
| D2 | A lone team wiped out with the bomb planted | The bomb decides (it explodes: Rebel win). Same as CS with both teams. | "Check the mission": the mission (the planted bomb) is still running; nobody can defuse it, so it ends as a success. Ending the round at the death would skip a planted bomb's success. |
| D3 | A lone Special Force player dies with no Rebel on the server | Rebel win (`sf-eliminated`); he sees "mission failed"; the Rebel score goes up by one. | The human: "check the mission to see whether mission is successful or failed": his mission (protect the target, stay alive) failed. A draw would hide the failure. |
| D4 | Both teams have players | Unchanged (CS order). | Today's behaviour is the human's "as today". |
| D5 | Single-player | No change (team rounds are MP only: bomb defuse by the human 2026-12-03, team rounds on fy_ / aim_ / cs_ by P15az.7 D5). The SP/MP parity rule has this recorded exception. | |
| D6 | One implementation of elimination | Rows 4 to 6 are a separate pure function `Eliminated( c, bombPlanted )`; `Decide` calls it after rows 1 to 3; P15az.7's `DecideElimination` calls it with `bombPlanted = false`. | The rule is written once for every team-round map. |

## 1. Goal

`tf_round_rules::Decide` ends a bomb-defuse round when every player of a team with players is dead, also when the other team has nobody, and the mode's
existing end-of-round path shows each player his mission result.

## 2. Database / API / environment

Database: none. API (HTTP): none. Network messages: none new (`TFRound`, `TFMission` unchanged). Environment variables: none.

## 3. Contract

### 3.1 `game_shared/tf_round_rules.{h,cpp}` (changed function, same signature)

```cpp
// The CS order ([RGD] CheckWinConditions), P15az.1: a wiped-out team loses also when the other team has nobody.
// 1 (one-team rule off) a team with no player: no decision; 2 exploded: Rebel; 3 defused: Special Force;
// 4 every Special Force of the round dead (sf > 0), and a Rebel alive or no Rebel at all: Rebel (sf-eliminated), also with the bomb planted;
// 5 every Rebel of the round dead (rebels > 0), no bomb planted, and a Special Force alive or no Special Force at all: Special Force (rebels-eliminated);
// 6 both teams have players, everybody dead, no bomb planted: draw; 7 the clock expired, no bomb planted: Special Force (target saved).
Decision Decide( const Counts &c, const BombState &b, bool clockExpired, bool roundsWithOneTeam );
```

New pure function (same file), used by `Decide` for rows 4 to 6 and by P15az.7:

```cpp
// P15az.1: the elimination rows (4 sf-eliminated, 5 rebels-eliminated, 6 all-dead) of every team round; Winner::None when no row applies
Decision Eliminated( const Counts &c, bool bombPlanted );
```

Row predicates (the developer writes them exactly so; `b.planted` is the `bombPlanted` argument):

- row 4: `c.sf > 0 && c.sfAlive <= 0 && c.sfDead > 0 && ( c.rebelsAlive > 0 || c.rebels == 0 )`
- row 5: `!b.planted && c.rebels > 0 && c.rebelsAlive <= 0 && c.rebelsDead > 0 && ( c.sfAlive > 0 || c.sf == 0 )`
- row 6: `!b.planted && c.rebels > 0 && c.sf > 0 && c.rebelsAlive <= 0 && c.sfAlive <= 0 && c.rebelsDead > 0 && c.sfDead > 0`

Rows 1 to 3 and 7 and the "nobody on a team" guard are unchanged. With `roundsWithOneTeam == false` row 1 still returns no decision for one team.
`CBombDefuseMode::RoundThink` already passes `true`, so no caller changes.

### 3.2 `server/gamerules/tf_mode.cpp`

No code change is expected: `EndRound` and `SendMissionResults` already score the win, send `TFRound`, show the image per player
(`tf_mission_result::ResultFor( team, winner )`) and restart. The developer checks, and adjusts only if a path assumes both teams have players (for example a
log line that divides by a team count). Update the header comment of `Decide` and the TACTICAL_FORCE.md rule text ("Rows 3 to 5 need a player in both
teams" becomes the P15az.1 text).

## 4. Files to change

| File | Change |
|---|---|
| `game_shared/tf_round_rules.h` | the `Decide` comment (rows 4 to 6) |
| `game_shared/tf_round_rules.cpp` | rows 4 to 6 as in 3.1 |
| `client/tf_bomb_selftest.cpp` | `TestRoundDecide`: new cases, two checks changed (6.2) |
| `game/primext/TACTICAL_FORCE.md` | "Bomb defuse: rounds": the win decision text, P15az.1 tag |
| `plans/2026-12-07_2026-12-11/architecture.md` | P15az section (this sprint) |

## 5. Edge cases

- A lone Rebel who joined late (`m_inRound` false) is not counted: no round decision from him (unchanged).
- Two Rebels and no Special Force: both must be dead (row 5).
- A lone Rebel dies while the bomb is planted and ticking: no decision until `b.exploded` (row 2) on the blast.
- A lone Special Force player alive when the clock expires: row 7, Special Force win (unchanged).
- The last player of a team disconnects: `CountRound` no longer counts him; if no player is left on any team the mode goes idle (unchanged).

## 6. Tests

### 6.1 New checks (`client/tf_bomb_selftest.cpp`, `TestRoundDecide`, test build only)

- `Decide( Cn( 1, 0, 0, 0 ), none, false, true )` -> Special Force, `RebelsEliminated` ("a lone Rebel dead, no bomb -> Special Force win").
- `Decide( Cn( 1, 0, 0, 0 ), planted, false, true )` -> None ("a lone Rebel dead with the bomb planted -> the bomb decides").
- `Decide( Cn( 1, 0, 0, 0 ), plantedExploded, false, true )` -> Rebel, `TargetBombed`.
- `Decide( Cn( 0, 0, 1, 0 ), none, false, true )` -> Rebel, `SfEliminated` ("a lone Special Force dead -> Rebel win").
- `Decide( Cn( 0, 0, 1, 0 ), planted, false, true )` -> Rebel, `SfEliminated` (cannot happen in play: no Rebel planted; pins the row order).
- `Decide( Cn( 2, 0, 0, 0 ), none, false, true )` -> Special Force; `Decide( Cn( 2, 1, 0, 0 ), none, false, true )` -> None (one Rebel alive).
- `Decide( Cn( 1, 0, 0, 0 ), none, false, false )` -> None (one-team rule off: free play, unchanged).
- Draw still needs both teams: `Decide( Cn( 1, 0, 1, 0 ), none, false, true )` -> Draw (existing check kept).
- `Eliminated` directly: the same table with `bombPlanted` false / true; `Cn( 1, 1, 1, 1 )` -> None; `Cn( 0, 0, 0, 0 )` -> None.

### 6.2 Existing tests that must change (approved by the human 2026-12-11)

| Test | Today | After | Why |
|---|---|---|---|
| `client/tf_bomb_selftest.cpp:358` | `Decide( Cn( 1, 0, 0, 0 ), none, false, true ).winner == Winner::None` "a lone Rebel dead -> no extermination, no draw" | expects Special Force, `RebelsEliminated` | it pins the behaviour the human asked to change |
| `client/tf_bomb_selftest.cpp:359` | `Decide( Cn( 0, 0, 1, 0 ), none, false, true ).winner == Winner::None` "a lone Special Force dead -> no decision" | expects Rebel, `SfEliminated` | same |
| comment at line 354 | "one team empty (Q-F1b): rows 2, 3 and 7 apply, 4 to 6 do not" | "rows 2 to 5 and 7 apply, 6 (draw) does not" | text only |

### 6.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`)

1. Self-tests green (`TestRoundDecide` lines in the log).
2. MP `de_dust2_cz`, `+maxplayers 4`, no bots, the host alone on Rebel (`jointeam 1`): `tf_dev_kill 1` -> `TFROUND end winner=sf why=rebels-eliminated`,
   `TFMISSION` failed for the host, screenshot of the image; the next round starts after the delay.
3. The host alone on Special Force (`jointeam 2`): `tf_dev_kill 1` -> `winner=rebel why=sf-eliminated`, mission failed.
4. The host alone on Rebel with the C4 (`tf_test_give c4` if needed), plant on a site, `tf_dev_kill 1`: no end until the blast, then
   `winner=rebel why=target-bombed`, mission success.
5. Regression: host Rebel plus one bot Special Force: killing the bot ends the round (`sf-eliminated`); killing both -> draw.
6. Real-build smoke: SP `fy_dust_c11` and MP `de_dust2_cz` load, no `Host_Error`.

## 7. Done when

The new and changed checks pass with every other self-test; x64 test and real builds succeed; the evidence of 6.3 is in the plan; fork PR merged and
tagged; hl gitlink bumped; TACTICAL_FORCE.md updated; conventions met (tabs, `P15az.1` tags in comments, CRLF where the file has it).
