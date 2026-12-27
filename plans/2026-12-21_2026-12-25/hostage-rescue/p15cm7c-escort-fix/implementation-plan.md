# P15cm.7c: revert the early fetch, fix the escort: implementation plan

- **Task:** `p15cm7c-escort-fix` (F15cm.7, after P15cm.7b, hl PR #457, fork `tf-base-402`). **Authority:** the human, 2026-12-27 ("Do it, I only care about the final result"), decisions **H49** and **H50** (`../proposal.md` section 8, added in this task). No approval gate: plan, implement, test, merge.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cm7c-escort-fix` from `tf-base-402`, tag after the merge: the human named `tf-base-403`, but 403 to 409 were already taken by other tasks, so the tag is `tf-base-410` (fork PR #411, merge commit `7277a8c3`); `hl` `features/p15cm7c-escort-fix` bumps the `game/primext` gitlink and carries this folder and `proposal.md`.
- **Environment:** own worktree, fork cloned standalone inside it, own `dist\x64` (copied from a previous agent's worktree, then rebuilt), `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, test build for rounds and self-tests, real build for the smoke run.

## Change 1 (H49): revert the early fetch

Removed exactly what H46 added (the H47 and H48 parts of `tf-base-402` stay): `tf_bot::kEarlyFetchWindow`, `kRoomHeldRadius`, `EarlyFetchOpen`, `FetchStartDelayMax`, `EarlyRunPast`, `RebelHoldsRoom`; in `tf_bot_flank_run` the early-fetch state (`liveAt`, `held`), `RoomHeldNow`, the "no plan until a room is held" block, `SfBots( skipLeaders )`, `EarlyFetchMode`, `EarlyFetchOpen` and the `TFBOTFLANK early-fetch` lines; in `tf_bot_hostage_run` the no-spread start and the run-past of a bot that only walks to a hostage; the test-build cvar `tf_dev_bot_early_fetch` (no use left); `TestEarlyFetch`. The leader's own run-past (`kFightFirstDist` 800 u, desire 88, P15cm.7) stays; `kPushWalkFactor` (H47) stays. The result is byte-identical to `tf-base-401` for those files except the H47 lines.

## Change 2 (H50): the escort

**Measure first** (`evidence/causes.py`, per counted round from the engine logs of the 7b builds, `evidence.md` section 1): escort paths, `no-route` waits and their causes, turn-backs. The three causes the human named, and what the numbers show, are in `evidence.md`.

**Fixes (each a pure rule with a self-test; the server code only applies them):**

1. **Turn-backs (`tf_bot::LeaderLagAction`).** A leader whose follower lags more than 14 m (or has had no route to him for 5 s) no longer walks back at once: he stands in place for up to `kLeadWaitMax` 6 s (a follower with a route catches up; the lag is measured every frame); then he turns back only if a **hostage route from him to the straggler exists** (a drop he took cannot be walked back up), the straggler is within `kTurnBackMaxDist` 30 m and fewer than `kMaxTurnBacks` 2 trips were made in this escort (the count restarts after 30 s of no lag); a trip ends after `kTurnBackMaxTime` 20 s. Else he **goes on** with the others (the straggler keeps following, or hops toward him as in P15cm.6b). Logs: `TFBOTH lead-lag action=wait|continue ...` (every 3 s), `TFBOTH lead-back ... why=lag|stranded trip=N`.
2. **The rescue point by route length (`tf_hostage_rules::InsideDepth`, `ZoneStopDepthFor`, `tf_nav::FindPathToAny`).** The leader no longer walks to the node nearest a zone's middle; he searches (one Dijkstra from his node, the hostage's abilities and link view) to the **nearest by route** of all nodes that lie at least `ZoneStopDepthFor( half width )` (4 m, at most 0.6 of the half width) deep inside a zone, and stops there (the followers trail 1.5 to 3 m behind him, so they are inside too). The zone is whichever holds that node. Switching to another node needs a path shorter than 0.8 of the current one (as before for zones). When no deep node is reachable: any node inside a zone; then any component; then the old search to each zone's middle.
3. **Routes that strand a hostage (`Graph::Components( mask, cost )`, `tf_hostage_server::HostageComponent`, `MarkZoneGoals`).** The goal nodes of the escort are limited to the **hostage component** of the leader's node (the strongly connected component of the graph the hostage walks: its abilities, `kNodeNoHostage`, the jump / drop limits, the closed breakables), so a hostage can both reach and leave the rescue spot; a node the hostage can enter but never leave is never the goal. The wait log of a hostage (`TFHOSTAGE wait ... why=no-route`) now also carries the component of both ends and both positions (evidence only).
4. **What the measurements showed besides (evidence.md section 1), the largest cause of the no-route waits:** (a) a hostage's **drop link** is executed by `tf_npc_move::Launch` at the waypoint, which can lie a room away from the ledge: the NPC landed on the same floor, the link was reported stuck and, after two reports, **closed for the map for every hostage** (the hostage room's only exit). A hostage (only: `Agent::walkToLedge`) now walks straight toward the target, hops a step of 18 to 46 u that stands in its way and steps off where the stock step is refused (a ledge); the same step-off for a plain walk link that goes down 20 u or more with a free hull ahead (`cs_747` 46 -> 47); (b) `tf_nav_world`: the learned block of the hostage ability set (walk, run, crouch, jump, drop) ends after 45 s (`TFNAV unblocked`); the other ability sets are unchanged; (c) `CNpcHostage::BuildRoute`: a walk end that stands off the graph goes to the nearest waypoint within 300 u (`TFHOSTAGE off-graph`).

