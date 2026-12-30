# P15ct.8 Hostages run to the rescue zone when it is safe - implementation plan

Design: `architecture-design.md` (H105-H109). The human approved every design and plan ("I only care about the final result. Do it"), so this plan is written and then implemented in one go.
Branches: PrimeXT `tf/p15ct8-safe-zone-run` from `tf-base-458`; `hl` `features/p15ct8-safe-zone-run`. Worktree `D:\big-projects\hl-p15ct8` (own `dist`, own `.tools`).

## Changes (PrimeXT, `game/primext`)

- `game_shared/tf_hostage_lost.{h,cpp}`: `RunReach`, `QuietWindow`, `SafetyIn`, `Safe`, `UnsafeWhy`, `RunIn`, `MayRun`, `RunReaction` and the constants; `ZoneSeeRange` and `SeesZoneFor` removed (no caller is left); `ZoneRunReactionFor` stays.
- `server/tf_hostage_server.{h,cpp}`: `OnRoundLive` / `LiveFor` (H109), `TakeRunSearch` (2 searches per frame), `SinceFight`, `FightNear` with a radius argument, `NoteRun` / `RunCounts` (runs started, rescued alone, ended unsafe, hid; in the round summary line `TFHOSTAGE round=`), `ZoneRunOn` and the test-build cvar `tf_dev_hostage_zonerun`.
- `server/gamerules/tf_hostage_mode.cpp`: `OnRoundLive` calls `tf_hostage_server::OnRoundLive`.
- `server/npc/npc_hostage.{h,cpp}`: `SenseTick` notes the Rebel seen (any, and within 15 m) and the Special Force member within 20 m; `PlanZoneRoute` (shortest hostage route to a zone goal, route as points every 2 m), `TryStartZoneRun` rewritten (1 s checks, cheap facts first, one search per hostage per 2 s, the plan cached 2 s so a Rebel leaving is noticed at the next 1 s check), `RebelsWatch`, `NearestRebelDist`, `RouteHeld`, `ZoneHold` (the `hold why=` log, once per 10 s), `ServiceZoneRun` reactions by `RunReaction` / `Safe`, a cowering hostage may start a run (`ServiceMove`), a coward waits where it scattered, 45 s of no safe moment ends the hiding, counters in `Rescue`, `EndZoneRun`.
- `client/tf_hostage_selftest.cpp`: `TestSeesZone` removed; `TestRunReach`, `TestSafe`, `TestMayRun`, `TestRunReaction` added.
- `server/tf_hostage_test.cpp`: stages `saferun-<coward|neutral|brave>`, `saferun-unsafe [trait]`, `saferun-cower`; the `zonerun-*` stages changed (below); `Prepare()` sets `tf_dev_hostage_zonerun 0` for every stage that pins other behaviour (the zone-run stages set it back to 1).
- `TACTICAL_FORCE.md`: "Hostages run to a safe zone (P15ct.8, H105-H109)".
- No FGD, no catalogue, no wire message, no new environment variable, no database change.

## hl

This folder (`plans/2026-12-28_2027-01-01/46. P15ct.8 .../`: description, design, this plan, `evidence.md`, small images), the `game/primext` gitlink bump. CLAUDE.md and the agent wiring blocks are task 44's (P15ct.6).

## Test cases

- `tf_hostage_selftest` (client DLL): `TestRunReach` (reach and window per trait, out-of-range trait), `TestSafe` (each check failing alone and `UnsafeWhy` order, window exactly met, 8 m / 8.01 m), `TestMayRun` (every control state, following, blinded, SF near, 9.9 s / 10.0 s of Live, no route, 0.01 m over the reach, exactly at the reach), `TestRunReaction` (16 combinations per trait). `TestZoneRunReaction`, `TestLostPlan`, `TestGoesHome`, `TestHostageControl`, `TestNavSourcePriority` unchanged.
- `tf_test_hostage`: `saferun-<trait>` (AC1), `saferun-unsafe` (AC2 to AC5), `saferun-cower` (AC6), `zonerun-*` and `zonerun-* fight` (changed), the existing stages unchanged.

## Existing tests touched (flagged)

1. `TestSeesZone` removed (approved with answer 4), replaced by `TestRunReach` / `TestMayRun`.
2. `zonerun-<trait> [fight]`: the out-of-range step now places the hostage at a route of reach + 5 m (or reports `--`); the Rebels are parked clear of the route and zone before the in-range step and after the fight (a Rebel left 8 m away would, by design, keep the hostage in cover), and the wait for the run to go on after the fight is 30 s (the trait's quiet window); the stage waits until 10.5 s of Live (H109).
3. Set-up only: `Prepare()` sets the test cvar `tf_dev_hostage_zonerun 0`, so a hostage in another stage (lost-*, call-*, strict-*, ...) does not run off to a zone while the stage pins other behaviour. No expectation of any other stage changed.

## Database impact, environment variables

None.

## Changes found necessary while implementing (added to the plan, same files)

- **The last stretch on cs_italy (needed for AC1 / AC11 there).** The cs_italy zone has no waypoint inside, so a run's goal is an approach node, and `MoveTo` to the zone's middle (a point off the graph) only led the hostage back to the waypoint it stood at (the P15cq.11 open point: `end why=stuck`). The run now walks the last stretch directly (`CNpcHostage::DriveDirect`, the strict follow's `tf_npc_move::WalkToward`), latched once the goal waypoint is reached (a 14 u step away from it must not put the hostage back on the route: the first version oscillated), and gives a goal up when the walk gets no 30 u closer in 4 s (`walk-in blocked ... another goal`, up to 6 goals a round: `tf_hostage_server::ZoneGoalNode` takes a skip list). `tf_dev_hostage_walkblock 1` (test build) makes the walk never move, to test that fallback.
- **Test aids:** the hostages ignore the (human) host in the zone-run stages (`CNpcHostage::DevIgnoreHost`, given back at the stage end; the host is a living Rebel in the evidence runs); `tf_dev_hostage_zonerun` (see above); the stage option `shots` (screenshots for the evidence); `TFHOSTAGE zone-run-cost` per round (AC9).
- `zonerun-coward fight` places the hostage 12 to 17 m from the zone (was 7 to 9.4 m): a scared coward runs 5 to 10 m of path from the fight and, near the zone, ran into it and was rescued while scattering, so the stage could not observe the run going on.
