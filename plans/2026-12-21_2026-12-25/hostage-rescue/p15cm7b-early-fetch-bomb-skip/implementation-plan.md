# P15cm.7b: early fetch and the bomb-flank skip: implementation plan

- **Task:** `p15cm7b-early-fetch-bomb-skip` (F15cm.7, after P15cm.7, hl PR #456, fork `tf-base-401`). **Authority:** the human, 2026-12-27 ("Do it, I only care about the final result"), decisions **H46** and **H47** (`../proposal.md` section 8, added in this task). No approval gate: plan, implement, test, merge.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cm7b-early-fetch-bomb-skip` from `tf-base-401`, then tag `tf-base-402` after the merge; `hl` `features/p15cm7b-early-fetch-bomb-skip` bumps the `game/primext` gitlink and carries this folder and `proposal.md`.
- **Environment:** own worktree, fork cloned standalone inside it, own `dist\x64` (copied from a previous agent's worktree, then rebuilt), `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, test build for rounds and self-tests, real build for the smoke run.

## The problem (from the P15cm.7 evidence)

Natural 5 v 5 bot play, `cs_office` and `cs_italy`, 5:00 rounds: 0 rescue wins before and after P15cm.7 (elimination fights near the hostage rooms decide the round before the 9000 to 13500 u escort can finish). Bomb retakes: before 10 planted / 5 defused, after 15 planted / 5 defused: the 45 s bomb clock pushes everybody in after 14 to 22 s, before a flanker arrives.

## Change 1 (H46): the early fetch

**What the bots do today.** Every Special Force bot goes for the nearest hostage by path (`DecideHostageTask`, unchanged) but leaves the spawn up to 4 s late (`kStartSpreadS`), P15cm.7 makes a flank / distract plan about 1 s after the round goes live (distractors then stop at the last cover for up to 20 s, flankers walk a longer second route in hops), and a bot fights every enemy it sees (a hostage walk has a lower desire than `FightEnemy`).

**What changes (design decisions of this task).**
1. **Who goes: every Special Force bot** (the team spreads over the hostages by the existing claim rule; a lone bot or a few survivors are not held back). There is no separate "fetch party": a party would only take bots from the plan that already exists and the number that wins the room is not known; the measured outcome (rescue wins, deaths) is what the evidence reports.
2. **When: from the moment the round goes live**, with no start spread (`FetchStartDelayMax( true )` = 0), while the early fetch is **open**: `tf_bot::EarlyFetchOpen( liveAge, roomHeld )` = the round is younger than `kEarlyFetchWindow` (45 s) and no Special Force bot has seen a Rebel in a hostage room.
3. **Route: the bots' usual search** (the nearest hostage by path, the hostage's own call and lead rules), no second route and no hold. A bot that sees an enemy **farther than 800 u** (`kFightFirstDist`) and was not hit in the last second **keeps walking** (the move task gets `kCarryRunDesire` 88, above `FightEnemy` 85, exactly as the leader of P15cm.7 and the bomb carrier: `tf_bot::EarlyRunPast`); a near enemy or a hit is still fought.
4. **The P15cm.7 planner is for the room the Rebels already hold:** `tf_bot_flank_server::Frame` makes no plan for a hostage round until `RoomHeldNow()` is true: a living Special Force bot sees a living Rebel within 12 m (`kRoomHeldRadius`) of a group of living hostages (`tf_bot::RebelHoldsRoom`, flat distance to the group centres of `GroupHostages`). The plan is then made once, for the bots that do not already lead hostages (`SfBots( ..., skipLeaders )`), exactly as P15cm.7 (flank when the second route is distinct, else waves). The early fetch (no spread, run-past) ends at the same moment or after 45 s, whichever is first; if no Rebel is ever seen in a room there is no plan at all (nothing to flank).
5. Log lines (both builds): `TFBOTFLANK early-fetch start round=N window=45`, `TFBOTFLANK early-fetch held by=<bot> rebel=<slot>`, `TFBOTFLANK early-fetch end why=held|window age=`.

**Not changed:** `DecideHostageTask`, the trait chances, the coward flee rule, the hostage follow behaviour, H37 (Rebels fire through hostages, Special Force holds fire), the win rule, the Rebel guards.

## Change 2 (H47): the bomb flank only when it is not too slow

`tf_bot_flank::FlankArrivesInTime( bombLeft, flankTravel, holdTravel, defuseTime )` = `DefuseFeasible( bombLeft, flankTravel x 1.3 + holdTravel + 5 s, defuseTime )` (1.3 = a flanker walks longer than the straight run; `holdTravel` = the walk of the bot at the hold spot, 12 m x the push's 1.4 factor / run speed = 4.5 s: the bomb-clock push ends the hold when that bot could just defuse, so the flankers must arrive before it). In `Build` for the planted bomb, when the plan would be a flank and the rule fails, **no plan is made**: `TFBOTFLANK skip objective=bomb why=flank-too-slow left= flank= hold=`, and every bot goes straight to the P15o defuse. Waves (no second route) and the old `bomb-time` skip are unchanged. The P15o defuser rules and `DefuseFeasible` are untouched. With a 45 s bomb a flank is made only when the second route is shorter than about 2700 u (18 s).

## Change 3 (H48, added 2026-12-27): the Rebel weapon ban in a hostage round

The human added it to this task. **Rule:** `game_shared/tf_hostage_ban.h` `RebelMayCarry( WeaponClass )`, an allow-list by registry class: pistol (the secondaries), shotgun, sub machine gun, melee, shield (plus the C4 and the dev tool, which are not guns); every other class (rifle, marksman rifle, sniper rifle, every grenade, a class added later) is banned. **Applied** through the mode hook the as_ VIP ban uses: `CHostageMode::WeaponBanned` (Rebels only; also true when a Ghost match's own rule says so), which already feeds `tf_vip_server::ApplyBan` (the spawn loadout loses the banned items, the rest is kept, no swap, log `TFLOADOUT hostage-ban`), `CGameRules::CanHavePlayerItem` (pick-up from the ground, a weaponbox, the armoury is refused, log `TFLOADOUT hostage-ban refused`), the bots' primary pool and pick-up targets (`tf_vip_server::Banned`). Bots get no grenade (`GiveRoundGrenades`: both grenades banned = nothing given and nothing wanted). `give` and the test commands are not touched. SP and MP use the same mode object. Special Force and every other mode are unchanged. A Ghost match on a cs_ map is also a hostage round: its Rebels lose the flashbang they carried (the human: no grenades of any kind).

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_hostage.{h,cpp}` | `kEarlyFetchWindow`, `kRoomHeldRadius`, `EarlyFetchOpen`, `FetchStartDelayMax`, `EarlyRunPast`, `RebelHoldsRoom` (pure) |
| `game_shared/bot/tf_bot_flank.{h,cpp}` | `kFlankTravelSlack`, `FlankArrivesInTime` (pure) |
| `server/bot/tf_bot_flank_run.{h,cpp}` | early-fetch state (`liveAt`, `held`), `RoomHeldNow`, no hostage plan until held, `SfBots( skipLeaders )`, the bomb `flank-too-slow` skip, `EarlyFetchOpen( round, age )`, `kPushWalkFactor` (the literal 1.4 of the bomb push, named) |
| `server/bot/tf_bot_hostage_run.cpp` | no start spread while the early fetch is open; run-past desire for the Rescue role |
| `client/tf_bot_selftest.cpp` | `TestEarlyFetch`, `TestFlankArrivesInTime` |
| `game_shared/tf_hostage_ban.h` (new), `server/gamerules/tf_hostage_mode.cpp`, `server/tf_vip_server.cpp`, `server/bot/tf_bot_grenade_run.cpp` | H48: the rule, the mode hook, the log wording by mode, no bot grenades |
| `server/tf_vip_test.cpp`, `server/bot/tf_bot_flank_test.cpp` | test build only: `tf_test_vip banspawn <client#> <primary token>` (live H48 check), the evidence cvar `tf_dev_bot_early_fetch` (2 the product, 1 without the run-past, 0 = P15cm.7 behaviour) |
| `client/tf_hostage_selftest.cpp` | `TestHostageBan` (every registry weapon) |
| `TACTICAL_FORCE.md` | the early fetch, the bomb skip, the Rebel ban |

`hl`: gitlink bump, this folder, `proposal.md` (H46, H47). No FGD, weapon, loadout, data file, database, environment variable or `tf_version.h` change.

## Test cases

`tf_bot_selftest`: `TestEarlyFetch` (window edges 0 / 44.99 / 45 / negative, a seen Rebel closes it, start delay 0 vs `kStartSpreadS`, run-past at 800 / 800.1 u, none seen, hit 0.99 / 1.0 s, closed; room held at 472 / 473 u, height ignored, second group, midway, no group, null), `TestHostageBan` (the allow-list classes, every registry weapon against its class and the named weapons of the design, the class count pinned), `TestFlankArrivesInTime` (both sides of the 33.5 s edge, 45 s bomb 10 s vs 20 s vs 26 s flank, 0 s and 8 s left, always stricter than `FlankFitsBomb`, the hold walk counts). **Existing tests touched: none.** All existing self-tests are run unchanged: `tf_bot`, `tf_bomb`, `tf_hostage`, `tf_nav`, `tf_navmesh` (`TestNavSourcePriority`), `tf_mode`, `tf_npc`, `tf_ghost`, `tf_zombie`, `tf_killmark`, `tf_create_server`.

## Evidence

Natural play as P15cm.7 (listen server, 10 bots, the host a Rebel killed every 12 s, the 5:00 default, `evidence/run_rounds.sh`, several instances in parallel): **before = `tf-base-401`** (a test build copied to `.tools/before`) and **after**, `cs_office` and `cs_italy` (at least 15 completed rounds per map per build, several runs), and the bomb retake on `de_` maps (planted, defused); the new log lines; screenshots (looked at) and a natural rescue if one happens; self-tests; the real-build smoke run (`scripts\smoke-map.bat`, logcheck).

## Deviations

Recorded in `evidence.md` and the PR.
