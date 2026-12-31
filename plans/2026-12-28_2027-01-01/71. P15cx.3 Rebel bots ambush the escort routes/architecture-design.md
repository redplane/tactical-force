# 71. P15cx.3 Rebel bots ambush the escort routes at close range and answer a zone alarm - architecture design

- **Task:** folder 71, P15cx.3, feature F52. Decisions H141, H143, H155, H156 (`hostage-rescue-p15cx/proposal.md` section 5b). H157 (a
  ghost goes for a near hostage first) is task 72 and does not change the Default Rebels.
- **Depends on:** 70 (the escort route set with the hostage-round search, `tf_bot_escort_routes::Halls`, `tf_bot_escort::DistToPolyline`).
  **Needed by:** 72 (the ambush module and the zone alarm), 73.
- **Status:** ready. The rewrite of `TestZoneHolderCount`, `TestDealZones` and `TestRebelHunterGoal` for the hostage round and of the holder
  stages was approved by the human on 2027-01-01 (proposal section 6).
- **Conventions followed:** as in task 70 (pure rules in `game_shared/bot`, server code in `server/bot`, plan chat through
  `tf_bot_chat_server::Plan`, `TF...` logs in both builds, test code under `#ifdef TF_DEV_TESTS`).

## Goal

Every Default Rebel bot of a hostage round waits in a close-range ambush on a route Special Force will take (never looking down a long hall,
never near the hostage start positions), opens fire only inside its weapon's useful range, still shoots any hostage it sees, and a sighting
of a Special Force player leading hostages near a zone sends the nearest free Rebels to that zone.

## Database changes

None.

## API changes

None (no network message). One new bot chat plan event (team chat line).

## Environment variables

None. Test-build cvar kept: `tf_dev_rebel_old` (1 = the Rebel bots of P15cv.5: holders and hunters; the "before" of the evidence and the
mode the P15cv.5 stages run in). It is extended to mean the P15cv.5 behaviour exactly (no ambush assignment, no fire gate, no alarm).

## Design

### 1. Pure rules (new `game_shared/bot/tf_bot_route_ambush.{h,cpp}`, both DLLs; shared with task 72)

```cpp
namespace tf_bot_route_ambush
{
constexpr float kUnitsPerMeter = 39.37f;
constexpr float kSpotMinU = 3.0f * kUnitsPerMeter, kSpotMaxU = 12.0f * kUnitsPerMeter;	// H155: distance to the route
constexpr float kHostageKeepAwayU = 15.0f * kUnitsPerMeter;				// H141: from every hostage start position
constexpr float kSightPreferU = 15.0f * kUnitsPerMeter, kSightRefuseU = 40.0f * kUnitsPerMeter;	// H155: sight down the route toward where Special Force come from
constexpr float kSpreadU = 8.0f * kUnitsPerMeter;						// two ambushers' spots at least this apart (the ghost kAmbushSpreadM)

struct SpotCand
{
	float distToRouteU;	// to the route polyline
	float sightDownRouteU;	// the farthest route point (toward the Special Force side) with a clear line from the spot's eye, measured along the route from the spot's projection
	float toHostageStartU;	// to the nearest hostage start position
	bool insideZone;	// in or within 1 m of a rescue zone box
	bool coverNode;		// kNodeCamp (a corner / cover spot of the graph)
	float nearestMateU;	// to the nearest spot already taken by a teammate (1e30 none)
};
// < 0 refused: outside kSpotMinU..kSpotMaxU, sight >= kSightRefuseU, toHostageStart < kHostageKeepAwayU, insideZone, a mate within kSpreadU, any NaN.
// Else a score: 2 when sight <= kSightPreferU (1 when 15-40 m) + 0.5 for a cover node + 0.5 x ( 1 - sight / kSightRefuseU ) + 0.25 x nearness to the route inside the band.
// "Short first" (H155): every spot with sight <= 15 m scores above every spot with sight 15-40 m.
float SpotScore( const SpotCand &c );
bool SpotPreferred( const SpotCand &c );		// SpotScore >= 0 && sightDownRouteU <= kSightPreferU

// the ambushers dealt over the routes: every route one first (the route with the most expected Special Force traffic first: escort routes before approach routes,
// then the shorter), then the route with the fewest ambushers per length; a route with no spot passes its bots on (returns the bots dealt)
// H158: weight = the route's share of Special Force use in past rounds (tf_bot_route_learn::Record::used, faded; every route counts at least 0.1 so an unused one is still
// watched when bots are left): every route one first in weight order while bots last, then the route with the fewest ambushers per weight
int DealAmbushers( const float *routeLenU, const float *weight, const bool *routeHasSpot, int routes, int bots, int *outPerRoute );

// ---- H155: the fire gate of an ambusher ----
constexpr float kPistolUsefulM = 20.0f;			// shotgun 15 m and SMG 30 m are tf_bot::kShotgunUsefulM / kSmgUsefulM
float UsefulRangeU( tf_bot::WeaponKind k );		// Shotgun 15 m, Smg 30 m, Pistol 20 m, every other kind 1e30 (no gate: a Rebel has no rifle in a hostage round)
// hold the shot while the target is beyond the weapon's useful range, unless the bot was hit or shot at in the last 2 s (self-defence) or the target is a hostage (H127: shot as before)
bool AmbushHoldsFire( tf_bot::WeaponKind k, float targetDistU, bool selfDefence, bool targetIsHostage );

// ---- H143: the zone alarm ----
constexpr float kAlarmZoneU = 30.0f * kUnitsPerMeter;	// a Special Force player leading at least one hostage this near a zone
constexpr float kAlarmGapS = 15.0f;			// one alarm per zone per 15 s
constexpr float kAlarmLingerS = 10.0f;			// answerers stay while the escort is there plus 10 s
bool AlarmRaised( bool seenByOwnSight, bool leadsHostage, float toZoneU, float sinceLastAlarmS );	// all of: own sight, leads >= 1 hostage, toZoneU <= 30 m, sinceLastAlarmS >= 15 s
int AlarmAnswerers( int rebelBotsAlive );		// <= 0 -> 0; 1-3 -> 1; >= 4 -> 2
struct AnswerCand { float routeToZoneU; bool inFight; bool answering; bool alive; };
// the nearest by route among the living candidates not in a fight and not already answering another alarm; up to `want`; returns the count, indices in out
int PickAnswerers( const AnswerCand *c, int n, int want, int *out );
bool AlarmStillOn( float sinceEscortNearS );		// < kAlarmLingerS (the escort = a Special Force player leading a hostage within kAlarmZoneU of the zone, known to any Rebel bot by sight)
}
```

