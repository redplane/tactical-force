# P15cq.3: Hostage control: a Rebel leads a hostage home: architecture design

- **Task:** `17. P15cq.3 Hostage control - a Rebel leads a hostage home`; feature: the human's item 9 (the Rebel's Use, "whoever last used the
  hostage and leads it"); decisions H57, H75, H76, H77, H80.
- **Depends on:** P15cq.2 (poses). Fork `tf/p15cq3-hostage-control`; hl `features/p15cq3-hostage-control`.
- **Followed by:** P15cq.4 (punishments read `BeingRescued`), P15cq.5 (Lost behaviour), P15cq.7 (radar reads `RadarTeam`), P15cq.9 (bots).

## Goal

Every hostage has one control state that says who controls it; a Rebel's close Use makes it follow him home; the state decides rescue, and
later the minimap and the punishments.

## Findings

- `DecideCall` returns `ScaredOnly` for any non-Special Force caller (H19). `CNpcHostage` follows one leader (`m_hLeader`, `m_bFollowing`);
  `ServiceLeader` stops following when the leader dies, leaves or changes team (H23). The rescue check in `MonsterThink` runs while it follows
  **any** leader. The round-start spot is in the hostage record (`tf_hostage_server::Record::origin`).
- Bots call with `HostageTask::Call` (Use at 1.6 m, `kCallStand`), through the same `Call` path.

## Design

| # | Decision |
|---|---|
| D3.1 | **New pure module** `game_shared/tf_hostage_control.h/.cpp` (client, server, menu builds like `tf_hostage_rules`). `enum class Control { Held = 0, GoingHome, LedByRebel, LedBySf, Lost, EscapingAlone, Rescued, Dead, Count }`. `enum class Event { RoundStart, SfFollow, RebelFollow, LeaderDied, LeaderLeft, SentHome, ArrivedHome, StoppedByRebel, StoppedBySf, ZoneRunStart, ZoneRunEnd, Rescued, Killed }`. `Control Transition( Control from, Event e )` is the whole table below (unknown pairs keep `from`). |
| D3.2 | **Transitions:** RoundStart -> Held (any). SfFollow -> LedBySf (from Held, GoingHome, LedByRebel, Lost, EscapingAlone, LedBySf: a take-over). RebelFollow -> LedByRebel (from Held, GoingHome, Lost, EscapingAlone; **never from LedBySf**, H76). LeaderDied: LedBySf -> Lost; LedByRebel -> GoingHome (it was being taken home). LeaderLeft (disconnect / team change): LedBySf -> Lost, LedByRebel -> GoingHome. StoppedBySf (his second Use): LedBySf stays LedBySf (H18 stop; still his while he lives, H59). StoppedByRebel: LedByRebel -> GoingHome (H77). SentHome (P15cq.5: a Rebel aimed at / seen by / near a Lost hostage) -> GoingHome (from Lost, EscapingAlone, Held). ArrivedHome (within 3 m of the hold spot) -> Held (from GoingHome, LedByRebel). ZoneRunStart -> EscapingAlone (from Held, Lost; P15cq.6). ZoneRunEnd (gave up / took cover and lost the zone) -> Lost if it was Lost before, else Held (the module keeps that as a second field, see D3.3). Rescued -> Rescued; Killed -> Dead (from any living state). |
| D3.3 | **State record** per hostage: `struct ControlState { Control now; Control beforeRun; int leader; Team leaderTeam; float since; };` with `void Apply( ControlState &s, Event e, int leader, float now )` (sets `leader` 0 when the state has no leader). |
| D3.4 | **Queries:** `bool BeingRescued( Control c )` = `c == LedBySf` (H57). `RadarTeam RadarTeamFor( Control c )` (`Rebels` for Held, GoingHome, LedByRebel; `SpecialForce` for LedBySf; `Nobody` otherwise; used by P15cq.7). `bool RescuableInZone( Control c )` = LedBySf or EscapingAlone (a Rebel-led or going-home hostage that crosses a zone is **not** rescued). `bool CountsAsHeld( Control c )` = Held, GoingHome, LedByRebel. |
| D3.5 | **The Rebel's Use** (H76): `DecideCall` gains a row before `ScaredOnly`: caller a Rebel, dist <= `kCloseRange` (2 m), line of sight, the hostage not `LedBySf` with a living leader, not cowering in a P15cm.3 flee from a fight -> `RebelLead`; a Rebel who already leads it -> `StopFollow` (then StoppedByRebel); a Rebel beyond 2 m or on a Special Force-led hostage -> `ScaredOnly` (as H19). No roll, no lock, every trait (the brave and neutral Lost hostages are sent home this way too, H72). `CallFacts` gains `controlLedBySf` and `callerLeadsIt`. `CallResult::RebelLead` is appended (`CallResultName` "rebel-lead"). |
| D3.6 | **Following a Rebel** uses the existing follow code (distance rules, routes, narrow-link turns, crouch with the leader) with the Rebel as leader. Within `kHomeRadius` = 3 m (118 u) of its hold spot it stops following (ArrivedHome -> Held) and idles there. A GoingHome hostage walks (afraid walk when sent by a gun, walk otherwise) to its hold spot on the hostage routes and becomes Held on arrival; with no route it waits and re-plans every second (as H42). |
| D3.7 | **Hold spot** = `Record::origin` of its map record (`tf_hostage_server::HoldSpot( hostage )`); the hostage keeps it in `m_holdSpot` at spawn. |
| D3.8 | **Special Force call** keeps every P15cm.3 / P15cm.4 rule (rolls, 2 m, lock, refusal, gunfight); its target may now be Held, GoingHome, Lost, LedByRebel or EscapingAlone; a take-over from a Rebel leader is allowed (SfFollow). |
| D3.9 | **Leader death / leave:** `ServiceLeader` raises `LeaderDied` / `LeaderLeft` instead of "stays where it is"; this task gives Lost the H23 behaviour (it stays, `ScaredFollow` pose) and LedByRebel -> GoingHome; P15cq.5 replaces the Lost behaviour. |
| D3.10 | **Rescue:** the rescue check runs when `RescuableInZone( now )`; an EscapingAlone rescue gives no frag (P15cq.6 starts that state). |
| D3.11 | **Log:** one `TFHOSTAGE control ent=%d from=%s to=%s event=%s leader=%d team=%d` line per change; the state is never sent to clients except through P15cq.7's per-team radar entries. `tf_hostage_server::ControlOf( CBaseEntity *hostage )` for the server code and bots. |

