# 70. P15cx.2 Special Force bots - rescuers and attackers - architecture design

- **Task:** folder 70, P15cx.2, feature F51. Decisions H135-H140, H149-H154 (`hostage-rescue-p15cx/proposal.md` section 5b; why the bots
  stay at the hostage spawn: section 3b).
- **Depends on:** none (parallel with 69). **Needed by:** 71 (the route set, the long halls), 72, 73.
- **Status:** ready. Q23 answered by the human 2027-01-01 (H158, verbatim: "calculate multiple routes, depends on the experience in the
  past, pick the best ones (at least 1) for the current route"; "About the rest, I approve").
- **Conventions followed:** `CLAUDE.md` (fork workflow, test build for evidence, `TF...` logs in both builds, `#ifdef TF_DEV_TESTS` for test
  code, bots multiplayer only), the existing bot layout (pure rules in `game_shared/bot/*.h` checked by `client/tf_bot_selftest.cpp`, server
  code in `server/bot/*`, the plan in `server/bot/tf_bot_flank_run.cpp`, the routes in `server/bot/tf_bot_escort_routes.cpp` and
  `server/bot/tf_bot_routes.cpp`, plan chat in `server/bot/tf_bot_chat_server.*` and `data/bots/chat.json`).

## Goal

In a hostage round, 1 or 2 Special Force players rescue (fetch, call, lead) and every other Special Force bot attacks along the escort routes,
hunts the Rebels, marks routes clear or unsafe for the rescuer (and tells human teammates), with long rifles down the long halls in Default,
so no Special Force bot stays at the hostage spawn.

## Why more routes needed a rule change, and H158

The cs_italy route logs of P15cq.10 (`24. P15cq.10 .../evidence/n10_italy-TFBOTFLANK.txt`) reject every second route as `distinct=0` (the
last 15 m into the zone shared), all within 2.5x route 1, so the 4x detour alone gives cs_italy nothing. **H158 (human):** compute several
candidate routes and, from past experience, pick the best one or more (at least 1) for the round. Design (section 2a): the hostage-round search
measures distinctness without each route's first and last 15 m and keeps up to **5 candidates** per hostage group; a per-map record of how
each route fared (`maps/<map>.tfroutes`) scores them; the plan uses the best 1-3 with some exploration so an untried route gets tried.

## Database changes

No database. One generated per-map data file, `maps/<map>.tfroutes` (section 2a), written by the server in the game folder like
`maps/<map>.tfclimb` / `.tfdanger` (never committed: `*.tfroutes` added to the hl `.gitignore`).

## API changes

None (no network message, no user message). One new bot chat plan event (a team chat line through the existing `tf_chat_server::BotSay`).

## Environment variables

None. Test-build cvar kept: `tf_dev_sf_old` (1 = the P15ct.5 plan exactly: escort roles, 2.5x routes, today's distinctness, the normal
weapon roll; this is the "before" of AC1 on the same build). New test-build cvar `tf_dev_sf_draw` is **not** added: `tf_dev_bot_flank_draw`
already draws the plan's routes; it is extended to draw the route state colours (clear green, half-clear yellow, unsafe red).

## Design

### 1. Pure rules (`game_shared/bot/tf_bot_escort.{h,cpp}`, compiled into both DLLs)

The P15ct.5 functions (`EscortRoles`, `DealEscorts`, `EscortAction`, `FlankerPace`, `PickFetcher`, `NeedsRescue`) stay: `tf_dev_sf_old 1`
still uses them, so their self-tests stay unchanged.

```cpp
namespace tf_bot_escort
{
// ---- H135, H136: rescuers and attackers ----
constexpr int kLargeTeamFrom = 5;				// 5 or more living Special Force players -> 2 rescuers
int RescuersWanted( int sfPlayersAlive );			// <= 0 -> 0; 1-4 -> 1; >= 5 -> 2
struct RescueSplit { int botRescuers; int attackers; };
// players = living Special Force (bots + humans), humanLeaders = humans leading at least one hostage now, bots = living Special Force bots.
// botRescuers = clamp( RescuersWanted( players ) - humanLeaders, 0, bots ); a lone bot (players == 1) is the rescuer; with players >= 2 at least one
// player is not a rescuer: when every player would rescue, one bot fewer rescues (a human never counts as an attacker of the bots' plan, but he is free).
// attackers = bots - botRescuers
RescueSplit RescueRoles( int sfPlayersAlive, int humanLeaders, int sfBots );
// the bot rescuers dealt over the hostage groups: the group with the most living hostages first (ties to the lower index), one rescuer per group while
// rescuers last, then every extra rescuer to the largest group (H136); a group left without a rescuer is taken by a rescuer when his group is done
int DealRescuers( const int *livingPerGroup, int groups, int rescuers, int *outPerGroup );

// ---- H137: the attacker ----
constexpr float kChaseOffRouteU = 15.0f * kUnitsPerMeter;	// an attacker may chase this far off its route
constexpr float kAheadOfRescuerU = 15.0f * kUnitsPerMeter;	// on the way back toward the zone an attacker keeps at least this far ahead of the rescuer
constexpr float kRescuerAtZoneU = 10.0f * kUnitsPerMeter;	// the rescuer with followers this near the zone frees the zone holders
enum class AttackPhase : unsigned char { Sweep = 0, SweepBack, HoldZone, Hunt };
struct AttackIn
{
	bool hostagesNeedRescue;	// some living hostage is not yet rescued and not dead
	bool routeEndIsZone;		// the end this attacker walks toward is the zone end
	bool reachedEnd;		// within kClearEndU of that end
	float rescuerToZoneU;		// the nearest rescuer with followers, path distance to the zone (< 0 none)
	float aheadOfRescuerU;		// path distance ahead of that rescuer along the route (< 0 unknown)
};
// no hostage needs rescue -> Hunt; Sweep until the far end; at a hostage end -> SweepBack (toward the zone, never closer than kAheadOfRescuerU to the rescuer: Hold the walk);
// at the zone end -> HoldZone until rescuerToZoneU <= kRescuerAtZoneU, then Hunt
AttackPhase AttackerPhase( const AttackIn &in, AttackPhase previous );
bool ChaseAllowed( float offRouteU, AttackPhase p );		// Hunt: always; else offRouteU <= kChaseOffRouteU
const char *AttackPhaseName( AttackPhase p );			// "sweep" "sweep-back" "hold-zone" "hunt"; "" out of range

// ---- H149: the route board ----
constexpr float kClearEndU = 10.0f * kUnitsPerMeter, kWatchRadiusU = 15.0f * kUnitsPerMeter, kClearQuietS = 10.0f;
enum class RouteState : unsigned char { Unknown = 0, HalfClear, Clear, Unsafe };
struct RouteFacts { bool reachedZoneEnd; bool reachedMiddle; float sinceRebelNearS; };	// reached = some living attacker came within kClearEndU (ever this round); sinceRebelNearS = since a Rebel was seen or heard by a Special Force bot within kWatchRadiusU of the route (1e9 never)
// Unsafe when sinceRebelNearS < kClearQuietS; else Clear when reachedZoneEnd; else HalfClear when reachedMiddle (the half nearest the hostages); else Unknown
RouteState RouteStateFor( const RouteFacts &f );
const char *RouteStateName( RouteState s );			// "unknown" "half-clear" "clear" "unsafe"
// ---- H138: the rescuer's route ----
constexpr float kRescuerWaitMaxS = 20.0f;
struct RouteChoiceIn { int n; const RouteState *state; const float *lenU; const int *attackersAlive; float waitedS; };
// the shortest Clear route, else the shortest HalfClear route, else -1 (wait in cover) while waitedS < kRescuerWaitMaxS, else the route with the most living attackers (ties: shorter)
int PickRescueRoute( const RouteChoiceIn &in );
// while leading: on a HalfClear route the rescuer does not pass its middle until it is Clear (that wait counts in waitedS); at a junction (a node where another route
// of the group branches) with his route Unsafe and another Clear or HalfClear, he switches
bool RescuerSwitches( RouteState mine, RouteState other, bool atJunction );
float DistToPolyline( const float ( *pts )[3], int n, const float p[3] );	// 3D distance to the nearest segment; 1e30 for n < 1

// ---- H153, H154: long halls and long rifles (Default only) ----
constexpr float kLongHallU = 40.0f * kUnitsPerMeter;		// H153 (human: "At least 40m")
constexpr float kHallStraightU = 60.0f;				// every route point of the stretch within this of the line between its ends
constexpr float kHallHoldMaxS = 8.0f;
bool StraightStretch( const float ( *pts )[3], int from, int to, float maxDevU );	// every point between within maxDevU of the segment pts[from]-pts[to]
bool IsLongHall( float clearLineU );				// >= kLongHallU
int LongRifleAttackers( int attackers );			// attackers >= 2 ? max( 1, attackers / 3 ) : 0
enum class HallMove : unsigned char { Walk = 0, Hold, Leave };
// a long-rifle attacker at the near end of a hall: Hold (scoped) while heldS < kHallHoldMaxS and no other attacker has reached the far end; then Leave (walk to the far end); not at a near end: Walk.
// A rescuer never asks (the caller does not call it for a rescuer with followers)
HallMove LongRifleHallMove( bool atNearEnd, float heldS, bool otherAtFarEnd );
// may this hostage round give role weapons: Default game play (not Ghost), a long hall on a route of the plan, not the old mode
bool RoleWeaponsApply( bool ghostMatch, bool anyLongHall, bool oldMode );
}
```

### 2. Routes (`server/bot/tf_bot_routes.{h,cpp}`, `server/bot/tf_bot_escort_routes.{h,cpp}`, `game_shared/bot/tf_bot_flank.{h,cpp}`)

- `tf_bot_flank::KeepRoute( mainLen, len, distinct )` gains a `float maxDetour` argument (`kMaxDetour` 2.5 for the bomb retake and the old
  mode); new `constexpr float kHostageMaxDetour = 4.0f` (H151).
- `tf_bot_routes::Find(...)` gains `const FindOptions &opt` with `float maxDetour`, `int attempts` (today 5; hostage escort 8: more
  candidates are tried before giving up, "look for more") `bool trimBothEnds` (H158: distinctness on the route without its first and
  last `kTailLength`; `tf_bot_flank::RoutesDistinctMiddle(...)` added beside `RoutesDistinct`) and `int maxKeep` (3 today; 5 for the
  escort candidates: `RouteSet` arrays sized `tf_bot_flank::kMaxCandidates = 5`).
- `tf_bot_escort_routes::Frame` passes `{ kHostageMaxDetour, 10, true, 5 }` (10 attempts) unless `tf_dev_sf_old 1`. The bomb retake call keeps
  `{ kMaxDetour, 5, false, 3 }`. Log per group: `TFBOTFLANK escort-routes group=%d routes=%d found=%d rejected=%d detour=%.1f trim=%d len=...`.
- **Long halls** (once per map load, cached by the route geometry; recomputed only when the routes change): new
  `int tf_bot_escort_routes::Halls( int group, int route, Hall *out, int cap )` with `struct Hall { int from, to; float lenU; Vector nearEnd, farEnd; }`:
  for each route point i, the farthest j with `StraightStretch( pts, i, j, kHallStraightU )` and a clear `UTIL_TraceLine` (ignore_monsters)
  between pts[i] + 48 u and pts[j] + 48 u; kept when `IsLongHall`. Both directions are halls (the near end is the end an attacker reaches
  first in its sweep direction). Log `TFBOTFLANK hall group=%d route=%d len=%.1f from=(...) to=(...)`.

### 2a. Route experience (H158; pure `game_shared/bot/tf_bot_route_learn.{h,cpp}`, server `server/bot/tf_bot_route_learn_server.{h,cpp}`)

**Where the record lives:** one file per map, `maps/<map>.tfroutes`, kept across map loads and restarts, in the same file pattern as
`tf_bot_learn` / `tf_nav_learn` (header: the BSP name, size and hash, the navigation source (waypoints or mesh) and its hash, a version, a
checksum; anything unexpected or a changed map / navigation discards the file and starts empty; at most 256 KiB). Loaded at map start,
written at every round end (and at map end). Generated, never committed. Records fade with a half-life of one hour of play and each
record's weight is capped at 20 rounds (the `tf_bot_learn` numbers), so an old map edit or old bot behaviour does not decide for ever.

**Route identity:** a record is keyed by the hostage group's start cell (128 u grid of the group centre), the zone index and the route's
**middle cells** (the 128 u cells of every 4th route node without the first and last 15 m, at most 32). A new round's candidate matches a
record when the group and zone match and `CellOverlap >= 0.7` (the share of its middle cells in the record's); else it is new.

```cpp
namespace tf_bot_route_learn
{
constexpr int kMaxCells = 32, kFileVersion = 1;
constexpr float kHalfLifeS = 3600.0f, kWeightCap = 20.0f, kMatchOverlap = 0.7f;
constexpr float kExplore = 0.35f;		// the exploration weight (UCB)
constexpr float kDeathPenalty = 0.05f, kDeathPenaltyCap = 0.3f;	// per Special Force death on the route per round used
constexpr float kKeepWithin = 0.15f;		// routes scoring within this of the best are used too (at most 3)
struct Record { float used; float led; float rescued; float lost; float sfDeaths; float rebelContacts; };	// faded counts (round-weights)
// the expected share of led hostages that arrive: ( rescued + 1 ) / ( rescued + lost + 2 ), minus kDeathPenalty x sfDeaths / max( used, 1 ), capped at kDeathPenaltyCap
float Value( const Record &r );
// Value + kExplore x sqrt( ln( totalUsed + 1 ) / ( used + 1 ) ): a route never used gets the largest bonus, so it is tried early
float Score( const Record &r, float totalUsedOfGroup );
// the routes to use this round: the best Score, plus every route within kKeepWithin of it, at most maxUse (3), always at least 1 when n >= 1; ties: shorter; returns the count
int PickActive( const float *score, const float *lenU, int n, int maxUse, int *outIdx );
float CellOverlap( const int *a, int na, const int *b, int nb );
void Fade( Record &r, float elapsedPlayS );	// half-life fade, then the weight cap on `used`
}
```

**What is recorded per round** (server, from the logs' facts): `used` +1 for each active route; `led` +1 per hostage a rescuer led onto it
(the route his lead followed); `rescued` +1 per such hostage that reached the zone (a run-ahead from it counts); `lost` +1 per such hostage
killed while on it; `sfDeaths` +1 per Special Force death within 15 m of it; `rebelContacts` +1 per first Rebel sighting near it (kept for the
logs and for task 71's ambush weighting, not in `Value`). Logs: `TFBOTFLANK route-learn load map=%s records=%d|new why=` /
`... save records=%d` and per candidate `TFBOTFLANK route-cand group=%d idx=%d len=%.1f rec=%d used=%.1f value=%.2f score=%.2f active=%d`.

**How the plan uses it:** `PickActive` gives the active routes of each group (at least 1); the attackers are dealt over the active routes
only; the route board covers the active routes; the rescuer's choice (`PickRescueRoute`) is among the active routes: the clear route with the
best `Value` (within 0.05: the shorter), then half-clear the same way, then the 20 s rule. The candidate list (up to 5) stays available to task
71 (Rebel ambushes, weighted by `used`). `tf_dev_sf_old 1` ignores the record (no read, no write). Test build: `tf_dev_route_learn_reset`
(empty the record of this map) for evidence.

### 3. The plan (`server/bot/tf_bot_flank_run.{h,cpp}`)

- `Role` gains `Rescuer` and `Attacker` (appended). `BuildEscort` becomes the rescue plan unless `OldMode()`:
  1. count living Special Force players, humans leading a hostage now (`tf_hostage_server` control `LedBySf` with a human leader), bots;
     `RescueRoles`; `DealRescuers` over the groups with a route (order as today: most hostages, then nearest);
  2. the bot rescuers are the bots nearest (path) to their group's hostages; every other bot is an attacker;
  3. attackers dealt over the routes of the rescued groups with `tf_bot_flank::DealRoutes` / `AssignToRoutes` (at least one per route, H137);
     the sweep direction of each attacker is from the route end nearer to it toward the other end;
  4. `RoleWeaponsApply` -> `LongRifleAttackers` of them (one per route with a hall first) get the long-rifle role weapon (section 5);
  5. log `TFBOTH roles rescuers=%d attackers=%d humans-leading=%d players=%d long-rifles=%d` and per bot
     `TFBOTH role slot=%d role=rescuer|attacker group=%d route=%d dir=to-zone|to-hostages`.
- `UpdateEscort` (2 Hz) in the new mode:
  - **re-count** human leaders: a human who starts leading turns the bot rescuer of that group with no followers into an attacker; a human who
    stops (and no bot rescuer is left for a group) makes the nearest attacker a rescuer (`TFBOTH roles ... why=human-lead|human-stopped`);
  - **dead rescuer**: 2 s after a bot rescuer's death the nearest living attacker (straight line to the rescuer's group) becomes rescuer
    (`TFBOTH rescuer-replace dead=%d new=%d after=2.0`); a mid-round joiner is an attacker;
  - **no re-fetch by non-rescuers** (H136): the P15ct.5 fetcher naming runs only over rescuers (a rescuer's own group first, then a group
    with no rescuer);
  - **route board**: for every route of the plan, `RouteFacts` from the attackers' positions (`reachedMiddle`, `reachedZoneEnd`, latched for
    the round) and from every living Special Force bot's memory (`m_mem` entries of Rebels, source Seen or Heard, newer than 10 s, within
    `kWatchRadiusU` of the route polyline); `RouteStateFor`; a change logs `TFBOTFLANK route id=%d group=%d state=%s why=%s` (why:
    `zone-end`, `middle`, `rebel-seen`, `rebel-heard`, `quiet`) and calls the hint (section 4);
  - every hostage done (rescued or dead) or no hostage left to fetch -> every bot `AttackPhase::Hunt` (`TFBOTH roles all-hunt`).
- New accessors: `bool Rescuing( void )` (the new plan holds), `RouteState RouteStateOf( int group, int route )`,
  `int AttackRouteOf( int slot )`, `bool SweepToZone( int slot )`, `bool IsRescuer( int slot )`, `bool LongRifle( int slot )`,
  `int HallsOf( int slot, Hall *out, int cap )`.
- **Measure of H148** (both modes, so it gives the before and the after): at Live + 30 s, one line per living Special Force bot
  `TFBOTFLANK at30 slot=%d role=%s dist-hostage-spawn=%.1f` (straight distance to the nearest hostage group's start centre) and a summary
  `TFBOTFLANK at30 round=%d near=%d of=%d near-non-rescuer=%d` (near = within 15 m). `near-non-rescuer=0` is the AC10 pass.

### 4. The hint to human teammates (H150)

- New plan event `tf_bot_chat::Event::PlanRouteClear` (appended before `Count`; JSON group `"route-clear"` in the `"plans"` object of
  `content/tactical-force/data/bots/chat.json`, 4-5 lines such as `"Route {place} is clear. Bring them through."`).
- When a route turns Clear or HalfClear (or a Clear route turns Unsafe: `"Route {place} is hot. Use another way."`, group
  `"route-hot"`, event `PlanRouteHot`), the attacker on that route nearest to its end calls `tf_bot_chat_server::Plan( bot, e, d )` with
  `d.place` = the route name. One line per route state change; the existing gates apply (setting On / Team plans, 20 s per bot, 4 per team per
  minute); the line goes to the bot's team only (`Channel::Team`), so a Rebel never gets it. With `tf_bot_chat off` nothing is sent.
- **Route names:** the maps carry no place names (the landmarks of P15co.6 are bomb sites, hostages and spawns), so the name is by side:
  pure `const char *tf_bot_escort::RouteSide( const float groupCentre[3], const float zonePoint[3], const float routeMid[3], int routes )`:
  one route -> `"the main way"`; else the side of the route's middle point from the straight line group -> zone, seen from the group:
  `"on the left"` / `"through the middle"` (within 4 m of the line) / `"on the right"`.

### 5. Role weapons (H152; `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot.h`)

- Refactor `CTfBot::GiveRolledPrimary` into the roll plus `CTfBot::GivePrimaryById( CBasePlayer *pl, int weaponId, const char *why )`
  (the removal of the old primary without a drop, the give, the bot's full reserve, the log), behaviour unchanged for the roll.
- New `CTfBot::GiveRolePrimary( CBasePlayer *pl, bool longRifle )`: called once by the plan at its first live tick (and for a replacement
  attacker never: weapons change only at the plan start); long rifle -> a uniform pick from the installed primaries of registry class
  `SniperRifle` or `MarksmanRifle` (AWP, Scout, AR-10, Dragunov, AUG A3); else a pick from class `Rifle`. Skipped (normal roll kept) when
  `RoleWeaponsApply` is false (Ghost match: no sniper / marksman for Special Force there, P15cu.4; no long hall; old mode), on a melee-only
  map, or for the VIP. Log `TFBOT loadout slot=%d role-primary=%s role=attacker long=%d why=long-hall|rifle`.
- Rescuers keep their rolled primary.

### 6. The walks (`server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_escort_run.cpp`, `server/bot/tf_bot.h`)

- `HostageMissionStep` (Special Force): when `Rescuing()`:
  - a **rescuer** uses today's `DecideHostageTask` (GoTo, Call, LeadOut, Return) restricted to his group(s); before `LeadOut` he asks
    `PickRescueRoute` (his group's routes, the board, his wait); -1 -> hold in cover within 10 m of his followers (`tf_bot_cover`, the camp
    task), log `TFBOTH rescuer-wait slot=%d waited=%.1f`; the lead follows the chosen route's points (the hostage links, H44) instead of the
    plain shortest path (`TFBOTH rescuer-route slot=%d route=%d state=%s why=shortest-clear|half-clear|waited|switched`); the H111 leader
    rules and the 6 s straggler wait are unchanged; a rescuer never stops at a long hall;
  - an **attacker** gets `Role::Hunt`-like freedom: new `Role::Attack` (appended to `tf_bot::Role`) with a new step
    `CTfBot::AttackStep( CBasePlayer *pl, float dt )` (in a new file `server/bot/tf_bot_attack_run.cpp`): walks its route in its direction at a
    run (hops as `FlankStep` does), `AttackerPhase` each 0.1 s, fights through the normal task stack (FightEnemy wins over the walk) with
    `ChaseAllowed` limiting a chase (the existing guard leash code, `GuardLeashMove`, reused with the route instead of a centre), holds the zone
    entrances (`tf_bot_escort_routes::ZoneEntrances`, a post per attacker, never inside the zone box: `PointOutsideZone`), then hunts; a
    long-rifle attacker runs `LongRifleHallMove` at each hall's near end (zoom by the existing `ZoomWant` rule, crouch by P15cf.5); logs
    `TFBOTH attack slot=%d route=%d phase=%s along=%.1f`, `TFBOTH hall slot=%d action=hold|leave held=%.1f`;
  - the P15ct.5 rule "nobody hunts while a hostage needs rescue" (`planOn && o.task == Hunt -> Role::Rescue`) applies only in the old mode.
- The hold-fire rule for hostages (`HoldsFireFor`, `PickClearAimPoint`, side step) and the frag-near-hostage rule apply to attackers and
  rescuers alike (unchanged code paths).
- Ghost match: the same plan (H140), no role weapons.

### 7. Edge cases (from the description, refined)

- One Special Force player alive: `RescueRoles( 1, 0, 1 )` -> he rescues (no attacker). Two players, one human not leading: the bot rescues,
  the human is free.
- Only humans lead: `botRescuers = 0`, all bots attack.
- More rescuers than groups: the extra one goes with the largest group (`DealRescuers`); he leads the stragglers of that group.
- One route after the search (a map with one way): attackers of that route are split in two waves 4 s apart (the
  existing wave rule); the rescuer leads when it is Clear / HalfClear or after 20 s.
- No route from a group to any zone (cs_assault): no route board for that group; its attackers hunt; the rescuer leads by the hostage graph
  as today; `TFBOTFLANK skip objective=zone why=no-hostage-route group=%d` once.
- Every hostage rescued or dead: all hunt.

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`** (new functions, registered with the escort tests):
- `TestRescueRoles`: `RescuersWanted` 0 -> 0, 1-4 -> 1, 5-32 -> 2; `RescueRoles` for players 1..10 x humanLeaders 0..2 x bots: at least one
  non-rescuer with players >= 2, a lone bot rescues, human leaders lower the bot count, never negative, never more than bots.
- `TestDealRescuers`: one per group by size, extras to the largest, ties to the lower index, fewer rescuers than groups.
- `TestAttackerPhase`: Sweep -> HoldZone at the zone end -> Hunt when the rescuer is within 10 m; hostage end -> SweepBack with the 15 m
  keep-ahead; no hostage needs rescue -> Hunt from every phase; `ChaseAllowed` 15 m edge, Hunt unlimited; names.
- `TestRouteState`: Unsafe inside 10 s (edge 9.99 / 10.0), Clear, HalfClear, Unknown, Unsafe wins over Clear; names.
- `TestPickRescueRoute`: shortest Clear first, HalfClear when no Clear, -1 while waiting < 20 s, at 20 s the most attackers (ties shorter);
  `RescuerSwitches` truth table; `DistToPolyline` on a segment, a corner and n = 0.
- `TestLongHall`: `StraightStretch` straight / bent at 59 / 61 u; `IsLongHall` 39.99 / 40 m; `LongRifleAttackers` 0, 1 -> 0, 2..5 -> 1,
  6 -> 2, 9 -> 3; `LongRifleHallMove` hold, leave at 8 s, leave when another reached the far end; `RoleWeaponsApply` truth table (Ghost false).
- `TestHostageDetour`: `KeepRoute` with 2.5 (bomb) and 4.0 (hostage) at the edges; `RoutesDistinctMiddle` (shared first / last 15 m allowed, a shared middle over 25 % refused).
- `TestRouteLearn` (new): `Value` with no data 0.5, after 4 rescued / 0 lost, after 0 / 4, the death penalty and its cap; `Score` gives an
  unused route the largest bonus; `PickActive` at least 1, the within-0.15 rule, at most 3, ties shorter; `CellOverlap` 0, 0.7 edge, 1;
  `Fade` half-life and the cap. A file round-trip test in the server stage below (load, corrupt checksum discarded, changed BSP hash discarded).
- `TestRouteSide`: one route -> main way; left / middle (4 m) / right.
- Chat: the existing chat-file test gains the `route-clear` and `route-hot` groups (each with at least 3 lines, `{place}` present).

**Server test-build stages** (`tf_test_bot_hostage`, `server/bot/tf_bot_hostage_test.cpp`; `tf_test_bot_flank`, `server/bot/tf_bot_flank_test.cpp`):
- `roles` (new): 5 v 5 bots -> 1 rescuer at 4 players, 2 at 5; a host joining Special Force and leading a hostage (scripted Use) lowers the
  bot rescuers; killing a bot rescuer gives a replacement within 2.5 s.
- `attack-sweep` (new): an attacker walks its route to the zone end, holds the entrances, hunts when the rescuer arrives; a parked Rebel 20 m
  off the route is not chased beyond 15 m.
- `route-board` (new): a Rebel parked 10 m from route 2 -> `state=unsafe why=rebel-seen`; removed and 10 s later -> clear; the rescuer picks
  the clear route and switches at a junction when his route turns unsafe.
- `rescuer-wait` (new): every route unsafe -> the rescuer waits in cover and leaves after 20 s on the route with most attackers.
- `long-hall` (new, Default, cs_italy): halls listed; long-rifle attackers given AWP / Scout / AR-10 / Dragunov / AUG A3; one holds at a
  near end up to 8 s then leaves; Ghost: no role weapon.
- `route-learn` (new): cs_italy: the candidates (more than 1 with the trimmed rule), a seeded record (one route with 4 rescued, one with 4
  lost) makes the first active and drops the second unless within 0.15; an unused route is activated by the exploration bonus; the file is
  written at round end and reloaded after `changelevel` to the same map; a corrupt file is discarded (`why=checksum`).
- `hint` (new): the host on Special Force receives the `route-clear` team line; the host on the Rebels does not; `tf_bot_chat off` -> none.
- The P15ct.5 escort stages (`escort`, `refetch`, `flank-push` and their `tf_bot_flank_test` checks) run with `tf_dev_sf_old 1` and stay as
  they are.

**Existing tests that must change:** none of the P15ct.5 pure tests (`TestEscortRoles`, `TestEscortAction`, the NeedsRescue checks) change,
because the old mode keeps those functions; the escort stages are pinned to `tf_dev_sf_old 1` (a setting line added to the stage, approved
with the section 6 list on 2027-01-01). The route-search test of `tf_bot_flank_test.cpp` gains the detour argument.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx2-sf-rescuers-attackers`)

- `game_shared/bot/tf_bot_escort.h`, `game_shared/bot/tf_bot_escort.cpp`
- `game_shared/bot/tf_bot_flank.h`, `game_shared/bot/tf_bot_flank.cpp` (`KeepRoute` detour, `RoutesDistinctMiddle`)
- `game_shared/bot/tf_bot_types.h` (`Role::Attack`)
- `game_shared/bot/tf_bot_chat.h`, `game_shared/bot/tf_bot_chat.cpp` (two plan events)
- `server/bot/tf_bot_routes.h`, `server/bot/tf_bot_routes.cpp`
- new `game_shared/bot/tf_bot_route_learn.h`, `game_shared/bot/tf_bot_route_learn.cpp`, new `server/bot/tf_bot_route_learn_server.h`,
  `server/bot/tf_bot_route_learn_server.cpp` (CMake lists)
- `server/bot/tf_bot_escort_routes.h`, `server/bot/tf_bot_escort_routes.cpp` (options, halls)
- `server/bot/tf_bot_flank_run.h`, `server/bot/tf_bot_flank_run.cpp` (the rescue plan, board, at30, accessors, draw colours)
- `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_escort_run.cpp`, new `server/bot/tf_bot_attack_run.cpp` (add to the server
  CMake source list), `server/bot/tf_bot.h`, `server/bot/tf_bot_brain.cpp` (the Attack role in the task stack)
- `server/bot/tf_bot_loadout_run.cpp` (`GivePrimaryById`, `GiveRolePrimary`)
- `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`, `server/bot/tf_bot_flank_test.cpp`
- hl repo: `content/tactical-force/data/bots/chat.json` (groups `route-clear`, `route-hot`), `.gitignore` (`*.tfroutes`), evidence folder,
  gitlink PR.

## Evidence

Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture. **AC1 before** = the same build with
`tf_dev_sf_old 1` on cs_italy_cz and cs_italy, Default, 9 bots + host as spectator, about 3 rounds each (`TFBOTFLANK at30`, roles,
`refetch`, fights near the hostage spawn from `TFBOTH death dist=`, routes, halls). **AC13 after** = the same with `tf_dev_sf_old 0`.
AC11: one Ghost run on cs_italy (about 3 rounds). Stages above on cs_office and cs_italy. The route record starts empty (`tf_dev_route_learn_reset` before the before / after runs) and carries over the rounds of a run; the
report lists per map the candidates, the active routes per round and the record after the last round. AC10 is the one target (`near-non-rescuer=0` at
Live + 30 s on cs_italy_cz and cs_italy). Natural counts are observations (H52). Note: Rebel bots are still the P15cv.5 holders / hunters in
this task's evidence (task 71 changes them).

## Done when

The client self-tests pass, the stages pass on cs_office and cs_italy, AC10 holds on cs_italy_cz and cs_italy (or the failure is reported
with numbers), the x64 test and real builds succeed, the PrimeXT PR is merged and tagged, the hl PR (chat.json, gitlink) is merged.
