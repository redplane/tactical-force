# P15az.7 implementation plan (developer)

Human instruction (2026-12-12): implement without stopping for approval; the human approved (a) the self-test changes of design 8.2 and (b) the one-line wiring note in CLAUDE.md and the agent blocks.

Branches: fork `redplane/PrimeXT` `tf/p15az7-team-rounds` from `tf-base-202` (fetch tags first, rebase onto the newest `tf-base-*`, take the next free number at tag time; P15az.4 works in parallel), PR into `master`, tag.
hl `features/p15az7-team-rounds` bumps the `game/primext` gitlink (rebased onto the current hl `main` before merge).

## Changes (fork, `game/primext`)
- `game_shared/tf_game_mode.{h,cpp}`: `Mode::Elimination = 4`; `FromMapName` fy_ / aim_ / cs_ -> Elimination (cs_ keeps `Missing::Hostage`); `FromSetting` elimination / rounds / teamrounds; `HasTeams`, new `PlaysTeamRounds`; `Resolve` downgrades Elimination in SP, `isPrefix` includes fy_ / aim_; `Name`.
- `game_shared/tf_round_rules.{h,cpp}`: `Why::TimeUp`, `DecideElimination` (uses P15az.1's `Eliminated( c, false )`), `WhyName` "time-up".
- `server/gamerules/tf_team_round_mode.{h,cpp}` (new): `CTeamRoundModeBase : CTeamModeBase`, the round machinery moved out of `CBombDefuseMode` (hooks `DecideRound`, `MatchKind`, `OnRoundReset`, `OnRoundCleanup`, `OnRoundPlayer`, `OnRoundSpawned`, `OnRoundBegun`, `OnRoundEnded`). The glob in `server/CMakeLists.txt` picks the file up (no CMake edit).
- `server/gamerules/tf_mode.cpp`: `CBombDefuseMode : CTeamRoundModeBase` keeps only the bomb; new `CEliminationMode`; `Create( Elimination )`; `RoundFrozen()` reads the base.
- `server/gamerules/gamerules.cpp`: the "not implemented" log names the mode used (`using elimination` for cs_).
- `game_shared/tf_score_panel.{h,cpp}`: Elimination (4) shows the Teams frames like bomb defuse (top-centre `SF wins | best-of | REB wins`) and carries the round target in the middle frame.
- `client/hud_round_clock.cpp`, `client/scoreboard.cpp`: the clock / "BEST OF N" / team-row wins run for `PlaysTeamRounds( mode )`.
- `game_shared/tf_handshake.{h,cpp}`: `Gameplay::TeamRounds` ("Team rounds") for the Elimination mode (server list / handshake); `menu/tf_join_server_menu.cpp`: "Team rounds" filter entry (appended).
- `game_shared/tf_create_server.{h,cpp}`: `DefaultPlay { BombDefuse, Deathmatch, MeleeTeamRounds, TeamRounds }`, labels, `RoundsActive` for de_ / fy_ / aim_ / cs_ (the form needs no layout change: `menu/tf_create_server_menu.cpp` only calls these).
- `TACTICAL_FORCE.md`: "Game modes" table and logs; new section "Team rounds on fy_, aim_ and cs_ maps (P15az.7)"; "Create server" labels and Rounds rows.

## Changes (hl)
- gitlink bump; `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md`: the approved line "On fy_, aim_, cs_ maps a multiplayer game plays team rounds (P15az.7); an evidence run that needs deathmatch respawns sets `tf_mode classic`."
- this plan and `evidence/`.

## Tests (test build, `tf_*_selftest`)
- `tf_mode_selftest` `TestModeElimination` (new): setting words, forced modes win over the prefix, rounds forces it on any map, SP downgrade, name / wire value 4, `HasTeams`, `PlaysTeamRounds`, `KeepsBombSites`.
- `tf_bomb_selftest` `TestRoundDecideElimination` (new, 17 checks) + the `WhyName( TimeUp )` check.
- `tf_hud_selftest` (hud_panels_selftest.cpp): Elimination panel rows (3 new checks).
- `tf_create_server_selftest`: cs_ / fy_ / aim_ labels, `MapEntry`, `RoundsActive`; `tf_handshake_selftest`: `TeamRounds`.

## Existing tests touched (approved, design 8.2)
`client/tf_mode_selftest.cpp`: the cs_ / as_ / es_ and fy_ / aim_ / awp_ `FromMapName` checks, the cs_x and fy_x `Resolve` checks (MP and SP), the SP "classic maps are the same" check (split), `requested == Classic` for fy_x, and the "no setting in single-player is unchanged" check (now an unprefixed map, plus a new one for fy_x).
`client/tf_create_server_selftest.cpp` `TestDefaultPlay`: the `DefaultPlayFor` cs_ / fy_ / AIM_ cases, the labels, `MapEntry`, `RoundsActive`.
No other existing test needed a change (the full suite was run before and after; see the result).

## Other
Database: none. Env vars: none. FGD / loadout catalogue / weapon data files: none (no weapon). Network: `TFMode` carries 4.
Evidence per design 8.3 (test build, `TF_LOADOUT_DIR` scratch, worktree dist, `TF_NO_MOUSE=1`); real-build smoke run.
`tf_weapons_selftest` single failure ("P13p precache ... p_ model of every registry weapon"): checked against a baseline in this worktree, see the result.
