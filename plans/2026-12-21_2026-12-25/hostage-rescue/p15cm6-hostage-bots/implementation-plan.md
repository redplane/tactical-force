# P15cm.6: Bots play hostage rescue: implementation plan

- **Task:** `p15cm6-hostage-bots` (feature F15cm.6). **Authority:** the human approved the whole hostage rescue design (`../proposal.md` section 8, H1 to H44; H35 to H38 and H44 here), `../features.md`, `description.txt` and `architecture-design.md` and said "Do it, I only care about the final result": this plan is pre-approved as long as it stays inside them.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cm6-hostage-bots` from `tf-base-398`, then tag `tf-base-399`; `hl` `features/p15cm6-hostage-bots` with the `game/primext` gitlink bump, this plan and the evidence.
- **Scope:** Special Force bots go to the hostages, call them (the same Use press, rules and rolls as a human), lead them to the nearest rescue zone on the hostage's links (H44), go back for a refused or fled hostage; Rebel bots split over the hostage groups (`DecideDefence`) and hold near them; no bot fires a shot (or throws a frag) with a hostage in the way. The flank / distract planner is P15cm.7, not this task.
- **Human-reported fix added to this task:** killing a hostage no longer shows the P15ca.6 kill medal ("KILL", "4 KILL") and does not count in the streak (`tf_kill_mark::NpcKillCounts`, `tf_kill_mark_server::OnNpcKilled`).

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_types.h` | `Role::Rescue`, `LeadOut`, `GuardHostages` (appended); `MissionFacts::hostageRound`, `hostagesAlive`, `hostagesRescued` (defaulted) |
| `game_shared/bot/tf_bot_hostage.{h,cpp}` (new, pure) | `HostageView`, `GroupHostages`, `DecideHostageTask`, `LeaderShouldWalk` / `LeaderWalking`, `HostageInLineOfFire`, `HostageNearBlast`, `HostageGuardCount`, `IsHostageRole`, the constants |
| `game_shared/bot/tf_bot_split.{h,cpp}` | `TargetKind::Hostages`, `ExpEvent::Rescue`, `TeamExp::rescues` (appended, decays x 0.8), `LossScore` row for the Rebel team at a group (3 rescues + 0.5 deaths - 0.25 enemy deaths), Special Force 0 |
| `game_shared/bot/tf_bot_vip.cpp` | `RoleName`: `rescue`, `lead`, `guard-hostages` |
| `game_shared/tf_kill_mark.{h,cpp}` | `NpcKillCounts( classname )` (false for `hostage_entity`) |
| `server/tf_kill_mark_server.cpp` | `OnNpcKilled` skips a hostage; test stage `hostage-kill` |
| `server/tf_hostage_server.{h,cpp}` | `Snapshot` (what a player sees of each hostage), `HostageEntitiesFrame` (once per frame), `NearestZone`, `ZonePoint`, `RescuedCount`, the `TFBOTH rescued` line, `OnRescued` tells `tf_bot_team`; test: `BotRescues` |
| `server/npc/npc_hostage.h` | `LockedFor( caller )` (the 5 s lock a player sees the hostage keep) |
| `server/gamerules/tf_hostage_mode.cpp` | `GetMissionFacts` fills `hostageRound` and the counts |
| `server/bot/tf_bot.{h,cpp}` | members; `m_planMask` (the ability mask every plan uses: `PlanToResult`, `WalkTo`, `ApproachNode`), `HostageTask` accessors |
| `server/bot/tf_bot_hostage_run.cpp` (new) | `HostageMissionStep`, `HostageMoveStep`, `HostageCallStep`, `HostageLeadStep`, `SetPlanMode` |
| `server/bot/tf_bot_mission_run.cpp` | dispatch (`MissionStep`, `MoveStep`), the guard's camp centre and the 10 m limit |
| `server/bot/tf_bot_team.{h,cpp}` | the Rebel guard split (`HostageUpdate`, `HostageGuardGroup`, `HostageGroupCentre`), the experience events (deaths near a group, rescues) |
| `server/bot/tf_bot_brain.cpp` | the hostage roles count as a mission (no wandering after a noise, no advance on a long duel); the `TFBOTH holdfire` log |
| `server/bot/tf_bot_perception.{h,cpp}` | `HostageInLine` inside `FriendInLine` (so every fire decision holds), `HostageHoldFor` |
| `server/bot/tf_bot_grenade_run.cpp` | `ThrowSafe`: no frag with a hostage in the blast (`TFBOTH holdfrag`) |
| `server/bot/tf_bot_hostage_test.cpp` (new), `server/bot/tf_bot_manager.cpp` | `tf_test_bot_hostage` stages (test build) |
| `client/tf_bot_selftest.cpp`, `client/tf_kill_mark_selftest.cpp` | the new tests |
| `TACTICAL_FORCE.md` | the bots in hostage rescue |

