# P11h — Shell-ejection property on every weapon: architecture design

- **Task:** P11h (`plans/2026-11-30_2026-12-04/p11h-shell-ejection-property/`). **There is no `description.txt`
  yet.** The architect does not write it. The product-owner (or the human) creates it; the proposed content is in §12.
- **Feature ID:** proposed F11.8.
- **Depends on:** P11g (merged, `tf-base-16`). Fork branch `tf/p11h-shell-ejection-property` from `tf-base-16`,
  tagged `tf-base-17`. **Blocks:** P11i (the Colt Python sets the property to false).
- **Status:** **ready** (design accepted by the human, 2026-11-28). **Existing tests that must change: none** (§7).
  OQ-H1..H2 are resolved at their defaults (§11). It waits only for the `description.txt` (product-owner, from §12).
- **Requirement (the human, relayed by the coordinator, 2026-11-28):** "The base class must carry a property saying
  whether the weapon ejects shells. Weapons that don't eject shells must skip the shell-eject path (attachment 1)
  entirely. The HK USP keeps ejecting."
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-16`,
  read only.

## 1. Goal

Every weapon has a read-only "ejects shells" property, fixed when the weapon is built. A weapon with the property set
to false never spawns a shell, on any client, in SP or MP. The HK USP keeps it true and behaves exactly as today.

## 2. Findings (fork at `tf-base-16`)

1. **Shells are spawned only in client fire events.** `client/events/hkusp_fire_event.cpp:33-41` calls
   `GameEventUtils::EjectBrass( shellOrigin, ... )` with a **fixed offset from the eye** (up −12, forward 20,
   true-right 4). It does **not** use model attachment 1: P11g kept the fixed origin and deferred attachment 1
   (P11g OQ-G3, F11.7 out of scope).
2. **The model-event shell paths are dead code.** In `client/entity.cpp` `HUD_StudioEvent`, events 5006, 5009 and
   5010 (shell from attachments 1 and 2) only look up the model. Their `EV_EjectBrass` calls are commented out
   (`:383-391`, `:474-480`). No model shipped today uses those events.
3. **Server:** `server/weapons.cpp:218` `EjectBrass` exists but no TF weapon calls it.
4. **The event is the only thing other clients see.** In MP, a remote player's shot reaches each client as the
   event (`events/hkusp.sc`, `event_args_t`). The client has no weapon context for remote players. So a flag that
   lives only in a server or local context would not reach the code that spawns the shell for a remote player.
5. **`bparam2` is free.** `hk_usp.cpp:129` sets `params.bparam2 = 0`, and no event reads it. In the engine's event
   delta, `bparam1` and `bparam2` are 1-bit fields, so it costs one bit per shot.
6. **Precedent (P11f):** the chamber flag is a `const bool` in `CBaseWeaponContext` (shared, so server and client
   prediction agree), set once by the constructor (`weapon_context.h:42,87,131`), with a read-only forwarder
   on `CBasePlayerWeapon` (`server/weapons.h`).

## 3. Where the property lives, and why

**Decision: the same pattern as P11f.**
- The property is a `const bool m_fEjectsShells` in `CBaseWeaponContext`, set by a new constructor parameter.
- `CBasePlayerWeapon::EjectsShells()` is a read-only forwarder. This is the property "on the base class" that the
  human asked for. `CBasePlayerWeapon` is server-only, and the real weapon logic, including client prediction,
  lives in the context it owns.
- The property reaches every client in the fire event: the base context writes it into `bparam2`, and the event base
  class reads it.

Why not the alternatives:
- **A member stored only on `CBasePlayerWeapon`** is server-only. Neither the client event nor prediction could read
  it.
- **A `static constexpr` inside each event class** would duplicate the value per weapon: a second source of truth
  that could drift from the context.
- **`ItemInfo::iFlags`** is HUD registration data that is mutable at registration time; it is not the read-only
  property asked for (the same reasoning as P11f §3).

"Attachment 1" in the requirement: today's shell origin is the fixed offset (§2.1), not attachment 1. The skip covers
**every** shell path, so it holds today and also when a later task moves the origin to attachment 1 (P11g OQ-G3). The
Colt Python model makes this matter: its attachment 1 is parked at model coordinates (−100, −100, −100), about
170 units away from the gun (P11i §2.2).

## 4. Design

### 4.1 Base context (`game_shared/weapon_context.{h,cpp}`)

```cpp
namespace tf_shells { constexpr bool kDefaultEjectsShells = true; }   // in a new header game_shared/weapons/tf_shells.h

