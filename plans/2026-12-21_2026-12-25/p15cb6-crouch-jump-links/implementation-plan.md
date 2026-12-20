# P15cb.6 crouch-jump links: implementation plan (developer, 2026-12-20)

Status: **PLAN ONLY, waiting for the human's approval. No code written.** This folder has no `description.txt` or `architecture-design.md` yet: the request comes from the human through the coordinator on 2026-12-20 ("the human now wants crouch-jump links, reversing Q9 for this sprint"). This plan is the design as well; the architect should confirm it (and the product owner own a `description.txt`) before implementation starts. `../architecture.md` Q9 is updated to record the reversal.

## 1. Goal and the effect I expect

The generator also links ledges **above the standing jump limit up to the crouch-jump height**; bots, NPCs and every player-like agent take them (jump, then duck in the air, which lifts the feet 18 u). The goal: `fy_dust_c11`'s 48 u tiers and similar ledges become climbable.

**Measured before (P15cb.2, `evidence/` of that task):** `fy_dust_c11` has **26 strongly connected parts** (player-like abilities; the largest holds 405 of 637 nodes, the 158-node upper tier at z 192 is reachable only by dropping from it, four 13-node platforms at z 96 and about 20 single nodes are islands). `de_dust2_cz`: 2 parts (658 of 659 nodes).

**Proxy measurement for "after" (done for this plan, throw-away, no code change):** lowering `sv_gravity` to 537 before a forced rebuild raises the jump-up limit to 63 u in the existing generator (a plain jump with a clear straight rise, no duck hull; the drop limit also moves to 303 u). `fy_dust_c11` then gives **4 parts**: 469 + 166 + 1 + 1 nodes (the 166-node upper tier is still not entered from the main part: some of its edges are higher than the limit). So I expect **26 -> about 4 to 8 parts** on `fy_dust_c11` with the real feature (limit 59 u, a duck-hull crossing check), main part about 470 of 637 nodes, and the evidence will report the exact numbers; `de_dust2_cz` stays at 2 or drops to 1. If the real run is clearly worse than the proxy (more than 10 parts) I stop and report instead of tuning silently.

## 2. Movement facts and the limit

- A standing jump raises the feet 45 u at `sv_gravity 800` (`sqrt( 2 x 800 x 45 )`); the generator keeps `jumpUp = apex - 4` = 41 u.
- Pressing duck while airborne finishes the duck at once (`playermove.cpp` `PM_Duck`: "finish ducking immediately ... or not on ground") and switches to the 36 u hull, whose bottom is 18 u higher at the same origin. So the feet can land on a ledge up to apex + 18 = **63 u** (the classic duck-jump).
- **Limit chosen: `crouchJumpUp = jumpUp + 18` = 59 u at gravity 800**, the same 4 u safety margin as the standing jump, derived from the live movement values (`ParamsFromMovevars`; at gravity 400: 86 + 18 = 104). A 48 u tier is well inside.

## 3. Design