`hl`: the gitlink bump, this folder (plan, `evidence.md`, `evidence/`). No FGD, weapon, loadout, data file, database, environment variable or `tf_version.h` change. No existing test edited (only appended cases).

## How it works

- **Special Force** (`HostageMissionStep`, 10 Hz, Live only): a `HostageView` per living hostage (`tf_hostage_server::Snapshot`: position, following, leader, cowering, the lock for this bot) plus what the bot learned itself (it followed me earlier, a close call did not make it follow twice = it refuses me, no path or no progress = unreachable). `DecideHostageTask` -> LeadOut (a follower), Call (one in the 1.6 m call stand: inside the 2 m close range, so the roll is never needed), Return (a hostage that was mine and left: it fled or was left behind), GoTo (the nearest by path), Hunt (nothing left: no mission, the normal hunt and roam). An enemy in view always wins (FightEnemy 85 over MoveToPosition 30), as in the bomb and VIP missions.
- **Call:** `HostageCallStep` looks at the hostage's chest, after 0.25 s on target presses Use (`kBtnUse`, at most once per 0.6 s, every other tick released: the engine sees an edge). The press goes through `CBasePlayer::PlayerUse` -> `tf_hostage_server::CallFromCrosshair` -> `CNpcHostage::Call` exactly as a human's: same 15 m crosshair, 2 m rule, rolls, locks, refusal. The bot never reads a trait, a roll or the refusal list.
- **Lead (H44):** `SetPlanMode( true )` makes every plan use `tf_hostage_rules::kAbilityHostage` and `tf_hostage_server::HostageLinkCost()` (waypoints and mesh: the one `FindPath` of the navigation world), so no ladder, crouch-jump, boost jump, long jump or high drop. The zone is the nearest by the hostage's path (straight-line fallback; no hostage route = the plans fail and the leader waits). The leader walks (`m_moveCap` = the walk speed) when the farthest follower lags more than 6 m (hysteresis 1.5 m), goes back to a follower more than 14 m behind, and waits in the zone for the followers.
- **Rebel guard** (`tf_bot_team::HostageUpdate`, once per round at Live): `GroupHostages` (single link, 6 m) over the round-start hostages; `HostageGuardCount` (70 % of the non-ghost Rebel bots, at least 1) are dealt to the groups by `DecideDefence` (reachable = a path from a Rebel) with the experience of the map; each guard gets `Role::GuardHostages` and the Camp task with the group centre as the camp centre (a camp or cover node within 10 m, else the nearest node). The others hunt as before. Ghost Rebel bots (`tf_ghost_server::IsGhost`) are skipped and keep their P15cf brain.
- **Line of fire:** `tf_bot_perception::FriendInLine` (used by every fire decision: the fight, the last-seen fire, the retreat, the ghost, the ammo code) first asks `tf_bot::HostageInLineOfFire` (capsule radius 16 u plus 2 % of the distance (at most 24 u) from feet to head, the line runs 100 u past the target). The existing friend-in-line machinery then holds the trigger and, after the usual wait, steps aside. A frag is not thrown when a hostage stands within its blast radius of the landing point.

## Test cases

`client/tf_bot_selftest.cpp` (`tf_bot_selftest`, test build): `TestGroupHostages` (4 in a 3 m square, two pairs 20 m apart, a 5 m chain, 6.0 / 6.1 m, none / null / no capacity, the cap, no centres), `TestDecideHostageTask` (every branch: LeadOut, Call (nearest of two), refused, locked, following someone else, dead / rescued, unreachable, Return, Hunt, Rebel, null), `TestHostageLineOfFire` (between, 15.9 / 16.1 u, behind the target, 40 u short, above and below the body, two hostages, null inputs, a vertical shot, `HostageNearBlast`), `TestLeaderWalk` (236.1 / 236.3 u and the hysteresis), `TestHostageExperience` (the new `LossScore` row, decay, the stack and split over groups, the existing site row unchanged, `HostageGuardCount`, the role names, `MissionFacts` defaults). `client/tf_kill_mark_selftest.cpp`: `TestNpcKillCounts`.