class CBaseWeaponContext {
public:
	CBaseWeaponContext( std::unique_ptr<IWeaponLayer> &&layer,
		bool canChamberRound = tf_reload::kDefaultCanChamberRound,
		bool ejectsShells = tf_shells::kDefaultEjectsShells );      // new third parameter
	bool EjectsShells() const { return m_fEjectsShells; }            // read-only, public
protected:
	// Every fire event goes through this: it writes the shell flag into params.bparam2, then plays the event
	// (only when m_pLayer->ShouldRunFuncs()).
	void PlaybackFireEvent( WeaponEventParams &params );
	const bool m_fEjectsShells;   // P11h: set once by the constructor, never written afterwards
};
```

- Default `true`: a weapon that says nothing keeps today's behaviour. The USP, and the dev primary that derives from
  it, are unchanged in effect.
- **`bparam2` is reserved by TF** for the shell flag on every fire event. It is documented in `weapon_layer.h` next
  to `WeaponEventParams::bparam2` and in `TACTICAL_FORCE.md`. A weapon must not set `bparam2` itself;
  `PlaybackFireEvent` overwrites it.

### 4.2 Pure helper (`game_shared/weapons/tf_shells.h`, new, header-only like `tf_reload.h`)

```cpp
namespace tf_shells {
constexpr bool kDefaultEjectsShells = true;
inline int  EncodeEventFlag( bool ejectsShells ) { return ejectsShells ? 1 : 0; }
inline bool DecodeEventFlag( int bparam2 )        { return bparam2 != 0; }
}
```

### 4.3 HK USP (`game_shared/weapons/hk_usp.{h,cpp}`)

- Add `#define HKUSP_EJECTS_SHELLS true` next to `HKUSP_CHAMBER`.
- The constructor becomes `CBaseWeaponContext( std::move( layer ), HKUSP_CHAMBER, HKUSP_EJECTS_SHELLS )`.
- `PrimaryAttack`: remove `params.bparam2 = 0;` and the `ShouldRunFuncs` / `PlaybackWeaponEvent` lines, and call
  `PlaybackFireEvent( params )` instead.

### 4.4 Server forwarder (`server/weapons.h`)

`bool EjectsShells() const { return m_pWeaponContext && m_pWeaponContext->EjectsShells(); }`. It stores nothing. It
sits next to `CanChamberRound()`.

### 4.5 Client: one gated shell path (`client/events/base_game_event.{h,cpp}`)

```cpp
class CBaseGameEvent {
protected:
	bool ShouldEjectShell() const;   // tf_shells::DecodeEventFlag( m_arguments->bparam2 )
	// Spawns the shell only when ShouldEjectShell(); otherwise returns at once and does nothing (no model lookup, no tempent).
	void EjectShell( const Vector &origin, const Vector &angles, const Vector &velocity, int modelIndex, int soundType );
};
```

- `CHKUSPFireEvent::Execute` calls `EjectShell( ... )` instead of `GameEventUtils::EjectBrass( ... )`, and looks up
  the brass model index only inside the `ShouldEjectShell()` branch.
- **Rule for every future fire event** (in `TACTICAL_FORCE.md`): shells only through `CBaseGameEvent::EjectShell`.
  `GameEventUtils::EjectBrass` stays the low-level utility, and only `EjectShell` calls it.
- **Model events 5006 / 5009 / 5010** (dead code today): unchanged. If a later task enables them, it must check the
  property first: for the local view model, the local predicting context's `EjectsShells()`. This is written as a
  comment at those `case` lines.
- Developer log: `ALERT( at_aiconsole, "TFSHELL %s ent=%d\n", eject ? "eject" : "skip", entindex )` in `EjectShell`,
  for the smoke tests (`developer 2`).

## 5. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network: `event_args_t.bparam2` of fire events now carries the shell flag. It already
  exists (1 bit), so there is no delta change.
- **Environment variables / cvars:** none. The value is a property of each weapon's code.

## 6. Files to create / change (fork `redplane/PrimeXT`, branch `tf/p11h-shell-ejection-property` from `tf-base-16`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_shells.h` | **new** (§4.2) |
| `game_shared/weapon_context.{h,cpp}` | third constructor parameter, `m_fEjectsShells`, `EjectsShells()`, `PlaybackFireEvent()` |
| `game_shared/weapon_layer.h` | a comment on `bparam2`: reserved for the shell flag |
| `game_shared/weapons/hk_usp.{h,cpp}` | `HKUSP_EJECTS_SHELLS`, constructor argument, `PlaybackFireEvent` |
| `server/weapons.h` | `CBasePlayerWeapon::EjectsShells()` forwarder |
| `client/events/base_game_event.{h,cpp}` | `ShouldEjectShell()`, `EjectShell()` |
| `client/events/hkusp_fire_event.cpp` | use `EjectShell` |
| `client/entity.cpp` | comments only, at 5006/5009/5010 |
| `client/tf_weapons_selftest.cpp` | **new cases** (§7.1) |
| `TACTICAL_FORCE.md` | the property, the `bparam2` reservation, the single shell path |

