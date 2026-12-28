# P15cq.6 implementation plan: Hostages run to a rescue zone they see

Approved by the human with the whole P15cq series (2026-12-28); implemented without a second stop. Fork branch `tf/p15cq6-hostage-zone-run` from `tf-base-427`; hl branch `features/p15cq6-hostage-zone-run`.

## Changes (all under `game/primext/`)

- `game_shared/tf_hostage_lost.h/.cpp`: pure rules D6.1 and D6.5: `kZoneSeeBraveNeutral`, `kZoneSeeCoward`, `kScatterMin`, `kScatterMax`, `kTowardShooterChance`, `ZoneSeeRange`, `SeesZoneFor`, `ZoneRunReaction`, `ZoneRunReactionFor`, `ZoneRunReactionName`, `CowardPicksTowardShooter`.
- `server/tf_hostage_server.h/.cpp`: `ZoneSeenFrom` (zone within range of the eye with a clear trace to its rescue point or box centre, at most 2 traces per zone) and `ZoneGoalNode` (a hostage-graph node just inside the zone, else an approach node, nearest to the hostage).
- `server/npc/npc_hostage.h/.cpp`: `ServiceZoneRun`, `TryStartZoneRun`, `EndZoneRun`, `GatherScatter`; phases Run / CoverPick / CoverGo / CoverHold / Scatter; hooked into `ServiceMove` (not following, after the back-away), `ServiceFight` (a running coward is not sent cowering, the run answers the fight), `MonsterThink` (an Escaping-alone hostage is rescued in a zone though it follows nobody), `Rescue` (log `why=zone-run`, no frag), `SenseTick` (a run that began as Lost still goes home for a Rebel), `ApplyPose` (scared run for a coward, sneak and crouch for the cover). Following, SetLeader and a call end a run.
- `server/tf_hostage_test.cpp`: test-build stage `tf_test_hostage zonerun-<coward|neutral|brave> [fight]`.
- `client/tf_hostage_selftest.cpp`: `TestSeesZone`, `TestZoneRunReaction`.
- `game/primext/TACTICAL_FORCE.md`: "Zone seeking (P15cq.6)".
- No weapon, FGD, loadout, data-file, DB or environment change.

## Test cases

- `TestSeesZone`: ranges 20 / 20 / 10 m with 19.9 / 20.1 and 9.9 / 10.1 m, edge inside, out-of-range trait, Held and Lost allowed, every other control state refused, cowering, no line of sight, no route, distance 0.
- `TestZoneRunReaction`: no fight continue for every trait; fight near self / zone / both: cover (brave, neutral), scatter (coward); names; `CowardPicksTowardShooter` 0.24 true, 0.25 false, 250 of 1000.
- Server stage (cs_ map with hostages, bots): out of range stays; in range runs as escaping-alone (not being rescued) and is rescued with no leader; `fight`: cover then resume (brave, neutral), scatter with `toward=` then resume (coward) and 200 seeded rolls about a quarter.
- Existing tests touched: none (`TestReactToFight`, `TestHostageControl` unchanged).
- Evidence: the test stage on cs_ maps, a long bot round log read for `TFHOSTAGE home-track` and `zone-run`, a real-build smoke run.
