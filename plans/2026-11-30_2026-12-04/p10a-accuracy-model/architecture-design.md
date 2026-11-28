# P10a — Accuracy model: architecture design

- **Task:** P10a (`plans/2026-11-30_2026-12-04/p10a-accuracy-model/`). The requirement is in
  `description.txt`, which the product-owner owns; this file does not edit it.
- **Feature IDs:** F10.1 (`../features.md`). Goal and decisions: `../goal.md` (approved 2026-11-28,
  OQ1-OQ9 resolved with their defaults).
- **Depends on:** none (fork at `tf-base-4`). **P10b depends on this task**: it uses the sample API in §6.4.
- **Status:** **ready for human review.** No existing test changes (there is no test suite). Some
  criteria cannot all be met by the literal CS 1.6 numbers. §11 lists those conflicts, each with a
  default the developer can build against. The human must confirm the defaults (or pick the
  alternatives) before code starts, because they change game feel.
- **Sources:** all references are to `game/primext` at `tf-base-4` and to two reference sources, read on
  2026-11-28 (§3).
- **Author:** architect agent, 2026-11-28. No production code was written.

## 1. Goal

Make player bullet spread depend on movement, being airborne, crouching and sustained fire, with
per-weapon values copied from CS 1.6. It must behave the same in single-player and multiplayer, and the
client must predict it exactly. A tester must be able to read the current spread in-game.

## 2. Findings that shape the design (source at `tf-base-4`)

1. **The weapon code is shared and predicted.** Weapon logic lives once in `game_shared/weapons/*.cpp`
   (`CGlockWeaponContext`, `CPythonWeaponContext`, `CMP5WeaponContext`, `CShotgunWeaponContext`, all
   derived from `CBaseWeaponContext` in `game_shared/weapon_context.{h,cpp}`). It is compiled into both
   DLLs (`file(GLOB ... game_shared/weapons/*.cpp)` in `client/CMakeLists.txt:84` and
   `server/CMakeLists.txt:99`). The differences between client and server are hidden behind
   `IWeaponLayer` (`game_shared/weapon_layer.h`), implemented by `CServerWeaponLayerImpl` and
   `CClientWeaponLayerImpl`. **One accuracy implementation therefore runs on both sides.** That is the
   basis for criteria 10 and 11.
2. **Spread is one scalar per shot.** `IWeaponLayer::FireBullets(..., float spread, ..., seed)` draws
   `x, y` each as the sum of two shared-seed uniforms in [-0.5, 0.5]. That is a triangular distribution
   on [-1, 1]. The direction is `forward + x·spread·right + y·spread·up`
   (`server/server_weapon_layer_impl.cpp:134-153`, `client/client_weapon_layer_impl.cpp:60-74`).
   **CS 1.6 `FireBullets3` uses exactly the same formula** (ReGameDLL `player.cpp`). So a CS spread
   number can be passed unchanged as HL's `spread` argument; no conversion is needed.
3. **Today's spreads are fixed, and some differ by game mode:**

   | Weapon | Today (SP) | Today (MP) | Code |
   |---|---|---|---|
   | Glock primary / secondary | 0.01 / 0.1 | same | `glock.cpp` `PrimaryAttack`/`SecondaryAttack` |
   | Python | 0.00873 (`CONE_1DEGREES`) | same | `python.cpp:135` |
   | MP5 bullets | 0.02618 (3°) | 0.05234 (6°) | `mp5.cpp:89` (`IsMultiplayer()`) |
   | Shotgun primary | 0.08716, 6 pellets | 0.08716, 4 pellets | `shotgun.cpp:86-87` |
   | Shotgun secondary | 0.08716, 12 pellets | 0.17365, 8 pellets | `shotgun.cpp:156-157` |

4. **Weapon state reaches the client through `weapon_data_t`.** The server fills it in
   `GetWeaponData` (`server/client.cpp:1630-1695`). The client reads and writes it in
   `CWeaponPredictingContext::Read/WriteWeaponsState` and `Read/WriteWeaponSpecificData`
   (`client/weapon_predicting_context.cpp:170-288`). Which fields are actually sent is set by
   `game_dir/delta.lst` (`weapon_data_t`, lines 265-287). That file is mod data copied by
   `scripts\build-game.bat`, not engine code. `fuser1`/`iuser1-3` are free for the four bullet
   weapons; `fuser1` uses 22 bits at ×1000. **`fuser4` is not in `delta.lst`.**
5. **Timers are relative and tick per user command.** The server decrements weapon timers by
   `gpGlobals->frametime` in `CBasePlayer::UpdateWeaponTimers` (`server/player.cpp:2609`). That is the
   command's msec during `SV_RunCmd`. The client does the same with `cmd->msec`
   (`weapon_predicting_context.cpp:135`). An accuracy timer built the same way is frame-rate independent
   in the same way the fire rate is today.
