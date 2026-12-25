# Zombie-mode human bot groups of up to 4 (task A)

Developer, 2026-12-25. The human approved without a plan stop ("I only care about the final result") and answered "Bot group size -> up to 4". Follows P15ci.5b (`tf-base-357`, hl #411) and P15ci.6.

## Finding

`kGroupMax` is already 4 and `AssignSpots` already takes up to 4 bots per spot. P15ci.5b did not cap groups at 1 to 2: it chose, for every spot, the bots whose own route fits their budget (about 1900 u in the 20 s countdown) and since P15ci.7 the human bots spawn at random over the whole map, so almost no camp waypoint (29 on `de_dust2_cz`) is within reach of three or four bots (39 groups of 1 and 21 of 2 in 9 rounds). Bigger groups need spots that bring the bots together: a meeting point near their start positions.

## Change (fork, branch `tf/zombie-bot-group-4` from `tf-base-375`)

- `game_shared/bot/tf_bot_zombie.{h,cpp}`: pure `MeetingCentre( p, n, seed, mates, centre, used )`: the centre of a bot and its 1 to 3 nearest mates; `kMeetSnapM` 10.
- `server/bot/tf_bot_zombie_run.cpp` `Build`: the candidate spots are the camp waypoints (as before) plus meeting points: for every bot and k = 1, 2, 3 nearest mates the best-scoring waypoint within 10 m of their centre (else the nearest waypoint). The assignment is unchanged (the spot the most bots can reach first, at most 4, cheapest routes first, two passes at 65 % and 100 % of the budget), so a camp waypoint still wins when it serves as many bots. Candidate arrays sized for the extra spots, search cap 700 to 1400. Places, crouching (odd slots crouch: 2 of 4) and the spacing (6 m between spots, places 1.5 m apart within 3 m) are the existing code, checked for a group of 4 in the evidence.
- `client/tf_bot_selftest.cpp`: new `TestMeetingCentre`. No existing test changes.
- `TACTICAL_FORCE.md`: the groups paragraph.

No weapon, no FGD, no database, no environment variable, no cvar, `tf_version.h` untouched.

## Evidence

`evidence/run_arrive.sh` is the P15ci.5b arrival harness (9 bots, the real 20 s countdown, `tf_mode zombie`, the metric is the `TFBOTZ countdown-end` line: members at their place at 0) with two fixes: the map is a parameter and each round waits for the build of the new countdown (the old wait could be satisfied by the end of a countdown the restart had cut). `summarize.sh` gives the group-size distribution and the arrival. Before and after, `de_dust2_cz` and `cs_italy_cz`. Then the self-tests (`tf_bot_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest`, `tf_nav_selftest` 0 failed) and a real-build smoke run.

## Deviation from the plan

The first version (meeting points only, `kNearShare` 0.65) gave modest groups (`evidence/raw/after1-*.txt`: dust2 26 / 14 / 4 / 0 groups of 1 / 2 / 3 / 4, 97 % arrival; italy 28 / 10 / 4 / 3, 97 %). The first pass now offers the spots within 0.85 of the budget (`kNearShare` 0.85), so bigger groups form before the cheap pairs: the final version below.

## Results (2026-12-25)

Test build, own dist `D:\big-projects\hl-botstuck`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `+tf_mode zombie`, 9 bots, the real 20 s countdown, 8 rounds per map (the first round of a run is the interrupted initial countdown with 0 bots and is not counted). Metric: the `TFBOTZ countdown-end` line (`members-at-spot` of the members with a spot; `no-spot` bots, off the waypoint graph, are not in it, as in P15ci.5b). Logs in `evidence/raw/`, summaries `evidence/*-summary.txt`.

| map | | groups of 1 / 2 / 3 / 4 | no spot | members at their place at 0 |
|---|---|---|---|---|
| de_dust2_cz | before | 30 / 10 / 4 / 1 | 5 | 63 of 66 (95 %) |
| de_dust2_cz | after | 16 / 10 / 6 / 3 | 6 | 61 of 66 (92 %) |
| cs_italy_cz | before | 40 / 13 / 2 / 0 | 0 | 72 of 72 (100 %) |
| cs_italy_cz | after | 15 / 10 / 7 / 4 | 0 | 68 of 72 (94 %) |

Average group size 1.5 -> 1.9 (dust2) and 1.3 -> 2.0 (italy); groups of 3 and 4 went from 5 to 9 (dust2) and 2 to 11 (italy). Arrival stays at the P15ci.5b level (93 %). A group of 4 needs four bots within about 1900 u of one spot; with random spawns over the whole map that happens in some rounds only (about every second round on italy), and a larger share of the budget would trade arrival for it. `tf_test_botzombie human groups` reports `over4=0` and spot separations of 7 to 33 m in every round.

Self-tests (`evidence/selftests.txt`): `tf_bot_selftest` 1517 passed, 0 failed (new `TestMeetingCentre`), `tf_zombie_selftest` 202, `tf_navmesh_selftest` 233 (keeps `TestNavSourcePriority`), `tf_nav_selftest` 211, all 0 failed; every other suite 0 failed. Real build: a Zombie match with 8 bots for 150 s on de_dust2_cz: no Host_Error / Sys_Error / crash in the quiet log; `smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)`.
