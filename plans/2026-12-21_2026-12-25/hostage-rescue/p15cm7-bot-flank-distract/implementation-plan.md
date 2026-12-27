# P15cm.7: Special Force bots flank and distract: implementation plan

- **Task:** `p15cm7-bot-flank-distract` (F15cm.7), after P15cm.6 / P15cm.6b (hl PR #455, fork `tf-base-400`). **Authority:** the human approved the whole hostage rescue design ("Do it, I only care about the final result"), H35 / H36 / H37 as changed on 2026-12-27, and the new decision **H45** (2026-12-27, round time 5:00 for hostage rescue, recorded in `../proposal.md` section 8 and done in this task). The plan stays inside that design; every deviation is listed at the end and goes into the PR.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cm7-bot-flank-distract` from `tf-base-400`, then tag `tf-base-401`; `hl` `features/p15cm7-bot-flank-distract` with the `game/primext` gitlink bump, this folder (description, design, plan, evidence), `proposal.md` (H45).
- **Environment:** own worktree, fork and engine cloned standalone inside it, own `dist\x64`, `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, test build for the rounds and stages, real build for the smoke run. The human's checkout, its `dist\x64` and `.git\modules\game\primext\config` are not touched.

## The goal (what the evidence has to show)

P15cm.6b measured about 200 natural 5 v 5 rounds with **0 rescue wins**: the Special Force bots die near the hostage rooms (70 % of the Rebels guard there) and the leader is shot before the zone; the clock was not the limit. The flank / distract planner (H35, H36) is the design's answer; the escort tuning below (inside the design: "distractors cover the escort", "the leader avoids engagements where it can", "the escort route prefers safety") is added so a leader who got the hostages out of the room can bring them in. H45 (5:00) is the new product default of a hostage round.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_flank.{h,cpp}` (new, pure) | the contract of the design: `TailLinks`, `TailsDistinct`, `IsFlank`, `DecideSplit`, `AssignRoles`, `ShouldPush`, `FlankFitsBomb`, plus `HopIndices` (a flanker walks the second route in hops of about 12 m) and `HoldIndex` (the distractors' hold node), constants and names |
| `server/bot/tf_bot_flank_run.{h,cpp}` (new) | `tf_bot_flank_server`: the team plan (objective, main route, second route with `UsedCost` = the usual per-link cost + 3 x the length on a main-route link, tails, split, roles, hops, hold spot, push), `Frame()` at 2 Hz, `CTfBot::FlankStep` (the walk of a bound bot); log lines `TFBOTFLANK plan / role / route / hold / push / end / skip / hop-skip` (both builds) |
| `server/bot/tf_bot.h` | `FlankStep`, `FlankControlled`, the per-bot hop state |
| `server/bot/tf_bot_manager.cpp` | `tf_bot_flank_server::Frame()` after `tf_bot_team::Update()`, `Reset()` at level start |
| `server/bot/tf_bot_hostage_run.cpp` | the hostage `GoTo` walk calls `FlankStep` first; escort tuning (below) |
| `server/bot/tf_bot_mission_run.cpp` | the retake of a planted bomb: a Special Force bot bound to the plan walks the plan until it pushes (`m_flankCtl`), then the P15o roles (defuser, cover) take over unchanged; an `Escape` order is never overridden |
| `server/bot/tf_bot_flank_test.cpp` (new), `server/gamerules/tf_mode.cpp` or the bot test registry | test-build command `tf_test_bot_flank <stage>` (`plan`, `push`, `bomb`, `mesh`) |
| `client/tf_bot_selftest.cpp` | the new tests (below) |
| `game_shared/tf_game_mode.{h,cpp}`, `game_shared/tf_round_rules.{h,cpp}`, `server/gamerules/tf_mode.cpp`, `server/gamerules/tf_team_round_mode.cpp` | **H45**: `tf_game_mode::DefaultRoundMinutes( Mode )` (hostage rescue 5, Zombie 3, every other mode 2.5), `tf_round_rules::RoundMinutes( cvar, modeDefault )`, `mp_roundtime` default 0 = "the mode's own default" (any other value is the host's and wins), used by `CTeamRoundModeBase::GoLive` |
| `game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.cpp` | **H45**: `DefaultRoundSecondsFor( play, map )` (300 for Default or Ghost on a cs_ map), the field shows it and follows a map or game play change while untouched, `PlanGame` sends the default as `mp_roundtime 0` and a typed time as before |
| `client/tf_create_server_selftest.cpp`, `client/tf_zombie_selftest.cpp`, `client/tf_bomb_selftest.cpp` | H45 tests; existing lines that pinned `"2.5"` / `"3"` as the sent default now pin `"0"` (recorded below) |
| `TACTICAL_FORCE.md` | the flank / distract plan, H45 |

`hl`: the gitlink bump, this folder, `proposal.md` (H45 row). No FGD, weapon, loadout, data file, database, environment variable or `tf_version.h` change.

### Escort tuning (inside the design)

1. **Distractors cover the escort:** a Special Force bot with no hostage left to go to (`DecideHostageTask` = `Hunt`) while a teammate leads followers walks to within 6 m of that leader and stands guard (fighting what it sees) instead of hunting alone.
2. **The leader avoids engagements where it can:** a leader with followers runs past an enemy farther than `kFightFirstDist` (800 u) when it was not hit in the last second (the desire of its walk is 88 like the C4 carrier's, `kCarryRunDesire`); a near enemy or a hit is still fought.
3. **The escort route prefers safety:** the lead already plans with the learned danger cost of the team (`FindPath` with the team); kept, no new weight (measured in the evidence).

Not changed: the win rule, the trait chances, the coward flee rule, H37, the round time of every other mode.

## Test cases

`client/tf_bot_selftest.cpp` (`tf_bot_selftest`): `TestFlankTail` (30 m route: the last 15 m only; the link across the mark is in; a route under 15 m: all links; one node / none / null / cap; undirected equality), `TestFlankDistinct` (shared last link false, only the end node shared true, empty tail false, links shared before the tail do not count), `TestIsFlank` (not found; 2.5x vs 2.51x; shared tails), `TestDecideSplit` (0, 1 bot none; 2 -> 1 / 1; 5 at roll 0 -> 2 / 3, roll 1 -> 3 / 2; 6 -> 2..3; roll clamp; waves ceil( n / 2 ) first), `TestAssignRoles` (the ranked choice, ties to the lower index, unknown distance far, more flankers than bots), `TestShouldPush` (each reason and its order, 393.6 / 393.8 u, none before the timeout, the hard cap, no flankers planned), `TestFlankFitsBomb` (the DefuseFeasible margin plus 5 s, both sides of the edge, 8 s left), `TestFlankHops` (hop and hold indices). `client/tf_create_server_selftest.cpp` `TestHostageRoundTime`; `client/tf_bomb_selftest.cpp` `TestRoundSettings` (H45 cases). **Existing tests touched:** `TestPlanGame` (two lines: the default time is sent as `0`; the typed `2:30` on a cs_ map is explicit), `tf_zombie_selftest` (the default Zombie time is sent as `0`): the human's H45 decision, recorded in the PR.
Live stages (`tf_test_bot_flank`, test build): `plan` (cs_italy, five Special Force bots: the plan line, the roles), `push` (a forced timeout and a forced arrival), `bomb` (de_dust2, a planted bomb with time: a plan; with 8 s left: none), `mesh` (`tf_dev_navmesh_ignore_pwf 1`: the plan is made on the mesh). `TestNavSourcePriority` and the P15o mission tests are run and unchanged.

## Evidence

Natural play (listen server, 10 bots, the host a Rebel killed every 12 s, no staging), `cs_office` and `cs_italy` at the product default clock 5:00 (H45) and, where cheap, 3 min, **before** (`tf-base-400` + H45) and **after**, at least 8 counted rounds per setting, with the P15cm.6b scripts adapted (`evidence/run_rounds.sh`, `tables.py`); `de_dust2` rounds with a planted bomb, defuse outcomes before and after; the `TFBOTFLANK` lines; screenshots of a flank and a distract in progress (looked at); a natural rescue if one happens; self-tests; the stages; a real-build smoke run.

## Deviations (recorded in the PR)

1. **`ShouldPush` takes the hold age** (`holdAge`, seconds since the first distractor stands at the hold spot) next to the plan age: with the literal "20 s after the plan" the push comes long before a 9000 u route is walked (60 s), so nobody would ever hold. The 20 s are counted from the hold; a hard cap of 150 s after the plan ends it in any case. The flankers keep walking the second route to its end after the push.
2. **The hold spot** is the last main-route node at least 12 m from the objective, a camp node (`kNodeCamp`) within 6 m of it preferred: the "cover board" of the design (`tf_bot_cover_board.h`) is the shield-follower board, not a cover map.
3. `TailLinks`, `HopIndices`, `HoldIndex` are additions to the contract; `DecideSplit`'s `Split` has `wave1` / `wave2`.
4. H45 is not in the design: it is the human's decision of 2026-12-27 (above).
5. **The bomb clock ends the hold early** (not in the design text, needed by its own rule `FlankFitsBomb`): the plan pushes everybody in when `DefuseFeasible` plus the flank's 5 s margin would no longer hold for the bot nearest the bomb (`PushWhy::Timeout`), so the P15o defuse is never starved by a hold. With a 45 s bomb this is 14 to 22 s after the plan in the natural runs.
6. **H45 sentinel:** `mp_roundtime` 0 = the mode's own default (the design says only "5:00 for hostage rescue"): the Create Server screen sends the default time as 0 so a vote or a rotation to a map of another mode keeps that mode's default; a typed time is sent as before. A saved 2:30 or 5:00 in `ui_tf_cs_roundtime` is read as the old default, not as a typed time.
7. **Escort tuning as built:** the cover walk (a bot with no hostage left covers a leader within 6 m) and the run-past (desire 88 against an enemy farther than 800 u that has not hit the leader in the last second); the route preference was left to the learned team danger cost the search already applies (`FindPath` with the team).
8. **Evidence as run:** the default 5:00 clock only (no 150 s / 3 min column); the bomb retake measured on four `de_` maps; the hostage settings with two runs each; three runs hung (a stall at a map change or in the minimap of a listen server, one of them a `before` run) and were killed, their completed rounds used. Results in `evidence.md`: 0 rescue wins in every setting, the bomb defuse share not improved.
