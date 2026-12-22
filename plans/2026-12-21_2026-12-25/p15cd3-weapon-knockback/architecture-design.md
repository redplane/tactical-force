# P15cd.3: A hit pushes a player back only a little: architecture design

- **Task:** P15cd.3 (`plans/2026-12-21_2026-12-25/p15cd3-weapon-knockback/`). Derived from the human's requirement 3 (2026-12-22). Single-player and
  multiplayer, identical.
- **Depends on:** none. Uses the pure module `game_shared/tf_damage_kind` (contract in P15cd.2's design): whichever of P15cd.2 / P15cd.3 is built first
  adds it; the second reuses it unchanged. Without P15cd.2 the flashbang still deals `DMG_BLAST`, so until P15cd.2 lands the flashbang follows the
  explosion push (at most 15 damage: 9 u/s); after it, the concussion rule (no push).
- **Branches:** fork `tf/p15cd3-weapon-knockback` from the latest `tf-base-N` (tf-base-314 at writing); hl `features/p15cd3-weapon-knockback`.
- **Status: READY.** No existing test changes. Two questions with designed defaults (Q3.1 magnitudes, Q3.2 the death toss); neither blocks.
- **Author:** architect agent, 2026-12-22. Code read at fork `8bfaca53` (tf-base-314). No production code.

## Goal

The velocity a hit adds to a player comes from one pure rule per damage kind, in real units: bullets and melee push at most 0.25 m/s, explosions at most
1.5 m/s, concussion not at all.

## Findings (code)

- The push: `CBaseMonster::TakeDamage` (`server/combat.cpp:950-953`), reached by `CBasePlayer::TakeDamage` (after the armour) for every player, bots
  included, in SP and MP: `SetAbsVelocity( GetAbsVelocity() + vecDir * -DamageForce( flDamage ))` when there is an inflictor, the entity is
  `MOVETYPE_WALK` (players; NPCs are `MOVETYPE_STEP` and are never pushed) and the attacker is not a trigger.
- `CBaseMonster::DamageForce` (`combat.cpp:1085`): `damage * ( 32*32*72 / volume ) * 5`, capped at 1000. A player is 32 x 32 x 72, so the push is
  **5 u/s per damage point**: an AK-47 body hit (36) 180 u/s, an AWP body hit (115) 575 u/s, a head shot or a close shotgun pull up to the 1000 cap
  (25 m/s), all above the 147.5 u/s run speed. This is the "far too strongly" the human sees.
- `vecDir` points from the player to the inflictor's centre lowered by 10 u (`combat.cpp:920-929`); for a bullet the inflictor is the shooter
  (`ApplyMultiDamage( pev, pevAttacker )`), for a blast the grenade. A shotgun pull is summed by the multi-damage into one `TakeDamage`: one push.
- The death toss: `CBasePlayer::Killed` (`server/player.cpp:756-759`) sets `MOVETYPE_TOSS` and, when the body's vertical speed is under 10 u/s, adds a
  random 0 to 300 u/s upward (stock Half-Life). The killing hit's push was added just before (`TakeDamage` pushes, then kills). 300 u/s up lifts the
  body about 1.4 m.
- Nothing else pushes a player on a hit (no TF knockback code, no test pins `DamageForce`).

## Real-unit basis (Q3.1 proposes these numbers)

A man with gear: about 85 kg. Momentum fully stopped in the body (it is not: most rounds pass through, as the human says):
- 5.56 NATO (4 g x 940 m/s = 3.8 kg m/s): 0.044 m/s; 9 mm (8 g x 360 m/s = 2.9): 0.034 m/s; 7.62x39 (8 g x 715 m/s = 5.7): 0.067 m/s;
  .338 (16 g x 900 m/s = 14.6): 0.17 m/s; a 12-gauge 9-pellet pull (32 g x 400 m/s = 12.8): 0.15 m/s.
- So no single hit can move a man more than about 0.2 m/s. The game's damage already grows with the round's energy, so the push is derived from the
  damage that reaches the player (after armour and hit group, as today): **0.25 m/s (9.84 u/s) at 100 damage or more, linear below**
  (`kHitPerDamage = 0.0984 u/s` per point). AK-47 body hit 3.5 u/s, AWP body hit 9.8 u/s, a shotgun pull 9.8 u/s: a little above physics for the
  smallest rounds, never noticeable next to the 147.5 u/s run; ground friction removes it within a frame or two.
- Explosion: a blast wave throws a body much harder than a bullet, but a frag at a survivable distance moves a man about a metre per second.
  **1.5 m/s (59.1 u/s) at 100 damage or more, linear below** (`kBlastPerDamage = 0.591 u/s` per point): below the 68.75 u/s walk. An M61 at 2 m
  (about 112 damage) 59 u/s; today 560 u/s.
- Concussion (the flashbang): the pressure wave of a stun grenade does not move a man: **0**.
- Melee (knife slash / stab, shield bash): the hit rule (a strike's momentum is of the bullet order).
- Other damage (crush, burn, map triggers with an inflictor): the Half-Life `DamageForce`, unchanged (out of scope: not a weapon).

## Decisions

| # | Decision |
|---|---|
| D3.1 | New pure module `game_shared/tf_knockback.{h,cpp}` (both DLLs, no engine calls): `PushSpeed( Kind, damage, legacyForce )` in u/s, from the constants above, derived from `tf_grenade::kInchesPerMeter`-style real units (`kHitMaxMps = 0.25f`, `kBlastMaxMps = 1.5f`, `kFullPushDamage = 100.0f`). Bullet and Melee: hit rule; Explosion: blast rule; Concussion: 0; Other: `legacyForce` (the caller's `DamageForce`). Negative / NaN damage -> 0. |
| D3.2 | `CBaseMonster::TakeDamage` keeps its gate (inflictor, `MOVETYPE_WALK`, not a trigger) and direction, and replaces `DamageForce( flDamage )` with `tf_knockback::PushSpeed( tf_damage_kind::FromBits( bitsDamageType, TF_DamageMasks()), flDamage, DamageForce( flDamage ))`. One place, every player, SP and MP. `DamageForce` itself stays for the Other kind and for the stock monster code that calls it. |
| D3.3 | Log line (both builds, `at_aiconsole`, so only at developer >= 2): `TFKNOCK p=<index> kind=<name> dmg=<d> push=<u/s> (<m/s>)` per push, so evidence can read it in the test build without spamming the real game. |
| D3.4 | Bots: the same path (they are players). The shield: a bullet stopped by the shield arrives reduced (P15az.6) and pushes by what remains; a melee or blast crossing the shield is filtered before the push (P15az.6 hook): no change. |
| D3.5 | **Death toss (Q3.2, proposed default):** `CBasePlayer::Killed` no longer adds the random 0 to 300 u/s upward speed; the body keeps the velocity it had (its run, the small push of the killing hit) and falls under gravity. Same for humans and bots, SP and MP. One named switch in `tf_knockback` (`kDeathToss = false`) so the human's "keep it" answer is a one-line change. The gib path (`GIB_ALWAYS`) is untouched. |
| D3.6 | NPCs: not pushed today (`MOVETYPE_STEP`), not pushed after; the NPC death-on-the-floor rule is untouched. |

## Open questions for the human (do not block; the defaults are designed)

- **Q3.1 Magnitudes.** Proposed: bullets and melee at most 0.25 m/s (reached at 100 damage), explosions at most 1.5 m/s (at 100 damage), the flashbang
  0. Alternatives: no push at all for bullets (0), or a larger blast push (for example 3 m/s, a visible shove). Basis above.
- **Q3.2 The death toss.** Stock Half-Life throws a killed player's body up to 300 u/s upward (about 1.4 m high), which also reads as "knocked back
  far too strongly". Proposed: remove it (D3.5). Alternative: keep it as it is.

## Database changes / API changes / Environment variables

None (no new cvar: the constants are code, like `tf_speed`).

## Contract

```cpp
// game_shared/tf_knockback.h (P15cd.3; pure, both DLLs)
namespace tf_knockback
{
constexpr float kInchesPerMeter = 39.37f;
constexpr float kHitMaxMps = 0.25f;		// bullets and melee: at most 0.25 m/s
constexpr float kBlastMaxMps = 1.5f;		// explosions: at most 1.5 m/s
constexpr float kFullPushDamage = 100.0f;	// the damage that reaches the cap
constexpr bool kDeathToss = false;		// D3.5 / Q3.2: the stock 0..300 u/s upward toss at a player's death
float MaxPush( tf_damage_kind::Kind k );	// u/s: Bullet / Melee 9.84, Explosion 59.06, Concussion 0, Other -1 (= legacy)
float PushSpeed( tf_damage_kind::Kind k, float damage, float legacyForce );	// u/s >= 0; Other -> max( legacyForce, 0 )
}
```

## Files to create / change (fork `redplane/PrimeXT`)

- Create `game_shared/tf_knockback.h`, `.cpp`; add to `server/CMakeLists.txt` and `client/CMakeLists.txt`.
- Create (if P15cd.2 has not) `game_shared/tf_damage_kind.h`, `.cpp` and `server/tf_damage_bits.h` (P15cd.2 contract).
- Change `server/combat.cpp` (D3.2, D3.3), `server/player.cpp` (`Killed`, D3.5).
- Tests: `client/tf_damage_kind_selftest.cpp` (created by P15cd.2 or here) gets the knockback tests; create `server/tf_knockback_test.cpp`
  (`tf_test_knockback`, test build only) and register it in `server/game.cpp` next to `TF_Armour_RegisterTest`.
- `game/primext/TACTICAL_FORCE.md`: a "Knockback" paragraph with the real-unit basis. hl: gitlink bump, this plan, evidence.

## Tests to define

Client self-test `tf_damage_kind_selftest` (test build), knockback part:
- `PushSpeed( Bullet, 0 / 30 / 100 / 460 )` -> 0 / 2.95 / 9.84 / 9.84; `Melee` the same rule; `Explosion` 15 / 100 / 150 -> 8.86 / 59.06 / 59.06;
  `Concussion` 150 -> 0; `Other` passes `legacyForce` (150 -> 150, negative -> 0); negative and NaN damage -> 0.
- Every cap is below the walk speed `tf_speed::kMinMaxSpeed` (68.75) and the hit cap is below 1/10 of `tf_speed::kBaseMaxSpeed` (pins "small").
- `MaxPush` of each kind; `kDeathToss` is false (pins D3.5 until the human answers Q3.2).

Server in-game test `tf_test_knockback <client#> <all|bullet|melee|explosion|concussion|other|death> [bot]` (`server/tf_knockback_test.cpp`):
- For each kind: zero the target's velocity, put a probe entity 2 m in front of him, apply the damage through `TakeDamage` with the kind's bits and
  the probe as inflictor (bullet: through `TraceAttack` + `ApplyMultiDamage`, as a gun does; armour 0, health 1000), and compare the velocity change with
  `PushSpeed` (within 0.5 u/s) and its direction (away from the probe). Report `PASS` / `FAIL` per stage with the numbers.
- `death`: kill a target with a 30-damage bullet; its vertical speed right after `Killed` is the push's (no upward toss); the body ends on the floor.
- `[bot]` runs the same on a bot; the test runs in SP (client 1) and MP.

Existing tests that must change: none.

In-game evidence (test build, `scripts\run.bat`, `TF_LOADOUT_DIR` scratch):
1. SP `+map de_dust2_cz`: `tf_test_knockback 1 all` PASS; the `TFKNOCK` lines.
2. MP `+maxplayers 4 +tf_mode classic +map de_dust2_cz`, two bots: `tf_test_knockback <bot> all bot` PASS; a real fight: an AK-47 burst and an AWP
   shot on a bot (`TFKNOCK ... push=` lines a few u/s), an M61 at about 2 m (about 59 u/s); a short note comparing with the old numbers.
3. A screenshot from the side of a bot killed by an AWP: the body did not fly (Q3.2 default).
4. Real-build smoke run (quiet engine.log, no Host_Error).

## Done when

The self-test and `tf_test_knockback all` (human and bot, SP and MP) pass; the evidence shows the new push values; x64 real and test builds are clean;
the real-build smoke run is clean; `TACTICAL_FORCE.md` documents the rule and its real-unit basis.


## Resolved by the human (2026-12-22, "Approve all")

All questions of this design are resolved as proposed (the designed defaults stand), and the existing-test changes it lists are approved. Decided by the human 2026-12-22.