Server stages (`tf_test_bot_hostage`, one `TFBOTHTEST` line each): `trait`, `call`, `lead`, `flee`, `return`, `guard`, `holdfire` / `holdfire-check`, `lead-links`, `status`; `tf_test_killmark <client> hostage-kill`.

**Existing tests touched:** none edited (cases appended; `TestNavSourcePriority` is untouched and run).

## Evidence (test build, `TF_EXPECT_KIND=test`, own `dist\x64`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`)

Whole rounds with full bot teams and no scripted leader on `cs_office` (waypoints win) and one more `cs_` map: the `TFBOTH` lines (task, call with result, lead, rescued, guard, holdfire), the round outcomes over several rounds (rescue / elimination / time-out), a bot that holds fire for a hostage, a bot going back for a coward, the kill medal gone, screenshots (each looked at), the self-tests, a real-build smoke run.

## Deviations (recorded in the PR)

1. **Where the Rebel split runs.** The design puts it in `tf_bot_manager::RoundStartBegin`; the VIP zone guard split runs from `tf_bot_team::Update` at Live (needs the hostages created and the paths ready), so the hostage split follows that pattern (`tf_bot_team::HostageUpdate`, once per round, 0.5 s after Live).
2. **Hostage view fields.** `HostageView` also carries `height`, `wasMine`, `unreachable` and the bot's own knowledge fields (the contract listed fewer); `HostageSelfIn` is `{ sf, me, pos }` (the followers are counted from the views); `HostageOut` has `followers` instead of `group`.
3. **The call stand.** A bot walks to within 1.6 m (inside the 2 m close range) before it presses Use, so a call never depends on a roll; a hostage that does not follow after two close presses is taken as refusing this bot (the only thing a player could infer).
4. **Task ids.** No new `TaskId` (the enum has a `Count` other code relies on): the hostage roles use the existing `MoveToPosition` (Rescue, LeadOut) and `Camp` (GuardHostages) tasks, dispatched by role.
5. **Line of fire** is inside `FriendInLine` (one place for every fire decision) instead of only at the `FightStep` decision.
6. **Found in the evidence runs and fixed in this task** (each has a self-test case or a stage):
   - A leader first calls one more callable hostage within 8 m (`kCollectRange`, at most 2 followers: three or four hostages in one doorway blocked each other for good, P15cm.3b waits for a body that is itself waiting), so the hostages are led out in pairs (the design says "calls the hostages", plural).
   - The walk target is kept (23 % rule, and for the first 4 s whatever the distances) and a hostage a teammate works on counts 1.6 x farther, and each bot leaves the spawn at a random moment in the first 4 s: five bots chose the nearest hostage at the same instant, crowded the one spawn exit and their stuck reports closed the exits for the map.
   - The leader walks on to the middle of the rescue zone before it waits (a hostage 1.5 m behind a leader standing on the zone edge was outside the box and never rescued).
   - The lead's zone choice keeps its zone unless another is 20 % shorter, a search with no result never falls back to the straight line while a zone is chosen, and a walk back to a far follower plans its own route.
   - The line of fire has an aim margin (2 % of the distance, at most 24 u), runs 100 u past the target (a miss flies on) and includes the target's own end (a Rebel guard beside a hostage is not shot at): a first version without them killed hostages.
   - `HostageEntitiesFrame` keeps edict numbers and serials, never entity pointers (a hostage rescued later in the frame is freed at once by the engine: a crash in the first version).
   - A stuck report of a bot with a hostage within 96 u is not sent to the map's link ledger (a hostage body is not a bad link).
   - Evidence runs: the host sits on the Rebel side (`jointeam 1`) and is killed every 12 s; a Special Force host stood in the spawn doorway.
   - Each leader waits at his own spot of the rescue zone (45 % of its half width, at most 72 u from the middle, at an angle of his slot): two leaders on the same point blocked each other's followers for good (the hostage waits for a body that is itself waiting, P15cm.3b).
7. **Known limit, not fixed here (for the human, see `evidence.md`):** in natural play on `cs_office` and `cs_italy` the Special Force bots call and lead hostages but a whole group rarely reaches the zone: the P15cm.3b hostage follow code has no way out of a mutual wait (two hostages, or a hostage and a bot, each waiting for the other in a doorway; `TFHOSTAGE blocked ... action=wait`), cowards flee at every gunfight, and some waypoint links of the two maps are walked into pits. The rescue itself is shown by the `arm-rescue` stage (a position only: four hostages and one bot are put about 20 m from the zone, everything after that is the bots' own).
