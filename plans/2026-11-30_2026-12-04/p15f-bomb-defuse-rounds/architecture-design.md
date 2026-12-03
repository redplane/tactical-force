# P15f — Bomb defuse rounds: architecture design

- **Task:** P15f (`plans/2026-11-30_2026-12-04/p15f-bomb-defuse-rounds/`). Feature ID **F15.6**.
- **Depends on:** **P15e** (bomb events), **P15c** (teams, `TeamScore`), **P15b**. Fork branch `tf/p15f-bomb-defuse-rounds` from P15e's tag;
  hl branch `features/p15f-bomb-defuse-rounds`.
- **Status: READY after P15e** (Q-F1 to Q-F6 answered on 2026-12-03; Q-F2 chosen by the main session, see section 0). One point the answers
  left open is flagged in section 0 (Q-F1b) with the architect's default; the human may override it.
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`.
- **References:** **[RGD]** ReGameDLL_CS `1f16a7f2` (fetched 2026-12-03): `multiplay_gamerules.cpp:880-940` (`CheckWinConditions` order: needed
  players, VIP, prison, **bomb**, **extermination**, hostages), `:945-1000` (`InitializePlayerCounts`), `:1043-1086` (`NeededPlayersCheck`: a team
  with nobody = no scoring, "Game commencing"), `:1272-1340` (`Target_Bombed`, `Target_Defused`, `BombRoundEndCheck`), `:1342-1432` (`Round_Cts`,
  `Round_Ts`, `Round_Draw`, `TeamExterminationCheck`), `:3027-3070` (`CheckRoundTimeExpired`: on a bomb map time-out = CT win "target saved";
  the round clock does not expire while a bomb is planted), `:2061-2075` (restart: `CleanUpMap`, `GiveC4`); `gamerules.h:45-46` (`ROUND_RESPAWN_TIME`
  20 s, `ROUND_BEGIN_DELAY` 5 s), `:121-152` (money rewards); `game.cpp:28-49` (`mp_roundtime` 5, `mp_freezetime` 6, `mp_c4timer` 45,
  `mp_maxrounds` 0, `mp_winlimit` 0, `mp_startmoney` 800). The human's own TFM plugin `GamePlay_DeathMatch.sma:23-27,124-167` (round time
  **2.5 min**, freeze **0 s**, `DeathMatch/MaxRound` **9**).

## 0. Questions (answered 2026-12-03)

| # | Question | Answer |
|---|---|---|
| **Q-F1** | **SP and a team with nobody.** | **[human] bomb-defuse rounds run in multiplayer only** (a recorded, human-decided exception to the SP/MP parity rule). A single-player `de_` map runs the classic rules: no teams, no rounds, no planting, one log line `TFMODE singleplayer: bomb-defuse is multiplayer only, using classic` (P15b 3.1). |
| **Q-F1b** | **Multiplayer with one team empty** (not covered by the answer). | **[architect default, human may override]** rounds run while at least one player is on a team: a lone Rebel on a listen server can plant, the explosion ends the round (Rebel win) and the round restarts; time-out = Special Force win; extermination counts only when both teams have players. This keeps the one-player listen-server practice of P15e 3.7. The CS alternative (free play, no round ends until both teams have a player) stays available as `Decide( ..., roundsWithOneTeam = false )`. |
| **Q-F2** | **Round numbers and names.** | **Chosen by the main session from the human's TFM config; human may override:** round time **2.5 min**, freeze **0 s**, max rounds **9** then the next map (`GamePlay_DeathMatch.sma:23-27,128`), under the CS names `mp_roundtime` (minutes), `mp_freezetime` (s), `mp_maxrounds` (0 = no limit); round-end delay `mp_round_restart_delay` 5 s (CS); C4 timer `mp_c4timer` 45 s (P15e). |
| **Q-F3** | **Money, buy menu, loadout per round.** | **[human] as proposed:** no money and no buy menu (CS amounts in `gamerules.h:121-152` noted for a later task). Survivors keep what they carry; a player who died gets the TF spawn loadout (USP + reserve, both teams). Weapons on the floor are removed at restart. |
| **Q-F4** | **Defuse kit.** | **[human] no defuse kit for now:** defusing always takes the no-kit time (10 s, P15e). No kit flag, no kit command. |
| **Q-F5** | **Map reset at restart and dead players.** | **[human] as proposed:** restart removes: planted / defused bombs, dropped weapons (weaponboxes) and the C4 on the floor; **armouries** (P12e: today "no respawn until map restart") **come back every round** (CS `CleanUpMap`); breakables and doors are **not** reset (TF has no reset path for them; noted). Dead players wait until the next round (CS), watching from their body (no spectator modes in TF yet); a player who joins in the first 20 s of a round spawns at once (CS `ROUND_RESPAWN_TIME`), later joiners wait. |
| **Q-F6** | **Win voices.** | **[human] no voices.** A mission-result image is shown instead: the winning team sees `mission_success`, the losing team `mission_failed`, translated from the human's `TFM_MissionMessage.sma` in the new task **P15h**. This task sends the result (`TFRound` winner, 3.4). |

## 1. Goal

In bomb defuse the game runs in rounds: freeze, live, end on the first CS win condition (explosion, defuse, extermination, time-out), show
the winner, count team wins on the scoreboard, wait, clean up and restart with the C4 given to a random Rebel. Multiplayer only.

## 2. Findings (TF)

- No round concept anywhere; `CHalfLifeMultiplay::Think` handles `mp_timelimit` / `mp_fraglimit` and intermission (`EndMultiplayerGame`).
- Respawn: MP respawns a dead player after a delay (`FPlayerCanRespawn`, `FlPlayerSpawnTime`). SP never runs this mode (Q-F1), so the SP
  death flow is untouched.
- Armouries (`server/entities/armoury_entity.cpp`, P12e) hide on take; no reset path (need `ResetForRound()`).
- Spawn loadout `TF_GiveDefaultLoadout` (P11/P12m) on every spawn.

## 3. Design

### 3.1 Round state machine (pure, `game_shared/tf_round_rules.{h,cpp}`)

Phases: `Idle` (no player on any team; or, with `roundsWithOneTeam` false, a team empty), `Freeze` (`mp_freezetime` s: players cannot move or fire; freeze 0 skips it),
`Live` (round clock `mp_roundtime` min), `Ended` (`mp_round_restart_delay` s, 5) -> restart -> `Freeze`.

Win decision `tf_round_rules::Decide( counts, bomb, clockExpired, oneTeamRule )`, CS order:

| Order | Condition | Result |
|---|---|---|
| 1 | (`roundsWithOneTeam` false only, Q-F1b) a team has no player | no decision (waiting) |
| 2 | bomb exploded | Rebel win (`target-bombed`) |
| 3 | bomb defused | Special Force win (`bomb-defused`) |
| 4 | both teams have players: all Special Force dead (and at least one died) and a Rebel alive | Rebel win (`sf-eliminated`), **even with the bomb planted** |
| 5 | both teams have players: all Rebels dead (and at least one died), a SF alive, **no bomb planted** | Special Force win (`rebels-eliminated`) |
| 6 | both teams have players, everybody dead, no bomb planted | draw |
| 7 | round clock expired and no bomb planted | Special Force win (`target-saved`) |
| — | a bomb is planted | the round clock does not expire; the bomb (2/3) or 4 ends the round |

### 3.2 Mode behaviour (`CBombDefuseMode`)

| # | Decision |
|---|---|
| R1 | `Think` drives the phases, evaluates `Decide` each frame in `Live` (and on `PlayerKilled`, `ClientDisconnected`, `OnBombExploded`, `OnBombDefused`). |
| R2 | **Round end:** win or loss -> **no center text and no voice**: the P15h mission-result image (Q-F6); a draw -> center text "Round draw" (TFM has no draw image, so the plugin showed nothing; the text is the architect's choice, the human may drop it). The winning team's wins +1 -> `TeamScore` to all, `TFRound` message (3.4, with the winner), `TFBomb` state 0 when no bomb (P15g hides the icon), log `TFROUND end winner=<rebel|sf|draw> why=<..> round=<n> score=<r>-<s> t=<s>`. |
| R3 | **Restart** (after the delay): remove `tf_planted_c4`, weaponboxes and floor items of `weapon_c4`; armouries `ResetForRound()` (Q-F5); every player on a team respawns at a team spot (P15c), survivors keep their items (Q-F3), the dead get the loadout; give `weapon_c4` to one random Rebel (`RANDOM_LONG` over the Rebels; none -> no C4, logged), log `TFROUND start round=<n> c4=<player|none>`. |
| R4 | **Freeze:** `m_tfActionFreeze` for every player during `Freeze` (the P15e speed input) and weapons cannot fire (`CanAttack` false): no plant, no shot. |
| R5 | **Respawn:** `FPlayerCanRespawn` false in `Live` / `Ended` (dead wait, watching from their body), except joiners in the first 20 s (Q-F5). |
| R6 | **Match end:** `mp_maxrounds` (9) reached -> the existing intermission / next-map path (`EndMultiplayerGame`); no extra image (the TFM plugin shows the mission image per round only in this mode). `TFROUND match end rounds=<n> score=`. |
| R7 | **Scoreboard:** team rows show round wins (P15c D4 `TeamScore`); a new connection gets both scores in `InitHUD`. |
| R8 | **Round clock HUD:** the client shows the remaining round time (mm:ss) **bottom-centre** (CS position; the top centre is the P15g bomb icon), hidden while a bomb is planted (CS hides the clock then) and in `Ended`; visual tuned by screenshot. A TFM-style top score panel is P15c's Q-C1 (B), not here. |

### 3.3 Single-player (human decision 2026-12-03)

Not run. A `de_` map in SP uses the classic rules (P15b 3.1): no rounds, no clock, no team scores, no mission image; the log line
`TFMODE singleplayer: bomb-defuse is multiplayer only, using classic` says so. This is a recorded exception to the SP/MP parity rule.

### 3.4 Messages

`TFRound` (new): byte phase (0 idle, 1 freeze, 2 live, 3 ended), short seconds left in the phase, byte round number, byte winner (0 none,
1 Rebel, 2 SF, 3 draw). `MSG_ALL` on every phase change, `MSG_ONE` in `InitHUD`. The client clock counts down locally between messages.

### 3.5 Logs (both builds)

`TFROUND start`, `TFROUND live`, `TFROUND end`, `TFROUND match end`, `TFROUND give-c4 player=<n>|none`, `TFROUND restart removed bombs=<n>
boxes=<n> armouries=<n>`.

## 4. Database / API / environment

Database: none. API: none. **Settings** (server, both builds; Q-F2): `mp_roundtime` (minutes, default **2.5**, clamp 1..9 as CS),
`mp_freezetime` (seconds, default **0**, clamp 0..60), `mp_maxrounds` (default **9**, 0 = no limit), `mp_round_restart_delay` (5, clamp 1..15).
Test build: `tf_dev_round_restart` (end the round as a draw now), `tf_dev_round_time <s>` (set the clock). No environment variables, no secrets.

## 5. Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/tf_round_rules.{h,cpp}` | new pure phases + `Decide`. |
| `server/gamerules/tf_mode.cpp` | R1-R7 in `CBombDefuseMode`; settings registration. |
| `server/gamerules/multiplay_gamerules.cpp` | delegate respawn (R5), match end (R6). |
| `server/player.cpp` | `CanAttack` freeze. |
| `server/entities/armoury_entity.{h,cpp}` | `ResetForRound()`. |
| `server/user_messages.{h,cpp}`, `client/hud.h`, `client/hud_round_clock.cpp` (new), `client/hud_msg.cpp` | `TFRound`, clock HUD (R8). |
| `client/tf_bomb_selftest.cpp` | round tests. |
| `TACTICAL_FORCE.md` | "Bomb defuse: rounds (P15f)". |

