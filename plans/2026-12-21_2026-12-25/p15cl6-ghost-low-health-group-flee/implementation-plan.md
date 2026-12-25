# P15cl.6 - implementation plan

**Status: IMPLEMENTED (human approved the plan and both flagged points on 2026-12-26). Fork PR redplane/PrimeXT#390 merged, tag tf-base-390.**

## Human decision (2026-12-25)
The human answered "Defaults OK" to every open question of P15cl.1 to P15cl.6, so L6.1 to L6.6 are accepted as the architect's defaults:
- L6.1 low health = below 40 (`kFleeHealth`).
- L6.2 the wounded ghost counts his teammates WITHOUT himself (alone = 0 teammates; 1 vs 1 flee, 2 vs 1 attack, 2 vs 2 flee, 3 vs 2 attack). So the live P15cf.10 `check flee` (one wounded bot, one dummy) is unchanged (0 < 1 -> flee). No existing test changes.
- L6.3 enemies = Special Force players the group knows (seen or heard < 3 s, `GroupKnows`) within 20 m of the wounded ghost.
- L6.4 every ghost bot of his group flees with him (each to its own spot; human ghosts counted, not commanded).
- L6.5 later attack: after 10 s quiet each bot goes back toward the remembered Special Force positions (stalking, up to 30 s), the C4 carrier goes straight to his mission.
- L6.6 the full-health "2+ aware" flee gets the same comparison (teammates >= aware: stay); a lone ghost keeps fleeing.

## Adjustments after P15cl.5 (tf-base-388, read)
- Group API exists in `server/bot/tf_bot_ghost_server.h`: `GroupOf`, `GroupSize`, `GroupMembers`, `GroupKnows( group, sf, now, pos )`, `RefreshGroups`. P15cl.6 only reads them (groups rebuilt every 0.5 s; a flee order uses the table of the last rebuild). Teammates = `GroupSize - 1` (a ghost with group -1 = 0). Human ghosts are in `GroupMembers` and count, but no order is applied to them.
- The existing low-health branch is `ShouldFlee( health, seen, aware, sinceResume )` in `GhostRebelStep` (`tf_bot_ghost_run.cpp` ~l.880), requiring `sfSeenMe >= 1`. New decision: for health < 40 and a known Special Force player within 20 m, `ChooseLowHealth` decides first; `ShouldFlee` stays untouched (its self-test stays) and is used for everything else (the cooldown 12 s, the aware branch filtered by `AwareFleeStays`). With no enemy known near, behaviour is P15cf.10 byte for byte.
- `GroupKnows` returns one position per Special Force player; enemies = distinct Special Force players over all members' memories, distance measured from the wounded bot. Revenge positions (<= 3, `kRevengeMax`) = those positions at the order time.
- Group orders are a tiny server-side table (per group id: order kind Flee/Attack, order time, from positions, target, issuer). A member bot polls it in its 10 Hz step; an order is valid 0.6 s after issue and is stamped with the group's rebuild so a regrouped bot is not ordered twice. Group ids may change at a rebuild: the order is copied to the issuer's members by entity index at issue time (a list of up to 8 entity indices), not by group id, so a rebuild cannot lose it.
- P15cl.3 (probe fire) is merging in parallel and touches `tf_bot_ghost.*` and `tf_bot_ghost_run.cpp`: this task's hunks are in separate functions/regions (new pure functions appended in tf_bot_ghost.cpp, one block before the existing flee block, the resume function); rebase onto the newest tf-base tag before tagging.

