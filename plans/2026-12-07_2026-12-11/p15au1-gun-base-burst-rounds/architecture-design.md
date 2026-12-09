# P15au.1: the gun base class `CBasePlayerGun` and the burst-rounds property: architecture design

- **Task:** P15au.1 (`plans/2026-12-07_2026-12-11/p15au1-gun-base-burst-rounds/`). Feature: F15au (MP5 and the gun base; the features.md entry is
  still to be added by the product-owner).
- **Depends on:** none. Builds on P12i/P12o (trigger modes, burst), P11f (chamber), P12u (sustained accuracy), P15x (rate of fire), P15as
  (`CPlayerBaseMelee`, the sibling base). **P15au.2 (MP5) depends on this task.**
- **Branches:** fork `redplane/PrimeXT` `tf/p15au1-gun-base` from the **latest `tf-base-N` tag when the work starts** (185 today); PR into the fork's
  `master`, tag `tf-base-N+1`; hl `features/p15au1-gun-base` bumps the gitlink and updates `game/primext/TACTICAL_FORCE.md` (in the fork) and this
  sprint's plan. No engine change, no mainui change, no content change.
- **Status: READY** once the human confirms the design (no existing test changes, see section 6.2; the open points in section 0 have defaults).
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions and open points

| # | Point | Decision in this design | Who |
|---|---|---|---|
| D1 | Where the gun base sits | `CBasePlayerGun` is a **weapon context** (`game_shared/weapons/tf_gun_weapon.{h,cpp}`), deriving from `CBaseWeaponContext`, the sibling of `CPlayerBaseMelee` and `CGrenadeWeaponContext`. In this code `CBasePlayerWeapon` is the server **entity** (`server/weapons.h`), which holds a context; every weapon's behaviour lives in the context layer (shared by the server and the predicting client), so that is where the gun base belongs. | architect (the human's name, placed in the existing two-layer design) |
| D2 | Name | `CBasePlayerGun`, the name the human gave. (The melee sibling is `CPlayerBaseMelee`; renaming either is a one-line change if the human wants matching names.) | human's name |
| D3 | The burst-rounds property: one source of truth | The rounds per burst stay **inside the weapon type's fire-mode table** (`tf_trigger::BurstDef::rounds`, part of the const `ModeDef` the constructor receives), because the burst timing (`firstGap`, `laterGap`, `cycle`) is validated against it at compile time (`IsValidBurst`). The **property on the class** is `CBasePlayerGun::BurstRounds()` (read-only, per type). The **default 3** comes from a new builder `tf_trigger::MakeBurst( firstGap, laterGap, cycle, rounds = tf_trigger::kDefaultBurstRounds )` with `kDefaultBurstRounds = 3`. A second member variable would be a second source that can disagree with the timing table, so none is added. | architect |
| D4 | `BurstDef{}` keeps `rounds = 0` | `BurstDef{}` means "no burst" in every non-burst weapon and is pinned by existing self-tests (`kFullAutoOnly.burst.rounds == 0`, registry rows `burst.rounds == 0`). Changing the struct's member default to 3 would break them, so the default 3 lives in `MakeBurst`, not in the struct. | architect |
| D5 | Valid range | 2 or 3 rounds (unchanged `IsValidBurst`): the networked "burst rounds left" field is 2 bits (`m_iWeaponState` bits 4-5, delta.lst 6 bits). A 4-round burst would first widen that field; out of scope, stated in the header comment. | architect |
| D6 | Migration scope | **Two steps.** This task: introduce the class, re-parent **every** gun onto it, add the burst-rounds property, the gun-only constructor and `AsGun()`. **No data member moves**: generic code (`ItemPostFrame`, the burst loop, the `weapon_data_t` read/write on both sides, `CBasePlayerWeapon` rate-of-fire pick) still reads the gun fields on `CBaseWeaponContext`. A **follow-up task (proposed P15au.3, "move the gun state into `CBasePlayerGun`")** moves the data (section 7). Reason: the move touches client prediction and networking of every weapon and four existing self-test probes that derive from `CBaseWeaponContext` (that change needs the human's confirmation, see section 7); keeping it out of the MP5's path keeps the MP5 small and this task behaviour-neutral. | architect (the human asked the architect to decide) |
| O1 (open, low) | Does the human want the data move (P15au.3) at all, and when | Recommended: yes, as its own task after P15au.2, this sprint or next. The product-owner adds it to `features.md` if the human agrees. | **human** |

## 1. Goal

Every gun derives from one gun base `CBasePlayerGun` that exposes the gun-only properties (today: the rounds per burst, default 3), with no behaviour
change for any weapon, so the MP5 (P15au.2) and later guns build on it.

## 2. Class layout

```
 CBaseWeaponContext  (weapon_context.h; unchanged data; + virtual AsGun() returning nullptr)
   ^-- CBasePlayerGun          (NEW, weapons/tf_gun_weapon.h)        every gun
   |     ^-- CHKUSPWeaponContext, CColtPythonWeaponContext, CGlock17WeaponContext, CM3WeaponContext, CFamasG2WeaponContext,
   |     |   CMP7WeaponContext, CP90WeaponContext, CXM1014WeaponContext, CAK47WeaponContext, CMac10WeaponContext,
   |     |   CSG552WeaponContext, CM4A1WeaponContext                                  (12 direct guns: base class changed)
   |     ^-- CScopedWeaponContext  (tf_scoped_weapon.h: base class changed)
   |     |     ^-- CAWPWeaponContext, CAugA1WeaponContext, CAR10WeaponContext, CDragunovWeaponContext, CScoutWeaponContext,
   |     |         CMeterWeaponContext (test build; a gun by inheritance)
   |     ^-- (via CHKUSPWeaponContext) CTFDevPrimaryWeaponContext (test build)
   ^-- CPlayerBaseMelee        (unchanged)   knife, dev melee
   ^-- CGrenadeWeaponContext   (unchanged)   M61, flashbang, dev grenades
   ^-- CC4WeaponContext        (unchanged)   the C4 (equipment, not a gun)
   ^-- CCyclerWeaponContext    (unchanged)   the HL cycler
```

The server entities (`CBasePlayerWeapon` subclasses in `server/weapons/`) do not change.

## 3. Contract

### 3.1 `game_shared/weapons/tf_trigger_mode.h` (additions only)

```cpp
namespace tf_trigger {
constexpr uint8_t kDefaultBurstRounds = 3;	// P15au.1: the rounds per burst when a burst table does not name them (the human, 2026-12-10)
// P15au.1: the burst table of a gun; rounds defaults to kDefaultBurstRounds. Valid only with rounds 2..3 (the net field, see PackNetState).
constexpr BurstDef MakeBurst( float firstGap, float laterGap, float cycle, uint8_t rounds = kDefaultBurstRounds );
// P15au.1: the rounds one pull fires in Burst mode for this mode table; 0 when Burst is not supported.
constexpr int BurstRoundsOf( const ModeDef &d );
constexpr bool SameBurst( const BurstDef &a, const BurstDef &b );	// all four fields equal (the FAMAS / SG 552 regression pin)
static_assert( MakeBurst( 0.05f, 0.10f, 0.55f ).rounds == 3, "P15au.1: a burst that names no rounds fires 3" );
}
```

`BurstDef`, `ModeDef`, `IsValidBurst`, `IsValidDef`, `PackNetState` are unchanged.

### 3.2 `game_shared/weapons/tf_gun_weapon.h` (new)

```cpp
#pragma once
#include "weapon_context.h"
#include "weapon_layer.h"
#include "weapons/tf_trigger_mode.h"
#include <memory>

// P15au.1: the base of every gun (a weapon that fires rounds from a magazine, cylinder or tube). A knife, grenade, C4 or shield is not a gun.
// Gun-only properties are read here. Step 1 (P15au.1): the properties are read-only views; the data still lives in CBaseWeaponContext.
// Step 2 (P15au.3, proposed): the data moves here.
class CBasePlayerGun : public CBaseWeaponContext
{
public:
	CBasePlayerGun() = delete;
	CBasePlayerGun( std::unique_ptr<IWeaponLayer> &&layer, bool canChamberRound, bool ejectsShells, tf_trigger::ModeDef triggerModes );	// no defaults: a gun states all three
	~CBasePlayerGun() override = default;

	CBasePlayerGun *AsGun() override { return this; }
	const CBasePlayerGun *AsGun() const override { return this; }

	// the rounds one pull fires in Burst mode, fixed per weapon type (its mode table; tf_trigger::MakeBurst defaults to 3); 0 = the gun has no Burst mode
	int BurstRounds() const { return tf_trigger::BurstRoundsOf( TriggerModeDef()); }
	bool SupportsBurst() const { return BurstRounds() > 0; }
};
```

`tf_gun_weapon.cpp` holds the constructor (forwards the three arguments to `CBaseWeaponContext`) so the file is picked up by the existing
`file(GLOB ... game_shared/weapons/*.cpp)` of both DLLs (no CMake edit).

### 3.3 `game_shared/weapon_context.h` (additions only)

```cpp
class CBasePlayerGun;	// forward declaration
...
	// P15au.1: nullptr unless the weapon is a gun (CBasePlayerGun overrides). Generic code asks here instead of switching on the weapon id.
	virtual CBasePlayerGun *AsGun() { return nullptr; }
	virtual const CBasePlayerGun *AsGun() const { return nullptr; }
	bool IsGun() const { return AsGun() != nullptr; }
```

Nothing else in `CBaseWeaponContext` changes in this task (its constructor keeps its defaults, which the C4, grenade, melee and cycler contexts and the
self-test probes use).

### 3.4 The guns

- The 12 direct guns and `CScopedWeaponContext`: `#include "weapons/tf_gun_weapon.h"`, `: public CBasePlayerGun`, and the constructor init list calls
  `CBasePlayerGun( std::move( layer ), <W>_CHAMBER, <W>_EJECTS_SHELLS, <W>_TRIGGER_MODES )` (the same three arguments they pass today).
  `CScopedWeaponContext`'s constructor forwards its `canChamberRound, ejectsShells, modes` the same way.
- `famas_g2.h`: `#define FAMASG2_BURST_DEF tf_trigger::MakeBurst( 0.05f, 0.10f, 0.55f )` (rounds from the default 3) plus
  `static_assert( tf_trigger::SameBurst( FAMASG2_BURST_DEF, tf_trigger::BurstDef{ 3, 0.05f, 0.10f, 0.55f } ), "P15au.1: the FAMAS burst is unchanged" )`.
  The same for `SG552_BURST_DEF`. The CS citations in the comments stay.
- `CBaseWeaponContext::StartBurst` is unchanged (it reads `m_triggerDef.burst.rounds`, the same number `BurstRounds()` returns).

## 4. Database / API / environment

- **Database changes:** none. **API changes:** none (no network message, no `weapon_data_t` field, no console command). **Environment variables:** none.

## 5. Files to create / change

| File | Change |
|---|---|
| `game_shared/weapons/tf_gun_weapon.h`, `.cpp` | **new**: `CBasePlayerGun` |
| `game_shared/weapons/tf_trigger_mode.h` | `kDefaultBurstRounds`, `MakeBurst`, `BurstRoundsOf`, `SameBurst`, the static_assert, a header comment line (P15au.1) |
| `game_shared/weapon_context.h` | forward declaration, `AsGun()` (2 overloads), `IsGun()` |
| `game_shared/weapons/{hk_usp,colt_python,glock17,m3,famas_g2,mp7,p90,xm1014,ak47,mac10,sg552,m4a1}.{h,cpp}` | base class `CBasePlayerGun`, constructor init list |
| `game_shared/weapons/tf_scoped_weapon.{h,cpp}` | base class `CBasePlayerGun`, constructor init list |
| `game_shared/weapons/famas_g2.h`, `sg552.h` | `*_BURST_DEF` through `MakeBurst`, the `SameBurst` static_assert |
| `client/tf_weapons_selftest.cpp` | new `TestGunBase` (section 6.1), registered with the other weapon self-tests |
| `game/primext/TACTICAL_FORCE.md` | a "Gun base (P15au.1)" paragraph: the hierarchy, the burst-rounds property and its default 3, the follow-up |

## 6. Tests

### 6.1 New self-test `TestGunBase` (`client/tf_weapons_selftest.cpp`, test build only, `#ifdef TF_DEV_TESTS` like its neighbours)

Build one context per registry weapon exactly as `TestChamberRule` does (same list; the same "one context per registry weapon" count check), then:

| Check | Expectation |
|---|---|
| guns | `IsGun()` is true for USP, Colt Python, Glock 17, AWP, M3, FAMAS G2, AUG A1, AR-10, MP7, P90, Dragunov, XM1014, AK-47, MAC-10, SG 552, M4A1, Scout and the meter (via `CScopedWeaponContext`); false for the knife, dev melee, M61, flashbang, the three dev grenades and the C4 |
| registry agreement | for every registry row: `IsGun()` == (`weaponClass` is Pistol, SubmachineGun, Rifle, Shotgun, SniperRifle or MarksmanRifle, or the row is `weapon_meter`) |
| `AsGun()` identity | for a gun, `AsGun() == static_cast<CBasePlayerGun*>( ctx )` (const and non-const) |
| burst rounds | `BurstRounds()` is 3 for the FAMAS G2 and the SG 552, 0 for every other gun; `SupportsBurst()` agrees |
| default | `tf_trigger::MakeBurst( a, b, c ).rounds == 3`; `MakeBurst( a, b, c, 2 ).rounds == 2`; `BurstRoundsOf( kFullAutoOnly ) == 0`; `BurstRoundsOf( kSemiOnly ) == 0` |
| FAMAS / SG 552 regression | `SameBurst( FAMASG2_BURST_DEF, BurstDef{ 3, 0.05f, 0.10f, 0.55f } )` and the same for `SG552_BURST_DEF` (also a static_assert) |
| validity | `IsValidBurst( MakeBurst( 0.075f, 0.075f, 0.55f, 2 ))` true; `IsValidBurst( MakeBurst( 0.05f, 0.1f, 0.55f, 4 ))` false (the 2-bit net field) |

Branch coverage of the new code: `BurstRoundsOf` (Burst supported / not), `AsGun` (gun / non-gun, const / non-const), `MakeBurst` (default / named rounds).

### 6.2 Existing tests that must change

**None.** The new class is additive; every existing self-test (the trigger and burst tests, `TestChamberRule`, the registry rows that pin
`burst.rounds == 3` / `== 0`) passes unchanged. The four self-test probes that derive from `CBaseWeaponContext` (`client/tf_trigger_selftest.cpp`
`CTestWeapon` line 74 and `Probe` line 3403, `client/tf_weapons_selftest.cpp` `Probe` lines 2780 and 2829) keep compiling because the base keeps its
constructor and its gun API in this step.

### 6.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`)

1. Clean x64 test build and real build; the self-tests run green (the `TestGunBase` lines and the existing totals in the log).
2. SP `fy_dust_c11` with `tf_dev_melee_only 0`, `tf_test_give famasg2`: switch to Burst (T), fire three pulls: three `TFBURST start ... left=2`
   lines and 9 `TFSHOT` rounds, exactly as before; the same with the SG 552; switch to Full-Auto and fire a held burst.
3. The same in MP (`+maxplayers 4`, a second client), plus a bot in the match (no crash, no `Host_Error`).
4. Real-build smoke: SP and MP map load, fire one weapon, no `Host_Error`.

## 7. The follow-up (proposed P15au.3, not designed in detail here): move the gun state into `CBasePlayerGun`

To be added by the product-owner if the human agrees (O1). Scope, so the human can judge it now:

- **Moves to `CBasePlayerGun`:** the chamber and shell flags (`m_fCanChamberRound`, `m_fEjectsShells`, `CanChamberRound()`), `DefaultReload` and the
  chamber fill; the sustained accuracy (`m_flMinAccuracy`, `m_flAccuracyDrop`, `m_flAccuracyBurstDrop`, `m_flAccuracyStableTime`,
  `SetSustainedAccuracy`, `GetSustained`, `GetSustainedActive`); the rate of fire (`m_i*RateOfFire`, `SetRateOfFireRange`, `PickRateOfFire`,
  `ApplyRateOfFireState`, `ShotInterval`); the burst state and API (`m_iBurstLeft`, `m_flBurstNext`, `m_flBurstSpread`, `StartBurst`,
  `FireBurstRound`, `BurstRoundSpread`, `EndBurst`); the accuracy state (`m_accuracy`, `ConsumeShotSpread`, `NoteShotResult`, `ResetAccuracy`,
  the spread log); the shoot-animation reload gate (`m_flShootAnimEnd`, `m_fReloadQueued`, `SendShootAnim`, `SendNamedShootAnim`); the recoil kick
  direction that every gun repeats today (`m_iKickDirection`, networked in `iuser3`).
- **Stays in `CBaseWeaponContext`:** identity, timers, deploy / holster, the anim-set lookups shared by every kind, `m_iClip` (HL's generic
  item-list field, -1 for non-magazine weapons), the trigger mode (every weapon has one; a non-gun has a single mode, so `switch_fire_mode`
  reports `single-mode` as today).
- **Generic call sites** (`ItemPostFrame` burst loop, the server `CBasePlayerWeapon` rate-of-fire pick and `weapon_data_t` writes, the client
  `CWeaponPredictingContext` reads) go through `AsGun()`; the `weapon_data_t` layout does not change.
- **Existing tests that would change** (needs the human's confirmation then): the four `CBaseWeaponContext` probes listed in 6.2 derive from
  `CBasePlayerGun` instead (they exercise burst, rate of fire and the chamber default).
- Risk: client prediction of every gun; evidence = every gun fired, reloaded and switched in SP and MP, plus the full self-test run.

## 8. Done when

- `CBasePlayerGun` exists; every gun listed in section 2 derives from it; non-guns do not.
- `BurstRounds()` returns 3 for the FAMAS G2 and the SG 552 (built through `MakeBurst`'s default), 0 for every other gun.
- `TestGunBase` passes; every existing self-test passes unchanged; x64 test and real builds succeed; the evidence runs of 6.3 show the FAMAS and SG 552
  bursts unchanged in SP and MP; no `Host_Error`.
- Fork PR merged, `tf-base-N+1` tagged, hl gitlink bumped, `TACTICAL_FORCE.md` updated; conventions met (CLAUDE.md, existing code style: tabs,
  `P15au.1` tags in comments).
