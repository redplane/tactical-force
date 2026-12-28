# P15cq.3 implementation plan: Hostage control, a Rebel leads a hostage home

Design: `architecture-design.md` (D3.1 to D3.11, decisions H57, H75 to H77, H80). The human approved the whole P15cq series and asked to proceed without a plan gate.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cq3-rebel-leads-hostage` from `tf-base-419`; hl branch `features/p15cq3-rebel-leads-hostage`)
- `game_shared/tf_hostage_control.h/.cpp` (new; in the client, server and menu CMake lists): `Control`, `Event`, `ControlState`, `Transition`, `Apply`, `BeingRescued`, `RadarTeamFor`, `RescuableInZone`, `CountsAsHeld`, `ControlName`, `EventName`, `kHomeRadius`.
- `game_shared/tf_hostage_rules.h/.cpp`: `CallResult::RebelLead` ("rebel-lead"), `CallFacts::controlLedBySf`, the Rebel rows of `DecideCall` (the existing `callerIsLeader` carries "a Rebel who already leads it": no second flag).
- `server/npc/npc_hostage.h/.cpp`: the `ControlState` record, `RaiseControl` (one log line per change), hold spot, `ServiceLeader` (LeaderDied / LeaderLeft for a Special Force or Rebel leader, also a Special Force leader who only stopped it), `ServiceHome` (Rebel-led, back within 3 m: Held), `ServiceGoHome` (walks to the hold spot), Rebel call result, stop events, rescue gate `RescuableInZone`, Rescued and Killed events, no "seen by" announcements while going home.
- `server/tf_hostage_server.h/.cpp`: `ControlOf`, `HoldSpot`.
- `server/tf_hostage_test.cpp`: the stage `tf_test_hostage control`.
- `client/tf_hostage_selftest.cpp`: `TestHostageControl` (new), `TestDecideCall` (the Rebel rows).
- `game/primext/TACTICAL_FORCE.md`: the call paragraph and a Control paragraph.
- hl: the `game/primext` gitlink bump; no FGD change (no weapon, no entity).

Deviation from D3.5, noted: a Rebel within 2 m also leads a cowering hostage (as Special Force does, H22, and H76 says "always works"); with the D3.5 wording a Rebel-led coward that fled would hide for ever.

## Test cases
- `TestHostageControl`: every (state, event) pair of D3.2, refused RebelFollow from LedBySf, stop by Special Force keeps it, Rescued and Dead are final, out-of-range values; `Apply` leader and `since` rules, zone run memory (from Held and from Lost); queries for every state; names and out-of-range names; `kHomeRadius`.
- `TestDecideCall` (changed, approved H80): a Rebel at 1 m, 1.9 m (every trait, with lock, refusal and a gunfight set) -> `RebelLead`; at 2.1 m, with no line of sight, on a Special Force-led hostage -> `ScaredOnly`; cowering -> `RebelLead`; the Rebel leader's second Use -> `StopFollow`; every Special Force row unchanged; `CallResultName`.
- Server stage `tf_test_hostage control` on `cs_office` (one `TFHOSTAGETEST control` line and the `TFHOSTAGE control` lines).
## Existing tests touched
`TestDecideCall`: the one row "a Rebel at 1 m -> ScaredOnly (H19)" now expects `RebelLead` (approved, H80). The stage `rebel-use` (a Rebel at 3 m) still passes unchanged.
## Database impact / environment variables
None.
