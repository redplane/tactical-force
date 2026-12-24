# Bot stuck at corners: crouch-jump (developer, 2026-12-24)

Bug report (human, verbatim): "in dust2 map, there are some corner that BOT stuck, seems that bot didn't know jumping while crouching to move out of those corners".
No approval gate (the human only wants the result). Fork branch `tf/bot-stuck-crouch-jump` from tf-base-354, hl branch `features/bot-stuck-crouch-jump`.

## Root cause (measured on de_dust2_cz, waypoints win: `source=waypoints`, 477 nodes)
1. **A waypoint jump link never ducks.** `de_dust2_cz.pwf` has 23 jump links (no double-jump flag, 35 crouch nodes). The graph floors of eight of them rise 48 to 54 u
   (76->451, 172->461, 278->356, 356->466, 431->429, 468->467, 470->468, and 368->360 over the mid-air waypoint 368). A standing jump reaches 45 u, a crouch-jump 62 u.
   Only the mesh generator sets `kLinkCrouchJump`; every `.pwf` jump link was `MoveStyle::Jump` (jump, no duck in the air), so the bot hopped at the ledge
   (14 to 125 takeoffs in 15 s in the baseline link tests; screenshot `evidence/before-legacy-75-76-451.jpg`, a bot hopping against the barrels).
2. **A bot that hops in place is never "stuck".** `PathFollower::Update` reset the progress clock on every airborne frame, so the 8 u / 1 s rule never fired for a bot
   jumping under a ledge (only the 8 s no-progress rule of P15cg.1 ended it).
3. **The stuck response was one jump and a strafe**, then the link was avoided for 30 s; it never tried a crouch-jump or a crouched walk.
Not the cause: no stuck detection at all (it exists), `tf_speed` / the P15az.11-12 crouch rules (the bot's duck in the air works: `FL_DUCKING` seen, 27 to 100 airborne duck frames per climb),
a bad waypoint (none is bad; the `.pwf` is not touched; the waypoint file keeps its jump links, the bot now climbs them the way the author meant).
Open items for the human (not fixed here): the double-hop chain 367 -> 368 -> 360 (an authored two-jump climb over 100 u) and 172 -> 461 are hard to land from some run-ups;
the zombie human bots all pick node 191 / 255 as a roam goal and crowd it (about 12 000 `task=roam goal=191 from=191 nodes=1` lines in a 4 minute match): that is the zombie task code, not this task.

## Changes (fork)
- `game_shared/nav/tf_nav_takeoff.{h,cpp}`: `LinkNeedsCrouchJump( rise )` (rise above `kStandJumpMax` 41 u).
- `game_shared/nav/tf_nav_graph.cpp` `StyleFor`: a jump link that needs it is `MoveStyle::CrouchJump` (bots, NPCs, every map, waypoints and mesh; no new ability, so a waypoint graph keeps its connectivity and `TestNavSourcePriority` is untouched).
- `game_shared/nav/tf_nav_follow.{h,cpp}`: `FollowParams::airborneStuck` (default false, bots set it): progress is measured across the floor, so hopping in place is stuck; ladder, swim and drop links exempt.
- `game_shared/bot/tf_bot_unstuck.{h,cpp}` (new, pure): the ladder of nudges (jump + strafe, crouch-jump + the other strafe, crouched walk) and its reset after 4 s.
- `server/bot/tf_bot.{h,cpp}`: `HandleStuck` runs the ladder (the duck is held in the air for the crouch-jump nudge, for the whole nudge in the crouched walk); the stuck log line now has the position and the nudge. Movement layer only: no zombie file touched.
- Test build only: `server/bot/tf_bot_reroute_test.cpp` (`tf_test_botreroute link <p#> <node>...`, `links`, `legacy 0|1`, `cam`), `CTfBot::DevLink`, `SetLegacyJumpStyle` / `SetLegacyUnstuck` (the A/B switch: legacy 1 = the behaviour before this task).
- `client/tf_nav_selftest.cpp`, `client/tf_bot_selftest.cpp`: new tests only. `TACTICAL_FORCE.md`: a section.
- hl: gitlink bump, this folder. No FGD, import script, env var, database, `tf_version.h` change.

## Tests
- `tf_bot_selftest` 1346 -> **1358 passed, 0 failed** on tf-base-354 (12 new checks; **1437 passed, 0 failed** after the rebase onto tf-base-357, which carries other tasks' tests) (`TestUnstuckLadder`: nudge order, strafe sides, give-up past step 3, reset after 4 s, crouch-jump buttons).
- `tf_nav_selftest` -> **201 passed, 0 failed** (`TestCrouchJumpStyle`: the 41 u rule, 32 / 44 / 49 u / drop links, connectivity unchanged; `TestAirborneStuck`: hop in place is stuck, a real jump is not, off by default, ladder / swim / drop exempt).
- `tf_navmesh_selftest` **233 passed, 0 failed** (unchanged). `TestNavSourcePriority` still passes (inside `tf_nav_selftest`).
- Existing tests touched: none.

## Evidence (test build, `TF_LOADOUT_DIR` scratch, own dist, no mouse; `evidence/`)
- `link-ab2.txt`, `link-ab3.txt`, `link-ab4.txt`: `tf_test_botreroute link <bot> <pre> <from> <to>`: the bot is placed on a node that walks into the start of the link (a real run-up) and follows exactly that chain; `legacy=1` is before, `legacy=0` after; PASS = feet on the target floor in 15 s with at most 4 takeoffs.
  Over ab2 + ab3 (4 trials per side per chain): 75-76-451 0/4 -> 4/4; 277-356-466 0/4 -> 4/4; 278-470-468 0/4 -> 3/4; 279-278-356 2/4 -> 3/4; controls 97-444-445 and 426-429-427 unchanged. 430-431-429, 366-367-368-360 and 173-172-461 stay hard (a run-up from the wrong direction, see above); ab4 (after the stuck fix) 75-76-451 2/2, 277-356-466 2/2, 173-172-461 1/2, 97-444-445 2/2, 430-431-429 1/2.
- `match-stuck-counts.txt`: de_dust2_cz, 10 bots, 240 s, same cvars, `legacy` switched on or off: links given up after the whole ladder (`TFBOT stuck ... re-planning`): tdm 5 -> 0, zombie 26 -> 7, classic 0 -> 0; `TFBOT no-progress`: zombie 7 -> 3 (444->445 x4, 175->172, 76->451 before; only the crowded node 190->191 after). Nudges themselves are counted per attempt and are not a failure count.
- `before-legacy-75-76-451.jpg` / `after-fix-75-76-451.jpg`: the bot hopping against the wall vs standing on the ledge.
- `jump-links-de_dust2_cz.txt`: every jump link with origins, traced floors and style (7 = crouch-jump).
- Real-build smoke run: see the PR.
