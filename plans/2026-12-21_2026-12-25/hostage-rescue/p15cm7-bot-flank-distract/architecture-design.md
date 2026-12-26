# P15cm.7: Special Force bots flank and distract: architecture design

- **Task:** `p15cm7-bot-flank-distract`, feature F15cm.7. **Depends on:** P15cm.6.
- **Status:** ready. Fork branch `tf/p15cm7-bot-flank-distract` (after P15cm.6 is merged).

## Goal

A team-level plan for the Special Force bots toward one objective: a main route and, when the map has one, a second route that reaches the
objective from another side; flankers take it, distractors press the main route and hold, everybody pushes in together; with no second side,
two waves. Used for the hostage group in hostage rescue and for the planted bomb's site in bomb defuse.

## Decisions applied

H35 (the plan, the split 1/3 to 1/2, the push on arrival or after 20 s, two waves), H36 (bomb defuse: SF retake of a planted site), the
waypoints-win rule (P15cb).

## Database changes / API changes / Environment variables

- Database: none. HTTP API: none. Wire: none. Environment variables: none.
- **Console (test build only):** `tf_test_bot_flank <stage>`; `tf_dev_bot_flank_draw 0|1` (draws the two routes, test build debug drawing).

## Contract

### `game_shared/bot/tf_bot_flank.{h,cpp}` (new, pure)

```cpp
namespace tf_bot_flank
{
constexpr float kTailLength = 15.0f * 39.37f;		// H35: the last 15 m of each route
constexpr float kUsedLinkFactor = 4.0f;			// a link of the main route costs 4 x its length in the second search
constexpr float kMaxDetour = 2.5f;			// the second route longer than 2.5 x the main one is not a flank
constexpr float kFlankShareMin = 1.0f / 3.0f, kFlankShareMax = 0.5f;
constexpr float kArriveDist = 10.0f * 39.37f;		// the flankers are in place within 10 m of the objective
constexpr float kPushTimeout = 20.0f;			// H35
constexpr float kWaveGap = 4.0f;			// the second wave leaves 4 s after the first
constexpr float kHoldBefore = 12.0f * 39.37f;		// distractors hold at the last cover at least 12 m before the objective
constexpr float kFlankExtraTimeBomb = 5.0f;		// bomb: the flank must still leave this margin after DefuseFeasible

struct Link { int from, to; };				// undirected: (a,b) == (b,a)
// the links of the last kTailLength of a route given as node floor points and node ids (the objective end)
int TailLinks( const int *nodes, const float (*points)[3], int n, Link *out, int cap );
bool TailsDistinct( const Link *a, int na, const Link *b, int nb );	// no shared undirected link
bool IsFlank( bool found, float mainLen, float secondLen, bool tailsDistinct );	// found && tailsDistinct && secondLen <= kMaxDetour * mainLen

enum class PlanKind : unsigned char { None = 0, Flank, Waves };
struct Split { PlanKind kind; int flankers; int distractors; };
// bots < 2 -> None (one bot goes straight); flank -> flankers = clamp( round( bots * ( kFlankShareMin + roll * ( kFlankShareMax - kFlankShareMin ))), 1, bots - 1 ); else Waves (first wave ceil( bots / 2 ))
Split DecideSplit( int bots, bool flank, float roll );
// which bots flank: the ones whose path to the second route's start is shortest relative to the main route's start (ranked); out = 1 for a flanker
void AssignRoles( const float *toSecond, const float *toMain, int bots, int flankers, unsigned char *outFlanker );

enum class PushWhy : unsigned char { None = 0, Arrived, Timeout, FlankerDown, EnemyAtObjective };
// flankers alive and none within kArriveDist and planAge < kPushTimeout -> None; else the first reason that holds
PushWhy ShouldPush( float planAge, int flankersPlanned, int flankersAlive, float nearestFlankerToObjective, bool flankerFightingAtObjective );
// bomb defuse (H36): the flank is used only when DefuseFeasible( bombLeft, flankTravel + kFlankExtraTimeBomb, defuseTime )
bool FlankFitsBomb( float bombLeft, float flankTravel, float defuseTime );
const char *PlanKindName( PlanKind k );	// "none", "flank", "waves"
const char *PushWhyName( PushWhy w );	// "", "arrived", "timeout", "flanker-down", "enemy-at-objective"
}
```

### Server

