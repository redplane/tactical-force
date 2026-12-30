# P15ct.8 Hostages run to the rescue zone when it is safe - architecture design

- **Task:** 46, P15ct.8, feature F29 (to be added by the product owner to section P15ct of `features.md`; the product owner writes `description.txt`).
- **Request (human 2026-12-29, verbatim, answer 4):** "I dont see hostages run to the rescue zone when it is safe, I want them to be more active". The human only cares about the final result: the defaults below are the architect's (decisions H105-H109; the later decision wins over H1-H104).
- **Depends on:** 41 (P15ct.3: after the swap the Rebels start near the zone, which is what makes "safe" matter) and 45 (P15ct.7: the same file `npc_hostage.cpp`, the hand-over H104 decides when a hostage becomes Lost). Task 43 (P15ct.5) depends on this task (its escorts cover a hostage that runs alone, H112). Task 42's zone holders are what usually make a zone unsafe; its evidence is best taken after this task. Order: 39, 40, 41, 45, **46**, 42, 43, 44.
- **Code read:** PrimeXT `tf-base-445` + 1 (worktree `D:\big-projects\hl-p15cs6`): `server/npc/npc_hostage.cpp` (`TryStartZoneRun`, `ServiceZoneRun`, `EndZoneRun`, `GatherScatter`, `ShooterNear`, `ServiceMove` order), `game_shared/tf_hostage_lost.{h,cpp}` (`ZoneSeeRange`, `SeesZoneFor`, `ZoneRunReactionFor`), `server/tf_hostage_server.{h,cpp}` (`ZoneSeenFrom`, `ZoneGoalNode`, `FightNear`), `game_shared/tf_hostage_control.{h,cpp}` (`ZoneRunStart` / `ZoneRunEnd`), `server/tf_hostage_test.cpp` (stages `zonerun-<trait> [fight]`, `control`), `client/tf_hostage_selftest.cpp` (`TestSeesZone`, `TestZoneRunReaction`).
- **Scope:** multiplayer only (the hostage round, H3). Every game play that runs the hostage round (Default and Ghost on cs_ maps, `tf_mode hostage`).
- **Branches:** PrimeXT `tf/p15ct8-safe-zone-run`; `hl` `features/p15ct8-safe-zone-run`.

## Goal

A hostage that nobody leads runs to a rescue zone on its own whenever the way there is safe, from much farther than today, and stops or hides as soon as it is not safe any more.

## Why it hardly ever happens today (root cause)

- **It must see the zone.** `TryStartZoneRun` needs a straight line of sight from its eyes to the zone's box within `ZoneSeeRange` (20 m brave and neutral, 10 m coward, `tf_hostage_lost`). On the installed cs_ maps the hostages stand 30-110 m of route from the zones (cs_italy 108 m), always round corners, so a Held hostage never sees one. Only a hostage that was led most of the way and then lost its leader near the zone ever runs.
- **Never cowering.** A coward that fled a gunfight cowers until someone presses Use within 2 m, and a Lost coward ends its runs cowering (H70): exactly the hostages left alone in the middle of the map never run.
- **"Safe" is only "no gunfight within 10 m in 3 s".** There is no notion of Rebels near it, on the way or at the zone. After the P15ct.3 swap the Rebels spawn round the zone and task 42 keeps half of them there, so a wider rule without a real safety check would run hostages into the Rebels' hands (they would be led home again, or shot by a stray round).

## Decisions (architect defaults; H105-H109)

| No. | Decision | Overrides |
|---|---|---|
| H105 | **Reach by route, not by sight:** a hostage runs when a hostage route (its own links, H41-H44) to a rescue zone is at most **80 m** (brave), **50 m** (neutral) or **30 m** (coward) long; it does not need to see the zone. | H73 (the 20 m / 10 m line-of-sight reach) |
| H106 | **Who may run:** a hostage that follows nobody and is Held or Lost (now also a cowering one: a coward in hiding comes out when it is safe), not blinded, not stopped by its Special Force rescuer (that one waits where he left it). A hostage a Rebel sent home (Going home) keeps walking home and may run once it is Held there (the control table is unchanged). Not while a living Special Force member it sees is within **20 m** (it waits for him to call it: being escorted is better; the yield wave H8 shows it). | H73 (Held or Lost, not cowering) |
| H107 | **Safe** = all of: (a) quiet: no shot, impact or blast within **15 m** of the hostage in the last **3 s** (brave), **5 s** (neutral), **8 s** (coward); (b) no Rebel near: no living Rebel it has seen (the H9 sight rule: line of sight, 25 m, a ghost is never seen) in that same window and none within **8 m** of it (heard, ghosts included); (c) a free way: no living Rebel (ghosts included) within **10 m** of any point of the route (sampled every 2 m) with a line of sight to that point; (d) a free zone: no living Rebel within **12 m** of the zone's goal point with a line of sight to it. (c) and (d) use what the server knows: the hostage "knows" the Rebels hold the zone; it is a rule for the hostage's courage, never sent to a client. | H73's "no gunfight near" as the only check |
| H108 | **On the way:** the run is checked every 0.5 s; a gunfight within 15 m of the hostage or of the zone (as today), **or** a Rebel it sees within 15 m, or (c) / (d) failing for the rest of the route: a brave or neutral hostage takes cover and waits for (a)-(d) again before it runs on; a coward scatters (H74 as today) and then waits for the coward's quiet window. A Rebel's Use within 2 m still leads it (H76); a Special Force call still takes it (it then follows strictly, H96). It is rescued on arrival with no leader and no frag (H74 kept); a Rebel who kills it is punished (P15cq.4 kept: it is not being rescued). | H74's reactions (extended to the Rebel sight and the route / zone checks) |
| H109 | **Never at once at the round start:** no run in the first **10 s** of the Live phase (the Special Force start beside the hostages after the swap, H81, and call them); after that, the rules above. | - |

