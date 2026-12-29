# P15ct.4 Rebel bots hold the rescue zone and hunt the escort - architecture design

- **Task:** 42, P15ct.4, feature F25 (section P15ct of `features.md`).
- **Depends on:** 41 (P15ct.3, the Rebels start near the zone) and 39 (P15ct.1, R4: a guard shoots while it walks back; this task reuses `GuardLeashMove`). Branch from the `tf-base-N` that holds both.
- **Approved:** by the human 2026-12-29: Q7, Q8 = H87, H88 (defaults). Overrides H37 / H64 (every Rebel bot guards a hostage group), H65 / H78's cap (hunters only during a rescue, at most half), H79 (any guard fetches a stray) and the H63 hold-fire geometry; who is protected (H63 itself) is unchanged. Design source: `hostage-rescue-p15ct/proposal.md` D4 and D6 R5.
- **Code read:** PrimeXT `tf-base-445` (worktree `D:\big-projects\hl-p15cs6`): `server/bot/tf_bot_team.{h,cpp}` (`HostageUpdate`, `ComputeEntrances`, the board), `server/bot/tf_bot_hostage_run.cpp` (`HostageMissionStep`, `HunterDecide`, `HostageHunterStep`, `GuardStrayMove`, `GuardLeashStep`, `PickGuardPost`), `game_shared/bot/tf_bot_hostage.{h,cpp}`, `game_shared/bot/tf_bot_types.h` (`Role`), `server/bot/tf_bot_flank_run.cpp` (`UsedCost`, the route search of `Build`), `game_shared/bot/tf_bot_flank.h`, `server/bot/tf_bot_perception.cpp` (`HostageInLine`, `FriendInLine`), `server/bot/tf_bot_brain.cpp` (`FightStep`, the side step), `game_shared/bot/tf_bot_aim.h` (`BotAimConeDeg`), `server/tf_hostage_server.h` (`MarkZoneGoals`, `HostageLinkCost`, `ZonePoint`), `server/bot/tf_bot_hostage_test.cpp`.
- **Scope:** multiplayer only (bots, hostage round). Human Rebels are unchanged.
- **Branches:** PrimeXT `tf/p15ct4-rebel-zone-defence`; `hl` `features/p15ct4-rebel-zone-defence`.

## Goal

In a hostage round with hostages, half of the Rebel bots (rounded up, at least one per zone) hold the rescue zones from cover and the others go out along the escort routes to ambush and then chase the Special Force escort, and every bot's hostage hold-fire check uses the point it really aims at and its real aim cone.

## Database changes

None.

## API changes

None (no HTTP API, no wire message change).

## Environment variables

None.

## Design

### 1. The escort routes (shared with task 43)

The route search of `tf_bot_flank_run.cpp` `Build` is extracted, unchanged in behaviour, so the bomb retake, the escort routes and the plan of task 43 use one finder.

- **New** `server/bot/tf_bot_routes.{h,cpp}` (server, globbed `bot/*.cpp`):

```cpp
namespace tf_bot_routes
{
// the per-link cost of the next route: base (may be null) + kBaseLinkExtra + kUsedLinkFactor x length for every kept or tried route that used the link (moved from tf_bot_flank_run.cpp UsedCost)
class RouteCost : public tf_nav::ILinkCost { public: RouteCost( const tf_nav::Graph &g, const tf_nav::ILinkCost *base ); void AddRoute( const tf_nav::Path &p ); bool Allowed( int from, int slot ) const override; float ExtraCost( int from, int slot ) const override; };
struct RouteSet { tf_nav::Path *path[tf_bot_flank::kMaxRoutes]; int n; float len[tf_bot_flank::kMaxRoutes]; float shared[tf_bot_flank::kMaxRoutes]; int found, rejected; void Free( void ); };
enum class Result : unsigned char { Found = 0, Busy, NoRoute };
// up to kMaxRoutes distinct routes from `from` to one node `to` (goal == nullptr) or to any node flagged in `goal`; route 1 = the plain search; the next ones on RouteCost; kept by tf_bot_flank::KeepRoute / RoutesDistinct on the last 15 m (H68 rules)
Result Find( int from, int to, const unsigned char *goal, tf_nav::AbilityMask mask, const tf_nav::ILinkCost *base, int dangerTeam, float now, RouteSet &out );
}
```

  `tf_bot_flank_run.cpp` `Build` calls `Find( from, to, nullptr, tf_bot_nav::kMask, nullptr, team, now, set )` (the bomb retake and, until task 43, the old hostage objective): the same routes and logs as today.
