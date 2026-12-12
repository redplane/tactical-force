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

## Result (implemented)
Fork PR redplane/PrimeXT#205 merged (merge commit `5a38e3df`), tag `tf-base-205` (204 was the newest when I fetched; rebased onto the P15az.5 master first). hl gitlink -> tf-base-205.

- **Self-tests** (test build, final tree, `evidence/log-st.txt`): every `tf_*_selftest` 0 failed, including `tf_weapons_selftest` 1121 passed, `tf_shield_selftest` 45, `tf_mode_selftest` 178, `tf_bomb_selftest` 316, `tf_hud_selftest` 215, `tf_create_server_selftest` 35, `tf_handshake_selftest` 25.
- **`tf_weapons_selftest` "P13p precache: the client's model list holds the p_ model of every registry weapon": ENVIRONMENTAL, not a real failure.** Reproduced on a baseline in this worktree (unmodified `tf-base-202`, test build): 1101 passed, 1 failed. The cause is two missing p_ models in the worktree dist, `models/weapons/awp/p_awp.mdl` and `models/weapons/famas-g2/p_famas-g2.mdl` (their third-party source folders are absent on this machine, so `import-dev-assets.bat` copies 291 of 330 files); the server cannot precache a model that is not installed, so the client list lacks it. Copying the two files from the main dist (read-only) made the check pass (1105 passed, 0 failed) with no source change. The check itself is sound (`found[32]` holds the 30 registry rows). No fix needed.
- **Other environment notes:** this worktree dist also lacks the C4 models (copied from the main dist for the run) and `fy_dust_c11.bsp` (copied from the main dist, never committed); `cs_tftest.bsp` is a renamed copy of `de_dust2_cz.bsp`, dist only. A first run after the P15az.5 rebase failed 11 checks (shield / data files) only because the hl content folder was still from before P15az.5; rebasing hl onto the current main fixed them.
- **Evidence** `evidence/README.md` (logs, 21 screenshots, cfgs, `run_all.sh`): the top-centre `SF | best-of | REB`, a team wiped out ends the round with the right winner and the next round starts, the dead wait (no respawn mid-round: `tf_bot_list task=dead health=0` 15 s after the kill), time-up draw, host alone, best of 5 match end, cs_ map, SP unchanged, de_ bomb defuse (explode and defuse) unchanged, forced tdm / classic.
- **Real-build smoke** (`TF_EXPECT_KIND=game`, `evidence/log-real-*.txt`): SP and MP, fy_dust_c11 and de_dust2_cz, no `Host_Error` / `Sys_Error`; MP fy_ shows `mode=elimination` and the top-centre display; SP fy_ `TFMODE singleplayer: elimination is multiplayer only, using classic`.
- **Existing tests changed:** only the approved ones listed above. No other self-test pinned the old behaviour.