## Database changes

None.

## API changes

None (no wire change; the trait and the safety facts stay on the server, H14).

## Environment variables

None.

## Design

### 1. Pure rules: `game_shared/tf_hostage_lost.{h,cpp}` (changed; no engine calls)

```cpp
// P15ct.8 (H105): the route reach per trait (replaces ZoneSeeRange / SeesZoneFor of P15cq.6)
constexpr float kRunReachBrave = 80.0f * 39.37f, kRunReachNeutral = 50.0f * 39.37f, kRunReachCoward = 30.0f * 39.37f;
float RunReach( tf_hostage_rules::Trait t );			// Brave 80 m, Neutral 50 m, Coward 30 m; out of range 50 m
// H107: the safety facts and the quiet window per trait
constexpr float kQuietRadius = 15.0f * 39.37f, kQuietBrave = 3.0f, kQuietNeutral = 5.0f, kQuietCoward = 8.0f;
constexpr float kRebelHeard = 8.0f * 39.37f, kRouteRebelRadius = 10.0f * 39.37f, kZoneRebelRadius = 12.0f * 39.37f, kRouteSampleStep = 2.0f * 39.37f;
constexpr float kWaitForSf = 20.0f * 39.37f, kRoundStartHold = 10.0f, kRunRebelSeen = 15.0f * 39.37f;
float QuietWindow( tf_hostage_rules::Trait t );			// 3 / 5 / 8 s; out of range 5 s
struct SafetyIn
{
	float sinceFight;	// seconds since the last shot / impact / blast within kQuietRadius (a large number = never)
	float sinceRebelSeen;	// seconds since it last saw a living Rebel (H9)
	float nearestRebel;	// u, feet to feet, any living Rebel (ghosts included)
	bool routeWatched;	// (c) a living Rebel within kRouteRebelRadius of a route sample with a line of sight to it
	bool zoneHeld;		// (d) a living Rebel within kZoneRebelRadius of the zone goal with a line of sight to it
};
bool Safe( tf_hostage_rules::Trait t, const SafetyIn &s );	// sinceFight >= QuietWindow && sinceRebelSeen >= QuietWindow && nearestRebel > kRebelHeard && !routeWatched && !zoneHeld
struct RunIn
{
	tf_hostage_rules::Trait trait;
	tf_hostage_control::Control control;
	bool following, blinded, stoppedByRescuer;	// stoppedByRescuer: control LedBySf and not following (H59)
	bool sfSeenNear;				// a living Special Force member it sees within kWaitForSf
	float liveFor;					// seconds since the round went Live
	float routeLen;					// the hostage route to the nearest reachable zone goal (u); < 0 = none
	bool safe;					// Safe(...)
};
// H105, H106, H109: control Held or Lost (cowering allowed), !following, !blinded, !stoppedByRescuer, !sfSeenNear, liveFor >= kRoundStartHold, 0 <= routeLen <= RunReach, safe
bool MayRun( const RunIn &in );
// H108: on the way (the P15cq.6 rule extended): no fight near self or zone, no Rebel seen within kRunRebelSeen, route and zone still free -> Continue; else a brave or neutral TakeCover, a coward CowardScatter
ZoneRunReaction RunReaction( tf_hostage_rules::Trait t, bool fightNearSelf, bool fightNearZone, bool rebelSeenNear, bool routeOrZoneHeld );
const char *UnsafeWhy( tf_hostage_rules::Trait t, const SafetyIn &s );	// "fight" "rebel-seen" "rebel-near" "route" "zone"; nullptr when safe (the first failing check, in this order)
```

