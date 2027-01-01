# 65. P15cw.1 Stronger and longer zombie knockback, shotguns hardest: architecture design

**Status: READY (approved).**

**Approved by the human 2027-01-01 ("Approve all"): every recommended default of P15cw (Q1a-Q1d, Q4b, Q9-Q12) and the changes to the existing P15cp.4 / nemesis 0.5 tests. This design is the contract.**
Q1 (push back more), Q2 (bullets, knife, explosions) and Q3 (nemesis 80 %) were answered by the human on 2027-01-01.

## Task

- Folder `65. P15cw.1 Stronger and longer zombie knockback`, feature P15cw.1.
- **Depends on:** none (fork `redplane/PrimeXT`, branch `tf/p15cw1-zombie-knockback` from the latest `tf-base-N`).
- Changes the P15ci.8 Zombie exception (P15cp.4 option A, 2026-12-28) of the knockback rule.

## Goal

A human's hit pushes a zombie 50 % harder and holds him back 25 % longer; a shotgun pushes clearly harder than every other gun.

## The human's answers (2027-01-01, verbatim)

- Q1: "Push back more, shotguns must have stronger push back than smg, rifle, ..."
- Q2: "Yes" (bullets, knife and explosions alike; the flashbang never shoves).
- Q3: "80%, not half" (the nemesis is shoved at 80 % of the zombie shove).

## What exists today

- `game_shared/tf_knockback.h/.cpp` (pure): `kZombieHitMaxMps 4.5` at `kZombieHitFullDamage 30`, `kZombieBlastMaxMps 6.0` at
  `kZombieBlastFullDamage 100`, `kZombieMinShare 0.25`, `kZombieShoveInterval 0.75`, `kZombieStaggerSeconds 0.25`, `kZombieStaggerFactor 0.2`;
  `ZombieShove( ShoveIn )`; `ShoveIn::strength` (the class row `shoveScale`: nemesis 0.5) and `ShoveIn::stagger` (nemesis false).
- `server/tf_zombie_server.cpp` `Shove` is called from `CBaseMonster::TakeDamage` (`server/combat.cpp`), once per `TakeDamage`. A gun's pull
  goes through `ClearMultiDamage` / `ApplyMultiDamage` (`server/tf_bullets.cpp`), so **all pellets of a shotgun pull that hit the zombie are
  summed into one `TakeDamage` and one shove** (M3 and Serbu 6 x 15, XM1014 6 x 12 at close range). Today the cap at 30 damage makes a close
  shotgun pull push exactly like one rifle bullet (AK-47 36, M4A1 32): the shove knows no weapon.
- The shove is one velocity; the distance follows from it, the ground friction and the stagger (his run a fifth while it lasts).

## Design (approved values)

1. **Power x 1.5 (option A):** the base bullet / knife shove 6.75 m/s (265.7 u/s) at 30 damage; explosion 9.0 m/s (354.3 u/s) at 100 damage;
   linear below, never below a quarter.
2. **Distance +25 % (option A):** the stagger 0.25 -> **0.3125 s** (his run still a fifth). With the faster shove the real step back grows by
   more than 25 % (expected roughly 1.6x to 2x of today's 0.3 to 0.5 m): "push back more" accepts that.
3. **NEW: a per-kind bullet row.** A bullet shove takes the gun kind of the attacker's weapon (`tf_magazines::Kind`, the table every gun
   already has) and multiplies the base by that kind's scale, with the kind's own full-damage point:

| Gun kind (`tf_magazines::Kind`) | Guns | Scale | Full damage (per pull) | Max push (m/s, u/s) | Nemesis x 0.8 (u/s) |
|---|---|---|---|---|---|
| Shotgun, SecondaryShotgun | M3, XM1014, Serbu | **1.75** | **60** (summed pellets) | 11.81, 465.1 | 372.0 |
| Sniper | AWP, Scout, Dragunov, AR-10 | 1.2 | 30 | 8.10, 318.9 | 255.1 |
| Rifle, Marksman | AK-47, FAMAS, Galil, M4A1, SG 552, AUG A3 | 1.0 | 30 | 6.75, 265.7 | 212.6 |
| Smg | MAC-10, MP5, MP7, P90, UMP-45, TMP | 0.9 | 30 | 6.08, 239.2 | 191.3 |
| Pistol | USP, Glock, Desert Eagle, Five-seveN, Elites, P228, Python | 0.8 | 30 | 5.40, 212.6 | 170.1 |
| None (unknown gun) | - | 1.0 | 30 | 6.75, 265.7 | 212.6 |
| Knife (melee, not a gun row) | - | 1.0 | 30 | 6.75, 265.7 | 212.6 |
| Explosion (not a gun row) | frag, C4 | - | 100 | 9.0, 354.3 | 283.5 |

   Every kind pushes harder than today's 177.2 u/s. A shotgun pull counts **per pull** (the summed pellets, what the code already does): a
   close M3 pull (90) or XM1014 pull (72) reaches the full 465 u/s; at range, where only 2 of 6 pellets hit (30), it gives half (232.5 u/s),
   still close to a rifle bullet. The quarter floor is per kind (shotgun 116.3 u/s).