6. **Player movement state on each side:**
   - Server: `pev->flags` (`FL_ONGROUND`, `FL_DUCKING`) and `GetAbsVelocity()`, read in `PostThink`,
     after movement.
   - Client: `CWeaponPredictingContext::ReadPlayerState` takes `velocity` from `to` (post-move), but takes
     `flags` from `from` (pre-move, line 96). The engine writes the post-move flags into `to->client.flags`
     (`CL_FinishPMove`: `cd->flags = pmove->flags`). Nothing else reads `m_playerState.flags`, so it can
     switch to `to` safely. `IWeaponLayer` has no flags getter yet.
7. **Client prediction is gated by `cl_lw`** (`client/cdll_int.cpp:343`). With `cl_lw 0` the client
   runs no weapon code. The server still decides every shot, so criterion 11 holds by construction.
   The tester readout needs a server-fed fallback in that case (§6.5).
8. **Autoaim:** single-player autoaim bends the aim vector below skill 3
   (`CServerWeaponLayerImpl::GetAutoaimVector`). Shot-group tests must run with autoaim off (skill 3, or
   `sv_aim 0`), otherwise groups move towards targets. This is not a design change; autoaim stays.

## 3. CS 1.6 reference values and sources (criterion 7)

Sources, read 2026-11-28:
- **[RGD]** ReGameDLL_CS, `https://github.com/rehlds/ReGameDLL_CS`, commit
  `1f16a7f25c14225931f8df1abc51f68d18ded839`. This is the reverse-engineered CS 1.6 server game code
  that the CS community treats as the reference. Files: `regamedll/dlls/wpn_shared/wpn_glock18.cpp`,
  `wpn_deagle.cpp`, `wpn_mp5navy.cpp`, `wpn_m3.cpp`, `regamedll/dlls/weapons.cpp` (`ItemPostFrame`
  shots-fired decay, `GetBaseAccuracy`), `regamedll/dlls/weapons.h` (constants).
- **[CSC]** cs16-client, `https://github.com/Velaron/cs16-client`, commit
  `4120cba6ca205bed0e0b5e02a9ed51e08d73b080`, `cl_dll/ammo.cpp` (`GetWeaponAccuracyFlags`,
  `GetCrosshairGap`, `DrawCrosshair`). This is the open re-implementation of the CS 1.6 client HUD. P10a
  uses only its crosshair movement factors (air ×2, run ×1.5, duck ×0.5), and only for states where the
  CS weapon has no spread term (§11 OQ-A1). P10b uses the rest.

The developer must copy these numbers into the code table with a comment citing `[RGD] <file>:<line>`
at the commit above, and must re-check every number against the file when coding.

### 3.1 Raw CS values

`acc` is CS `m_flAccuracy`.

| CS weapon → HL weapon | Spread by state [RGD] (order: air → moving → ducking → standing) | Accuracy rule [RGD] |
|---|---|---|
| **Glock-18 semi** → Glock primary | air `1.0·(1−acc)`, moving `0.165·(1−acc)`, ducking `0.075·(1−acc)`, standing `0.1·(1−acc)` | start/deploy/reload `acc = 0.9`. At each shot (if there was an earlier shot): `acc −= (0.325 − Δt)·0.275`, clamped to [0.6, 0.9] |
| **Glock-18 burst** → Glock secondary | air `1.2·(1−acc)`, moving `0.185·(1−acc)`, ducking `0.095·(1−acc)`, standing `0.3·(1−acc)` | same `acc` as primary (one gun) |
| **Desert Eagle** → Python | air `1.5·(1−acc)`, moving `0.25·(1−acc)`, ducking `0.115·(1−acc)`, standing `0.13·(1−acc)` | start/deploy/reload `acc = 0.9`. At each shot: `acc −= (0.4 − Δt)·0.35`, clamped to [0.55, 0.9] |
| **MP5 Navy** → MP5 bullets | air `0.2·acc`, on ground `0.04·acc` (no moving or ducking term) | deploy/reload `acc = 0`, `shots = 0`. At each shot: `shots++`, `acc = shots²/220.1 + 0.45`, capped at 0.75. On release: `shots = min(shots, 15)`, then after 0.4 s, `shots−−` every 0.0225 s. With REGAMEDLL_FIXES, `acc` resets to base (0) when shots reaches 0 |
| **M3** → Shotgun | fixed cone `0.0675`, 9 pellets; no state term at all | none |

"Moving" in CS means `velocity.Length2D() > 0`. "Air" means `!(flags & FL_ONGROUND)`. CS picks the spread
from `acc` **before** the shot updates it; §4.3 explains why we update first.

### 3.2 Resulting TF profile values

`tan` is the `spread` argument; degrees = `atan(spread)`.