(`tf_bot::WeaponKind` comes from `game_shared/bot/tf_bot_weapon_tactics.h`.)

### 2. The routes the Rebels watch (`server/bot/tf_bot_escort_routes.{h,cpp}`)

- The escort routes (hostage groups to zones) of task 70: **every candidate** (up to 5 per group, H158), not only the routes Special Force
  use this round (the Rebels know the map, not the Special Force plan).
- **Approach routes** (H141: "on an unswapped map also the Special Force spawn-to-hostage routes"): when `tf_hostage_spawn_server::SfSwapped()`
  is false, once per round (with the escort routes) the routes from the centroid of the Special Force spawns in use to each hostage group,
  with the same finder and options (`ApproachRouteCount( group )`, `ApproachRoutePoints( group, route, out, cap )`). On a swapped map there
  are none (Special Force start beside the hostages, so the escort routes are their ways).
- Each route has a **Special Force side**: the hostage end for an escort route, the spawn end for an approach route. The sight down a route
  is measured toward that side.

### 3. Spots (`server/bot/tf_bot_route_ambush_server.{h,cpp}`, new)

```cpp
namespace tf_bot_route_ambush_server
{
void Reset( int round );
// built once per round after the routes are ready (2 Hz retry while the trace budget is short); the candidate graph nodes are those within kSpotMaxU of a route
// (bounded per route: at most 64 candidates, nearest first); for each: DistToPolyline, the sight down the route (UTIL_TraceLine from node floor + 64 u to route
// points every 2 m toward the Special Force side, stopping at the first blocked one, at most 20 traces), the hostage start distance, the zone test, kNodeCamp
bool Ready( void );
int Spots( int route, Spot *out, int cap );		// struct Spot { int node; Vector pos; float sightU; float distU; bool preferred; }
bool Assign( int slot, bool ghost, int &route, Spot &out );	// the best free spot of the route dealt to this bot (ghost: task 72's filter); false none (the bot hunts)
void Release( int slot );
int AmbushersOn( int route );
}
```

Spots are scored by `SpotScore`; a spot is taken by one bot; later bots respect `kSpreadU`. Logs: `TFBOTH ambush-spots route=%d kind=escort|approach candidates=%d preferred=%d usable=%d`
and per bot `TFBOTH ambush slot=%d route=%d spot=%d dist=%.1f sight=%.1f preferred=%d`.

### 4. The team (`server/bot/tf_bot_team.{h,cpp}`)

- At the first live tick of a hostage round (Default, not a Ghost match; `tf_dev_rebel_old 0`): instead of the holder / hunter split
  (`ZoneHolderCount`, `DealZones`, hunters), every living Rebel bot is an **ambusher**: `DealAmbushers` over the routes, then
  `tf_bot_route_ambush_server::Assign`. A bot that joins later takes the route with the fewest ambushers per length (edge case). A route with no
  usable spot passes its bots to another route (logged `TFBOTH ambush slot=%d none route=%d moved-to=%d`). No route at all (cs_assault):
  every Rebel bot hunts Special Force (`TFBOTH ambush none why=no-route`).
