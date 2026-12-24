# P15ci.5b: the two gaps of the human bots in a Zombie match

Follow-up to P15ci.5 (`tf-base-354`, hl #408). Branches: fork `tf/p15ci5b-human-bot-gaps` from `tf-base-356`, hl `features/p15ci5b-human-bot-gaps`.
Bots are multiplayer only; the bot movement layer (follower, stuck / crouch-jump, `WalkTo`, `StepWalk`) is another developer's and is not touched.

## Gap 1: no grenade throw at a zombie ever landed (D5.7a)

Finding (from the P15ci.5 logs and the code, `server/bot/tf_bot_grenade_run.cpp` `GrenadeStep`): the throw opportunities of P15ba were an enemy out of view (duel, hunt,
route, entry) or two or more enemies bunched in view (group). A zombie in a Zombie match is neither: it is a single enemy in plain view (a gun target, so `GrenadeOverGun`
refuses), or the hunter's target 25 to 100 m away (the landing search only offers nodes within 250 u of the target and 540 u of the thrower: `no-aim` / `no-landing` for every
roll the bots won). The frag needs the aim point 347 to ~470 u from the thrower, a narrow ring a zombie crosses in a second.

Fix: a new opportunity `Opportunity::Zombie` (pure, `tf_bot_grenade.{h,cpp}`): a human bot of a Zombie match takes the nearest living zombie between `kZombieThrowMinU` (360) and
`kZombieThrowMaxU` (900); within the throw's reach (440) the aim point is the zombie, farther it is the spot `kZombieLandU` (420) out on the line to him (the way he comes), so the
landing ring is met before the zombie crosses it. A grenade beats the gun for it; frag first, then flashbang; no push after it; the throw task is not aborted by the gun target and
ends at the release (the bot shoots and backs away at once). The guard against a human in the blast radius (D5.7a) and every other safety check stay. A new log line
`TFGREN zombie-hit` (frag blast: each living zombie in the radius, its health before and after) shows the damage.

## Gap 2: whole-group arrival at the camp spot

Baseline (the real 20 s countdown, 9 bots, de_dust2_cz, 6 rounds, twice): members at their place at 0 = 4, 6, 2, 5, 4, 5 of 9 and 5, 1, 4, 5, 2, 2 of 9: 45 of 108, 42 %. The P15ci.5 runs reached 67 % only because they used a 25 s countdown. Causes and fix: see Results.

## Files (fork)

`game_shared/bot/tf_bot_grenade.{h,cpp}`, `server/bot/tf_bot_grenade_run.cpp`, `server/bot/tf_bot.h`, `server/tf_player_grenade.cpp`, `server/bot/tf_bot_zombie_run.cpp`,
`game_shared/bot/tf_bot_zombie.{h,cpp}` (gap 2), `client/tf_bot_selftest.cpp` (new tests only), `TACTICAL_FORCE.md`. hl: the gitlink, this folder.

## Tests

`tf_bot_selftest`: `TestZombieThrow` (aim distance window, GrenadeOverGun, DecideGrenade, name) and the gap 2 tests. Existing tests: none changed.
Server `tf_test_botzombie human` stays; evidence runs in `evidence/`. Real-build smoke run. No database, no environment variables, no FGD or weapon change.

## Results (2026-12-24)

Test build, `TF_EXPECT_KIND=test`, own dist in `D:ig-projects\hl-p15cg6`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `de_dust2_cz` (`TFNAV source=waypoints`, `.pwf` valid), `+tf_mode zombie`. Scripts, filtered logs and screenshots are in `evidence/`.

### Gap 1: the root cause and the fix

- **Cause:** not the landing search. Every throw opportunity of P15ba is an enemy out of view (duel, hunt, route, entry) or two or more bunched in view (group). A zombie is neither: a single zombie in plain view is a gun target (`GrenadeOverGun` refuses), and a zombie out of view is a hunt or duel target 25 to 100 m away (the logs: `dist=1100..3900`), where the landing search only offers nodes within 250 u of him and 540 u of the thrower (`no-aim`, `no-landing`). The frag needs an aim point 347 to ~470 u from the thrower. The 4 s fuse also means a zombie that runs at the bot is on the bot when it bursts.
- **Fix:** `Opportunity::Zombie` (`kZombieThrowMinU` 360, `kZombieReachU` 440, `kZombieLandU` 420, `kZombieThrowMaxU` 900): the nearest living zombie in that window, seen or not; the aim point is the zombie (led 3 s along his velocity when he is at most 80 u/s) or the spot 420 u out on the line to him. A stationary or slow zombie gets a frag (else a flashbang), a runner a flashbang only. The gun-target refusal, the abort for a gun target and the push after the throw do not apply to it; the human-in-radius guard and the other safety checks do.
- **Evidence** (`evidence/throws-zombie.txt`, `run_throw.sh`; a zombie stood 11 m in front of a human bot with `tf_dev_bot_throwwill 1`, the roll won, everything else the real rules; then 60 s natural play): 9 completed throws at zombies (7 frags, 2 flashbangs), `TFBOT throw ... result=thrown why=zombie target=<z>`. Four frags hit the zombie: `TFGREN zombie-hit zombie=2 owner=7 dist=47 hp=7973->7844 damage=129`, `owner=8 dist=75 7930->7815 damage=115`, `owner=9 dist=78 7936->7825 damage=111`, `owner=9 dist=114 8000->7901 damage=99`; a fifth line shows a second zombie 286 u away taking 0 (outside the falloff). Flashbangs burst with hits on the zombie (`TFFLASH hit ent=2 ... dmg=4`). Natural play: P15ci.5 had 0 throws at zombies; the first version of this rule threw 7 frags and a flashbang in one 6-round run but none hit (the zombies were runners and were gone from the radius at the 4 s burst), which is why a runner now gets the flashbang and only a slow or stationary zombie a frag. The guard still blocks (`TFBOT throw ... aborted why=human-in-radius`). Screenshots `shots/zombie-throw-scene-*.jpg` show the scene (bot and zombie 11 m apart); the throw itself is in the logs.

