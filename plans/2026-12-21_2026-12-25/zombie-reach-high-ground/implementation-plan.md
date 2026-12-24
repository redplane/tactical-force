# Zombies reach high ground: implementation plan (P15cj)

Developer, 2026-12-24. Report from the human: in `cs_italy_cz` he climbed to a high position and the zombies could not reach him ("check why zombie cannot find the way to the high position").
No approval gate (the human only wants the result). Fork branch `tf/zombie-reach-high-ground` from `tf-base-359`, hl branch `features/zombie-reach-high-ground`. Worktree `D:\big-projects\hl-botstuck` (own `dist`; the user's `dist\x64` was only read: `cs_italy_cz.bsp/.pwf` and the wads were copied from it).

## Root causes (found with the new `tf_test_zreach` harness, `evidence/`)

1. **The melee chase ran straight at a human it saw** (`MeleeFightStep`: inside 300 u with a clear line it called `WalkTo( point, direct )`), whatever his height. A human on a crate, a ledge or a balcony was walked to the foot of the platform and the zombie stood there (`TFBOT melee ... action=approach` for 40 s, 0.0 to 1.5 m across, 1.6 to 4 m below). Same for the human on a linked waypoint node high up (the jump chain to node 473 exists in the file): the zombies went straight to the spot under it instead of following the path.
2. **A human whose nearest node is an island of the graph made every zombie wait** (`TFBOTZ blocked ... no human is reachable`): on the west balcony the file has node 401 `(-728,632,160)` with no link at all (part of its own), so a human there was "in a part no zombie reaches" and all zombies stood where they were (the P15ci.6 documented edge case).
3. **The goal node of a walk was the node nearest to the human in 3D**: for a human above all linked nodes (a stack of crates, the west steps) that is a ground node under him; the path ended there.
4. Not causes: the 1.3x straight-line target pick (it only ranks targets), the crouch-jump of the `.pwf` links (zombies climb the 37-node jump chain to node 473 when sent along the path; `tf_nav::LinkNeedsCrouchJump` is fine), the graph itself (479 of 481 nodes are one strongly connected part).

## Changes (fork, `game/primext/`)

- New `game_shared/bot/tf_bot_climb.{h,cpp}` (pure, both DLLs): `ClimbFor( flat, rise )` (None / Jump up to 41 u / CrouchJump up to 66 u / TooHigh, within 6 m across), `ChaseDirectOk( rise )` (feet at most 24 u above, 100 u below), `PickApproachNode` (the goal node), `PickLedge` (the next ledge), and the test-build switch `SetLegacy` / `Legacy` (the chase as before, for the before/after).
- `server/bot/tf_bot_brain.cpp`: `CTfBot::ApproachNode` (used by `WalkTo` instead of the nearest node; zombies only), `ClimbStep` (walk at the ledge, jump or crouch-jump at the ledge with `tf_nav_world::TakeoffReady`, give up after 4 s without a gain of 8 u), `FindLedge` (probe floors 20 to 62 u above within 2.4 m, the standing hull clear, nearest to the human), `HopUnderStep` (right under a human out of reach with no way on: hop, never idle), and `MeleeFightStep` uses them (the straight chase only when `ChaseDirectOk`).
- `server/bot/tf_bot_zombie_team.cpp` / `tf_bot_zombie_server.h`: `HumanApproachable` (a human is a target when the part of any node within 22.9 m of him is reachable from the zombie's part); `tf_bot_zombie_ai_run.cpp` uses it for `reach` (the `blocked` wait now needs no node of any reachable part near him).
- `server/bot/tf_bot.h`: the members; `server/bot/tf_bot_manager.cpp`: registers the test command and its frame (test build).
- Tests (test build): `client/tf_bot_selftest.cpp` `TestClimbRule` (new function only); `server/bot/tf_bot_zreach_test.cpp` `tf_test_zreach dump|run|legacy|stop`.
- `TACTICAL_FORCE.md`: "Zombies reach high ground (P15cj)".

Not changed: the waypoint files (never edited), the P15cb rule (waypoints always win: nothing is added to the graph at run time; `TestNavSourcePriority` passes), the other bots (every new branch is `m_za.on`), `tf_version.h`. No weapon (no FGD, catalogue, ballistics, back or ground row), no database, no environment variable, no new real-game cvar, no engine change.

## Test cases

- `tf_bot_selftest` `TestClimbRule`: `ClimbFor` (step, lower ground, 20 / 41 / 41.1 / 62 / 66 / 66.1 u, across 240 / 240.1, NaN, negative), the kind names, `ChaseDirectOk` (level, 24 u, 24.1 u, a 64 u crate, a 160 u balcony, 100 / 100.1 u below, NaN), `PickApproachNode` (the nearest node far below the human, a human at ground level, the nearest within reach, an island node by the human, no walkable node / no list / no count / NaN, a NaN distance, a node above), `PickLedge` (the best clear ledge, the 8 u gain, 62 / 62.1 u, 20 / 19.9 u, NaN entries, NaN own distance, no list, a tie).
- `tf_test_zreach run` (test build, `cs_italy_cz` and the control `de_dust2_cz`): one human (the host) on each spot, godded and frozen, four zombie bots placed on graph nodes below it 15 to 32 m away; reached = a zombie within 56 u across and 64 u up in 40 s. `legacy 1` is the behaviour before this change.

## Existing tests touched

None.

## Database / environment

No schema, no new environment variable, no new real-game cvar.

## Results

See the end of this file (filled after the runs).

## Results (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, own dist in `D:\big-projects\hl-botstuck`, `tf_mode zombie`, Surprise phase forced)

Harness: `evidence/scene2.sh` (`tf_test_zreach run`): the host (human, godded, frozen) on each spot, 4 zombie bots on graph nodes below it 15 to 32 m away, a spot counts as reached when a zombie's eye is within the knife reach (50 u) of the human's box in 35 s; `legacy 1` = the chase before this change in the same build. Logs: `evidence/ab-italy.txt`, `ab-dust2.txt`, `zr-ab3-lines.txt`, `zr-ab4-lines.txt`, `w2-from-the-stairs.txt`; screenshots `evidence/shots/` (before = legacy leg, after = new leg, the host looking at the nearest zombie).

### cs_italy_cz (`.pwf` valid, `TFNAV source=waypoints`: 481 nodes, 479 in one strongly connected part)

| # | spot (floor x y z) | what it is | before | after |
|---|---|---|---|---|
| 0 | -648 712 160 | west balcony, nearest node 401 (island, no link) | no | no (zombies crowd under it, `hop`) |
| 1 | -1128 820 193 | west balcony, 9 m above the street | no | no |
| 2 | -816 832 192 | west balcony, nearest node 401 (island) | no | no |
| 3 | -1128 712 160 | west balcony, no node within reach | no | no |
| 4 | -768 868 105 | west stair tier, 105 u above the street | yes | yes |
| 5 | -888 856 69 | west stair tier | yes | yes |
| 6 | -936 856 40 | west stair foot (32 u ledge) | yes | yes |
| 7 | -504 640 57 | crate / ledge 49 u above its node | no | yes (21 s, crouch-jump) |
| 8 | 436 -368 -88 | crate, 64 u above the nearest node | no | yes (8 s) |
| 9 | 964 -104 -91 | crate 61 u | yes | yes |
| 10 | 684 -416 -103 | crate 49 u | no | yes (5 s) |
| 11 | 496 2464 161 | linked high node 473 (a 37-node jump chain) | no | yes (20 s) |
| 12 | 725 2107 152 | linked high node 337 | no | yes (28 s) |
| 13 | 1001 2421 128 | linked node 102 | yes | yes |

Total reached: **5 of 14 before, 10 of 14 after** (the same numbers in 3 runs: `zr-ab1`, `zr-ab2`, `zr-ab3`; the first two were disturbed by the 9 min round clock and are not kept). The 4 spots that still fail are the west balcony: see below.

### de_dust2_cz (control; `.pwf` valid): 8 spots (the highest linked nodes and camp nodes, `evidence/spots_dust2.txt`)

**6 of 8 before, 8 of 8 after** (spots 1 `(1220 2533 160)` and 2 `(-1300 2655 150)` were stood under before; the other six unchanged and no slower). No regression, no `Host_Error`.

### Self-tests

`tf_bot_selftest` 1471 passed, 0 failed (1449 on `tf-base-359` + 22 new `TestClimbRule` checks); `tf_zombie_selftest` 177 (202 on the merged master), `tf_navmesh_selftest` 233 (holds `TestNavSourcePriority`), all 0 failed, also on the merged `tf-base-362` (`zr-post`).

### Real build

`scripts\build-game.bat x64` (kind `game`): a Zombie match with 8 bots for 110 s on cs_italy_cz, quiet `engine.log` holds no `Host_Error` / `Sys_Error` / crash (`evidence/real.sh`; the dev install of this worktree lacks the AWP sound files, an unrelated `Could not load sound` line); `scripts\smoke-map.bat cs_italy_cz 40`: `logcheck: engine log OK (0 warnings)`.

## What the human must know (decisions)

1. **The west balcony of cs_italy_cz (z 160 to 193, x -1128 to -648, y 640 to 832) is not reachable by a zombie, and no route to it is known for a player either.** The generated navigation mesh (jumps and crouch-jumps included) puts its 15 floors in a part of their own (mesh nodes 257-261, 277-280, 682-687, 695-701, 1053 at z 160 to 193) with no link up from the street or the z 40 / 69 / 105 stair tiers (the step from the z 105 tier to z 160 is 55 u, within a crouch-jump, but the mesh finds no up link and the zombies did not find one either). The zombies that start on the stair foot climb to the z 105 tier and then stand under the balcony (`hop`, `evidence/w2-from-the-stairs.txt`). If a human really climbed up there, he used a move neither the file nor the mesh models.
2. **Missing waypoint nodes / links (the files are not edited):** the `.pwf` has one node on that balcony, **node 401 at origin (-728, 632, 196) (floor 160), flags 0, with no link in or out** (an isolated node), and no node on the stair tiers: nothing at z 40 / 69 / 105 around (-936..-744, 856..880) and nothing between them and the balcony. The nearest linked nodes are 265 `(-667, 598, 44)`, 264 `(-795, 578, 44)`, 266 `(-687, 726, 44)`, 263 `(-816, 704, 44)` (origins, 152 u below, 69 to 114 u across). To make the balcony reachable by the waypoint graph the author needs: nodes on the stair tiers (floors about (-936, 856, 40), (-888, 856, 69), (-768, 868, 105)), links from them to the street nodes, and a jump / crouch-jump link from the z 105 tier to node 401 or a node at the balcony's floor (the human knows the real route), then links from node 401. Node 283 `(-486, 182, 59)` (flags 0x8c) also has no outgoing link (one incoming from 282).
3. **No decision about the P15cb rule is needed:** nothing is added to the graph at run time; the mesh is not used for the zombies' legs. If the human wants the zombies to reach the balcony without editing the file, the only sound fix is to supplement the waypoint graph at run time (the mesh's links for a leg the file lacks), which changes "waypoints always win"; that is for the human to decide.
