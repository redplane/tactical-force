# P15ct.5 Special Force bots escort the hostages to the zone - architecture design

- **Task:** 43, P15ct.5, feature F26 (section P15ct of `features.md`).
- **Depends on:** 41 (P15ct.3, Special Force start beside the hostages), 42 (P15ct.4, the escort routes `tf_bot_escort_routes` and the route finder `tf_bot_routes`), **45** (P15ct.7: the hostages follow their rescuer strictly, the hand-over H104, `CNpcHostage::TrailLag`) and **46** (P15ct.8: hostages that run to a safe zone alone). Branch from the `tf-base-N` that holds all four.
- **Human answer 3 (2026-12-29, verbatim):** "Special force will prioritize rescueing hostage and take them to the rescue zone". Designed below as decisions H110-H112 (section 4, "Rescue first"); they change this design's role split and add the leader's fight rule and the re-fetch.
- **Approved:** by the human 2026-12-29: Q9 = H89 (default: one leader per hostage group, escorts ahead on the leader's route, the rest flank to the zone). Overrides H68 in hostage rounds, makes H49 moot, and adds bot-rescue logic beyond H52 (the human asked for it); no minimum rescue rate is required. Design source: `hostage-rescue-p15ct/proposal.md` D5.
- **Code read:** PrimeXT `tf-base-445` (worktree `D:\big-projects\hl-p15cs6`): `server/bot/tf_bot_flank_run.{h,cpp}` (`Frame`, `Build`, roles, `FlankStep`, the push), `game_shared/bot/tf_bot_flank.h`, `server/bot/tf_bot_hostage_run.cpp` (`HostageMissionStep` Special Force branch, `DecideHostageTask` use, `CoverLeader`, `HostageCoverStep`, `HostageLeadStep`, `LeaderLagAction`), `game_shared/bot/tf_bot_hostage.h`, `server/bot/tf_bot_flank_test.cpp`, and the design of task 42.
- **Scope:** multiplayer only (bots, hostage round). Ghost on a cs_ map: the Special Force bots escort the same way. Human players unchanged.
- **Branches:** PrimeXT `tf/p15ct5-sf-escort`; `hl` `features/p15ct5-sf-escort`.

## Goal

From the first live moment the Special Force bots beside the hostages call them and escort them to the nearest reachable rescue zone over the escort routes: one leader per hostage group, escorts walking 6-12 m ahead of the leader on his route, and flankers on the other routes who push into the zone's holders when the leader is within 30 m of it.

## Database changes

None.

## API changes

None (no HTTP API, no wire message change).

## Environment variables

None.

## Design

### 1. Pure rules (`game_shared/bot/tf_bot_escort.{h,cpp}`, new, globbed by both CMake files)

```cpp
namespace tf_bot_escort
{
constexpr float kUnitsPerMeter = 39.37f;
constexpr float kAheadMinU = 6.0f * kUnitsPerMeter, kAheadMaxU = 12.0f * kUnitsPerMeter;	// H89: an escort walks 6-12 m ahead of the leader on his route
constexpr float kAheadAimU = 9.0f * kUnitsPerMeter;					// the point it walks to
constexpr float kFlankPushU = 30.0f * kUnitsPerMeter;					// H89: flankers push when the leader is within 30 m of the zone
constexpr float kFlankLead = 0.20f;							// a flanker keeps its route progress at most this share ahead of the leader's
constexpr float kFlankWaitMaxS = 20.0f;						// a flanker that has waited this long on its route pushes anyway (no one waits for ever)

struct Split { int leaders; int escorts; int flankers; };
// bots <= 0 -> 0 / 0 / 0; leaders = min( bots, groups ) (groups <= 0 counts 1: the bots fight); rest = bots - leaders; flankers = rest / 3 (floor), escorts = rest - flankers (H110: two of every three spare bots stay with the hostages).
// One bot leads alone. With routes == 1 the flankers still exist and use route 1 (they push at once, FlankerPace).
Split EscortRoles( int bots, int groups, int routes );
// escorts dealt over the leaders: every leader one first while escorts last, then the leader with the most hostages per escort (tf_bot::DealGuards rule); returns the escorts dealt
int DealEscorts( const int *hostagesPerLeader, int leaders, int escorts, int *outPerLeader );

enum class EscortMove : unsigned char { Advance = 0, Hold };
// along = path distance from the leader's position along his route to the escort's projection (negative = behind him); leaderStopped = the leader waits for a straggler or stands (LeaderLagAction Wait / GoBack, or no follower yet)
// Hold when leaderStopped and along >= kAheadMinU, or along > kAheadMaxU; else Advance (toward leaderAlong + kAheadAimU)
EscortMove EscortAction( float alongAheadOfLeader, bool leaderStopped );

enum class FlankMove : unsigned char { Advance = 0, Wait, Push };
// Push when routes <= 1, leaderToZone <= kFlankPushU (leaderToZone < 0 = unknown: not near), or waited >= kFlankWaitMaxS; Wait when myProgress > leaderProgress + kFlankLead; else Advance. Progress is 0..1 of the route length (a NaN counts 0).
FlankMove FlankerPace( float myProgress, float leaderProgress, float leaderToZoneU, int routes, float waited );

// the path distance from the start of a polyline to the point of it nearest p (projection on each segment); 0 for n < 2
float AlongPolyline( const float ( *pts )[3], int n, const float p[3] );
const char *EscortMoveName( EscortMove m );	// "advance" "hold"
const char *FlankMoveName( FlankMove m );	// "advance" "wait" "push"
}
```

### 2. The escort plan (`server/bot/tf_bot_flank_run.{h,cpp}`)

- `Objective` gets `Escort` (a hostage round); `Frame` picks `Objective::Escort` when `f.hostageRound` and the round has living hostages, `Objective::Bomb` as today for a planted bomb. `Objective::Hostages` (P15cq.10's routes to the hostages) is no longer built in a hostage round (its code path stays reachable only for `tf_dev_rebel_old 1`, the P15cq.9 "before" evidence).
- `Role` gets `Leader`, `Escort`, `Flanker` (`RoleName`: `leader`, `escort`, `flanker`); the bomb plan keeps `Route`, `Wave1`, `Wave2`.
- **Build (Escort):** waits for `tf_bot_escort_routes::Ready()` (task 42). Groups in order: the group with the most living, not rescued hostages first (ties: nearest by straight distance to the Special Force bots' middle). `EscortRoles( bots, groups, routes of the first group )`; leaders: for each group in order, the nearest free bot becomes its **caller** (`g.callerOf[group]`) while leaders last (more groups than bots: the nearest groups first); escorts: `DealEscorts` over the leaders; flankers: dealt over routes 2..n of the first group with `tf_bot_flank::DealRoutes` (route 1 when it has one route). One line: `TFBOTFLANK plan id=<n> objective=zone routes=<n> from=hostages groups=<g> leaders=<l> escorts=<e> flankers=<f> zone=<z> len=<m/m/m>`. One bot: no plan is needed (`skip why=one-bot` as today); it leads alone through `DecideHostageTask`.
- **Every 0.5 s (no push, no hold):** for each group the **leader** is the Special Force bot that leads the most of its hostages (`tf_hostage_server::ControlLeaderOf`), else its caller. Changes:
  - a leader or caller dead -> the nearest living escort of that group becomes its caller (`TFBOTH escort slot=<n> leader=<n> why=leader-dead`; the Lost hostages can be called again, H70-H72 unchanged);
  - a leader full (`kMaxLeadFollowers` 4) while callable hostages of its group remain (a group of 5 on cs_747) -> the nearest escort of that group becomes a second caller for them (`why=group-left`);
  - a group with every hostage rescued or dead -> its escorts and flankers join the next group with living hostages (nearest), or, none left, the plan ends (`TFBOTFLANK end why=no-hostage`) and the bots fight on as today (hunting the Rebels).
- `bool CallerFor( int slot, int &group )`, `int LeaderOf( int group )`, `int GroupOfSlot( int slot )`, `int FlankRouteOf( int slot )` accessors; `Controls( slot, now )` is true for Escort and Flanker roles (their walk is the plan's).
- The P15cq.10 group hold and joint push (`ShouldPushRoutes`, `BotInPlace`, `NoteHolding`) are used **only** for the bomb retake; `PushWhy` logs never appear in an escort plan (H89: no hold at a cover spot before pushing in a hostage round).

### 3. The bots (`server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_flank_run.cpp`)

- **Caller / leader:** `HostageMissionStep` Special Force branch: a bot that is a caller runs `DecideHostageTask` restricted to its group's hostages (the views of other groups are marked `claimed`, so it neither walks to nor calls them), with no `kStartSpreadS` delay (it starts at the first live tick); the call (same `Use` rule and rolls as a human, H15-H24) and the lead (`HostageLeadStep`, the hostage links, `LeaderLagAction`, walking / running, crouch, H50, H69) are unchanged. Its `m_leadZone` is `tf_bot_escort_routes::ZoneOf( group )` when that zone is reachable for the hostages (else the lead's own choice, as today). New accessor `int CTfBot::LeadPathPoints( float ( *out )[3], int cap, float &doneU ) const` (the leader's current path from his position to the zone and how far along it he is) and `bool CTfBot::LeadStopped( void ) const` (`LeaderLagAction` Wait / GoBack in progress, or no follower yet).
- **Escort (`Role::Escort` of the plan; mission `Role::Rescue`):** new `CTfBot::HostageEscortStep( CBasePlayer *pl, float dt )`: reads the leader's path; computes its own `AlongPolyline` minus the leader's `doneU`; `EscortAction` -> Advance: walk (`WalkTo`, run) to the point `kAheadAimU` ahead of the leader on his path, the view along the path toward the zone; Hold: stand facing along the path. Before the leader has followers it stands within 8 m of its group facing route 1's direction (it covers the call). An enemy in view is fought by the fight task above the walk (as every mission walk). Log every 4 s: `TFBOTH escort slot=<n> leader=<n> ahead=<m> move=<advance|hold>`. `CoverLeader` / `HostageCoverStep` (P15cm.7) remain for a bot with no plan role.
- **Flanker (`Role::Flanker`):** `FlankStep` walks its route's hops as today (`HopIndices`), but before each hop it asks `FlankerPace( myProgress, leaderProgress, leaderToZone, routes, waited )`: Advance -> next hop; Wait -> stand at the current hop facing the zone (`TFBOTFLANK pace slot= route= mine= leader= move=wait`, at most every 4 s); Push -> walks the rest of its route into the zone and engages the holders (`TFBOTFLANK push slot= route= why=<leader-near|one-route|waited>`). `leaderProgress` = the leader's `doneU` over his path length (0 before anybody leads), `leaderToZone` = the leader's distance to the zone (`tf_hostage_server::ZoneDistance`).
### 4. Rescue first (human answer 3; decisions H110-H112)

| No. | Decision | Overrides |
|---|---|---|
| H110 | **Every Special Force bot works for the rescue while a hostage needs it.** A hostage needs it while it is alive, not rescued and not followed by a Special Force member (Held, Going home, Led by a Rebel, Lost, Escaping alone, or stopped by a rescuer who died). While one exists no Special Force bot takes the `Hunt` task or roams after kills; the role split keeps two of every three spare bots as escorts (`flankers = rest / 3`), and the flankers' push only clears the leader's way into the zone (they do not chase Rebels who leave the zone area). Only when no hostage needs rescue and none is being led do the bots hunt (`TFBOTFLANK end why=no-hostage`). | P15cq "Special Force bots fetch ... " ordering where a bot with no hostage task hunted; this design's first split (rest / 2) |
| H111 | **A leader never leaves the lead to fight.** A bot with followers keeps walking his route to the zone while he fights: he shoots an enemy in sight while moving (the P15ct.1 fire rules), stops for at most **2 s** to aim when the enemy is within **15 m**, never chases, never leaves his route by more than 3 m, never turns back for a kill or a dropped weapon, and resumes the walk the moment the enemy is out of sight or dead. His escorts do the fighting ahead of him. (`LeaderLagAction` still makes him wait or go back for a hostage, never for an enemy.) | The fight task "above the walk" for a leader (it may chase today) |
| H112 | **Re-fetch at once.** Every 0.5 s the plan gives each hostage that needs rescue (H110) one fetcher: the nearest escort or flanker of its group by route (else any Special Force bot without followers). The fetcher walks to it and calls it (the normal call and rolls, H15-H17; to a coward or a cowering hostage it walks to 2 m, where the call always works), then leads it as a leader (it joins the plan as a leader of that group). A hostage running alone to a zone (Escaping alone, task 46) gets the nearest escort as its cover: he walks within 5 m of it, between it and the nearest known Rebel, until it is rescued or he calls it (he calls it only when a Rebel is in sight of it: an escorted hostage is safer). A hostage handed over by H104 needs no fetch: the bot that received it is its new leader. Log `TFBOTH refetch slot=<n> ent=<n> state=<control> dist=<m>` and `TFBOTH cover-run slot=<n> ent=<n>`. | This design's first version (only a dead leader was replaced, by the nearest escort as caller) |

- Implementation: `tf_bot_escort` gets `bool NeedsRescue( tf_hostage_control::Control c, bool followedBySf )` and `int PickFetcher( const FetchCand *c, int n )` (`struct FetchCand { float routeLen; bool alive; bool hasFollowers; bool sameGroup; bool isEscortOrFlanker; }`: the nearest alive candidate without followers, same-group escorts and flankers first, ties by index; -1 none); `tf_bot_flank_server` keeps the fetcher of each hostage (`FetcherOf( ent )`, `FetchFor( slot )`); `HostageMissionStep` runs the fetch before every other Special Force mission step; `HostageLeadStep` applies H111 (a new `m_leadFightStopUntil`, the 15 m / 2 s rule, the 3 m route leash). The hunt (`HostageTask::Hunt`) is chosen only when `NeedsRescue` is false for every hostage.

- Unchanged: the hostage hold-fire rule (geometry of task 42), "Special Force carries no frag" (H55), the call / follow / refusal rules, the Rebel side.

## Tests to define

- `client/tf_bot_selftest.cpp`:
  - **`TestEscortRoles` (new):** `EscortRoles` for bots 0..10 x groups 0..4 x routes 1..3: 0 bots -> nothing; 1 bot -> 1 leader; 5 bots 1 group -> 1 / 3 / 1; 5 bots 3 groups -> 3 / 2 / 0; 10 bots 1 group -> 1 / 6 / 3; more groups than bots -> leaders = bots, no escort, no flanker; groups 0 -> leaders 1 (the bots fight); the three numbers always sum to bots. `DealEscorts`: every leader one first, then the most hostages per escort, null table / 0 leaders -> 0.
  - **`TestEscortAction` (new):** along 3 m -> Advance; 9 m -> Advance; 12.1 m -> Hold; behind the leader (-5 m) -> Advance; leader stopped and 6 m ahead -> Hold; leader stopped and 4 m ahead -> Advance.
  - **`TestRescueFirst` (new):** `NeedsRescue` for every control state x followed-by-SF; `PickFetcher`: a same-group escort beats a nearer bot of another group, a bot with followers is never picked, dead skipped, ties by index, empty -1.
  - **`TestFlankerPace` (new):** routes 1 -> Push; leader 29.9 m from the zone -> Push, 30.1 m -> not; mine 0.5 leader 0.2 -> Wait; mine 0.35 leader 0.2 -> Advance (within 0.20); waited 20 s -> Push; unknown leader distance -> not Push; NaN progress counts 0.
  - **`TestAlongPolyline` (new):** a point on the second segment, before the start (0), past the end (the length), off the line (its projection), n < 2 -> 0.
  - `TestFlankTail`, `TestFlankDistinct`, `TestIsFlank`, `TestFlankFitsBomb`, `TestFlankHops`, `TestFlankArrivesInTime` and `TestHostageExperience` are unchanged (no hostage-kind split case needs a change: the `TestBotSplit*` tests have none).
- `server/bot/tf_bot_hostage_test.cpp`: **new stage `escort`**: after the plan, ok when the roles follow `EscortRoles` (one leader per group while bots last, escorts and flankers dealt), and within 60 s a leader has followers and at least one escort walked ahead of him (an `escort ... move=advance` line with `ahead` between 6 and 12 m); prints the roles. Plus `cam leader|escort|flanker` for the screenshots. **New stage `rescue-first`:** (1) a Rebel bot shows itself 10 m off the leader's route: the leader shoots from his route, stands at most 2 s, never leaves the route by more than 3 m, and goes on (`TFBOTH lead` positions logged every 0.5 s); (2) the leader is killed with no teammate within 10 m: the hostages are Lost, a fetcher is named within 0.5 s (`refetch`), reaches and calls them and leads them on; (3) a hostage is put Escaping alone: an escort covers it (`cover-run`) until it is rescued; (4) while a hostage needs rescue, no Special Force bot has the `Hunt` task (checked every 0.5 s for 60 s).
- `server/bot/tf_bot_flank_test.cpp` (`tf_test_bot_flank`), **changed (confirmed by the human with the answers, 2026-12-29):** in a hostage round `check` now checks the escort plan (objective zone, the role counts of `EscortRoles`, every flanker on a route other than 1 when there are several routes); `push timeout|arrived` in a hostage round prints `no push in an escort plan` and is ok; `cam route1|route2|route3|wave2` gain `leader|escort|flanker`; `arm-shots` in a hostage round takes the leader leading, an escort ahead and a flanker pushing. Every bomb-retake stage is unchanged and keeps passing.

## Files to create / change (PrimeXT)

- Create: `game_shared/bot/tf_bot_escort.{h,cpp}`.
- Change: `server/bot/tf_bot_flank_run.{h,cpp}` (Escort objective, roles, accessors, no push), `server/bot/tf_bot_hostage_run.cpp` (caller restriction, `HostageEscortStep`, lead zone), `server/bot/tf_bot.h` (accessors, escort state), `server/bot/tf_bot_hostage_test.cpp`, `server/bot/tf_bot_flank_test.cpp`, `client/tf_bot_selftest.cpp`.

## Contract summary

The `tf_bot_escort` block above; `tf_bot_flank_server::Objective::Escort`, `Role::Leader / Escort / Flanker`, `CallerFor`, `LeaderOf`, `GroupOfSlot`, `FlankRouteOf`; `CTfBot::LeadPathPoints`, `CTfBot::LeadStopped`, `CTfBot::HostageEscortStep`.

## Evidence (test build, `TF_LOADOUT_DIR` scratch)

`tf_bot_selftest` all pass; `tf_test_bot_hostage escort` and the changed flank stages ok; the bomb-retake flank stages ok on de_dust2_cz; natural 5 v 5 Default rounds (bots + host spectating, at least 5 rounds per map) on cs_office, cs_italy, cs_assault and cs_siege: the `TFBOTFLANK plan objective=zone` and `TFBOTH escort` / `pace` / `push` lines, screenshots of a leader moving hostages along a planned route with an escort ahead and a flanker on another route, and per map the rescues, kills per round and round results (no target rate, H52), the fetches (`refetch`), the share of Special Force bot-seconds spent on rescue tasks while a hostage needed rescue (expected 100 %), and the hand-overs; one Ghost round on a cs_ map with Special Force bots escorting; real-build smoke run.

## Done when

The tests above pass; the evidence shows leaders, escorts and flankers working on the four maps; the bomb retake is unchanged; clean x64 real and test builds; PRs merged, tagged, gitlink bumped.