## Database / API / environment changes

None / none / none.

## Tests to define

- New `client/tf_hostage_selftest.cpp` **`TestHostageControl`**: every (state, event) pair of D3.2 (the full table, including the refused
  `RebelFollow` from LedBySf and the unknown pairs that keep the state); `BeingRescued`, `RadarTeamFor`, `RescuableInZone`, `CountsAsHeld` for
  every state; `Apply` clears the leader for leader-less states; the names (`ControlName`, `EventName`) and out-of-range values.
- **`TestDecideCall`** (changed, approved H80): a Rebel at 1.9 m with line of sight -> `RebelLead` for each trait; at 2.1 m -> `ScaredOnly`; on a
  hostage led by a living Special Force member -> `ScaredOnly`; the Rebel leader's second Use -> `StopFollow`; every Special Force row unchanged.
- Server stage `tf_test_hostage control` on `cs_office`: a Rebel bot uses a held hostage (rebel-lead), walks 10 m away and back: the hostage
  follows, is Held again within 3 m of its spot; a Special Force bot takes it over on the way (LedBySf); the Special Force bot is killed (Lost);
  the Rebel leads a hostage through a rescue zone: not rescued; a Special Force-led one is. Each step checks the `TFHOSTAGE control` lines.
- **Existing tests that change (approved, H80):** `TestDecideCall` (the Rebel rows). `TestHostageMode`/`TestHostageFilter` unchanged.

## Files to create / change

- `game_shared/tf_hostage_control.h/.cpp` (new; client, server and menu CMake lists)
- `game_shared/tf_hostage_rules.h/.cpp` (`CallFacts`, `CallResult::RebelLead`, `DecideCall`)
- `server/npc/npc_hostage.h/.cpp` (state record, Rebel lead, going home, hold spot, rescue gate, leader events)
- `server/tf_hostage_server.h/.cpp` (`HoldSpot`, `ControlOf`), `server/tf_hostage_test.cpp`
- `client/tf_hostage_selftest.cpp`; `game/primext/TACTICAL_FORCE.md` (the call paragraph: the Rebel's Use)

## Contract

```cpp
namespace tf_hostage_control {
enum class Control : unsigned char { Held = 0, GoingHome, LedByRebel, LedBySf, Lost, EscapingAlone, Rescued, Dead, Count };
enum class Event : unsigned char { RoundStart = 0, SfFollow, RebelFollow, LeaderDied, LeaderLeft, SentHome, ArrivedHome, StoppedByRebel,
	StoppedBySf, ZoneRunStart, ZoneRunEnd, Rescued, Killed, Count };
enum class RadarTeam : unsigned char { Nobody = 0, Rebels, SpecialForce };
constexpr float kHomeRadius = 3.0f * 39.37f;
struct ControlState { Control now = Control::Held; Control beforeRun = Control::Held; int leader = 0; float since = 0.0f; };
Control Transition( Control from, Event e );
void Apply( ControlState &s, Event e, int leader, float now );
bool BeingRescued( Control c );
RadarTeam RadarTeamFor( Control c );
bool RescuableInZone( Control c );
bool CountsAsHeld( Control c );
const char *ControlName( Control c );	// "held" "going-home" "led-rebel" "led-sf" "lost" "escaping" "rescued" "dead"; "" out of range
const char *EventName( Event e );
}
```

## Done when

`TestHostageControl` and the changed `TestDecideCall` pass, the stage logs every transition, a human Rebel can lead a hostage home in a
listen-server run (screenshot), x64 real and test builds are clean, the real-build smoke is clean, `TACTICAL_FORCE.md` describes the
control states.
