# P15ca.17 implementation plan: end-of-match vote (game play, then map)

Status: PLAN, waiting for approval. Design: `architecture-design.md` (human approved, with all defaults V1-V10, 2026-12-19).
Worktree `D:\big-projects\hl-p15ca17`; hl branch `features/p15ca17-map-vote` (from `main` 5c52908); fork branch `tf/p15ca17-map-vote` (from `tf-base-284`), expected tag `tf-base-288`, hl PR stacked on `features/p15ca14-killcam` (or `main` if it merges earlier).

## 0. Final killcam hand-off (P15ca.14 amendment, design 2.1 and 7)

- Entry is exactly `bool tf_map_vote_server::Begin( float now, float holdUntil )`. `holdUntil` = end of P15ca.14's final killcam; 0 = none (the value passed in this task, since P15ca.14 is not merged in my base).
- The timeline `begin` (start of the 4 s Result stage) is `max( now, holdUntil )`; later stages follow from it. No `HoldResultUntil`, no other hook (dropped).
- A skipped vote (`mp_chattime` path) is extended to `holdUntil + mp_chattime`.
- `GoToIntermission` calls `Begin( gpGlobals->time, 0 )` here. P15ca.14's rebase (or mine, whichever merges second) passes `tf_killcam_server::FinalHoldUntil()` and replaces P15ca.14's interim intermission hold in `Think`; `OnMatchWinningKill` (PlayerKilled) is P15ca.14's and is kept.
- Self-test: `Timeline` begin with holdUntil 0, earlier than now, later than now; borders follow `begin`.

## 1. Changes (fork `game/primext`)

New:
- `game_shared/tf_map_vote.{h,cpp}`: pure module of design 3.1 (`StageAt`, `EarlyClose`, `PlayOptions`, `PickMaps`, `CurrentPlay`, `Tally`, `Encode`/`Decode`, `StateText`/`ParseStateText`, `SplitOptions`) with `Timeline` built from `max( now, holdUntil )`.
- `server/tf_map_vote_server.{h,cpp}`: design 3.2 , cvar `tf_map_vote`, state (options, per-voter votes, timeline, last broadcast), `TFVOTE` log lines, 0.25 s coalesced `TFVote` broadcast, `tf_test_mapvote` and `tf_dev_mapvote_bots_vote` under `TF_DEV_TESTS`.
- `client/tf_map_vote_client.{h,cpp}`: `TFVote` handler (`HookMessage`), cvars `tf_vote_state` / `tf_vote_options`, commands `tf_vote <n>` (ServerCmd) and `tf_vote_menu`, opens `menu_tfvote_ingame` at a new stage.
- `client/tf_map_vote_selftest.cpp`: `tf_map_vote_selftest` (test build only).
- `menu/tf_vote_menu.cpp`: screen `menu_tfvote_ingame` (tiles, countdown bar, hover/own-vote/winner frames, levelshot, Escape), `tf_dev_mapvote_menu` (test build).