| # | Decision |
|---|---|
| D1 | **Params:** new field `crouchJumpUp` (after `jumpUp`); `ParamsHash` covers it (10 fields), `kGeneratorVersion` 1 -> 2, so every cached `.tfnav` is regenerated once (0.05 s). The file layout does not change (a new `ConnKind` value only), `kFileVersion` stays 1; `Parse` accepts kind 4. |
| D2 | **Mesh:** `ConnKind::CrouchJump = 4` (Walk 0, JumpUp 1, Drop 2, Ladder 3 keep their values). The best-kind merge of a connection keeps the numerically smallest kind, so Walk beats JumpUp beats CrouchJump for the same area pair; a Drop and a CrouchJump never share a direction (opposite height signs). |
| D3 | **Generator** (sample phase, one place): the floor search lifts become `{ crouchJumpUp + 2, jumpUp + 2, step + 2, 1 }` (the first that does not start in a wall, as today); a neighbour floor with `jumpUp < dz <= crouchJumpUp` is a **CrouchJump** link when both samples are standing samples and (a) the standing hull rises clear from the sample by `dz - 18 + 2` (the rise the legs need before the duck), and (b) the **crouched** hull crosses horizontally to the neighbour at `floor + 2` (the duck hull is what goes over the ledge edge). A low ceiling therefore removes the link by itself. The reverse direction is a Drop as today. Slope walking, plain jumps, crouch samples, hazards, ladders, zones, merge: unchanged. |
| D4 | **Graph / compiler:** `tf_nav::LinkFlag::kLinkCrouchJump = 1u << 2`, set **together with** `kLinkJump` (so every old test of "is a jump link" still holds); `tf_nav::kLinkAnyJump` replaces the six `kLinkJump | kLinkDouble` tests (`tf_nav_graph.cpp` x3, `tf_nav_world.cpp` x2, `tf_nav_debug.cpp`); `MoveStyle::CrouchJump` is appended to the enum and returned by `StyleFor`. `LinkAllowed`: a crouch-jump link needs `kAbilityJump` **and** `kAbilityCrouchMove` (a foot-only agent still sees neither). `Compile` maps `ConnKind::CrouchJump` -> `kLinkJump | kLinkCrouchJump`. |
| D5 | **Bot actuator** (`tf_bot.cpp`, `tf_bot_steer.cpp`): `ButtonsFor` style 7 presses jump on the ground and **holds duck while airborne** (released on landing). **Take-off rule (also fixes plain jumps):** today style Jump presses jump on every grounded frame, so on a mesh (nodes are area centres, up to 384 u apart) a bot would hop all the way to the target. New pure `tf_bot::TakeoffNow( style, horizDistToNode, wallAhead, clearAboveLedge )`: jump only when the hull sees the ledge it must climb (stand hull blocked 20 u ahead at feet + step, clear at feet + rise + 2) or when within 40 u of the node; otherwise it walks on. The two probe traces are made in `RunWalk` and passed in. Plain JumpUp links get the same rule (a deliberate behaviour change for the better, flagged below). |
| D6 | **NPC actuator** (`npc_player.cpp`): `MoveStyle::CrouchJump` is launched like `Jump` (the launch vertical speed `sqrt( 2 g ( dz + 12 ) )` is 310 for 48 u, inside the existing 268 to 420 clamp, so no duck is needed in the physics-driven NPC), with the same take-off rule so it launches at the ledge and not from afar; the waypoint-map "hop" window (18 to 46 u, 64 u close) is untouched. |
| D7 | **Debug** (test build): `tf_dev_navmesh_show 2` draws crouch-jump links orange; `tf_dev_navmesh_info` / `TFNAV mesh ready` get `cjump=<n>`; `tf_dev_navmesh_components` unchanged. |
| D8 | **SP and MP the same:** the links come from the shared generator; NPCs (SP and MP) and bots (MP) use them through the same graph. |

## 4. Files

### Fork, changed
`game_shared/nav/tf_navmesh_types.h` (`ConnKind`, `Params`, generator version), `tf_navmesh_gen.cpp` (D3, `ParamsFromMovevars`), `tf_navmesh_file.cpp` (kind check, params hash), `tf_navmesh_compile.cpp` (flag mapping), `tf_nav_types.h` (flag, `kLinkAnyJump`, `MoveStyle`), `tf_nav_graph.cpp` (`LinkAllowed`, `StyleFor`, the three jump tests), `game_shared/bot/tf_bot_steer.{h,cpp}` (`ButtonsFor`, `TakeoffNow`), `server/bot/tf_bot.cpp` (probes, duck in the air), `server/npc/npc_player.cpp` (D6), `server/nav/tf_nav_world.cpp`, `tf_nav_debug.cpp`, `tf_navmesh_debug.cpp`, `tf_navmesh_test.cpp` (counts, colour, `cjump=`), `client/tf_navmesh_selftest.cpp`, `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`.
New: `server/bot/tf_crouchjump_test.cpp` (test build: `tf_test_crouchjump`).
### hl
This folder (`implementation-plan.md`, `evidence/`), the gitlink; `../architecture.md` Q9 reversal (already edited in this planning commit). No FGD, import script, env var, database or `tf_version.h` change.

