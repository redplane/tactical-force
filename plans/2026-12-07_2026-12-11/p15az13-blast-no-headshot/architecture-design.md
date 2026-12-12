# P15az.13: a blast is never a head hit (design)

## Finding
`::RadiusDamage` (`server/combat.cpp`) traces from the blast to the entity's `BodyTarget` (a player: random between half and 1.1 x the eye height) and, when the trace hits the entity, calls `pEntity->TraceAttack( ..., &tr, bitsDamageType )` with that trace's `iHitgroup`. `CBasePlayer::TraceAttack` multiplied by `tf_ballistics::PlayerHitgroupMultiplier( ptr->iHitgroup )` (head x4) and stored `m_LastHitGroup` (the head death animation); `CNpcBase::TraceAttack` did the same, `CBaseMonster::TraceAttack` used the `monHead` / `monChest` / ... skill multipliers. So a grenade whose trace met the head did up to 4 x its damage. The shield filter (`tf_shield_server::FilterDamage`, in TakeDamage) then reduced the already multiplied number. Every blast (the M61 and flashbang code in `tf_player_grenade.cpp`, the C4) goes through `RadiusDamage`. There is no kill feed or headshot icon that reads a hit group in the game code (grep), only the death animation.

## Decision
- `tf_ballistics::EffectiveHitgroup( hitgroup, blast )` (shared, pure): generic for a blast, else the hit group.
- `CBasePlayer::TraceAttack`, `CNpcBase::TraceAttack`, `CBaseMonster::TraceAttack`: for `DMG_BLAST` use the generic group for the multiplier and for `m_LastHitGroup`. Bullets keep the group; melee (`tf_player_melee`) already sets generic and is unchanged. The shield blood skip still reads the trace's own group.
- The shield's -80 then applies to the unmultiplied blast damage.
- Test build: stages `blastdirect` and `blastradius` of `tf_test_shield` (server, SP and MP).