`ZoneSeeRange` and `SeesZoneFor` are removed (no caller is left); `ZoneRunReactionFor` stays as the special case `RunReaction( t, self, zone, false, false )` (its test keeps passing).

### 2. The hostage (`server/npc/npc_hostage.cpp`)

- **`TryStartZoneRun`:** every **1 s** (not 0.5 s), for an eligible hostage (`MayRun` without the route and the safety facts first: cheap), it collects the safety facts (a) and (b) from the existing fight marks (`tf_hostage_server::FightNear` with the 15 m radius and the trait's window) and its `SenseTick` record (a new `m_lastRebelSeen` time, set where the Rebel sight is already noticed); only when those pass it plans the route: `ZoneGoalNode` for **each** zone, `FindPath` with the hostage links, the shortest within `RunReach`; at most **one** route search per hostage every **2 s** and at most **2** route searches per server frame for all hostages (`tf_hostage_server::TakeRunSearch()`; Busy -> next frame). Then (c) on the route samples and (d) at the zone goal (distance first, a line-of-sight trace only for a Rebel within the radius; at most 8 traces per check). All pass -> `ZoneRunStart` as today (a cowering hostage leaves its cover: `m_bCowering = 0`, the cower exit pose plays). A failure logs at most once per 10 s per hostage: `TFHOSTAGE zone-run ent=<n> trait=<t> hold why=<fight|rebel-seen|rebel-near|route|zone|sf-near|far|no-route|round-start> len=<m>`.
- **`ServiceZoneRun`:** the run phase checks every 0.5 s `RunReaction( trait, fightNearSelf, fightNearZone, rebelSeenNear, routeOrZoneHeld )` (the route check over the rest of its route); TakeCover / CowardScatter use the existing cover-pick and scatter code; the hold in cover ends when `Safe` holds again (the trait's window), then the run goes on. `kZoneStuckEnd` (25 s with no progress) and `kZoneNoRouteEnd` stay.
- **Eligibility glue:** a cowering Held or Lost hostage is now eligible (it leaves its cover when the run starts); the control transition table is unchanged (Held and Lost start a run, H75-H77).
- **Round start:** `tf_hostage_server::LiveFor()` (seconds since the round went Live, 0 before).
- **Log:** `TFHOSTAGE zone-run ... start (from <state>) len=<m> safe-for=<s>`, the existing `cover` / `scatter` / `rescued` / `end` lines, and per round in the hostage summary the runs started, rescued alone, ended unsafe.

### 3. Server helpers (`server/tf_hostage_server.{h,cpp}`)

`float LiveFor( void );`, `bool TakeRunSearch( void );` (the per-frame budget of 2), `bool RebelWatches( const Vector &p, float radius );` (a living Rebel within radius of p with a line of sight to it; ghosts included), `float NearestRebel( const Vector &p );`.

## Tests to define

- `client/tf_hostage_selftest.cpp`:
  - **`TestRunReach` (new, replaces `TestSeesZone`):** `RunReach` per trait and out of range; `QuietWindow` per trait.
  - **`TestSafe` (new):** each of the five checks failing alone (and `UnsafeWhy` naming it, in order), every edge (window exactly met is safe; 8 m Rebel is not safe, 8.01 m is), all passing -> safe.
  - **`TestMayRun` (new):** every eligible control state (Held, Lost, cowering Held or Lost) -> true when the rest passes; GoingHome, LedByRebel, LedBySf following, stopped by the rescuer, EscapingAlone, Rescued, Dead -> false; following, blinded, SF seen near, liveFor 9.9 s, no route (-1), the route 0.01 m over the reach -> false; exactly at the reach -> true.
  - **`TestRunReaction` (new):** every combination of the four inputs for each trait; `TestZoneRunReaction` unchanged.
- `server/tf_hostage_test.cpp` (`tf_test_hostage`), new stages:
  - **`saferun-<coward|neutral|brave>`:** every other player parked out of sight; the hostage (forced trait) placed at a route length of reach - 5 m from a zone, out of sight of it: ok when it starts a run within `QuietWindow` + 2 s, never sees the zone at the start (logged), and is rescued alone (no frag). Then placed at reach + 5 m: no run in 15 s (`hold why=far`).
  - **`saferun-unsafe`:** (1) a Rebel bot within 12 m of the zone goal in sight of it: no run in 15 s (`why=zone`); the Rebel is parked away: the run starts within the window + 2 s; (2) a Rebel bot placed beside the route halfway, in sight of it, after the run started: a brave or neutral takes cover (`cover`), a coward scatters, and the run goes on after the Rebel leaves and the window passes; (3) a Special Force bot within 15 m in its sight: no run (`why=sf-near`); (4) a run is not started in the first 10 s of Live (`why=round-start`).
  - **`saferun-cower`:** a coward hidden after a gunfight comes out and runs once the 8 s quiet window passed with no Rebel near.
- **Existing tests that must change** (they pin the P15cq.6 line-of-sight reach that H105 replaces; the change follows directly from the human's answer 4, recorded as approved on the same basis as `gunfight-neutral` in task 45 - the coordinator confirms):
  1. `client/tf_hostage_selftest.cpp` **`TestSeesZone`**: removed with `SeesZoneFor` / `ZoneSeeRange`; replaced by `TestRunReach` and `TestMayRun`.
  2. `server/tf_hostage_test.cpp` stage **`zonerun-<coward|neutral|brave> [fight]`**: its first step expects no run when the hostage stands in sight of the zone at 25 m (brave / neutral) or 15 m (coward); with H105 that hostage now runs. Change: the out-of-range step places the hostage beyond the new route reach (`reach + 5 m`, or the stage reports `--` when the map has no such spot on a clear line); the in-range step and the `fight` variant keep their checks (a Rebel bot firing 8 m away still sends it to cover or scattering).
  - Unchanged and still passing: `TestZoneRunReaction`, `TestLostPlan`, `TestGoesHome`, `TestHostageControl` (the table is unchanged), the `control` stage (a zone with a Rebel: not rescued), the `lost-*` stages (they park the Rebels as the new rule needs, or a Rebel is near: the Lost plan runs as today).

## Files to create / change (PrimeXT)

- Change: `game_shared/tf_hostage_lost.{h,cpp}`, `server/npc/npc_hostage.{h,cpp}`, `server/tf_hostage_server.{h,cpp}`, `server/tf_hostage_test.cpp`, `client/tf_hostage_selftest.cpp`, `TACTICAL_FORCE.md` (the zone-run subsection rewritten: "Hostages run to a safe zone (P15ct.8, H105-H109)").
- `hl`: this design, `evidence.md`, small images, the gitlink. Task 44 updates `CLAUDE.md` and the wiring blocks: the "Zone run" sentence becomes "a hostage that nobody leads (Held or Lost, also cowering) runs to a rescue zone whose hostage route is at most 80 m (brave) / 50 m (neutral) / 30 m (coward) long when it is safe (no fight within 15 m for 3 / 5 / 8 s, no Rebel seen in that time or within 8 m, no Rebel watching the route or within 12 m of the zone), never in the first 10 s of the round and never while a Special Force member it sees is within 20 m; on the way a Rebel seen within 15 m or a fight sends a brave or neutral to cover and a coward scattering (H105-H109)".

## Contract summary

`tf_hostage_lost::RunReach`, `QuietWindow`, `SafetyIn`, `Safe`, `UnsafeWhy`, `RunIn`, `MayRun`, `RunReaction` and the constants above; `tf_hostage_server::LiveFor`, `TakeRunSearch`, `RebelWatches`, `NearestRebel`; the `TFHOSTAGE zone-run ... hold why=` line.

## Draft acceptance criteria

1. A hostage that nobody leads runs to a rescue zone by itself when its route there is at most 80 m (brave), 50 m (neutral) or 30 m (coward), without having to see the zone, as soon as it is safe for 3 / 5 / 8 s.
2. It does not run while Rebels hold the zone or watch the way, while a Rebel is near or recently seen, while a gunfight is near, in the first 10 s of a round, or while a Special Force member it sees is within 20 m (he will call it).
3. On the way it hides (brave, neutral) or scatters (coward) when a Rebel shows up or a fight starts, and runs on when it is safe again; it is rescued alone with no frag.
4. A coward that hid after a gunfight runs too when it is safe.
5. The stages and self-tests pass on cs_office, cs_italy, cs_assault and cs_siege; natural rounds show alone-rescues (counts per map, no target rate); clean x64 builds; a real-build smoke run.

## Evidence (test build, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture)

The new stages and the changed `zonerun-*` stages on cs_office and cs_italy (and cs_assault, cs_siege for `saferun-<trait>`); natural Default 5 v 5 bot rounds with task 41 merged (task 42 merged when available, to show held zones blocking runs), at least 5 rounds per map on cs_office and cs_italy: per map the runs started, rescued alone, ended unsafe and the `hold why=` counts, before (tf-base without this task) and after; screenshots of a hostage running alone and of one hiding when a Rebel appears; `tf_hostage_selftest` passes; a real-build smoke run.

## Done when

Tests pass; the evidence shows hostages running to safe zones on the four maps and holding back from held ones; clean x64 real and test builds; PRs merged, tagged, the gitlink bumped.

## Status

**Ready once the coordinator records the two listed test changes as approved** (they follow from answer 4 as `gunfight-neutral` followed from answer 1). Every design decision is made (H105-H109).