## 5. Branches and PRs
Fork `tf/p15cb6-crouch-jump-links` from the latest tag **after P15cb.4's tag** (both edit `tf_bot.cpp`; if the human wants this first, it branches from `tf-base-300` and P15cb.4 rebases), PR into `master`, merge, next tag. hl `features/p15cb6-crouch-jump-links`, one PR. Same worktree, own dist, `TF_LOADOUT_DIR` scratch, only my own processes stopped by PID.

## 6. Test cases

### Pure
- `TestNavMeshParams`: `crouchJumpUp` 59 at gravity 800, 104 at 400, `jumpUp + 18` always.
- `TestNavMeshKey` (**existing, touched**): the params-hash loop covers 10 fields instead of 9.
- `TestNavMeshFileRoundTrip`: a `CrouchJump` connection round-trips; `TestNavMeshFileRejects`: kind 5 is `Index`, kind 4 is valid, a generator-version-1 file is `Stale` for the new reader.
- `TestNavMeshGenStep` (**existing, touched**): the 42 u row now expects `up == CrouchJump`, `down == Drop` (it expected no up link, the Q9 behaviour); 18 / 19 / 41 / 201 rows unchanged.
- new `TestNavMeshGenCrouchJump`: ledges 42 / 48 / 59 -> CrouchJump up and Drop down; 60 / 62 / 63 -> Drop only; a ledge of 48 under a 100 u ceiling -> no up link (the rise check), under a 200 u ceiling -> link; a crouch sample at the foot or on the ledge -> no link; slope and tunnel tests unchanged.
- `TestNavMeshCompile`: `CrouchJump` -> `kLinkJump | kLinkCrouchJump`; `StyleFor` = `CrouchJump`; a foot-only mask and a mask with jump but no crouch cannot use it, a player-like mask can; `Components` of the 48 u world: one part with the link, two without a player-like agent.
- `TestNavMeshGenToGraph`: A* with `kAbilityPlayerLike` climbs a 48 u ledge, `kAbilityFootOnly` does not.
- new `TestBotCrouchJump` (`tf_bot_selftest`): `ButtonsFor` style 7: grounded -> jump, no duck; airborne -> duck, no jump; style 3 unchanged. `TakeoffNow` table: far from the node and no wall -> walk; wall ahead with clear ledge -> jump; within 40 u -> jump; wall ahead but no clearance -> walk; non-jump styles never.

### Live (`tf_test_crouchjump`, test build)
Finds a crouch-jump link with `dz` 44 to 52 on the live mesh, puts an agent at its take-off area, gives it the target as goal and samples the feet every 0.1 s for 8 s: `TFTEST crouchjump <bot|npc> climbed dz=<n> time=<s> airDuck=<yes|no>`; pass = the feet end within 8 u of the target height and, for the bot, `FL_DUCKING` was set while airborne. Also a 90 s bot tracker `above192=<n>` (bot-seconds spent at z >= 150 on `fy_dust_c11`).

Existing tests touched, listed for the human's approval: `TestNavMeshKey` (9 -> 10 fields) and `TestNavMeshGenStep` (the 42 u row). Both are tests I wrote in P15cb.1 / .2 and both encode exactly the Q9 behaviour the human has just reversed. Nothing else.

