# P15cf.2: The Ghost game play: implementation plan

Developer, 2026-12-23. Design CONFIRMED (architecture-design.md, "Status: ready"); the plan is pre-approved by the human's delegation to the main session
(2026-12-23, "Approve. I only care about the final result"), including the two existing self-test changes (decision 13). Straight into implementation.
Fork branch `tf/p15cf2-ghost-game-play` from `tf-base-328`; hl branch `features/p15cf2-ghost-game-play`. Multiplayer only; `tf_version.h` is not touched.

## Changes (fork `redplane/PrimeXT`, `game/primext`)

New files:
- `game_shared/tf_ghost_rules.{h,cpp}` (pure): `MapAllowsGhost( map )` (de_, cs_, as_ prefix, letter case ignored).
- `server/tf_ghost_server.{h,cpp}`: `BeginMap( res )` (logs `TFGHOST match=on|off mode= map=` and `TFMODE ghost refused map= reason=prefix`), `MatchOn`, `IsGhostTeam`, `IsGhost`, `GameDescription`; test build `tf_test_ghostmatch`.
- `client/tf_ghost_selftest.cpp`: `tf_ghost_selftest`.

Changed:
- `game_shared/tf_create_server.{h,cpp}`: `Mode::Ghost` (name "Ghost", setting "ghost"), `GamePlay::Ghost` (four game plays), `GamePlayName`, `IsRoundBased`, `ModeFor`, `MapFits` (same rule as TDM / FFA), `RoundsActive( Mode::Ghost, map )`, `ModeFromSaved`; `PlanGame` needs no branch (round based: the Default round settings with `tf_mode ghost`).
- `game_shared/tf_game_mode.{h,cpp}`: `IsGhostSetting`, `Resolution::ghost` / `ghostRefused`, `Resolve` (setting ghost = the prefix mission, source Setting, ghost only in multiplayer on a de_ / cs_ / as_ map).
- `game_shared/tf_map_vote.{h,cpp}`: `kMaxPlayOptions` 4, `CurrentPlay( "ghost" )`.
- `game_shared/tf_handshake.{h,cpp}`: optional key `sv_tf_ghost`, `Answer::ghost`, `DisplayName`. `game_shared/tf_server_list.cpp`: mode filter, change check and change text use `DisplayName` / `ghost`.
- `game_shared/tf_team_choice.cpp`: `RowActiveForCreate` true for Ghost (it has the teams of Default).
- `server/gamerules/gamerules.cpp` (`BeginMap` in `InstallGameRules`, `GetGameDescription`), `server/tf_handshake_server.{h,cpp}` (the published cvar `sv_tf_ghost`, 7 published values), `server/game.cpp` (registers `tf_test_ghostmatch`).
- `menu/tf_create_server_menu.cpp` (VIP ban context for Ghost; the form already lists every game play below `Count` and its round rows follow `IsRoundBased`), `menu/tf_vote_menu.cpp` (Ghost description, four narrower tiles so that they fit 1024 units, the map stage label), `menu/tf_join_server_menu.cpp` (`DisplayName` for the column, sort and filter; filter entry "Ghost" and alias `ghost`).
- CMake: server and client lists (`tf_ghost_rules.cpp`, `tf_ghost_server.cpp`, `tf_ghost_selftest.cpp`); `client/hud_spread_debug.cpp` registers the self-test.
- `TACTICAL_FORCE.md`: "Ghost game play (P15cf)" section and the Create server rows line.

hl repo: `CLAUDE.md` and the three agent wiring blocks (`.claude/agents/architect.md`, `developer.md`, `product-owner.md`): the "Maps per game play" bullet names Ghost (four game plays, an fy_ map after Team Deathmatch or Ghost won is not offered); gitlink bump; this plan; evidence.
No weapon, FGD, catalogue, back-weapon or ground change; no database, no HTTP API, no environment variable.

## Tests

Client self-tests (test build, pure):
- `tf_create_server_selftest` (111): `TestGhostPlay`: `GamePlayFromSaved` Ghost in any case, the three old saved values unchanged, mode name / setting / `ModeFor`, `ModeFromSaved`, `IsRoundBased`, `RoundsActive` (de_, cs_, as_ yes; fy_, aim_, crossfire, nullptr no), `MapFits` (4 fit, 7 do not), `PlanGame` (`tf_mode ghost`, the 8 settings in order, `BadRoundTime`, `MapNotForPlay` on fy_, Ok on cs_).
- `tf_map_vote_selftest` (82): `CurrentPlay` ghost / GHOST / " ghost " / "ghosts"; four plays at most, Ghost offered only with a de_ cs_ as_ map; `PickMaps` Ghost (an fy_ current map not offered, a fitting current map first).
- `tf_mode_selftest` (257): `IsGhostSetting` rows; `Resolve( "ghost" )` on de_ / as_ / CS_ (mission and ghost), fy_ / aim_ / crossfire / no map (refused), single-player (classic, no ghost), tdm and "" (no ghost).
- `tf_handshake_selftest` (29): no `sv_tf_ghost` parses (ghost false); "1" ghost true and `DisplayName` "Ghost"; "0", "x", empty false.
- `tf_server_list_selftest` (39): a Ghost row passes the Ghost filter only.
- `tf_ghost_selftest` (6): `MapAllowsGhost` against `MapFits( Ghost )` over 12 names; the mission of each prefix equals Default's.
Server (test build): `tf_test_ghostmatch` (5 checks: `MatchOn`, `Resolve`, the active mode, `GetGameDescription`, `sv_tf_ghost`).