**Not changed:** `DecideHostage` and the win rules, the trait chances, the coward flee rule, the follow rolls, H37, H48, waypoints always win (the mesh is not even read when a `.pwf` is valid; nothing here chooses a source).

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_hostage.{h,cpp}` | H49: the early-fetch rules removed. H50: `LagAction`, `LagIn`, `LeaderLagAction`, `LagActionName`, `kMaxTurnBacks`, `kTurnBackReset`, `kTurnBackMaxDist`, `kTurnBackMaxTime`, `kLeadWaitMax` |
| `game_shared/tf_hostage_rules.{h,cpp}` | `InsideDepth`, `ZoneStopDepthFor`, `kZoneStopDepth`, `kZoneStopShare` |
| `game_shared/nav/tf_nav_graph.{h,cpp}` | `Components( mask, cost, out )` (the overload with a link view; the old one calls it with nullptr) |
| `game_shared/nav/tf_nav_search.{h,cpp}` | `FindPathToAny` (nearest flagged goal by route, Dijkstra) |
| `server/nav/tf_nav_world.{h,cpp}` | `FindPathToAny` (the search budget and the blacklist as `FindPath`) |
| `server/tf_hostage_server.{h,cpp}` | `HostageComponent`, `MarkZoneGoals`, `ZoneDepth`, `ZoneStopDepth` |
| `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot.h` | the lead step: wait / turn-back limits, the rescue spot by route, the arrival test by depth; the early fetch removed (H49) |
| `server/bot/tf_bot_flank_run.{h,cpp}`, `server/bot/tf_bot_flank_test.cpp` | H49: the early fetch and `tf_dev_bot_early_fetch` removed; test build only: the evidence cvar `tf_dev_shot_on_rescue` (a screenshot when a bot rescues a hostage; hook in `tf_hostage_server.cpp` under `TF_DEV_TESTS`) |
| `server/npc/npc_hostage.cpp` | `BuildRoute` off-graph ends, `MoveAgent` sets `walkToLedge`, the no-route wait log: components and positions |
| `server/npc/tf_npc_move.{h,cpp}` | `Agent::walkToLedge`, the hostage's drop walk (walk straight, hop a step, step off at the ledge), the step-off for a descending walk link |
| `server/nav/tf_nav_world.cpp` | the learned blocks of the hostage ability set end after 45 s |
| `client/tf_bot_selftest.cpp`, `client/tf_hostage_selftest.cpp`, `client/tf_nav_selftest.cpp` | `TestLeaderLagAction`, `TestZoneDepth`, `TestFindPathToAny`; `TestEarlyFetch` removed with the code it tested |
| `TACTICAL_FORCE.md` | H49, H50 |

`hl`: gitlink bump, this folder, `proposal.md` (H49, H50). No FGD, weapon, loadout, data file, database, environment variable or `tf_version.h` change.

## Test cases

`tf_bot_selftest` `TestLeaderLagAction` (every branch: within 14 m, wait, wait ends, trip limit, 30 m limit, no route back, stranded and its three limits, names, constants); `tf_hostage_selftest` `TestZoneDepth` (box depth, edge, outside, below, spawn circle, stop depth for a big, small and no zone, small zone middle); `tf_nav_selftest` `TestFindPathToAny` (nearer goal wins, single goal, start is goal, no goal, null, no ability, bad start, only way not allowed, extra cost) and `Components` with a link view (one component, a refused link splits, the plain overload unchanged). **The movement code (the drop walk, the hop, the block expiry, the off-graph walk) is not a pure rule: it is judged by natural play and the debug lines.** **Existing tests touched: `TestEarlyFetch` is deleted with the code it tested (H49, approved by the human's revert decision); no other.** Every existing self-test is run unchanged: `tf_bot`, `tf_bomb`, `tf_hostage`, `tf_nav`, `tf_navmesh` (`TestNavSourcePriority`), `tf_mode`, `tf_npc`, `tf_ghost`, `tf_zombie`, `tf_killmark`, `tf_create_server`.

## Evidence

Natural play as P15cm.7b (listen server, 10 bots, the host a Rebel killed every 12 s, the 5:00 default, `evidence/run_rounds.sh`, several instances in parallel): **before = this branch with only H49 (the early fetch reverted, the escort unchanged)** and **after = the escort fixes**, on `cs_office`, `cs_italy` and `cs_747` (a third cs_ map with waypoints; `cs_assault` stalled twice at a round change), at least 15 completed rounds per map per build; the cause counts (`causes.py`); screenshots (looked at) and a natural rescue if one happens; self-tests; the real-build smoke run (`scripts\smoke-map.bat`, logcheck). The bomb tables are not re-run: no bomb code changes (H47 stays as it is).

## Deviations

Recorded in `evidence.md` and the PR.
