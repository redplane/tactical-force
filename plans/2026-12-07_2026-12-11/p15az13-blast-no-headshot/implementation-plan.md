# P15az.13: explosions never count as a head hit

Human 2026-12-13: "The explosive will not counted as head hit". Approved by the coordinator on the human's behalf (no plan-approval stop). Design: `architecture-design.md`. Shipped together with P15az.12 in one fork PR (tf-base-211) and one hl PR.

## Changes
- `game_shared/weapons/tf_ballistics.h/.cpp`: `EffectiveHitgroup( hitgroup, blast )` (generic for a blast).
- `server/player.cpp` `CBasePlayer::TraceAttack`, `server/npc/npc_base.cpp` `CNpcBase::TraceAttack`, `server/combat.cpp` `CBaseMonster::TraceAttack`: a `DMG_BLAST` hit uses the generic group for the multiplier and for `m_LastHitGroup`.
- Test build: `server/tf_shield_test.cpp` stages `blastdirect` and `blastradius`.
- `game/primext/TACTICAL_FORCE.md`: "Blast damage never uses a hit group"; hl: `features.md` row F15az.13, this folder, the gitlink.
- Where the head multiplier was reached: `RadiusDamage` (every blast: the M61 / flashbang handler `tf_player_grenade.cpp:224,365`, the C4) -> `TraceAttack` with the trace's hit group. `tf_shield_server` line tests do not use hit groups (they run in `TakeDamage` on the already computed number). Kill feed / headshot icon: none exists in the game code (grep `headshot` / `iHitgroup` / `m_LastHitGroup`); the only head reaction was the head death animation (`m_LastHitGroup`), now generic for a blast. Melee (`tf_player_melee`) already forces generic, unchanged.

## Existing tests touched
None. No existing check pinned the explosion-head behaviour (the checks of `PlayerHitgroupMultiplier` and the bullet head shots are unchanged and pass).

## Self-tests
`client/tf_weapons_selftest.cpp` (`TestBallistics`, 4 new checks): a blast is generic and x1 for every hit group 0..10; a bullet keeps head x4, stomach x1.25, leg x0.75; a blast at head height does the same damage as at chest height (120); a blast on a shield holder is 120 - 80 = 40 with no x4. Server (test build, SP and MP): `tf_test_shield blastdirect` and `blastradius`, see `evidence/`.

No FGD, loadout, back-weapon, ground or asset change (no weapon). No database. No new environment variable.
