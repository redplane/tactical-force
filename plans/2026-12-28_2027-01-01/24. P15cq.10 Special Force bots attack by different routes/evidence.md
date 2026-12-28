# P15cq.10: Special Force bots attack by different routes: evidence

Test build, bots only (the host is killed at every spawn, so the rounds are 5 Rebel bots against 5 Special Force bots), `tf_mode hostage`, `mp_roundtime 2`, `sys_timescale 3`, `tf_rounds_target 13`;
waypoints are the navigation source on all three maps (`TFNAV source=waypoints ... pwf=valid`). Logs: `evidence/`. "Before" = the same runs of `tf-base-431` (the P15cq.9 evidence runs
`nD_*_before` and `nD_*_after`, which differ only in the Rebel test cvar; the Special Force plan is the old flank / waves one in both).

## Self-test

`tf_bot_selftest`: 2099 passed, 0 failed (2067 before: new `TestRoutesDistinct`, `TestDealRoutes`, `TestAssignToRoutes`, `TestShouldPushRoutes`; `TestIsFlank` is now the keep rule, `TestDecideSplit` rewritten, both approved H80).

## Natural 5 v 5 rounds, before and after (`evidence/natural-rounds-summary.txt`, per-run `TFBOTFLANK` lines in `evidence/n10_*-TFBOTFLANK.txt`)

Only the rounds played on the named map count (the match ends after 13 rounds and the vote moves to another map).

| map, build | rounds (SF wins) | plans | distinct routes per plan | bots per route | how the plans ended |
|---|---|---|---|---|---|
| cs_office, before | 22 (8) | 16 | 2 routes in 13 plans, 1 route (two waves) in 3 | 3 / 2 (flank 2, distract 3) | arrived 3, timeout 5, flanker-down 3, enemy-at-objective 1, round ended 4 |
| cs_office, after | 20 (9) | 17 | **3 routes in 17 of 17** | 2 / 2 / 1 in 17 of 17 | timeout 9, group-down 6, round ended 2; groups in place at the push: 0 in 7 plans, 1 in 3, 2 in 7 |
| cs_italy, before | 25 (11) | 14 | 1 route in 14 of 14 (every bot the same way) | all 5 on one route | round ended 14 |
| cs_italy, after | 9 (7) | 6 | 2 routes in 2 plans, 1 route in 4 | 3 / 2 | timeout 1, round ended 5 |
| cs_assault, after | 16 (8) | 12 | **3 routes in 12 of 12** | 2 / 2 / 1 in 5, 2 / 1 / 1 in 6 (a bot lost before the plan), 1 / 2 / 1 in 1 | group-down 7, round ended 5 |

- **Routes found.** cs_office: 3 routes at 4.7 to 6.0 k units, shared tail share 0.00 to 0.23 (`TFBOTFLANK plan ... len= shared=`). cs_assault: 3 routes, 0.00 shared. cs_italy: the hostage rooms have one
  corridor in; four candidates per plan were rejected (`candidate rejected ... shared=0.36 to 1.00`), 2 routes were found in 2 of 6 plans (shared 0.24, the edge), 1 route (two waves) in the others.
  The old rule found one distinct second route in 13 of 16 cs_office plans and in none of 14 cs_italy plans, and always put 2 bots on the flank and 3 on the main way.
- **No route overcrowded.** Every plan's deal is within 1 bot of even (`TFBOTFLANK plan ... deal=2/2/1`); the routes with fewer bots dealt are the ones where a Special Force bot died before the plan was made.
- **Arrive and push together.** The groups are dealt their own hold spot (hold distance 450 to 620 u from the hostages) and wait there. The push is one event for everybody (`TFBOTFLANK push why=`); in the
  natural rounds the groups did not all get in place at once: all-in-place pushes 0 of 35 plans, the 20 s timeout after the first group 10, a group down 13 (the lone bot of the 1-bot route is shot first),
  the round clock 12. A group is in place only when every living bot of it stands at the hold in the same 1.5 s; fights on the way (the fight task is above the walk) keep that rare. The mean push age was 62 s (cs_office) and 53 s (cs_assault) into the round.
- Bots join their route at the hop nearest to them when they first walk the plan (`TFBOTFLANK join slot= route= hop=`): the usual task has often taken them 5 to 7 hops forward by then; in the first
  build of this task they walked back to hop 0 and the groups were in place at 100 to 117 s of a 120 s round, now at 36 to 73 s.
- No `Host_Error`, `Sys_Error` or crash in any run.

## Stages (`evidence/stage-*.txt`; top view with `tf_dev_bot_flank_draw 1`, `.tools/runs/r10_st_*/top_routes.png`, not committed)

- `tf_test_bot_flank check` on cs_office: `routes=3 counts=2/2/1 ok`; cs_italy: `routes=2 counts=3/2 ok`; cs_assault: `routes=3 counts=2/2/1 ok`. `status` lists each bot's route.
- The cs_office top view shows three separate polylines (blue, orange, green) from the Special Force spawn to the hostage rooms.
- Waypoints win: all three maps log `TFNAV source=waypoints ... pwf=valid cache=not-read`; the routes are searched on that graph.
- P15cq.9 follow-up: `TFBOTH entrances group=1 count=2 sfRoutes=3 source=plan` (the Rebel guards' entrances of the group the plan goes for come from the real routes).

## Real build

`scriptsuild-game.bat x64` on the merged tree (`game/primext` = `tf-base-432`, fork master `513fa792`): `GAME x64 OK`; `smoke-map.bat cs_office 60`: `logcheck: engine log OK (0 warnings)`; a 5 v 5 bot round on cs_italy for
  200 s at `sys_timescale 3` in the real build (quiet log, `TF_EXPECT_KIND=game`): no Host_Error, Sys_Error or crash, `logcheck engine --quiet` OK.

## Gaps

- All-in-place pushes did not occur in the natural rounds: a group of 2 is rarely complete at the hold at the same moment and bots die first; the 20 s timeout and the group-down rule do the push.
- cs_italy mostly has one corridor into the hostage rooms: two waves, as before. 2 routes were found only for the group that has a second way in.
- The pure `AssignRoles` and `ShouldPush` of P15cm.7 (and their tests) are kept unused rather than removed (only `TestIsFlank` and `TestDecideSplit` were approved to change).
