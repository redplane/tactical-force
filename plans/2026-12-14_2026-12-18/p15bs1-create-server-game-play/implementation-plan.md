# P15bs.1: implementation plan (developer)

Status: PLAN, waiting for approval. Design: `architecture-design.md` (confirmed 2026-12-16, Q1-Q5 answered with the defaults, see `human-answers.md`). Section numbers (D1-D13, 4.x, 7.x) refer to it.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15bs1-create-server-game-play` from the latest `tf-base-N` tag (`tf-base-252` today). PR into `master`, merge, tag the next `tf-base` number. The sibling tasks P15bq.1 (Five Seven) and P15br.1 (Galil) are planned in parallel and each takes the next tag in merge order, so the tag number is taken at merge time, after re-checking the fork's tags. The branch is rebased or merged on the latest `master` before the PR.
- `hl`: `features/p15bs1-create-server-game-play` from `main`. It holds the gitlink bump (`game/primext` to the new tag), `README.md`, this plan, `evidence/`. The gitlink bump goes in last, after the tag exists, and is re-checked against the sibling PRs (one gitlink: a conflict is resolved by taking the later tag that contains all three).
- No mainui fork, engine, content, server code, FGD or weapon change. No new server cvar.

## Changes

Fork (`game/primext/`):

1. `game_shared/tf_create_server.h` and `.cpp`: add section 4.1 additively: `GamePlay`, `GamePlayName`, `GamePlayFromSaved`, `GamePlayFromOld`, `kDefaultGamePlay`, `IsRoundBased`, `ModeFor`, `MapFits`, the kill / minute lists and defaults with `TdmKillsFromSaved`, `FfaKillsFromSaved`, `MatchMinutesFromSaved`, `ParseRoundTime`, `FormatRoundTime`, `RoundTimeSetting`, the bot difficulty names and `BotDifficultyFromSaved`, `GameForm`, `Setting`, `GamePlan`, `PlanGame`, and the two new `StartCheck` values appended (`MapNotForPlay`, `BadRoundTime`). Every existing function and enum value keeps its signature and result. `PlanGame` reuses `Plan`, `DefaultPlayFor` and the password check; the settings order is D11.
2. `menu/tf_create_server_menu.cpp`: the screen of 4.2: new widgets (`play`, `roundTime` field, `tdmKills`, `ffaKills`, `matchTime`, `bots`, `botDiff`), the `type` checkbox removed, the `target` label "Rounds", map list filtered by `MapFits` and shown by name only, "No map for this game play" item, row layout and draw order of D8, the handlers `OnGamePlay`, `OnBots`, `SetGamePlay`, `SetRoundTime`, `SetKills`, `SetMatchMinutes`, `SetBots`, `SetBotDifficulty`, `Start` (builds a `GameForm`, calls `PlanGame`, shows the refusal messages, applies `base` as today then loops over `settings` with `CvarSetString` after `exec lservercfgfile`), `State()` fields (`play=`, `roundtime=`, `kills=`, `time=`, `bots=`, `botdiff=`, `rows=`; `type=` removed), the saved cvars of D10 (new archived cvars in `_Init`, migration by `GamePlayFromOld`), the D12 log lines. `OpenLoadouts` keeps `BanContextForCreate( ModeFor( play ) == Mode::Default, map )`.
3. `menu/tf_menu_entry.cpp`: `tf_dev_createserver` actions `play`, `roundtime`, `kills`, `time`, `bots`, `botdiff`, `opendrop play|map|botdiff`; `mode` stays as an alias of `play` (`Default` gives Bomb Defuse). Help text updated. Test build only, as today.
4. `client/tf_create_server_selftest.cpp`: new test functions only (below), registered in the existing runner.
5. `TACTICAL_FORCE.md`: update the "Create server (P15ax.4)" section (4.3).

`hl`: `README.md` (Create server paragraph), `plans/.../implementation-plan.md`, `plans/.../evidence/`, the gitlink.

Not touched: DB (none), environment variables (none), FGD (no weapon), `tf_version.h`.

## Test cases (new functions in `tf_create_server_selftest.cpp`, test build, run by `tf_create_server_selftest`)

Exactly the table of section 7.1; each branch of the new code is covered:

- `TestGamePlays`: every `GamePlayName` (and out of range ""), `GamePlayFromSaved` each label, upper case, "", nullptr, "junk", "Default" (false, BombDefuse), `IsRoundBased`, `ModeFor`, `kDefaultGamePlay`.
- `TestGamePlayFromOld`: Team Deathmatch and Free for all with any map; Default with de_dust2, cs_office, fy_x, AIM_x, as_oilrig, crossfire, "" and nullptr mode.
- `TestMapFits`: de_/DE_, cs_/fy_/AIM_, as_, prefix-less maps, "" and nullptr, for each of the 5 game plays.
- `TestRoundTime`: the Ok, BadFormat and OutOfRange inputs of the design, `FormatRoundTime`, `RoundTimeSetting` (150 "2.5", 180 "3", 140 within 0.01), seconds untouched on a refusal.
- `TestLimitsAndBots`: the lists and defaults, each `*FromSaved` (listed, unlisted, "", nullptr, "100x"), bot difficulty names and `BotDifficultyFromSaved`, agreement with `tf_bot::ParseDifficulty` / `tf_bot::Name` for 0..3.
- `TestPlanGame`: the Bomb Defuse, TDM, FFA plans and their exact settings in order; FFA kills not in its list gives 30; refusal order (NoMap, MapNotForPlay, BadPassword, BadRoundTime); a bad round time ignored for TDM / FFA; `base` equals `Plan` of `ModeFor( play )`.

Branches that cannot be unit tested: the widget code in `menu/` (needs the engine UI). It is covered by the evidence runs below, driven through `tf_dev_createserver`.

## Existing tests touched

None (design 7.2). If one has to change I stop and report.

## Verify and evidence (design 7.3)

Worktree build, own `dist` (never the human's `dist\x64`), `scripts\build-game.bat x64 test` and the real build `scripts\build-game.bat x64`, `run.bat` at 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch folder, `TF_EXPECT_KIND=test`.

1. `tf_create_server_selftest` with 0 failures (old and new tests).
2. Form screenshots per game play (5), drop-downs open (Game play, Map, Bot difficulty), bots unchecked and checked.
3. Refusals: "9:01", "abc", a game play with no installed map.
4. Starts from the form with log checks: Bomb Defuse on `de_dust2_cz` with "2:20", Rounds 7, bots Hard, Players 6 (`TFCREATE start`, `TFROUND live ... clock=140`, round clock screenshot, 4 bots at hard); TDM 150 / 15 min with bots Easy; FFA 15 / 10 min bots off; Team Rounds on `fy_dust_c11` (melee-only spawn). Risk R1 (2:20 written as 2.333333): if the HUD clock reads 2:19 I stop and report, no server change.
5. Remembered values after close and reopen and after a game restart; old `ui_tf_cs_mode "Default"` + `ui_tf_cs_map "as_oilrig"` opens on VIP Assassination.
6. Real-build smoke run: the form opens, a TDM with bots starts, no `Host_Error`, no `tf_dev_*`.

Build and lint: x64 test and real builds must succeed; there is no lint step. Single-player and multiplayer: the form starts multiplayer only (D13); evidence shows the server started from the form behaves as one started with the same cvars from the console.

## Open points for the approver

- The tag number is not fixed now (see Branches).
- No other question; Q1-Q5 are answered.

## Result (implemented 2026-12-16)

- Fork PR `redplane/PrimeXT` #256 (merged), tag `tf-base-255` (the siblings P15bq.1 and P15br.1 had taken `tf-base-253` and `254`; master was merged into the branch before the PR and the build and self-test re-run).
- Tests: `tf_create_server_selftest` 69 passed, 0 failed (test build, after the merge with `tf-base-254`). Test and real x64 builds clean. No existing test changed.
- Evidence (`evidence/*.cfg` are the run scripts, `evidence/extract-*.txt` the log extracts; screenshots are not committed, they are under `.tools/shots/p15bs1` of the main checkout):
  - Menu, every game play (`extract-menu.txt`, shots `menu/`): Bomb Defuse (de_dust2_cz only), Team Rounds (fy_dust_c11), VIP (as_oilrig), TDM (6 maps, 50/100/150 and 10/15/30 min), FFA (15/30/60), bots unchecked (difficulty greyed) and checked, the Game play, Map and Bot difficulty lists open and drawn over the rows below; the chosen map stays when it fits, else the first one (de_dust2_cz to as_oilrig under VIP); refusals `9:01`, `abc`, `0:59`, `2:60`, `2:5` (`TFCREATE start refused bad-round-time`, no server).
  - Starts (`extract-start-*.txt`): Bomb Defuse de_dust2_cz 2:20, Rounds 7, Hard, Players 6: `TFROUND live clock=140`, HUD clock 02:12 eight seconds into the round, `BEST OF 7`, 4 bots at hard; TDM 150 / 15 min with Easy bots: `TFTDM start timelimit=15 killlimit=150`, 4 bots easy; FFA 15 / 10 min, bots off: `TFFFA start timelimit=10 fraglimit=15`, no bot; Team Rounds fy_dust_c11 3:00: `clock=180`, `map-rule=melee-only` kept.
  - R1 (round time rounding): not seen. The server logs `clock=140` for 2:20 and the HUD counts down from it (02:12 at 8 s).
  - Remembered (`extract-persist.txt`): TDM / as_oilrig / 150 / 15 min / 6 / bots Hard / roundtime 4:15 come back when the form is reopened after OK. Migration (`extract-migrate.txt`): old `ui_tf_cs_mode Default` + `as_oilrig` gives VIP Assassination; old `Free for all` gives Free For All; out-of-list saved values (`77`, `99`, `abc`, `9`) fall back to the defaults. The migration was checked by setting the registered cvars in the console; a config.cfg line for a cvar the menu has not registered yet is not applied by the engine (the same as for every `ui_tf_cs_*` value since P15ax.4).
  - No map for the game play (`extract-nomap.txt`): with as_oilrig hidden, VIP shows "No map for this game play" and OK is refused with the message (`TFCREATE start refused no-map`).
  - Real-build smoke (`extract-real-smoke.txt`): the form opens (`menu_tfcreateserver`), the TDM settings the form writes (set from the console, since a real build has no `tf_dev_createserver` and the evidence runs use no mouse) start a TDM with a bot quota in fill mode; 0 `Host_Error`.
- Docs: `game/primext/TACTICAL_FORCE.md` section "Create server (P15ax.4, P15bs.1)"; `README.md` paragraph. FGD, DB, environment variables: unchanged.
