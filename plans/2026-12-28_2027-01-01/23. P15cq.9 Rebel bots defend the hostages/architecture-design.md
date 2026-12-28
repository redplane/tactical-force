# P15cq.9: Rebel bots defend the hostages, hunters chase a rescue, guards take strays home: architecture design

- **Task:** `23. P15cq.9 Rebel bots defend the hostages`; feature: the human's observation, item 2, answers to Q7, Q9, Q23; decisions H63,
  H64, H65, H78, H79 (the Q7 / Q9 point and Q23 resolved by the human 2026-12-28); changes H37.
- **Depends on:** P15cq.1 (frags, pick-up), P15cq.3 (`ControlOf`, the Rebel's Use), P15cq.4 (a frag on a held hostage punishes),
  P15cq.5 (Lost hostages). Fork `tf/p15cq9-rebel-defence`; hl `features/p15cq9-rebel-defence`.

## Goal

Rebel bots stay with the hostages: every one guards from cover within 15 m, fights from there with a short leash, and only when a hostage is
being rescued do some split off to hunt the rescuer; guards take stray hostages home.

## Findings

- `tf_bot::HostageGuardCount( n )` = round( 0.7 n ), at least 1; `tf_bot_team::HostageUpdate` deals the guards over the groups
  (`GroupHostages`, at most 4); the rest have `Role::None` and hunt. A guard pushes `TaskId::Camp` on a node within `kGuardRadius` 10 m
  (`tf_bot_mission_run.cpp:628-635`); the task stack lets `FightEnemy` (85) chase a seen enemy anywhere.
- Rebel bots never target a hostage and keep firing through one (H37 as changed 2026-12-27: `HoldsFireForHostage( shooterIsRebel )` is
  false for a Rebel); grenade throws check `HostageNearBlast` only for Special Force (hold-fire rule). `HostageInLineOfFire` takes a list of
  hostage feet and heights: the caller chooses which hostages count.
- Ghost on cs_: the Rebel bots are ghosts with their own P15cf brain.

## Design

| # | Decision |
|---|---|
| D9.1 | **Every Rebel bot guards** (H64): `HostageGuardCount( n ) = n` (0 for none). `kGuardRadius` 10 m -> **15 m**. Guards are dealt over the groups by the number of living hostages in each (a group with more hostages gets more guards; every group with a living hostage at least one while there are enough bots), and inside a group over its **entrances**. |
| D9.2 | **Entrances** (pure helper in `tf_bot_hostage`): `int Entrances( const float centre[3], ... )` is computed once per round from the navigation: the graph nodes at path distance 15 m from the group centre that lie on a route from any Special Force spawn to the centre (the last-15 m nodes of up to 3 diverse routes, reusing P15cq.10's route search when it lands, else the main route plus the H35 second route); each guard of the group gets a camp / cover node within 15 m of the centre with a line of sight to its entrance (`tf_bot_map` cover nodes preferred). A group with one entrance: all its guards watch it from different nodes. |
| D9.3 | **Leash** (pure): `bool LeashAllowsChase( float targetDistFromCentre, float myDistFromCentre )` = both within `kGuardRadius + kGuardLeash` (15 + 8 = 23 m). A guard fights a seen enemy from its post and follows him only while the leash allows; beyond it the fight task is dropped (it keeps shooting while it sees him) and the bot walks back to its post (`TFBOTH leash slot=%d back dist=%.0f`). Implemented as a guard check in the `FightEnemy` move step for `Role::GuardHostages` (aim and fire unchanged). |
| D9.4 | **No hunting while held:** a Rebel bot never has `Role::None` in a hostage round while a hostage group lives; when every hostage of its group is dead, rescued or led away by Special Force, it is re-dealt to another living group; with no hostage left not rescued it hunts as before. |
| D9.5 | **Hunters** (H65): when a hostage is `LedBySf`, `tf_bot_team` assigns **hunters**: per led group (one leader), `HuntersFor( rescues, rebelBots )` = 1 per leader, 2 when the leader leads 2 or more hostages, at most half of the living Rebel bots (rounded down, at least 1 when any rescue runs), picked among the guards nearest by path to the leader (never the last guard of a group that still holds a hostage). A hunter gets `Role::HuntRescue` and moves to the leader's server-known position (the bot exemption, P13q: bots may know positions) along the shortest path, fights normally on sight, and returns to guarding when the leader dies, the hostage is rescued, or after 45 s (`kHuntMaxS`). `TFBOTH hunt slot=%d leader=%d start|end why=...`. |
| D9.6 | **Protected hostages** (H63): pure `bool RebelProtects( tf_hostage_control::Control c )` = every living state but `LedBySf` (Held, GoingHome, LedByRebel, Lost, EscapingAlone). `HoldsFireForHostage( shooterIsRebel )` is replaced by `bool HoldsFireFor( bool shooterIsRebel, Control c )`: a Special Force shooter holds for every hostage (P15cm.6 unchanged); a Rebel shooter holds for a protected one and **not** for a Special Force-led one. The Rebel bots' line-of-fire and frag checks pass only the protected hostages to `HostageInLineOfFire` / `HostageNearBlast`. No Rebel bot ever targets a protected hostage. |
| D9.6b | **Hunter target** (H78): a hunter's candidate targets are the leader and the hostages he leads that the hunter sees. Pure `struct HuntPickIn { bool leaderShootable; bool hostageShootable; bool lastHostageWins; float hostageZoneDist; };` `enum class HuntPick { None, Leader, Hostage }; HuntPick HunterPick( const HuntPickIn &in )`: `hostageShootable && lastHostageWins` -> Hostage (H60: the Rebels win the round); `leaderShootable` -> Leader; `hostageShootable && hostageZoneDist <= kHuntZoneShot` (5 m) -> Hostage (stop the rescue; its leader is punished, H59); else None (keep chasing). "Shootable" = seen, in range, no protected hostage in the line of fire. `lastHostageWins` = the counts say this hostage is the only living, not rescued one and `rescued == 0` (`tf_hostage_server::Counts`). A non-hunter Rebel bot fights the leader as any enemy and may hit a led hostage in the line, but does not pick it on purpose. Log `TFBOTH hunt slot=%d pick=leader|hostage why=last-wins|zone|leader`. |
| D9.7 | **Strays home** (H79, approved): a guard (not a hunter), with no enemy seen in the last 3 s, that sees a hostage in state Lost or EscapingAlone within its guard area + 20 m (35 m of the centre) walks to it, presses Use within 2 m (the P15cq.3 Rebel lead; bots use the same `Call` path as `HostageTask::Call`), leads it to its hold spot (walking, the P15cm.6 leader-lag rules reused: `LeaderLagAction`), then returns to its post. One bot per stray (claimed). Bots do not use the aim trick (a brave they happen to aim at still goes home by the P15cq.5 rule). `TFBOTH stray slot=%d ent=%d fetch|lead|home`. |
| D9.8 | **Frags** (H63): a Rebel bot throws a frag at Special Force approaching its post (the existing grenade decision), but never when the blast radius at the landing point reaches a **protected** hostage (D9.6; it would be punished, P15cq.4). A Special Force-led hostage near the blast does not stop the throw. Special Force bots have no frag (P15cq.1). |
| D9.9 | **Pick-up** (P15cq.1): a guard may go for a stronger weapon within a 15 m route when no enemy is seen; it counts as off-post and returns. |
| D9.10 | **Ghost on cs_:** ghost Rebel bots keep the P15cf behaviour (no guard / leash / hunter change). |

## Database / API / environment changes

None / none / none.

## Tests to define

- `client/tf_bot_selftest.cpp` **hostage guard row** (changed, approved H80): `HostageGuardCount( 0 / 1 / 2 / 5 / 10 / -3 ) == 0 / 1 / 2 / 5 /
  10 / 0` ("every Rebel bot guards"); new rows: `kGuardRadius` is 15 m; `LeashAllowsChase` at 22.9 / 23.1 m; `HuntersFor` (no rescue 0; 1
  leader 1; a leader with 2 hostages 2; 3 leaders and 4 bots -> 2, half rounded down; 1 bot with a rescue -> 1); `RebelProtects` for every
  control state; `HoldsFireFor` (Special Force shooter: every state holds; Rebel shooter: every state but LedBySf holds); `HunterPick` (last
  hostage shootable -> Hostage even with the leader shootable; leader shootable -> Leader; leader not shootable and hostage at 4.9 / 5.1 m of
  a zone -> Hostage / None; nothing shootable -> None); guards per group by hostage count (D9.1).
- New **`TestEntrancesPick`** on a small synthetic graph (pure): two routes into a centre give two entrance nodes; one route gives one.
- Server stages `tf_test_hostage defend` on `cs_office` and `cs_italy`: 5 Rebel bots, 0 Special Force: every bot logs `role=guard-hostages`
  within 15 m; a Special Force bot walks in: guards fire from posts, a chase stops at the leash (`leash ... back` line); a staged Special Force
  lead (P15cq.3 stage helper): hunter lines, a hunter shoots the leader (`pick=leader`), returns after the leader dies; the same with the led
  hostage as the only living one and none rescued: `pick=hostage why=last-wins` and `TFROUND winner=rebel why=last-hostage-killed`; a Rebel bot
  facing a Special Force player with a held hostage in the line holds fire (log), with a led hostage in the line fires; a Lost brave hostage near a guard:
  `stray ... fetch|lead|home` and the hostage Held at its spot; a frag decision with a held hostage in the radius: not thrown (log).
- Natural evidence: 10 rounds of 5 v 5 bots on `cs_office` and `cs_italy` before and after: the number of Rebel bot deaths farther than 23 m
  from any hostage group (from `TFBOT death` lines) drops; rounds and winners reported.
- **Existing tests that change (approved, H80):** the `HoldsFireForHostage` rows in `tf_bot_selftest.cpp` (replaced by `HoldsFireFor`); the guard-share row in `tf_bot_selftest.cpp` (line about "70 % of the Rebel bots"); the
  P15cm.6 stage check of `kGuardRadius` in `server/bot/tf_bot_hostage_test.cpp` (10 m -> 15 m).

## Files to create / change

- `game_shared/bot/tf_bot_hostage.h/.cpp` (counts, radius, leash, hunters, hunter target, entrances), `game_shared/bot/tf_bot_types.h`
  (`Role::HuntRescue`, its name)
- `server/bot/tf_bot_team.cpp` (deal by hostage count and entrance, hunters), `server/bot/tf_bot_hostage_run.cpp` (guard, hunter, stray steps),
  `server/bot/tf_bot_mission_run.cpp` (camp node within 15 m facing an entrance), the fight move step (leash), `server/bot/tf_bot_grenade_run.cpp`
  (frag safety)
- `server/bot/tf_bot_hostage_test.cpp` (stages), `client/tf_bot_selftest.cpp`, `game/primext/TACTICAL_FORCE.md`

## Contract

```cpp
namespace tf_bot {
constexpr float kGuardRadius = 15.0f * kHostageUnitsPerMeter, kGuardLeash = 8.0f * kHostageUnitsPerMeter;
constexpr float kStrayReach = 20.0f * kHostageUnitsPerMeter, kHuntMaxS = 45.0f;
int HostageGuardCount( int rebelBots );			// every Rebel bot (0 for none)
bool LeashAllowsChase( float targetDistFromCentre, float myDistFromCentre );
int HuntersFor( const int *hostagesPerLeader, int leaders, int livingRebelBots );
constexpr float kHuntZoneShot = 5.0f * kHostageUnitsPerMeter;
bool RebelProtects( tf_hostage_control::Control c );
bool HoldsFireFor( bool shooterIsRebel, tf_hostage_control::Control c );	// replaces HoldsFireForHostage
struct HuntPickIn { bool leaderShootable; bool hostageShootable; bool lastHostageWins; float hostageZoneDist; };
enum class HuntPick : unsigned char { None = 0, Leader, Hostage };
HuntPick HunterPick( const HuntPickIn &in );
int DealGuards( const int *livingPerGroup, int groups, int bots, int *outPerGroup );
}
```

## Done when

The self-tests pass, the stages log every behaviour on both maps, the natural rounds show the Rebel bots staying near the hostages, x64
builds clean, the real-build smoke clean, `TACTICAL_FORCE.md` describes the defence (and the H37 change for protected hostages).
