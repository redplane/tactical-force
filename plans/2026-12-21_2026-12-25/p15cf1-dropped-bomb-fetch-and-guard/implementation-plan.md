# P15cf.1: Rebels fetch a dropped C4, Special Force guard it: implementation plan

Developer, 2026-12-23. Design `architecture-design.md` (ready), plan pre-approved by the human through the main session (straight into implementation).
Fork branch `tf/p15cf1-dropped-bomb-fetch-and-guard` from `tf-base-327`; hl branch `features/p15cf1-dropped-bomb-fetch-and-guard`. No mainui change, no weapon, FGD,
catalogue, cvar, environment variable, database or `description.txt` change.

## The repro first (D1.9), and the real cause

Evidence `evidence/before-repro-base-327.log` (base build with a temporary `TFBOMBDROP-TEMP` line, de_dust2_cz, 10 players, the human carrier killed at his spawn while
the Rebel bots are on their way to the plan site):

- A fetcher **was** chosen in every run (paths found; the busy-search branch of the design never fired: the first 8 searches of a frame succeed), so "nobody fetches" was
  not the failure. What the report describes is this: **only one bot** (the fetcher) goes for the bomb; every other Rebel bot keeps `role=escort` toward the plan site
  (log: `slot=3 origin=(1098 2490 132)` at B with the C4 lying at the spawn). That is the report's "they kept running to the bomb site without a bomb".
- The fetch itself was unreliable. In the base build the fetcher of one run stood at a path distance of 1313 u for 25 s (the old fetch code, not yet changed), and in the first
  iteration runs of this task (same `PickupStep` / `WalkTo`) a C4 lying where the straight hull probe from its origin reaches no graph node (on a crate or a ledge edge) made
  `WalkTo` -> `NearestReachableNode( bomb )` fail: the fetch task "gave up" every second and the bot roamed to random goals in between (`task=pickup`, `task=normal goal=-1`,
  a new `TFLEARN plan` each time). That path is fixed with `NodeNearPoint`.
- The design's D1.3 fallback (straight-line nearest when no path) and the give-up are kept; they never fired in the repro. The two causes above are fixed instead (the
  `toBomb` escort and `tf_bot_nav::NodeNearPoint`). Deviation noted: the design's "a Busy search keeps the last fetcher" is realised as "a refused search counts by
  the straight line x 1.4" (the keeper keeps the post through the 25 % hysteresis; no special case in the pick).

## Changes (fork `redplane/PrimeXT`, `game/primext/`)

New
- `server/tf_bomb_drop.{h,cpp}` (D1.1, D1.2, D1.6, D1.10): `Reset`, `Think`, `Current`, `SpecialForceKnows`, `GiveUp`; the drop event, the Rebel centre text, the Special Force latch;
  logs `TFBOMBDROP drop|text|seen|end`.
- `game_shared/bot/tf_bot_dropped_bomb.{h,cpp}` (pure, both DLLs): `DropGuardCount`, `ShouldGiveUpFetch`, `FetchGiveUpName`, `PickNearest`, `GuardSpotScore`, the constants
  (plus `kFetchMovedU` 128, see below).
- `server/bot/tf_bot_bombdrop_test.cpp` (test build): `tf_test_bombdrop` (learn, sfknow, guards, giveup, reset, movebox, see, killguard, dropc4, guardcam, bombcam, botcam, status, sched).

Changed
- `server/CMakeLists.txt` (`tf_bomb_drop.cpp`); `server/gamerules/tf_mode.cpp` (`Think` calls `tf_bomb_drop::Think`; constructor and `OnRoundReset` call `Reset`).
- `server/tf_bomb_vis.{h,cpp}`: `SeenBy( Kind )` (which Special Force player saw the bomb; for the log).
- `server/bot/tf_bot_team.{h,cpp}`: fetcher pick (`PickNearest`, refused search = straight x 1.4, straight-line fallback, `BombNode`), give-up (`unreachable`, `no-progress`,
  `too-long`), guards (`IsDropGuard`, `DropGivenUp`), the S1 rotation ignores a dropped C4 the Special Force has not seen, `TFBOMBDROP fetch|guard` lines.
  Progress rule (deviation, explained below): distance shrank by 64 u **or** the fetcher walked 128 u, and the clock does not run while the fetcher sees an enemy.
- `server/bot/tf_bot_perception.cpp` (D1.6): a Special Force bot gets `NoteBomb( Dropped, null, false )` until the team has seen it.
- `server/bot/tf_bot_mission_run.cpp`, `server/bot/tf_bot.h`: `TeamState::iAmDropGuard` / `dropGivenUp`, the `toBomb` escort walk (`WalkTo( ..., loose )`), `PickGuardSpot`
  (D1.8: nodes 256-1180 u from the C4, eye-height line of sight, `GuardSpotScore`, cover by the camp flag or the 8-trace nav-mesh rule, batches of 12 up to 36 nodes, fallback
  the node nearest the bomb), `DropGuardStep`, the follower is cleared when the order changes (a follower still on the old path ran on to the site), `guard-end`.