- **New** `server/bot/tf_bot_escort_routes.{h,cpp}`:

```cpp
namespace tf_bot_escort_routes
{
constexpr int kMaxGroups = tf_bot::kMaxHostageGroups;
void Reset( int round );			// a new round (tf_bot_team::ResetBoard)
void Frame( const tf_bot::MissionFacts &f );	// a Live hostage round: once per round, retried every 0.5 s while the search budget is busy
bool Ready( void );
int Groups( void );				// the hostage groups (round-start positions, tf_bot::GroupHostages)
int ZoneOf( int group );			// the nearest rescue zone the group's route 1 reaches, -1 none
int RouteCount( int group );			// 0 .. 3
int RoutePoints( int group, int route, float ( *out )[3], int cap );	// the route's node floor points, from the hostages to the zone
float RouteLength( int group, int route );
int ZoneEntrances( int zone, float ( *out )[3], int cap );	// the merged entrances of a zone (the escort routes 15 m before it)
int RoutesReaching( int zone );			// the routes (all groups) that end in that zone
}
```

  For each hostage group: `from` = the hostage-graph node nearest its centre (`tf_bot_nav::NodeNearPoint`, 300 u); goal = `tf_hostage_server::MarkZoneGoals` (stage deep, then inside, then approach, as the leader's search in `HostageLeadStep`); `Find( from, -1, goal, tf_hostage_rules::kAbilityHostage, tf_hostage_server::HostageLinkCost(), SpecialForce, now, set )`, so the escort routes are the ways a hostage can really walk (no ladder, no `kNodeNoHostage` unless relaxed, H51 / H53). `ZoneOf` is the zone of route 1's last node. A zone's entrances: `tf_bot::EntranceOfRoute( points, n, kEntranceAhead (15 m), e )` on each route (it already measures from the far end toward the polyline's last point, which is now the zone) merged by `AddEntrance` (6 m). Logs (both builds): `TFBOTH routes group=<g> zone=<z> routes=<n> len=<m/m/m> found=<n> rejected=<n>`; `TFBOTH routes group=<g> none why=<no-node|no-zone-goal|no-path>`.

### 2. The split (replaces P15cq.9's "every Rebel bot guards a hostage group")

Pure additions to `game_shared/bot/tf_bot_hostage.{h,cpp}`:

```cpp
constexpr float kAmbushMinU = 15.0f * kHostageUnitsPerMeter, kAmbushMaxU = 30.0f * kHostageUnitsPerMeter;	// H87: a hunter's ambush 15-30 m out from the hostages
int ZoneHolderCount( int rebelBots, int zones );	// H87: n <= 0 -> 0; else max( ceil( n / 2 ), min( zones, n )); one bot holds
int DealZones( const int *routesPerZone, int zones, int holders, int *outPerZone );	// every zone one holder first (the zone with the most routes first, ties to the lower index) while holders last, then the zone with the most routes per holder; returns the holders dealt
int AmbushIndex( const float ( *pts )[3], const unsigned char *isCover, int n );	// the index of a route point (hostages -> zone) at path distance kAmbushMinU..kAmbushMaxU from the hostage end: the cover / camp point nearest 22.5 m, else the point nearest 22.5 m; a route shorter than 15 m -> its last point; -1 for an empty route
int HunterRoute( int hunterRank, int routes );		// route 1 first, then route 2 ...: hunterRank % routes (0 when routes <= 0)
inline bool IsHostageRole( Role r );			// adds HoldZone
```

`game_shared/bot/tf_bot_types.h`: `Role::HoldZone` appended to the enum (after `HuntRescue`); `RoleName` gets `"hold-zone"`.

