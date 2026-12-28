# P15cq.10: Special Force bots attack by different routes: architecture design

- **Task:** `24. P15cq.10 Special Force bots attack by different routes`; feature: the human's item 4; decision H68; extends H35 / H36
  (the P15cm.7 planner); overrides H52 for the route split only.
- **Depends on:** P15cq.9 (the evidence needs defended hostage rooms). Fork `tf/p15cq10-sf-routes`; hl `features/p15cq10-sf-routes`.

## Goal

The Special Force bots spread over up to three different routes to the hostage group (and to a planted bomb they retake), no route crowded,
and push in together.

## Findings

- `tf_bot_flank_run::Build` makes one plan per round: a main route (the bots' usual search, `kBaseLinkExtra`) and **one** second route found
  with the main route's links costing 4 x (`kUsedLinkFactor`); `IsFlank` needs the last 15 m tails to share **no** link and the second route
  at most 2.5 x longer; otherwise `Waves` on the main route. Flankers walk the second route in hops (`HopIndices`); distractors hold at
  `HoldIndex` on the main route; `ShouldPush` ends the hold. The P15cm.7 / H52 logs show mostly `waves` on the cs_ maps: the "no shared link in
  the tail" test fails where two corridors join a few metres before the room.
- `FlankStep` drives the bots; `tf_dev_bot_flank_draw` draws the routes (test build).

## Design

| # | Decision |
|---|---|
| D10.1 | **Up to 3 routes** (`tf_bot_flank::kMaxRoutes = 3`): route 1 is today's main route; route k+1 is searched with every link used by routes 1..k costing `kUsedLinkFactor` x (cumulative). A candidate route is kept when it is at most `kMaxDetour` (2.5) x route 1 and **distinct** from every kept route. |
| D10.2 | **Distinct** (relaxed, H68): `float SharedTailShare( const Link *a, int na, const float *lenA, const Link *b, int nb )` = the length of route a's last-15 m tail on links shared with route b's tail, divided by a's tail length; `bool RoutesDistinct( ... ) ` = both tails non-empty and the share <= `kMaxSharedShare` 0.25 in both directions. `TailsDistinct` (no shared link) stays as the strict case of it. |
| D10.3 | **Deal** (pure): `void DealRoutes( int bots, int routes, const float *routeLen, int *outCount )` spreads the bots so that every route gets at least one and the counts differ by at most 1 ("no route overcrowded"), the extra bots going to the shorter routes first. `void AssignToRoutes( const float ( *toStart )[kMaxRoutes], int bots, int routes, const int *count, unsigned char *outRoute )`: each bot to a route by the smallest added walk to that route's start, greedy by the largest regret, respecting the counts. With 1 bot: route 1. A bot leading hostages is never in the deal (as today). |
| D10.4 | **Plan kinds:** `PlanKind::Routes` (2 or 3 kept routes) replaces `Flank` for the hostage objective and the bomb retake; `Waves` stays when only route 1 exists; `None` for fewer than 2 bots. The bomb retake keeps H47: the plan uses only the routes whose walk passes `FlankArrivesInTime` (a route that is too slow is dropped; one left -> straight in). |
| D10.5 | **Walking and the joint push:** every group walks its route in hops (`HopIndices`) to its own hold node (`HoldIndex` on that route, at least 12 m from the objective, cover preferred). `ShouldPushRoutes( const float *holdAge, int routes, bool anyGroupDown, float planAge )`: push when every group with a living bot is at its hold, or 20 s after the **first** group arrived (`kPushTimeout`), or a group lost its last bot (`GroupDown`), or `kHardCap` 150 s. Then all push in together (today's push). |
| D10.6 | **Log:** `TFBOTFLANK plan id=%d kind=routes routes=%d len=%.0f/%.0f/%.0f shared=%.2f/%.2f deal=%d/%d/%d` and per bot `TFBOTFLANK role slot=%d route=%d`; the push reason as today. `tf_dev_bot_flank_draw` draws up to 3 routes in 3 colours. |
| D10.7 | **Not changed** (H52): the escort, the leader-lag rules, the call rules, `DecideHostageTask`. |

## Database / API / environment changes

None / none / none.

## Tests to define

- `client/tf_bot_selftest.cpp` new **`TestRoutesDistinct`**: identical tails -> not distinct; tails sharing 20 % / 30 % of the length ->
  distinct / not; shared only before the tail -> distinct; empty -> not; the share is computed both ways.
- New **`TestDealRoutes`**: 5 bots on 3 routes -> 2/2/1 (extra to the shorter); 2 bots on 3 routes -> only 2 routes used (each at least one,
  the third dropped) ; 6 on 2 -> 3/3; counts never differ by more than 1.
- New **`TestAssignToRoutes`**: bots nearer to a route's start go there; counts respected; ties to the lower index.
- New **`TestShouldPushRoutes`**: all held -> push; one group 20 s after the first arrival -> push; a group down -> push; nothing yet -> none;
  hard cap.
- **`TestIsFlank`** and **`TestDecideSplit`** (changed, approved H80): `IsFlank` replaced by the route keep rule (2.5 x and distinct);
  `DecideSplit` rows rewritten for `Routes` / `Waves` / `None`. `TestTailsDistinct` kept.
- Server stage `tf_bot_flank_test` extended: on `cs_office`, `cs_italy` and `cs_assault` (or the next cs_ map with a valid `.pwf`) with 5
  Special Force bots, log the routes found and the deal; at least 2 routes on each map where the navigation offers them, with screenshots of
  `tf_dev_bot_flank_draw`. Waypoints-win case shown (a map with a `.pwf`).
- Natural rounds: 10 rounds 5 v 5 on `cs_office` and `cs_italy`: the share of rounds with 2+ routes used, reported with the round results.
- **Existing tests that change (approved, H80):** `TestIsFlank`, `TestDecideSplit` (above).

## Files to create / change

- `game_shared/bot/tf_bot_flank.h/.cpp`, `server/bot/tf_bot_flank_run.h/.cpp` (route search, deal, per-route hold and push),
  `server/bot/tf_bot_flank_test.cpp`, `client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md` (the flank paragraph)

## Contract

```cpp
namespace tf_bot_flank {
constexpr int kMaxRoutes = 3;
constexpr float kMaxSharedShare = 0.25f;
enum class PlanKind : unsigned char { None = 0, Flank, Waves, Routes };	// Flank kept for the log names of older lines; new plans use Routes
float SharedTailShare( const Link *a, int na, const float *lenA, const Link *b, int nb );
bool RoutesDistinct( const Link *a, int na, const float *lenA, const Link *b, int nb, const float *lenB );
bool KeepRoute( float mainLen, float len, bool distinctFromAllKept );
void DealRoutes( int bots, int routes, const float *routeLen, int *outCount );
void AssignToRoutes( const float ( *toStart )[kMaxRoutes], int bots, int routes, const int *count, unsigned char *outRoute );
PushWhy ShouldPushRoutes( const float *holdAge, const bool *groupAlive, int routes, float planAge );
}
```

## Done when

The self-tests pass, the stage shows 2 or more routes dealt on the three maps (screenshots), the natural rounds report the spread, x64 builds
clean, the real-build smoke clean, `TACTICAL_FORCE.md` updated.
