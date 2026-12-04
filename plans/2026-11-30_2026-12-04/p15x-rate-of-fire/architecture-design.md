# P15x: rate of fire range per weapon (min / max RPM), first applied to the AUG A1: architecture design

- **Task:** P15x (`plans/2026-11-30_2026-12-04/p15x-rate-of-fire/`). Feature ID: none yet (the product-owner may add one to `features.md`).
- **Depends on:** **P15w** (the AUG A2 becomes the AUG A1: class `weapon_auga1`, code `aug-a1`, `game_shared/weapons/aug_a1.{h,cpp}`,
  `server/weapons/weapon_auga1.{h,cpp}`, `client/events/auga1_fire_event.*`, named 11-animation set). P15w is **merged** (fork `tf-base-143`, redplane/PrimeXT#144; hl PR #167). This design
  was written against the P15w worktree, whose AUG A1 code is what was merged. Builds on P11c (Semi latch),
  P12i (firing modes, the shoot-animation reload rule), P12q (`WeaponNetExtra`), P12r (AUG), P12u (sustained accuracy), P14z2 (drop / repick delay),
  P15p (named set, `m_fDrawnBefore` per instance), P15t (drop keeps the clip), all merged.
- **Branches:** fork `redplane/PrimeXT` `tf/p15x-rate-of-fire` from **`tf-base-143`** (or the latest `tf-base-N` if newer). PR into the fork's `master`, tag
  `tf-base-N+1`, then hl `features/p15x-rate-of-fire` bumps the `game/primext` gitlink. No engine change.
- **Status: READY (2026-12-04).** The human answered Q-X1 to Q-X4 (section 0) and P15w is merged. No existing test has to change (section 5.3).
- **Author:** architect agent, 2026-12-04. No production code.

## 0. Questions for the human (answered 2026-12-04)

| # | Question | Proposed default |
|---|---|---|
| **Q-X1** | **Zoomed fire rate.** Today the AUG fires every 0.0825 s (727 RPM) unzoomed and every 0.135 s (444 RPM) zoomed (CS `wpn_aug.cpp:90`, `auga1::CycleTime`). 444 RPM is outside the 650-750 range you gave. Which applies when zoomed? (A) the picked RPM, zoomed or not; (B) the picked RPM unzoomed, the CS 0.135 s zoomed; (C) the picked RPM unzoomed, and zoomed slowed by the CS ratio (0.135 / 0.0825 = x1.636, so 650-750 becomes 397-458 RPM). | **(A).** "The rate of fire of the AUG is 650-750" is then true in every state, and a rifle's mechanism does not slow down behind an optic. Zoomed full-auto becomes about 60 % faster than today. (B) or (C) keeps the CS balance for the scoped AUG. |
| **Q-X2** | **Whole-number RPM.** The pick is a whole number of rounds per minute, uniform over 650, 651, ..., 750 (101 values), so it travels exactly in an 11-bit network field and in the save. Is a whole number fine? | **Yes.** 1 RPM is a 0.12 ms difference in the shot gap at 700 RPM, far below one frame. |
| **Q-X3** | **What "without waiting for the shoot animation" covers.** Today **no weapon waits for its shoot animation to fire again**: the only fire gate is the cycle time (`m_flNextPrimaryAttack`). The AUG's shoot animation is 1.46 s, and each shot restarts it. Until the animation ends it still blocks two other actions (P12i): **reload** (R is queued until the animation ends) and the **fire-mode switch** (T is refused with `reason=animation`). This design makes the picked RPM the only fire gate and pins that rule with tests, but it keeps the reload and T rules. Should a weapon with an RPM also let R (and T) through during the shoot animation? | **No, keep R and T as they are.** The requirement only names attacking. P12i was asked for by you (a reload never cuts the shoot animation). If you want R or T freed too, that is a small change to `ReloadAnimOver()` and `GetIdleIn()` (both gated on `HasRateOfFire()`) and can be added here. |
| **Q-X4** | **Convention bullet.** Should "rate of fire range per weapon" become a project rule (a `CLAUDE.md` Conventions bullet and the same line in the three agent wiring blocks: "a new weapon sets `SetRateOfFireRange` only if the human names a range; 0 / 0 = the weapon's own cycle time")? | **Yes, as a short bullet**, applied only after your yes (the architect does not edit `CLAUDE.md` or the agent files on its own). |

**Human answers (2026-12-04):**

- **Q-X1: A.** Zoom does not affect the rate of fire: the picked RPM (650-750) applies zoomed and unzoomed. `auga1::ShotCycle( zoomed, rpm )` is `60 / rpm`
  when `rpm > 0`, else `CycleTime( zoomed )` (the CS 0.0825 / 0.135 s fallback, used only while no RPM has been picked, e.g. a client context before the first snapshot).
- **Q-X2: yes.** A whole-number RPM, uniform over 650..750.
- **Q-X3: keep the P12i rules.** The human: "When reload or fire-mode switch, player must wait for animation to finish." Only firing ignores the shoot
  animation; R stays queued and T stays refused until the shoot animation ends. `ReloadAnimOver()` and `GetIdleIn()` do not change.
- **Q-X4: yes.** A short Conventions bullet "Rate of fire range (per weapon, P15x)" was added to `CLAUDE.md` and to the "Project wiring — hl" block of
  `.claude/agents/product-owner.md`, `architect.md` and `developer.md` (the same line in all four, after the "Round in the chamber" bullet), 2026-12-04. It ships in this task's hl PR.

Recorded decisions (follow from the requirement):

- **D-a.** The pick happens **once per weapon instance, on the server**, the first time a player gets that instance. A dropped weapon that is picked up again,
  by the same player or anyone else, **keeps its RPM** (it is the same entity, as with `m_fDrawnBefore` in P15p and the clip in P15t). A new instance
  (give, loadout, armoury, a respawned map weapon, a new round's loadout) gets a new pick.
- **D-b.** Picking up a second AUG while carrying one only takes its ammo (`AddDuplicate`). The carried AUG keeps its RPM, and the touched instance is destroyed.
- **D-c.** Semi mode is limited by the same 60 / RPM gap (as today, where Semi uses the cycle time). The dry click stays 0.2 s.
- **D-d.** Burst: the AUG has no Burst mode. The base class only gives `ShotInterval`. A Burst weapon keeps its own `BurstDef` gaps. A future Burst weapon
  that gets an RPM range must decide how its rounds are spaced, and that is out of scope here.
- **D-e.** Sustained accuracy (P12u), the kick and the spread do not change: the drop is still per shot, so a faster AUG reaches the 70 % floor in less time.
- **D-f.** NPCs do not carry the AUG (`tf_npc_weapon.cpp` has no AUG row), and their weapon rows keep their own cycle. Out of scope.

## 1. Goal

`CBaseWeaponContext` gets a min / max rate of fire (RPM, 0 / 0 = undefined, today's behaviour). The AUG A1 sets 650 / 750. Every AUG instance a
player gets fires at a random RPM in that range, kept for the life of the instance, and the same in SP, MP, the server and client prediction.

## 2. Findings (P15w worktree, fork `tf-base-142` + P15w changes)

- **Fire gate.** `CBaseWeaponContext::ItemPostFrame` (`weapon_context.cpp:170`) fires when
  `tf_trigger::ShouldFire( mode, IN_ATTACK held, latch, CanAttack( m_flNextPrimaryAttack ))` (`tf_trigger_mode.h:91`). Above it, the player-level
  gate `m_flNextAttack` (deploy, reload, holster) stops `ItemPostFrame` altogether. **Nothing in the fire path reads `m_flShootAnimEnd`.** Every weapon
  sets `m_flNextPrimaryAttack = GetNextPrimaryAttackDelay( <W>_CYCLE_TIME )` after a shot (the AUG: `aug_a1.cpp:159`, `auga1::CycleTime( zoomed )`,
  0.0825 / 0.135 s).
- **What the shoot animation does block today:**
  - `SendNamedShootAnim` (`weapon_context.cpp:1067`) -> `FinishShootAnim` (`:751`) sets `m_flShootAnimEnd = now + len` (AUG `shoot` / `shoot_empty`,
    about 1.46 s) and sets the idle due time to the same moment.
  - **Reload:** `ReloadAnimOver()` (`weapon_context.h:150`) is the input of `tf_reload_gate::Decide` (`weapon_context.cpp:194-219`): R during the
    animation is queued, and each new shot moves the queue to the end of its own animation (P12i A8).
  - **Fire-mode switch:** `tf_trigger::IdleBlock` (`tf_trigger_mode.h:166`) refuses T with `SwitchBlock::Animation`.
  - **Idle:** `NamedWeaponIdle` waits for `m_flTimeWeaponIdle`, which each shot pushes to the end of the new animation.
  - **The empty-weapon decision** (`tf_empty_weapon`, bots only) waits for `ReloadAnimOver()`.
  - **Weapon switch / holster:** not blocked (`tf_weapon_switch::OnRequest` does not look at the animation).
  - **P14i last-shot pose:** the AUG is a named weapon (`AUGA1_LAST_SHOT_ANIM -1`): `shoot_empty` and then `idle_empty` replace it, and nothing in it gates fire.
- **Give paths.** Every way a player gets a weapon ends in `CBasePlayer::AddPlayerItem` (`player.cpp:3997`): `GiveNamedItem` (the `give` command
  `game.cpp:723`, the spawn loadouts `game.cpp:934-962`, `player.cpp:3883 / 5246`, `game_player_equip`, the armoury through `TF_GiveNewItem`, bots
  `tf_bot_loadout_run.cpp:72`, the TDM / bomb-defuse round loadouts) and the weaponbox / map-weapon touch (`weapons.cpp:652`, `:1251`, which pass
  **the same entity** that was dropped). A new instance goes through `CBasePlayerWeapon::AddToPlayer` (`weapons.cpp:760`). A duplicate goes through
  `AddDuplicate` and is killed. `AddToPlayer` is therefore the one server-side point where "a player gets a new weapon" happens, and it runs again for a re-picked instance.
- **Save / load.** Weapon context fields are saved through `DEFINE_BASEPLAYERWEAPON_FIELD` / `DEFINE_CUSTOM_FIELD` (`weapons.cpp:460-486`). A load
  does not call `AddToPlayer`.
- **Client prediction.** `server/client.cpp:1937-1970` (`GetWeaponData`) and `client/weapon_predicting_context.cpp:268-330`
  (`ReadWeaponSpecificData` / `WriteWeaponSpecificData`) carry the weapon state. In `weapon_data_t`, `iuser1` (shots), `iuser2` (latch), `iuser3`
  (`WeaponNetExtra`: the AUG's scope resume), `fuser1` / `fuser4` (accuracy), `fuser2` / `fuser3` (`WeaponNetExtra`: the AUG's kick direction),
  `m_fReloadTime` (sustained), `m_flNextReload` (shoot animation end), `m_fInZoom` (reload queue), `m_iWeaponState` (mode / latch / burst / drawn),
  `m_flPumpTime` / `m_fNextAimBonus` (burst) are all in use. **`iuser4` is free and is not in the `weapon_data_t` block of `game_dir/delta.lst`.**
  `m_fAimedDamage` is free but is 6 bits at x0.1 (0 to 6.3), which is too small.
- **Bots** (SyPB-style, MP only) fire through the same weapon context with `IN_ATTACK`, and no bot table holds a fire rate. They inherit the change.
- **Self-test harness.** `client/tf_trigger_selftest.cpp` `AugSim` (`:1181`) drives a client `CAugA1WeaponContext` frame by frame. Its context never
  goes through `AddToPlayer`, so its RPM stays 0, the CS cycle applies, and `TestAugContext` (`:1227`, "11 to 13 rounds, gaps >= 0.0825 s; zoomed
  6 to 8, >= 0.135 s") keeps passing unchanged. The server has scripted `tf_test_*` commands in `game.cpp` (pattern: `tf_test_droprepick`, `:1351`).

## 3. Design

| # | Decision |
|---|---|
| **D1** | New pure module `game_shared/weapons/tf_rate_of_fire.{h,cpp}` (namespace `tf_rate_of_fire`). It holds the range type, clamping, the pick, the shot interval, the net / save sanitiser and the per-weapon table used by the self-tests (it follows `tf_accuracy::MakeSustained` / `SustainedFor`). It does not depend on the engine and is unit-tested in the client self-test. |
| **D2** | `CBaseWeaponContext` gets the three values: `m_iMinRateOfFire`, `m_iMaxRateOfFire` (the range, 0 by default, set **only** in a weapon constructor through `SetRateOfFireRange`) and `m_iRateOfFire` (the picked RPM of this instance, 0 = undefined or not picked yet). `ShotInterval( fallbackCycle )` returns `60 / m_iRateOfFire` when an RPM was picked, else the fallback. A weapon passes its own cycle as the fallback, so every weapon without a range keeps exactly today's code path. |
| **D3** | **The pick (server only)** is `CBasePlayerWeapon::TF_EnsureRateOfFire( why )`. If the range is defined and `m_iRateOfFire == 0`, it picks `tf_rate_of_fire::Pick( range, RANDOM_LONG( min, max ))`, or the test-build override `tf_dev_rof_force`, and logs `TFROF pick`. It is called from `CBasePlayerWeapon::AddToPlayer` (`why = "give"`, which covers every give path and re-picks, D-a) and from `CBasePlayerWeapon::ItemPostFrame` (`why = "late"`: an old save, or any path that skipped `AddToPlayer`; it costs one int compare per frame). The client never picks. |
| **D4** | **Fire gate (requirement 4).** The AUG's `PrimaryAttack` sets `m_flNextPrimaryAttack = GetNextPrimaryAttackDelay( auga1::ShotCycle( zoomed, RateOfFire() ))`. The pure `auga1::ShotCycle` implements Q-X1 A: `rpm > 0 ? 60 / rpm : CycleTime( zoomed )` (with an RPM, zoom never changes the gap). The fire path stays independent of the shoot animation, and that rule is now **pinned by tests**: with an RPM, round n+1 fires at 60 / RPM while `ShootAnimOver()` is still false, and `SendNamedShootAnim` restarts `shoot` every round. R, T and the idle keep the P12i rules (Q-X3: they wait for the animation). |
| **D5** | **Network.** `weapon_data_t.iuser4` = `m_iRateOfFire` for every weapon (0 for weapons without a range). `game_dir/delta.lst` `weapon_data_t` gets `DEFINE_DELTA( iuser4, DT_INTEGER, 11, 1.0 )` (unsigned, 0 to 2047 >= `kMaxRpm` 2000). It costs 11 bits once per weapon when the value changes, and 0 in steady state. The client applies it with `ApplyRateOfFireState` (sanitised to the context's range: a value outside it is clamped, and any value for a weapon without a range becomes 0). It logs `TFROF net` when the value changes. `WeaponNetExtra` is not used: the RPM is a base property, not a weapon-owned extra, and the AUG's `iuser3` / `fuser2` stay untouched. Client and server must be the same build (a delta change, as in P13n / P14v). |
| **D6** | **Save.** `DEFINE_CUSTOM_FIELD( m_iRateOfFire, FIELD_INTEGER, ... )` in `CBasePlayerWeapon`'s datadesc, read back through `ApplyRateOfFireState`. An old save has no field, so the value is 0 and D3 `late` picks it on the first frame. |
| **D7** | **Logs (both builds, `developer 2`):** `TFROF pick w=<code> rpm=<n> interval=<s> range=<min>-<max> src=random|forced why=give|late ent=<n> p=<n> side=server`; `TFROF keep w=<code> rpm=<n> why=give ent=<n> p=<n>` when a re-picked instance already has one; `TFROF net w=<code> rpm=<old>-><new> side=client` (client, on change, `ShouldRunFuncs`). The AUG's `TFSHOT fire` line gains `rpm=<n> next=<interval> t=<time>`, so the evidence can measure the gaps. |
| **D8** | **Test build only (`#ifdef TF_DEV_TESTS`):** the server cvar `tf_dev_rof_force` (default 0 = random; any other value is clamped into the weapon's range by `Pick`) is used for deterministic evidence. The server command `tf_test_rof <client#> [...]` is described in 5.2. The client self-tests go in `tf_trigger_selftest` and `tf_weapons_selftest` (5.1). |
| **D9** | **SP / MP parity.** Everything lives in `CBaseWeaponContext` / `CBasePlayerWeapon` and does not depend on the rules class (`CHalfLifeRules` / `CHalfLifeMultiplay` are never consulted). `tf_test_rof` reports the active rules class and runs in both SP and MP, including the non-trivial cases: drop and re-pick while a pistol is carried, a duplicate pick-up while carrying an AUG, and a second player taking the dropped AUG (MP). |

## 4. Contract (signatures only)

### 4.1 `game_shared/weapons/tf_rate_of_fire.h` (new)

```cpp
namespace tf_rate_of_fire
{
constexpr int kUndefined = 0;        // 0 / 0 = the weapon's own cycle time (today's behaviour)
constexpr int kMaxRpm = 2000;        // fits the 11-bit weapon_data_t.iuser4 (2047)
constexpr int kNetBits = 11;
struct Range { int minRpm; int maxRpm; };
constexpr Range kNone = { 0, 0 };

Range MakeRange( int minRpm, int maxRpm );   // either <= 0 -> kNone; each clamped to <= kMaxRpm; min > max -> swapped
constexpr bool IsDefined( const Range &r ) { return r.minRpm > 0 && r.maxRpm >= r.minRpm; }
int Pick( const Range &r, int roll );        // undefined -> 0; else roll clamped to [min, max] (server: roll = RANDOM_LONG( min, max ) or tf_dev_rof_force)
bool NeedsPick( const Range &r, int current ); // IsDefined( r ) && current == 0
int FromState( const Range &r, int raw );     // net / save value: undefined range -> 0; raw <= 0 -> 0; else clamped to [min, max]
float IntervalFor( int rpm );                 // rpm > 0 -> 60 / rpm; else 0
float ShotInterval( int rpm, float fallback ); // rpm > 0 -> IntervalFor( rpm ); else fallback
Range RangeFor( int weaponId );               // the per-weapon table: WEAPON_AUGA1 -> { AUGA1_MIN_RPM, AUGA1_MAX_RPM }, every other id kNone
}
```

### 4.2 `game_shared/weapon_context.h` (changed): `CBaseWeaponContext`

```cpp
// P15x rate of fire (RPM). The range is fixed per weapon type (set by the constructor through SetRateOfFireRange); the picked value is per instance,
// chosen once by the server when a player first gets the instance (CBasePlayerWeapon::TF_EnsureRateOfFire) and networked in weapon_data_t.iuser4.
int m_iMinRateOfFire = tf_rate_of_fire::kUndefined;
int m_iMaxRateOfFire = tf_rate_of_fire::kUndefined;
int m_iRateOfFire = tf_rate_of_fire::kUndefined;     // 0 = undefined / not picked: the weapon's own cycle time
void SetRateOfFireRange( int minRpm, int maxRpm );   // MakeRange; constructor only
tf_rate_of_fire::Range RateOfFireRange() const;
int RateOfFire() const { return m_iRateOfFire; }
bool HasRateOfFire() const { return m_iRateOfFire > 0; }
bool PickRateOfFire( int roll, const char *why, bool forced );   // NeedsPick -> m_iRateOfFire = Pick, logs TFROF pick; returns true when it picked
void ApplyRateOfFireState( int raw );                // FromState (client net read, save restore)
float ShotInterval( float fallbackCycle ) const;     // tf_rate_of_fire::ShotInterval( m_iRateOfFire, fallbackCycle )
```

`#include "weapons/tf_rate_of_fire.h"` is added to `weapon_context.h`. `RANDOM_LONG` and the cvar stay in the server entity (D3), so the context does no
randomness of its own.

### 4.3 `server/weapons.h` / `server/weapons.cpp` (changed): `CBasePlayerWeapon`

```cpp
void TF_EnsureRateOfFire( const char *why );   // server: NeedsPick -> PickRateOfFire( roll, why, forced ); else on why=="give" with an RPM logs TFROF keep
```

- `AddToPlayer`: call `TF_EnsureRateOfFire( "give" )` after `CBasePlayerItem::AddToPlayer`, before `AddWeapon()`.
- `ItemPostFrame`: call `TF_EnsureRateOfFire( "late" )` before `m_pWeaponContext->ItemPostFrame()`.
- Datadesc: the custom field `m_iRateOfFire` (D6).
- Roll: `RANDOM_LONG( range.minRpm, range.maxRpm )`. In the test build only, a non-zero `tf_dev_rof_force.value` replaces the roll (`forced = true`).

### 4.4 AUG A1 (changed)

- `game_shared/weapons/aug_a1.h`: `#define AUGA1_MIN_RPM 650` and `#define AUGA1_MAX_RPM 750` (`[human] P15x`), and in `namespace auga1`:
  `float ShotCycle( bool zoomed, int rpm );` = `tf_rate_of_fire::ShotInterval( rpm, CycleTime( zoomed ))` (Q-X1 A: with an RPM the zoom does not matter). The
  header comment of `AUGA1_CYCLE_TIME*` notes that they are the fallback while no RPM was picked.
- `aug_a1.cpp`: the constructor calls `SetRateOfFireRange( AUGA1_MIN_RPM, AUGA1_MAX_RPM )`. `PrimaryAttack` uses `auga1::ShotCycle( zoomed, RateOfFire() )`
  (line 159) and adds `rpm=` / `next=` / `t=` to the server `TFSHOT fire` line. Nothing else in the AUG changes (dry click, kick, spread, scope, reload, idle).

### 4.5 Network (changed)

- `server/client.cpp` `GetWeaponData`: `data->iuser4 = ctx->m_iRateOfFire;` (every weapon, outside the accuracy-profile `if`).
- `client/weapon_predicting_context.cpp`: in `ReadWeaponSpecificData`, keep the old value, call `weapon->ApplyRateOfFireState( data.iuser4 )`, and log
  `TFROF net` on a change. In `WriteWeaponSpecificData`, `data.iuser4 = weapon->m_iRateOfFire;`.
- `game_dir/delta.lst` `weapon_data_t`: add `DEFINE_DELTA( iuser4, DT_INTEGER, 11, 1.0 )` after `iuser3`. `scripts\build-game.bat` already copies it.

## 5. Tests to define

All self-tests are compiled only in the test build (`TF_DEV_TESTS`). Every branch of `tf_rate_of_fire` is covered.

### 5.1 Client self-tests

**`client/tf_trigger_selftest.cpp`** (`tf_trigger_selftest`):

- `TestRateOfFireRules` (pure `tf_rate_of_fire`):
  - `MakeRange`: (650, 750) kept; (750, 650) swapped; (0, 750), (650, 0), (-5, 700) -> `kNone`; (650, 5000) -> max `kMaxRpm`.
  - `IsDefined`: true and false cases.
  - `Pick`: undefined -> 0; a roll below / inside / above the range -> min / the roll / max.
  - `NeedsPick`: defined with 0 -> true, defined with 700 -> false, undefined -> false.
  - `FromState`: undefined range with raw 700 -> 0; raw 0 / -3 -> 0; 600 -> 650; 800 -> 750; 700 -> 700.
  - `IntervalFor`: 600 -> 0.1, 750 -> 0.08, 650 -> 0.0923 (+-1e-4), 0 -> 0.
  - `ShotInterval`: rpm 0 -> the fallback, rpm 700 -> 60/700.
  - `RangeFor( WEAPON_AUGA1 )` == {650, 750}, `RangeFor( WEAPON_AK47 )` == `kNone`.
  - `kMaxRpm <= (1 << kNetBits) - 1`.
- `TestRateOfFireAugContext` (an `AugSim` whose context has `m_iRateOfFire` set with `ApplyRateOfFireState`, the client's view of a server pick):
  - A new context: range 650 / 750, `RateOfFire() == 0` (the client never picks), and `ShotInterval( 0.0825 ) == 0.0825`.
  - `ApplyRateOfFireState( 750 )`, Full-Auto, Fire held 1 s at 0.01 s frames: 12 to 13 rounds, every gap >= 0.08 s - 1 frame.
    `ApplyRateOfFireState( 650 )`: 10 to 11 rounds, every gap >= 0.0923 s - 1 frame. Held 3 s at 700 RPM: the average gap is 60/700 +- 0.01 s (creep correction keeps the rate).
  - **The shoot animation does not gate fire:** at 700 RPM, rounds 2..n fire while `ShootAnimOver()` is false (the 1.46 s animation is still running), and each
    round sets `m_flShootAnimEnd` to its own new end (the animation restarts).
  - Zoomed (`fov 55`) at 700 RPM: the gaps are 60/700, the same as unzoomed (Q-X1 A): `auga1::ShotCycle( true, 700 ) == auga1::ShotCycle( false, 700 ) == 60/700`, and `ShotCycle( true, 0 ) == 0.135`.
  - Semi at 700 RPM: Fire held -> 1 round; release / click every 0.05 s -> one round per click, but never two closer than 60/700 - 1 frame (D-c).
  - The P12i rules stay (Q-X3): R during the animation is queued, not started; T is refused with `animation`. The idle is due at the end of the last round's animation.
  - `Holster()` then `Deploy()` keep `RateOfFire()` (the value belongs to the instance, and a switch does not reset it).
  - The sustained accuracy still drops 1 point per round (P12u; the AUG has the default row): N rounds -> `100 - N`, floored at 70.
- `TestRateOfFireUndefinedWeapons`: an AK-47 sim with `ApplyRateOfFireState( 700 )` stays at 0 (no range) and still fires at `AK47_CYCLE_TIME`.
  A `Probe : CBaseWeaponContext` built with the defaults has range 0 / 0 and `ShotInterval( x ) == x`.

**`client/tf_weapons_selftest.cpp`** (`tf_weapons_selftest`):

- `TestRateOfFireTable`: one context per registry weapon (the `TestChamberRule` list; the count must equal `tf_weapon_registry::Count()`, so a new weapon
  must be added). Only the AUG A1 has a defined range (650 / 750). Every context's range equals `tf_rate_of_fire::RangeFor( id )`. Every context starts with `RateOfFire() == 0`.
- `TestRateOfFireDelta`: in the `delta.lst` the engine loads (`fs::LoadFileToBuffer`, `tf_net_models::FindField`), `weapon_data_t.iuser4` exists, is unsigned,
  `DT_INTEGER`, multiplier 1 and `bits == tf_rate_of_fire::kNetBits` (11). SKIP when the file cannot be read, as `TestModelIndexDeltaWidths` does.

### 5.2 Server self-test `tf_test_rof <client#> [stage]` (`server/game.cpp`, test build only)

It is scripted from the console like `tf_test_droprepick`, and every line is `TFROFTEST <single-player|multiplayer>: ok|FAIL <what>`, ending in `PASS` / `FAIL`.

- **(no stage), synchronous:** removes the boxes, strips the client, gives `weapon_auga1` + `weapon_hkusp`, then checks:
  - The AUG rpm is in [650, 750] and the USP rpm is 0.
  - The AUG is dropped (`DropPlayerItem`) while the USP is still carried; the box holds the same instance with the same rpm. The box is touched after
    clearing `m_flDropperNoTakeUntil`, and the re-picked AUG has the **same** rpm (D-a). The client has the AUG and the USP.
  - Giving a second `weapon_auga1` while carrying one leaves the carried rpm unchanged (D-b).
  - 30 cycles of strip + give AUG: every rpm is in range, and at least 2 distinct values appear (it is random).
  - With `tf_dev_rof_force 712`, a fresh give gives 712; with 900, it gives 750 (clamped); `tf_dev_rof_force 0` restores random.
- **`setup [rpm]`:** strips the client and gives AUG + USP (forced rpm when given) for the live runs. **`report`:** logs the rpm of the AUG the client
  carries and of each AUG box in the world.

### 5.3 Existing tests that must change

**None.** `TestAugContext`'s cycle checks run on a client context with no picked RPM, so they still use `CycleTime` and pass unchanged.
`TestChamberRule` and `TestModelIndexDeltaWidths` are not affected: the new delta field is not a model index, and its `ForEachField` walk only flags model-index-named fields.
If the developer finds otherwise, they stop and ask; this design is not BLOCKED on this point.

### 5.4 Evidence runs (test build, `TF_EXPECT_KIND=test`, worktree dist, `run.bat` window 1600x900, no mouse capture)

1. **SP** `scripts\run.bat x64 +developer 2 +map fy_dust_c11`:
   - `tf_test_rof 1` -> PASS.
   - `tf_test_rof 1 setup 650`: hold fire over one magazine, unzoomed and zoomed. The `TFSHOT` lines show `rpm=650` and the `t=` gaps average 0.0923 s.
   - Repeat with 750 (0.08 s).
   - R during the animation is still queued (`TFRELOADQ queued`).
   - Drop with G and pick up again: `TFROF keep`, same rpm.
2. **MP** listen server `+maxplayers 4` + a second client:
   - `tf_test_rof 1` and `tf_test_rof 2` -> PASS on `multiplayer`.
   - Client 2 gets an AUG through the armoury and another through `give`: two `TFROF pick` lines with independent values. Client 2's `TFROF net` equals the server pick.
   - Client 2 holds fire. Its predicted shots (client `TFWANIM shoot` / fire events) match the server `TFSHOT` count, with no doubled or missing shots.
   - The host drops its AUG, client 2 picks it up: `TFROF keep` with the host's rpm.
   - A bot given an AUG (MP only) logs a pick and fires at it.
3. **Real build smoke** (`scripts\build-game.bat x64`) SP and MP: give an AUG and fire. `TFROF pick` appears, `tf_test_rof` / `tf_dev_rof_force` do not exist, and there is no `Host_Error`.
4. `tf_trigger_selftest` and `tf_weapons_selftest` report 0 failed, and the other self-test suites keep their counts.

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_rate_of_fire.h`, `.cpp` | **new**, 4.1 |
| `game_shared/weapon_context.h`, `.cpp` | 4.2 (members, `SetRateOfFireRange`, `PickRateOfFire`, `ApplyRateOfFireState`, `ShotInterval`, logs) |
| `game_shared/weapons/aug_a1.h`, `.cpp` | 4.4 |
| `server/weapons.h`, `server/weapons.cpp` | 4.3 (`TF_EnsureRateOfFire`, `AddToPlayer`, `ItemPostFrame`, datadesc) |
| `server/client.cpp` | 4.5 server side |
| `client/weapon_predicting_context.cpp` | 4.5 client side |
| `game_dir/delta.lst` | `weapon_data_t.iuser4`, 11 bits |
| `server/game.cpp` | `tf_dev_rof_force` cvar + `tf_test_rof` (test build only) |
| `client/tf_trigger_selftest.cpp`, `client/tf_weapons_selftest.cpp` | 5.1 |
| Build lists (`server/CMakeLists.txt`, `client/CMakeLists.txt` or the shared source list the other `tf_*.cpp` use) | add `tf_rate_of_fire.cpp` to both DLLs |
| `TACTICAL_FORCE.md` | new section "Rate of fire (P15x)": the properties, the pick rule (once per instance, server, on give, kept through drop / repick, `late` for old saves), `ShotInterval`, `iuser4` 11 bits, logs, `tf_dev_rof_force`, `tf_test_rof`, and the AUG row (650-750, the Q-X1 answer) |

hl: `plans/2026-11-30_2026-12-04/p15x-rate-of-fire/{implementation-plan.md, evidence/}`, the gitlink bump, and the `CLAUDE.md` bullet and the three agent wiring
blocks (Q-X4; already added in the hl working tree, commit them with this task). No FGD, back-weapon, ground-row or `import-dev-assets.bat` change: no new weapon or model.

## 7. Database, API, environment variables

- **Database changes:** none (no database).
- **API changes:** none. The only network change is the delta field in D5.
- **Environment variables:** none. The test-build cvar `tf_dev_rof_force` is a console variable, not configuration.

## 8. Done when

- The test and real x64 builds are clean.
- `tf_trigger_selftest` and `tf_weapons_selftest` report 0 failed (new tests included, no existing test changed).
- `tf_test_rof` passes in SP and MP.
- The evidence in 5.4 is saved under `evidence/`.
- `TACTICAL_FORCE.md` is updated.
- The fork PR is merged and tagged, and the hl PR bumps the gitlink.
- The conventions are met (SP/MP parity, test-only code under `TF_DEV_TESTS`, `TF...` logs in both builds).
