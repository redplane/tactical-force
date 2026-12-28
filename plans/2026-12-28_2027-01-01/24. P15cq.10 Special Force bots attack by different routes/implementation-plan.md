# P15cq.10: Special Force bots attack by different routes: implementation plan

Approved by the human ("go ahead, I only care about the final result", 2026-12-29); implemented straight after this plan. Fork branch `tf/p15cq10-sf-routes` (from `tf-base-431`), hl branch `features/p15cq10-sf-routes`.

## Changes

Fork (`game/primext`):
- `game_shared/bot/tf_bot_flank.h/.cpp` (pure): `kMaxRoutes` 3, `kMaxSharedShare` 0.25, `PlanKind::Routes`, `PushWhy::AllInPlace` / `GroupDown`; new `SharedTailShare`, `RoutesDistinct`, `KeepRoute`
  (replaces `IsFlank`), `DealRoutes`, `AssignToRoutes`, `ShouldPushRoutes`; `TailLinks` gets an optional per-link length output; `DecideSplit( bots, routes )` (rows rewritten, H80).
  `TailsDistinct`, `AssignRoles`, `ShouldPush`, `HopIndices`, `HoldIndex`, the bomb rules are kept unchanged.
- `server/bot/tf_bot_flank_run.h/.cpp`: the plan holds up to 3 routes (search with every found route's links costing more, up to 5 searches, candidate kept by `KeepRoute` and `RoutesDistinct` against every kept route),
  the deal (`DealRoutes` + `AssignToRoutes` by the distance to each route's own first node), one hold spot and hop list per route (the hold node is a hop), `Role::Route` replaces `Flank` / `Distract`,
  the joint push (`ShouldPushRoutes`: a group is in place when all its living bots stood at the hold in the last 1.5 s; sticky), the bomb retake keeps H36 / H47 per route (a route that cannot arrive in time is dropped; one left -> straight in),
  `FlankStep` walks the bot's route (hold, then on to the route's end after the push), the log lines of D10.6, `tf_dev_bot_flank_draw` draws 3 colours.
- `server/bot/tf_bot_team.h/.cpp`: `SetRouteEntrances`: the Rebel guards' entrances of the objective hostage group come from the plan's real routes (the point 15 m before the group on each route) instead of the Special Force positions at the first live tick (P15cq.9 follow-up).
- `server/bot/tf_bot_flank_test.cpp`: the stage commands use routes (`cam route1|route2|route3`, `check` = the deal).
- `client/tf_bot_selftest.cpp`: `TestIsFlank` (now the keep rule) and `TestDecideSplit` rewritten (approved, H80); new `TestRoutesDistinct`, `TestDealRoutes`, `TestAssignToRoutes`, `TestShouldPushRoutes`.
- `TACTICAL_FORCE.md`: the flank paragraph.

hl: gitlink bump, `CLAUDE.md` and the three agents' wiring blocks (H52 text: "overridden for the route split"), this plan and the evidence.

## Tests

Self-test (`tf_bot_selftest`): keep rule (edge 2.5 x), distinct (25 % edge, both directions, empty, before-the-tail), split rows, deal (5/3, 2/3, 6/2, 1..12 x 1..3 invariant), assign (regret, counts, tie, negative), push (all in place, 20 s, group down, hard cap, order).
Live: natural 5 v 5 rounds on `cs_office` and `cs_italy` (and a third cs_ map), before (`tf-base-431`, the flank / waves plan) and after: distinct routes per round, bots per route, in place / push reason and times.
Existing tests touched: `TestIsFlank`, `TestDecideSplit` (approved H80).

## Database, environment, FGD

None.
