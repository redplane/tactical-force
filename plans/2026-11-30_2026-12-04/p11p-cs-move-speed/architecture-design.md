# P11p — Counter-Strike movement: base speed 250 minus a weapon penalty, with a walking floor: architecture design (final, revision 2)

- **Task:** P11p (`plans/2026-11-30_2026-12-04/p11p-cs-move-speed/`), split from P11o by the architect and **confirmed
  by the human on 2026-11-29 (OQ-S0)**. The product-owner writes the `description.txt` from §9.
- **Feature ID:** proposed F11.16.
- **Depends on:** the merged weapons (P11c HK USP, P11i/P11m Colt Python, P11d dev primary). Fork branch
  `tf/p11p-cs-move-speed` from **`tf-base-21`**, tagged **`tf-base-22`**; then `hl` PR `features/p11p-cs-move-speed` bumps
  the gitlink. **Blocks:** P11o (the AWP only declares its speed penalty; P11o starts from `tf-base-22` and is tagged
  `tf-base-23`). Independent of P11n.
- **Status:** **final, ready** (revision 2, 2026-11-29). Every open question is resolved (§10). No existing self-test
  assertion changes (§8.1).
- **Requirements (the human, 2026-11-29, relayed by the coordinator):**
  - answer to P11o OQ-W15: "I want to change the speed of Half life to Counter strike, apply to other weapons as well."
  - **speed model (supersedes revision 1's absolute per-weapon speeds and the S1/W15 wording):** "dont set specific
    speed when user holds a weapon, treat 250 as base speed, then decrease the speed by the holding weapon. Make sure to
    set the minimum speed (play walks) instead of stopping player from moving".
- **Author:** architect agent, 2026-11-29. No production code. Sources: `game/primext` at `tf-base-21`
  (`playermove.cpp`, `player.cpp`, `weapon_predicting_context.cpp`, `input.cpp`, the self-tests), `engine/xash3d-fwgs`
  (read only), [RGD] `player.cpp` (`ResetMaxSpeed`) and `weapons.h` at the pinned commit.

## 1. Goal

Every living player's top speed is the base speed **250** minus the **speed penalty** of the weapon they hold, never
below a **walking floor of 120** and never above 250, on the server and in client prediction, through one pure rule in
game code. The HK USP, the Colt Python and no weapon have no penalty (250); the AWP (P11o) has 40, or 100 zoomed.

### 1.1 Why a separate task (confirmed by the human, OQ-S0)

- **It changes every player's movement in SP and MP**, independently of any AWP code. It is testable and reviewable on
  its own (the USP and the Colt are enough), and a movement regression can be bisected to one PR.
- **It is infrastructure:** the per-weapon `GetSpeedPenalty()` hook and its server/prediction wiring are used by every
  future weapon; the AWP is only its first non-zero value.
- **It keeps P11o focused** on the weapon, scope, blur and overlay.

### 1.2 Penalty or multiplier? (recommendation: an additive penalty in u/s)

- **Penalty (chosen):** `speed = 250 − penalty`. The CS numbers stay exact and readable: AWP 40 (250 − 210) and 100
  (250 − 150), straight from [RGD] `AWP_MAX_SPEED` / `_ZOOM`; every CS weapon converts the same way (AK-47 29, M249 30,
  Scout −10 → clamped to the base, see below). It matches the human's wording ("decrease the speed by the holding
  weapon"). If the base ever changes, a penalty keeps the *gap* between weapons, which is what players feel.
- **Multiplier:** `speed = 250 × factor` (AWP 0.84 / 0.6). Equally exact today, but the factors are not CS numbers, they
  hide the value in a fraction, and a later base change would scale every weapon's gap.
- **Not above the base:** a negative penalty (CS's Scout runs at 260) is clamped, so no weapon makes a player faster than
  250, as the human set 250 as the base.

### 1.3 The walking floor: 120 u/s

- The human: the minimum is a walk, never a stop.
- **Value 120:** the speed a TF player actually walks at today. The walk key multiplies the move command:
  `cl_forwardspeed` 400 × `cl_movespeedkey` 0.3 = **120** (`client/input.cpp:586-596, 847`; the HL walk keys are kept,
  OQ-S3). (0.3 × 250 = 75 would be below the real walk; CS's own walk is 250 × 0.52 = 130.)
- So the heaviest possible weapon still lets the player move at their normal walking pace. Crouching (× 0.333,
  `playermove.cpp`) and the walk key still slow the player below the cap by their own choice; the floor limits only
  what a *weapon* can take away.
- **It also guards a trap:** `pev->maxspeed` 0 means "no limit" to `playermove.cpp:2589` and the engine bounds negative
  values (`sv_game.c:3786`), so without a floor a big penalty would make a player *unlimited* or frozen, not slow.
- No current weapon reaches the floor (the AWP's lowest is 150). It is a safety net for stacking and for future weapons.

## 2. Findings (code at `tf-base-21`)

- **The clamp exists:** `game_shared/playermove.cpp:2588-2591`: `pmove->maxspeed = min( clientmaxspeed, sv_maxspeed )`
  when `clientmaxspeed != 0`. `clientmaxspeed` is `pev->maxspeed`, networked in `clientdata_t.maxspeed`
  (`server/client.cpp:1750`; `delta.lst` 16 bits / 10). Ground, air, water (`playermove.cpp:866-869, 1135-1138,
  1238-1241`) and the bunny-hop cap (1.7 × maxspeed, line 2187) all scale from it.
- **The client command is clipped too:** `client/input.cpp:598-606` scales the move command to
  `gEngfuncs.GetClientMaxspeed()`, so the 400 u/s keys (`cl_forwardspeed` 400, line 847) produce at most 250.
- **Prediction already carries it:** `m_playerState.maxSpeed` ← `from->client.maxspeed`, → `to->client.maxspeed`
  (`client/weapon_predicting_context.cpp:99,122`).
- **Engine call:** `pfnSetClientMaxspeed` (`engine/server/sv_game.c:3777-3793`) writes `pev->maxspeed`, bounded by
  `sv_maxspeed`.
- **Nothing sets it today** (searched the fork): every player runs at `sv_maxspeed` = **320** (`engine/server/sv_main.c:88`).
- **CS reference:** [RGD] `player.cpp` `ResetMaxSpeed`: observer 900, freeze period 1, VIP 227, active item →
  `GetMaxSpeed()`, no active item → 240 (TF uses 250 instead, OQ-S1). `weapons.h`: `USP_MAX_SPEED` 250 (line 512), `DEAGLE_MAX_SPEED` 250 (903),
  `KNIFE_MAX_SPEED` 250 (1178), `AWP_MAX_SPEED` 210 / `_ZOOM` 150 (807-808). CS keeps `sv_maxspeed` at 320 too and limits
  players only through `pev->maxspeed`, exactly the mechanism above.

### 2.1 What depends on 320 (checked)

| Item | Finding | Change |
|---|---|---|
| `sv_maxspeed` default 320 (engine) | the upper bound; CS uses the same value | **none** — `pev->maxspeed` 250 is the effective limit. A server that sets `sv_maxspeed` below 250 still wins (min) |
| TF configs (`content/tactical-force`, `game_dir/*.cfg`, `listenserver.cfg`, `server.cfg`) | none set `sv_maxspeed` (searched) | none |
| `tf_accuracy::kRunRef` 250, `SpeedBlend` | already the CS reference: 0 at 1 u/s, 1 at 250 | none; a full run now lands exactly on the "move" tier |
| P10b crosshair `MovementFactor` | uses `SpeedBlend` | none |
| P11o `tf_scope::kSteadySpeed` 10 u/s | independent | none |
| Self-tests (`tf_accuracy_selftest`, `crosshair_selftest`) | pure functions with fixed `Movement` fixtures (`RUN` = 300, `s400`, `fast` 400, ...); none reads player speed, `pev->maxspeed` or `sv_maxspeed` | **none** (300 and 400 stay valid "above `kRunRef`" inputs) |
| Scripts (`scripts\*.bat`, `scripts\maps\*.py`) | no speed value | none |
| Maps | no TF map is tuned for 320; HL/CS maps work at 250 (CS maps are built for it). Long running jumps in HL single-player maps become harder (R1) | none |
| Ladders (`MAX_CLIMB_SPEED` 200), duck multiplier 0.333 | the same in CS | none |
| Spectators | `PM_SpectatorMove` uses `sv_spectatormaxspeed` (`playermove.cpp:1589`), not `maxspeed` | none (observer → 0, §3) |

## 3. Design

- `game_shared/weapon_context.h`: `virtual float GetSpeedPenalty() const { return 0.0f; }` (u/s taken from the base
  speed while this weapon is the active item). The USP, the Colt and the dev primary keep the default 0; their headers
  say so with a comment citing [RGD] (`USP_MAX_SPEED`, `DEAGLE_MAX_SPEED` = 250 = base).
- `game_shared/weapons/tf_speed.{h,cpp}` (new, pure, both DLLs):
  ```cpp
  namespace tf_speed
  {
  constexpr float kBaseMaxSpeed = 250.0f;	// the base speed (human 2026-11-29); [RGD] weapons.h KNIFE/USP/DEAGLE_MAX_SPEED
  constexpr float kMinMaxSpeed = 120.0f;	// the walking floor (human 2026-11-29): cl_forwardspeed 400 x cl_movespeedkey 0.3
  // The top speed of a living, non-observing player: clamp( kBaseMaxSpeed - penalty, kMinMaxSpeed, kBaseMaxSpeed ).
  // penalty NaN or negative -> 0 (never faster than the base); +inf or huge -> the floor.
  float SpeedFromPenalty( float penalty );
  // dead or observing -> 0 (no clamp: dead players do not move, spectators use sv_spectatormaxspeed);
  // no active weapon -> SpeedFromPenalty( 0 ) = 250; otherwise SpeedFromPenalty( weaponPenalty )
  float EffectiveMaxSpeed( bool alive, bool observing, bool hasActiveWeapon, float weaponPenalty );
  static_assert( kMinMaxSpeed > 0.0f && kMinMaxSpeed < kBaseMaxSpeed, "the floor is a real, slower speed" );
  }
  ```
  Penalties are declared per weapon and summed if a future feature adds more (for example a carried load); the floor
  applies once, to the total.
- **Values:**

| Holding | `GetSpeedPenalty()` | Top speed | Source |
|---|---|---|---|
| no weapon | — | 250 | the base speed (human) |
| `weapon_hkusp` | 0 | 250 | [RGD] `USP_MAX_SPEED` 250 |
| `weapon_coltpython` | 0 | 250 | a pistol (human, OQ-S2); its CS counterpart `DEAGLE_MAX_SPEED` 250 |
| `weapon_tf_devprimary` (dev builds only) | 0 | 250 | a USP clone |
| `weapon_awp` (P11o) | 40, zoomed 100 | 210, zoomed 150 | 250 − [RGD] `AWP_MAX_SPEED` 210 / `_ZOOM` 150 |
| any penalty ≥ 130 | — | 120 | the walking floor |

- **Applied every frame, derived, never stored separately:**
  - **Server:** `CBasePlayer::PostThink` (`server/player.cpp:2320`), right after the `ItemPostFrame()` call (line 2359)
    and outside `ItemPostFrame`'s early return while `m_flNextAttack` is pending (line 3826):
    `value = tf_speed::EffectiveMaxSpeed( IsAlive(), IsObserver(), m_pActiveItem != NULL, activeContext->GetSpeedPenalty() )`;
    when it differs from `pev->maxspeed`, `g_engfuncs.pfnSetClientMaxspeed( edict(), value )` and, with `developer 2`,
    `TFSPEED max=<v> penalty=<p> weapon=<id>`.
  - **Client prediction:** `CWeaponPredictingContext::PostThink`, after `currWeapon->ItemPostFrame()`
    (`weapon_predicting_context.cpp:52`) and also when there is no current weapon or the player is dead, sets
    `m_playerState.maxSpeed` from the same function. Both sides use the value at the end of command N for the movement
    of command N+1, so prediction agrees with the server. With `cl_lw 0` the client simply receives the server value.
- **Switching:** the active item changes at the switch, so the new weapon's penalty applies from the next command (also
  during its draw animation), as in CS.
- **No change** to `IWeaponLayer`, the engine, `sv_maxspeed`, any cfg, `delta.lst`, `kRunRef` or the crosshair.

## 4. Database / API changes

- **Database changes:** none.
- **API changes:** none (no HTTP API). Network: `clientdata_t.maxspeed` now carries a value (already in `delta.lst`).

## 5. Environment variables

None. No cvar is added (the values are compiled in, as accuracy values are, so client prediction and server agree).

## 6. Contract

- `tf_speed::kBaseMaxSpeed`, `kMinMaxSpeed`, `SpeedFromPenalty`, `EffectiveMaxSpeed`;
  `CBaseWeaponContext::GetSpeedPenalty()`.
- Invariant: a living, non-observing player's `pev->maxspeed` (server) and predicted `maxspeed` (client) always equal
  `EffectiveMaxSpeed(...)` of the current active weapon state, so they are always within [120, 250] (and at most
  `sv_maxspeed`). A living player is never given 0 (unlimited) or a frozen speed.

## 7. Files to create / change

Fork (`tf/p11p-cs-move-speed` from `tf-base-21`): `game_shared/weapons/tf_speed.{h,cpp}` (new);
`game_shared/weapon_context.h` (`GetSpeedPenalty`); `game_shared/weapons/hk_usp.h`, `colt_python.h`,
`tf_dev_primary.h` (comments only: penalty 0, cited); `server/player.cpp` (`PostThink`);
`client/weapon_predicting_context.cpp`; `client/tf_weapons_selftest.cpp` (new cases only); `server/CMakeLists.txt` /
`client/CMakeLists.txt` if explicit; `TACTICAL_FORCE.md` (the base speed, the penalty rule, the floor, the table, the
deviation from HL's 320).
`hl` (`features/p11p-cs-move-speed`): `README.md` (one line on movement speed), the gitlink bump to `tf-base-22`,
`evidence/`.

## 8. Tests to define

### 8.1 Existing tests that must change

**None** (re-checked for revision 2). No self-test reads player speed, `pev->maxspeed`, `sv_maxspeed` or a weapon
speed; the movement fixtures (`RUN` 300, `s400`, `fast` 400, `walkMv` 96, ...) are inputs to the pure accuracy and
crosshair functions and stay valid. If one turns out to need a change, the work stops and goes back to the human.

### 8.2 Self-test cases (added to `tf_weapons_selftest`, `TF_DEV_TESTS`)

| Function | Cases |
|---|---|
| constants | `kBaseMaxSpeed == 250`, `kMinMaxSpeed == 120`, `kMinMaxSpeed < kBaseMaxSpeed` |
| `SpeedFromPenalty` | 0 → 250; 40 → 210; 100 → 150; 129 → 121; 130 → 120 (exactly the floor); 131 → 120; 1000 → 120 (a huge penalty clamps to the floor, never 0); +inf → 120; −50 → 250 (a negative penalty cannot exceed the base); −inf → 250; NaN → 250 |
| `EffectiveMaxSpeed` | alive, no weapon → 250; alive, penalty 0 → 250; 40 → 210; 100 → 150; 500 → 120; −10 → 250; dead (any) → 0; observing (any) → 0; the result for a living player is in [120, 250] for a sweep of penalties −1000..1000 step 7 |
| defaults | a context that does not override `GetSpeedPenalty()` returns 0 (checked on the USP and the Colt contexts if the self-test can build them, otherwise through the base-class default and S2 in game) |

### 8.3 Smoke evidence (logs in `evidence/`), on `de_crossfire` or `fy_dust_c11` (P11n)

| ID | Run | Pass condition |
|---|---|---|
| S1 | clean x64 build with `TF_DEV_TESTS`; `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_crosshair_selftest` | all PASS, no existing check changed |
| S2 | SP, `developer 2`, `cl_showpos 1`: run straight with the USP, the Colt, then with both dropped (G) | top speed 250 / 250 / 250 (±1); `TFSPEED max=250 penalty=0` lines; was 320 before the task |
| S3 | the same with `+speed` (walk) and crouched | walk 120 (400 × 0.3, below the cap); crouched about 83 (250 × 0.333) |
| S4 | listen server + second client, `cl_lw 1` then 0, switch weapons while running | no visible snap/prediction error at the switch (`cl_showerror 1`); both clients capped at 250 |
| S5 | die and spectate (MP) | spectator movement unchanged (`sv_spectatormaxspeed`); after respawn 250 with the spawn USP |
| S6 | `sv_maxspeed 200` on the listen server | everyone capped at 200 (the server cvar still wins downwards) |

The floor (120) cannot be reached with today's weapons; the self-test cases above prove it.

## 9. Proposed `description.txt` (for the product-owner / human to create)

Title: P11p — Counter-Strike movement speeds.
User story: as a player, I move at Counter-Strike speeds: 250 normally, slower with a heavy weapon, never slower than a
walk.
Acceptance criteria:
1. The base top running speed is 250 instead of Half-Life's 320, in SP and MP; with no weapon, the HK USP or the Colt
   Python the player runs at 250.
2. A weapon never sets an absolute speed; it declares a speed penalty that is taken from 250 (the AWP, P11o: 40, or 100
   zoomed, which gives CS's 210 / 150).
3. The result is never below the walking speed 120 and never above 250, whatever the penalty; a player is never stopped
   by a weapon.
4. Switching, dropping, dying and respawning apply the new weapon's (or no weapon's) speed at once; spectators are
   unchanged.
5. Client prediction matches the server (no snapping in MP with `cl_lw 1`).
6. No engine change and no cvar change; a server's `sv_maxspeed` below 250 still applies.

## 10. Decisions (all resolved by the human, 2026-11-29, relayed by the coordinator)

- **OQ-S0 — Split:** **resolved, default accepted:** P11p is a separate task, before P11o.
- **OQ-S1 — Speed with no weapon:** **resolved, CHANGED by the human:** **250** ("250 = base speed"), not CS's 240.
- **OQ-S2 — Colt Python:** **resolved:** **250** (penalty 0), because it is a pistol.
- **OQ-S3 — Other movement settings:** **resolved, default accepted:** top speed only; HL's acceleration
  (`sv_accelerate` 10), stopping speed (`sv_stopspeed` 100) and walk speed (`cl_movespeedkey` 0.3) are kept.
- **Speed model — human decision, 2026-11-29 (revision 2; supersedes the absolute per-weapon speeds of revision 1
  and the S1/W15 wording "every weapon gets its CS-style max speed"):** "dont set specific speed when user holds a
  weapon, treat 250 as base speed, then decrease the speed by the holding weapon. Make sure to set the minimum speed
  (play walks) instead of stopping player from moving". Implemented as base 250 − `GetSpeedPenalty()` (an additive
  penalty, §1.2), clamped to [120, 250] (the walking floor, §1.3). The floor value 120 is the architect's derivation
  from the HL walk key the human kept (OQ-S3).

## 11. Risks

- **R1:** HL single-player maps and some HL MP maps were built for 320; long running jumps can become harder or
  impossible at 250. CS maps (such as `fy_dust_c11`) are built for 250.
- **R2:** players feel the change immediately; that is the request.