## 6. Tests to define (`client/tf_bomb_selftest.cpp`)

| Test | Branches |
|---|---|
| `TestRoundDecide` | each row of the 3.1 table in order and the precedence between them: exploded beats eliminated; defused beats time-out; SF eliminated with bomb planted -> Rebel win; Rebels eliminated with bomb planted -> no decision; all dead + bomb planted -> no decision (bomb decides); time-out with bomb planted -> no decision; one team empty with `roundsWithOneTeam` true (Q-F1b default: rows 2, 3, 7 still apply, 4-6 do not) and false (no decision); nobody on teams -> Idle. |
| `TestRoundPhases` | Idle -> Freeze (first player joins) -> Live after `mp_freezetime` (0 -> straight to Live) -> Ended on a win -> Freeze after the delay; clock frozen while planted; `mp_maxrounds` 9 reached after round 9 -> match end, 0 -> never; defaults 2.5 / 0 / 9 / 5; clamps of the four settings (NaN, negative, huge). |
| `TestLateJoin` | joined at 0, 19.9, 20.0, 20.1 s into Live -> spawn / spawn / wait / wait. |
| `TestPickC4Carrier` | 0 Rebels -> none; 1 -> that one; n -> index in range for 100 seeds. |
| logged run (test build), listen server, 2 clients (Rebel, SF), `de_dust2_cz` | five rounds covering: explosion (Rebel win), defuse (SF win), SF killed (Rebel win), Rebel killed without a plant (SF win), time-out with `tf_dev_round_time 10` (SF win); scoreboard screenshot after round 5 showing the wins; the clock HUD screenshot; a third client joining mid-round waits (after 20 s) and spawns next round; armoury taken in round 1 is back in round 2. |
| logged run, SP `de_dust2_cz` (**both modes covered**) | `TFGAMERULES ... mode=classic` and `TFMODE singleplayer ...`; no `TFROUND` line in 3 minutes; the player can die and the HL SP death flow runs as on `fy_dust_c11`; no round clock, no mission image. |
| logged run, one-player listen server `de_dust2_cz` (Q-F1b) | plant, explode -> Rebel win, restart with the C4 given again; a time-out round (`tf_dev_round_time 10`) -> Special Force win. |
| logged run, listen server, 9 rounds with `tf_dev_round_time 5` | match end after round 9 -> intermission / next map. |
| NPC death rule | not touched (no NPC change). |
| real-build smoke | the listen-server run (rounds 1-2 without dev commands), no `Host_Error`. |