## Existing tests touched (decision 13, approved by the human 2026-12-23)

- `client/tf_create_server_selftest.cpp` `TestGamePlays`: `(int)GamePlay::Count == 3` became `== 4` and the name check includes "Ghost" (message "the four labels").
- `client/tf_map_vote_selftest.cpp` `TestPlayOptions`: the full map list gives Default, TDM, FFA, Ghost (4); one as_ map gives 4 plays.
Nothing else is edited; the other tests are untouched and pass.

## Database / environment

No database, no diagram, no environment variable. The server cvar `tf_mode` gains the word `ghost`; the published rules gain the optional key `sv_tf_ghost`.

## Evidence (`evidence/`)

Test build (`TF_EXPECT_KIND=test`, `scripts\run.bat`, 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch): `selftests.txt`, Create Server screenshots (four game plays, Ghost selected, its map list), the Create Server state lines, Ghost server logs on de_dust2_cz, as_oilrig and cs_assault (CZ map, scratch install) with bots (`TFGHOST match=on`, `tf_test_ghostmatch`, `TFROUND end ... why=`), a refused-map case, the end-of-match vote offering Ghost. Real build: smoke runs (single-player, a Ghost multiplayer start) with a quiet `engine.log`.

## Result (2026-12-23)

- Self-tests (`evidence/selftests.txt`): `tf_create_server_selftest` 111, `tf_map_vote_selftest` 82, `tf_mode_selftest` 257, `tf_handshake_selftest` 29, `tf_server_list_selftest` 39, `tf_ghost_selftest` 6, plus `tf_team_choice_selftest` 30, `tf_map_capacity_selftest` 27, `tf_vip_selftest` 72: all passed, 0 failed.
- Create Server (`evidence/1-3-*.jpg`, `create-server-lines.txt`): the Game play list holds Default, Team Deathmatch, Free For All, Ghost; with Ghost selected the Round time and Rounds rows are active and the map list is `as_oilrig`, `cs_assault`, `de_dust2_cz` (the installed fy_dust_c11 is not offered, Default lists 4 maps); starting it logs `TFCREATE start ... play="Ghost" mode=ghost`.
- Ghost rounds with bots (`evidence/ghost-de.log`, `ghost-as_oilrig.log`, `ghost-cs_assault.log`; `+tf_mode ghost`, fill quota 8): `TFGHOST match=on mode=bomb-defuse|vip-assassination|elimination`, `tf_test_ghostmatch: 5 passed`, de_dust2_cz round 1 ended `winner=rebel why=sf-eliminated`, as_oilrig round 2 `winner=rebel why=vip-not-escaped` (round 1 `draw time-up`), cs_assault (a Condition Zero map installed only in the scratch dist) `winner=rebel why=sf-eliminated`.
- `evidence/ghost-fy.log`: `+tf_mode ghost +map fy_dust_c11` logs `TFMODE ghost refused map=fy_dust_c11 reason=prefix`, `TFGHOST match=off mode=elimination`, description "Tactical Force - Team Rounds"; `sv_tf_ghost` 0.
- Vote (`evidence/4-*.jpg`, `5-*.jpg`, `vote.log`): four tiles (Default, Team Deathmatch, Free For All, Ghost), `TFVOTE begin ... plays=Default,Team Deathmatch,Free For All,Ghost current=Ghost`; voting Ghost gives `result stage=play winner=Ghost`; the map stage offers `de_dust2_cz,as_oilrig,cs_assault,de_crossfire` (de_/as_/cs_ only, the current map first).
- Single-player unchanged: `tf_mode_selftest` (Resolve ghost in single-player -> classic, no ghost); the single-player test run logs `TFGHOST match=off mode=classic`.
- Real build (`evidence/smoke-real-build.txt`): single-player logcheck OK; Ghost listen server start with 6 bots, no `Host_Error`.
- Deviations: none. `tf_version.h` untouched. The vote tile width is narrower with four tiles (232 u instead of 280 u) so that they fit the 1024-unit layout.