### Gap 2: the root cause and the fix

- **Cause (the `TFBOTZ late` log at the countdown's end):** 40 to 50 % arrival was not slow bots or a starved search (the late ones were still running at full speed, `speed=131..147`, `follower=1`, `planfails=0`) but the design: the groups were made first by straight-line nearness and the spot was judged on ONE member's route (the farthest from the centre, else the nearest), so a spot chosen for a member 3 s away was 40 to 70 m (up to 2750 u) from the others. The spawns are random over the whole map since P15ci.7, so a group of four starts scattered. Also: a member's place beside the spot could be unreachable (`unreachable ... tries=20`), several members stood a metre from their place held up by their mates (`speed=0`, `task=hold`), and a bot off the waypoint graph at its spawn has no route at all.
- **Fix** (`tf_bot_zombie_run.cpp` `Build`, pure `AssignSpots` / `SpotBudgetU` / `ArrivedAtPlace`): the spot is chosen first; each bot gets a budget (run speed x 0.8 x (countdown - 2 s) = about 1900 u) and its own route cost to every camp waypoint within it; the spot with the most reachable bots wins (cheapest routes first, at most 4, spots 6 m apart; a first pass at 65 % of the budget, then the full budget, which also fills groups that have room); a bot no camp waypoint reaches gets the best-scoring waypoint near it (tier 2, `waypoint-near`); a member's place is checked for a route; a spot a live plan could not reach is not offered again on the map; a member held up by its mates within 2.5 m for 1 s is at its place.
- **Figures** (real 20 s countdown, 9 bots, `evidence/arrive-before.txt`, `arrive-after.txt`): before 45 of 108 members at their place at 0 (42 %), no round at 80 %. After (9 rounds, final run): **71 of 76 members with a spot at their place (93 %)**; per round 89, 100, 86, 100, 100, 100, 100, 78, 88 %. Counting every living human, the bots with no spot included: 71 of 81 (88 %); per round 89, 100, 67, 100, 100, 89, 89, 78, 78 %. Within 0.8 m of the place (the strict reading): 62 of 76 (82 %). An earlier 8-round run: 64 of 67 (96 %).
- **Honest limits:** (1) 5 of 81 bots (6 %) had no spot: a bot off the waypoint graph at its spawn (`start-node=-1`, the same two spawn points every time) or in a pocket of the graph no waypoint route leaves (`start-node=194`); they hold where they are and are not counted in the 93 %; they are in the 88 %. (2) The groups are smaller than the design's four: 39 groups of 1 and 21 of 2 in the 9 rounds, because the P15ci.7 spawns scatter the bots over the whole map and a group of four cannot meet at one spot in 20 s; the first build (kNearShare 1.0, groups of 3 to 4) reached 71 to 88 % in 6 rounds. This is the trade-off between group size and arrival; the human may prefer either. (3) The movement layer (stuck bots, `follower=1 speed=0`) was not touched; a bot that is stuck in a corner still arrives late (it is the late one of a 100 % round).

### Tests

`tf_bot_selftest` 1425 passed, 0 failed (1396 + 29: `TestZombieThrow`, `TestSpotAssignment`); the other 35 suites unchanged, all 0 failed (`evidence/selftests.txt`; `tf_navmesh_selftest` 233 keeps `TestNavSourcePriority`); `tf_test_botzombie human groups|arrived` ok in every round. Real build (`BUILD_KIND game`): a Zombie match with 8 bots for 150 s on `de_dust2_cz` and the single-player smoke run: `logcheck: engine log OK (0 warnings)`, no Host_Error / Sys_Error / crash, no TF line in the quiet log (`evidence/smoke-real-*`).
