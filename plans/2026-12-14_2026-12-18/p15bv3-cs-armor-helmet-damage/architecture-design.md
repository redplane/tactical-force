# P15bv.3: CS armour model and helmet head protection: architecture design

- **Task:** P15bv.3 (`plans/2026-12-14_2026-12-18/p15bv3-cs-armor-helmet-damage/`). Feature: F15bv.2.
- **Depends on:** P15bv.2 (`CBasePlayer::m_iTfArmorKind`, `tf_loadout_choice::ArmorKind`).
- **Branches:** fork `tf/p15bv3-cs-armor-helmet-damage` from the latest `tf-base-N`, PR into `master`, tag `tf-base-N+1`; hl `features/p15bv3-cs-armor-helmet-damage`. Server and shared code only; no menu, mainui, engine or content change.
- **Status: CONFIRMED 2026-12-16** (the human answered "use the defaults": Q-PEN = 1.0 for every weapon, the hook kept; Q-VIP = the VIP armour includes a helmet). Formerly: READY on the defaults, pending the human's answers to **Q-PEN** (per-weapon armour penetration; default: one value for every weapon) and **Q-VIP** (is the VIP's 200 armour a helmet; default: yes, as the CS VIP wears an assault suit). No existing self-test is known to pin the Half-Life armour numbers (checked: `tf_melee_test dslasharmour` is qualitative and still holds, `tf_vip_test armour` tests the cap only, the grenade and gore tests set armour 0); the developer re-checks with a full self-test run, and any test found to pin HL numbers makes this task BLOCKED for confirmation.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

Player armour absorbs damage with the Counter-Strike model, protects the head only with a helmet, and behaves the same in SP and MP.

## 2. The model (documented, as the human asked)

Counter-Strike 1.6 (and CS:S, which keeps the same numbers) in `CBasePlayer::TakeDamage`:

- `ARMOR_RATIO = 0.5`: with armour, health takes 50 % of the damage.
- `ARMOR_BONUS = 0.5`: each armour point is worth 2 health points (armour loses half of the share it soaked).
- Per hit, after the hit-group multiplier (P11c: head x4, stomach x1.25, legs x0.75):
  ```
  if armour > 0 and the damage is not fall / drown and Protects( hitgroup, kind ):
      ratio   = ARMOR_RATIO x penetration          (penetration: Q-PEN; 1.0 by default)
      health  = damage x ratio
      soaked  = ( damage - health ) x ARMOR_BONUS
      if soaked > armour:                          (armour runs out)
          soaked = armour;  health = damage - armour / ARMOR_BONUS;  armour = 0;  kind = None
      else armour -= soaked
      damage = health
  ```