`hl` (`features/p11h-shell-ejection-property`): the gitlink bump to `tf-base-17`, one README line in the Weapons
section, and `evidence/`.

## 7. Tests to define

**Existing tests that must change: none.** The constructor gains a defaulted parameter, so existing call sites and
self-test contexts still compile unchanged.

### 7.1 `tf_weapons_selftest` (added cases, `TF_DEV_TESTS`)

| Function | Cases |
|---|---|
| `tf_shells::EncodeEventFlag` | true → 1; false → 0 |
| `tf_shells::DecodeEventFlag` | 1 → true; 0 → false; any other non-zero value (for example 2 or −1) → true (guard) |
| round trip | `Decode( Encode( b ) ) == b` for both values |
| defaults | `tf_shells::kDefaultEjectsShells == true`; `HKUSP_EJECTS_SHELLS == true` |
| base context | a minimal test context built with the default arguments reports `EjectsShells() == true`; one built with `false` reports false. If the layer cannot be null, a `static_assert` on the default argument replaces this (as in P11f §7.1) |

### 7.2 Smoke evidence (logs in `evidence/`; `developer 2`)

| ID | Run | Pass condition |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`, `tf_weapons_selftest` | clean x64 build; all PASS |
| E2 | SP de_crossfire, fire 5 USP shots | 5 shells visible, 5 `TFSHELL eject` lines; the shell position and direction are unchanged from P11g (compared with the P11g evidence screenshot) |
| E3 | listen server + second client; B fires 3 shots (`cl_lw 1`, then `cl_lw 0`) | on A, 3 shells from B and 3 `TFSHELL eject` lines for B's entity; the same on B |
| E4 | no `Host_Error` in any run | — |

The "false" case is covered by the pure-function cases in §7.1. It is smoke-tested with a real weapon in P11i (the Colt
Python, E6 there), see OQ-H2.

## 8. Risks

- **R1:** a future weapon author sets `bparam2` by hand. Mitigation: `PlaybackFireEvent` overwrites it, and there is
  a comment at the field.
- **R2:** an old event script from another mod sends `bparam2 = 1` for its own reasons. Not applicable: only TF events
  are registered.

## 9. Extensibility

A new weapon declares the value in one constructor argument. Revolvers, bows and launchers use false; pistols and
rifles use true. Nothing else changes. If the shell origin later moves to attachment 1 (P11g OQ-G3), it changes
inside `EjectShell` only.

## 10. Done when

- The fork PR is merged and tagged `tf-base-17`, and the `hl` PR bumps the gitlink.
- The self-tests pass and E1-E4 pass with logs. No `Host_Error` in SP or MP.
- The engine is untouched and no Valve/CS content is committed.
- The conventions followed are: P11f's const-property pattern, pure helpers in a `game_shared/weapons/tf_*.h`
  header with `TF_DEV_TESTS` cases, and the fork branch, tag and gitlink rules.

## 11. Open questions (all resolved 2026-11-28: the human accepted every default)

- **OQ-H1 — Wording "base class `CBasePlayerWeapon`":** **Resolved (2026-11-28): default accepted.** Default: the property is stored in the shared weapon context
  (needed for client prediction and for MP clients), and `CBasePlayerWeapon` exposes it read-only, as was done for the
  chamber flag. Please confirm that this satisfies "the base class must carry the property".
- **OQ-H2 — How to test "false" before the Colt exists:** **Resolved (2026-11-28): default accepted.** Default: pure-function cases here, and the in-game "no
  shells" check in P11i with the Colt Python. A switch through a cvar is not proposed. The value must be identical in
  the server context and in the shooter's client-prediction context, and a server cvar does not reach the client
  constructor reliably. The alternative is a second `TF_DEV_TESTS` dummy weapon class built with false.

## 12. Proposed `description.txt` (for the product-owner / human to create; the architect does not write it)

Title: P11h — Weapons declare whether they eject shells.
User story: as a player, I see brass shells only from weapons that really eject them, so a revolver does not throw
shells.
Acceptance criteria:
1. Every weapon has a fixed (read-only) "ejects shells" property, visible on the weapon base class.
2. A weapon whose property is false never spawns a shell, for the shooter or for any other player, in SP and MP, with
   `cl_lw` 0 and 1.
3. The HK USP's property is true. Its shells look and behave exactly as after P11g.
4. A weapon that does not declare the property ejects shells (the default is true).
5. Shooting, sound, tracer, accuracy and ammo do not change for either value.
Out of scope: moving the shell origin to model attachment 1; new shell models.
