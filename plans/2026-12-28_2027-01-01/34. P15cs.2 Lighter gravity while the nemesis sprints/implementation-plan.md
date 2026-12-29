# P15cs.2: Lighter gravity while the nemesis sprints: implementation plan

Developer, 2026-12-29. Approved under the human's standing authorisation ("Do it, I only care about the final result"), so no stop for approval. Design: `architecture-design.md` (D2.1 - D2.8).

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15cs2-nemesis-gravity` from `tf-base-441`, PR into `master`, merge commit, next tag.
- `hl`: `features/p15cs2-sprint-gravity` from `main`: this plan, evidence, gitlink bump. Worktree `D:\big-projects\hl-p15cs2` (own dist and .tools).

## Changes (fork, `game/primext/`)
- `game_shared/playermove.cpp`: `PM_TfGravityScale()` + file-static `s_tfGravityScale` set at the start of `PM_PlayerMove`; the three gravity steps multiply by it; test-build client log `TFZOMBIE gravity-pred`.
- `server/tf_zombie_server.{h,cpp}`: `SyncClassKey` logs `TFZOMBIE gravity ... why=`; new `EndNemesisSprints( why )`; test-build call of `TF_Nemesis_TestFrame`.
- `server/gamerules/tf_zombie_mode.cpp`: `OnRoundEnded` calls `EndNemesisSprints( "round-end" )`.
- `server/tf_nemesis_test.cpp`: `tf_test_nemesis gravity <jump|classic|air|death|round> [sv_gravity]` (per-frame state machine).
- `client/tf_nemesis_selftest.cpp`: `TestNemesisGravity`. `TACTICAL_FORCE.md`: "Gravity during the sprint (P15cs.2)".
No weapon, FGD, loadout, ballistics, back-weapon or ground change. Database: none. Environment variables: none. Existing tests touched: none.

## Tests
- Client `tf_nemesis_selftest` `TestNemesisGravity` (key -> factor, apex ratio 1.25 at gravity 800 and 600).
- Server stages (live, bots): `gravity jump` (nemesis + human, ratio 1.25 / 1.00), `gravity jump 600` (host gravity), `gravity classic` (Classic zombie unchanged), `gravity air` (switch in mid-air, no jolt), `gravity death`, `gravity round` (why=round-end).
- Evidence: `evidence/results.md`; prediction error with `fakelag 150`; real-build smoke.