- New accessors: `bool HostageAmbusher( int idx )`, `bool AmbushSpot( int idx, Vector &pos, int &route )`, `int AlarmZoneOf( int idx )`.
- Logs replace the split: `TFBOTH split ambushers=%d routes=%d escort=%d approach=%d ghosts=%d` (no `holders=` / `hunters=` line in the new mode).
- **The zone alarm board** (2 Hz, Default and Ghost; ghosts raise and answer, task 72): for every living Rebel bot, its own seen enemies
  (`m_pc.seen`, Seen this think) that lead at least one hostage (`tf_hostage_server` control `LedBySf` with that leader); for each, the
  zone with the smallest straight distance; `AlarmRaised(...)` -> `PickAnswerers` (route length from each Rebel bot to the zone point,
  `inFight` = an enemy Seen in the last 2 s, `answering`) -> those bots get `AlarmZoneOf = zone` (`TFBOTH alarm zone=%d by=%d leader=%d dist=%.1f answer=%s`);
  an alarm ends when `AlarmStillOn` is false (`TFBOTH alarm-end zone=%d after=%.1f`), the answerers go back to their spots. An answerer that
  dies is not replaced until a new alarm (edge case). Two zones: separate alarms, a bot answers one.
- The raiser says a team plan line: new event `tf_bot_chat::Event::PlanZoneAlarm` (JSON group `"zone-alarm"` in `"plans"`, lines such as
  `"They're bringing hostages to the zone {place}! Get there!"`, `{place}` from the existing `PlaceFor( bot, zonePoint )` landmark text);
  the P15co.6 gates apply; team only, so Special Force never get it.

### 5. The bot (`server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot.h`)

- `HostageMissionStep` (Rebel, not ghost, new mode): new `Role::Ambush` (appended to `tf_bot::Role`): walk to the spot (the walk at
  normal pace), then the `Camp` task crouched facing the Special Force side of its route (the view toward the route point 10 m toward that
  side); `HunterDecide` keeps the hostage part (a hostage in sight is shot: `RebelShootsHostage` with `holder = false`, H127) and the
  self-defence part; the known-group walk to the hostage start positions is **not** used (no `hunt-target ... source=start` in the new mode).
- While answering an alarm: `Role::AnswerAlarm` (appended): walk to the zone point by route at a run and hold within 8 m of it at a cover node
  (the old holder post code `PickGuardPost` with the zone point as the centre), the leash of `LeashAllowsChase`; back to the spot when the alarm
  ends.
- **The fire gate (H155):** in the fight step, before a shot at a player, an ambusher (or an answerer that is at its post) applies
  `AmbushHoldsFire( KindOf( held weapon ), distance, selfDefence, false )`; `selfDefence` = hit in the last 2 s (`m_hitAt`) or a shot from
  that enemy heard within 2 s. A held shot is counted as the new fire-hold reason `tf_bot::HoldWhy::Ambush` (appended before `Count`, name
  `"ambush"`) so `TFBOTREACT` shows it. This is a human-named exception to "bots fire at once" (H90) for ambushers only.
- Once a fight has started (first shot fired by or at the bot) the bot fights as today (approach rules of P15cf.4: SMG closes in to 10 m,
  shotgun to 5 m) and may leave the spot; when no enemy has been seen for 10 s it walks back to it.
- `PickBestItem` within 15 m with no enemy known: unchanged (H141 kept list).

### 6. Logs (both builds)

`TFBOTH split ambushers=...`, `TFBOTH ambush-spots ...`, `TFBOTH ambush slot=...`, `TFBOTH alarm ...`, `TFBOTH alarm-end ...`,
`TFBOTH ambush-fire slot=%d target=%d dist=%.1f weapon=%s why=in-range|self-defence` (the first shot from a spot), and a per-round summary
`TFBOTH ambush-stats round=%d spots=%d preferred=%d fights=%d first-shot-mean=%.1f alarms=%d answers=%d`.

## Tests to define

**Client self-test `client/tf_bot_selftest.cpp`:**
- `TestAmbushSpotScore` (new): refused at 2.99 / 12.01 m, sight exactly 40 m refused and 39.99 m kept, hostage start 14.99 m refused, inside a
  zone refused, a mate within 8 m refused, NaN refused; every preferred spot (sight <= 15 m) outscores every 15-40 m spot (a grid of values);
  cover node bonus; `SpotPreferred`.