`server/bot/tf_bot_team.cpp` `HostageUpdate` (the hostage-round branch), when the round has hostages and escort routes are ready (else wait; a map whose escort routes found nothing still splits, with the zones' centres as posts and hunters going straight to the hostage groups):

- **Once per round** (the first live tick after `tf_bot_escort_routes::Ready()`): n = the living non-ghost Rebel bots; `holders = ZoneHolderCount( n, zones )`; `DealZones( RoutesReaching per zone, zones, holders, count )`; the bots nearest each zone (path or straight distance) become its holders, the rest hunters, each with `HunterRoute( rank, routes of the group nearest to it )` over the escort routes of the hostage groups (the group with the most living hostages first). Board fields: `g.holdZone[33]` (-1 none), `g.hunter[33]`, `g.huntGroup[33]`, `g.huntRoute[33]` (the existing `g.huntLeader[33]` stays). One line: `TFBOTH zone-split rebels=<n> holders=<h> hunters=<k> zones=<z>`. The split is **not re-made** in the round (a killed holder or hunter leaves a gap, edge case of the description). A bot that joins mid-round takes the role with fewer living bots (holder when equal), logged `TFBOTH zone-split join slot= role=`.
- **Every 0.5 s:** the leaders of Special Force-led hostages (as today: `Control::LedBySf`, `ControlLeaderOf`); hunters are dealt over the leaders with `tf_bot::DealGuards( hostagesPerLeader, leaders, hunters, perLeader )` (the same rule: every leader one first, then the leader with the most hostages per hunter), the nearest hunters to each leader first; `g.huntLeader[idx]` set or cleared. The P15cq.9 45 s hunt timeout and cooldown and the "never the last guard of a group" rule do not apply to a hunter (holders never chase a leader). When no hostage is led, every hunter's `huntLeader` is 0 (it goes back to its ambush).
- Accessors in `server/bot/tf_bot_team.h`: `int HostageHoldZone( int idx );` (-1 none), `bool HostageHunter( int idx );`, `int HostageHuntRoute( int idx, int &group );`, and the existing `HostageHunt( idx )` (the leader chased, 0 none). `HostageGuardGroup` and `EntranceCount` / `Entrance` stay for `tf_dev_rebel_old` only.
- **Not in a hostage round with hostages, or a ghost Rebel:** unchanged (Ghost bots keep the Ghost brain, `tf_ghost_server::IsGhost`; a map with no hostage has no groups and the Rebel bots behave as today).

### 3. The holder (`Role::HoldZone`)

`server/bot/tf_bot_hostage_run.cpp` `HostageMissionStep`, Rebel branch: `HostageHoldZone( m_index ) >= 0` -> `Role::HoldZone` (log `TFBOTH role slot= role=hold-zone zone=`):

- The guard area is the zone: `m_guardCentre` = `tf_hostage_server::ZonePoint( zone )`. `PickGuardPost` and the leash code take the area as parameters (`struct GuardArea { Vector centre; float watch[kMaxEntrances][3]; int nWatch; };`, filled from `tf_bot_escort_routes::ZoneEntrances`): a node within `kGuardRadius` (15 m) of the zone that sees one of its entrances, the holders of one zone watching different entrances by rank, camp and cover nodes preferred (the P15cq.9 rule with the zone as the centre). Log `TFBOTH holdzone slot=<n> zone=<z> post=<node>`.
- It camps at the post (`TaskId::Camp`), fights from it, chases a seen enemy at most 8 m beyond its area (`LeashAllowsChase` round the zone: 15 + 8 = 23 m) and, when the leash refuses, walks back **firing** (`GuardLeashMove`, task 39 R4).
- It never fetches a stray (H88): the H79 block is not run for `HoldZone`.

### 4. The hunter (`Role::HuntRescue`, extended)

- `HostageHunter( m_index )` -> `Role::HuntRescue` with a phase: `enum class HuntPhase : unsigned char { Ambush = 0, Chase };` (pure, in `tf_bot_hostage.h`, with `HuntPhase HunterPhaseFor( int leaderChased );` = Chase when > 0) and `HuntPhaseName`.
- **Ambush** (no hostage led): the hunter walks to the ambush point of its route (`AmbushIndex` on `tf_bot_escort_routes::RoutePoints`, cover flags from `tf_bot_map::NodeFlags`) and holds there (`Camp`), watching up the route toward the hostages; it fights Special Force wherever it sees them, **no leash**. Log `TFBOTH ambush slot=<n> route=<r> at=<node> group=<g>`.
- **Chase** (a hostage led by Special Force): today's `HunterDecide` / `HostageHunterStep` (the leader's server-known position, the bot exemption) and `HunterPick` (H78: the last living hostage with none rescued, or a hostage within 5 m of a zone while the leader cannot be shot, else the leader), unchanged.
- **Strays (H88):** only a hunter in the Ambush phase with no enemy Seen for `kStrayQuietS` (3 s) takes a Lost or Escaping-alone hostage home, within its area (the ambush point, 15 m) plus `kStrayReach` (20 m), Use at 2 m: the existing H79 block and `GuardStrayMove`, moved from the guard branch to this one.
- No route for its group (`RouteCount == 0`): the hunter walks to the hostage group's centre and ambushes from cover within 15 m of it.

