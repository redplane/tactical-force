# P15bs.2: Create server: only three game plays: implementation plan

Phase: PLAN (no code yet). Developer agent, 2026-12-16. Design: `architecture-design.md` (READY).

## 0. Human approvals recorded (2026-12-16)

The human approved the design, including:
1. Under Default, maps without a mission prefix (for example `crossfire`) are NOT listed; they appear only under Team Deathmatch and Free For All (design D3).
2. Editing P15bs.1's own self-tests in `client/tf_create_server_selftest.cpp` (`TestGamePlays`, `TestGamePlayFromOld`, `TestMapFits`, `TestPlanGame`), exactly as listed in design section 5.2. No other existing test is touched.

## 1. Branches and workspace

- Own git worktree of `hl` (for example `D:\big-projects\hl-wt-p15bs2`, branch `features/p15bs2-create-server-three-game-plays` from `main`) with its own `game/primext` submodule checkout and its own `dist`. The human's checkout `D:\big-projects\hl` and `dist\x64` are never touched, and the human's game is never killed.
- Fork `redplane/PrimeXT`: branch `tf/p15bs2-create-server-three-game-plays` from tag `tf-base-255` (latest), PR into `master`, merge, tag `tf-base-256`.
- `hl` PR (base `main`): gitlink bump to `tf-base-256`, `README.md` line ~243, this plan, `evidence/`.
- No engine, mainui, server-code or content change. No new cvar, no new environment variable, no database.

## 2. Changes

Fork (`game/primext/`):
- `game_shared/tf_create_server.h`: enum `GamePlay { Default = 0, TeamDeathmatch, FreeForAll, Count }`; `GamePlayFromOld( const char *savedMode )` one argument; other declarations per design section 3 (`kDefaultGamePlay = Default`).
- `game_shared/tf_create_server.cpp`: `GamePlayName` (3 labels, "" out of range); `GamePlayFromSaved` (current labels, plus P15bs.1 labels "Bomb Defuse" / "Team Rounds" / "VIP Assassination" case-insensitive -> true and Default; else false and Default); `GamePlayFromOld` ("Team Deathmatch" -> TDM, "Free for all" -> FFA, else Default); `IsRoundBased` (Default only); `ModeFor` (Default -> `Mode::Default`); `MapFits` (Default: `DefaultPlayFor( map ) != DefaultPlay::Deathmatch`; TDM/FFA: any non-empty map; nullptr / "" nothing). `PlanGame` body unchanged.
- `menu/tf_create_server_menu.cpp`: line 4 header comment (three game plays); load path `GamePlayFromOld( ui_tf_cs_mode )` (map argument removed); `mode` alias call. No layout change.
- `menu/tf_menu_entry.cpp`: `tf_dev_createserver` help comment (line ~96).
- `client/tf_create_server_selftest.cpp`: section 3 below.
- `TACTICAL_FORCE.md` "Create server" section: Game play rows, Default map list, migration text.

Files created/changed in `hl`: gitlink `game/primext`, `README.md`, `plans/.../implementation-plan.md`, `plans/.../evidence/*`. FGD: not applicable (no weapon).

## 3. Test cases (`client/tf_create_server_selftest.cpp`, test build, `tf_create_server_selftest`)

Unchanged and must still pass: `TestModes`, `TestDefaultPlay`, `TestSaved`, `TestRoomName`, `TestPassword`, `TestPlan`, `TestRoundTime`, `TestLimitsAndBots`.

Changed (approved):
- `TestGamePlays`: labels "Default", "Team Deathmatch", "Free For All"; "" for `Count` and 9; round trip of each label; "free for all" in upper and lower case; "Bomb Defuse", "TEAM ROUNDS", "VIP Assassination" -> true and Default; "", nullptr, "junk" -> false and Default; `IsRoundBased` true only for Default; `ModeFor` Default / TDM / FFA; `kDefaultGamePlay == Default`.
- `TestGamePlayFromOld`: one argument; "Team Deathmatch" -> TDM, "Free for all" -> FFA; "Default", "", nullptr, "junk" -> Default.
- `TestMapFits`: de_dust2_cz, DE_Nuke, cs_office, fy_dust_c11, AIM_map, as_oilrig fit Default / TDM / FFA; crossfire and es_x fit TDM / FFA only; "" and nullptr fit none; `Count` fits nothing.
- `TestPlanGame`: `BombDefuse` -> `Default` in the first case and the refusal block; "Bomb Defuse on cs_office is MapNotForPlay" becomes "Default on crossfire is MapNotForPlay"; the VIP cases become Default on `as_oilrig` (9:01 BadRoundTime, 9:00 Ok with `mp_roundtime 9`); new cases Default on `cs_office` and `fy_x` Ok with `tf_mode ""` and the round settings. TDM / FFA cases untouched.

