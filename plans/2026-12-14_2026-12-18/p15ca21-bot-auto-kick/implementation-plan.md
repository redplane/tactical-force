# P15ca.21 implementation plan: Auto kick bot when real player joins

Status: PLAN, waiting for human approval. No code written. Design: `architecture-design.md` (approved 2026-12-20, Q1-Q5 incl. the Q4 default). Section numbers below refer to it.

## Branches / PRs
- Fork `redplane/PrimeXT`: branch `tf/p15ca21-bot-auto-kick` from **`tf-base-296`** (the design says 294; the latest tag is now 296, P15ca.20). Rebase if a newer tag appears. PR into `master`, merge, tag `tf-base-297` (or next free).
- hl: `features/p15ca21-bot-auto-kick` from `main`; PR bumps the `game/primext` gitlink, adds this task folder, `README.md`, `evidence/`. The `game/primext` submodule is not yet initialised in my worktree; I will init it there (own worktree only).
- No mainui_cpp change, no CMake change, no DB, no new environment variable (the new setting is the server cvar `tf_bot_auto_kick`, documented in `TACTICAL_FORCE.md` and README).

## Changes (fork, `game/primext/`)
1. `game_shared/bot/tf_bot_quota.{h,cpp}`: `QuotaInput::noAutoKick` (appended), `QuotaStep::held` (appended; `{0,0,0,0}` in `Decide`), `Kept()`, the `Decide` `want < bots` branch (3.1), `kPendingHumanTimeout`, `kReturnWindow`, `HumansForQuota`, `PendingHumans` (3.3).
2. `server/bot/tf_bot_manager.{h,cpp}`: cvar `tf_bot_auto_kick` (default 1, FCVAR_SERVER, registered beside `tf_bot_keep_slot`); `Count()` gets `pendingHumans`; `Input()` uses `HumansForQuota` and sets `noAutoKick`; `SyncQuota` uses the same count; new `OnClientConnect`, `OnPutInServer`; `OnDisconnect` and `LevelEnd` updated (expected-back, clear); `TFBOT` logs of 3.4.
3. `server/client.cpp`: `ClientConnect` calls `OnClientConnect` after the rules accepted; `ClientPutInServer` calls `OnPutInServer` first.
4. `game_shared/tf_create_server.{h,cpp}`: `GameForm::autoKickBots = true`, `GamePlan::autoKickBots`, setting `tf_bot_auto_kick` pushed right after `tf_bot_quota` (always `1` when Fill is off).
5. `menu/tf_create_server_menu.cpp`: `botKick` checkbox "Auto kick bot when real player joins" under Fill with bots, `ApplyBotRows()` (hidden when Fill off, rows below move up), `kRowH` 48 -> 44, cvar `ui_tf_cs_botkick` (default 1, archived), `LoadSaved` / `SaveChoices` / Start, log `botkick=` in `TFCREATE start` and `TFCREATESTATE` (+ `botdiffrow=`), dev hooks `botkick <0|1>` and `click botkick` (test build only), header comment.
6. `client/tf_bot_selftest.cpp`, `client/tf_create_server_selftest.cpp`: new tests (below).
7. `TACTICAL_FORCE.md`: bot settings line, Create server OK line, "Auto kick (P15ca.21)" paragraph.
No FGD, loadout, weapon or asset change (not a weapon task).

## hl repo changes
`game/primext` gitlink bump, `README.md` (Create server paragraph), this task folder (`description.txt`, `architecture-design.md` copied unchanged, this plan, `evidence/`).

## Test cases (test build, `#ifdef TF_DEV_TESTS`)
`TestBotQuotaAutoKick` (`tf_bot_selftest.cpp`, called from `BotSelfTest_f`):
- Fill 8 keep 1: 1 human/6 bots nothing in both; 2 humans/6 bots: checked remove 1 held 0, unchecked remove 0 held 1; 1 human/5 bots add 1 in both; unchecked 1 human/6 bots (a human left) nothing.
- Unchecked still removes for the quota: quota 0 with 4 bots remove 4; quota 3 normal with 6 bots remove 3; maxPlayers 4 with 6 bots remove to 3.
- Unchecked never adds beyond `FreeSlots` (full server add 0).
- `removeTeam` set only when remove > 0; P15ca.16 team rule unchanged.
- `Kept`: negative quota 0, quota above max-keep clamped, keep clamped 0..4, 0 for single-player and maxPlayers <= 1.
- Single-player sweep with `noAutoKick` true/false: add/remove/held 0.
- `HumansForQuota`: spawned + connecting; return-window floor before 60 s, not at 60 s or later; floor never lowers the count.

`TestPendingHumans`: Connect/Done/Count; reconnect refreshes time; expiry exactly at timeout still counted, just after not; slot 0 and 33 ignored; Clear.

`TestAutoKickSetting` (`tf_create_server_selftest.cpp`): fill on box on -> 1; fill on box off -> 0; fill off box off -> 1; fill off box on -> 1; `GamePlan::autoKickBots` matches; for all three game plays the setting is right after `tf_bot_quota`, before `tf_bot_difficulty`, `tf_spectate_mode` last; a `GameForm` without the new field gives `true`.

