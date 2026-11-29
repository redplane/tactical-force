# P12g — AWP recoil and accuracy (big kick, stance-based accuracy ranges, settle after a shot): architecture design

- **Task:** P12g (`plans/2026-11-30_2026-12-04/p12g-awp-recoil-accuracy/`). `description.txt` belongs to the
  product-owner and is not edited here.
- **Feature ID:** F12.7 (follow-up to F11.15 / P11o; supersedes P11o's "CS recoil" and the AWP's CS-tier spreads).
- **Depends on:** P11o (AWP; fork PR #23, `tf-base-23`, hl PR #33) and P10a (accuracy model). No behavioural
  dependency on P12a to P12f. **Queue order:** P12e (in development, expected `tf-base-28`) → P12f (designed, expected
  `tf-base-29`) → **P12g, expected `tf-base-30`** (§10).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final
  result"), relayed by the main session. There is no separate approval gate for this design. No questions were asked.
  Every ambiguity is resolved here and listed in §11.
- **Status:** **ready.** The existing-test changes are the ones `description.txt` lists and the human pre-approved
  (§8.1: TestAWP stance values, the "no burst term" check replaced by settle checks, the archetype check). The design
  changes no other existing test.
- **Author:** architect agent, 2026-11-29. No production code written. Sources read in `game/primext` at `tf-base-27`
  (read only): `game_shared/weapons/tf_accuracy.{h,cpp}`, `awp.{h,cpp}`, `tf_scope.h`, `tf_pellets.h`,
  `game_shared/weapon_context.{h,cpp}`, `weapon_layer.h`, `playermove.cpp:2550-2630` (`PM_DropPunchAngle`),
  `seeded_random_generator.{h,cpp}`, `client/weapon_predicting_context.{h,cpp}`, `client_weapon_layer_impl.cpp`,
  `hud_spread_debug.cpp`, `crosshair_math.cpp:136-170`, `r_view.cpp:958`, `tf_accuracy_selftest.cpp`,
  `tf_weapons_selftest.cpp:531-575`, `scope_selftest.cpp`, `server/client.cpp:1735-1775`, `player.cpp:2285-2320,
  3856-3876`, `server_weapon_layer_impl.cpp`, `weapons.cpp:560-680, 1115-1145`, `user_messages.cpp:115`,
  `game_dir/delta.lst:265-288`, and the P10a and P11o designs.

## 1. Goal

Make the AWP punish spamming: every shot kicks the view 8 degrees up (plus up to 1.5 degrees sideways) and returns
smoothly to the pre-shot aim within the 1.45 s bolt, and the spread of a shot depends on the stance and on how far the
rifle has settled since its last shot (worst right after the bolt, best 1 s later), with the client prediction and the
server computing the same spread and the same kick.

## 2. Findings that shape the design

1. **The P10a state already has the clock this task needs.** `tf_accuracy::State::age` is the time since the last
   counted shot. It is networked in `weapon_data_t.fuser4` (delta `22` bits, `x1000`, so 1 ms steps, with the server's
   `+0.0004` rounding bias), it is advanced for **every weapon the player owns**, not only the active one (server
   `CBasePlayer::UpdateWeaponTimers` loops the whole inventory; client `CWeaponPredictingContext::WriteWeaponsState`
   loops every weapon context), and it is capped at `kAgeCap` 10 s. So "time since this AWP's last shot, also while
   holstered" (A10) is `age`, if two things change: the Fixed kind never resets `age` on a shot today, and
   `ResetState` (called on holster, deploy and reload) sets `age = kAgeCap`, which would settle the rifle on a quick
   switch. Both are handled by a new archetype (§4.1).
2. **The view kick is `punchangle`, and it is already predicted.** `pparams->viewangles += pparams->punchangle`
   (`r_view.cpp:958`) is the only view punch; no AWP event adds `ev_punchangle`. The punch is part of the player state:
   the server's `pev->punchangle` goes out in `clientdata_t` (`client.cpp:1809`), and with `cl_lw 1` the client
   prediction reads `to->client.punchangle`, lets the weapon code change it and writes it back
   (`ReadPlayerState`/`WritePlayerState`). Both sides run the weapon code **after** the player move.
3. **The stock punch decay cannot give the requested curve.** `PM_DropPunchAngle` shrinks the punch length by
   `(10 + 0.5 len) x frametime`. From 8 degrees that is zero after 0.67 s (the Colt's 10 degrees: 0.81 s), and it is
   shared by every weapon and by fall and damage punches (out of scope to change). The AWP therefore **sets** the
   punch from a time curve every frame during its kick instead of adding an impulse. Setting (not adding) means a
   prediction re-run, a server correction or a missed frame cannot stack the kick: there is no double kick by
   construction. Because the curve is a function of `age`, the client and the server compute the same value.
4. **The shot's aim includes the punch.** `GetCameraOrientation()` is `v_angle + punchangle` on both sides. The kick
   is written after `FireBullets`, and it is exactly zero before the next shot is possible (§4.2), so the kick never
   moves its own shot or the next one (A9, criterion 8).
5. **The AWP's next shot can come no earlier than `age` 1.449 s.** The AWP is semi-auto: the trigger must be released
   between shots, which sets `m_flLastFireTime = 0` in `ItemPostFrame`, so `GetNextPrimaryAttackDelay` never subtracts
   a "creep" and the next primary attack is exactly 1.45 s after the shot (`CanAttack` accepts below 1 ms). The kick
   ends at 1.40 s, 50 ms earlier, so the follow-up shot always sees zero kick.
6. **`weapon_data_t.fuser2` and `fuser3` are free and networked.** `delta.lst` defines both (`DT_SIGNED | DT_FLOAT`,
   22 bits, `x128`), no weapon fills them, and the prediction reads neither. Values that are whole multiples of 1/128
   are transmitted exactly. `iuser4` is not in `delta.lst` and must not be used. `delta.lst` is not changed.
7. **The sideways part needs a networked value.** The client re-runs commands from the last acknowledged server
   state; once the shot command is acknowledged it is not re-run, so the client must read the shot's sideways amount
   from the server state. The value is drawn from the shot's shared random seed (same on both sides) and quantised to
   1/128 degree, so the predicted and the networked values are bit-identical.
8. **The pick-up path has one hook for both pick-up kinds.** A `weapon_awp` on the floor and a weapon box both reach
   `CBasePlayer::AddPlayerItem` → `CBasePlayerWeapon::AddToPlayer` (`weapons.cpp:658`). Spawn, `give`, the armoury
   (P12e) and respawn create a new entity, whose context constructor sets `age = kAgeCap` (fully settled).
9. **The cl_lw 0 readout needs the age.** `TF_MsgFunc_TFAccuracy` sets `state.age = 0` because the message carries no
   age. That is right after a shot but wrong after a deploy or a reload, which the AWP now must not treat as a shot.
   Carrying the age changes nothing for the other weapons (§4.6).

## 3. Database / API / environment

- **Database changes:** none (no database).
- **API changes:** none (no HTTP API). The only "wire" changes are game networking: two `weapon_data_t` fields and
  one extra field in the `TFAccuracy` user message (§4.5, §4.6).
- **Environment variables:** none. No new cvar: the per-frame kick log reuses the existing dev cvars `tf_spread_log`
  (server) and `tf_spread_debug` (client), as the `TFSPREAD` lines do.

## 4. Module design

### 4.1 Accuracy: a fourth archetype `ProfileKind::Settle` (`game_shared/weapons/tf_accuracy.{h,cpp}`, changed)

The AWP becomes the first and only `Settle` profile. Pistol, Shots and Fixed code paths, and the USP, Colt and M3
profiles, are unchanged (criterion 6).

```cpp
enum class ProfileKind { Pistol, Shots, Fixed, Settle };

// P12g Settle kind: the spread blends from `worst` (settle 0, right after a shot) to the settled tier (Profile::primary /
// ::secondary, settle 1). Settle = clamp(( age - holdTime ) / settleTime, 0, 1). Speed blend: still tier at or below
// stillSpeed, moving tier at or above moveSpeed, linear between (replaces SpeedBlend for this kind only).
struct SettleParams
{
	Tier worstPrimary;		// scoped, settle 0
	Tier worstSecondary;		// unscoped, settle 0
	float holdTime;			// s after a shot during which settle stays 0 (AWP: AWP_CYCLE_TIME 1.45)
	float settleTime;		// s for settle 0 -> 1 (AWP: 1.0)
	float stillSpeed;		// u/s (AWP: 10)
	float moveSpeed;		// u/s (AWP: 150)
};

struct Profile
{
	... existing fields unchanged, csName stays where it is ...
	SettleParams settle;		// P12g: Settle kind only. Last member, so every existing initializer stays valid (zero-filled)
};

constexpr float kAccuracyRefSpread = 0.25f;	// P12g A1: spread of 0 % accuracy (CS scoped AWP moving spread)
constexpr float SpreadForAccuracy( float acc ) { return kAccuracyRefSpread * ( 1.0f - acc ); }	// A1

float AccuracyFromSpread( float spread );	// A1: 1 - spread / 0.25, clamped to [0, 1] (air spreads read 0)
float Settle( const Profile &p, const State &s );	// Settle kind: the formula above; every other kind: 1
float MoveBlend( const Profile &p, float speed2D );	// Settle kind: (speed - stillSpeed) / (moveSpeed - stillSpeed) clamped; else SpeedBlend
void MarkRested( State &s );	// age = kAgeCap: a newly obtained weapon (pick-up). Any kind: the next shot is the rested one
const char *TierNameFor( const Profile &p, const Movement &mv );	// TierName with MoveBlend: "air" | "move" | "walk" | "duck" | "stand"
```

Behaviour of the existing functions for the Settle kind (other kinds unchanged):

| Function | Settle kind |
|---|---|
| `ResetState` | `accuracy = 0`, `shots = 0`, **`age` unchanged** (A10: holster, deploy and reload do not settle the rifle) |
| `NextAccuracy` | 1 (unused, as Fixed) |
| `TierBase( p, m, mv )` | the **settled** tier value with `MoveBlend`: air → `t.air`; else `still + ( t.move - still ) x MoveBlend` |
| `NextSpread( p, m, s, mv )` | `w + ( b - w ) x Settle( p, s )`, where `b` = `TierBase` on the settled tier (`primary`/`secondary` by mode) and `w` = the same blend on `settle.worstPrimary`/`worstSecondary` |
| `ConsumeShot` | returns `NextSpread` (stance and settle at the moment of the shot), then `s.age = 0`; `accuracy` and `shots` stay 0 |
| `AdvanceAge`, `Quantize`, `GetProfile`, `SpeedBlend`, `TierName` | unchanged |

The AWP profile (replaces `kAWP`; comment cites P12g A1 to A6, the human's numbers of 2026-11-29):

| Tier (spread) | air | move (≥ 150 u/s) | duck (≤ 10 u/s) | stand (≤ 10 u/s) |
|---|---|---|---|---|
| `primary` (scoped, settled) | 0.85 | `SpreadForAccuracy( 0.85f )` = 0.0375 | `SpreadForAccuracy( 0.98f )` = 0.0050 | `SpreadForAccuracy( 0.98f )` = 0.0050 |
| `settle.worstPrimary` (scoped, right after a shot) | 0.85 | `SpreadForAccuracy( 0.70f )` = 0.0750 | `SpreadForAccuracy( 0.95f )` = 0.0125 | `SpreadForAccuracy( 0.92f )` = 0.0200 |
| `secondary` (unscoped, settled) | primary + `AWP_UNSCOPED_ADD` | | | |
| `settle.worstSecondary` | worstPrimary + `AWP_UNSCOPED_ADD` | | | |

`AWP_UNSCOPED_ADD` is 0.08 ([RGD] `wpn_awp.cpp:133-137`, kept from P11o), so the unscoped air values are 0.93. A
`constexpr Tier AddTier( const Tier &t, float d )` helper in `tf_accuracy.cpp` builds the two unscoped tiers. Because
the blend is linear in both settle and speed, unscoped = scoped + 0.08 holds at every stance, speed and settle (A5).
`settle = { worstPrimary, worstSecondary, AWP_SETTLE_HOLD, AWP_SETTLE_TIME, AWP_STILL_SPEED, AWP_MOVE_SPEED }`.

Resulting values (all within 1e-4 of the criteria; the self-test checks each, §8.2):

| Case (scoped) | settle 0 (age ≤ 1.45) | settle 0.5 (age 1.95) | settle 1 (age ≥ 2.45) |
|---|---|---|---|
| crouched still | 0.0125 | 0.00875 | 0.0050 |
| standing still | 0.0200 | 0.0125 | 0.0050 |
| moving ≥ 150 u/s | 0.0750 | 0.05625 | 0.0375 |
| standing 80 u/s (MoveBlend 0.5) | 0.0475 | 0.034375 | 0.02125 |
| crouch-walk 50 u/s (MoveBlend 0.2857) | 0.030357 | 0.022321 | 0.014286 |
| air | 0.85 | 0.85 | 0.85 |

The settle is linear, as A3 states. A shot 1 ms after the bolt end differs from the worst value by at most
0.0375 x 0.001 = 3.75e-5 (inside 1e-4); see R4 for a 30 fps frame.

### 4.2 Kick curve: `game_shared/weapons/tf_recoil.{h,cpp}` (new, pure, both DLLs)

The CMake globs `game_shared/weapons/*.cpp` in both `client/CMakeLists.txt:98` and `server/CMakeLists.txt:99`, so no
CMake edit is needed.

```cpp
namespace tf_recoil
{
struct KickDef { float pitch; float yawMax; float riseTime; float totalTime; };	// degrees, degrees, s, s
struct Kick { float pitch; float yaw; };	// amplitudes of the running kick; { 0, 0 } = none. Networked (§4.5)

constexpr float kAngleStep = 1.0f / 128.0f;	// weapon_data_t fuser2/fuser3 resolution (delta.lst x128)

float Shape( const KickDef &d, float t );	// 0..1; t < 0 or t >= totalTime -> 0
float QuantizeAngle( float deg );		// nearest multiple of kAngleStep (exact float)
Kick Start( const KickDef &d, float unitRandom );	// pitch = QuantizeAngle( d.pitch ), yaw = QuantizeAngle( clamp( unitRandom, -1, 1 ) x d.yawMax )
bool Active( const Kick &k );			// pitch != 0 || yaw != 0
void Offset( const KickDef &d, const Kick &k, float t, float &pitch, float &yaw );	// k x Shape( d, t )
inline uint32_t KickSeed( uint32_t seed ) { return seed + 5u; }	// after tf_pellets::Seed( seed, 1, 1..4 ) = seed + 1..4
}
```

**Shape** (rise time `r` = 0.03 s, end `T` = 1.40 s):

- `0 <= t < r`: `1 - ( 1 - t / r )^2` (ease-out rise, 0 → 1, slope 0 at the peak);
- `r <= t < T`: `( 1 - u )^2` with `u = ( t - r ) / ( T - r )` (falls fast first, then eases; slope 0 at `T`, so there
  is no snap at the end);
- otherwise 0.

Values for the 8-degree pitch: 0 at the shot, 6.4 degrees at 1/60 s, **8.0 at 0.03 s (the peak, inside 0.05 s)**,
7.77 at 0.05 s, 2.0 at 0.715 s, 0.68 at 1.0 s, 0.04 at 1.30 s, **exactly 0 from 1.40 s**. The sideways part has the
same shape. The curve depends only on time, so it is the same at 30 and at 300 fps (criterion 7, the frame-rate edge
case). The pitch changes by at most 0.53 degrees per millisecond during the 0.03 s rise (the intended jolt) and by at
most 0.012 degrees per millisecond on the way down, which is below 0.04 degrees per frame at 300 fps.

### 4.3 AWP weapon context (`game_shared/weapons/awp.{h,cpp}`, changed)

Constants in `awp.h`. `AWP_PUNCH_X` is **removed**: only `awp.cpp` uses it, and no test pins it.

```cpp
#define AWP_KICK_PITCH		-8.0f	// P12g A7: degrees, negative = up (HL punchangle convention; CS AWP was -2)
#define AWP_KICK_YAW_MAX	1.5f	// P12g A7: sideways part, |yaw| <= 1.5 degrees, from the shot's seed
#define AWP_KICK_RISE		0.03f	// s to the peak (criterion 7: within 0.05 s)
#define AWP_KICK_TIME		1.40f	// s until the kick is exactly 0 (before the 1.45 s bolt end: the next shot is never offset, A9)
#define AWP_SETTLE_HOLD		AWP_CYCLE_TIME	// P12g A3: settle stays 0 for the bolt cycle
#define AWP_SETTLE_TIME		1.0f	// P12g A3: then 0 -> 1 over 1.0 s (fully settled 2.45 s after the shot)
#define AWP_STILL_SPEED		10.0f	// P12g A4: "still" up to 10 u/s (P11o scope blur and CS AWP threshold)
#define AWP_MOVE_SPEED		150.0f	// P12g A2/A4: moving value at the zoomed top speed (P11p)
#define AWP_UNSCOPED_ADD	0.08f	// [RGD] wpn_awp.cpp:133-137, P12g A5

namespace awp
{
constexpr tf_recoil::KickDef kKick = { AWP_KICK_PITCH, AWP_KICK_YAW_MAX, AWP_KICK_RISE, AWP_KICK_TIME };
}

class CAWPWeaponContext : public CBaseWeaponContext
{
	...
	tf_recoil::Kick m_kick;		// P12g: the running kick (networked: fuser3 = pitch, fuser2 = yaw); { 0, 0 } in the constructor
private:
	void UpdateKick();		// P12g: writes the view punch from the curve while a kick runs (both sides)
};
```

`awp.h` includes `weapons/tf_recoil.h`; `tf_accuracy.cpp` already includes `awp.h` for the new constants.

Behaviour:

| Where | Change |
|---|---|
| `UpdateKick()` | If `!Active( m_kick )`: return. `t = m_accuracy.age`. `punch = m_pLayer->GetPlayerPunchangle()`. If `t >= AWP_KICK_TIME`: `punch.x = punch.y = 0`, `m_kick = {}` and log `TFKICK end`. Else `Offset( kKick, m_kick, t, punch.x, punch.y )`. `punch.z` (roll, for example a landing punch) is left alone. Then `SetPlayerPunchangle( punch )` |
| `ItemPostFrameBegin()` | calls `UpdateKick()` first, then the existing resume-zoom block (unchanged) |
| `PrimaryAttack()` | the dry-fire branch is unchanged: no kick (A8). On a real shot: `ConsumeShotSpread` (now also sets `age = 0`), `FireBullets` as today, then, **in place of** `AddPlayerPunchangle( AWP_PUNCH_X, 0, 0 )`: `m_kick = tf_recoil::Start( awp::kKick, m_pLayer->GetRandomFloat( tf_recoil::KickSeed( seed ), -1.0f, 1.0f ))`, then `UpdateKick()` (writes the `t = 0` value, 0 degrees; the peak follows 0.03 s later), and log `TFKICK start`. The unzoom at the shot and `m_fResumeZoom` are unchanged (A8, criterion 9) |
| `Holster()` | `m_kick = {}` before the existing code. The punch is not touched: what is left of it (8 degrees at most) decays by `PM_DropPunchAngle` in 0.67 s or less, smoothly. So nothing snaps and nothing lingers on the next weapon longer than the normal recovery (edge cases: switch, drop, death) |
| `Deploy()` | `m_kick = {}` (a redeployed AWP never resumes an old kick) |
| `Reload()` | `m_kick = {}` when a reload starts (after the `CanReload` check). The reload sets the player's next-attack time, so `ItemPostFrame` stops for 2.9 s on both sides and `PM_DropPunchAngle` takes the rest of the kick down smoothly: no stuck offset |
| `GetItemInfo`, `SecondaryAttack`, `WeaponIdle`, speed, scope | unchanged |

Why this is correct in every mode:

- **cl_lw 1.** The client's `ItemPostFrame` runs in each predicted command after the move, as on the server. Every
  re-run starts from the acknowledged server state (`age`, `m_kick` and `punchangle`) and **sets** the punch to
  `curve( age )`, so the view follows one curve. The server answer carries the same `age` (to 1 ms) and the same
  `m_kick` (exact), so nothing is repeated and nothing snaps (criterion 10, the lag edge case). The kick appears at
  once, because the shot command is predicted.
- **cl_lw 0.** Only the server runs the weapon code. It sets `pev->punchangle` each server frame and the client view
  draws it from `clientdata`. The client's own move prediction may apply `PM_DropPunchAngle` to commands the server
  has not acknowledged yet, which shows the curve slightly lower over the latency, but it is still one smooth curve
  (R5). The spread is the server's.
- **Other players.** The view kick is the shooter's `punchangle`, which only the shooter's `clientdata` carries
  (A11). See R7 for the third-person model pitch.

### 4.4 Weapon layer: read and set the punch (`game_shared/weapon_layer.h`, both impls, changed)

```cpp
virtual Vector GetPlayerPunchangle() = 0;		// P12g
virtual void SetPlayerPunchangle( Vector value ) = 0;	// P12g: replaces the punch (AddPlayerPunchangle adds)
```

- `client/client_weapon_layer_impl.{h,cpp}`: `m_playerState.punchAngle` (written back by `WritePlayerState`).
- `server/server_weapon_layer_impl.{h,cpp}`: `m_pWeapon->m_pPlayer->pev->punchangle`.
- `AddPlayerPunchangle` stays as it is (the USP and the Colt use it). No other `IWeaponLayer` implementation exists.

### 4.5 Networking (`server/client.cpp`, `client/weapon_predicting_context.cpp`, changed)

Per weapon `weapon_data_t`, AWP (id 18) only. The **AWP branch** is the existing `tf_scope::GetScope( id )` branch that
already carries `iuser3 = m_fResumeZoom`.

| Field | Meaning | Server `GetWeaponData` | Client `Read`/`WriteWeaponSpecificData` |
|---|---|---|---|
| `fuser4` | `m_accuracy.age`: time since this AWP's last shot (now kept through holster, deploy and reload) | unchanged (`+ 0.0004` bias) | unchanged |
| `fuser1`, `iuser1` | accuracy, shots (always 0 for the Settle kind) | unchanged | unchanged |
| `fuser2` | **new:** `m_kick.yaw` in degrees, a multiple of 1/128 | `data->fuser2 = awp->m_kick.yaw;` (no bias: exact) | read `m_kick.yaw = data.fuser2`, write it back |
| `fuser3` | **new:** `m_kick.pitch` in degrees (−8 or 0) | `data->fuser3 = awp->m_kick.pitch;` | read and write `m_kick.pitch` |

`delta.lst` is unchanged: `fuser2` and `fuser3` are already `DT_SIGNED | DT_FLOAT, 22, 128.0`, a range of ±16384
degrees in 1/128 steps, so −8 and every quantised yaw arrive bit-exact.

**Pick-up (A10):** in `CBasePlayerWeapon::AddToPlayer` (`server/weapons.cpp:658`) call
`tf_accuracy::MarkRested( m_pWeaponContext->m_accuracy )`. This covers a floor weapon and a weapon box. For the other
weapons it changes nothing, because their `Deploy` runs `ResetState`, which already sets `age = kAgeCap`. A dropped AWP
is picked up settled, and its old `m_kick` (cleared by `Holster` when it was dropped while held) is cleared again by the
first `UpdateKick()`, because `age` 10 is past `AWP_KICK_TIME`. A new entity (spawn, `give`, armoury, respawn) is
settled by the context constructor (`age = kAgeCap`, `m_kick = {}`).

### 4.6 `TFAccuracy` message and logs (`game_shared/weapon_context.{h,cpp}`, `server/user_messages.cpp`)

- **`TFAccuracy`** (server → client, cl_lw 0 fallback): append `WRITE_SHORT( age x 1000 + 0.5 )` (0 to 10000) after
  the last-spread short. `REG_USER_MSG( "TFAccuracy", 6 )` becomes **8**. `TF_MsgFunc_TFAccuracy` reads it into
  `g_msgSample.state.age` instead of setting 0. For the other weapons the message is unchanged in effect: at a shot
  the age is 0 as before; after a deploy or reload `ResetState` gives `kAgeCap`, and both 0 and `kAgeCap` give the
  rested Pistol value (clamped at `accMax`) and the same Shots and Fixed values. The P10b `DetectShot` does not use
  the age.
- **`TFSPREAD` line** (`NoteShotResult`), **Settle kind only**: `tier=` comes from `TierNameFor` (the AWP's 10 / 150
  u/s thresholds), `acc=` prints `AccuracyFromSpread( spread )` (A1; today it prints the unused state accuracy
  0.000), and ` settle=%.3f` (the settle before the shot, from `m_shotLog.before`) is appended before the newline. The
  other weapons' lines are byte-for-byte unchanged. Example:
  `TFSPREAD client p=0 w=AWP mode=pri tier=stand acc=0.920 shots=0 age=1.452 spread=0.0200 dx=… dy=… speed=0.0 settle=0.002`.
- **Log helpers:** make the file-static `SpreadLogEnabled()` and `SpreadLogPrint()` callable by weapons as
  `protected: static bool SpreadLogOn(); static void SpreadLogLine( const char *line );` on `CBaseWeaponContext`
  (same bodies, same cvars).
- **`TFKICK` lines** (AWP, written by `UpdateKick`/`PrimaryAttack` when `ShouldRunFuncs()` and `SpreadLogOn()`):
  `TFKICK <side> start pitch=-8.000 yaw=<y> seed=<s>`, one `TFKICK <side> t=<age %.3f> pitch=<%.3f> yaw=<%.3f>` per
  frame while the kick runs, and `TFKICK <side> end t=<age>`. They are evidence only (criterion 7 and 10 runs).
- **Readout** (`client/hud_spread_debug.cpp`), Settle kind: line 1 uses `TierNameFor`, line 2 shows
  `settle: %.2f   accuracy: %.1f %%   age: %.2f s` (settle from the aged sample, accuracy =
  `AccuracyFromSpread( next shot spread )` x 100). Other weapons: unchanged.

## 5. Contract summary

| Unit | Contract |
|---|---|
| `tf_accuracy` | `ProfileKind::Settle`; `SettleParams`; `Profile::settle` (last member); `kAccuracyRefSpread`, `SpreadForAccuracy`, `AccuracyFromSpread`, `Settle`, `MoveBlend`, `MarkRested`, `TierNameFor`; Settle behaviour of `ResetState`/`TierBase`/`NextSpread`/`ConsumeShot` (§4.1); `kAWP` per the §4.1 table |
| `tf_recoil` | `KickDef`, `Kick`, `kAngleStep`, `Shape`, `QuantizeAngle`, `Start`, `Active`, `Offset`, `KickSeed` (§4.2) |
| `CAWPWeaponContext` | `m_kick`, `UpdateKick()`, changed `ItemPostFrameBegin`/`PrimaryAttack`/`Holster`/`Deploy`/`Reload`; `awp::kKick`; `AWP_KICK_*`, `AWP_SETTLE_*`, `AWP_STILL_SPEED`, `AWP_MOVE_SPEED`, `AWP_UNSCOPED_ADD`; `AWP_PUNCH_X` removed |
| `IWeaponLayer` | `GetPlayerPunchangle()`, `SetPlayerPunchangle( Vector )` |
| `CBaseWeaponContext` | `SpreadLogOn()`, `SpreadLogLine()` (protected static); Settle-kind `TFSPREAD` format |
| Network | `weapon_data_t` AWP: `fuser2` = kick yaw, `fuser3` = kick pitch; `TFAccuracy` + age short (size 8) |
| Server | `CBasePlayerWeapon::AddToPlayer` → `MarkRested` |

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p12g-awp-recoil-accuracy` from the latest tag (expected `tf-base-30`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_recoil.h`, `tf_recoil.cpp` | **new** (§4.2) |
| `game_shared/weapons/tf_accuracy.h`, `tf_accuracy.cpp` | Settle kind, new functions, `kAWP` (§4.1); header doc block: add the Settle archetype to "Archetypes" |
| `game_shared/weapons/awp.h`, `awp.cpp` | constants, `m_kick`, `UpdateKick`, hooks (§4.3) |
| `game_shared/weapon_layer.h` | two pure virtuals (§4.4) |
| `client/client_weapon_layer_impl.h`, `.cpp`; `server/server_weapon_layer_impl.h`, `.cpp` | implement them |
| `game_shared/weapon_context.h`, `.cpp` | log helpers, Settle `TFSPREAD` line, `TFAccuracy` age (§4.6) |
| `server/user_messages.cpp` | `TFAccuracy` size 6 → 8 |
| `server/client.cpp` | `GetWeaponData` AWP branch: `fuser2`, `fuser3` |
| `server/weapons.cpp` | `CBasePlayerWeapon::AddToPlayer`: `MarkRested` |
| `client/weapon_predicting_context.cpp` | AWP branch of `Read`/`WriteWeaponSpecificData` (`fuser2`, `fuser3`); `TF_MsgFunc_TFAccuracy` reads the age |
| `client/hud_spread_debug.cpp` | Settle readout lines (§4.6) |
| `client/tf_accuracy_selftest.cpp` | rewritten `TestAWP`; new `TestAWPSettle`, `TestAWPSpeedBlend`, `TestAWPHolster`, `TestAWPKick` (§8) |
| `TACTICAL_FORCE.md` | AWP section: replace "a -2 degree view punch" and the P11o spread bullet with the P12g kick and settle rules and the A2 table |

`hl`, branch `features/p12g-awp-recoil-accuracy`: the `game/primext` gitlink bump, `README.md` if it states the AWP
recoil or spread (check; none found at `main` 2b892d2), `implementation-plan.md` and `evidence/` in this folder. No
content and no `delta.lst` change.

## 7. Rejected alternatives

- **Bigger impulse plus the stock decay** (`AddPlayerPunchangle( -8 )`): it fades in 0.67 s with a sharp end, and the
  decay cannot be changed for the AWP alone. Rejected (A7 needs 1.45 s and a smooth return).
- **Client-only view offset in `V_CalcRefdef`:** the server's aim would differ from the view under cl_lw 0, the kick
  would be invisible with cl_lw 0 without a new message, and the aim vector would not include it. Rejected.
- **Additive per-frame deltas on the punch:** `PM_DropPunchAngle` would also shrink the AWP's own kick, and a
  re-predicted frame would add the delta twice. Rejected in favour of setting the curve value.
- **A separate "last shot time" in absolute seconds:** the client weapon time base is relative (timers are counted
  down), so it would need a new field and a conversion. The existing networked `age` is the same clock. Rejected.
- **Keeping the Fixed kind plus an AWP-only hack in `ConsumeShotSpread`:** it would scatter AWP rules outside the
  profile table. The P10a design adds behaviour through profile archetypes. Rejected.

## 8. Tests to define

### 8.1 Existing tests that must change (pre-approved by the human through the standing instruction; listed in the description)

| Test | File | Change |
|---|---|---|
| `TestAWP`: "GetProfile 18 -> the AWP, Fixed archetype" | `client/tf_accuracy_selftest.cpp` | kind `ProfileKind::Settle` ("…, Settle archetype"). Listed in the description as "may change" |
| `TestAWP`: "AWP scoped: stand 0.001, duck 0.0, run 0.25, air 0.85" | same | settled: stand 0.0050, duck 0.0050, run (300 u/s) 0.0375, air 0.85 |
| `TestAWP`: "walking 125 u/s 0.1250, scoped top speed 150 u/s 0.1500" | same | settled: 125 u/s 0.031696 (MoveBlend 115/140), 150 u/s 0.0375 |
| `TestAWP`: "AWP unscoped: stand 0.081, duck 0.08, run 0.33, air 0.93" | same | settled: 0.0850, 0.0850, 0.1175, 0.93 |
| `TestAWP`: "walking 125 u/s 0.2050, unscoped top speed 210 u/s 0.2900" | same | 125 u/s 0.111696, 210 u/s 0.1175 |
| `TestAWP`: "AWP spread is unchanged after 5 consumed shots (no burst term)" | same | **replaced** by the settle checks in `TestAWPSettle` (criterion 2) |

Kept with their meaning: "unscoped = scoped + 0.08 for stand, duck and air" (now also checked at every settle in
`TestAWPSettle`), and the air values 0.85 and 0.93. No check pins the 2-degree kick (`AWP_PUNCH_X` is not used by any
test). **No other existing check changes.** Every other test in `tf_accuracy_selftest` (`TestGetProfile`,
`TestTierBase` and the rest use fixtures or the USP, Colt and M3), `tf_weapons_selftest` (its `TestAWP` checks
constants that stay: clip, chamber, shells, ids, speed penalties), `tf_scope_selftest`, `tf_crosshair_selftest`, the HUD
suite (P12a/P12f), the minimap suite and any P12e suite must pass **untouched**. If one fails or needs editing, the work
stops and goes back to the human through the product-owner.

### 8.2 New checks in `tf_accuracy_selftest` (same `Check`/PASS/FAIL/summary pattern; `Near` tolerance 1e-4 unless noted)

Helpers in the test file: `State At( float age )` returns `{ 0, 0, age }`; movements `STAND0 {on, no duck, 0}`,
`DUCK0`, `S10 {10 u/s}`, `S5`, `S80`, `CW50 {on, duck, 50}`, `M150`, `M200`, `M250`, `M300`, `AIR`.

| Function | Cases (criterion) |
|---|---|
| `TestAWP` (rewritten, §8.1) | profile kind Settle and name "AWP"; settled values as in §8.1; `TierBase( awp, Primary, STILL ) == 0.005`; unscoped = scoped + 0.08 for stand, duck and air |
| `TestAWPSettle` | **(1, 2)** `Settle` at age 0, 1.0, 1.45 → 0; 1.95 → 0.5; 2.45, 5, 10 → 1; 1.451 → 0.001 (±1e-5). Scoped stand: age 1.45 → 0.0200, 1.95 → 0.0125, 2.45 → 0.0050, 10 → 0.0050; ages 0 to 10 in 0.01 s steps all in [0.0050, 0.0200]. Duck: 0.0125 / 0.0088 (±1e-4 of 0.00875) / 0.0050. M150: 0.0750 / 0.0563 / 0.0375. **Edge:** at 1.45 and 1.451 both within 1e-4 of the worst for stand, duck and M150. **(4)** for each of {STAND0, DUCK0, S80, CW50, M150, M250} × ages {1.45, 1.95, 2.45}: Secondary − Primary = 0.08; AIR at ages 0, 1.95, 10: 0.85 scoped and 0.93 unscoped. **(5)** `AccuracyFromSpread` of the six A2 values → 0.98 / 0.95 / 0.98 / 0.92 / 0.85 / 0.70 (±1e-4); `AccuracyFromSpread( 0 ) == 1`; `( 0.85 ) == 0` (clamp); `( 0.25 ) == 0`. **ConsumeShot:** from `At( 10 )` with STAND0 it returns 0.0050, then `s.age == 0`, `s.accuracy == 0`, `s.shots == 0`, and `NextSpread` is 0.0200; `AdvanceAge( 1.45 )` → 0.0200; `AdvanceAge( 0.5 )` → 0.0125; `AdvanceAge( 0.5 )` → 0.0050 |
| `TestAWPSpeedBlend` | **(3)** `MoveBlend` 0, 5, 10 → 0; 80 → 0.5; 150, 200, 250 → 1; S80 settled 0.02125 (criterion's 0.0213) and at age 1.45 0.0475; S5 and S10 equal STAND0 at ages 1.45 and 10; M150, M200, M250 equal each other (moving value) at ages 1.45 and 10; CW50 settled 0.014286, worst 0.030357 (±1e-5). `TierNameFor`: S5 "stand", DUCK0 "duck", S10 "stand", S80 "walk", M150 "move", AIR "air". `TierNameFor` of the USP equals `TierName` for the same movements (unchanged readout for other weapons) |
| `TestAWPHolster` | **(A10, 11)** `ResetState( awp, s )` keeps `age` (0.5 stays 0.5) and zeroes accuracy and shots. Sequence: from `At( 10 )` `ConsumeShot` STAND0; `AdvanceAge( 0.5 )`; `ResetState` (holster); `AdvanceAge( 0.3 )`; `ResetState` (deploy); `AdvanceAge( 0.7 )` → age 1.5, settle 0.05, spread > 0.0050 + 1e-4; `AdvanceAge( 0.94 )` → age 2.44, spread > 0.0050 + 1e-4; `AdvanceAge( 0.01 )` → 0.0050. The same sequence with a `ResetState` for a reload at 0.2 s gives the same values. `MarkRested` on `At( 0 )` → age `kAgeCap`, spread 0.0050 (newly obtained AWP). A state built like the context constructor, `{ 0.9f, 0, kAgeCap }`, gives settle 1. The Pistol fixture `ResetState` still sets `age = kAgeCap` (no change to other kinds) |
| `TestAWPKick` | **(7, 8)** with `awp::kKick`: `Shape` at t < 0 → 0, t = 0 → 0, 0.03 → 1, 0.05 > 0.95, 1.40 → 0, 1.45 → 0, 5 → 0; the peak of a 1 ms sweep over [0, 1.45] is at t ≤ 0.05 and equals 1 (±1e-3); sweeping from 0.03 to 1.45 in 1 ms steps the values never increase and no step exceeds 0.002 (shape units, = 0.016 degrees); at 1.35 the pitch is within 0.1 degree of 0 (`|8 x Shape| < 0.1`). `Start( kKick, r )` for r = −1, −0.3, 0, 0.42, 1, 2: pitch −8, `|yaw| <= 1.5`, `yaw x 128` is a whole number, r = 2 is clamped to 1.5; `Start` twice with the same r gives the same kick. With `CSeededRandomGenerator`: `GetFloat( KickSeed( seed ), −1, 1 )` called twice for the same seed gives the same yaw; seeds 0 to 255 all give `|yaw| <= 1.5`, and at least 8 distinct yaws among seeds 0 to 31 (differs between shots). `Active( {0, 0} )` false, `Active( Start( … ))` true. **Frame rate:** advancing a time by 1/30 s and by 1/300 s steps, `Offset` at the step nearest 0.5 s and 1.0 s matches the direct value at that time within 1e-4 degrees, and both are exactly 0 at every step with t ≥ 1.40. **No offset on the follow-up (criterion 8):** `Offset` at t = 1.449 and 1.45 is exactly 0 for pitch and yaw, and `AWP_KICK_TIME < AWP_CYCLE_TIME` (static_assert and a check) |

Register them in `AccuracySelfTest_f` after `TestAWP` (before `TestM3Profile`).

### 8.3 Smoke runs and evidence (logs in `evidence/`, full screenshots in the git-ignored `.tools/p12g/`, committed PNGs are crops under 150 KB)

Set-up: dev build (`-DTF_DEV_TESTS`), `scripts\run.bat x64 +map fy_dust_c11`, `developer 2`, `sv_cheats 1`,
`give awp`, `give ammo_338mag` ×3, `tf_spread_log 1` (server lines) and `tf_spread_debug 1` (client lines and the
readout). For timed screenshots, `fps_max 100` and these aliases (one `wait` = one frame = 10 ms):

```
alias w10 "wait;wait;wait;wait;wait;wait;wait;wait;wait;wait"
alias w50 "w10;w10;w10;w10;w10"
alias tfkickshots "screenshot; +attack; wait; -attack; wait; wait; wait; wait; screenshot; w50; w50; w50; screenshot"
```

`tfkickshots` takes the "just before", "about 0.05 s after" and "about 1.5 s after" screenshots of one shot. Aim at a
sharp, fixed mark (a crate corner) so the raise and the return can be measured in pixels.

| ID | Run | Pass condition |
|---|---|---|
| E1 | `scripts\build-game.bat` (release) and the dev build; `tf_accuracy_selftest`, then `tf_weapons_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest` and any P12e suite | clean x64 builds; every suite 0 failed; summary lines in `E1-selftests.txt` (criteria 6, 11) |
| E2 | SP spread per stance, **scoped**: for crouched still, standing still, moving at full zoomed speed (hold W, 150 u/s) and in the air (jump): one shot after waiting ≥ 3 s (settled), and one shot fired as soon as the zoom returns (the bolt end; press repeatedly) | server and client `TFSPREAD` lines: `settle=1.000` and spread = best (0.0050 / 0.0050 / 0.0375 / 0.85); right after the bolt `age` ≤ 1.50, and the spread equals §4.1's formula for the logged age, tier and speed (±1e-4), which is within the settle of 0 to 0.05; `acc=` = A1 of the spread; `tier=` duck / stand / move / air (criteria 1, 2, 5) |
| E3 | E2 **unscoped** (same four stances; moving at 210 u/s) | every spread = the scoped formula + 0.08 for the logged age and speed; air 0.93 (criterion 4) |
| E4 | kick, SP, crouched, **scoped** then **unscoped**: `tfkickshots` once each | three screenshots per shot (`E4-scoped-{before,005,150}.png`, `E4-unscoped-…`): at 0.05 s the mark is clearly lower on screen (the view raised by about 135 px at 1080p unzoomed; the scoped shot is already unzoomed); at 1.5 s the mark is back where it was (within a few px); for the scoped shot the zoom is back at 1.5 s. `TFKICK` lines: `start pitch=-8.000`, the largest pitch at t ≤ 0.05, the values never move back up, the last running line before t = 1.40 is under 0.1 degree, `end` at t ≥ 1.40 and nothing after it (criteria 7, 9). Crop pairs in `E4-*.png` |
| E5 | aim check (criterion 8): crouched, scoped, settled, fire at the mark; wait for the resume; fire again as soon as the zoom returns | both bullet decals within the settled cone of the mark (no offset from a remaining kick); the second shot's `TFKICK` shows the previous kick ended before it (`end t=1.40…` before the next `start`) |
| E6 | dry fire: empty the clip with no reserve and press attack | `dryfire_awp.wav`, no `TFKICK` line, no view movement, the zoom stays (A8) |
| E7 | A10: fire, switch to the USP at about 0.5 s (key 2), back to the AWP (key 1), fire as soon as allowed (about 1.5 s after the shot); then wait 2.5 s and fire. Then `drop` the AWP and pick it up within 1 s of a shot, and fire at once; `give awp` on a player without one and fire at once | the redeployed shot logs the real `age` (not 10) and a settle below 1; the 2.5 s shot is settled; `reset=holster`/`reset=deploy` lines do not reset the age; the picked-up and the newly given AWP fire settled (`settle=1.000`); the switch leaves no view offset on the USP after 0.7 s (screenshot) |
| E8 | reload during the kick: fire with ≥ 1 round left, press R at once | `TFKICK` running lines stop and the punch decays to 0 (screenshot at about 1 s: back on the mark); no `TFKICK` line after the reload; no stuck offset |
| E9 | frame rates: E4 (scoped) with `fps_max 30` and `fps_max 300` | `TFKICK` lines in both runs: the same peak (−8.000) at t ≤ 0.05, the same values at matching times (±0.05 degrees), and `end` at t ≥ 1.40 |
| E10 | listen server `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`; second client B (`cl_lw 1`), B gets the AWP and repeats E2 (all four stances, settled and right after the bolt) and E4 | for each of B's shots, B's client `TFSPREAD` line and the host's server line have the same `tier`, `settle` (±0.002), `spread` (±1e-4), `acc`, and `dx`/`dy` (±1e-4: predicted and server impact match); B's client and the server `TFKICK start` show the same `yaw`; B's screenshots show one kick per shot (no second jump, no snap back) (criterion 10) |
| E11 | B with `cl_lw 0`: E4 scoped and two E2 shots | the kick is visible (screenshots) and has one peak; the readout shows `[server]` with the same settle as the server line; no snap |
| E12 | lag: on B use the engine's fake-lag cvar if there is one (`cvarlist lag`; FWGS offers `fakelag`; record which), 100 ms, `cl_lw 1`, E4 scoped | the kick starts at once on B (predicted) and is not repeated when the server answer arrives (screenshots or a short capture); `cl_showerror 1` shows no prediction error on the shot. If no fake-lag cvar exists, record that and rely on E10 |
| E13 | death during the kick (MP): B fires and is killed (`kill`) within 0.3 s; respawn and `give awp` | no stuck view offset while dead or after respawn; the new AWP's first shot is settled |
| E14 | release build SP run (no `TF_DEV_TESTS`) and `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights` | no `Host_Error`/`Sys_Error` in either log (criterion 12); the self-test commands do not exist |

Evidence README in `evidence/` lists each run, the commands, the log excerpts (B's client lines next to the host's
server lines for E10) and the screenshot crops.

## 9. Done when

- The fork PR merges and is tagged (§10), and the `hl` PR bumps the gitlink.
- The x64 release and dev builds are clean.
- `tf_accuracy_selftest` (with §8.2) and every other self-test pass, with only the §8.1 test changes.
- E2 to E14 are recorded in `evidence/` with the E4 screenshot sequences (scoped and unscoped, SP and B in MP) and the
  client/server `TFSPREAD` pairs for every stance, settled and right after the bolt; no `Host_Error`.
- `TACTICAL_FORCE.md` (fork) describes the P12g kick and settle rules; nothing third-party is committed.

## 10. Fork tag order

- Branch `tf/p12g-awp-recoil-accuracy` from the **latest `tf-base-N` when work starts**. P12e is expected to be
  `tf-base-28` and P12f `tf-base-29`, so P12g is expected to be **`tf-base-30`**. Do not branch from `tf-base-27` or
  earlier. Wait for P12f to merge: both touch `TACTICAL_FORCE.md`, and P12f's HUD suite must pass in E1.
- Files shared with the queued tasks: `server/weapons.cpp` (P12e's armoury may touch the pick-up code; rebase onto it,
  the `AddToPlayer` hook is one line) and `client/hud_spread_debug.cpp` (not touched by P12f per its design).
- `hl`: branch `features/p12g-awp-recoil-accuracy` from `main` after P12f's `hl` PR merges; bump the gitlink to the
  new tag.

## 11. Risks and resolved ambiguities

- **R1: existing tests change (pre-approved).** `TestAWP`'s stance values, the "no burst term" check (replaced by the
  settle checks) and the archetype check (Fixed → Settle) change, as `description.txt` lists. Nothing else.
- **R2: the kick ends at 1.40 s, not 1.45 s.** Criterion 7 asks for "within 0.1 degree of zero by 1.45 s, exactly zero
  after". Ending at 1.40 s meets that with a 50 ms margin and guarantees zero kick at the earliest next shot
  (`age` ≥ 1.449 s, finding 5) and when the zoom returns. The peak is at 0.03 s (criterion: within 0.05 s). The rise
  is an ease-out, not an instant jump, so the frame of the shot itself shows no kick yet; at 60 fps the next frame
  shows 6.4 degrees.
- **R3: the shape between peak and end is a choice.** A7 fixes the peak, the end and "smooth". `(1 − u)^2` falls fast
  first (2 degrees left at 0.72 s, 0.68 at 1.0 s) and eases into zero with no snap. If the human wants the view held
  high for longer, change `Shape` to a cosine ease (one function; the self-test bounds stay valid).
- **R4: "a frame later" in the edge case.** With the linear settle of A3, a shot one 30 fps frame (33 ms) after the
  bolt end is up to 0.0012 (moving) or 0.0005 (standing) wider than the worst value, more than the 1e-4 tolerance.
  The design keeps A3's linear rule (criterion 2's 1.95 s values depend on it) and checks the edge case for a 1 ms
  step (3.75e-5). Across a 33 ms frame the spread only gets better, so the anti-spam rule holds. Changing this needs
  a non-linear settle, which would change A3: back to the human if wanted.
- **R5: cl_lw 0 shows the kick slightly lower.** Without weapon prediction the client's movement prediction may decay
  the server's punch over the commands not yet acknowledged (up to about 0.7 degrees at 50 ms). It is one smooth
  curve with one peak, so there is no double kick and no snap. With `cl_lw 1`, the default, the curve is exact.
- **R6: other punches during the kick.** While the AWP kick runs, the AWP sets the punch pitch and yaw every frame, so a
  damage flinch (`punchangle.x = -2` in `TakeDamage`) or a fall punch on pitch is replaced by the kick curve for at
  most 1.40 s. The roll (landing) is kept. Accepted: the kick is larger than both.
- **R7: the third-person model tilts.** The engine's player move adds the punch to the model angles
  (`pmove->angles = viewangles + punchangle`), as for every HL punch (the Colt's 10 degrees too), so other players may
  see the shooter's body pitch move briefly. This is engine-standard behaviour, not the view kick. A11 and "out of
  scope" are about the view, so it is accepted and not worked around.
- **R8: 1 ms clock steps.** The client reads `age` from the server in 1 ms steps (`fuser4` x1000). The predicted and
  server spreads can differ by up to 0.0375 x 0.001 = 3.75e-5 (inside 1e-4) and the kick by up to 0.27 degrees only
  during the 0.03 s rise (below 0.012 degrees afterwards). This is the same clock P10a's pistols use. The `TFSPREAD`
  `spread=%.4f` field can, rarely, differ in the last digit between client and server. E10 compares within 1e-4.
- **R9: `TFAccuracy` grows from 6 to 8 bytes.** Client and server are built together. The new age field is the only
  change, and it gives the same results for the other weapons (§4.6).
- **R10: the "accuracy" number in the air.** A1 gives a negative accuracy for spreads above 0.25 (−240 % in the
  air). `AccuracyFromSpread` clamps it to 0 for the readout and the log. Criterion 5 only covers the ground stances.
- **R11: walking blends between 10 and 150 u/s, crouching included.** A crouch-walk at 50 u/s gives 0.0143 to 0.0304
  scoped (the edge case "between the crouched and the moving values"). `TierNameFor` prints "walk" for it, as
  `TierName` already does for the other weapons.
- **R12: the yaw comes from `seed + 5`.** The seeded generator mixes the seed and the range into a 256-entry table, so
  there are at most 256 distinct yaws, and they cycle with the command seed. That is enough for "differs between
  shots". `KickSeed` keeps clear of the bullet's seeds `seed + 1..4`.
- **R13: the pick-up hook is shared server code.** `MarkRested` runs for every weapon on `AddToPlayer`. For every kind
  but Settle it is a no-op in effect, because `Deploy` already rests the state (§4.5).
- **R14: P12e and P12f are not merged yet.** Line numbers and the expected tag (`tf-base-30`) follow the current
  queue. The developer branches from the latest tag and re-checks `server/weapons.cpp` after P12e's armoury code.