Branch coverage: every branch of the changed functions is hit by the cases above (current label, each old label, junk/null, each `MapFits` arm, each `IsRoundBased` / `ModeFor` value).

## 4. Existing tests touched

Only the four P15bs.1 functions above, approved by the human.

## 5. Evidence (`plans/.../evidence/`, worktree dist, test build, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch folder in the worktree `.tools`, `TF_EXPECT_KIND=test`; menu driven by `tf_dev_createserver`)

1. `tf_create_server_selftest` log: 0 failures.
2. Screenshot: Game play drop-down open, showing exactly Default / Team Deathmatch / Free For All.
3. Screenshot: Default form with the Map list open (de_ / as_ / cs_ / fy_ / aim_ maps together, names only, no crossfire), Round time 2:30 and Rounds row visible; log `TFCREATESTATE play="Default" rows=round`.
4. Default start on a `de_` map (`de_dust2_cz`): log `TFCREATE start ... play="Default" mode=default` and server `TFMODE` bomb defuse; Default start on an `as_` map (`as_oilrig`): `TFMODE` VIP assassination; one TDM start with bots (unchanged path). Screenshots of each in game.
5. Migration: `config.cfg` with `ui_tf_cs_play "VIP Assassination"` opens on Default; with only `ui_tf_cs_mode "Default"` opens on Default (logs).
6. Real build (`scripts\build-game.bat x64`) smoke: form opens with three game plays, a Default start, no `Host_Error`, `tf_dev_*` commands absent.
7. SP/MP: same as P15bs.1 (form starts multiplayer only; rules are the existing shared ones; bots MP only).

Screenshots are checked against the expected list before they are relayed.

## 6. Build and verify

`scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` in the worktree, both clean; no lint step. Then the PRs (fork first, then `hl`), merge when tests pass, per the project rules.

## 7. Result (implemented 2026-12-16)

- Fork PR redplane/PrimeXT#257 merged, tag `tf-base-256` (branched from `tf-base-255`; no other tag was newer at merge time). hl gitlink bumped to it.
- Tests: `tf_create_server_selftest` 71 passed, 0 failed (`evidence/extract-selftest.txt`). Test and real x64 builds clean. Only the four approved P15bs.1 test functions changed.
- Evidence (`evidence/*.cfg` run scripts, `evidence/extract-*.txt` log extracts; screenshots are not committed, they are under `.tools/shots/` of the worktree `D:\big-projects\hl-p15bs2`):
  - Game play list open: Default / Team Deathmatch / Free For All (`.tools/shots/menu/_shot0002.png`); Default form with Round time 2:30 and Rounds (`_shot0001.png`); Default Map list open, as_oilrig / de_dust2_cz / fy_dust_c11 together by name (`_shot0003.png`); TDM lists 6 maps incl. non-prefix ones (`extract-menu.txt`, `maps=6`).
  - Starts: Default on `de_dust2_cz` (`TFCREATE start ... play="Default" mode=default`, `TFMODE client mode=1` bomb defuse, `.tools/shots/de/`), Default on `as_oilrig` (`TFMODE client mode=5` VIP assassination, `.tools/shots/as/`), TDM with bots Easy (`TFMODE client mode=2`, 5 bots added, `.tools/shots/tdm/`).
  - Migration (`extract-migrate.txt`): `ui_tf_cs_play` "VIP Assassination" and "Team Rounds" open on Default; `ui_tf_cs_mode "Default"` with a saved map opens on Default; "Free for all" stays Free For All. Old labels via `tf_dev_createserver play` / `mode` map to Default (`extract-menu.txt`); `play junk` is refused.
  - Real-build smoke (`extract-real-smoke.txt`): form opens on Default with the round rows (`.tools/shots/real/_shot0000.png`), a Default start on `de_dust2_cz` runs a round, 0 `Host_Error`, no `tf_dev_*`.