Branch coverage: every new branch of `Decide`, `Kept`, `HumansForQuota`, `PendingHumans`, `PlanGame` is hit above. Not unit-testable (engine/menu glue): manager wiring, menu layout; covered by the evidence run (screenshots + `TFBOT` / `TFCREATESTATE` lines).

## Existing tests touched (approved by the human 2026-12-20)
`TestPlanGame` in `tf_create_server_selftest.cpp` (lines ~256-258): settings count 7 -> 8, `"tf_bot_auto_kick"` inserted after `"tf_bot_quota"`. Nothing else in it changes; no other existing test is edited.

## Verification / evidence
Own worktree dist only (never `dist\x64`), launched by `scripts\run.bat`, env `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_INSTANCE` for extra clients. Build `scripts\build-game.bat x64 test` and real `scripts\build-game.bat`; run `tf_bot_selftest`, `tf_create_server_selftest` and the existing suites; evidence items 1-8 of design section 8 (menu screenshots with states, checked/unchecked join on `de_dust2_cz`, map change, console cvar, TDM, SP smoke, real-build `smoke-map.bat`) saved in `evidence/`.

## Database / env vars
No DB change. No new environment variable.

## Questions for the human
None blocking. Notes: (a) base tag is tf-base-296, not 294; (b) ending the design's `kRowH` 48 -> 44 will be judged by screenshot as the design says.

## Outcome (implemented 2026-12-20)
- Fork PR redplane/PrimeXT#298 merged, tag `tf-base-298` (branched from tf-base-296; master moved by P15ca.20.1 / tf-base-297, merged in, one doc conflict in TACTICAL_FORCE.md resolved).
- Self-tests (test build): `tf_bot_selftest` 1018 passed / 0 failed, `tf_create_server_selftest` 86 / 0, `tf_dropdown_selftest` 19 / 0 (`evidence/selftests.txt`). Real-build smoke `scripts\smoke-map.bat de_dust2_cz` (single-player rules): logcheck OK (`evidence/real_build_smoke.txt`).
- Evidence: menu screenshots `create_server_*.png` with the `TFCREATESTATE` lines (`menu_engine_log_excerpt.txt`); join scenarios `scenario_k1.txt` (checked: bot kicked at connect, before the joiner spawns, no churn) and `scenario_k0.txt` (unchecked: `quota hold ... why=autokick-off`, no kick, third client refused "server is full", no bot added when a human leaves).
- Deviations from the design: (1) `TFBOT pending expired` log line not implemented (the 300 s timeout is). (2) A fix found by the evidence runs: `ClientDisconnect` clears the edict flags, so a disconnected client's slot (a kicked bot too) counted as a human until reused; the manager now keeps `g_gone[slot]` (set in `OnDisconnect`, cleared in `OnPutInServer`, reset at level start) and `Count` skips such slots; a connecting human in a reused slot counts as pending only.
- Not run: the map-change churn scenario (design 8.4), the console `tf_bot_auto_kick 0` live toggle (8.5), TDM with the box unchecked (8.6): covered only by the unit tests (the expected-back window and the console cvar read `Input()` every step), not by a live run.

## Verification on the merged tree (tf-base-298, 2026-12-20)
- Self-tests, test build, listed in `evidence/selftests_merged_tree.txt`: tf_bot 1018/0, tf_create_server 86/0, tf_dropdown 19/0, tf_mode 246/0, tf_team_choice 30/0, tf_locked_rules 37/0, tf_intermission_join 12/0, tf_intermission 18/0, tf_handshake 25/0, tf_loadout 355/0, tf_server_list 38/0, tf_spectate 40/0, tf_map_vote 69/0, tf_vip 72/0, tf_nametags 79/0, tf_version 33/0 (passed/failed).
- Live scenarios (design 8.4 - 8.6), logs in `evidence/scenario_*.txt`:
  - Map change, box checked (`scenario_mapchange_k1.txt`): 1 bot + 2 humans before, `expect-back humans=2`, one `quota want=1 have=0` add after both humans return, no kick: 1 bot + 2 humans after. No add-then-kick churn.
  - Map change, box unchecked (`scenario_mapchange_k0.txt`): before 2 bots + 2 humans (4/4, `quota hold`); after the change `expect-back humans=2`, one bot added (want=1), no kick: 1 bot + 2 humans. The server is not as full as before the change (design 3.2 said it would be): the quota only adds up to Wanted, so the bot count goes from 2 to 1; no churn.
  - Console toggle (`scenario_toggle.txt`): `tf_bot_auto_kick 0` during a game: third human connects, `quota hold bots=1 humans=3 want=0 kept=3 why=autokick-off`, no kick, 4/4; `tf_bot_auto_kick 1`: next step `quota want=0 have=1 humans=3 ... autokick=1` + `kick slot=2 why=quota`.
  - TDM, box unchecked (`scenario_tdm.txt`): host rebel, bots sf + rebel, second human assigned sf by Auto (`TFTEAM assign player=4 team=sf why=auto`), `quota hold`, no kick, no team change, `tf_test_teamchoice quota` ok rebel=2 sf=2.
- Real build smoke on the merged tree: `evidence/real_build_smoke_merged_tree.txt` (logcheck OK).
