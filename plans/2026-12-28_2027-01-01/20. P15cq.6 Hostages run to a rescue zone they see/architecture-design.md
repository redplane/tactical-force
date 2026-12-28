# P15cq.6: Hostages run to a rescue zone they see: architecture design

- **Task:** `20. P15cq.6 Hostages run to a rescue zone they see`; feature: the human's item 7; decisions H57, H73, H74.
- **Depends on:** P15cq.5 (the Lost services, the cover near a point, the coward's random pick). Fork `tf/p15cq6-hostage-zone-run`;
  hl `features/p15cq6-hostage-zone-run`.

## Goal

A hostage that follows nobody runs to a rescue zone it sees (20 m brave / neutral, 10 m coward) and is rescued on arrival; on the way a
gunfight near it or the zone sends brave / neutral hostages to cover and the coward into random runs that may lead toward the shooter.

## Findings

- Zones: `tf_hostage_server::ZoneCount`, `ZoneCentre`, `ZonePoint`, `ZoneDistance`, `NearestZone`, `InRescueZone`; the H50 / H51 rescue spot
  logic (`MarkZoneGoals`, `RescuePoint`, the approach node) already finds a hostage-reachable spot inside a zone.
- Gunfight marks: `tf_hostage_server::FightNear( at, markPos, window )` (10 m, 3 s); the marks hold the position but not the shooter; the shot
  mark comes from `NoteShot( gunPos )` at the shooter.

## Design

| # | Decision |
|---|---|
| D6.1 | **Pure** in `tf_hostage_lost`: `constexpr float kZoneSeeBraveNeutral = 20 m, kZoneSeeCoward = 10 m;` `float ZoneSeeRange( Trait t )`; `bool SeesZoneFor( Trait t, Control c, bool cowering, float dist, bool lineOfSight, bool hasRoute )` = c is Held or Lost, not cowering, line of sight, a route, `dist <= ZoneSeeRange( t )`. |
| D6.2 | **Seeing a zone** (server, every 0.5 s per eligible hostage, at most 2 traces per hostage per check): for each zone within range (straight distance to its box), trace from the hostage's eye to the zone's rescue point (`RescuePoint`) and to the box centre; either clear -> line of sight; then one hostage route to the rescue point (cached 2 s). |
| D6.3 | **Run:** `ZoneRunStart` (P15cq.3: EscapingAlone, `beforeRun` kept), runs (`Run`; `RunScared` for a coward) to the rescue spot on the hostage routes; inside the zone -> `Rescue()` with no leader: no frag to anybody, the round counts it, `TFHOSTAGE rescued ent=%d leader=0 why=zone-run`. Route lost for 3 s or the zone out of reach -> `ZoneRunEnd` (back to Held or Lost). It is **not** being rescued while it runs (H57: a Rebel who kills it is punished). |
| D6.4 | **Interruptions:** a Special Force call or a Rebel's Use works as for any not-led hostage (SfFollow / RebelFollow end the run); a coward sent home (P15cq.5 rule) also ends it (SentHome). |
| D6.5 | **Fight near the run** (H74): `enum class ZoneRunReaction { Continue, TakeCover, CowardScatter }`; `ZoneRunReaction ZoneRunReactionFor( Trait t, bool fightNearSelf, bool fightNearZone )` = no fight -> Continue; brave / neutral -> TakeCover; coward -> CowardScatter. "Near" = a mark within 10 m of the hostage or of the zone's rescue point in the last 3 s (`FightNear` at both points). TakeCover: the existing cover picker against the mark (15 m), `SneakWalk` / `CrouchScared`, then after 3 s of quiet (`kQuietToResume`) the run goes on. CowardScatter: a random reachable spot 5-10 m away (`kScatterMin`, `kScatterMax`); each pick, with probability `kTowardShooterChance` 0.25, is the candidate whose direction is closest to the nearest living Rebel within 25 m of the mark (the shooter is not stored; the nearest Rebel to the mark stands for him; none -> toward the mark itself); runs (`RunScared`), re-picks while the fight lasts, then the run goes on after 3 s of quiet. Pure helper: `bool CowardPicksTowardShooter( float roll )` = `roll < kTowardShooterChance`. |
| D6.6 | **Following hostages** never zone-run (their leader leads them in); a Rebel-led one never; a hostage that the P15cm.3 H22 flee made cower waits for a Special Force Use as before. |
| D6.7 | Log: `TFHOSTAGE zone-run ent=%d trait=%s zone=%d dist=%.0f start|cover|scatter toward=%d|end why=...`. |

## Database / API / environment changes

None / none / none.

## Tests to define

- `client/tf_hostage_selftest.cpp` new **`TestSeesZone`**: ranges 20 / 20 / 10 m at the edges (19.9 / 20.1, 9.9 / 10.1); not for LedBySf,
  LedByRebel, GoingHome, EscapingAlone, cowering, no line of sight, no route.
- New **`TestZoneRunReaction`**: no fight -> Continue for every trait; fight near self or near the zone -> TakeCover (brave, neutral),
  CowardScatter (coward); `CowardPicksTowardShooter` 0.24 true, 0.25 false.
- **`TestReactToFight`** (unchanged: H21 / H22 for a non-running hostage stay; the zone rule is a separate function).
- Server stage `tf_test_hostage zonerun` on a test map / `cs_office` with a hostage placed 15 m from a zone with line of sight: brave runs and
  is rescued (`leader=0`); coward at 15 m does not, at 8 m does; a test gunfight (`tf_test_hostage fight <x y z>`) near the zone: brave takes
  cover then resumes; coward scatters (logs `toward=`), and over 20 seeded picks about a quarter point toward the Rebel.
- **Existing tests that change:** none.

## Files to create / change

- `game_shared/tf_hostage_lost.h/.cpp`, `server/npc/npc_hostage.h/.cpp` (`ServiceZoneRun`), `server/tf_hostage_server.h/.cpp` (a zone
  sight helper `ZoneSeenFrom( eye, range, zone&, point& )`), `server/tf_hostage_test.cpp`, `client/tf_hostage_selftest.cpp`,
  `game/primext/TACTICAL_FORCE.md`

## Contract

```cpp
namespace tf_hostage_lost {
constexpr float kZoneSeeBraveNeutral = 20.0f * 39.37f, kZoneSeeCoward = 10.0f * 39.37f;
constexpr float kScatterMin = 5.0f * 39.37f, kScatterMax = 10.0f * 39.37f, kTowardShooterChance = 0.25f;
float ZoneSeeRange( tf_hostage_rules::Trait t );
bool SeesZoneFor( tf_hostage_rules::Trait t, tf_hostage_control::Control c, bool cowering, float dist, bool lineOfSight, bool hasRoute );
enum class ZoneRunReaction : unsigned char { Continue = 0, TakeCover, CowardScatter };
ZoneRunReaction ZoneRunReactionFor( tf_hostage_rules::Trait t, bool fightNearSelf, bool fightNearZone );
bool CowardPicksTowardShooter( float roll );
}
```

## Done when

The self-tests pass, the stage logs each case, x64 builds clean, the real-build smoke clean, `TACTICAL_FORCE.md` describes zone seeking.
