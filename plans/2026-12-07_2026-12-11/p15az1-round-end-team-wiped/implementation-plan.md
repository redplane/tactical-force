# P15az.1 implementation plan (developer)

Branches: fork `redplane/PrimeXT` `tf/p15az1-round-end-alone` from the latest `tf-base-N` (fetch tags first; take the next free number at tag time),
PR into `master`, tag; hl `features/p15az1-round-end-alone` bumps the gitlink (rebased on current hl main before merge).

## Changes (fork, `game/primext`)
- `game_shared/tf_round_rules.h`: comment of `Decide` (rows 4 to 6), new `Eliminated( const Counts &, bool bombPlanted )`.
- `game_shared/tf_round_rules.cpp`: `Eliminated` with the three predicates of design 3.1; `Decide` keeps rows 1-3 and 7 and calls `Eliminated( c, b.planted )`.
- `client/tf_bomb_selftest.cpp` `TestRoundDecide`: new checks (design 6.1) and the two approved changed checks + comment (6.2).
- `TACTICAL_FORCE.md` "Bomb defuse: rounds": win decision text, P15az.1 tag.
- `server/gamerules/tf_mode.cpp`: review only (no path assuming both teams); no change expected.

## Changes (hl)
- gitlink bump, this plan with evidence. `features.md` is the product-owner's, not touched.

## Tests
`TestRoundDecide` cases per design 6.1 (lone Rebel/SF dead with/without bomb, exploded, 2 Rebels, one-team rule off, draw, `Eliminated` direct table).
Existing tests touched: the two approved checks (lines 358-359) and one comment.

## Other
Database: none. Env vars: none. FGD / loadout / weapon files: none (no weapon).
Evidence per design 6.3 in the test build with `TF_LOADOUT_DIR` scratch; real-build smoke run.

## Result (implemented)
Fork PR redplane/PrimeXT#203 merged, tag `tf-base-202` (201 was the newest when I fetched). hl gitlink -> tf-base-202.

Evidence (`evidence/`, test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, worktree dist):
- `log-selftests.txt` (`p15az1_selftests.cfg`): all `tf_*_selftest` 0 failed, `tf_bomb_selftest` 299 passed, except `tf_weapons_selftest` 1 failed ("P13p precache: the client's model list holds the p_ model of every registry weapon"), caused by this worktree's dev-asset import (291 of 330 files, a source asset missing on this machine); unrelated to rounds.
- `log-rounds.txt` (`p15az1_rounds.cfg`, MP `de_dust2_cz`, maxplayers 4): host alone on Rebel + `tf_dev_kill 1` -> `TFROUND end winner=sf why=rebels-eliminated`, `TFMISSION winner=sf success=0 failed=1`, next round started after 5 s (shot `a-...mission-failed.jpg`); host alone on SF -> `winner=rebel why=sf-eliminated`, mission failed (shot `b-...`); bot SF killed with the host Rebel -> `winner=rebel why=sf-eliminated`; both killed -> `winner=draw why=all-dead`.
- `log-bomb.txt` (`p15az1_bomb.cfg`): host alone on Rebel, `tf_dev_bomb_plant a`, `tf_dev_kill 1`: the round stays live while the bomb ticks (shot `c-bomb-ticking-...`), then `TFROUND end winner=rebel why=target-bombed`, `TFMISSION success=1` (shot `c-bomb-...mission-success.jpg`). (`log-rounds.txt` has the same case in round 5.)
- Real-build smoke: `real-build-sp-smoke.txt` (SP `de_dust2_cz`) and `real-build-mp-smoke.txt` (MP, maxplayers 4): no `Host_Error` / `Sys_Error`. SP `fy_dust_c11` is not imported on this machine.
- `tf_mode.cpp` reviewed: `EndRound` / `SendMissionResults` need no change.