- `Protects( hitgroup, kind )`: generic (no location: blasts, P15az.13), chest, stomach, left arm, right arm -> true; head -> true only for `KevlarHelmet`; left leg, right leg -> false; the shield hit group (P15az.6) -> false (the shield already stopped the bullet).
- Example: armour 100, a 40-damage body hit -> health -20, armour -10. A 30-damage head hit (x4 = 120): Kevlar -> health -120; Kevlar + Helmet -> health -60, armour -30.
- CS gives each weapon an "armor ratio" that multiplies `ARMOR_RATIO` (for example AK-47 1.55, AWP 1.95, Desert Eagle 1.5, USP 1.0 in CS 1.6 and the CS:S weapon scripts' `ArmorRatio`; the developer copies the exact values from the CS sources if Q-PEN is answered yes). Whether TF adopts per-weapon values is **Q-PEN**; until answered the penetration is 1.0 for every damage source and the hook (D4) is in place.

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Pure rule | New `game_shared/tf_armour.{h,cpp}` (namespace `tf_armour`): the constants, `Protects`, `Absorb` (section 4). `CBasePlayer::TakeDamage` replaces its HL armour block by one call to `Absorb`. The HL `#define ARMOR_RATIO 0.2` / `ARMOR_BONUS 0.5` in `server/player.cpp` are removed. |
| D2 | SP / MP parity | The HL branch "blasts damage armour more" (`flBonus *= 2` only when `IsMultiplayer()`) is removed: one rule in both games. |
| D3 | Which hit group | New `CBasePlayer::m_iTfDamageHitgroup` (not saved), set in `TraceAttack` next to `m_LastHitGroup` (the P15az.13 effective hit group), read and reset to generic by `TakeDamage`. Damage that did not come through `TraceAttack` (trigger_hurt, fire, a blast's direct call) is generic. A multi-pellet shot applied as one `ApplyMultiDamage` uses the last pellet's group (the CS behaviour; documented, not changed). |
| D4 | Penetration hook | `Absorb` takes `penetration` (1.0 now). `TakeDamage` gets it from `tf_armour::PenetrationFor( int weaponId )`, which returns 1.0 for every id until Q-PEN is answered (then a table in `tf_armour.cpp`). |
| D5 | Armour with no kind | Armour > 0 with `m_iTfArmorKind == None` (the HL battery, `tf_test_armour`, a VIP if Q-VIP says no) protects like Kevlar (body only). |
| D6 | Helmet lost at 0 | When `Absorb` empties the armour, `m_iTfArmorKind = None`. A later `TakeArmor` gives body armour only (D5). |
| D7 | VIP | Default (Q-VIP): `tf_vip_server::EquipKit` sets `m_iTfArmorKind = KevlarHelmet` with its 200 armour. |
| D8 | Logging | Test build only: `TFARMOUR hit p=<n> group=<g> kind=<k> dmg=<d> health-<h> armour-<a> left=<l>` at `tf_build::DebugLevel` >= 1 (no line in the real game). |

## 4. Contract

`game_shared/tf_armour.h`:

```
namespace tf_armour
{
constexpr float kRatio = 0.5f;		// CS ARMOR_RATIO
constexpr float kBonus = 0.5f;		// CS ARMOR_BONUS
// hit groups as in the engine / CS: 0 generic, 1 head, 2 chest, 3 stomach, 4 left arm, 5 right arm, 6 left leg, 7 right leg, 8 shield (tf_ballistics::kHitShield)
bool Protects( int hitgroup, tf_loadout_choice::ArmorKind kind );	// section 2
struct Result { float healthDamage; float armourLeft; tf_loadout_choice::ArmorKind kindLeft; };
// damage >= 0 after the hit-group multiplier; armour >= 0; noArmourDamage = fall or drown; penetration > 0 (1.0 = CS default)
Result Absorb( float damage, float armour, int hitgroup, tf_loadout_choice::ArmorKind kind, bool noArmourDamage, float penetration );
float PenetrationFor( int weaponId );	// 1.0 for every id (Q-PEN)
}
```

`server/player.h`: `int m_iTfDamageHitgroup;	// P15bv.3: the hit group of the damage being applied (generic unless TraceAttack set it)`.

## 5. Database / API / Environment variables

None.

## 6. Tests to define

### 6.1 New client self-test `client/tf_armour_selftest.cpp` (`TestArmourModel`, registered with the other self-tests)

- `Protects`: every hit group 0 to 8 for None, Kevlar, KevlarHelmet (head true only for the helmet; legs and shield never; generic, chest, stomach, arms always with armour).
- `Absorb`: the two examples of section 2 exactly; armour 0 -> damage unchanged; fall / drown -> unchanged, armour unchanged; legs -> unchanged; head with Kevlar -> unchanged and the kind stays Kevlar; armour running out (armour 5, damage 100 body: health = 100 - 10 = 90, armour 0, kind None); penetration 1.55 -> health share 0.775; damage 0 -> 0.
- `PenetrationFor` returns 1.0 for every registry weapon id (until Q-PEN).

### 6.2 New server stages (`server/tf_loadout_test.cpp` or a new `server/tf_armour_test.cpp`, command `tf_test_armour_hit <client#> <stage>`)

- `head-kevlar`, `head-helmet`, `chest`, `leg`, `blast`, `fall`, `run-out`: the stage sets health 1000, armour 100 and the kind, fires a known bullet (a `FireBullets` from a placed bot or a direct `TraceAttack` with a built `TraceResult` of the hit group) or a blast / fall damage, and checks health and armour against `Absorb`. Logs `TFARMOUR stage=<s> pass=<0|1> ...`.
- The same stages run in SP and MP (D2).

### 6.3 Existing tests that must change

None known (see Status). If the full self-test run shows a test that pins the HL numbers (ratio 0.2 or the MP blast x2), it is listed in the PR and the task waits for the human's confirmation.

### 6.4 Evidence

Test build, `TF_LOADOUT_DIR` set: self-tests green; the 6.2 stages in SP and MP; one live MP check with a bot shooting a human wearing Kevlar + Helmet (the `TFARMOUR hit` lines show head hits soaked) and one with Kevlar (head hits not soaked). Real build: SP and MP smoke.

## 7. Files to change

| File | Change |
|---|---|
| `game/primext/game_shared/tf_armour.{h,cpp}` (new) | D1, D4 |
| `game/primext/server/player.{h,cpp}` | D1 to D3, D5, D6, D8 |
| `game/primext/server/tf_vip_server.cpp` | D7 |
| `game/primext/client/tf_armour_selftest.cpp` (new) + self-test runner registration | 6.1 |
| `game/primext/server/tf_armour_test.cpp` (new) or `tf_loadout_test.cpp` | 6.2 |
| `game/primext/server/CMakeLists.txt`, `client/CMakeLists.txt` (or the source lists the build uses) | the new files |
| `game/primext/TACTICAL_FORCE.md` | the armour model (section 2) |
| `plans/.../p15bv3-cs-armor-helmet-damage/implementation-plan.md` | the developer's plan |

## 8. Done when

Clean x64 real and test builds, the self-tests and stages pass in SP and MP, the evidence is in the PR, fork PR merged and tagged, hl gitlink bumped.

## Resolved questions (human, 2026-12-16)

- **Q-PEN:** armour penetration 1.0 for every weapon for now (`tf_armour::PenetrationFor` returns 1.0, the hook stays).
- **Q-VIP:** the VIP's 200 armour includes a helmet (D7 as written).
- Bots that spawn with armour (P15bv.2: hard / expert always, easy / normal 70 %) record their kind in `m_iTfArmorKind`, so the same rules apply to them.
