# Architecture design - 116. P15dg.5 Shotgun damage x2.5, full damage to 8 m

- **Task:** 116, P15dg.5. Source: the human's decision of 2027-01-03 ("approve"), relayed by the coordinator; `../weapon-accuracy-p15dg/
  requirement.md` "Related task".
- **Depends on:** none. **Independent** of the accuracy tasks 112-115 and of P15df (109-111, still in progress in `D:/big-projects/p15df-hl`):
  it touches no file they change except `game/primext/TACTICAL_FORCE.md` (a different paragraph), so it can branch from the current `tf-base-N`
  and go first or in parallel. If it merges after 113, its evidence spread includes the 113 aim error (no change to this design).
- **Code read:** `game_shared/weapons/m3.h` (`M3_PELLET_DAMAGE` 15, `M3_FULL_DAMAGE_DISTANCE` 590, `M3_MIN_DAMAGE_DISTANCE` 1969,
  `M3_MIN_PELLET_DAMAGE` 1, `M3_DISTANCE` 3000, 6 pellets), `xm1014.h` (`XM1014_PELLET_DAMAGE = M3_PELLET_DAMAGE * 4 / 5` with its
  `static_assert( == 12 )`, the M3 distances), `serbu.h` (no damage constant: the Serbu fires `BULLET_PLAYER_12GAUGE`, the M3 row),
  `tf_ballistics.cpp` (the `BULLET_PLAYER_12GAUGE` row written with literals 15 / 590 / 1969 / 1, the XM1014 row from constants;
  `DamageAtDistance` `Falloff::Linear`; hitgroups head x4, stomach x1.25, legs x0.75), `tf_armour.cpp` (`Absorb`; shotgun penetration 1.00 for
  M3, XM1014, Serbu), `game_shared/bot/tf_bot_shield.cpp` (`ThroughShieldDamage`), `client/tf_weapons_selftest.cpp` (~2015-2019, ~2074-2081,
  ~2114), `client/tf_bot_selftest.cpp` (~2642), `server/tf_zombie_test.cpp` (the knock stage), `TACTICAL_FORCE.md` (~407).
- **Repos:** PrimeXT `tf/p15dg5-shotgun-damage` from the latest `tf-base-N`, tag `tf-base-N+1`; hl `features/p15dg5-shotgun-damage` (gitlink,
  plans). No content, FGD, data file or import change.

## Goal

One shotgun pull kills an unarmoured target within 8 m: pellets hit 2.5 times harder (M3 / Serbu 38, XM1014 30) and keep full damage to 8 m.

## Design

### 1. Constants

- `m3.h`: `M3_PELLET_DAMAGE 38` (`// [human] 2027-01-03 P15dg.5: 15 x 2.5 = 37.5, rounded up`), `M3_FULL_DAMAGE_DISTANCE ( 8.0f * 39.37f )`
  (314.96 u, "8 m"; the coordinator's 315 u), `M3_MIN_DAMAGE_DISTANCE` 1969 (50 m) and `M3_MIN_PELLET_DAMAGE` 1 unchanged.
- `xm1014.h`: `XM1014_PELLET_DAMAGE 30` set **explicitly** (`// [human] 2027-01-03: 12 x 2.5`); the P14l `M3 * 4 / 5` derivation and its
  `static_assert( == 12 )` are replaced by `static_assert( XM1014_PELLET_DAMAGE == 30 && XM1014_PELLET_DAMAGE < M3_PELLET_DAMAGE, "P15dg.5:
  12 x 2.5 = 30, still below the M3" )` (it happens to equal floor( 0.8 x 38 ) = 30, the comment says so). Distances keep following the M3.
- `serbu.h`: no constant; a comment "damage: the M3's (`BULLET_PLAYER_12GAUGE`), 38 per pellet since P15dg.5".

### 2. `tf_ballistics.cpp`

The `BULLET_PLAYER_12GAUGE` row uses the constants instead of literals: `{ BULLET_PLAYER_12GAUGE, M3_PELLET_DAMAGE, 1.0f, M3_DISTANCE, "M3 12-gauge
pellet", Falloff::Linear, M3_FULL_DAMAGE_DISTANCE, M3_MIN_DAMAGE_DISTANCE, M3_MIN_PELLET_DAMAGE }`; both comments are updated (38 / 30 to 8 m,
linear to 1 at 50 m, 1 to 3000 u). The XM1014 row already reads its constants. `DamageAtDistance` is unchanged.

Resulting body damage per pellet (chest):

| Distance | M3 / Serbu | XM1014 |
|---|---|---|
| 0-8 m (<= 314.96 u) | 38 | 30 |
| 15 m (590.55 u) | 32 | 25 |
| 32.5 m | 16 | 13 |
| 50 m and beyond to 3000 u | 1 | 1 |

### 3. Lethality (what the evidence must show)

- **Unarmoured, 100 HP, within 8 m:** M3 / Serbu need 3 chest pellets (114) of 6, XM1014 4 chest pellets (120) or 3 stomach pellets (3 x 37.5 =
  112.5 after the x1.25); a head pellet alone does 152 / 120. At 8 m the 0.0675 / 0.0725 cone covers about +/- 21 u (max), so a torso-aimed pull
  normally lands 4-6 pellets: one pull kills.
- **Around 15 m:** 32 / 25 per pellet and the cone about twice as wide: typically 2-3 torso pellets (64-96 / 50-75): two pulls.
- **Through Kevlar (rules unchanged):** health takes 0.5 x 1.00 of a bullet's damage: 19 (M3) / 15 (XM1014) per chest pellet, the armour wears
  as today. A typical pull does not kill; **residual (reported, not a gate):** a point-blank M3 / Serbu pull with all 6 pellets on the chest does
  114 to health, and an XM1014 pull with 6 stomach pellets about 112, so a perfect pull can still kill an armoured target. The human accepted
  "through Kevlar about half passes"; this edge follows from it.
- **Shield:** `ThroughShieldDamage` with the shield's reduction 80 still gives 0 for a 38 pellet (the bot shield test stays true).
- **Zombie shove:** `tf_knockback::GunShoveFor` reaches the shotgun's full shove (60 damage per pull) with 2 pellets instead of 4: accepted.
  **Gun game:** shotguns become stronger roll results: accepted.
- Single-player and multiplayer share the row (`tf_ballistics`, `TF_FireBullets`): the same numbers for players, bots and (no NPC carries a
  shotgun) everyone.

## Database changes

None.

## API changes

None (no network change: damage is server-side).

## Environment variables

None.

## Tests to define

Test build (`#ifdef TF_DEV_TESTS`).
- `client/tf_weapons_selftest.cpp`:
  - the 12-gauge row: `baseDamage == 38 == M3_PELLET_DAMAGE`, `fullDamageDistance == M3_FULL_DAMAGE_DISTANCE` (314.96 +/- 0.01),
    `minDamageDistance` 1969, `minDamage` 1, `maxDistance` 3000; `DamageAtDistance` 38 at 0 and 314.96 u, 32 at 590.55 u, 1 at 1969 and
    3000 u, 0 beyond; monotone between 1 and 38.
  - the XM1014 row: 30 below the M3's 38; 30 at 0 and 314.96 u, 25 at 590.55 u, 1 at 1969 and 3000 u, 0 beyond; monotone between 1 and 30.
  - `TestShotgunOneShot` (pure): six chest pellets at 8 m kill 100 HP for the three guns; the minimum chest pellets to kill at 8 m is 3 (M3,
    Serbu) and 4 (XM1014); at 15 m one pull of 3 chest pellets does not kill (96 / 75) and two do; through full Kevlar
    (`tf_armour::Absorb`, penetration 1.00) 3 / 4 / 5 chest pellets do not kill, 6 M3 chest pellets do (114, the residual, pinned so a later
    change is seen).
- `server/tf_zombie_test.cpp` knock stage: the M3 pull still shoves at the shotgun's full strength (the log's expected line unchanged: full from
  60 damage).
