# P15cq.5: When its leader is killed: coward, neutral and brave hostages: architecture design

- **Task:** `19. P15cq.5 When its leader is killed`; feature: the human's item 8; decisions H70, H71, H72, H76; replaces H23's "it stays".
- **Depends on:** P15cq.2 (poses), P15cq.3 (Lost, GoingHome, the Rebel's Use). Fork `tf/p15cq5-hostage-lost`; hl `features/p15cq5-hostage-lost`.
- **Followed by:** P15cq.6 (zone seeking reuses the Lost services), P15cq.9 (Rebel bots send strays home).

## Goal

A hostage whose Special Force leader dies (Lost) acts by its characteristic: the coward runs about at random and goes home near a Rebel;
the brave and the neutral take cover near where the leader died and go home when a Rebel aims at (brave) or sees (neutral) them, or uses them.

## Findings

- The P15cm.3 cover search (`StepCoverPick`, `PickCover`: reachable, out of sight of a point, at most 15 m, a few path searches per think) and
  the H11 aim timers (`m_aim[33]`, `StepAim`) and the H9 / H10 sight tests (`SenseTick`) already exist per hostage.
- The random spot needs reachable nodes: `tf_nav_world` (waypoints win) gives nodes within a radius and path lengths.

## Design

| # | Decision |
|---|---|
| D5.1 | **Pure module** `game_shared/tf_hostage_lost.h/.cpp`: `enum class LostPlan { CoverNearDeath, RandomRuns }`; `LostPlan LostPlanFor( Trait t )` (Coward -> RandomRuns; Neutral, Brave -> CoverNearDeath). Constants: `kLostCoverRadius` 15 m, `kCowardRunMin` 8 m, `kCowardRunMax` 20 m, `kCowardRuns` 3, `kCowardRebelNear` 5 m, `kCowardRebelSeen` 10 m, `kNeutralRebelSeen` 10 m. |
| D5.2 | **Going home** (pure): `struct RebelNear { float dist; bool seen; bool aimedLongEnough; bool used; };` `bool GoesHome( Trait t, const RebelNear &nearest )`: `used` -> true for every trait (H76; the Use itself makes it LedByRebel, which goes home with him); Coward: `dist <= kCowardRebelNear || ( seen && dist <= kCowardRebelSeen )`; Neutral: `seen && dist <= kNeutralRebelSeen`; Brave: `aimedLongEnough` (the H11 rule, `StepAim` true, for a **Rebel** only). A ghost Rebel counts (he is a Rebel; seen only if his ghost look is visible, the `SeesFor` ghost rule applies to the "seen" tests). |
| D5.3 | **Coward random runs:** on Lost, it picks a random reachable node at a path distance in [8, 20] m from where it stands (at most 8 candidates tried per think, uniform pick; a node whose straight line passes within 3 m of a living Special Force player is allowed: it is random), runs there (`RunScared`), and repeats until 3 runs are done, then cowers (`CowerInto` -> `CowerLoop`) where it is. No candidate within 3 s: it cowers where it is. `TFHOSTAGE lost ent=%d trait=coward run=%d goal=(...)` per run. |
| D5.4 | **Brave / neutral cover:** on Lost it records the death spot of its leader (`m_leaderDeathSpot`, the leader's origin at his death) and runs the existing cover picker with that spot as the fight point and the search centred on it (`kLostCoverRadius`), sneaks there (`SneakWalk`), then holds (`SneakIdle`, or `CrouchScared` while a fight is near). No cover found: it crouches where it is. `TFHOSTAGE lost ent=%d trait=%s cover=(...)`. |
| D5.5 | **Checking Rebels** in `SenseTick` (already per player, 0.1-0.3 s cadence): for a Lost hostage it fills `RebelNear` from the nearest living Rebel (distance, the existing eye-to-eye line of sight, its aim timer); `GoesHome` true -> event `SentHome` (P15cq.3: GoingHome; afraid walk home) with a `TFHOSTAGE lost ent=%d home why=near|seen|aim` line. |
| D5.6 | **Calls:** a Special Force call works on a Lost hostage with every P15cm.3 / .4 rule (a coward still needs 2 m; the H32 refusal kept). A Rebel's Use within 2 m makes it LedByRebel (P15cq.3). |
| D5.7 | **Gunfights** while Lost keep H21 / H22 (a coward already in random runs ignores a new flee and keeps its run plan; a neutral or brave in cover stays). |
| D5.8 | **Multiplayer only** (hostages do not exist in single-player). The leader death is the `LeaderDied` / `LeaderLeft` event of P15cq.3. |

## Database / API / environment changes

None / none / none.

## Tests to define

- `client/tf_hostage_selftest.cpp` new **`TestLostPlan`**: `LostPlanFor` for the three traits and an out-of-range one (CoverNearDeath).
- New **`TestGoesHome`**: coward at 4.9 m unseen -> home, 5.1 m unseen -> not, 9.9 m seen -> home, 10.1 m seen -> not; neutral seen 9.9 m ->
  home, unseen 2 m -> not; brave seen 1 m not aimed -> not, aimed -> home; `used` -> home for every trait.
- Server stage `tf_test_hostage lost` on `cs_office`, one run per trait: a Special Force bot leads the hostage, is killed by the test (`kill`);
  coward: up to 3 run lines then cower, then a Rebel bot walks within 5 m -> home line, Held at its spot; brave: cover line within 15 m of the
  death spot, a Rebel stands in sight without aiming -> stays, aims -> home; neutral: cover, a Rebel in sight within 10 m -> home. A
  Special Force bot re-calls a Lost brave (follow line).
- Evidence screenshots: a brave in cover near a body, a coward cowering after its runs.
- **Existing tests that change:** none (H23's "stays" was not pinned by a self-test; the P15cm.3 stage step "leader dies -> stays" in
  `tf_hostage_test.cpp` is updated to the new behaviour, approved under H80).

## Files to create / change

- `game_shared/tf_hostage_lost.h/.cpp` (new; client, server, menu lists)
- `server/npc/npc_hostage.h/.cpp` (`ServiceLost`, the coward runs, the cover near the death spot, `SenseTick` Rebel checks)
- `server/tf_hostage_test.cpp`, `client/tf_hostage_selftest.cpp`, `game/primext/TACTICAL_FORCE.md`

## Contract

```cpp
namespace tf_hostage_lost {
constexpr float kLostCoverRadius = 15.0f * 39.37f, kCowardRunMin = 8.0f * 39.37f, kCowardRunMax = 20.0f * 39.37f;
constexpr int kCowardRuns = 3;
constexpr float kCowardRebelNear = 5.0f * 39.37f, kCowardRebelSeen = 10.0f * 39.37f, kNeutralRebelSeen = 10.0f * 39.37f;
enum class LostPlan : unsigned char { CoverNearDeath = 0, RandomRuns };
LostPlan LostPlanFor( tf_hostage_rules::Trait t );
struct RebelNear { float dist; bool seen; bool aimedLongEnough; bool used; };
bool GoesHome( tf_hostage_rules::Trait t, const RebelNear &r );
}
```

## Done when

The self-tests pass, the stage logs each trait's case end to end, the screenshots are sent, x64 builds clean, the real-build smoke clean,
`TACTICAL_FORCE.md` describes the Lost behaviour.
