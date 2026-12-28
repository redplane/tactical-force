# P15cq.5 implementation plan: When its leader is killed

Design: `architecture-design.md` (D5.1 to D5.8; decisions H70 to H72, H76, H80). The human approved the whole P15cq series and asked to proceed without a plan gate.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cq5-hostage-lost` from `tf-base-422`; hl branch `features/p15cq5-leader-killed`)
- `game_shared/tf_hostage_lost.h/.cpp` (new; in the client, server and menu CMake lists): `LostPlan`, `LostPlanFor`, `LostPlanName`, `RunLengthOk`, `RebelNear`, `GoHomeWhy` ("used", "near", "seen", "aim"), `GoesHome`, the constants.
- `server/npc/npc_hostage.h/.cpp`: `BeginLost`, `ServiceLost` (coward random runs then cower; brave / neutral cover within 15 m of the death spot, sneak, hold), `PickRunGoal`, `SendHome`, `BuildCoverCandidates` (the P15cm.3 candidate search of `StartFlee`, now with a centre and a radius), `m_leaderDeathSpot` recorded in `ServiceLeader`, the Rebel checks in `SenseTick`, poses (`sneak_walk`, `sneak_idle`, scared run / afraid walk home), a Lost coward in its runs ignores a new flee (D5.7).
- `server/tf_hostage_test.cpp`: new stages `lost-coward`, `lost-neutral`, `lost-brave`; the stage `leader-dead` expects Lost with a plan instead of "stays" (approved H80).
- `client/tf_hostage_selftest.cpp`: `TestLostPlan`, `TestGoesHome` (new).
- `game/primext/TACTICAL_FORCE.md`: a Lost paragraph.
- hl: the `game/primext` gitlink bump. No FGD change (no weapon, no entity).

## Test cases
- `TestLostPlan`: the three traits and out-of-range ones, names, constants, `RunLengthOk` edges.
- `TestGoesHome`: coward 4.9 / 5.1 m unseen, 9.9 / 10.1 m seen; neutral seen 9.9 / 10.1 m, unseen 2 m; brave seen 1 m not aimed / aimed; Use for every trait; out-of-range trait.
- Stages `lost-<trait>` on `cs_office` (checks listed in the stage comment), `leader-dead` (changed).
## Existing tests touched
`tf_test_hostage leader-dead` (the P15cm.3 stage "leader dies -> stays"): now expects Lost with the plan running (approved, H80).
## Database impact / environment variables
None.