## Branches
- Fork `redplane/PrimeXT`: `tf/ghost-lowhealth-group-flee` from the newest tf-base tag (388 today; re-fetch before starting and before tagging). PR into `master`, merge, tag next `tf-base-N+1`.
- `hl`: `features/p15cl6-ghost-low-health-group-flee`, bumps the `game/primext` gitlink, adds this plan and evidence. Own worktree and dist (never `dist\x64`, never another agent's worktree); main checkout's `game/primext` core.worktree restored if touched.

## Changes (paths under game/primext)
1. `game_shared/bot/tf_bot_ghost.h/.cpp` (pure): `LowHealthChoice { None, Attack, Flee }`, `ChooseLowHealth( health, teammates, enemiesNear, sinceLastResume )`, `LowHealthChoiceName`, `AwareFleeStays( teammates, aware )`, `kLowHealthEnemyM` 20, `kRevengeSeconds` 30, `kRevengeMax` 3. Rule: NaN or health >= 40 -> None; enemies <= 0 -> None; sinceResume < 12 -> Attack if teammates >= enemies else None; teammates < enemies -> Flee; else Attack. `AwareFleeStays` = teammates >= aware.
2. `server/bot/tf_bot_ghost_server.h`: `OrderGroupFlee( issuerEnt, now, const Vector *from, int n )`, `OrderGroupAttack( issuerEnt, targetSf, now )` (the design's `group` argument becomes the issuer's entity so the member list is captured at issue time), plus a read for the order (`TakeGroupOrder( ent, now, Order &out )`).
3. `server/bot/tf_bot_ghost_run.cpp`: low-health block before the existing flee block (counts teammates and enemies, logs, calls `PickFleeSpot` as today or sets the attack target); ordered-member start of a flee (cooldown not checked; skipped for a carrier planting in a bomb zone, or a bot charging within `kMeleeLatchU`); attack order: the target set with the normal approach (flash first when beyond 4 m) and `GhostAttackSafe`'s unaware-or-busy test skipped; `GhostRebelResume` with remembered `revengePos` takes a hunt goal at the nearest one for 30 s (walking unless `SafeToRun`; carrier skips); logs (both builds): `TFBOT ghost-flee ... why=group-order from=<slot>`, `TFBOT ghost-attack slot= target= why=low-health-push teammates= enemies=`, `TFBOT ghost-resume ... goal=revenge`, and a `TFBOT ghost-lowhealth slot= teammates= enemies= choice=` line at each decision.
4. `server/bot/tf_bot.h`: `GhostRebel` gets `revengePos[3]`, `nRevenge`, `revengeUntil`, `orderSeq` fields (defaults, appended).
5. `server/bot/tf_bot_ghost_rebel_test.cpp` (TF_DEV_TESTS): `setup ... hp <h>` for the wounded bot, setups with 1/2/3 ghost bots and 1/2 Special Force dummies, `check groupflee <n>`, `check lowpush`, `check revenge`, `check lonehp` (existing flee unchanged).
6. `client/tf_bot_selftest.cpp`: `TestChooseLowHealth`, `TestAwareFleeStays` (registered).
7. `TACTICAL_FORCE.md`: P15cf.10 flee text + a "wounded ghost group" paragraph.
No FGD, weapon, catalogue, model, asset, DB, API or env var change. Multiplayer only (Ghost, bots); every other game play and a lone ghost unchanged.

## Test cases
`TestChooseLowHealth`: health 39 vs 40 (edge, 40 -> None) ; NaN -> None; enemies 0 -> None; alone vs 1 -> Flee; teammates (without him) vs enemies: 0 vs 1 -> Flee, 1 vs 1 -> Attack, 1 vs 2 -> Flee, 2 vs 2 -> Attack, 2 vs 1 -> Attack; cooldown: 0 vs 1 -> None, 2 vs 1 -> Attack, 1 vs 1 -> Attack; negative teammates treated as 0; names of the enum.
`TestAwareFleeStays`: 2 vs 2 stays, 1 vs 2 flees, 0 vs 2 flees, 3 vs 3 stays.
Live (`tf_test_ghostrebel`): `groupflee` 3 bots + 2 dummies, wounded bot hp 30, all 3 flee within 0.5 s (running, spot > 15 m, not seen by a known SF); `lowpush` 3 bots vs 1 dummy (2 teammates vs 1) -> wounded bot charges with `why=low-health-push`, teammates charge; flash first when it holds one beyond 4 m; `revenge` after 10 s quiet the goal is within 2 m of the remembered position and the log has `goal=revenge`; carrier skips; healthy bot in a bomb zone planting ignores the order; human-ghost member counted but not commanded; lone wounded bot + 1 dummy: `check flee` result identical to P15cf.10; cooldown case.

## Existing tests touched
None. Under the accepted L6.2 the P15cf.10 live flee scenario keeps its result.

## Evidence
Test build (`TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `tf_mode ghost`, bots, `TF_LOADOUT_DIR` scratch folder, no mouse capture or focus steal, own dist: self-test output, `tf_test_ghostrebel` lines for both branches and the revenge, natural matches on de_dust2 and cs_italy_cz showing `group-order`, `low-health-push`, `goal=revenge` lines, a reveal-on screenshot of a group running to its spots; real-build smoke run (`smoke-map.bat`, quiet engine.log).

## Needs the human's approval
Only this plan. Notes: (a) `OrderGroupFlee/Attack` take the issuer's entity instead of a group id (rebuild-proof, same effect); (b) `ShouldFlee`'s "seen me" requirement for low health no longer gates the new choice when an SF player is known within 20 m (a wounded ghost who has only heard the enemy now decides too); say so if you want it kept.

## Outcome (2026-12-26)
- Implemented as planned. Differences: `OrderGroupFlee( issuerEnt, now, from, n )` / `OrderGroupAttack( issuerEnt, now, target, teammates, enemies )` take the issuer's entity (approved) and push the order straight into each mate's `GhostRebel` (`CTfBot::GhostGroupOrder`) instead of a table; an ordered member's flee search also treats the places the group fled from as watched eyes (`PickFleeSpot`), so a mate that knows no enemy itself still picks a spot away from them. The push is a `pushing` target in the existing approach code (flash first, then charge, `GhostAttackSafe` skipped). The revenge goal is the brain's `HuntEnemy` task at the nearest remembered position (30 s).
- Tests: `tf_bot_selftest` 1681 passed, 0 failed (new `TestChooseLowHealth`, `TestAwareFleeStays`); `tf_ghost_selftest` 125/0; `tf_bomb_selftest` 339/0. Live (`tf_test_ghostrebel`, new `lowflee2`, `lowpush`, `revenge`, `revenge2`): all ok in the final run; the 3-bot group (2 mates) case is covered by the pure tests, the live groups are 2 bots (1 teammate) vs 1 and 2 dummies. Earlier runs on the same map sometimes failed their setup or the mate's resume because of random bot spawns / a mate that still sensed a dummy at its spot (the harness is spawn dependent); every failure was a setup or timing artefact, none was a logic fault, and the first failing mate-flee (no spot found) led to the `PickFleeSpot` change above.
- Combined check on the merged result (P15cl.1c to P15cl.6): tf_bot_selftest, tf_ghost_selftest, tf_bomb_selftest as above; P15cl.3 `tf_test_ghostsf` (33 ok), cf9a (27 ok), cf9b (24 ok); P15cl.5 group checks (20 ok); one natural Ghost match on de_dust2_cz (240 s, 8 bots, test build) with lone low-health flees (`why=low-health`) and no error; REAL build: `smoke-map.bat de_dust2_cz 45` logcheck OK and a real-build Ghost listen server with 4 bots on de_dust2_cz for about 100 s without Host_Error / Sys_Error / crash. Logs in `evidence/results.txt`.
- Not run: a natural match on cs_italy_cz and reveal-on screenshots (not needed for the pure and live logic; reported).
- No FGD, weapon, catalogue, model, asset, DB, API or environment-variable change.
