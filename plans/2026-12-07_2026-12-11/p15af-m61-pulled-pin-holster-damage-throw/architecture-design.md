# P15af: M61 grenade: 6-animation grenade set (`holster_pulledpin`), switch with the pin pulled, damage 150 / blast 8 m, throw 12 m (15 m running forward): architecture design

- **Task:** P15af (`plans/2026-12-07_2026-12-11/p15af-m61-pulled-pin-holster-damage-throw/`). Feature ID: none yet. `description.txt` was written by the
  architect from the relayed request and is flagged for the product-owner.
- **Depends on:** P15ac (player grenades: `tf_grenade`, `CGrenadeWeaponContext`, `CPlayerGrenade`, the queued switch D16; merged, fork tags 152-156),
  P15p (holster before a switch), P15r (camera tilt: `holster*` labels tilt by themselves), P15ae (`weapon_meter`, merged at `tf-base-158`: used in the evidence).
- **Branches:** fork `redplane/PrimeXT` `tf/p15af-m61-pulled-pin` from the **latest `tf-base-N` tag when the work starts (158 today)**, own worktree and own
  dist (never the user's `dist\x64`); PR into the fork's `master`, tag `tf-base-N+1`; hl `features/p15af-m61-pulled-pin` bumps the gitlink and carries the
  convention / doc changes (section 6). No engine change, no delta change.
- **Status: CONFIRMED ([human] 2026-12-06, relayed by the coordinator: "Defaults are ok, keep doing the work, I will verify once done in game").** All seven questions Q-P1 to Q-P7 take the proposed defaults; the existing-test changes of section 5.3 are approved; `description.txt` is accepted as written.
- **Author:** architect agent, 2026-12-06. No production code.

## 0. Questions for the human (all answered [human] 2026-12-06: the proposed default of each row was chosen)

| # | Question | Proposed default | Alternatives |
|---|---|---|---|
| **Q-P1** | **The armed grenade when the player switches away with the pin pulled.** | **The pin is put back: the grenade is kept, the count is unchanged, nothing is thrown or dropped.** This is what the human's model shows (its QC: "holster_pulledpin ... pin re-inserted, left hand back, grenade back to idle, drop out") and what today's instant switch already does (`CGrenadeWeaponContext::Holster` logs `TFGREN safe`). Drawing the grenade again later starts from `draw` with the pin in. | (b) The grenade is dropped live at the feet (fuse from the switch, count - 1), as at death. (c) The grenade is thrown at the switch. |
| **Q-P2** | **When is the pin back in?** (decides death during `holster_pulledpin`) | **At the pin-seat frame of `holster_pulledpin`** (frame 40 = 1.333 s of 2.733 s, where the model plays `pinpull.wav`): killed **before** it, the grenade leaves the hand live (the P15ac death rule, fuse 4 s); killed **after** it, the grenade is safe and lost with the body. The third-person p_ model shows `idle_armed` until the seat, `idle` after. | (b) Safe from the first frame of `holster_pulledpin` (simpler; a death during it never drops a live grenade). |
| **Q-P3** | **Switch pressed during `pullpin`** (the pin is coming out). | **Queued until `pullpin` ends (as Q-G4: an animation is not cut), then `holster_pulledpin` plays.** The switch wins: **no throw**, even if Fire was let go during `pullpin` (today a release during `pullpin` throws at its end). | (b) `holster_pulledpin` cuts `pullpin` at once (visible pop: the sequence starts from the end pose of `pullpin`). (c) The throw wins: a Fire release during `pullpin` still throws, then the plain `holster` plays (today's behaviour). |
| **Q-P4** | **How is "at most 12 m / 15 m" measured?** P15ac measured the range "on flat ground at the release height" (the grenade lands about 12 % further on the floor: 12 m -> about 13.4 m, 15 m -> about 16.5 m from standing eye height). | **On the floor the thrower stands on: from the release point (16 u = 0.4 m in front of the eye) to the first floor impact, at the best throw angle.** The launch speed is solved for the real release height above the player's feet (standing, crouched, in the air: each gets at most 12 m). What `weapon_meter` and the 5 m floor stripes of `tf_grenadetest` show. | (b) Keep the P15ac convention (release height): simpler, but the meter shows 13.4 m / 16.5 m. |
| **Q-P5** | **"Running forward" between 0 and 15 m.** | **Linear in the forward speed:** range = 12 m + 3 m x f, f = the player's horizontal speed along the throw's horizontal direction / his top run speed with the grenade in hand (`tf_speed::SpeedFromPenalty( PenaltyFromWeight( 0.45 kg ))` = 145.8 u/s, i.e. `kBaseMaxSpeed` minus the M61 weight penalty), clamped to [0, 1]. Standing or running backward 12 m, walking forward (68.75) about 13.4 m, full run 15 m. Strafing does not raise the cap. | (b) Only above `tf_speed::kRunThreshold` (75 u/s): walking forward = 12 m, ramp 75 -> 145.8 u/s to 15 m. (c) A step: 15 m above `kRunThreshold`, else 12 m. |
| **Q-P6** | **Screen-shake radius** (`M61_SHAKE_RADIUS_M` 25 m was decided as "10 m past the 15 m blast"). | **18 m** (keeps the decided rule: 8 m blast + 10 m). Amplitude 16, 150 Hz, 1.5 s unchanged. | (b) Keep 25 m. |
| **Q-P7** | **G (drop) while the pin is out** (P15ac Q-G16: refused). | **Unchanged: refused** while the pin is out (Armed, and `holster_pulledpin` before the pin seats); a switch is now the way to put the pin back. | (b) G with the pin out also puts the pin back and drops the stack. |

Not questions (decided by the design, the human may still object):
- **Per-type throw ranges.** The global `tf_grenade::kMaxThrowRangeM` (25 m) becomes two fields of each `tf_grenade::Def`: `throwRange` and `runThrowRange`
  (headers: `<W>_THROW_RANGE_M`, `<W>_RUN_THROW_RANGE_M`), so a future smoke or flashbang can have its own. The three test-build dev grenades take 12 / 15.
- **Switch during `throw` or `draw`** (the grenade already left the hand / the next one is coming up): unchanged from P15ac D16 (queued, then the plain
  `holster`, which is now the model's short 0.8 s pin-in `holster`).
- **Instant switches** (give, drop auto-select, death, loadouts, test commands) with the pin out: unchanged (`Holster()` makes it safe, no animation).
- **Damage falloff:** unchanged (linear, walls block, `DMG_NEVERGIB`): 150 at the centre, 75 at 4 m, 0 at 8 m. A player at 100 health with no armour dies
  within about 2.67 m.

## 1. Goal

The M61 uses the new 6-sequence grenade set; a switch with the pin pulled plays `holster_pulledpin` (pin back in) and then draws the target weapon; the
blast is 150 damage over 8 m; a throw lands at most 12 m away (15 m at a full forward run). SP and MP behave the same.

## 2. Findings (fork `tf-base-158`)

- **The human's model** (`D:\big-projects\tactical-force\skins\build_m-61\v_m-61.mdl`, compiled 2026-12-06 00:29, read only; frames counted in the SMDs,
  length = ( frames - 1 ) / fps as the engine computes it): `idle` 91 frames @ 30, **loop** (was 1 frame); `pullpin` 51 @ 34.17 = 1.463 s; `throw` 29 @ 30 =
  0.933 s; `draw` 31 @ 30 = 1.0 s; **`holster` 17 @ 20 = 0.8 s** ("pin in: idle -> drop out"; was 83 frames = 2.733 s from the pin-out pose: the P15ac
  known issue R2, the holster pop from `idle`, is **fixed by the model**); **`holster_pulledpin` 83 @ 30 = 2.733 s** ("starts at the end of pullpin: pin
  re-inserted ... drop out"), event 5004 `weapons/pinpull.wav` at **frame 40 (1.333 s)**. `target_view` bone kept (the P15r tilt matches `holster*` labels:
  `holster_pulledpin` tilts with no code). The user's `dist\x64` holds an older install; the worktree dist gets the new one by re-running
  `scripts\import-dev-assets.bat` (its `call :skin m-61` row already copies it; no script change).
- **Grenade animation set** (`tf_weapon_anim.h:54`): `enum class GrenadeRole { Idle, PullPin, Throw, Draw, Holster, Count }`, `ResolveGrenade` by label, no
  fallbacks, `GrenadeMissingMask` = every role is required (`TestGrenadeModelsComplete`).
- **Holster path** (`weapon_context.cpp:1186-1222`): `HolsterLength()` / `StartHolster()` (non-virtual) always take `GrenadeRole::Holster` for a
  `grenadeAnims` row. The server (`TF_DoSwitchRequest`, the `DeferDue` block of `ItemPostFrame`) and the client prediction (`weapon_predicting_context.cpp:90`,
  `:396-430`) read `HolsterLength()` for the wait, so the length and the played sequence must come from one role choice.
- **Why the switch waits today:** `tf_grenade::BusyLeft( Armed )` = `kArmedBusy` (1000 s), so `OnRequest` returns `Defer` and `DeferDue` waits until Fire is
  let go and `throw` has played. `ItemPostFrame` (hence `Step`) does not run while the player's next-attack timer carries a holster (`m_flNextAttack > 0`),
  so Fire cannot throw during a holster; `AdvanceTimers` does run every frame (server `player.cpp:2462`, client `:220`).
- **Drop refusal** (`player.cpp:5083`) uses `ThrowInProgress()`; its log reason reads `BusyAnimLeft() >= kArmedBusy` (must change with the busy value).
- **Throw today** (`tf_player_grenade.cpp:255`): direction = view pitched up 10 degrees; `LaunchVelocity( dir, power, playerVel )` = `dir x MaxThrowSpeed()
  x power + playerVel`, length clamped to `MaxThrowSpeed()` = `sqrt( 25 m x g )` = 616.4 u/s; the spin uses `|v| / MaxThrowSpeed()` (`:89`). A full forward
  run adds the whole run speed and is clipped by the same cap, so running does not throw further today.
- **Blast and shake:** the `Def` row carries `blastRadius` / `maxDamage` / `shakeRadius` from the M61 header (`tf_grenade.cpp:23`); `CPlayerGrenade::Explode`
  uses them. The server self-test (`game.cpp:2067-2125`) hard-codes 7.5 m / 16 m / 25 m / 26 m.
- **Eye height:** per player model (P15z `tf_eye`), so the release height above the feet is read at the throw (`release.z - ( origin.z + pev->mins.z )`),
  not a constant.

## 3. Design

| # | Decision |
|---|---|
| **D1** | **Grenade set of 6.** `GrenadeRole` gains **`HolsterPulledPin`** (label `holster_pulledpin`) after `Holster`; `kGrenadeRoleCount` 6. Found by name, case-insensitive, no fallback (a model without it: a switch with the pin out is instant and the pin goes back silently, the P15p "no holster animation" rule). `TestGrenadeModelsComplete` requires all 6. Fallback lengths (used only when the model cannot be read): `M61_HOLSTER_TIME` **0.8** (was 2.733), new `M61_HOLSTER_PULLEDPIN_TIME` **2.733**, `M61_PIN_SEAT_TIME` **1.333** (frame 40 of `holster_pulledpin` at 30 fps). The ones that did not change stay (`PULLPIN 1.463`, `THROW 0.933`, `DRAW 1.0`). |
| **D2** | **One role choice for the holster.** `CBaseWeaponContext` gets `virtual tf_weapon_anim::GrenadeRole GrenadeHolsterRole() const { return Holster; }` and `virtual void OnGrenadeHolsterStart() {}`. `HolsterLength()` and `StartHolster()` use `GrenadeHolsterRole()` for a `grenadeAnims` row; `StartHolster()` calls `OnGrenadeHolsterStart()` after sending the sequence and logs `TFGREN holster w= role=<holster|holster_pulledpin> seq= len= src=`. `CGrenadeWeaponContext` returns `HolsterPulledPin` when the state is `Armed` or `PinReturning` (the pin is or was out in this holster), else `Holster`. Guns are untouched. |
| **D3** | **New state `PinReturning`** (`tf_grenade::State`, value 6; `Cooking` 5 stays reserved and unreadable). Entered by `CGrenadeWeaponContext::OnGrenadeHolsterStart()` from `Armed`; `m_flPhaseLeft` = the pin-seat time (`PinSeatTime()`: frame 40 / the sequence fps read from the model, else `M61_PIN_SEAT_TIME`; per type through a virtual `FallbackPinSeatTime()` and header `<W>_PIN_SEAT_FRAME 40`). `tf_grenade::PinOut( State, phaseLeft )` (signature change): `Armed` -> true; `PinReturning` -> `phaseLeft > 0`; else false. `IsPinOutPose()`, `ReleaseForDeath()` and `ThrowInProgress()` use it (Q-P2: killed before the seat -> live grenade, after -> safe; G refused before the seat, Q-P7). `Step( PinReturning )` -> `Idle, None` (it never runs during the holster; a safety net). Holster end -> `Holster()` -> `Idle` (logs `TFGREN safe why=holster-pulledpin`, count unchanged, Q-P1). Reselecting the grenade during the holster (`CancelHolster`) redeploys: `draw`, state `Drawing`, pin in. Saved (`m_state`, `m_flPhaseLeft` already are) and networked in `iuser3` / `fuser2` as today (state < 16, the deferred bit stays 16). |
| **D4** | **Armed is no longer busy.** `BusyLeft( Armed )` -> **0**; `kArmedBusy` is removed. A player request while `Armed` (pin out, Fire held or not) now gets `OnRequest` -> `StartHolster` with `holsterLen` = the `holster_pulledpin` length: the holster plays at once, Fire is ignored from then on (next-attack timer), the target draws at its end (P15p). Same code on the server (`TF_DoSwitchRequest`) and the prediction; no change to `tf_weapon_switch`. `BusyLeft( PinReturning )` -> 0 (a holster is already running; a second request retargets). The drop-refusal log reason becomes `IsPinOut() ? "pin-out" : "throwing"`. |
| **D5** | **Switch during `pullpin` (Q-P3).** Still `Defer` (busy = the phase left). `Step`: `PinPulling` ends **with `switchDeferred`** -> `Armed, None` whatever Fire is (no `Release`); the next frame `DeferDue` (busy 0) runs `StartHolster`, which picks `holster_pulledpin` (D2). Without a deferred switch the P15ac rules are unchanged (Fire held -> `Armed`, let go -> `Release`). |
| **D6** | **Blast (item 3).** `M61_MAX_DAMAGE` **150**, `M61_BLAST_RADIUS_M` **8** (314.96 u), `M61_SHAKE_RADIUS_M` **18** (Q-P6; the comment keeps "10 m past the blast" and a `static_assert( M61_SHAKE_RADIUS_M >= M61_BLAST_RADIUS_M )`). The explosion-sound comment ("heard well past the 25 m shake radius") is updated; volume / attenuation unchanged. |
| **D7** | **Throw range (item 4, Q-P4, Q-P5).** `Def` gains `throwRange` and `runThrowRange` (u; M61 `M61_THROW_RANGE_M 12` = 472.44 u, `M61_RUN_THROW_RANGE_M 15` = 590.55 u; `IsValid`: `0 < throwRange <= runThrowRange`). `kMaxThrowRangeM`, `kMaxThrowRange`, `MaxThrowSpeed()` and `LaunchVelocity()` are replaced by the pure `ThrowVelocity( const Def&, const ThrowIn& ) -> ThrowOut`: **(1)** horizontal throw direction `hdir` (none when the throw is straight up or down: f = 0); **(2)** `fwd = dot( playerVel_xy, hdir )`, `f = clamp( fwd / runSpeed, 0, 1 )` (`runSpeed <= 0` -> 0); **(3)** `range = throwRange + ( runThrowRange - throwRange ) x f`; **(4)** `cap = LandingSpeedFor( range, releaseHeight, kRealGravity )` = `sqrt( g ( sqrt( h^2 + R^2 ) - h ))`, the slowest speed whose best-angle landing from height h is R (h clamped to [0, 128 u]); **(5)** `carried = playerVel - max( fwd, 0 ) x hdir` (the forward run is already in the cap; sideways, backward and vertical motion are carried); **(6)** `v = dir x cap x power + carried`, length clamped to `cap`. Invariant (tested): for every input the landing distance on the floor of the feet is `<= range <= runThrowRange`, and `<= throwRange` when not moving forward. Standing with h = 64 u: cap 399.2 u/s, lands 12.0 m at the best launch angle (41.1 degrees: view pitch about -31; a 45 degree launch lands 11.9 m); full forward run: 452.4 u/s, 15.0 m; walking forward about 13.4 m. The server (`TF_ThrowPlayerGrenade`) fills `ThrowIn`: `dir`, `def.throwPower`, `pl->GetAbsVelocity()`, `runSpeed = tf_speed::SpeedFromPenalty( tf_speed::PenaltyFromWeight( registry weightKg ))` (145.8 for the M61: real units from `tf_speed`, no CS number), `releaseHeight = start.z - ( origin.z + pev->mins.z )`. The death drop is unchanged (body velocity, no cap). The spin: `power = |v| / LandingSpeedFor( def.runThrowRange, 0, g )`, clamped to 1. Log: `TFGREN throw-aim p= pitch= launch-pitch= run=<f> range=<m> cap=<u/s> h=<u>`. If the human picks Q-P4 (b): step (4) becomes `sqrt( range x g )` and nothing else changes. If Q-P5 (b) / (c): only `RunFraction` changes. |
| **D8** | **SP / MP parity.** Everything lives in the shared `tf_grenade`, `CGrenadeWeaponContext`, `CBaseWeaponContext`, `TF_ThrowPlayerGrenade` and the shared switch path (`TF_DoSwitchRequest` / prediction); nothing in a rules class. The self-tests and evidence runs cover both, including the multi-item case (switching with the pin out to a USP while a second grenade type is carried, and back). Bots still never select grenades (P15ac Q-G13). |
| **D9** | **Logs (both builds, `developer 2`):** `TFGREN holster ... role=holster_pulledpin`, `TFGREN pin-seat w= count=` (the pin is back: `PinReturning` phase reaches 0), `TFGREN safe why=holster-pulledpin`, the extended `throw-aim` line (D7), `TFSWITCH holster-start` as today. |

## 4. Contract (signatures only)

```cpp
// game_shared/weapons/tf_weapon_anim.h (changed)
enum class GrenadeRole : uint8_t { Idle, PullPin, Throw, Draw, Holster, HolsterPulledPin, Count };	// kGrenadeRoleCount 6
// GrenadeRoleLabel( HolsterPulledPin ) = "holster_pulledpin"

// game_shared/weapons/tf_grenade.h (changed)
struct Def { /* ...existing... */ float throwRange; float runThrowRange; };	// u, flat floor of the feet, from the release point
enum class State : unsigned char { Idle = 0, PinPulling, Armed, Throwing, Drawing, Cooking /* reserved */, PinReturning };
bool PinOut( State s, float phaseLeft );		// Armed; PinReturning while phaseLeft > 0
float BusyLeft( State s, float phaseLeft );		// Idle, Armed, PinReturning -> 0; PinPulling / Throwing / Drawing -> phase left (>= 1 ms); kArmedBusy removed
StepOut Step( const StepIn &in );			// + PinPulling ends with switchDeferred -> Armed, None; PinReturning -> Idle, None
State NetState( int raw );				// Idle..Drawing and PinReturning; Cooking and anything else -> Idle
float RunFraction( const V3 &playerVel, const V3 &dir, float runSpeed );	// clamp( dot( vel_xy, dir_xy unit ) / runSpeed, 0, 1 ); vertical dir or runSpeed <= 0 -> 0
float RangeFor( const Def &d, float runFraction );	// throwRange + ( runThrowRange - throwRange ) * f
float LandingSpeedFor( float range, float releaseHeight, float g );	// sqrt( g ( sqrt( h^2 + R^2 ) - h )), h clamped to [0, kMaxReleaseHeight 128]
float LandingRange( float speed, float elevationDeg, float releaseHeight, float g );	// distance to the floor h below the release
struct ThrowIn { V3 dir; float power; V3 playerVel; float runSpeed; float releaseHeight; };
struct ThrowOut { V3 velocity; float runFraction; float range; float speedCap; };
ThrowOut ThrowVelocity( const Def &d, const ThrowIn &in );	// D7; |velocity| <= speedCap
// removed: kMaxThrowRangeM, kMaxThrowRange, MaxThrowSpeed(), LaunchVelocity(), kArmedBusy

// game_shared/weapon_context.h (changed)
virtual tf_weapon_anim::GrenadeRole GrenadeHolsterRole() const { return tf_weapon_anim::GrenadeRole::Holster; }
virtual void OnGrenadeHolsterStart() {}

// game_shared/weapons/tf_grenade_weapon.h (changed)
tf_weapon_anim::GrenadeRole GrenadeHolsterRole() const override;	// Armed / PinReturning -> HolsterPulledPin, else Holster
void OnGrenadeHolsterStart() override;		// Armed -> PinReturning, phase = PinSeatTime()
float PinSeatTime();				// <W>_PIN_SEAT_FRAME / the model's holster_pulledpin fps, else FallbackPinSeatTime()
virtual float FallbackPinSeatTime() const = 0;
bool IsPinOut() const;				// tf_grenade::PinOut( m_state, m_flPhaseLeft )
// AdvanceTimers: PinReturning reaching 0 logs TFGREN pin-seat once

// game_shared/weapons/m61.h (changed)
#define M61_BLAST_RADIUS_M	8.0f
#define M61_MAX_DAMAGE		150.0f
#define M61_SHAKE_RADIUS_M	18.0f		// 10 m past the blast (Q-P6)
#define M61_THROW_RANGE_M	12.0f		// [human] 2026-12-06
#define M61_RUN_THROW_RANGE_M	15.0f		// [human] 2026-12-06, at a full forward run
#define M61_HOLSTER_TIME	0.8f		// fallbacks (17 frames at 20 fps)
#define M61_HOLSTER_PULLEDPIN_TIME 2.733f	// 83 frames at 30 fps
#define M61_PIN_SEAT_FRAME	40		// holster_pulledpin: the pin seats (model event 5004 pinpull.wav)
#define M61_PIN_SEAT_TIME	1.333f		// fallback: 40 / 30
#define M61_GRENADE_ANIMS	true		// the 6-animation grenade set
```

## 5. Tests to define

All self-tests and test commands exist only in the test build (`TF_DEV_TESTS`).

### 5.1 Client suite `client/tf_grenade_selftest.cpp` (new or extended checks)

- `TestGrenadeTable`: the M61 row radius 314.96 (+-0.1), damage 150, shake 708.66 (18 m), throwRange 472.44, runThrowRange 590.55; `IsValid` false for
  `throwRange` 0 and for `throwRange > runThrowRange`; every row has `shakeRadius >= blastRadius` or 0.
- `TestThrowPhysics` (rewritten for D7): `LandingSpeedFor( 472.44, 64, g )` = 399.2 (+-0.5), `( 590.55, 64, g )` = 452.4 (+-0.5), `( R, 0, g )` = `sqrt( R g )`, a
  negative / NaN height = 0; `LandingRange` at h 0 equals the flat `v^2 sin 2a / g`; for h in {0, 30, 64, 100} the best of `LandingRange( LandingSpeedFor( R, h ), a, h )`
  over a = -80..80 step 0.5 is R (+-1 u) and no angle exceeds R + 0.5 u. `RunFraction`: standing 0; forward 145.8 -> 1; 300 -> 1 (clamped); 68.75 -> 0.4715;
  backward -> 0; sideways -> 0; a vertical dir -> 0; runSpeed 0 -> 0. `ThrowVelocity` on the M61 row: standing, dir at the best angle for h 64 (41.1 degrees) -> lands 12.0 m (+-0.05);
  full forward run -> 15.0 m; walk forward -> 13.4 m (+-0.1); running backward lands short of 12 m; strafing at 145.8 -> |v| <= the standing cap; a sweep of
  1000 pseudo-random inputs (dir, velocity up to 400 u/s incl. vertical, h 0..128): landing <= `runThrowRange` + 0.5 u always and <= `throwRange` + 0.5 u
  whenever f = 0; power 0.5 halves the hand part.
- `TestBlastFalloff`: 150 at 0, 75 (+-0.5) at 157.48 u (4 m), 0 at 314.96 and beyond, negative / NaN -> 150.
- `TestShakeFalloff`: the row check reads 18 m and "past the 8 m blast" (the linear-fraction checks are radius-relative and stay).
- `TestGrenadeStep`: new cases: `PinPulling` ended + `switchDeferred` + Fire held -> `Armed, None`; + Fire let go -> `Armed, None` (no release); `PinReturning` ->
  `Idle, None`; `BusyLeft( Armed )` = 0, `BusyLeft( PinReturning, 0.5 )` = 0; `PinOut( Armed, 0 )` true, `PinOut( PinReturning, 0.5 )` true, `( PinReturning, 0 )`
  false, Idle / PinPulling / Throwing / Drawing false; `NetState( 6 )` = PinReturning, `( 5 )` = Idle; `StateName( PinReturning )` = "pinreturn".
- `TestGrenadeAnimSet`: six labels in order, `kGrenadeRoleCount == 6`; on the installed `v_m-61.mdl` (SKIP when not installed) all six found, lengths pullpin
  1.463, throw 0.933, draw 1.0, **holster 0.8**, **holster_pulledpin 2.733** (+-0.02); `holster_pulledpin` tilts (P15r), `idle` does not; `idle` loops.
- `TestM61Context` (the `GrenSim` frame driver plus the real prediction `HandleWeaponSwitch`, P15p pattern):
  - Armed (Fire held) + a USP request -> `holster_pulledpin` starts that frame (not deferred), `HolsterLength()` 2.733, state `PinReturning`, pin out; Fire let
    go during it -> nothing thrown; at 1.333 s `IsPinOut()` false (`pin-seat`); at the end the USP is in hand, count 2, the grenade state `Idle`.
  - The same with Fire let go before the request (Armed is only reachable with Fire held; covered through `ReadNetExtra` forcing Armed).
  - Request during `pullpin` -> deferred; Fire let go during it -> at the end `Armed`, then `holster_pulledpin` (no throw, count unchanged).
  - Request during `throw` -> deferred, then plain `holster` (0.8 s), no draw; request during `draw` -> plain `holster` at its end; request in Idle -> plain
    `holster` at once (`GrenadeHolsterRole()` = Holster).
  - Reselect the grenade during `holster_pulledpin` -> `draw`, state `Drawing`, pin in, count unchanged. Retarget during it keeps `holster_pulledpin`.
  - No readable model -> `HolsterLength()` 0 (instant switch, pin back silently), `FallbackGrenadeAnimLength( HolsterPulledPin )` = 2.733, `( Holster )` 0.8,
    `FallbackPinSeatTime()` 1.333.
  - `WriteNetExtra` / `ReadNetExtra` round trip of `PinReturning` with its time left.
- `TestGrenadeModelsComplete`: all **6** on every `grenadeAnims` row's installed model.
- `TestGrenadePose`: `IsPinOutPose()` true in Armed and in PinReturning before the seat, false after.

### 5.2 Server self-test `tf_test_grenade <client#> [stage]` (`server/game.cpp`; SP **and** MP, lines `TFGRENTEST <single-player|multiplayer>: ok|FAIL`)

- **Synchronous:** the explosion checks derive their distances from the `Def` row: half the radius (4 m) costs about 75, just outside (radius + 1 m = 9 m)
  costs 0; the shake at 0 / 0.2 / 0.5 / 0.96 x `shakeRadius` and none at `shakeRadius` + 1 m; behind a wall 0.
- **Switch with the pin out (new, synchronous through the real `SelectItem( How::Holster )`):** with a USP, 2 M61 and dev-grenade-2 carried: force `Armed`
  (`ReadNetExtra`), request the USP -> `TFSWITCH holster-start` with `role=holster_pulledpin`, `m_flNextAttack` = its length, the state `PinReturning`; run the
  frames to the end -> the USP in hand, M61 count 2, dev-grenade-2 still carried, no live `CPlayerGrenade` created. Then select dev-grenade-2 from the USP
  and back (the multi-item case).
- **Death during `holster_pulledpin`:** before the seat -> one live grenade, count - 1; after the seat -> none.
- **Throw (synchronous, `TF_ThrowPlayerGrenade` on a forced pose):** standing, view pitch -31 (launch 41 degrees): the projectile's speed equals the logged cap (+-0.5) and its
  predicted landing (`LandingRange`) is 12 m (+-0.1); with the player's velocity set to a full forward run: 15 m (+-0.1).
- **Stages for live runs:** `throw [pitch]` (unchanged), new **`runthrow [pitch]`** (forces `IN_FORWARD` for 1.5 s, then the throw: the run reaches top speed
  first), new **`armedswitch [code]`** (pull the pin, hold, then request the given weapon: the holster with the pin out in a live run).

### 5.3 Existing tests that must change (approved [human] 2026-12-06)

| Test | Change | Why |
|---|---|---|
| `client/tf_grenade_selftest.cpp:73-74` (`TestGrenadeTable`, M61 radius 590.55 / damage 250) | 314.96 / 150, plus the new fields | item 3 |
| `:93-103` (`TestThrowPhysics`: `MaxThrowSpeed` 616.4, `FlatRange` 984.25 = 25 m, the 25 m sweep, `LaunchVelocity` running / power checks) | rewritten for `LandingSpeedFor` / `ThrowVelocity` (5.1) | item 4: the API and the numbers change |
| `:137-139` (`TestBlastFalloff` 250 / 125 / 15 m) | 150 / 75 / 8 m | item 3 |
| `:145-146` (`TestShakeFalloff` row check "25 m ... past the 15 m blast") | 18 m, 8 m | Q-P6 |
| `:225-226` (`BusyLeft( Armed ) == kArmedBusy`; "only Armed has the pin out", `PinOut( State )`) | `BusyLeft( Armed )` = 0; `PinOut( State, phaseLeft )` incl. `PinReturning` | item 2 (D3, D4) |
| `:267-297` (`TestGrenadeAnimSet`: five labels, `kGrenadeRoleCount == 5`, holster 2.733 s) | six labels, 6, holster 0.8 s, holster_pulledpin 2.733 s | item 1 |
| `:354` (`TestM61Context`: Armed `BusyAnimLeft() >= kArmedBusy`, "a switch would wait") | Armed busy 0: "a switch holsters with holster_pulledpin" | item 2 |
| `:404` (message "the model's holster is 2.733 s") | 0.8 s | item 1 |
| `TestGrenadeModelsComplete` (message "all 5 animations") | 6 | item 1 |
| `server/game.cpp:2067-2125` (`tf_test_grenade`: 7.5 m ~ 125, 16 m = 0, shake 0 / 5 / 12.5 / 24 m of 25 m, none at 26 m) | distances and expectations derived from the `Def` row (5.2) | item 3, Q-P6 |

The rest of the existing grenade checks stay as they are (the P15ac pull-pin / throw / draw / retire / queued-switch-during-throw cases still hold). If the
developer finds another existing assertion that breaks, they stop and ask.

### 5.4 Evidence runs (test build `TF_EXPECT_KIND=test`, worktree dist, `run.bat` 1600x900, no mouse capture, `tf_grenadetest` map)

1. **SP** `+developer 2 +map tf_grenadetest`: `tf_grenade_selftest` 0 failed; `tf_test_grenade 1` PASS. Throws standing at pitches -10..-50 (step 5): first
   impact (`TFGREN bounce n=1 dist=`) never above 12.0 m, about 12 m at -31; `runthrow` at -31 to -35: about 15 m, never above 15.0; crouched: at most 12 m. A
   `weapon_meter` screenshot of one standing and one running landing spot measured from the throw spot. Pin pulled + key 2 (and Q): `holster_pulledpin` plays
   (screenshots: start, pin seated, end), the USP draws, the HUD count is unchanged; key 4 again: `draw`, pin in, the throw works. Switch during `pullpin`: no
   throw, `holster_pulledpin`. The plain `holster` from idle has no pop. Explosion: a target NPC at 4 m loses about 75, at 9 m nothing; an NPC killed by it on
   the stairs lies on the floor (side screenshot, the NPC corpse rule).
2. **MP** listen server `+maxplayers 4` and a second client: `tf_test_grenade 1` and `2` PASS on `multiplayer`; client 2 switches with the pin out: its
   predicted `holster_pulledpin` matches the server's `TFGREN holster role=holster_pulledpin` and `TFSWITCH` lines, no throw, no double draw; client 2's
   `runthrow` lands about 15 m.
3. **Real-build smoke** (`scripts\build-game.bat x64`) SP and MP: `give m-61`, throw, switch with the pin out, explosion; no `Host_Error`; the test commands do
   not exist.

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_weapon_anim.{h,cpp}` | `GrenadeRole::HolsterPulledPin`, its label (D1) |
| `game_shared/weapons/tf_grenade.{h,cpp}` | `Def` fields, `PinReturning`, `PinOut( s, t )`, `BusyLeft`, `Step`, `NetState`, `StateName`, the D7 throw functions; removals (4) |
| `game_shared/weapons/tf_grenade_weapon.{h,cpp}` | `GrenadeHolsterRole`, `OnGrenadeHolsterStart`, `PinSeatTime`, `FallbackPinSeatTime`, `IsPinOut`, `AdvanceTimers` pin-seat log, `Holster` log reason |
| `game_shared/weapon_context.{h,cpp}` | the two virtual hooks; `HolsterLength` / `StartHolster` use `GrenadeHolsterRole()` (D2) |
| `game_shared/weapons/m61.{h,cpp}` | the constants of 4; `FallbackGrenadeAnimLength( HolsterPulledPin )`, `FallbackPinSeatTime`; header comment (6-animation set, 8 m, 150, 12 / 15 m) |
| `game_shared/weapons/tf_dev_grenade.{h,cpp}` (test build) | `FallbackPinSeatTime`, the dev rows' 12 / 15 m |
| `server/tf_player_grenade.cpp` | `TF_ThrowPlayerGrenade` -> `ThrowVelocity` (run speed from `tf_speed`, release height); the spin power; the `throw-aim` log |
| `server/player.cpp` | the drop-refusal reason (`IsPinOut`) |
| `server/game.cpp` | `tf_test_grenade` changes and stages (5.2) |
| `client/tf_grenade_selftest.cpp` | 5.1, 5.3 |
| `TACTICAL_FORCE.md` | "Player grenades (P15ac)": the 6-animation set, the switch with the pin out (P15af), 150 / 8 m / 18 m shake, the 12 / 15 m rule and how it is measured, the logs; the known issue R2 removed (fixed by the model) |

hl repository:

| File | Change |
|---|---|
| `CLAUDE.md` "Grenade animation set" bullet | "these 5 sequences: `idle`, `pullpin`, `throw`, `draw`, `holster`" -> "these **6** sequences: `idle`, `pullpin`, `throw`, `draw`, `holster`, `holster_pulledpin`"; add: "`holster` is the pin-in holster; `holster_pulledpin` plays when the player switches away with the pin pulled (the pin goes back in, the grenade is kept, P15af)". |
| `CLAUDE.md` "New grenade type" bullet | the header list gains `<W>_THROW_RANGE_M`, `<W>_RUN_THROW_RANGE_M` (and `<W>_PIN_SEAT_FRAME`); the `Def` row has the two ranges |
| `.claude/agents/architect.md`, `developer.md`, `product-owner.md` "Project wiring" blocks | the same two bullet changes, word for word identical to `CLAUDE.md` (the three blocks stay identical) |
| `plans/2026-12-07_2026-12-11/architecture.md` | the P15af row (status) |
| `plans/.../p15af-.../{implementation-plan.md, evidence/}` | developer |

No FGD change (no new weapon), no new data file (the M61 ground row stays), no `import-dev-assets.bat` change (re-run it: `call :skin m-61` copies the new
model). The auto-memory note on grenades, if any, is the coordinator's to update.

## 7. Database, API, environment variables

- **Database changes:** none (no database).
- **API changes:** none. Network: no delta change (`PinReturning` = 6 fits the `iuser3` state bits; the time left rides in `fuser2` as today).
- **Environment variables:** none.

## 8. Risks

- **R1 model length vs constant.** The pin-seat moment is a frame number (40) of the human's model; a re-cut model needs `M61_PIN_SEAT_FRAME` changed (the
  test reads the installed model's fps and length and fails loudly when the frame is past the end).
- **R2 the release height.** The cap uses the height above the thrower's own feet; a throw from a ledge onto a lower floor lands further than 12 m (the
  rule is "at most 12 m on the floor you stand on"). A jump throw from higher up still lands at most 12 m on the take-off floor's level.
- **R3 feel.** 12 m is a short throw (about 10.1 m/s at the hand); bounce constants are unchanged and still tuned by eye.

## 9. Done when

- Test and real x64 builds are clean; `tf_grenade_selftest` and every other suite report 0 failed (5.3 applied only after the human's yes).
- `tf_test_grenade` passes in SP and MP; the 5.4 evidence (logs, screenshots incl. the meter and the NPC corpse side shot) is under `evidence/`; the
  real-build smoke runs.
- `TACTICAL_FORCE.md`, `CLAUDE.md` and the three agent wiring blocks updated identically; fork PR merged and tagged; hl PR bumps the gitlink.
- Conventions met: SP/MP parity incl. the multi-item case, test-only code under `TF_DEV_TESTS`, `TF...` logs in both builds, real units from `tf_speed`, named
  animations found by name.