- `server/bot/tf_bot_flank_run.{h,cpp}` (new): one team plan for Special Force (`tf_bot_flank_server::Plan`): objective point, main route,
  second route, split, per-bot role (Flank / Distract / Wave1 / Wave2), plan time, push state.
  - **Routes:** `tf_nav::FindPath` on the active navigation graph (`tf_nav_world`: waypoints when a valid `.pwf` exists, else the mesh; P15cb)
    from the node nearest the team's centre to the node nearest the objective, `kAbilityPlayerLike`. The second route uses an `ILinkCost` whose
    `ExtraCost( from, slot )` adds `( kUsedLinkFactor - 1 ) x link length` for every link of the main route (`UsedLinksCost`, built from the main
    path). `TailLinks` / `TailsDistinct` / `IsFlank` decide.
  - **When planned:** hostage rescue: at the start of the Live round toward the hostage group the SF bots chose (P15cm.6), and again when that group
    changes; bomb defuse: when the bomb is planted and its site is known to the SF bots (the existing mission facts), if `FlankFitsBomb`; else no
    plan (the P15o defuse behaviour unchanged).
  - **Per bot (`CTfBot`):** a flanker walks the second route (its own path follows the plan's node list, then the usual path to the objective); a
    distractor walks the main route and holds at the hold spot (the last node of the main route at least `kHoldBefore` from the objective that the
    cover board (`server/bot/tf_bot_cover_board.h`) marks as cover, else that node), facing the objective, fighting what it sees; on push everybody goes to the objective (the
    hostage task or the defuse role takes over); waves: Wave2 waits `kWaveGap` at its start. An enemy in view always wins (the normal fight).
  - Logs (both builds): `TFBOTFLANK plan objective=<hostages|bomb> kind=<k> bots=<n> flankers=<f> main=<len> second=<len> distinct=<0|1>`,
    `TFBOTFLANK role slot=<s> role=<r>`, `TFBOTFLANK push why=<w> age=<t>`.
- `server/bot/tf_bot_manager.cpp`: creates / drops the plan (round start, objective change, round end).
- `server/bot/tf_bot_hostage_run.cpp` (P15cm.6): GoTo uses the plan's role when one exists.
- `server/bot/tf_bot_mission_run.cpp`: the SF retake (bomb planted) uses the plan's role before the defuse / cover roles take over at the site; the
  defuser choice and `DefuseFeasible` are unchanged.

## Files to create / change (fork)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_flank.{h,cpp}` | new |
| `server/bot/tf_bot_flank_run.{h,cpp}` (new), `server/bot/tf_bot.h`, `server/bot/tf_bot_manager.cpp`, `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_mission_run.cpp` | as above |
| `server/bot/tf_bot_flank_test.cpp` (new) | `tf_test_bot_flank` |
| `client/tf_bot_selftest.cpp` | tests below |
| `TACTICAL_FORCE.md` | the flank / distract plan |

## Tests to define

`client/tf_bot_selftest.cpp`:
- `TestFlankTail`: a straight route of 30 m -> only the links of the last 15 m; a route shorter than 15 m -> all links; undirected equality.
- `TestFlankDistinct`: shared last link -> false; shared links only before the tail -> true; empty tail -> false.
- `TestIsFlank`: not found; 2.5x vs 2.51x the main length; tails shared.
- `TestDecideSplit`: bots 0, 1 -> None; 2 with flank -> 1 / 1; 5 with roll 0 -> 2 / 3, roll 1 -> 3 / 2 (rounding to nearest); 6 -> 2..3; no flank ->
  Waves with ceil( n / 2 ) first.
- `TestAssignRoles`: the ranked choice and ties to the lower index.
- `TestShouldPush`: each reason and its order; None before 20 s with flankers away; 393.6 / 393.8 u.
- `TestFlankFitsBomb`: with the `DefuseFeasible` margin plus 5 s, both sides of the edge.

**Server stages** `tf_test_bot_flank`: `plan-italy` (cs_italy, 5 SF bots, objective a hostage group: the plan line with kind flank or waves and
the role lines), `push` (a forced timeout and a forced arrival: the push lines), `bomb` (de_dust2, a planted dev bomb with time: plan kind;
with 8 s left: no plan), `mesh` (`tf_dev_navmesh_ignore_pwf 1` on a map with a `.pwf`, test build only: the plan is made on the mesh too).

**Existing tests that must change:** none. `TestNavSourcePriority` and the P15o mission tests must keep passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch)

`cs_italy` (hostages) and `de_dust2` (planted bomb), 5 v 5 bots: the `TFBOTFLANK` lines over at least 5 rounds each, two screenshots per map of the
two groups on different routes (spectator or `tf_dev_bot_flank_draw`), round results; the waypoints-win line (`TFNAV source=waypoints`) in the
same runs. Real-build smoke with bots.

## Done when

Both builds compile, the tests and stages pass, the evidence is recorded, the fork PR is merged and tagged, the hl gitlink PR merged.