### 5. R5 - the hostage line of fire with the real aim point and cone

Who is protected is unchanged (`HoldsFireFor`: a Special Force shooter holds for every hostage, a Rebel for every hostage not led by Special Force, H63). The geometry changes:

- Pure additions to `tf_bot_hostage.{h,cpp}`:

```cpp
constexpr float kHostageSidestepAfter = 0.3f;		// s a shot is held before the side step (was the teammate rule's 0.8)
constexpr float kHostageSidestepDist = 128.0f;		// u (was 64)
// the capsule growth of a shot of that length with the bot's real cone (half angle, degrees): distance x tan( cone ), at most kHostageAimMarginMax x 2
float HostageAimMargin( float distToTarget, float coneDeg );
// the first of nPoints aim points (head, chest, left shoulder, right shoulder, in the bot's preferred order) whose line from the muzzle to the point - and on past the point by kHostageBeyondTarget only inside the cone - clears every protected hostage's capsule; -1 when none is clear
int PickClearAimPoint( const float muzzle[3], const float ( *points )[3], int nPoints, float coneDeg, const float ( *hostageFeet )[3], const float *hostageHeights, int nh, int *blockingHostage = nullptr );
```

  `HostageInLineOfFire` keeps its signature; the "past the target" part becomes a separate segment tested with the radius at that distance (inside the cone), not the whole capsule of `dist + 100`.