- `server/bot/tf_bot_nav.{h,cpp}`: `NodeNearPoint` (reachable node, else the nearest node within 300 u); `server/bot/tf_bot_brain.cpp`: `WalkTo( ..., loose )`, the fetcher walks the last 320 u straight.
- `game_shared/bot/tf_bot_types.h` (`Role::DropGuard`), `tf_bot_vip.cpp` (`RoleName` "drop-guard"), `tf_bot_mission.{h,cpp}` (`TeamState` fields, `Order::toBomb`, Decide rows;
  a shield carrier never guards).
- `server/bot/tf_bot_manager.cpp`: registers the test, the `fetcher` / `dropguard` tokens of the dev camera commands.
- `client/tf_bot_selftest.cpp`: the new pure tests. `TACTICAL_FORCE.md`: the dropped-bomb section.

hl: the `game/primext` gitlink bump, this plan, `evidence/`.

## Deviations from the design (behaviour the human decided is unchanged)

1. Fetch progress (D1.5 b): a route's learned-danger cost can rise while the bot walks, so "the path distance did not shrink by 64 u" alone gave false give-ups in the evidence
   runs. Progress is now: the path distance shrank by 64 u, or the fetcher walked 128 u from where the clock started; and the clock does not run while the fetcher sees an enemy
   (he is fighting). The pure `ShouldGiveUpFetch( noPath, bestDistSince, sinceDrop )` and its 10 s / 45 s numbers are as designed.
2. Unreachable (D1.5 a): "no reachable node" uses `tf_bot_nav::NodeNearPoint` (reachable node, else any node within 300 u), because the straight probe misses a C4 on a crate or ledge edge.
3. Guard spot (D1.8): the line of sight goes to the top of the C4 (origin + 8 u), the same height class as the Special Force sight test (+4), not 64 u above its origin. Up to 3 batches
   of 12 nodes are traced for one pick (not 12 per update) so a second guard looks beyond the first one's spot.

## Test cases

Client `tf_bot_selftest` (1083 passed, 0 failed; the new ones are in `TestDropGuardCount`, `TestFetchGiveUp`, `TestPickNearest`, `TestGuardSpotScore`, `TestMissionDropEscort`):
- DropGuardCount: (1,1) 1; (3,3) 1; (4,4) 2; (8,1) 1; (5,0) 0; (0,2) 0; (-1,2) 0; (4,-3) 0; (3,2) 1; (4,2) 2; (2,5) 1; (32,31) 2.
- FetchGiveUp: unreachable at any time; 9.9 s none; 10.0 / 30 s no-progress; 44.9 s none; 45 / 300 s too-long; both late -> no-progress; NaN inputs none; the names.
- PickNearest: shortest path; keeper kept inside / replaced beyond the 25 % hysteresis (path and straight); out-of-range keeper ignored; no path anywhere -> straight, `usedStraight`;
  NaN ignored; one bot with a path beats the straight lines; all NaN, n 0, null arrays -> -1.
- GuardSpotScore: no line of sight not a candidate; cover 150 vs 50 at 600 u; 600 u beats 300 u (25) and 1100 u; clamped at 0 beyond 1200 u; claimed -850; NaN distance.
- MissionDropEscort: Rebel non-fetcher -> Escort `toBomb`, site -1 (also under 40 s); fetcher -> Fetch; `dropGivenUp` -> normal escort to the plan site (fetcher and others), under 40 s None;
  carrier unchanged; planted -> Guard; Special Force: guard with position -> DropGuard / Camp / desire 82; without position -> Defend / Hunt; carried -> Defend; not a guard -> Defend;
  planted -> Cover; shield carrier -> Hunt; the role name; the old `ShouldFetch` unchanged.
- `tf_navmesh_selftest` 233 passed (it holds `TestNavSourcePriority`), `tf_nav_selftest` 153 passed: unchanged and passing.

Server `tf_test_bombdrop` (test build, de_dust2_cz, bots; `evidence/after-r2-tf_test_bombdrop-stages.log`): learn, sfknow none and all (a Special Force bot teleported in sight), guards auto (2 at
4 or more Special Force players, 1 at 3, never more than the bots), killguard + guards (replaced within 1 s), movebox offgraph + giveup (`unreachable`), a round restart + reset.

## Existing tests touched

None.

## Evidence (`evidence/`)

`before-repro-base-327.log` (the report), `after-r1-human-carrier-killed-rebels-fetch.log` (the same repro after: the escorts turn back, the fetcher picks up, the carrier plants as before),
`after-r2-*` (HUD text, `seen`, guards, kill + replace, unreachable give-up, reset), `after-r3-*` (a second client as a human Special Force player: entity withheld, no text, no marker until he
sees the C4), screenshots 1-6, `selftests.txt`, `smoke-real-build.txt`.

Known, pre-existing and not part of this task: on de_dust2_cz, when the Rebel plan is site A, the Rebel bots stand stuck at their spawn exit for the whole round (observed in the base build too,
`TFSTEP speed~1` against the same wall); the evidence runs use the plan-B rounds where the walk is shown.

## Database impact / environment variables

None.

## Branch / PR plan

Fork PR `tf/p15cf1-dropped-bomb-fetch-and-guard` -> `master`, merge, tag `tf-base-328`; hl PR `features/p15cf1-dropped-bomb-fetch-and-guard` -> `main` (gitlink bump + plan + evidence), merge commits.