- `TestDealAmbushers` (new): one per route first in weight order (the most used by Special Force first, escort before approach), fewest per
  weight next, the 0.1 floor, a route with no spot passes its bots on,
  more bots than spots.
- `TestAmbushFireGate` (new): shotgun 15 m, SMG 30 m, pistol 20 m edges; self-defence fires at any range; a hostage target is never gated;
  other kinds never gated.
- `TestZoneAlarm` (new): `AlarmRaised` truth table (own sight, leads, 30 m edge, 15 s gap edge); `AlarmAnswerers` 0, 1-3 -> 1, 4+ -> 2;
  `PickAnswerers` nearest by route, skips fighting / answering / dead; `AlarmStillOn` 9.99 / 10 s.
- `TestZoneHolderCount`, `TestDealZones` (approved change): kept for the old mode (`tf_dev_rebel_old 1`) and labelled so; one added check
  states that the new hostage round uses no holders (`DealAmbushers` is used instead).
- `TestRebelHunterGoal` (approved change): `KnownGroup` is not a goal of an ambusher (a new input flag `ambusher` in `RebelGoalIn`: true ->
  `KnownGroup` becomes `None`); the hostage and self-defence rows stay.
- The chat-file test: the `zone-alarm` group exists with at least 3 lines and `{place}`.

**Server test-build stages** (`tf_test_bot_hostage`, `server/bot/tf_bot_hostage_test.cpp`):
- `ambush-spots` (new; cs_office, cs_italy, cs_italy_cz): every Rebel bot gets a spot; every spot 3-12 m from its route, >= 15 m from every
  hostage start, outside the zones, sight < 40 m; preferred first (the counts per route printed); no `holders=` line.
- `ambush-fire` (new): a Special Force bot walks toward an SMG ambusher: no shot beyond 30 m (`TFBOTREACT ... ambush`), a shot within it;
  a shotgun ambusher at 15 m; the walker shooting first -> the ambusher answers at once (self-defence).
- `ambush-hostage` (new): a hostage walked past an ambusher in sight -> it shoots the hostage (H127 kept).
- `zone-alarm` (new): a Special Force bot leads a hostage to within 25 m of a zone in sight of a Rebel bot -> alarm, 2 answerers go (1 with 3
  Rebel bots), a second sight within 15 s raises none, the leader stopped 30 m away (no hostage) raises none, a sight through a wall raises
  none; answerers return 10 s after the escort leaves.
- `hint-alarm` (new): the host on the Rebels gets the `zone-alarm` team line; the host on Special Force does not; `tf_bot_chat off` -> none.
- The P15cv.5 stages (`holders`, `hunt-start`, `leash-*`): run with `tf_dev_rebel_old 1` (approved change), otherwise unchanged.

## Files to create / change (fork `redplane/PrimeXT`, branch `tf/p15cx3-rebel-ambush`)

- new `game_shared/bot/tf_bot_route_ambush.h`, `game_shared/bot/tf_bot_route_ambush.cpp` (add to the client and server CMake lists)
- new `server/bot/tf_bot_route_ambush_server.h`, `server/bot/tf_bot_route_ambush_server.cpp`
- `game_shared/bot/tf_bot_hostage.h`, `game_shared/bot/tf_bot_hostage.cpp` (`RebelGoalIn::ambusher`)
- `game_shared/bot/tf_bot_types.h` (`Role::Ambush`, `Role::AnswerAlarm`), `game_shared/bot/tf_bot_fire_hold.{h,cpp}` (`HoldWhy::Ambush`)
- `game_shared/bot/tf_bot_chat.{h,cpp}` (`PlanZoneAlarm`)
- `server/bot/tf_bot_escort_routes.{h,cpp}` (approach routes), `server/bot/tf_bot_team.{h,cpp}`, `server/bot/tf_bot_hostage_run.cpp`,
  `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot.h`
- `client/tf_bot_selftest.cpp`, `server/bot/tf_bot_hostage_test.cpp`
- hl repo: `content/tactical-force/data/bots/chat.json` (group `zone-alarm`), evidence folder, gitlink PR.

## Evidence

Test build, own worktree and dist, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture. Stages above on cs_office, cs_italy, cs_italy_cz.
AC9: natural Default rounds on cs_office, cs_italy, cs_italy_cz, 9 bots + host as spectator, about 3 rounds each (with task 70 merged):
spots and sightlines, alarms and answers, the ambushers' first-shot distances by weapon, hostages killed, results. Observations (H52). One
screenshot per map of an ambusher at its spot with the route behind it (`tf_dev_bot_flank_draw 1` shows the routes).

## Done when

The client self-tests pass, the stages pass on the three maps, the natural numbers are reported, the x64 test and real builds succeed, the
PrimeXT PR is merged and tagged, the hl PR (chat.json, gitlink) is merged.