4. **Nemesis 80 % (Q3):** `tf_zombie_class` Nemesis row `shoveScale` 0.5 -> **0.8**, applied on top of the kind scale; he is still **never
   staggered** (`staggers` false; the human did not ask to change it).
5. Unchanged: the 0.75 s interval (one shove per zombie per 0.75 s, all shooters together: an XM1014 firing 4 times a second shoves at most
   once per 0.75 s), the quarter floor, the stagger factor 1/5, no shove or stagger on a climb (`ShoveAllowedClimbing`), the P15cd.3 push for
   every other hit, concussion never shoves.

### Questions (answered: the recommended default of each was approved 2027-01-01)

- **Q1a. Shotgun strength:** 1.75 x the base (465 u/s, 11.8 m/s at a close pull). That is more than a frag at 100 damage (354 u/s).
  Alternatives: 1.5 (398.6 u/s, a little above the frag) or 2.0 (531.5 u/s).
- **Q1b. The other kinds:** a light order sniper 1.2 > rifle / marksman 1.0 > SMG 0.9 > pistol 0.8 (each still above today's push).
  Alternative: every gun other than a shotgun shares 1.0 (265.7 u/s).
- **Q1c. Shotgun per pull or per pellet:** per pull, with all the pellets that hit summed (full at 60), so fewer pellets at range push less.
  Per pellet is not possible without a second shove inside the 0.75 s interval.
- **Q1d. Stagger per kind:** the same 0.3125 s for every kind. Alternative: a shotgun shove staggers longer (for example 0.4 s).

## Database changes

None.

## API changes

None (no new message or physics key; `tfzk` keeps "1" / "0", only its duration changes).

## Environment variables

None.

## Files to create/change (fork `game/primext`)

- `game_shared/tf_knockback.h/.cpp`: `kZombieHitMaxMps 6.75f`, `kZombieBlastMaxMps 9.0f`, `kZombieStaggerSeconds 0.3125f`; the per-kind table;
  `ShoveIn::gun`; the kind-aware `ZombieShoveSpeed` / `ZombieShoveMax`.
- `game_shared/tf_zombie_class.cpp` (the class table): Nemesis `shoveScale` 0.5 -> 0.8 (and the comment in `tf_zombie_class.h`).
- `server/tf_zombie_server.cpp` `Shove`: for a Bullet hit, `in.gun = GunKindOf( human )` (the attacker's active item class name looked up with
  `tf_magazines::Find`; `Kind::None` when it is not a gun of the table); the `TFZOMBIE shove` log line gains `gun=<KindName>`.
- `game_shared/weapons/tf_speed.h`: the stale "0.15 s" comment of `kZombieStaggerPhysKey` now names `tf_knockback::kZombieStaggerSeconds`.
- `server/tf_zombie_test.cpp`: `knock` gains the kinds (below); new stage `tf_test_zombie stepback [runs] [kind]` (test build only): a standing
  zombie bot holding forward toward a godded human 10 m away on flat ground is hit once (rifle bullet 30, or a close M3 pull); it logs
  `TFZOMBIETEST stepback run= kind= travel= peak=` and a summary.
- `server/tf_nemesis_test.cpp`, `client/tf_zombie_selftest.cpp`, `client/tf_nemesis_selftest.cpp`: see the tests.

## Contract

```cpp
namespace tf_knockback
{
constexpr float kZombieHitMaxMps = 6.75f, kZombieHitFullDamage = 30.0f;	// P15cw.1 (human 2027-01-01): x 1.5
constexpr float kZombieBlastMaxMps = 9.0f, kZombieBlastFullDamage = 100.0f;	// P15cw.1: x 1.5
constexpr float kZombieStaggerSeconds = 0.3125f;				// P15cw.1: x 1.25 (the distance)

struct GunShove { tf_magazines::Kind kind; float scale; float fullDamage; };	// one row per gun kind (the table above)
const GunShove &GunShoveFor( tf_magazines::Kind k );	// None and any kind without a row -> { None, 1.0, 30 }
int GunShoveRowCount( void );
const GunShove &GunShoveRowAt( int i );

float ZombieShoveSpeed( tf_damage_kind::Kind k, float damage, tf_magazines::Kind gun = tf_magazines::Kind::None );	// gun is read for Bullet only
float ZombieShoveMax( tf_damage_kind::Kind k, tf_magazines::Kind gun = tf_magazines::Kind::None );
struct ShoveIn { /* as today */ ...; float strength = 1.0f; bool stagger = true; tf_magazines::Kind gun = tf_magazines::Kind::None; };
}
```

`ZombieShove` uses `ZombieShoveSpeed( in.kind, in.damage, in.gun ) * in.strength` and the matching cap. The defaults keep every older
aggregate initialiser compiling.

## Tests to define

- `client/tf_zombie_selftest.cpp`:
  - `TestZombieShove` (changed): base 265.7 (bullet 30, no gun), 132.9 (15), 66.4 (5, floor), melee 200 -> 265.7; explosion 100 -> 354.3,
    30 -> 106.3, 10 -> 88.6 (floor); `staggerUntil` now + 0.3125; capping and sideways with 265.7.
  - New `TestZombieShoveByKind`: every row of the table pinned (scale and full damage); Shotgun 60 -> 465.1, 90 -> 465.1 (cap), 30 -> 232.5,
    5 -> 116.3 (floor); SecondaryShotgun = Shotgun; Sniper 30 -> 318.9; Rifle = Marksman = None = 265.7; Smg 239.2; Pistol 212.6; the gun is
    ignored for Melee and Explosion; **order check: the Shotgun max is above every other kind's max and above every kind's push at the same
    damage from 30 up**; every kind's max above 177.2 (stronger than P15cp.4); every gun of `tf_magazines` maps to a row.
  - Guard: "P15cw.1: hit 6.75 m/s, blast 9.0 m/s, stagger 0.3125 s, shotgun above every other kind cannot be reverted silently". The P15cp.4
    guard stays and passes.
- `client/tf_nemesis_selftest.cpp` (changed): the Nemesis row check (line 82, `shoveScale == 0.5f`, "half shove") becomes 0.8; strength 0.8 (from the class row): bullet 30 -> 212.6, explosion 100 -> 283.5, floor 53.2,
  shotgun 60 -> 372.0, the cap 212.6; still `staggerUntil` 0. The defaults case 265.7 / 0.3125.
- `server/tf_zombie_test.cpp` `knock` (live): reads the constants (texts change); new cases: a close M3 pull from 2 m -> 465 +- 1 u/s, a
  Glock bullet -> 212.6, an AWP bullet -> 318.9 (`tf_test_give` the weapon, real `FireBullets` path through `ApplyMultiDamage`).
- `server/tf_nemesis_test.cpp` `shove`: 88.6 / 118.1 -> 212.6 / 283.5.
- Evidence (test build, `TF_LOADOUT_DIR` scratch): the self-tests; `tf_test_zombie knock`, `knock climb`, `tf_test_nemesis shove bullet|blast`;
  `tf_test_zombie stepback 5 rifle` and `stepback 5 shotgun` and `chase 5` on the old tag and the new build (step back in m, closing speed and
  % lost); one real-build smoke.

### Existing tests that must change (confirmed by the human 2027-01-01)

They pin the P15cp.4 option A numbers and the nemesis 0.5: `TestZombieShove` (tf_zombie_selftest), the Nemesis row check and the shove checks of `tf_nemesis_selftest`,
the texts of `tf_test_zombie knock`, `tf_test_nemesis shove` (hard-coded 88.6 / 118.1). None is deleted.

## Done when

The constants, the per-kind table and the nemesis 0.8 hold the chosen values; the self-tests and live stages pass in the
test build; the step-back and chase numbers before / after are in the evidence; the real build builds and smokes clean; PrimeXT PR merged and
tagged, `hl` gitlink bumped.