| Profile | State | Resting (first shot) | Maximum (sustained) | Per-shot widening | Recovery |
|---|---|---|---|---|---|
| Glock primary | standing | **0.0100** (0.57°) | 0.0400 (2.29°) at acc 0.6 | acc −0.0894 per shot, +0.275 acc/s (net per shot at HL's 0.3 s cycle: −0.0069) | from the last shot at min to full: **1.42 s** (CS: 0.325 + 0.3/0.275) |
| | ducking | 0.0075 | 0.0300 | | |
| | moving (full) | 0.0165 | 0.0660 | | |
| | air | 0.1000 | 0.4000 | | |
| Glock secondary | standing | **0.0300** | 0.1200 | shared acc (net per shot at HL's 0.2 s cycle: −0.0344) | 1.42 s |
| | ducking | 0.0095 | 0.0380 | | |
| | moving | 0.0185 | 0.0740 | | |
| | air | 0.1200 | 0.4800 | | |
| Python | standing | **0.0130** (0.74°) | 0.0585 at acc 0.55 | acc −0.14 per shot, +0.35 acc/s (net per shot at HL's 0.75 s cycle: **+0.1225**, see OQ-A2) | from the last shot at min to full: **1.40 s** (CS: 0.4 + 0.35/0.35) |
| | ducking | 0.0115 | 0.0518 | | |
| | moving | 0.0250 | 0.1125 | | |
| | air | 0.1500 | 0.6750 | | |
| MP5 | ground, still | **0.0000** (CS first shot), then 0.0182, 0.0187, 0.0196, 0.0209, 0.0225, 0.0245, 0.0269, 0.0296 | **0.0300** from the 10th shot | `acc(k) = min(0.45 + k²/220.1, 0.75)`, `acc(0) = 0` | 0.4 s, then 1 shot per 22.5 ms; from 15 shots: **0.74 s** |
| | air | 0.0000 then ×5 | 0.1500 | | |
| | moving / ducking | TF extension, OQ-A1 | | | |
| Shotgun primary | standing | **0.0675** (CS M3) | same (CS M3 has no sustained term, OQ-A4) | none | none |
| Shotgun secondary | standing | **0.1345** (= 0.0675 × 0.17365/0.08716, HL's MP double/single ratio, criterion 9) | same | none | none |
| Shotgun | moving / ducking / air | TF extension, OQ-A1 | | | |

The TF extension factors for MP5 and Shotgun (default, OQ-A1) come from CS's own crosshair factors in
[CSC] `GetCrosshairGap`: **air ×2.0** (Shotgun only; MP5 keeps CS's own air ×5), **moving ×1.5**,
**ducking ×0.5**.

Check against criterion 8: Glock secondary resting 0.03 is greater than primary 0.01, in every state.

## 4. The model

### 4.1 Movement sample

Taken on both sides from the same post-move state:

```
struct AccuracyMovement { bool onGround; bool ducking; float speed2D; };
```

- Server: `onGround = pev->flags & FL_ONGROUND`, `ducking = pev->flags & FL_DUCKING`,
  `speed2D = GetAbsVelocity().Length2D()`.
- Client: the same, from `to->client.flags` and `to->client.velocity`.
- **Ladders:** `MOVETYPE_FLY` clears `FL_ONGROUND`, so a ladder counts as **air**, as in CS.
- **Water:**
  - Wading (`waterlevel` 1) on the floor counts as **ground**.
  - Swimming (`waterlevel` ≥ 2, `FL_ONGROUND` clear) counts as **air**, as in CS.
  - Standing on the bottom fully underwater keeps `FL_ONGROUND`: ground. Python, MP5 and Shotgun cannot
    fire at `waterlevel 3` today; that is unchanged.
- **Landing:** the air tier ends on the first command where `FL_ONGROUND` is set again. No linger, as in
  CS.

### 4.2 Tier selection (shared, pure)

CS precedence is air > moving > ducking > standing:

```
if !onGround                       -> base = tier.air
else
    still = ducking ? tier.duck : tier.stand
    t     = clamp((speed2D - 1) / (kRunRef - 1), 0, 1)   // kRunRef = 250 (CS pistol/MP5 max speed, [RGD] weapons.h)
    base  = lerp(still, tier.move, t)
```

CS applies the full moving tier at any speed above 0. The linear blend is a TF change so that criterion 2
("walking falls in between") can be met (OQ-A3).
- HL running (`sv_maxspeed` 270-320) reaches `t = 1`, which is the exact CS moving value.
- `+speed` walking (about 96 u/s) gives `t ≈ 0.38`.
- The 1 u/s dead zone keeps friction drift from counting as moving.

### 4.3 Sustained fire state (per weapon context, networked)

```
struct AccuracyState { float accuracy; int shots; float age; };  // age = seconds since the last counted shot, capped at 10
```

- **Pistol kind (Glock, Python):**
  - Next-shot accuracy: `accNext = clamp(accuracy + K·age, accMin, accMax)`.
  - On a real shot: use `accNext` for this shot's spread, then store `accuracy = accNext − W·K`
    (unclamped) and `age = 0`.
  - The combined clamp is the same as [RGD]'s `acc −= (W − Δt)·K` clamp.
  - Deploy, reload and holster set `accuracy = accMax` and `age = 10`.
- **Shots kind (MP5):**
  - Effective shots: `kEff = max(0, shots − floor(max(0, age − 0.4) / 0.0225))`.
  - Next-shot accuracy: `accNext = kEff == 0 ? 0 : min(0.45 + kEff²/220.1, 0.75)`.
  - On a real shot: use `accNext`, then store `shots = min(kEff + 1, 15)` and `age = 0`.
  - Deploy, reload and holster set `shots = 0` and `age = 10`.
- **Fixed kind (Shotgun):** no state. Spread comes from the tier only.
- **Quantisation:** `accuracy` is rounded to 0.001 after each update on both sides. It is networked at
  ×1000, so the client gets exactly the server's value.

**Spread of a shot:**
- Pistol: `base · (1 − accNext)`.
- MP5: `base · accNext`.
- Shotgun: `base`.

**Deliberate deviations from [RGD], to meet the criteria. Each is listed in §11.**
- D1, update-first: the shot uses the accuracy *including* the time since the previous shot. CS uses
  the value from the previous update, one shot late. This makes recovery real-time (criterion 6). It also
  gives P10b an exact "spread if I fire now" value (P10b criterion 5).
- D2, MP5 decay: the decay is a closed form from the time of the **last shot**. CS counts from the
  **trigger release**, which differs by less than one 0.1 s cycle. Partial recovery is partial at the
  next shot (criterion 6). CS keeps a stale accuracy until the next update.
- D3, dry clicks: they change nothing (edge case). CS updates the pistol accuracy before its empty-clip
  check.
- D4, fire behaviour: HL fire modes and cycle times are unchanged (out of scope). CS pistols are
  semi-auto and the CS Glock burst fires 3 rounds; HL's automatic fire and the 0.3/0.2/0.75/0.1 s cycles
  stay.

### 4.4 Where it hooks in

- `GlockFire`, `CPythonWeaponContext::PrimaryAttack`, `CMP5WeaponContext::PrimaryAttack` and
  `CShotgunWeaponContext::Primary/SecondaryAttack` each replace their literal spread with
  `float spread = ConsumeShotSpread(mode);`. The call goes **after** the empty, underwater and
  clip checks and before `FireBullets`.
- The `IsMultiplayer()` spread branches in `mp5.cpp:89` and `shotgun.cpp:87,157` are removed (OQ5).
  The pellet counts per mode (4/6, 8/12) stay, because they are damage and therefore out of scope.
- The view punch calls (`AddPlayerPunchangle`) are untouched (criterion 13).
- Other weapons (crowbar, satchel, snark, tripmine, egon, gauss, crossbow, RPG, hornet gun, hand grenade,
  MP5 grenade launcher) have no profile and are unchanged (criterion 14).

## 5. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network changes:
  - **Changed:** `game_dir/delta.lst`, `weapon_data_t`. Add
    `DEFINE_DELTA( fuser4, DT_SIGNED | DT_FLOAT, 22, 1000.0 )` to carry `AccuracyState::age`.
    It is mod data, not engine code; the server sends delta descriptions to clients.
  - **Field use for profiled weapons** (`weapon_data_t[WEAPON_GLOCK|PYTHON|MP5|SHOTGUN]`):
    `fuser1` = `accuracy` (×1000), `iuser1` = `shots` (10-bit signed, 0..15), `fuser4` = `age` (×1000,
    0..10). None of these four weapons uses these fields today.
  - **New user message `TFAccuracy`** (server → one client, unreliable). It is sent only when that
    client does not predict weapons (`!ENGINE_CANSKIP(player)`, that is `cl_lw 0`), on every counted
    shot and on reset. Payload: `BYTE weaponId`, `SHORT accuracy×1000`, `BYTE shots`. The client sets
    `age = 0` when it arrives. It feeds the readout (§6.5) and P10b. Registration follows
    `server/user_messages.cpp` and `HOOK_MESSAGE` in `client/hud.cpp`, the P9 `TFRadar` precedent.
- **Environment variables:** none. Configuration is console variables:

| Cvar | Side | Flags | Default | Range | Purpose |
|---|---|---|---|---|---|
| `tf_spread_debug` | client | `FCVAR_CLIENTDLL` (not archived) | 0 | 0/1 | the tester readout (§6.5) |
| `tf_spread_log` | server | server cvar (not archived) | 0 | 0/1 | one console line per counted shot, server side, and per predicted shot client side when `tf_spread_debug 1` (§9) |

The profile numbers are a compiled table, not cvars. Both DLLs must agree for prediction (§10 R1).

## 6. Module map and contract (signatures only)

### 6.1 New: `game_shared/weapons/tf_accuracy.h` / `tf_accuracy.cpp` (picked up by the existing GLOBs in both DLLs)

```cpp
namespace tf_accuracy {

enum class ProfileKind { Pistol, Shots, Fixed };
enum class FireMode   { Primary, Secondary };

struct Tier { float air, move, duck, stand; };          // multiplied by the accuracy term (Fixed: used as-is)

struct Profile {
    ProfileKind kind;
    Tier        primary;
    Tier        secondary;      // == primary when the weapon has one bullet mode
    // Pistol kind
    float accMin, accMax, window /*W*/, rate /*K*/;
    // Shots kind
    float shotsDivisor /*220.1*/, shotsBase /*0.45*/, shotsAccMax /*0.75*/, decayDelay /*0.4*/, decayStep /*0.0225*/;
    int   shotsCap /*15*/;
    const char *csName;         // "Glock-18", for the readout and logs
};

struct Movement { bool onGround; bool ducking; float speed2D; };
struct State    { float accuracy; int shots; float age; };

constexpr float kRunRef  = 250.0f;   // [RGD] weapons.h *_MAX_SPEED
constexpr float kAgeCap  = 10.0f;

const Profile *GetProfile(int weaponId);                       // nullptr = not a bullet weapon (unchanged behaviour)
void   ResetState(const Profile &p, State &s);                 // deploy / reload / holster / construction
float  NextAccuracy(const Profile &p, const State &s);         // pure, §4.3
float  TierBase(const Profile &p, FireMode m, const Movement &mv); // pure, §4.2
float  NextSpread(const Profile &p, FireMode m, const State &s, const Movement &mv); // pure: spread if fired now
float  ConsumeShot(const Profile &p, FireMode m, State &s, const Movement &mv);      // returns the shot's spread, updates s
void   AdvanceAge(State &s, float seconds);                    // clamps to kAgeCap
float  Quantize(float accuracy);                               // round to 0.001
const char *TierName(const Profile &p, const Movement &mv);   // "air" | "move" | "duck" | "stand" | "walk" (0<t<1)
}
```

### 6.2 Changed: `CBaseWeaponContext` (`game_shared/weapon_context.{h,cpp}`)

```cpp
tf_accuracy::State m_accuracy;                       // new member; ResetState() in the constructor
const tf_accuracy::Profile *AccuracyProfile() const; // GetProfile(m_iId)
float ConsumeShotSpread(tf_accuracy::FireMode mode); // builds Movement from m_pLayer, calls ConsumeShot, logs (§9)
```
- `DefaultDeploy` (after `CanDeploy` succeeds), `DefaultReload` (on success), `Holster` and the
  shotgun's special reload start call `ResetState` (edge case: switch, reload, death and respawn reset to
  resting).
- Death in MP and respawn also hit `Holster`/`Deploy`, through `HandlePlayerSpawnDeath` on the client
  and the weapon drop/give on the server. SP load constructs fresh contexts. `m_accuracy` is **not**
  added to `CBasePlayerWeapon`'s DATADESC, so a loaded game starts at resting (edge case).

### 6.3 Changed: `IWeaponLayer` and implementations

- `weapon_layer.h`: add `virtual int GetPlayerFlags() = 0;`.
- `CServerWeaponLayerImpl::GetPlayerFlags()` → `m_pWeapon->m_pPlayer->pev->flags`.
- `CClientWeaponLayerImpl::GetPlayerFlags()` → `m_playerState.flags`.
- `CWeaponPredictingContext::ReadPlayerState`: `m_playerState.flags = to->client.flags` (post-move, the
  same as the server; §2.6).

### 6.4 Changed: prediction and networking

- `server/client.cpp` `GetWeaponData`: for `GetProfile(id) != nullptr`, write `fuser1`, `iuser1`,
  `fuser4` (§5).
- `server/player.cpp` `UpdateWeaponTimers`: `AdvanceAge(ctx->m_accuracy, gpGlobals->frametime)` for
  every predicted weapon.
- `client/weapon_predicting_context.cpp`:
  - `ReadWeaponSpecificData` / `WriteWeaponSpecificData`: read and write the same three fields for
    profiled weapons.
  - `UpdateWeaponTimers`: `AdvanceAge(..., cmd->msec / 1000.0f)`.
- **New client sample API for P10b and the readout**, in `client/weapon_predicting_context.h`:

```cpp
struct LocalAccuracySample {
    bool   valid;            // false: no weapon / dead / no data yet
    int    weaponId;
    const tf_accuracy::Profile *profile;    // nullptr for non-bullet weapons (P10b: movement-only crosshair)
    tf_accuracy::State    state;            // as of sampleTime
    tf_accuracy::Movement movement;
    bool   secondaryHeld;    // IN_ATTACK2 in the last command -> show the secondary mode
    bool   predicted;        // true = cl_lw prediction, false = TFAccuracy message fallback
    double sampleTime;       // client time of the last runfuncs command (or message)
};
bool  GetLocalAccuracySample(LocalAccuracySample &out);           // free function, client only
float LocalNextSpread(const LocalAccuracySample &s, double now);  // ages the state by (now - sampleTime), calls NextSpread
```

  The sample is captured at the end of `CWeaponPredictingContext::PostThink` when `runfuncs` is true
  (the latest predicted command). With `cl_lw 0` it is rebuilt from `TFAccuracy`, plus movement from
  `ref_params` (`simvel`, `onground`) and duck from `gHUD`'s local player state.

### 6.5 New: tester readout, `client/hud_spread_debug.cpp` (`CHudSpreadDebug : CHudBase`)

`tf_spread_debug 1` draws a small text block at the top-right with `DrawHudString`. It is not a crosshair
change and is off by default, so the stock crosshair stays (description, out of scope):

```
TF spread  [predicted|server]   weapon: glock (Glock-18)   mode: primary
state: stand   speed: 0   onground: 1   duck: 0
acc: 0.900   shots: 0   age: 4.21 s
next shot: 0.0100 (0.57 deg)   last shot: 0.0100
```

"last shot" is the spread of the last counted local shot (stored by `ConsumeShotSpread` on the client
when `runfuncs`; from `TFAccuracy` when not predicting). Registered like `m_Minimap` (`hud.h` member,
`Init`/`VidInit` in `hud.cpp`).

## 7. Extensibility

- **Profiles are data:** one `constexpr Profile` table indexed by weapon ID. A new weapon gets a row, not
  an `if`.
- **The three `ProfileKind`s** cover the CS families: pistol accuracy, shots-fired, and fixed cone.
- **Moving to a shared data file later** (for example `scripts/weapon_accuracy.txt`) only replaces
  `GetProfile`. It must be loaded identically by both DLLs.

## 8. Files to create / change (fork `redplane/PrimeXT`, branch `tf/p10a-accuracy-model` from `tf-base-4`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_accuracy.h`, `tf_accuracy.cpp` | **new**: model and profile table with [RGD]/[CSC] citations |
| `game_shared/weapon_context.h`, `.cpp` | `m_accuracy`, `AccuracyProfile`, `ConsumeShotSpread`, resets |
| `game_shared/weapon_layer.h` | `GetPlayerFlags()` |
| `game_shared/weapons/glock.cpp`, `python.cpp`, `mp5.cpp`, `shotgun.cpp` | use `ConsumeShotSpread`; drop the SP/MP spread branches |
| `server/server_weapon_layer_impl.h`, `.cpp` | `GetPlayerFlags` |
| `server/client.cpp` | `GetWeaponData` accuracy fields |
| `server/player.cpp` | `UpdateWeaponTimers` age; send `TFAccuracy` (cl_lw 0) |
| `server/user_messages.cpp` (+ header) | register `TFAccuracy` |
| `server/game.cpp` (or where `tf_radar_hz` is registered) | `tf_spread_log` cvar |
| `client/client_weapon_layer_impl.h`, `.cpp` | `GetPlayerFlags` |
| `client/weapon_predicting_context.h`, `.cpp` | post-move flags, field read/write, age, sample capture, `GetLocalAccuracySample` |
| `client/hud_spread_debug.cpp`, `client/hud.h`, `client/hud.cpp`, `client/CMakeLists.txt` | readout element, `TFAccuracy` hook |
| `client/tf_accuracy_selftest.cpp` (+ `CMakeLists.txt`) | **new**, `TF_DEV_TESTS` only (§9) |
| `game_dir/delta.lst` | `fuser4` in `weapon_data_t` |

In `hl` (branch `features/p10a-accuracy-model`): the gitlink bump to the new tag (`tf-base-5`), README
"Accuracy" notes (cvars, test method), and `evidence/`.

## 9. Tests to define

There is no automated test suite (project wiring). The tests are a clean x64 build, a `TF_DEV_TESTS`
self-test command (the P9 `tf_minimap_selftest` precedent), and logged smoke runs. **Existing tests
that must change: none.**

### 9.1 `tf_accuracy_selftest` (client, `TF_DEV_TESTS` only; `PASS`/`FAIL <case>` lines, then a summary)

| Function | Cases (every branch) |
|---|---|
| `GetProfile` | Glock/Python/MP5/Shotgun non-null with the right kind; every other weapon ID, 0, −1, `MAX_WEAPONS` → nullptr |
| `TierBase` | air (onGround false, any duck/speed); ground still standing; ground still ducking; speed 1 (t = 0); speed 125.5 (t = 0.5); speed 250 and 400 (t = 1, clamped); ducking + moving (blend from duck); secondary mode uses the secondary tier |
| `NextAccuracy` Pistol | first shot after reset = accMax; age 0 after a shot → accuracy below min is clamped to accMin; partial age → linear; long age → clamped to accMax |
| `NextAccuracy` Shots | kEff 0 → 0; age < 0.4 → no decay; age 0.4 + 3·0.0225 → 3 fewer; decay below 0 → 0; acc cap 0.75 at k ≥ 9 |
| `ConsumeShot` | Pistol stores `accNext − W·K` and age 0; Shots stores `min(kEff+1, 15)` (cap); Fixed leaves state untouched; returned spread equals `NextSpread` evaluated just before |
| §3.2 table | every "Resting" and "Maximum" cell recomputed and compared (±1e-4); Glock secondary > primary in all four tiers (criterion 8); Shotgun secondary/primary ratio 1.992 (criterion 9) |
| Sequences | Glock secondary 10 shots at 0.2 s reaches acc 0.6 by shot 10 and recovers to 0.9 at age 1.42 s (partial at 0.7 s); Python 6 shots at 0.75 s stays at 0.013 (documents OQ-A2); MP5 30 shots at 0.1 s → 0.030 cap; then 0.2 s pause → unchanged; 0.6 s pause → partial (kEff 7, spread 0.0269); 0.8 s → resting (kEff 0) |
| Frame-rate independence | the same 10-shot MP5 and Glock sequences with `AdvanceAge` in steps of 1/30, 1/60, 1/144, 1/1000 s → identical spreads (±1e-6 for Shots kind; ±0.001 for Pistol, the quantisation step) |
| `AdvanceAge` | negative input ignored; cap at 10 |
| `Quantize` | 0.12345 → 0.123; 0.1235 → 0.124; idempotent |
| `ResetState` | each kind |

### 9.2 Evidence (logs in `plans/2026-11-30_2026-12-04/p10a-accuracy-model/evidence/`; screenshots in `.tools\p10a\`, not committed)

Shot-group method:
- Run with `sv_cheats 1`, `skill 3` / `sv_aim 0`, `tf_spread_log 1` and `tf_spread_debug 1`. Stand 256
  units from a flat wall on de_crossfire and fire the stated number of shots.
- Each `tf_spread_log` line has: player, weapon, mode, tier, accuracy, shots, age, spread, and the drawn
  `(x·spread, y·spread)`.
- The group metric is the RMS and the maximum of `hypot(dx, dy)` over the shots. The developer computes
  it from the log; a small script under `.tools` is fine and is not committed.
- The wall decals are a visual cross-check only.

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | `scripts\build-game.bat` and a `TF_DEV_TESTS` configure | clean x64 build, no new warnings in new files |
| E2 | `scripts\run.bat x64 +map de_crossfire`, then `tf_accuracy_selftest` | all PASS; no `Host_Error` |
| E3 | per bullet weapon and mode: 1 shot × 20 repeats (with a 2 s pause) standing | every logged spread = the §3.2 resting value (1, 7) |
| E4 | per weapon: 10-shot groups standing, `+speed` walking, running, airborne (jump), crouched still | group order: crouched < standing < walking < running < airborne (2, 3, 4); for Python, criterion 5 is shown per OQ-A2 |
| E5 | MP5 30-round hold; Glock secondary 17-round hold | spread rises per shot to the §3.2 maximum and not beyond (5); after release, logged next-shot spread returns to resting by the §3.2 recovery time; a pause of half that time gives a partial value (6) |
| E6 | Shotgun primary/secondary in each state | the pellet spread follows the state, and secondary/primary = 1.99 (9) |
| E7 | the same E3/E4 runs in SP (`+map de_crossfire`, no `maxplayers`) | the same values as MP (10) |
| E8 | listen server `+maxplayers 4 +map de_crossfire` and a second client (the P1 `x64-ds-client` setup), the second client firing with `cl_lw 1`, then `cl_lw 0` | for every shot, the client's predicted log line and the server line have the same spread (±0.001) and `(dx, dy)` (±0.0005); group stats are the same with cl_lw 1 and 0; the readout shows `[server]` with cl_lw 0 (11, 12) |
| E9 | `fps_max 30`, `60`, `144`, `0`: MP5 10-shot burst and Glock secondary burst | logged spread sequences match within the 0.001 quantisation (frame-rate edge case) |
| E10 | weapon switch, reload, death and respawn, SP save + load, dry click on an empty Glock | each resets to resting (logged `reset` lines); a dry click logs nothing and leaves the state unchanged |
| E11 | two players firing at once on the listen server | each player's logged state depends only on their own shots and movement |
| E12 | ladder, swimming, wading, landing | tier logged as air, air, ground and ground (on the first onground command) |
| E13 | Python zoom in MP | the spread is identical zoomed and unzoomed |
| E14 | each "other" weapon fired once | no log lines, behaviour unchanged (14); view punch unchanged on every weapon (visual, 13) |

## 10. Risks

- **R1 — Client/server disagreement.** Any difference in the table, the rounding or the post-move flags
  breaks criterion 11. Mitigation: one shared implementation, quantised state, post-move flags on both
  sides, and E8 compares line by line.
- **R2 — `delta.lst` mismatch.** A server running an old `delta.lst` would not send `fuser4`. The client
  would then predict age from 10 s and could disagree after a correction. Mitigation: the file ships in
  the same build. E8 checks it, and a missing `fuser4` shows as an E8 failure.
- **R3 — Single-player gets harder.** The MP5 first shot is now perfect but the following shots spread
  wider than today's SP 3° cone at full sustained fire. Moving and jumping shots are much wider. This was
  accepted in OQ5.
- **R4 — `ENGINE_CANSKIP` semantics** for the `TFAccuracy` gating. If it does not reflect `cl_lw` as
  expected, fall back to sending to every client that has not set `cl_lw 1` in userinfo.

## 11. Open questions for the human (each has a default; the developer builds the default unless told otherwise)

Raise these through the product-owner. **Change requests for `description.txt`**: OQ-A1, OQ-A2 and OQ-A4
alter what criteria 2/4/5/7/9 can mean. The product-owner should record the chosen answer next to the
criteria.

- **OQ-A1: CS has no moving or crouch term for the MP5 Navy, and no state term at all for the M3.**
  Criteria 2, 3, 4 and 9 require them.
  - Default: add TF extension factors taken from CS's own crosshair rules ([CSC]): moving ×1.5 (blended
    by speed), crouched ×0.5, and air ×2 (Shotgun only; MP5 keeps CS's air ×5).
  - Alternative: the CS pistols' ratios (moving ×1.65, crouched ×0.75).
- **OQ-A2: The Python never widens under sustained fire at HL's fire rate.** HL fires it every 0.75 s,
  and the Desert Eagle formula fully recovers in 0.4 s. The same applies almost fully to Glock primary
  (0.3 s against 0.325 s).
  - Default: keep CS's real-time formula (CS-faithful, criterion 7). Criterion 5 then holds for Glock
    secondary and MP5, barely for Glock primary, and not for the Python.
  - Alternative: scale the recovery window and rate by (HL cycle / CS cycle), Python ×3.33 and Glock
    ×2. Then each held shot costs what it costs in CS, but full recovery takes 4.7 s / 2.8 s instead of
    1.40 s / 1.42 s.
- **OQ-A3: CS applies the full moving penalty at any speed above 0.** Criterion 2 needs walking to fall
  between resting and running.
  - Default: blend by speed up to 250 u/s (§4.2). Running stays CS-exact.
- **OQ-A4: The CS M3 has no sustained-fire widening.**
  - Default: none for the Shotgun (criterion 5 does not apply to it).
  - Alternative: give it the MP5 shots model.
- **OQ-A5: The MP5's first shot is perfectly accurate (spread 0).** This is CS behaviour after deploy,
  reload or full recovery, including in the air.
  - Default: keep it (CS-faithful).
  - Alternative: use `acc(0) = 0.45` (first shot 0.018 standing, 0.09 airborne). That makes tapping in
    the air visibly worse, as criterion 3 implies.
  - This also decides whether the P10b circle reacts to movement before the first MP5 shot (P10b OQ-B1).
    With the default it does not. **I recommend the alternative.**
- **Deviations D1-D4 (§4.3)** are part of the default and need no answer unless the human objects.

## 12. Done when

- The fork PR `tf/p10a-accuracy-model` is merged and tagged `tf-base-5`, and the `hl` PR
  `features/p10a-accuracy-model` bumps the gitlink.
- `tf_accuracy_selftest` passes. E1-E14 have passed, with logs in `evidence/`. There are no
  `Host_Error` lines in SP or on the listen server with a second client.
- No Valve/CS content is committed. The engine submodule is unchanged.
- The conventions followed are: PrimeXT style (tabs, `C...WeaponContext`, `IWeaponLayer` for
  client/server differences, `CHudBase` HUD elements), the `tf_` cvar prefix, `TF_DEV_TESTS`
  self-tests, and the fork branch, tag and gitlink rules in `CLAUDE.md`.
