# P15ba.6: bots play VIP rounds: architecture design

- **Task:** `p15ba6-vip-bots/` (task 6 of 6). Feature **F15ba.6**.
- **Depends on:** `p15ba1` (the waypoint import, the zone entity), `p15ba2` (the VIP, `VipIndex`), `p15ba3` (the kit, the bot VIP's shield per OQ-3.2),
  `p15ba4` (the ban-aware round primary and pickups). Builds on P15o phases A to D (bots, perception, mission, classes), P14b waypoints, P15as.4 bot knife.
- **Branches:** fork `tf/p15ba6-vip-bots`; hl `features/p15ba6-vip-bots`.
- **Status: READY** (after tasks 1 to 4; OQ-3.2 resolved 2026-12-13: a bot VIP carries the shield on his back and never selects it). No existing test changes.
- **Author:** architect agent, 2026-12-13. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | The facts a bot gets | `tf_bot::MissionFacts` gains three fields with default member initialisers (so every existing `{ ... }` initialiser stays valid): `bool vipRound = false; int vipEnt = 0; bool vipAlive = false;`. `CVipMode::GetMissionFacts` fills them (`hasMission` stays false: the bomb mission code stays off). | The VIP's identity is public (the scoreboard shows it); his position is not in the facts. |
| D2 | Where the bot's VIP behaviour lives | A pure decision `tf_bot::DecideVip` in the new `game_shared/bot/tf_bot_vip.{h,cpp}` (testable like `tf_bot::Decide`), called by a new `CTfBot::VipMissionStep` from `MissionStep` **before** the "no bomb sites" early return when `f.vipRound`. | Keeps the bomb-defuse table untouched. |
| D3 | Escape route | `tf_bot_map::VipZoneNodes()`: the waypoint nodes flagged `kNodeGoal` that lie inside a `func_vip_safetyzone` box grown by 32 u (as_oilrig: node 82); none -> the node nearest the zone box centre in the largest connected part; no zone or no graph -> none. Computed once per map, log `TFBOT vip-zone nodes=<n> source=<goal|nearest|none>`. | The SyPB file marks the escape point as a goal node; the fallback works for a map whose waypoints lack the flag. |
| D4 | The bot VIP | Role **`Role::VipEscape`** (appended to `Role`, log name `vip-escape`): `MoveToPosition` to the nearest zone node along the graph with desire `kCarryRunDesire` (88: he keeps running past a far enemy, fights an enemy within `kFightFirstDist` 800 u or when hit), like the C4 carrier. Never picks up (task 3 refuses anyway; the perception's pickup task is off for the VIP). Never selects the shield: `WeaponUsable( Shield, ... )` returns false and the weapon rating skips class 10, so he fights with the Deagle, then the knife. | Q16 / F15ba.6. |
| D5 | Special Force bots | Role **Escort**: while the VIP is alive and more than `kVipEscortFar` (500 u) away, walk to the node nearest the VIP; within it, walk the VIP's own route toward the zone (they move with him); a `Rusher` personality and every bot when the VIP is a human who has not moved 3 s: hold a zone node (`Guard`). VIP dead or none: no VIP role (plain team rounds). Teammates know the VIP's position (a teammate's position is shared knowledge, `KnowSource::Team`; bots may know hidden positions, human 2026-12-03). | Q16: "escort or move toward the escape zone". |
| D6 | Rebel bots | Hunt and fight as in team rounds; the VIP is the preferred target: `TargetInfo` gains `bool isVip = false;` and `PickTarget` doubles the VIP's score like the C4 carrier's; with no enemy in view, a Rebel's `Hunt` goes to the VIP's last known position when its memory has one (a sighting, a hit, a sound), else the usual nearest known enemy, else roam. No camping order (smarter tactics are out of scope). | Q16: "prefer the VIP as a target". The bot knows only what it saw or heard: no wallhack for the hunt goal (it never uses the server source for the VIP). |
| D7 | Weapons | Task 4 already removes banned classes from the round primary and the pickup search; task 3 gives the bot VIP the kit and skips its round primary. This task only adds the shield exclusion of D4. | F15ba.6 criterion 5. |
| D8 | No waypoints | `tf_bot_nav::Available()` false: `VipZoneNodes` is empty, `DecideVip` returns no order, bots fight and roam as today; one `TFBOT vip-zone nodes=0 source=none (no waypoints)` line. Never a crash. | F15ba.6 edge. |

## 1. Goal

On as_oilrig with its waypoints, a bot VIP walks to the escape zone, Special Force bots escort him or head for the zone, and Rebel bots hunt with the
VIP as their favourite target.

## 2. Database / API / network / environment

None (server-side bots only). Cvars: none new.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_types.h`

```cpp
enum class Role : unsigned char { None = 0, Carry, Rush, Fetch, Escort, Guard, Escape, Defend, Hunt, Defuse, Cover, Search, VipEscape };	// P15ba.6: VipEscape appended
struct MissionFacts { /* existing six fields */ bool vipRound = false; int vipEnt = 0; bool vipAlive = false; };
```

### 3.2 `game_shared/bot/tf_bot_vip.{h,cpp}` (new, pure)

```cpp
namespace tf_bot
{
constexpr float kVipEscortFar = 500.0f;		// u: farther than this from the VIP, a Special Force escort walks to him
constexpr float kVipStillTime = 3.0f;		// s: a human VIP who has not moved this long: the escorts hold the zone
struct VipSelf { Team team; bool alive, isVip, rusher; float distToVip; float vipStillFor; bool hasZone; };
struct VipOrder { Role role; TaskId task; float desire; enum class Goal : unsigned char { None, Zone, Vip, VipRoute } goal; };
// no order outside Live, without a VIP round, for a dead bot or (except Hunt) without a zone; isVip -> VipEscape / MoveToPosition / Zone / kCarryRunDesire;
// Special Force: VIP dead or none -> None; rusher or a still human VIP -> Guard / Zone; farther than kVipEscortFar -> Escort / Vip; else Escort / VipRoute;
// Rebel -> Hunt (the hunt goal is the VIP's last known position when the caller has one).
VipOrder DecideVip( const MissionFacts &f, const VipSelf &s );
const char *RoleName( Role r );		// every role incl. "vip-escape" (the table that tf_bot_mission_run.cpp keeps locally moves here)
}
```

### 3.3 `game_shared/bot/tf_bot_combat.{h,cpp}`

```cpp
struct TargetInfo { int ent; float dist; bool facingMe, shooting, carriesC4, defusing; bool isVip = false; };	// PickTarget doubles a VIP like a C4 carrier
constexpr int kClassShield = 10;
// WeaponUsable: kClassShield -> false (never selected); RateWeapon: unchanged (class 10 is out of its table: 0)
```

### 3.4 Server

- `server/gamerules/tf_vip_mode.cpp` `GetMissionFacts`: D1.
- `server/bot/tf_bot_map.{h,cpp}`: `int VipZoneNodes( int *out, int max ); int NearestVipZoneNode( const Vector &from );` (D3; reset in the map's `LevelInit`).
- `server/bot/tf_bot_mission_run.cpp`: `VipMissionStep` (fills `VipSelf`: `isVip` = `mode->IsVip( pl )`, the distance to the VIP entity for Special Force
  bots only, the VIP's still time from his origin history; applies the order with the existing task stack, follower and `m_goalNode` / `m_huntPos`).
- `server/bot/tf_bot_brain.cpp`: `TargetInfo.isVip` from `mode->IsVip( target )`; the weapon choice honours `WeaponUsable( kClassShield )`.
- `server/bot/tf_bot_perception.cpp`: the pickup task is never offered to the VIP (`PickupEnabled` per bot).
- `server/bot/tf_bot.h`: `void VipMissionStep( CBasePlayer *pl, float now );` and the role log `TFBOT mission slot=<n> role=vip-escape|escort|guard|hunt`.

## 4. Files to create / change (fork)

`game_shared/bot/tf_bot_types.h`, `game_shared/bot/tf_bot_vip.{h,cpp}` (new), `game_shared/bot/tf_bot_combat.{h,cpp}`, `server/gamerules/tf_vip_mode.cpp`,
`server/bot/tf_bot_map.{h,cpp}`, `server/bot/tf_bot_mission_run.cpp`, `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot.h`,
`server/CMakeLists.txt`, `client/CMakeLists.txt` (the pure file for the self-test), `client/tf_bot_selftest.cpp`, `server/tf_vip_test.cpp`,
`TACTICAL_FORCE.md` ("Bots" section: the VIP rounds).

## 5. Edge cases

- A human VIP: Special Force bots escort him (D5); if he stays put, they hold the zone.
- The bot VIP is blocked by a closed elevator (as_oilrig has a `func_door` lift): the follower's existing stuck handling (P14b) re-plans; the evidence run watches it.
- The VIP dies: Special Force bots drop the VIP role at once (the round ends anyway).
- No Rebel: the bot VIP walks to the zone unopposed: SF win.
- Several zones: the nearest zone node by graph distance.
- Bots on any other mode: `vipRound` false: no change (regression on de_dust2_cz and fy_dust_c11).

## 6. Tests

### 6.1 Self-test (test build) `client/tf_bot_selftest.cpp`

- `TestBotVipDecide`: every branch of 3.2 (not Live, no VIP round, dead bot, no zone for the VIP and for an escort, VIP bot, SF far / near / rusher / still human,
  SF with the VIP dead, Rebel).
- `TestBotVipTarget`: two seen enemies at 500 and 300 u, the farther one the VIP -> the VIP is picked; equal VIP and C4 flags behave as today; the existing
  `TargetInfo` initialisers still compile (6 values).
- `TestBotShieldNeverUsable`: `WeaponUsable( kClassShield, ... )` false in every combination; `RateWeapon( 10, ... )` 0.
- `RoleName( Role::VipEscape )` = "vip-escape", every other role keeps its log name.

### 6.2 `tf_test_vip` stages

`zonenodes` (prints `VipZoneNodes`: as_oilrig -> node 82, source goal); `botvip` (forces a bot VIP and prints its role and goal node each second for 20 s).

### 6.3 Existing tests that must change

None.

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture; the host spectates)

1. Self-tests green.
2. MP as_oilrig, `tf_bot_quota 8`, `mp_roundtime 5`, 6 rounds with a forced bot VIP: the `TFBOT mission ... role=vip-escape` line, the VIP's path toward node 82,
   at least one round ending `why=vip-escaped` by the bot alone (or, if the Rebels always win, the log showing the VIP reached the zone area once: the follow-up is
   tuning); `role=escort` / `guard` for Special Force bots; Rebels firing at the VIP first when two targets are in view (`TFBOT target` lines).
3. The bot VIP never holds the shield (log) and never picks anything up; no bot carries a banned weapon (`tf_test_vip banbot`).
4. A human VIP (`tf_test_vip pick 1`): Special Force bots come to him (screenshots from above / behind).
5. The waypoint file renamed away: bots join and fight, `TFBOT vip-zone nodes=0 source=none`, no crash.
6. Regression: de_dust2_cz bomb defuse bot round and fy_dust_c11 team round unchanged (role lines as before).
7. Real-build smoke: MP as_oilrig with bots for 2 rounds, no `Host_Error`.

## 7. Done when

All self-tests pass; x64 test and real builds succeed; evidence 6.4 in the plan; fork PR merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md updated.