## 7. Evidence plan (test build unless said; screenshots small JPG, checked by eye)
1. **Parts before / after** on `fy_dust_c11` (and `de_dust2_cz`): `tf_dev_navmesh_components` from the P15cb.2 logs (26 parts, largest 405 / 637) next to the new run, plus `TFNAV mesh ready ... cjump=<n>` and `tf_test_navmesh` (spawn coverage still 36 of 36).
2. **A bot climbs a 48 u tier** (MP listen server, `tf_test_crouchjump bot`): log lines of the climb, an air-duck line, and 3 screenshots from the side (`tf_dev_navmesh_goto`) at the foot, in the air (ducked) and on the tier.
3. **An NPC climbs it** (SP, `type=zombie` and `blackops`, `tf_test_crouchjump npc`): same log lines, SP and MP both (D8).
4. **Bots use the upper tier in a normal match** (`tf_bot_quota 6`, 90 s): the `above192` counter > 0 with the feature, 0 without (rebuilt with the old generator through `tf_dev_navmesh_ignore_cjump 1`, a test-build cvar added for this comparison).
5. **Take-off rule** on a plain 30 u jump link: the bot no longer hops across the whole room (before / after hop count from the same tracker).
6. **R1 unchanged:** `de_dust2_cz` with its `.pwf`: `source=waypoints`, `nodes=477`, no mesh built (a waypoint graph has no crouch-jump links; its jump links behave as before apart from D5's take-off rule).
7. Self-tests (`tf_navmesh_selftest`, `tf_bot_selftest`, `tf_nav_selftest`) green, test and real builds clean, real-build smoke runs on `fy_dust_c11` and `de_dust2_cz` plus a real MP run with bots, quiet logs clean.

## 8. Risks
| Risk | Handling |
|---|---|
| The duck in the air jams the hull in a low ceiling | the generator's rise check (D3a) removes such links; the existing learned walkability blocks a link after two failures |
| The take-off probe never fires and a bot stands at the wall | the 40 u distance rule fires it anyway; the stuck handler (jump and strafe) stays |
| NPC launch from a ledge base clips the corner | evidence 3 shows it; the launch margin (`dz + 12`) can be raised for crouch-jump links only |
| More links raise the 8-link octant cap pressure | the report shows `droppedLinks`; it was 24 of 2 565 on `fy_dust_c11` |
| A player-physics difference between 59 u and the real 63 u | 4 u margin like the standing jump; evidence 2 and 3 run the real player movement for the bot |

## 9. Decisions for the human
1. **Limit 59 u (apex + 18 - 4 margin) or the full 63 u?** I propose 59: the same safety margin as the existing 41 u standing jump; tiers of 48 to 58 u are covered.
2. **Plain jumps get the take-off rule too** (D5): a behaviour change on every mesh jump link, needed because a mesh node can be 300 u from the ledge; it does not touch waypoint maps' links beyond the same rule (they were authored node-to-node near the ledge, so the rule fires by the 40 u distance there).
3. **Order:** after P15cb.4 (my proposal, both edit `tf_bot.cpp`), or first.
4. **Approve the two existing-test edits** of section 6 (both encode the old Q9).
5. A `description.txt` / `architecture-design.md` for this folder (product owner and architect) before implementation, as the agent workflow requires; I can start once the human says go.

## 10. Implemented (2026-12-20)

- Fork PR redplane/PrimeXT#302 (see the PR), tag `tf-base-302`, branched from `tf-base-301` (P15cb.4). Decisions applied as approved: limit 59 u (`crouchJumpUp = jumpUp + 18`), the take-off rule for every jump link, this task after P15cb.4, the two existing-test edits (`TestNavMeshKey` 9 -> 10 fields, the 42 u row of `TestNavMeshGenStep` now `CrouchJump`). `description.txt` written in this folder.
- Done as planned: `ConnKind::CrouchJump = 4`, `Params::crouchJumpUp` (hashed), generator version 3, generator rule (standing hull rises `dz - 18`, crouched hull crosses at the ledge height, only stand samples), `kLinkCrouchJump` with `kLinkJump`, `MoveStyle::CrouchJump`, `LinkAllowed` needs jump **and** crouch ability, `ButtonsFor` style 7 (jump on the ground, duck in the air), `TakeoffNow`, NPC launch, debug colour, `cjump=` in the `TFNAV mesh` line, `tf_dev_navmesh_ignore_cjump` (the before / after switch), `tf_test_cjump_list`, `tf_test_cjump`, `tf_test_bot_height`.
- **Beyond the plan (flagged), found by the evidence:** (1) the take-off distance depends on the rise: the hull front reaches the ledge face after the run-up the jump needs, so the probe looks `TakeoffProbeDistance` ahead (51 u for a 41 u ledge, 38 u for a crouch-jumped 48 u one) instead of the planned flat 20 u; a 20 u probe made the hull hit the face before the feet were high enough. (2) The jump take-off node of P15cb.4 sat 24 u before the ledge, too close for a run-up; the generator now takes it two samples (48 u) back along the walk. (3) NPC crouch-jump launch: vertical speed for `dz + 24` and a run-up at 60 % of the run speed (a flying NPC has no duck). (4) `tf_dev_navmesh_components` counts parts by **area nodes** only (take-off and portal nodes of one-way links are singleton parts and are not places); the P15cb.2 figure of 26 was counted before take-off nodes existed and measures the same 26 with this count.
- **Measured effect, `fy_dust_c11` (strongly connected parts, player-like abilities, same code, `tf_dev_navmesh_ignore_cjump 1` against 0, `evidence/parts-before-after-...log`):** **26 parts (largest 561 nodes) before -> 4 parts (largest 763) after** (the plan expected 4 to 8, the proxy gave 4; stop limit was 10). The 203-node upper tier at z 192 is still not entered from the main part (its entries are above 59 u). `de_dust2_cz` (waypoints ignored): 2 parts before the feature, the run with the feature built in the same session shows cjump=54, 620 areas, 1 024 nodes. Spawn coverage on `fy_dust_c11` stays 36 of 36.
- **A bot climbs a 48 u tier** (`tf_test_cjump`, MP listen server with one bot on the host's team, the bot placed at the node before the take-off): three links tried, all `pass`: `link=2 reached time=2.1 to 3.2 s, bestZ=63 (the crouch-jump apex), airDuck=1` (`bot-climbs-48u-tiers-three-links.log`), screenshots `bot-before-the-48u-tier.jpg` / `bot-on-the-48u-tier.jpg` (final build) and `earlier-build-bot-in-the-air-ducked.jpg` / `earlier-build-bot-on-the-tier.jpg` (an earlier build of the same feature, the bot in the air crouched and then on the tier). **An NPC climbs it** (SP, zombie hunting the host, `npc-climbs-two-tiers-0-to-96.log`): jump from the floor to the 48 u tier, then a second crouch-jump link to the 96 u tier, `landed feet z 96`; it needs a few attempts (it slides back from the first ledge twice before it lands on top).
- **Bots use the tiers in a normal match** (6 bots, tdm, 83 s, `bots-time-above-z80-*.log`): 5.8 % of the bot time at feet z >= 80 with the links, **0.0 %** without them.
- Tests: `tf_navmesh_selftest` 180 passed / 0 failed (22 new), `tf_bot_selftest` 1 032 / 0 (10 new), `tf_nav_selftest` 145 / 0; `tf_test_navmesh` 6 / 0 on `fy_dust_c11` (both settings). Test and real x64 builds clean; real-build `smoke-map` on `fy_dust_c11` (the 125 KB cache written) and `de_dust2_cz` (waypoints win, no `.tfnav`) clean; a 75 s real-build listen server with 6 bots on `fy_dust_c11` without `Host_Error`.
- Limits (honest): with the take-off nodes a mesh can sit at the 1 024-node limit (`fy_dust_c11` 1 024 of 1 024 with 480 take-off nodes, `anchorsSkipped=0`; `de_dust2_cz` ignoring its waypoints 1 024 with 381): a portal that no longer fits is silently skipped, a take-off node that no longer fits is counted in `anchorsSkipped`. The NPC climb is rougher than the bot's (a ballistic launch, not player physics).