Changed:
- `server/gamerules/multiplay_gamerules.{h,cpp}`: `GoToIntermission` calls `Begin`; `Think` while `g_fGameOver` calls `Frame` when the vote runs (else today's `mp_chattime` path); `ChangeLevel( chosenMap, tfMode )` (validates with `IS_MAP_VALID`, sets `tf_mode`, logs `TFNEXTMAP ... why=vote`, falls back to the random pick); `InitHUD` -> `SendState`; level start -> `Reset`.
- `server/gamerules/gamerules.cpp` (shared `ClientCommand`) or the file where the intermission refusal lives: `tf_vote <n>` (placed before the refusal block, which stays).
- `server/client.cpp`: `ClientDisconnect` -> `OnDisconnect` (one line).
- `server/user_messages.{h,cpp}`: `gmsgTFVote` (size -1).
- `server/game.cpp`: `RegisterCvars`, `RegisterDevCommands`.
- CMake: `server/CMakeLists.txt` (+`tf_map_vote.cpp`, `tf_map_vote_server.cpp`, `game_shared/tf_create_server.cpp`), `client/CMakeLists.txt`, menu sources `CMakeLists.txt`.
- `TACTICAL_FORCE.md`: section "End-of-match vote (P15ca.17)".

hl repo: gitlink bump, `README.md` paragraph, this folder (`implementation-plan.md`, `evidence/`).

Not touched: engine, mainui fork, Create server screen, FGD (no weapon), loadout catalogue, version header. No database, no new environment variable (evidence runs use `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`).

## 2. Test cases

`client/tf_map_vote_selftest.cpp` (one test per function, every branch):
- `StageAt`: before begin, each border (begin, resultEnd, playEnd, mapEnd, showEnd), after showEnd = Finished.
- `EarlyClose`: not all voted, all voted (now+1), no humans, end already earlier than now+1.
- `Timeline` build: holdUntil 0 / earlier than now / later than now.
- `PlayOptions`: round maps present -> Default, TDM, FFA; no round map -> TDM, FFA; no maps -> none.
- `PickMaps`: fewer than 6, exactly 6, more than 6 (two seeds differ, both valid), current excluded, current alone kept, case-insensitive sort, Default excludes non-round maps, TDM/FFA accept all.
- `CurrentPlay`: "", "de", "tdm", "ffa", "classic", junk, null.
- `Tally`: clear winner, tie containing current (TieCurrent), tie without current (roll 0 and 0.99), no votes stage 1 (NoneCurrent), no votes stage 2 (NoneRandom by roll), out-of-range votes ignored, 0 options.
- `Encode`/`Decode`: round trip with and without options, 6 names of 31 bytes, truncated buffer rejected, capacity too small, `secondsLeft` clamp.
- `StateText`/`ParseStateText`/`SplitOptions`: round trip, junk, empty, trailing `;`.
- Play -> `tf_mode` mapping (`ModeSetting( ModeFor( play ))`) for all three plays.

Staged `tf_test_mapvote` (test build, live server): `start` (TDM with bots, then bomb defuse), the host votes FFA then a map, `check play ffa`, `check map <name>`, `ties`, level changes with `TFMODE ffa`; `TFMAPVOTETEST <stage>: ok|FAIL`.

Existing tests touched: none (confirmed with the design 6.2). Existing suites (`tf_next_map`, intermission, create server) must still pass.

## 3. Evidence (test build, own dist, `TF_NO_MOUSE=1`, scratch `TF_LOADOUT_DIR`, 1600x900 and 1280x1024)

As design 6.3: both stages and the Show stage; TDM -> FFA by vote; Default -> Default; second client (`TF_INSTANCE`) voting, counts and tie rule; early close; Escape and `tf_vote_menu`; late joiner; bot-only skip; `tf_map_vote 0`; single-player smoke (no `TFVOTE`); real-build smoke run with quiet `engine.log`. Screenshots checked against the layout before reporting.

## 4. Questions

None open. (`tf_vote` goes in the shared `ClientCommand` before the intermission refusal: confirmed by the coordinator.)

## Implementation notes (deviations from the plan, 2026-12-19)

- `tf_vote` is handled in `server/client.cpp` `ClientCommand` next to `tf_loadout_server::ClientCommand` (not in `gamerules.cpp`): same effect, one line, and the intermission refusal block is untouched.
- Wire (`tf_map_vote.h`): one more byte, `winner` (0 none, 1..N), and a `context` string (the game play in effect) before the options, so the Show stage can say "Next: <map> / <game play>". `tf_vote_state` has a `winner` field, `tf_vote_options` starts with the context.
- `ClientDisconnect` calls `OnDisconnect` before the game-over early return (the stock function returns at once while the match is over). A client counts as a voter once his HUD runs (`m_fGameHUDInitialized`); a client still loading gets the screen from `InitHUD` (`SendState`).
- `Frame` takes an `Outcome` (map, whether `tf_mode` changes, its value): `tf_mode` is only set when the voted game play differs from the current one.
- Test build only: `tf_test_mapvote freeze|release|on_connect <s>`, client `tf_dev_mapvote_script` (a cfg cannot drive the screen: its waits sit in the command buffer ahead of the command the client sends to open it).
- Files added by the work: `game_shared/tf_map_vote.{h,cpp}`, `server/tf_map_vote_server.{h,cpp}`, `client/tf_map_vote_client.{h,cpp}`, `client/tf_map_vote_selftest.cpp`, `menu/tf_vote_menu.cpp`.
- Evidence: `evidence/` (screenshots at 1600x900 and 1280x1024; the logs are summarised in `evidence/runs.md`).
