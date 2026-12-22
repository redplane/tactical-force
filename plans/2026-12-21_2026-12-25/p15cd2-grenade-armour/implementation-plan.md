# P15cd.2: Armour barely stops an explosive grenade and not a flashbang: implementation plan

Developer, 2026-12-22. The design is confirmed and the human approved everything on 2026-12-22 ("Approve all": the `blast` stage change, Q2.1 yes), so the plan goes straight into
implementation (pre-authorized). Fork branch `tf/p15cd2-grenade-armour` from `tf-base-315` (P15cd.3 already added `tf_damage_kind`, `tf_damage_bits.h` and `DMG_CONCUSSION`); hl branch `features/p15cd2-grenade-armour`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/tf_armour.{h,cpp}`: `kExplosionHealthShare` 0.98, `HealthShare( kind, penetration )`, `Wears( kind )`, `Absorb( ..., damageKind = Other )`.
- `game_shared/weapons/tf_grenade.{h,cpp}`: `DamageKindFor( BlastKind )` (Frag -> Explosion, Flash -> Concussion).
- `server/tf_player_grenade.cpp`: `Explode` hands the blast handler `TF_DamageBitsFor( DamageKindFor( def->blastKind ))`, so the frag deals `DMG_BLAST` and the flashbang `DMG_CONCUSSION` (| `DMG_NEVERGIB`, as before).
- `server/player.cpp`: the `Absorb` call gets `FromBits( bitsDamageType, TF_DamageMasks())`; the shield hook mask is `DMG_BLAST | DMG_CONCUSSION`; the dev line `TFARMOUR hit` gains `dmgkind=`. `server/tf_shield_server.cpp`: the same mask.
- Docs: `game/primext/TACTICAL_FORCE.md` ("Damage kinds and armour"), hl `CLAUDE.md` and the three agent wiring blocks (convention bullet).
- No weapon, FGD, catalogue, cvar, environment variable or database change.

## Tests

- `client/tf_armour_selftest.cpp` `TestArmourDamageKind`: `HealthShare` per kind (explosion 0.98 whatever the penetration, concussion 1.0, bullet 0.5, 1.55 -> 0.775, huge -> 1, none -> 0.5), `Wears`, `Absorb` (150 explosion on Kevlar, with helmet, 15 concussion, armour runs out, no armour, legs group, default argument and bullet unchanged).
- `client/tf_grenade_selftest.cpp` `TestGrenadeDamageKind`: `DamageKindFor` for Frag / Flash / Count, every table row explosion or concussion, the M61 and flashbang rows.
- `server/tf_armour_test.cpp`: the model `Absorb` call passes the kind; stages `explosion-kevlar`, `explosion-helmet`, `concussion-kevlar`, `concussion-helmet`, `grenade-frag`, `grenade-flash` (a real `CPlayerGrenade` exploding 1 m from the victim, other players on god mode for the moment of the blast), all in `all`; `[bot]` runs them on a bot.

## Existing tests touched (approved by the human 2026-12-22)

`tf_test_armour_hit` stage `blast`: it expected the CS half (100 on Kevlar -> health 50); the model call now carries the damage kind, so it expects health 98 and the note says "explosion: armour absorbs 2 %". Nothing else changes (`tf_shield_selftest` is untouched).

## Evidence

Test build (`TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, own dist): the three self-tests; SP `tf_test_armour_hit 1 all`; MP classic with bots `all bot`, `all`, `bot-helmet`, `bot-kevlar`; real-build smoke runs.

## Result (2026-12-22)

- Fork PR https://github.com/redplane/PrimeXT/pull/316 merged, tag `tf-base-316`.
- `tf_armour_selftest` 38 passed / 0 failed, `tf_grenade_selftest` 173 / 0, `tf_damage_kind_selftest` 19 / 0.
- `tf_test_armour_hit all` (23 stages, the new ones included): human SP, human MP, bot MP: all PASS (`evidence/sp-engine.log`, `mp-engine.log`); `bot-helmet` and `bot-kevlar` PASS.
- Numbers: 100 explosion on Kevlar -> health 98, armour 99 (before: 50); a real M61 1 m away: health lost bare 135, Kevlar 132, Kevlar + Helmet 133 (about 98 %), armour -1.4; a real flashbang: 13 in all three cases, armour untouched (before: halved).
- Deviation: the grenade stages put the other players on god mode for the moment of the blast (a first run killed the neighbouring bots and made the following bot stages meaningless). The design's `TFGREN` / thrown-in-fight evidence is the real `CPlayerGrenade::Explode` of the stages (no separate thrown run).
- Real-build smoke runs: SP `smoke-map.bat de_dust2_cz` (logcheck OK), MP classic with bots: no `Host_Error` (`evidence/smoke-real-*-engine.log`).
