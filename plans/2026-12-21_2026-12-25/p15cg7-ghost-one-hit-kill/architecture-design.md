# P15cg.7 - architecture design (approved by the human 2026-12-24 via the main session)

- Pure rule (client DLL self-test and server DLL): `game_shared/tf_ghost_rules` `MeleeOneHitKills( ghostMatch, attackerTeam, victimTeam )` (true only for a Rebel attacker against a Special Force victim in a
  Ghost match; `attackerTeam` is 0 when the attacker is not a living ghost) and `MeleeHitDamage( knifeDamage, oneHit )` (`kOneHitDamage` 1000, never below the knife's own damage).
- Server: `tf_ghost_server::MeleeKillsAtOnce( attacker, target )` (`IsGhost` of the attacker, `MatchOn`, the victim's `m_tfTeam`); `tf_player_melee.cpp` `ApplyMeleeDamage` (the one place both slash and stab pass, human and bot)
  replaces the damage after the bot bonus; the blood keeps the knife's own damage. The kill is an ordinary `TakeDamage( DMG_SLASH | DMG_NEVERGIB )`: the melee armour share (0.90) leaves 900 for health (> 100), the knockback
  cap (tf_knockback, 100 damage) is unchanged, the kill feed / kill cam / marks need no change.
- `knife damage lives in tf_melee::Table`: untouched (`slashDamage`, stab curve, `kBotVsHumanMultiplier` 1.2 as before for every other hit).
- Not changed: shield bash (empty `CBasePlayerShield::Bash`), other game plays, zombies and NPCs (the victim must be a Special Force player), the Special Force knife, teammates.