- `tf_bot_selftest` ~2642 (`ThroughShieldDamage( M3, 0, 80 ) == 0`): unchanged, still passes.

### Existing tests that must change (approved with the human's "approve", 2027-01-03)

| File | Check | Why |
|---|---|---|
| `client/tf_weapons_selftest.cpp` ~2015-2017 | "GetBulletDef 12GAUGE -> 15 / Linear / 590 / 1969 / 1 / 3000" -> 38 / 314.96 | the new values |
| `client/tf_weapons_selftest.cpp` ~2074-2081 | "XM1014 -> 12 (below the M3's 15) / ... 590", the 12-point damage checks and the monotone bound 12 -> 30 / 314.96 / 25 at 15 m | the new values |

## Files to create/change

- `game_shared/weapons/m3.h`, `xm1014.h`, `serbu.h` (comment), `tf_ballistics.cpp`
- `client/tf_weapons_selftest.cpp`
- `game/primext/TACTICAL_FORCE.md` (~407: "Pellets and damage": 38 per pellet to 8 m, XM1014 30, six body pellets at most 228 / 180, the
  table above; the XM1014 and Serbu paragraphs)
- hl: `CLAUDE.md` needs no change (no convention names these numbers).

## Contract

```cpp
// game_shared/weapons/m3.h
#define M3_PELLET_DAMAGE		38			// [human] 2027-01-03 P15dg.5: 15 x 2.5
#define M3_FULL_DAMAGE_DISTANCE		( 8.0f * 39.37f )	// 314.96 u: full damage to 8 m (was 15 m)
// game_shared/weapons/xm1014.h
#define XM1014_PELLET_DAMAGE		30			// [human] 2027-01-03 P15dg.5: 12 x 2.5 (= floor( 0.8 x 38 ))
static_assert( XM1014_PELLET_DAMAGE == 30 && XM1014_PELLET_DAMAGE < M3_PELLET_DAMAGE, "P15dg.5" );
```

## Evidence (short; test build, the agent's own dist, `TF_LOADOUT_DIR` scratch, `developer 1`)

- **Single-player:** a map with an unarmoured target at 8 m and at 15 m (a bot is MP only, so SP uses an NPC or `tf_test_hitbox`'s dummy; an
  NPC carries its own health rule: use a target of 100 HP and no armour). For each of the M3, the Serbu and the XM1014 (`tf_test_give`): one
  pull at 8 m -> the `TFSHOT hit ... damage=` lines (38 / 30 per pellet) sum to >= 100 and the target dies; at 15 m -> 32 / 25 per pellet, the
  first pull does not kill, the second does.
- **Multiplayer:** listen server `+maxplayers 4`, `tf_mode classic`, a bot with no armour (`tf_bot` armour off for the stage) at 8 m and 15 m:
  the same lines and kills for the three guns; one pull on a Kevlar bot at 8 m does not kill (typical pattern).
- **Real build:** clean build and `scripts\smoke-map.bat`.

## Done when

The three shotguns do 38 / 38 / 30 per pellet to 8 m and the curve above; the self-tests pass; the evidence shows one-pull kills at 8 m and
two pulls at 15 m in SP and MP; both builds are clean; PRs merged, tagged, gitlink bumped.
