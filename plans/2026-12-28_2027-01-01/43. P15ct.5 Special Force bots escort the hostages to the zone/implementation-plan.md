# P15ct.5 Special Force bots escort the hostages to the zone - implementation plan

Approved by the human ("I only care about the final result. Do it"): this plan is written, then implemented, tested, evidenced and merged in one go. Design: `architecture-design.md` (H89, H110-H112).
Branches: PrimeXT `tf/p15ct5-sf-escort` from `tf-base-463` (merged with `origin/master` before the last runs, next free tag), `hl` `features/p15ct5-sf-escort`. Worktree `D:\big-projects\hl-p15ct5`, own `dist`.

## Changes (PrimeXT, `game/primext`)

New:
- `game_shared/bot/tf_bot_escort.{h,cpp}`: the pure rules (`EscortRoles`, `DealEscorts`, `EscortAction`, `FlankerPace`, `AlongPolyline`, `PolylineLength`, `PointAlongPolyline`, `NeedsRescue`, `PickFetcher`, names).
- `server/bot/tf_bot_escort_run.cpp`: `CTfBot::HostageEscortStep` (escort ahead of the leader, a caller waiting for his group, the cover of a hostage running alone), `EscortFlankerStep`, `EscortCoverStep`, `LeadPathPoints`, `LeadFightMove` (H111), `FightWhileLeading`.

Changed:
- `game_shared/bot/tf_bot_hostage.{h,cpp}`: `HostageView::skip` (default false); `DecideHostageTask` never picks, calls or collects a skipped hostage. Every existing call is unchanged.
- `server/bot/tf_bot_flank_run.{h,cpp}`: `Objective::Escort`, `Role::Leader / Escort / Flanker`, `BuildEscort` (groups from `tf_bot_escort_routes`, the roles of `EscortRoles`, callers), `UpdateEscort` (every 0.5 s: leaders by followers, regroup, fetchers H112, covers H112, end `no-hostage`), the accessors `Escorting`, `GroupOfSlot`, `FlankRouteOf`, `LeaderOf`, `CallerFor`, `FetchFor`, `CoverFor`, the per-round `TFBOTFLANK stats` line (rescue share of the Special Force bot-seconds while a hostage needs rescue, in every hostage round, plan or not), test-build cvar `tf_dev_sf_old` (the "before": Special Force plays as before this task). No hold and no joint push in an escort plan. `Objective::Hostages` and the bomb retake are unchanged (the hostage routes only run with `tf_dev_rebel_old` / `tf_dev_sf_old`).
- `server/bot/tf_bot_hostage_run.cpp`: the plan gives its bots a role from the first live tick (no start spread); a caller sees only his group's hostages, a fetcher one, an escort or a flanker none; a hostage a Rebel leads can be called (it needs rescue); nobody hunts while the plan lives (`Hunt` becomes a Rescue role walked by `HostageEscortStep`); `m_leadStoppedAt` for the escorts; the new round resets.
- `server/bot/tf_bot_brain.cpp`: `FightStep` hands a leader with followers to `LeadFightMove` (shoots on the walk, at most 2 s stop within 15 m, never chases).
- `server/bot/tf_bot.h`: the members and accessors above; `GuardRole()` also true for a pushing flanker (it reuses the P15ct.1 leash: a flanker never chases a Rebel beyond the zone area).
- `server/npc/npc_hostage.h`: test-build `DevRaise` (the rescue-first stage puts a hostage into the escaping-alone state).

## Test cases

