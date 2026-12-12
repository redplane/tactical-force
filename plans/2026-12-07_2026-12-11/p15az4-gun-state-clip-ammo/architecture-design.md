# P15az.4: CBasePlayerGun owns the gun state and offers the magazine and reserve-ammo properties: architecture design

- **Task:** P15az.4 (`plans/2026-12-07_2026-12-11/p15az4-gun-state-clip-ammo/`). Feature F15az.4 (item 4 of the human's request of 2026-12-11).
  **Absorbs P15au.3** (`p15au3-gun-state-move/description.txt`, approved 2026-12-10, never designed): its scope is section 3.1 here; P15au.3 is not built
  separately. The product-owner should mark P15au.3 "absorbed by P15az.4" in `features.md` (the architect does not edit it).
- **Depends on:** P15au.1 (the class), P15au.2, P15aw, P15ay.1, P15ay.2, P15ay.4 (all merged, tf-base-199).
- **Branches:** fork `tf/p15az4-gun-state` from the latest `tf-base-N`; hl `features/p15az4-gun-state`.
- **Status: BLOCKED - awaiting human confirmation** of the four existing self-test probes that change (section 7.2; the same four P15au.1 section 7
  announced).
- **Author:** architect agent, 2026-12-11. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | "inherits CBasePlayerWeapon" | `CBasePlayerGun` stays a **weapon context** deriving from `CBaseWeaponContext` (as P15au.1 built it). It does **not** derive from the server entity `CBasePlayerWeapon`, and no second "gun entity" class is added. | In this fork the weapon is two layers: `CBasePlayerWeapon` (`server/weapons.h`) is the server entity (spawn, precache, save, the player's inventory) and holds `std::unique_ptr<CBaseWeaponContext> m_pWeaponContext`; every behaviour (fire, reload, modes, accuracy) lives in the context, which the client also runs for prediction. A gun class on the entity side would be server-only, so the client could not predict a gun. The human's intent (a gun base with gun properties that the USP, FAMAS... inherit) is met by the context, which every gun already inherits. The server gun entities (`CGalil : CBasePlayerWeapon` ...) are one-screen Spawn/Precache shells with nothing gun-specific to share. |
| D2 | Where the clip value lives | The storage stays `CBaseWeaponContext::m_iClip` (the HL generic item field: `ItemInfo`, `weapon_data_t.m_iClip`, the HUD `CurWeapon`, the weapon box, -1 = no magazine). `CBasePlayerGun` exposes it as the property `Clip()` / `SetClip()`, and every gun file uses the property. | 400+ generic uses (HUD, box, net, grenades' -1) read the field for every weapon kind; moving it would change the network/save layout, which the P15au.3 criteria forbid. |
| D3 | Where the reserve lives | In the player (`m_rgAmmo[ammo type]`, reached through `IWeaponLayer::GetPlayerAmmo` / `SetPlayerAmmo`), as today. `ReserveAmmo()` / `SetReserveAmmo()` are views. | The reserve is shared by every gun of the same ammo type (5.56 is shared by six rifles); a per-gun copy would break that rule and the drop / pick-up of ammo. |
| D4 | Kick direction | The member `m_iKickDirection` moves into `CBasePlayerGun`; each gun keeps its own `WriteNetExtra` slot (the AUG A1 keeps `fuser2`, the others `iuser3`). | No wire change (criterion 1). |
| D5 | The trigger mode | Stays in `CBaseWeaponContext` (every weapon has one; a non-gun reports a single mode), as P15au.3 says. | |

## 1. Goal

All gun-only state and rules live in `CBasePlayerGun`; every gun reads its magazine and reserve through the gun properties; nothing visible changes.

## 2. Database / API / environment

Database: none. API: none. Network: `weapon_data_t` layout unchanged. Save: the entity's saved field names unchanged (`server/weapons.cpp`
`DEFINE_CUSTOM_FIELD`s keep their names and now read through `AsGun()`, a non-gun saves the neutral value). Environment variables: none.

## 3. Contract

### 3.1 What moves (the P15au.3 scope; from `game_shared/weapon_context.h` into `game_shared/weapons/tf_gun_weapon.h`)

Data and functions, unchanged signatures and semantics:

- chamber / shells: `m_fCanChamberRound`, `m_fEjectsShells`, `CanChamberRound()`, `EjectsShells()`, the chamber fill of `DefaultReload` (the gun overrides or
  owns `DefaultReload`; the base keeps no reload);
- sustained accuracy: `m_flMinAccuracy`, `m_flAccuracyDrop`, `m_flAccuracyBurstDrop`, `m_flAccuracyStableTime`, `SetSustainedAccuracy`, `GetSustained`,
  `GetSustainedActive`;
- rate of fire: `m_iMinRateOfFire`, `m_iMaxRateOfFire`, `m_iRateOfFire`, `SetRateOfFireRange`, `RateOfFireRange`, `RateOfFire`, `HasRateOfFire`,
  `PickRateOfFire`, `ApplyRateOfFireState`, `ShotInterval`;
- burst: `m_iBurstLeft`, `m_flBurstNext`, `m_flBurstSpread`, `m_flPendingBurstSpread`, `BurstRunning`, `StartBurst`, `FireBurstRound`, `BurstRoundSpread`,
  `EndBurst`;
- accuracy state: `AccuracyProfile`, `m_accuracy`, `m_flLastShotSpread`, `m_uShotCounter`, `m_lastShotMode`, `m_shotLog`, `ConsumeShotSpread`,
  `NoteShotResult`, `ResetAccuracy`, `GetAccuracyMovement`, `SpreadLogOn`, `SpreadLogLine`;
- shoot-animation reload gate: `m_flShootAnimEnd`, `m_fReloadQueued`, `ShootAnimOver`, `SendShootAnim`, `ShootAnimLength`, `FallbackShootAnimLength`,
  `FinishShootAnim`, `SendNamedShootAnim`, `CancelQueuedReload`, `ReloadQLog`, `ReloadAnimOver`, `LastShotAnim`, `PlaysLastShotAnim`, `HoldsLastShotPose`;
- recoil: `m_iKickDirection` (D4).

`CBaseWeaponContext` keeps two read-only **views** with the same names, `bool CanChamberRound() const` and `bool EjectsShells() const`, which answer
`AsGun() ? AsGun()->...() : false` (a knife, grenade, C4 or shield never chambers and never ejects; today they are constructed with false, so every
answer is the same). Generic code (`server/weapons.h` forwarders, the fire event's shell flag) and `TestChamberRule`, which iterates base pointers, keep
working unchanged; the data lives only in the gun.

Stays in `CBaseWeaponContext`: identity (`m_iId`), timers, deploy / holster, the anim-set lookups of every kind, `m_iClip` (D2), `m_iPrimaryAmmoType`,
the trigger mode and `SetTriggerMode` / `TriggerSwitchFrame` (a non-gun answers single-mode), `m_fSwitchLatched`, `m_usTriggerSwitch`, `PlaybackFireEvent`.

`CBaseWeaponContext`'s constructor loses the gun arguments (`canChamberRound`, `ejectsShells`; the trigger table stays: every weapon has one).
`CPlayerBaseMelee`, `CGrenadeWeaponContext`, `CC4WeaponContext`, `CCyclerWeaponContext` pass only what they need.

Generic call sites change to `if( CBasePlayerGun *g = ctx->AsGun())`: `CBaseWeaponContext::ItemPostFrame` (the burst loop, the reload gate),
`server/client.cpp` (the `weapon_data_t` writes: a non-gun writes the neutral values it writes today, so the bytes are identical), `server/weapons.cpp`
(`TF_EnsureRateOfFire`, `MarkRested`, the save fields), `server/player.cpp` (the per-frame sustained-accuracy advance), `server/bot/tf_bot_brain.cpp`
(`weaponAccuracy` 100 for a non-gun), `client/weapon_predicting_context.cpp` and `client/entity.cpp` (the reads), `game_shared/weapons/tf_dev_meter.cpp`,
`tf_scoped_weapon.cpp`, `tf_reload.h`, `tf_reload_gate.h`, `tf_trigger_mode.h` helpers as needed.

### 3.2 New properties (`game_shared/weapons/tf_gun_weapon.h`)

```cpp
class CBasePlayerGun : public CBaseWeaponContext
{
public:
	// ---- P15az.4: magazine ("gun clip") ----
	int Clip() const { return m_iClip; }			// rounds loaded, the chambered round included (the generic item field, D2)
	void SetClip( int rounds );				// clamped to 0..FullLoad()
	int MagazineSize() const;				// iMaxClip(): the magazine without the chamber round
	int FullLoad() const;					// MagazineSize() + 1 when CanChamberRound(), else MagazineSize()
	bool IsClipEmpty() const { return m_iClip <= 0; }
	// ---- P15az.4: reserve ("gun backpack ammo"), the player's rounds of this gun's ammo type (D3) ----
	int ReserveAmmo() const;				// m_pLayer->GetPlayerAmmo( m_iPrimaryAmmoType ); 0 when the type is unknown (< 0)
	void SetReserveAmmo( int rounds );			// clamped to 0..MaxReserveAmmo(); no-op when the type is unknown
	int MaxReserveAmmo() const;				// iMaxAmmo1(): the carry limit of the ammo type (tf_ammo)
	const char *AmmoTypeName() const;			// pszAmmo1()
	bool HasReserveAmmo() const { return ReserveAmmo() > 0; }
	// rounds a reload would move now: tf_reload::RoundsToLoad( Clip(), MagazineSize(), CanChamberRound(), ReserveAmmo()) (pure, P11f rule)
	int RoundsToReload() const;
	// ... the moved state of 3.1 ...
};
```

`tf_reload::RoundsToLoad( int clip, int magazine, bool chamber, int reserve )` (pure, `game_shared/weapons/tf_reload.h`): target = magazine + 1 when
`chamber && clip >= 1`, else magazine; returns `min( max( target - clip, 0 ), max( reserve, 0 ))`. `DefaultReload` uses it, so the property and the reload
share one formula. (If `tf_reload` already has this formula under another name, the property calls that one; no second copy.)

`iMaxClip()` / `iMaxAmmo1()` / `pszAmmo1()` are virtual and need `GetItemInfo`; the properties are `const` and call through a `const_cast` free helper
or the developer makes the three getters `const` in the base (an allowed signature widening; every override is updated mechanically).

### 3.3 Every gun file uses the properties

The 23 gun contexts (`hk_usp`, `colt_python`, `glock17`, `deagle`, `m3`, `xm1014`, `famas_g2`, `mp7`, `mp5`, `tmp`, `p90`, `mac10`, `ak47`, `galil`,
`sg552`, `m4a1`, `awp`, `aug_a1`, `ar10`, `dragunov`, `scout`, `tf_dev_meter`, `tf_dev_primary`) and the shared gun helpers (`tf_scoped_weapon`,
`tf_shotgun_reload.h`, `tf_semiauto.h`) replace `m_iClip` reads / writes with `Clip()` / `SetClip()` and
`m_pLayer->GetPlayerAmmo( m_iPrimaryAmmoType )` / `SetPlayerAmmo( ... )` with `ReserveAmmo()` / `SetReserveAmmo()`. A mechanical, compile-checked
change; `SetClip` / `SetReserveAmmo` clamp, so the developer checks each write site keeps a value inside the clamp (a write that relied on going out of
range would be a bug today; log it in the PR if one is found).

## 4. Files to change

`game_shared/weapon_context.{h,cpp}`, `game_shared/weapons/tf_gun_weapon.{h,cpp}`, `game_shared/weapons/tf_reload.h`, the 23 gun contexts and the shared gun
helpers of 3.3, `game_shared/weapons/tf_melee_weapon.cpp`, `tf_grenade_weapon.cpp`, `c4.cpp`, `server/weapons/cycler_weapon.cpp` (constructor arguments),
`server/client.cpp`, `server/weapons.cpp`, `server/weapons.h` (`CanChamberRound()` / `EjectsShells()` forwarders through `AsGun()`), `server/player.cpp`,
`server/bot/tf_bot_brain.cpp`, `client/weapon_predicting_context.cpp`, `client/entity.cpp`, the self-tests of 7, `game/primext/TACTICAL_FORCE.md` (section
"Gun base `CBasePlayerGun`": the state it owns and the properties).

## 5. Class layout after this task

```
CBaseWeaponContext            identity, timers, deploy/holster, anim sets, m_iClip, trigger mode
  ^-- CBasePlayerGun          chamber, shells, sustained accuracy, rate of fire, burst, accuracy, reload gate, kick; Clip/Reserve properties
  |     ^-- 16 direct guns: CHKUSPWeaponContext, CColtPythonWeaponContext, CGlock17WeaponContext, CDeagleWeaponContext, CM3WeaponContext,
  |     |   CXM1014WeaponContext, CFamasG2WeaponContext, CMP7WeaponContext, CMP5WeaponContext, CTMPWeaponContext, CP90WeaponContext,
  |     |   CMac10WeaponContext, CAK47WeaponContext, CGalilWeaponContext, CSG552WeaponContext, CM4A1WeaponContext
  |     ^-- CScopedWeaponContext: CAWPWeaponContext, CAugA1WeaponContext, CAR10WeaponContext, CDragunovWeaponContext, CScoutWeaponContext,
  |     |   CMeterWeaponContext (test build)
  |     ^-- (via CHKUSPWeaponContext) CTFDevPrimaryWeaponContext (test build)
  ^-- CPlayerBaseMelee        knife, dev melee
  ^-- CGrenadeWeaponContext   M61, flashbang, dev grenades
  ^-- CC4WeaponContext        the C4
  ^-- CCyclerWeaponContext    the HL cycler
  ^-- CBasePlayerShield       (P15az.5) the ballistic shield
```

## 6. Edge cases

As P15au.3 (pick-up, re-pick, switch mid-burst / mid-queued reload / mid-stab, the weapon box, bots, SP save / load and level change), plus:
- `SetReserveAmmo` on a gun whose ammo type is unknown (-1): no-op, `ReserveAmmo()` 0.
- A loadout top-up or an ammo pick-up beyond the carry limit: unchanged code path (`CBasePlayer::GiveAmmo`), the property is only a view.
- The M3 / XM1014 shell-by-shell reload: `RoundsToReload` counts the whole tube; the per-shell loop still moves one shell per insert.

## 7. Tests

### 7.1 New self-test (test build, `client/tf_weapons_selftest.cpp`, `TestGunProperties`)

For every gun context of `TestGunBase`'s list (built on a `CClientWeaponLayerImpl` state with a known ammo array):
- `MagazineSize()` equals the registry / ItemInfo max clip; `FullLoad()` = magazine + 1 exactly for the chambered guns and = magazine for the M3, XM1014,
  Colt Python;
- `SetClip( -5 )` -> 0, `SetClip( 999 )` -> `FullLoad()`; `Clip()` reads back; `IsClipEmpty()`;
- `ReserveAmmo()` reads the state's ammo of the gun's type; `SetReserveAmmo( MaxReserveAmmo() + 10 )` -> the max; `SetReserveAmmo( -1 )` -> 0; two
  5.56 guns see the same reserve;
- `RoundsToReload()` and `tf_reload::RoundsToLoad`: empty magazine, one round left (chambered: magazine + 1 - 1), full, full + 1, reserve smaller than the
  need, reserve 0, no-chamber gun with one round;
- the moved state: a knife, M61, flashbang, C4 context has `AsGun() == nullptr` (unchanged check) and compiles without any gun member (a
  `static_assert( !std::is_base_of_v<CBasePlayerGun, CPlayerMeleeKnife> )` style check for each non-gun).

### 7.2 Existing tests that must change (needs the human's confirmation)

| Test | Today | After | Why |
|---|---|---|---|
| `client/tf_trigger_selftest.cpp:78` `class CTestWeapon : public CBaseWeaponContext` (constructor passes chamber / shells / modes) | derives from the weapon base | derives from `CBasePlayerGun` (same arguments) | it exercises burst and modes, which become gun-only |
| `client/tf_trigger_selftest.cpp:4059` `struct Probe : CBaseWeaponContext` | weapon base | `CBasePlayerGun` with the default chamber / shells / modes | it probes the rate of fire, now gun-only |
| `client/tf_weapons_selftest.cpp:3016` `struct Probe : CBaseWeaponContext` | weapon base | `CBasePlayerGun` | it probes the chamber default (`kDefaultCanChamberRound`), now a gun property |
| `client/tf_weapons_selftest.cpp:3069` `struct Probe : CBaseWeaponContext` | weapon base | `CBasePlayerGun` | same |

The expected values of these probes do not change; only their base class (and, for `CBasePlayerGun`, the constructor needs the explicit chamber /
shells / modes arguments: the probes pass the old defaults `tf_reload::kDefaultCanChamberRound`, `tf_shells::kDefaultEjectsShells`,
`tf_trigger::kLegacyAuto`).

### 7.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`)

As P15au.3 (every gun given with `tf_test_give`, fired, reloaded, T pressed; FAMAS / SG 552 / MP5 bursts; AUG A1 rate kept through a drop; the knife
slash and stab, M61 and flashbang pull / throw / pulled-pin holster, the C4 plant; SP and MP with a second client and bots; SP save / load and
`changelevel` keep clip, mode and rate), plus a test-build command `tf_test_gunprops` printing
`TFGUNPROPS w=<code> clip=<n> mag=<n> full=<n> reserve=<n> max=<n> reload=<n>` for the active gun, run before and after a reload of the AK-47 (chambered),
the M3 and the Colt Python. Real-build smoke SP and MP.

## 8. Done when

Every gun-only member of 3.1 is gone from `CBaseWeaponContext`; the properties of 3.2 exist and every gun uses them; `TestGunProperties` and every
self-test pass (the four probes changed only as 7.2, after confirmation); x64 test and real builds succeed; the evidence shows no behaviour change; fork
PR merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md updated.
