# P15cd.1: TDM / FFA map rule and the current map first in the vote: implementation plan

Developer, 2026-12-22. The design is confirmed and the human approved the existing-test changes on 2026-12-22 ("Approve all"), so the plan goes straight into implementation (pre-authorized).
Fork branch `tf/p15cd1-map-vote-current-map` from `tf-base-316`; hl branch `features/p15cd1-map-vote-current-map`. Multiplayer only.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/tf_create_server.{h,cpp}`: `MapFits( TeamDeathmatch | FreeForAll, map )` = `DefaultPlayFor` is bomb defuse, team rounds or VIP rounds (the de_, cs_, as_ prefixes, letter case ignored); Default unchanged.
- `game_shared/tf_map_vote.{h,cpp}`: `PickMaps` puts the current map (installed spelling) first when it fits the game play, then up to `kMaxMapOptions - 1` others (seeded partial shuffle, sorted by name); a current map that does not fit, is not installed or is empty is not offered; no duplicates.
- `server/tf_map_vote_server.cpp`: the `TFVOTE stage=map` line ends with `current=<shown|absent>`.
- Docs: `game/primext/TACTICAL_FORCE.md` (end-of-match vote), hl `CLAUDE.md` and the three agent wiring blocks (convention bullet).
- No new setting, cvar, environment variable or database change. Wire and menu unchanged (the option order is the order on screen).

## Tests

- `client/tf_create_server_selftest.cpp` `TestMapFits`: de_dust2_cz, DE_Nuke, cs_office, as_oilrig fit all three plays; fy_dust_c11 and AIM_map fit Default only; crossfire, es_x, tf_arena nothing; empty and nullptr nothing; `GamePlay::Count` nothing. `TestPlanGame`: TDM on `fy_x` and FFA on `aim_y` are `MapNotForPlay`.
- `client/tf_map_vote_selftest.cpp` `TestPlayOptions` (no round map -> none; fy_ and aim_ only -> Default; one as_ map -> all three) and `TestPickMaps` (current first and once, another letter case, TDM after an fy_ map, Default with an fy_ current map, only the current fits, not installed, nullptr / empty, fewer than 6, same seed / other seed, no duplicates).

## Existing tests touched (approved 2026-12-22)

`TestMapFits` rows and message, `TestPlayOptions` "no round map -> TDM, FFA", `TestPickMaps` "the current map is left out" and "sorted by name" (now: current first, the rest sorted), and the wording of "the current map alone is kept".
**Also touched (a consequence the design did not list):** the placeholder map `"fy_x"` of the TDM and FFA rows in `TestPlanGame` and `TestSpectate` (and `TestAutoKickSetting`) became `"de_x"`: `PlanGame` refuses an fy_ map for TDM / FFA now (`MapNotForPlay`), so six unrelated checks failed on the map name only. The checks themselves are unchanged. A duplicate check in `TestPickMaps` uses `de_a` / `DE_A` (it used `a` / `A`, which are not de_ maps).

## Evidence

Test build (`TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, own dist): `tf_map_vote_selftest`, `tf_create_server_selftest`; `tf_test_mapvote start` + votes on `de_dust2_cz` with `tf_mode tdm` (current first), on `fy_dust_c11` voting TDM (current absent) and voting Default (current first); real-build smoke runs.

## Result (2026-12-22)

- Fork PR https://github.com/redplane/PrimeXT/pull/317 merged, tag `tf-base-317`.
- `tf_map_vote_selftest` 79 passed / 0 failed, `tf_create_server_selftest` 87 / 0 (`evidence/*.log`).
- Live votes (`tf_test_mapvote start`, the host votes; installed maps de_dust2_cz, as_oilrig, de_crossfire, fy_dust_c11):
  A) `tf_mode tdm` on de_dust2_cz, vote TDM: `TFVOTE stage=map options=de_dust2_cz,as_oilrig,de_crossfire current=shown`;
  B) fy_dust_c11 (Default), vote TDM: `options=as_oilrig,de_crossfire,de_dust2_cz current=absent` (fy_dust_c11 not offered);
  C) fy_dust_c11, vote Default: `options=fy_dust_c11,as_oilrig,de_crossfire,de_dust2_cz current=shown` (first).
- Deviation: no screenshots of the Create Server map list (an in-game menu screenshot run was not done); the list is `MapFits` filtered, which `TestMapFits` and `TestPlanGame` pin. Setup note: the fy_dust_c11 used for B and C was copied read-only from the main dist into this worktree's dist (never committed, the human's file untouched).
- Real-build smoke runs: SP `smoke-map.bat de_dust2_cz` (logcheck OK), MP TDM with bots: no `Host_Error`.