- `server/bot/tf_bot_perception.{h,cpp}`: new `int HostageClearAimPoint( CBasePlayer *shooter, const Vector *points, int n, float coneDeg );` (the protected hostages of `HoldsFireFor`, then `PickClearAimPoint`; -1 = every point blocked, and `HostageHoldFor` latches the blocking hostage for the log); `HostageInLine` stays as the wrapper for the other callers (retreat, ammo, ghost: one point, the cone of the shooter's difficulty) and uses `HostageAimMargin` instead of `AimMargin`.
- `FightStep` (`server/bot/tf_bot_brain.cpp`): in a hostage round, before the fire decision, the candidate points are built from the target (head = chest + 18 u, chest, each shoulder = chest + 10 u sideways and + 8 u up), ordered with the bot's current choice (`m_headAim`) first, the cone = `BotAimConeDeg( BotAimAccuracy( d, weapon, timeOnTarget ), targetCrouched )`; the chosen point replaces `point` for the look and the shot; when every point is blocked `in.friendInLine` is true (`TFBOTH holdfire` as today) and the side step starts after `kHostageSidestepAfter` and may go `kHostageSidestepDist` (the existing side-step code takes the two values from the reason: teammate 0.8 s / 64 u, hostage 0.3 s / 128 u). `FriendInLine` keeps the teammate capsule unchanged.

### Interim note for task 43

After this task the Special Force bots still run P15cm.6's `DecideHostageTask` (call, lead out to the nearest zone), which already works from their new start beside the hostages; the P15cq.10 plan "routes to the hostages" becomes trivial (they stand at the objective) and is replaced by the escort plan in task 43.

## Tests to define

- `client/tf_bot_selftest.cpp`:
  - **`TestZoneHolderCount` (new):** n 0..32 x zones 1..4: 0 for n <= 0; one bot holds (n 1 -> 1); n 2 zones 1 -> 1 holder 1 hunter; n 5 zones 1 -> 3 / 2; n 3 zones 4 -> 3 holders 0 hunters; holders never above n; holders >= ceil( n / 2 ); zones <= 0 (a map with no rescue zone) gives ceil( n / 2 ) with no per-zone minimum.
  - **`TestDealZones` (new):** every zone one holder first, the zone with more routes first; then the most routes per holder; a zone with 0 routes still gets one while holders last; fewer holders than zones -> one each in route order; null table / 0 zones / 0 holders -> 0 dealt.
  - **`TestAmbushIndex` (new):** a 60 m straight route -> the point nearest 22.5 m; a cover point at 18 m preferred over a plain point at 22.5 m; a cover point at 31 m ignored; a 10 m route -> its last point; empty -> -1. `HunterRoute` rank modulo routes; `HunterPhaseFor`.
  - **`TestHostageLineAimPoint` (new):** a hostage beside the chest line but clear of the head line -> head chosen; head and chest blocked, a shoulder clear -> that shoulder; all blocked -> -1 and the blocking hostage index; a hostage 80 u past the target inside the cone blocks, outside the cone does not; `HostageAimMargin` grows with distance and cone and is capped; NaN cone counts as 0.
  - **Changed (confirmed by the human with the answers, 2026-12-29): `TestHostageLineOfFire`**: the cases built on `AimMargin` (2 % of the distance, the 100 u capsule past the target) are rewritten for `HostageAimMargin` and the cone-limited past-target segment; the `HoldsFireFor` / `RebelProtects` cases are unchanged. The `HostageGuardCount` / `DealGuards` / `LeashAllowsChase` / `HuntersFor` cases (P15cq.9 block near line 6021) stay (the functions remain for `tf_dev_rebel_old` and `DealGuards` is reused for the hunters).
- `server/bot/tf_bot_hostage_test.cpp` (`tf_test_bot_hostage`, test build):
  - **New `holdzone`:** after the split, ok when the `zone-split` numbers follow `ZoneHolderCount`, every holder stands within 15 m of its zone and every zone has a holder while there are holders; prints holders per zone and the post nodes.
  - **New `hunt-ambush`:** ok when every hunter reached its ambush point (15-30 m from the hostages along its route) within 40 s of the live start, or is fighting.
  - **Changed (confirmed): `guard`** now checks the holders (the hostage-group guard check moves under `tf_dev_rebel_old 1`); **`leash-far` / `leash-near` / `leash-check`** place the bot round its zone instead of its hostage group and `leash-check` also requires a shot fired on the walk back when the target was in range (task 39 R4); **`hunt-setup` / `hunt-check`** expect every hunter (not "1 to half of the Rebel bots") to chase while a hostage is led and every hunter back in Ambush after `hunt-end`; **`stray-setup` / `stray-check`** expect a hunter, never a holder, to fetch.
  - `holdfire*` stages keep passing with the new geometry (`holdfire-check` also logs the chosen aim point).
- Every other bot self-test and stage keeps passing (the flank stages of the bomb retake prove the extracted route finder unchanged).

## Files to create / change (PrimeXT)

- Create: `server/bot/tf_bot_routes.{h,cpp}`, `server/bot/tf_bot_escort_routes.{h,cpp}`.
- Change: `game_shared/bot/tf_bot_types.h` (`Role::HoldZone`, name), `game_shared/bot/tf_bot_hostage.{h,cpp}`, `server/bot/tf_bot_team.{h,cpp}`, `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot.h` (`GuardArea`, `m_huntPhase`, the side-step values), `server/bot/tf_bot_brain.cpp` (aim point, side step), `server/bot/tf_bot_perception.{h,cpp}`, `server/bot/tf_bot_flank_run.cpp` (uses `tf_bot_routes::Find`), `server/bot/tf_bot_manager.cpp` (calls `tf_bot_escort_routes::Frame` before `tf_bot_team::Update`), `server/bot/tf_bot_hostage_test.cpp`, `client/tf_bot_selftest.cpp`.

## Contract summary

See the code blocks above (`tf_bot_routes::Find`, `tf_bot_escort_routes`, `ZoneHolderCount`, `DealZones`, `AmbushIndex`, `HunterRoute`, `HuntPhase`, `HostageAimMargin`, `PickClearAimPoint`, `HostageClearAimPoint`, `Role::HoldZone`, the `tf_bot_team` accessors).

## Evidence (test build, `TF_LOADOUT_DIR` scratch)

`tf_bot_selftest` all pass; `tf_test_bot_hostage holdzone`, `hunt-ambush` and the changed stages ok; natural 5 v 5 Default rounds (bots + host spectating) on cs_office, cs_italy, cs_assault and cs_siege: the `TFBOTH routes`, `zone-split`, `holdzone`, `ambush`, `hunt` lines and screenshots of holders at the zone and hunters meeting the escort on its way; a Ghost round on one cs_ map (no split for ghost bots); a Rebel bot's hold for a protected hostage and its shot past a Special Force-led one; real-build smoke run.

## Done when

The tests above pass; the logs and screenshots show the split, the posts, the ambushes and the chase; the bomb-defuse flank plan is unchanged (its stages pass); clean x64 real and test builds; PRs merged, tagged, gitlink bumped.
