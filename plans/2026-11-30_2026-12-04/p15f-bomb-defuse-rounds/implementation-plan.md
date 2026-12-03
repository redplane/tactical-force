# P15f — Bomb defuse rounds: implementation plan

Task folder: `plans/2026-11-30_2026-12-04/p15f-bomb-defuse-rounds/`. Design: `architecture-design.md` (READY, Q-F1 to Q-F6 answered 2026-12-03). Authority: the main session approves this plan
for the human; it follows the approved design, so it is pre-approved. Base: fork master `e7e4a36c` (tag `tf-base-117`, P15e merged); P15i runs in parallel from the same base.

## Branches

- Fork `redplane/PrimeXT`: `tf/p15f-bomb-defuse-rounds` from `tf-base-117` -> PR into `master`, merge, tag `tf-base-N+1` (checked with `git ls-remote --tags` right before tagging; if P15i merged first, merge fork master in, re-run the tests, take the next free tag).
- `hl`: `features/p15f-bomb-defuse-rounds` from `main` -> PR (plan, evidence, gitlink bump).

## Changes (fork)

| File | Change |
|---|---|
| `game_shared/tf_round_rules.{h,cpp}` (new) | the pure rules: `Phase`, `Winner`, `Why`, `Counts`, `BombState`, `Decide` (design 3.1 order), `CanLateSpawn`, `PickC4Carrier`, the four clamps, `MatchOver`, `FormatClock`, `WhyName`, `WinnerName`. Added to `server/CMakeLists.txt` and `client/CMakeLists.txt`. |
| `server/gamerules/tf_mode.{h,cpp}` | `CBombDefuseMode`: the phase machine (`RoundThink`, `StartRound`, `GoLive`, `EndRound`, `HandleJoiners`, `CleanUpMap`, `RespawnSurvivor` / `RespawnDead`, C4 draw, match end, `SendRound`); the three bomb events set the round flags; `FPlayerCanRespawn` false outside `Idle`; new hook `ITfGameMode::SkipSpawnLoadout`; `tf_mode::RoundFrozen()`; the four `mp_*` settings registered (both builds); test build: `tf_dev_round_restart`, `tf_dev_round_time`, `tf_dev_kill`. |
| `server/gamerules/multiplay_gamerules.cpp` | `PlayerSpawn`: no loadout top-up for a survivor (`SkipSpawnLoadout`). |
| `server/player.cpp` | freeze: attack buttons cleared and the speed held at 1 u/s while `tf_mode::RoundFrozen()`. |
| `server/entities/armoury_entity.{h,cpp}` | `ResetForRound()` (back at its place, one item again, touchable). |
| `server/user_messages.{h,cpp}` | `TFRound` (7 bytes: phase, seconds left, round, winner, Rebel wins, Special Force wins). |
| `client/hud_round_clock.cpp` (new), `client/hud.{h,cpp}`, `client/CMakeLists.txt` | `CHudRoundClock`: the `TFRound` handler, the clock bottom centre. |
| `client/scoreboard.cpp` | the team rows of bomb defuse show the round wins in the ping column. |
| `client/tf_bomb_selftest.cpp` | the round tests (below). |
| `TACTICAL_FORCE.md` | "Bomb defuse: rounds (P15f)". |

Departures from the design text, both small (the user-visible result is the same):

1. **`TeamScore` is not used.** HL's `TeamScore` overrides the team's frags and deaths on the scoreboard (P15c noted it), so the round wins ride in `TFRound` and the team row shows "N wins" in its ping column.
2. **A win / loss shows a result line** ("Target bombed: Rebels win" ...) as the interim of the P15h image (the human asked for the round-end text of each win type in the evidence); `OnRoundEnded` is the hook P15h uses. A draw shows "Round draw".

No change to the FGD (no weapon). No back-weapon or ground data file (no weapon). Database: none. Environment variables: none. Existing tests touched: none.

## Test cases

`client/tf_bomb_selftest.cpp` (`tf_bomb_selftest`, test build): `TestRoundDecide` (every row of the table and the precedence: exploded beats eliminated, defused beats the time-out, SF eliminated with the bomb planted -> Rebel win, Rebels eliminated / all dead / time-out with the bomb planted -> no decision, one team empty with the one-team rule on and off, nobody on a team, the name tables), `TestRoundSettings` (defaults, the four clamps with NaN / negative / huge, `MatchOver`, `FormatClock`), `TestLateJoin` (19.9 / 20.0 / 20.1 s), `TestPickC4Carrier` (0, 1, n Rebels, 100 seeds).

Logged runs (test build, `TF_EXPECT_KIND=test`, own run dir `.tools/p15f/run`, ports 27615 / 27616): the two-client round run (draw with the late joiner waiting, explosion, defuse, SF eliminated, Rebels eliminated, time-out; armoury back; scoreboard with wins), the one-player run (Q-F1b), the nine-round match end, SP `de_dust2_cz` (classic, no `TFROUND` line), a freeze-time run (`mp_freezetime 6`), a real-build smoke run (two rounds, no dev commands, no `Host_Error`).

## Result (implemented, fork PR #120, tag `tf-base-119`, fork master `ed408d3d`; P15i `tf-base-118` merged in first)

Test build `scripts\build-game.bat x64 test` and real build: both clean. Evidence in `.tools/p15f/` (logs and screenshots, not committed).

- Self-tests: `tf_bomb_selftest` 151 passed, 0 failed (round cases included); `tf_mode_selftest` 75 / 0; `tf_test_bomb`, `tf_test_bombsites` pass; `tf_test_round` 8 / 0 (armoury reset).
- Two-client scripted run (`tf_dev_round_when` steps): draw (dev) with the late joiner waiting (`late-join into=27 spawn=0`, `tf_dev_kill` finds no living player 2, respawns next round: `players=2`), explosion (`target-bombed`), defuse (`bomb-defused`), SF eliminated, Rebels eliminated, time-out (`target-saved`); score 1-1, 2-1, 2-2, 2-3 on the scoreboard ("N wins" in the ping column); the clock bottom centre, hidden while the bomb is planted; round-end text per win type; C4 given again each round (`TFROUND give-c4`).
- One-player listen server (Q-F1b): plant, explosion -> Rebel win, restart with the C4 given again, time-out -> Special Force win.
- Freeze run (`mp_freezetime 6`): `TFSPEED max=1` during the freeze, `TFBOMB plant start` only after `TFROUND live`.
- Nine rounds (`tf_dev_round_time 3`): `TFROUND match end rounds=9 score=0-9`, intermission, next map load, no `Host_Error`.
- SP `de_dust2_cz`: `mode=classic`, `TFMODE singleplayer ...`, no `TFROUND` line.
- Real-build smoke (`mp_roundtime 1`, two clients): rounds 1 to 3 ran, no `Host_Error`.

Known limits: the dead wait with the stock death camera (no spectator mode yet); a lone dead player in a one-team game waits for the clock (design table). New test-build commands: `tf_dev_round_restart`, `tf_dev_round_time`, `tf_dev_kill`, `tf_dev_round_when`, `tf_test_round`.