- `client/tf_bot_selftest.cpp` (`tf_bot_selftest`): new `TestEscortRoles` (bots 0-10 x groups 0-4 x routes 1-3: the sum, 0 bots, 1 bot, 5/1 -> 1/3/1, 5/3 -> 3/2/0, 10/1 -> 1/6/3, more groups than bots, groups 0; `DealEscorts`), `TestEscortAction` (3, 9, 12, 12.1 m, behind, stopped leader 6 / 4 / 5.9 m, NaN), `TestRescueFirst` (`NeedsRescue` for every control state; `PickFetcher`: same-group escort beats a nearer bot of another group, followers and dead skipped, ties by index, empty), `TestFlankerPace` (one route, 29.9 / 30.1 m, 0.5 vs 0.2, 0.35 vs 0.2, 20 s, unknown distance, NaN), `TestAlongPolyline` (second segment, before the start, past the end, off the line, n < 2, length, point along), `TestHostageSkip` (a skipped hostage is never a candidate).
- `server/bot/tf_bot_hostage_test.cpp`: new stages `tf_test_bot_hostage escort` (roles follow `EscortRoles`; within 60 s a leader has followers and an escort walked 6-12 m ahead of him) and `rescue-first` (part 1 H111 leader fights without leaving his route; part 2 H112 leader killed with no teammate within 10 m: a fetcher in 1 s, hostages led again; part 3 H112 a hostage escaping alone gets a cover escort within 5 m; part 4 H110 no bot off a rescue role for 60 s).
- `server/bot/tf_bot_flank_test.cpp` (`tf_test_bot_flank`), changed as the design says (approved with the answers): in a hostage round `check` checks the escort plan, `push` says "no push in an escort plan", `cam` and `arm-shots` gain `leader|escort|flanker`. The bomb-retake stages are unchanged.

## Existing tests touched

Only the flank stages named above (approved in the design). No self-test is changed or removed (`TestBotSplit*` has no hostage case to change).

## Database impact, environment variables

None. New test-build cvar: `tf_dev_sf_old`.

## Evidence (test build, `TF_LOADOUT_DIR` in the worktree `.tools`, `run.bat` 1600x900, `TF_NO_MOUSE=1`)

Self-tests; the staged checks on cs_office / cs_italy; natural 5 v 5 Default rounds on cs_office, cs_italy, cs_assault, cs_siege, before (`tf_dev_sf_old 1`) and after, counting calls, leads, rescues, round results, `refetch`, hand-overs and the rescue share; one Ghost round; screenshots; the real-build smoke run on the final merged source (`smoke-map.bat`, `logcheck --quiet`).

## As built (differences from the design and from this plan, added at the end)

- The plan, the fetchers and the covers live in `tf_bot_flank_run.cpp` as designed; the bots' walk is the new `server/bot/tf_bot_escort_run.cpp` (`HostageEscortStep`, `EscortFlankerStep`, `EscortCoverStep`, `LeadPathPoints`, `LeadFightMove`).
- **Who covers a hostage (H112):** a leader covers the hostages within 10 m of him while he has fewer than 4 followers and the hostage does not refuse him; a caller or fetcher with no follower yet covers his group for 15 s plus the straight distance / 100 u/s; but the nearest free bot of the group takes a hostage that it is more than 8 m nearer to than the caller (the escorts stand at the hostages while the caller walks 75 m on cs_italy). A caller with no follower may be sent for a hostage as the last choice (`PickFetcher` prefers a same-group escort or flanker).
- **Escorts before the leader has followers:** they stand on route 1 about 9 m from the group, the view along the route, so that they are ahead when he sets off (an escort that starts at the group can never overtake a leader who runs at the same speed). With followers they walk to the point 9 m ahead of the leader on his own path (`CTfBot::LeadPathPoints`); without a path of his own on the group's route 1.
- A hostage that a Rebel leads (or whose Special Force leader is gone) is callable by Special Force while the plan lives (the call takes it over, P15cq.3); a bot of the plan never hunts: with nothing to call it is an escort, a flanker, a caller who waits, or a cover bot (`HostageEscortStep`).
- A pushing flanker is `GuardRole()` (the P15ct.1 leash round the zone), so it never chases a Rebel beyond the zone area (H110).
- The per-round line `TFBOTFLANK stats` (rescue share, fetches, covers, hand-overs) is printed in every hostage round, plan or not (the "before" has it too).
- Test build only: `tf_dev_sf_old 1` (the old behaviour), `DevRaise` on the hostage, the accessors `EscortAheadU`, `LeadStopMaxS`, `LeadOffMaxU`, `LeadFightTicks`.
- Files changed outside the list above: `server/npc/npc_hostage.h` (`DevRaise`), `server/bot/tf_bot_brain.cpp` (`FightStep` hands a leader to `LeadFightMove`), `TACTICAL_FORCE.md` (new section), `CLAUDE.md` and the three agent blocks (one sentence). No FGD change (no weapon). No new setting for the player.