**Existing tests that must change:** none.

## 7. Contract

```cpp
// game_shared/tf_round_rules.h
namespace tf_round_rules
{
enum class Phase : unsigned char { Idle = 0, Freeze, Live, Ended };
enum class Winner : unsigned char { None = 0, Rebel, SpecialForce, Draw };
enum class Why : unsigned char { None = 0, TargetBombed, BombDefused, SfEliminated, RebelsEliminated, AllDead, TargetSaved };
struct Counts { int rebels, rebelsAlive, rebelsDead, sf, sfAlive, sfDead; };
struct BombState { bool planted, exploded, defused; };
struct Decision { Winner winner; Why why; };
Decision Decide( const Counts &c, const BombState &b, bool clockExpired, bool roundsWithOneTeam );	// Q-F1b default: true
constexpr float kDefaultRoundTimeMin = 2.5f, kDefaultFreeze = 0.0f, kDefaultRestartDelay = 5.0f; constexpr int kDefaultMaxRounds = 9;	// Q-F2 (TFM)
bool CanLateSpawn( float secondsIntoLive );	// < 20 (CS ROUND_RESPAWN_TIME)
int  PickC4Carrier( int rebelCount, unsigned seed );	// -1 when none
float ClampRoundTime( float minutes ); float ClampFreeze( float s ); int ClampMaxRounds( float v ); float ClampRestartDelay( float s );
const char *WhyName( Why w );	// "target-bombed", "bomb-defused", "sf-eliminated", "rebels-eliminated", "all-dead", "target-saved"; "" otherwise
}
```

## 8. Done when

Builds clean; self-tests pass; the five-round MP run, the SP (classic) run, the one-player and nine-round runs and the screenshots (scoreboard with wins, clock) approved; real-build smoke
passes; TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
